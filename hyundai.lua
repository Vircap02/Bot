local coreGui = cloneref(game:GetService("CoreGui"))
local userInputService = cloneref(game:GetService("UserInputService"))
local runService = cloneref(game:GetService("RunService"))
local tweenService = cloneref(game:GetService("TweenService"))
local teleportService = cloneref(game:GetService("TeleportService"))
local players = cloneref(game:GetService("Players"))
local localPlayer = players.LocalPlayer

if coreGui:FindFirstChild("AceSniperUI") then
    coreGui.AceSniperUI:Destroy()
end

-- Warna Tema Halloween (Hitam Malam, Oranye Labu, Ungu Mistis)
local COL_BG = Color3.fromRGB(15, 12, 22)
local MIN_NORMAL = Color3.fromRGB(45, 25, 15)
local MIN_HOVER = Color3.fromRGB(70, 35, 18)
local CLOSE_NORMAL = Color3.fromRGB(45, 15, 15)
local CLOSE_HOVER = Color3.fromRGB(80, 20, 20)

local BTN_OFF = Color3.fromRGB(32, 22, 42)
local BTN_OFF_HOVER = Color3.fromRGB(48, 32, 62)
local BTN_ON = Color3.fromRGB(190, 85, 0)
local BTN_ON_HOVER = Color3.fromRGB(225, 105, 10)

local LOBBY_NORMAL = Color3.fromRGB(50, 20, 65)
local LOBBY_HOVER = Color3.fromRGB(80, 32, 105)

local TOUCH_NORMAL = Color3.fromRGB(65, 25, 20)
local TOUCH_HOVER = Color3.fromRGB(105, 38, 28)

local LOBBY_PLACE_ID = 13457104744
local EMPTY_WAIT_SECONDS = 10

local STROKE_CS = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(40, 15, 60)),
    ColorSequenceKeypoint.new(0.25, Color3.fromRGB(220, 100, 0)),
    ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 140, 0)),
    ColorSequenceKeypoint.new(0.6, Color3.fromRGB(255, 140, 0)),
    ColorSequenceKeypoint.new(0.75, Color3.fromRGB(220, 100, 0)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(40, 15, 60)),
})

local allGrads = {}

local function animStroke(parent, thick)
    local s = Instance.new("UIStroke")
    s.Thickness = thick or 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Color = Color3.new(1, 1, 1)
    s.Parent = parent
    
    local g = Instance.new("UIGradient")
    g.Color = STROKE_CS
    g.Rotation = 45
    g.Parent = s
    
    table.insert(allGrads, g)
    return s
end

local gui = Instance.new("ScreenGui")
gui.Name = "AceSniperUI"
gui.ResetOnSpawn = false
gui.Parent = coreGui

local FULL_W, FULL_H = 300, 122
local MINI_W, MINI_H = 42, 42

local main = Instance.new("Frame")
main.Size = UDim2.new(0, FULL_W, 0, FULL_H)
main.Position = UDim2.new(0.5, -FULL_W // 2, 0.4, -FULL_H // 2)
main.BackgroundColor3 = COL_BG
main.BackgroundTransparency = 0.15
main.BorderSizePixel = 0
main.ClipsDescendants = true
main.Active = true
main.Parent = gui

Instance.new("UICorner", main).CornerRadius = UDim.new(0, 10)
animStroke(main, 1.5)

-- Logo Gambar di sebelah kiri Judul Utama
local logoImg = Instance.new("ImageLabel")
logoImg.Size = UDim2.new(0, 24, 0, 24)
logoImg.Position = UDim2.new(0, 10, 0, 9)
logoImg.BackgroundTransparency = 1
logoImg.Image = "rbxassetid://134667732794034"
logoImg.Parent = main

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -96, 0, 16)
title.Position = UDim2.new(0, 40, 0, 8)
title.BackgroundTransparency = 1
title.Text = "VIRGOBOY UI NEW"
title.Font = Enum.Font.GothamBlack
title.TextSize = 11.5
title.TextColor3 = Color3.fromRGB(255, 140, 0)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = main

