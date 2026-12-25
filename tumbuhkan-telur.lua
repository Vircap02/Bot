getgenv().YonohubGuiSource = "https://raw.githubusercontent.com/Vircap02/Library/refs/heads/main/yonohub.lua"
local Rayfield = loadstring(game:HttpGet("https://raw.githubusercontent.com/Vircap02/Library/refs/heads/main/YonohubGui_RayfieldCompat.lua"))()

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer

local Buy = RS:WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services")
	:WaitForChild("ConveyorService"):WaitForChild("RF"):WaitForChild("Buy")
local Eggs = workspace:WaitForChild("ConveyorEggs")

local autoBuy = false
local autoRing, autoPen, autoReady, sellWhenFull = false, false, false, false
local delayBuy = 0.03
local reserve = 0
local selected = "Semua"
local lastTry = setmetatable({}, { __mode = "k" })

-- "$1.5K" / "1,200" -> angka
local SUFFIX = { [""] = 1, k = 1e3, m = 1e6, b = 1e9, t = 1e12, qa = 1e15, qi = 1e18 }
local function parseNumber(v)
	if type(v) == "number" then return v end
	if type(v) ~= "string" then return nil end
	local s = v:gsub("<.->", ""):gsub(",", ""):lower()
	local num, suf = s:match("(%d+%.?%d*)%s*(%a*)")
	if not num then return nil end
	return tonumber(num) * (SUFFIX[suf] or 1)
end

-- ===== FILTER BERBAYAR (ROBUX / GAMEPASS) =====
local PAID = { "robux", "r$", "\238\128\130", "gamepass", "game pass", "devproduct", "productid", "passid", "premium", "vip", "skip", "instant", "lewati" }

local function hasPaid(v)
	local s = tostring(v):lower()
	for _, k in ipairs(PAID) do
		if s:find(k, 1, true) then return true end
	end
	return false
end

local function isPaid(root)
	if not root then return false end
	local list = root:GetDescendants()
	table.insert(list, 1, root)
	for _, o in ipairs(list) do
		if o ~= root and o.Name == "SkipPrompt" then continue end -- sudah dimatikan terpisah
		if hasPaid(o.Name) then return true end
		for n, v in pairs(o:GetAttributes()) do
			if hasPaid(n) or hasPaid(v) then return true end
		end
		if o:IsA("ProximityPrompt") and (hasPaid(o.ActionText) or hasPaid(o.ObjectText)) then return true end
		if (o:IsA("TextLabel") or o:IsA("TextButton")) and hasPaid(o.Text) then return true end
		if o:IsA("StringValue") and hasPaid(o.Value) then return true end
	end
	return false
end

local function safeFire(prompt)
	if not prompt or not fireproximityprompt then return false end
	if isPaid(prompt) then
		warn("Diblokir (berbayar):", prompt:GetFullName())
		return false
	end
	fireproximityprompt(prompt)
	task.wait(prompt.HoldDuration + 0.1)
	return true
end
-- =============================================

-- Matikan SkipPrompt (skip berbayar). OpenPrompt tidak disentuh.
local function disableSkip(p)
	if p.Name ~= "SkipPrompt" or not p:IsA("ProximityPrompt") then return end
	p.Enabled = false
	p:GetPropertyChangedSignal("Enabled"):Connect(function()
		if p.Enabled then p.Enabled = false end
	end)
end
workspace.DescendantAdded:Connect(disableSkip)
for _, d in ipairs(workspace:GetDescendants()) do disableSkip(d) end

local function getCoins()
	local ok, obj = pcall(function()
		return player.PlayerGui.UI_Hud.Root.GameHud.Menu.Stage.Purse.Balance
	end)
	if not ok then return 0 end
	if obj:IsA("ValueBase") then return parseNumber(obj.Value) or 0 end
	if obj:IsA("TextLabel") or obj:IsA("TextButton") then return parseNumber(obj.Text) or 0 end
	for _, d in ipairs(obj:GetDescendants()) do
		if d:IsA("TextLabel") then
			local n = parseNumber(d.Text)
			if n then return n end
		end
	end
	return 0
