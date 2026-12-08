



-- in beta expect bugs and it isnt even released some nigga just forcing me to upload this shit bro 




-- ============================================================
-- Admin Panel - Merged Build v9
-- Changes from v8:
--   - Fling fixed: vertex fling now applies continuous angular
--     velocity on target root + local unanchored parts, uses
--     BodyAngularVelocity with huge torque, and re-applies every
--     heartbeat for the full duration. Does not touch local anims.
--   - Animations preserved: fling no longer modifies local humanoid
--     state, no HipHeight / AutoRotate / CFrame writes on local char.
--   - No FOV Limit: FOV circle now hidden entirely when NoFovLimit on.
--   - Removed Tool Unstick toggle + logic.
--   - Rage Bot: removed Fire Rate slider; hardcoded 2.5s interval.
--   - Auto Grab Gun: now brings the GunDrop part (the exact part
--     Gun Drop ESP highlights) to the local root, via CFrame/PivotTo,
--     retried every 0.1s while enabled.
--   - CFrame Speed: keybind default "C", keybind is toggleable via
--     new "Use Keybind" toggle; if off, keybind ignored.
--   - Rage Bot enable now forces CFrame Desync to "Safe Mode" settings
--     and turns it ON; disabling Rage Bot turns CFrame Desync OFF.
--   - CFrame Desync modes reduced to: "Underground" and "Custom".
--     Underground mode desyncs 40 studs under.
--   - Auto Farm: new "Safe Mode" toggle. When on, character is
--     desynced 12 studs under, and coin TouchInterest is fired
--     after character is under the coin.
-- ============================================================

local repo = "https://raw.githubusercontent.com/cloudsense-pub/UELinoriaLib/main/"
local Library = loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local Options = getgenv().Options
local Toggles = getgenv().Toggles

Library.ShowToggleFrameInKeybinds = true
Library.ShowCustomCursor = true
Library.NotifySide = "Left"

local Window = Library:CreateWindow({
    Title = "Admin Panel",
    Center = true,
    AutoShow = true,
    Resizable = true,
    ShowCustomCursor = true,
    UnlockMouseWhileOpen = true,
    NotifySide = "Left",
    TabPadding = 8,
    MenuFadeTime = 0.2
})

local Tabs = {
    Main = Window:AddTab("Main"),
    ["Rage Bot"] = Window:AddTab("Rage Bot"),
    ESP = Window:AddTab("ESP"),
    Misc = Window:AddTab("Misc"),
    ["Auto Farm"] = Window:AddTab("Auto Farm"),
    ["UI Settings"] = Window:AddTab("UI Settings"),
}

if not game:IsLoaded() then game.Loaded:Wait() end
task.wait(1)

-- ====================== VERTEX FLING (FIXED) ======================
-- Applies continuous angular velocity to target root and all its
-- unanchored parts for the full duration. Never touches local
-- character animations.
local function vertexFling(targetPlayer, duration)
    if not targetPlayer or targetPlayer == game.Players.LocalPlayer then return end
    duration = duration or 5
    local endTime = tick() + duration
    task.spawn(function()
        while tick() < endTime do
            local char = targetPlayer.Character
            if char then
                local root = char:FindFirstChild("HumanoidRootPart")
                if root then
                    -- Create/reuse BodyAngularVelocity on root
                    local bav = root:FindFirstChild("VertexFlingBAV")
                    if not bav then
                        bav = Instance.new("BodyAngularVelocity")
                        bav.Name = "VertexFlingBAV"
                        bav.AngularVelocity = Vector3.new(50000, 50000, 50000)
                        bav.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
                        bav.P = 100000
                        bav.Parent = root
                    else
                        bav.AngularVelocity = Vector3.new(50000, 50000, 50000)
                    end
                    -- Also apply velocity to every unanchored part in char
                    for _, part in ipairs(char:GetDescendants()) do
                        if part:IsA("BasePart") and not part.Anchored then
                            local bv = part:FindFirstChild("VertexFlingBV")
                            if not bv then
                                bv = Instance.new("BodyAngularVelocity")
                                bv.Name = "VertexFlingBV"
                                bv.AngularVelocity = Vector3.new(100000, 100000, 100000)
                                bv.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
                                bv.P = 100000
                                bv.Parent = part
                            end
                            part.AssemblyAngularVelocity = Vector3.new(100000, 100000, 100000)
                        end
                    end
                    root.AssemblyAngularVelocity = Vector3.new(100000, 100000, 100000)
                end
            end
            task.wait(0.03)
        end
        -- Cleanup
        local char = targetPlayer.Character
        if char then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") then
                    local bav = part:FindFirstChild("VertexFlingBAV")
                    if bav then bav:Destroy() end
                    local bv = part:FindFirstChild("VertexFlingBV")
                    if bv then bv:Destroy() end
                end
            end
        end
    end)
end

-- ====================== SERVICES ======================
local PlayersService = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = PlayersService.LocalPlayer
local Camera = Workspace.CurrentCamera
local Mouse = LocalPlayer:GetMouse()

local GetPlayerData = ReplicatedStorage.Remotes.Extras:WaitForChild("GetPlayerData")
local RoleData, DeadData = {}, {}

local RoleColors = {
    ["Murderer"] = Color3.fromRGB(255, 55, 55),
    ["Murder"]   = Color3.fromRGB(255, 55, 55),
    ["Innocent"] = Color3.fromRGB(70, 255, 110),
    ["Hero"]     = Color3.fromRGB(255, 220, 50),
    ["Sheriff"]  = Color3.fromRGB(60, 150, 255),
}
local DefaultColor = Color3.fromRGB(180, 180, 180)

local function getRoleColor(userId)
    if DeadData[userId] then return DefaultColor end
    return RoleColors[RoleData[userId]] or DefaultColor
end

local function isMurderer(userId)
    local role = RoleData[userId]
    return role == "Murderer" or role == "Murder"
end

local function isSheriff(userId)
    return RoleData[userId] == "Sheriff"
end

local function getLocalRole()
    return RoleData[LocalPlayer.UserId]
end

-- ====================== CONFIG ======================
local CombatConfig = {
    WallBang = false,
    SilentAim = false,
    SilentAimTargetPart = "HumanoidRootPart",
    FaceTarget = false,
    NoFovLimit = false,
}

local ESPConfig = {
    Enabled = false, ShowBox = false, ShowFill = true, ShowName = true,
    ShowDistance = true, ShowSkeleton = true, BoxThickness = 1,
    SkeletonThickness = 1, TextSize = 9, MaxDistance = math.huge,
    FillTransparency = 0.65, GunDropESP = false,
}

local FovConfig = {
    on = false, size = 220,
    r = 120, g = 220, b = 255,
    lr = 255, lg = 255, lb = 255,
    style = "Dashed", tr = 5, fa = 15,
    fill = true, anim = true,
}

local AutoFarmConfig = { enabled = false, mode = "Nearest", currentTween = nil, lastCoin = nil, SafeMode = false }
local AutoGrabConfig = { enabled = false, grabSafeRadius = 10, lastCheck = 0 }
local AntiFlingConfig = { enabled = false }
local KillAllConfig = { enabled = false }

local RageBotConfig = {
    enabled = false,
    lastFire = 0,
    spectate = false,
}

local MiscConfig = {
    CFrameSpeed = {
        Enabled = false,
        Amount = 16,
        UseKeybind = true,
    },
    CFrameDesync = {
        Enabled = false,
        Mode = "Custom", -- "Underground" | "Custom"
        Spam = false,
        InVoid = 0.4,
        OnGround = 0.133,
        MinX = 10, MaxX = 10,
        MinY = 10, MaxY = 10,
        MinZ = 10, MaxZ = 10,
        MinPitch = 0, MaxPitch = 360,
        MinYaw = 0, MaxYaw = 360,
        Visualize = false,
        Transparency = 0.4,
        Color = Color3.fromRGB(80, 120, 200),
        SpoofVelocity = true,
        SpoofVelocityValue = 0.1,
        UndergroundDepth = 40,
    },
}

local DesyncState = { HSInVoid = false, SafeModeActive = false }

local function fovColor() return Color3.fromRGB(FovConfig.r, FovConfig.g, FovConfig.b) end
local function fovLockColor() return Color3.fromRGB(FovConfig.lr, FovConfig.lg, FovConfig.lb) end
local function fovTransparency() return 1 - FovConfig.tr / 100 end

-- ====================== GUI PARENT ======================
local function getGuiParent()
    if gethui then local ok, hui = pcall(gethui); if ok and hui then return hui end end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local overlay = Instance.new("ScreenGui")
