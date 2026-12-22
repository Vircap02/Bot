--[[
    ============================================================
    IPUY HUB - Wonder Chase Instant UGC & Coins
    ============================================================
    Game    : [Free UGC] BBC Wonder Chase (place 16351911381)
    Features:
      - Instant UGC  : fires CheckUGCAward once with the active event key
                       and the selected target asset.
      - Auto Claim   : keeps retrying CheckUGCAward while stock is 0 / cooldown.
      - Buy 0R$      : MarketplaceService:PromptPurchase for the selected asset.
      - Target       : cycle through active UGC assets (PROCUgc10..13).
      - Auto Coins   : loops DataManagementService.RF.AddCoins(100).

    Notes:
      - Run INSIDE Wonder Chase after the character spawns.
      - CheckUGCAward is rate-limited by the server: after a few rapid calls
        it returns nil for a short cooldown. Auto Claim waits between tries.
      - "Out of stock for current period" means the current stock period is 0;
        leave Auto Claim ON and it keeps trying until stock opens.
      - Some executors (e.g. Real) block MarketplaceService:PromptPurchase;
        use Instant UGC / Auto Claim there instead.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local LP = Players.LocalPlayer
local COINS_STEP = 100
local COINS_INTERVAL = 0.35
local COINS_CAP = 100000000
local CLAIM_INTERVAL = 2.6

local COLORS = {
    Pink = Color3.fromRGB(255, 92, 170),
    Yellow = Color3.fromRGB(255, 209, 46),
    Dark = Color3.fromRGB(24, 18, 30),
    Panel = Color3.fromRGB(38, 27, 48),
    Text = Color3.fromRGB(255, 245, 250),
    Muted = Color3.fromRGB(196, 178, 208),
    Green = Color3.fromRGB(108, 255, 92),
    Red = Color3.fromRGB(255, 96, 96),
}

local function getServices()
    local ok, rs = pcall(function()
        return ReplicatedStorage:WaitForChild("Packages", 5)
            :WaitForChild("Knit", 5)
            :WaitForChild("Services", 5)
            :WaitForChild("DataManagementService", 5)
            :WaitForChild("RF", 5)
    end)
    if not ok or not rs then return nil, nil end
    local modules = ReplicatedStorage:FindFirstChild("Modules")
    local limited = modules and modules:FindFirstChild("LimitedUGC")
    local toolsMod = limited and limited:FindFirstChild("LimitedUGCTools")
    return rs, toolsMod
end

local RF, ToolsModule = getServices()
if not RF then
    warn("[IPUY Wonder Chase] Knit DataManagementService not found. Join Wonder Chase first.")
    return
end

local function deepcopy(v)
    if type(v) ~= "table" then return v end
    local out = {}
    for k, val in pairs(v) do out[k] = deepcopy(val) end
    return out
end

local function getActiveUGCs()
    if not ToolsModule then
        local modules = ReplicatedStorage:FindFirstChild("Modules")
        local limited = modules and modules:FindFirstChild("LimitedUGC")
        ToolsModule = limited and limited:FindFirstChild("LimitedUGCTools")
    end
    if not ToolsModule then return {} end
    local ok, data = pcall(function()
        local tools = require(ToolsModule)
        if tools.GetUGCPanelData then
            return tools:GetUGCPanelData()
        end
        return {}
    end)
    if ok and type(data) == "table" then return data end
    return {}
end

local productNames = {}
local function getAssetName(assetId)
    if productNames[assetId] then return productNames[assetId] end
    local ok, info = pcall(function()
        return MarketplaceService:GetProductInfo(assetId, Enum.InfoType.Asset)
    end)
    local name = (ok and type(info) == "table" and info.Name) or ("Asset " .. tostring(assetId))
    productNames[assetId] = name
    return name
end

local state = {
    ugcs = {},
    targetIndex = 1,
    autoClaim = false,
    autoCoins = false,
    coins = 0,
    lastResult = "Ready",
    alive = true,
}

local function refreshUGCs()
    state.ugcs = getActiveUGCs()
    if #state.ugcs == 0 then
        state.targetIndex = 1
    elseif state.targetIndex > #state.ugcs then
        state.targetIndex = 1
    end
end

local function currentTarget()
    return state.ugcs[state.targetIndex]
end

refreshUGCs()

local okCoins, startCoins = pcall(function() return RF.GetCoins:InvokeServer() end)
if okCoins and type(startCoins) == "number" then state.coins = startCoins end

local oldGui = LP.PlayerGui:FindFirstChild("IPUY_WonderChase")
if oldGui then oldGui:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "IPUY_WonderChase"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 999999
gui.Parent = LP.PlayerGui

local frame = Instance.new("Frame")
frame.Name = "Main"
frame.Size = UDim2.fromOffset(390, 400)
frame.Position = UDim2.new(0, 28, 0.5, -200)
frame.BackgroundColor3 = COLORS.Dark
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui

local stroke = Instance.new("UIStroke")
stroke.Color = COLORS.Pink
stroke.Thickness = 2
stroke.Parent = frame

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = frame

local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, 0, 0, 40)
header.BackgroundColor3 = COLORS.Panel
header.BorderSizePixel = 0
header.Parent = frame

local headerCorner = Instance.new("UICorner")
headerCorner.CornerRadius = UDim.new(0, 12)
headerCorner.Parent = header

local headerFix = Instance.new("Frame")
headerFix.Size = UDim2.new(1, 0, 0, 14)
headerFix.Position = UDim2.new(0, 0, 1, -14)
headerFix.BackgroundColor3 = COLORS.Panel
headerFix.BorderSizePixel = 0
headerFix.Parent = header

local title = Instance.new("TextLabel")
title.Text = "IPUY  WONDER CHASE"
title.Font = Enum.Font.GothamBlack
title.TextSize = 15
title.TextColor3 = COLORS.Yellow
title.BackgroundTransparency = 1
title.TextXAlignment = Enum.TextXAlignment.Left
title.Position = UDim2.new(0, 14, 0, 0)
title.Size = UDim2.new(1, -100, 1, 0)
title.Parent = header

local minBtn = Instance.new("TextButton")
minBtn.Text = "-"
minBtn.Font = Enum.Font.GothamBlack
minBtn.TextSize = 16
minBtn.TextColor3 = COLORS.Text
minBtn.BackgroundColor3 = COLORS.Dark
minBtn.BorderSizePixel = 0
minBtn.Position = UDim2.new(1, -72, 0, 7)
minBtn.Size = UDim2.fromOffset(26, 26)
minBtn.Parent = header
local minCorner = Instance.new("UICorner")
minCorner.CornerRadius = UDim.new(0, 6)
minCorner.Parent = minBtn

local closeBtn = Instance.new("TextButton")
closeBtn.Text = "X"
closeBtn.Font = Enum.Font.GothamBlack
closeBtn.TextSize = 14
closeBtn.TextColor3 = COLORS.Text
closeBtn.BackgroundColor3 = COLORS.Pink
closeBtn.BorderSizePixel = 0
closeBtn.Position = UDim2.new(1, -40, 0, 7)
closeBtn.Size = UDim2.fromOffset(26, 26)
closeBtn.Parent = header
local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 6)
closeCorner.Parent = closeBtn