end

local function getPrice(egg)
	local list = egg:GetDescendants()
	table.insert(list, 1, egg)
	-- 1) Attribute
	for _, obj in ipairs(list) do
		for name, value in pairs(obj:GetAttributes()) do
			local n = name:lower()
			if n:find("price") or n:find("cost") then
				local p = parseNumber(value)
				if p then return p end
			end
		end
	end
	-- 2) Value object / label harga
	for _, obj in ipairs(list) do
		local n = obj.Name:lower()
		local isPrice = n:find("price") or n:find("cost")
		if obj:IsA("ValueBase") and isPrice then
			local p = parseNumber(obj.Value)
			if p then return p end
		elseif obj:IsA("TextLabel") and (isPrice or obj.Text:find("%$")) then
			local p = parseNumber(obj.Text)
			if p then return p end
		end
	end
	return nil
end

local ignorePrice = false
local myPlot

local function getRoot()
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

local Plots = workspace:WaitForChild("Map"):WaitForChild("PlayerPlots")

local function isMine(v)
	return v == player or v == player.Name or v == player.UserId or v == tostring(player.UserId)
end

local function findPlot()
	for _, plot in ipairs(Plots:GetChildren()) do
		if plot.Name:find(player.Name, 1, true) or plot.Name:find(tostring(player.UserId), 1, true) then
			return plot
		end
		local list = plot:GetDescendants()
		table.insert(list, 1, plot)
		for _, obj in ipairs(list) do
			for _, value in pairs(obj:GetAttributes()) do
				if isMine(value) then return plot end
			end
			if obj:IsA("ValueBase") and isMine(obj.Value) then return plot end
			if obj:IsA("TextLabel") and (obj.Text:find(player.Name, 1, true) or obj.Text:find(player.DisplayName, 1, true)) then
				return plot
			end
		end
	end
end

local function partOf(obj)
	if obj:IsA("BasePart") then return obj end
	return obj:FindFirstChildWhichIsA("BasePart", true)
end

local function nearestPlot()
	local root = getRoot()
	local best, dist = nil, math.huge
	for _, plot in ipairs(Plots:GetChildren()) do
		local nest = plot:FindFirstChild("Nest")
		local part = nest and partOf(nest)
		if root and part then
			local d = (part.Position - root.Position).Magnitude
			if d < dist then best, dist = plot, d end
		end
	end
	return best
end

myPlot = findPlot()

local StartHold = RS.Packages.Knit.Services:WaitForChild("NestService"):WaitForChild("RF"):WaitForChild("StartHold")

local VIM = game:GetService("VirtualInputManager")
local clickCount = 1
local ringCFrame -- disimpan jika Ring menghilang

-- cegah dua fitur teleport bersamaan
local busy = false
local function lock()
	while busy do task.wait(0.1) end
	busy = true
end
local function unlock() busy = false end

-- catat tool baru (hasil pecahan), agar tidak salah pegang wajan
local known = setmetatable({}, { __mode = "k" })
local newTool
local function watch(bag)
	for _, t in ipairs(bag:GetChildren()) do known[t] = true end
	bag.ChildAdded:Connect(function(t)
		if t:IsA("Tool") and not known[t] then
			known[t] = true
			newTool = t
		end
	end)
end
watch(player:WaitForChild("Backpack"))
for _, t in ipairs(player.Character and player.Character:GetChildren() or {}) do known[t] = true end
player.ChildAdded:Connect(function(c)
	if c:IsA("Backpack") then watch(c) end
end)

local function plotFull()
	if not myPlot then return false end
	local used = myPlot:GetAttribute("SlotsUsed")
	local total = myPlot:GetAttribute("SlotsTotal")
	return used ~= nil and total ~= nil and used >= total
end

local visitedRing -- posisi Ring yang terakhir didatangi

