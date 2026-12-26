local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

if game.PlaceId ~= 83943037290715 then
    return
end

local G = (type(getgenv) == "function" and getgenv()) or _G
if G.IPUY_TELUR_PAID and type(G.IPUY_TELUR_PAID.destroy) == "function" then
    pcall(G.IPUY_TELUR_PAID.destroy)
end

local Packages = ReplicatedStorage:WaitForChild("Packages", 15)
local Knit = require(Packages:WaitForChild("Knit", 10))
local ReplicaFolder = Packages:WaitForChild("Replica", 10)
local ReplicaController = require(ReplicaFolder:WaitForChild("ReplicaController", 10))
local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local EggConfig = require(Shared:WaitForChild("EggConfig", 10))

local Svc = {}
local function service(name)
    if Svc[name] then return Svc[name] end
    local ok, s = pcall(function() return Knit.GetService(name) end)
    if ok and s then Svc[name] = s return s end
    return nil
end

local EGG_ORDER = { "Meadow", "Sunny", "Ember", "Ocean", "Frost", "Jungle", "Pharaoh", "Storm", "Lava", "Cosmic", "Aurora", "Star" }
local EGG_PRETTY = {
    Meadow = "Meadow", Sunny = "Bee", Ember = "Fire", Ocean = "Water", Frost = "Crystal", Jungle = "Forest",
    Pharaoh = "Royal", Storm = "Cloud", Lava = "Lava", Cosmic = "Void", Aurora = "Rainbow", Star = "Star",
}
local STRATEGIES = { "Auto", "Meadow", "Sunny", "Ember", "Ocean", "Frost", "Jungle", "Pharaoh", "Storm", "Lava", "Cosmic" }

local cfg = {
    Version = "1.0.0",
    AutoLoop = false,
    AutoOpen = true,
    AutoSell = true,
    AutoPen = false,
    AutoLuck = false,
    AutoUGC = true,
    AntiAfk = true,
    Strategy = "Auto",
    HoldTime = 1.55,
    CashReserve = 0,
}

local COLORS = {
    Bg = Color3.fromRGB(18, 15, 24),
    Bar = Color3.fromRGB(27, 22, 35),
    Card = Color3.fromRGB(36, 29, 45),
    Card2 = Color3.fromRGB(45, 36, 56),
    Pink = Color3.fromRGB(255, 74, 138),
    PinkDim = Color3.fromRGB(255, 138, 180),
    Text = Color3.fromRGB(255, 242, 248),
    Muted = Color3.fromRGB(176, 166, 190),
    Green = Color3.fromRGB(108, 255, 140),
    Amber = Color3.fromRGB(255, 196, 96),
    Dark = Color3.fromRGB(20, 12, 20),
}

local running = true
local busy = false
local lastAction = "idle"
local lastError = nil
local lastUgcResult = nil
local lastAfkAt = 0
local connections = {}

