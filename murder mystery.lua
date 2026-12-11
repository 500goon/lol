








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
    Title = "rndm.lua recoded",
    Center = true,
    AutoShow = true,
    Resizable = true,
    ShowCustomCursor = true,
    UnlockMouseWhileOpen = true,
    NotifySide = "Left",
    TabPadding = 8,
    MenuFadeTime = 0.2,
})

task.defer(function()
    local function align(obj)
        if not obj then return end
        for _, d in ipairs(obj:GetDescendants()) do
            if d:IsA("TextLabel") and (d.Text == "rndm.lua recoded" or d.Name:lower():find("title")) then
                d.TextXAlignment = Enum.TextXAlignment.Left
                pcall(function()
                    d.Position = UDim2.new(0, 8, d.Position.Y.Scale, d.Position.Y.Offset)
                end)
            end
        end
    end
    align(Window.Holder)
    align(Window.Main)
    align(Window.Outer)
    pcall(function()
        for _, g in ipairs(game:GetService("CoreGui"):GetDescendants()) do
            if g:IsA("TextLabel") and g.Text == "rndm.lua recoded" then
                g.TextXAlignment = Enum.TextXAlignment.Left
            end
        end
        if gethui then
            for _, g in ipairs(gethui():GetDescendants()) do
                if g:IsA("TextLabel") and g.Text == "rndm.lua recoded" then
                    g.TextXAlignment = Enum.TextXAlignment.Left
                end
            end
        end
    end)
end)

local Tabs = {
    Main = Window:AddTab("Main"),
    ["Rage Bot"] = Window:AddTab("Rage Bot"),
    ESP = Window:AddTab("ESP"),
    Misc = Window:AddTab("Misc"),
    ["UI Settings"] = Window:AddTab("UI Settings"),
}

if not game:IsLoaded() then game.Loaded:Wait() end
task.wait(1)

local PlayersService = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")

local LocalPlayer = PlayersService.LocalPlayer
local Camera = Workspace.CurrentCamera

local function findRemote(name, timeout)
    timeout = timeout or 10
    local deadline = tick() + timeout
    local paths = {
        function() return ReplicatedStorage:FindFirstChild("Remotes") end,
        function() return ReplicatedStorage:FindFirstChild("RemoteEvents") end,
        function() return ReplicatedStorage:FindFirstChild("Remote") end,
        function() return ReplicatedStorage:FindFirstChild("Events") end,
        function() return Workspace:FindFirstChild("Remotes") end,
    }
    while tick() < deadline do
        for _, g in ipairs(paths) do
            local ok, c = pcall(g)
            if ok and c then
                local t = c:FindFirstChild(name, true)
                if t then return t end
            end
        end
        local ok, f = pcall(function() return ReplicatedStorage:FindFirstChild(name, true) end)
        if ok and f then return f end
        task.wait(0.5)
    end
    return nil
end

local GetPlayerData = findRemote("GetPlayerData", 8)
if not GetPlayerData then
    local e = ReplicatedStorage:FindFirstChild("Extras", true)
    if e then GetPlayerData = e:FindFirstChild("GetPlayerData") end
end

local RoleData, DeadData = {}, {}
local RoleColors = {
    ["Murderer"] = Color3.fromRGB(255, 55, 55),
    ["Murder"] = Color3.fromRGB(255, 55, 55),
    ["Innocent"] = Color3.fromRGB(70, 255, 110),
    ["Hero"] = Color3.fromRGB(255, 220, 50),
    ["Sheriff"] = Color3.fromRGB(60, 150, 255),
}
local DefaultColor = Color3.fromRGB(180, 180, 180)
local function getRoleColor(u)
    if DeadData[u] then return DefaultColor end
    return RoleColors[RoleData[u]] or DefaultColor
end
local function isMurderer(u)
    local r = RoleData[u]
    return r == "Murderer" or r == "Murder"
end
local function getLocalRole()
    return RoleData[LocalPlayer.UserId]
end

local CombatConfig = {
    WallBang = false,
    SilentAim = false,
    SilentAimTargetPart = "Torso",
    FaceTarget = false,
    NoFovLimit = false,
}
local ESPConfig = {
    Enabled = false, ShowBox = false, ShowFill = true, ShowName = true,
    ShowDistance = true, ShowSkeleton = true, BoxThickness = 1,
    SkeletonThickness = 1, TextSize = 9, MaxDistance = math.huge,
    FillTransparency = 0.65, GunDropESP = true,
}
local FovConfig = {
    on = false, size = 220,
    r = 120, g = 220, b = 255, lr = 255, lg = 255, lb = 255,
    style = "Dashed", tr = 5, fa = 15, fill = true, anim = true,
}
local AutoFarmConfig = { enabled = false, mode = "Nearest", currentTween = nil, lastCoin = nil, SafeMode = false }
local AutoGrabConfig = { enabled = false, grabSafeRadius = 10, lastCheck = 0 }
local AntiFlingConfig = { enabled = false }
local KillAllConfig = { enabled = false }
local RageBotConfig = { enabled = false, lastFire = 0, spectate = false, fireRate = 1.0 }

local DESYNC_OFFSET = 900000
local SPIN_DEG = 0.7

local MiscConfig = {
    CFrameSpeed = { Enabled = false, Amount = 16 },
    CFrameDesync = {
        Enabled = false,
        Mode = "Custom",
        Spam = false,

        InVoid = 0.4,
        OnGround = 0.133,
        MinX = 900000, MaxX = 1000000,
        MinY = 900000, MaxY = 1000000,
        MinZ = 900000, MaxZ = 1000000,
        MinPitch = 0, MaxPitch = 360,
        MinYaw = 0, MaxYaw = 360,
        Visualize = false,
        Transparency = 0.4,
        Color = Color3.fromRGB(80, 120, 200),
        UndergroundDepth = 40,
        SpoofVelocity = true,
        SpoofVelocityValue = 0.5,
        SpinEnabled = true,
        SpinDeg = SPIN_DEG,
    },
}
local DesyncState = { HSInVoid = false, SafeModeActive = false, SpinAngle = 0 }

local function fovColor() return Color3.fromRGB(FovConfig.r, FovConfig.g, FovConfig.b) end
local function fovLockColor() return Color3.fromRGB(FovConfig.lr, FovConfig.lg, FovConfig.lb) end
local function fovTransparency() return 1 - FovConfig.tr / 100 end

local function getGuiParent()
    if gethui then
        local ok, h = pcall(gethui)
        if ok and h then return h end
    end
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
local function connect(s, f)
    local c = s:Connect(f)
    table.insert(connections, c)
    return c
end
local function make(class, props, parent)
    local i = Instance.new(class)
    for k, v in pairs(props) do i[k] = v end
    i.Parent = parent
    return i
end
local function create(class, props, parent)
    local i = Instance.new(class)
    for k, v in pairs(props) do i[k] = v end
    i.Parent = parent
    return i
end

local function CreatePart(name, size, parent)
    local p = Instance.new("Part")
    p.CanCollide = false
    p.Anchored = true
    p.Name, p.Size, p.Parent = name, size, parent
    return p
end
local function CreateWeld(p0, p1, c0)
    local w = Instance.new("Weld")
    w.Part0, w.Part1, w.C0, w.Parent = p0, p1, c0, p0
end
local function SetRigCollisionFalse(r)
    for _, p in ipairs(r:GetDescendants()) do
        if p:IsA("BasePart") then
            p.CanCollide = false
            p.Anchored = true
        end
    end
end
local function SetRigTransparency(r, t)
    for _, p in ipairs(r:GetDescendants()) do
        if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
            p.Transparency = t
        end
    end
end
local function SetRigColor(r, c)
    for _, p in ipairs(r:GetDescendants()) do
        if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
            p.Color = c
            p.Material = Enum.Material.Neon
        end
    end
