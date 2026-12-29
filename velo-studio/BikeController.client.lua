-- BikeController.client.lua
-- Simpan sebagai LocalScript di StarterPlayer > StarterPlayerScripts (Roblox Studio)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local raceEvent = ReplicatedStorage:WaitForChild("RaceEvent")

-- Konfigurasi fisika sepeda
local MAX_SPEED = 65          -- kecepatan normal maksimum (studs/detik)
local BOOST_BONUS = 22        -- tambahan kecepatan saat Shift ditekan
local SLIPSTREAM_BONUS = 18   -- tambahan kecepatan saat drafting di belakang lawan
local ACCEL = 42
local BRAKE_DECEL = 65
local COAST_DECEL = 18
local TURN_SPEED = 2.4        -- radian/detik
local MAX_LEAN = math.rad(18) -- kemiringan sepeda saat berbelok

-- Konfigurasi stamina & boost
local INFINITE_STAMINA = true -- ubah ke false jika ingin stamina normal
local MAX_STAMINA = 100
local STAMINA_DRAIN = 28
local STAMINA_REGEN = 18

local DRAFT_DISTANCE = 35
local DRAFT_DOT = 0.88
local DRAFT_MIN_SPEED = 20

-- State sepeda
local activeSeat = nil
local alignOrientation = nil
local seatAttachment = nil
local currentSpeed = 0
local yaw = 0
local currentLean = 0
local stamina = MAX_STAMINA
local isDrafting = false

-- State balapan untuk HUD
local raceState = {
	checkpoint = 0,
	totalCheckpoints = 0,
	lap = 1,
	totalLaps = 3,
	startTime = nil,
	finished = false,
	lastFinishText = nil,
}

-- Buat HUD sederhana secara otomatis
local playerGui = player:WaitForChild("PlayerGui")
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "VeloHUD"
screenGui.ResetOnSpawn = false
screenGui.Enabled = false
screenGui.Parent = playerGui

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(230, 125)
panel.Position = UDim2.new(1, -250, 1, -145)
panel.BackgroundColor3 = Color3.fromRGB(18, 22, 30)
panel.BackgroundTransparency = 0.2
panel.BorderSizePixel = 0
panel.Parent = screenGui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 12)
panelCorner.Parent = panel

local speedLabel = Instance.new("TextLabel")
speedLabel.Size = UDim2.new(1, -24, 0, 34)
speedLabel.Position = UDim2.fromOffset(12, 8)
speedLabel.BackgroundTransparency = 1
speedLabel.Font = Enum.Font.GothamBold
speedLabel.TextSize = 24
speedLabel.TextXAlignment = Enum.TextXAlignment.Left
speedLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
speedLabel.Text = "0 KM/H"
speedLabel.Parent = panel

local raceLabel = Instance.new("TextLabel")
raceLabel.Size = UDim2.new(1, -24, 0, 22)
raceLabel.Position = UDim2.fromOffset(12, 42)
raceLabel.BackgroundTransparency = 1
raceLabel.Font = Enum.Font.GothamMedium
raceLabel.TextSize = 14
raceLabel.TextXAlignment = Enum.TextXAlignment.Left
raceLabel.TextColor3 = Color3.fromRGB(200, 210, 230)
raceLabel.Text = "LAP 1/3  |  00:00.0"
raceLabel.Parent = panel

local staminaBg = Instance.new("Frame")
staminaBg.Size = UDim2.new(1, -24, 0, 14)
staminaBg.Position = UDim2.fromOffset(12, 72)
staminaBg.BackgroundColor3 = Color3.fromRGB(45, 52, 68)
staminaBg.BorderSizePixel = 0
staminaBg.Parent = panel

local staminaBgCorner = Instance.new("UICorner")
staminaBgCorner.CornerRadius = UDim.new(1, 0)
staminaBgCorner.Parent = staminaBg

local staminaFill = Instance.new("Frame")
staminaFill.Size = UDim2.fromScale(1, 1)
staminaFill.BackgroundColor3 = Color3.fromRGB(56, 189, 248)
staminaFill.BorderSizePixel = 0
staminaFill.Parent = staminaBg

local staminaFillCorner = Instance.new("UICorner")
staminaFillCorner.CornerRadius = UDim.new(1, 0)
staminaFillCorner.Parent = staminaFill

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -24, 0, 22)
statusLabel.Position = UDim2.fromOffset(12, 94)
statusLabel.BackgroundTransparency = 1
statusLabel.Font = Enum.Font.GothamBold
statusLabel.TextSize = 13
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.TextColor3 = Color3.fromRGB(250, 204, 21)
statusLabel.Text = ""
statusLabel.Parent = panel

local function formatTime(seconds)
	seconds = math.max(0, seconds)
	local mins = math.floor(seconds / 60)
	local secs = seconds - (mins * 60)
	return string.format("%02d:%04.1f", mins, secs)
