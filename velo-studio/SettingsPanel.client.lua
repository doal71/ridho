-- SettingsPanel.client.lua
-- Simpan sebagai LocalScript di StarterPlayer > StarterPlayerScripts (Roblox Studio)
-- UI ScreenGui resmi bergaya gelap (dark window) dengan tab Umum & Dev / Tes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local raceEvent = ReplicatedStorage:WaitForChild("RaceEvent")

-- Palet warna gelap (Obsidian / Dark Slate)
local COLORS = {
	Background = Color3.fromRGB(16, 18, 24),
	Header = Color3.fromRGB(22, 26, 35),
	Surface = Color3.fromRGB(26, 30, 41),
	SurfaceHover = Color3.fromRGB(34, 40, 54),
	Border = Color3.fromRGB(48, 56, 72),
	Accent = Color3.fromRGB(56, 189, 248),
	AccentDim = Color3.fromRGB(30, 64, 88),
	Text = Color3.fromRGB(241, 245, 249),
	SubText = Color3.fromRGB(148, 163, 184),
	Success = Color3.fromRGB(74, 222, 128),
	Warning = Color3.fromRGB(250, 204, 21),
}

local TOGGLE_KEY = Enum.KeyCode.RightControl

-- Inisialisasi default atribut lokal
if player:GetAttribute("ShowHUD") == nil then
	player:SetAttribute("ShowHUD", true)
end
if player:GetAttribute("BikeLeanEnabled") == nil then
	player:SetAttribute("BikeLeanEnabled", true)
end
if player:GetAttribute("TurnSensitivity") == nil then
	player:SetAttribute("TurnSensitivity", 1.0)
end

