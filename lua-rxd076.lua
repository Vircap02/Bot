local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local ENV_KEY = "HolidayQuestCollectiblesGUI"
if getgenv and getgenv()[ENV_KEY] then
	pcall(function()
		getgenv()[ENV_KEY]:Destroy()
	end)
	getgenv()[ENV_KEY] = nil
end

local State = {
	EspEnabled = true,
	AutoTpEnabled = false,
	TpDelay = 1.5,
	Minimized = false,
	IsClosing = false,
}

local Connections = {}
local ActiveThreads = {}
local EspObjects = {} -- [Instance] = { Billboard = BillboardGui, Label = TextLabel, Highlight = Highlight? }

local function trackConnection(conn)
	if conn then
		table.insert(Connections, conn)
	end
	return conn
end

local function trackThread(thread)
	if thread then
		table.insert(ActiveThreads, thread)
	end
	return thread
end

local function getUiParent()
	local targetParent = nil
	if typeof(gethui) == "function" then
		local ok, res = pcall(gethui)
		if ok and res then
			targetParent = res
		end
	end
	if not targetParent then
		local ok, core = pcall(function()
			return CoreGui
		end)
		targetParent = (ok and core) or LocalPlayer:WaitForChild("PlayerGui")
	end
	return targetParent
end

local function protectGui(gui)
	if syn and typeof(syn.protect_gui) == "function" then
		pcall(syn.protect_gui, gui)
	elseif typeof(protect_gui) == "function" then
		pcall(protect_gui, gui)
	end
end

local function getCollectiblesFolder()
	local hq = workspace:FindFirstChild("HolidayQuest")
	if not hq then
		return nil
	end
	return hq:FindFirstChild("Collectibles")
end

local function getTargetPivot(item)
	if not item or not item.Parent then
		return nil
	end
	if item:IsA("BasePart") then
		return item:GetPivot()
	elseif item:IsA("Model") then
		if item.PrimaryPart then
			return item.PrimaryPart:GetPivot()
		end
		local part = item:FindFirstChildWhichIsA("BasePart", true)
		if part then
			return part:GetPivot()
		end
	end
	return nil
end

local function getCharacterRoot()
	local char = LocalPlayer and LocalPlayer.Character
	if not char then
		return nil
	end
	return char:FindFirstChild("HumanoidRootPart") or char:FindFirstChildWhichIsA("BasePart")
end

local function teleportToItem(item)
	local root = getCharacterRoot()
	local pivot = getTargetPivot(item)
	if not root or not pivot then
		return false
	end

	local char = LocalPlayer.Character
	local targetCFrame = pivot * CFrame.new(0, 3.5, 0)

	if char and char:IsA("Model") then
		pcall(function()
			char:PivotTo(targetCFrame)
		end)
	end
	pcall(function()
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = targetCFrame
	end)
	return true
end

local function removeEspForItem(item)
	local data = EspObjects[item]
	if not data then
		return
	end
	if data.Billboard and data.Billboard.Parent then
		pcall(function()
			data.Billboard:Destroy()
		end)
	end
	if data.Highlight and data.Highlight.Parent then
		pcall(function()
			data.Highlight:Destroy()
		end)
	end
	EspObjects[item] = nil
end

local function clearAllEsp()
	for item in pairs(EspObjects) do
		removeEspForItem(item)
	end
end

local function createEspForItem(item)
	if State.IsClosing or not item or not item.Parent then
		return
	end
	if EspObjects[item] then
		return
	end

	local adorneePart = nil
	if item:IsA("BasePart") then
		adorneePart = item
	elseif item:IsA("Model") then
		adorneePart = item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart", true)
	end

	if not adorneePart then
		return
	end

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "HQ_Collectible_ESP"
	billboard.Adornee = adorneePart
	billboard.Size = UDim2.new(0, 170, 0, 36)
	billboard.StudsOffset = Vector3.new(0, 2.2, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = 5000
	billboard.Enabled = State.EspEnabled

	local label = Instance.new("TextLabel")
	label.Name = "InfoLabel"
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundColor3 = Color3.fromRGB(15, 18, 26)
	label.BackgroundTransparency = 0.25
	label.TextColor3 = Color3.fromRGB(255, 220, 90)
	label.TextStrokeTransparency = 0.2
	label.Font = Enum.Font.GothamBold
	label.TextSize = 12
	label.TextWrapped = true
	label.Text = item.Name
	label.Parent = billboard

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = label

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 195, 50)
	stroke.Thickness = 1
	stroke.Transparency = 0.35
	stroke.Parent = label

	local highlight = Instance.new("Highlight")
	highlight.Name = "HQ_Collectible_Highlight"
	highlight.Adornee = item:IsA("Model") and item or adorneePart
	highlight.FillColor = Color3.fromRGB(255, 200, 60)
	highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
	highlight.FillTransparency = 0.65
	highlight.OutlineTransparency = 0.1
	highlight.Enabled = State.EspEnabled

	local parentTarget = getUiParent()
	billboard.Parent = parentTarget
	highlight.Parent = parentTarget

	EspObjects[item] = {
		Billboard = billboard,
		Label = label,
		Highlight = highlight,
	}