end

-- Terima update balapan dari server
raceEvent.OnClientEvent:Connect(function(action, data)
	if action == "Update" then
		raceState.checkpoint = data.checkpoint
		raceState.totalCheckpoints = data.totalCheckpoints
		raceState.lap = data.lap
		raceState.totalLaps = data.totalLaps
		raceState.startTime = data.startTime
		raceState.finished = data.finished
		if not data.finished then
			raceState.lastFinishText = nil
		end
	elseif action == "Finish" then
		raceState.finished = true
		raceState.lastFinishText = string.format("FINISH! %s (+%d Coins)", formatTime(data.time), data.reward)
	end
end)

local function isBicycleSeat(seat)
	if not seat or not seat:IsA("VehicleSeat") then
		return false
	end
	return seat.Name == "BikeSeat" or seat:GetAttribute("IsBicycle") == true
end

local function detachBike()
	if alignOrientation then
		alignOrientation:Destroy()
		alignOrientation = nil
	end
	if seatAttachment then
		seatAttachment:Destroy()
		seatAttachment = nil
	end
	activeSeat = nil
	currentSpeed = 0
	currentLean = 0
	isDrafting = false
	screenGui.Enabled = false
end

local function attachBike(seat)
	detachBike()
	activeSeat = seat
	seat.Torque = 0 -- cegah torsi bawaan melawan sistem kemudi custom

	local look = seat.CFrame.LookVector
	yaw = math.atan2(-look.X, -look.Z)
	currentSpeed = 0
	currentLean = 0

	seatAttachment = Instance.new("Attachment")
	seatAttachment.Name = "BikeAlignAttachment"
	seatAttachment.Parent = seat

	alignOrientation = Instance.new("AlignOrientation")
	alignOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
	alignOrientation.Attachment0 = seatAttachment
	alignOrientation.MaxTorque = 100000
	alignOrientation.Responsiveness = 18
	alignOrientation.CFrame = CFrame.Angles(0, yaw, 0)
	alignOrientation.Parent = seat

	screenGui.Enabled = player:GetAttribute("ShowHUD") ~= false
end

player:GetAttributeChangedSignal("ShowHUD"):Connect(function()
	if activeSeat then
		screenGui.Enabled = player:GetAttribute("ShowHUD") ~= false
	end
end)

local function checkSlipstream(seat, flatForward)
	local origin = seat.Position
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and other.Character then
			local otherRoot = other.Character:FindFirstChild("HumanoidRootPart")
			if otherRoot then
				local offset = otherRoot.Position - origin
				local dist = offset.Magnitude
				if dist > 4 and dist <= DRAFT_DISTANCE then
					local dir = offset.Unit
					if flatForward:Dot(dir) >= DRAFT_DOT and otherRoot.AssemblyLinearVelocity.Magnitude >= DRAFT_MIN_SPEED then
						return true
					end
				end
			end
		end
	end
	return false
end

local function bindCharacter(character)
	detachBike()
	local humanoid = character:WaitForChild("Humanoid")
	humanoid.Seated:Connect(function(isSeated, seatPart)
		if isSeated and isBicycleSeat(seatPart) then
			attachBike(seatPart)
		else
			detachBike()
		end
	end)
end

if player.Character then
	bindCharacter(player.Character)
end
player.CharacterAdded:Connect(bindCharacter)