local function addCorner(instance, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = instance
	return corner
end

local function addStroke(instance, color, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color or COLORS.Border
	stroke.Thickness = thickness or 1
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = instance
	return stroke
end

-- ScreenGui utama
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "VeloMenu"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- Tombol pembuka (untuk mouse / mobile)
local openButton = Instance.new("TextButton")
openButton.Name = "ToggleMenuButton"
openButton.Size = UDim2.fromOffset(92, 34)
openButton.Position = UDim2.new(0, 16, 0.5, -17)
openButton.BackgroundColor3 = COLORS.Header
openButton.BorderSizePixel = 0
openButton.Font = Enum.Font.GothamBold
openButton.TextSize = 13
openButton.TextColor3 = COLORS.Text
openButton.Text = "Menu"
openButton.AutoButtonColor = false
openButton.Parent = screenGui
addCorner(openButton, 8)
addStroke(openButton, COLORS.Border, 1)

-- Window utama
local window = Instance.new("Frame")
window.Name = "MainWindow"
window.Size = UDim2.fromOffset(420, 310)
window.AnchorPoint = Vector2.new(0.5, 0.5)
window.Position = UDim2.fromScale(0.5, 0.5)
window.BackgroundColor3 = COLORS.Background
window.BorderSizePixel = 0
window.Visible = false
window.ClipsDescendants = true
window.Parent = screenGui
addCorner(window, 10)
addStroke(window, COLORS.Border, 1.2)

local windowScale = Instance.new("UIScale")
windowScale.Scale = 1
windowScale.Parent = window

-- Header / Title Bar (bisa di-drag)
local titleBar = Instance.new("Frame")
titleBar.Name = "TitleBar"
titleBar.Size = UDim2.new(1, 0, 0, 42)
titleBar.BackgroundColor3 = COLORS.Header
titleBar.BorderSizePixel = 0
titleBar.Parent = window

local titleAccent = Instance.new("Frame")
titleAccent.Size = UDim2.new(1, 0, 0, 2)
titleAccent.Position = UDim2.new(0, 0, 1, -2)
titleAccent.BackgroundColor3 = COLORS.Accent
titleAccent.BackgroundTransparency = 0.35
titleAccent.BorderSizePixel = 0
titleAccent.Parent = titleBar

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -90, 1, 0)
titleLabel.Position = UDim2.fromOffset(14, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 15
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.TextColor3 = COLORS.Text
titleLabel.Text = "Velo Studio  •  Pengaturan"
titleLabel.Parent = titleBar

local closeButton = Instance.new("TextButton")
closeButton.Size = UDim2.fromOffset(28, 28)
closeButton.Position = UDim2.new(1, -36, 0.5, -14)
closeButton.BackgroundColor3 = COLORS.Surface
closeButton.BorderSizePixel = 0
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 14
closeButton.TextColor3 = COLORS.SubText
closeButton.Text = "X"
closeButton.AutoButtonColor = false
closeButton.Parent = titleBar
addCorner(closeButton, 6)

-- Footer hint
local footer = Instance.new("TextLabel")
footer.Size = UDim2.new(1, -20, 0, 20)
footer.Position = UDim2.new(0, 12, 1, -24)
footer.BackgroundTransparency = 1
footer.Font = Enum.Font.Gotham
footer.TextSize = 11
footer.TextXAlignment = Enum.TextXAlignment.Left
footer.TextColor3 = COLORS.SubText
footer.Text = "Tekan RightControl atau tombol Menu untuk buka/tutup"
footer.Parent = window

-- Area Sidebar (Tabs) & Konten
local sidebar = Instance.new("Frame")
sidebar.Name = "Sidebar"
sidebar.Size = UDim2.new(0, 118, 1, -78)
sidebar.Position = UDim2.fromOffset(10, 50)
sidebar.BackgroundColor3 = COLORS.Header
sidebar.BorderSizePixel = 0
sidebar.Parent = window
addCorner(sidebar, 8)
addStroke(sidebar, COLORS.Border, 1)

local sidebarLayout = Instance.new("UIListLayout")
sidebarLayout.FillDirection = Enum.FillDirection.Vertical
sidebarLayout.Padding = UDim.new(0, 6)
sidebarLayout.SortOrder = Enum.SortOrder.LayoutOrder
sidebarLayout.Parent = sidebar

local sidebarPad = Instance.new("UIPadding")
sidebarPad.PaddingTop = UDim.new(0, 8)
sidebarPad.PaddingLeft = UDim.new(0, 8)
sidebarPad.PaddingRight = UDim.new(0, 8)
sidebarPad.Parent = sidebar

local contentHost = Instance.new("Frame")
contentHost.Name = "ContentHost"
contentHost.Size = UDim2.new(1, -148, 1, -78)
contentHost.Position = UDim2.fromOffset(138, 50)
contentHost.BackgroundTransparency = 1
contentHost.Parent = window

-- Drag window via TitleBar (Mouse & Touch)
do
	local dragging = false
	local dragStart = Vector2.zero
	local startPos = UDim2.new()

	titleBar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = window.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if not dragging then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			local delta = input.Position - dragStart
			window.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end)
end

-- Sistem Tab
local tabs = {}
local activeTabName = nil

local function switchTab(name)
	activeTabName = name
	for tabName, entry in pairs(tabs) do
		local isActive = (tabName == name)
		entry.Page.Visible = isActive
		entry.Button.BackgroundColor3 = isActive and COLORS.AccentDim or Color3.fromRGB(0, 0, 0)
		entry.Button.BackgroundTransparency = isActive and 0 or 1
		entry.Button.TextColor3 = isActive and COLORS.Accent or COLORS.SubText
	end
end

local function createTab(name, order)
	local button = Instance.new("TextButton")
	button.Name = name .. "TabBtn"
	button.Size = UDim2.new(1, 0, 0, 32)
	button.BackgroundTransparency = 1
	button.BorderSizePixel = 0
	button.Font = Enum.Font.GothamMedium
	button.TextSize = 13
	button.TextXAlignment = Enum.TextXAlignment.Left
	button.TextColor3 = COLORS.SubText
	button.Text = "  " .. name
	button.LayoutOrder = order
	button.AutoButtonColor = false
	button.Parent = sidebar
	addCorner(button, 6)

	local page = Instance.new("ScrollingFrame")
	page.Name = name .. "Page"
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 4
	page.ScrollBarImageColor3 = COLORS.Border
	page.CanvasSize = UDim2.fromOffset(0, 0)
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.Visible = false
	page.Parent = contentHost

	local pageLayout = Instance.new("UIListLayout")
	pageLayout.FillDirection = Enum.FillDirection.Vertical
	pageLayout.Padding = UDim.new(0, 8)
	pageLayout.SortOrder = Enum.SortOrder.LayoutOrder
	pageLayout.Parent = page

	local pagePad = Instance.new("UIPadding")
	pagePad.PaddingRight = UDim.new(0, 6)
	pagePad.PaddingBottom = UDim.new(0, 6)
	pagePad.Parent = page

	tabs[name] = {
		Button = button,
		Page = page,
	}

	button.MouseButton1Click:Connect(function()
		switchTab(name)
	end)

	return page
end

-- Komponen UI: Info Label
local function createNote(parent, text, color, order)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 0, 0)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Gotham
	label.TextSize = 12
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = color or COLORS.SubText
	label.Text = text
	label.LayoutOrder = order or 1
	label.Parent = parent
	return label
end

