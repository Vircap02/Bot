--==============================================================
--  Cat Cage & Hatch Hub
--==============================================================

-- Tunggu game selesai load (penting untuk auto exec)
if not game:IsLoaded() then
	game.Loaded:Wait()
end

getgenv().YonohubGuiSource = "https://raw.githubusercontent.com/Vircap02/Library/refs/heads/main/yonohub.lua"
local Rayfield = loadstring(game:HttpGet("https://raw.githubusercontent.com/Vircap02/Library/refs/heads/main/YonohubGui_RayfieldCompat.lua"))()

pcall(function()
	game:GetService("GuiService"):SetGameplayPausedNotificationEnabled(false)
end)

--==============================================================
--  SERVICES
--==============================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LogService = game:GetService("LogService")
local LocalPlayer = Players.LocalPlayer

--==============================================================
--  REMOTES
--==============================================================

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10)
local CatRemotes = Remotes and Remotes:WaitForChild("Cat", 10)
local PlotRemotes = Remotes and Remotes:WaitForChild("Plot", 10)

local function findRemote(folder, name)
	return folder and folder:FindFirstChild(name)
end

local Remote = {
	Lockpick      = findRemote(CatRemotes, "Lockpick"),
	HatchEgg      = findRemote(CatRemotes, "HatchEgg"),
	DiscardEgg    = findRemote(CatRemotes, "DiscardEgg"),
	ClaimSlot     = findRemote(CatRemotes, "ClaimSlot"),
	OpenIncubator = findRemote(CatRemotes, "OpenIncubator"),
	BuyUpgrade    = findRemote(CatRemotes, "BuyUpgrade") or findRemote(PlotRemotes, "BuyUpgrade"),
	GetPlot       = findRemote(PlotRemotes, "GetPlot"),
	BuyHatchAnywhere = findRemote(CatRemotes, "BuyHatchAnywhere"),
}

--==============================================================
--  STATE / PENGATURAN
--==============================================================

local State = {
	-- Farm
	AutoPlay = true, -- langsung ON saat di-execute
	ActiveToken = nil,
	CageFilter = "Semua", -- jenis cage
	RarityFilter = "Semua",
	SkipIndexed = true,
	PickTolerance = 8, -- derajat
	PromptDelay = 0.6,

	-- Cash
	TargetCash = 0,

	-- Egg & Incubator
	DiscardTimeout = 3.5,
	DiscardLimit = 3, -- buang telur sekian kali, lalu collect 1 putaran
	IncubatorDelay = 0.4,

	-- Claim
	ClaimBurstCount = 3,
	ClaimDelay = 0.25,

	-- Upgrade
	UpgradeDelay = 1.0,
	AutoMutationLuck = false,
	AutoUpgradeWalkSpeed = false,
	AutoHatchCost = false,
	AutoOpenTime = false,
	AutoHatchAnywhere = false,

	-- Player
	AutoWalkSpeed = false,
	WalkSpeed = 16,
}

local failedFlag = false

--==============================================================
--  UTILITAS
--==============================================================

local function parseCashText(str)
	if typeof(str) ~= "string" then
		return nil
	end

	local clean = str:gsub("[%$,%s]", ""):upper()
	local number, suffix = clean:match("^([%d%.]+)([KMBT]?)$")
	number = tonumber(number)
	if not number then
		return nil
	end

	local multiplier = { [""] = 1, K = 1e3, M = 1e6, B = 1e9, T = 1e12 }
	return number * multiplier[suffix]
end

local function getRoot()
	local char = LocalPlayer.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

local function getAnyPart(object)
	if object:IsA("BasePart") then
		return object
	end
	return (object:IsA("Model") and object.PrimaryPart)
		or object:FindFirstChildWhichIsA("BasePart", true)
end

local function smartTeleport(targetCF, minDistance)
	local root = getRoot()
	if root and targetCF and (root.Position - targetCF.Position).Magnitude > (minDistance or 8) then
		root.CFrame = targetCF
	end
end

local function startLoop(getDelay, action)
	task.spawn(function()
		while true do
			task.wait(getDelay())
			pcall(action)
		end
	end)
end

--==============================================================
--  CASH
--==============================================================

local dataModule = nil
local replica = nil -- diisi saat data player selesai dimuat

local function getCashFromModule()
	if not dataModule then
		for _, desc in ipairs(ReplicatedStorage:GetDescendants()) do
			if desc.Name == "DataAggregation" and desc:IsA("ModuleScript") then
				dataModule = desc
				break
			end
		end
	end
	if not dataModule then
		return nil
	end

	local mod = require(dataModule)
	if typeof(mod) ~= "table" then
		return nil
	end

	if typeof(mod.GetCash) == "function" then
		return mod.GetCash()
	elseif typeof(mod.GetData) == "function" then
		local data = mod.GetData()
		return typeof(data) == "table" and data.Cash or nil
	end
	return nil