end

local function refreshCollectiblesList()
	if State.IsClosing then
		return {}
	end
	local folder = getCollectiblesFolder()
	local validItems = {}

	if folder then
		for _, child in ipairs(folder:GetChildren()) do
			if getTargetPivot(child) then
				table.insert(validItems, child)
				createEspForItem(child)
			end
		end
	end

	for item in pairs(EspObjects) do
		if not item.Parent or (folder and not item:IsDescendantOf(folder)) then
			removeEspForItem(item)
		end
	end

	return validItems
end

local function updateEspVisuals()
	local root = getCharacterRoot()
	local rootPos = root and root.Position or (Camera and Camera.CFrame.Position)

	for item, data in pairs(EspObjects) do
		if not item or not item.Parent then
			removeEspForItem(item)
		else
			local show = State.EspEnabled and not State.IsClosing
			if data.Billboard then
				data.Billboard.Enabled = show
			end
			if data.Highlight then
				data.Highlight.Enabled = show
			end

			if show and data.Label then
				local pivot = getTargetPivot(item)
				if pivot and rootPos then
					local dist = math.floor((pivot.Position - rootPos).Magnitude)
					data.Label.Text = string.format("%s\n[%dm]", item.Name, dist)
				else
					data.Label.Text = item.Name
				end
			end
		end
	end
end

local function getNearestCollectible()
	local items = refreshCollectiblesList()
	local root = getCharacterRoot()
	if not root or #items == 0 then
		return nil
	end

	local closestItem = nil
	local shortestDist = math.huge
	local rootPos = root.Position

	for _, item in ipairs(items) do
		local pivot = getTargetPivot(item)
		if pivot then
			local d = (pivot.Position - rootPos).Magnitude
			if d < shortestDist then
				shortestDist = d
				closestItem = item
			end
		end
	end

	return closestItem
end

--// GUI Construction
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = ENV_KEY
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
protectGui(ScreenGui)
ScreenGui.Parent = getUiParent()

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 270, 0, 225)
MainFrame.Position = UDim2.new(0.5, -135, 0.25, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 23, 32)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 10)
MainCorner.Parent = MainFrame

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Color3.fromRGB(65, 75, 105)
MainStroke.Thickness = 1.2
MainStroke.Parent = MainFrame

local TopBar = Instance.new("Frame")
TopBar.Name = "TopBar"
TopBar.Size = UDim2.new(1, 0, 0, 34)
TopBar.BackgroundColor3 = Color3.fromRGB(28, 33, 46)
TopBar.BorderSizePixel = 0
TopBar.Active = true
TopBar.Parent = MainFrame

local TopCorner = Instance.new("UICorner")
TopCorner.CornerRadius = UDim.new(0, 10)
TopCorner.Parent = TopBar