end
local function CreateR6Rig()
    local m = Instance.new("Model")
    m.Name = "DesyncVisualizer"
    local root = CreatePart("HumanoidRootPart", Vector3.new(2, 2, 1), m)
    root.Transparency = 1
    local h = Instance.new("Humanoid")
    h.RigType = Enum.HumanoidRigType.R6
    h.Parent = m
    local parts = {
        Head = {2, 1, 1, 0, 1.5, 0},
        Torso = {2, 2, 1, 0, 0, 0},
        ["Left Arm"] = {1, 2, 1, -1.5, 0, 0},
        ["Right Arm"] = {1, 2, 1, 1.5, 0, 0},
        ["Left Leg"] = {1, 2, 1, -0.5, -2, 0},
        ["Right Leg"] = {1, 2, 1, 0.5, -2, 0},
    }
    local torso = CreatePart("Torso", Vector3.new(2, 2, 1), m)
    for n, d in pairs(parts) do
        if n ~= "Torso" then
            local p = CreatePart(n, Vector3.new(d[1], d[2], d[3]), m)
            CreateWeld(torso, p, CFrame.new(d[4], d[5], d[6]))
        end
    end
    CreateWeld(root, torso, CFrame.new())
    m.PrimaryPart = root
    m.Parent = workspace
    SetRigCollisionFalse(m)
    SetRigTransparency(m, 1)
    return m
end
local DesyncClone = CreateR6Rig()
SetRigColor(DesyncClone, MiscConfig.CFrameDesync.Color)
local function HideClone()
    SetRigTransparency(DesyncClone, 1)
end

local function applyDesyncOffsets()
    local cfg = MiscConfig.CFrameDesync
    cfg.Mode = "Custom"
    cfg.MinX, cfg.MaxX = 900000, 1000000
    cfg.MinY, cfg.MaxY = 900000, 1000000
    cfg.MinZ, cfg.MaxZ = 900000, 1000000
    cfg.MinPitch, cfg.MaxPitch = 0, 360
    cfg.MinYaw, cfg.MaxYaw = 0, 360
    cfg.SpinEnabled = true
    cfg.SpoofVelocity = true
end

local function randOffset()
    local m = math.random(900000, 1000000)
    return (math.random(0, 1) == 0) and -m or m
end

local function getHSSpoofed(hrp)
    local cfg = MiscConfig.CFrameDesync
    local pi = math.rad(math.random(cfg.MinPitch, cfg.MaxPitch) - 180)
    local ya = math.rad(math.random(cfg.MinYaw, cfg.MaxYaw) - 180)
    local ro = CFrame.Angles(pi, ya, 0)
    return (hrp.CFrame + Vector3.new(randOffset(), randOffset(), randOffset())) * ro
end

task.spawn(function()
    if type(getnilinstances) ~= "function" then
        warn("getnilinstances() is not supported")
        return
    end

    local function muteGunKill()
        local found = false
        for _, v in pairs(getnilinstances()) do
            if v:IsA("Sound") and v.Name == "GunKill" then
                found = true
                if v.Volume ~= 0 then
                    v.Volume = 0
                end
            end
        end
        return found
    end

    while true do
        local ok, found = pcall(muteGunKill)
        if not ok then
        end
        task.wait(1.0)
    end
end)

task.spawn(function()
    while true do
        pcall(function()
            local w = Workspace:FindFirstChild(LocalPlayer.Name)
            local g = w and w:FindFirstChild("Gun")
            local h = g and g:FindFirstChild("Handle")
            local s = h and h:FindFirstChild("Gunshot")
            if s and s:IsA("Sound") then
                s.Volume = 0
                s.Playing = false
            end
            local char = LocalPlayer.Character
            if char then
                local cg = char:FindFirstChild("Gun")
                local ch = cg and cg:FindFirstChild("Handle")
                local cs = ch and ch:FindFirstChild("Gunshot")
                if cs and cs:IsA("Sound") then
                    cs.Volume = 0
                end
            end
        end)
        task.wait(0.15)
    end
end)

local FovRenderer = {}
function FovRenderer._circle(env, crt, parent, z)
    local f = crt("Frame", {
        AnchorPoint = env.Vector2.new(0.5, 0.5),
        Position = env.UDim2.fromScale(0.5, 0.5),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = z,
    }, parent)
    crt("UICorner", { CornerRadius = env.UDim.new(1, 0) }, f)
    local s = crt("UIStroke", {
        ApplyStrokeMode = env.Enum.ApplyStrokeMode.Border,
        LineJoinMode = env.Enum.LineJoinMode.Round,
    }, f)
    return f, s
end
function FovRenderer.make(env, crt, parent)
    local c = env.Vector2.new(0.5, 0.5)
    local p = env.UDim2.fromScale(0.5, 0.5)
    local h = crt("Frame", {
        AnchorPoint = c, Position = p, Size = env.UDim2.fromOffset(0, 0),
        BackgroundTransparency = 1, BorderSizePixel = 0,
    }, parent)
    local fill = crt("Frame", { AnchorPoint = c, Position = p, BorderSizePixel = 0, ZIndex = 1 }, h)
    crt("UICorner", { CornerRadius = env.UDim.new(1, 0) }, fill)
    local fg = crt("UIGradient", {}, fill)
    local glow = {}
    for _, s in ipairs({ {3, 0.72, 0}, {7, 0.87, 0}, {13, 0.945, 0}, {3, 0.8, -3}, {8, 0.925, -8} }) do
        local f, st = FovRenderer._circle(env, crt, h, 2)
        table.insert(glow, { frame = f, stroke = st, thickness = s[1], alpha = s[2], inset = s[3] })
    end
    local sh, ss = FovRenderer._circle(env, crt, h, 3)
    local ba, bs = FovRenderer._circle(env, crt, h, 3)
    local co, cs = FovRenderer._circle(env, crt, h, 4)
    local cg = crt("UIGradient", {}, cs)
    return {
        holder = h, fill = fill, fillGradient = fg, glow = glow,
        base = ba, baseStroke = bs, shade = sh, shadeStroke = ss,
        core = co, coreStroke = cs, coreGradient = cg, dashes = {}, spin = 0, lock = 0,
    }
end
function FovRenderer._renderGlow(ctx, item, dia, col, op, vis, grad)
    local env = ctx.environment
    local int = op * (grad and 0.55 or 1) * (1 + item.lock * 0.63)
    for _, l in ipairs(item.glow) do
        l.frame.Visible = vis
        if not vis then continue end
        local sz = env.math.max(2, dia + l.inset * 2)
        l.frame.Size = env.UDim2.fromOffset(sz, sz)
        l.stroke.Color = col
        l.stroke.Thickness = l.thickness * (1 + item.lock * 0.42)
        l.stroke.Transparency = env.math.clamp(1 - (1 - l.alpha) * int, 0, 1)
    end
end
function FovRenderer._renderDashes(ctx, item, rad, col, op, vis)
    local env = ctx.environment
    local math = env.math
    local count = vis and math.clamp(math.floor(2 * math.pi * rad / 16), 12, 72) or 0
    while #item.dashes < count do
        local d = ctx.create("Frame", {
            AnchorPoint = env.Vector2.new(0.5, 0.5), BorderSizePixel = 0, ZIndex = 4,
        }, item.holder)
        ctx.create("UICorner", { CornerRadius = env.UDim.new(1, 0) }, d)
        table.insert(item.dashes, d)
    end
    for i, d in ipairs(item.dashes) do
        d.Visible = i <= count
        if i > count then continue end
        local a = (i - 1) * math.pi * 2 / count + math.rad(item.spin * 0.35)
        d.Size = env.UDim2.fromOffset(math.max(3, math.pi * rad / count), 2 + item.lock * 0.77)
        d.Position = env.UDim2.fromOffset(math.cos(a) * rad, math.sin(a) * rad)
        d.Rotation = math.deg(a) + 90
        d.BackgroundColor3 = col
        d.BackgroundTransparency = 1 - op * 0.96
    end