end

local function getPlayerCash()
	-- 0. Data replica player (sumber yang sama dengan menu Index)
	local data = replica and replica.Data
	if data and typeof(data.Cash) == "number" then
		return data.Cash, "replica"
	end

	-- 1. Module data
	local ok, cash = pcall(getCashFromModule)
	if ok and typeof(cash) == "number" then
		return cash
	end

	-- 2. Attribute
	local attribute = LocalPlayer:GetAttribute("Cash")
	if typeof(attribute) == "number" then
		return attribute
	end

	-- 3. Leaderstats
	local stats = LocalPlayer:FindFirstChild("leaderstats")
	local stat = stats and (stats:FindFirstChild("Cash") or stats:FindFirstChild("Money"))
	if stat then
		-- leaderstats bisa berupa angka atau teks seperti "1.2M"
		local value = typeof(stat.Value) == "number" and stat.Value or parseCashText(stat.Value)
		if value then
			return value, "leaderstats"
		end
	end

	-- 4. Teks di GUI
	local gui = LocalPlayer:FindFirstChild("PlayerGui")
	if gui then
		for _, label in ipairs(gui:GetDescendants()) do
			if (label:IsA("TextLabel") or label:IsA("TextButton")) and label.Visible then
				local name = label.Name:lower()
				if name:find("cash") or name:find("money") then
					local parsed = parseCashText(label.Text)
					if parsed then
						return parsed
					end
				end
			end
		end
	end

	return 0
end

--==============================================================
--  PLOT & INCUBATOR
--==============================================================

local cachedPlot = nil

local function findPlot()
	if Remote.GetPlot then
		local ok, result = pcall(function()
			return Remote.GetPlot:InvokeServer()
		end)
		if ok and typeof(result) == "Instance" then
			return result
		end
	end

	local map = workspace:FindFirstChild("Map")
	local plots = map and map:FindFirstChild("Plots")
	if not plots then
		return nil
	end

	for _, plot in ipairs(plots:GetChildren()) do
		if plot:GetAttribute("Owner") == LocalPlayer.UserId
			or plot:GetAttribute("OwnerId") == LocalPlayer.UserId then
			return plot
		end
	end
	return plots:FindFirstChild("Plot4") or plots:GetChildren()[1]
end

local function getPlot()
	if not cachedPlot or not cachedPlot.Parent then
		cachedPlot = findPlot()
	end
	return cachedPlot
end

local function getIncubators(plot)
	local list = {}
	local folder = plot and plot:FindFirstChild("Incubator")
	if folder then
		for _, inc in ipairs(folder:GetChildren()) do
			if inc:IsA("Model") and inc.Name:match("^Incubator%d+$") then
				table.insert(list, inc)
			end
		end
	end
	return list
end

local function getIncubatorCFrame(plot)
	for _, inc in ipairs(getIncubators(plot)) do
		local part = getAnyPart(inc)
		if part then
			return part.CFrame
		end
	end

	-- Cadangan: objek apa pun di folder Incubator
	local folder = plot and plot:FindFirstChild("Incubator")
	if folder then
		for _, child in ipairs(folder:GetChildren()) do
			if child:IsA("BasePart") or child:IsA("Model") then
				local part = getAnyPart(child)
				if part then
					return part.CFrame
				end
			end
		end
	end
	return nil
end

local function getReadyIncubator(plot)
	local now = workspace:GetServerTimeNow()
	for _, inc in ipairs(getIncubators(plot)) do
		if inc:GetAttribute("Occupied") and now >= (inc:GetAttribute("ReadyAt") or 0) then
			local part = getAnyPart(inc)
			return inc, part and part.CFrame
		end
	end
	return nil, nil
end

local function areIncubatorsFull(plot)
	local incubators = getIncubators(plot)
	for _, inc in ipairs(incubators) do
		if not inc:GetAttribute("Occupied") then
			return false
		end
	end
	return #incubators > 0
end

local function getCarriedEgg()
	local folder = workspace:FindFirstChild("Characters")
	local model = folder and folder:FindFirstChild(LocalPlayer.Name)
	return (model and model:FindFirstChild("CarriedEgg"))
		or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("CarriedEgg"))
end

--==============================================================
--  CAGE
--==============================================================

local function isCostName(name)
	local low = tostring(name):lower()
	return low:find("cost") or low:find("price") or low:find("hatch")
end

local function getCostAttribute(object)
	for name, value in pairs(object:GetAttributes()) do
		if isCostName(name) and typeof(value) == "number" then
			return value
		end
	end
	return nil
end

