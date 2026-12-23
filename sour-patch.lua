-- Load the library
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/Religius-Star/Main/refs/heads/main/ui%20libary/arod.luau"))()

local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local localPlayer = Players.LocalPlayer
local workspace = game:GetService("Workspace")

-- Pengaturan Dasar
local TELEPORT_HEIGHT_OFFSET = 3
local TELEPORT_DELAY = 0.5
local SCAN_COOLDOWN = 0.2
local GIFT_CHECK_DELAY = 2
local REBIRTH_CHECK_DELAY = 2

-- Inisialisasi status menggunakan getgenv() untuk Auto Save
if getgenv().AutoPlayState == nil then getgenv().AutoPlayState = false end
if getgenv().AutoTycoonState == nil then getgenv().AutoTycoonState = false end
if getgenv().AutoATMState == nil then getgenv().AutoATMState = false end
if getgenv().AutoUGCState == nil then getgenv().AutoUGCState = false end
if getgenv().AutoGiftState == nil then getgenv().AutoGiftState = false end
if getgenv().AutoRebirthState == nil then getgenv().AutoRebirthState = false end
if getgenv().ActiveTycoonName == nil then getgenv().ActiveTycoonName = "Tycoon2" end

-- Helper untuk mengambil folder Services Knit jika tersedia
local function getKnitServicesFolder()
    local services = nil
    pcall(function()
        services = ReplicatedStorage:WaitForChild("Packages", 3)
            :WaitForChild("_Index", 3)
            :WaitForChild("sleitnick_knit@1.7.0", 3)
            :WaitForChild("knit", 3)
            :WaitForChild("Services", 3)
    end)
    return services
end

local knitServices = getKnitServicesFolder()

-- Helper mencari remote berdasarkan kemungkinan nama service & remote
local function findKnitRemote(serviceNames, remoteNames)
    if not knitServices then return nil end
    for _, svcName in ipairs(serviceNames) do
        local svc = knitServices:FindFirstChild(svcName)
        if svc then
            for _, folderName in ipairs({ "RE", "RF" }) do
                local folder = svc:FindFirstChild(folderName)
                if folder then
                    for _, remName in ipairs(remoteNames) do
                        local rem = folder:FindFirstChild(remName)
                        if rem and (rem:IsA("RemoteEvent") or rem:IsA("RemoteFunction")) then
                            return rem
                        end
                    end
                end
            end
        end
    end
    return nil
end

-- Helper mengeksekusi RemoteEvent atau RemoteFunction secara aman
local function triggerRemote(remote, ...)
    if not remote then return false end
    local args = { ... }
    local ok = pcall(function()
        if remote:IsA("RemoteEvent") then
            remote:FireServer(unpack(args))
        elseif remote:IsA("RemoteFunction") then
            remote:InvokeServer(unpack(args))
        end
    end)
    return ok
end

-- Path RemoteEvent CollectCash Knit (ATM)
local collectCashRemote = findKnitRemote({ "TycoonService" }, { "CollectCash" })

-- Path RemoteFunction GrantUGC Knit (UGC)
local grantUGCRF = findKnitRemote({ "UGCService" }, { "GrantUGC" })

-- Path Remote Auto Gift (sesuaikan bila nama di game berbeda)
local giftRemote = findKnitRemote(
    { "GiftService", "PlaytimeGiftService", "RewardService", "DailyGiftService", "FreeGiftService" },
    { "ClaimGift", "ClaimAllGifts", "ClaimPlaytimeGift", "CollectGift", "GetGift", "Claim" }
)

-- Path Remote Auto Rebirth (sesuaikan bila nama di game berbeda)
local rebirthRemote = findKnitRemote(
    { "RebirthService", "PrestigeService", "TycoonService", "PlayerService" },
    { "Rebirth", "DoRebirth", "RequestRebirth", "Prestige", "PerformRebirth" }
)

local function getCharacter()
    local character = localPlayer.Character
    if character and character:FindFirstChild("HumanoidRootPart") then
        return character
    end
    return nil
end