local body = Instance.new("Frame")
body.Name = "Body"
body.Size = UDim2.new(1, 0, 1, -40)
body.Position = UDim2.new(0, 0, 0, 40)
body.BackgroundTransparency = 1
body.Parent = frame

local function makeLabel(text, y, height, color, size)
    local lbl = Instance.new("TextLabel")
    lbl.Text = text
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = size or 12
    lbl.TextColor3 = color or COLORS.Text
    lbl.BackgroundTransparency = 1
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextWrapped = true
    lbl.Position = UDim2.new(0, 14, 0, y)
    lbl.Size = UDim2.new(1, -28, 0, height or 18)
    lbl.Parent = body
    return lbl
end

local function makeButton(text, x, y, w, h, color)
    local btn = Instance.new("TextButton")
    btn.Text = text
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.TextColor3 = COLORS.Text
    btn.BackgroundColor3 = color or COLORS.Panel
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = true
    btn.Position = UDim2.fromOffset(x, y)
    btn.Size = UDim2.fromOffset(w, h)
    btn.Parent = body
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 8)
    c.Parent = btn
    return btn
end

local coinsLabel = makeLabel("Coins: loading...", 10, 18, COLORS.Yellow, 13)
local eventLabel = makeLabel("Active event: -", 32, 18, COLORS.Text, 12)
local targetLabel = makeLabel("Target UGC: -", 52, 32, COLORS.Muted, 12)