local function getCageHatchCost(cage)
	local cat = cage:FindFirstChild("CageCat")
	local cost = getCostAttribute(cage) or (cat and getCostAttribute(cat))
	if cost then
		return cost
	end

	for _, desc in ipairs(cage:GetDescendants()) do
		if desc:IsA("NumberValue") or desc:IsA("IntValue") then
			if isCostName(desc.Name) then
				return desc.Value
			end
		elseif desc:IsA("TextLabel") or desc:IsA("TextButton") then
			local parsed = parseCashText(desc.Text)
			if parsed and parsed > 0 then
				return parsed
			end
		end
	end
	return 0
end

local function findSavePrompt(cage)
	local cagePart = cage:FindFirstChild("Cage")
	if cagePart then
		local prompt = cagePart:FindFirstChild("SavePrompt")
			or cagePart:FindFirstChildWhichIsA("ProximityPrompt", true)
		if prompt and prompt:IsA("ProximityPrompt") then
			return prompt, cagePart
		end
	end

	local prompt = cage:FindFirstChild("SavePrompt", true)
		or cage:FindFirstChildWhichIsA("ProximityPrompt", true)
	if prompt and prompt:IsA("ProximityPrompt") then
		local part = prompt.Parent:IsA("BasePart") and prompt.Parent
			or cage:FindFirstChildWhichIsA("BasePart", true)
		return prompt, part
	end
	return nil, nil
end

--==============================================================
--  INDEX (lewati cat yang sudah didapat)
--==============================================================

local Registry, CatUtil = nil, nil
local catLookup, mutationLookup = {}, {}

task.spawn(function()
	local ok, err = pcall(function()
		local shared = ReplicatedStorage:WaitForChild("Shared", 10)
		Registry = require(shared.Registry)
		CatUtil = require(shared.Cat.CatUtil)

		for id in pairs(Registry.Cats) do
			catLookup[tostring(id):lower()] = id
			local okName, display = pcall(CatUtil.DisplayName, id)
			if okName and display then
				catLookup[tostring(display):lower()] = id
			end
		end
		for name in pairs(Registry.Mutations) do
			mutationLookup[tostring(name):lower()] = name
		end

		local loader = LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("ClientLoader", 10)
		local data = require(loader.Modules.DataAggregation)
		replica = data.WaitForReplica()
	end)
	if not ok then
		warn("[Index] gagal memuat data: " .. tostring(err))
	end
end)

-- Cari nama cat + mutasi dari attribute, value, teks, lalu nama objek
local function identifyCageCat(cage)
	local texts, names = {}, {}

	local function scan(object)
		for _, value in pairs(object:GetAttributes()) do
			if typeof(value) == "string" then
				table.insert(texts, value)
			end
		end
		if object:IsA("StringValue") then
			table.insert(texts, object.Value)
		elseif object:IsA("TextLabel") then
			table.insert(texts, (object.Text:gsub("<.->", "")))
		end
		table.insert(names, object.Name)
	end

	scan(cage)
	local cageCat = cage:FindFirstChild("CageCat")
	if cageCat then
		scan(cageCat)
	end
	for _, desc in ipairs(cage:GetDescendants()) do
		if desc ~= cageCat then
			scan(desc)
		end
	end

	local catId, mutation = nil, nil
	for _, text in ipairs(texts) do
		local low = text:lower()
		catId = catId or catLookup[low]
		mutation = mutation or mutationLookup[low]
	end
	if not catId then
		for _, name in ipairs(names) do
			catId = catLookup[name:lower()]
			if catId then
				break
			end
		end
	end

	return catId, mutation or "Normal"
end

--==============================================================
--  RARITY & FILTER
--==============================================================

local RARITIES = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret" }

-- Samakan penulisan, misalnya "Mythical" dianggap "Mythic"
local function normalizeRarity(value)
	if typeof(value) == "table" then
		value = value.Name or value.DisplayName
	end
	if typeof(value) ~= "string" then
		return nil
	end
	local low = value:gsub("<.->", ""):lower():match("^%s*(.-)%s*$")
	if low == "" then
		return nil
	end
	return low == "mythical" and "mythic" or low
end

local function getRegistryRarity(catId)
	local info = catId and Registry and Registry.Cats[catId]
	if typeof(info) ~= "table" then
		return nil
	end
	return normalizeRarity(info.Rarity or info.rarity or info.Tier)
end

local function getCageRarity(cage)
	-- 1. Data cat di Registry game
	local rarity = getRegistryRarity((identifyCageCat(cage)))
	if rarity then
		return rarity
	end

	-- 2. Cadangan: attribute, value, atau teks di cage
	for _, object in ipairs({ cage, table.unpack(cage:GetDescendants()) }) do
		rarity = normalizeRarity(object:GetAttribute("Rarity"))
		if rarity then
			return rarity
		end
		if object:IsA("StringValue") and object.Name == "Rarity" then
			return normalizeRarity(object.Value)
		elseif object:IsA("TextLabel") then
			local text = normalizeRarity(object.Text)
			for _, name in ipairs(RARITIES) do
				if text == name:lower() then
					return text
				end
			end
		end
	end
	return nil