-- Fungsi Pengecekan Folder CashButtons
local function getCashButtonsFolder()
    local tycoonsFolder = workspace:FindFirstChild("TYCOONS")
    if tycoonsFolder then
        local activeTycoon = tycoonsFolder:FindFirstChild(getgenv().ActiveTycoonName)
        if activeTycoon then
            local activeSub = activeTycoon:FindFirstChild("ACTIVE_TYCOON")
            if activeSub then
                local cashButtons = activeSub:FindFirstChild("CashButtons")
                if cashButtons then return cashButtons end
            end
        end

        for _, tycoon in ipairs(tycoonsFolder:GetChildren()) do
            local activeSub = tycoon:FindFirstChild("ACTIVE_TYCOON")
            if activeSub then
                local cashButtons = activeSub:FindFirstChild("CashButtons")
                if cashButtons then
                    getgenv().ActiveTycoonName = tycoon.Name
                    return cashButtons
                end
            end
        end
    end

    for _, item in ipairs(workspace:GetDescendants()) do
        if item.Name == "CashButtons" and item.Parent and item.Parent.Name == "ACTIVE_TYCOON" then
            return item
        end
    end

    return nil
end

-- Fungsi Pengecekan Warna Hijau pada Tombol Tycoon
local function isGreenColor(color)
    return color.G > 0.5 and color.G > (color.R * 1.2) and color.G > (color.B * 1.2)
end

-- Pencarian Auto Tycoon Khusus Tombol Hijau
local function findGreenTycoonPart()
    local cashButtonsFolder = getCashButtonsFolder()
    local character = getCharacter()
    if not cashButtonsFolder or not character then return nil end

    local hrp = character.HumanoidRootPart
    local nearestPartCFrame = nil
    local shortestDistance = math.huge

    for _, item in ipairs(cashButtonsFolder:GetDescendants()) do
        if item:IsA("BasePart") then
            if item.Transparency < 1 then
                if isGreenColor(item.Color) then
                    local distance = (hrp.Position - item.Position).Magnitude
                    if distance < shortestDistance then
                        shortestDistance = distance
                        nearestPartCFrame = item.CFrame
                    end
                end
            end
        end
    end
    return nearestPartCFrame
end

-- Fungsi Claim Tycoon & Auto Detect Tycoon Name
local function claimAndDetectTycoon()
    local character = getCharacter()
    if not character then return end

    local hrp = character.HumanoidRootPart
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
                getgenv().ActiveTycoonName = parentObj.Name
                break
            end
            parentObj = parentObj.Parent
        end
    end
end

-- Fungsi Auto Gift
local function runAutoGiftStep()
    if giftRemote then
        triggerRemote(giftRemote)
        for slot = 1, 12 do
            if not getgenv().AutoGiftState then break end
            triggerRemote(giftRemote, slot)
        end
    end
end

-- Fungsi Auto Rebirth
local function runAutoRebirthStep()
    if rebirthRemote then
        triggerRemote(rebirthRemote)
    end
end

