local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/Vircap02/Library/refs/heads/main/library.lua"))()

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local FishSellRemote = ReplicatedStorage:WaitForChild("FishSellRemote")

local Window = Library.new({
	judul = "Catch the Biggest Fish",
	subjudul = "Virgohub",
	profil = true,
	fps = true,
})

local Utama = Window:Tab("Utama")
Utama:Bagian("Auto Play")

local autoPlayAktif = false
local targetJumlahIkan = 30
local maxTungguGigit = 25
local tinggiLempar = 2.4000000953674316
local sedangMenjual = false

local function ambilLabelTasIkan()
	local sideUI2 = PlayerGui:FindFirstChild("SideUI2")
	local frame = sideUI2 and sideUI2:FindFirstChild("Frame")
	if not frame then
		return nil
	end

	local children1 = frame:GetChildren()
	local item4 = children1[4]
	if not item4 then
		return nil
	end

	local children2 = item4:GetChildren()
	local item3 = children2[3]
	if not item3 then
		return nil
	end

	if item3:IsA("TextLabel") then
		return item3
	end
	return item3:FindFirstChild("TextLabel")
end

local function ambilJumlahIkanSaatIni()
	local label = ambilLabelTasIkan()
	if not label or typeof(label.Text) ~= "string" then
		return 0
	end

	local angkaStr = string.match(label.Text, "(%d+)")
	return tonumber(angkaStr) or 0
end

local function tasSudahPenuh()
	return ambilJumlahIkanSaatIni() >= targetJumlahIkan
end

local function tasSudahKosong()
	return ambilJumlahIkanSaatIni() <= 0
end

local function ambilPosisiObjek(obj)
	if not obj then
		return nil
	end
	if obj:IsA("BasePart") then
		return obj.Position
	end
	if obj:IsA("Model") then
		local primary = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
		if primary then
			return primary.Position
		end
		local ok, pivot = pcall(function()
			return obj:GetPivot()
		end)
		if ok and pivot then
			return pivot.Position
		end
	end
	local part = obj:FindFirstChildWhichIsA("BasePart", true)
	return part and part.Position or nil
end

local function ambilUkuranIkan(obj)
	if not obj then
		return 0
	end

	local ukuranSkor = 0

	if obj:IsA("BasePart") then
		local s = obj.Size
		ukuranSkor = s.X * s.Y * s.Z
	elseif obj:IsA("Model") then
		local ok, size = pcall(function()
			return obj:GetExtentsSize()
		end)
		if ok and size then
			ukuranSkor = size.X * size.Y * size.Z
		end

		local okScale, scale = pcall(function()
			return obj:GetScale()
		end)
		if okScale and typeof(scale) == "number" and scale > 0 then
			ukuranSkor = ukuranSkor * (scale ^ 2)
		end
	else
		local part = obj:FindFirstChildWhichIsA("BasePart", true)
		if part then
			local s = part.Size
			ukuranSkor = s.X * s.Y * s.Z
		end
	end

	return ukuranSkor
end

local function ambilTargetPondFish(hrp)
	local cafe = workspace:FindFirstChild("FishingCafe")
	local pond = cafe and cafe:FindFirstChild("Pond")
	local pondFish = pond and pond:FindFirstChild("PondFish")

	if pondFish then
		local posisiTerbaik = nil
		local ukuranTerbesar = -1
		local jarakTerbaik = math.huge

		for _, item in ipairs(pondFish:GetChildren()) do
			local pos = ambilPosisiObjek(item)
			if pos then
				local ukuran = ambilUkuranIkan(item)
				local jarak = math.huge
				if hrp then
					jarak = (Vector3.new(pos.X, hrp.Position.Y, pos.Z) - Vector3.new(hrp.Position.X, hrp.Position.Y, hrp.Position.Z)).Magnitude
				end

				-- Prioritaskan ukuran ikan paling besar; jika selisih ukuran <= 5%, pilih yang lebih dekat
				local lebihGede = ukuran > (ukuranTerbesar * 1.05)
				local hampirSamaDanLebihDekat = (math.abs(ukuran - ukuranTerbesar) <= math.max(ukuranTerbesar * 0.05, 0.001)) and (jarak < jarakTerbaik)

				if lebihGede or hampirSamaDanLebihDekat or not posisiTerbaik then
					ukuranTerbesar = ukuran
					jarakTerbaik = jarak
					posisiTerbaik = pos
				end
			end
		end

		if posisiTerbaik then
			return vector.create(posisiTerbaik.X, tinggiLempar, posisiTerbaik.Z)
		end
	end

	return vector.create(4.053353309631348, tinggiLempar, 2.2189254760742188)
