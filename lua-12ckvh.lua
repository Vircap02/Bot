-- LocalScript / executor. UI: YonohubGui (Rayfield compat). RightShift = buka/tutup menu
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local LP = game:GetService("Players").LocalPlayer

-- Matikan loop & UI dari eksekusi sebelumnya
_G.AutoFarm = false
_G.AutoFarmRun = (_G.AutoFarmRun or 0) + 1
local run = _G.AutoFarmRun
if _G.AutoFarmUI then pcall(function() _G.AutoFarmUI:Destroy() end) end

getgenv().YonohubGuiSource = "https://raw.githubusercontent.com/Vircap02/Library/refs/heads/main/yonohub.lua"
local Rayfield = loadstring(game:HttpGet("https://raw.githubusercontent.com/Vircap02/Library/refs/heads/main/YonohubGui_RayfieldCompat.lua"))()
_G.AutoFarmUI = Rayfield

local DEFAULT_POS = Vector3.new(7.00, 4.28, -72.75)
local FALLBACK_FLIGHT = 8   -- dipakai jika durasi terbang gagal dihitung

local function facingZ(pos)
	return CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1))
end

local cfg = {
	castCF = facingZ(DEFAULT_POS),
	meter = 0.95,       -- kekuatan lempar (0-1)
	hitAt = 0.9,        -- pukul saat bar >= nilai ini
	autoPlace = true,
	autoSell = true,    -- jual pet yang tidak muat
	keep = "",          -- nama yang tidak dijual, pisah koma
}

local Services = RS:WaitForChild("Packages"):WaitForChild("Knit"):WaitForChild("Services")
local SeaConfig = require(RS.Shared.SeaConfig)
local Period = require(RS.Shared.BattleFxConfig).Meter.period

local lines, logBox = {}, nil
local function log(...)
	print("[AF]", ...)
	local parts = table.pack(...)
	for i = 1, parts.n do parts[i] = tostring(parts[i]) end
	table.insert(lines, table.concat(parts, " ", 1, parts.n))
	if #lines > 12 then table.remove(lines, 1) end
	if logBox then logBox:Set({ Title = "Log", Content = table.concat(lines, "\n") }) end
end

local statusLabel
local function status(text)
	log(text)
	if statusLabel then statusLabel:Set("Status: " .. text) end
end

local function notify(text)
	Rayfield:Notify({ Title = "Auto Farm", Content = text, Duration = 4 })
end

local function active()
	return _G.AutoFarm and run == _G.AutoFarmRun
end

local function call(service, name, ...)
	local rf = Services[service].RF:WaitForChild(name, 5)
	if not rf then log("Remote tidak ada:", service, name) return nil end
	local ok, res = pcall(rf.InvokeServer, rf, ...)
	if not ok then log("ERROR", name, res) return nil end
	return res
end

local function teleport(cf)
	local char = LP.Character or LP.CharacterAdded:Wait()
	local root = char:WaitForChild("HumanoidRootPart")
	root.Anchored = false
	root.AssemblyLinearVelocity = Vector3.zero
	char:PivotTo(cf)
end

local function flightInfo(meter)
	local ok, duration, buttons = pcall(function()
		local Data = require(RS.Controllers.UI.UI_RootController)
		local power = Data:Data("Power"):Peek() or 0
		local boost = (Data:Data("LuckBoosts"):Peek() or 0) > 0 and SeaConfig.Cast.LuckBoostStuds or 0
		local n = SeaConfig.CastButtons(power, SeaConfig.MeterBonus(meter), boost)
		return SeaConfig.FlightTime(n), n
	end)
	if ok then return duration, buttons end
	return FALLBACK_FLIGHT, 0
end

local function tap(castId, i)
	local s = Services.CastService
	local re = s:FindFirstChild("RE") and s.RE:FindFirstChild("Tap")
	if re then
		re:FireServer(castId, i)
	elseif s.RF:FindFirstChild("Tap") then
		task.spawn(call, "CastService", "Tap", castId, i)
	end
end