local tGrad = Instance.new("UIGradient")
tGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 170, 50)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 170, 50)),
})
tGrad.Parent = title

local desc = Instance.new("TextLabel")
desc.Size = UDim2.new(1, -96, 0, 10)
desc.Position = UDim2.new(0, 40, 0, 22)
desc.BackgroundTransparency = 1
desc.Text = "Made By Virgoboy"
desc.Font = Enum.Font.GothamMedium
desc.TextSize = 8.5
desc.TextColor3 = Color3.fromRGB(180, 130, 220)
desc.TextXAlignment = Enum.TextXAlignment.Left
desc.Parent = main

-- Tombol Close (X)
local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 22, 0, 22)
closeBtn.Position = UDim2.new(1, -30, 0, 8)
closeBtn.BackgroundColor3 = CLOSE_NORMAL
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 120, 120)
closeBtn.Font = Enum.Font.GothamBlack
closeBtn.TextSize = 11
closeBtn.BorderSizePixel = 0
closeBtn.AutoButtonColor = false
closeBtn.Parent = main
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 5)
animStroke(closeBtn, 1)

local closeScale = Instance.new("UIScale")
closeScale.Scale = 1
closeScale.Parent = closeBtn

-- Tombol Minimize (-)
local minimized = false
local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 22, 0, 22)
minBtn.Position = UDim2.new(1, -56, 0, 8)
minBtn.BackgroundColor3 = MIN_NORMAL
minBtn.Text = "-"
minBtn.TextColor3 = Color3.fromRGB(255, 200, 100)
minBtn.Font = Enum.Font.GothamBlack
minBtn.TextSize = 13
minBtn.BorderSizePixel = 0
minBtn.AutoButtonColor = false
minBtn.Parent = main
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 5)
animStroke(minBtn, 1)

local minScale = Instance.new("UIScale")
minScale.Scale = 1
minScale.Parent = minBtn

-- Garis Pemisah Tipis di bawah Header
local divider = Instance.new("Frame")
divider.Size = UDim2.new(1, -20, 0, 1)
divider.Position = UDim2.new(0, 10, 0, 40)
divider.BackgroundColor3 = Color3.fromRGB(80, 45, 110)
divider.BackgroundTransparency = 0.5
divider.BorderSizePixel = 0
divider.Parent = main

-- Auto ON sejak awal
local autoFarmEnabled = true
local teleportingTarget = false

-- Tombol Auto Teleport & FirePP (Baris 1 - Lebar Penuh)
local farmBtn = Instance.new("TextButton")
farmBtn.Size = UDim2.new(1, -20, 0, 28)
farmBtn.Position = UDim2.new(0, 10, 0, 47)
farmBtn.BackgroundColor3 = BTN_ON
farmBtn.Text = "AUTO PUZZLE : ON"
farmBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
farmBtn.Font = Enum.Font.GothamBold
farmBtn.TextSize = 10
farmBtn.BorderSizePixel = 0
farmBtn.AutoButtonColor = false
farmBtn.Parent = main
Instance.new("UICorner", farmBtn).CornerRadius = UDim.new(0, 6)
animStroke(farmBtn, 1)

local farmScale = Instance.new("UIScale")
farmScale.Scale = 1
farmScale.Parent = farmBtn

-- Tombol Lobby (Baris 2 - Kiri)
local lobbyBtn = Instance.new("TextButton")
lobbyBtn.Size = UDim2.new(0.5, -14, 0, 28)
lobbyBtn.Position = UDim2.new(0, 10, 0, 81)
lobbyBtn.BackgroundColor3 = LOBBY_NORMAL
lobbyBtn.Text = "LOBBY"
lobbyBtn.TextColor3 = Color3.fromRGB(240, 190, 255)
lobbyBtn.Font = Enum.Font.GothamBold
lobbyBtn.TextSize = 10
lobbyBtn.BorderSizePixel = 0
lobbyBtn.AutoButtonColor = false
lobbyBtn.Parent = main
Instance.new("UICorner", lobbyBtn).CornerRadius = UDim.new(0, 6)
animStroke(lobbyBtn, 1)

local lobbyScale = Instance.new("UIScale")
lobbyScale.Scale = 1
lobbyScale.Parent = lobbyBtn