-- Komponen UI: Toggle
local function createToggle(parent, labelText, initialValue, onChanged, order)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 38)
	row.BackgroundColor3 = COLORS.Surface
	row.BorderSizePixel = 0
	row.LayoutOrder = order or 1
	row.Parent = parent
	addCorner(row, 8)
	addStroke(row, COLORS.Border, 1)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -68, 1, 0)
	label.Position = UDim2.fromOffset(12, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 13
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = COLORS.Text
	label.Text = labelText
	label.Parent = row

	local switch = Instance.new("TextButton")
	switch.Size = UDim2.fromOffset(42, 22)
	switch.Position = UDim2.new(1, -54, 0.5, -11)
	switch.BackgroundColor3 = initialValue and COLORS.Accent or COLORS.Border
	switch.BorderSizePixel = 0
	switch.Text = ""
	switch.AutoButtonColor = false
	switch.Parent = row
	addCorner(switch, 11)

	local knob = Instance.new("Frame")
	knob.Size = UDim2.fromOffset(16, 16)
	knob.Position = initialValue and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3)
	knob.BackgroundColor3 = COLORS.Text
	knob.BorderSizePixel = 0
	knob.Parent = switch
	addCorner(knob, 8)

	local state = initialValue
	local function applyVisual(newState)
		state = newState
		TweenService:Create(switch, TweenInfo.new(0.15), {
			BackgroundColor3 = state and COLORS.Accent or COLORS.Border,
		}):Play()
		TweenService:Create(knob, TweenInfo.new(0.15), {
			Position = state and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3),
		}):Play()
	end

	switch.MouseButton1Click:Connect(function()
		applyVisual(not state)
		if onChanged then
			onChanged(state)
		end
	end)

	return {
		Row = row,
		Set = function(val, silent)
			applyVisual(val)
			if not silent and onChanged then
				onChanged(val)
			end
		end,
	}
end

-- Komponen UI: Slider
local function createSlider(parent, labelText, minVal, maxVal, initialValue, step, formatStr, onChanged, order)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 52)
	row.BackgroundColor3 = COLORS.Surface
	row.BorderSizePixel = 0
	row.LayoutOrder = order or 1
	row.Parent = parent
	addCorner(row, 8)
	addStroke(row, COLORS.Border, 1)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -80, 0, 22)
	title.Position = UDim2.fromOffset(12, 6)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamMedium
	title.TextSize = 13
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = COLORS.Text
	title.Text = labelText
	title.Parent = row

	local valueLabel = Instance.new("TextLabel")
	valueLabel.Size = UDim2.fromOffset(64, 22)
	valueLabel.Position = UDim2.new(1, -76, 0, 6)
	valueLabel.BackgroundTransparency = 1
	valueLabel.Font = Enum.Font.GothamBold
	valueLabel.TextSize = 12
	valueLabel.TextXAlignment = Enum.TextXAlignment.Right
	valueLabel.TextColor3 = COLORS.Accent
	valueLabel.Text = string.format(formatStr, initialValue)
	valueLabel.Parent = row

	local track = Instance.new("Frame")
	track.Size = UDim2.new(1, -24, 0, 8)
	track.Position = UDim2.fromOffset(12, 34)
	track.BackgroundColor3 = COLORS.Border
	track.BorderSizePixel = 0
	track.Parent = row
	addCorner(track, 4)

	local initialAlpha = math.clamp((initialValue - minVal) / (maxVal - minVal), 0, 1)
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(initialAlpha, 1)
	fill.BackgroundColor3 = COLORS.Accent
	fill.BorderSizePixel = 0
	fill.Parent = track
	addCorner(fill, 4)

	local knob = Instance.new("Frame")
	knob.Size = UDim2.fromOffset(14, 14)
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Position = UDim2.new(initialAlpha, 0, 0.5, 0)
	knob.BackgroundColor3 = COLORS.Text
	knob.BorderSizePixel = 0
	knob.Parent = track
	addCorner(knob, 7)

	local dragging = false
	local function setFromX(absX)
		local width = track.AbsoluteSize.X
		if width <= 0 then
			return
		end
		local alpha = math.clamp((absX - track.AbsolutePosition.X) / width, 0, 1)
		local rawValue = minVal + (maxVal - minVal) * alpha
		local snapped = math.floor(rawValue / step + 0.5) * step
		snapped = math.clamp(snapped, minVal, maxVal)
		local finalAlpha = (snapped - minVal) / (maxVal - minVal)

		fill.Size = UDim2.fromScale(finalAlpha, 1)
		knob.Position = UDim2.new(finalAlpha, 0, 0.5, 0)
		valueLabel.Text = string.format(formatStr, snapped)
		if onChanged then
			onChanged(snapped)
		end
	end

	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromX(input.Position.X)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if not dragging then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			setFromX(input.Position.X)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	return row