local targetBtn = makeButton("TARGET: NEXT", 14, 90, 112, 30, COLORS.Panel)
local refreshBtn = makeButton("REFRESH", 132, 90, 90, 30, COLORS.Panel)

local instantBtn = makeButton("INSTANT UGC", 14, 128, 176, 36, COLORS.Yellow)
instantBtn.TextColor3 = COLORS.Dark
local buyBtn = makeButton("BUY 0R$", 198, 128, 176, 36, COLORS.Panel)

local claimBtn = makeButton("AUTO CLAIM: OFF", 14, 172, 176, 34, COLORS.Pink)
local coinsBtn = makeButton("AUTO COINS: OFF", 198, 172, 176, 34, COLORS.Pink)

local statusTitle = makeLabel("STATUS", 218, 16, COLORS.Muted, 11)
local statusLabel = makeLabel("Ready", 236, 44, COLORS.Green, 12)
local hintLabel = makeLabel("Instant UGC fires CheckUGCAward once. Auto Claim retries while stock is 0. Auto Coins adds 100 per tick.", 292, 48, COLORS.Muted, 11)

local function setStatus(text, color)
    state.lastResult = text
    if statusLabel and statusLabel.Parent then
        statusLabel.Text = text
        statusLabel.TextColor3 = color or COLORS.Text
    end
end

local function updateHeader()
    if not gui.Parent then return end
    coinsLabel.Text = "Coins: " .. tostring(state.coins)
    local ev = state.ugcs[1]
    if ev then
        eventLabel.Text = "Active event: " .. tostring(ev.UGCName) .. " (asset " .. tostring(ev.AssetID) .. ")"
    else
        eventLabel.Text = "Active event: not found (join Wonder Chase)"
    end
    local tgt = currentTarget()
    if tgt then
        targetLabel.Text = "Target UGC: " .. getAssetName(tgt.AssetID) .. " [" .. tostring(tgt.UGCName) .. "]"
    else
        targetLabel.Text = "Target UGC: -"
    end
    claimBtn.Text = "AUTO CLAIM: " .. (state.autoClaim and "ON" or "OFF")
    claimBtn.BackgroundColor3 = state.autoClaim and COLORS.Green or COLORS.Pink
    claimBtn.TextColor3 = state.autoClaim and COLORS.Dark or COLORS.Text
    coinsBtn.Text = "AUTO COINS: " .. (state.autoCoins and "ON" or "OFF")
    coinsBtn.BackgroundColor3 = state.autoCoins and COLORS.Green or COLORS.Pink
    coinsBtn.TextColor3 = state.autoCoins and COLORS.Dark or COLORS.Text
end

local function buildClaimPayload()
    local tgt = currentTarget()
    if not tgt then return nil, nil end
    local payload = deepcopy(tgt)
    payload.canClaimUgc = true
    payload.wasInTop200 = true
    payload.isInTodayTopUgcLeaderboard = true
    payload.isCurrentUGC = true
    payload.hasClaimedUgc = false
    payload.totalDrops = 1
    payload.playerScore = "999999"
    payload.claimTimeRemaining = 0
    return payload, tgt.AssetID
end

local RESPONSE_TEXT = {
    ["Already owned"] = "Already owned",
    ["Out of stock"] = "Sold out",
    ["Out of stock for current period"] = "Out of stock for current period",
    ["Prompt failed, 0 remaining items"] = "Sold out",
    ["Prompted"] = "Prompt shown - check Roblox purchase popup",
}

local function tryClaimOnce()
    local payload, keyAsset = buildClaimPayload()
    if not payload then
        setStatus("No active UGC data found.", COLORS.Red)
        return false
    end
    local ok, res = pcall(function()
        return RF.CheckUGCAward:InvokeServer(keyAsset, payload)
    end)
    if not ok then
        setStatus("Server error: " .. tostring(res), COLORS.Red)
        return false
    end
    if res == nil then
        setStatus("No response (cooldown). Retrying...", COLORS.Yellow)
        return false
    end
    local label = RESPONSE_TEXT[res] or tostring(res)
    if res == "Prompted" then
        setStatus(label, COLORS.Green)
        return true
    elseif res == "Already owned" then
        setStatus(label, COLORS.Green)
        return true
    elseif res == "Out of stock for current period" then
        setStatus(label .. " - waiting for reset/stock", COLORS.Yellow)
    elseif res == "Out of stock" or res == "Prompt failed, 0 remaining items" then
        setStatus(label, COLORS.Yellow)
    else
        setStatus(label, COLORS.Text)
    end
    return false
