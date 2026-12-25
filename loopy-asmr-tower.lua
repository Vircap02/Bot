-- Auto Teleport Obby (Start -> Route_47.CheckBasePart) + Verifikasi Hijau
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/Vircap02/Library/refs/heads/main/library.lua"))()

local Window = Library.new({
	judul = "Obby Auto TP",
	subjudul = "Start -> Route_47",
	profil = true,
	fps = true,
})

local TabMain = Window:Tab("Utama")

-- Pengaturan
local autoTP = false
local delayTP = 0.6
local batasTunggu = 2 -- detik menunggu hijau sebelum injak ulang
local stopDiAkhir = true
local currentIndex = 0
local runId = 0
local checkpoints = {}

-- CP saat ini dari PlayerGui.TowerHudRoot.App.Hud.Stage
local function bacaCP()
	local obj = LocalPlayer:FindFirstChild("PlayerGui")
	for _, nama in ipairs({ "TowerHudRoot", "App", "Hud", "Stage" }) do
		obj = obj and obj:FindFirstChild(nama)
	end
	if not obj then return nil end

	local daftar = obj:GetDescendants()
	table.insert(daftar, 1, obj)
	for _, d in ipairs(daftar) do
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			local n = tonumber((d.Text:gsub("<[^>]->", "")):match("%d+"))
			if n then return n end
		end
	end
	return nil
end

local function getObby()
	return workspace:FindFirstChild("Obby")
end

-- Ambil CheckBasePart milik Route_i (nil jika belum termuat)
local function getCheckPart(routeName)
	local obby = getObby()
	local route = obby and obby:FindFirstChild(routeName)
	if not route then return nil end
	if routeName == "Route_0" then
		return route:FindFirstChild("CheckPart", true)
	end
	return route:FindFirstChild("CheckBasePart", true)
end

local function getParts(obj)
	local parts = {}
	if not obj then return parts end
	if obj:IsA("BasePart") then table.insert(parts, obj) end
	for _, d in ipairs(obj:GetDescendants()) do
		if d:IsA("BasePart") then table.insert(parts, d) end
	end
	return parts
end

local function buildCheckpoints()
	local list = {}
	local obby = getObby()
	if not obby then
		return list, "Folder workspace.Obby tidak ditemukan!"
	end

	if obby:FindFirstChild("Start") then
		table.insert(list, { nama = "Start", route = "Start" })
	end

	for i = 1, 47 do
		local routeName = "Route_" .. i
		if obby:FindFirstChild(routeName) then
			table.insert(list, { nama = routeName .. ".CheckBasePart", route = routeName })
		end
	end

	if not obby:FindFirstChild("Route_47") then
		return list, "Peringatan: Route_47 tidak ditemukan."
	end
	return list, nil
end

local function getHRP()
	local char = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
	return char:WaitForChild("HumanoidRootPart", 5), char:FindFirstChildOfClass("Humanoid")
end

local function teleportKe(obj, tinggi)
	local hrp = getHRP()
	local part = getParts(obj)[1]
	if not (hrp and part) then return false end
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.CFrame = part.CFrame + Vector3.new(0, part.Size.Y / 2 + (tinggi or 3), 0)
	return true
end

-- Muat area jika StreamingEnabled
local function muatArea(routeName)
	local obby = getObby()
	local route = obby and obby:FindFirstChild(routeName)
	if route and route:IsA("Model") then
		local pos = route:GetPivot().Position
		pcall(function() LocalPlayer:RequestStreamAroundAsync(pos, 3) end)
		local hrp = getHRP()
		if hrp and not getCheckPart(routeName) then
			hrp.CFrame = CFrame.new(pos + Vector3.new(0, 10, 0))
		end
	end
end

local statusCard = TabMain:Status("Status Teleport", {
	{ "Status", "Idle" },
	{ "Checkpoint", "0 / 0" },
	{ "Target", "-" },
})

local progressBar = TabMain:Progress("Progress Obby", 0)

local saklarTP

