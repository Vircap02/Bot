-- Auto Mancing + Auto Touch Bases | GUI Panel (Executor)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local DELAY_NARIK = 2    -- jeda cast -> narik (detik)
local DELAY_CAST = 0.5   -- jeda narik -> cast (detik)
local DELAY_TOUCH = 1    -- jeda antar putaran touch (detik)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local FishButton = Remotes:WaitForChild("FishButton")
local FishCaught = Remotes:WaitForChild("FishCaught")

local old = playerGui:FindFirstChild("AutoFishRGB")
if old then old:Destroy() end

local function new(class, props, parent)
	local obj = Instance.new(class)
	for k, v in pairs(props) do obj[k] = v end
	obj.Parent = parent
	return obj
end

local function corner(obj, r)
	new("UICorner", {CornerRadius = UDim.new(0, r)}, obj)
end

local gui = new("ScreenGui", {Name = "AutoFishRGB", ResetOnSpawn = false}, playerGui)

local main = new("Frame", {
	Size = UDim2.fromOffset(220, 140),
	Position = UDim2.new(0.5, -110, 0.25, 0),
	BackgroundColor3 = Color3.fromRGB(20, 20, 25),
	BorderSizePixel = 0,
}, gui)
corner(main, 10)
local stroke = new("UIStroke", {Thickness = 2}, main)

local header = new("Frame", {
	Size = UDim2.new(1, 0, 0, 36),
	BackgroundTransparency = 1,
	Active = true,
}, main)

local title = new("TextLabel", {
	Size = UDim2.new(1, -75, 1, 0),
	Position = UDim2.fromOffset(10, 0),
	BackgroundTransparency = 1,
	Text = "🎣 AUTO FISH",
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Left,
}, header)

local function makeButton(text, size, pos, color, parent)
	local b = new("TextButton", {
		Text = text, Size = size, Position = pos,
		BackgroundColor3 = color, TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold, TextSize = 14, BorderSizePixel = 0,
	}, parent)
	corner(b, 7)
	return b
end

local OFF = Color3.fromRGB(55, 55, 65)
local ON = Color3.fromRGB(40, 160, 80)

local minBtn = makeButton("-", UDim2.fromOffset(26, 26), UDim2.new(1, -62, 0, 5), OFF, header)
local closeBtn = makeButton("X", UDim2.fromOffset(26, 26), UDim2.new(1, -31, 0, 5), Color3.fromRGB(200, 50, 50), header)

local body = new("Frame", {
	Size = UDim2.new(1, 0, 0, 104),
	Position = UDim2.fromOffset(0, 36),
	BackgroundTransparency = 1,
}, main)

local fishBtn = makeButton("🎣 MANCING: OFF", UDim2.new(1, -20, 0, 42), UDim2.fromOffset(10, 6), OFF, body)
local touchBtn = makeButton("👆 TOUCH: OFF", UDim2.new(1, -20, 0, 42), UDim2.fromOffset(10, 54), OFF, body)

local fishing, fishSession = false, 0
local touching, touchSession = false, 0
local connections = {}

-- Auto Mancing
fishBtn.Activated:Connect(function()
	fishing = not fishing
	fishSession += 1
	local id = fishSession
	fishBtn.Text = fishing and "🎣 MANCING: ON" or "🎣 MANCING: OFF"
	fishBtn.BackgroundColor3 = fishing and ON or OFF
	if not fishing then return end

	task.spawn(function()
		while fishing and id == fishSession and gui.Parent do
			FishButton:FireServer()
			task.wait(DELAY_NARIK)
			if not fishing or id ~= fishSession or not gui.Parent then break end
			FishCaught:FireServer()
			task.wait(DELAY_CAST)
		end
	end)
end)

-- Auto Touch workspace.Bases
touchBtn.Activated:Connect(function()
	if not firetouchinterest then
		touchBtn.Text = "TIDAK SUPPORT"
		return
	end

	touching = not touching
	touchSession += 1
	local id = touchSession
	touchBtn.Text = touching and "👆 TOUCH: ON" or "👆 TOUCH: OFF"
	touchBtn.BackgroundColor3 = touching and ON or OFF
	if not touching then return end

	task.spawn(function()
		while touching and id == touchSession and gui.Parent do
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local bases = workspace:FindFirstChild("Bases")

			if root and bases then
				for _, obj in ipairs(bases:GetDescendants()) do
					if not touching or id ~= touchSession or not gui.Parent then break end
					local part = obj:IsA("TouchTransmitter") and obj.Parent
					if part and part:IsA("BasePart") and root.Parent then
						firetouchinterest(root, part, 0)
						task.wait()
						firetouchinterest(root, part, 1)
					end
				end
			end
			task.wait(DELAY_TOUCH)
		end
	end)
end)

-- Minimize
local minimized = false
minBtn.Activated:Connect(function()
	minimized = not minimized
	body.Visible = not minimized
	main.Size = UDim2.fromOffset(220, minimized and 36 or 140)
	minBtn.Text = minimized and "+" or "-"
end)

-- Close
closeBtn.Activated:Connect(function()
	gui:Destroy()
end)

-- Drag (PC & HP)
local dragging, dragStart, startPos

local function isPress(i)
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end

header.InputBegan:Connect(function(i)
	if isPress(i) then
		dragging, dragStart, startPos = true, i.Position, main.Position
	end
end)

table.insert(connections, UIS.InputChanged:Connect(function(i)
	if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		local d = i.Position - dragStart
		main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
	end
end))

table.insert(connections, UIS.InputEnded:Connect(function(i)
	if isPress(i) then dragging = false end
end))

-- Efek RGB
table.insert(connections, RunService.RenderStepped:Connect(function()
	local color = Color3.fromHSV((os.clock() * 0.2) % 1, 1, 1)
	stroke.Color = color
	title.TextColor3 = color
end))

gui.Destroying:Connect(function()
	fishing, touching = false, false
	for _, c in ipairs(connections) do c:Disconnect() end
end)