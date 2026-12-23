local runService = game:GetService("RunService")
local userInputService = game:GetService("UserInputService")
local players = game:GetService("Players")
local replicatedStorage = game:GetService("ReplicatedStorage")
local workspace = game:GetService("Workspace")
local localPlayer = players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")
local sourpatchAikooGui = playerGui:FindFirstChild("SourpatchAikooGui")

if sourpatchAikooGui then
  sourpatchAikooGui:Destroy()
end

local v1 = false -- Auto Gifts
local v2 = false -- Auto Cash
local v3 = false -- Auto Claim UGC
local v4 = 1
local v5 = false
local v6 = false
local v7 = false
local v8 = false
local v9 = {}
local v10 = os.clock()
local v14 = false -- Auto Tycoon
local v15_running = false
local running = true

local TELEPORT_HEIGHT_OFFSET = 3
local userIdStr = tostring(localPlayer.UserId)
local avatarThumbs = {}

-- Cache thumbnail avatar untuk mendeteksi pemilik tycoon
task.spawn(function()
  for _, thumbType in ipairs({
    Enum.ThumbnailType.HeadShot,
    Enum.ThumbnailType.AvatarBust,
    Enum.ThumbnailType.AvatarThumbnail,
  }) do
    for _, thumbSize in ipairs({
      Enum.ThumbnailSize.Size60x60,
      Enum.ThumbnailSize.Size150x150,
      Enum.ThumbnailSize.Size420x420,
    }) do
      pcall(function()
        local url = players:GetUserThumbnailAsync(localPlayer.UserId, thumbType, thumbSize)
        if url ~= "" then
          avatarThumbs[url] = true
        end
      end)
    end
  end
end)

local color = Color3.fromRGB(254, 230, 142)
local color2 = Color3.fromRGB(253, 248, 192)
local color3 = Color3.fromRGB(245, 206, 110)
local color4 = Color3.fromRGB(68, 196, 98)
local color5 = Color3.fromRGB(255, 168, 38)
local color6 = Color3.fromRGB(224, 72, 82)
local color7 = Color3.fromRGB(178, 112, 50)
local color8 = Color3.fromRGB(208, 125, 30)
local color9 = Color3.fromRGB(255, 255, 255)
local color10 = Color3.fromRGB(92, 52, 16)

local function f1(p1, p2, p3)
  local v11, v12 = pcall(function()
    return replicatedStorage.Packages._Index["sleitnick_knit@1.7.0"].knit.Services[p1][p2][p3]
  end)

  return v11 and v12 or nil
end

local v13 = {
  bg = color,
  bgTop = color2,
  btnOff = color3,
  btnOn = color4,
  action = color5,
  kill = color6,
  stroke = color7,
  ugcStroke = color8,
  text = color9,
  textStroke = color10,
  font = Enum.Font.FredokaOne,
}

local function f2(parent, p4)
  local uiCorner = Instance.new("UICorner")
  uiCorner.CornerRadius = UDim.new(0, p4 or 12)
  uiCorner.Parent = parent
end

local connect

local function f3(p5)
  if connect then
    connect:Disconnect()
    connect = nil
  end

  if p5 then
    connect = runService.Stepped:Connect(function()
      local character = localPlayer.Character

      if not character then
        return
      end

      for index, value in ipairs(character:GetDescendants()) do
        if value:IsA("BasePart") then
          value.CanCollide = false
        end
      end
    end)
  end
end

local function getHRP()
  local char = localPlayer.Character
  local hrp = char and char:FindFirstChild("HumanoidRootPart")
  local hum = char and char:FindFirstChildOfClass("Humanoid")
  if hrp and hum and hum.Health > 0 then
    return char, hrp
  end
end

local function getChildPath(root, ...)
  local curr = root
  for _, name in ipairs({ ... }) do
    curr = curr and curr:FindFirstChild(name)
  end
  return curr
end

local function getBasePart(obj)
  if not obj then
    return nil
  elseif obj:IsA("BasePart") then
    return obj
  else
    return obj:IsA("Model") and obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
  end
end

local function fireTouch(part)
  local _, hrp = getHRP()
  if not (firetouchinterest and hrp and part and part.Parent) then
    return false
  end
  return pcall(function()
    firetouchinterest(hrp, part, 0)
    task.wait(0.05)
    firetouchinterest(hrp, part, 1)
  end)