end

local function matchesFilter(cage)
	-- Jenis cage sesuai nama di workspace.Cages
	if State.CageFilter ~= "Semua" and cage.Name ~= State.CageFilter then
		return false
	end
	if State.RarityFilter == "Semua" then
		return true
	end
	return getCageRarity(cage) == normalizeRarity(State.RarityFilter)
end

-- Pilihan dropdown: daftar dasar + rarity lain yang ada di game
local function getRarityOptions()
	local start = os.clock()
	while not Registry and os.clock() - start < 3 do
		task.wait(0.1)
	end

	local options = { "Semua" }
	local seen = {}
	for _, name in ipairs(RARITIES) do
		table.insert(options, name)
		seen[name:lower()] = true
	end

	pcall(function()
		for _, info in pairs(Registry.Cats) do
			local raw = info.Rarity or info.rarity or info.Tier
			if typeof(raw) == "table" then
				raw = raw.Name or raw.DisplayName
			end
			local key = normalizeRarity(raw)
			if key and not seen[key] then
				seen[key] = true
				table.insert(options, raw)
			end
		end
	end)
	return options
end

local function isIndexed(cage)
	local index = replica and replica.Data.Index
	if not index then
		return false
	end
	local catId, mutation = identifyCageCat(cage)
	local found = index[mutation]
	return catId ~= nil and found ~= nil and found[catId] == true
end

local function printCageInfo()
	local folder = workspace:FindFirstChild("Cages")
	local lines = { "Data Index siap: " .. tostring(replica ~= nil) }

	for number, cage in ipairs(folder and folder:GetChildren() or {}) do
		if number > 5 then
			break
		end
		local catId, mutation = identifyCageCat(cage)
		table.insert(lines, ("== %s | cat: %s | mutasi: %s | rarity: %s"):format(
			cage.Name, tostring(catId), mutation, tostring(getCageRarity(cage))))
		local info = catId and Registry and Registry.Cats[catId]
		if typeof(info) == "table" then
			for key, value in pairs(info) do
				table.insert(lines, ("Registry.%s = %s"):format(tostring(key), tostring(value)))
			end
		end
		for _, object in ipairs({ cage, table.unpack(cage:GetDescendants()) }) do
			for key, value in pairs(object:GetAttributes()) do
				table.insert(lines, ("%s.%s = %s"):format(object.Name, key, tostring(value)))
			end
			if object:IsA("TextLabel") then
				table.insert(lines, object.Name .. " text = " .. object.Text)
			end
		end
	end

	local report = table.concat(lines, "\n")
	print(report)
	if typeof(setclipboard) == "function" then
		setclipboard(report)
	end
end

-- Return: prompt, part, adaCageYangKemahalan
local function getTargetCage(cash)
	local folder = workspace:FindFirstChild("Cages")
	if not folder then
		return nil, nil, false
	end

	local root = getRoot()
	local myPos = root and root.Position or Vector3.zero
	local bestPrompt, bestPart = nil, nil
	local bestDistance = math.huge
	local tooExpensive = false

	for _, cage in ipairs(folder:GetChildren()) do
		local prompt, part = findSavePrompt(cage)
		if prompt and prompt.Enabled and part and matchesFilter(cage)
			and not (State.SkipIndexed and isIndexed(cage)) then
			local cost = getCageHatchCost(cage)
			local distance = (part.Position - myPos).Magnitude

			if cash < cost then
				tooExpensive = true
			elseif distance < bestDistance then
				bestPrompt, bestPart, bestDistance = prompt, part, distance
			end
		end
	end

	return bestPrompt, bestPart, tooExpensive
end

local function triggerPrompt(prompt)
	pcall(function()
		if typeof(fireproximityprompt) == "function" then
			fireproximityprompt(prompt)
		else
			prompt:InputHoldBegin()
			task.wait(math.min(prompt.HoldDuration or 0.1, 0.25))
			prompt:InputHoldEnd()
		end
	end)
end

--==============================================================
--  CLAIM SLOT
--==============================================================

local function getSlotButtonBase(slot)
	local button = slot:FindFirstChild("Button")
	if not button then
		return getAnyPart(slot)
	end

	local base = button:FindFirstChild("Base")
	if base and base:IsA("BasePart") then
		return base
	end
	return button:FindFirstChildWhichIsA("BasePart", true)
end

