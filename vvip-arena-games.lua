-- Auto Play + Status UGC + Preview + Target Win (UI: Vircap02 Hub Library)
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/Vircap02/Library/main/library.lua"))()

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Remotes = ReplicatedStorage:WaitForChild("Ayam"):WaitForChild("Remotes")
local Tap = Remotes:WaitForChild("Tap")
local ArenaUpdate = Remotes:WaitForChild("ArenaUpdate")
local ArenaWorld = Remotes:WaitForChild("ArenaWorld")
local ArenaChoice = Remotes:WaitForChild("ArenaChoice")
local UgcAyam = ReplicatedStorage:WaitForChild("UgcAyam")
local UgcAction = UgcAyam:WaitForChild("Action")
local UgcEvent = UgcAyam:WaitForChild("Event")
local Preview = UgcAyam:WaitForChild("Preview")
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local OPPONENT = "Bot"
local TARGET = {Backpack = 500, Hat = 550}

local autoPlay = false
local delayTime, rematchDelay, arenaId = 0.5, 3, 3
local waiting, alive, session = false, true, 0
local ugcData = nil

local Window = Library.new({judul = "Ayam Battle", config = "AyamBattle", perGame = true})
local MainTab = Window:Tab("Utama")
local SettingTab = Window:Tab("Pengaturan")

-- ===== STATUS (paling atas) =====
local ugcStatus = MainTab:Status("Hadiah UGC", {
    {"Total Win", "..."},
    {"Backpack", "..."},
    {"Stok Backpack", "..."},
    {"Hat", "..."},
    {"Stok Hat", "..."},
})

-- ===== PREVIEW 3D UGC =====
local function findCard()
    local roots = {playerGui}
    if gethui then table.insert(roots, gethui()) end
    pcall(function() table.insert(roots, game:GetService("CoreGui")) end)

    for _, root in roots do
        local gui = root:FindFirstChild("Hub_AyamBattle_" .. game.PlaceId, true)
        if gui then
            for _, obj in gui:GetDescendants() do
                if obj:IsA("TextLabel") and obj.Text == "HADIAH UGC" then
                    return obj.Parent
                end
            end
        end
    end
end

local views = {}

local function createPreview()
    local card = findCard()
    if not card then
        warn("[UGC] kartu status tidak ditemukan")
        return
    end

    local holder = Instance.new("Frame")
    holder.Size = UDim2.new(1, 0, 0, 90)
    holder.BackgroundTransparency = 1
    holder.LayoutOrder = 100
    holder.Parent = card

    for index, name in {"Backpack", "Hat"} do
        local view = Instance.new("ViewportFrame")
        view.Size = UDim2.new(0.5, -4, 1, 0)
        view.Position = UDim2.new((index - 1) * 0.5, (index - 1) * 4, 0, 0)
        view.BackgroundTransparency = 1
        view.Ambient = Color3.fromRGB(190, 190, 190)
        view.LightColor = Color3.new(1, 1, 1)
        view.Parent = holder

        local source = Preview:WaitForChild(name, 5)
        if source then
            local world = Instance.new("WorldModel")
            world.Parent = view

            local model = source:Clone()
            model.Parent = world

            local camera = Instance.new("Camera")
            camera.FieldOfView = 30
            camera.Parent = view
            view.CurrentCamera = camera

            local box, size = model:GetBoundingBox()
            table.insert(views, {camera = camera, center = box.Position, distance = size.Magnitude * 1.9})
        else
            warn("[UGC] preview tidak ada:", name)
        end
    end
end

local spin = RunService.RenderStepped:Connect(function()
    local angle = os.clock() * 0.9
    for _, v in views do
        local offset = Vector3.new(math.sin(angle), 0.25, math.cos(angle)) * v.distance
        v.camera.CFrame = CFrame.lookAt(v.center + offset, v.center)
    end
end)

task.spawn(createPreview)

-- ===== LOGIKA =====
local function inBattle()
    local battle = playerGui:FindFirstChild("AyamBattle")
    local hud = battle and battle:FindFirstChild("HUD")
    return battle ~= nil and battle.Enabled and hud ~= nil and hud.Visible