end

local function isAvatarMatch(assetUrl)
  if assetUrl == "" then
    return false
  elseif avatarThumbs[assetUrl] then
    return true
  else
    local lower = assetUrl:lower()
    if lower:find("rbxthumb://", 1, true) then
      return lower:find("type=avatar", 1, true) ~= nil and lower:match("[?&/]id=(%d+)") == userIdStr
    end
    return lower:match("userid=(%d+)") == userIdStr
  end
end

local function scoreOwner(obj)
  for attrName, attrVal in pairs(obj:GetAttributes()) do
    if attrName:lower():find("owner")
      and (attrVal == localPlayer.UserId or attrVal == userIdStr or attrVal == localPlayer.Name) then
      return 100
    end
  end

  if obj:IsA("ValueBase") and obj.Name:lower():find("owner") then
    if obj.Value == localPlayer or obj.Value == localPlayer.UserId
      or obj.Value == localPlayer.Name or obj.Value == userIdStr then
      return 100
    end
    return 0
  end

  if obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
    return isAvatarMatch(obj.Image) and 80 or 0
  elseif obj:IsA("Decal") then
    return isAvatarMatch(obj.Texture) and 80 or 0
  elseif obj:IsA("ViewportFrame") then
    return obj:FindFirstChild(localPlayer.Name, true) and 70 or 0
  elseif obj:IsA("TextLabel") then
    return (obj.Text == localPlayer.Name or obj.Text == "@" .. localPlayer.Name) and 60 or 0
  end

  return 0
end

local lastScan = -10
local lockedTycoon, fallbackTycoon

local function getMyTycoon()
  local tycoons = workspace:FindFirstChild("TYCOONS")
  if not tycoons then
    return nil
  end

  if lockedTycoon and lockedTycoon.Parent == tycoons then
    return lockedTycoon
  elseif os.clock() - lastScan < 4 then
    return fallbackTycoon
  else
    lastScan = os.clock()
    local scores = {}

    for _, tycoon in ipairs(tycoons:GetChildren()) do
      local best = scoreOwner(tycoon)
      for _, desc in ipairs(tycoon:GetDescendants()) do
        best = math.max(best, scoreOwner(desc))
      end
      scores[tycoon] = best
    end

    for _, gui in ipairs(playerGui:GetDescendants()) do
      if (gui:IsA("SurfaceGui") or gui:IsA("BillboardGui")) and gui.Adornee then
        for tycoon in pairs(scores) do
          if gui.Adornee:IsDescendantOf(tycoon) then
            for _, desc in ipairs(gui:GetDescendants()) do
              scores[tycoon] = math.max(scores[tycoon], scoreOwner(desc))
            end
          end
        end
      end
    end

    local bestTycoon, bestScore, tie = nil, 0, false
    for tycoon, sc in pairs(scores) do
      if sc > bestScore then
        bestTycoon = tycoon
        bestScore = sc
        tie = false
      elseif sc == bestScore and sc > 0 then
        tie = true
      end
    end

    if bestTycoon and not tie then
      lockedTycoon = bestTycoon
      return bestTycoon
    else
      local _, hrp = getHRP()
      local minDist = math.huge
      fallbackTycoon = nil

      for tycoon in pairs(scores) do
        local atmPart = getBasePart(getChildPath(tycoon, "ACTIVE_TYCOON", "ATM"))
        if hrp and atmPart and (atmPart.Position - hrp.Position).Magnitude < minDist then
          minDist = (atmPart.Position - hrp.Position).Magnitude
          fallbackTycoon = tycoon
        end
      end

      return fallbackTycoon
    end
  end
end

local function isGreenColor(col)
  return col.G > 0.4 and col.G > col.R * 1.25 and col.G > col.B * 1.25
end

-- === INTI AUTO TYCOON ===
local cycleIndex = 0