local function claimSlots(plot, shouldTeleport)
	local slots = plot and plot:FindFirstChild("Slots")
	if not slots or not Remote.ClaimSlot then
		return
	end

	for _, slot in ipairs(slots:GetChildren()) do
		if slot:FindFirstChild("CatModel") then
			if shouldTeleport then
				local base = getSlotButtonBase(slot)
				if base then
					smartTeleport(base.CFrame + Vector3.new(0, 1.5, 0), 2)
				end
			end

			for _ = 1, math.max(1, State.ClaimBurstCount) do
				Remote.ClaimSlot:FireServer(slot)
			end

			if shouldTeleport then
				task.wait(State.ClaimDelay)
			end
		end
	end
end

--==============================================================
--  LOGIKA AUTO FARM
--==============================================================

local carryStartTime = nil
local lastPromptTime = 0
local collectingCash = false
local redCost = 0 -- harga hatch terakhir yang berwarna merah

local function isRed(color)
	return color.R > 0.6 and color.G < color.R * 0.6 and color.B < color.R * 0.6
end

-- Return: "ok" (boleh hatch), "merah" (cash kurang), atau nil (kartu belum tampil)
local function getPriceStatus()
	local gui = LocalPlayer:FindFirstChild("PlayerGui")
	local price = gui
	for _, name in ipairs({ "MainUI", "CatCard", "Cost", "Price" }) do
		price = price and price:FindFirstChild(name)
	end
	if not price then
		return nil
	end

	local object = price
	while object and object ~= gui do
		if object:IsA("GuiObject") and not object.Visible then
			return nil
		elseif object:IsA("ScreenGui") and not object.Enabled then
			return nil
		end
		object = object.Parent
	end

	-- Warna bisa dari TextColor3, UIGradient, atau tag <font> di RichText
	if isRed(price.TextColor3) then
		return "merah"
	end
	local gradient = price:FindFirstChildOfClass("UIGradient")
	if gradient and gradient.Enabled and isRed(gradient.Color.Keypoints[1].Value) then
		return "merah"
	end
	local hex = price.RichText and price.Text:match('color="#(%x%x%x%x%x%x)"')
	if hex and isRed(Color3.fromHex(hex)) then
		return "merah"
	end
	return "ok"
end

-- Ambil angka dari teks harga, contoh "$2.1K" jadi 2100
local function getCardPrice()
	local gui = LocalPlayer:FindFirstChild("PlayerGui")
	local price = gui
	for _, name in ipairs({ "MainUI", "CatCard", "Cost", "Price" }) do
		price = price and price:FindFirstChild(name)
	end
	if not price then
		return 0
	end

	local text = price.Text:gsub("<.->", ""):gsub(",", "")
	return parseCashText(text:match("[%d%.]+%s*[KMBTkmbt]?") or "") or 0
end

local discardCount = 0
local lastDiscardTime = 0
local forceCollect = false

local function countDiscard()
	-- Telur yang sama jangan terhitung dua kali kalau server lambat
	if os.clock() - lastDiscardTime < 1.5 then
		return
	end
	lastDiscardTime = os.clock()

	discardCount += 1
	if discardCount >= State.DiscardLimit then
		discardCount = 0
		forceCollect = true
	end
end

local function handleCarriedEgg(plot)
	carryStartTime = carryStartTime or os.clock()

	local incubatorCF = getIncubatorCFrame(plot)
	if incubatorCF then
		smartTeleport(incubatorCF + Vector3.new(0, 3, 0), 8)
	end

	-- Tunggu 0.5 detik supaya kartu dan warna harganya sempat ter-update
	local status = os.clock() - carryStartTime >= 0.5 and getPriceStatus() or nil

	if Remote.HatchEgg and status == "ok" then
		Remote.HatchEgg:FireServer()
	end

	local timedOut = os.clock() - carryStartTime >= State.DiscardTimeout
	if Remote.DiscardEgg and (status == "merah" or failedFlag or timedOut) then
		if status == "merah" then
			redCost = getCardPrice()
		end
		Remote.DiscardEgg:FireServer()
		countDiscard()
		carryStartTime = nil
		failedFlag = false
		collectingCash = true -- gagal hatch: auto collect sampai Target Cash
	end
end

local function handleCageAndCash(plot)
	local cash = getPlayerCash()
	local prompt, part, tooExpensive = getTargetCage(cash)

	-- Cash kurang buat hatch: kumpulkan sampai Target Cash
	if not prompt and tooExpensive then
		collectingCash = true
	-- Target Cash diutamakan; harga merah hanya dipakai kalau Target Cash = 0
	elseif collectingCash and cash >= (State.TargetCash > 0 and State.TargetCash or redCost) then
		collectingCash = false
		redCost = 0
	end

	-- Incubator penuh selalu diutamakan untuk collect
	if areIncubatorsFull(plot) then
		claimSlots(plot, true)
		return
	end

	-- Sedang lockpick, jangan pindah
	if State.ActiveToken then
		return
	end

	-- Masih ada incubator kosong: utamakan ambil cage, collect hanya kalau tidak ada cage
	if collectingCash and not prompt then
		claimSlots(plot, true)
		return
	end

	if part then
		smartTeleport(part.CFrame + Vector3.new(0, 3, 3), 7)
	end

	if prompt and os.clock() - lastPromptTime >= State.PromptDelay then
		lastPromptTime = os.clock()
		triggerPrompt(prompt)
	end