end
function FovRenderer.render(ctx, item, rad, col, lcol, locked, filled, fs, style, anim, dt, op)
    local env = ctx.environment
    local math = env.math
    rad = math.max(2, rad)
    local sm = 1 - math.exp(-dt * 16)
    item.radius = item.radius or rad
    item.radius += (rad - item.radius) * sm
    rad = item.radius
    local tgt = locked and 1 or 0
    item.lock += (tgt - item.lock) * sm
    if anim then item.spin = (item.spin + dt * 75) % 360 end
    local cc = col:Lerp(lcol, item.lock * 0.42)
    local dia = rad * 2
    local ct = 1.6 + item.lock * 0.77
    local grad = style == "Gradient"
    local glow = style == "Glow" or grad
    local dashed = style == "Dashed"
    local classic = style == "Classic"
    local wh = env.Color3.new(1, 1, 1)
    local bl = env.Color3.new(0, 0, 0)
    item.fill.Visible = filled and true or false
    if filled then
        local st = math.clamp((env.tonumber(fs) or 10) / 100 * (1 + item.lock * 0.35), 0, 0.9)
        local kp = env.NumberSequenceKeypoint.new
        item.fill.Size = env.UDim2.fromOffset(dia, dia)
        item.fill.BackgroundColor3 = cc
        item.fill.BackgroundTransparency = 0
        item.fillGradient.Rotation = 90
        item.fillGradient.Transparency = env.NumberSequence.new({
            kp(0, 1 - st * 0.55), kp(0.5, 1 - st), kp(1, 1 - st * 0.55),
        })
    end
    item.base.Visible = style ~= "Glow"
    item.base.Size = env.UDim2.fromOffset(dia, dia)
    item.baseStroke.Color = cc
    item.baseStroke.Thickness = classic and 1.5 or 1
    item.baseStroke.Transparency = 1 - op * (classic and 1 or (dashed and 0.18 or 0.3))
    item.shade.Visible = not (classic or dashed)
    item.shade.Size = env.UDim2.fromOffset(math.max(2, dia - ct - 2), math.max(2, dia - ct - 2))
    item.shadeStroke.Color = bl
    item.shadeStroke.Thickness = ct + 2
    item.shadeStroke.Transparency = 1 - op * (grad and 0.14 or 0.26)
    item.core.Visible = not (classic or dashed)
    item.core.Size = env.UDim2.fromOffset(math.max(2, dia - ct), math.max(2, dia - ct))
    item.coreStroke.Color = wh
    item.coreStroke.Thickness = ct
    item.coreStroke.Transparency = 1 - op
    local cp = env.ColorSequenceKeypoint.new
    local mc = grad and env.Color3.new(0.12, 0.55, 1) or cc:Lerp(wh, 0.55)
    item.coreGradient.Color = env.ColorSequence.new({ cp(0, cc), cp(0.5, mc), cp(1, cc) })
    item.coreGradient.Rotation = item.spin
    if grad then
        local np = env.NumberSequenceKeypoint.new
        item.coreGradient.Transparency = env.NumberSequence.new({ np(0, 0), np(0.5, 0.92), np(1, 0) })
    else
        item.coreGradient.Transparency = env.NumberSequence.new(0)
    end
    FovRenderer._renderGlow(ctx, item, dia, cc, op, glow, grad)
    FovRenderer._renderDashes(ctx, item, rad, cc, op, dashed)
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
                local c = plr.Character
                if c then
                    local h = c:FindFirstChildOfClass("Humanoid")
                    local r = c:FindFirstChild("HumanoidRootPart")
                    if h and r and h.Health > 0 and not DeadData[uid] then
                        return c, plr
                    end
                end
            end
        end
    end
    return nil, nil
end

local function updateFOVCircle()
    local now = tick()
    local dt = now - fovLastTime
    fovLastTime = now
    if not FovConfig.on or FovConfig.size <= 0 then
        fovItem.holder.Visible = false
        return
    end
    fovItem.holder.Visible = true
    local mp = UserInputService:GetMouseLocation()
    fovItem.holder.Position = UDim2.fromOffset(mp.X, mp.Y)
    local rad = FovConfig.size >= 1500 and 2000 or FovConfig.size
    local op = fovTransparency()
    local locked = findMurdererChar() ~= nil
    FovRenderer.render(
        FovContext, fovItem, rad, fovColor(), fovLockColor(),
        locked, FovConfig.fill, FovConfig.fa, FovConfig.style, FovConfig.anim, dt, op
    )
end

local CombatHook = {
    wallBang = false, silentAim = false, silentTargetPart = "Torso",
    gunConnection = nil, currentGun = nil, fovRadius = 220, useFov = true,
}

local function findShootTool()
    local c = LocalPlayer.Character
    if c then
        for _, t in ipairs(c:GetChildren()) do
            if t:IsA("Tool") and t:FindFirstChild("Shoot") then return t end
        end
    end
    return nil
end
local function findAnyGunTool()
    local c = LocalPlayer.Character
    local b = LocalPlayer:FindFirstChild("Backpack")
    if c then
        for _, t in ipairs(c:GetChildren()) do
            if t:IsA("Tool") and t:FindFirstChild("Shoot") then return t end
        end
    end
    if b then
        for _, t in ipairs(b:GetChildren()) do
            if t:IsA("Tool") and t:FindFirstChild("Shoot") then return t end
        end
    end
    return nil
end
local function isMurdererInFOV(mp)
    if CombatConfig.NoFovLimit or not CombatHook.useFov then return true end
    if not mp then return false end
    local sp, ons = Camera:WorldToViewportPoint(mp.Position)
    if not ons then return false end
    local m = UserInputService:GetMouseLocation()
    return (Vector2.new(sp.X, sp.Y) - m).Magnitude <= CombatHook.fovRadius
end
local function getMurdererAimPart(mc)
    if not mc then return nil end
    local p = mc:FindFirstChild("Torso") or mc:FindFirstChild("UpperTorso") or mc:FindFirstChild("HumanoidRootPart")
    return p
end

local function predictPos(part, root)
    local pos = part.Position
    local vel = Vector3.zero
    pcall(function()
        vel = part.AssemblyLinearVelocity
        if vel.Magnitude < 0.05 and root then
            vel = root.AssemblyLinearVelocity
        end
    end)
    return pos + vel * 0.08
end

local function hasGunEquippedOrInventory()
    local bp = LocalPlayer:FindFirstChild("Backpack")
    local char = LocalPlayer.Character
    if bp and bp:FindFirstChild("Gun") then return true end
    if char and char:FindFirstChild("Gun") then return true end
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") and t.Name:lower():find("gun") then return true end
        end
    end
    if char then
        for _, t in ipairs(char:GetChildren()) do
            if t:IsA("Tool") and t.Name:lower():find("gun") then return true end
        end
    end
    return false
end

local function isOriginInWall(originPos, targetPos)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local filter = {}
    if LocalPlayer.Character then table.insert(filter, LocalPlayer.Character) end
    for _, plr in ipairs(PlayersService:GetPlayers()) do
        if plr.Character then table.insert(filter, plr.Character) end
    end
    params.FilterDescendantsInstances = filter
    params.IgnoreWater = true
    local dir = targetPos - originPos
    if dir.Magnitude < 0.1 then return true end
    local hit = Workspace:Raycast(originPos, dir.Unit * 2, params)
    if hit then return true end
    return false
end

local function getSmartShootOrigin(mr, mroot, aimPos)
    local dir = aimPos - mr.Position
    local candidates = {}
    if dir.Magnitude > 0.05 then
        table.insert(candidates, aimPos - dir.Unit * 3)
        local right = dir.Unit:Cross(Vector3.yAxis)
        if right.Magnitude > 0.05 then
            right = right.Unit
            table.insert(candidates, aimPos - dir.Unit * 3 + right * 1.5)
            table.insert(candidates, aimPos - dir.Unit * 3 - right * 1.5)
        end
        table.insert(candidates, aimPos + dir.Unit * 3)
        table.insert(candidates, aimPos + dir.Unit * 2)
    end
    if mroot then
        table.insert(candidates, (mroot.CFrame * CFrame.new(0, 2, 0)).Position)
        table.insert(candidates, (mroot.CFrame * CFrame.new(0, 0, -3)).Position)
        table.insert(candidates, (mroot.CFrame * CFrame.new(0, 0, 3)).Position)
    end
    for _, pos in ipairs(candidates) do
        if not isOriginInWall(pos, aimPos) then
            return CFrame.new(pos, aimPos)
        end
    end
    if dir.Magnitude > 0.05 then
        return CFrame.new(aimPos + dir.Unit * 3, aimPos)
    end
    return mroot and (mroot.CFrame * CFrame.new(0, 2, 0)) or CFrame.new(aimPos)