local function refreshList()
	local errMsg
	checkpoints, errMsg = buildCheckpoints()
	statusCard:Update("Checkpoint", currentIndex .. " / " .. #checkpoints)
	if errMsg then
		Window:Notif(errMsg, 3, "peringatan")
	end
end

refreshList()

-- Patokan tunggal: HUD Tower
local offset = 0 -- selisih nomor HUD dan Route, dikoreksi otomatis (0 atau 1)

local function tpRoute(i)
	local obby = getObby()
	if i < 0 then return teleportKe(obby and obby:FindFirstChild("Start")) end
	local nama = "Route_" .. math.min(i, 47)
	if not getCheckPart(nama) then
		muatArea(nama)
		task.wait(0.5)
	end
	return teleportKe(getCheckPart(nama), 3)
end

local autoRebirth = true

local function tombolRebirth()
	local obj = LocalPlayer:FindFirstChild("PlayerGui")
	for _, nama in ipairs({ "TowerOverlayRoot", "Modal", "Content", "Panel_reverse", "Footer", "Action", "Current", "Rebirth" }) do
		obj = obj and obj:FindFirstChild(nama)
	end
	if not obj or obj:IsA("GuiButton") then return obj end
	return obj:FindFirstChildWhichIsA("GuiButton", true)
end

local function klik(btn, namaSinyal)
	local sinyal = btn[namaSinyal]
	if firesignal then
		firesignal(sinyal)
	elseif getconnections then
		for _, c in ipairs(getconnections(sinyal)) do c:Fire() end
	end
end

-- Auto Spin (mesin gacha di puncak)
local JEDA_SPIN = 8 -- detik, menunggu animasi

local function cariPath(akar, path)
	for nama in path:gmatch("[^%.]+") do
		akar = akar and akar:FindFirstChild(nama)
	end
	return akar
end

local function terlihat(obj)
	while obj and not obj:IsA("PlayerGui") do
		if obj:IsA("GuiObject") and not obj.Visible then return false end
		if obj:IsA("ScreenGui") and not obj.Enabled then return false end
		obj = obj.Parent
	end
	return true
end

local function bukaMesin()
	local mesin = cariPath(workspace, "Tower.Summit.LoopyGachaMachine")
	local hrp = getHRP()
	if not (mesin and hrp) then return false, "Mesin gacha tidak ditemukan" end

	local pivot = mesin:GetPivot()
	local posisi = pivot:PointToWorldSpace(Vector3.new(0, -5.35, -9))
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.CFrame = CFrame.lookAt(posisi, Vector3.new(pivot.X, posisi.Y, pivot.Z))
	task.wait(1)

	local prompt
	for _, p in ipairs(game:GetService("CollectionService"):GetTagged("Gacha.MachinePrompt")) do
		if p:IsA("ProximityPrompt") then prompt = p break end
	end
	prompt = prompt or workspace:FindFirstChild("GachaMachinePrompt", true)
	if not (prompt and prompt:IsA("ProximityPrompt") and fireproximityprompt) then
		return false, "Prompt gacha tidak bisa dipicu"
	end
	fireproximityprompt(prompt)
	task.wait(2)
	return true
end

-- Cari tombol berlabel "PUTAR!" (tombol beli +1 tiket tidak disentuh)
local function tombolSpin()
	local gui = LocalPlayer:FindFirstChild("PlayerGui")
	if not gui then return nil end
	for _, d in ipairs(gui:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and terlihat(d) then
			local teks = d.Text:gsub("<[^>]->", ""):upper()
			if teks:match("^%s*PUTAR!?%s*$") then
				local node = d
				while node and node ~= gui do
					if node:IsA("GuiButton") then return node end
					node = node.Parent
				end
				local sebelah = d.Parent:FindFirstChildWhichIsA("GuiButton")
				if sebelah then return sebelah end
			end
		end
	end
	return nil
end

local autoBeli = false

local function isiModal()
	return cariPath(LocalPlayer:FindFirstChild("PlayerGui"), "TowerOverlayRoot.Modal.Content")
end

-- Jumlah tiket dari label "x5" (nil jika tidak terbaca)
local function jumlahTiket()
	local isi = isiModal()
	if not isi then return nil end
	for _, d in ipairs(isi:GetDescendants()) do
		if d:IsA("TextLabel") and terlihat(d) then
			local teks = d.Text:gsub("<[^>]->", ""):gsub("×", "x")
			local n = teks:match("^%s*[xX]%s*(%d+)%s*$")
			if n then return tonumber(n) end
		end
	end
	return nil
end

local function beliTiket()
	local isi = isiModal()
	local btn = isi and isi:FindFirstChild("BuyTicket")
	if btn and not btn:IsA("GuiButton") then
		btn = btn:FindFirstChildWhichIsA("GuiButton", true)
	end
	if not (btn and terlihat(btn)) then return false end
	pcall(klik, btn, "Activated")
	local mulai = os.clock()
	while os.clock() - mulai < 5 do
		if (jumlahTiket() or 0) > 0 then return true end
		task.wait(0.2)
	end
	return false
end

-- Cari tombol menu "Rebirth" di HUD lalu tekan agar panel terbuka
local function bukaPanel()
	local gui = LocalPlayer:FindFirstChild("PlayerGui")
	local hud = gui and gui:FindFirstChild("TowerHudRoot")
	if not hud then return false end
	for _, d in ipairs(hud:GetDescendants()) do
		if d.Name == "Rebirth" or (d:IsA("TextLabel") and d.Text == "Rebirth") then
			local node = d
			while node and node ~= hud do
				local btn = node:IsA("GuiButton") and node
					or node:FindFirstChildWhichIsA("GuiButton", true)
				if btn then
					pcall(klik, btn, "Activated")
					return true
				end
				node = node.Parent
			end
		end
	end
	return false
end

-- true jika HUD Tower sudah turun dari 48
local function rebirth(jalan)
	for _, namaSinyal in ipairs({ "Activated", "MouseButton1Click", "Activated", "MouseButton1Click" }) do
		if not jalan() then return false end
		local btn = tombolRebirth()
		if not btn and bukaPanel() then
			task.wait(1.5) -- tunggu animasi panel
			btn = tombolRebirth()
		end
		if btn then
			pcall(klik, btn, namaSinyal)
		else
			Window:Notif("Tombol Rebirth belum ada, buka menu Rebirth", 3, "peringatan")
		end
		local mulai = os.clock()
		while jalan() and os.clock() - mulai < 6 do
			local cp = bacaCP()
			if cp and cp < 48 then return true end
			task.wait(0.2)
		end
	end
	return false
end

saklarTP = TabMain:Saklar("Auto Teleport", function(aktif)
	autoTP = aktif
	runId += 1
	local id = runId
	if not aktif then
		statusCard:Update("Status", "Dijeda")
		return
	end

	local function jalan() return autoTP and id == runId end

	task.spawn(function()
		-- Wajib: Route_0.CheckPart dikunjungi dulu
		local function kunjungiAwal()
			statusCard:Update("Target", "Route_0.CheckPart")
			while jalan() and not tpRoute(0) do
				statusCard:Update("Status", "Memuat Route_0")
				task.wait(0.5)
			end
			if not jalan() then return end
			task.wait(0.3)
			local _, hum = getHRP()
			if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
			task.wait(batasTunggu)
		end
		kunjungiAwal()

		while jalan() do
			local cp = bacaCP()
			if not cp then
				statusCard:Update("Status", "HUD Tower tidak terbaca")
				break
			end
			statusCard:Update("Checkpoint", cp .. " / 48")
			progressBar:Set(math.min(cp / 48, 1), "HUD Tower")
			if cp >= 48 then
				if not autoRebirth then
					statusCard:Update("Status", "Selesai")
					break
				end
				statusCard:Update("Status", "Rebirth")
				if not rebirth(jalan) then
					if jalan() then
						statusCard:Update("Status", "Rebirth gagal")
						Window:Notif("Rebirth gagal", 4, "bahaya")
					end
					break
				end
				offset = 0
				task.wait(2) -- tunggu respawn/reset map
				if not jalan() then return end
				tpRoute(-1) -- Start
				task.wait(1)
				kunjungiAwal()
				continue
			end

			local target = math.clamp(cp + offset, 0, 47)
			statusCard:Update("Target", "Route_" .. target)
			statusCard:Update("Status", "Menunggu HUD berubah")
			tpRoute(target)
			task.wait(0.3)
			if not jalan() then return end
			local _, hum = getHRP()
			if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end

			local mulai = os.clock()
			while jalan() and bacaCP() == cp and os.clock() - mulai < batasTunggu do
				task.wait(0.1)
			end
			if not jalan() then return end

			if bacaCP() == cp then
				-- HUD belum berubah: kembali ke CP sesuai HUD, lalu coba lagi
				statusCard:Update("Status", "Kembali ke CP " .. cp)
				tpRoute(cp + offset - 1)
				offset = 1 - offset
				task.wait(1)
			else
				task.wait(delayTP)
			end
		end

		if jalan() and stopDiAkhir then
			autoTP = false
			saklarTP:Set(false)
		end
	end)
end, false)

-- Saklar Auto Spin (terpisah dari Auto Teleport)
local spinId = 0
local saklarSpin
local sinyalSpin = "Activated" -- ganti "MouseButton1Click" jika tidak bereaksi

saklarSpin = TabMain:Saklar("Auto Spin", function(aktif)
	spinId += 1
	local id = spinId
	if not aktif then return end

	task.spawn(function()
		while id == spinId do
			local btn = tombolSpin()
			if btn and jumlahTiket() == 0 then
				if not (autoBeli and beliTiket()) then
					Window:Notif("Tiket habis / gagal beli", 4, "peringatan")
					saklarSpin:Set(false)
					return
				end
			elseif btn then
				pcall(klik, btn, sinyalSpin)
				task.wait(JEDA_SPIN)
			elseif autoTP then
				task.wait(1) -- jangan teleport saat Auto Teleport berjalan
			else
				local ok, pesan = bukaMesin()
				if id ~= spinId then return end
				if not ok then
					Window:Notif(pesan, 3, "peringatan")
					task.wait(5)
				elseif not tombolSpin() then
					print("== TOMBOL TERLIHAT (kirim daftar ini) ==")
					for _, d in ipairs(LocalPlayer.PlayerGui:GetDescendants()) do
						if d:IsA("GuiButton") and terlihat(d) then print(d:GetFullName()) end
					end
					Window:Notif("Tombol PUTAR tidak ditemukan, cek F9", 4, "peringatan")
					saklarSpin:Set(false)
					return
				else
					task.wait(2)
				end
			end
		end
	end)
end, false)

TabMain:Saklar("Auto Beli Tiket (5.000 koin)", function(aktif)
	autoBeli = aktif
end, false)