-- Fungsi Server Hop
local function serverHop()
    local gameId = game.PlaceId
    local serversAPI = "https://games.roblox.com/v1/games/" .. gameId .. "/servers/Public?sortOrder=Asc&limit=100"

    local success, response = pcall(function()
        return HttpService:JSONDecode(game:HttpGet(serversAPI))
    end)

    if success and response and response.data then
        local servers = {}
        for _, s in ipairs(response.data) do
            if type(s) == "table" and s.maxPlayers and s.playing and s.playing < s.maxPlayers and s.id ~= game.JobId then
                table.insert(servers, s.id)
            end
        end

        if #servers > 0 then
            local randomServer = servers[math.random(1, #servers)]
            TeleportService:TeleportToPlaceInstance(gameId, randomServer, localPlayer)
        end
    end
end

-- Background Loop: Auto Tycoon (Teleport hanya jika tombol hijau)
task.spawn(function()
    while true do
        if getgenv().AutoTycoonState then
            local targetCFrame = findGreenTycoonPart()
            local character = getCharacter()

            if targetCFrame and character and character:FindFirstChild("HumanoidRootPart") then
                character.HumanoidRootPart.CFrame = targetCFrame + Vector3.new(0, TELEPORT_HEIGHT_OFFSET, 0)
                task.wait(TELEPORT_DELAY)
            else
                task.wait(SCAN_COOLDOWN)
            end
        else
            task.wait(0.2)
        end
    end
end)

-- Background Loop: Auto ATM
task.spawn(function()
    while true do
        if getgenv().AutoATMState then
            if collectCashRemote then
                pcall(function()
                    collectCashRemote:FireServer()
                end)
            end
            task.wait(1)
        else
            task.wait(0.2)
        end
    end
end)

-- Background Loop: Auto UGC Claim
task.spawn(function()
    while true do
        if getgenv().AutoUGCState then
            if grantUGCRF then
                local args = { 1 }
                pcall(function()
                    grantUGCRF:InvokeServer(unpack(args))
                end)
            end
            task.wait()
        else
            task.wait()
        end
    end
end)

-- Background Loop: Auto Gift
task.spawn(function()
    while true do
        if getgenv().AutoGiftState then
            runAutoGiftStep()
            task.wait(GIFT_CHECK_DELAY)
        else
            task.wait(0.2)
        end
    end
end)

-- Background Loop: Auto Rebirth
task.spawn(function()
    while true do
        if getgenv().AutoRebirthState then
            runAutoRebirthStep()
            task.wait(REBIRTH_CHECK_DELAY)
        else
            task.wait(0.2)
        end
    end
end)

-- ============================================================
-- MEMBUAT WINDOW MENGGUNAKAN AROD UI
-- ============================================================
local Window = Library:CreateWindow("Tycoon & UGC Manager", "shield")

Window:Section("─── Automation Controls ───")

local isSyncingToggles = false
local subToggles = {}

local function setToggleState(toggleObj, state)
    if type(toggleObj) == "table" then
        if type(toggleObj.Set) == "function" then
            pcall(function() toggleObj:Set(state) end)
        elseif type(toggleObj.SetValue) == "function" then
            pcall(function() toggleObj:SetValue(state) end)
        elseif toggleObj.State ~= nil then
            toggleObj.State = state
        end
    end
end

local function applyAllAutomation(enabled)
    isSyncingToggles = true
    getgenv().AutoPlayState = enabled
    getgenv().AutoTycoonState = enabled
    getgenv().AutoATMState = enabled
    getgenv().AutoUGCState = enabled
    getgenv().AutoGiftState = enabled
    getgenv().AutoRebirthState = enabled

    for _, t in ipairs(subToggles) do
        setToggleState(t, enabled)
    end
    isSyncingToggles = false
end

local function refreshAutoPlayFromSubs()
    if isSyncingToggles then return end
    local allOn = getgenv().AutoTycoonState
        and getgenv().AutoATMState
        and getgenv().AutoUGCState
        and getgenv().AutoGiftState
        and getgenv().AutoRebirthState

    getgenv().AutoPlayState = allOn
end

-- Master Toggle: Auto Play (Aktifkan / Matikan Semua Fitur Sekaligus)
Window:Toggle("Auto Play (All-in-One)", getgenv().AutoPlayState, function(v)
    if isSyncingToggles then return end
    applyAllAutomation(v)
end, "flame")

-- Toggle Auto Tycoon (Teleport khusus hijau)
table.insert(subToggles, Window:Toggle("Auto Tycoon (Green Only)", getgenv().AutoTycoonState, function(v)
    getgenv().AutoTycoonState = v
    refreshAutoPlayFromSubs()
end, "zap"))

-- Toggle Auto ATM (RemoteEvent)
table.insert(subToggles, Window:Toggle("Auto ATM (Remote)", getgenv().AutoATMState, function(v)
    getgenv().AutoATMState = v
    refreshAutoPlayFromSubs()
end, "play"))

-- Toggle Auto UGC Claim
table.insert(subToggles, Window:Toggle("Auto UGC Claim", getgenv().AutoUGCState, function(v)
    getgenv().AutoUGCState = v
    refreshAutoPlayFromSubs()
end, "shopping-bag"))

-- Toggle Auto Gift
table.insert(subToggles, Window:Toggle("Auto Gift", getgenv().AutoGiftState, function(v)
    getgenv().AutoGiftState = v
    refreshAutoPlayFromSubs()
end, "gift"))

-- Toggle Auto Rebirth
table.insert(subToggles, Window:Toggle("Auto Rebirth", getgenv().AutoRebirthState, function(v)
    getgenv().AutoRebirthState = v
    refreshAutoPlayFromSubs()
end, "repeat"))

-- Button Claim Tycoon
Window:Button("Claim Tycoon (Auto Detect)", function()
    claimAndDetectTycoon()
end, "user")

-- Button Server Hop
Window:Button("Server Hop", function()
    serverHop()
end, "keyboard")

-- Start the Library
Library:Start()