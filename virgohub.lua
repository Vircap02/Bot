local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/Vircap02/Library/refs/heads/main/library.lua"))()
local HttpService = game:GetService("HttpService")

local BASE = "https://loader.ffransisco662.workers.dev/?key=KEY_BARU"

local Window = Library.new({
    judul = "Virgoboy Hub",
    subjudul = "Loader",
})

local Tab = Window:Tab("Script")

local ok, files = pcall(function()
    return HttpService:JSONDecode(game:HttpGet(BASE .. "&list=1"))
end)

if not ok then
    warn("LOADER GAGAL: " .. tostring(files))
    Window:Notif("Gagal ambil daftar script", 5, "bahaya")
    return
end

local tombol = {}

local function saring(teks)
    teks = teks:lower()
    for name, el in pairs(tombol) do
        el:Tampil(name:lower():find(teks, 1, true) ~= nil)
    end
end

local cari = Tab:Kotak("Cari", saring, "", "ketik nama script...")

for _, name in ipairs(files) do
    tombol[name] = Tab:Tombol(name, function()
        local sukses, err = pcall(function()
            loadstring(game:HttpGet(BASE .. "&file=" .. HttpService:UrlEncode(name)))()
        end)
        if sukses then
            Window:Notif(name .. " dijalankan", 2, "sukses")
        else
            warn(err)
            Window:Notif(name .. " gagal, cek F9", 3, "bahaya")
        end
    end, 3)
end

-- search langsung saat mengetik
if cari.SaatKetik then
    cari:SaatKetik(saring)
else
    warn("SaatKetik belum ada: upload library.lua yang baru ke GitHub")
end
cari:Set("")
saring("")