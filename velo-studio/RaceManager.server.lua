-- RaceManager.server.lua
-- Simpan sebagai Script di ServerScriptService (Roblox Studio)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- Konfigurasi balapan
local TOTAL_LAPS = 3
local FALL_Y = -20 -- batas ketinggian jatuh (mis. permukaan air)
local REWARD_COINS = 250

-- Konfigurasi Developer / Testing
local DEFAULT_INFINITE_STAMINA = true
local ADMIN_USER_IDS = {
	-- Tambahkan UserId admin/developer di sini, contoh: [12345678] = true,
}

local function isAuthorizedDev(player)
	return RunService:IsStudio() or ADMIN_USER_IDS[player.UserId] == true
end

-- Buat RemoteEvent otomatis jika belum ada
local raceEvent = ReplicatedStorage:FindFirstChild("RaceEvent")
if not raceEvent then
	raceEvent = Instance.new("RemoteEvent")
	raceEvent.Name = "RaceEvent"
	raceEvent.Parent = ReplicatedStorage
end

-- Ambil dan urutkan checkpoints berdasarkan angka nama part
local checkpointsFolder = workspace:WaitForChild("Checkpoints", 10)
local checkpoints = {}
if checkpointsFolder then
	for _, child in ipairs(checkpointsFolder:GetChildren()) do
		if child:IsA("BasePart") then
			local index = tonumber(child.Name)
			if index then
				checkpoints[index] = child
			end
		end
	end
else
	warn("[RaceManager] Folder 'Checkpoints' tidak ditemukan di Workspace.")
end

local totalCheckpoints = #checkpoints
local playerStates = {} -- [Player] = { checkpoint, lap, startTime, finished, lastCFrame, debounce }

local function resetState(player, startCFrame)
	playerStates[player] = {
		checkpoint = 0,
		lap = 1,
		startTime = nil,
		finished = false,
		lastCFrame = startCFrame,
		debounce = 0,
	}
end

local function syncClient(player)
	local state = playerStates[player]
	if not state then
		return
	end
	raceEvent:FireClient(player, "Update", {
		checkpoint = state.checkpoint,
		totalCheckpoints = totalCheckpoints,
		lap = state.lap,
		totalLaps = TOTAL_LAPS,
		startTime = state.startTime,
		finished = state.finished,
	})
end

