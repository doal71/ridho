-- ===== GAME LOCK =====
local ALLOWED_PLACE_IDS = {
    [73956553001240] = true,  -- Volleyball Legends
    [134314141048307] = true,
    [102580589030177] = true,
}

local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
local Library = loadstring(game:HttpGet(repo .. "Library.lua"))()

-- Notification override (used by HideNotifications toggle later)
local OriginalNotify = Library.Notify
Library.Notify = function(self, ...)
    if not _G.HideNotifications then
        OriginalNotify(self, ...)
    end
end

if not ALLOWED_PLACE_IDS[game.PlaceId] then
    Library:Notify("This script only works in supported games. Unsupported game.", 6)
    return
end

local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local Options = Library.Options

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

Library.ShowToggleFrameInKeybinds = true -- keeps a togglable UI button for mobile users

local Window = Library:CreateWindow({
    Title = "Volleyball Legends",
    Footer = "VB Legends Hub",
    ToggleKeybind = Enum.KeyCode.RightControl,
    Center = true,
    AutoShow = true
})

local Tabs = {
    Player = Window:AddTab("Player", "user"),
    Hitbox = Window:AddTab("Hitbox", "target"),
    Ball = Window:AddTab("Ball", "circle"),
    Visuals = Window:AddTab("Visuals", "eye"),
    Misc = Window:AddTab("Misc", "settings"),
    UISettings = Window:AddTab("UI Settings", "sliders-horizontal")
}

-- PLAYER TAB
local MovementBox = Tabs.Player:AddLeftGroupbox("Movement")

MovementBox:AddSlider("WalkSpeed", {
    Text = "Walk Speed",
    Default = 16,
    Min = 16,
    Max = 250,
    Rounding = 0,
    Callback = function(Value)
        if LocalPlayer.Character then
            LocalPlayer.Character.Humanoid.WalkSpeed = Value
        end
    end
})

MovementBox:AddSlider("JumpPower", {
    Text = "Jump Power",
    Default = 50,
    Min = 50,
    Max = 500,
    Rounding = 0,
    Callback = function(Value)
        if LocalPlayer.Character then
            LocalPlayer.Character.Humanoid.JumpPower = Value
        end
    end
})

MovementBox:AddToggle("InfJump", {
    Text = "Infinite Jump",
    Default = false,
    Callback = function(Value)
        _G.InfJump = Value
    end
})

UserInputService.JumpRequest:Connect(function()
    if _G.InfJump then
        local char = LocalPlayer.Character
        if char then
            char.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end
end)

-- AIR ROTATION
local AirRotationBox = Tabs.Player:AddRightGroupbox("Air Rotation")

AirRotationBox:AddToggle("AirRotation", {
    Text = "Air Rotation (Shift Lock Style)",
    Default = false,
    Callback = function(Value)
        _G.AirRotation = Value
    end
})

AirRotationBox:AddSlider("RotationSpeed", {
    Text = "Rotation Speed",
    Default = 5,
    Min = 1,
    Max = 20,
    Rounding = 0,
    Callback = function(Value)
        _G.RotationSpeed = Value
    end
})

_G.RotationSpeed = 5

RunService.RenderStepped:Connect(function()
    if not _G.AirRotation then return end
    local char = LocalPlayer.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChild("Humanoid")
    if not hrp or not hum then return end

    if hum:GetState() == Enum.HumanoidStateType.Freefall or
       hum:GetState() == Enum.HumanoidStateType.Jumping then

        local camera = workspace.CurrentCamera
        local camCFrame = camera.CFrame
        local mouseDelta = UserInputService:GetMouseDelta()

        hrp.CFrame = CFrame.new(hrp.Position) *
            CFrame.Angles(0, math.rad(-mouseDelta.X * (_G.RotationSpeed * 0.1)), 0) *
            CFrame.Angles(0, select(2, camCFrame:ToEulerAnglesYXZ()), 0)
    end
end)

-- HITBOX TAB
local HitboxBox = Tabs.Hitbox:AddLeftGroupbox("Hitbox Expander")

HitboxBox:AddToggle("HitboxEnabled", {
    Text = "Enable Hitbox Expander",
    Default = false,
    Callback = function(Value)
        _G.HitboxEnabled = Value
        if not Value then
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer and player.Character then
                    local hrp = player.Character:FindFirstChild("HumanoidRootPart")
                    if hrp then
                        hrp.Size = Vector3.new(2, 2, 1)
                    end
                end
            end
        end
    end
})

HitboxBox:AddSlider("HitboxSize", {
    Text = "Hitbox Size",
    Default = 5,
    Min = 2,
    Max = 50,
    Rounding = 0,
    Suffix = " studs",
    Callback = function(Value)
        _G.HitboxSize = Value
    end
})

_G.HitboxSize = 5

HitboxBox:AddToggle("HitboxVisualizer", {
    Text = "Hitbox Visualizer",
    Default = false,
    Callback = function(Value)
        _G.HitboxVisualizer = Value
    end
})

RunService.RenderStepped:Connect(function()
    if not _G.HitboxEnabled then return end
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            local hrp = player.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                hrp.Size = Vector3.new(_G.HitboxSize, _G.HitboxSize, _G.HitboxSize)
                if _G.HitboxVisualizer then
                    hrp.Transparency = 0.5
                    hrp.Material = Enum.Material.ForceField
                    hrp.BrickColor = BrickColor.new("Bright red")
                else
                    hrp.Transparency = 1
                end
            end
        end
    end
end)

LocalPlayer.CharacterAdded:Connect(function()
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            local hrp = player.Character:FindFirstChild("HumanoidRootPart")
            if hrp then
                hrp.Size = Vector3.new(2, 2, 1)
            end
        end
    end
end)