-- Tombol FireTouchInterests LobbyFolder (Baris 2 - Kanan)
local touchBtn = Instance.new("TextButton")
touchBtn.Size = UDim2.new(0.5, -14, 0, 28)
touchBtn.Position = UDim2.new(0.5, 4, 0, 81)
touchBtn.BackgroundColor3 = TOUCH_NORMAL
touchBtn.Text = "TOUCH LOBBY"
touchBtn.TextColor3 = Color3.fromRGB(255, 210, 175)
touchBtn.Font = Enum.Font.GothamBold
touchBtn.TextSize = 10
touchBtn.BorderSizePixel = 0
touchBtn.AutoButtonColor = false
touchBtn.Parent = main
Instance.new("UICorner", touchBtn).CornerRadius = UDim.new(0, 6)
animStroke(touchBtn, 1)

local touchScale = Instance.new("UIScale")
touchScale.Scale = 1
touchScale.Parent = touchBtn

-- Pop-up ikon kecil menggunakan gambar kustom saat minimize
local floatingIcon = Instance.new("ImageButton")
floatingIcon.Size = UDim2.new(0, MINI_W, 0, MINI_H)
floatingIcon.Position = main.Position
floatingIcon.BackgroundColor3 = COL_BG
floatingIcon.BackgroundTransparency = 0.15
floatingIcon.Image = "rbxassetid://134667732794034"
floatingIcon.Visible = false
floatingIcon.AutoButtonColor = false
floatingIcon.BorderSizePixel = 0
floatingIcon.Parent = gui

Instance.new("UICorner", floatingIcon).CornerRadius = UDim.new(0, 10)
animStroke(floatingIcon, 1.5)

local function setFarmState(state, customText)
    autoFarmEnabled = state
    if not gui or not gui.Parent then return end
    if customText then
        farmBtn.Text = customText
        farmBtn.TextColor3 = Color3.fromRGB(255, 230, 150)
        tweenService:Create(farmBtn, TweenInfo.new(0.2), {BackgroundColor3 = BTN_OFF_HOVER}):Play()
    elseif autoFarmEnabled then
        farmBtn.Text = "AUTO PUZZLE : ON"
        farmBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        tweenService:Create(farmBtn, TweenInfo.new(0.2), {BackgroundColor3 = BTN_ON}):Play()
    else
        farmBtn.Text = "AUTO PUZZLE : OFF"
        farmBtn.TextColor3 = Color3.fromRGB(230, 210, 250)
        tweenService:Create(farmBtn, TweenInfo.new(0.2), {BackgroundColor3 = BTN_OFF}):Play()
    end
end

-- Fungsi memicu firetouchinterest ke seluruh isi workspace.LobbyFolder sekali jalan
local function fireLobbyFolderTouchOnce(waitIfMissing)
    if not firetouchinterest then return false end

    local lobbyFolder = workspace:FindFirstChild("LobbyFolder")
    if not lobbyFolder and waitIfMissing then
        lobbyFolder = workspace:WaitForChild("LobbyFolder", 10)
    end

    local char = localPlayer.Character
    if not char and waitIfMissing then
        char = localPlayer.CharacterAdded:Wait()
    end

    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp and char and waitIfMissing then
        hrp = char:WaitForChild("HumanoidRootPart", 10)
    end

    if lobbyFolder and hrp and hrp.Parent then
        for _, obj in ipairs(lobbyFolder:GetDescendants()) do
            if obj:IsA("BasePart") and obj.Parent then
                pcall(function()
                    firetouchinterest(hrp, obj, 0)
                    firetouchinterest(hrp, obj, 1)
                end)
            end
        end
        return true
    end

    return false
end

local function goToLobby()
    if teleportingTarget then return end
    teleportingTarget = true
    autoFarmEnabled = false

    if lobbyBtn and lobbyBtn.Parent then
        lobbyBtn.Text = "TELEPORT..."
    end

    local ok, err = pcall(function()
        teleportService:Teleport(LOBBY_PLACE_ID, localPlayer)
    end)

    if not ok then
        warn("Lobby teleport error:", err)
        task.wait(2)
        teleportingTarget = false
        if lobbyBtn and lobbyBtn.Parent then
            lobbyBtn.Text = "LOBBY"
        end
        setFarmState(true)
    end