local function stepAutoTycoon()
  local tycoon = getMyTycoon()
  local cashButtons = tycoon and getChildPath(tycoon, "ACTIVE_TYCOON", "CashButtons")

  if not cashButtons then
    warn("CashButtons tidak ditemukan")
    return
  end

  local readyButtons = {}

  for _, item in ipairs(cashButtons:GetChildren()) do
    local greenPart = nil
    local partsToTouch = {}
    local seen = {}

    local function addPart(p)
      if p and p:IsA("BasePart") and not seen[p] then
        seen[p] = true
        table.insert(partsToTouch, p)
      end
    end

    local boundingBox = item:FindFirstChild("BoundingBox")
    if boundingBox and boundingBox:IsA("BasePart") and isGreenColor(boundingBox.Color) then
      greenPart = boundingBox
    end

    for _, desc in ipairs(item:GetDescendants()) do
      if not greenPart and desc:IsA("BasePart") and desc.Transparency < 0.95 and isGreenColor(desc.Color) then
        greenPart = desc
      end
    end

    if greenPart then
      addPart(greenPart)
      for _, desc in ipairs(item:GetDescendants()) do
        if desc:IsA("TouchTransmitter") then
          addPart(desc.Parent)
        end
      end
      addPart(getChildPath(item, "Parts", "Presser"))
      addPart(boundingBox)

      table.insert(readyButtons, { name = item.Name, parts = partsToTouch })
    end
  end

  if #readyButtons == 0 then
    return
  end

  cycleIndex = cycleIndex % #readyButtons + 1
  local target = readyButtons[cycleIndex]
  local touchedCount = 0

  for _, part in ipairs(target.parts) do
    if fireTouch(part) then
      touchedCount = touchedCount + 1
    end
  end

  print(string.format("[AutoTycoon] %s (%d/%d parts)", target.name, touchedCount, #target.parts))
end

-- Fungsi Claim Tycoon & Auto Detect Tycoon Name
local function claimAndDetectTycoon()
  local _, hrp = getHRP()
  if not hrp then
    return
  end

  local nearestSpawn = nil
  local shortestDistance = math.huge

  for _, item in ipairs(workspace:GetDescendants()) do
    if item:IsA("SpawnLocation") then
      local distance = (hrp.Position - item.Position).Magnitude
      if distance < shortestDistance then
        shortestDistance = distance
        nearestSpawn = item
      end
    end
  end

  if nearestSpawn then
    hrp.CFrame = nearestSpawn.CFrame + Vector3.new(0, TELEPORT_HEIGHT_OFFSET, 0)

    local parentObj = nearestSpawn.Parent
    while parentObj and parentObj ~= workspace do
      if parentObj.Parent and parentObj.Parent.Name == "TYCOONS" then
        lockedTycoon = parentObj
        fallbackTycoon = parentObj
        break
      end
      parentObj = parentObj.Parent
    end
  end
end

local function f4(p6, p7)
  local v14_touch = false

  for index2, value2 in ipairs(p7:GetDescendants()) do
    local v15 = value2

    if v15:IsA("TouchTransmitter") and v15.Parent:IsA("BasePart") and firetouchinterest then
      pcall(function()
        firetouchinterest(p6, v15.Parent, 0)
        firetouchinterest(p6, v15.Parent, 1)
      end)

      v14_touch = true
    elseif v15:IsA("ProximityPrompt") and v15.Enabled then
      if fireproximityprompt then
        pcall(fireproximityprompt, v15)
      else
        pcall(function()
          v15:InputHoldBegin()
          v15:InputHoldEnd()
        end)
      end

      v14_touch = true
    end
  end

  return v14_touch
end

local v16 = f1("TycoonService", "RE", "CollectCash")
local v17 = f1("UGCService", "RF", "GrantUGC")

local function f5()
  v16 = v16 or f1("TycoonService", "RE", "CollectCash")

  if v16 then
    pcall(function() v16:FireServer() end)
  end
end

local function f6(p8)
  v17 = v17 or f1("UGCService", "RF", "GrantUGC")

  if not v17 then
    return false, "NoRemote"
  else
    local v18, v19 = pcall(function() return v17:InvokeServer(p8) end)

    if not v18 then
      v17 = nil
    end

    return v18, v19
  end
end

local function f7(parent2, p9, p10)
  local uiStroke = Instance.new("UIStroke")
  uiStroke.Color = p9 or v13.stroke
  uiStroke.Thickness = p10 or 2
  uiStroke.Transparency = 0
  uiStroke.Parent = parent2
end

local function f8()
  local ugc = playerGui:FindFirstChild("UGC")

  local ugcHolder = ugc and ugc:FindFirstChild("Frame")
    and ugc.Frame:FindFirstChild("UGCHolder")

  return ugcHolder and ugcHolder:FindFirstChild("UGCSlot")
end

local function f9(p11)
  if not p11 then
    return nil
  else
    local findFirstChild = p11:FindFirstChild("ItemDisplay", true)

    if findFirstChild
      and (findFirstChild:IsA("ImageLabel") or findFirstChild:IsA("ImageButton")
        or findFirstChild:IsA("ViewportFrame")) then
      return findFirstChild
    else
      local v20 = nil
      local v21 = nil

      for index3, value3 in ipairs(p11:GetDescendants()) do
        if value3:IsA("ViewportFrame") and not v20 then
          v20 = value3
        elseif (value3:IsA("ImageLabel") or value3:IsA("ImageButton"))
          and value3.Name ~= "TimerLabel" and value3.Name ~= "TitleLabel"
          and value3.Name ~= "StockLabel" then
          if value3.Image ~= "" then
            return value3
          elseif not v21 then
            v21 = value3
          end
        end
      end

      return v20 or v21
    end
  end
end

local function f10(p12)
  local v22 = math.max(0, math.floor(p12))
  local v23 = math.floor(v22 / 3600)
  local v24 = math.floor(v22 % 3600 / 60)
  local v25 = v22 % 60

  if v23 > 0 then
    return ("%02d:%02d:%02d"):format(v23, v24, v25)
  end

  return ("%02d:%02d"):format(v24, v25)
end

local f11

local function f12(p13)
  if not p13 then
    return "-"
  else
    local findFirstChild2 = p13:FindFirstChild("StockLabel", true)

    if findFirstChild2 and findFirstChild2:IsA("TextLabel") then
      local gsub = f11(findFirstChild2.Text):gsub("^[Ss][Tt][Oo][Cc][Kk]%s*:?%s*", "")

      if gsub ~= "" then
        return gsub
      end

      return "-"
    end

    return "-"
  end
end

function f11(p14)
  return tostring(p14 or ""):gsub("^%s*(.-)%s*$", "%1")
end

local function f13(p15)
  if not p15 then
    return "UGC #" .. tostring(v4)
  else
    local findFirstChild3 = p15:FindFirstChild("TitleLabel", true)

    if findFirstChild3 and findFirstChild3:IsA("TextLabel") then
      local v26 = f11(findFirstChild3.Text)

      if v26 ~= "" then
        return v26
      end

      return "UGC #" .. tostring(v4)
    end

    return "UGC #" .. tostring(v4)
  end
end

local function f14(parent3, p16)
  local uiStroke2 = Instance.new("UIStroke")
  uiStroke2.Color = v13.textStroke
  uiStroke2.Thickness = p16 or 1.6
  uiStroke2.Transparency = 0
  uiStroke2.Parent = parent3
end

local function f15(p17)
  if not p17 or p17 == "" then
    return nil
  else
    local upper = tostring(p17):upper()

    if upper:find("CLAIM") or upper:find("READY") or upper:find("FREE") or upper:find("DONE") then
      return 0
    else
      local v27 = {}

      for match in upper:gmatch("%d+") do
        v27[#v27 + 1] = tonumber(match)
      end

      if #v27 == 0 then
        return nil
      elseif #v27 == 1 then
        return v27[1]
      else
        if #v27 == 2 then
          return v27[1] * 60 + v27[2]
        end

        return v27[1] * 3600 + v27[2] * 60 + v27[3]
      end
    end
  end
end

local v28

local function f16()
  local v29 = f8()
  local findFirstChild4 = v29 and v29:FindFirstChild("TimerLabel", true)
  local v30 = os.clock()
  local v31 = v30 - v10
  local textLabel = findFirstChild4
  v10 = v30

  if findFirstChild4 then
    textLabel = findFirstChild4:IsA("TextLabel") and f15(findFirstChild4.Text)
  end

  local v32 = textLabel or nil

  if v32 ~= nil then
    v28 = v32
    return v32 <= 0, f10(v32)
  end

  if v28 ~= nil then
    v28 = math.max(0, v28 - v31)
    return v28 <= 0, f10(v28)
  end

  return false, "--:--"
end

local f17

local function f18(p18)
  if not p18 or not p18.Parent or not p18:IsDescendantOf(workspace) then
    return false
  end

  local v33, v34

  if v9[p18] and os.clock() < v9[p18] then
    return false
  elseif not f17(p18) then
    return false
  else
    v33 = false
    v34 = false

    local function f19(p19)
      if p19:IsA("BasePart") then
        v33 = true

        if p19.Transparency < 0.99 then
          v34 = true
        end
      elseif p19:IsA("ProximityPrompt") and p19.Enabled or p19:IsA("TouchTransmitter") then
        v34 = true
      end
    end

    f19(p18)

    for index4, value4 in ipairs(p18:GetDescendants()) do
      f19(value4)
    end

    return v33 and v34
  end
end

function f17(p20)
  local findFirstChildWhichIsA

  if p20:IsA("BasePart") then
    return p20.CFrame
  elseif p20:IsA("Model") then
    local v35, v36 = pcall(p20.GetPivot, p20)

    if v35 then
      return v36
    end

    findFirstChildWhichIsA = p20:FindFirstChildWhichIsA("BasePart", true)
    return findFirstChildWhichIsA and findFirstChildWhichIsA.CFrame
  else
    findFirstChildWhichIsA = p20:FindFirstChildWhichIsA("BasePart", true)
    return findFirstChildWhichIsA and findFirstChildWhichIsA.CFrame
  end
end

local function f20()
  local tycoons = workspace:FindFirstChild("TYCOONS")

  if not tycoons then
    return {}
  else
    local v37 = {}
    local v38 = {}

    for index5, value5 in ipairs(tycoons:GetDescendants()) do
      if value5.Name:lower():find("gift", 1, true)
        and (value5:IsA("BasePart") or value5:IsA("Model") or value5:IsA("Folder")) then
        local parent4 = value5.Parent

        if not (parent4 and parent4.Name:lower():find("gift", 1, true)) and not v38[value5]
          and f18(value5) then
          v38[value5] = true
          v37[#v37 + 1] = value5
        end
      end
    end

    return v37
  end
end

local function f21(p21)
  local v39 = os.clock()

  local v40 = {
    Vector3.new(0, 2.5, 0), Vector3.zero, Vector3.new(2, 1.5, 0), Vector3.new(-2, 1.5, 0),
  }

  local v41 = 1
  local v42

  while true do
    if v1 and f18(p21) then
      local character2 = localPlayer.Character
      local humanoidRootPart = character2 and character2:FindFirstChild("HumanoidRootPart")
      local v43 = not humanoidRootPart
      local v44 = f17(p21)

      if v43 or not v44 then
        task.wait(0.05)
      else
        local zero = Vector3.zero

        humanoidRootPart.AssemblyLinearVelocity = Vector3.zero
        humanoidRootPart.AssemblyAngularVelocity = zero

        local v45 = v44 + v40[v41]
        v41 = v41 % #v40 + 1

        if not pcall(character2.PivotTo, character2, v45) then
          humanoidRootPart.CFrame = v45
        end

        v42 = f4(humanoidRootPart, p21)
        local count = 0

        while true do
          count = 1 + count

          if not (count <= 3) then
            break
          end

          if not v1 or not f18(p21) then
            return
          end

          runService.Heartbeat:Wait()
        end

        if os.clock() - v39 >= 0.65 then
          break
        end
      end
    else
      return
    end
  end

  if v42 then
    v9[p21] = os.clock() + 3
  end
end

local sourpatchAikooGui2 = Instance.new("ScreenGui")
local sibling = Enum.ZIndexBehavior.Sibling

sourpatchAikooGui2.Name = "SourpatchAikooGui"
sourpatchAikooGui2.ResetOnSpawn = false
sourpatchAikooGui2.IgnoreGuiInset = true
sourpatchAikooGui2.ZIndexBehavior = sibling
sourpatchAikooGui2.Parent = playerGui

local frame = Instance.new("Frame")
local udim = UDim2.new(0, 256, 0, 320)
local udim2 = UDim2.new(0.5, -128, 0.16, 0)

frame.Size = udim
frame.Position = udim2
frame.BackgroundColor3 = v13.bg
frame.BorderSizePixel = 0
frame.Active = true
frame.Parent = sourpatchAikooGui2

f2(frame, 14)
f7(frame, v13.ugcStroke, 2.5)
local frame2 = Instance.new("Frame")
local udim3 = UDim2.new(1, 0, 0, 36)
local bgTop = v13.bgTop

frame2.Size = udim3
frame2.BackgroundColor3 = bgTop
frame2.BorderSizePixel = 0
frame2.Parent = frame

f2(frame2, 14)
f7(frame2, v13.stroke, 2)
local textLabel2 = Instance.new("TextLabel")
local udim4 = UDim2.new(1, -68, 1, 0)
local udim5 = UDim2.new(0, 10, 0, 0)

textLabel2.Size = udim4
textLabel2.Position = udim5
textLabel2.BackgroundTransparency = 1

local text = v13.text
local font = v13.font
local left = Enum.TextXAlignment.Left

textLabel2.Text = "SOURPATCH - AIKOOxVIRGOO"
textLabel2.TextColor3 = text
textLabel2.Font = font
textLabel2.TextSize = 13
textLabel2.TextXAlignment = left
textLabel2.Parent = frame2

f14(textLabel2)

local function f22(text2, p22, backgroundColor3)
  local textButton = Instance.new("TextButton")
  local udim6 = UDim2.new(0, 26, 0, 24)
  local udim7 = UDim2.new(1, p22, 0.5, -12)
  local text3 = v13.text
  local font2 = v13.font

  textButton.Size = udim6
  textButton.Position = udim7
  textButton.BackgroundColor3 = backgroundColor3
  textButton.Text = text2
  textButton.TextColor3 = text3
  textButton.Font = font2
  textButton.TextSize = 13
  textButton.Parent = frame2

  f2(textButton, 8)
  f7(textButton, v13.stroke, 2)
  f14(textButton, 1.4)
  return textButton
end

local v46 = f22("-", -58, v13.action)
local v47 = f22("X", -30, v13.kill)
local v48, v49, v50

frame2.InputBegan:Connect(function(input)
  if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then
    local position = input.Position
    local position2 = frame.Position
    v48 = true
    v49 = position
    v50 = position2

    input.Changed:Connect(function()
      if input.UserInputState == Enum.UserInputState.End then
        v48 = false
      end
    end)
  end
end)

local v51

frame2.InputChanged:Connect(function(input2)
  if input2.UserInputType == Enum.UserInputType.MouseMovement
    or input2.UserInputType == Enum.UserInputType.Touch then
    v51 = input2
  end
end)

userInputService.InputChanged:Connect(function(input3)
  if input3 == v51 and v48 then
    local v52 = input3.Position - v49

    frame.Position = UDim2.new(
      v50.X.Scale, v50.X.Offset + v52.X, v50.Y.Scale, v50.Y.Offset + v52.Y
    )
  end
end)

local frame3 = Instance.new("Frame")
local udim8 = UDim2.new(1, 0, 1, -36)
local udim9 = UDim2.new(0, 0, 0, 36)

frame3.Size = udim8
frame3.Position = udim9
frame3.BackgroundTransparency = 1
frame3.Parent = frame

local frame4 = Instance.new("Frame")
local udim10 = UDim2.new(0, 56, 0, 56)
local udim11 = UDim2.new(0, 8, 0, 4)
local bgTop2 = v13.bgTop

frame4.Size = udim10
frame4.Position = udim11
frame4.BackgroundColor3 = bgTop2
frame4.BorderSizePixel = 0
frame4.Parent = frame3

f2(frame4, 10)
f7(frame4, v13.ugcStroke, 2)
local imageLabel = Instance.new("ImageLabel")
local udim12 = UDim2.new(1, -6, 1, -6)
local udim13 = UDim2.new(0, 3, 0, 3)
local fit = Enum.ScaleType.Fit

imageLabel.Size = udim12
imageLabel.Position = udim13
imageLabel.BackgroundTransparency = 1
imageLabel.ScaleType = fit
imageLabel.Parent = frame4

local viewportFrame = Instance.new("ViewportFrame")
local udim14 = UDim2.new(1, -6, 1, -6)
local udim15 = UDim2.new(0, 3, 0, 3)

viewportFrame.Size = udim14
viewportFrame.Position = udim15
viewportFrame.BackgroundTransparency = 1
viewportFrame.Visible = false
viewportFrame.Parent = frame4

local camera = Instance.new("Camera")
viewportFrame.CurrentCamera = camera
camera.Parent = viewportFrame
local textLabel3 = Instance.new("TextLabel")
local udim16 = UDim2.new(1, -76, 0, 56)
local udim17 = UDim2.new(0, 70, 0, 4)

textLabel3.Size = udim16
textLabel3.Position = udim17
textLabel3.BackgroundTransparency = 1

local text4 = v13.text
local font3 = v13.font
local left2 = Enum.TextXAlignment.Left

textLabel3.Text = [[
Loading UGC...
Stock: -
Timer: --:--]]

textLabel3.TextColor3 = text4
textLabel3.Font = font3
textLabel3.TextSize = 11
textLabel3.TextXAlignment = left2
textLabel3.TextWrapped = true
textLabel3.Parent = frame3

f14(textLabel3, 1.4)
local v53 = ""
local v54 = "UGC #1"
local v55 = "-"

local function f23()
  local v56 = f8()
  v54 = f13(v56)
  v55 = f12(v56)
  local v57 = f9(v56)

  if not v57 then
    imageLabel.Image = ""
    viewportFrame.Visible = false
    return
  end

  if v57:IsA("ImageLabel") or v57:IsA("ImageButton") then
    local v58 = table.concat({
      v57.Name, tostring(v57.Image), tostring(v57.ImageColor3), tostring(v57.ImageRectOffset),
      tostring(v57.ImageRectSize),
    }, "|")

    if v58 == v53 then
      return
    end

    v53 = v58
    viewportFrame.Visible = false
    imageLabel.Visible = true
    local imageColor3 = v57.ImageColor3
    local imageRectOffset = v57.ImageRectOffset
    local imageRectSize = v57.ImageRectSize

    imageLabel.Image = v57.Image
    imageLabel.ImageColor3 = imageColor3
    imageLabel.ImageRectOffset = imageRectOffset
    imageLabel.ImageRectSize = imageRectSize

    return
  elseif v57:IsA("ViewportFrame") then
    local currentCamera = v57.CurrentCamera

    local v59 = "VP:" .. v57.Name .. ":" .. tostring(#v57:GetChildren()) .. ":"
      .. tostring(currentCamera and currentCamera.CFrame or "")

    if v59 == v53 then
      return
    end

    v53 = v59
    imageLabel.Visible = false

    viewportFrame.Visible = true
    viewportFrame:ClearAllChildren()

    camera.Parent = viewportFrame
    viewportFrame.CurrentCamera = camera

    for index6, value6 in ipairs(v57:GetChildren()) do
      local v60 = value6

      if not v60:IsA("Camera") then
        pcall(function() v60:Clone().Parent = viewportFrame end)
      end
    end

    if currentCamera then
      local fieldOfView = currentCamera.FieldOfView
      camera.CFrame = currentCamera.CFrame
      camera.FieldOfView = fieldOfView
    end

    return
  else
    return
  end
end

local function f24(text5, p23, p24, p25, p26)
  local textButton2 = Instance.new("TextButton")
  local udim18 = UDim2.new(0, p25, 0, 30)
  local udim19 = UDim2.new(0, p23, 0, p24)
  local action = v13.action
  local text6 = v13.text
  local font4 = v13.font

  textButton2.Size = udim18
  textButton2.Position = udim19
  textButton2.BackgroundColor3 = action
  textButton2.Text = text5
  textButton2.TextColor3 = text6
  textButton2.Font = font4
  textButton2.TextSize = 13
  textButton2.Parent = frame3

  f2(textButton2, 10)
  f7(textButton2, v13.stroke, 2)
  f14(textButton2, 1.5)
  textButton2.MouseButton1Click:Connect(p26)
end

local function f25(p27, p28, fn, fn2, p29)
  local textButton3 = Instance.new("TextButton")
  local udim20 = UDim2.new(1, -16, 0, 32)
  local udim21 = UDim2.new(0, 8, 0, p28)
  local btnOff = v13.btnOff
  local text7 = v13.text
  local font5 = v13.font

  textButton3.Size = udim20
  textButton3.Position = udim21
  textButton3.BackgroundColor3 = btnOff
  textButton3.Text = p27 .. ": OFF"
  textButton3.TextColor3 = text7
  textButton3.Font = font5
  textButton3.TextSize = 13
  textButton3.Parent = frame3

  f2(textButton3, 10)
  f7(textButton3, v13.stroke, 2)
  f14(textButton3, 1.5)

  textButton3.MouseButton1Click:Connect(function()
    local v61 = not fn()
    fn2(v61)

    textButton3.BackgroundColor3 = v61 and v13.btnOn or v13.btnOff
    textButton3.Text = p27 .. (v61 and ": ON" or ": OFF")

    if v61 and p29 then
      p29()
    end
  end)
end

f25("Auto Gifts", 66, function() return v1 end, function(p30) v1 = p30 end, function()
  if v7 then
    return
  end

  v7 = true
  f3(true)

  task.spawn(function()
    while v1 and running do
      local v62 = f20()

      if #v62 > 0 then
        for index7, value7 in ipairs(v62) do
          if not v1 or not running then
            break
          end

          f21(value7)
        end
      else
        task.wait(0.35)
      end

      runService.Heartbeat:Wait()
    end

    f3(false)
    v7 = false
  end)
end)

f25("Auto Cash", 104, function() return v2 end, function(p31) v2 = p31 end, function()
  if v5 then
    return
  end

  v5 = true

  task.spawn(function()
    while v2 and running do
      f5()
      task.wait(0.25)
    end

    v5 = false
  end)
end)

f25("Auto Claim UGC", 142, function() return v3 end, function(p32) v3 = p32 end, function()
  if v6 then
    return
  end

  v6 = true

  task.spawn(function()
    while v3 and running do
      if f16() then
        task.spawn(f6, v4)
        task.wait(1.2)
      else
        task.wait(0.5)
      end
    end

    v6 = false
  end)
end)

f25("Auto Tycoon", 180, function() return v14 end, function(p33) v14 = p33 end, function()
  if v15_running then
    return
  end

  v15_running = true

  task.spawn(function()
    while running do
      if v14 then
        local ok, err = pcall(stepAutoTycoon)
        if not ok then
          warn("[AutoTycoon Error]: " .. tostring(err))
        end
        task.wait(0.6)
      else
        task.wait(0.2)
      end
    end

    v15_running = false
  end)
end)

local textBox = Instance.new("TextBox")
local udim22 = UDim2.new(0, 46, 0, 30)
local udim23 = UDim2.new(0, 8, 0, 220)
local bgTop3 = v13.bgTop
local text8 = v13.text
local font6 = v13.font

textBox.Size = udim22
textBox.Position = udim23
textBox.BackgroundColor3 = bgTop3
textBox.Text = "1"
textBox.PlaceholderText = "ID"
textBox.TextColor3 = text8
textBox.Font = font6
textBox.TextSize = 13
textBox.Parent = frame3

f2(textBox, 10)
f7(textBox, v13.stroke, 2)
f14(textBox, 1.4)
textBox.FocusLost:Connect(function() v4 = tonumber(textBox.Text) or v4 end)

f24("Claim", 58, 220, 62, claimAndDetectTycoon)
f24("Cash", 124, 220, 60, f5)
f24("UGC", 188, 220, 60, function() task.spawn(f6, v4) end)

task.spawn(function()
  while sourpatchAikooGui2.Parent and running do
    pcall(f23)
    local v63, v64 = f16()

    textLabel3.Text = ([[
%s
Stock: %s
Timer: %s]]):format(v54, v55, v63 and "READY!" or v64)

    task.wait(0.5)
  end
end)

v46.MouseButton1Click:Connect(function()
  v8 = not v8
  v46.Text = v8 and "+" or "-"
  frame3.Visible = not v8
  frame.Size = v8 and UDim2.new(0, 256, 0, 36) or UDim2.new(0, 256, 0, 320)
end)

v47.MouseButton1Click:Connect(function()
  running = false
  v1 = false
  v2 = false
  v3 = false
  v14 = false
  f3(false)
  sourpatchAikooGui2:Destroy()
end)