end

local function cancelRematch()
    waiting = false
    session += 1
end

local function rematch()
    if not autoPlay or waiting or not alive then return end
    waiting = true
    session += 1
    local current = session

    task.spawn(function()
        for _ = 1, 5 do
            task.wait(rematchDelay)
            if current ~= session or not alive then return end
            ArenaChoice:FireServer(arenaId, OPPONENT)
        end
        if current == session then waiting = false end
    end)
end

local function refreshUgc()
    UgcAction:FireServer("Status")
end

local function renderUgc()
    if not ugcData then return end
    local wins = ugcData.wins or 0
    ugcStatus:Update("Total Win", wins)

    for _, key in {"Backpack", "Hat"} do
        local item = ugcData.items and ugcData.items[key]
        if item then
            local target = TARGET[key]
            local progress = math.min(wins, target) .. "/" .. target
            local state

            if item.owned then
                state = "DIKLAIM"
            elseif item.left and item.left <= 0 then
                state = "HABIS | " .. progress
            elseif wins >= target then
                state = "TERCAPAI | " .. progress
            else
                state = progress .. " (-" .. (target - wins) .. ")"
            end

            ugcStatus:Update(key, state)
            ugcStatus:Update("Stok " .. key, (item.left or 0) .. "/" .. (item.max or 0))
        end
    end
end

local updateConnection = ArenaUpdate.OnClientEvent:Connect(function(data)
    if type(data) ~= "table" or not data.You then return end

    if data.Phase == "Countdown" then
        cancelRematch()
    elseif data.Phase == "Target" and autoPlay then
        local number = data.Round
        task.delay(delayTime, function()
            if autoPlay and alive then
                Tap:FireServer(number)
            end
        end)
    end
end)

local worldConnection = ArenaWorld.OnClientEvent:Connect(function(event, id)
    if id == arenaId and (event == "End" or event == "Clear") then
        rematch()
        task.delay(2, function()
            if alive then refreshUgc() end
        end)
    end
end)

local ugcConnection = UgcEvent.OnClientEvent:Connect(function(option, data)
    if option == "Status" and type(data) == "table" then
        ugcData = data
        renderUgc()
    elseif option == "Stock" and type(data) == "table" and ugcData then
        for key, value in data do
            local item = ugcData.items and ugcData.items[key]
            if item then
                item.max, item.claimed, item.left = value.max, value.claimed, value.left
            end
        end
        renderUgc()
    end
end)

-- ===== TAB PENGATURAN =====
-- Menerima titik atau koma: 0.5 / 0,5
local function toNumber(text)
    return tonumber((tostring(text):gsub(",", ".")))
end

local function setDelay(text)
    local value = toNumber(text)
    if value then delayTime = math.clamp(value, 0, 0.7) end
end

local function setRematchDelay(text)
    local value = toNumber(text)
    if value then rematchDelay = math.clamp(value, 1, 60) end
end

local delayBox = SettingTab:Kotak("Delay Tap (dtk)", setDelay, "0.5", "0-0.7")
setDelay(delayBox:Ambil())

local rematchBox = SettingTab:Kotak("Delay Rematch (dtk)", setRematchDelay, "3", "1-60")
setRematchDelay(rematchBox:Ambil())

local arenaBox = SettingTab:Angka("Arena ID", function(v)
    arenaId = tonumber(v) or arenaId
end, 3, 1, 100)
arenaId = tonumber(arenaBox:Ambil()) or 3

-- ===== TAB UTAMA =====
MainTab:Saklar("Auto Play", function(on)
    autoPlay = on
    cancelRematch()
    if on then
        setDelay(delayBox:Ambil())
        setRematchDelay(rematchBox:Ambil())
        if not inBattle() then rematch() end
    end
end, false)

MainTab:Tombol("Refresh Status UGC", refreshUgc)

Window:SaatTutup(function()
    alive = false
    cancelRematch()
    spin:Disconnect()
    updateConnection:Disconnect()
    worldConnection:Disconnect()
    ugcConnection:Disconnect()
end)

refreshUgc()