end

local function getGunShootRemote(gun)
    local list = {}
    local function add(s)
        if s and s:IsA("RemoteEvent") then
            for _, x in ipairs(list) do if x == s then return end end
            table.insert(list, s)
        end
    end
    if gun then add(gun:FindFirstChild("Shoot")) end
    local char = LocalPlayer.Character
    if char then
        local g = char:FindFirstChild("Gun")
        if g then add(g:FindFirstChild("Shoot")) end
    end
    local wChar = Workspace:FindFirstChild(LocalPlayer.Name)
    if wChar then
        local wg = wChar:FindFirstChild("Gun")
        if wg then add(wg:FindFirstChild("Shoot")) end
    end
    return list
end

local function getRandomJitter(scale)
    scale = scale or 0.08
    return Vector3.new(
        (math.random() - 0.5) * 2 * scale,
        (math.random() - 0.5) * 2 * scale,
        (math.random() - 0.5) * 2 * scale
    )
end

local function buildOriginPool(mr, mroot, aimPos)
    local pool = {}
    local dir = aimPos - mr.Position
    local dist = dir.Magnitude
    if dist > 0.05 then
        local unitDir = dir.Unit
        table.insert(pool, CFrame.new(aimPos - unitDir * 2.5, aimPos))
        table.insert(pool, CFrame.new(aimPos - unitDir * 4.0, aimPos))
        table.insert(pool, CFrame.new(aimPos + unitDir * 1.5, aimPos))
        local right = unitDir:Cross(Vector3.yAxis)
        if right.Magnitude > 0.05 then
            right = right.Unit
            table.insert(pool, CFrame.new(aimPos - unitDir * 3.0 + right * 1.2, aimPos))
            table.insert(pool, CFrame.new(aimPos - unitDir * 3.0 - right * 1.2, aimPos))
            table.insert(pool, CFrame.new(aimPos - unitDir * 2.0 + right * 2.0, aimPos))
        end
    end
    if mroot then
        table.insert(pool, mroot.CFrame * CFrame.new(0, 2, 0))
        table.insert(pool, mroot.CFrame * CFrame.new(0, 1, -2.5))
        table.insert(pool, mroot.CFrame * CFrame.new(0, 1, 2.5))
        table.insert(pool, mroot.CFrame * CFrame.new(0, 3, 0))
    end
    local valid = {}
    for _, cf in ipairs(pool) do
        if not isOriginInWall(cf.Position, aimPos) then
            table.insert(valid, cf)
        end
    end
    if #valid == 0 then
        local dir2 = aimPos - mr.Position
        if dir2.Magnitude < 0.05 then dir2 = mr.CFrame.LookVector end
        table.insert(valid, CFrame.new(aimPos - dir2.Unit * 3.0, aimPos))
    end
    return valid
end