end

-- Eksekusi firetouchinterest satu kali saja untuk semua isi workspace.LobbyFolder setelah execute
task.spawn(function()
    fireLobbyFolderTouchOnce(true)
end)

-- Helper untuk mencari part target teleportasi
local function getTargetPart(obj)
    if obj:IsA("BasePart") then
        return obj
    elseif obj:IsA("Model") then
        return obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
    end
    return obj:FindFirstAncestorWhichIsA("BasePart")
end

-- Helper untuk cek apakah masih ada ProximityPrompt aktif di folder puzzle
local function hasActivePuzzle(folder)
    if not folder then return false end
    for _, item in ipairs(folder:GetChildren()) do
        local prompt = item:FindFirstChildWhichIsA("ProximityPrompt", true)
        if prompt and prompt.Enabled and prompt.Parent then
            return true
        end
    end
    return false
end

-- Loop utama Auto Teleport, FireProximityPrompt & Auto Lobby setelah benar-benar kosong 10 detik
task.spawn(function()
    while gui and gui.Parent do
        task.wait(0.25)
        if not autoFarmEnabled or teleportingTarget then continue end

        local folder = workspace:FindFirstChild("Puzzle_Pieces_Folder")
        local char = localPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")

        if folder and hrp then
            if hasActivePuzzle(folder) then
                if farmBtn and farmBtn.Parent and farmBtn.Text ~= "AUTO PUZZLE : ON" then
                    setFarmState(true)
                end

                local children = folder:GetChildren()
                for _, item in ipairs(children) do
                    if not autoFarmEnabled or teleportingTarget or not gui or not gui.Parent then break end
                    
                    local prompt = item:FindFirstChildWhichIsA("ProximityPrompt", true)
                    if prompt and prompt.Enabled and prompt.Parent then
                        local targetPart = getTargetPart(item) or getTargetPart(prompt.Parent)
                        
                        if targetPart and hrp and hrp.Parent then
                            hrp.CFrame = targetPart.CFrame + Vector3.new(0, 3, 0)
                            task.wait(0.2)

                            local timeout = 0
                            while autoFarmEnabled 
                                and not teleportingTarget
                                and gui and gui.Parent
                                and prompt 
                                and prompt.Parent ~= nil 
                                and prompt.Enabled == true 
                                and item.Parent ~= nil 
                                and timeout < 40 do
                                
                                if hrp and hrp.Parent and targetPart and targetPart.Parent then
                                    if (hrp.Position - targetPart.Position).Magnitude > (prompt.MaxActivationDistance or 10) then
                                        hrp.CFrame = targetPart.CFrame + Vector3.new(0, 3, 0)
                                    end
                                end

                                if fireproximityprompt then
                                    pcall(fireproximityprompt, prompt)
                                else
                                    prompt:InputHoldBegin()
                                    task.wait(prompt.HoldDuration or 0.1)
                                    prompt:InputHoldEnd()
                                end

                                task.wait(0.15)
                                timeout += 1
                            end
                            
                            task.wait(0.15)
                        end
                    end
                end
            else
                -- Pastikan benar-benar tidak ada puzzle aktif selama 10 detik penuh sebelum ke Lobby
                local emptyStart = os.clock()
                local stillEmpty = true

                while (os.clock() - emptyStart) < EMPTY_WAIT_SECONDS do
                    if not autoFarmEnabled or teleportingTarget or not gui or not gui.Parent then
                        stillEmpty = false
                        break
                    end

                    local currentFolder = workspace:FindFirstChild("Puzzle_Pieces_Folder")
                    if hasActivePuzzle(currentFolder) then
                        stillEmpty = false
                        setFarmState(true)
                        break
                    end

                    local remaining = math.max(1, math.ceil(EMPTY_WAIT_SECONDS - (os.clock() - emptyStart)))
                    setFarmState(true, "LOBBY IN " .. remaining .. "S")
                    task.wait(0.25)
                end

                if stillEmpty and autoFarmEnabled and not teleportingTarget and gui and gui.Parent then
                    local finalFolder = workspace:FindFirstChild("Puzzle_Pieces_Folder")
                    if not hasActivePuzzle(finalFolder) then
                        goToLobby()
                    else
                        setFarmState(true)
                    end
                end
            end
        end
    end
end)