local function ringPosition()
	local guide = workspace:FindFirstChild("TutorialGuide")
	local ring = guide and guide:FindFirstChild("Ring")
	local part = ring and partOf(ring)
	return part and part.Position
end

local function uiButtonAt(x, y)
	for _, gui in ipairs(player.PlayerGui:GetGuiObjectsAtPosition(x, y)) do
		if gui:IsA("GuiButton") then return true end
	end
	return false
end

local sellOne -- diisi di bagian jual

local function clickRing()
	-- kosongkan 1 slot dulu kalau kandang penuh
	if sellWhenFull and plotFull() and sellOne then sellOne() end

	local guide = workspace:FindFirstChild("TutorialGuide")
	local ring = guide and guide:FindFirstChild("Ring")
	local part = ring and partOf(ring)
	if part then ringCFrame = part.CFrame end

	local root = getRoot()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not root or not hum or not ringCFrame then
		warn("Ring tidak ditemukan")
		return
	end
	lock()

	if newTool and newTool.Parent == player.Backpack then
		hum:EquipTool(newTool)
		task.wait(0.1)
	end

	-- jalan kaki ke ring agar sentuhan terdeteksi
	local target = ringCFrame.Position
	root.CFrame = CFrame.new(target + Vector3.new(0, 3, 8))
	task.wait(0.1)
	hum:MoveTo(target)
	task.wait(0.6)

	-- klik
	local camera = workspace.CurrentCamera
	for _ = 1, clickCount do
		camera.CFrame = CFrame.lookAt(camera.CFrame.Position, target)
		task.wait()
		local pos = camera:WorldToViewportPoint(target)
		local screen = camera:WorldToScreenPoint(target)
		if uiButtonAt(screen.X, screen.Y) then
			warn("Klik dibatalkan: ada tombol UI di posisi Ring")
			break
		end
		local ok = pcall(function()
			VIM:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 0)
			task.wait(0.05)
			VIM:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 0)
		end)
		local tool = player.Character:FindFirstChildOfClass("Tool")
		if not ok and tool then tool:Activate() end
		task.wait(0.2)
	end
	unlock()
end

local function getNest()
	myPlot = (myPlot and myPlot.Parent) and myPlot or findPlot()
	return myPlot and myPlot:FindFirstChild("Nest")
end

local function nestEmpty()
	local nest = getNest()
	return nest ~= nil and nest:FindFirstChild("NestEgg") == nil
end

local function gotoNest(nest)
	local root = getRoot()
	local bedding = nest:FindFirstChild("Bedding")
	if root and bedding and (root.Position - bedding.Position).Magnitude > 8 then
		root.CFrame = bedding.CFrame + Vector3.new(0, 4, 0)
		task.wait(0.15)
	end
end

local pendingEgg -- telur yang sudah dibeli tapi belum ditaruh
local failCount = setmetatable({}, { __mode = "k" }) -- gagal ditaruh di Nest

local lastStage
local function stage(text)
	if text ~= lastStage then
		lastStage = text
		print("[AutoPlay]", text)
	end
end

local function findEggTool()
	local char, bag = player.Character, player.Backpack
	if pendingEgg and (failCount[pendingEgg] or 0) < 2 and (pendingEgg.Parent == char or pendingEgg.Parent == bag) then
		return pendingEgg
	end
	for _, container in ipairs({ char, bag }) do
		for _, t in ipairs(container:GetChildren()) do
			if t:IsA("Tool") and t.Name:lower():find("egg") and (failCount[t] or 0) < 2 then return t end
		end
	end
end