local function cast()
	log("panggil Throwing")
	call("CastService", "Throwing")
	task.wait(1.5)
	local meter = cfg.meter
	log("panggil Begin")
	local data = call("CastService", "Begin", meter)
	log("Begin:", data and data.Id or "GAGAL (nil/false)")
	if not data then return nil end

	log("hitung durasi terbang")
	local duration, buttons
	local thread = task.spawn(function() duration, buttons = flightInfo(meter) end)
	local waitStart = os.clock()
	while not duration and os.clock() - waitStart < 3 do task.wait(0.1) end
	if not duration then
		pcall(task.cancel, thread)
		duration, buttons = FALLBACK_FLIGHT, 0
		log("hitung durasi macet, pakai cadangan")
	end
	log("tombol:", buttons, "durasi:", duration)
	local start = os.clock()
	for i = 1, buttons do
		local at = duration * i / (buttons + 1) - 0.1
		task.wait(math.max(0, at - (os.clock() - start)))
		tap(data.Id, i)
	end
	task.wait(math.max(0, duration - (os.clock() - start)) + 0.3)

	log("panggil Finish")
	local res = call("CastService", "Finish", data.Id)
	local tries = 0
	while not (res and res.Battle) and tries < 30 and active() do
		tries += 1
		log("Finish belum berhasil, coba lagi", tries, res)
		task.wait(1.5)
		res = call("CastService", "Finish", data.Id)
	end
	log("Finish:", res, "Battle:", res and res.Battle)
	return res
end

local function meterPower(w)
	local t = math.max(0, workspace:GetServerTimeNow() - w.openedAt + w.phase)
	return 1 - math.abs(t / Period % 1 * 2 - 1)
end