end

-- Komponen UI: Button
local function createButton(parent, labelText, onClick, order)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 36)
	btn.BackgroundColor3 = COLORS.Surface
	btn.BorderSizePixel = 0
	btn.Font = Enum.Font.GothamMedium
	btn.TextSize = 13
	btn.TextColor3 = COLORS.Text
	btn.Text = labelText
	btn.AutoButtonColor = false
	btn.LayoutOrder = order or 1
	btn.Parent = parent
	addCorner(btn, 8)
	addStroke(btn, COLORS.Border, 1)

	btn.MouseEnter:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = COLORS.SurfaceHover }):Play()
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = COLORS.Surface }):Play()
	end)
	btn.MouseButton1Click:Connect(function()
		if onClick then
			onClick()
		end
	end)

	return btn
end

-- Isi Tab "Umum"
local generalPage = createTab("Umum", 1)

createToggle(generalPage, "Tampilkan HUD", player:GetAttribute("ShowHUD") ~= false, function(val)
	player:SetAttribute("ShowHUD", val)
end, 1)

createToggle(generalPage, "Efek Miring (Lean)", player:GetAttribute("BikeLeanEnabled") ~= false, function(val)
	player:SetAttribute("BikeLeanEnabled", val)
end, 2)

createSlider(
	generalPage,
	"Sensitivitas Belok",
	0.5,
	1.5,
	player:GetAttribute("TurnSensitivity") or 1.0,
	0.1,
	"%.1fx",
	function(val)
		player:SetAttribute("TurnSensitivity", val)
	end,
	3
)

createButton(generalPage, "Reset Kamera Belakang", function()
	local camera = workspace.CurrentCamera
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if camera and root then
		camera.CFrame = CFrame.new(root.Position - root.CFrame.LookVector * 12 + Vector3.new(0, 5, 0), root.Position)
	end
end, 4)

-- Isi Tab "Dev / Tes" (dieksekusi & divalidasi oleh RaceManager di server)
local devPage = createTab("Dev / Tes", 2)

local devStatus = createNote(
	devPage,
	RunService:IsStudio()
		and "Mode Studio aktif: perubahan divalidasi oleh server."
		or "Hanya aktif untuk admin/developer yang terdaftar di RaceManager.",
	RunService:IsStudio() and COLORS.Success or COLORS.Warning,
	1
)
devStatus.Name = "DevStatus"

local initialInfStamina = player:GetAttribute("InfiniteStamina")
if initialInfStamina == nil then
	initialInfStamina = true
end

local infToggle = createToggle(devPage, "Infinite Stamina", initialInfStamina == true, function(val)
	raceEvent:FireServer("DevAction", {
		action = "SetInfiniteStamina",
		value = val,
	})
end, 2)

-- Sinkronisasi ulang jika atribut InfiniteStamina diubah oleh server
player:GetAttributeChangedSignal("InfiniteStamina"):Connect(function()
	local attr = player:GetAttribute("InfiniteStamina")
	if attr ~= nil then
		infToggle.Set(attr == true, true)
	end
end)

createSlider(
	devPage,
	"Kecepatan Uji (Max)",
	40,
	120,
	player:GetAttribute("DevMaxSpeed") or 65,
	5,
	"%d st/s",
	function(val)
		raceEvent:FireServer("DevAction", {
			action = "SetMaxSpeed",
			value = val,
		})
	end,
	3
)

createButton(devPage, "Respawn ke Checkpoint Terakhir", function()
	raceEvent:FireServer("DevAction", {
		action = "RespawnCheckpoint",
	})
end, 4)

createButton(devPage, "Reset Balapan (Lap 1)", function()
	raceEvent:FireServer("DevAction", {
		action = "ResetRace",
	})
end, 5)

-- Aktifkan tab pertama
switchTab("Umum")

-- Fungsi buka / tutup window
local isOpen = false
local function setMenuOpen(open)
	isOpen = open
	if open then
		window.Visible = true
		windowScale.Scale = 0.94
		TweenService:Create(windowScale, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Scale = 1,
		}):Play()
		openButton.Text = "Tutup"
		openButton.TextColor3 = COLORS.Accent
	else
		window.Visible = false
		openButton.Text = "Menu"
		openButton.TextColor3 = COLORS.Text
	end
end

openButton.MouseButton1Click:Connect(function()
	setMenuOpen(not isOpen)
end)

closeButton.MouseButton1Click:Connect(function()
	setMenuOpen(false)
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or UserInputService:GetFocusedTextBox() then
		return
	end
	if input.KeyCode == TOGGLE_KEY then
		setMenuOpen(not isOpen)
	end
end)
