local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/Vircap02/Library/refs/heads/main/library.lua"))()
local HttpService = game:GetService("HttpService")

local BASE = "https://loader.ffransisco662.workers.dev/?key=502035"
local salin = setclipboard or toclipboard

local Window = Library.new({
    judul = "Virgoboy Hub",
    subjudul = "Loader",
})

local function buatTab(judul, repo)
    local Tab = Window:Tab(judul)
    local repoUrl = BASE .. "&repo=" .. repo

    local ok, files = pcall(function()
        return HttpService:JSONDecode(game:HttpGet(repoUrl .. "&list=1"))
    end)

    if not ok then
        warn("LOADER GAGAL (" .. repo .. "): " .. tostring(files))
        Tab:Label("Gagal: " .. tostring(files))
        return
    end

    local baris = {}

    local function saring(teks)
        teks = teks:lower()
        for name, item in pairs(baris) do
            local cocok = name:lower():find(teks, 1, true) ~= nil
            item.jalan:Tampil(cocok)
            item.copy:Tampil(cocok)
        end
    end

    local cari = Tab:Kotak("Cari", saring, "", "ketik nama script...")
    local Kisi = Tab:Grid(2)

    for _, name in ipairs(files) do
        local url = repoUrl .. "&file=" .. HttpService:UrlEncode(name)

        local jalan = Kisi:Tombol(name, function()
            local sukses, err = pcall(function()
                loadstring(game:HttpGet(url))()
            end)
            if not sukses then
                warn(err)
                Window:Notif(name .. " gagal, cek F9", 3, "bahaya")
            end
        end)

        local copy = Kisi:Tombol("Copy", function()
            if salin then
                salin('loadstring(game:HttpGet("' .. url .. '"))()')
                Window:Notif("Loadstring " .. name .. " disalin", 2, "sukses")
            else
                Window:Notif("Executor tidak mendukung clipboard", 3, "bahaya")
            end
        end)

        baris[name] = { jalan = jalan, copy = copy }
    end

    if cari.SaatKetik then
        cari:SaatKetik(saring)
    end
    cari:Set("")
    saring("")
end

buatTab("Script", "Script")
buatTab("Bot", "Bot")