local TopFix = Instance.new("Frame")
TopFix.Size = UDim2.new(1, 0, 0, 10)
TopFix.Position = UDim2.new(0, 0, 1, -10)
TopFix.BackgroundColor3 = Color3.fromRGB(28, 33, 46)
TopFix.BorderSizePixel = 0
TopFix.Parent = TopBar

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, -74, 1, 0)
TitleLabel.Position = UDim2.new(0, 12, 0, 0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = "HolidayQuest Collectibles"
TitleLabel.TextColor3 = Color3.fromRGB(240, 244, 255)
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextSize = 13
TitleLabel.Parent = TopBar

local MinimizeBtn = Instance.new("TextButton")
MinimizeBtn.Name = "MinimizeBtn"
MinimizeBtn.Size = UDim2.new(0, 26, 0, 22)
MinimizeBtn.Position = UDim2.new(1, -60, 0.5, -11)
MinimizeBtn.BackgroundColor3 = Color3.fromRGB(45, 52, 72)
MinimizeBtn.Text = "-"
MinimizeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
MinimizeBtn.Font = Enum.Font.GothamBold
MinimizeBtn.TextSize = 15
MinimizeBtn.Parent = TopBar

local MinCorner = Instance.new("UICorner")
MinCorner.CornerRadius = UDim.new(0, 6)
MinCorner.Parent = MinimizeBtn

local CloseBtn = Instance.new("TextButton")
CloseBtn.Name = "CloseBtn"
CloseBtn.Size = UDim2.new(0, 26, 0, 22)
CloseBtn.Position = UDim2.new(1, -30, 0.5, -11)
CloseBtn.BackgroundColor3 = Color3.fromRGB(175, 48, 62)
CloseBtn.Text = "X"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 13
CloseBtn.Parent = TopBar

local CloseCorner = Instance.new("UICorner")
CloseCorner.CornerRadius = UDim.new(0, 6)
CloseCorner.Parent = CloseBtn

local BodyFrame = Instance.new("Frame")
BodyFrame.Name = "BodyFrame"
BodyFrame.Size = UDim2.new(1, -20, 1, -44)
BodyFrame.Position = UDim2.new(0, 10, 0, 40)
BodyFrame.BackgroundTransparency = 1
BodyFrame.Parent = MainFrame

local EspToggleBtn = Instance.new("TextButton")
EspToggleBtn.Name = "EspToggleBtn"
EspToggleBtn.Size = UDim2.new(1, 0, 0, 32)
EspToggleBtn.Position = UDim2.new(0, 0, 0, 0)
EspToggleBtn.BackgroundColor3 = Color3.fromRGB(46, 134, 92)
EspToggleBtn.Text = "ESP: ON"
EspToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
EspToggleBtn.Font = Enum.Font.GothamBold
EspToggleBtn.TextSize = 13
EspToggleBtn.Parent = BodyFrame

local EspCorner = Instance.new("UICorner")
EspCorner.CornerRadius = UDim.new(0, 7)
EspCorner.Parent = EspToggleBtn

local TpNearestBtn = Instance.new("TextButton")
TpNearestBtn.Name = "TpNearestBtn"
TpNearestBtn.Size = UDim2.new(1, 0, 0, 32)
TpNearestBtn.Position = UDim2.new(0, 0, 0, 38)
TpNearestBtn.BackgroundColor3 = Color3.fromRGB(58, 105, 195)
TpNearestBtn.Text = "Teleport Nearest Collectible"
TpNearestBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
TpNearestBtn.Font = Enum.Font.GothamBold
TpNearestBtn.TextSize = 13
TpNearestBtn.Parent = BodyFrame

local TpCorner = Instance.new("UICorner")
TpCorner.CornerRadius = UDim.new(0, 7)
TpCorner.Parent = TpNearestBtn

local DelayRow = Instance.new("Frame")
DelayRow.Name = "DelayRow"
DelayRow.Size = UDim2.new(1, 0, 0, 30)
DelayRow.Position = UDim2.new(0, 0, 0, 76)
DelayRow.BackgroundColor3 = Color3.fromRGB(30, 35, 49)
DelayRow.Parent = BodyFrame

local DelayCorner = Instance.new("UICorner")
DelayCorner.CornerRadius = UDim.new(0, 7)
DelayCorner.Parent = DelayRow

local DelayLabel = Instance.new("TextLabel")
DelayLabel.Size = UDim2.new(0.55, -6, 1, 0)
DelayLabel.Position = UDim2.new(0, 8, 0, 0)
DelayLabel.BackgroundTransparency = 1
DelayLabel.Text = "TP Delay (sec):"
DelayLabel.TextColor3 = Color3.fromRGB(210, 218, 235)
DelayLabel.TextXAlignment = Enum.TextXAlignment.Left
DelayLabel.Font = Enum.Font.GothamSemibold
DelayLabel.TextSize = 12
DelayLabel.Parent = DelayRow

local DelayInput = Instance.new("TextBox")
DelayInput.Name = "DelayInput"
DelayInput.Size = UDim2.new(0.45, -8, 0, 22)
DelayInput.Position = UDim2.new(0.55, 0, 0.5, -11)
DelayInput.BackgroundColor3 = Color3.fromRGB(18, 21, 30)
DelayInput.Text = tostring(State.TpDelay)
DelayInput.TextColor3 = Color3.fromRGB(255, 230, 120)
DelayInput.Font = Enum.Font.GothamBold
DelayInput.TextSize = 12
DelayInput.ClearTextOnFocus = false
DelayInput.Parent = DelayRow

local DelayInputCorner = Instance.new("UICorner")
DelayInputCorner.CornerRadius = UDim.new(0, 5)
DelayInputCorner.Parent = DelayInput

local AutoTpBtn = Instance.new("TextButton")
AutoTpBtn.Name = "AutoTpBtn"
AutoTpBtn.Size = UDim2.new(1, 0, 0, 32)
AutoTpBtn.Position = UDim2.new(0, 0, 0, 112)
AutoTpBtn.BackgroundColor3 = Color3.fromRGB(55, 62, 82)
AutoTpBtn.Text = "Auto Teleport: OFF"
AutoTpBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
AutoTpBtn.Font = Enum.Font.GothamBold
AutoTpBtn.TextSize = 13
AutoTpBtn.Parent = BodyFrame

local AutoTpCorner = Instance.new("UICorner")
AutoTpCorner.CornerRadius = UDim.new(0, 7)
AutoTpCorner.Parent = AutoTpBtn

local StatusLabel = Instance.new("TextLabel")
StatusLabel.Name = "StatusLabel"
StatusLabel.Size = UDim2.new(1, 0, 0, 20)
StatusLabel.Position = UDim2.new(0, 0, 0, 148)
StatusLabel.BackgroundTransparency = 1
StatusLabel.Text = "Status: Ready"
StatusLabel.TextColor3 = Color3.fromRGB(165, 175, 200)
StatusLabel.TextXAlignment = Enum.TextXAlignment.Left
StatusLabel.Font = Enum.Font.Gotham
StatusLabel.TextSize = 11
StatusLabel.Parent = BodyFrame

--// Draggable Logic
do
	local dragging = false
	local dragInput = nil
	local dragStart = nil
	local startPos = nil

	trackConnection(TopBar.InputBegan:Connect(function(input)
		if State.IsClosing then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = MainFrame.Position

			local changedConn
			changedConn = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					if changedConn then
						changedConn:Disconnect()
					end
				end
			end)
			trackConnection(changedConn)
		end
	end))

	trackConnection(TopBar.InputChanged:Connect(function(input)
		if State.IsClosing then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end))

	trackConnection(UserInputService.InputChanged:Connect(function(input)
		if State.IsClosing or not dragging then
			return
		end
		if input == dragInput and dragStart and startPos then
			local delta = input.Position - dragStart
			MainFrame.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end))
