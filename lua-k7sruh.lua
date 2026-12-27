local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/Vircap02/Library/refs/heads/main/library.lua"))()

local Window = Library.new({
	judul = "HeyYa Hub",
	subjudul = "v1.3",
	profil = true,
	fps = true,
})

local player = Players.LocalPlayer
local heyYaRemote = ReplicatedStorage:WaitForChild("Stand_Remotes_Folder"):WaitForChild("HeyYa_Remote")

local autoAttackEnabled = false
local followBehindEnabled = false
local attackDelay = 0.15
local followDistance = 3.5
local COMBAT_DURATION = 15

local actions = {
	"Action_Uppercut",
	"Action_Stand_Unsummon",
	"Action_HeyYa_Passive",
	"Action_Stand_M1",
}

local function getCombatInfo()
	local lastCombat = player:GetAttribute("LastCombatTime")
	if typeof(lastCombat) == "number" then
		local elapsed = os.clock() - lastCombat
		if elapsed <= COMBAT_DURATION then
			local remaining = math.max(0, math.floor((COMBAT_DURATION - elapsed) * 10) / 10)
			return true, string.format("%.1fs", remaining)
		end
	end
	return false, "0.0s"
end

local function getNearestTarget(hrp)
	local npcFolder = workspace:FindFirstChild("Attackable_NPC_Folder")
	if not npcFolder then
		return nil
	end

	local nearestRoot = nil
	local shortestDist = math.huge

	for _, npc in ipairs(npcFolder:GetChildren()) do
		if npc:IsA("Model") and npc ~= player.Character then
			local humanoid = npc:FindFirstChildOfClass("Humanoid")
			local targetRoot = npc:FindFirstChild("HumanoidRootPart")
			if humanoid and targetRoot and humanoid.Health > 0 then
				local dist = (targetRoot.Position - hrp.Position).Magnitude
				if dist < shortestDist then
					shortestDist = dist
					nearestRoot = targetRoot
				end
			end
		end
	end

	return nearestRoot
end

local function getTargetCFrame(obj)
	if not obj then
		return nil
	end
	if obj:IsA("BasePart") then
		return obj.CFrame
	end
	if obj:IsA("Model") then
		if obj.PrimaryPart then
			return obj.PrimaryPart.CFrame
		end
		local part = obj:FindFirstChildWhichIsA("BasePart", true)
		if part then
			return part.CFrame
		end
		return obj:GetPivot()
	end
	return nil
end

-- ===== TAB 1: UTAMA =====
local Utama = Window:Tab("Utama")

Utama:Bagian("Combat Status")
local combatStatus = Utama:Status("Combat Log", {
	{ "Status", "Aman" },
	{ "Sisa Waktu", "0.0s" },
})

Utama:Bagian("Target & Teleport")
Utama:Saklar("Nempel Belakang Musuh", function(aktif)
	followBehindEnabled = aktif
	Window:Notif(aktif and "Nempel belakang musuh: ON" or "Nempel belakang musuh: OFF", 2, aktif and "sukses" or "peringatan")
end, false)

Utama:Slider("Jarak Belakang", 2, 10, 3.5, function(nilai)
	followDistance = nilai
end, " stud", 0.5)

Utama:Tombol("Lewatin Labirin", function()
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		Window:Notif("Karakter tidak ditemukan", 2, "bahaya")
		return
	end

	local labyrinthMap = workspace:FindFirstChild("Labrynth_Map")
	local leversGates = labyrinthMap and labyrinthMap:FindFirstChild("Levers_Gates")
	local leverModel3 = leversGates and leversGates:FindFirstChild("Lever_Model3")

	local targetCF = getTargetCFrame(leverModel3)
	if targetCF then
		hrp.CFrame = targetCF * CFrame.new(0, 3, 3)

		local prompt = leverModel3:FindFirstChildWhichIsA("ProximityPrompt", true)
		if prompt then
			fireproximityprompt(prompt)
		end

		Window:Notif("Berhasil teleport ke Lever_Model3", 2, "sukses")
	else
		Window:Notif("Lever_Model3 tidak ditemukan!", 3, "peringatan")
	end
end)

Utama:Tombol("Teleport ke Snowman NPC", function()
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		Window:Notif("Karakter tidak ditemukan", 2, "bahaya")
		return
	end

	local mapFolder = workspace:FindFirstChild("A Bizarre Town Map Folder CREDITS TO REALDORG")
	local christmasDecor = mapFolder and mapFolder:FindFirstChild("Christmas_Decorations")
	local tpFolder = christmasDecor and christmasDecor:FindFirstChild("Christmas_Teleport")
	local snowman = tpFolder and tpFolder:FindFirstChild("Snowman_NPC")

	local targetCF = getTargetCFrame(snowman)
	if targetCF then
		hrp.CFrame = targetCF * CFrame.new(0, 3, 4)
		Window:Notif("Berhasil teleport ke Snowman NPC", 2, "sukses")
	else
		Window:Notif("Snowman_NPC tidak ditemukan!", 3, "peringatan")
	end
end)

Utama:Bagian("Auto Attack")
Utama:Saklar("Auto Attack (HeyYa)", function(aktif)
	autoAttackEnabled = aktif
	if aktif then
		Window:Notif("Auto Attack aktif", 2, "sukses")
		task.spawn(function()
			while autoAttackEnabled do
				for _, actionName in ipairs(actions) do
					if not autoAttackEnabled then
						break
					end
					heyYaRemote:FireServer(actionName)
					task.wait(attackDelay)
				end
			end
		end)
	else
		Window:Notif("Auto Attack dimatikan", 2, "peringatan")
	end
end, false)

Utama:Slider("Jeda Aksi", 0.05, 1, 0.15, function(nilai)
	attackDelay = nilai
end, "s", 0.05)

-- Loop utama: nempel belakang musuh & update status combat
local lastUiUpdate = 0
local mainConn = RunService.Heartbeat:Connect(function()
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")

	if followBehindEnabled and hrp then
		local targetRoot = getNearestTarget(hrp)
		if targetRoot then
			local behindPos = (targetRoot.CFrame * CFrame.new(0, 0, followDistance)).Position
			hrp.CFrame = CFrame.lookAt(behindPos, targetRoot.Position)
		end
	end

	local now = os.clock()
	if now - lastUiUpdate >= 0.1 then
		lastUiUpdate = now
		local inCombat, remainingText = getCombatInfo()
		combatStatus:Set({
			{ "Status", inCombat and "IN COMBAT" or "Aman" },
			{ "Sisa Waktu", remainingText },
		})
	end
end)

Window:SaatTutup(function()
	autoAttackEnabled = false
	followBehindEnabled = false
	if mainConn then
		mainConn:Disconnect()
	end
end)