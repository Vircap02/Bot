-- ==========================================
-- MULTI-POINT AUTO SWIPE (TOUCH DRAG MODE)
-- ==========================================

local CoreGui = game:GetService("CoreGui")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")

if CoreGui:FindFirstChild("TouchSwipeGUI") then
    CoreGui.TouchSwipeGUI:Destroy()
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "TouchSwipeGUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = CoreGui or Players.LocalPlayer:WaitForChild("PlayerGui")

-- Variable Utama
local swipePairs = {} -- { Start = Frame, End = Frame, Line = Frame, Id = number }
local isSwiping = false
local clickDelay = 0.5      -- Jeda SETELAH lepas sentuhan (detik)
local swipeDuration = 0.25  -- Durasi tahan & tarik ke bawah (detik)
local swipeSteps = 12       -- Jumlah langkah interpolasi gerak
local yInsetOffset = 36     -- Penyesuaian Y (bisa diubah di TextBox)
local pairCounter = 0

-- 1. FRAME UTAMA (DARK BLUE / NAVY & COMPACT)
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 196, 0, 212)
MainFrame.Position = UDim2.new(0.05, 0, 0.28, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(15, 25, 50)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 6)
MainCorner.Parent = MainFrame

-- 2. TITLE BAR & KONTROL ATAS
local TitleBar = Instance.new("Frame")
TitleBar.Size = UDim2.new(1, 0, 0, 26)
TitleBar.BackgroundColor3 = Color3.fromRGB(10, 18, 38)
TitleBar.BorderSizePixel = 0
TitleBar.Parent = MainFrame

local TitleCorner = Instance.new("UICorner")
TitleCorner.CornerRadius = UDim.new(0, 6)
TitleCorner.Parent = TitleBar

local TitleText = Instance.new("TextLabel")
TitleText.Size = UDim2.new(1, -54, 1, 0)
TitleText.Position = UDim2.new(0, 6, 0, 0)
TitleText.BackgroundTransparency = 1
TitleText.Text = "Touch Swipe (Drag)"
TitleText.TextColor3 = Color3.fromRGB(255, 255, 255)
TitleText.TextSize = 11
TitleText.Font = Enum.Font.SourceSansBold
TitleText.TextXAlignment = Enum.TextXAlignment.Left
TitleText.Parent = TitleBar

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 20, 0, 20)
CloseBtn.Position = UDim2.new(1, -22, 0, 3)
CloseBtn.BackgroundColor3 = Color3.fromRGB(220, 40, 40)
CloseBtn.Text = "X"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.TextSize = 12
CloseBtn.Font = Enum.Font.SourceSansBold
CloseBtn.Parent = TitleBar

local CloseCorner = Instance.new("UICorner")
CloseCorner.CornerRadius = UDim.new(0, 4)
CloseCorner.Parent = CloseBtn

local MinimizeBtn = Instance.new("TextButton")
MinimizeBtn.Size = UDim2.new(0, 20, 0, 20)
MinimizeBtn.Position = UDim2.new(1, -45, 0, 3)
MinimizeBtn.BackgroundColor3 = Color3.fromRGB(128, 0, 128)
MinimizeBtn.Text = "-"
MinimizeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
MinimizeBtn.TextSize = 14
MinimizeBtn.Font = Enum.Font.SourceSansBold
MinimizeBtn.Parent = TitleBar

local MinCorner = Instance.new("UICorner")
MinCorner.CornerRadius = UDim.new(0, 4)
MinCorner.Parent = MinimizeBtn

-- CONTAINER ISI PANEL
local ContentFrame = Instance.new("Frame")
ContentFrame.Size = UDim2.new(1, 0, 1, -26)
ContentFrame.Position = UDim2.new(0, 0, 0, 26)
ContentFrame.BackgroundTransparency = 1
ContentFrame.Parent = MainFrame

-- 3. TOMBOL START / STOP
local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(0.92, 0, 0, 28)
ToggleBtn.Position = UDim2.new(0.04, 0, 0.05, 0)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(40, 160, 60)
ToggleBtn.Text = "START"
ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ToggleBtn.TextSize = 13
ToggleBtn.Font = Enum.Font.SourceSansBold
ToggleBtn.Parent = ContentFrame

local ToggleCorner = Instance.new("UICorner")
ToggleCorner.CornerRadius = UDim.new(0, 4)
ToggleCorner.Parent = ToggleBtn