overlay.Name = HttpService:GenerateGUID(false):gsub("-", "")
overlay.ResetOnSpawn = false
overlay.IgnoreGuiInset = true
overlay.DisplayOrder = 1000
overlay.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
overlay.Parent = getGuiParent()

local connections = {}
local function connect(sig, fn)
    local c = sig:Connect(fn)
    table.insert(connections, c)
    return c
end
local function make(class, props, parent)
    local inst = Instance.new(class)
    for k, v in pairs(props) do inst[k] = v end
    inst.Parent = parent
    return inst
end

-- ====================== DESYNC CLONE ======================
local function CreatePart(name, size, parent)
    local part = Instance.new("Part")
    part.CanCollide = false
    part.Anchored = true
    part.Name, part.Size, part.Parent = name, size, parent
    return part
end

local function CreateWeld(p0, p1, c0)
    local weld = Instance.new("Weld")
    weld.Part0, weld.Part1, weld.C0, weld.Parent = p0, p1, c0, p0
end

local function SetRigCollisionFalse(rig)
    for _, part in ipairs(rig:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide = false
            part.Anchored = true
        end
    end
end

local function SetRigTransparency(rig, transparency)
    for _, part in ipairs(rig:GetDescendants()) do
        if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
            part.Transparency = transparency
        end
    end
end

local function SetRigColor(rig, color)
    for _, part in ipairs(rig:GetDescendants()) do
        if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
            part.Color = color
            part.Material = Enum.Material.Neon
        end
    end
end

local function CreateR6Rig()
    local model = Instance.new("Model")
    model.Name = "DesyncVisualizer"
    local root = CreatePart("HumanoidRootPart", Vector3.new(2, 2, 1), model)
    root.Transparency = 1
    local humanoid = Instance.new("Humanoid")
    humanoid.RigType = Enum.HumanoidRigType.R6
    humanoid.Parent = model
    local parts = {
        Head = {2, 1, 1, 0, 1.5, 0},
        Torso = {2, 2, 1, 0, 0, 0},
        ["Left Arm"] = {1, 2, 1, -1.5, 0, 0},
        ["Right Arm"] = {1, 2, 1, 1.5, 0, 0},
        ["Left Leg"] = {1, 2, 1, -0.5, -2, 0},
        ["Right Leg"] = {1, 2, 1, 0.5, -2, 0},
    }
    local torso = CreatePart("Torso", Vector3.new(2, 2, 1), model)
    for name, data in pairs(parts) do
        if name ~= "Torso" then
            local part = CreatePart(name, Vector3.new(data[1], data[2], data[3]), model)
            CreateWeld(torso, part, CFrame.new(data[4], data[5], data[6]))
        end
    end
    CreateWeld(root, torso, CFrame.new())
    model.PrimaryPart = root
    model.Parent = workspace
    SetRigCollisionFalse(model)
    SetRigTransparency(model, 1)
    return model
end

local DesyncClone = CreateR6Rig()
SetRigColor(DesyncClone, MiscConfig.CFrameDesync.Color)

local function HideClone()
    SetRigTransparency(DesyncClone, 1)
end

local function getHSSpoofed(hrp)
    local cfg = MiscConfig.CFrameDesync
    local mode = cfg.Mode
    if mode == "Underground" then
        return hrp.CFrame + Vector3.new(0, -cfg.UndergroundDepth, 0)
    elseif mode == "Custom" then
        local pitch = math.rad(math.random(cfg.MinPitch, cfg.MaxPitch) - 180)
        local yaw = math.rad(math.random(cfg.MinYaw, cfg.MaxYaw) - 180)
        local rot = CFrame.Angles(pitch, yaw, 0)
        return (hrp.CFrame + Vector3.new(
            math.random(-cfg.MinX, cfg.MaxX),
            math.random(-cfg.MinY, cfg.MaxY),
            math.random(-cfg.MinZ, cfg.MaxZ)
        )) * rot
    end
    return hrp.CFrame
end

task.spawn(function()
    while true do
        if MiscConfig.CFrameDesync.Enabled and MiscConfig.CFrameDesync.Spam then
            DesyncState.HSInVoid = true
            task.wait(MiscConfig.CFrameDesync.InVoid)
            DesyncState.HSInVoid = false
            task.wait(MiscConfig.CFrameDesync.OnGround)
        else
            task.wait(0.1)
        end
    end
end)

-- ====================== FOV ======================
local FovRenderer = {}
local function create(class, props, parent)
    local inst = Instance.new(class)
    for k, v in pairs(props) do inst[k] = v end
    inst.Parent = parent
    return inst
end

function FovRenderer._circle(environment, createFn, parent, zIndex)
    local frame = createFn("Frame", {
        AnchorPoint = environment.Vector2.new(0.5, 0.5), Position = environment.UDim2.fromScale(0.5, 0.5),
        BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = zIndex,
    }, parent)
    createFn("UICorner", {CornerRadius = environment.UDim.new(1, 0)}, frame)
    local stroke = createFn("UIStroke", {
        ApplyStrokeMode = environment.Enum.ApplyStrokeMode.Border, LineJoinMode = environment.Enum.LineJoinMode.Round,
    }, frame)
    return frame, stroke
end

function FovRenderer.make(environment, createFn, parent)
    local center = environment.Vector2.new(0.5, 0.5)
    local position = environment.UDim2.fromScale(0.5, 0.5)
    local holder = createFn("Frame", {
        AnchorPoint = center, Position = position, Size = environment.UDim2.fromOffset(0, 0),
        BackgroundTransparency = 1, BorderSizePixel = 0,
    }, parent)
    local fill = createFn("Frame", {AnchorPoint = center, Position = position, BorderSizePixel = 0, ZIndex = 1}, holder)
    createFn("UICorner", {CornerRadius = environment.UDim.new(1, 0)}, fill)
    local fillGradient = createFn("UIGradient", {}, fill)
    local glow = {}
    for _, settings in ipairs({{3, 0.72, 0}, {7, 0.87, 0}, {13, 0.945, 0}, {3, 0.8, -3}, {8, 0.925, -8}}) do
        local frame, stroke = FovRenderer._circle(environment, createFn, holder, 2)
        table.insert(glow, {frame = frame, stroke = stroke, thickness = settings[1], alpha = settings[2], inset = settings[3]})
    end
    local shade, shadeStroke = FovRenderer._circle(environment, createFn, holder, 3)
    local base, baseStroke = FovRenderer._circle(environment, createFn, holder, 3)
    local core, coreStroke = FovRenderer._circle(environment, createFn, holder, 4)
    local coreGradient = createFn("UIGradient", {}, coreStroke)
    return {holder = holder, fill = fill, fillGradient = fillGradient, glow = glow,
        base = base, baseStroke = baseStroke, shade = shade, shadeStroke = shadeStroke,
        core = core, coreStroke = coreStroke, coreGradient = coreGradient, dashes = {}, spin = 0, lock = 0}
end

function FovRenderer._renderGlow(context, item, diameter, color, opacity, visible, gradient)
    local environment = context.environment
    local intensity = opacity * (gradient and 0.55 or 1) * (1 + item.lock * 0.63)
    for _, layer in ipairs(item.glow) do
        layer.frame.Visible = visible
        if not visible then continue end
        local size = environment.math.max(2, diameter + layer.inset * 2)
        layer.frame.Size = environment.UDim2.fromOffset(size, size)
        layer.stroke.Color = color
        layer.stroke.Thickness = layer.thickness * (1 + item.lock * 0.42)
        layer.stroke.Transparency = environment.math.clamp(1 - (1 - layer.alpha) * intensity, 0, 1)
    end
end

function FovRenderer._renderDashes(context, item, radius, color, opacity, visible)
    local environment = context.environment
    local math = environment.math
    local count = visible and math.clamp(math.floor(2 * math.pi * radius / 16), 12, 72) or 0
    while #item.dashes < count do
        local dash = context.create("Frame", {AnchorPoint = environment.Vector2.new(0.5, 0.5), BorderSizePixel = 0, ZIndex = 4}, item.holder)
        context.create("UICorner", {CornerRadius = environment.UDim.new(1, 0)}, dash)
        table.insert(item.dashes, dash)
    end
    for index, dash in ipairs(item.dashes) do
        dash.Visible = index <= count
        if index > count then continue end
        local angle = (index - 1) * math.pi * 2 / count + math.rad(item.spin * 0.35)
        dash.Size = environment.UDim2.fromOffset(math.max(3, math.pi * radius / count), 2 + item.lock * 0.77)
        dash.Position = environment.UDim2.fromOffset(math.cos(angle) * radius, math.sin(angle) * radius)
        dash.Rotation = math.deg(angle) + 90
        dash.BackgroundColor3 = color
        dash.BackgroundTransparency = 1 - opacity * 0.96
    end
end

function FovRenderer.render(context, item, radius, color, lockColor, locked, filled, fillStrength, style, animated, delta, opacity)
    local environment = context.environment
    local math = environment.math
    radius = math.max(2, radius)
    local smoothing = 1 - math.exp(-delta * 16)
    item.radius = item.radius or radius
    item.radius += (radius - item.radius) * smoothing
    radius = item.radius
    local target = locked and 1 or 0
    item.lock += (target - item.lock) * smoothing
    if animated then item.spin = (item.spin + delta * 75) % 360 end
    local currentColor = color:Lerp(lockColor, item.lock * 0.42)
    local diameter = radius * 2
    local coreThickness = 1.6 + item.lock * 0.77
    local gradient = style == "Gradient"
    local glow = style == "Glow" or gradient
    local dashed = style == "Dashed"
    local classic = style == "Classic"
    local white = environment.Color3.new(1, 1, 1)
    local black = environment.Color3.new(0, 0, 0)
    item.fill.Visible = filled and true or false
    if filled then
        local strength = math.clamp((environment.tonumber(fillStrength) or 10) / 100 * (1 + item.lock * 0.35), 0, 0.9)
        local keypoint = environment.NumberSequenceKeypoint.new
        item.fill.Size = environment.UDim2.fromOffset(diameter, diameter)
        item.fill.BackgroundColor3 = currentColor
        item.fill.BackgroundTransparency = 0
        item.fillGradient.Rotation = 90
        item.fillGradient.Transparency = environment.NumberSequence.new({keypoint(0, 1 - strength * 0.55), keypoint(0.5, 1 - strength), keypoint(1, 1 - strength * 0.55)})
    end
    item.base.Visible = style ~= "Glow"
    item.base.Size = environment.UDim2.fromOffset(diameter, diameter)
    item.baseStroke.Color = currentColor
    item.baseStroke.Thickness = classic and 1.5 or 1
    item.baseStroke.Transparency = 1 - opacity * (classic and 1 or (dashed and 0.18 or 0.3))
    item.shade.Visible = not (classic or dashed)
    item.shade.Size = environment.UDim2.fromOffset(math.max(2, diameter - coreThickness - 2), math.max(2, diameter - coreThickness - 2))
    item.shadeStroke.Color = black
    item.shadeStroke.Thickness = coreThickness + 2
    item.shadeStroke.Transparency = 1 - opacity * (gradient and 0.14 or 0.26)
    item.core.Visible = not (classic or dashed)
    item.core.Size = environment.UDim2.fromOffset(math.max(2, diameter - coreThickness), math.max(2, diameter - coreThickness))
    item.coreStroke.Color = white
    item.coreStroke.Thickness = coreThickness
    item.coreStroke.Transparency = 1 - opacity
    local colorPoint = environment.ColorSequenceKeypoint.new
    local middleColor = gradient and environment.Color3.new(0.12, 0.55, 1) or currentColor:Lerp(white, 0.55)
    item.coreGradient.Color = environment.ColorSequence.new({colorPoint(0, currentColor), colorPoint(0.5, middleColor), colorPoint(1, currentColor)})
    item.coreGradient.Rotation = item.spin
    if gradient then
        local numberPoint = environment.NumberSequenceKeypoint.new
        item.coreGradient.Transparency = environment.NumberSequence.new({numberPoint(0, 0), numberPoint(0.5, 0.92), numberPoint(1, 0)})
    else
        item.coreGradient.Transparency = environment.NumberSequence.new(0)
    end
    FovRenderer._renderGlow(context, item, diameter, currentColor, opacity, glow, gradient)
    FovRenderer._renderDashes(context, item, radius, currentColor, opacity, dashed)
end

local FovEnvironment = {
    Vector2 = Vector2, UDim2 = UDim2, UDim = UDim, Color3 = Color3,
    NumberSequence = NumberSequence, NumberSequenceKeypoint = NumberSequenceKeypoint,
    ColorSequence = ColorSequence, ColorSequenceKeypoint = ColorSequenceKeypoint,
    Enum = Enum, math = math, tonumber = tonumber,
}
local FovContext = { environment = FovEnvironment, create = create }
local fovItem = FovRenderer.make(FovEnvironment, create, overlay)
local fovLastTime = tick()

local function findMurdererChar()
    for _, plr in ipairs(PlayersService:GetPlayers()) do
        if plr ~= LocalPlayer then
            local uid = plr.UserId
            if isMurderer(uid) then
                local char = plr.Character
                if char then
                    local hum = char:FindFirstChildOfClass("Humanoid")
                    local root = char:FindFirstChild("HumanoidRootPart")
                    if hum and root and hum.Health > 0 and not DeadData[uid] then
                        return char, plr
                    end
                end
            end
        end
    end
    return nil, nil
end

local function findMurdererPlayer()
    local _, plr = findMurdererChar()
    return plr
end

local function updateFOVCircle()
    local now = tick()
    local delta = now - fovLastTime
    fovLastTime = now
    -- No FOV Limit hides the circle entirely
    if not FovConfig.on or FovConfig.size <= 0 or CombatConfig.NoFovLimit then
        fovItem.holder.Visible = false
        return
    end
    fovItem.holder.Visible = true
    local mousePos = UserInputService:GetMouseLocation()
    fovItem.holder.Position = UDim2.fromOffset(mousePos.X, mousePos.Y)
    local radius = FovConfig.size >= 1500 and 2000 or FovConfig.size
    local opacity = fovTransparency()
    local locked = findMurdererChar() ~= nil
    FovRenderer.render(FovContext, fovItem, radius, fovColor(), fovLockColor(),
        locked, FovConfig.fill, FovConfig.fa, FovConfig.style, FovConfig.anim, delta, opacity)
end

-- ====================== COMBAT ======================
local CombatHook = {
    wallBang = false, silentAim = false, silentTargetPart = "HumanoidRootPart",
    gunConnection = nil, currentGun = nil, fovRadius = 220, useFov = true,
}

local function findShootTool()
    local char = LocalPlayer.Character
    if char then
        for _, tool in ipairs(char:GetChildren()) do
            if tool:IsA("Tool") and tool:FindFirstChild("Shoot") then return tool end
        end
    end
    return nil
end

local function findAnyGunTool()
    local char = LocalPlayer.Character
    local bp = LocalPlayer:FindFirstChild("Backpack")
    if char then
        for _, tool in ipairs(char:GetChildren()) do
            if tool:IsA("Tool") and tool:FindFirstChild("Shoot") then return tool end
        end
    end
    if bp then
        for _, tool in ipairs(bp:GetChildren()) do
            if tool:IsA("Tool") and tool:FindFirstChild("Shoot") then return tool end
        end
    end
    return nil
end

local function isMurdererInFOV(murdererPart)
    if CombatConfig.NoFovLimit or not CombatHook.useFov then return true end
    if not murdererPart then return false end
    local screenPos, onScreen = Camera:WorldToViewportPoint(murdererPart.Position)
    if not onScreen then return false end
    local mousePos = UserInputService:GetMouseLocation()
    return (Vector2.new(screenPos.X, screenPos.Y) - mousePos).Magnitude <= CombatHook.fovRadius
end

local function getMurdererAimPart(murdererChar)
    if not murdererChar then return nil end
    local targetPartName = CombatHook.silentTargetPart or "HumanoidRootPart"
    return murdererChar:FindFirstChild(targetPartName)
        or murdererChar:FindFirstChild("UpperTorso")
        or murdererChar:FindFirstChild("Torso")
        or murdererChar:FindFirstChild("HumanoidRootPart")
end

local function shootWithAim(gun, forceWallBang)
    if not gun then return end
    local shoot = gun:FindFirstChild("Shoot")
    if not shoot or not shoot:IsA("RemoteEvent") then return end
    local myChar = LocalPlayer.Character
    if not myChar then return end
    local myRoot = myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then return end

    local gunShoulder = myRoot:FindFirstChild("GunShoulderAttachment") or myRoot:FindFirstChild("RootAttachment")
    local originCF = gunShoulder and gunShoulder.WorldCFrame or myRoot.CFrame
    local targetCF

    local murdererChar = findMurdererChar()
    local murdererRoot = murdererChar and murdererChar:FindFirstChild("HumanoidRootPart")
    local murdererPart = getMurdererAimPart(murdererChar)

    local wantAim = CombatHook.silentAim or RageBotConfig.enabled
    local wantWall = CombatHook.wallBang or forceWallBang

    if wantAim and murdererPart then
        local inFov = CombatConfig.NoFovLimit or not CombatHook.useFov or isMurdererInFOV(murdererPart)
        if inFov then
            targetCF = CFrame.new(murdererPart.Position)
            if wantWall and murdererRoot then
                local rootAtt = murdererRoot:FindFirstChild("RootAttachment")
                originCF = rootAtt and rootAtt.WorldCFrame * CFrame.new(0, 2, 0) or murdererRoot.CFrame * CFrame.new(0, 2, 0)
            end
        else
            if not RageBotConfig.enabled then
                targetCF = CFrame.new(myRoot.CFrame.Position + myRoot.CFrame.LookVector * 100)
            else
                return
            end
        end
    else
        targetCF = CFrame.new(myRoot.CFrame.Position + myRoot.CFrame.LookVector * 100)
    end

    pcall(function() shoot:FireServer(originCF, targetCF) end)
end

local function installCombatHook()
    if CombatHook.gunConnection then CombatHook.gunConnection:Disconnect(); CombatHook.gunConnection = nil end
    local gun = findShootTool()
    if not gun then return end
    CombatHook.currentGun = gun
    CombatHook.gunConnection = gun.Activated:Connect(function()
        if CombatHook.silentAim or CombatHook.wallBang or RageBotConfig.enabled then
            shootWithAim(gun)
        end
    end)
end

if LocalPlayer.Character then
    LocalPlayer.Character.ChildAdded:Connect(function(child)
        if child:IsA("Tool") and child:FindFirstChild("Shoot") then
            task.wait(0.1)
            if CombatHook.silentAim or CombatHook.wallBang or RageBotConfig.enabled then installCombatHook() end
        end
    end)
end

connect(LocalPlayer.CharacterAdded, function(char)
    task.wait(1)
    char.ChildAdded:Connect(function(child)
        if child:IsA("Tool") and child:FindFirstChild("Shoot") then
            task.wait(0.1)
            if CombatHook.silentAim or CombatHook.wallBang or RageBotConfig.enabled then installCombatHook() end
        end
    end)
    if CombatHook.silentAim or CombatHook.wallBang or RageBotConfig.enabled then installCombatHook() end
end)

local function watchBackpack(bp)
    bp.ChildRemoved:Connect(function(child)
        if child:IsA("Tool") and child:FindFirstChild("Shoot") and (CombatHook.silentAim or CombatHook.wallBang or RageBotConfig.enabled) then
            task.wait(0.2); installCombatHook()
        end
    end)
end
local initialBackpack = LocalPlayer:FindFirstChild("Backpack")
if initialBackpack then watchBackpack(initialBackpack) end
connect(LocalPlayer.ChildAdded, function(child) if child:IsA("Backpack") then watchBackpack(child) end end)

local function setSilentAim(enabled)
    CombatHook.silentAim = enabled
    if enabled then installCombatHook() end
end
local function setWallBang(enabled)
    CombatHook.wallBang = enabled
    if enabled then installCombatHook() end
end

connect(RunService.RenderStepped, function()
    if not CombatConfig.FaceTarget then return end
    if not findShootTool() then return end

    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then return end

    local murdererChar = findMurdererChar()
    local murdererRoot = murdererChar and murdererChar:FindFirstChild("HumanoidRootPart")
    if murdererRoot then
        local look = CFrame.lookAt(myRoot.Position, Vector3.new(murdererRoot.Position.X, myRoot.Position.Y, murdererRoot.Position.Z))
        myRoot.CFrame = CFrame.new(myRoot.Position) * (look - look.Position)
    end
end)

-- ====================== KILL ALL / RAGE ======================
local function equipTool(toolName)
    local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    local tool = LocalPlayer.Backpack and LocalPlayer.Backpack:FindFirstChild(toolName)
    if humanoid and tool then humanoid:EquipTool(tool) end
end

local function killAll()
    local knife = LocalPlayer.Backpack and LocalPlayer.Backpack:FindFirstChild("Knife")
    if not knife then knife = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Knife") end
    if not knife then return end
    equipTool("Knife")
    local char = LocalPlayer.Character
    local knifeObj = char and char:FindFirstChild("Knife")
    local events = knifeObj and knifeObj:FindFirstChild("Events")
    local handleTouched = events and events:FindFirstChild("HandleTouched")
    if not handleTouched then return end
    for _, player in ipairs(PlayersService:GetPlayers()) do
        if player ~= LocalPlayer and player.Character then
            local root = player.Character:FindFirstChild("HumanoidRootPart")
            local hum = player.Character:FindFirstChildOfClass("Humanoid")
            if root and hum and hum.Health > 0 then
                pcall(function() handleTouched:FireServer(root) end)
            end
        end
    end
end

local function setRageSafeMode(on)
    DesyncState.SafeModeActive = on
    if on then
        MiscConfig.CFrameDesync.Mode = "Custom"
        MiscConfig.CFrameDesync.MinX = 10; MiscConfig.CFrameDesync.MaxX = 10
        MiscConfig.CFrameDesync.MinY = 10; MiscConfig.CFrameDesync.MaxY = 10
        MiscConfig.CFrameDesync.MinZ = 10; MiscConfig.CFrameDesync.MaxZ = 10
        MiscConfig.CFrameDesync.MinPitch = 0; MiscConfig.CFrameDesync.MaxPitch = 360
        MiscConfig.CFrameDesync.MinYaw = 0; MiscConfig.CFrameDesync.MaxYaw = 360
        MiscConfig.CFrameDesync.SpoofVelocity = true
        MiscConfig.CFrameDesync.SpoofVelocityValue = 0.1
        MiscConfig.CFrameDesync.Enabled = true
        if Options.MiscDesync_On then pcall(function() Options.MiscDesync_On:SetValue(true) end) end
    else
        MiscConfig.CFrameDesync.Enabled = false
        if Options.MiscDesync_On then pcall(function() Options.MiscDesync_On:SetValue(false) end) end
        HideClone()
    end
end

local function rageBotStep()
    if not RageBotConfig.enabled then return end
    local role = getLocalRole()
    local now = tick()
    if now - RageBotConfig.lastFire < 2.5 then return end

    if role == "Sheriff" or role == "Hero" then
        local gun = findAnyGunTool()
        if not gun then return end
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum and gun.Parent == LocalPlayer.Backpack then
            hum:EquipTool(gun)
            task.wait(0.05)
            gun = findShootTool()
        end
        if gun and findMurdererChar() then
            RageBotConfig.lastFire = now
            shootWithAim(gun, true)
        end
    elseif role == "Murderer" or role == "Murder" then
        RageBotConfig.lastFire = now
        pcall(killAll)
    end
end

local function updateRageSpectate()
    local cam = Workspace.CurrentCamera
    if not cam then return end
    if not RageBotConfig.spectate or not RageBotConfig.enabled then
        local myHum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if myHum and cam.CameraSubject ~= myHum then
            cam.CameraSubject = myHum
        end
        return
    end
    local role = getLocalRole()
    if role == "Sheriff" or role == "Hero" then
        local murdererChar = findMurdererChar()
        local mHum = murdererChar and murdererChar:FindFirstChildOfClass("Humanoid")
        if mHum then
            cam.CameraSubject = mHum
            return
        end
    end
    local myHum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if myHum then cam.CameraSubject = myHum end
end

connect(RunService.Heartbeat, function()
    if KillAllConfig.enabled then
        local role = getLocalRole()
        if role == "Murderer" or role == "Murder" then
            pcall(killAll)
        end
    end
    pcall(rageBotStep)
    pcall(updateRageSpectate)
end)

-- ====================== MISC: CFrame Speed + Desync ======================
connect(RunService.Heartbeat, function(dt)
    -- CFrame Speed
    if MiscConfig.CFrameSpeed.Enabled then
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hum and hrp and hum.MoveDirection.Magnitude > 0 then
            local speed = math.clamp(MiscConfig.CFrameSpeed.Amount, 0, 22)
            hrp.CFrame = hrp.CFrame + hum.MoveDirection * speed * dt
        end
    end

    -- CFrame Desync
    if MiscConfig.CFrameDesync.Enabled then
        local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not hrp then return end
        local doSpoof = true
        if MiscConfig.CFrameDesync.Spam and not DesyncState.HSInVoid then
            doSpoof = false
        end
        if doSpoof then
            local saved = hrp.CFrame
            local spoofed = getHSSpoofed(hrp)
            hrp.CFrame = spoofed

            if MiscConfig.CFrameDesync.SpoofVelocity then
                local v = MiscConfig.CFrameDesync.SpoofVelocityValue or 1
                hrp.AssemblyLinearVelocity = Vector3.new(v, v, v)
            end

            if MiscConfig.CFrameDesync.Visualize then
                SetRigCollisionFalse(DesyncClone)
                SetRigColor(DesyncClone, MiscConfig.CFrameDesync.Color)
                SetRigTransparency(DesyncClone, MiscConfig.CFrameDesync.Transparency)
                if DesyncClone.PrimaryPart then
                    DesyncClone:PivotTo(spoofed)
                end
            else
                HideClone()
            end
            RunService:BindToRenderStep("AdminPanelRestoreCFrame", 199, function()
                if hrp and hrp.Parent then
                    hrp.CFrame = saved
                end
                pcall(function()
                    RunService:UnbindFromRenderStep("AdminPanelRestoreCFrame")
                end)
            end)
        else
            HideClone()
        end
    else
        HideClone()
    end
end)

-- ====================== ESP ======================
local ESPEntries = {}
local R15_PARTS = {"Head","UpperTorso","LowerTorso","LeftUpperArm","LeftLowerArm","LeftHand","RightUpperArm","RightLowerArm","RightHand","LeftUpperLeg","LeftLowerLeg","LeftFoot","RightUpperLeg","RightLowerLeg","RightFoot"}
local R6_PARTS = {"Head","Torso","Left Arm","Right Arm","Left Leg","Right Leg"}
local R15_BONES = {{"Head","UpperTorso"},{"UpperTorso","LowerTorso"},{"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},{"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},{"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},{"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"}}
local R6_BONES = {{"Head","Torso"},{"Torso","Left Arm"},{"Torso","Right Arm"},{"Torso","Left Leg"},{"Torso","Right Leg"}}

local function setLine(frame, a, b, thickness)
    local delta = b - a
    frame.Position = UDim2.fromOffset((a.X + b.X)/2, (a.Y + b.Y)/2)
    frame.Size = UDim2.fromOffset(delta.Magnitude, thickness)
    frame.Rotation = math.deg(math.atan2(delta.Y, delta.X))
end

local function collectParts(character)
    local isR15 = character:FindFirstChild("UpperTorso") ~= nil
    local list, byName = {}, {}
    for _, name in ipairs(isR15 and R15_PARTS or R6_PARTS) do
        local part = character:FindFirstChild(name)
        if part and part:IsA("BasePart") then table.insert(list, part); byName[name] = part end
    end
    return list, byName, isR15
end

local function createESPEntry(player)
    local e = {player = player, hidden = true}
    local c = make("Frame", {Name = player.Name, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1,1), Visible = false}, overlay)
    e.container = c
    e.fill = make("Frame", {BorderSizePixel = 0, BackgroundColor3 = Color3.new(1,1,1), BackgroundTransparency = 0.65, ZIndex = 1}, c)
    e.boxOutline = make("Frame", {BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2}, c)
    e.boxOutlineStroke = make("UIStroke", {Color = Color3.new(0,0,0), Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, e.boxOutline)
    e.box = make("Frame", {BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3}, c)
    e.boxStroke = make("UIStroke", {Color = Color3.new(1,1,1), Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, e.box)
    e.nameLabel = make("TextLabel", {BackgroundTransparency = 1, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.XY, AnchorPoint = Vector2.new(0.5,1), TextSize = 9, Font = Enum.Font.GothamBold, ZIndex = 8, Visible = false}, c)
    make("UIStroke", {Color = Color3.new(0,0,0), Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual}, e.nameLabel)
    e.distanceLabel = make("TextLabel", {BackgroundTransparency = 1, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.XY, AnchorPoint = Vector2.new(0.5,0), TextSize = 9, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(200,200,200), ZIndex = 8, Visible = false}, c)
    make("UIStroke", {Color = Color3.new(0,0,0), Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual}, e.distanceLabel)
    e.bones = {}
    for i = 1, 15 do
        e.bones[i] = make("Frame", {BackgroundColor3 = Color3.new(1,1,1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5,0.5), ZIndex = 5, Visible = false}, c)
    end
    return e
end

local function hideESP(e) if e.hidden then return end; e.hidden = true; e.container.Visible = false end

local function updateESP(e)
    local player = e.player
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not (ESPConfig.Enabled and humanoid and root and humanoid.Health > 0) then return hideESP(e) end
    local studs = (Camera.CFrame.Position - root.Position).Magnitude
    if studs > ESPConfig.MaxDistance then return hideESP(e) end
    local up = Camera.CFrame.UpVector
    local top = Camera:WorldToViewportPoint(root.Position + up * 2.6)
    local bottom = Camera:WorldToViewportPoint(root.Position - up * 3.4)
    if top.Z <= 0 or bottom.Z <= 0 then return hideESP(e) end
    local height = math.max(12, math.floor(math.abs(bottom.Y - top.Y)))
    local width = math.max(10, math.floor(height * 0.55))
    local x1 = math.floor(top.X - width/2)
    local y1 = math.floor(top.Y)
    local x2, y2 = x1 + width, y1 + height
    if e.hidden then e.hidden = false; e.container.Visible = true end
    local color = getRoleColor(player.UserId)
    local centerX = math.floor((x1+x2)/2)
    local role = RoleData[player.UserId]
    local isDead = DeadData[player.UserId]
    e.box.Visible = ESPConfig.ShowBox
    e.boxOutline.Visible = ESPConfig.ShowBox
    if ESPConfig.ShowBox then
        e.box.Position = UDim2.fromOffset(x1,y1); e.box.Size = UDim2.fromOffset(width,height)
        e.boxOutline.Position = e.box.Position; e.boxOutline.Size = e.box.Size
        e.boxStroke.Color = color; e.boxStroke.Thickness = ESPConfig.BoxThickness
        e.boxOutlineStroke.Thickness = ESPConfig.BoxThickness + 1.8
    end
    e.fill.Visible = ESPConfig.ShowFill
    if ESPConfig.ShowFill then
        e.fill.Position = UDim2.fromOffset(x1,y1); e.fill.Size = UDim2.fromOffset(width,height)
        e.fill.BackgroundColor3 = color; e.fill.BackgroundTransparency = ESPConfig.FillTransparency
    end
    e.nameLabel.Visible = ESPConfig.ShowName
    if ESPConfig.ShowName then
        e.nameLabel.Text = player.DisplayName .. " [" .. (isDead and "Dead" or (role or "None")) .. "]"
        e.nameLabel.TextColor3 = color; e.nameLabel.TextSize = ESPConfig.TextSize
        e.nameLabel.Position = UDim2.fromOffset(centerX, y1-2)
    end
    e.distanceLabel.Visible = ESPConfig.ShowDistance
    if ESPConfig.ShowDistance then
        e.distanceLabel.Text = "[" .. math.floor(studs+0.5) .. "]"
        e.distanceLabel.TextSize = ESPConfig.TextSize
        e.distanceLabel.Position = UDim2.fromOffset(centerX, y2+1)
    end
    local parts, byName, isR15 = collectParts(character)
    local bones = isR15 and R15_BONES or R6_BONES
    for i = 1, 15 do
        local main = e.bones[i]
        local pair = bones[i]
        local drawn = false
        if ESPConfig.ShowSkeleton and pair then
            local a, b = byName[pair[1]], byName[pair[2]]
            if a and b then
                local va = Camera:WorldToViewportPoint(a.Position)
                local vb = Camera:WorldToViewportPoint(b.Position)
                if va.Z > 0 and vb.Z > 0 then
                    setLine(main, Vector2.new(va.X,va.Y), Vector2.new(vb.X,vb.Y), ESPConfig.SkeletonThickness)
                    main.BackgroundColor3 = color
                    drawn = true
                end
            end
        end
        main.Visible = drawn
    end
end

local function addESPPlayer(player)
    if player ~= LocalPlayer and not ESPEntries[player] then ESPEntries[player] = createESPEntry(player) end
end
local function removeESPPlayer(player)
    local e = ESPEntries[player]
    if e then e.container:Destroy(); ESPEntries[player] = nil end
    RoleData[player.UserId] = nil; DeadData[player.UserId] = nil
end
connect(PlayersService.PlayerAdded, addESPPlayer)
connect(PlayersService.PlayerRemoving, removeESPPlayer)
for _, p in ipairs(PlayersService:GetPlayers()) do addESPPlayer(p) end

-- ====================== GUN DROP ESP + AUTO GRAB (FIXED) ======================
-- findGunDrop returns the exact part highlighted by Gun Drop ESP.
local gunHighlight = nil
local function findGunDrop()
    for _, model in ipairs(Workspace:GetChildren()) do
        if (model:IsA("Model") or model:IsA("Folder")) and not string.find(string.lower(model.Name), "lobby") then
            local gunDrop = model:FindFirstChild("GunDrop")
            if gunDrop then return gunDrop end
        end
    end
    return nil
end

local function getGunDropPart(gunDrop)
    if not gunDrop then return nil end
    if gunDrop:IsA("BasePart") then return gunDrop end
    if gunDrop.PrimaryPart then return gunDrop.PrimaryPart end
    return gunDrop:FindFirstChildWhichIsA("BasePart", true)
end

local function updateGunDropESP()
    if not ESPConfig.GunDropESP then if gunHighlight then gunHighlight:Destroy(); gunHighlight = nil end return end
    local gunDrop = findGunDrop()
    if gunDrop then
        if not gunHighlight or gunHighlight.Parent ~= gunDrop then
            if gunHighlight then gunHighlight:Destroy() end
            gunHighlight = Instance.new("Highlight")
            gunHighlight.Name = "AdminPanelGunESP"
            gunHighlight.FillTransparency = 0.5
            gunHighlight.FillColor = Color3.fromRGB(128,225,0)
            gunHighlight.OutlineColor = Color3.fromRGB(0,163,0)
            gunHighlight.OutlineTransparency = 0
            gunHighlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            gunHighlight.Parent = gunDrop
        end
    elseif gunHighlight then gunHighlight:Destroy(); gunHighlight = nil end
end

-- FIXED Auto Grab: brings the GunDrop part to local root
local function grabGunVertexStyle()
    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then return end
    local gunDrop = findGunDrop()
    if not gunDrop then return end
    local part = getGunDropPart(gunDrop)
    if not part then return end
    -- Safe radius check vs murderer
    local murdererChar = findMurdererChar()
    local murdererRoot = murdererChar and murdererChar:FindFirstChild("HumanoidRootPart")
    if murdererRoot and (murdererRoot.Position - part.Position).Magnitude < AutoGrabConfig.grabSafeRadius then
        return
    end
    pcall(function()
        if gunDrop:IsA("BasePart") then
            gunDrop.CFrame = myRoot.CFrame
        elseif gunDrop:IsA("Model") then
            gunDrop:PivotTo(myRoot.CFrame)
        else
            part.CFrame = myRoot.CFrame
        end
    end)
end

connect(RunService.Heartbeat, function()
    if not AutoGrabConfig.enabled then return end
    local now = tick()
    if now - AutoGrabConfig.lastCheck < 0.1 then return end
    AutoGrabConfig.lastCheck = now
    pcall(grabGunVertexStyle)
end)

task.spawn(function()
    while true do
        local ok, data = pcall(function() return GetPlayerData:InvokeServer() end)
        if ok and typeof(data) == "table" then
            table.clear(RoleData); table.clear(DeadData)
            for _, info in pairs(data) do
                if typeof(info) == "table" and info.UserId then
                    RoleData[info.UserId] = info.Role
                    DeadData[info.UserId] = info.Dead == true
                end
            end
        end
        task.wait(0.35)
    end
end)

-- ====================== AUTO FARM (SAFE MODE ADDED) ======================
local function getCoinContainer()
    for _, model in ipairs(Workspace:GetChildren()) do
        if model:IsA("Model") and not string.find(string.lower(model.Name), "lobby") then
            local container = model:FindFirstChild("CoinContainer")
            if container then return container end
        end
    end
    return nil
end
local function isCoinAvailable(coin)
    if not coin.Name:find("Coin") then return false end
    if not coin:FindFirstChild("TouchInterest") then return false end
    if coin:GetAttribute("Collected") == true then return false end
    return true
end
local function getCoinPosition(coin)
    if coin:FindFirstChild("CoinVisual") then return coin.CoinVisual.Position end
    return coin.Position
end
local function findBestCoin(myRoot, mode)
    local container = getCoinContainer()
    if not container then return nil end
    local murdererChar = findMurdererChar()
    local murdererRoot = murdererChar and murdererChar:FindFirstChild("HumanoidRootPart")
    local murdererPos = murdererRoot and murdererRoot.Position
    local best, bestDist, valid = nil, math.huge, {}
    for _, coin in ipairs(container:GetChildren()) do
        if isCoinAvailable(coin) then
            local pos = getCoinPosition(coin)
            local dist = (myRoot.Position - pos).Magnitude
            if not (murdererPos and (pos - murdererPos).Magnitude < 25) and dist <= 50 then
                table.insert(valid, coin)
                if dist < bestDist then bestDist = dist; best = coin end
            end
        end
    end
    if mode == "Randomize" then return #valid > 0 and valid[math.random(1,#valid)] or nil end
    return best
end

-- Fire coin TouchInterest directly
local function fireCoinTouch(coin)
    if not coin then return end
    local touch = coin:FindFirstChild("TouchInterest")
    if not touch then return end
    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then return end
    pcall(function()
        local h = touch.Parent
        if h then
            -- Try to fire via humanoid/root as toucher
            if h:IsA("BasePart") then
                firetouchinterest(myRoot, h, 0)
                firetouchinterest(myRoot, h, 1)
            end
        end
    end)
end

-- Safe mode: desync 12 studs under coin then fire touch
local function safeModeFarmCoin(coin, myRoot)
    if not coin or not myRoot then return end
    local coinPos = getCoinPosition(coin)
    local underCF = CFrame.new(coinPos + Vector3.new(0, -12, 0))
    local originalCF = myRoot.CFrame
    -- Desync: write spoofed CFrame, then in RenderStep restore original
    myRoot.CFrame = underCF
    RunService:BindToRenderStep("AutoFarmSafeRestore", 199, function()
        if myRoot and myRoot.Parent then
            myRoot.CFrame = originalCF
        end
        pcall(function()
            RunService:UnbindFromRenderStep("AutoFarmSafeRestore")
        end)
    end)
    -- Fire the TouchInterest of the coin
    fireCoinTouch(coin)
end

local function tweenToCoin(coin, myRoot)
    local targetPos = getCoinPosition(coin)
    local distance = (myRoot.Position - targetPos).Magnitude
    if distance > 200 then myRoot.CFrame = CFrame.new(targetPos + Vector3.new(0,10,0)); task.wait(2) end
    local targetCF = CFrame.new(targetPos + Vector3.new(0,1.5,0))
    if AutoFarmConfig.currentTween then AutoFarmConfig.currentTween:Cancel() end
    myRoot.AssemblyLinearVelocity = Vector3.zero
    myRoot.AssemblyAngularVelocity = Vector3.zero
    local tweenDuration = math.clamp(distance / 21, 0.15, 5)
    local move = TweenService:Create(myRoot, TweenInfo.new(tweenDuration, Enum.EasingStyle.Linear), {CFrame = targetCF})
    AutoFarmConfig.currentTween = move
    move:Play()
    move.Completed:Connect(function() AutoFarmConfig.currentTween = nil end)
end

local function autoFarmStep()
    local myChar = LocalPlayer.Character
    if not myChar then return end
    local myRoot = myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot or AutoFarmConfig.currentTween then return end
    local coin = findBestCoin(myRoot, AutoFarmConfig.mode)
    if not coin or AutoFarmConfig.lastCoin == coin then return end
    AutoFarmConfig.lastCoin = coin

    if AutoFarmConfig.SafeMode then
        -- Move to coin position first, then safe mode desync + fire touch
        local targetPos = getCoinPosition(coin)
        local distance = (myRoot.Position - targetPos).Magnitude
        if distance > 200 then myRoot.CFrame = CFrame.new(targetPos + Vector3.new(0,10,0)); task.wait(2) end
        local targetCF = CFrame.new(targetPos + Vector3.new(0,1.5,0))
        if AutoFarmConfig.currentTween then AutoFarmConfig.currentTween:Cancel() end
        local move = TweenService:Create(myRoot, TweenInfo.new(math.clamp(distance/21,0.15,5), Enum.EasingStyle.Linear), {CFrame = targetCF})
        AutoFarmConfig.currentTween = move
        move:Play()
        move.Completed:Connect(function()
            AutoFarmConfig.currentTween = nil
            pcall(safeModeFarmCoin, coin, myRoot)
        end)
    else
        pcall(tweenToCoin, coin, myRoot)
    end
end

connect(RunService.Heartbeat, function()
    if AutoFarmConfig.enabled then pcall(autoFarmStep) end
end)

-- ====================== ANTI FLING ======================
connect(RunService.Stepped, function()
    if not AntiFlingConfig.enabled then return end
    for _, plr in ipairs(PlayersService:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            for _, part in ipairs(plr.Character:GetDescendants()) do
                if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false end
            end
        end
    end
end)

connect(RunService.RenderStepped, function()
    Camera = Workspace.CurrentCamera
    if not Camera then return end
    updateFOVCircle()
    for _, e in pairs(ESPEntries) do pcall(updateESP, e) end
    pcall(updateGunDropESP)
end)

-- ====================== UI ======================
local SheriffGroup = Tabs.Main:AddLeftGroupbox("Sheriff")
SheriffGroup:AddToggle("SilentAim_Enabled", {Text = "Silent Aim (Murderer Only)", Default = false, Callback = function(v) CombatConfig.SilentAim = v; setSilentAim(v) end})
SheriffGroup:AddDropdown("SilentAim_Part", {
    Text = "Silent Aim Target Part",
    Default = "HumanoidRootPart",
    Values = {"HumanoidRootPart","UpperTorso","Torso","Head"},
    Callback = function(v) CombatConfig.SilentAimTargetPart = v; CombatHook.silentTargetPart = v end
})
SheriffGroup:AddToggle("WallBang_Enabled", {Text = "Wall Bang", Default = false, Callback = function(v) CombatConfig.WallBang = v; setWallBang(v) end})
SheriffGroup:AddToggle("FaceTarget_Enabled", {Text = "Face Target (Murderer)", Default = false, Callback = function(v) CombatConfig.FaceTarget = v end})

local FovGroup = Tabs.Main:AddRightGroupbox("FOV")
FovGroup:AddToggle("FOV_Enabled", {Text = "Enable FOV Circle", Default = false, Callback = function(v) FovConfig.on = v; updateFOVCircle() end})
FovGroup:AddToggle("FOV_NoLimit", {
    Text = "No FOV Limit (360° Target Murder)",
    Default = false,
    Callback = function(v)
        CombatConfig.NoFovLimit = v
        CombatHook.useFov = not v
        updateFOVCircle()
    end
})
FovGroup:AddSlider("FOV_Size", {Text = "FOV Size (1500 = ∞)", Default = 220, Min = 10, Max = 1500, Rounding = 0, Callback = function(v) FovConfig.size = v >= 1500 and 2000 or v; CombatHook.fovRadius = FovConfig.size; updateFOVCircle() end})
FovGroup:AddDropdown("FOV_Style", {Text = "FOV Style", Default = "Dashed", Values = {"Glow","Gradient","Dashed","Classic"}, Callback = function(v) FovConfig.style = v; updateFOVCircle() end})
FovGroup:AddSlider("FOV_Transparency", {Text = "FOV Transparency", Default = 5, Min = 0, Max = 100, Rounding = 0, Callback = function(v) FovConfig.tr = v; updateFOVCircle() end})
FovGroup:AddSlider("FOV_FillStrength", {Text = "FOV Fill Strength", Default = 15, Min = 0, Max = 100, Rounding = 0, Callback = function(v) FovConfig.fa = v; updateFOVCircle() end})
FovGroup:AddToggle("FOV_Filled", {Text = "FOV Filled", Default = true, Callback = function(v) FovConfig.fill = v; updateFOVCircle() end})
FovGroup:AddToggle("FOV_Animation", {Text = "FOV Animation", Default = true, Callback = function(v) FovConfig.anim = v end})
FovGroup:AddToggle("FOV_RespectInAim", {Text = "Require Target Inside FOV", Default = true, Callback = function(v)
    if not CombatConfig.NoFovLimit then
        CombatHook.useFov = v
    end
end})

local MainUtility = Tabs.Main:AddRightGroupbox("Utility")
MainUtility:AddToggle("AutoGrabGun_Enabled", {Text = "Auto Grab Dropped Gun", Default = false, Callback = function(v) AutoGrabConfig.enabled = v end})
MainUtility:AddSlider("AutoGrabGun_SafeRadius", {Text = "Grab Safe Radius", Default = 10, Min = 0, Max = 100, Rounding = 0, Callback = function(v) AutoGrabConfig.grabSafeRadius = v end})
MainUtility:AddToggle("AntiFling_Enabled", {Text = "Anti-Fling", Default = false, Callback = function(v) AntiFlingConfig.enabled = v end})

local MurdererLeft = Tabs.Main:AddLeftGroupbox("Murderer")
MurdererLeft:AddToggle("KillAll_Enabled", {Text = "Auto Kill All (When Murderer)", Default = false, Callback = function(v) KillAllConfig.enabled = v end})
MurdererLeft:AddButton({Text = "Kill All (Button)", Func = function() pcall(killAll) end})

local InnocentLeft = Tabs.Main:AddLeftGroupbox("Innocent / Fling")
InnocentLeft:AddButton({
    Text = "Fling Sheriff (5s)",
    Func = function()
        local sheriff = nil
        for userId, role in pairs(RoleData) do
            if role == "Sheriff" then
                local plr = PlayersService:GetPlayerByUserId(userId)
                if plr and plr ~= LocalPlayer then sheriff = plr end
            end
        end
        if sheriff then vertexFling(sheriff, 5) end
    end
})
InnocentLeft:AddButton({
    Text = "Fling Murderer (5s)",
    Func = function()
        local murderer = nil
        for userId, role in pairs(RoleData) do
            if role == "Murderer" or role == "Murder" then
                local plr = PlayersService:GetPlayerByUserId(userId)
                if plr and plr ~= LocalPlayer then murderer = plr end
            end
        end
        if murderer then vertexFling(murderer, 5) end
    end
})

local InnocentRight = Tabs.Main:AddRightGroupbox("Fling Player")
local InnocentTargetDropdown = InnocentRight:AddDropdown("InnocentTarget", {
    Text = "Select Player",
    Default = "",
    Values = {},
    Callback = function() end
})
local function refreshInnocentTargets()
    local list = {}
    for _, plr in ipairs(PlayersService:GetPlayers()) do
        if plr ~= LocalPlayer then table.insert(list, plr.Name) end
    end
    if #list > 0 then
        InnocentTargetDropdown:SetValues(list)
    else
        InnocentTargetDropdown:SetValues({})
    end
end
refreshInnocentTargets()
connect(PlayersService.PlayerAdded, refreshInnocentTargets)
connect(PlayersService.PlayerRemoving, refreshInnocentTargets)
InnocentRight:AddButton({
    Text = "Fling Selected Player (5s)",
    Func = function()
        local targetName = Options.InnocentTarget and Options.InnocentTarget.Value
        if not targetName or targetName == "" then return end
        local target = PlayersService:FindFirstChild(targetName)
        if target and target ~= LocalPlayer then vertexFling(target, 5) end
    end
})

-- ====================== RAGE BOT TAB ======================
local RageLeft = Tabs["Rage Bot"]:AddLeftGroupbox("Rage Bot")
RageLeft:AddToggle("RageBot_Enabled", {
    Text = "Enable Rage Bot",
    Default = false,
    Callback = function(v)
        RageBotConfig.enabled = v
        if v then
            installCombatHook()
            setRageSafeMode(true)
        else
            setRageSafeMode(false)
            updateRageSpectate()
        end
    end
})
RageLeft:AddToggle("RageBot_Spectate", {
    Text = "Spectate Murder (Sheriff/Hero only)",
    Default = false,
    Callback = function(v)
        RageBotConfig.spectate = v
        updateRageSpectate()
    end
})
RageLeft:AddLabel("Sheriff/Hero: equip gun + wallbang murder every 2.5s")
RageLeft:AddLabel("Murderer: auto kill all")
RageLeft:AddLabel("Enable = CFrame Desync Safe Mode ON")
RageLeft:AddLabel("Disable = CFrame Desync OFF")

local RageRight = Tabs["Rage Bot"]:AddRightGroupbox("Info")
RageRight:AddLabel("Rage bot forces wall bang on shot")
RageRight:AddLabel("No FOV Limit = always locks murder")
RageRight:AddButton({
    Text = "Force Equip Gun",
    Func = function()
        local gun = findAnyGunTool()
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if gun and hum and gun.Parent == LocalPlayer.Backpack then
            hum:EquipTool(gun)
        end
    end
})

-- ====================== MISC TAB ======================
local SpeedBox = Tabs.Misc:AddLeftGroupbox("CFrame Speed")
SpeedBox:AddToggle("MiscSpeed_On", {
    Text = "Enabled",
    Default = false,
    Callback = function(v) MiscConfig.CFrameSpeed.Enabled = v end,
}):AddKeyPicker("MiscSpeed_Key", {
    Default = "C", Mode = "Toggle", Text = "CFrame Speed", SyncToggleState = true,
})
SpeedBox:AddToggle("MiscSpeed_UseKeybind", {
    Text = "Use Keybind",
    Default = true,
    Callback = function(v) MiscConfig.CFrameSpeed.UseKeybind = v end,
})
SpeedBox:AddSlider("MiscSpeed_Amt", {
    Text = "Speed (WalkSpeed units)",
    Default = 16, Min = 0, Max = 22, Rounding = 1,
    Callback = function(v) MiscConfig.CFrameSpeed.Amount = v end,
})
SpeedBox:AddLabel("Max 22 = WalkSpeed 22 equivalent")

local DesyncBox = Tabs.Misc:AddRightGroupbox("CFrame Desync")
DesyncBox:AddToggle("MiscDesync_On", {
    Text = "Enabled",
    Default = false,
    Callback = function(v)
        MiscConfig.CFrameDesync.Enabled = v
        if not v then HideClone() end
    end,
}):AddKeyPicker("MiscDesync_Key", {
    Default = "G", Mode = "Toggle", Text = "CFrame Desync", SyncToggleState = true,
})
DesyncBox:AddDropdown("MiscDesync_Mode", {
    Text = "Mode",
    Default = "Custom",
    Values = {"Underground", "Custom"},
    Callback = function(v) MiscConfig.CFrameDesync.Mode = v end,
})
DesyncBox:AddSlider("MiscDesync_UGDepth", {
    Text = "Underground Depth (studs)",
    Default = 40, Min = 1, Max = 200, Rounding = 0,
    Callback = function(v) MiscConfig.CFrameDesync.UndergroundDepth = v end,
})
DesyncBox:AddToggle("MiscDesync_Spam", {
    Text = "Spam (InVoid / OnGround)",
    Default = false,
    Callback = function(v) MiscConfig.CFrameDesync.Spam = v end,
})
DesyncBox:AddSlider("MiscDesync_InVoid", {
    Text = "In Void Time",
    Default = 0.4, Min = 0.05, Max = 2, Rounding = 2,
    Callback = function(v) MiscConfig.CFrameDesync.InVoid = v end,
})
DesyncBox:AddSlider("MiscDesync_OnGround", {
    Text = "On Ground Time",
    Default = 0.133, Min = 0.05, Max = 2, Rounding = 3,
    Callback = function(v) MiscConfig.CFrameDesync.OnGround = v end,
})
DesyncBox:AddToggle("MiscDesync_VelSpoof", {
    Text = "Spoof Velocity During Spoof",
    Default = true,
    Callback = function(v) MiscConfig.CFrameDesync.SpoofVelocity = v end,
})
DesyncBox:AddSlider("MiscDesync_VelSpoofVal", {
    Text = "Spoof Velocity Value",
    Default = 0.1, Min = 0, Max = 100, Rounding = 1,
    Callback = function(v) MiscConfig.CFrameDesync.SpoofVelocityValue = v end,
})
DesyncBox:AddToggle("MiscDesync_Vis", {
    Text = "Visualize Clone",
    Default = false,
    Callback = function(v)
        MiscConfig.CFrameDesync.Visualize = v
        if not v then HideClone() end
    end,
})
DesyncBox:AddSlider("MiscDesync_Trans", {
    Text = "Clone Transparency",
    Default = 0.4, Min = 0, Max = 1, Rounding = 2,
    Callback = function(v) MiscConfig.CFrameDesync.Transparency = v end,
})

local CustomBox = Tabs.Misc:AddLeftGroupbox("Desync Custom Offsets")
CustomBox:AddSlider("MiscD_MinX", { Text = "Min X", Default = 10, Min = 0, Max = 1000, Rounding = 0, Callback = function(v) MiscConfig.CFrameDesync.MinX = v end })
CustomBox:AddSlider("MiscD_MaxX", { Text = "Max X", Default = 10, Min = 0, Max = 1000, Rounding = 0, Callback = function(v) MiscConfig.CFrameDesync.MaxX = v end })
CustomBox:AddSlider("MiscD_MinY", { Text = "Min Y", Default = 10, Min = 0, Max = 1000, Rounding = 0, Callback = function(v) MiscConfig.CFrameDesync.MinY = v end })
CustomBox:AddSlider("MiscD_MaxY", { Text = "Max Y", Default = 10, Min = 0, Max = 1000, Rounding = 0, Callback = function(v) MiscConfig.CFrameDesync.MaxY = v end })
CustomBox:AddSlider("MiscD_MinZ", { Text = "Min Z", Default = 10, Min = 0, Max = 1000, Rounding = 0, Callback = function(v) MiscConfig.CFrameDesync.MinZ = v end })
CustomBox:AddSlider("MiscD_MaxZ", { Text = "Max Z", Default = 10, Min = 0, Max = 1000, Rounding = 0, Callback = function(v) MiscConfig.CFrameDesync.MaxZ = v end })

-- ====================== AUTO FARM TAB ======================
local FarmLeft = Tabs["Auto Farm"]:AddLeftGroupbox("Auto Farm")
FarmLeft:AddToggle("AutoFarm_Enabled", {Text = "Enable Auto Farm", Default = false, Callback = function(v) AutoFarmConfig.enabled = v end})
FarmLeft:AddDropdown("AutoFarm_Mode", {Text = "Farm Mode", Default = "Nearest", Values = {"Nearest","Randomize"}, Callback = function(v) AutoFarmConfig.mode = v end})
FarmLeft:AddToggle("AutoFarm_SafeMode", {Text = "Safe Mode (12 studs under + fire touch)", Default = false, Callback = function(v) AutoFarmConfig.SafeMode = v end})

-- ====================== ESP TAB ======================
local ESPGroup = Tabs.ESP:AddLeftGroupbox("ESP")
ESPGroup:AddToggle("ESP_Enabled", {Text = "Enable ESP", Default = false, Callback = function(v) ESPConfig.Enabled = v end})
ESPGroup:AddToggle("ESP_Box", {Text = "Box", Default = false, Callback = function(v) ESPConfig.ShowBox = v end})
ESPGroup:AddToggle("ESP_Fill", {Text = "Fill", Default = true, Callback = function(v) ESPConfig.ShowFill = v end})
ESPGroup:AddToggle("ESP_Name", {Text = "Name + Role", Default = true, Callback = function(v) ESPConfig.ShowName = v end})
ESPGroup:AddToggle("ESP_Distance", {Text = "Distance", Default = true, Callback = function(v) ESPConfig.ShowDistance = v end})
ESPGroup:AddToggle("ESP_Skeleton", {Text = "Stickman", Default = true, Callback = function(v) ESPConfig.ShowSkeleton = v end})
ESPGroup:AddToggle("ESP_GunDrop", {Text = "Gun Drop ESP", Default = false, Callback = function(v) ESPConfig.GunDropESP = v end})
ESPGroup:AddSlider("ESP_FillTransparency", {Text = "Fill Transparency", Default = 0.65, Min = 0, Max = 1, Rounding = 2, Callback = function(v) ESPConfig.FillTransparency = v end})
ESPGroup:AddSlider("ESP_MaxDistance", {Text = "Max Distance (10000 = ∞)", Default = 10000, Min = 100, Max = 10000, Rounding = 0, Callback = function(v) ESPConfig.MaxDistance = v >= 10000 and math.huge or v end})

-- UI Settings
local MenuGroup = Tabs["UI Settings"]:AddLeftGroupbox("Menu")
MenuGroup:AddToggle("KeybindMenuOpen", {Default = Library.KeybindFrame.Visible, Text = "Open Keybind Menu", Callback = function(v) Library.KeybindFrame.Visible = v end})
MenuGroup:AddToggle("ShowCustomCursor", {Text = "Custom Cursor", Default = true, Callback = function(v) Library.ShowCustomCursor = v end})
MenuGroup:AddDivider()
MenuGroup:AddLabel("Menu bind"):AddKeyPicker("MenuKeybind", {Default = "RightShift", NoUI = true, Text = "Menu keybind"})
MenuGroup:AddButton("Unload", function()
    HideClone()
    pcall(function() DesyncClone:Destroy() end)
    Library:Unload()
end)
Library.ToggleKeybind = Options.MenuKeybind

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({"MenuKeybind"})
ThemeManager:SetFolder("MyScriptHub")
SaveManager:SetFolder("MyScriptHub/specific-game")
SaveManager:BuildConfigSection(Tabs["UI Settings"])
ThemeManager:ApplyToTab(Tabs["UI Settings"])
SaveManager:LoadAutoloadConfig()