local function addConn(c)
    connections[#connections + 1] = c
    return c
end

local function fmt(n)
    n = tonumber(n) or 0
    if n >= 1e15 then return string.format("%.2fQa", n / 1e15) end
    if n >= 1e12 then return string.format("%.2fT", n / 1e12) end
    if n >= 1e9 then return string.format("%.2fB", n / 1e9) end
    if n >= 1e6 then return string.format("%.2fM", n / 1e6) end
    if n >= 1000 then return string.format("%.1fK", n / 1000) end
    return tostring(math.floor(n))
end

local function waitUntil(pred, timeout)
    local t0 = os.clock()
    while os.clock() - t0 < (timeout or 2) do
        local ok, res = pcall(pred)
        if ok and res then return true end
        task.wait(0.05)
    end
    return false
end

local function getData()
    local ok, res = pcall(function()
        for _, rr in pairs(ReplicaController._replicas) do
            local d = rr and rr.Data
            if type(d) == "table" and (d.EggBag ~= nil or d.DailyEggs ~= nil) then
                return d
            end
        end
        return nil
    end)
    if ok then return res end
    return nil
end

local function ownPlot()
    local pf = Workspace:FindFirstChild("Map")
    pf = pf and pf:FindFirstChild("PlayerPlots")
    if not pf then return nil end
    for _, p in ipairs(pf:GetChildren()) do
        if p:GetAttribute("OwnerId") == LocalPlayer.UserId then return p end
    end
    return nil
end

local function getChar()
    local ch = LocalPlayer.Character
    if ch and ch:FindFirstChild("HumanoidRootPart") and ch:FindFirstChild("Humanoid") then return ch end
    return nil
end

local function teleport(pos, settle)
    local ch = getChar()
    if not ch then return false end
    local hrp = ch.HumanoidRootPart
    hrp.Anchored = false
    ch:PivotTo(CFrame.new(pos))
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
    task.wait(settle or 0.35)
    return true
end

local function eggPrice(id)
    local e = EggConfig.Eggs[id]
    return e and tonumber(e.Price) or nil
end

local function nestEgg(plot)
    local nest = plot and plot:FindFirstChild("Nest")
    if not nest then return nil end
    return nest:FindFirstChild("NestEgg", true)
end

local function plantEggTools()
    local list = {}
    local seen = {}
    local function scan(container)
        if not container then return end
        for _, t in ipairs(container:GetChildren()) do
            if t:IsA("Tool") and t:GetAttribute("EggItemUid") ~= nil and not seen[t] then
                seen[t] = true
                list[#list + 1] = t
            end
        end
    end
    scan(LocalPlayer.Character)
    scan(LocalPlayer:FindFirstChild("Backpack"))
    return list
end

local function eggToolList()
    local out = {}
    for _, t in ipairs(plantEggTools()) do
        out[#out + 1] = { tool = t, uid = tostring(t:GetAttribute("EggItemUid") or ""), eggId = tostring(t:GetAttribute("EggId") or "") }
    end
    return out
end

local function countEggTools()
    return #plantEggTools()
end

local function bagCount(d, id)
    d = d or getData()
    if not d or type(d.EggBag) ~= "table" then return 0 end
    return math.floor(tonumber(d.EggBag[id]) or 0)
end

local function bagTotal(d)
    d = d or getData()
    if not d or type(d.EggBag) ~= "table" then return 0 end
    local total = 0
    for _, v in pairs(d.EggBag) do total = total + (tonumber(v) or 0) end
    return total
end

local function creatureList(plot)
    local list = {}
    if not plot then return list end
    local folder = plot:FindFirstChild("Creatures")
    if not folder then return list end
    for _, c in ipairs(folder:GetChildren()) do
        local uid = c:GetAttribute("Uid")
        if uid ~= nil then
            list[#list + 1] = {
                model = c,
                uid = tostring(uid),
                income = tonumber(c:GetAttribute("Income")) or 0,
                readyAt = tonumber(c:GetAttribute("ReadyAt")),
                hatched = c:GetAttribute("CreatureId") ~= nil,
                eggId = tostring(c:GetAttribute("EggId") or ""),
                creature = tostring(c:GetAttribute("CreatureId") or "?"),
                size = tonumber(c:GetAttribute("Size")) or 1,
            }
        end
    end
    return list
end

local function slotsInfo(plot)
    if not plot then return 0, 0 end
    return math.floor(tonumber(plot:GetAttribute("SlotsUsed")) or 0), math.floor(tonumber(plot:GetAttribute("SlotsTotal")) or 0)
end

local function chooseEgg()
    local d = getData()
    local cash = tonumber(d and d.Cash) or 0
    local budget = cash - math.max(0, tonumber(cfg.CashReserve) or 0)
    local log = Workspace:FindFirstChild("ConveyorEggs")
    if not log then return nil end
    local models = {}
    for _, m in ipairs(log:GetChildren()) do
        local id = m:GetAttribute("EggId")
        local price = tonumber(m:GetAttribute("Price")) or eggPrice(id)
        if type(id) == "string" and m:IsA("Model") and price then
            models[#models + 1] = { model = m, id = id, price = price }
        end
    end
    local pick = nil
    if cfg.Strategy == "Auto" then
        for _, e in ipairs(models) do
            if e.price <= budget and (not pick or e.price > pick.price) then pick = e end
        end
        if not pick then
            for _, e in ipairs(models) do
                if e.id == "Meadow" and e.price <= budget then pick = e break end
            end
        end
    else
        for _, e in ipairs(models) do
            if e.id == cfg.Strategy and e.price <= budget then pick = e break end
        end
        if not pick then
            for _, e in ipairs(models) do
                if e.id == cfg.Strategy then pick = e break end
            end
        end
    end
    return pick
end

local function buyEgg()
    local pick = chooseEgg()
    if not pick then return false, "telur tidak tersedia / cash kurang" end
    local hit = pick.model:FindFirstChild("Hitbox")
    local base = hit and hit.Position or pick.model:GetPivot().Position
    teleport(base + Vector3.new(0, 4, 5), 0.3)
    local svc = service("ConveyorService")
    if not svc then return false, "ConveyorService hilang" end
    local d0 = getData()
    local cash0 = tonumber(d0 and d0.Cash) or 0
    local bag0 = bagCount(d0, pick.id)
    local ok, res = pcall(function() return svc:Buy(pick.model):await() end)
    if not ok or res ~= true then return false, "Buy ditolak" end
    local confirmed = waitUntil(function()
        local d = getData()
        return bagCount(d, pick.id) > bag0 or (tonumber(d and d.Cash) or 0) < cash0
    end, 1.6)
    if not confirmed then return false, "Buy belum terkonfirmasi" end
    lastAction = "Beli " .. pick.id .. " (-" .. fmt(pick.price) .. ")"
    return true, nil
end

local function placeEgg()
    local plot = ownPlot()
    if not plot then return false, "plot tidak ditemukan" end
    local nest = plot:FindFirstChild("Nest")
    local bed = nest and nest:FindFirstChild("Bedding", true)
    if not bed then return false, "Bedding tidak ditemukan" end
    teleport(bed.Position + Vector3.new(0, 4, 2), 0.3)
    local svc = service("NestService")
    if not svc then return false, "NestService hilang" end
    local ok, res = pcall(function() return svc:Place():await() end)
    if not ok or res ~= true then return false, "Place ditolak" end
    local confirmed = waitUntil(function() return nestEgg(plot) ~= nil end, 1.6)
    if not confirmed then return false, "Place belum terkonfirmasi" end
    task.wait(0.35)
    lastAction = "Telur ditaruh di nest"
    return true, nil
end

local function releaseHold(plot)
    local svc = service("NestService")
    if not svc then return false, "NestService hilang" end
    local nest = plot and plot:FindFirstChild("Nest")
    local bed = nest and nest:FindFirstChild("Bedding", true)
    if not bed then return false, "Bedding tidak ditemukan" end
    teleport(bed.Position + Vector3.new(0, 4, 2), 0.3)
    local before = {}
    for _, e in ipairs(eggToolList()) do before[e.tool] = true end
    local okS, resS = pcall(function() return svc:StartHold():await() end)
    if not okS or resS ~= true then return false, "StartHold ditolak" end
    local hold = math.clamp(tonumber(cfg.HoldTime) or 1.55, 1.15, 2.0)
    task.wait(hold)
    local okR = pcall(function() return svc:Release():await() end)
    if not okR then return false, "Release error" end
    local found = nil
    waitUntil(function()
        for _, e in ipairs(eggToolList()) do
            if not before[e.tool] then found = e break end
        end
        return found ~= nil
    end, 1.6)
    if not found then return false, "Release tidak menghasilkan telur" end
    lastAction = "Hold " .. string.format("%.2f", hold) .. "s -> telur siap (" .. found.eggId .. ")"
    return true, found
end

local function sellLowest(plot)
    local list = {}
    for _, c in ipairs(creatureList(plot)) do
        if c.hatched then list[#list + 1] = c end
    end
    if #list == 0 then return false, "tidak ada creature" end
    table.sort(list, function(a, b)
        return a.income < b.income
    end)
    local target = list[1]
    local pen = plot:FindFirstChild("Pen")
    if pen then teleport(pen.Position + Vector3.new(0, 4, 0), 0.3) end
    local svc = service("CreatureService")
    if not svc then return false, "CreatureService hilang" end
    local ok, res = pcall(function() return svc:Sell(target.uid):await() end)
    if not ok or res ~= true then return false, "Sell ditolak" end
    local gone = waitUntil(function() return plot.Creatures:FindFirstChild(target.uid) == nil end, 1.5)
    if not gone then return false, "Sell belum terkonfirmasi" end
    lastAction = "Jual " .. target.creature .. " (income " .. fmt(target.income) .. ")"
    return true, nil
end

local function incubateTool(entry)
    local plot = ownPlot()
    if not plot then return false, "plot tidak ditemukan" end
    local tool = entry and entry.tool
    if not tool or not tool.Parent then return false, "tool tidak ada" end
    local used, total = slotsInfo(plot)
    if total > 0 and used >= total then
        if cfg.AutoSell then
            local ok, msg = sellLowest(plot)
            if not ok then return false, msg end
            task.wait(0.3)
            used, total = slotsInfo(plot)
        end
        if total > 0 and used >= total then return false, "slot penuh" end
    end
    local pen = plot:FindFirstChild("Pen")
    if not pen then return false, "Pen tidak ditemukan" end
    teleport(pen.Position + Vector3.new(0, 4, 0), 0.35)
    local ch = getChar()
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not hum then return false, "Humanoid hilang" end
    pcall(function() hum:EquipTool(tool) end)
    task.wait(0.15)
    if not tool.Parent then return false, "gagal equip tool" end
    local okA = pcall(function() tool:Activate() end)
    if not okA then return false, "Activate error" end
    local consumed = waitUntil(function()
        local p = tool.Parent
        return p == nil or (p ~= ch and p ~= LocalPlayer:FindFirstChild("Backpack"))
    end, 1.8)
    if not consumed then return false, "Activate tidak mengonsumsi telur" end
    task.wait(0.9)
    lastAction = "Inkubasi " .. (EGG_PRETTY[entry.eggId] or entry.eggId) .. " egg (" .. entry.uid .. ")"
    return true, nil
end

local function openReadyOnce()
    local plot = ownPlot()
    if not plot then return false, "plot tidak ditemukan" end
    local svc = service("IncubationService")
    if not svc then return false, "IncubationService hilang" end
    local now = Workspace:GetServerTimeNow()
    local ready = {}
    for _, c in ipairs(creatureList(plot)) do
        if not c.hatched and c.readyAt and c.readyAt <= now then ready[#ready + 1] = c end
    end
    if #ready == 0 then return false, "belum ada yang siap" end
    local opened = 0
    for _, c in ipairs(ready) do
        if not running then break end
        local ok, res = pcall(function() return svc:Open(c.uid):await() end)
        if ok and res == true then
            opened = opened + 1
            waitUntil(function()
                local m = plot.Creatures:FindFirstChild(c.uid)
                return m == nil or m:GetAttribute("CreatureId") ~= nil
            end, 1.2)
            task.wait(0.25)
        end
    end
    if opened == 0 then return false, "Open ditolak" end
    lastAction = "Buka " .. opened .. " telur siap"
    return true, nil
end

local function upgradePen()
    local plot = ownPlot()
    if not plot then return false, "plot tidak ditemukan" end
    local svc = service("EconomyService")
    if not svc then return false, "EconomyService hilang" end
    local d = getData()
    local lv = math.floor(tonumber(d and d.PenLevel) or 0)
    local okC, cost = pcall(function() return EggConfig.PenCost(lv) end)
    cost = okC and tonumber(cost) or nil
    if not cost then return false, "Pen sudah maksimal" end
    local cash = tonumber(d and d.Cash) or 0
    if cash < cost + math.max(0, tonumber(cfg.CashReserve) or 0) then return false, "cash kurang untuk Pen" end
    local ok, res = pcall(function() return svc:BuyPen():await() end)
    if not ok or res ~= true then return false, "BuyPen ditolak" end
    local up = waitUntil(function()
        local dd = getData()
        return math.floor(tonumber(dd and dd.PenLevel) or 0) > lv
    end, 1.2)
    if not up then return false, "BuyPen belum terkonfirmasi" end
    lastAction = "Upgrade Pen -> Lv " .. tostring(math.floor(tonumber(getData() and getData().PenLevel) or 0))
    return true, nil
end

local function upgradeLuck()
    local plot = ownPlot()
    if not plot then return false, "plot tidak ditemukan" end
    local svc = service("EconomyService")
    if not svc then return false, "EconomyService hilang" end
    local lv = math.floor(tonumber(plot:GetAttribute("LuckLevel")) or 0)
    local maxLv = math.floor(tonumber(EggConfig.Luck and EggConfig.Luck.MaxLevel) or 20)
    if lv >= maxLv then return false, "Luck sudah maksimal" end
    local okC, cost = pcall(function() return EggConfig.LuckCost(lv) end)
    cost = okC and tonumber(cost) or nil
    if not cost then return false, "LuckCost tidak tersedia" end
    local d = getData()
    local cash = tonumber(d and d.Cash) or 0
    if cash < cost + math.max(0, tonumber(cfg.CashReserve) or 0) then return false, "cash kurang untuk Luck" end
    local ok, res = pcall(function() return svc:BuyLuck(1):await() end)
    if not ok or res ~= true then return false, "BuyLuck ditolak" end
    local up = waitUntil(function() return (tonumber(plot:GetAttribute("LuckLevel")) or 0) > lv end, 1.2)
    if not up then return false, "BuyLuck belum terkonfirmasi" end
    lastAction = "Upgrade Luck -> Lv " .. tostring(math.floor(tonumber(plot:GetAttribute("LuckLevel")) or 0))
    return true, nil
end

local function readUgc()
    local svc = service("LimitedUGCService")
    if not svc then return nil end
    local out = {}
    for _, key in ipairs({ "Window", "Claimable", "Rank" }) do
        local r = svc[key]
        if r and type(r.Get) == "function" then
            local ok, val = pcall(function() return r:Get() end)
            if ok then out[key] = val end
        end
    end
    return out
end

local function claimUgcOnce()
    local svc = service("LimitedUGCService")
    if not svc then return false, "LimitedUGCService hilang" end
    local info = readUgc()
    local win = info and info.Window
    if type(win) ~= "table" then return false, "Window belum siap" end
    if info.Claimable == nil then return false, "belum eligible (Top 10)" end
    local cid = win.CampaignId
    if type(cid) ~= "string" or cid == "" then return false, "CampaignId kosong" end
    local ok, res = pcall(function() return svc:ClaimReward(cid):await() end)
    task.wait(0.4)
    local result = ok and res or false
    lastUgcResult = tostring(result)
    if result == true then
        lastAction = "Klaim UGC berhasil: " .. tostring(win.ItemName or cid)
        return true, nil
    end
    return false, "Claim ditolak (" .. tostring(cid) .. ")"
end

local function addCorner(inst, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 7)
    c.Parent = inst
    return c
end

local function makeUI()
    local uiParent = LocalPlayer:WaitForChild("PlayerGui")
    if G.IPUY_TELUR_FREE and type(G.IPUY_TELUR_FREE.destroy) == "function" then
        pcall(G.IPUY_TELUR_FREE.destroy)
    end
    local oldFree = uiParent:FindFirstChild("IPUY_Telur_Free")
    if oldFree then oldFree:Destroy() end
    local gui = Instance.new("ScreenGui")
    gui.Name = "IPUY_Telur_Paid"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.DisplayOrder = 999
    gui.Parent = uiParent

    local panel = Instance.new("Frame")
    panel.Name = "Panel"
    panel.Size = UDim2.fromOffset(360, 626)
    panel.Position = UDim2.new(0, 18, 0, 18)
    panel.BackgroundColor3 = COLORS.Bg
    panel.BackgroundTransparency = 0.03
    panel.BorderSizePixel = 0
    panel.Active = true
    panel.ClipsDescendants = true
    panel.Parent = gui
    addCorner(panel, 12)

    -- Border is an inset sibling of the content so panel clipping never cuts its rounded corners.
    local border = Instance.new("Frame")
    border.Name = "Border"
    border.Position = UDim2.fromOffset(1, 1)
    border.Size = UDim2.new(1, -2, 1, -2)
    border.BackgroundTransparency = 1
    border.BorderSizePixel = 0
    border.Active = false
    border.ZIndex = 50
    border.Parent = panel
    addCorner(border, 11)

    local stroke = Instance.new("UIStroke")
    stroke.Color = COLORS.Pink
    stroke.Thickness = 1
    stroke.Transparency = 0.2
    stroke.LineJoinMode = Enum.LineJoinMode.Round
    stroke.Parent = border

    local bar = Instance.new("Frame")
    bar.Name = "Bar"
    bar.Size = UDim2.new(1, 0, 0, 36)
    bar.BackgroundColor3 = COLORS.Bar
    bar.BackgroundTransparency = 0.04
    bar.BorderSizePixel = 0
    bar.Active = true
    bar.Parent = panel
    addCorner(bar, 11)

    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.Position = UDim2.fromOffset(12, 0)
    title.Size = UDim2.new(1, -118, 1, 0)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 11.5
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextColor3 = COLORS.Text
    title.TextTruncate = Enum.TextTruncate.AtEnd
    title.Text = "IPUY HUB  |  Telur Mega  v" .. cfg.Version
    title.Parent = bar

    local badge = Instance.new("TextLabel")
    badge.BackgroundColor3 = COLORS.Pink
    badge.BorderSizePixel = 0
    badge.Position = UDim2.new(1, -110, 0, 8)
    badge.Size = UDim2.fromOffset(40, 20)
    badge.Font = Enum.Font.GothamBold
    badge.TextSize = 9
    badge.TextColor3 = COLORS.Dark
    badge.Text = "PAID"
    badge.Parent = bar
    addCorner(badge, 5)

    local function barButton(text, xOff)
        local btn = Instance.new("TextButton")
        btn.BackgroundColor3 = COLORS.Card
        btn.BorderSizePixel = 0
        btn.Position = UDim2.new(1, xOff, 0, 7)
        btn.Size = UDim2.fromOffset(23, 23)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 12
        btn.TextColor3 = COLORS.Text
        btn.Text = text
        btn.AutoButtonColor = true
        btn.Parent = bar
        addCorner(btn, 5)
        return btn
    end
    local minBtn = barButton("-", -62)
    local closeBtn = barButton("X", -33)

    local function label(y, h, textSize, color, bold)
        local l = Instance.new("TextLabel")
        l.BackgroundTransparency = 1
        l.Position = UDim2.fromOffset(14, y)
        l.Size = UDim2.new(1, -28, 0, h)
        l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
        l.TextSize = textSize
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.TextColor3 = color
        l.TextTruncate = Enum.TextTruncate.AtEnd
        l.Text = ""
        l.Parent = panel
        return l
    end

    local ui = {}
    ui.cash = label(42, 18, 11, COLORS.Text, true)
    ui.info = label(61, 17, 10, COLORS.PinkDim, false)
    ui.egg = label(80, 17, 10, COLORS.PinkDim, false)
    ui.action = label(99, 17, 10, COLORS.Muted, false)

    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = "Scroll"
    scroll.Position = UDim2.fromOffset(8, 126)
    scroll.Size = UDim2.new(1, -16, 0, 464)
    scroll.BackgroundColor3 = COLORS.Bar
    scroll.BackgroundTransparency = 0.35
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 4
    scroll.ScrollBarImageColor3 = COLORS.Pink
    scroll.CanvasSize = UDim2.fromOffset(0, 462)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.None
    scroll.Parent = panel
    addCorner(scroll, 10)

    local function sectionTitle(text, y)
        local l = Instance.new("TextLabel")
        l.BackgroundTransparency = 1
        l.Position = UDim2.fromOffset(8, y)
        l.Size = UDim2.new(1, -16, 0, 16)
        l.Font = Enum.Font.GothamBold
        l.TextSize = 10
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.TextColor3 = COLORS.PinkDim
        l.Text = text
        l.Parent = scroll
        return l
    end

    local function smallButton(parent, x, y, w, h, text, fontSize)
        local btn = Instance.new("TextButton")
        btn.BackgroundColor3 = COLORS.Card
        btn.BorderSizePixel = 0
        btn.Position = UDim2.fromOffset(x, y)
        btn.Size = UDim2.fromOffset(w, h)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = fontSize or 10
        btn.TextColor3 = COLORS.Muted
        btn.Text = text
        btn.AutoButtonColor = true
        btn.Parent = parent
        addCorner(btn, 7)
        return btn
    end

    sectionTitle("AUTO", 4)
    local toggleButtons = {}
    local function makeToggle(key, x, y, text)
        local btn = smallButton(scroll, x, y, 160, 32, text, 10)
        btn.Name = key
        local function refresh()
            local on = cfg[key] == true
            btn.BackgroundColor3 = on and COLORS.Pink or COLORS.Card
            btn.TextColor3 = on and COLORS.Dark or COLORS.Muted
            btn.Text = text .. ": " .. (on and "ON" or "OFF")
        end
        btn.Activated:Connect(function()
            cfg[key] = not cfg[key]
            refresh()
        end)
        toggleButtons[#toggleButtons + 1] = refresh
        refresh()
        return btn
    end

    makeToggle("AutoLoop", 6, 26, "Auto Loop Penuh")
    makeToggle("AutoOpen", 170, 26, "Auto Buka")
    makeToggle("AutoSell", 6, 64, "Auto Jual Low")
    makeToggle("AutoPen", 170, 64, "Auto Upgrade Pen")
    makeToggle("AutoLuck", 6, 102, "Auto Upgrade Luck")
    makeToggle("AutoUGC", 170, 102, "Auto Klaim UGC")
    makeToggle("AntiAfk", 6, 140, "Anti AFK")

    sectionTitle("PILIHAN", 182)
    local function makeCycler(key, values, x, y, labelText)
        local btn = smallButton(scroll, x, y, 160, 32, "", 10)
        local function refresh()
            btn.BackgroundColor3 = COLORS.Card2
            btn.TextColor3 = COLORS.Text
            btn.Text = labelText .. ": " .. tostring(cfg[key])
        end
        btn.Activated:Connect(function()
            local idx = 1
            for i, v in ipairs(values) do
                if v == cfg[key] then idx = i break end
            end
            cfg[key] = values[(idx % #values) + 1]
            refresh()
        end)
        btn.Name = key
        refresh()
        return btn
    end
    makeCycler("Strategy", STRATEGIES, 6, 202, "Telur")
    local holdBtn = smallButton(scroll, 170, 202, 160, 32, "", 10)
    local HOLD_STEPS = { 1.25, 1.45, 1.55, 1.75, 1.95 }
    local function refreshHold()
        holdBtn.BackgroundColor3 = COLORS.Card2
        holdBtn.TextColor3 = COLORS.Text
        holdBtn.Text = "Hold: " .. string.format("%.2fs", cfg.HoldTime)
    end
    holdBtn.Activated:Connect(function()
        local idx = 1
        for i, v in ipairs(HOLD_STEPS) do
            if math.abs(v - cfg.HoldTime) < 0.01 then idx = i break end
        end
        cfg.HoldTime = HOLD_STEPS[(idx % #HOLD_STEPS) + 1]
        refreshHold()
    end)
    holdBtn.Name = "HoldTime"
    refreshHold()

    sectionTitle("AKSI MANUAL", 244)
    local function runManual(labelText, fn)
        if busy then
            lastAction = "Sibuk, tunggu aksi selesai"
            return
        end
        lastAction = labelText .. "..."
        task.spawn(function()
            busy = true
            local ok, res, msg = pcall(fn)
            busy = false
            if not ok then
                lastError = tostring(res)
                lastAction = labelText .. " error"
            elseif res == false then
                lastError = nil
                lastAction = msg or (labelText .. " gagal")
            else
                lastError = nil
                if not msg then lastAction = labelText .. " selesai" end
            end
        end)
    end

    local function actionButton(x, y, text, fn)
        local btn = smallButton(scroll, x, y, 160, 32, text, 10)
        btn.BackgroundColor3 = COLORS.Card2
        btn.TextColor3 = COLORS.Text
        btn.Activated:Connect(function() runManual(text, fn) end)
        return btn
    end

    actionButton(6, 266, "Beli Telur", function() return buyEgg() end)
    actionButton(170, 266, "Taruh Nest", function() return placeEgg() end)
    actionButton(6, 304, "Hold + Release", function()
        local plot = ownPlot()
        if not plot then return false, "plot tidak ditemukan" end
        if not nestEgg(plot) then return false, "taruh telur dulu" end
        return releaseHold(plot)
    end)
    actionButton(170, 304, "Inkubasi Tool", function()
        local t = eggToolList()[1]
        if not t then return false, "tidak ada egg tool" end
        return incubateTool(t)
    end)
    actionButton(6, 342, "Buka Siap", function() return openReadyOnce() end)
    actionButton(170, 342, "Jual Low", function()
        local plot = ownPlot()
        if not plot then return false, "plot tidak ditemukan" end
        return sellLowest(plot)
    end)
    actionButton(6, 380, "Upgrade Pen", function() return upgradePen() end)
    actionButton(170, 380, "Upgrade Luck", function() return upgradeLuck() end)
    actionButton(6, 418, "Klaim UGC", function() return claimUgcOnce() end)
    actionButton(170, 418, "Proses 1 Telur", function()
        local plot = ownPlot()
        if not plot then return false, "plot tidak ditemukan" end
        local tools = eggToolList()
        if #tools > 0 then return incubateTool(tools[1]) end
        if nestEgg(plot) then return releaseHold(plot) end
        local d = getData()
        if bagTotal(d) > 0 then return placeEgg() end
        return buyEgg()
    end)

    local footer = Instance.new("TextLabel")
    footer.BackgroundTransparency = 1
    footer.Position = UDim2.new(0, 14, 1, -24)
    footer.Size = UDim2.new(1, -28, 0, 18)
    footer.Font = Enum.Font.Gotham
    footer.TextSize = 9
    footer.TextXAlignment = Enum.TextXAlignment.Left
    footer.TextColor3 = COLORS.Muted
    footer.Text = "Drag judul | Insert sembunyi | PAID - dilarang share"
    footer.Parent = panel

    local scale = Instance.new("UIScale")
    scale.Parent = panel

    local minimized = false
    local normalH = 626
    local function applyFit()
        local camera = Workspace.CurrentCamera
        local vp = camera and camera.ViewportSize or Vector2.new(1280, 720)
        local sx = math.clamp((vp.X - 16) / 360, 0.55, 1)
        scale.Scale = sx
        local maxH = math.max(240, (vp.Y - 16) / sx)
        normalH = math.min(626, maxH)
        if not minimized then
            panel.Size = UDim2.fromOffset(360, normalH)
        end
        scroll.Size = UDim2.new(1, -16, 0, math.max(95, normalH - 162))
        footer.Position = UDim2.new(0, 14, 1, -24)
    end
    applyFit()

    local camConn = Workspace.CurrentCamera and Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
        if gui.Parent then applyFit() end
    end)
    if camConn then addConn(camConn) end

    local dragging, dragStart, startPos = false, nil, nil
    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = panel.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    addConn(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            if not dragStart then return end
            local delta = input.Position - dragStart
            local camera = Workspace.CurrentCamera
            local vp = camera and camera.ViewportSize or Vector2.new(1280, 720)
            local maxX = math.max(0, vp.X / scale.Scale - 90)
            local maxY = math.max(0, vp.Y / scale.Scale - 40)
            local nx = math.clamp((startPos.X.Offset or 0) + delta.X / scale.Scale, -200, maxX)
            local ny = math.clamp((startPos.Y.Offset or 0) + delta.Y / scale.Scale, 0, maxY)
            panel.Position = UDim2.new(0, nx, 0, ny)
        end
    end))

    minBtn.Activated:Connect(function()
        minimized = not minimized
        scroll.Visible = not minimized
        ui.cash.Visible = not minimized
        ui.info.Visible = not minimized
        ui.egg.Visible = not minimized
        ui.action.Visible = not minimized
        footer.Visible = not minimized
        if minimized then
            panel.Size = UDim2.fromOffset(360, 36)
        else
            panel.Size = UDim2.fromOffset(360, normalH)
        end
    end)

    local hidden = false
    local function setHidden(v)
        hidden = v
        gui.Enabled = not hidden
    end
    addConn(UserInputService.InputBegan:Connect(function(input, gp)
        if gp then return end
        if input.KeyCode == Enum.KeyCode.Insert then
            setHidden(not hidden)
        end
    end))

    local destroying = false
    local handle = {}
    function handle.destroy()
        if destroying then return end
        destroying = true
        running = false
        gui:Destroy()
        for _, c in ipairs(connections) do
            pcall(function() c:Disconnect() end)
        end
        connections = {}
        if G.IPUY_TELUR_PAID == handle then
            G.IPUY_TELUR_PAID = nil
        end
    end
    handle.gui = gui
    G.IPUY_TELUR_PAID = handle

    closeBtn.Activated:Connect(function()
        handle.destroy()
    end)

    return {
        gui = gui,
        panel = panel,
        scroll = scroll,
        cash = ui.cash,
        info = ui.info,
        egg = ui.egg,
        action = ui.action,
        footer = footer,
        scale = scale,
        isStopped = function() return destroying end,
    }
end

local ui = makeUI()

local function updateStatus()
    if not ui or not ui.gui.Parent then return end
    local ok, err = pcall(function()
        local d = getData()
        local plot = ownPlot()
        local used, total = slotsInfo(plot)
        local cash = tonumber(d and d.Cash) or 0
        local daily = d and d.DailyEggs and tonumber(d.DailyEggs.Eggs) or 0
        local hatched = tonumber(d and d.Hatched) or 0
        local ugc = readUgc()
        local rank = ugc and ugc.Rank and ugc.Rank.Place
        local win = ugc and ugc.Window
        ui.cash.Text = "Cash: " .. fmt(cash) .. "  |  Pen Lv " .. tostring(math.floor(tonumber(d and d.PenLevel) or 0)) .. "  |  Luck Lv " .. tostring(plot and plot:GetAttribute("LuckLevel") or 0)
        ui.info.Text = "Slot: " .. used .. "/" .. total .. "  |  Hatched: " .. hatched .. "  |  Daily Eggs: " .. daily .. "  |  Rank: " .. tostring(rank or "-")
        local nest = nestEgg(plot)
        local tools = countEggTools()
        local bagTxt = "Bag: 0"
        if d and type(d.EggBag) == "table" then
            local parts = {}
            for _, id in ipairs(EGG_ORDER) do
                local n = math.floor(tonumber(d.EggBag[id]) or 0)
                if n > 0 then parts[#parts + 1] = id .. " x" .. n end
            end
            if #parts > 0 then bagTxt = "Bag: " .. table.concat(parts, ", ") end
        end
        local ugcTxt = "UGC: -"
        if win then
            ugcTxt = "UGC: " .. tostring(win.ItemName or win.CampaignId or "-") .. (ugc.Claimable and " [SIAP]" or "")
        end
        ui.egg.Text = bagTxt .. "  |  Nest: " .. (nest and "ADA" or "-") .. "  |  Tool: " .. tools .. "  |  " .. ugcTxt
        local act = lastAction
        if lastError and lastError ~= "" then act = act .. "  ! " .. tostring(lastError):sub(1, 60) end
        ui.action.Text = act
    end)
    if not ok then lastError = tostring(err) end
end

local function antiAfkPulse()
    pcall(function()
        local vu = game:GetService("VirtualUser")
        vu:CaptureController()
        vu:ClickButton2(Vector2.new(0, 0))
    end)
end

addConn(LocalPlayer.Idled:Connect(function()
    if cfg.AntiAfk then antiAfkPulse() end
end))

local autoCooldown = 0
local ugcCooldown = 0

task.spawn(function()
    while running and not ui.isStopped() do
        local ok, err = pcall(function()
            if not busy then
                local d = getData()
                local plot = ownPlot()
                local now = os.clock()

                if cfg.AutoUGC and now >= ugcCooldown and d then
                    local info = readUgc()
                    if info and info.Window and info.Claimable ~= nil then
                        busy = true
                        local o, e = pcall(claimUgcOnce)
                        if not o then lastError = tostring(e) end
                        busy = false
                        ugcCooldown = now + 8
                    end
                end

                if not busy and cfg.AutoOpen and plot and now >= autoCooldown then
                    local nowS = Workspace:GetServerTimeNow()
                    local hasReady = false
                    for _, c in ipairs(creatureList(plot)) do
                        if not c.hatched and c.readyAt and c.readyAt <= nowS then hasReady = true break end
                    end
                    if hasReady then
                        busy = true
                        local o, e = pcall(openReadyOnce)
                        if not o then lastError = tostring(e) end
                        busy = false
                        autoCooldown = now + 0.5
                    end
                end

                if not busy and cfg.AutoLuck and plot and d and now >= autoCooldown then
                    local lv = math.floor(tonumber(plot:GetAttribute("LuckLevel")) or 0)
                    local maxLv = math.floor(tonumber(EggConfig.Luck and EggConfig.Luck.MaxLevel) or 20)
                    local okC, cost = pcall(function() return EggConfig.LuckCost(lv) end)
                    cost = okC and tonumber(cost) or nil
                    if lv < maxLv and cost and (tonumber(d.Cash) or 0) >= cost + (tonumber(cfg.CashReserve) or 0) then
                        busy = true
                        local o, e = pcall(upgradeLuck)
                        if not o then lastError = tostring(e) end
                        busy = false
                        autoCooldown = now + 0.8
                    end
                end

                if not busy and cfg.AutoPen and plot and d and now >= autoCooldown then
                    local lv = math.floor(tonumber(d.PenLevel) or 0)
                    local okC, cost = pcall(function() return EggConfig.PenCost(lv) end)
                    cost = okC and tonumber(cost) or nil
                    if cost and (tonumber(d.Cash) or 0) >= cost + (tonumber(cfg.CashReserve) or 0) then
                        busy = true
                        local o, e = pcall(upgradePen)
                        if not o then lastError = tostring(e) end
                        busy = false
                        autoCooldown = now + 1.0
                    end
                end

                if not busy and cfg.AutoLoop and plot and d and now >= autoCooldown then
                    local tools = eggToolList()
                    local action, delay
                    if #tools > 0 then
                        action, delay = function() return incubateTool(tools[1]) end, 0.5
                    elseif nestEgg(plot) then
                        action, delay = function() return releaseHold(plot) end, 0.4
                    elseif bagTotal(d) > 0 then
                        action, delay = placeEgg, 0.4
                    else
                        action, delay = buyEgg, 0.6
                    end
                    busy = true
                    local o, res, msg = pcall(action)
                    busy = false
                    if not o then
                        lastError = tostring(res)
                    elseif res == false then
                        lastError = msg
                    else
                        lastError = nil
                    end
                    autoCooldown = now + delay
                end
            end
        end)
        if not ok then lastError = tostring(err) end

        if running and cfg.AntiAfk and os.clock() - lastAfkAt > 120 then
            lastAfkAt = os.clock()
            antiAfkPulse()
        end

        updateStatus()
        task.wait(0.12)
    end
end)

updateStatus()

if G.IPUY_TELUR_PAID then
    G.IPUY_TELUR_PAID.config = cfg
end