function shootWithAim(gun, fw)
    local remotes = getGunShootRemote(gun)
    if #remotes == 0 then return end

    local mc = LocalPlayer.Character
    local mr = mc and mc:FindFirstChild("HumanoidRootPart")
    if not mr then return end

    local mcc = findMurdererChar()
    local mroot = mcc and mcc:FindFirstChild("HumanoidRootPart")
    local mpart = getMurdererAimPart(mcc)
    local wa = CombatHook.silentAim or RageBotConfig.enabled
    local ww = CombatHook.wallBang or fw

    local originCF, targetCF

    if wa and mpart then
        local inF = CombatConfig.NoFovLimit or not CombatHook.useFov or isMurdererInFOV(mpart)
        if inF or RageBotConfig.enabled then
            local aimPos = predictPos(mpart, mroot) + getRandomJitter(0.06)
            targetCF = CFrame.new(aimPos)

            local pool = buildOriginPool(mr, mroot, aimPos)
            originCF = pool[math.random(1, #pool)]
            originCF = originCF + getRandomJitter(0.02)

            if not ww and not RageBotConfig.enabled then
                if isOriginInWall(originCF.Position, aimPos) then
                    local dir = aimPos - mr.Position
                    if dir.Magnitude < 0.05 then dir = mr.CFrame.LookVector end
                    originCF = CFrame.new(aimPos - dir.Unit * 3.0, aimPos)
                end
            end
        end
    end

    if not originCF then
        local gs = mr:FindFirstChild("GunShoulderAttachment") or mr:FindFirstChild("RootAttachment")
        originCF = gs and gs.WorldCFrame or mr.CFrame
        targetCF = CFrame.new(mr.Position + mr.CFrame.LookVector * 100)
    end

    local packetCount = RageBotConfig.enabled and 2 or 1
    for i = 1, packetCount do
        for _, s in ipairs(remotes) do
            pcall(function()
                s:FireServer(originCF, targetCF)
            end)
        end
        if i < packetCount then
            task.wait(1 / 60)
        end
    end
end

local function installCombatHook()
    if CombatHook.gunConnection then
        CombatHook.gunConnection:Disconnect()
        CombatHook.gunConnection = nil
    end
    local g = findShootTool()
    if not g then return end
    CombatHook.currentGun = g
    CombatHook.gunConnection = g.Activated:Connect(function()
        if CombatHook.silentAim or CombatHook.wallBang or RageBotConfig.enabled then
            shootWithAim(g)
        end
    end)
end

if LocalPlayer.Character then
    LocalPlayer.Character.ChildAdded:Connect(function(c)
        if c:IsA("Tool") and c:FindFirstChild("Shoot") then
            task.wait(0.05)
            if CombatHook.silentAim or CombatHook.wallBang or RageBotConfig.enabled then
                installCombatHook()
            end
        end
    end)
end
connect(LocalPlayer.CharacterAdded, function(c)
    task.wait(0.5)
    c.ChildAdded:Connect(function(ch)
        if ch:IsA("Tool") and ch:FindFirstChild("Shoot") then
            task.wait(0.05)
            if CombatHook.silentAim or CombatHook.wallBang or RageBotConfig.enabled then
                installCombatHook()
            end
        end
    end)
    if CombatHook.silentAim or CombatHook.wallBang or RageBotConfig.enabled then
        installCombatHook()
    end
end)

local function setSilentAim(e)
    CombatHook.silentAim = e
    if e then installCombatHook() end
end
local function setWallBang(e)
    CombatHook.wallBang = e
    if e then installCombatHook() end
end

connect(RunService.RenderStepped, function()
    if not CombatConfig.FaceTarget then return end
    if not findShootTool() then return end
    local mc = LocalPlayer.Character
    local mr = mc and mc:FindFirstChild("HumanoidRootPart")
    if not mr then return end
    local mcc = findMurdererChar()
    local mroot = mcc and mcc:FindFirstChild("HumanoidRootPart")
    if mroot then
        local l = CFrame.lookAt(mr.Position, Vector3.new(mroot.Position.X, mr.Position.Y, mroot.Position.Z))
        mr.CFrame = CFrame.new(mr.Position) * (l - l.Position)
    end
end)

local function equipKnifeFast()
    local c = LocalPlayer.Character
    if not c then return nil end
    local k = c:FindFirstChild("Knife")
    if k then return k end
    local bp = LocalPlayer:FindFirstChild("Backpack")
    k = bp and bp:FindFirstChild("Knife")
    if not k then return nil end
    pcall(function() k.Parent = c end)
    local h = c:FindFirstChildOfClass("Humanoid")
    if h then pcall(function() h:EquipTool(k) end) end
    return c:FindFirstChild("Knife") or k
end

function killAllFast()
    local k = equipKnifeFast()
    if not k then return end
    local e = k:FindFirstChild("Events")
    local ht = e and e:FindFirstChild("HandleTouched")
    if not ht then return end
    for _ = 1, 3 do
        for _, plr in ipairs(PlayersService:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character then
                local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    for _, partName in ipairs({ "HumanoidRootPart", "UpperTorso", "Torso", "Head", "LowerTorso" }) do
                        local part = plr.Character:FindFirstChild(partName)
                        if part then
                            pcall(function() ht:FireServer(part) end)
                        end
                    end
                end
            end
        end
    end
end

local function setRageSafeMode(on)
    DesyncState.SafeModeActive = on
    if on then
        applyDesyncOffsets()
        MiscConfig.CFrameDesync.Enabled = true
        MiscConfig.CFrameDesync.SpinEnabled = true
        if Options.MiscDesync_On then
            pcall(function() Options.MiscDesync_On:SetValue(true) end)
        end
    else
        MiscConfig.CFrameDesync.Enabled = false
        if Options.MiscDesync_On then
            pcall(function() Options.MiscDesync_On:SetValue(false) end)
        end
        HideClone()
        DesyncState.SpinAngle = 0
    end
end

local function rageBotStep()
    if not RageBotConfig.enabled then return end
    local role = getLocalRole()
    local now = tick()
    local fireDelay = RageBotConfig.enabled and 0.08 or (RageBotConfig.fireRate or 1.0)
    if now - RageBotConfig.lastFire < fireDelay then return end

    if role == "Sheriff" or role == "Hero" then
        local g = findAnyGunTool() or findShootTool()
        if not g then return end
        if not findMurdererChar() then return end

        local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if h and g.Parent == LocalPlayer.Backpack then
            pcall(function() h:EquipTool(g) end)
        end

        RageBotConfig.lastFire = now
        shootWithAim(g, true)
    elseif role == "Murderer" or role == "Murder" then
        if now - RageBotConfig.lastFire < 0.08 then return end
        RageBotConfig.lastFire = now
        equipKnifeFast()
        pcall(killAllFast)
    end
end

local function updateRageSpectate()
    local cam = Workspace.CurrentCamera
    if not cam then return end
    if not RageBotConfig.spectate or not RageBotConfig.enabled then
        local mh = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if mh and cam.CameraSubject ~= mh then
            cam.CameraSubject = mh
        end
        return
    end
    local role = getLocalRole()
    if role == "Sheriff" or role == "Hero" then
        local mcc = findMurdererChar()
        local mh = mcc and mcc:FindFirstChildOfClass("Humanoid")
        if mh then
            cam.CameraSubject = mh
            return
        end
    end
    local mh = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if mh then cam.CameraSubject = mh end
end

task.spawn(function()
    while true do
        pcall(rageBotStep)
        task.wait(0.1)
    end
end)

connect(RunService.Heartbeat, function()
    if KillAllConfig.enabled then
        local r = getLocalRole()
        if r == "Murderer" or r == "Murder" then
            pcall(killAllFast)
        end
    end
    pcall(updateRageSpectate)
end)

connect(RunService.Heartbeat, function(dt)
    if MiscConfig.CFrameSpeed.Enabled then
        local c = LocalPlayer.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        local r = c and c:FindFirstChild("HumanoidRootPart")
        if h and r and h.MoveDirection.Magnitude > 0 then
            local s = math.clamp(MiscConfig.CFrameSpeed.Amount, 0, 22)
            r.CFrame = r.CFrame + h.MoveDirection * s * dt
        end
    end

    if MiscConfig.CFrameDesync.Enabled then
        local r = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if not r then return end
        local cfg = MiscConfig.CFrameDesync
        local ds = true
        if cfg.Spam and not DesyncState.HSInVoid then
            ds = false
        end
        if ds then
            local sc = r.CFrame
            local sp = getHSSpoofed(r)

            local deg = (cfg.SpinEnabled ~= false) and (cfg.SpinDeg or SPIN_DEG) or 0
            if deg ~= 0 then
                DesyncState.SpinAngle = (DesyncState.SpinAngle + deg) % 360
            end

            if deg ~= 0 then
                sp = CFrame.new(sp.Position) * CFrame.Angles(0, math.rad(DesyncState.SpinAngle), 0)
            end

            if cfg.SpoofVelocity then
                local h = r.Parent and r.Parent:FindFirstChildOfClass("Humanoid")
                if h and h.MoveDirection.Magnitude > 0 then
                    local v = cfg.SpoofVelocityValue or 0.5
                    sp = sp + h.MoveDirection.Unit * (v * dt)
                end
            end

            r.CFrame = sp
            if cfg.Visualize then
                SetRigCollisionFalse(DesyncClone)
                SetRigColor(DesyncClone, cfg.Color)
                SetRigTransparency(DesyncClone, cfg.Transparency)
                if DesyncClone.PrimaryPart then
                    DesyncClone:PivotTo(sp)
                end
            else
                HideClone()
            end

            RunService:BindToRenderStep("AdminPanelRestoreCFrame", 199, function()
                if r and r.Parent then
                    local pos = sc.Position
                    if deg ~= 0 then
                        r.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad(DesyncState.SpinAngle), 0)
                    else
                        r.CFrame = sc
                    end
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

local ESPEntries = {}
local R15_PARTS = {
    "Head", "UpperTorso", "LowerTorso",
    "LeftUpperArm", "LeftLowerArm", "LeftHand",
    "RightUpperArm", "RightLowerArm", "RightHand",
    "LeftUpperLeg", "LeftLowerLeg", "LeftFoot",
    "RightUpperLeg", "RightLowerLeg", "RightFoot",
}
local R6_PARTS = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
local R15_BONES = {
    {"Head","UpperTorso"},{"UpperTorso","LowerTorso"},
    {"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},
    {"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},
    {"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},
    {"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"},
}
local R6_BONES = {
    {"Head","Torso"},{"Torso","Left Arm"},{"Torso","Right Arm"},{"Torso","Left Leg"},{"Torso","Right Leg"},
}
local function setLine(f, a, b, t)
    local d = b - a
    f.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
    f.Size = UDim2.fromOffset(d.Magnitude, t)
    f.Rotation = math.deg(math.atan2(d.Y, d.X))
end
local function collectParts(c)
    local iR = c:FindFirstChild("UpperTorso") ~= nil
    local l, b = {}, {}
    for _, n in ipairs(iR and R15_PARTS or R6_PARTS) do
        local p = c:FindFirstChild(n)
        if p and p:IsA("BasePart") then
            table.insert(l, p)
            b[n] = p
        end
    end
    return l, b, iR
end
local function createESPEntry(player)
    local e = { player = player, hidden = true }
    local c = make("Frame", {
        Name = player.Name, BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.fromScale(1, 1), Visible = false,
    }, overlay)
    e.container = c
    e.fill = make("Frame", {
        BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.65, ZIndex = 1,
    }, c)
    e.boxOutline = make("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2 }, c)
    e.boxOutlineStroke = make("UIStroke", {
        Color = Color3.new(0, 0, 0), Thickness = 2.5,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, e.boxOutline)
    e.box = make("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3 }, c)
    e.boxStroke = make("UIStroke", {
        Color = Color3.new(1, 1, 1), Thickness = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, e.box)
    e.nameLabel = make("TextLabel", {
        BackgroundTransparency = 1, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.XY,
        AnchorPoint = Vector2.new(0.5, 1), TextSize = 9, Font = Enum.Font.GothamBold,
        ZIndex = 8, Visible = false,
    }, c)
    make("UIStroke", {
        Color = Color3.new(0, 0, 0), Thickness = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
    }, e.nameLabel)
    e.distanceLabel = make("TextLabel", {
        BackgroundTransparency = 1, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.XY,
        AnchorPoint = Vector2.new(0.5, 0), TextSize = 9, Font = Enum.Font.Gotham,
        TextColor3 = Color3.fromRGB(200, 200, 200), ZIndex = 8, Visible = false,
    }, c)
    make("UIStroke", {
        Color = Color3.new(0, 0, 0), Thickness = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
    }, e.distanceLabel)
    e.bones = {}
    for i = 1, 15 do
        e.bones[i] = make("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 5, Visible = false,
        }, c)
    end
    return e
end
local function hideESP(e)
    if e.hidden then return end
    e.hidden = true
    e.container.Visible = false
end
local function updateESP(e)
    local p = e.player
    local c = p.Character
    local h = c and c:FindFirstChildOfClass("Humanoid")
    local r = c and c:FindFirstChild("HumanoidRootPart")
    if not (ESPConfig.Enabled and h and r and h.Health > 0) then return hideESP(e) end
    local st = (Camera.CFrame.Position - r.Position).Magnitude
    if st > ESPConfig.MaxDistance then return hideESP(e) end
    local up = Camera.CFrame.UpVector
    local tp = Camera:WorldToViewportPoint(r.Position + up * 2.6)
    local bt = Camera:WorldToViewportPoint(r.Position - up * 3.4)
    if tp.Z <= 0 or bt.Z <= 0 then return hideESP(e) end
    local hh = math.max(12, math.floor(math.abs(bt.Y - tp.Y)))
    local ww = math.max(10, math.floor(hh * 0.55))
    local x1 = math.floor(tp.X - ww / 2)
    local y1 = math.floor(tp.Y)
    local x2, y2 = x1 + ww, y1 + hh
    if e.hidden then
        e.hidden = false
        e.container.Visible = true
    end
    local col = getRoleColor(p.UserId)
    local cx = math.floor((x1 + x2) / 2)
    local role = RoleData[p.UserId]
    local dd = DeadData[p.UserId]
    e.box.Visible = ESPConfig.ShowBox
    e.boxOutline.Visible = ESPConfig.ShowBox
    if ESPConfig.ShowBox then
        e.box.Position = UDim2.fromOffset(x1, y1)
        e.box.Size = UDim2.fromOffset(ww, hh)
        e.boxOutline.Position = e.box.Position
        e.boxOutline.Size = e.box.Size
        e.boxStroke.Color = col
        e.boxStroke.Thickness = ESPConfig.BoxThickness
        e.boxOutlineStroke.Thickness = ESPConfig.BoxThickness + 1.8
    end
    e.fill.Visible = ESPConfig.ShowFill
    if ESPConfig.ShowFill then
        e.fill.Position = UDim2.fromOffset(x1, y1)
        e.fill.Size = UDim2.fromOffset(ww, hh)
        e.fill.BackgroundColor3 = col
        e.fill.BackgroundTransparency = ESPConfig.FillTransparency
    end
    e.nameLabel.Visible = ESPConfig.ShowName
    if ESPConfig.ShowName then
        e.nameLabel.Text = p.DisplayName .. " [" .. (dd and "Dead" or (role or "None")) .. "]"
        e.nameLabel.TextColor3 = col
        e.nameLabel.TextSize = ESPConfig.TextSize
        e.nameLabel.Position = UDim2.fromOffset(cx, y1 - 2)
    end
    e.distanceLabel.Visible = ESPConfig.ShowDistance
    if ESPConfig.ShowDistance then
        e.distanceLabel.Text = "[" .. math.floor(st + 0.5) .. "]"
        e.distanceLabel.TextSize = ESPConfig.TextSize
        e.distanceLabel.Position = UDim2.fromOffset(cx, y2 + 1)
    end
    local _, bn, iR = collectParts(c)
    local bs = iR and R15_BONES or R6_BONES
    for i = 1, 15 do
        local m = e.bones[i]
        local pr = bs[i]
        local dr = false
        if ESPConfig.ShowSkeleton and pr then
            local a, b = bn[pr[1]], bn[pr[2]]
            if a and b then
                local va = Camera:WorldToViewportPoint(a.Position)
                local vb = Camera:WorldToViewportPoint(b.Position)
                if va.Z > 0 and vb.Z > 0 then
                    setLine(m, Vector2.new(va.X, va.Y), Vector2.new(vb.X, vb.Y), ESPConfig.SkeletonThickness)
                    m.BackgroundColor3 = col
                    dr = true
                end
            end
        end
        m.Visible = dr
    end
end
local function addESPPlayer(p)
    if p ~= LocalPlayer and not ESPEntries[p] then
        ESPEntries[p] = createESPEntry(p)
    end
end
local function removeESPPlayer(p)
    local e = ESPEntries[p]
    if e then
        e.container:Destroy()
        ESPEntries[p] = nil
    end
    RoleData[p.UserId] = nil
    DeadData[p.UserId] = nil
end
connect(PlayersService.PlayerAdded, addESPPlayer)
connect(PlayersService.PlayerRemoving, removeESPPlayer)
for _, p in ipairs(PlayersService:GetPlayers()) do addESPPlayer(p) end

local gunHighlight = nil
local function findGunDrop()
    for _, m in ipairs(Workspace:GetChildren()) do
        if (m:IsA("Model") or m:IsA("Folder")) and not string.find(string.lower(m.Name), "lobby") then
            local g = m:FindFirstChild("GunDrop")
            if g then return g end
        end
    end
    return nil
end
local function getGunDropPart(g)
    if not g then return nil end
    if g:IsA("BasePart") then return g end
    if g.PrimaryPart then return g.PrimaryPart end
    return g:FindFirstChildWhichIsA("BasePart", true)
end
local function updateGunDropESP()
    if not ESPConfig.GunDropESP then
        if gunHighlight then gunHighlight:Destroy() gunHighlight = nil end
        return
    end
    local g = findGunDrop()
    if g then
        if not gunHighlight or gunHighlight.Parent ~= g then
            if gunHighlight then gunHighlight:Destroy() end
            gunHighlight = Instance.new("Highlight")
            gunHighlight.Name = "AdminPanelGunESP"
            gunHighlight.FillTransparency = 0.5
            gunHighlight.FillColor = Color3.fromRGB(128, 225, 0)
            gunHighlight.OutlineColor = Color3.fromRGB(0, 163, 0)
            gunHighlight.OutlineTransparency = 0
            gunHighlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            gunHighlight.Parent = g
        end
    elseif gunHighlight then
        gunHighlight:Destroy()
        gunHighlight = nil
    end
end
local function grabGunVertexStyle()
    local mc = LocalPlayer.Character
    local mr = mc and mc:FindFirstChild("HumanoidRootPart")
    if not mr then return end
    local g = findGunDrop()
    if not g then return end
    local part = getGunDropPart(g)
    if not part then return end

    if not part:FindFirstChildOfClass("TouchInterest") then
        pcall(function()
            local ti = Instance.new("TouchInterest")
            ti.Parent = part
        end)
    end

    pcall(firetouchinterest, mr, part, 0)
    pcall(firetouchinterest, part, mr, 0)
    task.wait(0.05)
    pcall(firetouchinterest, mr, part, 1)
    pcall(firetouchinterest, part, mr, 1)
end
connect(RunService.Heartbeat, function()
    if not AutoGrabConfig.enabled then return end
    local now = tick()
    if now - AutoGrabConfig.lastCheck < 0.1 then return end
    AutoGrabConfig.lastCheck = now
    pcall(grabGunVertexStyle)
end)

task.spawn(function()
    if not GetPlayerData then return end
    while true do
        local ok, data = pcall(function() return GetPlayerData:InvokeServer() end)
        if ok and typeof(data) == "table" then
            table.clear(RoleData)
            table.clear(DeadData)
            for _, info in pairs(data) do
                if typeof(info) == "table" and info.UserId then
                    RoleData[info.UserId] = info.Role
                    DeadData[info.UserId] = info.Dead == true
                end
            end
        end
        task.wait(0.15)
    end
end)

local function getCoinContainer()
    for _, m in ipairs(Workspace:GetChildren()) do
        if m:IsA("Model") and not string.find(string.lower(m.Name), "lobby") then
            local c = m:FindFirstChild("CoinContainer")
            if c then return c end
        end
    end
    return nil
end
local function isCoinAvailable(c)
    if not c.Name:find("Coin") then return false end
    if not c:FindFirstChild("TouchInterest") then return false end
    if c:GetAttribute("Collected") == true then return false end
    return true
end
local function getCoinPosition(c)
    if c:FindFirstChild("CoinVisual") then return c.CoinVisual.Position end
    return c.Position
end
local function findBestCoin(r, mode)
    local c = getCoinContainer()
    if not c then return nil end
    local mcc = findMurdererChar()
    local mroot = mcc and mcc:FindFirstChild("HumanoidRootPart")
    local mp = mroot and mroot.Position
    local best, bd, valid = nil, math.huge, {}
    for _, co in ipairs(c:GetChildren()) do
        if isCoinAvailable(co) then
            local pos = getCoinPosition(co)
            local d = (r.Position - pos).Magnitude
            if not (mp and (pos - mp).Magnitude < 25) and d <= 50 then
                table.insert(valid, co)
                if d < bd then
                    bd = d
                    best = co
                end
            end
        end
    end
    if mode == "Randomize" then
        return #valid > 0 and valid[math.random(1, #valid)] or nil
    end
    return best
end
local function fireCoinTouch(c)
    if not c then return end
    local t = c:FindFirstChild("TouchInterest")
    if not t then return end
    local mc = LocalPlayer.Character
    local mr = mc and mc:FindFirstChild("HumanoidRootPart")
    if not mr then return end
    pcall(function()
        local h = t.Parent
        if h and h:IsA("BasePart") then
            firetouchinterest(mr, h, 0)
            firetouchinterest(mr, h, 1)
        end
    end)
end
local function safeModeFarmCoin(c, r)
    if not c or not r then return end
    local cp = getCoinPosition(c)
    local ucf = CFrame.new(cp + Vector3.new(0, -3, 0))
    local oc = r.CFrame
    r.CFrame = ucf
    fireCoinTouch(c)
    task.wait()
    r.CFrame = oc
end
local function tweenToCoin(c, r)
    local tp = getCoinPosition(c)
    local d = (r.Position - tp).Magnitude
    if d > 200 then
        r.CFrame = CFrame.new(tp + Vector3.new(0, 10, 0))
        task.wait(2)
    end
    local tcf = CFrame.new(tp + Vector3.new(0, 1.5, 0))
    if AutoFarmConfig.currentTween then AutoFarmConfig.currentTween:Cancel() end
    r.AssemblyLinearVelocity = Vector3.zero
    r.AssemblyAngularVelocity = Vector3.zero
    local td = math.clamp(d / 21, 0.15, 5)
    local mv = TweenService:Create(r, TweenInfo.new(td, Enum.EasingStyle.Linear), { CFrame = tcf })
    AutoFarmConfig.currentTween = mv
    mv:Play()
    mv.Completed:Connect(function() AutoFarmConfig.currentTween = nil end)
end
local function autoFarmStep()
    local mc = LocalPlayer.Character
    if not mc then return end
    local mr = mc:FindFirstChild("HumanoidRootPart")
    if not mr or AutoFarmConfig.currentTween then return end
    local c = findBestCoin(mr, AutoFarmConfig.mode)
    if not c or AutoFarmConfig.lastCoin == c then return end
    AutoFarmConfig.lastCoin = c
    local tp = getCoinPosition(c)
    local d = (mr.Position - tp).Magnitude
    if d > 80 then
        mr.CFrame = CFrame.new(tp + Vector3.new(0, 4, 0))
        task.wait(0.15)
    end
    pcall(safeModeFarmCoin, c, mr)
end

connect(RunService.Stepped, function()
    if not AntiFlingConfig.enabled then return end
    for _, p in ipairs(PlayersService:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            for _, pt in ipairs(p.Character:GetDescendants()) do
                if pt:IsA("BasePart") and pt.CanCollide then
                    pt.CanCollide = false
                end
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

local HitsoundConfig = {
    Enabled = true,
    Volume = 2,
    Selected = "Neverlose",
    Sounds = {
        ["Argo 2"] = "132463144859699",
        ["Argo 1"] = "102651850556408",
        ["Shatter"] = "17405655409",
        ["Minecraft Bow"] = "135478009117226",
        ["Pick"] = "1347140027",
        ["Original"] = "7269900245",
        ["Neverlose"] = "6534948092",
    },
}

local function playHitsound()
    if not HitsoundConfig.Enabled then return end
    local id = HitsoundConfig.Sounds[HitsoundConfig.Selected]
    if not id then return end
    local s = Instance.new("Sound")
    s.SoundId = "rbxassetid://" .. id
    s.Volume = HitsoundConfig.Volume
    s.PlayOnRemove = false
    s.Parent = SoundService
    s:Play()
    s.Ended:Once(function()
        s:Destroy()
    end)
    task.delay(5, function()
        if s and s.Parent then s:Destroy() end
    end)
end

local function isMurderHit(hit)
    if not hit then return false end
    local model = hit:FindFirstAncestorOfClass("Model")
    if not model then return false end
    local plr = PlayersService:GetPlayerFromCharacter(model)
    if plr and plr ~= LocalPlayer then
        local role = RoleData[plr.UserId]
        return role == "Murderer" or role == "Murder"
    end
    if hit.Parent and hit.Parent:FindFirstChildOfClass("Humanoid") then
        local plr2 = PlayersService:GetPlayerFromCharacter(hit.Parent)
        if plr2 and plr2 ~= LocalPlayer then
            local role = RoleData[plr2.UserId]
            return role == "Murderer" or role == "Murder"
        end
    end
    return false
end

local function isLocalGunHandle(handle)
    if not handle then return false end
    local char = LocalPlayer.Character
    if not char then return false end
    local gun = char:FindFirstChild("Gun")
    if gun and handle:IsDescendantOf(gun) then return true end
    local wChar = Workspace:FindFirstChild(LocalPlayer.Name)
    if wChar and handle:IsDescendantOf(wChar) then return true end
    return false
end

task.spawn(function()
    local path = ReplicatedStorage:FindFirstChild("ClientServices")
    path = path and path:FindFirstChild("WeaponService")
    local gunFired = path and path:FindFirstChild("GunFired")
    if not gunFired then
        gunFired = ReplicatedStorage:FindFirstChild("GunFired", true)
    end
    if not gunFired then
        warn("[Hitsound] GunFired not found")
        return
    end

    connect(gunFired.OnClientEvent, function(handle, a, b, hit)
        if not isLocalGunHandle(handle) then return end
        if not isMurderHit(hit) then return end
        playHitsound()
    end)
end)

local SheriffGroup = Tabs.Main:AddLeftGroupbox("Sheriff")
SheriffGroup:AddToggle("SilentAim_Enabled", {
    Text = "Silent Aim", Default = false,
    Callback = function(v) CombatConfig.SilentAim = v setSilentAim(v) end,
})
SheriffGroup:AddToggle("WallBang_Enabled", {
    Text = "Wall Bang", Default = false,
    Callback = function(v) CombatConfig.WallBang = v setWallBang(v) end,
})
SheriffGroup:AddToggle("FaceTarget_Enabled", {
    Text = "Face Target", Default = false,
    Callback = function(v) CombatConfig.FaceTarget = v end,
})

local FovGroup = Tabs.Main:AddRightGroupbox("FOV")
FovGroup:AddToggle("FOV_Enabled", {
    Text = "Enable FOV Circle", Default = false,
    Callback = function(v) FovConfig.on = v updateFOVCircle() end,
})
FovGroup:AddToggle("FOV_NoLimit", {
    Text = "No FOV Limit", Default = false,
    Callback = function(v)
        CombatConfig.NoFovLimit = v
        CombatHook.useFov = not v
        updateFOVCircle()
    end,
})
FovGroup:AddSlider("FOV_Size", {
    Text = "FOV Size", Default = 220, Min = 10, Max = 1500, Rounding = 0,
    Callback = function(v)
        FovConfig.size = v >= 1500 and 2000 or v
        CombatHook.fovRadius = FovConfig.size
        updateFOVCircle()
    end,
})
FovGroup:AddDropdown("FOV_Style", {
    Text = "FOV Style", Default = "Dashed",
    Values = { "Glow", "Gradient", "Dashed", "Classic" },
    Callback = function(v) FovConfig.style = v updateFOVCircle() end,
})
FovGroup:AddSlider("FOV_Transparency", {
    Text = "FOV Transparency", Default = 5, Min = 0, Max = 100, Rounding = 0,
    Callback = function(v) FovConfig.tr = v updateFOVCircle() end,
})
FovGroup:AddSlider("FOV_FillStrength", {
    Text = "FOV Fill Strength", Default = 15, Min = 0, Max = 100, Rounding = 0,
    Callback = function(v) FovConfig.fa = v updateFOVCircle() end,
})
FovGroup:AddToggle("FOV_Filled", {
    Text = "FOV Filled", Default = true,
    Callback = function(v) FovConfig.fill = v updateFOVCircle() end,
})
FovGroup:AddToggle("FOV_Animation", {
    Text = "FOV Animation", Default = true,
    Callback = function(v) FovConfig.anim = v end,
})
FovGroup:AddToggle("FOV_RespectInAim", {
    Text = "Require FOV", Default = true,
    Callback = function(v)
        if not CombatConfig.NoFovLimit then CombatHook.useFov = v end
    end,
})

local MainUtility = Tabs.Main:AddRightGroupbox("Utility")
MainUtility:AddToggle("AutoGrabGun_Enabled", {
    Text = "Auto Grab Gun", Default = false,
    Callback = function(v) AutoGrabConfig.enabled = v end,
})
MainUtility:AddToggle("AntiFling_Enabled", {
    Text = "Anti-Fling", Default = false,
    Callback = function(v) AntiFlingConfig.enabled = v end,
})

local MurdererLeft = Tabs.Main:AddLeftGroupbox("Murderer")
MurdererLeft:AddToggle("KillAll_Enabled", {
    Text = "Auto Kill All", Default = false,
    Callback = function(v) KillAllConfig.enabled = v end,
})
MurdererLeft:AddButton({ Text = "Kill All (Button)", Func = function() pcall(killAllFast) end })

MurdererLeft:AddToggle("Hitsound_On", {
    Text = "Hitsounds Enabled",
    Default = true,
    Callback = function(v) HitsoundConfig.Enabled = v end,
})
MurdererLeft:AddDropdown("Hitsound_Sound", {
    Text = "Sound",
    Default = "Neverlose",
    Values = { "Argo 2", "Argo 1", "Shatter", "Minecraft Bow", "Pick", "Original", "Neverlose" },
    Callback = function(v) HitsoundConfig.Selected = v end,
})
MurdererLeft:AddSlider("Hitsound_Vol", {
    Text = "Hitsound Volume",
    Default = 2,
    Min = 0.1,
    Max = 5,
    Rounding = 1,
    Callback = function(v) HitsoundConfig.Volume = v end,
})
MurdererLeft:AddButton({
    Text = "Preview Hitsound",
    Func = function() playHitsound() end,
})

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
    end,
})
RageLeft:AddToggle("RageBot_Spectate", {
    Text = "Spectate Murder", Default = false,
    Callback = function(v)
        RageBotConfig.spectate = v
        updateRageSpectate()
    end,
})

local RageRight = Tabs["Rage Bot"]:AddRightGroupbox("Info")
RageRight:AddButton({
    Text = "Force Equip Gun",
    Func = function()
        local g = findAnyGunTool()
        local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if g and h and g.Parent == LocalPlayer.Backpack then
            h:EquipTool(g)
        end
    end,
})

local SpeedBox = Tabs.Misc:AddLeftGroupbox("CFrame Speed")
SpeedBox:AddToggle("MiscSpeed_On", {
    Text = "Enabled", Default = false,
    Callback = function(v) MiscConfig.CFrameSpeed.Enabled = v end,
})
SpeedBox:AddSlider("MiscSpeed_Amt", {
    Text = "Speed", Default = 16, Min = 0, Max = 22, Rounding = 1,
    Callback = function(v) MiscConfig.CFrameSpeed.Amount = v end,
})

local DesyncBox = Tabs.Misc:AddRightGroupbox("CFrame Desync")
DesyncBox:AddToggle("MiscDesync_On", {
    Text = "Enabled",
    Default = false,
    Callback = function(v)
        MiscConfig.CFrameDesync.Enabled = v
        if v then
            applyDesyncOffsets()
            MiscConfig.CFrameDesync.SpinEnabled = true
            MiscConfig.CFrameDesync.SpoofVelocity = true
        else
            HideClone()
            DesyncState.SpinAngle = 0
        end
    end,
})
DesyncBox:AddToggle("MiscDesync_Vis", {
    Text = "Visualize Clone", Default = false,
    Callback = function(v)
        MiscConfig.CFrameDesync.Visualize = v
        if not v then HideClone() end
    end,
})
DesyncBox:AddSlider("MiscDesync_Trans", {
    Text = "Clone Transparency", Default = 0.4, Min = 0, Max = 1, Rounding = 2,
    Callback = function(v) MiscConfig.CFrameDesync.Transparency = v end,
})

local ESPGroup = Tabs.ESP:AddLeftGroupbox("ESP")
ESPGroup:AddToggle("ESP_Enabled", { Text = "Enable ESP", Default = false, Callback = function(v) ESPConfig.Enabled = v end })
ESPGroup:AddToggle("ESP_Box", { Text = "Box", Default = false, Callback = function(v) ESPConfig.ShowBox = v end })
ESPGroup:AddToggle("ESP_Fill", { Text = "Fill", Default = true, Callback = function(v) ESPConfig.ShowFill = v end })
ESPGroup:AddToggle("ESP_Name", { Text = "Name + Role", Default = true, Callback = function(v) ESPConfig.ShowName = v end })
ESPGroup:AddToggle("ESP_Distance", { Text = "Distance", Default = true, Callback = function(v) ESPConfig.ShowDistance = v end })
ESPGroup:AddToggle("ESP_Skeleton", { Text = "Stickman", Default = true, Callback = function(v) ESPConfig.ShowSkeleton = v end })
ESPGroup:AddToggle("ESP_GunDrop", { Text = "Gun Drop ESP", Default = true, Callback = function(v) ESPConfig.GunDropESP = v end })
ESPGroup:AddSlider("ESP_FillTransparency", {
    Text = "Fill Transparency", Default = 0.65, Min = 0, Max = 1, Rounding = 2,
    Callback = function(v) ESPConfig.FillTransparency = v end,
})
ESPGroup:AddSlider("ESP_MaxDistance", {
    Text = "Max Distance", Default = 10000, Min = 100, Max = 10000, Rounding = 0,
    Callback = function(v) ESPConfig.MaxDistance = v >= 10000 and math.huge or v end,
})


local MenuGroup = Tabs["UI Settings"]:AddLeftGroupbox("Menu")
MenuGroup:AddToggle("KeybindMenuOpen", {
    Default = Library.KeybindFrame.Visible, Text = "Open Keybind Menu",
    Callback = function(v) Library.KeybindFrame.Visible = v end,
})
MenuGroup:AddToggle("ShowCustomCursor", {
    Text = "Custom Cursor", Default = true,
    Callback = function(v) Library.ShowCustomCursor = v end,
})
MenuGroup:AddDivider()
MenuGroup:AddLabel("Menu bind"):AddKeyPicker("MenuKeybind", {
    Default = "RightShift", NoUI = true, Text = "Menu keybind",
})
MenuGroup:AddButton("Unload", function()
    HideClone()
    pcall(function() DesyncClone:Destroy() end)
    Library:Unload()
end)
Library.ToggleKeybind = Options.MenuKeybind

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind" })
ThemeManager:SetFolder("MyScriptHub")
SaveManager:SetFolder("MyScriptHub/specific-game")
SaveManager:BuildConfigSection(Tabs["UI Settings"])
ThemeManager:ApplyToTab(Tabs["UI Settings"])
SaveManager:LoadAutoloadConfig()