local function makeInputRow(labelText, defaultVal, yPos)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.56, 0, 0, 22)
    lbl.Position = UDim2.new(0.04, 0, yPos, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText
    lbl.TextColor3 = Color3.fromRGB(200, 220, 255)
    lbl.TextSize = 11
    lbl.Font = Enum.Font.SourceSans
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = ContentFrame

    local box = Instance.new("TextBox")
    box.Size = UDim2.new(0.36, 0, 0, 22)
    box.Position = UDim2.new(0.60, 0, yPos, 0)
    box.BackgroundColor3 = Color3.fromRGB(25, 40, 75)
    box.Text = tostring(defaultVal)
    box.TextColor3 = Color3.fromRGB(255, 255, 255)
    box.TextSize = 11
    box.Font = Enum.Font.SourceSansBold
    box.ClearTextOnFocus = false
    box.Parent = ContentFrame

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 4)
    corner.Parent = box

    return box
end

-- 4. INPUT DURASI TARIK, JEDA SETELAH LEPAS, & Y OFFSET
local DurInput = makeInputRow("Tarik (detik):", swipeDuration, 0.25)
local DelayInput = makeInputRow("Jeda lepas (s):", clickDelay, 0.43)
local InsetInput = makeInputRow("Offset Y:", yInsetOffset, 0.61)

-- 5. KONTROL PAIR SWIPE (+ DAN - DELETE)
local AddPairBtn = Instance.new("TextButton")
AddPairBtn.Size = UDim2.new(0.44, 0, 0, 28)
AddPairBtn.Position = UDim2.new(0.04, 0, 0.80, 0)
AddPairBtn.BackgroundColor3 = Color3.fromRGB(30, 100, 200)
AddPairBtn.Text = "+ Swipe"
AddPairBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
AddPairBtn.TextSize = 12
AddPairBtn.Font = Enum.Font.SourceSansBold
AddPairBtn.Parent = ContentFrame

local AddCorner = Instance.new("UICorner")
AddCorner.CornerRadius = UDim.new(0, 4)
AddCorner.Parent = AddPairBtn

local DelPairBtn = Instance.new("TextButton")
DelPairBtn.Size = UDim2.new(0.44, 0, 0, 28)
DelPairBtn.Position = UDim2.new(0.52, 0, 0.80, 0)
DelPairBtn.BackgroundColor3 = Color3.fromRGB(220, 40, 40)
DelPairBtn.Text = "- Delete"
DelPairBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
DelPairBtn.TextSize = 12
DelPairBtn.Font = Enum.Font.SourceSansBold
DelPairBtn.Parent = ContentFrame

local DelCorner = Instance.new("UICorner")
DelCorner.CornerRadius = UDim.new(0, 4)
DelCorner.Parent = DelPairBtn

-- ==========================================
-- LOGIKA MARKER START -> END (TARIK KE BAWAH)
-- ==========================================

local function updateLine(pair)
    local sPos = pair.Start.AbsolutePosition + (pair.Start.AbsoluteSize / 2)
    local ePos = pair.End.AbsolutePosition + (pair.End.AbsoluteSize / 2)
    local delta = ePos - sPos
    local dist = delta.Magnitude
    local angle = math.deg(math.atan2(delta.Y, delta.X))

    pair.Line.Size = UDim2.new(0, dist, 0, 3)
    pair.Line.Position = UDim2.new(0, (sPos.X + ePos.X) / 2, 0, (sPos.Y + ePos.Y) / 2)
    pair.Line.Rotation = angle
end

local function makeDraggable(frame, onMove)
    local isDragging = false
    local dragStart, startPos

    frame.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            isDragging = true
            dragStart = input.Position
            startPos = frame.Position

            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    isDragging = false
                end
            end)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if isDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            if onMove then onMove() end
        end
    end)
end

local function createMarker(name, color, pos, labelText)
    local marker = Instance.new("Frame")
    marker.Name = name
    marker.Size = UDim2.new(0, 28, 0, 28)
    marker.Position = pos
    marker.BackgroundColor3 = color
    marker.BackgroundTransparency = 0.15
    marker.Active = true
    marker.ZIndex = 4
    marker.Parent = ScreenGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = marker

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(255, 255, 255)
    stroke.Thickness = 1.5
    stroke.Parent = marker

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText
    lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    lbl.TextSize = 10
    lbl.Font = Enum.Font.SourceSansBold
    lbl.Parent = marker

    return marker
end