local function placeEgg()
	local nest = getNest()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not nest or not hum or not nestEmpty() then return end
	lock()
	gotoNest(nest)

	local tool = findEggTool()
	if tool and tool.Parent ~= player.Character then
		hum:EquipTool(tool)
		task.wait(0.1)
	end

	local bedding = nest:FindFirstChild("Bedding")
	local prompt = bedding and bedding:FindFirstChild("PlacePrompt")
	if prompt then safeFire(prompt) end

	for _ = 1, 30 do
		if not nestEmpty() then
			pendingEgg = nil
			break
		end
		task.wait(0.1)
	end
	local notEgg = false
	if nestEmpty() then
		warn("Belum tertaruh di Nest:", tool and tool.Name or "tidak ada tool")
		if tool then
			failCount[tool] = (failCount[tool] or 0) + 1
			notEgg = failCount[tool] >= 2
		end
	end
	unlock()

	-- 2x gagal: kemungkinan hewan, bawa ke kandang
	if notEgg then
		pendingEgg = nil
		newTool = tool
		stage("Item bukan telur, bawa ke kandang: " .. tool.Name)
		clickRing()
	end
end

-- Alur: telur di Nest -> tahan sampai netas -> klik Ring (kandang)
local function hatchEgg()
	if nestEmpty() then return end
	newTool = nil
	while autoBuy and not nestEmpty() do
		local nest = getNest()
		if not nest then return end
		lock()
		gotoNest(nest)
		local open = nest:FindFirstChild("OpenPrompt", true)
		if open and open.Enabled and not isPaid(open) then
			open:InputHoldBegin()
			local limit = os.clock() + open.HoldDuration + 0.3
			while os.clock() < limit and not nestEmpty() do task.wait(0.05) end
			open:InputHoldEnd()
		else
			local ok, err = pcall(function() return StartHold:InvokeServer() end)
			if not ok then warn("StartHold gagal:", err) end
		end
		unlock()
		task.wait(0.2)
	end

	if nestEmpty() then
		task.wait(0.3)
		if autoRing and newTool then clickRing() end
	end
end

local function buyEgg(egg)
	local root = getRoot()
	if not root or isPaid(egg) then return end
	lock()
	root.CFrame = egg:GetPivot() + Vector3.new(0, 3, 0)
	task.wait(0.1)

	newTool = nil
	local ok, result = pcall(function() return Buy:InvokeServer(egg) end)
	print("Remote:", egg.Name, ok, result)

	local prompt = egg:FindFirstChildWhichIsA("ProximityPrompt", true)
	if prompt and egg.Parent then safeFire(prompt) end

	task.wait(0.15)
	pendingEgg = newTool
	unlock()
	placeEgg()
	hatchEgg()
end

local Window = Rayfield:CreateWindow({
	Name = "Tumbuhkan Telur Mega",
	LoadingTitle = "VIRGOBOY",
	LoadingSubtitle = "Loading....",
	ConfigurationSaving = { Enabled = false },
})
local Tab = Window:CreateTab("Main")

Tab:CreateToggle({
	Name = "AUTO PLAY",
	CurrentValue = false,
	Callback = function(v)
		autoBuy, autoRing, autoPen, autoReady, sellWhenFull = v, v, v, v, v
	end,
})

Tab:CreateButton({
	Name = "Set Plot Saya (berdiri di plot)",
	Callback = function()
		myPlot = nearestPlot()
		Rayfield:Notify({ Title = "Plot", Content = myPlot and myPlot.Name or "Tidak ditemukan", Duration = 4 })
	end,
})

task.spawn(function()
	while task.wait(delayBuy) do
		local coins = getCoins()
		if not autoBuy then continue end
		local ringPos = ringPosition()
		if not ringPos then
			visitedRing = nil
		elseif not visitedRing or (ringPos - visitedRing).Magnitude > 5 then
			stage("Ke Ring")
			clickRing() -- sekali per posisi Ring, lalu lanjut
			visitedRing = ringPos
			task.wait(0.2)
			continue
		end
		if not nestEmpty() then
			stage("Pecahkan telur")
			hatchEgg() -- Nest masih terisi (atau plot belum ketemu), jangan beli
			continue
		end
		if findEggTool() then
			stage("Taruh telur")
			placeEgg() -- taruh telur yang sudah ada dulu
			hatchEgg()
			continue
		end

		if sellWhenFull and plotFull() then sellOne() end

		stage("Cari telur untuk dibeli, koin " .. tostring(coins))
		-- urutkan dari yang termurah
		local list, prices = Eggs:GetChildren(), {}
		for _, e in ipairs(list) do prices[e] = getPrice(e) or math.huge end
		table.sort(list, function(a, b) return prices[a] < prices[b] end)

		for _, egg in ipairs(list) do
			if isPaid(egg) then continue end
			if selected ~= "Semua" and egg.Name ~= selected then continue end
			if lastTry[egg] and os.clock() - lastTry[egg] < 1 then continue end

			local price = getPrice(egg)
			if (price and coins - price >= reserve) or (not price and ignorePrice) then
				lastTry[egg] = os.clock()
				buyEgg(egg)
				break -- cek ulang koin sebelum beli lagi
			end
		end
	end
end)

