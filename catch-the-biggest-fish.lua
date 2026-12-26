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
Utama:Bagian("Auto Mancing") 

local autoMancingAktif = false
local maxTungguGigit = 25
local tinggiLempar = 2.4000000953674316
local sedangMenjual = false

local function ambilTitikLemparTengah()
	local seaZone = workspace:FindFirstChild("SeaZone")
	if seaZone then
		local ex1 = seaZone:GetAttribute("EX1")
		local ex2 = seaZone:GetAttribute("EX2")
		local ez1 = seaZone:GetAttribute("EZ1")
		local ez2 = seaZone:GetAttribute("EZ2")
		if ex1 and ex2 and ez1 and ez2 then
			local cx = math.clamp((ex1 + ex2) / 2, -12, 12)
			local cz = math.clamp((ez1 + ez2) / 2, -12, 12)
			return vector.create(cx, tinggiLempar, cz)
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

local function jualSemuaSekali()
	if sedangMenjual then
		return
	end

	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end

	local counter, prompt = dapatkanPromptMarket()
	if not counter or not prompt then
		Window:Notif("FishSellPrompt tidak ditemukan!", 2, "bahaya") 
		return
	end

	sedangMenjual = true
	local posisiAwal = hrp.CFrame

	-- 1. Teleport sementara ke depan Counter FishMarket
	hrp.CFrame = counter.CFrame * CFrame.new(0, 3, 4)
	task.wait(0.25)

	-- 2. Picu FishSellPrompt agar sesi toko aktif
	if typeof(fireproximityprompt) == "function" then
		pcall(fireproximityprompt, prompt)
		task.wait(0.2)
	end

	-- 3. Kirim perintah get & sellAll ke server
	pcall(function()
		FishSellRemote:FireServer("get")
		task.wait(0.1)
		FishSellRemote:FireServer("sellAll")
	end)

	task.wait(0.3)

	-- 4. Tutup FishMarketGui jika sempat terbuka
	local marketGui = PlayerGui:FindFirstChild("FishMarketGui")
	if marketGui and marketGui:IsA("ScreenGui") then
		marketGui.Enabled = false
	end

	-- 5. Kembali ke posisi mancing semula
	if hrp.Parent then
		hrp.CFrame = posisiAwal
	end

	sedangMenjual = false
	Window:Notif("Sell All selesai!", 2, "sukses") 
end

Utama:Slider("Batas Tunggu Gigit", 5, 40, 25, function(nilai)
	maxTungguGigit = nilai
end, "d", 1) 

Utama:Saklar("Auto Mancing", function(aktif)
	autoMancingAktif = aktif

	if not aktif then
		Window:Notif("Auto Mancing dimatikan.", 2, "peringatan") 
		return
	end

	Window:Notif("Auto Mancing aktif!", 2, "sukses") 

	task.spawn(function()
		while autoMancingAktif do
			if not sedangMenjual then
				local char = LocalPlayer.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local tool = char and (char:FindFirstChild("FishingRod") or char:FindFirstChildOfClass("Tool"))

				if char and hrp and tool then
					local targetVec = ambilTitikLemparTengah()
					hadapkanKePosisi(hrp, targetVec)

					if not sedangMenungguGigit() and not sedangClickFast() then
						tembakRemoteLempar(tool, targetVec)
					end

					local mulaiTunggu = os.clock()
					while autoMancingAktif and not sedangMenjual and not sedangClickFast() and (os.clock() - mulaiTunggu) < maxTungguGigit do
						if not (char and (char:FindFirstChild("FishingRod") or char:FindFirstChildOfClass("Tool"))) then
							break
						end
						RunService.Heartbeat:Wait()
					end

					if autoMancingAktif and not sedangMenjual and sedangClickFast() then
						local mulaiSpam = os.clock()
						while autoMancingAktif and not sedangMenjual and sedangClickFast() and (os.clock() - mulaiSpam) < 12 do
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

			task.wait(0.25)
		end
	end)
end, false) 

Utama:Bagian("Jual Ikan") 

Utama:Tombol("Sell All (Once)", function()
	jualSemuaSekali()
end, 1) 