local function createSwipePair()
    pairCounter = pairCounter + 1
    local offsetX = (pairCounter - 1) * 44

    local line = Instance.new("Frame")
    line.Name = "SwipeLine_" .. pairCounter
    line.AnchorPoint = Vector2.new(0.5, 0.5)
    line.BackgroundColor3 = Color3.fromRGB(120, 210, 255)
    line.BackgroundTransparency = 0.25
    line.BorderSizePixel = 0
    line.ZIndex = 2
    line.Parent = ScreenGui

    -- Start (atas) -> End (bawah) untuk default tarik ke bawah
    local startMarker = createMarker(
        "Start_" .. pairCounter,
        Color3.fromRGB(40, 180, 90),
        UDim2.new(0.45, offsetX, 0.35, 0),
        "S" .. pairCounter
    )

    local endMarker = createMarker(
        "End_" .. pairCounter,
        Color3.fromRGB(235, 70, 70),
        UDim2.new(0.45, offsetX, 0.62, 0),
        "E" .. pairCounter
    )

    local pair = {
        Id = pairCounter,
        Start = startMarker,
        End = endMarker,
        Line = line,
    }

    makeDraggable(startMarker, function() updateLine(pair) end)
    makeDraggable(endMarker, function() updateLine(pair) end)

    task.defer(function()
        updateLine(pair)
    end)

    table.insert(swipePairs, pair)
end

-- Pair awal
createSwipePair()

AddPairBtn.MouseButton1Click:Connect(function()
    createSwipePair()
end)

DelPairBtn.MouseButton1Click:Connect(function()
    if #swipePairs > 0 then
        local lastPair = table.remove(swipePairs, #swipePairs)
        lastPair.Start:Destroy()
        lastPair.End:Destroy()
        lastPair.Line:Destroy()
        pairCounter = pairCounter - 1
    end
end)

-- Minimize Event
local isMinimized = false
MinimizeBtn.MouseButton1Click:Connect(function()
    isMinimized = not isMinimized
    if isMinimized then
        ContentFrame.Visible = false
        MainFrame.Size = UDim2.new(0, 196, 0, 26)
    else
        ContentFrame.Visible = true
        MainFrame.Size = UDim2.new(0, 196, 0, 212)
    end
end)

-- Close Event
CloseBtn.MouseButton1Click:Connect(function()
    isSwiping = false
    ScreenGui:Destroy()
end)

-- Validasi Input Numerik
DurInput.FocusLost:Connect(function()
    local val = tonumber(DurInput.Text)
    if val and val >= 0.02 then
        swipeDuration = val
    else
        DurInput.Text = tostring(swipeDuration)
    end
end)

DelayInput.FocusLost:Connect(function()
    local val = tonumber(DelayInput.Text)
    if val and val >= 0 then
        clickDelay = val
    else
        DelayInput.Text = tostring(clickDelay)
    end
end)

InsetInput.FocusLost:Connect(function()
    local val = tonumber(InsetInput.Text)
    if val then
        yInsetOffset = val
    else
        InsetInput.Text = tostring(yInsetOffset)
    end
end)

-- Toggle Start / Stop
ToggleBtn.MouseButton1Click:Connect(function()
    isSwiping = not isSwiping
    if isSwiping then
        ToggleBtn.Text = "STOP"
        ToggleBtn.BackgroundColor3 = Color3.fromRGB(220, 40, 40)
    else
        ToggleBtn.Text = "START"
        ToggleBtn.BackgroundColor3 = Color3.fromRGB(40, 160, 60)
    end
end)

-- SIMULASI TOUCH DRAG (TEKAN -> TARIK KE BAWAH -> LEPAS -> BARU HITUNG JEDA)
local function performTouchSwipe(id, x1, y1, x2, y2, duration, steps)
    VirtualInputManager:SendTouchEvent(id, 0, x1, y1) -- Touch Begin

    local stepDelay = duration / math.max(steps, 1)
    for i = 1, steps do
        if not isSwiping then break end
        local alpha = i / steps
        local curX = x1 + (x2 - x1) * alpha
        local curY = y1 + (y2 - y1) * alpha
        VirtualInputManager:SendTouchEvent(id, 1, curX, curY) -- Touch Move
        task.wait(stepDelay)
    end

    VirtualInputManager:SendTouchEvent(id, 2, x2, y2) -- Touch End
end

task.spawn(function()
    local baseTouchId = 2001
    while true do
        if isSwiping and #swipePairs > 0 then
            for idx, pair in ipairs(swipePairs) do
                if not isSwiping then break end

                local sCenter = pair.Start.AbsolutePosition + (pair.Start.AbsoluteSize / 2)
                local eCenter = pair.End.AbsolutePosition + (pair.End.AbsoluteSize / 2)

                local x1, y1 = sCenter.X, sCenter.Y + yInsetOffset
                local x2, y2 = eCenter.X, eCenter.Y + yInsetOffset

                -- 1. Tahan layar, tarik ke bawah, lalu lepas
                performTouchSwipe(baseTouchId + idx, x1, y1, x2, y2, swipeDuration, swipeSteps)

                -- 2. Jeda baru dihitung SETELAH lepas sentuhan
                if isSwiping then
                    task.wait(clickDelay)
                end
            end
        else
            task.wait(0.1)
        end
    end
end)