-- Beli Pen
local BuyPen = RS.Packages.Knit.Services:WaitForChild("EconomyService"):WaitForChild("RF"):WaitForChild("BuyPen")

local function buyPen()
	local ok, result = pcall(function() return BuyPen:InvokeServer() end)
	print("BuyPen:", ok, result)
end

task.spawn(function()
	while task.wait(5) do
		if autoPen then buyPen() end
	end
end)

-- Deteksi prompt saat menaruh manual
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt)
	print("Prompt dipakai:", prompt:GetFullName(), prompt.ActionText)
end)

-- Auto ambil hewan yang siap (ReadyGlow)
local function collectReady()
	myPlot = (myPlot and myPlot.Parent) and myPlot or findPlot()
	local creatures = myPlot and myPlot:FindFirstChild("Creatures")
	if not creatures or not fireproximityprompt then return end

	for _, creature in ipairs(creatures:GetChildren()) do
		local glow = creature:FindFirstChild("ReadyGlow", true)
		local root = getRoot()
		if glow and root then
			local prompt = glow:FindFirstChildWhichIsA("ProximityPrompt", true)
				or (glow.Parent and glow.Parent:FindFirstChildWhichIsA("ProximityPrompt", true))
				or creature:FindFirstChildWhichIsA("ProximityPrompt", true)
			local text = prompt and (prompt.Name .. " " .. prompt.ActionText):lower() or ""
			if text:find("sell") or text:find("jual") then
				-- jangan jual dari fitur ambil hewan
			elseif prompt then
				lock()
				local back = root.CFrame
				root.CFrame = creature:GetPivot() + Vector3.new(0, 3, 0)
				task.wait(0.1)
				safeFire(prompt)
				root.CFrame = back
				unlock()
			else
				warn("Prompt tidak ditemukan:", glow:GetFullName())
			end
		end
	end
end

task.spawn(function()
	while task.wait(0.3) do
		if autoReady then collectReady() end
	end
end)

-- Jual dari folder Creatures saat penuh (hanya prompt sell/jual yang gratis)
local function sellPrompt(creature)
	for _, obj in ipairs(creature:GetDescendants()) do
		if obj:IsA("ProximityPrompt") and obj.Enabled then
			local text = (obj.Name .. " " .. obj.ActionText):lower()
			if (text:find("sell") or text:find("jual")) and not isPaid(obj) then
				return obj
			end
		end
	end
end

function sellOne()
	myPlot = (myPlot and myPlot.Parent) and myPlot or findPlot()
	if not plotFull() or not fireproximityprompt then return end

	for _, creature in ipairs(myPlot.Creatures:GetChildren()) do
		local root = getRoot()
		if not root then return end
		lock()
		local back = root.CFrame
		root.CFrame = creature:GetPivot() + Vector3.new(0, 3, 0)
		task.wait(0.15) -- tunggu prompt muncul
		local prompt = sellPrompt(creature)
		if prompt then
			print("Jual:", creature.Name, prompt.ActionText)
			safeFire(prompt)
		end
		root.CFrame = back
		unlock()
		if prompt then return end -- satu per satu
	end
end

task.spawn(function()
	while task.wait(0.3) do
		if sellWhenFull then sellOne() end
	end
end)
