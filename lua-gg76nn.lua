-- Auto Mancing RGB 1 Tombol (LocalScript)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local DELAY_NARIK = 2    -- jeda cast -> narik (detik)
local DELAY_CAST = 0.5   -- jeda narik -> cast (detik)

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local FishButton = Remotes:WaitForChild("FishButton")
local FishCaught = Remotes:WaitForChild("FishCaught")

local old = playerGui:FindFirstChild("AutoFishRGB")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "AutoFishRGB"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local btn = Instance.new("TextButton")
btn.Size = UDim2.fromOffset(130, 44)
btn.Position = UDim2.new(0.5, -65, 0.15, 0)
btn.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
btn.Font = Enum.Font.GothamBold
btn.TextSize = 15
btn.Text = "🎣 OFF"
btn.Parent = gui
Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 10)

local stroke = Instance.new("UIStroke")
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Thickness = 2
stroke.Parent = btn

local running, session = false, 0
local dragging, dragged, dragStart, startPos
local connections = {}

local function isPress(i)
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end

btn.Activated:Connect(function()
	if dragged then return end
	running = not running
	session += 1
	local id = session
	btn.Text = running and "🎣 ON" or "🎣 OFF"

	if running then
		task.spawn(function()
			while running and id == session and gui.Parent do
				FishButton:FireServer()
				task.wait(DELAY_NARIK)
				if not running or id ~= session or not gui.Parent then break end
				FishCaught:FireServer()
				task.wait(DELAY_CAST)
			end
		end)
	end
end)

btn.InputBegan:Connect(function(i)
	if isPress(i) then
		dragging, dragged, dragStart, startPos = true, false, i.Position, btn.Position
	end
end)

table.insert(connections, UIS.InputChanged:Connect(function(i)
	if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		local d = i.Position - dragStart
		if d.Magnitude > 6 then
			dragged = true
			btn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end
end))

table.insert(connections, UIS.InputEnded:Connect(function(i)
	if isPress(i) then dragging = false end
end))

table.insert(connections, RunService.RenderStepped:Connect(function()
	local color = Color3.fromHSV((os.clock() * 0.2) % 1, 1, 1)
	stroke.Color = color
	btn.TextColor3 = color
end))

gui.Destroying:Connect(function()
	running = false
	for _, c in ipairs(connections) do c:Disconnect() end
end)