end

local function refreshCoins()
    local ok, c = pcall(function() return RF.GetCoins:InvokeServer() end)
    if ok and type(c) == "number" then
        state.coins = c
    end
end

targetBtn.MouseButton1Click:Connect(function()
    refreshUGCs()
    if #state.ugcs == 0 then
        setStatus("No active UGC found.", COLORS.Red)
        return
    end
    state.targetIndex = (state.targetIndex % #state.ugcs) + 1
    updateHeader()
    setStatus("Target set to " .. tostring(currentTarget().UGCName), COLORS.Text)
end)

refreshBtn.MouseButton1Click:Connect(function()
    refreshUGCs()
    refreshCoins()
    updateHeader()
    setStatus("Refreshed. " .. tostring(#state.ugcs) .. " active UGC(s).", COLORS.Text)
end)

instantBtn.MouseButton1Click:Connect(function()
    refreshUGCs()
    updateHeader()
    setStatus("Claiming " .. (currentTarget() and tostring(currentTarget().UGCName) or "?") .. "...", COLORS.Yellow)
    task.spawn(function()
        tryClaimOnce()
    end)
end)

buyBtn.MouseButton1Click:Connect(function()
    local tgt = currentTarget()
    if not tgt then
        setStatus("No active UGC found.", COLORS.Red)
        return
    end
    local ok, err = pcall(function()
        return MarketplaceService:PromptPurchase(LP, tgt.AssetID)
    end)
    if ok then
        setStatus("Purchase prompt requested for " .. tostring(tgt.UGCName), COLORS.Green)
    else
        setStatus("Prompt blocked: " .. tostring(err), COLORS.Red)
    end
end)

claimBtn.MouseButton1Click:Connect(function()
    state.autoClaim = not state.autoClaim
    updateHeader()
    if state.autoClaim then
        setStatus("Auto Claim ON - trying...", COLORS.Yellow)
        task.spawn(function()
            while state.alive and state.autoClaim and gui.Parent do
                local done = tryClaimOnce()
                if done then
                    state.autoClaim = false
                    if gui.Parent then updateHeader() end
                    break
                end
                task.wait(CLAIM_INTERVAL)
            end
        end)
    else
        setStatus("Auto Claim OFF.", COLORS.Text)
    end
end)

coinsBtn.MouseButton1Click:Connect(function()
    state.autoCoins = not state.autoCoins
    updateHeader()
    if state.autoCoins then
        setStatus("Auto Coins ON - adding " .. tostring(COINS_STEP) .. " per tick...", COLORS.Yellow)
        task.spawn(function()
            local tick = 0
            while state.alive and state.autoCoins and gui.Parent do
                if state.coins < COINS_CAP then
                    pcall(function() RF.AddCoins:InvokeServer(COINS_STEP) end)
                end
                tick += 1
                if tick % 8 == 0 then
                    refreshCoins()
                else
                    state.coins = math.min(COINS_CAP, state.coins + COINS_STEP)
                end
                if gui.Parent then updateHeader() end
                task.wait(COINS_INTERVAL)
            end
        end)
    else
        refreshCoins()
        updateHeader()
        setStatus("Auto Coins OFF. Coins: " .. tostring(state.coins), COLORS.Text)
    end
end)

minBtn.MouseButton1Click:Connect(function()
    body.Visible = not body.Visible
    frame.Size = body.Visible and UDim2.fromOffset(390, 400) or UDim2.fromOffset(390, 40)
    minBtn.Text = body.Visible and "-" or "+"
end)

closeBtn.MouseButton1Click:Connect(function()
    state.alive = false
    state.autoClaim = false
    state.autoCoins = false
    gui:Destroy()
end)

updateHeader()
setStatus("Ready. Target: " .. (currentTarget() and tostring(currentTarget().UGCName) or "-"), COLORS.Green)
task.spawn(function()
    while state.alive and gui.Parent do
        task.wait(5)
        if not state.autoCoins then refreshCoins() end
        if gui.Parent then updateHeader() end
    end
end)