end

local function hadapkanKePosisi(hrp, posVec)
	local lookPos = Vector3.new(posVec.x, hrp.Position.Y, posVec.z)
	if (lookPos - hrp.Position).Magnitude > 0.5 then
		hrp.CFrame = CFrame.lookAt(hrp.Position, lookPos)
	end
end

local function terlihatDiLayar(obj)
	if not obj or not obj:IsA("GuiObject") then
		return false
	end
	local curr = obj
	while curr and curr ~= PlayerGui do
		if curr:IsA("ScreenGui") and not curr.Enabled then
			return false
		end
		if curr:IsA("GuiObject") and not curr.Visible then
			return false
		end
		curr = curr.Parent
	end
	return true
end

local function sedangMenungguGigit()
	for _, gui in ipairs(PlayerGui:GetChildren()) do
		if gui:IsA("ScreenGui") and gui.Enabled then
			for _, obj in ipairs(gui:GetDescendants()) do
				if (obj:IsA("TextLabel") or obj:IsA("TextButton")) and terlihatDiLayar(obj) then
					if string.find(string.lower(obj.Text), "waiting for a bite", 1, true) then
						return true
					end
				end
			end
		end
	end
	return false
end

local function sedangClickFast()
	local catchUI = PlayerGui:FindFirstChild("CatchUI")
	local frame = catchUI and catchUI:FindFirstChild("Frame")

	if frame and terlihatDiLayar(frame) then
		for _, obj in ipairs(frame:GetDescendants()) do
			if (obj:IsA("TextLabel") or obj:IsA("TextButton")) and terlihatDiLayar(obj) then
				local txt = obj.Text
				local lower = string.lower(txt)
				if string.find(lower, "click fast", 1, true)
					or string.find(txt, "빨리 클릭", 1, true)
					or string.match(txt, "%d+%s*/%s*%d+") then
					return true
				end
			end
		end
	end

	for _, gui in ipairs(PlayerGui:GetChildren()) do
		if gui:IsA("ScreenGui") and gui.Enabled then
			for _, obj in ipairs(gui:GetDescendants()) do
				if (obj:IsA("TextLabel") or obj:IsA("TextButton")) and terlihatDiLayar(obj) then
					local txt = obj.Text
					local lower = string.lower(txt)
					if string.find(lower, "click fast", 1, true)
						or string.find(txt, "빨리 클릭", 1, true) then
						return true
					end
				end
			end
		end
	end

	return false
end

local function tembakRemoteLempar(tool, targetVec)
	local fishingRemote = tool and tool:FindFirstChild("FishingRemote")
	if fishingRemote and fishingRemote:IsA("RemoteEvent") then
		pcall(function()
			fishingRemote:FireServer(targetVec)
		end)
		return true
	end
	return false
end

local function dapatkanPromptMarket()
	local seaZone = workspace:FindFirstChild("SeaZone")
	local fishMarket = seaZone and seaZone:FindFirstChild("FishMarket")
	local counter = fishMarket and fishMarket:FindFirstChild("Counter")
	local prompt = counter and counter:FindFirstChild("FishSellPrompt")
	return counter, prompt
end

local function tungguBagKosong(batasWaktu)
	batasWaktu = batasWaktu or 10
	local mulai = os.clock()

	while autoPlayAktif and not tasSudahKosong() and (os.clock() - mulai) < batasWaktu do
		task.wait(0.25)
	end

	return tasSudahKosong()
