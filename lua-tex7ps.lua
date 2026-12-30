local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer

local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/Vircap02/Library/refs/heads/main/library.lua"))()

local Window = Library.new({
	judul = "DOORDASH",
	subjudul = "Virgohub",
	profil = true,
	fps = true,
	kunciSembunyi = Enum.KeyCode.RightControl,
})

local Utama = Window:Tab("Utama")

local JEDA_DETIK = 0 -- 0 = 1 frame
local TINGGI_OFFSET = 5
local BATAS_STREAM = 5 -- detik maksimal menunggu area termuat

local autoPlayAktif = false
local runningThread: thread? = nil

local statusKartu = Utama:Status("Status", {
	{"Auto Play", "Mati"},
	{"Target", "-"},
})

-- Anti Gameplay Paused
local function aturAntiPause(aktif: boolean)
	pcall(function()
		GuiService:SetGameplayPausedNotificationEnabled(not aktif)
	end)
end

local function muatArea(posisi: Vector3)
	task.spawn(function()
		pcall(function()
			player:RequestStreamAroundAsync(posisi, BATAS_STREAM)
		end)
	end)
end

local function tungguTidakPause()
	local mulai = os.clock()
	while autoPlayAktif and player.GameplayPaused and os.clock() - mulai < BATAS_STREAM do
		task.wait(0.1)
	end
end

local function getDeliveryPointsFolder(): Instance?
	local popup = workspace:FindFirstChild("DoordashPopUp")
	if not popup then
		return nil
	end
	return popup:FindFirstChild("DeliveryPoints")
end

local function getTargetCFrame(target: Instance): CFrame?
	if target:IsA("BasePart") then
		return target.CFrame + Vector3.new(0, TINGGI_OFFSET, 0)
	elseif target:IsA("Model") then
		return target:GetPivot() + Vector3.new(0, TINGGI_OFFSET, 0)
	end
	return nil
end

local function getMover(character: Model): Model
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.SeatPart then
		local vehicleModel = humanoid.SeatPart:FindFirstAncestorOfClass("Model")
		if vehicleModel and vehicleModel ~= character then
			return vehicleModel
		end
	end
	return character
end

local function resetVelocity(model: Model)
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") then
			part.AssemblyLinearVelocity = Vector3.zero
			part.AssemblyAngularVelocity = Vector3.zero
		end
	end
end

local function teleportKeTitik(point: Instance)
	local character = player.Character or player.CharacterAdded:Wait()
	local targetCFrame = getTargetCFrame(point)
	if not targetCFrame then
		return
	end

	statusKartu:Update("Target", point.Name)
	muatArea(targetCFrame.Position)

	local mover = getMover(character)
	mover:PivotTo(targetCFrame)
	resetVelocity(mover)
	tungguTidakPause()
end

local function jalankanAutoPlay()
	while autoPlayAktif do
		local folder = getDeliveryPointsFolder()
		if not folder then
			statusKartu:Update("Target", "Folder tidak ada")
			Window:Notif("DeliveryPoints tidak ditemukan", 2.5, "peringatan")
			task.wait(1.5)
		else
			local points = folder:GetChildren()
			if #points == 0 then
				statusKartu:Update("Target", "Kosong")
				task.wait(1)
			else
				for _, point in ipairs(points) do
					if not autoPlayAktif then
						break
					end
					teleportKeTitik(point)
					task.wait(JEDA_DETIK)
				end
			end
		end
		task.wait()
	end
end

Utama:Bagian("Kontrol Utama")

Utama:Saklar("Auto Play", function(aktif)
	autoPlayAktif = aktif
	aturAntiPause(aktif)

	if runningThread then
		task.cancel(runningThread)
		runningThread = nil
	end

	if aktif then
		statusKartu:Update("Auto Play", "Aktif")
		Window:Notif("Auto Play aktif", 2, "sukses")
		runningThread = task.spawn(jalankanAutoPlay)
	else
		statusKartu:Update("Auto Play", "Mati")
		Window:Notif("Auto Play mati", 2, "peringatan")
	end
end, false)

Window:SaatTutup(function()
	autoPlayAktif = false
	aturAntiPause(false)
	if runningThread then
		task.cancel(runningThread)
		runningThread = nil
	end
end)