end

--// Minimize & Button Callbacks
local function refreshEspButtonText()
	EspToggleBtn.Text = State.EspEnabled and "ESP: ON" or "ESP: OFF"
	EspToggleBtn.BackgroundColor3 = State.EspEnabled and Color3.fromRGB(46, 134, 92) or Color3.fromRGB(55, 62, 82)
end

local function refreshAutoTpButtonText()
	AutoTpBtn.Text = State.AutoTpEnabled and "Auto Teleport: ON" or "Auto Teleport: OFF"
	AutoTpBtn.BackgroundColor3 = State.AutoTpEnabled and Color3.fromRGB(195, 115, 35) or Color3.fromRGB(55, 62, 82)
end

local function cleanupAll()
	if State.IsClosing then
		return
	end
	State.IsClosing = true
	State.AutoTpEnabled = false
	State.EspEnabled = false

	for i = #ActiveThreads, 1, -1 do
		local th = ActiveThreads[i]
		if th and coroutine.status(th) ~= "dead" then
			pcall(function()
				task.cancel(th)
			end)
		end
		ActiveThreads[i] = nil
	end

	for i = #Connections, 1, -1 do
		local conn = Connections[i]
		if conn then
			pcall(function()
				conn:Disconnect()
			end)
		end
		Connections[i] = nil
	end

	clearAllEsp()

	if ScreenGui and ScreenGui.Parent then
		pcall(function()
			ScreenGui:Destroy()
		end)
	end

	if getgenv then
		getgenv()[ENV_KEY] = nil
	end