end

local function jualSemuaOtomatis()
	if sedangMenjual then
		return
	end

	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not char or not hrp then
		return
	end

	local counter, prompt = dapatkanPromptMarket()
	if not counter or not prompt then
		Window:Notif("FishSellPrompt tidak ditemukan!", 2, "bahaya")
		return
	end

	sedangMenjual = true
	Window:Notif("Tas penuh (" .. tostring(ambilJumlahIkanSaatIni()) .. "), teleport ke market...", 2, "peringatan")

	local posisiAwal = hrp.CFrame

	hrp.CFrame = counter.CFrame * CFrame.new(0, 3, 4)
	task.wait(0.25)

	local mulaiJual = os.clock()
	while autoPlayAktif and not tasSudahKosong() and (os.clock() - mulaiJual) < 10 do
		if typeof(fireproximityprompt) == "function" then
			pcall(fireproximityprompt, prompt)
		end

		pcall(function()
			FishSellRemote:FireServer("get")
			task.wait(0.1)
			FishSellRemote:FireServer("sellAll")
		end)

		if tungguBagKosong(2.5) then
			break
		end
	end

	local marketGui = PlayerGui:FindFirstChild("FishMarketGui")
	if marketGui and marketGui:IsA("ScreenGui") then
		marketGui.Enabled = false
	end

	if tasSudahKosong() then
		Window:Notif("Tas kosong, balik mancing!", 2, "sukses")
	else
		Window:Notif("Batas tunggu habis, balik mancing...", 2, "peringatan")
	end

	char = LocalPlayer.Character
	hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp and hrp.Parent then
		hrp.CFrame = posisiAwal
	end

	sedangMenjual = false
end

Utama:Slider("Target Jumlah Ikan", 1, 100, 30, function(nilai)
	targetJumlahIkan = nilai
end, " ikan", 1)

Utama:Slider("Batas Tunggu Gigit", 5, 40, 25, function(nilai)
	maxTungguGigit = nilai
end, "d", 1)

Utama:Saklar("Auto Play", function(aktif)
	autoPlayAktif = aktif

	if not aktif then
		Window:Notif("Auto Play dimatikan.", 2, "peringatan")
		return
	end

	Window:Notif("Auto Play aktif!", 2, "sukses")

	task.spawn(function()
		while autoPlayAktif do
			if not sedangMenjual then
				if tasSudahPenuh() then
					jualSemuaOtomatis()
				else
					local char = LocalPlayer.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					local tool = char and (char:FindFirstChild("FishingRod") or char:FindFirstChildOfClass("Tool"))

					if char and hrp and tool then
						local targetVec = ambilTargetPondFish(hrp)
						hadapkanKePosisi(hrp, targetVec)

						if not sedangMenungguGigit() and not sedangClickFast() then
							tembakRemoteLempar(tool, targetVec)
						end

						local mulaiTunggu = os.clock()
						while autoPlayAktif and not sedangMenjual and not tasSudahPenuh() and not sedangClickFast() and (os.clock() - mulaiTunggu) < maxTungguGigit do
							if not (char and (char:FindFirstChild("FishingRod") or char:FindFirstChildOfClass("Tool"))) then
								break
							end
							RunService.Heartbeat:Wait()
						end

						if autoPlayAktif and not sedangMenjual and not tasSudahPenuh() and sedangClickFast() then
							local mulaiSpam = os.clock()
							while autoPlayAktif and not sedangMenjual and not tasSudahPenuh() and sedangClickFast() and (os.clock() - mulaiSpam) < 12 do
								local aktifTool = char and (char:FindFirstChild("FishingRod") or char:FindFirstChildOfClass("Tool"))
								if not aktifTool then
									break
								end
								tembakRemoteLempar(aktifTool, targetVec)
								RunService.Heartbeat:Wait()
							end
						end
					end
				end
			end

			task.wait(0.25)
		end
	end)
end, false)