local function fight(battle)
	local limit = os.clock() + 180
	while active() and os.clock() < limit do
		local window = call("BattleService", "OpenStrikeWindow", battle.Id)
		if not window then log("OpenStrikeWindow kosong") task.wait(0.3) continue end

		task.wait(0.4)
		local timeout = os.clock() + 5
		while meterPower(window) < cfg.hitAt and os.clock() < timeout do
			RunService.Heartbeat:Wait()
		end

		local res = call("BattleService", "Hit", battle.Id, window.windowId,
			workspace:GetServerTimeNow(), meterPower(window))

		log("Hit:", res, res and res.catch, res and res.lost, res and res.ultPending)

		if res and res.ultPending then
			local windows = res.windows or {}
			log("ULT:", #windows, "tombol")
			for i, w in windows do
				-- w[1] = waktu muncul sejak t0, w[2] = lama tampil
				local at = res.t0 + w[1] + math.min(0.25, w[2] / 2)
				while active() and workspace:GetServerTimeNow() < at do
					RunService.Heartbeat:Wait()
				end
				if not active() then break end
				task.spawn(call, "BattleService", "UltTap", battle.Id, i)
			end
			task.wait(0.4)
			res = nil
			for _ = 1, 40 do
				task.wait(0.25)
				res = call("BattleService", "UltFinish", battle.Id)
				if res then break end
			end
		end

		if res then
			if res.catch then log("MENANG") return true end
			if res.lost then log("KALAH") return false end
		end
		task.wait(1)
	end
	call("BattleService", "Flee", battle.Id)
	return false
end

local function myPlot()
	for _, plot in CollectionService:GetTagged("Plot") do
		if plot:GetAttribute("Index") == LP:GetAttribute("Plot") then
			return plot
		end
	end
end

local function isKept(tool)
	local name = string.lower(tool.Name)
	for word in string.gmatch(string.lower(cfg.keep), "[^,]+") do
		word = string.match(word, "^%s*(.-)%s*$")
		if word ~= "" and string.find(name, word, 1, true) then return true end
	end
	return false
end

local function sellFrom(tools, first)
	for i = first, #tools do
		local tool = tools[i]
		if not cfg.autoSell then break end
		if not tool.Parent then continue end
		if isKept(tool) then log("disimpan:", tool.Name) continue end

		local humanoid = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then humanoid:UnequipTools() end
		local res = call("LagoonService", "Sell", tostring(tool:GetAttribute("PetUid")))
		log("jual:", tool.Name, res)
		task.wait(0.5)
	end
end

local function petTools()
	local tools = {}
	for _, container in {LP.Backpack, LP.Character} do
		for _, item in container:GetChildren() do
			if item:IsA("Tool") and item:GetAttribute("PetUid") then
				table.insert(tools, item)
			end
		end
	end
	return tools
end

local function releaseBestThenSell()
	local rf = Services.LagoonService.RF:FindFirstChild("ReleaseBest")
	if not rf then log("ReleaseBest tidak ada, batal jual") return end

	local ok, res = pcall(rf.InvokeServer, rf)
	log("ReleaseBest:", ok, res)
	if not ok then return end -- jangan jual kalau gagal

	task.wait(1.5) -- tunggu isi tas diperbarui
	sellFrom(petTools(), 1)
end

local function placePets()
	local plot = myPlot()
	local center = plot and plot:GetAttribute("LagoonCenter")
	if not center then notify("Plot/lagoon tidak ditemukan") return end

	teleport(facingZ(center + Vector3.new(0, 6, 0)))
	task.wait(1)

	-- coba upgrade aquarium dulu (server menolak kalau belum bisa)
	log("UpgradeAquarium:", call("LagoonService", "UpgradeAquarium"))
	task.wait(1)

	local tools = petTools()

	for _, tool in tools do
		local humanoid = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
		if not humanoid then break end
		humanoid:EquipTool(tool)
		task.wait(0.5)
		if call("LagoonService", "Release", tool:GetAttribute("PetUid"), center) == false then
			notify("Gagal menaruh pet (aquarium mungkin penuh)")
			if cfg.autoSell then releaseBestThenSell() end
			break
		end
		task.wait(0.5)
	end
end

local function resetView()
	local char = LP.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	humanoid:UnequipTools()
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	camera.CameraSubject = humanoid
	teleport(cfg.castCF)
	log("tampilan direset")
end

local function farmOnce()
	status("teleport")
	teleport(cfg.castCF)
	task.wait(1.5)
	if not active() then return end

	status("melempar")
	local result = cast()
	if result and result.Battle then
		status("bertarung")
		if fight(result.Battle) then
			task.wait(2)
			if cfg.autoPlace then
				status("menaruh pet")
				placePets()
			end
		end
		task.wait(1)
		resetView()
	else
		warn("Cast gagal, ulangi")
	end
	task.wait(2)
end

-- ===== UI =====
local busy = false

local Window = Rayfield:CreateWindow({
	Name = "PUNCH FOR SHARK",
	LoadingTitle = "PUNCH FOR SHARK",
	LoadingSubtitle = "Loading....",
	ConfigurationSaving = { Enabled = false },
	KeySystem = false,
})

local Main = Window:CreateTab("Main")
statusLabel = Main:CreateLabel("Status: berhenti")

Main:CreateToggle({
	Name = "AUTO PLAY",
	CurrentValue = false,
	Callback = function(value)
		_G.AutoFarm = value
	end,
})

local rankLabel = Main:CreateLabel("Rank: -")

local function readRank()
	local node = LP:FindFirstChild("PlayerGui")
	for part in string.gmatch("UI_Windows.Root.LimitedUGC.Stage.Window.Leaderboard.YourRank", "[^.]+") do
		node = node and node:FindFirstChild(part)
	end
	if not node then return nil end

	local objects = node:GetDescendants()
	table.insert(objects, 1, node)
	local texts = {}
	for _, obj in objects do
		if (obj:IsA("TextLabel") or obj:IsA("TextButton")) and obj.Text ~= "" then
			local clean = string.gsub(obj.Text, "<[^>]+>", "") -- buang tag RichText
			table.insert(texts, clean)
		end
	end
	return #texts > 0 and table.concat(texts, " | ") or nil
end

task.spawn(function()
	local last
	while run == _G.AutoFarmRun do
		last = readRank() or last
		rankLabel:Set("Rank: " .. (last or "buka jendela Limited UGC dulu"))
		task.wait(2)
	end
end)

-- Satu loop saja, jadi toggle on/off cepat tidak bikin loop dobel
task.spawn(function()
	while run == _G.AutoFarmRun do
		if _G.AutoFarm and not busy then
			busy = true
			local ok, err = pcall(farmOnce)
			if not ok then
				log("ERROR", err)
				task.wait(2)
			end
			busy = false
			if not _G.AutoFarm then status("berhenti") end
		end
		task.wait(0.2)
	end
end)