-- BALL TAB
local BallBox = Tabs.Ball:AddLeftGroupbox("Ball Settings")

BallBox:AddToggle("AutoHit", {
    Text = "Auto Hit Ball",
    Default = false,
    Callback = function(Value)
        _G.AutoHit = Value
    end
})

BallBox:AddSlider("HitPower", {
    Text = "Hit Power",
    Default = 50,
    Min = 1,
    Max = 200,
    Rounding = 0,
    Callback = function(Value)
        _G.HitPower = Value
    end
})

BallBox:AddToggle("BallESP", {
    Text = "Ball ESP",
    Default = false,
    Callback = function(Value)
        _G.BallESP = Value
    end
})

-- VISUALS TAB
local ESPBox = Tabs.Visuals:AddLeftGroupbox("ESP")

local PlayerESPToggle = ESPBox:AddToggle("PlayerESP", {
    Text = "Player ESP",
    Default = false,
    Callback = function(Value)
        _G.PlayerESP = Value
    end
})

PlayerESPToggle:AddColorPicker("ESPColor", {
    Default = Color3.fromRGB(255, 0, 0),
    Title = "ESP Color",
    Transparency = 0,
    Callback = function(Value)
        _G.ESPColor = Value
    end
})

-- MISC TAB
local UtilitiesBox = Tabs.Misc:AddLeftGroupbox("Utilities")

UtilitiesBox:AddButton({
    Text = "Rejoin Server",
    Func = function()
        game:GetService("TeleportService"):Teleport(game.PlaceId)
    end
})

UtilitiesBox:AddButton({
    Text = "Reset Character",
    Func = function()
        LocalPlayer.Character.Humanoid.Health = 0
    end
})

UtilitiesBox:AddToggle("AntiAFK", {
    Text = "Anti AFK",
    Default = false,
    Callback = function(Value)
        _G.AntiAFK = Value
        if Value then
            local VirtualUser = game:GetService("VirtualUser")
            LocalPlayer.Idled:Connect(function()
                if _G.AntiAFK then
                    VirtualUser:CaptureController()
                    VirtualUser:ClickButton2(Vector2.new())
                end
            end)
        end
    end
})

-- AUTO EXECUTE (locked to supported games only)
UtilitiesBox:AddToggle("AutoExecute", {
    Text = "Auto Execute (Supported Games Only)",
    Default = false,
    Callback = function(Value)
        _G.AutoExecute = Value
        local folder = "autoexec"
        local fileName = folder .. "/VBLegendsHub.lua"

        if Value then
            local ok, err = pcall(function()
                if not isfolder(folder) then
                    makefolder(folder)
                end

                local content = string.format([[
local allowed = {
    [73956553001240] = true,
    [134314141048307] = true,
    [102580589030177] = true,
}
if allowed[game.PlaceId] then
    loadstring(game:HttpGet("%smain.lua"))()
end
]], repo)

                writefile(fileName, content)
            end)

            if ok then
                Library:Notify("Auto Execute enabled for supported games. Will auto-run on every rejoin/server switch.", 6)
            else
                Library:Notify("Auto Execute failed: executor may not support writefile/makefolder.", 5)
            end
        else
            pcall(function()
                if isfile(fileName) then
                    delfile(fileName)
                end
            end)
            Library:Notify("Auto Execute disabled.", 5)
        end
    end
})

-- AUTO HIDE UI
UtilitiesBox:AddToggle("AutoHideUI", {
    Text = "Auto Hide UI (Idle)",
    Default = false,
    Callback = function(Value)
        _G.AutoHideUI = Value
    end
})

UtilitiesBox:AddSlider("AutoHideDelay", {
    Text = "Auto Hide Delay",
    Default = 5,
    Min = 2,
    Max = 30,
    Rounding = 0,
    Suffix = " sec",
    Callback = function(Value)
        _G.AutoHideDelay = Value
    end
})

-- HIDE NOTIFICATIONS
UtilitiesBox:AddToggle("HideNotifications", {
    Text = "Hide Notifications",
    Default = false,
    Callback = function(Value)
        _G.HideNotifications = Value
    end
})

_G.AutoHideDelay = 5
_G.LastInputTime = tick()
_G.UICurrentlyHidden = false

UserInputService.InputBegan:Connect(function()
    _G.LastInputTime = tick()
end)
UserInputService.InputChanged:Connect(function()
    _G.LastInputTime = tick()
end)

task.spawn(function()
    while true do
        task.wait(0.5)
        if _G.AutoHideUI then
            local idleTime = tick() - _G.LastInputTime
            if idleTime >= _G.AutoHideDelay and not _G.UICurrentlyHidden then
                _G.UICurrentlyHidden = true
                local ok, err = pcall(function()
                    Window:Toggle()
                end)
                if not ok then
                    warn("Toggle failed: " .. tostring(err))
                end
            elseif idleTime < _G.AutoHideDelay and _G.UICurrentlyHidden then
                _G.UICurrentlyHidden = false
                local ok, err = pcall(function()
                    Window:Toggle()
                end)
                if not ok then
                    warn("Toggle failed: " .. tostring(err))
                end
            end
        end
    end
end)

-- UI SETTINGS TAB (theme + config saving)
ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind", "ConfigName", "ConfigList", "ThemeList" })

ThemeManager:SetFolder("VBLegendsHub")
SaveManager:SetFolder("VBLegendsHub/configs")

SaveManager:BuildConfigSection(Tabs.UISettings)
ThemeManager:ApplyToTab(Tabs.UISettings)

SaveManager:LoadAutoloadConfig()

Library:Notify("VB Legends Hub Loaded! Config auto-saved and restored.", 5)