-- Interaksi Tombol Auto Farm
farmBtn.MouseEnter:Connect(function()
    local targetCol = autoFarmEnabled and BTN_ON_HOVER or BTN_OFF_HOVER
    tweenService:Create(farmBtn, TweenInfo.new(0.15), {BackgroundColor3 = targetCol}):Play()
end)

farmBtn.MouseLeave:Connect(function()
    local targetCol = autoFarmEnabled and BTN_ON or BTN_OFF
    tweenService:Create(farmBtn, TweenInfo.new(0.15), {BackgroundColor3 = targetCol}):Play()
end)

farmBtn.MouseButton1Down:Connect(function()
    tweenService:Create(farmScale, TweenInfo.new(0.07, Enum.EasingStyle.Linear), {Scale = 0.96}):Play()
end)

farmBtn.MouseButton1Click:Connect(function()
    tweenService:Create(farmScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
    setFarmState(not autoFarmEnabled)
end)

-- Interaksi Tombol Lobby
lobbyBtn.MouseEnter:Connect(function()
    if not teleportingTarget then
        tweenService:Create(lobbyBtn, TweenInfo.new(0.15), {BackgroundColor3 = LOBBY_HOVER}):Play()
    end
end)

lobbyBtn.MouseLeave:Connect(function()
    if not teleportingTarget then
        tweenService:Create(lobbyBtn, TweenInfo.new(0.15), {BackgroundColor3 = LOBBY_NORMAL}):Play()
    end
end)

lobbyBtn.MouseButton1Down:Connect(function()
    tweenService:Create(lobbyScale, TweenInfo.new(0.07, Enum.EasingStyle.Linear), {Scale = 0.95}):Play()
end)

lobbyBtn.MouseButton1Click:Connect(function()
    tweenService:Create(lobbyScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
    goToLobby()
end)

-- Interaksi Tombol Touch LobbyFolder
local touchingLobby = false
touchBtn.MouseEnter:Connect(function()
    if not touchingLobby then
        tweenService:Create(touchBtn, TweenInfo.new(0.15), {BackgroundColor3 = TOUCH_HOVER}):Play()
    end
end)

touchBtn.MouseLeave:Connect(function()
    if not touchingLobby then
        tweenService:Create(touchBtn, TweenInfo.new(0.15), {BackgroundColor3 = TOUCH_NORMAL}):Play()
    end
end)

touchBtn.MouseButton1Down:Connect(function()
    tweenService:Create(touchScale, TweenInfo.new(0.07, Enum.EasingStyle.Linear), {Scale = 0.95}):Play()
end)

touchBtn.MouseButton1Click:Connect(function()
    if touchingLobby then return end
    touchingLobby = true
    tweenService:Create(touchScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()

    local done = fireLobbyFolderTouchOnce(false)
    touchBtn.Text = done and "TOUCHED!" or "NO FOLDER"
    task.wait(0.6)
    if touchBtn and touchBtn.Parent then
        touchBtn.Text = "TOUCH LOBBY"
    end
    touchingLobby = false
end)

-- Interaksi Tombol Minimize
minBtn.MouseEnter:Connect(function()
    tweenService:Create(minBtn, TweenInfo.new(0.15), {BackgroundColor3 = MIN_HOVER}):Play()
end)

minBtn.MouseLeave:Connect(function()
    tweenService:Create(minBtn, TweenInfo.new(0.15), {BackgroundColor3 = MIN_NORMAL}):Play()
end)

minBtn.MouseButton1Down:Connect(function()
    tweenService:Create(minBtn, TweenInfo.new(0.05), {BackgroundColor3 = Color3.fromRGB(20, 10, 5)}):Play()
    tweenService:Create(minScale, TweenInfo.new(0.07, Enum.EasingStyle.Linear), {Scale = 0.93}):Play()
    task.delay(0.07, function()
        tweenService:Create(minBtn, TweenInfo.new(0.18), {BackgroundColor3 = MIN_NORMAL}):Play()
        tweenService:Create(minScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
    end)
end)

-- Interaksi Tombol Close
closeBtn.MouseEnter:Connect(function()
    tweenService:Create(closeBtn, TweenInfo.new(0.15), {BackgroundColor3 = CLOSE_HOVER}):Play()
end)

closeBtn.MouseLeave:Connect(function()
    tweenService:Create(closeBtn, TweenInfo.new(0.15), {BackgroundColor3 = CLOSE_NORMAL}):Play()
end)

closeBtn.MouseButton1Down:Connect(function()
    tweenService:Create(closeBtn, TweenInfo.new(0.05), {BackgroundColor3 = Color3.fromRGB(30, 5, 5)}):Play()
    tweenService:Create(closeScale, TweenInfo.new(0.07, Enum.EasingStyle.Linear), {Scale = 0.93}):Play()
end)

closeBtn.MouseButton1Click:Connect(function()
    autoFarmEnabled = false
    local tweenClose = tweenService:Create(main, TweenInfo.new(0.2, Enum.EasingStyle.Quint), {
        Size = UDim2.new(0, 0, 0, 0),
        BackgroundTransparency = 1
    })
    tweenClose:Play()
    tweenClose.Completed:Connect(function()
        gui:Destroy()
    end)
end)

-- Fungsi Toggle Minimize / Restore
minBtn.MouseButton1Click:Connect(function()
    minimized = true
    floatingIcon.Position = main.Position
    
    local tweenOut = tweenService:Create(main, TweenInfo.new(0.2, Enum.EasingStyle.Quint), {
        Size = UDim2.new(0, MINI_W, 0, MINI_H),
        BackgroundTransparency = 1
    })
    
    tweenOut:Play()
    tweenOut.Completed:Connect(function()
        if minimized then
            main.Visible = false
            floatingIcon.Visible = true
        end
    end)
end)

floatingIcon.MouseButton1Click:Connect(function()
    minimized = false
    main.Position = floatingIcon.Position
    main.Visible = true
    floatingIcon.Visible = false
    
    main.Size = UDim2.new(0, MINI_W, 0, MINI_H)
    main.BackgroundTransparency = 1
    
    local tweenIn = tweenService:Create(main, TweenInfo.new(0.3, Enum.EasingStyle.Quint), {
        Size = UDim2.new(0, FULL_W, 0, FULL_H),
        BackgroundTransparency = 0.15
    })
    tweenIn:Play()
end)

-- Sistem Dragging untuk Panel Utama & Pop-up Ikon Kecil
do
    local dragging, dragStart, startPos = false, nil, nil
    
    local function applyDrag(obj)
        obj.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                local abs = obj.AbsolutePosition
                obj.Position = UDim2.new(0, abs.X, 0, abs.Y)
                dragging = true
                dragStart = i.Position
                startPos = obj.Position
            end
        end)
    end
    
    applyDrag(main)
    applyDrag(floatingIcon)
    
    userInputService.InputChanged:Connect(function(i)
        if not dragging then return end
        if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
            local d = i.Position - dragStart
            local vp = workspace.CurrentCamera.ViewportSize
            local targetObj = minimized and floatingIcon or main
            local gs = targetObj.AbsoluteSize
            
            targetObj.Position = UDim2.new(
                0,
                math.clamp(startPos.X.Offset + d.X, 0, vp.X - gs.X),
                0,
                math.clamp(startPos.Y.Offset + d.Y, 0, vp.Y - gs.Y)
            )
        end
    end)
    
    userInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

local gradConn
gradConn = runService.RenderStepped:Connect(function()
    if not gui or not gui.Parent then
        if gradConn then gradConn:Disconnect() end
        return
    end
    local off = Vector2.new(math.sin(tick() * 2.8), 0)
    for _, g in ipairs(allGrads) do
        if g and g.Parent then
            g.Offset = off
        end
    end
end)