end

local function printCashInfo()
	local cash, source = getPlayerCash()
	local report = ("Cash terbaca: %s (%s) | Target: %s | Harga merah: %s | Mode collect: %s | Incubator penuh: %s"):format(
		tostring(cash), source or "lainnya", tostring(State.TargetCash), tostring(redCost),
		tostring(collectingCash), tostring(areIncubatorsFull(getPlot())))

	if replica then
		for key, value in pairs(replica.Data) do
			report = report .. "\n" .. tostring(key) .. " = " .. tostring(value)
		end
	end

	print(report)
	if typeof(setclipboard) == "function" then
		setclipboard(report)
	end
end

local function farmStep()
	if not State.AutoPlay then
		carryStartTime = nil
		failedFlag = false
		collectingCash = false
		redCost = 0
		discardCount = 0
		forceCollect = false
		return
	end

	local plot = getPlot()

	if getCarriedEgg() then
		handleCarriedEgg(plot)
		return
	end

	carryStartTime = nil
	failedFlag = false

	-- Sudah buang telur 3x: collect semua slot 1 putaran, lalu lanjut farm
	if forceCollect then
		claimSlots(plot, true)
		forceCollect = false
		return
	end

	local ready, readyCF = getReadyIncubator(plot)
	if ready and Remote.OpenIncubator then
		if readyCF then
			smartTeleport(readyCF + Vector3.new(0, 3, 0), 7)
		end
		Remote.OpenIncubator:FireServer(ready)
	else
		handleCageAndCash(plot)
	end
end

--==============================================================
--  EVENT LISTENER
--==============================================================

LogService.MessageOut:Connect(function(message)
	local msg = tostring(message):lower()
	for _, word in ipairs({ "cash", "money", "afford", "insufficient", "not enough", "fail" }) do
		if msg:find(word) then
			failedFlag = true
			break
		end
	end
end)

if Remote.Lockpick then
	Remote.Lockpick.OnClientEvent:Connect(function(action, token)
		if action == "Open" then
			State.ActiveToken = token
		elseif action == "Close" and token == State.ActiveToken then
			State.ActiveToken = nil
		end
	end)
end

--==============================================================
--  BACKGROUND LOOPS
--==============================================================

-- Lockpick: tekan PickButton saat Glow masuk segmen hijau
local RunService = game:GetService("RunService")

local function getLockpickUi()
	local gui = LocalPlayer:FindFirstChild("PlayerGui")
	local ui = gui and gui:FindFirstChild("LockpickUi")
	local root = ui and ui:FindFirstChild("Root")
	local panel = root and root:FindFirstChild("Panel")
	local dial = panel and panel:FindFirstChild("Dial")
	if not dial or not ui.Enabled or not root.Visible or not panel.Visible then
		return nil
	end
	return panel:FindFirstChild("PickButton"), dial:FindFirstChild("Spinner"), dial:FindFirstChild("Segments")
end

-- Posisi titik tengah objek relatif ke tengah parent (tanpa rotasi)
local function localOffset(object)
	local size = object.Parent.AbsoluteSize
	local x = object.Position.X.Scale * size.X + object.Position.X.Offset
		+ (0.5 - object.AnchorPoint.X) * object.AbsoluteSize.X - size.X / 2
	local y = object.Position.Y.Scale * size.Y + object.Position.Y.Offset
		+ (0.5 - object.AnchorPoint.Y) * object.AbsoluteSize.Y - size.Y / 2
	return Vector2.new(x, y)
end

-- Sudut searah jarum jam dari atas, plus setengah lebar segmen
local function angleOf(object)
	local offset = localOffset(object)
	if offset.Magnitude < 5 then
		return object.Rotation % 360, 0
	end
	local angle = math.deg(math.atan2(offset.X, -offset.Y))
	local half = math.deg(math.atan2(object.AbsoluteSize.X / 2, offset.Magnitude))
	return angle % 360, half
end

local function isGreen(object)
	local color, transparency
	if object:IsA("ImageLabel") then
		color, transparency = object.ImageColor3, object.ImageTransparency
	elseif object:IsA("GuiObject") then
		color, transparency = object.BackgroundColor3, object.BackgroundTransparency
	else
		return false
	end
	return object.Visible and transparency < 0.9 and color.G > color.R * 1.3 and color.G > color.B * 1.2
end