RunService.Heartbeat:Connect(function(dt)
	if not activeSeat or not activeSeat.Parent or not alignOrientation then
		return
	end

	local throttle = activeSeat.ThrottleFloat
	local steer = activeSeat.SteerFloat

	-- Cek boost (Shift kiri) dengan dukungan Infinite Stamina
	local infiniteAttr = player:GetAttribute("InfiniteStamina")
	local hasInfiniteStamina = if infiniteAttr ~= nil then infiniteAttr == true else INFINITE_STAMINA
	local wantsBoost = not UserInputService:GetFocusedTextBox()
		and UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
		and throttle > 0
	local isBoosting = wantsBoost and (hasInfiniteStamina or stamina > 1)

	if hasInfiniteStamina then
		stamina = MAX_STAMINA
	elseif isBoosting then
		stamina = math.max(0, stamina - STAMINA_DRAIN * dt)
	else
		stamina = math.min(MAX_STAMINA, stamina + STAMINA_REGEN * dt)
	end

	local baseForward = (CFrame.Angles(0, yaw, 0)).LookVector
	isDrafting = currentSpeed > DRAFT_MIN_SPEED and checkSlipstream(activeSeat, baseForward)

	-- Hitung kecepatan maksimum efektif (mendukung pengaturan uji dari server/Studio)
	local baseMaxSpeed = player:GetAttribute("DevMaxSpeed")
	if typeof(baseMaxSpeed) ~= "number" then
		baseMaxSpeed = MAX_SPEED
	else
		baseMaxSpeed = math.clamp(baseMaxSpeed, 30, 140)
	end
	local maxSpeed = baseMaxSpeed
		+ (isBoosting and BOOST_BONUS or 0)
		+ (isDrafting and SLIPSTREAM_BONUS or 0)

	-- Akselerasi / deselerasi
	if throttle > 0 then
		local accelRate = ACCEL * (isBoosting and 1.35 or 1)
		currentSpeed = math.min(maxSpeed, currentSpeed + accelRate * throttle * dt)
	elseif throttle < 0 then
		if currentSpeed > 0 then
			currentSpeed = math.max(0, currentSpeed - BRAKE_DECEL * dt)
		else
			currentSpeed = math.max(-18, currentSpeed + ACCEL * 0.5 * throttle * dt)
		end
	else
		if currentSpeed > 0 then
			currentSpeed = math.max(0, currentSpeed - COAST_DECEL * dt)
		elseif currentSpeed < 0 then
			currentSpeed = math.min(0, currentSpeed + COAST_DECEL * dt)
		end
	end

	-- Kemudi responsif terhadap kecepatan & sensitivitas menu
	local turnSens = player:GetAttribute("TurnSensitivity")
	if typeof(turnSens) ~= "number" then
		turnSens = 1.0
	else
		turnSens = math.clamp(turnSens, 0.5, 1.5)
	end
	local speedFactor = math.clamp(math.abs(currentSpeed) / 18, 0.2, 1)
	local directionSign = currentSpeed >= -0.1 and 1 or -1
	yaw -= steer * (TURN_SPEED * turnSens) * speedFactor * directionSign * dt

	-- Efek miring (lean) halus saat belok
	local leanEnabled = player:GetAttribute("BikeLeanEnabled") ~= false
	local targetLean = leanEnabled
		and (-steer * MAX_LEAN * math.clamp(math.abs(currentSpeed) / baseMaxSpeed, 0, 1))
		or 0
	currentLean += (targetLean - currentLean) * math.min(1, dt * 10)

	-- Raycast ke tanah agar sepeda mengikuti kemiringan tanjakan/turunan
	local bikeModel = activeSeat:FindFirstAncestorOfClass("Model")
	local filter = { activeSeat }
	if bikeModel then
		table.insert(filter, bikeModel)
	end
	if player.Character then
		table.insert(filter, player.Character)
	end

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = filter

	local rayResult = workspace:Raycast(activeSeat.Position + Vector3.new(0, 1, 0), Vector3.new(0, -6, 0), rayParams)
	local forward = (CFrame.Angles(0, yaw, 0)).LookVector

	if rayResult then
		local normal = rayResult.Normal
		local right = forward:Cross(normal).Unit
		local alignedForward = normal:Cross(right).Unit
		alignOrientation.CFrame = CFrame.fromMatrix(Vector3.zero, right, normal, -alignedForward)
			* CFrame.Angles(0, 0, currentLean)

		local vel = activeSeat.AssemblyLinearVelocity
		activeSeat.AssemblyLinearVelocity = Vector3.new(
			alignedForward.X * currentSpeed,
			math.max(vel.Y, alignedForward.Y * currentSpeed),
			alignedForward.Z * currentSpeed
		)
	else
		alignOrientation.CFrame = CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, currentLean)
		local vel = activeSeat.AssemblyLinearVelocity
		activeSeat.AssemblyLinearVelocity = Vector3.new(forward.X * currentSpeed, vel.Y, forward.Z * currentSpeed)
	end

	-- Update HUD
	local kmh = math.floor(math.abs(currentSpeed) * 1.4)
	speedLabel.Text = string.format("%d KM/H", kmh)

	local elapsed = raceState.startTime and (workspace:GetServerTimeNow() - raceState.startTime) or 0
	raceLabel.Text = string.format("LAP %d/%d  |  %s", raceState.lap, raceState.totalLaps, formatTime(elapsed))

	staminaFill.Size = UDim2.fromScale(stamina / MAX_STAMINA, 1)
	staminaFill.BackgroundColor3 = isBoosting
		and Color3.fromRGB(249, 115, 22)
		or Color3.fromRGB(56, 189, 248)

	if raceState.lastFinishText then
		statusLabel.Text = raceState.lastFinishText
		statusLabel.TextColor3 = Color3.fromRGB(74, 222, 128)
	elseif isDrafting then
		statusLabel.Text = "SLIPSTREAM!"
		statusLabel.TextColor3 = Color3.fromRGB(250, 204, 21)
	elseif isBoosting then
		statusLabel.Text = "BOOST"
		statusLabel.TextColor3 = Color3.fromRGB(249, 115, 22)
	else
		statusLabel.Text = ""
	end
end)