end

trackConnection(MinimizeBtn.MouseButton1Click:Connect(function()
	if State.IsClosing then
		return
	end
	State.Minimized = not State.Minimized
	BodyFrame.Visible = not State.Minimized
	MainFrame.Size = State.Minimized and UDim2.new(0, 270, 0, 34) or UDim2.new(0, 270, 0, 225)
	MinimizeBtn.Text = State.Minimized and "+" or "-"
end))

trackConnection(CloseBtn.MouseButton1Click:Connect(function()
	cleanupAll()
end))

trackConnection(EspToggleBtn.MouseButton1Click:Connect(function()
	if State.IsClosing then
		return
	end
	State.EspEnabled = not State.EspEnabled
	refreshEspButtonText()
	updateEspVisuals()
	StatusLabel.Text = "Status: ESP " .. (State.EspEnabled and "Enabled" or "Disabled")
end))

trackConnection(TpNearestBtn.MouseButton1Click:Connect(function()
	if State.IsClosing then
		return
	end
	local target = getNearestCollectible()
	if target and teleportToItem(target) then
		StatusLabel.Text = "Status: Teleported to " .. target.Name
	else
		StatusLabel.Text = "Status: No collectible found"
	end
end))

trackConnection(DelayInput.FocusLost:Connect(function()
	if State.IsClosing then
		return
	end
	local parsed = tonumber(DelayInput.Text)
	if parsed and parsed >= 0.1 then
		State.TpDelay = parsed
		DelayInput.Text = tostring(parsed)
		StatusLabel.Text = string.format("Status: Delay set to %.2fs", State.TpDelay)
	else
		DelayInput.Text = tostring(State.TpDelay)
		StatusLabel.Text = "Status: Invalid delay (min 0.1)"
	end
end))

trackConnection(AutoTpBtn.MouseButton1Click:Connect(function()
	if State.IsClosing then
		return
	end
	State.AutoTpEnabled = not State.AutoTpEnabled
	refreshAutoTpButtonText()
	StatusLabel.Text = State.AutoTpEnabled and "Status: Auto Teleport Running" or "Status: Auto Teleport Stopped"
end))

--// Folder & Runtime Loops
local function bindFolderWatchers()
	local folder = getCollectiblesFolder()
	if not folder then
		return
	end
	trackConnection(folder.ChildAdded:Connect(function(child)
		if State.IsClosing then
			return
		end
		task.wait(0.05)
		createEspForItem(child)
	end))
	trackConnection(folder.ChildRemoved:Connect(function(child)
		if State.IsClosing then
			return
		end
		removeEspForItem(child)
	end))
end

refreshCollectiblesList()
bindFolderWatchers()

trackConnection(workspace.DescendantAdded:Connect(function(desc)
	if State.IsClosing then
		return
	end
	if desc.Name == "HolidayQuest" or desc.Name == "Collectibles" then
		task.wait(0.1)
		refreshCollectiblesList()
		bindFolderWatchers()
	end
end))

local lastScan = 0
trackConnection(RunService.Heartbeat:Connect(function(dt)
	if State.IsClosing then
		return
	end
	lastScan += dt
	if lastScan >= 0.5 then
		lastScan = 0
		refreshCollectiblesList()
	end
	updateEspVisuals()
end))

local autoTpThread = trackThread(task.spawn(function()
	while not State.IsClosing do
		if State.AutoTpEnabled then
			local items = refreshCollectiblesList()
			if #items > 0 then
				for _, item in ipairs(items) do
					if State.IsClosing or not State.AutoTpEnabled then
						break
					end
					if item and item.Parent then
						local ok = teleportToItem(item)
						if ok and not State.IsClosing then
							StatusLabel.Text = string.format("Status: TP -> %s (%.1fs)", item.Name, State.TpDelay)
						end
						local elapsed = 0
						while elapsed < State.TpDelay and not State.IsClosing and State.AutoTpEnabled do
							local step = task.wait(0.05)
							elapsed += (step or 0.05)
						end
					end
				end
			else
				if not State.IsClosing then
					StatusLabel.Text = "Status: Waiting for Collectibles..."
				end
				task.wait(0.5)
			end
		else
			task.wait(0.15)
		end
	end
end))

if getgenv then
	getgenv()[ENV_KEY] = ScreenGui
end