local function isOnGreen(spinner, segments)
	local glow = spinner:FindFirstChild("Glow")
	if not glow then
		return false
	end

	local offset = localOffset(glow)
	local glowAngle = spinner.Rotation + glow.Rotation
	if offset.Magnitude >= 5 then
		glowAngle = spinner.Rotation + math.deg(math.atan2(offset.X, -offset.Y))
	end

	for _, segment in ipairs(segments:GetDescendants()) do
		if isGreen(segment) then
			local angle, half = angleOf(segment)
			local difference = math.abs((glowAngle - angle + 180) % 360 - 180)
			if difference <= half + State.PickTolerance then
				return true
			end
		end
	end
	return false
end

-- Sembunyikan tombol Hatch pakai Robux
local function blockRobuxButton()
	local gui = LocalPlayer:FindFirstChild("PlayerGui")
	local node = gui
	for _, name in ipairs({ "MainUI", "CatCard", "Hatch", "Robux" }) do
		node = node and node:FindFirstChild(name)
	end
	if node and node:IsA("GuiObject") then
		node.Visible = false
		pcall(function()
			node.Interactable = false
		end)
	end
end

RunService.RenderStepped:Connect(blockRobuxButton)

local function pressButton(button)
	if typeof(firesignal) == "function" then
		firesignal(button.Activated)
	else
		blockRobuxButton() -- pastikan klik layar tidak kena tombol Robux
		local input = game:GetService("VirtualInputManager")
		local inset = game:GetService("GuiService"):GetGuiInset()
		local center = button.AbsolutePosition + button.AbsoluteSize / 2 + inset
		input:SendMouseButtonEvent(center.X, center.Y, 0, true, game, 0)
		input:SendMouseButtonEvent(center.X, center.Y, 0, false, game, 0)
	end
end

local wasOnGreen = false

RunService.RenderStepped:Connect(function()
	if not State.AutoPlay then
		return
	end
	local button, spinner, segments = getLockpickUi()
	if not (button and spinner and segments) then
		wasOnGreen = false
		return
	end

	local onGreen = isOnGreen(spinner, segments)
	if onGreen and not wasOnGreen then
		pressButton(button) -- sekali tiap masuk hijau
	end
	wasOnGreen = onGreen
end)

local function printLockpickInfo()
	local gui = LocalPlayer.PlayerGui:FindFirstChild("LockpickUi")
	local dial = gui and gui.Root.Panel.Dial
	local lines = { "Dial: " .. tostring(dial) }
	for _, object in ipairs(dial and dial:GetDescendants() or {}) do
		if object:IsA("GuiObject") then
			local color = object:IsA("ImageLabel") and object.ImageColor3 or object.BackgroundColor3
			table.insert(lines, ("%s [%s] rot=%.1f pos=%s size=%s warna=%s gambar=%s"):format(
				object:GetFullName():match("Dial%.(.+)$") or object.Name, object.ClassName, object.Rotation,
				tostring(object.Position), tostring(object.Size), tostring(color),
				object:IsA("ImageLabel") and object.Image or "-"))
		end
	end
	local report = table.concat(lines, "\n")
	print(report)
	if typeof(setclipboard) == "function" then
		setclipboard(report)
	end
end

-- Farm utama
startLoop(function() return 0.25 end, farmStep)

-- Buka incubator
startLoop(function() return State.IncubatorDelay end, function()
	if State.AutoPlay and Remote.OpenIncubator then
		local ready = getReadyIncubator(getPlot())
		if ready then
			Remote.OpenIncubator:FireServer(ready)
		end
	end
end)

-- Claim uang
startLoop(function() return State.ClaimDelay end, function()
	if State.AutoPlay then
		claimSlots(getPlot(), false)
	end
end)

-- Upgrade
local UPGRADES = {
	{ Key = "AutoMutationLuck",     Arg = "MutationLuck" },
	{ Key = "AutoUpgradeWalkSpeed", Arg = "WalkSpeed" },
	{ Key = "AutoHatchCost",        Arg = "HatchCost" },
	{ Key = "AutoOpenTime",         Arg = "OpenTime" },
}

startLoop(function() return State.UpgradeDelay end, function()
	-- Jangan belanja selagi lagi ngumpulin cash
	if collectingCash then
		return
	end

	if Remote.BuyUpgrade then
		for _, upgrade in ipairs(UPGRADES) do
			if State[upgrade.Key] then
				Remote.BuyUpgrade:FireServer(upgrade.Arg)
			end
		end
	end
	if State.AutoHatchAnywhere and Remote.BuyHatchAnywhere then
		Remote.BuyHatchAnywhere:FireServer()
	end
end)

-- WalkSpeed
startLoop(function() return 0.2 end, function()
	if State.AutoWalkSpeed then
		local char = LocalPlayer.Character
		local humanoid = char and char:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.WalkSpeed ~= State.WalkSpeed then
			humanoid.WalkSpeed = State.WalkSpeed
		end
	end
end)

