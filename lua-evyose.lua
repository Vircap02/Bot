local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")

local LocalPlayer = Players.LocalPlayer
local CoinRainDrops = ReplicatedStorage:WaitForChild("CoinRainDrops")

local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/Vircap02/Library/main/library.lua"))()

local AUTO_COLLECT = false
local TELEPORT_DELAY = 0.25
local runId = 0 -- mencegah loop ganda

local function getHRP()
	local char = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
	return char:WaitForChild("HumanoidRootPart", 5)
end

local function isReady(drop)
	if not drop.Parent or not drop:IsA("Vector3Value") then return false end
	if drop:GetAttribute("Taken") then return false end
	return workspace:GetServerTimeNow() >= (drop:GetAttribute("Land") or 0)
end

-- Anti Gameplay Paused
local function setPausedNotif(enabled)
	pcall(function()
		GuiService:SetGameplayPausedNotificationEnabled(enabled)
	end)
end

local function preload(pos)
	pcall(function()
		LocalPlayer:RequestStreamAroundAsync(pos, 2) -- muat area sebelum teleport
	end)
end

local function waitUnpaused()
	local start = os.clock()
	while LocalPlayer.GameplayPaused and os.clock() - start < 5 do
		task.wait(0.1)
	end
end

local function setAutoCollect(on)
	AUTO_COLLECT = on
	runId += 1
	setPausedNotif(not on)
	if not on then return end

	local myId = runId
	local function aktif()
		return AUTO_COLLECT and myId == runId
	end

	task.spawn(function()
		while aktif() do
			for _, drop in ipairs(CoinRainDrops:GetChildren()) do
				if not aktif() then break end

				if isReady(drop) then
					preload(drop.Value)
					waitUnpaused()

					local hrp = getHRP()
					if hrp and aktif() and isReady(drop) then
						hrp.CFrame = CFrame.new(drop.Value + Vector3.new(0, 3, 0))
						task.wait(TELEPORT_DELAY)
						waitUnpaused()
					end
				end
			end
			task.wait(0.2)
		end
	end)
end

-- UI
local Window = Library.new({judul = "Coin Rain", subjudul = "Auto Collect"})
local Tab = Window:Tab("Utama")

local slider = Tab:Slider("Jeda Teleport", 0.1, 1, TELEPORT_DELAY, function(v)
	TELEPORT_DELAY = v
end, " dtk", 0.05)
TELEPORT_DELAY = slider:Ambil() -- pakai nilai yang tersimpan

Tab:Saklar("Auto Collect", setAutoCollect, false)

Window:SaatTutup(function()
	setAutoCollect(false)
end)