Players.PlayerAdded:Connect(function(player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Value = 0
	coins.Parent = leaderstats

	local wins = Instance.new("IntValue")
	wins.Name = "Wins"
	wins.Value = 0
	wins.Parent = leaderstats

	local lapValue = Instance.new("IntValue")
	lapValue.Name = "Lap"
	lapValue.Value = 1
	lapValue.Parent = leaderstats

	player:SetAttribute("InfiniteStamina", DEFAULT_INFINITE_STAMINA)
	resetState(player, nil)

	player.CharacterAdded:Connect(function(character)
		local root = character:WaitForChild("HumanoidRootPart", 5)
		if root and not playerStates[player].lastCFrame then
			playerStates[player].lastCFrame = root.CFrame
		end
		syncClient(player)
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	playerStates[player] = nil
end)

-- Cari player dari part yang menyentuh checkpoint (mendukung karakter & model sepeda)
local function getPlayerFromHit(hit)
	local model = hit:FindFirstAncestorOfClass("Model")
	if not model then
		return nil
	end

	local player = Players:GetPlayerFromCharacter(model)
	if player then
		return player
	end

	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("VehicleSeat") and desc.Occupant then
			local occupantChar = desc.Occupant.Parent
			return Players:GetPlayerFromCharacter(occupantChar)
		end
	end

	return nil
end

-- Hubungkan event Touched ke setiap checkpoint
for index, part in ipairs(checkpoints) do
	part.Touched:Connect(function(hit)
		local player = getPlayerFromHit(hit)
		if not player then
			return
		end

		local state = playerStates[player]
		if not state or state.finished then
			return
		end

		local now = os.clock()
		if now - state.debounce < 0.5 then
			return
		end

		-- Mulai balapan saat menyentuh Checkpoint 1 pertama kali
		if state.checkpoint == 0 and index == 1 then
			state.checkpoint = 1
			state.startTime = workspace:GetServerTimeNow()
			state.lastCFrame = part.CFrame + Vector3.new(0, 4, 0)
			state.debounce = now
			syncClient(player)
			return
		end

		-- Lanjut ke checkpoint berikutnya secara berurutan
		if index == state.checkpoint + 1 then
			state.checkpoint = index
			state.lastCFrame = part.CFrame + Vector3.new(0, 4, 0)
			state.debounce = now
			syncClient(player)
			return
		end

		-- Melewati Checkpoint 1 setelah checkpoint terakhir = selesai 1 lap
		if state.checkpoint == totalCheckpoints and index == 1 then
			state.debounce = now
			state.lastCFrame = part.CFrame + Vector3.new(0, 4, 0)

			if state.lap >= TOTAL_LAPS then
				state.finished = true
				local elapsed = workspace:GetServerTimeNow() - (state.startTime or workspace:GetServerTimeNow())

				local ls = player:FindFirstChild("leaderstats")
				if ls then
					ls.Coins.Value += REWARD_COINS
					ls.Wins.Value += 1
				end

				raceEvent:FireClient(player, "Finish", {
					time = elapsed,
					reward = REWARD_COINS,
				})
				syncClient(player)

				-- Reset otomatis setelah 5 detik agar bisa balapan ulang
				task.delay(5, function()
					if player.Parent and playerStates[player] then
						resetState(player, state.lastCFrame)
						local stats = player:FindFirstChild("leaderstats")
						if stats then
							stats.Lap.Value = 1
						end
						syncClient(player)
					end
				end)
			else
				state.lap += 1
				state.checkpoint = 1
				local ls = player:FindFirstChild("leaderstats")
				if ls then
					ls.Lap.Value = state.lap
				end
				syncClient(player)
			end
		end
	end)
end

-- Auto-respawn ke checkpoint terakhir jika jatuh melewati FALL_Y
local function respawnPlayer(player, safeCFrame)
	local char = player.Character
	if not char or not safeCFrame then
		return
	end

	local humanoid = char:FindFirstChildOfClass("Humanoid")
	local targetModel = char

	if humanoid and humanoid.SeatPart then
		local bikeModel = humanoid.SeatPart:FindFirstAncestorOfClass("Model")
		if bikeModel then
			targetModel = bikeModel
		end
	end

	targetModel:PivotTo(safeCFrame)
	for _, part in ipairs(targetModel:GetDescendants()) do
		if part:IsA("BasePart") then
			part.AssemblyLinearVelocity = Vector3.zero
			part.AssemblyAngularVelocity = Vector3.zero
		end
	end
end

RunService.Heartbeat:Connect(function()
	for player, state in pairs(playerStates) do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root.Position.Y < FALL_Y and state.lastCFrame then
			respawnPlayer(player, state.lastCFrame)
		end
	end
end)

-- Validasi aksi dari panel Dev / Tes (hanya di Roblox Studio atau ADMIN_USER_IDS)
raceEvent.OnServerEvent:Connect(function(player, kind, payload)
	if kind ~= "DevAction" or typeof(payload) ~= "table" then
		return
	end
	if not isAuthorizedDev(player) then
		return
	end

	local action = payload.action
	local state = playerStates[player]

	if action == "SetInfiniteStamina" and typeof(payload.value) == "boolean" then
		player:SetAttribute("InfiniteStamina", payload.value)
	elseif action == "SetMaxSpeed" and typeof(payload.value) == "number" then
		local clamped = math.clamp(payload.value, 30, 140)
		player:SetAttribute("DevMaxSpeed", clamped)
	elseif action == "RespawnCheckpoint" and state and state.lastCFrame then
		respawnPlayer(player, state.lastCFrame)
	elseif action == "ResetRace" and state then
		resetState(player, state.lastCFrame)
		local ls = player:FindFirstChild("leaderstats")
		if ls and ls:FindFirstChild("Lap") then
			ls.Lap.Value = 1
		end
		syncClient(player)
	end
end)
