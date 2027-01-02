-- Auto Play: Patuk + Rematch (UI: Vircap02 Hub Library)
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/Vircap02/Library/main/library.lua"))()

local Players = game:GetService("Players")
local Remotes = game:GetService("ReplicatedStorage"):WaitForChild("Ayam"):WaitForChild("Remotes")
local Tap = Remotes:WaitForChild("Tap")
local ArenaUpdate = Remotes:WaitForChild("ArenaUpdate")
local ArenaWorld = Remotes:WaitForChild("ArenaWorld")
local ArenaChoice = Remotes:WaitForChild("ArenaChoice")
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local OPPONENT = "Bot"

local autoPlay = false
local delayTime, rematchDelay, arenaId = 0.5, 3, 3
local waiting, alive, session = false, true, 0
local hit, miss, status = 0, 0, nil

local Window = Library.new({judul = "Ayam Battle", config = "AyamBattle", perGame = true})
local Tab = Window:Tab("Utama")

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
    elseif data.Phase == "Strike" and data.By == data.You then
        hit += 1
        if status then status:Update("HIT", hit) end
    elseif data.Phase == "Miss" and data.Miss and data.Miss[data.You] then
        miss += 1
        if status then status:Update("MISS", miss) end
    end
end)

local worldConnection = ArenaWorld.OnClientEvent:Connect(function(event, id)
    if id == arenaId and (event == "End" or event == "Clear") then
        rematch()
    end
end)

Tab:Bagian("Pengaturan")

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

local delayBox = Tab:Kotak("Delay Tap (dtk)", setDelay, "0.5", "0-0.7")
setDelay(delayBox:Ambil())

local rematchBox = Tab:Kotak("Delay Rematch (dtk)", setRematchDelay, "3", "1-60")
setRematchDelay(rematchBox:Ambil())

local arenaBox = Tab:Angka("Arena ID", function(v)
    arenaId = tonumber(v) or arenaId
end, 3, 1, 100)
arenaId = tonumber(arenaBox:Ambil()) or 3

Tab:Saklar("Auto Play", function(on)
    autoPlay = on
    cancelRematch()
    if on then
        setDelay(delayBox:Ambil())
        setRematchDelay(rematchBox:Ambil())
        if not inBattle() then rematch() end
    end
end, false)

Tab:Bagian("Statistik")
status = Tab:Status("Hasil", {{"HIT", hit}, {"MISS", miss}})

Tab:Tombol("Reset Statistik", function()
    hit, miss = 0, 0
    status:Update("HIT", 0)
    status:Update("MISS", 0)
end)

Window:SaatTutup(function()
    alive = false
    cancelRematch()
    updateConnection:Disconnect()
    worldConnection:Disconnect()
end)