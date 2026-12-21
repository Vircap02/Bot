local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer

local Library = loadstring(game:HttpGet(
	"https://raw.githubusercontent.com/Infected01/azul-ui-example-by-arod/refs/heads/main/by%20EgiXploit.lua"
))()

Library:SetTheme("Crimson")
local Window = Library:CreateWindow("Free UGC Game", "shield")

local FarmFolder = Window:CreateFolder("Combat & Farm", "crosshair")

local autoClick = false
local collectCoins = false
local activeCoinTween = nil

local function fireClickDetector()
	local clicker = Workspace:FindFirstChild("Clicker")
	local button = clicker and clicker:FindFirstChild("Button")
	local detector = button and button:FindFirstChildWhichIsA("ClickDetector")
	if detector and typeof(fireclickdetector) == "function" then
		pcall(fireclickdetector, detector, 0)
	end
end

local function getFinishTarget(difficulty)
	local obbies = Workspace:FindFirstChild("Obbies")
	local folder = obbies and obbies:FindFirstChild(difficulty)
	local finish = folder and folder:FindFirstChild("FinishBlock")
	if not finish then
		return nil
	end
	if finish:IsA("BasePart") then
		return finish.CFrame + Vector3.new(0, (finish.Size.Y / 2) + 3, 0), finish
	end
	if finish:IsA("Model") then
		local pivot = finish:GetPivot()
		return pivot + Vector3.new(0, 3, 0), finish:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function claimObbyFinish(difficulty)
	local targetCFrame, part = getFinishTarget(difficulty)
	if not targetCFrame then
		if typeof(Library.Notify) == "function" then
			pcall(function()
				Library:Notify("Obby", difficulty .. " FinishBlock not found", 3)
			end)
		end
		return
	end

	local character = LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		local origin = root.CFrame
		pcall(function()
			root.CFrame = targetCFrame
		end)
		if part and part:IsA("BasePart") and typeof(firetouchinterest) == "function" then
			pcall(function()
				firetouchinterest(root, part, 0)
				task.wait(0.05)
				firetouchinterest(root, part, 1)
			end)
		end
		task.wait(0.25)
		pcall(function()
			root.CFrame = origin
		end)
	end
end

local function getCoinPart(obj)
	if not obj or not obj.Parent then
		return nil
	end
	if obj:IsA("BasePart") then
		return obj
	end
	if obj:IsA("Model") then
		return obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
	end
	return obj:FindFirstChildWhichIsA("BasePart", true)
end

local function getNextCoin()
	local folder = Workspace:FindFirstChild("CoinDrops")
	if not folder then
		return nil
	end

	local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	local closestPart = nil
	local closestDist = math.huge

	for _, obj in ipairs(folder:GetChildren()) do
		if obj.Name == "BigCoin" or obj.Name == "Coin" then
			local part = getCoinPart(obj)
			if part then
				local dist = root and (part.Position - root.Position).Magnitude or 0
				if dist < closestDist then
					closestDist = dist
					closestPart = part
				end
			end
		end
	end

	return closestPart
end

local function tweenToCoin(part)
	local character = LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not part or not part.Parent then
		return
	end

	local distance = (part.Position - root.Position).Magnitude
	local duration = math.clamp(distance / 32, 0.28, 2.2)
	local targetCFrame = CFrame.new(part.Position + Vector3.new(0, 1.5, 0))

	local tween = TweenService:Create(
		root,
		TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
		{ CFrame = targetCFrame }
	)

	activeCoinTween = tween
	local finished = false
	tween.Completed:Connect(function()
		finished = true
	end)

	tween:Play()

	while collectCoins and not finished and part.Parent do
		task.wait(0.05)
	end

	if not finished then
		tween:Cancel()
	end

	if activeCoinTween == tween then
		activeCoinTween = nil
	end
end

FarmFolder:Toggle("Auto Click", false, function(v)
	autoClick = v
	if autoClick then
		task.spawn(function()
			while autoClick do
				fireClickDetector()
				task.wait(0.1)
			end
		end)
	end
end, "mouse-pointer")

FarmFolder:Toggle("Collect Coins", false, function(v)
	collectCoins = v
	if not collectCoins then
		if activeCoinTween then
			activeCoinTween:Cancel()
			activeCoinTween = nil
		end
		return
	end

	task.spawn(function()
		while collectCoins do
			local coinPart = getNextCoin()
			if coinPart then
				tweenToCoin(coinPart)
				task.wait(0.22)
			else
				task.wait(0.45)
			end
		end
	end)
end, "coins")

FarmFolder:Button("Easy Obby", function()
	claimObbyFinish("Easy")
end, "flag")

FarmFolder:Button("Normal Obby", function()
	claimObbyFinish("Normal")
end, "flag")

FarmFolder:Button("Hard Obby", function()
	claimObbyFinish("Hard")
end, "flag")

local CreditsFolder = Window:CreateFolder("Credits", "info")

local function copyToClipboard(label, link)
	local copied = false
	if typeof(setclipboard) == "function" then
		copied = pcall(setclipboard, link)
	elseif typeof(toclipboard) == "function" then
		copied = pcall(toclipboard, link)
	end

	if typeof(Library.Notify) == "function" then
		pcall(function()
			Library:Notify(
				"Credits",
				copied and ("Copied " .. label .. " link!") or ("Clipboard not supported: " .. link),
				3
			)
		end)
	end
end

CreditsFolder:Label("Creator: Nearby1x")

CreditsFolder:Button("Copy YouTube (@Nearby1x)", function()
	copyToClipboard("YouTube", "https://www.youtube.com/@Nearby1x")
end, "youtube")

CreditsFolder:Button("Copy WhatsApp Channel", function()
	copyToClipboard("WhatsApp Channel", "https://whatsapp.com/channel/0029VbEFxvi7tkjArcdCHv0U")
end, "message-circle")

CreditsFolder:Button("Copy Roblox Profile", function()
	copyToClipboard("Roblox Profile", "https://www.roblox.com/users/1860566835/profile")
end, "user")

CreditsFolder:Button("Copy Discord Server", function()
	copyToClipboard("Discord", "https://discord.gg/NMYKNGqk7")
end, "users")