--==============================================================
--  UI
--==============================================================

local Window = Rayfield:CreateWindow({
	Name = "Cat Cage & Hatch Hub",
	LoadingTitle = "Loading Hub...",
	LoadingSubtitle = "Rayfield Controller",
	ConfigurationSaving = { Enabled = false },
	KeySystem = false,
})

local MainTab = Window:CreateTab("Main Farm", 4483362458)
local UpgradeTab = Window:CreateTab("Upgrades", 4483362458)
local MiscTab = Window:CreateTab("Misc", 4483362458)

-- Helper UI: nilai awal otomatis diambil dari State
local function addToggle(tab, name, key)
	tab:CreateToggle({
		Name = name,
		CurrentValue = State[key],
		Callback = function(value)
			State[key] = value
		end,
	})
end

local function addSlider(tab, name, key, min, max, increment)
	tab:CreateSlider({
		Name = name,
		Range = { min, max },
		Increment = increment,
		CurrentValue = State[key],
		Callback = function(value)
			State[key] = value
		end,
	})
end

local function addInput(tab, name, placeholder, callback)
	tab:CreateInput({
		Name = name,
		PlaceholderText = placeholder,
		RemoveTextAfterFocusLost = false,
		Callback = callback,
	})
end

---------------- Main Farm ----------------

MainTab:CreateSection("Auto Farm")
-- 1 tombol: lockpick, ambil cage, hatch, discard, buka incubator, claim uang
addToggle(MainTab, "Auto Farm (Semua Fitur)", "AutoPlay")

local function addDropdown(tab, name, key, options)
	tab:CreateDropdown({
		Name = name,
		Options = options,
		CurrentOption = { State[key] },
		Callback = function(option)
			State[key] = type(option) == "table" and (option[1] or "Semua") or option
		end,
	})
end

addDropdown(MainTab, "Filter Jenis Cage", "CageFilter", { "Semua", "SmallCage", "MediumCage", "BigCage" })
addDropdown(MainTab, "Filter Rarity", "RarityFilter", getRarityOptions())

addToggle(MainTab, "Skip Cat yang Sudah di Index", "SkipIndexed")
MainTab:CreateButton({ Name = "Cek Info Cage (Debug)", Callback = printCageInfo })

MainTab:CreateSection("Pengaturan Cash")
addInput(MainTab, "Target Cash", "Contoh: 500M (0 = ikut harga merah)", function(text)
	State.TargetCash = parseCashText(text) or 0
end)

MainTab:CreateButton({ Name = "Cek Info Cash (Debug)", Callback = printCashInfo })

MainTab:CreateSection("Delay")
addSlider(MainTab, "Toleransi Lockpick (Derajat)", "PickTolerance", 0, 30, 1)
MainTab:CreateButton({ Name = "Cek Info Lockpick (Debug)", Callback = printLockpickInfo })
addSlider(MainTab, "Discard Timeout (Detik)", "DiscardTimeout", 1.0, 10.0, 0.5)
addSlider(MainTab, "Collect Setelah Buang Telur (x)", "DiscardLimit", 1, 10, 1)
addSlider(MainTab, "Open Incubator Delay (Detik)", "IncubatorDelay", 0.1, 2.0, 0.05)

---------------- Upgrades ----------------

UpgradeTab:CreateSection("Auto Upgrade")
addToggle(UpgradeTab, "Auto Mutation Luck", "AutoMutationLuck")
addToggle(UpgradeTab, "Auto Upgrade WalkSpeed", "AutoUpgradeWalkSpeed")
addToggle(UpgradeTab, "Auto Hatch Cost", "AutoHatchCost")
addToggle(UpgradeTab, "Auto Open Time", "AutoOpenTime")
addToggle(UpgradeTab, "Auto Buy Hatch Anywhere", "AutoHatchAnywhere")
addSlider(UpgradeTab, "Upgrade Delay (Detik)", "UpgradeDelay", 0.2, 5.0, 0.1)

---------------- Misc ----------------

MiscTab:CreateSection("Claim Money")
addSlider(MiscTab, "Burst Count", "ClaimBurstCount", 1, 8, 1)
addSlider(MiscTab, "Claim Delay (Detik)", "ClaimDelay", 0.1, 2.0, 0.05)

MiscTab:CreateSection("Player")
addToggle(MiscTab, "Custom WalkSpeed", "AutoWalkSpeed")
addSlider(MiscTab, "WalkSpeed", "WalkSpeed", 16, 200, 1)

Rayfield:Notify({
	Title = "Hub Loaded",
	Content = "Buffer cash aktif biar nggak bolak-balik tiap 1 cage.",
	Duration = 4,
})
