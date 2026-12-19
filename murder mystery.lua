-- Updated RNDM Farm + configurable ESP shader colors
local function getService(name)
	local okSvc, svc = pcall(function()
		return game:GetService(name)
	end)
	if not okSvc or not svc then
		return nil
	end
	if type(cloneref) == "function" then
		local okRef, ref = pcall(cloneref, svc)
		if okRef and ref then
			return ref
		end
	end
	return svc
end

local Players = getService("Players")
local RunService = getService("RunService")
local UserInputService = getService("UserInputService")
local SoundService = getService("SoundService")

local env = (type(getgenv) == "function" and getgenv()) or getfenv()
if env.rndm_recode_ui and type(env.rndm_recode_ui.unload) == "function" then
	pcall(function()
		env.rndm_recode_ui:unload()
	end)
end

local url = "https://raw.githubusercontent.com/500goon/another-gui/refs/heads/main/theguiv2"
local okHttp, source = pcall(function()
	return game:HttpGet(url)
end)
if not okHttp or type(source) ~= "string" or #source == 0 then
	warn("[rndm] HttpGet failed:", tostring(source))
	return
end
local loader, loadErr = loadstring(source)
if type(loader) ~= "function" then
	warn("[rndm] loadstring failed:", tostring(loadErr))
	return
end
local okRun, ui = pcall(loader)
if not okRun or type(ui) ~= "table" then
	warn("[rndm] UI execution failed:", tostring(ui))
	return
end
env.rndm_recode_ui = ui
ui.dir = "rndm.recode"

local okWin, window = pcall(function()
	return ui:window({
		size = UDim2.fromOffset(640, 580),
		side = 158,
		bind = "Insert",
	})
end)
if not okWin or not window then
	warn("[rndm] ui:window failed:", tostring(window))
	return
end

-- Quiet notify (no spam on color / minor settings)
local function notify(text, life)
	if type(ui.notify) == "function" then
		pcall(function()
			ui:notify({ title = "rndm.recode", text = tostring(text), icon = "info", life = life or 3 })
		end)
	end
end

-- Linoria-compatible shims so existing controls keep working
getgenv().Options = getgenv().Options or {}
getgenv().Toggles = getgenv().Toggles or {}
local Options = getgenv().Options
local Toggles = getgenv().Toggles

local Library = {
	Unloaded = false,
	ShowToggleFrameInKeybinds = true,
	ShowCustomCursor = true,
	NotifySide = "Left",
}
function Library:Notify(msg, duration)
	-- suppress noisy color / theme style spam
	local s = string.lower(tostring(msg or ""))
	if s:find("color") or s:find("theme") or s:find("reapplied") then
		return
	end
	notify(msg, duration or 3)
end
function Library:CreateWindow(_opts)
	return window
end

local function ensureToggle(flag, default)
	local t = Toggles[flag]
	if not t then
		t = { Value = default }
		Toggles[flag] = t
	end
	if t.Value == nil then t.Value = default end
	function t:SetValue(v)
		self.Value = v
	end
	return t
end

local function ensureOption(flag, default)
	local o = Options[flag]
	if not o then
		o = { Value = default }
		Options[flag] = o
	end
	if o.Value == nil then o.Value = default end
	function o:SetValue(v)
		self.Value = v
	end
	function o:SetValues(list)
		self.Values = list
	end
	return o
end

local _sideFlip = {}
local function nextSide(tabKey)
	_sideFlip[tabKey] = not _sideFlip[tabKey]
	return _sideFlip[tabKey] and "left" or "right"
end

local function makeGroupbox(tabObj, tabKey, name, side)
	local sec = tabObj:section({ name = name, side = side or nextSide(tabKey) })
	local group = { _sec = sec, _tabKey = tabKey }

	function group:AddToggle(flag, opts)
		opts = opts or {}
		local def = opts.Default
		if def == nil then def = false end
		local cb = opts.Callback
		local t = ensureToggle(flag, def)
		t.Value = def
		function t:SetValue(v)
			self.Value = v
			if cb then pcall(cb, v) end
		end
		if type(sec.toggle) == "function" then
			sec:toggle({
				name = opts.Text or flag,
				flag = flag,
				default = def,
				callback = function(v)
					t.Value = v
					if cb then pcall(cb, v) end
				end,
			})
		end
		return t
	end

	function group:AddSlider(flag, opts)
		opts = opts or {}
		local def = opts.Default or 0
		local cb = opts.Callback
		local o = ensureOption(flag, def)
		o.Value = def
		function o:SetValue(v)
			self.Value = v
			if cb then pcall(cb, v) end
		end
		if type(sec.slider) == "function" then
			sec:slider({
				name = opts.Text or flag,
				flag = flag,
				min = opts.Min or 0,
				max = opts.Max or 100,
				step = (opts.Rounding and opts.Rounding > 0) and (1 / (10 ^ opts.Rounding)) or 1,
				suffix = opts.Suffix or "",
				default = def,
				callback = function(v)
					o.Value = v
					if cb then pcall(cb, v) end
				end,
			})
		end
		return o
	end

	function group:AddDropdown(flag, opts)
		opts = opts or {}
		local values = opts.Values or {}
		local def = opts.Default
		if type(def) == "number" then
			def = values[def] or values[1]
		end
		def = def or values[1] or ""
		local cb = opts.Callback
		local o = ensureOption(flag, def)
		o.Value = def
		o.Values = values
		function o:SetValue(v)
			self.Value = v
			if cb then pcall(cb, v) end
		end
		function o:SetValues(list)
			self.Values = list or {}
		end
		if type(sec.dropdown) == "function" then
			sec:dropdown({
				name = opts.Text or flag,
				flag = flag,
				list = values,
				default = def,
				callback = function(v)
					o.Value = v
					if cb then pcall(cb, v) end
				end,
			})
		end
		return o
	end

	function group:AddButton(opts)
		opts = opts or {}
		if type(sec.button) == "function" then
			sec:button({
				name = opts.Text or "Button",
				icon = opts.Icon,
				callback = function()
					if opts.Func then pcall(opts.Func) end
				end,
			})
		end
		-- chained :AddButton support
		local chain = {}
		function chain:AddButton(opts2)
			group:AddButton(opts2)
			return chain
		end
		return chain
	end

	function group:AddLabel(text)
		if type(sec.label) == "function" then
			sec:label({ name = tostring(text or ""), wrap = true })
		end
		local chain = {}
		function chain:AddColorPicker(flag, opts)
			opts = opts or {}
			local def = opts.Default or Color3.fromRGB(255, 255, 255)
			local cb = opts.Callback
			local o = ensureOption(flag, def)
			o.Value = def
			function o:SetValue(v)
				self.Value = v
				if cb then pcall(cb, v) end
			end
			if type(sec.color) == "function" then
				sec:color({
					name = opts.Title or flag,
					flag = flag,
					default = def,
					callback = function(col)
						o.Value = col
						if cb then pcall(cb, col) end
						-- intentionally no notify on color change
					end,
				})
			end
			return o
		end
		return chain
	end

	function group:AddDependencyBox()
		-- new UI has no dep box; return same group so controls still add
		return group
	end

	return group
end

local Tabs = {}
local function addTab(name, icon, tip)
	local tabObj = window:tab({ name = name, icon = icon or "circle", tip = tip or name })
	local proxy = { _tab = tabObj, _key = name }
	function proxy:AddLeftGroupbox(title)
		return makeGroupbox(tabObj, name, title, "left")
	end
	function proxy:AddRightGroupbox(title)
		return makeGroupbox(tabObj, name, title, "right")
	end
	Tabs[name] = proxy
	return proxy
end

addTab("Main", "crosshair", "combat")
addTab("Rage Bot", "zap", "rage")
addTab("ESP", "eye", "esp")
addTab("Visuals", "palette", "visuals")
addTab("Misc", "wrench", "misc")
addTab("Farm", "circle", "experimental")
addTab("UI Settings", "settings", "menu")

-- hide the library's built-in watermark (the green/blue "r" bar)
pcall(function()
	if type(ui.setwatermark) == "function" then
		ui:setwatermark(false)
	end
end)

-- Live character + ESP style preview on ESP tab
local function findSectionHost(sec)
	if typeof(sec) == "Instance" and sec:IsA("GuiObject") then
		return sec
	end
	if type(sec) == "table" then
		for _, k in ipairs({ "frame", "Frame", "content", "Content", "holder", "Holder", "body", "Body", "container", "Container", "canvas", "Canvas" }) do
			if typeof(sec[k]) == "Instance" and sec[k]:IsA("GuiObject") then
				return sec[k]
			end
		end
		for _, v in pairs(sec) do
			if typeof(v) == "Instance" and v:IsA("GuiObject") then
				return v
			end
		end
	end
	return nil
end

local function mountLiveRigPreview(sec, esp)
	local host = findSectionHost(sec)
	if not host then return end
	local rigState = { distance = 6, yaw = 0, pitch = 0, dragging = false, lastPointer = nil }
	local vp = Instance.new("ViewportFrame")
	vp.Name = "LiveRigViewport"
	vp.Size = UDim2.new(1, 0, 0, 210)
	vp.BackgroundColor3 = Color3.fromRGB(16, 18, 23)
	vp.BackgroundTransparency = 0.2
	vp.BorderSizePixel = 0
	vp.Parent = host
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = vp
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(42, 46, 56)
	stroke.Thickness = 1
	stroke.Parent = vp
	local cam = Instance.new("Camera")
	cam.FieldOfView = 70
	vp.CurrentCamera = cam
	cam.Parent = vp
	local currentRig, currentSourceChar, partMap = nil, nil, {}
	local partsByName = {}

	-- ESP preview overlay (mirrors the real ESP drawing, driven by the ESP toggles)
	local overlay = Instance.new("Frame")
	overlay.Name = "EspOverlay"
	overlay.BackgroundTransparency = 1
	overlay.BorderSizePixel = 0
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.ClipsDescendants = true
	overlay.ZIndex = 5
	overlay.Parent = vp
	local function newGui(class, props, parent)
		local o = Instance.new(class)
		for k, v in pairs(props) do o[k] = v end
		o.Parent = parent
		return o
	end
	local pvFill = newGui("Frame", { BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.65, ZIndex = 6, Visible = false }, overlay)
	local pvBoxOutline = newGui("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 7, Visible = false }, overlay)
	local pvBoxOutlineStroke = newGui("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pvBoxOutline)
	local pvBox = newGui("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 8, Visible = false }, overlay)
	local pvBoxStroke = newGui("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pvBox)
	local pvName = newGui("TextLabel", {
		BackgroundTransparency = 1, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.XY,
		AnchorPoint = Vector2.new(0.5, 1), TextSize = 9, Font = Enum.Font.GothamBold, ZIndex = 10, Visible = false,
	}, overlay)
	newGui("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, pvName)
	local pvDist = newGui("TextLabel", {
		BackgroundTransparency = 1, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.XY,
		AnchorPoint = Vector2.new(0.5, 0), TextSize = 9, Font = Enum.Font.Gotham,
		TextColor3 = Color3.fromRGB(200, 200, 200), ZIndex = 10, Visible = false,
	}, overlay)
	newGui("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, pvDist)
	local pvBones = {}
	for i = 1, 15 do
		pvBones[i] = newGui("Frame", {
			BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 9, Visible = false,
		}, overlay)
	end
	local PV_R15_BONES = {
		{"Head","UpperTorso"},{"UpperTorso","LowerTorso"},
		{"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},
		{"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},
		{"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},
		{"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"},
	}
	local PV_R6_BONES = {
		{"Head","Torso"},{"Torso","Left Arm"},{"Torso","Right Arm"},{"Torso","Left Leg"},{"Torso","Right Leg"},
	}
	-- pure pinhole projection into viewport pixels (camera looks down -Z, vertical FOV in degrees)
	local function previewProject(point)
		local size = vp.AbsoluteSize
		if size.X < 1 or size.Y < 1 then return nil end
		local rel = cam.CFrame:PointToObjectSpace(point)
		local depth = -rel.Z
		if depth <= 0.05 then return nil end
		local k = (size.Y / 2) / (depth * math.tan(math.rad(cam.FieldOfView) / 2))
		return Vector2.new(size.X / 2 + rel.X * k, size.Y / 2 - rel.Y * k)
	end
	local function hidePreviewEsp()
		pvFill.Visible = false
		pvBoxOutline.Visible = false
		pvBox.Visible = false
		pvName.Visible = false
		pvDist.Visible = false
		for i = 1, 15 do pvBones[i].Visible = false end
	end
	local function updatePreviewEsp()
		local cfg = esp and esp.config
		if not cfg or not currentRig or not currentRig.Parent then return hidePreviewEsp() end
		local root = partsByName.HumanoidRootPart or currentRig.PrimaryPart
		if not root then return hidePreviewEsp() end
		local up = cam.CFrame.UpVector
		local top = previewProject(root.Position + up * 2.6)
		local bottom = previewProject(root.Position - up * 3.4)
		if not top or not bottom then return hidePreviewEsp() end
		local hh = math.max(12, math.floor(math.abs(bottom.Y - top.Y)))
		local ww = math.max(10, math.floor(hh * 0.55))
		local x1 = math.floor(top.X - ww / 2)
		local y1 = math.floor(top.Y)
		local y2 = y1 + hh
		local cx = math.floor((x1 + x1 + ww) / 2)
		local role = esp.role() or "Innocent"
		local col = esp.colors[role] or esp.colors.Innocent or Color3.fromRGB(70, 255, 110)
		pvBox.Visible = cfg.ShowBox
		pvBoxOutline.Visible = cfg.ShowBox
		if cfg.ShowBox then
			pvBox.Position = UDim2.fromOffset(x1, y1)
			pvBox.Size = UDim2.fromOffset(ww, hh)
			pvBoxOutline.Position = pvBox.Position
			pvBoxOutline.Size = pvBox.Size
			pvBoxStroke.Color = col
			pvBoxStroke.Thickness = cfg.BoxThickness
			pvBoxOutlineStroke.Thickness = cfg.BoxThickness + 1.8
		end
		pvFill.Visible = cfg.ShowFill
		if cfg.ShowFill then
			pvFill.Position = UDim2.fromOffset(x1, y1)
			pvFill.Size = UDim2.fromOffset(ww, hh)
			pvFill.BackgroundColor3 = col
			pvFill.BackgroundTransparency = cfg.FillTransparency
		end
		pvName.Visible = cfg.ShowName
		if cfg.ShowName then
			local plr = Players and Players.LocalPlayer
			pvName.Text = (plr and plr.DisplayName or "Player") .. " [" .. role .. "]"
			pvName.TextColor3 = col
			pvName.TextSize = cfg.TextSize
			pvName.Position = UDim2.fromOffset(cx, y1 - 2)
		end
		pvDist.Visible = cfg.ShowDistance
		if cfg.ShowDistance then
			pvDist.Text = "[" .. math.floor(rigState.distance + 0.5) .. "]"
			pvDist.TextSize = cfg.TextSize
			pvDist.Position = UDim2.fromOffset(cx, y2 + 1)
		end
		local pairsList = partsByName.UpperTorso and PV_R15_BONES or PV_R6_BONES
		for i = 1, 15 do
			local line = pvBones[i]
			local pr = pairsList[i]
			local drawn = false
			if cfg.ShowSkeleton and pr then
				local a, b = partsByName[pr[1]], partsByName[pr[2]]
				if a and b then
					local pa, pb = previewProject(a.Position), previewProject(b.Position)
					if pa and pb then
						local d = pb - pa
						line.Position = UDim2.fromOffset((pa.X + pb.X) / 2, (pa.Y + pb.Y) / 2)
						line.Size = UDim2.fromOffset(d.Magnitude, cfg.SkeletonThickness)
						line.Rotation = math.deg(math.atan2(d.Y, d.X))
						line.BackgroundColor3 = col
						drawn = true
					end
				end
			end
			line.Visible = drawn
		end
	end
	local function buildPartMap(srcChar, dstRig)
		table.clear(partMap)
		if not srcChar or not dstRig then return end
		for _, dPart in ipairs(dstRig:GetDescendants()) do
			if dPart:IsA("BasePart") then
				local sPart = srcChar:FindFirstChild(dPart.Name, true)
				if sPart and sPart:IsA("BasePart") then
					partMap[dPart] = sPart
				end
			end
		end
	end
	local function buildRig()
		for _, child in ipairs(vp:GetChildren()) do
			if child ~= cam and child ~= overlay and not child:IsA("UICorner") and not child:IsA("UIStroke") then
				child:Destroy()
			end
		end
		currentRig = nil
		table.clear(partMap)
		table.clear(partsByName)
		local plr = Players and Players.LocalPlayer
		local char = plr and plr.Character
		currentSourceChar = char
		if not char then return end
		char.Archivable = true
		local cloneModel = char:Clone()
		char.Archivable = false
		if not cloneModel then return end
		local hum = cloneModel:FindFirstChildOfClass("Humanoid")
		if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
		for _, desc in ipairs(cloneModel:GetDescendants()) do
			if desc:IsA("BaseScript") or desc:IsA("Sound") or desc:IsA("Animator") then
				desc:Destroy()
			elseif desc:IsA("BasePart") then
				desc.Anchored = true
				desc.CanCollide = false
			end
		end
		cloneModel.Parent = vp
		currentRig = cloneModel
		for _, desc in ipairs(cloneModel:GetDescendants()) do
			if desc:IsA("BasePart") and not partsByName[desc.Name] then
				partsByName[desc.Name] = desc
			end
		end
		buildPartMap(char, cloneModel)
	end
	local function syncLiveFrame()
		if not currentRig or not currentRig.Parent then return end
		local plr = Players and Players.LocalPlayer
		local srcChar = plr and plr.Character
		if srcChar ~= currentSourceChar then
			buildRig()
			srcChar = currentSourceChar
		end
		local dstRoot = currentRig:FindFirstChild("HumanoidRootPart") or currentRig.PrimaryPart or currentRig:FindFirstChildWhichIsA("BasePart")
		local srcRoot = srcChar and (srcChar:FindFirstChild("HumanoidRootPart") or srcChar.PrimaryPart or srcChar:FindFirstChildWhichIsA("BasePart"))
		if not dstRoot then return end
		local facingRot = CFrame.Angles(math.rad(rigState.pitch), math.rad(rigState.yaw + 180 + 16), 0)
		-- always-live: always mirror the real character, no idle mode
		if srcRoot then
			local srcRootCF = srcRoot.CFrame
			local targetRootCF = CFrame.new(srcRootCF.Position) * facingRot
			dstRoot.CFrame = targetRootCF
			for dPart, sPart in pairs(partMap) do
				if dPart ~= dstRoot and dPart.Parent and sPart.Parent then
					local rel = srcRootCF:ToObjectSpace(sPart.CFrame)
					dPart.CFrame = targetRootCF:ToWorldSpace(rel)
				end
			end
		else
			dstRoot.CFrame = CFrame.new(dstRoot.Position) * facingRot
		end
		local focus = dstRoot.Position + Vector3.new(0, 0.15, 0)
		local eye = dstRoot.Position + Vector3.new(0, 0.25, rigState.distance)
		cam.CFrame = CFrame.lookAt(eye, focus)
		updatePreviewEsp()
	end
	if UserInputService then
		vp.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				rigState.dragging = true
				rigState.lastPointer = input.Position
			end
		end)
		vp.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				rigState.dragging = false
				rigState.lastPointer = nil
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if not rigState.dragging or not rigState.lastPointer then return end
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				local delta = input.Position - rigState.lastPointer
				rigState.lastPointer = input.Position
				rigState.yaw = (rigState.yaw + delta.X * 0.45) % 360
				rigState.pitch = math.clamp(rigState.pitch - delta.Y * 0.35, -40, 40)
				syncLiveFrame()
			end
		end)
	end
	-- always live, no mode/distance controls: preview just mirrors you + your ESP settings
	buildRig()
	syncLiveFrame()
	if Players and Players.LocalPlayer then
		Players.LocalPlayer.CharacterAdded:Connect(function()
			task.wait(0.25)
			buildRig()
		end)
	end
	if RunService then
		RunService.RenderStepped:Connect(function()
			if not vp.Parent then return end
			syncLiveFrame()
		end)
	end
end

-- Mount preview on ESP tab (right section)
-- PreviewESP is wired up further down once ESPConfig / RoleColors / getLocalRole exist;
-- the preview reads it every frame so it always reflects your live ESP settings.
local PreviewESP = { config = nil, colors = nil, role = function() return nil end }
pcall(function()
	local previewSec = Tabs.ESP._tab:section({ name = "character preview", side = "right" })
	mountLiveRigPreview(previewSec, PreviewESP)
end)

-- UI Settings: configs + menu key (no Linoria ThemeManager)
pcall(function()
	local menuSec = Tabs["UI Settings"]._tab:section({ name = "menu", side = "right" })
	if type(menuSec.keybind) == "function" then
		menuSec:keybind({
			name = "menu key",
			flag = "rndm.menu_key",
			default = "Insert",
			callback = function(keyName)
				if type(window.setbind) == "function" then
					pcall(function() window:setbind(keyName) end)
				end
			end,
		})
	end
	if type(menuSec.toggle) == "function" then
		menuSec:toggle({
			name = "notifications",
			flag = "rndm.notifications",
			default = true,
			callback = function(enabled)
				if type(ui.setnotices) == "function" then
					pcall(function() ui:setnotices(enabled) end)
				end
			end,
		})
	end
	if type(Tabs["UI Settings"]._tab.configs) == "function" then
		Tabs["UI Settings"]._tab:configs({ name = "configs", side = "left" })
	end
end)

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
    ShaderEnabled = true,
    ShaderTop = Color3.fromRGB(120, 120, 130),
    ShaderBottom = Color3.fromRGB(135, 75, 225),
    SkeletonColor = Color3.fromRGB(245, 245, 245),
}
-- live-wire the ESP tab's character preview to the real ESP config/colors now that they exist
PreviewESP.config = ESPConfig
PreviewESP.colors = RoleColors
PreviewESP.role = function() return "Innocent" end -- preview rig has no real role; show the Innocent look
local FovConfig = {
    on = false, size = 220,
    r = 10, g = 0, b = 191, lr = 0, lg = 0, lb = 0,
    style = "Dashed", tr = 5, fa = 15, fill = true, anim = true,
}
local AutoFarmConfig = { enabled = false, mode = "Nearest", currentTween = nil, lastCoin = nil, SafeMode = false }
local AutoGrabConfig = { enabled = false, grabSafeRadius = 10, lastCheck = 0 }
local AntiFlingConfig = { enabled = false }
local NoclipConfig = { enabled = false }
local AntiAFKConfig = { enabled = true }
local KillAllConfig = { enabled = false }
local RageBotConfig = { enabled = false, lastFire = 0, spectate = false, alwaysSpectate = false, fireRate = 1.0 }
local AnimConfig = { Current = "Default", Reapply = true }

local DESYNC_OFFSET = 900000
local SPIN_DEG = 0.7

-- Shared movement-speed normalization for Misc speed and Auto Farm.
-- This does not use desync spoofing or anti-cheat evasion.
local MOVEMENT_SPEED_MAX = 25
local function getMovementSpeed(value, fallback)
    return math.clamp(tonumber(value) or fallback or 22, 0, MOVEMENT_SPEED_MAX)
end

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

-- Mute gun sounds: 3 separate pick-able categories instead of one blanket toggle
local MuteConfig = {
    shoot = true,   -- firing sounds
    kill = true,    -- kill / hit / stab / knife sounds
    reload = true,  -- reload sounds (e.g. Gun.Handle.Reload)
    names = {
        shoot = { Gunshot = true, Shoot = true, Fire = true },
        kill = { GunKill = true, Kill = true, Stab = true, Knife = true, Hit = true },
        reload = { Reload = true },
    },
}
local function muteCategoryFor(s)
    local n = s.Name
    local nl = n:lower()
    if MuteConfig.names.shoot[n] or nl:find("gunshot") or nl:find("shoot") or (nl:find("fire") and not nl:find("fireplace")) then
        return "shoot"
    end
    if MuteConfig.names.kill[n] or nl:find("kill") or nl:find("stab") or (nl:find("knife") and nl ~= "knife") or nl == "hit" then
        return "kill"
    end
    if MuteConfig.names.reload[n] or nl:find("reload") then
        return "reload"
    end
    return nil
end
local function muteSoundObj(s)
    if not s or not s:IsA("Sound") then return end
    local cat = muteCategoryFor(s)
    if cat and MuteConfig[cat] then
        pcall(function()
            s.Volume = 0
            s.Playing = false
            s:Stop()
        end)
    end
end
local function anyMuteEnabled()
    return MuteConfig.shoot or MuteConfig.kill or MuteConfig.reload
end
task.spawn(function()
    while true do
        pcall(function()
            if not anyMuteEnabled() then task.wait(0.2) return end
            if type(getnilinstances) == "function" then
                for _, v in pairs(getnilinstances()) do
                    muteSoundObj(v)
                end
            end
            local function scan(root)
                if not root then return end
                for _, d in ipairs(root:GetDescendants()) do
                    muteSoundObj(d)
                end
            end
            -- local player's own character + any workspace model matching your name
            scan(Workspace:FindFirstChild(LocalPlayer.Name))
            scan(LocalPlayer.Character)
            -- every other player's character too (e.g. workspace["<name>"].Gun.Handle.Reload)
            for _, plr in ipairs(PlayersService:GetPlayers()) do
                if plr ~= LocalPlayer then
                    scan(plr.Character)
                    scan(Workspace:FindFirstChild(plr.Name))
                end
            end
            scan(SoundService)
        end)
        task.wait(0.2)
    end
end)
-- also mute new sounds as they appear
pcall(function()
    Workspace.DescendantAdded:Connect(function(d)
        if anyMuteEnabled() then task.defer(muteSoundObj, d) end
    end)
    SoundService.DescendantAdded:Connect(function(d)
        if anyMuteEnabled() then task.defer(muteSoundObj, d) end
    end)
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
    local ww = CombatHook.wallBang or fw or RageBotConfig.enabled

    local originCF, targetCF

    if wa and mpart then
        local inF = CombatConfig.NoFovLimit or not CombatHook.useFov or isMurdererInFOV(mpart) or RageBotConfig.enabled
        if inF then
            -- Silent Aim now always uses the exact same tight prediction as Rage Bot — no
            -- extra jitter added, since the jitter was hurting Silent Aim's hit rate.
            local aimPos = predictPos(mpart, mroot)
            targetCF = CFrame.new(aimPos)

            local pool = buildOriginPool(mr, mroot, aimPos)
            -- Prefer first valid (closest to target) for silent reliability
            originCF = pool[1] or pool[math.random(1, #pool)]

            if ww then
                -- wallbang / rage: force origin near target regardless of walls
                local dir = aimPos - mr.Position
                if dir.Magnitude < 0.05 then dir = mr.CFrame.LookVector end
                originCF = CFrame.new(aimPos - dir.Unit * 2.2, aimPos)
            elseif isOriginInWall(originCF.Position, aimPos) then
                local dir = aimPos - mr.Position
                if dir.Magnitude < 0.05 then dir = mr.CFrame.LookVector end
                originCF = CFrame.new(aimPos - dir.Unit * 3.0, aimPos)
            end
        end
    end

    if not originCF then
        local gs = mr:FindFirstChild("GunShoulderAttachment") or mr:FindFirstChild("RootAttachment")
        originCF = gs and gs.WorldCFrame or mr.CFrame
        targetCF = CFrame.new(mr.Position + mr.CFrame.LookVector * 100)
    end

    -- Silent fires 3 packets (was missing); rage still 2+
    local packetCount = 3
    if RageBotConfig.enabled then packetCount = 3 end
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


-- Animation packs (R15 Animate script)
local ANIM_PACKS = {
    ["Default"] = {},
    ["Zombie (Classic)"] = {
        idle = {616158929, 616160636},
        walk = {616168032},
        run = {616163682},
        jump = {616161997},
        fall = {616157476},
        climb = {616156119},
        swim = {616165109},
        swimidle = {616166655},
    },
    ["Ninja"] = {
        idle = {656117400, 656118341},
        walk = {656121766},
        run = {656118852},
        jump = {656117878},
        fall = {656115606},
        climb = {656114359},
        swim = {656119721},
        swimidle = {656119959},
    },
    ["Robot"] = {
        idle = {616088211, 616089559},
        walk = {616095330},
        run = {616091570},
        jump = {616090535},
        fall = {616087089},
        climb = {616086039},
        swim = {616092998},
        swimidle = {616094091},
    },
    ["Stylish"] = {
        idle = {618280140, 618281168},
        walk = {618285810},
        run = {618283473},
        jump = {618282447},
        fall = {618276193},
        climb = {618275226},
        swim = {618284584},
        swimidle = {618285327},
    },
    ["Superhero"] = {
        idle = {616111295, 616113536},
        walk = {616122287},
        run = {616117076},
        jump = {616115533},
        fall = {616110215},
        climb = {616109121},
        swim = {616119360},
        swimidle = {616120861},
    },
    ["Cartoony"] = {
        idle = {742637544, 742638445},
        walk = {742640026},
        run = {742638842},
        jump = {742637942},
        fall = {742637151},
        climb = {742636889},
        swim = {742639380},
        swimidle = {742639548},
    },
    ["Levitation"] = {
        idle = {616006778, 616008087},
        walk = {616010382},
        run = {616013216},
        jump = {616008936},
        fall = {616005863},
        climb = {616003713},
        swim = {616014445},
        swimidle = {616016257},
    },
}

local AnimConfig = AnimConfig or { Current = "Default", Reapply = true }

local function toAnimId(id)
    if type(id) == "number" then
        return "rbxassetid://" .. tostring(id)
    end
    if type(id) == "string" then
        if id:find("rbxassetid://") or id:find("http") then
            return id
        end
        return "rbxassetid://" .. id
    end
    return nil
end

local function applyAnimPack(packName)
    AnimConfig.Current = packName or "Default"
    local char = LocalPlayer.Character
    if not char then
        pcall(function() Library:Notify("No character", 2) end)
        return false
    end
    local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 3)
    local animate = char:FindFirstChild("Animate") or char:WaitForChild("Animate", 5)
    if not hum then
        pcall(function() Library:Notify("No humanoid", 2) end)
        return false
    end
    if not animate then
        pcall(function() Library:Notify("No Animate script (try respawn)", 3) end)
        return false
    end

    local pack = ANIM_PACKS[AnimConfig.Current]
    if not pack or AnimConfig.Current == "Default" or next(pack) == nil then
        -- Default: leave stock animations; still report success so emote can apply
        if AnimConfig.Current == "Default" then
            return true
        end
        pcall(function() Library:Notify("Default needs respawn to fully restore", 3) end)
        return false
    end

    pcall(function()
        for _, tr in ipairs(hum:GetPlayingAnimationTracks()) do
            tr:Stop(0)
        end
    end)

    animate.Disabled = true

    local function setFolder(folderName, ids)
        if not ids or #ids == 0 then return end
        local folder = animate:FindFirstChild(folderName)
        if not folder then return end
        local anims = {}
        for _, ch in ipairs(folder:GetChildren()) do
            if ch:IsA("Animation") then
                table.insert(anims, ch)
            end
        end
        if #anims == 0 then return end
        if #ids == 1 then
            for _, a in ipairs(anims) do
                a.AnimationId = toAnimId(ids[1])
            end
        else
            for i, a in ipairs(anims) do
                local id = ids[((i - 1) % #ids) + 1]
                a.AnimationId = toAnimId(id)
            end
        end
    end

    setFolder("idle", pack.idle)
    setFolder("walk", pack.walk)
    setFolder("run", pack.run)
    setFolder("jump", pack.jump)
    setFolder("fall", pack.fall)
    setFolder("climb", pack.climb)
    setFolder("swim", pack.swim)
    setFolder("swimidle", pack.swimidle)

    animate.Disabled = false

    task.defer(function()
        pcall(function()
            local root = char:FindFirstChild("HumanoidRootPart")
            if root then
                hum:ChangeState(Enum.HumanoidStateType.Freefall)
                task.wait(0.05)
                hum:ChangeState(Enum.HumanoidStateType.Running)
            end
        end)
    end)

    pcall(function() Library:Notify("Applied: " .. AnimConfig.Current, 2) end)
    return true
end

-- ============================================================
-- FIXED EMOTES: apply after anim pack on respawn (no priority system)
-- ============================================================

local FIXED_EMOTES = {
    { name = "Invisible",  id = 110348711077449 },
    { name = "Griddy",     id = 77017926307035  },
    { name = "Popular",    id = 71302743123422  },
    { name = "TakeTheL",   id = 124573621747512 },
}

local EmoteLoopEnabled = false
local EmoteSelectedIndex = 1
local _EmoteTrack = nil

local function resolveEmoteAnimId(assetId)
    local idStr = tostring(assetId)
    -- Try GetObjects / game:GetObjects to resolve real AnimationId from catalog asset
    local resolved = nil
    pcall(function()
        local objs
        if type(getobjects) == "function" then
            objs = getobjects("rbxassetid://" .. idStr)
        elseif game.GetObjects then
            objs = game:GetObjects("rbxassetid://" .. idStr)
        end
        if objs then
            for _, o in ipairs(objs) do
                if o:IsA("Animation") and o.AnimationId ~= "" then
                    resolved = o.AnimationId
                    break
                end
                local a = o:FindFirstChildWhichIsA("Animation", true)
                if a and a.AnimationId ~= "" then
                    resolved = a.AnimationId
                    break
                end
            end
            for _, o in ipairs(objs) do
                pcall(function() o:Destroy() end)
            end
        end
    end)
    if resolved and resolved ~= "" then
        return resolved
    end
    return "rbxassetid://" .. idStr
end

local function PlayFixedEmoteById(assetId)
    local char = LocalPlayer.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 3)
    if not hum then return end
    local animator = hum:FindFirstChildOfClass("Animator")
    if not animator then
        -- wait briefly for Animator
        local t0 = tick()
        while tick() - t0 < 2 do
            animator = hum:FindFirstChildOfClass("Animator")
            if animator then break end
            task.wait(0.05)
        end
    end
    if not animator then return end

    if _EmoteTrack then
        pcall(function()
            _EmoteTrack:Stop()
            _EmoteTrack:Destroy()
        end)
        _EmoteTrack = nil
    end

    local animId = resolveEmoteAnimId(assetId)
    local anim = Instance.new("Animation")
    anim.AnimationId = animId

    local ok, track = pcall(function()
        return animator:LoadAnimation(anim)
    end)

    if ok and track then
        track.Priority = Enum.AnimationPriority.Action4
        track.Looped = true
        track:Play()
        _EmoteTrack = track
    end
end

local function StopEmote()
    if _EmoteTrack then
        pcall(function()
            _EmoteTrack:Stop()
            _EmoteTrack:Destroy()
        end)
        _EmoteTrack = nil
    end
end

local function ApplyEmoteOnRespawn()
    if not EmoteLoopEnabled then return end
    local emote = FIXED_EMOTES[EmoteSelectedIndex]
    if emote then
        PlayFixedEmoteById(emote.id)
    end
end

-- Unified respawn: anim pack first, then emote
local function onCharacterAdded(character)
    task.spawn(function()
        -- wait for character + Animate
        local hum = character:WaitForChild("Humanoid", 5)
        local animate = character:WaitForChild("Animate", 5)
        task.wait(0.35)

        if AnimConfig.Reapply and AnimConfig.Current and AnimConfig.Current ~= "Default" then
            pcall(applyAnimPack, AnimConfig.Current)
            task.wait(0.25) -- let pack settle before emote
        else
            task.wait(0.15)
        end

        if EmoteLoopEnabled then
            ApplyEmoteOnRespawn()
        end
    end)
end

LocalPlayer.CharacterAdded:Connect(onCharacterAdded)
if LocalPlayer.Character then
    task.defer(function()
        onCharacterAdded(LocalPlayer.Character)
    end)
end

local function BuildEmoteControls()
    if not Tabs or not Tabs.Misc then
        return
    end

    local FixedGroup = Tabs.Misc:AddLeftGroupbox("Fixed Emotes")

    FixedGroup:AddToggle("EmoteOnRespawn_Toggle", {
        Text = "Apply Selected Emote After Respawn",
        Default = false,
        Callback = function(state)
            EmoteLoopEnabled = state
            if not state then
                StopEmote()
            elseif LocalPlayer.Character then
                -- apply immediately when toggled on
                ApplyEmoteOnRespawn()
            end
        end,
    })

    FixedGroup:AddDropdown("Emote_Select", {
        Text = "Emote to apply after respawn",
        Default = "Invisible",
        Values = { "Invisible", "Griddy", "Popular", "TakeTheL" },
        Callback = function(v)
            for i, e in ipairs(FIXED_EMOTES) do
                if e.name == v then
                    EmoteSelectedIndex = i
                    break
                end
            end
            if EmoteLoopEnabled and LocalPlayer.Character then
                ApplyEmoteOnRespawn()
            end
        end,
    })

    -- "None" stops whatever emote is currently playing
    FixedGroup:AddButton({
        Text = "None",
        Func = function()
            StopEmote()
        end,
    })

    -- one button per emote, named after the emote, so you can play any of them directly
    for _, emote in ipairs(FIXED_EMOTES) do
        FixedGroup:AddButton({
            Text = emote.name,
            Func = function()
                if LocalPlayer.Character then
                    PlayFixedEmoteById(emote.id)
                end
            end,
        })
    end
end

task.defer(function()
    task.wait(2)
    BuildEmoteControls()
end)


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

local function localHasGun()
    local char = LocalPlayer.Character
    local bp = LocalPlayer:FindFirstChild("Backpack")
    if char and char:FindFirstChild("Gun") then return true end
    if bp and bp:FindFirstChild("Gun") then return true end
    -- equipped shoot tool
    if char then
        for _, t in ipairs(char:GetChildren()) do
            if t:IsA("Tool") and t:FindFirstChild("Shoot") then return true end
        end
    end
    return false
end

local SpectateState = { active = false }

local function updateRageSpectate()
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local want = RageBotConfig.alwaysSpectate
        or (RageBotConfig.spectate and localHasGun())
    if not want then
        if SpectateState.active then
            SpectateState.active = false
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then cam.CameraSubject = hum end
        end
        return
    end
    local mcc = findMurdererChar()
    local hum = mcc and mcc:FindFirstChildOfClass("Humanoid")
    if hum then
        SpectateState.active = true
        if cam.CameraSubject ~= hum then
            cam.CameraSubject = hum
        end
    end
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
            local s = getMovementSpeed(MiscConfig.CFrameSpeed.Amount, 16)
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
        BackgroundTransparency = 0, ZIndex = 1,
    }, c)
    e.fillGradient = make("UIGradient", { Rotation = 90 }, e.fill)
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
    -- hide ESP while trading (stops stickman over trade UI)
    do
        local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if pg then
            local tg = pg:FindFirstChild("TradeGUI") or pg:FindFirstChild("TradeGUI_Phone")
            if tg and tg.Enabled then return hideESP(e) end
        end
    end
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
        e.fill.BackgroundColor3 = Color3.new(1, 1, 1)
        e.fill.BackgroundTransparency = 0
        if e.fillGradient then
            if ESPConfig.ShaderEnabled then
                e.fillGradient.Enabled = true
                e.fillGradient.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, ESPConfig.ShaderTop),
                    ColorSequenceKeypoint.new(1, ESPConfig.ShaderBottom),
                })
                local a = math.clamp(ESPConfig.FillTransparency, 0, 1)
                e.fillGradient.Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, math.clamp(a + 0.18, 0, 1)),
                    NumberSequenceKeypoint.new(1, a),
                })
            else
                e.fillGradient.Enabled = false
                e.fill.BackgroundColor3 = col
                e.fill.BackgroundTransparency = ESPConfig.FillTransparency
            end
        end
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
                    m.BackgroundColor3 = ESPConfig.SkeletonColor or col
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
    if not tostring(c.Name):find("Coin") and c.Name ~= "Coin_Server" then
        -- still allow if it has TouchInterest under CoinContainer
        if not (c:FindFirstChild("TouchInterest") or c:FindFirstChildOfClass("TouchInterest")) then
            return false
        end
    end
    if not (c:FindFirstChild("TouchInterest") or c:FindFirstChildOfClass("TouchInterest")) then return false end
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
    local mc = LocalPlayer.Character
    local mr = mc and mc:FindFirstChild("HumanoidRootPart")
    if not mr then return end
    -- TouchInterest lives on the coin itself (CoinContainer children)
    local part = nil
    if c:IsA("BasePart") and (c:FindFirstChild("TouchInterest") or c:FindFirstChildOfClass("TouchInterest")) then
        part = c
    else
        local ti = c:FindFirstChild("TouchInterest") or c:FindFirstChildOfClass("TouchInterest")
        part = ti and ti.Parent or (c:IsA("BasePart") and c) or c:FindFirstChildWhichIsA("BasePart")
    end
    if not part or not part:IsA("BasePart") then return end
    pcall(firetouchinterest, mr, part, 0)
    pcall(firetouchinterest, part, mr, 0)
    task.wait(0.05)
    pcall(firetouchinterest, mr, part, 1)
    pcall(firetouchinterest, part, mr, 1)
end
local function safeModeFarmCoin(c, r)
    if not c or not r then return end
    local cp = getCoinPosition(c)
    -- target: 4 studs UNDER the coin
    local under = cp + Vector3.new(0, -4, 0)
    local oc = r.CFrame
    r.CFrame = CFrame.new(under)
    r.AssemblyLinearVelocity = Vector3.zero
    fireCoinTouch(c)
    task.wait(0.05)
    r.CFrame = oc
    r.AssemblyLinearVelocity = Vector3.zero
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
    if NoclipConfig.enabled then
        local char = LocalPlayer.Character
        if char then
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = false end
            end
        end
    end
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
MainUtility:AddToggle("AntiAFK_Enabled", {
    Text = "Anti-AFK", Default = true,
    Callback = function(v) AntiAFKConfig.enabled = v end,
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

-- Mute Gun Sounds, moved under Hitsounds; 3 separate toggles instead of one blanket mute
MurdererLeft:AddToggle("MuteGun_Shoot", {
    Text = "Mute Shoot/Fire Sounds",
    Default = true,
    Callback = function(v) MuteConfig.shoot = v end,
})
MurdererLeft:AddToggle("MuteGun_Kill", {
    Text = "Mute Kill/Hit Sounds",
    Default = true,
    Callback = function(v) MuteConfig.kill = v end,
})
MurdererLeft:AddToggle("MuteGun_Reload", {
    Text = "Mute Reload Sounds",
    Default = true,
    Callback = function(v) MuteConfig.reload = v end,
})

local RageLeft = Tabs["Rage Bot"]:AddLeftGroupbox("Rage Bot")
RageLeft:AddToggle("RageBot_Enabled", {
    Text = "Enable Rage Bot",
    Default = false,
    Callback = function(v)
        -- independent from desync now: toggling rage bot no longer forces desync on/off,
        -- so you can run rage bot with desync, without it, or desync completely on its own
        RageBotConfig.enabled = v
        if v then
            installCombatHook()
        else
            updateRageSpectate()
        end
    end,
})
RageLeft:AddToggle("RageBot_Spectate", {
    Text = "Spectate Murder (gun only)", Default = false,
    Tooltip = "Spectate murderer only while you have a gun",
    Callback = function(v)
        RageBotConfig.spectate = v
        updateRageSpectate()
    end,
})
RageLeft:AddToggle("RageBot_AlwaysSpectate", {
    Text = "Always Spectate Murder",
    Default = false,
    Tooltip = "Spectate murderer even when rage bot is off",
    Callback = function(v)
        RageBotConfig.alwaysSpectate = v
        updateRageSpectate()
    end,
})

-- Desync now lives on the Rage Bot tab (where Force Equip Gun used to be) and is
-- fully independent of the Rage Bot toggle above: on its own, with rage bot, or without.
local RageRight = Tabs["Rage Bot"]:AddRightGroupbox("CFrame Desync")
RageRight:AddToggle("MiscDesync_On", {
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
RageRight:AddToggle("MiscDesync_Vis", {
    Text = "Visualize Clone", Default = false,
    Callback = function(v)
        MiscConfig.CFrameDesync.Visualize = v
        if not v then HideClone() end
    end,
})
RageRight:AddSlider("MiscDesync_Trans", {
    Text = "Clone Transparency", Default = 0.4, Min = 0, Max = 1, Rounding = 2,
    Callback = function(v) MiscConfig.CFrameDesync.Transparency = v end,
})

local SpeedBox = Tabs.Misc:AddLeftGroupbox("CFrame Speed")
SpeedBox:AddToggle("MiscSpeed_On", {
    Text = "Enabled", Default = false,
    Callback = function(v) MiscConfig.CFrameSpeed.Enabled = v end,
})
SpeedBox:AddSlider("MiscSpeed_Amt", {
    Text = "Speed",
    Default = 16,
    Min = 0,
    Max = MOVEMENT_SPEED_MAX,
    Rounding = 1,
    Callback = function(v)
        MiscConfig.CFrameSpeed.Amount = getMovementSpeed(v, 16)
    end,
})
SpeedBox:AddToggle("Noclip_On", {
    Text = "Noclip", Default = false,
    Callback = function(v) NoclipConfig.enabled = v end,
})

local AnimBox = Tabs.Misc:AddRightGroupbox("Animations")
AnimBox:AddDropdown("Anim_Pack", {
    Text = "Animation Pack",
    Default = "Default",
    Values = {
        "Default",
        "Zombie (Classic)",
        "Ninja",
        "Robot",
        "Stylish",
        "Superhero",
        "Cartoony",
        "Levitation",
    },
    Callback = function(v)
        AnimConfig.Current = v
    end,
})
AnimBox:AddButton({
    Text = "Apply Pack",
    Func = function()
        local ok = applyAnimPack(AnimConfig.Current or "Default")
        if ok and EmoteLoopEnabled then
            task.delay(0.25, function()
                ApplyEmoteOnRespawn()
            end)
        end
    end,
})
AnimBox:AddToggle("Anim_Reapply", {
    Text = "Reapply on Respawn", Default = true,
    Callback = function(v) AnimConfig.Reapply = v end,
})


local function __rndm_scope_farm_self()
local FarmState = {
    running = false,
    noclipConn = nil,
    safeMode = false,
    plate = nil,
    circle = nil,
    murderRadius = 30,
    tweenSpeed = 22,
    underOffset = 4,
    coinMode = "Nearest",
    instantTP = false,
}

local PLATE_A = Vector3.new(26, 251, 9115)
local PLATE_B = Vector3.new(11, 251, 9092)
local PLATE_HALF = 16
local PLATE_UNDER = 80 -- plate 80 studs under map floor

local function farmMapRoot()
    for _, model in ipairs(Workspace:GetChildren()) do
        if model:IsA("Model") and not string.find(string.lower(model.Name), "lobby") then
            if model:FindFirstChild("CoinContainer") or model:FindFirstChild("Spawns") then
                return model
            end
        end
    end
    return nil
end

local function farmCoinContainer()
    local root = farmMapRoot()
    return root and root:FindFirstChild("CoinContainer")
end

local function farmGunDrop()
    local root = farmMapRoot()
    return root and root:FindFirstChild("GunDrop")
end

local function farmMapFloorY(map)
    if not map then return PLATE_A.Y end
    local ySum, n = 0, 0
    local spawns = map:FindFirstChild("Spawns")
    if spawns then
        for _, s in ipairs(spawns:GetDescendants()) do
            if s:IsA("BasePart") or s:IsA("SpawnLocation") then
                ySum += s.Position.Y
                n += 1
            end
        end
    end
    if n == 0 then
        for _, s in ipairs(map:GetDescendants()) do
            if s:IsA("SpawnLocation") then
                ySum += s.Position.Y
                n += 1
            end
        end
    end
    if n == 0 then
        local cc = map:FindFirstChild("CoinContainer")
        if cc then
            for _, c in ipairs(cc:GetChildren()) do
                local v = c:FindFirstChild("CoinVisual") or (c:IsA("BasePart") and c) or c:FindFirstChildWhichIsA("BasePart")
                if v and v:IsA("BasePart") then
                    ySum += v.Position.Y
                    n += 1
                    if n >= 8 then break end
                end
            end
        end
    end
    if n == 0 then return PLATE_A.Y end
    return ySum / n
end

local function farmMapCenter(map)
    if not map then return (PLATE_A + PLATE_B) * 0.5 end
    local parts = {}
    local spawns = map:FindFirstChild("Spawns")
    if spawns then
        for _, s in ipairs(spawns:GetDescendants()) do
            if s:IsA("BasePart") or s:IsA("SpawnLocation") then
                table.insert(parts, s.Position)
            end
        end
    end
    if #parts == 0 then
        for _, s in ipairs(map:GetDescendants()) do
            if s:IsA("SpawnLocation") then table.insert(parts, s.Position) end
        end
    end
    if #parts == 0 then
        local cc = map:FindFirstChild("CoinContainer")
        if cc then
            for _, c in ipairs(cc:GetChildren()) do
                local v = c:FindFirstChild("CoinVisual") or (c:IsA("BasePart") and c) or c:FindFirstChildWhichIsA("BasePart")
                if v and v:IsA("BasePart") then
                    table.insert(parts, v.Position)
                    if #parts >= 10 then break end
                end
            end
        end
    end
    if #parts == 0 then return (PLATE_A + PLATE_B) * 0.5 end
    local sum = Vector3.zero
    for _, p in ipairs(parts) do sum += p end
    return sum / #parts
end

local function farmPlateMid()
    local map = farmMapRoot()
    local center = farmMapCenter(map)
    local floorY = farmMapFloorY(map)
    return Vector3.new(center.X, floorY - PLATE_UNDER + 1.5, center.Z), floorY
end

local function farmEnsurePlate()
    local mid = farmPlateMid()
    if FarmState.plate and FarmState.plate.Parent then
        FarmState.plate.CanCollide = true
        FarmState.plate.CFrame = CFrame.new(mid.X, mid.Y - 1.5, mid.Z)
        return FarmState.plate
    end
    local p = Instance.new("Part")
    p.Name = "RndmFarmPlate"
    p.Anchored = true
    p.CanCollide = true
    p.CanTouch = true
    p.CanQuery = false
    p.Material = Enum.Material.SmoothPlastic
    p.Color = Color3.fromRGB(40, 40, 50)
    p.Transparency = 0.25
    p.Size = Vector3.new(40, 3, 40)
    p.CFrame = CFrame.new(mid.X, mid.Y - 1.5, mid.Z)
    p.Parent = Workspace
    FarmState.plate = p
    return p
end

local function farmPlateStandPos()
    local mid = farmPlateMid()
    -- +3 studs above plate top so you land ON it, not inside
    return Vector3.new(mid.X, mid.Y + 3, mid.Z)
end

local function farmDestroyPlate()
    if FarmState.plate then pcall(function() FarmState.plate:Destroy() end) FarmState.plate = nil end
    if FarmState.circle then pcall(function() FarmState.circle:Destroy() end) FarmState.circle = nil end
end

local function farmIsOnPlate(hrp)
    if not hrp then return false end
    local mid = farmPlateStandPos()
    local p = hrp.Position
    if math.abs(p.Y - mid.Y) > 8 then return false end
    if math.abs(p.X - mid.X) > PLATE_HALF then return false end
    if math.abs(p.Z - mid.Z) > PLATE_HALF then return false end
    return true
end

local function farmIsAliveFromData()
    if DeadData and DeadData[LocalPlayer.UserId] then return false end
    local ok, roles = pcall(function()
        local fn = game:GetService("ReplicatedStorage"):FindFirstChild("GetPlayerData", true)
        if fn and fn:IsA("RemoteFunction") then return fn:InvokeServer() end
        return nil
    end)
    if ok and type(roles) == "table" then
        local role = roles[LocalPlayer.Name]
        if type(role) == "table" then
            if role.Killed or role.Dead then return false end
            return true
        end
    end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    return hum and hum.Health > 0
end

local function farmMurderHRP()
    for _, plr in ipairs(PlayersService:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local knife = plr.Character:FindFirstChild("Knife")
                or (plr.Backpack and plr.Backpack:FindFirstChild("Knife"))
            if knife then return plr.Character:FindFirstChild("HumanoidRootPart") end
        end
    end
    return nil
end

local function farmUpdateCircle(mhrp)
    if not mhrp then
        if FarmState.circle then FarmState.circle.Transparency = 1 end
        return
    end
    if not FarmState.circle or not FarmState.circle.Parent then
        local p = Instance.new("Part")
        p.Name = "RndmMurderRadius"
        p.Anchored = true
        p.CanCollide = false
        p.CanQuery = false
        p.CanTouch = false
        p.Material = Enum.Material.ForceField
        p.Color = Color3.fromRGB(255, 60, 60)
        p.Transparency = 0.7
        p.Shape = Enum.PartType.Cylinder
        p.Parent = Workspace
        FarmState.circle = p
    end
    local r = FarmState.murderRadius
    FarmState.circle.Size = Vector3.new(0.3, r * 2, r * 2)
    FarmState.circle.CFrame = CFrame.new(mhrp.Position) * CFrame.Angles(0, 0, math.rad(90))
    FarmState.circle.Transparency = 0.65
end

local function farmEnableNoclip(on)
    if FarmState.noclipConn then
        pcall(function() FarmState.noclipConn:Disconnect() end)
        FarmState.noclipConn = nil
    end
    if not on then return end
    FarmState.noclipConn = RunService.Stepped:Connect(function()
        local char = LocalPlayer.Character
        if not char then return end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp and farmIsOnPlate(hrp) then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") then part.CanCollide = true end
            end
            if FarmState.plate and FarmState.plate.Parent then
                FarmState.plate.CanCollide = true
            end
            return
        end
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = false end
        end
        if FarmState.plate and FarmState.plate.Parent then
            FarmState.plate.CanCollide = true
        end
    end)
end

local function farmPlayInvisibleEmote()
    pcall(function()
        local rs = game:GetService("ReplicatedStorage")
        for _, r in ipairs(rs:GetDescendants()) do
            if r:IsA("RemoteEvent") then
                local n = string.lower(r.Name)
                if n:find("emote") or n == "playemote" then
                    pcall(function() r:FireServer("invisible") end)
                    pcall(function() r:FireServer("Invisible") end)
                end
            end
        end
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then pcall(function() hum:PlayEmoteAsync("invisible") end) end
    end)
end

-- CoinContainer children have .TouchInterest on them directly
local function farmFireTouchCoin(coin)
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp or not coin then return end

    local part = nil
    local ti = coin:FindFirstChild("TouchInterest") or coin:FindFirstChildOfClass("TouchInterest")
    if ti then
        part = ti.Parent
    elseif coin:IsA("BasePart") then
        part = coin
    else
        part = coin:FindFirstChildWhichIsA("BasePart")
    end
    if not part or not part:IsA("BasePart") then return end

    pcall(firetouchinterest, hrp, part, 0)
    pcall(firetouchinterest, part, hrp, 0)
    task.wait(0.05)
    pcall(firetouchinterest, hrp, part, 1)
    pcall(firetouchinterest, part, hrp, 1)
end

local function farmAllCoins()
    local container = farmCoinContainer()
    if not container then return {} end
    local list = {}
    for _, coin in ipairs(container:GetChildren()) do
        local ti = coin:FindFirstChild("TouchInterest") or coin:FindFirstChildOfClass("TouchInterest")
        if not ti then continue end
        if coin:GetAttribute("Collected") == true then continue end
        local visual = coin:FindFirstChild("CoinVisual")
        if not (visual and visual:IsA("BasePart")) then
            visual = coin:IsA("BasePart") and coin or coin:FindFirstChildWhichIsA("BasePart")
        end
        if visual and visual:IsA("BasePart") then
            table.insert(list, { coin = coin, visual = visual })
        end
    end
    return list
end

local function farmNearestSafeCoin(hrp, mhrp)
    local best, bestDist, safeEntries = nil, math.huge, {}
    for _, e in ipairs(farmAllCoins()) do
        if mhrp and (e.visual.Position - mhrp.Position).Magnitude < FarmState.murderRadius then
            continue
        end
        table.insert(safeEntries, e)
        local d = (hrp.Position - e.visual.Position).Magnitude
        if d < bestDist then bestDist, best = d, e end
    end
    if FarmState.coinMode == "Randomize" and #safeEntries > 0 then
        return safeEntries[math.random(1, #safeEntries)]
    end
    return best
end

local farmTweenObj = nil
local function farmLockHRP(hrp)
    if not hrp then return end
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.AssemblyAngularVelocity = Vector3.zero
end

local function farmSetCF(pos)
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    farmLockHRP(hrp)
    hrp.CFrame = CFrame.new(pos.X, pos.Y, pos.Z)
    farmLockHRP(hrp)
end

local function farmUnderPos(visual)
    return Vector3.new(visual.Position.X, visual.Position.Y - FarmState.underOffset, visual.Position.Z)
end

local function farmTweenToPos(pos, speed)
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    if farmTweenObj then pcall(function() farmTweenObj:Cancel() end) farmTweenObj = nil end
    farmLockHRP(hrp)
    local goal = CFrame.new(pos.X, pos.Y, pos.Z)
    local dist = (hrp.Position - pos).Magnitude
    local dur = math.clamp(dist / math.max(speed, 1), 0.08, 4)
    local tw = TweenService:Create(hrp, TweenInfo.new(dur, Enum.EasingStyle.Linear), { CFrame = goal })
    farmTweenObj = tw
    tw:Play()
    local conn
    conn = RunService.Heartbeat:Connect(function()
        if farmTweenObj ~= tw then if conn then conn:Disconnect() end return end
        farmLockHRP(hrp)
    end)
    tw.Completed:Wait()
    if conn then conn:Disconnect() end
    if farmTweenObj == tw then farmTweenObj = nil end
    farmLockHRP(hrp)
end

local function farmTweenAway(mhrp, speed)
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp or not mhrp then return end
    local dir = Vector3.new(hrp.Position.X - mhrp.Position.X, 0, hrp.Position.Z - mhrp.Position.Z)
    if dir.Magnitude < 0.1 then dir = Vector3.new(1, 0, 0) else dir = dir.Unit end
    local goal = hrp.Position + dir * (FarmState.murderRadius + 10)
    farmTweenToPos(Vector3.new(goal.X, hrp.Position.Y, goal.Z), speed)
end

local function farmTPLobby()
    pcall(function()
        for _, folder in ipairs(Workspace:GetChildren()) do
            if (folder:IsA("Model") or folder:IsA("Folder")) and string.find(string.lower(folder.Name), "lobby") then
                for _, object in ipairs(folder:GetDescendants()) do
                    if object:IsA("SpawnLocation") then
                        farmSetCF(object.Position + Vector3.new(0, 5, 0))
                        return
                    end
                end
            end
        end
    end)
end

local function farmTPMap()
    local map = farmMapRoot()
    if not map then
        pcall(function() Library:Notify("Map not found", 2) end)
        return
    end
    local target = nil
    local spawns = map:FindFirstChild("Spawns")
    if spawns then
        for _, s in ipairs(spawns:GetDescendants()) do
            if s:IsA("SpawnLocation") or (s:IsA("BasePart") and string.lower(s.Name):find("spawn")) then
                target = s.Position + Vector3.new(0, 4, 0)
                break
            end
        end
        if not target then
            for _, s in ipairs(spawns:GetChildren()) do
                if s:IsA("BasePart") then
                    target = s.Position + Vector3.new(0, 4, 0)
                    break
                end
            end
        end
    end
    if not target then
        for _, s in ipairs(map:GetDescendants()) do
            if s:IsA("SpawnLocation") then
                target = s.Position + Vector3.new(0, 4, 0)
                break
            end
        end
    end
    if not target then
        target = farmMapCenter(map) + Vector3.new(0, 5, 0)
    end
    farmSetCF(target)
    pcall(function() Library:Notify("TP Map", 1.5) end)
end



-- Bag state (no center HUD)
local BagState = {
    currentCoins = 0,
    maxCoins = math.huge,
    isBagFull = false,
    hasActiveRound = false,
    fullInnocentReset = false,
    fullSheriffShoot = false,
    fullMurderKillAll = false,
    lastFullAction = 0,
}

do
    local function getBagContainer()
        local gui = LocalPlayer:FindFirstChild("PlayerGui")
        local mainGui = gui and gui:FindFirstChild("MainGUI")
        local gameGui = mainGui and mainGui:FindFirstChild("Game")
        local coinBags = gameGui and gameGui:FindFirstChild("CoinBags")
        return coinBags and coinBags:FindFirstChild("Container")
    end
    local function syncFromGui()
        local container = getBagContainer()
        if not container then return end
        local totalCoins, fullDetected, anyBagVisible = 0, false, false
        for _, child in ipairs(container:GetChildren()) do
            if child:IsA("Frame") and child.Visible then
                anyBagVisible = true
                local fullBadge = child:FindFirstChild("Full")
                local fullIcon = child:FindFirstChild("FullBagIcon")
                if (fullBadge and fullBadge:IsA("GuiObject") and fullBadge.Visible)
                    or (fullIcon and fullIcon:IsA("GuiObject") and fullIcon.Visible) then
                    fullDetected = true
                end
                local currencyFrame = child:FindFirstChild("CurrencyFrame")
                local icon = currencyFrame and currencyFrame:FindFirstChild("Icon")
                local coinsLabel = icon and icon:FindFirstChild("Coins")
                if coinsLabel and coinsLabel:IsA("TextLabel") then
                    local num = tonumber(coinsLabel.Text:match("%-?%d+"))
                    if num then totalCoins += num end
                end
            end
        end
        if not anyBagVisible and not BagState.hasActiveRound then
            BagState.currentCoins = 0
            BagState.isBagFull = false
            return
        end
        if anyBagVisible then
            BagState.currentCoins = totalCoins
            if fullDetected then BagState.isBagFull = true end
        end
    end
    task.spawn(function()
        while not Library.Unloaded do
            pcall(syncFromGui)
            task.wait(0.25)
        end
    end)
    task.spawn(function()
        pcall(function()
            local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10)
            local Gameplay = Remotes and Remotes:WaitForChild("Gameplay", 10)
            local CoinCollected = Gameplay and Gameplay:WaitForChild("CoinCollected", 10)
            local CoinsStarted = Gameplay and Gameplay:WaitForChild("CoinsStarted", 10)
            if CoinsStarted then
                CoinsStarted.OnClientEvent:Connect(function(bagData)
                    BagState.currentCoins = 0
                    BagState.maxCoins = math.huge
                    BagState.isBagFull = false
                    BagState.hasActiveRound = type(bagData) == "table" and next(bagData) ~= nil
                    if BagState.hasActiveRound then
                        for _, entry in pairs(bagData) do
                            if type(entry) == "table" then
                                if type(entry.Coins) == "number" then BagState.currentCoins += entry.Coins end
                                if type(entry.MaxCoins) == "number" then BagState.maxCoins = entry.MaxCoins
                                elseif type(entry.Capacity) == "number" then BagState.maxCoins = entry.Capacity end
                            end
                        end
                        if BagState.currentCoins >= BagState.maxCoins then BagState.isBagFull = true end
                    end
                end)
            end
            if CoinCollected then
                CoinCollected.OnClientEvent:Connect(function(_bagKey, coins, maxCapacity)
                    BagState.hasActiveRound = true
                    if type(coins) == "number" then BagState.currentCoins = coins end
                    if type(maxCapacity) == "number" then BagState.maxCoins = maxCapacity end
                    if BagState.maxCoins <= BagState.currentCoins then BagState.isBagFull = true end
                end)
            end
        end)
    end)
end


-- Status HUD: rndm.recode : <mode> + coins
do
    local ParentGui = (gethui and gethui()) or game:GetService("CoreGui")
    local old = ParentGui:FindFirstChild("RndmStatusGui")
    if old then old:Destroy() end
    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "RndmStatusGui"
    ScreenGui.ResetOnSpawn = false
    ScreenGui.IgnoreGuiInset = true
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    ScreenGui.Parent = ParentGui
    local Label = Instance.new("TextLabel")
    Label.Name = "StatusLabel"
    Label.RichText = true
    Label.BackgroundTransparency = 1
    Label.Size = UDim2.new(0, 420, 0, 22)
    Label.AnchorPoint = Vector2.new(0.5, 0)
    Label.Position = UDim2.new(0.5, 0, 0, 8)
    Label.Font = Enum.Font.Code
    Label.TextSize = 15
    Label.TextStrokeTransparency = 0.25
    Label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    Label.TextXAlignment = Enum.TextXAlignment.Center
    Label.Parent = ScreenGui

    local lastText = ""
    local function statusMode()
        -- priority: farming > rage killing > rage shooting > rage void > none
        if FarmState and FarmState.running then
            return "farming"
        end
        if KillAllConfig and KillAllConfig.enabled then
            return "rage killing"
        end
        if RageBotConfig and RageBotConfig.enabled then
            return "rage shooting"
        end
        if MiscConfig and MiscConfig.CFrameDesync and MiscConfig.CFrameDesync.Enabled then
            return "rage void"
        end
        return "none"
    end

    local function refresh()
        local mode = statusMode()
        local coins = BagState and BagState.currentCoins or 0
        local bag = (BagState and BagState.isBagFull) and "bag full" or tostring(coins)
        local formatted = string.format(
            '<font color="#00D8B8">r</font><font color="#FFFFFF">ndm.recode : %s  ·  %s</font>',
            mode, bag
        )
        if formatted ~= lastText then
            lastText = formatted
            Label.Text = formatted
        end
    end

    task.spawn(function()
        while ScreenGui.Parent and not Library.Unloaded do
            pcall(refresh)
            task.wait(0.15)
        end
    end)
end

local function farmOnBagFull()
    if not BagState.isBagFull then return false end
    if tick() - BagState.lastFullAction < 1.5 then return true end
    BagState.lastFullAction = tick()
    pcall(function()
        if BagState.fullInnocentReset then
            local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if hum then hum.Health = 0 end
        end
        if BagState.fullSheriffShoot then
            local g = findAnyGunTool and findAnyGunTool() or nil
            local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if g and h and g.Parent == LocalPlayer.Backpack then h:EquipTool(g) end
            if shootWithAim and g then shootWithAim(g, true) end
            if rageBotStep then pcall(rageBotStep) end
        end
        if BagState.fullMurderKillAll then
            if killAllFast then pcall(killAllFast) end
            if KillAllConfig then KillAllConfig.enabled = true end
        end
    end)
    return true
end

pcall(function()
    local warnSec = Tabs.Farm:AddRightGroupbox("Notice")
    warnSec:AddLabel("EXPERIMENTAL — coin farm, may break or desync on some maps")
end)
local FarmBox = Tabs.Farm:AddLeftGroupbox("Coin Farm")
FarmBox:AddToggle("Farm_Auto", {
    Text = "Auto Farm Coins",
    Default = false,
    Callback = function(v)
        FarmState.running = v
        farmEnableNoclip(v)
        if not v then
            if farmTweenObj then pcall(function() farmTweenObj:Cancel() end) farmTweenObj = nil end
            farmDestroyPlate()
            return
        end
        farmPlayInvisibleEmote()
        task.spawn(function()
            while FarmState.running and not Library.Unloaded do
                farmPlayInvisibleEmote()
                task.wait(8)
            end
        end)
        if FarmState.safeMode or (Toggles.Farm_Safe and Toggles.Farm_Safe.Value) then
            farmEnsurePlate()
            local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if not farmIsOnPlate(hrp) then
                farmSetCF(farmPlateStandPos())
            end
        end
        task.spawn(function()
            while FarmState.running and not Library.Unloaded do
                pcall(function()
                    local char = LocalPlayer.Character
                    local hrp = char and char:FindFirstChild("HumanoidRootPart")
                    if not hrp then task.wait(0.3) return end

                    if not farmIsAliveFromData() then
                        farmEnsurePlate()
                        if not farmIsOnPlate(hrp) then
                            farmSetCF(farmPlateStandPos())
                        end
                        task.wait(0.4)
                        return
                    end

                    -- full bag: stop farming coins, run role action
                    if farmOnBagFull() then
                        -- bag full: run toggled actions; idle on plate while farming
                        farmEnsurePlate()
                        if not farmIsOnPlate(hrp) then
                            farmSetCF(farmPlateStandPos())
                        end
                        task.wait(0.25)
                        return
                    end

                    local safe = FarmState.safeMode or (Toggles.Farm_Safe and Toggles.Farm_Safe.Value)
                    local speed = getMovementSpeed(FarmState.tweenSpeed, 22)
                    local mhrp = farmMurderHRP()
                    farmUpdateCircle(mhrp)

                    if mhrp then
                        local md = (hrp.Position - mhrp.Position).Magnitude
                        local mvel = mhrp.AssemblyLinearVelocity or Vector3.zero
                        local predicted = mhrp.Position + mvel * 0.35
                        local pd = (hrp.Position - predicted).Magnitude
                        if md < FarmState.murderRadius or pd < (FarmState.murderRadius * 0.85) then
                            farmTweenAway(mhrp, speed)
                            return
                        end
                        -- skip coins that are too close to murderer
                    end

                    local entry = farmNearestSafeCoin(hrp, mhrp)
                    if not entry then
                        if safe then
                            farmEnsurePlate()
                            if not farmIsOnPlate(hrp) then
                                farmSetCF(farmPlateStandPos())
                            end
                        end
                        task.wait(0.35)
                        return
                    end

                    local under = farmUnderPos(entry.visual)

                    if safe then
                        -- stay 4 under coins; plate only when no coins
                        local flat = (Vector3.new(hrp.Position.X, 0, hrp.Position.Z) - Vector3.new(under.X, 0, under.Z)).Magnitude
                        local yOff = math.abs(hrp.Position.Y - under.Y)
                        if FarmState.instantTP then
                            farmSetCF(under)
                        elseif flat > 2 or yOff > 1.5 then
                            farmTweenToPos(under, speed)
                        else
                            farmSetCF(under)
                        end
                        farmFireTouchCoin(entry.coin)
                        farmSetCF(under)
                        farmLockHRP(hrp)
                        task.wait(0.06)
                    else
                        local above = Vector3.new(entry.visual.Position.X, entry.visual.Position.Y + 1.5, entry.visual.Position.Z)
                        if FarmState.instantTP then farmSetCF(above) else farmTweenToPos(above, speed) end
                        farmFireTouchCoin(entry.coin)
                        farmLockHRP(hrp)
                        task.wait(0.06)
                    end
                end)
                task.wait(0.04)
            end
            farmEnableNoclip(false)
            farmDestroyPlate()
            if farmTweenObj then pcall(function() farmTweenObj:Cancel() end) farmTweenObj = nil end
        end)
    end,
})
FarmBox:AddToggle("Farm_Safe", {
    Text = "Safe Mode (4 under coin)",
    Default = false,
    Tooltip = "Stay 4 studs under coins + firetouch; plate 80 under map when idle",
    Callback = function(v)
        FarmState.safeMode = v
        if v then
            farmEnsurePlate()
            farmPlayInvisibleEmote()
        else
            farmDestroyPlate()
        end
    end,
})
FarmBox:AddToggle("Farm_InstantTP", {
    Text = "Instant TP to Coins", Default = false,
    Tooltip = "Use direct character repositioning instead of tween movement",
    Callback = function(v) FarmState.instantTP = v end,
})
FarmBox:AddSlider("Farm_TweenSpeed", {
    Text = "Tween Speed (Max 25)", Default = 22, Min = 10, Max = MOVEMENT_SPEED_MAX, Rounding = 0,
    Callback = function(v) FarmState.tweenSpeed = getMovementSpeed(v, 22) end,
})
FarmBox:AddSlider("Farm_UnderOffset", {
    Text = "Under Coin Offset", Default = 4, Min = 2, Max = 10, Rounding = 1,
    Callback = function(v) FarmState.underOffset = v end,
})
FarmBox:AddSlider("Farm_MurderRadius", {
    Text = "Murder Avoid Radius", Default = 30, Min = 10, Max = 50, Rounding = 0,
    Callback = function(v) FarmState.murderRadius = v end,
})
FarmBox:AddDropdown("Farm_CoinMode", {
    Text = "Coin Mode", Default = "Nearest", Values = {"Nearest", "Randomize"},
    Callback = function(v) FarmState.coinMode = v end,
})
FarmBox:AddToggle("Farm_FullInnocent", {
    Text = "Full Bag: Innocent Reset",
    Default = false,
    Callback = function(v) BagState.fullInnocentReset = v end,
})
FarmBox:AddToggle("Farm_FullSheriff", {
    Text = "Full Bag: Sheriff Shoot Murder",
    Default = false,
    Callback = function(v) BagState.fullSheriffShoot = v end,
})
FarmBox:AddToggle("Farm_FullMurder", {
    Text = "Full Bag: Murder Kill All",
    Default = false,
    Callback = function(v) BagState.fullMurderKillAll = v end,
})
-- Farm tween speed fixed 22, murder avoid radius fixed 30

FarmBox:AddToggle("Farm_AutoGun", {
    Text = "Auto Grab Gun Drop", Default = false,
    Callback = function(v)
        if not v then return end
        task.spawn(function()
            while Toggles.Farm_AutoGun and Toggles.Farm_AutoGun.Value and not Library.Unloaded do
                pcall(function()
                    local drop = farmGunDrop()
                    local char = LocalPlayer.Character
                    local hrp = char and char:FindFirstChild("HumanoidRootPart")
                    if not drop or not hrp then return end
                    local part = drop:IsA("BasePart") and drop or drop:FindFirstChildWhichIsA("BasePart")
                    if not part then return end
                    pcall(firetouchinterest, hrp, part, 0)
                    pcall(firetouchinterest, part, hrp, 0)
                    task.wait(0.05)
                    pcall(firetouchinterest, hrp, part, 1)
                    pcall(firetouchinterest, part, hrp, 1)
                end)
                task.wait(0.15)
            end
        end)
    end,
})
FarmBox:AddButton({
    Text = "Remote TP to Plate",
    Func = function()
        -- works any time, no need to have Auto Farm running first
        farmEnsurePlate()
        farmSetCF(farmPlateStandPos())
    end,
}):AddButton({
    Text = "TP Lobby",
    Func = function() farmTPLobby() end,
})
FarmBox:AddButton({
    Text = "TP Map",
    Func = function() farmTPMap() end,
})

end
__rndm_scope_farm_self()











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
ESPGroup:AddToggle("ESP_ShaderFill", {
    Text = "Gradient Shader Fill", Default = true,
    Callback = function(v) ESPConfig.ShaderEnabled = v end,
})
ESPGroup:AddLabel("Shader Top Color"):AddColorPicker("ESP_ShaderTop", {
    Title = "Shader Top", Default = ESPConfig.ShaderTop,
    Callback = function(v) ESPConfig.ShaderTop = v end,
})
ESPGroup:AddLabel("Shader Bottom Color"):AddColorPicker("ESP_ShaderBottom", {
    Title = "Shader Bottom", Default = ESPConfig.ShaderBottom,
    Callback = function(v) ESPConfig.ShaderBottom = v end,
})
ESPGroup:AddLabel("Murderer Color"):AddColorPicker("ESP_MurdererColor", {
    Title = "Murderer", Default = RoleColors.Murderer,
    Callback = function(v) RoleColors.Murderer = v; RoleColors.Murder = v end,
})
ESPGroup:AddLabel("Innocent Color"):AddColorPicker("ESP_InnocentColor", {
    Title = "Innocent", Default = RoleColors.Innocent,
    Callback = function(v) RoleColors.Innocent = v end,
})
ESPGroup:AddLabel("Sheriff Color"):AddColorPicker("ESP_SheriffColor", {
    Title = "Sheriff", Default = RoleColors.Sheriff,
    Callback = function(v) RoleColors.Sheriff = v end,
})
ESPGroup:AddLabel("Hero Color"):AddColorPicker("ESP_HeroColor", {
    Title = "Hero", Default = RoleColors.Hero,
    Callback = function(v) RoleColors.Hero = v end,
})
ESPGroup:AddLabel("Skeleton Color"):AddColorPicker("ESP_SkeletonColor", {
    Title = "Skeleton", Default = ESPConfig.SkeletonColor,
    Callback = function(v) ESPConfig.SkeletonColor = v end,
})
ESPGroup:AddSlider("ESP_MaxDistance", {
    Text = "Max Distance", Default = 10000, Min = 100, Max = 10000, Rounding = 0,
    Callback = function(v) ESPConfig.MaxDistance = v >= 10000 and math.huge or v end,
})


local MenuGroup = Tabs["UI Settings"]:AddLeftGroupbox("Menu")
MenuGroup:AddToggle("KeybindMenuOpen", {
    Default = true, Text = "Open Keybind Menu",
    Callback = function(v) Library.KeybindFrame.Visible = v end,
})
MenuGroup:AddToggle("ShowCustomCursor", {
    Text = "Custom Cursor", Default = true,
    Callback = function(v) Library.ShowCustomCursor = v end,
})
MenuGroup:AddButton("Unload", function()
    HideClone()
    pcall(function() DesyncClone:Destroy() end)
    Library:Unload()
end)
Library.ToggleKeybind = Options.MenuKeybind

pcall(function()
    local vu = game:GetService("VirtualUser")
    LocalPlayer.Idled:Connect(function()
        if not AntiAFKConfig.enabled then return end
        pcall(function()
            vu:CaptureController()
            vu:ClickButton2(Vector2.new())
        end)
    end)
end)

local function __rndm_scope_skins()
-- ============================================================
-- WEAPON SKIN CHANGER (Pulse skins_db, name-only UI + knife belt)
-- ============================================================
local SKIN_DB_PATH = nil -- memory only, no disk file for DB
local SKIN_SAVE_PATH = nil

local KnifeLabels = {"Vampire's Axe [Ancient]", "Celestial [Ancient]", "Vampire's Edge [Godly]", "Vampire [Legendary]", "Vampire [Rare]", "Abstract [Rare]", "Alienbeam [Godly]", "Aquarium [Legendary]", "Aurora [Legendary]", "Aurora [Rare]", "Australis [Godly]", "Bat [Godly]", "Bats [Rare]", "BattleAxe II [Godly]", "BattleAxe [Godly]", "Batwing [Ancient]", "Beach [Legendary]", "Beachy [Godly]", "Bio [Rare]", "Bioblade [Godly]", "Black [Rare]", "Blood [Classic]", "Bloom [Godly]", "Blue Elite [Legendary]", "Blue Seer [Godly]", "Boneblade [Godly]", "Bones [Rare]", "Broken [Legendary]", "Bubbles [Legendary]", "Bunnies [Legendary]", "Candleflame [Godly]", "Candy Swirl [Rare]", "Candy [Godly]", "Cane 2018 [Rare]", "Cane [Rare]", "Cavern [Legendary]", "Chill [Godly]", "Chroma Alienbeam [Godly]", "Chroma Beachy [Godly]", "Chroma Boneblade [Godly]", "Chroma Candleflame [Godly]", "Chroma Cookiecane [Godly]", "Chroma Deathshard [Godly]", "Chroma Elderwood Blade [Godly]", "Chroma Evergreen [Godly]", "Chroma Fang [Godly]", "Chroma Gemstone [Godly]", "Chroma Gingerblade [Godly]", "Chroma Heart Wand [Godly]", "Chroma Heat [Godly]", "Chroma Icecream [Godly]", "Chroma Ornament [Godly]", "Chroma Saw [Godly]", "Chroma Seer [Godly]", "Chroma Slasher [Godly]", "Chroma Snow Dagger [Godly]", "Chroma Snowstorm [Godly]", "Chroma Sunset [Godly]", "Chroma Sweet [Godly]", "Chroma Tides [Godly]", "Chromatic [Legendary]", "Clockwork [Godly]", "Cookieblade [Godly]", "Cookiecane [Godly]", "Corrupt [Unique]", "Cotton Candy [Legendary]", "Cowboy [Rare]", "Cupid [Legendary]", "Curse [Rare]", "Cursed [Legendary]", "Damp [Rare]", "Darksword [Godly]", "Deathshard [Godly]", "Deep Sea [Rare]", "Dungeon [Rare]", "Eggblade [Godly]", "Elderwood Blade [Godly]", "Elderwood Scythe [Ancient]", "Elite [Legendary]", "Emerald [Legendary]", "Energized [Legendary]", "Eternal II [Godly]", "Eternal III [Godly]", "Eternal IV [Godly]", "Eternal [Godly]", "Eternalcane [Godly]", "Evergreen [Godly]", "Fade [Legendary]", "Fang [Godly]", "Flames [Godly]", "Floral [Rare]", "Flowerwood [Godly]", "Frostbite [Godly]", "Frostfade [Legendary]", "Frostflame [Rare]", "Frostsaber [Godly]", "Frozen [Legendary]", "Fusion [Legendary]", "Galaxy [Rare]", "Gemstone [Godly]", "Ghost [Classic]", "Ghostblade [Godly]", "Ginger [Legendary]", "Ginger [Rare]", "Gingerblade [Godly]", "Gingerbread [Rare]", "Gingercookie [Rare]", "Gingerscythe [Ancient]", "Gingerscythe [Godly]", "Golden [Legendary]", "Green Elite [Legendary]", "Green Fire [Legendary]", "Green Marble [Rare]", "Hallow's Blade [Godly]", "Hallow's Edge [Godly]", "Hallowscythe [Ancient]", "Heart Wand [Godly]", "Heart [Rare]", "Heartblade [Godly]", "Heat [Godly]", "Hologram [Rare]", "Ice Dragon [Godly]", "Ice Shard [Godly]", "Icebreaker [Ancient]", "Icecracker [Legendary]", "Icecream [Godly]", "Icecrusher [Ancient]", "Icecrusher [Godly]", "Iceflake [Godly]", "Icewing [Ancient]", "Icicles [Rare]", "JD [Legendary]", "Jack [Rare]", "Korblox [Rare]", "Kraken [Rare]", "Krypto [Rare]", "Latte [Legendary]", "Logchopper [Ancient]", "Magma 2021 [Rare]", "Magma [Rare]", "Makeshift [Rare]", "Midnight [Legendary]", "Molten [Rare]", "Musical [Rare]", "Nebula [Godly]", "Nether [Rare]", "Nightblade [Godly]", "Nightstar [Legendary]", "Nik's Scythe [Ancient]", "Nova [Rare]", "Old Glory [Godly]", "Orange Seer [Godly]", "Ornament [Godly]", "Overseer [Legendary]", "Painted [Rare]", "Palms [Legendary]", "Pearl [Godly]", "Peppermint [Godly]", "Phantom [Godly]", "Pier [Rare]", "Pixel [Godly]", "Plasmablade [Godly]", "Plasmite [Legendary]", "Pop Art [Rare]", "Portal [Rare]", "Predator [Legendary]", "Prince [Classic]", "Prismatic [Godly]", "Pumpking [Godly]", "Purple Seer [Godly]", "Purple [Rare]", "Rainbow [Godly]", "Rainbow [Rare]", "Reaver [Godly]", "Red Fire [Legendary]", "Red Seer [Godly]", "Ripper [Legendary]", "Robot [Rare]", "Rune [Legendary]", "Sakura [Godly]", "Santa's Magic [Legendary]", "Santa's Spirit [Legendary]", "Saw [Godly]", "Scratch Blue [Legendary]", "Scratch [Legendary]", "Seer [Godly]", "Shadow [Classic]", "Sharky [Rare]", "Shiny [Legendary]", "Silent Night [Rare]", "Skulls [Legendary]", "Slasher [Godly]", "Sleigh [Rare]", "Snakebite [Rare]", "Snow Dagger [Godly]", "Snowflake [Godly]", "Snowflakes [Rare]", "Snowstorm [Godly]", "Snowy [Rare]", "Space [Rare]", "Spearmint [Rare]", "Spectral [Legendary]", "Spectrum [Rare]", "Spider [Godly]", "Spirit [Godly]", "Splash [Legendary]", "Splitter [Classic]", "Spring [Rare]", "Squire [Rare]", "Starry [Rare]", "Storm [Rare]", "Sunset [Godly]", "Sweet [Godly]", "Swirl [Rare]", "Swirly Axe [Ancient]", "Swirly Blade [Godly]", "Tides [Godly]", "Traveler [Legendary]", "Traveler's Axe [Ancient]", "Tree [Legendary]", "Tropical [Rare]", "Turkey [Godly]", "Virtual [Godly]", "Vortex [Rare]", "Watcher [Rare]", "Waves [Godly]", "Waves [Rare]", "Winter's Edge [Godly]", "Witched [Legendary]", "Wraith [Rare]", "Xeno [Rare]", "Xenoknife [Godly]", "Xmas [Godly]", "Yellow Seer [Godly]", "Yummy [Rare]", "Zombified [Rare]"}
local GunLabels = {"Gingerscope [Ancient]", "Harvester [Ancient]", "Icepiercer [Ancient]", "Chroma Vampire's Gun [Godly]", "Vampire's Gun [Godly]", "Vampire [Legendary]", "Vampire [Rare]", "Ace [Rare]", "America [Classic]", "Amerilaser [Godly]", "Aquarium [Legendary]", "Arctic [Legendary]", "Aurora [Legendary]", "Aurora [Rare]", "Bacon [Rare]", "Bauble [Godly]", "Blaster [Godly]", "Blizzard [Godly]", "Blossom [Godly]", "Borealis [Godly]", "Butterflies [Rare]", "Candleflame [Rare]", "Candy Swirl [Rare]", "Cane 2018 [Rare]", "Cane [Rare]", "Cavern [Legendary]", "Chroma Bauble [Godly]", "Chroma Blizzard [Godly]", "Chroma Constellation [Godly]", "Chroma Darkbringer [Godly]", "Chroma Evergun [Godly]", "Chroma Laser [Godly]", "Chroma Lightbringer [Godly]", "Chroma Luger [Godly]", "Chroma Raygun [Godly]", "Chroma Sands [Godly]", "Chroma Shark [Godly]", "Chroma Snowcannon [Godly]", "Chroma Sunrise [Godly]", "Chroma Swirly Gun [Godly]", "Chroma Traveler's Gun [Godly]", "Chroma Treat [Godly]", "Chromatic [Legendary]", "Constellation [Godly]", "Cowboy [Classic]", "Cursed [Legendary]", "Darkbringer [Godly]", "Darkgun [Rare]", "Darkshot [Godly]", "Dartbringer [Unique]", "Elderwood Revolver [Godly]", "Energized [Legendary]", "Evergun [Godly]", "Flora [Godly]", "Floral [Rare]", "Flowerwood Gun [Godly]", "Frostfade [Legendary]", "Frostflame [Rare]", "Frozen [Legendary]", "Galactic [Rare]", "Ghastly [Rare]", "Ghost [Legendary]", "Ghostfire [Rare]", "Ghosts [Rare]", "Ginger Luger [Godly]", "Ginger [Legendary]", "Ginger [Rare]", "Gingerbread [Rare]", "Gingercookie [Rare]", "Gingermint [Godly]", "Golden [Classic]", "Green Luger [Godly]", "Hacker [Rare]", "Hallowgun [Godly]", "Heartbreak [Rare]", "Ice Camo [Rare]", "Icebeam [Godly]", "Iceblaster [Godly]", "Icedriller [Legendary]", "Icicles [Rare]", "Imbued [Rare]", "Jinglegun [Godly]", "Laser [Classic]", "Laser [Godly]", "Latte [Legendary]", "Lightbringer [Godly]", "Luger [Godly]", "Lugercane [Godly]", "Magma [Rare]", "Makeshift [Godly]", "Minty [Godly]", "Molten [Rare]", "Monster [Rare]", "Mummy [Rare]", "Neon 2023 [Rare]", "Neon 2025 [Rare]", "Nightfire [Rare]", "Nightsky [Legendary]", "Nuke [Rare]", "Ocean [Godly]", "Overseer [Legendary]", "Palms [Legendary]", "Plasmabeam [Godly]", "Pop Art [Rare]", "Predator [Legendary]", "Prince [Rare]", "Rainbow Gun [Godly]", "Rainbow [Rare]", "Raygun [Godly]", "Red Luger [Godly]", "Ripper [Legendary]", "Ritual [Rare]", "Rupture [Legendary]", "Sands [Godly]", "Shadow [Legendary]", "Shark [Godly]", "SharkSeeker [Unique]", "Silent Night [Rare]", "Snakebite [Rare]", "Snowcannon [Godly]", "Snowflake [Rare]", "Soul [Godly]", "Sparkle [Legendary]", "Spectral [Legendary]", "Spectre [Godly]", "Spitfire [Rare]", "Splash [Legendary]", "Starry [Rare]", "Sugar [Godly]", "Sun [Rare]", "Sunny [Rare]", "Sunrise [Godly]", "Sunset [Rare]", "Swirly Gun [Godly]", "Toxic [Rare]", "Traveler [Legendary]", "Traveler's Gun [Godly]", "Treat [Godly]", "Tree [Legendary]", "Tree [Rare]", "Universe [Legendary]", "Viper [Legendary]", "Watcher [Rare]", "Wraith [Rare]", "Xeno [Rare]", "Xenoshot [Godly]", "iRevolver [Rare]"}
local KnifeMap = {["Tropical [Rare]"]="Tropical_K_2025", ["Chroma Seer [Godly]"]="SeerChroma", ["Cane [Rare]"]="Cane", ["Chroma Fang [Godly]"]="FangChroma", ["Eternalcane [Godly]"]="EternalCane", ["Corrupt [Unique]"]="Sorry", ["Xenoknife [Godly]"]="XenoKnife", ["Snowflakes [Rare]"]="Snowflakes_K_2020", ["Vortex [Rare]"]="Vortex", ["Saw [Godly]"]="Saw", ["Spider [Godly]"]="Spider", ["Clockwork [Godly]"]="Clockwork", ["Chroma Sunset [Godly]"]="SunsetKnifeChroma", ["Space [Rare]"]="Space", ["Splash [Legendary]"]="Splash", ["Nether [Rare]"]="Nether", ["Cavern [Legendary]"]="Cavern_K_2019", ["Heat [Godly]"]="Heat", ["Snowflake [Godly]"]="Snowflake", ["Sweet [Godly]"]="Sweet", ["Australis [Godly]"]="AuroraKnife", ["Plasmablade [Godly]"]="Plasmablade", ["Magma [Rare]"]="MagmaK", ["Scratch [Legendary]"]="Scratch", ["Hallow's Blade [Godly]"]="HallowsBlade", ["Scratch Blue [Legendary]"]="ScratchBlue", ["Makeshift [Rare]"]="Survivors_K_2022", ["Chroma Ornament [Godly]"]="BaubleKnifeChroma", ["JD [Legendary]"]="JD", ["Snowy [Rare]"]="Snowy2017", ["Chroma Icecream [Godly]"]="IcecreamChroma", ["Sakura [Godly]"]="Sakura_K", ["Red Seer [Godly]"]="RedSeer", ["BattleAxe II [Godly]"]="BattleAxe2", ["Pop Art [Rare]"]="PopArt_K_2025", ["Shiny [Legendary]"]="MLG", ["Ginger [Rare]"]="Ginger", ["Prince [Classic]"]="TimeKnife", ["Icecream [Godly]"]="Icecream", ["Eternal II [Godly]"]="Eternal2", ["Musical [Rare]"]="Musical", ["Cursed [Legendary]"]="Cursed_K_2024", ["Fang [Godly]"]="Fang", ["Storm [Rare]"]="Storm_K_2024", ["Ghostblade [Godly]"]="Ghostblade", ["Ginger [Legendary]"]="Ginger_K_2018", ["Traveler [Legendary]"]="Traveler_K_2023", ["Witched [Legendary]"]="Witched", ["Nova [Rare]"]="Nova", ["Cowboy [Rare]"]="Cowboy_K_2026", ["Chill [Godly]"]="Chill", ["Blue Elite [Legendary]"]="EliteBlue", ["Vampire [Rare]"]="VampireK2018", ["Tree [Legendary]"]="Tree", ["BattleAxe [Godly]"]="BattleAxe", ["Orange Seer [Godly]"]="OrangeSeer", ["Alienbeam [Godly]"]="UFOKnife", ["Eternal IV [Godly]"]="Eternal4", ["Plasmite [Legendary]"]="Plasmite", ["Heart Wand [Godly]"]="HeartWand", ["Floral [Rare]"]="Floral_K_2023", ["Painted [Rare]"]="Painted_K_2023", ["Chroma Alienbeam [Godly]"]="UFOKnifeChroma", ["Molten [Rare]"]="MoltenKnife", ["Midnight [Legendary]"]="Midnight", ["Curse [Rare]"]="Runic_K_2022", ["Blood [Classic]"]="BloodKnife", ["Ripper [Legendary]"]="Ripper_K_2020", ["Logchopper [Ancient]"]="Logchopper", ["Icicles [Rare]"]="Icicles_K_2018", ["Candy [Godly]"]="Candy", ["Icecracker [Legendary]"]="Icecracker_K_2020", ["Aquarium [Legendary]"]="Aquarium_K_2025", ["Shadow [Classic]"]="ShadowKnife", ["Bones [Rare]"]="Bones_K_2020", ["Bioblade [Godly]"]="Bioblade", ["Chroma Heart Wand [Godly]"]="HeartWandChroma", ["Chroma Sweet [Godly]"]="SweetChroma", ["Squire [Rare]"]="Squire", ["Bats [Rare]"]="Bats", ["Broken [Legendary]"]="Broken_K_2023", ["Frostsaber [Godly]"]="Frostsaber", ["Chroma Evergreen [Godly]"]="TreeKnife2023Chroma", ["Chroma Snow Dagger [Godly]"]="SnowDaggerChroma", ["Chroma Slasher [Godly]"]="SlasherChroma", ["Yellow Seer [Godly]"]="YellowSeer", ["Snow Dagger [Godly]"]="SnowDagger", ["Pixel [Godly]"]="Pixel", ["Bio [Rare]"]="Bio_K_2023", ["Peppermint [Godly]"]="Peppermint", ["Damp [Rare]"]="Damp", ["Krypto [Rare]"]="Krypto", ["Seer [Godly]"]="TheSeer", ["Sleigh [Rare]"]="Sleigh_K_2024", ["Xeno [Rare]"]="Xeno_K_2025", ["Spectrum [Rare]"]="Spectrum", ["Santa's Spirit [Legendary]"]="SantasSpirit", ["Evergreen [Godly]"]="TreeKnife2023", ["Korblox [Rare]"]="Korblox", ["Cookiecane [Godly]"]="Gingermint_K", ["Chromatic [Legendary]"]="Chromatic_K_2023", ["Purple Seer [Godly]"]="PurpleSeer", ["Frostfade [Legendary]"]="Frostfade_K_2023", ["Chroma Gemstone [Godly]"]="GemstoneChroma", ["Green Fire [Legendary]"]="GreenFire", ["Celestial [Ancient]"]="Celestial", ["Fade [Legendary]"]="Fade", ["Frozen [Legendary]"]="Frozen_K_2025", ["Green Elite [Legendary]"]="EliteGreen", ["Bloom [Godly]"]="Bloom", ["Bubbles [Legendary]"]="Bubbles_K_2026", ["Splitter [Classic]"]="Knife1", ["Watcher [Rare]"]="Watcher_K_2021", ["Overseer [Legendary]"]="OverseerKnife", ["Virtual [Godly]"]="Virtual", ["Santa's Magic [Legendary]"]="SantasMagic", ["Reaver [Godly]"]="Reaver_Godly", ["Tides [Godly]"]="Tides", ["Latte [Legendary]"]="Latte_K_2023", ["Yummy [Rare]"]="Sweet_K_2026", ["Icecrusher [Godly]"]="IceHammer_Godly", ["Ghost [Classic]"]="GhostKnife", ["Chroma Snowstorm [Godly]"]="SnowstormChroma", ["Candleflame [Godly]"]="Candleflame", ["Chroma Candleflame [Godly]"]="CandleflameChroma", ["Pearl [Godly]"]="Pearl_K", ["Black [Rare]"]="Dew", ["Eternal III [Godly]"]="Eternal3", ["Eternal [Godly]"]="Eternal", ["Magma 2021 [Rare]"]="Magma_K_2021", ["Cotton Candy [Legendary]"]="CottonCandy", ["Chroma Deathshard [Godly]"]="DeathshardChroma", ["Chroma Saw [Godly]"]="SawChroma", ["Ice Shard [Godly]"]="IceShard", ["Boneblade [Godly]"]="Boneblade", ["Green Marble [Rare]"]="GreenMarble", ["Red Fire [Legendary]"]="RedFire", ["Portal [Rare]"]="Portal_K_2020", ["Gingerscythe [Godly]"]="Gingerscythe_Godly", ["Iceflake [Godly]"]="Iceflake", ["Nightstar [Legendary]"]="Constellation_K_2024", ["Waves [Godly]"]="Waves_K", ["Palms [Legendary]"]="Palms_K_2024", ["Beachy [Godly]"]="Beachy", ["Spring [Rare]"]="Spring_K_2024", ["Golden [Legendary]"]="Golden_K_2026", ["Cookieblade [Godly]"]="Cookieblade", ["Zombified [Rare]"]="Zombified_K_2022", ["Chroma Heat [Godly]"]="HeatChroma", ["Heartblade [Godly]"]="Heartblade", ["Heart [Rare]"]="Heart_K_2023", ["Rune [Legendary]"]="Rune", ["Ornament [Godly]"]="BaubleKnife", ["Rainbow [Godly]"]="Rainbow_K", ["Dungeon [Rare]"]="Dungeon", ["Vampire's Edge [Godly]"]="VampiresEdge", ["Gingerblade [Godly]"]="Gingerblade", ["Vampire's Axe [Ancient]"]="VampireAxe", ["Phantom [Godly]"]="Phantom2022", ["Batwing [Ancient]"]="Scythe", ["Nightblade [Godly]"]="Nightblade", ["Starry [Rare]"]="Starry_K_2021", ["Emerald [Legendary]"]="Emerald", ["Sunset [Godly]"]="SunsetKnife", ["Robot [Rare]"]="Robot_K_2024", ["Wraith [Rare]"]="Wraith_K_2022", ["Deep Sea [Rare]"]="DeepSea", ["Elderwood Blade [Godly]"]="ElderwoodKnife", ["Old Glory [Godly]"]="AmericaSword", ["Traveler's Axe [Ancient]"]="TravelerAxe", ["Spearmint [Rare]"]="Spearmint_K_2025", ["Darksword [Godly]"]="Darksword", ["Bat [Godly]"]="ZombieBat", ["Swirly Blade [Godly]"]="SwirlyBlade", ["Fusion [Legendary]"]="Fusion", ["Candy Swirl [Rare]"]="CandySwirl_K_2019", ["Icewing [Ancient]"]="Icewing", ["Kraken [Rare]"]="Kraken_K_2024", ["Frostflame [Rare]"]="Frostflame_K_2024", ["Aurora [Legendary]"]="Aurora_K_2021", ["Nik's Scythe [Ancient]"]="NikKnife", ["Purple [Rare]"]="Doritos", ["Icebreaker [Ancient]"]="Icebreaker", ["Gemstone [Godly]"]="Gemstone", ["Turkey [Godly]"]="Turkey2023", ["Blue Seer [Godly]"]="BlueSeer", ["Gingerbread [Rare]"]="Gingerbread2017", ["Eggblade [Godly]"]="Eggblade", ["Pier [Rare]"]="Pier_K_2026", ["Swirl [Rare]"]="Swirl_K_2021", ["Deathshard [Godly]"]="Deathshard", ["Galaxy [Rare]"]="Galaxy", ["Swirly Axe [Ancient]"]="SwirlyAxe", ["Chroma Beachy [Godly]"]="BeachyChroma", ["Chroma Cookiecane [Godly]"]="Gingermint_KChroma", ["Pumpking [Godly]"]="Pumpking", ["Hallowscythe [Ancient]"]="Hallowscythe", ["Rainbow [Rare]"]="Rainbow", ["Snakebite [Rare]"]="SnakebiteK", ["Spirit [Godly]"]="WraithKnife", ["Flames [Godly]"]="Flames", ["Beach [Legendary]"]="Beach_K_2023", ["Silent Night [Rare]"]="SilentNight_K_2020", ["Gingercookie [Rare]"]="Gingercookie_K_2025", ["Icecrusher [Ancient]"]="IceHammer_Ancient", ["Chroma Elderwood Blade [Godly]"]="ElderwoodKnifeChroma", ["Jack [Rare]"]="Jack", ["Cane 2018 [Rare]"]="Cane_K_2018", ["Gingerscythe [Ancient]"]="Gingerscythe_Ancient", ["Elderwood Scythe [Ancient]"]="ElderwoodScythe", ["Frostbite [Godly]"]="Frostbite", ["Chroma Tides [Godly]"]="TidesChroma", ["Prismatic [Godly]"]="Prismatic", ["Xmas [Godly]"]="Xmas", ["Hologram [Rare]"]="Hologram_K_2025", ["Waves [Rare]"]="Waves_K_2024", ["Ice Dragon [Godly]"]="IceDragon", ["Flowerwood [Godly]"]="FlowerwoodKnife", ["Vampire [Legendary]"]="Vampire_K_2022", ["Abstract [Rare]"]="Abstract", ["Cupid [Legendary]"]="Cupid_K_2026", ["Bunnies [Legendary]"]="Bunnies_K_2025", ["Chroma Boneblade [Godly]"]="BonebladeChroma", ["Nebula [Godly]"]="Nebula", ["Spectral [Legendary]"]="Spectral_K_2021", ["Energized [Legendary]"]="Energized_K_2025", ["Winter's Edge [Godly]"]="WintersEdge", ["Aurora [Rare]"]="Aurora_K_2019", ["Elite [Legendary]"]="Elite", ["Skulls [Legendary]"]="Skulls", ["Sharky [Rare]"]="Sharky_K_2024", ["Slasher [Godly]"]="Slasher", ["Predator [Legendary]"]="PredatorKnife", ["Hallow's Edge [Godly]"]="Hallow", ["Chroma Gingerblade [Godly]"]="GingerbladeChroma", ["Snowstorm [Godly]"]="Snowstorm"}
local GunMap = {["Cursed [Legendary]"]="Cursed_G_2024", ["Sunny [Rare]"]="Sunny_G_2025", ["Shadow [Legendary]"]="Shadow_G_2026", ["Ritual [Rare]"]="Ritual_G_2024", ["Chroma Constellation [Godly]"]="ConstellationChroma", ["Sunset [Rare]"]="Sunset_G_2026", ["Plasmabeam [Godly]"]="Plasmabeam", ["Sunrise [Godly]"]="SunsetGun", ["Ghost [Legendary]"]="GhostG2018", ["Ripper [Legendary]"]="Ripper_G_2020", ["Harvester [Ancient]"]="Harvester", ["Green Luger [Godly]"]="GreenLuger", ["Blaster [Godly]"]="Blaster", ["Soul [Godly]"]="WraithGun", ["Darkbringer [Godly]"]="Darkbringer", ["Chroma Vampire's Gun [Godly]"]="VampireGunChroma", ["Silent Night [Rare]"]="SilentNight_G_2020", ["Snowcannon [Godly]"]="Snowcannon", ["Constellation [Godly]"]="Constellation", ["Darkshot [Godly]"]="Darkshot", ["Aurora [Rare]"]="Aurora_G_2019", ["Ginger Luger [Godly]"]="GingerLuger", ["Vampire's Gun [Godly]"]="VampireGun", ["Aquarium [Legendary]"]="Aquarium_G_2025", ["Chroma Blizzard [Godly]"]="BlizzardChroma", ["Elderwood Revolver [Godly]"]="ElderwoodGun", ["Blossom [Godly]"]="Blossom_G", ["Tree [Legendary]"]="TreeGun", ["Sugar [Godly]"]="Sugar", ["Universe [Legendary]"]="Universe", ["Chroma Laser [Godly]"]="LaserChroma", ["Frostfade [Legendary]"]="Frostfade_G_2023", ["Ginger [Legendary]"]="Ginger_G_2018", ["Icebeam [Godly]"]="Icebeam", ["Lightbringer [Godly]"]="Lightbringer", ["Traveler's Gun [Godly]"]="TravelerGun", ["Makeshift [Godly]"]="Makeshift", ["Gingercookie [Rare]"]="Gingercookie_G_2025", ["Splash [Legendary]"]="Splash_G", ["Darkgun [Rare]"]="Dark_G_2023", ["America [Classic]"]="AmericaGun", ["Viper [Legendary]"]="Viper", ["Neon 2025 [Rare]"]="Neon_G_2025", ["Ice Camo [Rare]"]="IceCamo_G_2021", ["Chroma Snowcannon [Godly]"]="SnowcannonChroma", ["Molten [Rare]"]="Molten", ["Dartbringer [Unique]"]="Dartbringer", ["Ace [Rare]"]="Ace", ["Candy Swirl [Rare]"]="CandySwirl_G_2019", ["Magma [Rare]"]="Magma_G_2021", ["Jinglegun [Godly]"]="Jinglegun", ["Red Luger [Godly]"]="RedLuger", ["Mummy [Rare]"]="Mummy", ["Ginger [Rare]"]="GingerGun", ["Rainbow [Rare]"]="RainbowGun", ["Icedriller [Legendary]"]="Icedriller_G_2020", ["Hacker [Rare]"]="Hacker", ["Borealis [Godly]"]="AuroraGun", ["Frozen [Legendary]"]="Frozen_G_2025", ["Snowflake [Rare]"]="Snowflake_G_2023", ["Gingermint [Godly]"]="Gingermint_G", ["Ghostfire [Rare]"]="Ghostfire_G_2022", ["Shark [Godly]"]="Shark", ["Prince [Rare]"]="Prince_G_2026", ["Rupture [Legendary]"]="Bleed", ["SharkSeeker [Unique]"]="SharkSeeker", ["Snakebite [Rare]"]="SnakebiteG", ["Cavern [Legendary]"]="Cavern_G_2019", ["Watcher [Rare]"]="Watcher_G_2021", ["Luger [Godly]"]="Luger", ["Cane [Rare]"]="CaneGun", ["Chroma Evergun [Godly]"]="TreeGun2023Chroma", ["Bacon [Rare]"]="Bacon", ["Lugercane [Godly]"]="Lugercane", ["Laser [Godly]"]="Laser", ["Frostflame [Rare]"]="Frostflame_G_2024", ["Flora [Godly]"]="Flora", ["Swirly Gun [Godly]"]="SwirlyGun", ["Heartbreak [Rare]"]="Heartbreak_G_2026", ["Butterflies [Rare]"]="Butterflies_G_2025", ["iRevolver [Rare]"]="iRevolver", ["Vampire [Rare]"]="VampireG2018", ["Rainbow Gun [Godly]"]="Rainbow_G", ["Starry [Rare]"]="Starry_G_2021", ["Sparkle [Legendary]"]="Sparkle", ["Predator [Legendary]"]="Predator", ["Hallowgun [Godly]"]="Hallowgun", ["Blizzard [Godly]"]="Blizzard", ["Energized [Legendary]"]="Energized_G_2025", ["Chroma Treat [Godly]"]="TreatChroma", ["Chroma Swirly Gun [Godly]"]="SwirlyGunChroma", ["Iceblaster [Godly]"]="Iceblaster", ["Nuke [Rare]"]="Nuke_G_2023", ["Cane 2018 [Rare]"]="Cane_G_2018", ["Chroma Shark [Godly]"]="SharkChroma", ["Golden [Classic]"]="GoldenGun", ["Aurora [Legendary]"]="Aurora_G_2021", ["Vampire [Legendary]"]="Vampire_G_2022", ["Palms [Legendary]"]="Palms_G_2024", ["Tree [Rare]"]="Tree_G_2022", ["Chroma Bauble [Godly]"]="BaubleChroma", ["Toxic [Rare]"]="ToxicG", ["Arctic [Legendary]"]="Arctic_G_2022", ["Ghastly [Rare]"]="Ghastly_G_2023", ["Spectre [Godly]"]="Spectre2022", ["Sands [Godly]"]="Sands", ["Chroma Traveler's Gun [Godly]"]="TravelerGunChroma", ["Chroma Raygun [Godly]"]="RaygunChroma", ["Cowboy [Classic]"]="Gun1", ["Nightfire [Rare]"]="Nightfire", ["Wraith [Rare]"]="Wraith_G_2022", ["Evergun [Godly]"]="TreeGun2023", ["Ocean [Godly]"]="Ocean_G", ["Chroma Luger [Godly]"]="LugerChroma", ["Chroma Sunrise [Godly]"]="SunsetGunChroma", ["Pop Art [Rare]"]="PopArt_G_2025", ["Floral [Rare]"]="Floral_G_2024", ["Gingerscope [Ancient]"]="Gingerscope", ["Amerilaser [Godly]"]="Amerilaser", ["Bauble [Godly]"]="Bauble", ["Nightsky [Legendary]"]="Constellation_G_2024", ["Latte [Legendary]"]="Latte_G_2023", ["Chroma Lightbringer [Godly]"]="ChromaLightbringer", ["Neon 2023 [Rare]"]="Neon_G_2023", ["Galactic [Rare]"]="Galactic", ["Spectral [Legendary]"]="Spectral_G_2021", ["Laser [Classic]"]="Disint", ["Xenoshot [Godly]"]="XenoGun", ["Gingerbread [Rare]"]="Gingerbread_G_2022", ["Traveler [Legendary]"]="Traveler_G_2023", ["Minty [Godly]"]="Minty", ["Chromatic [Legendary]"]="Chromatic_G_2023", ["Spitfire [Rare]"]="Spitfire", ["Imbued [Rare]"]="Imbued", ["Icepiercer [Ancient]"]="Icepiercer", ["Overseer [Legendary]"]="Overseer", ["Candleflame [Rare]"]="Candleflame_G_2024", ["Chroma Darkbringer [Godly]"]="ChromaDarkbringer", ["Icicles [Rare]"]="Icicles_G_2018", ["Xeno [Rare]"]="Xeno_G_2025", ["Chroma Sands [Godly]"]="SandsChroma", ["Sun [Rare]"]="Sunset_G_2023", ["Monster [Rare]"]="Monster", ["Flowerwood Gun [Godly]"]="FlowerwoodGun", ["Treat [Godly]"]="Treat", ["Ghosts [Rare]"]="Ghosts_G_2020", ["Raygun [Godly]"]="Raygun"}

local function b64decode(data)
    local decoders = {}
    if crypt and crypt.base64decode then table.insert(decoders, function(s) return crypt.base64decode(s) end) end
    if base64_decode then table.insert(decoders, base64_decode) end
    if syn and syn.crypt and syn.crypt.base64 and syn.crypt.base64.decode then
        table.insert(decoders, function(s) return syn.crypt.base64.decode(s) end)
    end
    for _, fn in ipairs(decoders) do
        local ok, res = pcall(fn, data)
        if ok and type(res) == "string" and #res > 100 then return res end
    end
    -- pure lua fallback
    local b = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    data = string.gsub(data, "[^" .. b .. "=]", "")
    return (data:gsub(".", function(x)
        if x == "=" then return "" end
        local r, f = "", (b:find(x) - 1)
        for i = 6, 1, -1 do r = r .. (f % 2 ^ i - f % 2 ^ (i - 1) > 0 and "1" or "0") end
        return r
    end):gsub("%d%d%d?%d?%d?%d?%d?%d?", function(x)
        if #x ~= 8 then return "" end
        local c = 0
        for i = 1, 8 do c = c + (x:sub(i, i) == "1" and 2 ^ (8 - i) or 0) end
        return string.char(c)
    end))
end

local SKINS_B64_CHUNKS = {
    "eyJUcm9waWNhbF9LXzIwMjUiOnsidCI6IktuaWZlIiwiciI6IlJhcmUiLCJubSI6IlRyb3BpY2FsIiwiaW1nIjoicmJ4dGh1bWI6Ly90eXBlPUFzc2V0Jnc9MTUwJmg9MTUwJmlkPTExMTI5MTk2Mjg5OTQ1NyIsInNyYyI6Im9sZCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiUmVmbGVjdGFuY2UiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC40LDMsMC43XSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTAxOTk3IiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTEzNDk3OTA5OTMwNzkwIiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV19LCJTZWVyQ2hyb21hIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiQ2hyb21hIFNlZXIiLCJpbWciOiJyYnhhc3NldGlkOi8vMzE4NDE0MDMyMSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC41LDMuMSwxXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuNywwLjkxLDFdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQ/aWQ9MTU2MDkyMjM4IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzMxODQwNTk3MTgifX0seyJjIjoiRGVjYWwiLCJuIjoiQ2hyb21hIiwicCI6eyJUcmFuc3BhcmVuY3kiOjAsIkNvbG9yMyI6WyJDIiwwLjkyNzk5LDAsMV0sIkZhY2UiOlsiRSIsIk5vcm1hbElkIiwiTGVmdCJdLCJaSW5kZXgiOjEsIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vMzE4NDA2MTM3NCJ9LCJ0IjpbIkNocm9tYURlY2FsIl19XX0sImNoIjp0cnVlLCJnIjpbMC4wNjEsLTEsMC4yLDEsMCwwLDAsMSwwLDAsMCwxXX0sIkN1cnNlZF9HXzIwMjQiOnsidCI6Ikd1biIsInIiOiJMZWdlbmRhcnkiLCJubSI6IkN1cnNlZCIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTIyODU1NzY4NjkzNDU0Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbW9vdGhQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yLDEuODMsMS4wM119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLjUsMS41LDEuNV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDEzOTIiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTM0OTc4OTU5NjU4Nzc4In19XX0sImciOlswLC0wLjcsLTAuMywxLDAsMCwwLDAsLTEsMCwxLDBdfSwiU3VubnlfR18yMDI1Ijp7InQiOiJHdW4iLCJyIjoiUmFyZSIsIm5tIjoiU3VubnkiLCJpbWciOiJyYnh0aHVtYjovL3R5cGU9QXNzZXQmdz0xNTAmaD0xNTAmaWQ9OTM5MDYyNzkwMzgzOTkiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzEwNTkzNzYyMjA5MDM0NyIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MTgwNzQiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNsYXRlIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMS44MywwLjk1LDAuMzI1XX19LCJhMSI6WzAsLTAuMTUsLTAuMDUsMWUtMDUsLTAuNzY2MDcsMC42NDI3NiwwLDAuNjQyNzYsMC43NjYwNywtMSwwLDFlLTA1XSwiZyI6WzAuNjk5NzMsLTAuMzA1OTgsMC4wMDEwOSwwLDAsMSwwLDEsMCwtMSwwLDBdfSwiQ2FuZSI6eyJ0IjoiS25pZmUiLCJyIjoiUmFyZSIsIm5tIjoiQ2FuZSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MzMxMTQwNzQ2Iiwic3JjIjoib2xkIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiRGlhbW9uZFBsYXRlIl0sIlJlZmxlY3RhbmNlIjowLjAxLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuNCwzLDAuOF0sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzUzNTk1NzExMDkiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXX0sIkZhbmdDaHJvbWEiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJDaHJvbWEgRmFuZyIsImltZyI6InJieGFzc2V0aWQ6Ly8zMTg3Mzk3ODUwIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4zODgyNCwwLjM3MjU1LDAuMzg0MzFdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkNvbmNyZXRlIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC45NCwzLjA5LDAuNzVdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC40LDAuMzcsMC4zN10sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTE3NTAwMjQxIiwiVGV4dHVyZUlkIjoiIn19LHsiYyI6IkRlY2FsIiwibiI6IkNocm9tYSIsInAiOnsiVHJhbnNwYXJlbmN5IjowLCJDb2xvcjMiOlsiQyIsMCwwLjQ2MjU2LDFdLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIkZyb250Il0sIlpJbmRleCI6MSwiVGV4dHVyZSI6InJieGFzc2V0aWQ6Ly8zMTY3MDU3MzkxIn0sInQiOlsiQ2hyb21hRGVjYWwiXX1dfSwiYTEiOlswLDAsMCwtMC4wMzk1NywtMC4wMDA1LC0wLjk5OTIyLDAuMDE3NjgsMC45OTk4NCwtMC4wMDEyLDAuOTk5MDYsLTAuMDE3NzEsLTAuMDM5NTVdLCJjaCI6dHJ1ZSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjM4ODI0LDAuMzcyNTUsMC4zODQzMV0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQ29uY3JldGUiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjk0LDMuMDksMC43NV19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjQsMC4zNywwLjM3XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMTc1MDAyNDEiLCJUZXh0dXJlSWQiOiIifX0seyJjIjoiRGVjYWwiLCJuIjoiQ2hyb21hIiwicCI6eyJUcmFuc3BhcmVuY3kiOjAsIkNvbG9yMyI6WyJDIiwwLDEsMC4xODA2NV0sIkZhY2UiOlsiRSIsIk5vcm1hbElkIiwiRnJvbnQiXSwiWkluZGV4IjoxLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzMxNjcwNTczOTEifSwidCI6WyJDaHJvbWFEZWNhbCJdfV19LCJnIjpbMCwtMC43NSwwLDAsMCwtMSwwLDEsMCwxLDAsMF0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiRXRlcm5hbENhbmUiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJFdGVybmFsY2FuZSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9NDQ4ODM5MTQxMSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMuMTUsMC44XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuOTUsMC45NSwwLjk1XSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzMxMzI5MjM3NzkiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTQ0ODgzNzQ4MDQifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLjE1LDAuOF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjk1LDAuOTUsMC45NV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8zMTMyOTIzNzc5IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD00NDg4Mzc0ODA0In19XX0sImciOlswLjAxNzc0LC0xLjIxNzM5LDAuMDcsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIlNvcnJ5Ijp7InQiOiJLbmlmZSIsInIiOiJVbmlxdWUiLCJubSI6IkNvcnJ1cHQiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTE5Nzg3OTM0MyIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE2MjAxNjUyNiJ9fV19LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE2MjAxNjUyNiJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJTaGFkb3dfR18yMDI2Ijp7InQiOiJHdW4iLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJTaGFkb3ciLCJpbWciOiJyYnh0aHVtYjovL3R5cGU9QXNzZXQmdz0xNTAmaD0xNTAmaWQ9MTMxMjg5ODA3Njc0MTEyIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly8xMDU2OTc2NTk3MjI1OTUiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTE4MDc0IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbGF0ZSJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDEuODMsMC45NSwwLjMyNV19fSwiYTEiOlswLC0wLjE1LC0wLjA1LDFlLTA1LC0wLjc2NjA3LDAuNjQyNzYsMCwwLjY0Mjc2LDAuNzY2MDcsLTEsMCwxZS0wNV0sImciOlswLjY5OTczLC0wLjMwNTk4LDAuMDAxMDksMCwwLDEsMCwxLDAsLTEsMCwwXX0sIlhlbm9LbmlmZSI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6Ilhlbm9rbmlmZSIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD0xMTUwMjE3NTY3NjcxODIiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTEzNjUxOTczODY1MzkzIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTM2NjE5NjgwMjM2OTc3IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yMDQxMSwzLjkxOTA4LDAuNzQzMDddfX0sImgiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzExMzY1MTk3Mzg2NTM5MyIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzEzNjYxOTY4MDIzNjk3NyIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMjA0MTEsMy45MTkwOCwwLjc0MzA3XX19LCJnIjpbMCwtMS4xLDAsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIlJpdHVhbF9HXzIwMjQiOnsidCI6Ikd1biIsInIiOiJSYXJlIiwibm0iOiJSaXR1YWwiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTEyMjAyMTE5OTA3NDc0OSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMS41LDEuNSwxLjVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzEyMjQ5OTYwNjI0MTQ1MCJ9fV19LCJnIjpbMCwtMC43LC0wLjMsMSwwLDAsMCwwLC0xLDAsMSwwXX0sIkNvbnN0ZWxsYXRpb25DaHJvbWEiOnsidCI6Ikd1biIsInIiOiJHb2RseSIsIm5tIjoiQ2hyb21hIENvbnN0ZWxsYXRpb24iLCJpbWciOiJyYnh0aHVtYjovL3R5cGU9QXNzZXQmdz0xNTAmaD0xNTAmaWQ9OTg1MTcxMDkxNTU4NzgiLCJzcmMiOiJmdWxsIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJDYXN0U2hhZG93Ijp0cnVlLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiUmVmbGVjdGFuY2UiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC41MzcsMS41ODMsMi4zNjddLCJUcmFuc3BhcmVuY3kiOjB9LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiTWVzaElkIjoicmJ4YXNzZXRpZDovLzEyNDU5ODQwMjkyNzk1OCIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDAuMTAxMjMsMC4xMDEyMywwLjEwMTIzXSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzEyMzYwMzMyNzYzNTI0NCIsIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXX19LHsiYyI6IkRlY2FsIiwibiI6IkNocm9tYSIsInAiOnsiQ29sb3IzIjpbIkMiLDEsMC4wMzUyOSwwXSwiRmFjZSI6WyJFIiwiTm9ybWFsSWQiLCJMZWZ0Il0sIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vOTc2NzIwMjg0Mzk0NTciLCJUcmFuc3BhcmVuY3kiOjAsIlpJbmRleCI6MX19XX0sImExIjpbMCwtMC41MTI5NCwwLjIzMDU4LDEsMCwwLDAsMC42NDI3NiwwLjc2NjA3LDAsLTAuNzY2MDcsMC42NDI3Nl0sImNoIjp0cnVlLCJnIjpbMC4wLC0wLjQyMzEsMC43NzMsMS4wLDAuMCwwLjAsMC4wLDEuMCwwLjAsMC4wLDAuMCwxLjBdfSwiU25vd2ZsYWtlc19LXzIwMjAiOnsidCI6IktuaWZlIiwiciI6IlJhcmUiLCJubSI6IlNub3dmbGFrZXMiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTYxMjMzMzgxMDIiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJEaWFtb25kUGxhdGUiXSwiUmVmbGVjdGFuY2UiOjAuMDEsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC40LDMsMC43XSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vOTMwODkwNjMxMCIsIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXX19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdfSwiVm9ydGV4Ijp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJWb3J0ZXgiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTIzNTM3MTUwOCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTIzNTM0NzgyNSJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXX0sIlNhdyI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IlNhdyIsImltZyI6InJieGFzc2V0aWQ6Ly8zMTg3Mzk3OTkxIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjUsMywwLjhdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC41LDAuNSwwLjU1XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0P2lkPTE2ODExOTY5OCIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldD9pZD0xNjgxMTk3MzYifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNSwzLDAuOF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjUsMC41LDAuNTVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQ/aWQ9MTY4MTE5Njk4IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0P2lkPTE2ODExOTczNiJ9fV19LCJnIjpbLTAuMSwtMS4xLDAuMiwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiU3Vuc2V0X0dfMjAyNiI6eyJ0IjoiR3VuIiwiciI6IlJhcmUiLCJubSI6IlN1bnNldCIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD0xMjA5MDc2MDE5MTY3MzUiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzExODE4OTQyODc3NzA1NCIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MTgwNzQiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNsYXRlIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMS44MywwLjk1LDAuMzI1XX19LCJhMSI6WzAsLTAuMTUsLTAuMDUsMWUtMDUsLTAuNzY2MDcsMC42NDI3NiwwLDAuNjQyNzYsMC43NjYwNywtMSwwLDFlLTA1XSwiaCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTE4MTg5NDI4Nzc3MDU0IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkxODA3NCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU2xhdGUiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwxLjgzLDAuOTUsMC4zMjVdfX0sImciOlswLjY5OTczLC0wLjMwNTk4LDAuMDAxMDksMCwwLDEsMCwxLDAsLTEsMCwwXSwic291bmRzIjpbeyJuIjoiR3Vuc2hvdCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjowLjcsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEwMjA5ODAzIiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX0seyJuIjoiUmVsb2FkIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJyYnhhc3NldGlkOi8vNDc1MzQxNDE5OSIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIlBsYXNtYWJlYW0iOnsidCI6Ikd1biIsInIiOiJHb2RseSIsIm5tIjoiUGxhc21hYmVhbSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTAwMTQ3MTczNDMiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzEwMDE1MjA4MjAxIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vOTcwMjc1NTE4NiIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6ZmFsc2UsIlNpemUiOlsiViIsMC4zNjQ3OCwxLjA4MzIxLDIuMTc2OTJdfX0sImExIjpbMC4wNjQyOSwwLjA1NjQ3LDAuMTkxODcsMSwwLDAsMCwwLjI5MjMyLDAuOTU2MzIsMCwtMC45NTYzMiwwLjI5MjMyXSwiZyI6WzAuMCwtMC4zMDI5LDAuNjk1MywxLjAsMC4wLDAuMCwwLjAsMS4wLDAuMCwwLjAsMC4wLDEuMF19LCJTdW5zZXRHdW4iOnsidCI6Ikd1biIsInIiOiJHb2RseSIsIm5tIjoiU3VucmlzZSIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD0xMjk0ODA2NjExMDgzNzQiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQ1OSwxLjM1NSwyLjM0Nl19LCJrIjpbeyJjIjoiRGVjYWwiLCJuIjoiQ2hyb21hIiwicCI6eyJUcmFuc3BhcmVuY3kiOjAuNzUsIkNvbG9yMyI6WyJDIiwxMC4wMTk2MSw5LjEwNTg4LDAuNzg0MzFdLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIkxlZnQiXSwiWkluZGV4IjoxLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzEyMjQ4MDQ5OTQ4MDg1OCJ9fSx7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuMDQ1ODUsMC4wNDU4NSwwLjA0NTg1XSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzEwOTc0MjM5NzU3NDE1MyIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly83MTczMTgwODIxOTY5MCJ9fV19LCJhMSI6WzAsLTAuMiwwLjA4OTkxLDEsMCwwLDAsMC42NDI3NiwwLjc2NjA2LDAsLTAuNzY2MDYsMC42NDI3Nl0sImciOlswLC0wLjMxMjQsMC41OTg5NSwxLDAsMCwwLDEsMCwwLDAsMV19LCJHaG9zdEcyMDE4Ijp7InQiOiJHdW4iLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJHaG9zdCIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MjUxMzc0MTQwNyIsInNyYyI6Im9sZCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbW9vdGhQbGFzdGljIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdLCJUcmFuc3BhcmVuY3kiOjB9LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD03OTQwMTM5MiIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEuNiwxLjYsMS42XSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzI1MTM2NDgxMTQiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fV19LCJnIjpbMCwtMC43LC0wLjMsMSwwLDAsMCwwLC0xLDAsMSwwXX0sIlNwaWRlciI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IlNwaWRlciIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MzE1MTIwNzYwIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMC43LDNdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC41NSwwLjU3LDAuNTJdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTMwMjE2NTk4NCIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MzE1MTIyMDkxIn19LHsiYyI6IlBhcnQiLCJuIjoiRWZmZWN0RnVsbCIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjoxLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yLDMsMC44XX0sInIiOlsxNjQ1LjU3ODEzLDYzNzUuMjY5NTMsNjE3Ni43Mzg3NywtMC4xNjg0NywtMC40MzkxMSwwLjg4MjUsLTAuNzI3OTksMC42NTkwNCwwLjE4ODk1LC0wLjY2NDU3LC0wLjYxMDYxLC0wLjQzMDddfSx7ImMiOiJQYXJ0IiwibiI6IkVmZmVjdENlbnRlciIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjoxLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yLDAuMiwwLjRdfSwiciI6WzE2NDUuNzA5ODQsNjM3NS4wNzE3OCw2MTc2LjkyMTg4LC0wLjE2ODQ3LC0wLjQzOTExLDAuODgyNSwtMC43Mjc5OSwwLjY1OTA0LDAuMTg4OTUsLTAuNjY0NTcsLTAuNjEwNjEsLTAuNDMwN119LHsiYyI6IlBhcnQiLCJuIjoiRWZmZWN0SGFsZiIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjoxLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yLDEuNCwwLjhdfSwiciI6WzE2NDUuNjIyMDcsNjM3NS4yMDM2MSw2MTc2Ljc5OTgsLTAuMTY4NDcsLTAuNDM5MTEsMC44ODI1LC0wLjcyNzk5LDAuNjU5MDQsMC4xODg5NSwtMC42NjQ1NywtMC42MTA2MSwtMC40MzA3XX1dfSwiYTEiOlstMC4wMDE0NywwLjA4NzMyLC0wLjEyMTk2LDAuOTk4MTcsLTAuMDYwNDksLTAuMDAwNzUsMC4wMDYwOCwwLjA4Nzk4LDAuOTk2MSwtMC4wNjAxOSwtMC45OTQyOCwwLjA4ODE4XX0sIkNsb2Nrd29yayI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkNsb2Nrd29yayIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MzYwNjA5NDQxIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMC42NSwzXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEuMSwxLjYsMS4yXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0zNTI1NzE0OTUiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTM1MjU3MDM1NyJ9fV19LCJhMSI6WzAuMDAxNTEsLTAuMTI2OTgsLTAuMTU0NTEsLTAuOTk4NjcsMC4wMzcyNywwLjAzNTY4LC0wLjA0MDk4LC0wLjE1Mjc2LC0wLjk4NzQxLC0wLjAzMTM1LC0wLjk4NzU2LDAuMTU0MDldLCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDAuNjUsM119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLjEsMS42LDEuMl0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MzUyNTcxNDk1IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0zNTI1NzAzNTcifX0seyJjIjoiUGFydCIsIm4iOiJFZmZlY3RGdWxsIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjEsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMy4wNSwwLjhdfSwiciI6Wy02ZS0wNSwwLjA5OTk4LDAuMDAwOTgsMSwwLDAsMCwwLDEsMCwtMSwwXX0seyJjIjoiUGFydCIsIm4iOiJFZmZlY3RIYWxmIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjEsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMS4wNSwwLjhdfSwiciI6Wy02ZS0wNSwwLjEwMDEsMC40MDAzOSwxLDAsMCwwLDAsMSwwLC0xLDBdfSx7ImMiOiJQYXJ0IiwibiI6IkVmZmVjdENlbnRlciIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjoxLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDAuMiwwLjRdfSwiciI6Wy0wLjAwMDEyLDAuMTAwMSwwLjQyNTc4LDEsMCwwLDAsMCwxLDAsLTEsMF19XX0sImciOlswLC0wLjAxMjA2LDEu",
    "MTM2ODcsLTEsMCwwLDAsMCwtMSwwLC0xLDBdLCJzb3VuZHMiOlt7Im4iOiJVbnNoZWF0aCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjIyMjIyNSIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19LHsibiI6IlNsYXNoIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjAuNywiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIyMjIyMTYiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fSx7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIlN1bnNldEtuaWZlQ2hyb21hIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiQ2hyb21hIFN1bnNldCIsImltZyI6InJieGFzc2V0aWQ6Ly8xMTgyMzI0Nzg2MDk3NTUiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiR2xhc3MiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIzNiwzLjg2NiwxLjE4NF19LCJrIjpbeyJjIjoiRGVjYWwiLCJuIjoiR2xvdyIsInAiOnsiVHJhbnNwYXJlbmN5IjowLjU1LCJDb2xvcjMiOlsiQyIsMTAwLjIxNTY4LDEwMC4yMTU2OCwxMDAuMjE1NjhdLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIkxlZnQiXSwiWkluZGV4IjoxLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzk1MDAxNTc1MDc2MTMxIn19LHsiYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC4wNzQsMC4wNzQsMC4wNzRdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTM3MDgyMjg0MDUxNzY0IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzkzNzgyMDE3MjY5Njc3In19LHsiYyI6IkRlY2FsIiwibiI6IkNocm9tYSIsInAiOnsiVHJhbnNwYXJlbmN5IjowLCJDb2xvcjMiOlsiQyIsMC4zMjM0OSwwLDFdLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIkxlZnQiXSwiWkluZGV4IjowLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzcwNTM4MjIzODg1MTI3In0sInQiOlsiQ2hyb21hRGVjYWwiXX1dfSwiY2giOnRydWUsImciOlswLC0xLjE5OTgxLC0wLjAzNzk0LDEsMCwwLDAsMSwwLDAsMCwxXX0sIlNwYWNlIjp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJTcGFjZSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MzE4MzYwNzQ0MiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMzE4MzQwNDIzMiJ9fV19LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMzE4MzQwNDIzMiJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJTcGxhc2giOnsidCI6IktuaWZlIiwiciI6IkxlZ2VuZGFyeSIsIm5tIjoiU3BsYXNoIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0yMzUzNzE0MzkiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0yMzUzNDM3OTUifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0yMzUzNDM3OTUifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiUmlwcGVyX0dfMjAyMCI6eyJ0IjoiR3VuIiwiciI6IkxlZ2VuZGFyeSIsIm5tIjoiUmlwcGVyIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD01ODY2NDYwNTkxIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbW9vdGhQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yLDEuODMsMS4wM119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLjUsMS41LDEuNV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDEzOTIiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTU4NjYzNzM3OTcifX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJIYXJ2ZXN0ZXIiOnsidCI6Ikd1biIsInIiOiJBbmNpZW50Iiwibm0iOiJIYXJ2ZXN0ZXIiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTc4MDA4NDc1MzQiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiVGV4dHVyZUlEIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD03Nzc1MjQ1NTUxIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNzc3NTAyNzQxMyIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwyLjI0NDc2LDAuNjU0OTIsMi44OF19LCJrIjpbeyJjIjoiQmVhbSIsIm4iOiJDdXN0b21CZWFtIiwicCI6eyJGYWNlQ2FtZXJhIjpmYWxzZSwiQ29sb3IiOlsiQ1MiLFswLDAsMSwwXSxbMSwwLDEsMF1dLCJaT2Zmc2V0IjowLCJMaWdodEluZmx1ZW5jZSI6MCwiV2lkdGgwIjowLjIsIldpZHRoMSI6MC4yLCJCcmlnaHRuZXNzIjoxLCJUZXh0dXJlTW9kZSI6WyJFIiwiVGV4dHVyZU1vZGUiLCJTdHJldGNoIl0sIlRleHR1cmUiOiIiLCJFbmFibGVkIjp0cnVlLCJUZXh0dXJlU3BlZWQiOjEsIlRyYW5zcGFyZW5jeSI6WyJOUyIsWzAsMC41LDBdLFsxLDAuNSwwXV0sIlRleHR1cmVMZW5ndGgiOjEsIkxpZ2h0RW1pc3Npb24iOjAuNSwiQ3VydmVTaXplMSI6MCwiU2VnbWVudHMiOjEwLCJDdXJ2ZVNpemUwIjowfX1dfSwiYTEiOlswLjEyOTksMCwwLjA3NSwyZS0wNSwtMC41LC0wLjg2NjAzLDEsLTRlLTA1LDVlLTA1LC02ZS0wNSwtMC44NjYwMywwLjVdLCJoIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRleHR1cmVJRCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzc3NTI0NTU1MSIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzc3NzUwMjc0MTMiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMi4yNDQ3NiwwLjY1NDkyLDIuODhdfSwiayI6W3siYyI6IkJlYW0iLCJuIjoiQ3VzdG9tQmVhbSIsInAiOnsiRmFjZUNhbWVyYSI6ZmFsc2UsIkNvbG9yIjpbIkNTIixbMCwwLDEsMF0sWzEsMCwxLDBdXSwiWk9mZnNldCI6MCwiTGlnaHRJbmZsdWVuY2UiOjAsIldpZHRoMCI6MC4yLCJXaWR0aDEiOjAuMiwiQnJpZ2h0bmVzcyI6MSwiVGV4dHVyZU1vZGUiOlsiRSIsIlRleHR1cmVNb2RlIiwiU3RyZXRjaCJdLCJUZXh0dXJlIjoiIiwiRW5hYmxlZCI6dHJ1ZSwiVGV4dHVyZVNwZWVkIjoxLCJUcmFuc3BhcmVuY3kiOlsiTlMiLFswLDAuNSwwXSxbMSwwLjUsMF1dLCJUZXh0dXJlTGVuZ3RoIjoxLCJMaWdodEVtaXNzaW9uIjowLjUsIkN1cnZlU2l6ZTEiOjAsIlNlZ21lbnRzIjoxMCwiQ3VydmVTaXplMCI6MH19XX0sImciOlswLC0wLjUxMDk0LDAuMzQwNTQsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJBbHRTb3VuZCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MS40LCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJyYnhhc3NldGlkOi8vNzgwODQ3MjY4MiIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19LHsibiI6IlJlbG9hZCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoicmJ4YXNzZXRpZDovLzQ3NTM0MTQxOTkiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fSx7Im4iOiJHdW5zaG90IiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLjQsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6InJieGFzc2V0aWQ6Ly83ODA4NDcyNjgyIiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiTmV0aGVyIjp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJOZXRoZXIiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE5NzY1NzA5OCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE2NjA4OTk5NiJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXX0sIkNhdmVybl9LXzIwMTkiOnsidCI6IktuaWZlIiwiciI6IkxlZ2VuZGFyeSIsIm5tIjoiQ2F2ZXJuIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD00NTM0ODYxMTEwIiwic3JjIjoib2xkIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiRGlhbW9uZFBsYXRlIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuNCwzLDAuN10sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJyYnhhc3NldGlkOi8vOTU3NzI2NTU4IiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vNDUzNDgyMjA5MiIsIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXX19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdfSwiSGVhdCI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkhlYXQiLCJpbWciOiJyYnhhc3NldGlkOi8vMzE4NzQ0NDc1OCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNzY4NjMsMC4xNTY4NiwwLjEwOThdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMi45LDAuOF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjMsMC4zLDAuM10sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTA1MzMzODk0IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMDUzMzQwMDMifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjc2ODYzLDAuMTU2ODYsMC4xMDk4XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDIuOSwwLjhdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC4zLDAuMywwLjNdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEwNTMzMzg5NCIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTA1MzM0MDAzIn19XX0sImciOlswLC0xLjIsMC4xLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJHcmVlbkx1Z2VyIjp7InQiOiJHdW4iLCJyIjoiR29kbHkiLCJubSI6IkdyZWVuIEx1Z2VyIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0zMzIwNDQ2NzkiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMCwwLjU2MDc4LDAuNjExNzZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjUxLDEuMTgsMS4zNV19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMCwwLjcsMF0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEuOCwxLjgsMS44XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD05NTM1NjA5MCIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTI2NTM0ODY2In19XX0sImExIjpbMC4xNSwwLjAzODM1LDAuMzMzMjEsMSwwLDAsMCwwLDEsMCwtMSwwXSwiZyI6WzAsLTAuMjA2LDAuNSwxLDAsMCwwLDEsMCwwLDAsMV19LCJTbm93Zmxha2UiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJTbm93Zmxha2UiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTEyNjg5MzI5NzciLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMywyLjk1LDAuNjVdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC4zLDAuNSwwLjVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTU4MjEyMDU2OSIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9NTgyMTIwODM2In19XX0sImciOlstMC4wNDg1MSwtMS4zMjYwNSwtMC4xNDAyNSwtMC45OTgyNSwwLC0wLjA1OTE5LDAsMSwwLDAuMDU5MTksMCwtMC45OTgyNV19LCJTd2VldCI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IlN3ZWV0IiwiaW1nIjoicmJ4dGh1bWI6Ly90eXBlPUFzc2V0Jnc9MTUwJmg9MTUwJmlkPTEyNjkzNzcxNjk1NDM5NiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly8xMDI1NTI4NDk4NzQ4NzMiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly84ODI1MDY5MjM0MjYwOSIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDAzODksMy40NTM0NCwxLjAwODA3XX19LCJoIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly8xMDI1NTI4NDk4NzQ4NzMiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly84ODI1MDY5MjM0MjYwOSIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDAzODksMy40NTM0NCwxLjAwODA3XX19LCJnIjpbMCwtMSwtMC4wODUxOCwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiQXVyb3JhS25pZmUiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJBdXN0cmFsaXMiLCJpbWciOiJyYnh0aHVtYjovL3R5cGU9QXNzZXQmdz0xNTAmaD0xNTAmaWQ9MTAxMzQzMjU2MDAyMDQ5Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNTYwNzgsMC4xMzMzMywwLjEzMzMzXSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzk3NTIxNTc5OTY4MDcwIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTYwMjUyODcxOTEiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yMjk4OCwzLjc2NTk5LDEuMTUzMzldfX0sImgiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNTYwNzgsMC4xMzMzMywwLjEzMzMzXSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzk3NTIxNTc5OTY4MDcwIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTYwMjUyODcxOTEiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yMjk4OCwzLjc2NTk5LDEuMTUzMzldfX0sImciOlswLC0xLjE5OTgxLC0wLjEwNDc0LDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJQbGFzbWFibGFkZSI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IlBsYXNtYWJsYWRlIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0xMDAxNDY4MDg4MiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly8xMDAxNTEzMDQxNiIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzk3MDI3MzI4NTMiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOmZhbHNlLCJTaXplIjpbIlYiLDAuMzM4MDUsMy42MjI3NSwwLjg0ODQxXX19LCJoIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly8xMDAxNTEzMDQxNiIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzk3MDI3MzI4NTMiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOmZhbHNlLCJTaXplIjpbIlYiLDAuMzM4MDUsMy42MjI3NSwwLjg0ODQxXX19LCJnIjpbMC4wMDI2MSwtMS4yNSwwLjA0OTkzLDAuOTk4NjMsMCwwLjA1MjI5LDAsMSwwLC0wLjA1MjI5LDAsMC45OTg2M10sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiQmxhc3RlciI6eyJ0IjoiR3VuIiwiciI6IkdvZGx5Iiwibm0iOiJCbGFzdGVyIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0zODYyNzczODEiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMCwwLjU2MDc4LDAuNjExNzZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIsMSwxLjldfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC40LDAuNDUsMC41XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD05MjY1NjYxMCIsIlRleHR1cmVJZCI6Imh0dHBzOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTM4NjI2OTk5MiJ9fV19LCJhMSI6WzAuMTUsMC4wNTQ5LDAuMjA0OSwxLDAsMCwwLDAuMTczNjIsMC45ODQ4MSwwLC0wLjk4NDgxLDAuMTczNjJdLCJnIjpbMC4wLC0wLjI4NjEsMC42NjExLDEuMCwwLjAsMC4wLDAuMCwxLjAsMC4wLDAuMCwwLjAsMS4wXX0sIk1hZ21hSyI6eyJ0IjoiS25pZmUiLCJyIjoiUmFyZSIsIm5tIjoiTWFnbWEiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTExMzMzMTc4OTAiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzExMzMzMTc3NDMifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV19LCJTY3JhdGNoIjp7InQiOiJLbmlmZSIsInIiOiJMZWdlbmRhcnkiLCJubSI6IlNjcmF0Y2giLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTUzMTg3MzM3MSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vNTMxODM1MDkxIn19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdfSwiSGFsbG93c0JsYWRlIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiSGFsbG93J3MgQmxhZGUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTExMzI3NzUzMjMiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuOF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjU1LDAuNTUsMC41NTVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQ/aWQ9MTc5MTU1MDU1IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzExMzI3NTA3NTgifX1dfSwiZyI6WzAuMDE3NzQsLTEuMjE3MzksMC4wNywxLDAsMCwwLDEsMCwwLDAsMV19LCJXcmFpdGhHdW4iOnsidCI6Ikd1biIsInIiOiJHb2RseSIsIm5tIjoiU291bCIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9NzUyMzMyNDgwMjE2OTYiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzgwMTAyNzUyNDAzMDg1IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNzk1Mjc1MDc3OTY0MDciLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNsYXRlIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40NTUyMywxLjM3MjcxLDIuMjE5MzFdfX0sImExIjpbMCwtMC4yLDAuMDg5OTEsMSwwLDAsMCwwLjY0Mjc2LDAuNzY2MDYsMCwtMC43NjYwNiwwLjY0Mjc2XSwiZyI6WzAuMCwtMC4zMzY2LDAuNzc5OSwxLjAsMC4wLDAuMCwwLjAsMS4wLDAuMCwwLjAsMC4wLDEuMF19LCJEYXJrYnJpbmdlciI6eyJ0IjoiR3VuIiwiciI6IkdvZGx5Iiwibm0iOiJEYXJrYnJpbmdlciIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9NDc1MTM4NzY3NCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTQ3Mjg0OTQ3ODgiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly80NzMwODEzODUyIiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbGF0ZSJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMzk3NiwxLjYyMDA4LDEuOTYzOTJdfX0sImExIjpbMCwtMC4xODY2LDAuMTIzMjEsMSwwLDAsMCwwLjE3MzYyLDAuOTg0ODEsMCwtMC45ODQ4MSwwLjE3MzYyXSwiaCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTQ3Mjg0OTQ3ODgiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly80NzMwODEzODUyIiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbGF0ZSJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMzk3NiwxLjYyMDA4LDEuOTYzOTJdfX0sImciOlswLC0wLjYwNiwwLjcsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJHdW5zaG90IiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjAuNywiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTAyMDk4MDMiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fSx7Im4iOiJSZWxvYWQiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6InJieGFzc2V0aWQ6Ly80NzUzNDE0MTk5IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiU2NyYXRjaEJsdWUiOnsidCI6IktuaWZlIiwiciI6IkxlZ2VuZGFyeSIsIm5tIjoiU2NyYXRjaCBCbHVlIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0xMTMzMzE2MzgxIiwic3JjIjoib2xkIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiRGlhbW9uZFBsYXRlIl0sIlJlZmxlY3RhbmNlIjowLjAxLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuNCwzLDAuN10sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzE3ODE4OTI3MTIiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXX0sIlN1cnZpdm9yc19LXzIwMjIiOnsidCI6IktuaWZlIiwiciI6IlJhcmUiLCJubSI6Ik1ha2VzaGlmdCIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTEyNTQxODA3NTAiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuNCwzLDAuN10sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzExMjE4OTU2ODgyIiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV19LCJCYXVibGVLbmlmZUNocm9tYSI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkNocm9tYSBPcm5hbWVudCIsImltZyI6InJieGFzc2V0aWQ6Ly83NDUyODAxNDc3NTQ1NSIsInNyYyI6ImZ1bGwiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiQ2FzdFNoYWRvdyI6dHJ1ZSwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYz",
    "NTI5LDAuNjQ3MDZdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuNDY4NzQsMy40NzYwOSwwLjc4OTE2XSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IkRlY2FsIiwibiI6IkNocm9tYSIsInAiOnsiQ29sb3IzIjpbIkMiLDEsMC4wMzkyMiwwXSwiRmFjZSI6WyJFIiwiTm9ybWFsSWQiLCJMZWZ0Il0sIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vMTAxOTE2NTA5NTk4MTk4IiwiVHJhbnNwYXJlbmN5IjowLCJaSW5kZXgiOjF9fSx7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTE2NTA4MDk2MTA5NDQzIiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMC4wNzMyNiwwLjA3MzI2LDAuMDczMjZdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTM1ODQzNDA0MTA1OTgwIiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiY2giOnRydWUsImciOlswLC0xLjMsMCwxLDAsMCwwLDEsMCwwLDAsMV19LCJWYW1waXJlR3VuQ2hyb21hIjp7InQiOiJHdW4iLCJyIjoiR29kbHkiLCJubSI6IkNocm9tYSBWYW1waXJlJ3MgR3VuIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD04NTEwNzM5MTU1MTg5MCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDIyLDEuMjkyLDIuNDEyXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuMDUsMC4wNSwwLjA1XSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzEyNjU5MTg4NTI4OTQ3OSIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xMDQ5NDY3OTkzODk2MzcifX0seyJjIjoiRGVjYWwiLCJuIjoiQ2hyb21hIiwicCI6eyJUcmFuc3BhcmVuY3kiOjAsIkNvbG9yMyI6WyJDIiwwLjc1NTE4LDAsMV0sIkZhY2UiOlsiRSIsIk5vcm1hbElkIiwiTGVmdCJdLCJaSW5kZXgiOjEsIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vMTI2OTIzOTIzNjk2NTMxIn0sInQiOlsiQ2hyb21hRGVjYWwiXX1dfSwiYTEiOlswLC0wLjIsMC4wODk5MSwxLDAsMCwwLDAuNjQyNzYsMC43NjYwNiwwLC0wLjc2NjA2LDAuNjQyNzZdLCJjaCI6dHJ1ZSwiZyI6WzAuMCwtMC4zNDc0LDAuOTA3OSwxLjAsMC4wLDAuMCwwLjAsMS4wLDAuMCwwLjAsMC4wLDEuMF19LCJKRCI6eyJ0IjoiS25pZmUiLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJKRCIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9NTY2ODY3MzEyIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly81NTk2NzYwMDkifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzU1OTY3NjAwOSJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJTbm93eTIwMTciOnsidCI6IktuaWZlIiwiciI6IlJhcmUiLCJubSI6IlNub3d5IiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0xMjY4NzA1OTQ3Iiwic3JjIjoib2xkIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiRGlhbW9uZFBsYXRlIl0sIlJlZmxlY3RhbmNlIjowLjAxLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuNCwzLDAuN10sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzkzMDg3NjU5MjciLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXX0sIlNpbGVudE5pZ2h0X0dfMjAyMCI6eyJ0IjoiR3VuIiwiciI6IlJhcmUiLCJubSI6IlNpbGVudCBOaWdodCIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9NjEyMTg2MjAzNCIsInNyYyI6Im9sZCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbW9vdGhQbGFzdGljIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdLCJUcmFuc3BhcmVuY3kiOjB9LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD03OTQwMTM5MiIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEuNiwxLjYsMS42XSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzYxMjE4NjEzMzEiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fV19LCJnIjpbMCwtMC43LC0wLjMsMSwwLDAsMCwwLC0xLDAsMSwwXX0sIkljZWNyZWFtQ2hyb21hIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiQ2hyb21hIEljZWNyZWFtIiwiaW1nIjoicmJ4YXNzZXRpZDovLzcxNDY4NjM2OTAzNzQwIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjUwMDI3LDEuNDIwODMsMi4xNTQ1XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuNjk2MDEsMC42OTYwMSwwLjY5NjAxXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzgyMDQ0NTI3NzEyNTE1IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzEzMzUzMzE2OTcyMTAzOSJ9fSx7ImMiOiJEZWNhbCIsIm4iOiJDaHJvbWEiLCJwIjp7IlRyYW5zcGFyZW5jeSI6MCwiQ29sb3IzIjpbIkMiLDAsMSwwLjQ3MDI5XSwiRmFjZSI6WyJFIiwiTm9ybWFsSWQiLCJMZWZ0Il0sIlpJbmRleCI6MSwiVGV4dHVyZSI6InJieGFzc2V0aWQ6Ly85ODkxODEzMDUxOTQ3NSJ9LCJ0IjpbIkNocm9tYURlY2FsIl19XX0sImExIjpbMCwtMC4yNDY1NywwLjExMDg0LDEsMCwwLDAsMC42NDI3NiwwLjc2NjA2LDAsLTAuNzY2MDYsMC42NDI3Nl0sImNoIjp0cnVlLCJnIjpbMCwtMS4wMzQwNywtMC4wNDYwOSwxLDAsMCwwLDEsMCwwLDAsMV19LCJTYWt1cmFfSyI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IlNha3VyYSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTIzMzkzNjYwNjQiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTIzMDc3MDc3OTciLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xMjMwNzcwNzQzMCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjUyOTg1LDMuNzA1OTEsMC41MjE4NF19fSwiaCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTIzMDc3MDc3OTciLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xMjMwNzcwNzQzMCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjUyOTg1LDMuNzA1OTEsMC41MjE4NF19fSwiZyI6WzAuMDA2OTksLTEuMjUwMDEsLTAuMDQ5NzUsMC45OTc1NiwwLC0wLjA2OTc5LDAsMSwwLDAuMDY5NzksMCwwLjk5NzU2XSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJSZWRTZWVyIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiUmVkIFNlZXIiLCJpbWciOiJyYnhhc3NldGlkOi8vMzE4NDEzOTM2NyIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC41LDMuMSwxXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuNywwLjkxLDFdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQ/aWQ9MTU2MDkyMjM4IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzMxODQwNjM0NDMifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNSwzLjEsMV19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjcsMC45MSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0P2lkPTE1NjA5MjIzOCIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8zMTg0MDYzNDQzIn19XX0sImciOlswLjA2MSwtMSwwLjIsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIkJhdHRsZUF4ZTIiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJCYXR0bGVBeGUgSUkiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTI1MTM1MzU1MDMiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMjUxMzUyNjg2MiIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzIzOTcwMTY0MDYiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjM3ODc5LDMuNjU1NSwxLjY3MDExXX0sImsiOlt7ImMiOiJBdHRhY2htZW50IiwibiI6IlJpZ2h0R3JpcEF0dGFjaG1lbnQiLCJwIjp7IlZpc2libGUiOmZhbHNlLCJDRnJhbWUiOlsiRiIsMCwtMS4yMTUzNywwLDEsMCwwLDAsMSwwLDAsMCwxXX19XX0sImgiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzI1MTM1MjY4NjIiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8yMzk3MDE2NDA2IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4zNzg3OSwzLjY1NTUsMS42NzAxMV19LCJrIjpbeyJjIjoiQXR0YWNobWVudCIsIm4iOiJSaWdodEdyaXBBdHRhY2htZW50IiwicCI6eyJWaXNpYmxlIjpmYWxzZSwiQ0ZyYW1lIjpbIkYiLDAsLTEuMjE1MzcsMCwxLDAsMCwwLDEsMCwwLDAsMV19fV19LCJnIjpbMCwtMS4wMjczLDAsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIlBvcEFydF9LXzIwMjUiOnsidCI6IktuaWZlIiwiciI6IlJhcmUiLCJubSI6IlBvcCBBcnQiLCJpbWciOiJyYnh0aHVtYjovL3R5cGU9QXNzZXQmdz0xNTAmaD0xNTAmaWQ9MTIzMjY5NzIzMDczNzM3Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkwMTk5NyIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly83MTQ5MTcwNTMzOTM4OSJ9fV19LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MDE5OTciLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vNzE0OTE3MDUzMzkzODkifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiTUxHIjp7InQiOiJLbmlmZSIsInIiOiJMZWdlbmRhcnkiLCJubSI6IlNoaW55IiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD00NzM2MjY5NzkiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzQ3MzYyMzc2NSJ9fV19LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vNDczNjIzNzY1In19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIkdpbmdlciI6eyJ0IjoiS25pZmUiLCJyIjoiUmFyZSIsIm5tIjoiR2luZ2VyIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0zMzE3NDQ3MDMiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJEaWFtb25kUGxhdGUiXSwiUmVmbGVjdGFuY2UiOjAuMDEsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC40LDMsMC44XSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vNTM1MzY3NDA5MyIsIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXX19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdfSwiVGltZUtuaWZlIjp7InQiOiJLbmlmZSIsInIiOiJDbGFzc2ljIiwibm0iOiJQcmluY2UiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MzkxNzcwMCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAuMDEsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJEaWFtb25kUGxhdGUiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjYsMC40LDIuNF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjUsMC44LDAuNl0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9NzA5OTA1ODMiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTcwOTkwNTkxIn19XX0sImExIjpbMC4wODY5OSwtMC4wMDc1MiwwLjEyMTk3LDAuMDQyMDIsMC4wODM5MiwwLjk5NTU5LDAuOTk1NTksLTAuMDg3MTIsLTAuMDM0NjgsMC4wODM4MywwLjk5MjY2LC0wLjA4NzIxXX0sIlNub3djYW5ub24iOnsidCI6Ikd1biIsInIiOiJHb2RseSIsIm5tIjoiU25vd2Nhbm5vbiIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD0xMjkxODY5MzkwMjM3MjkiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzEyMjM5MjMzMDkyMjI4MSIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzk5ODM2ODkwODgwNTQxIiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbW9vdGhQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC41NTg1OCwxLjM1NDg5LDIuNDk5NTddfSwiayI6W3siYyI6IkJlYW0iLCJuIjoiQ3VzdG9tQmVhbSIsInAiOnsiRmFjZUNhbWVyYSI6ZmFsc2UsIkNvbG9yIjpbIkNTIixbMCwxLDEsMV0sWzEsMSwxLDFdXSwiWk9mZnNldCI6MCwiTGlnaHRJbmZsdWVuY2UiOjAsIldpZHRoMCI6MC41LCJXaWR0aDEiOjAuNSwiQnJpZ2h0bmVzcyI6MSwiVGV4dHVyZU1vZGUiOlsiRSIsIlRleHR1cmVNb2RlIiwiU3RyZXRjaCJdLCJUZXh0dXJlIjoiIiwiRW5hYmxlZCI6dHJ1ZSwiVGV4dHVyZVNwZWVkIjoxLCJUcmFuc3BhcmVuY3kiOlsiTlMiLFswLDAuNSwwXSxbMSwwLjUsMF1dLCJUZXh0dXJlTGVuZ3RoIjoxLCJMaWdodEVtaXNzaW9uIjowLjUsIkN1cnZlU2l6ZTEiOjAsIlNlZ21lbnRzIjoxMCwiQ3VydmVTaXplMCI6MH19LHsiYyI6Ik1lc2hQYXJ0IiwibiI6IkdsYXNzIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC45NzI1NSwwLjk3MjU1LDAuOTcyNTVdLCJUZXh0dXJlSUQiOiIiLCJUcmFuc3BhcmVuY3kiOjAuOCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzEyNzAzNzg5MDcwOTI4NCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDYxNDIsMC40NjE0MiwxLjQwMzI5XX0sInIiOlswLDAuMzk4MjUsLTAuNDQ5MzQsMSwwLDAsMCwxLDAsMCwwLDFdfV19LCJhMSI6WzAsMCwwLjA4OTkxLDEsMCwwLDAsMC42NDI3NiwwLjc2NjA2LDAsLTAuNzY2MDYsMC42NDI3Nl0sInNvdW5kcyI6W3sibiI6Ikd1bnNob3QiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEuNCwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjowLjUsIlNvdW5kSWQiOiJyYnhhc3NldGlkOi8vNzY4MzQzMDU1NTkzODEiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV0sImciOlswLjAsLTAuMzA5NywwLjM0MjgsMS4wLDAuMCwwLjAsMC4wLDEuMCwwLjAsMC4wLDAuMCwxLjBdfSwiSWNlY3JlYW0iOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJJY2VjcmVhbSIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD04NzE4OTY2MzE5MTYzOSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly8xMzM1MzMxNjk3MjEwMzkiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly84MjA0NDUyNzcxMjUxNSIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuODAyMjMsMy4zNzY2MSwwLjk3NDc2XX19LCJoIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly8xMzM1MzMxNjk3MjEwMzkiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly84MjA0NDUyNzcxMjUxNSIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuODAyMjMsMy4zNzY2MSwwLjk3NDc2XX19LCJnIjpbMCwtMS4wMzQwNywtMC4wNDYwOSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiRXRlcm5hbDIiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJFdGVybmFsIElJIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0yNTQ1MjUzMDMwIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjM1LDIuOSwwLjhdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC41LDAuNSwwLjVdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNTMyMTU1OTU0IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzI1NDUyNTE4NTIifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMzUsMi45LDAuOF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjUsMC41LDAuNV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly81MzIxNTU5NTQiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMjU0NTI1MTg1MiJ9fV19LCJnIjpbMC4wNTAwOCwtMS4yNzUyMywwLjA1LDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJNdXNpY2FsIjp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJNdXNpY2FsIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0zNjU1Njk1NjYiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0zNjU1NjYzODcifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0zNjU1NjYzODcifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiQ3Vyc2VkX0tfMjAyNCI6eyJ0IjoiS25pZmUiLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJDdXJzZWQiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTEzMjU2NTkzNjMwOTQ2MyIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MDE5OTciLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTM3NTg5MzkzMTgxMzM5In19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdfSwiRmFuZyI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkZhbmciLCJpbWciOiJyYnhhc3NldGlkOi8vMzE4NzM5Nzc2OCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuMzg4MjQsMC4zNzI1NSwwLjM4NDMxXSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJDb25jcmV0ZSJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuOTQsMy4wOSwwLjc1XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuNCwwLjM3LDAuMzddLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTExNzUwMDI0MSIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTE3NTAwMzg4In19XX0sImExIjpbMCwwLDAsLTAuMDM5NTcsLTAuMDAwNSwtMC45OTkyMiwwLjAxNzY4LDAuOTk5ODQsLTAuMDAxMiwwLjk5OTA2LC0wLjAxNzcxLC0wLjAzOTU1XSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjM4ODI0LDAuMzcyNTUsMC4zODQzMV0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQ29uY3JldGUiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjk0LDMuMDksMC43NV19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjQsMC4zNywwLjM3XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMTc1MDAyNDEiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTExNzUwMDM4OCJ9fV19LCJnIjpbMCwtMC43NSwwLDAsMCwtMSwwLDEsMCwxLDAsMF0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiU3Rvcm1fS18yMDI0Ijp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJTdG9ybSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9OTczNjk4MjU3MzE1NjciLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTAxOTk3IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzEyNDk3Mjg0NjYzODA3OCJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXX0sIkdob3N0YmxhZGUiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJHaG9zdGJsYWRl",
    "IiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD00MjE3NTg2NzkwIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiVGV4dHVyZUlEIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD00MjEwNTMxNDkwIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNDIxNzU1NDIwOCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjM1NDI2LDIuNjcyNywwLjYyODM0XX19LCJoIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRleHR1cmVJRCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9NDIxMDUzMTQ5MCIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzQyMTc1NTQyMDgiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4zNTQyNiwyLjY3MjcsMC42MjgzNF19LCJrIjpbeyJjIjoiUGFydCIsIm4iOiJFZmZlY3RDZW50ZXIiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRyYW5zcGFyZW5jeSI6MSwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMDUsMC4wOSwxLjc1XX0sInIiOlstODE0LjQxODMzLC0xNzg4LjQ1MTE3LC04ODEzLjQ4OTI2LDAuMDQ3NjcsLTAuNzQyMTIsLTAuNjY4NTcsMC4xOTAwMSwwLjY2Mzg0LC0wLjcyMzMzLDAuOTgwNjIsLTAuMDkyNTUsMC4xNzI2Nl19XX0sImciOlswLjAxNDY3LC0xLjAyMTc3LDAuMjEwMDMsMC45ODI1OCwwLDAuMTg1ODEsMCwxLDAsLTAuMTg1ODEsMCwwLjk4MjU4XSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJHaW5nZXJfS18yMDE4Ijp7InQiOiJLbmlmZSIsInIiOiJMZWdlbmRhcnkiLCJubSI6IkdpbmdlciIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MjY2OTYzODc0MiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMjY2OTYyMTczMyJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXX0sIkNvbnN0ZWxsYXRpb24iOnsidCI6Ikd1biIsInIiOiJHb2RseSIsIm5tIjoiQ29uc3RlbGxhdGlvbiIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD0xMTQxOTc0MzY0NjkwMTQiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzEyMzYwMzMyNzYzNTI0NCIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzEyNDU5ODQwMjkyNzk1OCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNTM3MTYsMS41ODMwMiwyLjM2NzEzXX19LCJhMSI6WzAsLTAuMiwwLjA4OTkxLDEsMCwwLDAsMC42NDI3NiwwLjc2NjA2LDAsLTAuNzY2MDYsMC42NDI3Nl0sImciOlswLjAsLTAuNDIwNywwLjc2ODYsMS4wLDAuMCwwLjAsMC4wLDEuMCwwLjAsMC4wLDAuMCwxLjBdfSwiRGFya3Nob3QiOnsidCI6Ikd1biIsInIiOiJHb2RseSIsIm5tIjoiRGFya3Nob3QiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTE1MDgwMjgwNjg4Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly8xNTAyNzQ1MTY0MyIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzE1MDI3NDUxNTMxIiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJCcmljayJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDU1MzYsMS4yMywyLjM2OTM5XX19LCJhMSI6WzAsLTAuMiwwLjA4OTkxLDEsMCwwLDAsMC42NDI3NiwwLjc2NjA2LDAsLTAuNzY2MDYsMC42NDI3Nl0sImciOlswLjAsLTAuMzIwMiwwLjc5MDMsMS4wLDAuMCwwLjAsMC4wLDEuMCwwLjAsMC4wLDAuMCwxLjBdfSwiVHJhdmVsZXJfS18yMDIzIjp7InQiOiJLbmlmZSIsInIiOiJMZWdlbmRhcnkiLCJubSI6IlRyYXZlbGVyIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0xNTA5MTQwNzkwMSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MDE5OTciLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTUwNjk5MjMyMDQifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV19LCJXaXRjaGVkIjp7InQiOiJLbmlmZSIsInIiOiJMZWdlbmRhcnkiLCJubSI6IldpdGNoZWQiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTQyMTA5MzgyNzAiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJEaWFtb25kUGxhdGUiXSwiUmVmbGVjdGFuY2UiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC40LDMsMC43XSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6InJieGFzc2V0aWQ6Ly85NTc3MjY1NTgiLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly80MjEwNDEwMTI5IiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV19LCJOb3ZhIjp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJOb3ZhIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0yMzUzNzE2ODYiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xOTg3NjY4MjQifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xOTg3NjY4MjQifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiQXVyb3JhX0dfMjAxOSI6eyJ0IjoiR3VuIiwiciI6IlJhcmUiLCJubSI6IkF1cm9yYSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9NDUzNDg3NTE2NSIsInNyYyI6Im9sZCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC4xMDU4OCwwLjE2NDcxLDAuMjA3ODRdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuMiwxLjE4LDEuMzVdLCJUcmFuc3BhcmVuY3kiOjB9LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD03OTQwMTM5MiIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEuNSwxLjUsMS41XSwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD00NTM0ODQzODMzIiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJDb3dib3lfS18yMDI2Ijp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJDb3dib3kiLCJpbWciOiJyYnh0aHVtYjovL3R5cGU9QXNzZXQmdz0xNTAmaD0xNTAmaWQ9MTM3OTA1MzQ2NzY4MDA3Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkwMTk5NyIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xMTc4MjM1NzA1NjI3NDIifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTAxOTk3IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzExNzgyMzU3MDU2Mjc0MiJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJDaGlsbCI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkNoaWxsIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0zMzIwMjIxNjYiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLDAuMTI1NDksMC4zNzY0N10sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwyLjksMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuNSwwLjUsMC41XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMDUzMjk5NDEiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEwNTk3ODIxOCJ9fV19fSwiRWxpdGVCbHVlIjp7InQiOiJLbmlmZSIsInIiOiJMZWdlbmRhcnkiLCJubSI6IkJsdWUgRWxpdGUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTEyNjkzNzQzMjEiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuNCwzLDAuN10sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzI3NDYzODU1MTgiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXX0sIlZhbXBpcmVLMjAxOCI6eyJ0IjoiS25pZmUiLCJyIjoiUmFyZSIsIm5tIjoiVmFtcGlyZSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MjUxMzczNDcwOCIsInNyYyI6Im9sZCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkRpYW1vbmRQbGF0ZSJdLCJSZWZsZWN0YW5jZSI6MC4wMSwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddLCJUcmFuc3BhcmVuY3kiOjB9LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8yNTEzNzA4NjI1IiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV19LCJHaW5nZXJMdWdlciI6eyJ0IjoiR3VuIiwiciI6IkdvZGx5Iiwibm0iOiJHaW5nZXIgTHVnZXIiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTI2NzQ5ODMwOTkiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMCwwLjU2MDc4LDAuNjExNzZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjUxLDEuMTgsMS4zNV19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLjgsMS44LDEuOF0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9OTUzNTYwOTAiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMjY3NDk4MTg2MyJ9fV19LCJhMSI6WzAuMTUsMC4wMzgzNSwwLjMzMzIxLDEsMCwwLDAsMCwxLDAsLTEsMF0sImciOlswLC0wLjIwNiwwLjUsMSwwLDAsMCwxLDAsMCwwLDFdfSwiVmFtcGlyZUd1biI6eyJ0IjoiR3VuIiwiciI6IkdvZGx5Iiwibm0iOiJWYW1waXJlJ3MgR3VuIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD05MDI3NDg3MjcwNTY1NiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTA0OTQ2Nzk5Mzg5NjM3IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTI2NTkxODg1Mjg5NDc5IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbGF0ZSJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDIyNTQsMS4yOTI2NiwyLjQxMjcxXX19LCJhMSI6WzAsLTAuMiwwLjA4OTkxLDEsMCwwLDAsMC42NDI3NiwwLjc2NjA2LDAsLTAuNzY2MDYsMC42NDI3Nl0sImciOlswLjAsLTAuMzM1MywwLjg3NjIsMS4wLDAuMCwwLjAsMC4wLDEuMCwwLjAsMC4wLDAuMCwxLjBdfSwiQXF1YXJpdW1fR18yMDI1Ijp7InQiOiJHdW4iLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJBcXVhcml1bSIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD0xMjk0NjAwNTI0MjU4MzciLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzg3OTM4NTYzMjcxMDcxIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkxODA3NCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU2xhdGUiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwxLjgzLDAuOTUsMC4zMjVdfX0sImExIjpbMCwtMC4xNSwtMC4wNSwxZS0wNSwtMC43NjYwNywwLjY0Mjc2LDAsMC42NDI3NiwwLjc2NjA3LC0xLDAsMWUtMDVdLCJnIjpbMC42OTk3MywtMC4zMDU5OCwwLjAwMTA5LDAsMCwxLDAsMSwwLC0xLDAsMF19LCJUcmVlIjp7InQiOiJLbmlmZSIsInIiOiJMZWdlbmRhcnkiLCJubSI6IlRyZWUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTMzMTc0NTU3NyIsInNyYyI6Im9sZCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkRpYW1vbmRQbGF0ZSJdLCJSZWZsZWN0YW5jZSI6MC4wMSwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiU2l6ZSI6WyJWIiwwLjQsMywwLjhdLCJUcmFuc3BhcmVuY3kiOjB9LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly81MzU5Njg1OTcyIiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV19LCJCbGl6emFyZENocm9tYSI6eyJ0IjoiR3VuIiwiciI6IkdvZGx5Iiwibm0iOiJDaHJvbWEgQmxpenphcmQiLCJpbWciOiJyYnhhc3NldGlkOi8vMTM5NDk1ODUyNjM1OTMyIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40MjExLDEuNDM0ODIsMi4wNzA4XX0sImsiOlt7ImMiOiJEZWNhbCIsIm4iOiJDaHJvbWEiLCJwIjp7IlRyYW5zcGFyZW5jeSI6MCwiQ29sb3IzIjpbIkMiLDEsMC4yMTMzLDBdLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIkxlZnQiXSwiWkluZGV4IjoxLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzExMDM1NDg1OTUxMzk0OCJ9LCJ0IjpbIkNocm9tYURlY2FsIl19LHsiYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC4wNDMzNCwwLjA0MzM0LDAuMDQzMzRdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNzcyMzUzNzMyOTIzNjMiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vOTcyODA4ODE3ODk2NTYifX1dfSwiYTEiOlswLC0wLjE5MjcyLDAuMDg2NjQsMSwwLDAsMCwwLjY0Mjc2LDAuNzY2MDYsMCwtMC43NjYwNiwwLjY0Mjc2XSwiY2giOnRydWUsImciOlswLjAsLTAuMzc3LDAuNzI3NSwxLjAsMC4wLDAuMCwwLjAsMS4wLDAuMCwwLjAsMC4wLDEuMF19LCJCYXR0bGVBeGUiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJCYXR0bGVBeGUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTExMzMyMzczNjgiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuOF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjU1LDAuNTUsMC41NTVdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTA4NDc2NzY5OCIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xMDg0NzY3OTAxIn19XX0sImciOlswLjAxNzc0LC0wLjcxMzY4LDAuMDcsMSwwLDAsMCwxLDAsMCwwLDFdfSwiT3JhbmdlU2VlciI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6Ik9yYW5nZSBTZWVyIiwiaW1nIjoicmJ4YXNzZXRpZDovLzMxODQxMzk1MDQiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNSwzLjEsMV19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMS4yLDAuOCwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC43LDAuOTEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldD9pZD0xNTYwOTIyMzgiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMzE4NDA2MzE3OSJ9fV19LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC41LDMuMSwxXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLjIsMC44LDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjcsMC45MSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0P2lkPTE1NjA5MjIzOCIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8zMTg0MDYzMTc5In19XX0sImciOlswLjA2MSwtMSwwLjIsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIlVGT0tuaWZlIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiQWxpZW5iZWFtIiwiaW1nIjoicmJ4dGh1bWI6Ly90eXBlPUFzc2V0Jnc9MTUwJmg9MTUwJmlkPTc3NjA3MTI3ODY3MTU0Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzk0NzYzNDk3ODc3MTAwIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vODY2NDk0MDU5NjQ1MzQiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjkzMjg5LDMuNzkxMjQsMS4wNTQxXX19LCJoIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly85NDc2MzQ5Nzg3NzEwMCIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzg2NjQ5NDA1OTY0NTM0IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC45MzI4OSwzLjc5MTI0LDEuMDU0MV19fSwiZyI6WzAsLTEuMzM5OTksLTAuMDQ4NTEsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIkV0ZXJuYWw0Ijp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiRXRlcm5hbCBJViIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9NDk5OTk1ODc0MCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMuMTUsMC44XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuOTUsMC45NSwwLjk1XSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzMxMzI5MjM3NzkiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTQ5OTk5NTE0NDQifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLjE1LDAuOF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjk1LDAuOTUsMC45NV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8zMTMyOTIzNzc5IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD00OTk5OTUxNDQ0In19XX0sImciOlswLjAxNzc0LC0xLjIxNzM5LDAuMDcsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIlBsYXNtaXRlIjp7InQiOiJLbmlmZSIsInIiOiJMZWdlbmRhcnkiLCJubSI6IlBsYXNtaXRlIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0xNjEzNjkzNjgiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNjEzNjkyNzMifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNjEzNjkyNzMifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiRWxkZXJ3b29kR3VuIjp7InQiOiJHdW4iLCJyIjoiR29kbHkiLCJubSI6IkVsZGVyd29vZCBSZXZvbHZlciIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9NDQ2ODU3MTczNiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUZXh0dXJlSUQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTQyMTAwMzgxNTgiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly80MjEwMDI5OTIyIiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJCcmljayJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDEuNDksMS4xMzIwNCwwLjM1ODddfX0sImciOlswLjIxOTQsLTAuNDczNiwwLjAsMC4wLDAuMCwxLjAsMC4wLDEuMCwwLjAsLTEuMCwwLjAsMC4wXX0sIkhlYXJ0V2FuZCI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkhlYXJ0IFdhbmQiLCJpbWciOiJyYnh0aHVtYjovL3R5cGU9QXNzZXQmdz0xNTAmaD0xNTAmaWQ9MTE4MzM0NzA3OTYyNjU0Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNTYwNzgsMC4xMzMzMywwLjEzMzMzXSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzc2MjQ2NjMzOTI3Mjk5IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNzc3Mzg4Mzg0NzMwOTEiLCJEb3VibGVTaWRlZCI6dHJ1ZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQzMjcyLDMuMzU4NjksMS45MTg2Nl19fSwiaCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC41NjA3OCwwLjEzMzMzLDAuMTMzMzNdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vNzYyNDY2MzM5MjcyOTkiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly83NzczODgzODQ3MzA5MSIsIkRvdWJsZVNpZGVkIjp0cnVlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJCcmljayJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDMyNzIsMy4zNTg2OSwxLjkxODY2XX19LCJnIjpbMCwtMC44Mzk3MSwwLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJGbG9yYWxfS18yMDIzIjp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJGbG9yYWwiLCJpbWciOiJyYnhhc3NldGlkOi8vMTM5NDQxMzUyMTgiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJD",
    "YXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTAxOTk3IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzEzODk0OTU3MDY4In19XX0sImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkwMTk5NyIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xMzg5NDk1NzA2OCJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJQYWludGVkX0tfMjAyMyI6eyJ0IjoiS25pZmUiLCJyIjoiUmFyZSIsIm5tIjoiUGFpbnRlZCIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTI5NjUzMTE1NjciLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuNCwzLDAuN10sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkwMTk5NyIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzEyOTM1MjA4NjUyIiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV19LCJVRk9LbmlmZUNocm9tYSI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkNocm9tYSBBbGllbmJlYW0iLCJpbWciOiJyYnh0aHVtYjovL3R5cGU9QXNzZXQmdz0xNTAmaD0xNTAmaWQ9MTA0MjU2MTA2MDU5NzMwIiwic3JjIjoiZnVsbCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJDYXN0U2hhZG93Ijp0cnVlLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkdsYXNzIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuOTMzLDMuNzkxLDEuMDU0XSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6InJieGFzc2V0aWQ6Ly84NjY0OTQwNTk2NDUzNCIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDAuMDc2OTcsMC4wNzY5NywwLjA3Njk3XSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzk0NzYzNDk3ODc3MTAwIiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX0seyJjIjoiRGVjYWwiLCJuIjoiQ2hyb21hIiwicCI6eyJDb2xvcjMiOlsiQyIsMSwwLDBdLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIkxlZnQiXSwiVGV4dHVyZSI6InJieGFzc2V0aWQ6Ly8xMzgwMTgxMzE5OTk0MTIiLCJUcmFuc3BhcmVuY3kiOjAsIlpJbmRleCI6MH19XX0sImNoIjp0cnVlLCJnIjpbMCwtMS4zMzk5OSwtMC4wNDg1MSwxLDAsMCwwLDEsMCwwLDAsMV19LCJCbG9zc29tX0ciOnsidCI6Ikd1biIsInIiOiJHb2RseSIsIm5tIjoiQmxvc3NvbSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTIzMzkzNzcxMDUiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzEyMzIyODA5OTE3IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTIzMjI4MDk2MzIiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40NDQxNiwwLjk5NzYxLDIuMTg4MjZdfX0sImExIjpbMCwtMC4yLDAuMDg5OTEsMSwwLDAsMCwwLjY0Mjc2LDAuNzY2MDYsMCwtMC43NjYwNiwwLjY0Mjc2XSwiZyI6WzAuMCwtMC4yNjQ4LDAuNzM3NCwxLjAsMC4wLDAuMCwwLjAsMS4wLDAuMCwwLjAsMC4wLDEuMF19LCJNb2x0ZW5LbmlmZSI6eyJ0IjoiS25pZmUiLCJyIjoiUmFyZSIsIm5tIjoiTW9sdGVuIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0yMzUzNzE4MDkiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJEaWFtb25kUGxhdGUiXSwiUmVmbGVjdGFuY2UiOjAuMDEsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC40LDMsMC44XSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMjM0OTQ0Nzc0IiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV19LCJUcmVlR3VuIjp7InQiOiJHdW4iLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJUcmVlIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0zMzI0OTc2ODgiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJSZWZsZWN0YW5jZSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiU2l6ZSI6WyJWIiwwLjIsMS44MywxLjAzXSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDEzOTIiLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwxLjUsMS41LDEuNV0sIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9NTM1OTY5NDIzMyIsIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXX19XX0sImciOlswLC0wLjcsLTAuMywxLDAsMCwwLDAsLTEsMCwxLDBdfSwiTWlkbmlnaHQiOnsidCI6IktuaWZlIiwiciI6IkxlZ2VuZGFyeSIsIm5tIjoiTWlkbmlnaHQiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE5NzY2NDEyNiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE2MTM2NzMyMiJ9fV19LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE2MTM2NzMyMiJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJTdWdhciI6eyJ0IjoiR3VuIiwiciI6IkdvZGx5Iiwibm0iOiJTdWdhciIsImltZyI6InJieGFzc2V0aWQ6Ly8zMjE1MzU2MDAwIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNzY4NjMsMC4xNTY4NiwwLjEwOThdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIsMSwxLjldfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC41LDAuNSwwLjVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEwMTA4NjcxOSIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTAxMDg2NjUwIn19XX0sImExIjpbLTAuMSwwLjI4MjMyLDAuMzA3MTksLTEsMCwwLDAsLTAuMDg3MTMsLTAuOTk2MiwwLC0wLjk5NjIsMC4wODcxM10sImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC43Njg2MywwLjE1Njg2LDAuMTA5OF0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMiwxLDEuOV19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjUsMC41LDAuNV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTAxMDg2NzE5IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMDEwODY2NTAifX1dfSwiZyI6Wy0wLjEsMC41MzcwMiwwLjg1MTUyLC0xLDAsMCwwLC0xLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJHdW5zaG90IiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjAuNywiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTAyMDk4MDMiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fSx7Im4iOiJSZWxvYWQiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6InJieGFzc2V0aWQ6Ly80NzUzNDE0MTk5IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiUnVuaWNfS18yMDIyIjp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJDdXJzZSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTEyNTQxMjMzOTAiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuNCwzLDAuN10sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzExMjQ2NDM5Nzg5IiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV19LCJVbml2ZXJzZSI6eyJ0IjoiR3VuIiwiciI6IkxlZ2VuZGFyeSIsIm5tIjoiVW5pdmVyc2UiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTIzODU0NjY2MCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMS41LDEuNSwxLjVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0yMzg1NDI3NzcifX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJCbG9vZEtuaWZlIjp7InQiOiJLbmlmZSIsInIiOiJDbGFzc2ljIiwibm0iOiJCbG9vZCIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQ0MzA3MTg4Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MC4wMSwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkRpYW1vbmRQbGF0ZSJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNiwwLjQsMi40XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuNSwwLjUsMC4zXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD01MTY4MjI1NCIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9NTE5NDE3MzQifX1dfSwiYTEiOlswLjAwMzQ0LC0wLjIwMzc0LDAuMjg0NTcsMC45OTc4MiwwLjAwMDg4LC0wLjA2NjA1LC0wLjA2NTczLC0wLjA4NjE2LC0wLjk5NDExLC0wLjAwNjU2LDAuOTk2MjgsLTAuMDg1OTJdfSwiUmlwcGVyX0tfMjAyMCI6eyJ0IjoiS25pZmUiLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJSaXBwZXIiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTU4NjY0NDEzMDEiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly85NTc3MjY1NTgiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTU4NjYzNjA5MzQifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly85NTc3MjY1NTgiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTU4NjYzNjA5MzQifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiTG9nY2hvcHBlciI6eyJ0IjoiS25pZmUiLCJyIjoiQW5jaWVudCIsIm5tIjoiTG9nY2hvcHBlciIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9NDUyODI2ODc3NSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly80NTM1NjQxMDc3IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNDUzNTY0MzcyNiIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQ4NTUsMy4zMDYzOSwxLjU1Ml19fSwiaCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vNDUzNTY0MTA3NyIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzQ1MzU2NDM3MjYiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40ODU1LDMuMzA2MzksMS41NTJdfX0sImciOlswLjAwNTg5LC0wLjgyNDY2LDAuMzUsMC45OTk5NiwtMC4wMDY1NiwwLjAwNjU2LDAuMDA2NTYsMC45OTk5OCwyZS0wNSwtMC4wMDY1NiwyZS0wNSwwLjk5OTk4XSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJMYXNlckNocm9tYSI6eyJ0IjoiR3VuIiwiciI6IkdvZGx5Iiwibm0iOiJDaHJvbWEgTGFzZXIiLCJpbWciOiJyYnhhc3NldGlkOi8vMzE4NzQyMjYyOCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMzgsMS4zNCwxLjg4XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuNSwwLjUsMC41XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0P2lkPTEzMDA5OTY0MSIsIlRleHR1cmVJZCI6IiJ9fSx7ImMiOiJEZWNhbCIsIm4iOiJDaHJvbWEiLCJwIjp7IlRyYW5zcGFyZW5jeSI6MCwiQ29sb3IzIjpbIkMiLDEsMCwwLjM1MzcyXSwiRmFjZSI6WyJFIiwiTm9ybWFsSWQiLCJCYWNrIl0sIlpJbmRleCI6MSwiVGV4dHVyZSI6InJieGFzc2V0aWQ6Ly8zMTcxMjIwNDM2In0sInQiOlsiQ2hyb21hRGVjYWwiXX1dfSwiY2giOnRydWUsImciOlswLC0wLjEsMC43NSwxLDAsMCwwLDEsMCwwLDAsMV19LCJGcm9zdGZhZGVfR18yMDIzIjp7InQiOiJHdW4iLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJGcm9zdGZhZGUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTE1NjM1NTc3NjIzIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbW9vdGhQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yLDEuODMsMS4wM119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLjUsMS41LDEuNV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDEzOTIiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTUzODM2MTQyNTkifX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJHaW5nZXJfR18yMDE4Ijp7InQiOiJHdW4iLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJHaW5nZXIiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTI2Njk3ODU4MjEiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJSZWZsZWN0YW5jZSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiU2l6ZSI6WyJWIiwwLjIsMS44MywxLjAzXSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDEzOTIiLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwxLjYsMS42LDEuNl0sIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8yNzI2MzY3ODQ4IiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJJY2ViZWFtIjp7InQiOiJHdW4iLCJyIjoiR29kbHkiLCJubSI6IkljZWJlYW0iLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTgzMDUwMDAxNjEiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzgyMzEwNjY1MzYiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly84MzEwOTA4MDY0IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJCcmljayJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMzI4LDIuMTk5LDEuMDg5OF19fSwiZyI6WzAuMCwtMC43MDE2LC0wLjI5MDQsMS4wLDAuMCwwLjAsMC4wLDAuMCwtMS4wLDAuMCwxLjAsMC4wXX0sIkljaWNsZXNfS18yMDE4Ijp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJJY2ljbGVzIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0yNjY5NjM5NjM4Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8yNjY5NjIyMjExIn19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdfSwiQ2FuZHkiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJDYW5keSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MzMyMDIxMDExIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC44MDM5MiwwLjgwMzkyLDAuODAzOTJdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjZdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMS4xLDEuNCwxLjFdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE5MDQwMzM3IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xOTA0MDMyNiJ9fV19LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuODAzOTIsMC44MDM5MiwwLjgwMzkyXSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC42XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEuMSwxLjQsMS4xXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xOTA0MDMzNyIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTkwNDAzMjYifX1dfSwiZyI6WzAuMDc3MDcsMC43OTQyOSwwLC01ZS0wNSwwLDEsLTAuMDQxODYsLTAuOTk5MTIsMCwwLjk5OTEyLC0wLjA0MTg2LDVlLTA1XSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJMaWdodGJyaW5nZXIiOnsidCI6Ikd1biIsInIiOiJHb2RseSIsIm5tIjoiTGlnaHRicmluZ2VyIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD00NzUxMzg3MDYzIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRleHR1cmVJRCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9NDcyODQ4Nzc4OSIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzQ3MzA4MTM4NTIiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNsYXRlIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4zOTc2LDEuNjIwMDgsMS45NjM5Ml19fSwiYTEiOlswLC0wLjE4NjYsMC4xMjMyMSwxLDAsMCwwLDAuMTczNjIsMC45ODQ4MSwwLC0wLjk4NDgxLDAuMTczNjJdLCJoIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRleHR1cmVJRCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9NDcyODQ4Nzc4OSIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzQ3MzA4MTM4NTIiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNsYXRlIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4zOTc2LDEuNjIwMDgsMS45NjM5Ml19fSwiZyI6WzAsLTAuNjA2LDAuNywxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6Ikd1bnNob3QiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MC43LCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMDIwOTgwMyIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19LHsibiI6IlJlbG9hZCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoicmJ4YXNzZXRpZDovLzQ3NTM0MTQxOTkiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJUcmF2ZWxlckd1biI6eyJ0IjoiR3VuIiwiciI6IkdvZGx5Iiwibm0iOiJUcmF2ZWxlcidzIEd1biIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTUwOTE0NDIwMzkiLCJzcmMiOiJmdWxsIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiQ2FzdFNoYWRvdyI6dHJ1ZSwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xNTA5MDgxNDM5NiIsIlJlZmxlY3RhbmNlIjowLCJTaXplIjpbIlYiLDAuNDgxNTUsMS4yNjMxOCwyLjQ1NTA1XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzE1MDkwODE0NjcyIiwiVHJhbnNwYXJlbmN5IjowfX0sImciOlswLjAsLTAuMzg5NiwwLjgzNzksMS4wLDAuMCwwLjAsMC4wLDEuMCwwLjAsMC4wLDAuMCwxLjBdfSwiTWFrZXNoaWZ0Ijp7InQiOiJHdW4iLCJyIjoiR29kbHkiLCJubSI6Ik1ha2VzaGlmdCIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTEyMjk4MzcxNDAiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMTI3NDM2MDA4OSIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzExMTU4MzY0OTM1IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC41ODgzMiwxLjI1LDIuNzMxNDVdfX0sImExIjpbMCwtMC4yLDAuMDg5OTEsMSwwLDAsMCwwLjY0Mjc2LDAuNzY2MDYsMCwtMC43NjYwNiwwLjY0Mjc2XSwiZyI6WzAuMCwtMC4zNTYsMC44MTQsMS4wLDAuMCwwLjAsMC4wLDEuMCwwLjAsMC4wLDAuMCwxLjBdfSwiR2luZ2VyY29va2llX0dfMjAyNSI6eyJ0IjoiR3VuIiwiciI6IlJhcmUiLCJubSI6IkdpbmdlcmNvb2tpZSIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD05OTE2MDgzOTY4Njg0NSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTEyMTk2ODYzNTEwMzA2IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkxODA3NCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU2xhdGUiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwxLjgzLDAuOTUsMC4zMjVdfX0sImExIjpbMCwtMC4xNSwtMC4wNSwxZS0wNSwtMC43NjYwNywwLjY0Mjc2LDAsMC42NDI3NiwwLjc2NjA3LC0xLDAsMWUtMDVdLCJnIjpbMC42OTk3MywtMC4zMDU5OCwwLjAwMTA5LDAsMCwxLDAsMSwwLC0xLDAsMF19LCJTcGxhc2hfRyI6eyJ0IjoiR3VuIiwiciI6IkxlZ2VuZGFyeSIsIm5tIjoiU3BsYXNoIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD00NjU5NjI2MzcwIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbW9vdGhQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yLDEuODMsMS4wM119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLjUsMS41LDEuNV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDEzOTIiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTQ2NTk1NzYyNjAifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMS41LDEuNSwxLjVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD00NjU5NTc2MjYwIn19XX0sImciOlswLC0wLjcsLTAuMywxLDAsMCwwLDAsLTEsMCwxLDBdLCJzb3VuZHMiOlt7Im4iOiJHdW5zaG90IiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjAu",
    "NywiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTAyMDk4MDMiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fSx7Im4iOiJSZWxvYWQiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6InJieGFzc2V0aWQ6Ly80NzUzNDE0MTk5IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiRGFya19HXzIwMjMiOnsidCI6Ikd1biIsInIiOiJSYXJlIiwibm0iOiJEYXJrZ3VuIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0xNTA5MTQwNjM0MyIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMS41LDEuNSwxLjVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzE1MDgyODI2MjU2In19XX0sImciOlswLC0wLjcsLTAuMywxLDAsMCwwLDAsLTEsMCwxLDBdfSwiSWNlY3JhY2tlcl9LXzIwMjAiOnsidCI6IktuaWZlIiwiciI6IkxlZ2VuZGFyeSIsIm5tIjoiSWNlY3JhY2tlciIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9NjEyMTg0ODgwNSIsInNyYyI6Im9sZCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkRpYW1vbmRQbGF0ZSJdLCJSZWZsZWN0YW5jZSI6MC4wMSwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddLCJUcmFuc3BhcmVuY3kiOjB9LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiTWVzaElkIjoicmJ4YXNzZXRpZDovLzk1NzcyNjU1OCIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzkzMDg5MDcyMzAiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXX0sIkFxdWFyaXVtX0tfMjAyNSI6eyJ0IjoiS25pZmUiLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJBcXVhcml1bSIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD04MDkwMDM1NDY3MjU5MCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MDE5OTciLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTMzNDc2OTU5NTM1ODg4In19XX0sImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkwMTk5NyIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xMzM0NzY5NTk1MzU4ODgifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiU2hhZG93S25pZmUiOnsidCI6IktuaWZlIiwiciI6IkNsYXNzaWMiLCJubSI6IlNoYWRvdyIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQ0MDcwMDk2Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MC4wMSwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkRpYW1vbmRQbGF0ZSJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNiwwLjQsMi40XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuNCwwLjIsMC4yNV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9ODYyOTc2OTUiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTg2MjkwOTEwIn19XX0sImExIjpbMC4wMTc0OCwwLjAwMzU5LDAuMTEwMzcsMCwwLjA4NzE5LDAuOTk2MTksMSwwLDAsMCwwLjk5NjE5LC0wLjA4NzE5XSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLjAxLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiRGlhbW9uZFBsYXRlIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC42LDAuNCwyLjRdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC40LDAuMiwwLjI1XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD04NjI5NzY5NSIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9ODYyOTA5MTAifX0seyJjIjoiUGFydCIsIm4iOiJFZmZlY3RGdWxsIiwicCI6eyJSZWZsZWN0YW5jZSI6MC4wMSwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUcmFuc3BhcmVuY3kiOjEsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkRpYW1vbmRQbGF0ZSJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNiwyLjYsMC40XX0sInIiOlswLjAwMDQ5LDAsMC4wOTk2MSwxLDAsMCwwLDAsLTEsMCwxLDBdfSx7ImMiOiJQYXJ0IiwibiI6IkVmZmVjdEhhbGYiLCJwIjp7IlJlZmxlY3RhbmNlIjowLjAxLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRyYW5zcGFyZW5jeSI6MSwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiRGlhbW9uZFBsYXRlIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC42LDIuNCwwLjRdfSwiciI6WzAsMCwwLDEsMCwwLDAsMCwtMSwwLDEsMF19LHsiYyI6IlBhcnQiLCJuIjoiRWZmZWN0Q2VudGVyIiwicCI6eyJSZWZsZWN0YW5jZSI6MC4wMSwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUcmFuc3BhcmVuY3kiOjEsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkRpYW1vbmRQbGF0ZSJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMiwwLjIsMC40XX0sInIiOlswLjAwMDQ5LDAuMDAwNDksLTAuMTAwNTksMSwwLDAsMCwwLC0xLDAsMSwwXX1dfSwiZyI6WzAsMCwtMC45LDAsMCwxLDEsMCwwLDAsMSwwXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJCb25lc19LXzIwMjAiOnsidCI6IktuaWZlIiwiciI6IlJhcmUiLCJubSI6IkJvbmVzIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD01ODcyNDkyOTUxIiwic3JjIjoib2xkIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiRGlhbW9uZFBsYXRlIl0sIlJlZmxlY3RhbmNlIjowLjAxLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuNCwzLDAuOF0sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJyYnhhc3NldGlkOi8vOTU3NzI2NTU4IiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vNTg3MjQ3Nzc2MyIsIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXX19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdfSwiQmlvYmxhZGUiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJCaW9ibGFkZSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9NDc1MTU0MDA5NyIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRleHR1cmVJRCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9NDc1MTUzODQwMCIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzQ2NjI2MDAwMTciLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4zMTA2NCwzLjQyMTAzLDEuMDg3NzZdfX0sImciOlswLC0xLjE3LDAuMDcsMSwwLDAsMCwxLDAsMCwwLDFdfSwiQW1lcmljYUd1biI6eyJ0IjoiR3VuIiwiciI6IkNsYXNzaWMiLCJubSI6IkFtZXJpY2EiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE2NDY3NjA0MyIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjEwNTg4LDAuMTY0NzEsMC4yMDc4NF0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwxLjQsMC44XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEuNSwxLjUsMS41XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0yNTI5ODQ5NiIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTY0NjY5MjUxIn19XX0sImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4xMDU4OCwwLjE2NDcxLDAuMjA3ODRdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMS40LDAuOF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLjUsMS41LDEuNV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MjUyOTg0OTYiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE2NDY2OTI1MSJ9fV19LCJnIjpbMCwtMC42NSwtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF0sInNvdW5kcyI6W3sibiI6Ikd1bnNob3QiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MC43LCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMDIwOTgwMyIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19LHsibiI6IlJlbG9hZCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoicmJ4YXNzZXRpZDovLzQ3NTM0MTQxOTkiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJWaXBlciI6eyJ0IjoiR3VuIiwiciI6IkxlZ2VuZGFyeSIsIm5tIjoiVmlwZXIiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTE2MDI5OTYwMCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMS41LDEuNSwxLjVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNTk5OTEyODEifX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJOZW9uX0dfMjAyNSI6eyJ0IjoiR3VuIiwiciI6IlJhcmUiLCJubSI6Ik5lb24gMjAyNSIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD0xMzQ0Mjk2MzE1ODc0NDgiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzczODM5MzQwOTgxODMxIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkxODA3NCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU2xhdGUiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwxLjgzLDAuOTUsMC4zMjVdfX0sImExIjpbMCwtMC4xNSwtMC4wNSwxZS0wNSwtMC43NjYwNywwLjY0Mjc2LDAsMC42NDI3NiwwLjc2NjA3LC0xLDAsMWUtMDVdLCJoIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly83MzgzOTM0MDk4MTgzMSIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MTgwNzQiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNsYXRlIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMS44MywwLjk1LDAuMzI1XX19LCJnIjpbMC42OTk3MywtMC4zMDU5OCwwLjAwMTA5LDAsMCwxLDAsMSwwLC0xLDAsMF0sInNvdW5kcyI6W3sibiI6Ikd1bnNob3QiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MC43LCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMDIwOTgwMyIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19LHsibiI6IlJlbG9hZCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoicmJ4YXNzZXRpZDovLzQ3NTM0MTQxOTkiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJJY2VDYW1vX0dfMjAyMSI6eyJ0IjoiR3VuIiwiciI6IlJhcmUiLCJubSI6IkljZSBDYW1vIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD04MzA0NzY3NzI0Iiwic3JjIjoib2xkIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNtb290aFBsYXN0aWMiXSwiUmVmbGVjdGFuY2UiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC4yLDEuODMsMS4wM10sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMS42LDEuNiwxLjZdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vODI3NTAzMjU3NSIsIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXX19XX0sImciOlswLC0wLjcsLTAuMywxLDAsMCwwLDAsLTEsMCwxLDBdfSwiSGVhcnRXYW5kQ2hyb21hIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiQ2hyb21hIEhlYXJ0IFdhbmQiLCJpbWciOiJyYnhhc3NldGlkOi8vOTkxNTQ3NDM3NjQxNjMiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuODA0MDIsMi4yODM1NSwzLjQ2MjY4XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuMDc4MjEsMC4wNzgyMSwwLjA3ODIxXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzc3NzM4ODM4NDczMDkxIiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzc4ODQyOTA1MjA2MTQ0In19LHsiYyI6IkRlY2FsIiwibiI6IkNocm9tYSIsInAiOnsiVHJhbnNwYXJlbmN5IjowLCJDb2xvcjMiOlsiQyIsMCwxLDAuOTgxMjldLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIkxlZnQiXSwiWkluZGV4IjoxLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzEwNjkxNTU2MDEzMjE2MyJ9LCJ0IjpbIkNocm9tYURlY2FsIl19XX0sImNoIjp0cnVlLCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC44MDQwMiwyLjI4MzU1LDMuNDYyNjhdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC4wNzgyMSwwLjA3ODIxLDAuMDc4MjFdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNzc3Mzg4Mzg0NzMwOTEiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vNzg4NDI5MDUyMDYxNDQifX0seyJjIjoiRGVjYWwiLCJuIjoiQ2hyb21hIiwicCI6eyJUcmFuc3BhcmVuY3kiOjAsIkNvbG9yMyI6WyJDIiwxLDAsMC45MjYyOV0sIkZhY2UiOlsiRSIsIk5vcm1hbElkIiwiTGVmdCJdLCJaSW5kZXgiOjEsIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vMTA2OTE1NTYwMTMyMTYzIn0sInQiOlsiQ2hyb21hRGVjYWwiXX1dfSwiZyI6WzAsLTAuODQsMCwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiU3dlZXRDaHJvbWEiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJDaHJvbWEgU3dlZXQiLCJpbWciOiJyYnhhc3NldGlkOi8vOTA5MjM3NzE4ODEyNDgiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNzEwNjcsMi4wMTg0LDMuMDYwNjJdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC4wNjkxMywwLjA2OTEzLDAuMDY5MTNdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vODgyNTA2OTIzNDI2MDkiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTIwNzA3NzM3MTE4OTI0In19LHsiYyI6IkRlY2FsIiwibiI6IkNocm9tYSIsInAiOnsiVHJhbnNwYXJlbmN5IjowLCJDb2xvcjMiOlsiQyIsMSwwLDAuNzI5NjNdLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIkxlZnQiXSwiWkluZGV4IjoxLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzg3NzQxNzQxMzA1MDUyIn0sInQiOlsiQ2hyb21hRGVjYWwiXX1dfSwiY2giOnRydWUsImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjcxMDY3LDIuMDE4NCwzLjA2MDYyXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuMDY5MTMsMC4wNjkxMywwLjA2OTEzXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzg4MjUwNjkyMzQyNjA5IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzEyMDcwNzczNzExODkyNCJ9fSx7ImMiOiJEZWNhbCIsIm4iOiJDaHJvbWEiLCJwIjp7IlRyYW5zcGFyZW5jeSI6MCwiQ29sb3IzIjpbIkMiLDAuMDM3MDgsMSwwXSwiRmFjZSI6WyJFIiwiTm9ybWFsSWQiLCJMZWZ0Il0sIlpJbmRleCI6MSwiVGV4dHVyZSI6InJieGFzc2V0aWQ6Ly84Nzc0MTc0MTMwNTA1MiJ9LCJ0IjpbIkNocm9tYURlY2FsIl19XX0sImciOlswLC0xLC0wLjA4NTE4LDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJTcXVpcmUiOnsidCI6IktuaWZlIiwiciI6IlJhcmUiLCJubSI6IlNxdWlyZSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MzE1NTAxNTYwIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MjQzMzcyMjc2In19XX0sImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MjQzMzcyMjc2In19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIkJhdHMiOnsidCI6IktuaWZlIiwiciI6IlJhcmUiLCJubSI6IkJhdHMiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTUzMTg3MzYyNSIsInNyYyI6Im9sZCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiUmVmbGVjdGFuY2UiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC40LDMsMC44XSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vNTMxODM2NDQ2IiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV19LCJCcm9rZW5fS18yMDIzIjp7InQiOiJLbmlmZSIsInIiOiJMZWdlbmRhcnkiLCJubSI6IkJyb2tlbiIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTIzMzkzMjM4NTYiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTAxOTk3IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzEyMjM3ODA1NjI4In19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdfSwiU25vd2Nhbm5vbkNocm9tYSI6eyJ0IjoiR3VuIiwiciI6IkdvZGx5Iiwibm0iOiJDaHJvbWEgU25vd2Nhbm5vbiIsImltZyI6InJieGFzc2V0aWQ6Ly8xMTA3NjcxMTA2MzgyMTEiLCJzcmMiOiJmdWxsIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJDYXN0U2hhZG93Ijp0cnVlLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiUmVmbGVjdGFuY2UiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC41NTksMS4zNTUsMi41XSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IkRlY2FsIiwibiI6IkNocm9tYSIsInAiOnsiQ29sb3IzIjpbIkMiLDEsMCwwXSwiRmFjZSI6WyJFIiwiTm9ybWFsSWQiLCJMZWZ0Il0sIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vODQ4OTQwMjIyMjE3MjIiLCJUcmFuc3BhcmVuY3kiOjAsIlpJbmRleCI6MX19LHsiYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6InJieGFzc2V0aWQ6Ly85OTgzNjg5MDg4MDU0MSIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDAuMDQ5NjQsMC4wNDk2NCwwLjA0OTY0XSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzEyMjM5MjMzMDkyMjI4MSIsIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXX19LHsiYyI6IkJlYW0iLCJuIjoiQ3VzdG9tQmVhbSIsInAiOnsiQ29sb3IiOlsiQ1MiLFswLDEsMCwwLjAxNTY5XSxbMC4xODMzOSwwLjY2NjY3LDAsMC42MTE3Nl0sWzAuMzkxLDAsMCwwLjc3MjU1XSxbMC42MTkzOCwwLDEsMC45Njg2M10sWzAuODA0NSwwLDAuNjUwOTgsMC4wNDMxNF0sWzEsMSwwLjkzMzMzLDBdXSwiQ3VydmVTaXplMCI6MCwiQ3VydmVTaXplMSI6MCwiRW5hYmxlZCI6dHJ1ZSwiRmFjZUNhbWVyYSI6ZmFsc2UsIkxpZ2h0RW1pc3Npb24iOjAuNSwiTGlnaHRJbmZsdWVuY2UiOjAsIlNlZ21lbnRzIjoxMCwiVGV4dHVyZSI6IiIsIlRleHR1cmVMZW5ndGgiOjEsIlRleHR1cmVNb2RlIjpbIkUiLCJUZXh0dXJlTW9kZSIsIlN0cmV0Y2giXSwiVGV4dHVyZVNwZWVkIjoxLCJUcmFuc3BhcmVuY3kiOlsiTlMiLFswLDAuNSwwXSxbMSwwLjUsMF1dLCJXaWR0aDAiOjAuNSwiV2lkdGgxIjowLjUsIlpPZmZzZXQiOjB9fV19LCJhMSI6WzAsLTAuMjUxNTMsMC4xMTMwNSwxLDAsMCwwLDAuNjQyNzYsMC43NjYwNywwLC0wLjc2NjA3LDAuNjQyNzZdLCJjaCI6dHJ1ZSwiZyI6WzAuMCwtMC4zMDc1LDAuMzQwNCwxLjAsMC4wLDAuMCwwLjAsMS4wLDAuMCwwLjAsMC4wLDEuMF19LCJGcm9zdHNhYmVyIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiRnJvc3RzYWJlciIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTI2ODkzNDU0MSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4zLDAuODUsMy4wNV19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjU1LDAuNTUsMC42XSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzExOTI3OTUzMjIiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTE5Mjc5NTk0MSJ9fV19LCJhMSI6WzAuMDAyMTMsMC4wMTgzNywtMC4wNDY0NiwxLDAsMCwwLC0wLjE1NjQ1LDAuOTg3NjksMCwtMC45ODc2OSwtMC4xNTY0NV0sImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjMsMC44NSwzLjA1XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuNTUsMC41NSwwLjZdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTE5Mjc5NTMyMiIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xMTkyNzk1OTQxIn19XX0sImciOlstMC4wNDg1MSwtMC4xNDAyNSwxLjMyNjA1LC0wLjk5ODI1LDAsLTAuMDU5MTgsMC4wNTkxOCwyZS0wNSwtMC45OTgyNSwwLC0xLC0yZS0wNV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiTW9sdGVuIjp7InQiOiJHdW4iLCJyIjoiUmFyZSIsIm5tIjoiTW9sdGVuIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0yMDM4NjkzMDgiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNtb290aFBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIsMS44MywxLjAzXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEuNSwxLjUsMS41XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD03OTQwMTM5MiIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTYwNTcwMjYzIn19XX0sImciOlswLC0wLjcsLTAuMywxLDAsMCwwLDAsLTEsMCwxLDBdfSwiRGFydGJyaW5nZXIiOnsidCI6Ikd1biIsInIiOiJVbmlxdWUiLCJubSI6IkRhcnRicmluZ2VyIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD04NjI2NjE3NTIzIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly84NjI0NTQ1MTI5IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vODYyNDU0NDkzMCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjY4MDkyLDEuNTUxNTIsMS45MzI2MV19fSwiYTEiOlswLC0wLjEzOTcyLDAuMDg5OTEsMSwwLDAsMCwwLjE3MzYyLDAuOTg0ODEsMCwtMC45ODQ4MSwwLjE3MzYyXSwiZyI6WzAsLTAuNjA2LDAuNCwxLDAsMCwwLDEsMCwwLDAsMV19LCJUcmVlS25pZmUyMDIzQ2hyb21hIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiQ2hyb21hIEV2ZXJncmVlbiIsImltZyI6InJieGFzc2V0aWQ6Ly8xNTY5NDE5MjI0MSIsInNy",
    "YyI6ImZ1bGwiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiQ2FzdFNoYWRvdyI6dHJ1ZSwiQ29sb3IiOlsiQyIsMSwwLjAzNTI5LDBdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuNDE0MzUsNC4xNDM1LDEuMDIxMTRdLCJUcmFuc3BhcmVuY3kiOjB9LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiTWVzaElkIjoicmJ4YXNzZXRpZDovLzE1NDA4MjgwNTczIiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMC4wMDQ2LDAuMDA0NiwwLjAwNDZdLCJUZXh0dXJlSWQiOiIiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fSx7ImMiOiJEZWNhbCIsIm4iOiJEZWNhbCIsInAiOnsiQ29sb3IzIjpbIkMiLDEsMSwxXSwiRmFjZSI6WyJFIiwiTm9ybWFsSWQiLCJGcm9udCJdLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzE1NjkzMzM3NTE4IiwiVHJhbnNwYXJlbmN5IjowLjYsIlpJbmRleCI6MX19LHsiYyI6IkRlY2FsIiwibiI6IkRlY2FsIiwicCI6eyJDb2xvcjMiOlsiQyIsMSwxLDFdLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIkZyb250Il0sIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vMTU2OTMzNTI0MTIiLCJUcmFuc3BhcmVuY3kiOjAsIlpJbmRleCI6MX19LHsiYyI6Ik1lc2hQYXJ0IiwibiI6IkxpZ2h0UGFydCIsInAiOnsiQ2FzdFNoYWRvdyI6dHJ1ZSwiQ29sb3IiOlsiQyIsMSwxLDFdLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIk5lb24iXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzE1NDA4MjgxMzk2IiwiUmVmbGVjdGFuY2UiOjAsIlNpemUiOlsiViIsMS4wNTQ2LDIuMjA1MjMsMC44NDU2NV0sIlRleHR1cmVJRCI6IiIsIlRyYW5zcGFyZW5jeSI6MH0sInIiOlswLjAyNDksMC4wMDA3MywtMC4xMzY5NiwxLDAsMCwwLDEsMCwwLDAsMV19LHsiYyI6Ik1lc2hQYXJ0IiwibiI6IkxpZ2h0UGFydCIsInAiOnsiQ2FzdFNoYWRvdyI6dHJ1ZSwiQ29sb3IiOlsiQyIsMSwxLDFdLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIk5lb24iXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzE1NDA4MjgxMTI3IiwiUmVmbGVjdGFuY2UiOjAsIlNpemUiOlsiViIsMS4wMDM0MiwyLjE0MjIyLDEuMDMxMl0sIlRleHR1cmVJRCI6IiIsIlRyYW5zcGFyZW5jeSI6MH0sInIiOlswLjA3NjY2LC0wLjE5MDk1LDAuMTIzMzIsMSwwLDAsMCwxLDAsMCwwLDFdfSx7ImMiOiJNZXNoUGFydCIsIm4iOiJMaWdodFBhcnQiLCJwIjp7IkNhc3RTaGFkb3ciOnRydWUsIkNvbG9yIjpbIkMiLDEsMSwxXSwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJOZW9uIl0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xNTQwODI4MTI5OCIsIlJlZmxlY3RhbmNlIjowLCJTaXplIjpbIlYiLDAuMTEyOTksMC4xMzMyNCwwLjA2MzEyXSwiVGV4dHVyZUlEIjoiIiwiVHJhbnNwYXJlbmN5IjowfSwiciI6Wy0wLjAzNzYsMS4xNzM1NSwtMC4wMzAwMywxLDAsMCwwLDEsMCwwLDAsMV19LHsiYyI6Ik1lc2hQYXJ0IiwibiI6IkxpZ2h0UGFydCIsInAiOnsiQ2FzdFNoYWRvdyI6dHJ1ZSwiQ29sb3IiOlsiQyIsMSwxLDFdLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIk5lb24iXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzE1NDA4MjgxMTk1IiwiUmVmbGVjdGFuY2UiOjAsIlNpemUiOlsiViIsMC45MzUzMSwxLjg2NDMzLDAuOTE2MTZdLCJUZXh0dXJlSUQiOiIiLCJUcmFuc3BhcmVuY3kiOjB9LCJyIjpbMC4wODE1NSwtMC4zMTIyNiwwLjA3MDA3LDEsMCwwLDAsMSwwLDAsMCwxXX0seyJjIjoiTWVzaFBhcnQiLCJuIjoiTGlnaHRQYXJ0IiwicCI6eyJDYXN0U2hhZG93Ijp0cnVlLCJDb2xvciI6WyJDIiwxLDEsMV0sIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiTmVvbiJdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTU0MDgyODE0NjYiLCJSZWZsZWN0YW5jZSI6MCwiU2l6ZSI6WyJWIiwxLjAyMDY0LDEuMTMyOTIsMC44NzIzMV0sIlRleHR1cmVJRCI6IiIsIlRyYW5zcGFyZW5jeSI6MH0sInIiOlswLjA0MTUsLTAuNjA2NjksMC4wMjg1OSwxLDAsMCwwLDEsMCwwLDAsMV19XX0sImNoIjp0cnVlLCJnIjpbMCwtMS43ODIzOSwtMC4wMzc3NCwxLDAsMCwwLDEsMCwwLDAsMV19LCJTbm93RGFnZ2VyQ2hyb21hIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiQ2hyb21hIFNub3cgRGFnZ2VyIiwiaW1nIjoicmJ4YXNzZXRpZDovLzEyODc0OTgwNTY4NTkyNSIsInNyYyI6ImZ1bGwiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiQ2FzdFNoYWRvdyI6dHJ1ZSwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuMzMxMjYsMi43NTEyNiwwLjY1Njk5XSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IkRlY2FsIiwibiI6IkNocm9tYSIsInAiOnsiQ29sb3IzIjpbIkMiLDEsMC4wMzUyOSwwXSwiRmFjZSI6WyJFIiwiTm9ybWFsSWQiLCJMZWZ0Il0sIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vMTA5NDAzMDk2NDkxNzg4IiwiVHJhbnNwYXJlbmN5IjowLCJaSW5kZXgiOjF9fSx7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTQwNjMzMzk2NjM1ODYxIiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMC4wNTk3OCwwLjA1OTc4LDAuMDU5NzhdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vNzc4MTI5NjQ2MDEyMTUiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fV19LCJjaCI6dHJ1ZSwiZyI6WzAsLTAuODExNjIsLTAuMDkyNTYsMSwwLDAsMCwxLDAsMCwwLDFdfSwiU2xhc2hlckNocm9tYSI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkNocm9tYSBTbGFzaGVyIiwiaW1nIjoicmJ4YXNzZXRpZDovLzMxODczOTgzODUiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjQ1LDAuNDUsMC40NV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MjgzNzA5ODIyIiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzMxNzExMDc1NTkifX0seyJjIjoiRGVjYWwiLCJuIjoiQ2hyb21hIiwicCI6eyJUcmFuc3BhcmVuY3kiOjAsIkNvbG9yMyI6WyJDIiwwLDAuNDcwODksMV0sIkZhY2UiOlsiRSIsIk5vcm1hbElkIiwiQmFjayJdLCJaSW5kZXgiOjEsIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vMzE3MTEwNzcxNSJ9LCJ0IjpbIkNocm9tYURlY2FsIl19XX0sImNoIjp0cnVlfSwiWWVsbG93U2VlciI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IlllbGxvdyBTZWVyIiwiaW1nIjoicmJ4YXNzZXRpZDovLzMxODQxMzk2NDgiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNSwzLjEsMV19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjcsMC45MSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0P2lkPTE1NjA5MjIzOCIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8zMTg0MDYzNjIzIn19XX0sImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjUsMy4xLDFdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC43LDAuOTEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldD9pZD0xNTYwOTIyMzgiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMzE4NDA2MzYyMyJ9fV19LCJnIjpbMC4wNjEsLTEsMC4yLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJBY2UiOnsidCI6Ikd1biIsInIiOiJSYXJlIiwibm0iOiJBY2UiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTIzODU0NjU3NyIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMS41LDEuNSwxLjVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNzgyMDgxOTQifX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJTbm93RGFnZ2VyIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiU25vdyBEYWdnZXIiLCJpbWciOiJyYnh0aHVtYjovL3R5cGU9QXNzZXQmdz0xNTAmaD0xNTAmaWQ9OTUzMjg0NDk5ODEyMzgiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vNzc4MTI5NjQ2MDEyMTUiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xNDA2MzMzOTY2MzU4NjEiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjM2MDM5LDIuOTkwMDksMC43MTM3NV19fSwiaCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vNzc4MTI5NjQ2MDEyMTUiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xNDA2MzMzOTY2MzU4NjEiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjM2MDM5LDIuOTkwMDksMC43MTM3NV19fSwiZyI6WzAsLTAuODExNjIsLTAuMDkyNTYsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIlBpeGVsIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiUGl4ZWwiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTM2NTM0NzE2NiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yNSwwLjc1LDNdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMiwzLDNdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTM2MTYyOTg0NCIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MzYxNjMwMTE0In19XX0sImExIjpbLTAuMDA2MzQsMC4wMzUxNywtMC4yMjA3MywwLjk5ODE3LC0wLjA2MDQ5LC0wLjAwMDc1LDAuMDA2MDgsMC4wODc5OCwwLjk5NjEsLTAuMDYwMTksLTAuOTk0MjgsMC4wODgxOF0sImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjI1LDAuNzUsM119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwyLDMsM10sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MzYxNjI5ODQ0IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0zNjE2MzAxMTQifX0seyJjIjoiUGFydCIsIm4iOiJFZmZlY3RGdWxsIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjEsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjI1LDMuMTUsMC42XX0sInIiOlswLDAsMCwxLDAsMCwwLDAsMSwwLC0xLDBdfSx7ImMiOiJQYXJ0IiwibiI6IkVmZmVjdEhhbGYiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MSwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMjUsMi43NSwwLjZdfSwiciI6WzAuMDAwMjQsMC4wMDAyNCwwLjE5OTcxLDEsMCwwLDAsMCwxLDAsLTEsMF19LHsiYyI6IlBhcnQiLCJuIjoiRWZmZWN0Q2VudGVyIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjEsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjI1LDAuMiwwLjJdfSwiciI6WzAsMCwwLjEyNDUxLDEsMCwwLDAsMCwxLDAsLTEsMF19XX0sImciOlswLjA0MDk2LDAuMDIyODYsMS4xMDUzNiwxLDAsMCwwLDAsMSwwLC0xLDBdLCJzb3VuZHMiOlt7Im4iOiJMdW5nZSIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjowLjUsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMjIyMjA4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX0seyJuIjoiU2xhc2giLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MC41LCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjIyMjIxNiIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19LHsibiI6IlVuc2hlYXRoIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjAuNSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIyMjIyMjUiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fSx7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIkNhbmR5U3dpcmxfR18yMDE5Ijp7InQiOiJHdW4iLCJyIjoiUmFyZSIsIm5tIjoiQ2FuZHkgU3dpcmwiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTQ1MzQ4NzQ2MDIiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IkNvbG9yIjpbIkMiLDAuOTcyNTUsMC45NzI1NSwwLjk3MjU1XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiRmFicmljIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdLCJUcmFuc3BhcmVuY3kiOjB9LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiTWVzaElkIjoicmJ4YXNzZXRpZDovLzc5NDAxMzkyIiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMS42LDEuNiwxLjZdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vNDUzNDgzNjczMCIsIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXX19XX0sImciOlswLC0wLjcsLTAuMywxLDAsMCwwLDAsLTEsMCwxLDBdfSwiQmlvX0tfMjAyMyI6eyJ0IjoiS25pZmUiLCJyIjoiUmFyZSIsIm5tIjoiQmlvIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0xMjk2NTI5ODE3NCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MDE5OTciLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTI5MjY3NjYzNTUifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTAxOTk3IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzEyOTI2NzY2MzU1In19LHsiYyI6IlBhcnRpY2xlRW1pdHRlciIsIm4iOiJib3hjeWFuIiwicCI6eyJXaW5kQWZmZWN0c0RyYWciOmZhbHNlLCJTaGFwZVN0eWxlIjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZVN0eWxlIiwiVm9sdW1lIl0sIlNxdWFzaCI6WyJOUyIsWzAsMCwwXSxbMSwwLDBdXSwiRmxpcGJvb2tNb2RlIjpbIkUiLCJQYXJ0aWNsZUZsaXBib29rTW9kZSIsIkxvb3AiXSwiQ29sb3IiOlsiQ1MiLFswLDAsMSwwLjk2ODYzXSxbMSwwLDEsMC45Njg2M11dLCJEcmFnIjowLCJaT2Zmc2V0IjotMSwiVGltZVNjYWxlIjoxLCJMaWdodEluZmx1ZW5jZSI6MCwiRmxpcGJvb2tGcmFtZXJhdGUiOlsiTlIiLDE1LjksMzBdLCJGbGlwYm9va1N0YXJ0UmFuZG9tIjpmYWxzZSwiTGlmZXRpbWUiOlsiTlIiLDEsMV0sIlNwZWVkIjpbIk5SIiwwLDBdLCJCcmlnaHRuZXNzIjoyLjU3LCJGbGlwYm9va0xheW91dCI6WyJFIiwiUGFydGljbGVGbGlwYm9va0xheW91dCIsIkdyaWQ4eDgiXSwiVGV4dHVyZSI6InJieGFzc2V0aWQ6Ly8xMTU1MjAyNjk3NDczMDUiLCJFbmFibGVkIjp0cnVlLCJBY2NlbGVyYXRpb24iOlsiViIsMCwwLDBdLCJSb3RTcGVlZCI6WyJOUiIsLTIwLDIwXSwiU2hhcGVQYXJ0aWFsIjoxLCJTaGFwZUluT3V0IjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZUluT3V0IiwiT3V0d2FyZCJdLCJMb2NrZWRUb1BhcnQiOmZhbHNlLCJSYXRlIjozLCJSb3RhdGlvbiI6WyJOUiIsLTM2MCwzNjBdLCJUcmFuc3BhcmVuY3kiOlsiTlMiLFswLDEsMF0sWzAuMTY5MzYsMCwwXSxbMC41MTE4MywwLDBdLFswLjg3NTQ3LDAuMjc1LDBdLFsxLDEsMF1dLCJPcmllbnRhdGlvbiI6WyJFIiwiUGFydGljbGVPcmllbnRhdGlvbiIsIkZhY2luZ0NhbWVyYSJdLCJWZWxvY2l0eUluaGVyaXRhbmNlIjowLCJMaWdodEVtaXNzaW9uIjoxLCJFbWlzc2lvbkRpcmVjdGlvbiI6WyJFIiwiTm9ybWFsSWQiLCJUb3AiXSwiU2hhcGUiOlsiRSIsIlBhcnRpY2xlRW1pdHRlclNoYXBlIiwiQm94Il0sIlNpemUiOlsiTlMiLFswLDAuMTg3NSwwXSxbMSwwLjQzNzUsMF1dfX0seyJjIjoiUGFydGljbGVFbWl0dGVyIiwibiI6ImJveGN5YW4iLCJwIjp7IldpbmRBZmZlY3RzRHJhZyI6ZmFsc2UsIlNoYXBlU3R5bGUiOlsiRSIsIlBhcnRpY2xlRW1pdHRlclNoYXBlU3R5bGUiLCJWb2x1bWUiXSwiU3F1YXNoIjpbIk5TIixbMCwwLDBdLFsxLDAsMF1dLCJGbGlwYm9va01vZGUiOlsiRSIsIlBhcnRpY2xlRmxpcGJvb2tNb2RlIiwiTG9vcCJdLCJDb2xvciI6WyJDUyIsWzAsMCwxLDAuOTY4NjNdLFsxLDAsMSwwLjk2ODYzXV0sIkRyYWciOjAsIlpPZmZzZXQiOi0xLCJUaW1lU2NhbGUiOjEsIkxpZ2h0SW5mbHVlbmNlIjowLCJGbGlwYm9va0ZyYW1lcmF0ZSI6WyJOUiIsMTUuOSwzMF0sIkZsaXBib29rU3RhcnRSYW5kb20iOmZhbHNlLCJMaWZldGltZSI6WyJOUiIsMSwxXSwiU3BlZWQiOlsiTlIiLDAsMF0sIkJyaWdodG5lc3MiOjIuNTcsIkZsaXBib29rTGF5b3V0IjpbIkUiLCJQYXJ0aWNsZUZsaXBib29rTGF5b3V0IiwiR3JpZDh4OCJdLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzExNTUyMDI2OTc0NzMwNSIsIkVuYWJsZWQiOnRydWUsIkFjY2VsZXJhdGlvbiI6WyJWIiwwLDAsMF0sIlJvdFNwZWVkIjpbIk5SIiwtMjAsMjBdLCJTaGFwZVBhcnRpYWwiOjEsIlNoYXBlSW5PdXQiOlsiRSIsIlBhcnRpY2xlRW1pdHRlclNoYXBlSW5PdXQiLCJPdXR3YXJkIl0sIkxvY2tlZFRvUGFydCI6dHJ1ZSwiUmF0ZSI6MywiUm90YXRpb24iOlsiTlIiLC0zNjAsMzYwXSwiVHJhbnNwYXJlbmN5IjpbIk5TIixbMCwxLDBdLFswLjE2OTM2LDAsMF0sWzAuNTExODMsMCwwXSxbMC44NzU0NywwLjI3NSwwXSxbMSwxLDBdXSwiT3JpZW50YXRpb24iOlsiRSIsIlBhcnRpY2xlT3JpZW50YXRpb24iLCJGYWNpbmdDYW1lcmEiXSwiVmVsb2NpdHlJbmhlcml0YW5jZSI6MCwiTGlnaHRFbWlzc2lvbiI6MSwiRW1pc3Npb25EaXJlY3Rpb24iOlsiRSIsIk5vcm1hbElkIiwiVG9wIl0sIlNoYXBlIjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZSIsIkJveCJdLCJTaXplIjpbIk5TIixbMCwwLjQsMF0sWzEsMC44MTI1LDBdXX19LHsiYyI6IlBhcnRpY2xlRW1pdHRlciIsIm4iOiJib3hwaW5rIiwicCI6eyJXaW5kQWZmZWN0c0RyYWciOmZhbHNlLCJTaGFwZVN0eWxlIjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZVN0eWxlIiwiVm9sdW1lIl0sIlNxdWFzaCI6WyJOUyIsWzAsMCwwXSxbMSwwLDBdXSwiRmxpcGJvb2tNb2RlIjpbIkUiLCJQYXJ0aWNsZUZsaXBib29rTW9kZSIsIkxvb3AiXSwiQ29sb3IiOlsiQ1MiLFswLDEsMCwwLjkwMTk2XSxbMSwxLDAsMC45MDE5Nl1dLCJEcmFnIjowLCJaT2Zmc2V0IjotMSwiVGltZVNjYWxlIjoxLCJMaWdodEluZmx1ZW5jZSI6MCwiRmxpcGJvb2tGcmFtZXJhdGUiOlsiTlIiLDE1LjksMzBdLCJGbGlwYm9va1N0YXJ0UmFuZG9tIjpmYWxzZSwiTGlmZXRpbWUiOlsiTlIiLDEsMV0sIlNwZWVkIjpbIk5SIiwwLDBdLCJCcmlnaHRuZXNzIjoyLjU3LCJGbGlwYm9va0xheW91dCI6WyJFIiwiUGFydGljbGVGbGlwYm9va0xheW91dCIsIkdyaWQ4eDgiXSwiVGV4dHVyZSI6InJieGFzc2V0aWQ6Ly8xMTU1MjAyNjk3NDczMDUiLCJFbmFibGVkIjp0cnVlLCJBY2NlbGVyYXRpb24iOlsiViIsMCwwLDBdLCJSb3RTcGVlZCI6WyJOUiIsLTIwLDIwXSwiU2hhcGVQYXJ0aWFsIjoxLCJTaGFwZUluT3V0IjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZUluT3V0IiwiT3V0d2FyZCJdLCJMb2NrZWRUb1BhcnQiOmZhbHNlLCJSYXRlIjozLCJSb3RhdGlvbiI6WyJOUiIsLTM2MCwzNjBdLCJUcmFuc3BhcmVuY3kiOlsiTlMiLFswLDEsMF0sWzAuMTY5MzYsMCwwXSxbMC41MTE4MywwLDBdLFswLjg3NTQ3LDAuMjc1LDBdLFsxLDEsMF1dLCJPcmllbnRhdGlvbiI6WyJFIiwiUGFydGljbGVPcmllbnRhdGlvbiIsIkZhY2luZ0NhbWVyYSJdLCJWZWxvY2l0eUluaGVyaXRhbmNlIjowLCJMaWdodEVtaXNzaW9uIjoxLCJFbWlzc2lvbkRpcmVjdGlvbiI6WyJFIiwiTm9ybWFsSWQiLCJUb3AiXSwiU2hhcGUiOlsiRSIsIlBhcnRpY2xlRW1pdHRlclNoYXBlIiwiQm94Il0sIlNpemUiOlsiTlMiLFswLDAuMTg3NSwwXSxbMSwwLjMxMjUsMF1dfX0seyJjIjoiUGFydGljbGVFbWl0dGVyIiwibiI6ImJveHBpbmsiLCJwIjp7IldpbmRBZmZlY3RzRHJhZyI6ZmFsc2UsIlNoYXBlU3R5bGUiOlsiRSIsIlBhcnRpY2xlRW1pdHRlclNoYXBlU3R5bGUiLCJWb2x1bWUiXSwiU3F1YXNoIjpbIk5TIixbMCwwLDBdLFsxLDAsMF1dLCJGbGlwYm9va01vZGUiOlsiRSIsIlBhcnRpY2xlRmxpcGJvb2tNb2RlIiwiTG9vcCJdLCJDb2xvciI6WyJDUyIsWzAsMSwwLDAuOTAxOTZdLFsxLDEsMCwwLjkwMTk2XV0sIkRyYWciOjAsIlpPZmZzZXQiOi0xLCJUaW1lU2NhbGUiOjEsIkxpZ2h0SW5mbHVlbmNlIjowLCJGbGlwYm9va0ZyYW1lcmF0ZSI6WyJOUiIsMTUuOSwzMF0sIkZsaXBib29rU3RhcnRSYW5kb20iOmZhbHNlLCJMaWZldGltZSI6WyJOUiIsMSwxXSwiU3BlZWQiOlsiTlIiLDAsMF0sIkJyaWdodG5lc3MiOjIuNTcsIkZsaXBib29rTGF5b3V0IjpbIkUiLCJQYXJ0aWNsZUZsaXBib29rTGF5b3V0IiwiR3JpZDh4OCJdLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzExNTUyMDI2OTc0NzMwNSIsIkVuYWJsZWQiOnRydWUsIkFjY2VsZXJhdGlvbiI6WyJWIiwwLDAsMF0sIlJvdFNwZWVkIjpbIk5SIiwtMjAsMjBdLCJTaGFwZVBhcnRpYWwiOjEsIlNoYXBlSW5PdXQiOlsiRSIsIlBhcnRpY2xlRW1pdHRlclNoYXBlSW5PdXQiLCJPdXR3YXJkIl0sIkxvY2tlZFRvUGFydCI6dHJ1ZSwiUmF0ZSI6MywiUm90YXRpb24iOlsiTlIiLC0zNjAsMzYwXSwiVHJhbnNwYXJlbmN5IjpbIk5TIixbMCwxLDBdLFswLjE2OTM2LDAsMF0sWzAuNTExODMsMCwwXSxbMC44NzU0NywwLjI3NSwwXSxbMSwxLDBdXSwiT3JpZW50YXRpb24iOlsiRSIsIlBhcnRpY2xlT3JpZW50YXRpb24iLCJGYWNpbmdDYW1lcmEiXSwiVmVsb2NpdHlJbmhlcml0YW5jZSI6MCwiTGlnaHRFbWlzc2lvbiI6MSwiRW1pc3Npb25EaXJlY3Rpb24iOlsiRSIsIk5vcm1hbElkIiwiVG9wIl0sIlNoYXBlIjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZSIsIkJveCJdLCJTaXplIjpbIk5TIixbMCwwLjQsMF0sWzEsMC44MTI1LDBdXX19LHsiYyI6IlBhcnRpY2xlRW1pdHRlciIsIm4iOiJkb3RjeWFuIiwicCI6eyJXaW5kQWZmZWN0c0RyYWciOmZhbHNlLCJTaGFwZVN0eWxlIjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZVN0eWxlIiwiVm9sdW1lIl0sIlNxdWFzaCI6WyJOUyIsWzAsMCwwXSxbMSwwLDBdXSwiRmxpcGJvb2tNb2RlIjpbIkUiLCJQYXJ0aWNsZUZsaXBib29rTW9kZSIsIkxvb3AiXSwiQ29sb3IiOlsiQ1MiLFswLDAsMC42LDFdLFsxLDAsMC42LDFdXSwiRHJhZyI6NSwiWk9mZnNldCI6MSwiVGltZVNjYWxlIjowLjM1LCJMaWdodEluZmx1ZW5jZSI6MCwiRmxpcGJvb2tGcmFtZXJhdGUiOlsiTlIiLDEsMV0sIkZsaXBib29rU3RhcnRSYW5kb20iOmZhbHNlLCJMaWZldGltZSI6WyJOUiIsMC43LDFdLCJTcGVlZCI6WyJOUiIsMywzXSwiQnJpZ2h0bmVzcyI6Ny4xMTUsIkZsaXBib29rTGF5b3V0IjpbIkUiLCJQYXJ0aWNsZUZsaXBib29rTGF5b3V0IiwiTm9uZSJdLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzE1MzkzMzI3NzYiLCJFbmFibGVkIjp0cnVlLCJBY2NlbGVyYXRpb24iOlsiViIsMCwwLDBdLCJSb3RTcGVlZCI6WyJOUiIsMCwwXSwiU2hhcGVQYXJ0aWFsIjoxLCJTaGFwZUluT3V0IjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZUluT3V0IiwiT3V0d2FyZCJdLCJMb2NrZWRUb1BhcnQiOmZhbHNlLCJSYXRlIjo1LCJSb3RhdGlvbiI6WyJOUiIsMCwwXSwiVHJhbnNwYXJlbmN5IjpbIk5TIixbMCwxLDBdLFswLjA4ODQsMSwwXSxbMC4xODgyOSwwLjc0Mzc1LDBdLFswLjI2MjkyLDAuNTUsMF0sWzAuMzM0MSwwLjM4MTI1LDBdLFswLjQ4Nzk0LDAuMDY4NzUsMF0sWzAuNjc2MjMsMC4wNzUsMF0sWzAuODAwMjMsMC4yLDBdLFswLjg5ODk3LDAuNDE4NzUsMF0sWzAuOTU3NTIsMC42MTI1LDBdLFsxLDAuOTkzNzUsMF1dLCJPcmllbnRhdGlvbiI6WyJFIiwiUGFydGljbGVPcmllbnRhdGlvbiIsIkZhY2luZ0NhbWVyYSJdLCJWZWxvY2l0eUluaGVyaXRhbmNlIjowLCJMaWdodEVtaXNzaW9uIjoxLCJFbWlzc2lvbkRpcmVjdGlvbiI6WyJFIiwiTm9ybWFsSWQiLCJUb3AiXSwiU2hhcGUiOlsiRSIsIlBhcnRpY2xlRW1pdHRlclNoYXBlIiwiQm94Il0sIlNpemUiOlsiTlMiLFswLDAuMDUsMF0sWzEsMCwwXV19fSx7ImMiOiJQYXJ0aWNsZUVtaXR0ZXIiLCJuIjoiZG90cGluayIsInAiOnsiV2luZEFmZmVjdHNEcmFnIjpmYWxzZSwiU2hhcGVTdHlsZSI6WyJFIiwiUGFydGljbGVFbWl0dGVyU2hhcGVTdHlsZSIsIlZvbHVtZSJdLCJTcXVhc2giOlsiTlMiLFswLDAsMF0sWzEsMCwwXV0sIkZsaXBib29rTW9kZSI6WyJFIiwiUGFydGljbGVGbGlwYm9va01vZGUiLCJMb29wIl0sIkNvbG9yIjpbIkNTIixbMCwwLjg4MjM1LDAsMV0sWzEsMC44ODIzNSwwLDFdXSwiRHJhZyI6NSwiWk9mZnNldCI6MSwiVGltZVNjYWxlIjowLjM1LCJMaWdodEluZmx1ZW5jZSI6MCwiRmxpcGJvb2tGcmFtZXJhdGUiOlsiTlIiLDEsMV0sIkZsaXBib29rU3RhcnRSYW5kb20iOmZhbHNlLCJMaWZldGltZSI6WyJOUiIsMC43LDFdLCJTcGVlZCI6WyJOUiIsMywzXSwiQnJpZ2h0bmVzcyI6Ny4xMTUsIkZsaXBib29rTGF5b3V0IjpbIkUiLCJQYXJ0aWNsZUZsaXBib29rTGF5b3V0IiwiTm9uZSJdLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzE1MzkzMzI3NzYiLCJFbmFibGVkIjp0cnVlLCJBY2NlbGVyYXRpb24iOlsiViIsMCwwLDBdLCJSb3RTcGVlZCI6WyJOUiIsMCwwXSwiU2hhcGVQYXJ0aWFsIjoxLCJTaGFwZUluT3V0IjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZUluT3V0IiwiT3V0d2FyZCJdLCJMb2NrZWRUb1BhcnQiOmZhbHNlLCJSYXRlIjo1LCJSb3RhdGlvbiI6WyJOUiIsMCwwXSwiVHJhbnNwYXJlbmN5IjpbIk5TIixbMCwxLDBdLFswLjA4ODQsMSwwXSxbMC4xODgyOSwwLjc0Mzc1LDBdLFswLjI2MjkyLDAuNTUsMF0sWzAuMzM0MSwwLjM4MTI1LDBdLFswLjQ4Nzk0LDAuMDY4NzUsMF0sWzAuNjc2MjMsMC4wNzUsMF0sWzAuODAwMjMsMC4yLDBdLFswLjg5ODk3LDAuNDE4NzUsMF0sWzAuOTU3NTIsMC42MTI1LDBdLFsxLDAuOTkzNzUsMF1dLCJPcmllbnRhdGlvbiI6WyJFIiwiUGFydGljbGVPcmllbnRhdGlvbiIsIkZhY2luZ0NhbWVyYSJdLCJWZWxvY2l0eUluaGVyaXRhbmNlIjowLCJMaWdodEVtaXNzaW9uIjoxLCJFbWlzc2lvbkRpcmVjdGlvbiI6WyJFIiwiTm9ybWFsSWQiLCJUb3AiXSwiU2hhcGUiOlsiRSIsIlBhcnRpY2xlRW1pdHRlclNoYXBlIiwiQm94Il0sIlNpemUiOlsiTlMiLFswLDAuMDUsMF0sWzEsMCwwXV19fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJNYWdtYV9HXzIwMjEiOnsidCI6Ikd1biIsInIiOiJSYXJlIiwibm0iOiJNYWdtYSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9NzgwMDI1MjU3MiIsInNyYyI6Im9sZCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC4xMDU4OCwwLjE2NDcxLDAuMjA3ODRdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuMiwxLjE4LDEuMzVdLCJUcmFuc3BhcmVuY3kiOjB9LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD03OTQwMTM5MiIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEuNSwxLjUsMS41XSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzc3NTgzMjI5ODIiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fV19LCJnIjpbMCwtMC43LC0wLjMsMSwwLDAsMCwwLC0xLDAsMSwwXX0sIlBlcHBlcm1pbnQiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJQZXBwZXJtaW50IiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD02MDc2MDY3NzUwIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiVGV4dHVyZUlEIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD02MDc0Nzg5MzYwIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjA4NTAyNTI5NSIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjI1NywyLjk2NCwxLjEwNF19fSwiaCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUZXh0dXJlSUQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTYwNzQ3ODkzNjAiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82MDg1MDI1Mjk1IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJCcmljayJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMjU3LDIuOTY0LDEuMTA0XX19LCJnIjpbMCwtMS4yNSwwLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJEYW1wIjp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJEYW1wIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xOTg0NjEyNTMiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuNCwzLDAuN10sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNjE2NzMwNDIiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXX0sIktyeXB0byI6eyJ0IjoiS25pZmUiLCJyIjoiUmFyZSIsIm5tIjoiS3J5cHRvIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xOTg0NTg4NDEiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119",
    "LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNTU1NzI2NDIifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNTU1NzI2NDIifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiSmluZ2xlZ3VuIjp7InQiOiJHdW4iLCJyIjoiR29kbHkiLCJubSI6IkppbmdsZWd1biIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9NjEyMTY3ODI2MiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vNjEyNTg0Mzc1NSIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzYxMjU4NDM3MDQiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC43NTE1LDEuNzk5MDUsMS4xNzUzM119LCJrIjpbeyJjIjoiQXR0YWNobWVudCIsIm4iOiJVcCIsInAiOnsiVmlzaWJsZSI6ZmFsc2UsIkNGcmFtZSI6WyJGIiwwLDAsMSwxLDAsMCwwLDEsMCwwLDAsMV19fSx7ImMiOiJBdHRhY2htZW50IiwibiI6IkZvcndhcmQiLCJwIjp7IlZpc2libGUiOmZhbHNlLCJDRnJhbWUiOlsiRiIsMCwxLDAsMSwwLDAsMCwxLDAsMCwwLDFdfX1dfSwiZyI6WzAuMCwtMC41NDA0LC0wLjMzMTQsMS4wLDAuMCwwLjAsMC4wLDAuMCwtMS4wLDAuMCwxLjAsMC4wXX0sIlJlZEx1Z2VyIjp7InQiOiJHdW4iLCJyIjoiR29kbHkiLCJubSI6IlJlZCBMdWdlciIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MzMyMDQ0NTgzIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAsMC41NjA3OCwwLjYxMTc2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC41MSwxLjE4LDEuMzVdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMC4yLDAuM10sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEuOCwxLjgsMS44XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD05NTM1NjA5MCIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTI2NTM0ODY2In19XX0sImExIjpbMC4xNSwwLjAzODM1LDAuMzMzMjEsMSwwLDAsMCwwLDEsMCwtMSwwXSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLDAuNTYwNzgsMC42MTE3Nl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNTEsMS4xOCwxLjM1XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDAuMiwwLjNdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLjgsMS44LDEuOF0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9OTUzNTYwOTAiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyNjUzNDg2NiJ9fV19LCJnIjpbMCwtMC4yMDYsMC41LDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiR3Vuc2hvdCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjowLjcsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEwMjA5ODAzIiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX0seyJuIjoiUmVsb2FkIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJyYnhhc3NldGlkOi8vNDc1MzQxNDE5OSIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIlRoZVNlZXIiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJTZWVyIiwiaW1nIjoicmJ4YXNzZXRpZDovLzMxODQxMzk3NjUiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNSwzLjEsMV19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjcsMC45MSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0P2lkPTE1NjA5MjIzOCIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldD9pZD0xNTYwOTIyNTMifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNSwzLjEsMV19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjcsMC45MSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0P2lkPTE1NjA5MjIzOCIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldD9pZD0xNTYwOTIyNTMifX1dfSwiZyI6WzAuMDYxLC0xLDAuMiwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiU2xlaWdoX0tfMjAyNCI6eyJ0IjoiS25pZmUiLCJyIjoiUmFyZSIsIm5tIjoiU2xlaWdoIiwiaW1nIjoicmJ4dGh1bWI6Ly90eXBlPUFzc2V0Jnc9MTUwJmg9MTUwJmlkPTc0OTE3MzE4MDI3MTY1Iiwic3JjIjoib2xkIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJSZWZsZWN0YW5jZSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddLCJUcmFuc3BhcmVuY3kiOjB9LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly84NTY0NjIyOTg5MzIzMyIsIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXX19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdfSwiTXVtbXkiOnsidCI6Ikd1biIsInIiOiJSYXJlIiwibm0iOiJNdW1teSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MzE1MTU1NTkxIiwic3JjIjoib2xkIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNtb290aFBsYXN0aWMiXSwiUmVmbGVjdGFuY2UiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC4yLDEuODMsMS4wM10sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMS42LDEuNiwxLjZdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMzE1MTU0NDQ1IiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJYZW5vX0tfMjAyNSI6eyJ0IjoiS25pZmUiLCJyIjoiUmFyZSIsIm5tIjoiWGVubyIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD04MDQ5MjQ4NzQ1NDQwMCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MDE5OTciLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTAxMzc5NTE2ODU4ODYyIn19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdfSwiR2luZ2VyR3VuIjp7InQiOiJHdW4iLCJyIjoiUmFyZSIsIm5tIjoiR2luZ2VyIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0zMzI0OTcwMzgiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJSZWZsZWN0YW5jZSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiU2l6ZSI6WyJWIiwwLjIsMS44MywxLjAzXSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDEzOTIiLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwxLjUsMS41LDEuNV0sIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9NTM1MzY3NzU3MyIsIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXX19XX0sImciOlswLC0wLjcsLTAuMywxLDAsMCwwLDAsLTEsMCwxLDBdfSwiU3BlY3RydW0iOnsidCI6IktuaWZlIiwiciI6IlJhcmUiLCJubSI6IlNwZWN0cnVtIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xOTg0NTg4NjIiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNjI3MTgzMDAifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNjI3MTgzMDAifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiUmFpbmJvd0d1biI6eyJ0IjoiR3VuIiwiciI6IlJhcmUiLCJubSI6IlJhaW5ib3ciLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTMxODM2NDAxNDUiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNtb290aFBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIsMS44MywxLjAzXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEuNSwxLjUsMS41XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD03OTQwMTM5MiIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8zMTgzNDA4MTk2In19XX0sImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNtb290aFBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIsMS44MywxLjAzXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEuNSwxLjUsMS41XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD03OTQwMTM5MiIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8zMTgzNDA4MTk2In19XX0sImciOlswLC0wLjcsLTAuMywxLDAsMCwwLDAsLTEsMCwxLDBdLCJzb3VuZHMiOlt7Im4iOiJHdW5zaG90IiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjAuNywiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTAyMDk4MDMiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fSx7Im4iOiJSZWxvYWQiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6InJieGFzc2V0aWQ6Ly80NzUzNDE0MTk5IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiSWNlZHJpbGxlcl9HXzIwMjAiOnsidCI6Ikd1biIsInIiOiJMZWdlbmRhcnkiLCJubSI6IkljZWRyaWxsZXIiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTYxMjE4NjY0OTAiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJSZWZsZWN0YW5jZSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiU2l6ZSI6WyJWIiwwLjIsMS44MywxLjAzXSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDEzOTIiLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwxLjYsMS42LDEuNl0sIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly82MTIxODY1NjY5IiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJTYW50YXNTcGlyaXQiOnsidCI6IktuaWZlIiwiciI6IkxlZ2VuZGFyeSIsIm5tIjoiU2FudGEncyBTcGlyaXQiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTYxMjMzNTc3NzUiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJEaWFtb25kUGxhdGUiXSwiUmVmbGVjdGFuY2UiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC40LDMsMC43XSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6InJieGFzc2V0aWQ6Ly85NTc3MjY1NTgiLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly82MTIzMzU2NDI0IiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV19LCJUcmVlS25pZmUyMDIzIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiRXZlcmdyZWVuIiwiaW1nIjoicmJ4YXNzZXRpZDovLzE1Njk0MzU3MTM3Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMSwwLDBdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQxNDM1LDQuMTQzNSwxLjAyMTE0XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuMDA0NiwwLjAwNDYsMC4wMDQ2XSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzE1NDA4MjgwNTczIiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzE1NDA4MjQ0Njg0In19LHsiYyI6Ik1vZGVsIiwibiI6IkxpZ2h0UGFydHMiLCJwIjp7fSwiayI6W3siYyI6Ik1lc2hQYXJ0IiwibiI6IkxpZ2h0UGFydCIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuOTcyNTUsMC44NTA5OCwwLjQyNzQ1XSwiVGV4dHVyZUlEIjoiIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTU0MDgyODEzOTYiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIk5lb24iXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwxLjA1NDYsMi4yMDUyMywwLjg0NTY1XX0sInIiOlswLjAyNDc5LDAuMDAwOTIsLTAuMTM2NjksMSwwLDAsMCwxLDAsMCwwLDFdfSx7ImMiOiJNZXNoUGFydCIsIm4iOiJMaWdodFBhcnQiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjk3MjU1LDAuODUwOTgsMC40Mjc0NV0sIlRleHR1cmVJRCI6IiIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzE1NDA4MjgxMTI3IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJOZW9uIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMS4wMDM0MiwyLjE0MjIyLDEuMDMxMl19LCJyIjpbMC4wNzY2NywtMC4xOTA3MywwLjEyMzM4LDEsMCwwLDAsMSwwLDAsMCwxXX0seyJjIjoiTWVzaFBhcnQiLCJuIjoiTGlnaHRQYXJ0IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC45NzI1NSwwLjg1MDk4LDAuNDI3NDVdLCJUZXh0dXJlSUQiOiIiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xNTQwODI4MTI5OCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiTmVvbiJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMTEyOTksMC4xMzMyNCwwLjA2MzEyXX0sInIiOlstMC4wMzc3MSwxLjE3NDEsLTAuMDI5NzksMSwwLDAsMCwxLDAsMCwwLDFdfSx7ImMiOiJNZXNoUGFydCIsIm4iOiJMaWdodFBhcnQiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjk3MjU1LDAuODUwOTgsMC40Mjc0NV0sIlRleHR1cmVJRCI6IiIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzE1NDA4MjgxMTk1IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJOZW9uIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC45MzUzMSwxLjg2NDMzLDAuOTE2MTZdfSwiciI6WzAuMDgxMTIsLTAuMzEyMzIsMC4wNzAxOSwxLDAsMCwwLDEsMCwwLDAsMV19LHsiYyI6Ik1lc2hQYXJ0IiwibiI6IkxpZ2h0UGFydCIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuOTcyNTUsMC44NTA5OCwwLjQyNzQ1XSwiVGV4dHVyZUlEIjoiIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTU0MDgyODE0NjYiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIk5lb24iXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwxLjAyMDY0LDEuMTMyOTIsMC44NzIzMV19LCJyIjpbMC4wNDE1MSwtMC42MDY1NywwLjAyODcyLDEsMCwwLDAsMSwwLDAsMCwxXX1dfSx7ImMiOiJQYXJ0aWNsZUVtaXR0ZXIiLCJuIjoiZmFjaW5nY2FtZXJhIiwicCI6eyJXaW5kQWZmZWN0c0RyYWciOmZhbHNlLCJTaGFwZVN0eWxlIjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZVN0eWxlIiwiVm9sdW1lIl0sIlNxdWFzaCI6WyJOUyIsWzAsMC4yNjI1LDBdLFswLjA1MTEyLC0wLjI2MjUsMF0sWzAuMTM3MTYsMC4xMTI1LDBdLFswLjM1NDExLC0wLjExMjUsMF0sWzAuNzAyLDAuMTEyNSwwXSxbMSwwLDBdXSwiRmxpcGJvb2tNb2RlIjpbIkUiLCJQYXJ0aWNsZUZsaXBib29rTW9kZSIsIkxvb3AiXSwiQ29sb3IiOlsiQ1MiLFswLDEsMSwxXSxbMSwxLDEsMV1dLCJEcmFnIjoxLCJaT2Zmc2V0IjowLCJUaW1lU2NhbGUiOjEsIkxpZ2h0SW5mbHVlbmNlIjoxLCJGbGlwYm9va0ZyYW1lcmF0ZSI6WyJOUiIsMSwxXSwiRmxpcGJvb2tTdGFydFJhbmRvbSI6ZmFsc2UsIkxpZmV0aW1lIjpbIk5SIiwxLDFdLCJTcGVlZCI6WyJOUiIsMSwzXSwiQnJpZ2h0bmVzcyI6MSwiRmxpcGJvb2tMYXlvdXQiOlsiRSIsIlBhcnRpY2xlRmxpcGJvb2tMYXlvdXQiLCJOb25lIl0sIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vMTE5NzgzNjczNjI0MzgxIiwiRW5hYmxlZCI6dHJ1ZSwiQWNjZWxlcmF0aW9uIjpbIlYiLDAsMCwwXSwiUm90U3BlZWQiOlsiTlIiLC0zMDAsMzAwXSwiU2hhcGVQYXJ0aWFsIjoxLCJTaGFwZUluT3V0IjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZUluT3V0IiwiT3V0d2FyZCJdLCJMb2NrZWRUb1BhcnQiOnRydWUsIlJhdGUiOjEwLCJSb3RhdGlvbiI6WyJOUiIsLTM2MCwzNjBdLCJUcmFuc3BhcmVuY3kiOlsiTlMiLFswLDEsMF0sWzAuMTgyMDQsMC44NzUsMF0sWzAuMzA0MjQsMC4xMDYyNSwwXSxbMC41MDg3MywwLDBdLFswLjg4NDA0LDAuNTM3NSwwXSxbMSwxLDBdXSwiT3JpZW50YXRpb24iOlsiRSIsIlBhcnRpY2xlT3JpZW50YXRpb24iLCJGYWNpbmdDYW1lcmEiXSwiVmVsb2NpdHlJbmhlcml0YW5jZSI6MCwiTGlnaHRFbWlzc2lvbiI6MSwiRW1pc3Npb25EaXJlY3Rpb24iOlsiRSIsIk5vcm1hbElkIiwiVG9wIl0sIlNoYXBlIjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZSIsIkJveCJdLCJTaXplIjpbIk5TIixbMCwwLjM3NSwwXSxbMSwwLDBdXX19LHsiYyI6IlBhcnRpY2xlRW1pdHRlciIsIm4iOiJwYXJhbGxlbHBhcnRpY2xlcyIsInAiOnsiV2luZEFmZmVjdHNEcmFnIjpmYWxzZSwiU2hhcGVTdHlsZSI6WyJFIiwiUGFydGljbGVFbWl0dGVyU2hhcGVTdHlsZSIsIlZvbHVtZSJdLCJTcXVhc2giOlsiTlMiLFswLDAuMjYyNSwwXSxbMC4wNTExMiwtMC4yNjI1LDBdLFswLjEzNzE2LDAuMTEyNSwwXSxbMC4zNTQxMSwtMC4xMTI1LDBdLFswLjcwMiwwLjExMjUsMF0sWzEsMCwwXV0sIkZsaXBib29rTW9kZSI6WyJFIiwiUGFydGljbGVGbGlwYm9va01vZGUiLCJMb29wIl0sIkNvbG9yIjpbIkNTIixbMCwxLDEsMV0sWzEsMSwxLDFdXSwiRHJhZyI6MSwiWk9mZnNldCI6MCwiVGltZVNjYWxlIjoxLCJMaWdodEluZmx1ZW5jZSI6MSwiRmxpcGJvb2tGcmFtZXJhdGUiOlsiTlIiLDEsMV0sIkZsaXBib29rU3RhcnRSYW5kb20iOmZhbHNlLCJMaWZldGltZSI6WyJOUiIsMSwxXSwiU3BlZWQiOlsiTlIiLDEsMV0sIkJyaWdodG5lc3MiOjEsIkZsaXBib29rTGF5b3V0IjpbIkUiLCJQYXJ0aWNsZUZsaXBib29rTGF5b3V0IiwiTm9uZSJdLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzExOTc4MzY3MzYyNDM4MSIsIkVuYWJsZWQiOnRydWUsIkFjY2VsZXJhdGlvbiI6WyJWIiwwLDAsMF0sIlJvdFNwZWVkIjpbIk5SIiwtMzAwLDMwMF0sIlNoYXBlUGFydGlhbCI6MSwiU2hhcGVJbk91dCI6WyJFIiwiUGFydGljbGVFbWl0dGVyU2hhcGVJbk91dCIsIk91dHdhcmQiXSwiTG9ja2VkVG9QYXJ0Ijp0cnVlLCJSYXRlIjoyMCwiUm90YXRpb24iOlsiTlIiLC0zNjAsMzYwXSwiVHJhbnNwYXJlbmN5IjpbIk5TIixbMCwxLDBdLFswLjE4MjA0LDAuODc1LDBdLFswLjMwNDI0LDAuMTA2MjUsMF0sWzAuNTA4NzMsMCwwXSxbMC44ODQwNCwwLjUzNzUsMF0sWzEsMSwwXV0sIk9yaWVudGF0aW9uIjpbIkUiLCJQYXJ0aWNsZU9yaWVudGF0aW9uIiwiVmVsb2NpdHlQYXJhbGxlbCJdLCJWZWxvY2l0eUluaGVyaXRhbmNlIjowLCJMaWdodEVtaXNzaW9uIjoxLCJFbWlzc2lvbkRpcmVjdGlvbiI6WyJFIiwiTm9ybWFsSWQiLCJUb3AiXSwiU2hhcGUiOlsiRSIsIlBhcnRpY2xlRW1pdHRlclNoYXBlIiwiQm94Il0sIlNpemUiOlsiTlMiLFswLDAuMzc1LDBdLFsxLDAsMF1dfX0seyJjIjoiUGFydGljbGVFbWl0dGVyIiwibiI6InNtYWxsZG90cyIsInAiOnsiV2luZEFmZmVjdHNEcmFnIjpmYWxzZSwiU2hhcGVTdHlsZSI6WyJFIiwiUGFydGljbGVFbWl0dGVyU2hhcGVTdHlsZSIsIlZvbHVtZSJdLCJTcXVhc2giOlsiTlMiLFswLC0wLjE1MzA2LDBdLFswLjQ5MzksMC4xODM2NywwXSxbMSwtMC4xODM2NywwXV0sIkZsaXBib29rTW9kZSI6WyJFIiwiUGFydGljbGVGbGlwYm9va01vZGUiLCJMb29wIl0sIkNvbG9yIjpbIkNTIixbMCwxLDEsMV0sWzEsMSwxLDFdXSwiRHJhZyI6NC41LCJaT2Zmc2V0IjoxLCJUaW1lU2NhbGUiOjEsIkxpZ2h0SW5mbHVlbmNlIjowLCJGbGlwYm9va0ZyYW1lcmF0ZSI6WyJOUiIsMSwxXSwiRmxpcGJvb2tTdGFydFJhbmRvbSI6ZmFsc2UsIkxpZmV0aW1lIjpbIk5SIiwwLjUsM10sIlNwZWVkIjpbIk5SIiwxLjUsNF0sIkJyaWdodG5lc3MiOjEsIkZsaXBib29rTGF5b3V0IjpbIkUiLCJQYXJ0aWNsZUZsaXBib29rTGF5b3V0IiwiTm9uZSJdLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzIzNDYxNDExMDkiLCJFbmFibGVkIjp0cnVlLCJBY2NlbGVyYXRpb24iOlsiViIsMCwtMiwwXSwiUm90U3BlZWQiOlsiTlIiLDAsMF0sIlNoYXBlUGFydGlhbCI6MSwiU2hhcGVJbk91dCI6WyJFIiwiUGFydGljbGVFbWl0dGVyU2hhcGVJbk91dCIsIk91dHdhcmQiXSwiTG9ja2VkVG9QYXJ0IjpmYWxzZSwiUmF0ZSI6MywiUm90YXRpb24iOlsiTlIiLC0zNjAsMzYwXSwiVHJhbnNwYXJlbmN5IjpbIk5TIixbMCwxLDBdLFswLjA2OTgzLDAuMzI1LDBdLFswLjIyNjkzLDAsMF0sWzAuNTAyODcsMC4xMzEyNSwwXSxbMSwxLDBdXSwiT3JpZW50YXRpb24iOlsiRSIsIlBhcnRpY2xlT3JpZW50YXRpb24iLCJGYWNpbmdDYW1lcmEiXSwiVmVsb2NpdHlJbmhlcml0YW5jZSI6MCwiTGlnaHRFbWlzc2lvbiI6MSwiRW1pc3Npb25EaXJlY3Rpb24iOlsiRSIsIk5vcm1hbElkIiwiVG9wIl0sIlNoYXBlIjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZSIsIkJveCJdLCJTaXplIjpbIk5TIixbMCwwLjIsMF0sWzEsMC4yLDBdXX19LHsiYyI6IlBhcnRpY2xlRW1pdHRlciIsIm4iOiJjIiwicCI6eyJXaW5kQWZmZWN0c0RyYWciOmZhbHNlLCJTaGFwZVN0eWxlIjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZVN0eWxlIiwiVm9sdW1lIl0sIlNxdWFzaCI6WyJOUyIsWzAsMC42Mzc1LDBdLFswLjA2NjA4LC0wLjM3NSwwXSxbMC4xMDk3MywwLjExMjUsMF0sWzAuMjE1NzEsLTAuMzc1LDBdLFswLjQxMTQ3LDAuMTUsMF0sWzAuNzI0NDQsLTAuMzM3NSwwXSxbMSwwLDBdXSwiRmxpcGJvb2tNb2RlIjpbIkUiLCJQYXJ0aWNsZUZsaXBib29rTW9kZSIsIkxvb3AiXSwiQ29sb3IiOlsiQ1MiLFswLDAuNjAzOTIsMC42MTk2MSwwLjYxNTY5XSxbMSwwLjYwMzkyLDAuNjE5NjEsMC42MTU2OV1dLCJEcmFnIjowLCJaT2Zmc2V0IjotMSwiVGltZVNjYWxlIjowLjgsIkxpZ2h0SW5mbHVlbmNlIjowLCJGbGlwYm9va0ZyYW1lcmF0ZSI6WyJOUiIsMSwxXSwiRmxpcGJvb2tTdGFydFJhbmRvbSI6ZmFsc2UsIkxpZmV0aW1lIjpbIk5SIiwzLjUsNV0sIlNwZWVkIjpbIk5SIiwwLDBdLCJCcmlnaHRuZXNzIjozLjkyLCJGbGlwYm9va0xheW91dCI6WyJFIiwiUGFydGljbGVGbGlwYm9va0xheW91dCIsIk5vbmUiXSwiVGV4dHVyZSI6InJieGFzc2V0aWQ6Ly84NTUyOTYzNzA3MTY3NiIsIkVuYWJsZWQiOnRydWUsIkFjY2VsZXJhdGlvbiI6WyJWIiwwLDAsMF0sIlJvdFNwZWVkIjpbIk5SIiwtMTAsMTBdLCJTaGFwZVBhcnRpYWwiOjEsIlNoYXBlSW5PdXQiOlsiRSIsIlBhcnRpY2xlRW1pdHRlclNoYXBlSW5PdXQiLCJJbkFuZE91dCJdLCJMb2NrZWRUb1BhcnQiOnRydWUsIlJhdGUiOjI1LCJSb3RhdGlvbiI6WyJOUiIsMCwzNjBdLCJUcmFuc3BhcmVuY3kiOlsiTlMiLFswLDEsMF0sWzAuMDk5NzUsMC42MTg3NSwwXSxbMC4yMDA3NSwwLjY3NSwwXSxbMC4zMDQyNSwxLDBdLFsxLDEsMF1dLCJPcmllbnRhdGlvbiI6WyJFIiwiUGFydGljbGVPcmllbnRhdGlvbiIsIkZhY2luZ0NhbWVyYSJdLCJWZWxvY2l0eUluaGVyaXRhbmNlIjowLCJMaWdodEVtaXNzaW9uIjoxLCJFbWlzc2lvbkRpcmVjdGlvbiI6WyJFIiwiTm9ybWFsSWQiLCJUb3AiXSwiU2hhcGUiOlsiRSIsIlBhcnRpY2xlRW1pdHRlclNoYXBlIiwiQm94Il0sIlNpemUiOlsiTlMiLFswLDAsMF0sWzAuMTk5NSwwLjgxMjUsMF0sWzAuNTI0OTQsMS4xMjUsMF0sWzAuNzc5MywxLjE4NzUsMF0sWzEsMC44MTI1LDBdXX19XX0sImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMSwwLDBdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQxNDM1LDQuMTQzNSwxLjAyMTE0XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuMDA0NiwwLjAwNDYsMC4wMDQ2XSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzE1NDA4MjgwNTczIiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzE1NDA4MjQ0Njg0In19LHsiYyI6Ik1vZGVsIiwibiI6IkxpZ2h0UGFydHMiLCJwIjp7fSwiayI6W3siYyI6Ik1lc2hQYXJ0IiwibiI6IkxpZ2h0UGFydCIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuOTcyNTUsMC44NTA5OCwwLjQyNzQ1XSwiVGV4dHVyZUlEIjoiIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTU0MDgyODEzOTYiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIk5lb24iXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwxLjA1NDYsMi4yMDUyMywwLjg0NTY1XX0sInIiOlswLjAyNTM5LDAuMDAwOTgsLTAuMTM3MjEsMSwwLDAsMCwxLDAsMCwwLDFdfSx7ImMiOiJNZXNoUGFydCIsIm4iOiJMaWdodFBhcnQiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjk3MjU1LDAuODUwOTgsMC40Mjc0NV0sIlRleHR1cmVJRCI6IiIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzE1NDA4MjgxMTI3IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJOZW9uIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMS4wMDM0MiwyLjE0MjIyLDEuMDMxMl19LCJyIjpbMC4wNzcxNSwtMC4xOTA5MiwwLjEyMjU2LDEsMCwwLDAsMSwwLDAsMCwxXX0seyJjIjoiTWVzaFBhcnQiLCJuIjoiTGlnaHRQYXJ0IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC45NzI1NSwwLjg1MDk4LDAuNDI3NDVdLCJUZXh0dXJlSUQiOiIiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xNTQwODI4MTI5OCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiTmVvbiJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMTEyOTksMC4xMzMyNCwwLjA2MzEyXX0sInIiOlstMC4wMzc2LDEuMTc0MzIsLTAuMDMwMjcsMSwwLDAsMCwxLDAsMCwwLDFdfSx7ImMiOiJNZXNoUGFydCIsIm4iOiJMaWdodFBhcnQiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjk3MjU1LDAuODUwOTgsMC40Mjc0NV0sIlRleHR1cmVJRCI6IiIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzE1NDA4MjgxMTk1IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJOZW9uIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC45MzUzMSwxLjg2NDMzLDAuOTE2MTZdfSwiciI6WzAuMDgxMDUsLTAuMzEyNSwwLjA2OTgyLDEsMCwwLDAsMSwwLDAsMCwxXX0seyJjIjoiTWVzaFBhcnQiLCJuIjoiTGlnaHRQYXJ0IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC45NzI1NSwwLjg1MDk4LDAuNDI3NDVdLCJUZXh0dXJlSUQiOiIiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xNTQwODI4MTQ2NiIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiTmVvbiJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDEuMDIwNjQsMS4xMzI5MiwwLjg3MjMxXX0sInIiOlswLjA0MTk5LC0wLjYwNjQ1LDAuMDI4MzIsMSwwLDAsMCwxLDAsMCwwLDFdfV19XX0sImciOlswLC0xLjc4MjM5LC0wLjAzNzc0LDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJIYWNrZXIiOnsidCI6Ikd1biIsInIiOiJSYXJlIiwibm0iOiJIYWNrZXIiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTIwMzgxOTI3MSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1h",
    "dGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMS41LDEuNSwxLjVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xOTg0MTM2MzgifX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJLb3JibG94Ijp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJLb3JibG94IiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0zMTU1MDE1MDEiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0zMTM1NjE1NDEifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0zMTM1NjE1NDEifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiR2luZ2VybWludF9LIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiQ29va2llY2FuZSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTE4NTUzMDY5MjciLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTE4Mzc5ODQ1MDQiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xMTgzNzk4NDMyNCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMjg5MjMsMy4zMjA4MSwwLjk4NjYyXX19LCJoIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly8xMTgzNzk4NDUwNCIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzExODM3OTg0MzI0IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yODkyMywzLjMyMDgxLDAuOTg2NjJdfX0sImciOlswLjAwNjk5LC0xLjI1MDAxLC0wLjA0OTc1LDAuOTk3NTYsMCwtMC4wNjk3OSwwLDEsMCwwLjA2OTc5LDAsMC45OTc1Nl0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiQ2hyb21hdGljX0tfMjAyMyI6eyJ0IjoiS25pZmUiLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJDaHJvbWF0aWMiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTEyOTY1MzA0NDQ1Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkwMTk5NyIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xMjkyNzkzOTg5OCJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXX0sIkF1cm9yYUd1biI6eyJ0IjoiR3VuIiwiciI6IkdvZGx5Iiwibm0iOiJCb3JlYWxpcyIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD0xMDg2MzU4NDgwNTk4NDYiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNTYwNzgsMC4xMzMzMywwLjEzMzMzXSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzEwNzg3MzU5ODgwNDI5MiIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzE2MDcwMTk4NjM4IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJCcmljayJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDU5MTEsMS4zNTQ5MywyLjM0NjNdfX0sImExIjpbMCwtMC4yLDAuMDg5OTEsMSwwLDAsMCwwLjY0Mjc2LDAuNzY2MDYsMCwtMC43NjYwNiwwLjY0Mjc2XSwiZyI6WzAuMCwtMC4zMzIyLDAuNjU0NSwxLjAsMC4wLDAuMCwwLjAsMS4wLDAuMCwwLjAsMC4wLDEuMF19LCJQdXJwbGVTZWVyIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiUHVycGxlIFNlZXIiLCJpbWciOiJyYnhhc3NldGlkOi8vMzE4NDE0MDExOSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC41LDMuMSwxXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuNywwLjkxLDFdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQ/aWQ9MTU2MDkyMjM4IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzMxODQwNjMzMTcifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNSwzLjEsMV19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjcsMC45MSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0P2lkPTE1NjA5MjIzOCIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8zMTg0MDYzMzE3In19XX0sImciOlswLjA2MSwtMSwwLjIsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIkZyb3N0ZmFkZV9LXzIwMjMiOnsidCI6IktuaWZlIiwiciI6IkxlZ2VuZGFyeSIsIm5tIjoiRnJvc3RmYWRlIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0xNTYzNTU2NTQ4OCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MDE5OTciLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTUzNDQ1NzgxODQifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTAxOTk3IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzE1MzQ0NTc4MTg0In19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIkdlbXN0b25lQ2hyb21hIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiQ2hyb21hIEdlbXN0b25lIiwiaW1nIjoicmJ4YXNzZXRpZDovLzMxODM2NTc4NzUiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLjE1LDAuOF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwyNSwyNSwyNV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xNjI2NzE0MTYxIiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzMxODM1Nzc4OTgifX0seyJjIjoiRGVjYWwiLCJuIjoiQ2hyb21hIiwicCI6eyJUcmFuc3BhcmVuY3kiOjAsIkNvbG9yMyI6WyJDIiwwLDAuNTg5MzEsMV0sIkZhY2UiOlsiRSIsIk5vcm1hbElkIiwiTGVmdCJdLCJaSW5kZXgiOjEsIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vMzE4MzU3ODA0NCJ9LCJ0IjpbIkNocm9tYURlY2FsIl19XX0sImNoIjp0cnVlLCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMuMTUsMC44XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDI1LDI1LDI1XSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzE2MjY3MTQxNjEiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMzE4MzU3Nzg5OCJ9fSx7ImMiOiJEZWNhbCIsIm4iOiJDaHJvbWEiLCJwIjp7IlRyYW5zcGFyZW5jeSI6MCwiQ29sb3IzIjpbIkMiLDEsMC4yNTI4NywwXSwiRmFjZSI6WyJFIiwiTm9ybWFsSWQiLCJMZWZ0Il0sIlpJbmRleCI6MSwiVGV4dHVyZSI6InJieGFzc2V0aWQ6Ly8zMTgzNTc4MDQ0In0sInQiOlsiQ2hyb21hRGVjYWwiXX1dfSwiZyI6WzAuMDE3NzQsLTEuMjE3MzksMC4wNywxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiR3JlZW5GaXJlIjp7InQiOiJLbmlmZSIsInIiOiJMZWdlbmRhcnkiLCJubSI6IkdyZWVuIEZpcmUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTEyNjg3MDYzNzQiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzEyNjgyNTM3ODkifX0seyJjIjoiUGFydGljbGVFbWl0dGVyIiwibiI6ImIiLCJwIjp7IldpbmRBZmZlY3RzRHJhZyI6ZmFsc2UsIlNoYXBlU3R5bGUiOlsiRSIsIlBhcnRpY2xlRW1pdHRlclNoYXBlU3R5bGUiLCJWb2x1bWUiXSwiU3F1YXNoIjpbIk5TIixbMCwwLDBdLFsxLDAsMF1dLCJGbGlwYm9va01vZGUiOlsiRSIsIlBhcnRpY2xlRmxpcGJvb2tNb2RlIiwiTG9vcCJdLCJDb2xvciI6WyJDUyIsWzAsMC4yNzg0MywwLjAyNzQ1LDAuNDU4ODJdLFsxLDAuMjc4NDMsMC4wMjc0NSwwLjQ1ODgyXV0sIkRyYWciOjEwLCJaT2Zmc2V0IjotMiwiVGltZVNjYWxlIjowLjQsIkxpZ2h0SW5mbHVlbmNlIjowLCJGbGlwYm9va0ZyYW1lcmF0ZSI6WyJOUiIsMSwxXSwiRmxpcGJvb2tTdGFydFJhbmRvbSI6ZmFsc2UsIkxpZmV0aW1lIjpbIk5SIiw1LDVdLCJTcGVlZCI6WyJOUiIsMC41LDAuNV0sIkJyaWdodG5lc3MiOjEuOTg1LCJGbGlwYm9va0xheW91dCI6WyJFIiwiUGFydGljbGVGbGlwYm9va0xheW91dCIsIk5vbmUiXSwiVGV4dHVyZSI6InJieGFzc2V0aWQ6Ly8xNTM4OTUwMTMxIiwiRW5hYmxlZCI6dHJ1ZSwiQWNjZWxlcmF0aW9uIjpbIlYiLDAsMCwwXSwiUm90U3BlZWQiOlsiTlIiLC0xMCwxMF0sIlNoYXBlUGFydGlhbCI6MSwiU2hhcGVJbk91dCI6WyJFIiwiUGFydGljbGVFbWl0dGVyU2hhcGVJbk91dCIsIk91dHdhcmQiXSwiTG9ja2VkVG9QYXJ0Ijp0cnVlLCJSYXRlIjoyMCwiUm90YXRpb24iOlsiTlIiLDAsMzYwXSwiVHJhbnNwYXJlbmN5IjpbIk5TIixbMCwxLDBdLFswLjA0MjAxLDAuNTg3NSwwXSxbMC4xMDY3NywwLDBdLFswLjI1MTQ0LDAsMF0sWzAuMzgzNDcsMC4yMTI1LDBdLFswLjUzOTYxLDEsMF0sWzAuNjk5MiwxLDBdLFsxLDEsMF1dLCJPcmllbnRhdGlvbiI6WyJFIiwiUGFydGljbGVPcmllbnRhdGlvbiIsIkZhY2luZ0NhbWVyYSJdLCJWZWxvY2l0eUluaGVyaXRhbmNlIjowLCJMaWdodEVtaXNzaW9uIjoxLCJFbWlzc2lvbkRpcmVjdGlvbiI6WyJFIiwiTm9ybWFsSWQiLCJUb3AiXSwiU2hhcGUiOlsiRSIsIlBhcnRpY2xlRW1pdHRlclNoYXBlIiwiQm94Il0sIlNpemUiOlsiTlMiLFswLDAuMjUsMF0sWzAuNzU4MSwxLjUsMF0sWzEsMi4zNzUsMF1dfX0seyJjIjoiUGFydGljbGVFbWl0dGVyIiwibiI6ImIiLCJwIjp7IldpbmRBZmZlY3RzRHJhZyI6ZmFsc2UsIlNoYXBlU3R5bGUiOlsiRSIsIlBhcnRpY2xlRW1pdHRlclNoYXBlU3R5bGUiLCJWb2x1bWUiXSwiU3F1YXNoIjpbIk5TIixbMCwwLDBdLFsxLDAsMF1dLCJGbGlwYm9va01vZGUiOlsiRSIsIlBhcnRpY2xlRmxpcGJvb2tNb2RlIiwiTG9vcCJdLCJDb2xvciI6WyJDUyIsWzAsMCwwLDBdLFsxLDAsMCwwXV0sIkRyYWciOjEwLCJaT2Zmc2V0IjotMSwiVGltZVNjYWxlIjowLjQsIkxpZ2h0SW5mbHVlbmNlIjowLCJGbGlwYm9va0ZyYW1lcmF0ZSI6WyJOUiIsMSwxXSwiRmxpcGJvb2tTdGFydFJhbmRvbSI6ZmFsc2UsIkxpZmV0aW1lIjpbIk5SIiw1LDVdLCJTcGVlZCI6WyJOUiIsMC41LDAuNV0sIkJyaWdodG5lc3MiOjEsIkZsaXBib29rTGF5b3V0IjpbIkUiLCJQYXJ0aWNsZUZsaXBib29rTGF5b3V0IiwiTm9uZSJdLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzE1Mzg5NTAxMzEiLCJFbmFibGVkIjp0cnVlLCJBY2NlbGVyYXRpb24iOlsiViIsMCwwLDBdLCJSb3RTcGVlZCI6WyJOUiIsLTEwLDEwXSwiU2hhcGVQYXJ0aWFsIjoxLCJTaGFwZUluT3V0IjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZUluT3V0IiwiT3V0d2FyZCJdLCJMb2NrZWRUb1BhcnQiOnRydWUsIlJhdGUiOjEyLCJSb3RhdGlvbiI6WyJOUiIsMCwzNjBdLCJUcmFuc3BhcmVuY3kiOlsiTlMiLFswLDEsMF0sWzAuMDQyMDEsMC41ODc1LDBdLFswLjEwNjc3LDAsMF0sWzAuMjUxNDQsMCwwXSxbMC4zODM0NywwLjIxMjUsMF0sWzAuNTM5NjEsMSwwXSxbMC42OTkyLDEsMF0sWzEsMSwwXV0sIk9yaWVudGF0aW9uIjpbIkUiLCJQYXJ0aWNsZU9yaWVudGF0aW9uIiwiRmFjaW5nQ2FtZXJhIl0sIlZlbG9jaXR5SW5oZXJpdGFuY2UiOjAsIkxpZ2h0RW1pc3Npb24iOjAsIkVtaXNzaW9uRGlyZWN0aW9uIjpbIkUiLCJOb3JtYWxJZCIsIlRvcCJdLCJTaGFwZSI6WyJFIiwiUGFydGljbGVFbWl0dGVyU2hhcGUiLCJCb3giXSwiU2l6ZSI6WyJOUyIsWzAsMC4yNSwwXSxbMC43NTU2MSwxLjEyNSwwXSxbMSwxLjI1LDBdXX19LHsiYyI6IlBhcnRpY2xlRW1pdHRlciIsIm4iOiJjIiwicCI6eyJXaW5kQWZmZWN0c0RyYWciOmZhbHNlLCJTaGFwZVN0eWxlIjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZVN0eWxlIiwiVm9sdW1lIl0sIlNxdWFzaCI6WyJOUyIsWzAsMCwwXSxbMSwwLDBdXSwiRmxpcGJvb2tNb2RlIjpbIkUiLCJQYXJ0aWNsZUZsaXBib29rTW9kZSIsIkxvb3AiXSwiQ29sb3IiOlsiQ1MiLFswLDAuODE1NjksMC4zNDkwMiwwLjk2ODYzXSxbMSwwLjgxNTY5LDAuMzQ5MDIsMC45Njg2M11dLCJEcmFnIjowLCJaT2Zmc2V0IjoxLCJUaW1lU2NhbGUiOjEsIkxpZ2h0SW5mbHVlbmNlIjowLCJGbGlwYm9va0ZyYW1lcmF0ZSI6WyJOUiIsMSwxXSwiRmxpcGJvb2tTdGFydFJhbmRvbSI6ZmFsc2UsIkxpZmV0aW1lIjpbIk5SIiwxLDNdLCJTcGVlZCI6WyJOUiIsMSwyXSwiQnJpZ2h0bmVzcyI6MS4yMSwiRmxpcGJvb2tMYXlvdXQiOlsiRSIsIlBhcnRpY2xlRmxpcGJvb2tMYXlvdXQiLCJOb25lIl0sIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vMjM0NjE0MTEwOSIsIkVuYWJsZWQiOnRydWUsIkFjY2VsZXJhdGlvbiI6WyJWIiwwLDEsMF0sIlJvdFNwZWVkIjpbIk5SIiwtMjAwLDIwMF0sIlNoYXBlUGFydGlhbCI6MSwiU2hhcGVJbk91dCI6WyJFIiwiUGFydGljbGVFbWl0dGVyU2hhcGVJbk91dCIsIk91dHdhcmQiXSwiTG9ja2VkVG9QYXJ0Ijp0cnVlLCJSYXRlIjoyNSwiUm90YXRpb24iOlsiTlIiLDAsMzYwXSwiVHJhbnNwYXJlbmN5IjpbIk5TIixbMCwxLDBdLFswLjA3NjkyLDAuNzY4NzUsMF0sWzAuMTk4NjIsMC4wMzEyNSwwXSxbMC4yODkzMiwwLjk5Mzc1LDBdLFswLjQwNDEzLDEsMF0sWzAuNTg3ODMsMSwwXSxbMSwxLDBdXSwiT3JpZW50YXRpb24iOlsiRSIsIlBhcnRpY2xlT3JpZW50YXRpb24iLCJGYWNpbmdDYW1lcmEiXSwiVmVsb2NpdHlJbmhlcml0YW5jZSI6MCwiTGlnaHRFbWlzc2lvbiI6MC45NSwiRW1pc3Npb25EaXJlY3Rpb24iOlsiRSIsIk5vcm1hbElkIiwiVG9wIl0sIlNoYXBlIjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZSIsIkJveCJdLCJTaXplIjpbIk5TIixbMCwwLjA2MjUsMF0sWzEsMC4wNjI1LDBdXX19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdfSwiQ2VsZXN0aWFsIjp7InQiOiJLbmlmZSIsInIiOiJBbmNpZW50Iiwibm0iOiJDZWxlc3RpYWwiLCJpbWciOiJyYnh0aHVtYjovL3R5cGU9QXNzZXQmdz0xNTAmaD0xNTAmaWQ9MTM2NjczOTY2NTI5NzM2Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzEyMDkwNDYwODI3MzQ0MyIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzEwOTcxMTI4MjA4MjgzMCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMzk3NjIsMi42NjQ4NywyLjM2NF19fSwiaCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTIwOTA0NjA4MjczNDQzIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTA5NzExMjgyMDgyODMwIiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4zOTc2MiwyLjY2NDg3LDIuMzY0XX19LCJnIjpbMCwtMC4wNDQ0MiwwLjIzODMyLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJGYWRlIjp7InQiOiJLbmlmZSIsInIiOiJMZWdlbmRhcnkiLCJubSI6IkZhZGUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTMxNTUwMTY0MCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTI4ODEzNjg5NCJ9fV19LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTI4ODEzNjg5NCJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJGcm96ZW5fR18yMDI1Ijp7InQiOiJHdW4iLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJGcm96ZW4iLCJpbWciOiJyYnh0aHVtYjovL3R5cGU9QXNzZXQmdz0xNTAmaD0xNTAmaWQ9OTA2MjIwMTQyODU3MjciLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzg3MDc5OTgwODUxNDYwIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkxODA3NCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU2xhdGUiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwxLjgzLDAuOTUsMC4zMjVdfX0sImExIjpbMCwtMC4xNSwtMC4wNSwxZS0wNSwtMC43NjYwNywwLjY0Mjc2LDAsMC42NDI3NiwwLjc2NjA3LC0xLDAsMWUtMDVdLCJnIjpbMC42OTk3MywtMC4zMDU5OCwwLjAwMTA5LDAsMCwxLDAsMSwwLC0xLDAsMF19LCJTbm93Zmxha2VfR18yMDIzIjp7InQiOiJHdW4iLCJyIjoiUmFyZSIsIm5tIjoiU25vd2ZsYWtlIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0xNTYzNTU3NTcxOCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMS41LDEuNSwxLjVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzE1MzUxMDU4OTMyIn19XX0sImciOlswLC0wLjcsLTAuMywxLDAsMCwwLDAsLTEsMCwxLDBdfSwiR2luZ2VybWludF9HIjp7InQiOiJHdW4iLCJyIjoiR29kbHkiLCJubSI6Ikdpbmdlcm1pbnQiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTExODcyMTc5NjQ2Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly8xMTg2NjQ0NDI1MyIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzExODY2NDQ0MDcxIiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4zOTc5NSwxLjAyODAzLDIuMzc3NjVdfX0sImExIjpbLTAuMDk0NjksLTAuMDk5MjYsMC4yMzY2OCwwLjk5MTc5LDAuMTEzNjUsMC4wNTg1OCwtMC4xMTU3OCwwLjYwMzk0LDAuNzg4NTcsMC4wNTQyNSwtMC43ODg4OCwwLjYxMjE0XSwiZyI6WzAuMCwtMC4yNjAyLDAuNzM3NSwxLjAsMC4wLDAuMCwwLjAsMS4wLDAuMCwwLjAsMC4wLDEuMF19LCJHaG9zdGZpcmVfR18yMDIyIjp7InQiOiJHdW4iLCJyIjoiUmFyZSIsIm5tIjoiR2hvc3RmaXJlIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0xMTI4NDE0MDAzNCIsInNyYyI6Im9sZCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbW9vdGhQbGFzdGljIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdLCJUcmFuc3BhcmVuY3kiOjB9LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD03OTQwMTM5MiIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEuNiwxLjYsMS42XSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzExMjU0NjM0ODY0IiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJGcm96ZW5fS18yMDI1Ijp7InQiOiJLbmlmZSIsInIiOiJMZWdlbmRhcnkiLCJubSI6IkZyb3plbiIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD0xMDg5OTY2Mjc3ODc3NjMiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTAxOTk3IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzEwMzM5MTU3Nzg4MDE2MiJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXX0sIlNoYXJrIjp7InQiOiJHdW4iLCJyIjoiR29kbHkiLCJubSI6IlNoYXJrIiwiaW1nIjoicmJ4YXNzZXRpZDovLzMxODc0MjE3MDUiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIsMS4wMywxLjgzXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuMywwLjQzLDAuNF0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTE4MjY5NzgzIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0yMDM4NTgwMDcifX1dfSwiYTEiOlswLjE1LC0wLjI0MzU2LDAuMjMwNjEsMSwwLDAsMCwwLDEsMCwtMSwwXSwiZyI6WzAuMCwtMC40MjYyLDAuNTQ0LDEuMCwwLjAsMC4wLDAuMCwxLjAsMC4wLDAuMCwwLjAsMS4wXX0sIlByaW5jZV9HXzIwMjYiOnsidCI6Ikd1biIsInIiOiJSYXJlIiwibm0iOiJQcmluY2UiLCJpbWciOiJyYnh0aHVtYjovL3R5cGU9QXNzZXQmdz0xNTAmaD0xNTAmaWQ9ODcyOTY1NjMyODE5MjMiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzExMTgyMDI0MzkwNTAyOCIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MTgwNzQiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNsYXRlIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMS44MywwLjk1LDAuMzI1XX19LCJhMSI6WzAsLTAuMTUsLTAuMDUsMWUtMDUsLTAuNzY2MDcsMC42NDI3NiwwLDAuNjQyNzYsMC43NjYwNywtMSwwLDFlLTA1XSwiZyI6WzAuNjk5NzMsLTAuMzA1OTgsMC4wMDEwOSwwLDAsMSwwLDEsMCwtMSwwLDBdfSwiQmxlZWQiOnsidCI6Ikd1biIsInIiOiJMZWdlbmRhcnkiLCJubSI6IlJ1cHR1cmUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTMxNTEwMDcwMiIsInNyYyI6Im9sZCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC4xMDU4OCwwLjE2NDcxLDAuMjA3ODRdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuMiwxLjQsMC44XSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDEzOTIiLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwxLjUsMS41LDEuNV0sIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly82MDQ2NDY3OTIyIiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJFbGl0ZUdyZWVuIjp7InQiOiJLbmlmZSIsInIiOiJMZWdlbmRhcnkiLCJubSI6IkdyZWVuIEVsaXRlIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0zMzI3NTQ1NTQiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoiaHR0cHM6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MzMyNzMwNzI4In19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdfSwiQmxvb20iOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJCbG9vbSIsImltZyI6InJieGFzc2V0aWQ6Ly8xMzI0MTk4MzQ2MTA1NjkiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC41NjA3OCwwLjEzMzMzLDAuMTMzMzNdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTAzNDg5MjI5MTQ0OTI1IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNzMyNjYzNTU2NDMzNDUiLCJEb3VibGVTaWRlZCI6dHJ1ZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQ2MTM3LDMuNywxLjAzODU0XX19LCJoIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjU2MDc4LDAuMTMzMzMs",
    "MC4xMzMzM10sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly8xMDM0ODkyMjkxNDQ5MjUiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly83MzI2NjM1NTY0MzM0NSIsIkRvdWJsZVNpZGVkIjp0cnVlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJCcmljayJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDYxMzcsMy43LDEuMDM4NTRdfX0sImciOlswLC0xLjE5OTgxLC0wLjAyMzI2LDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJCdWJibGVzX0tfMjAyNiI6eyJ0IjoiS25pZmUiLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJCdWJibGVzIiwiaW1nIjoicmJ4dGh1bWI6Ly90eXBlPUFzc2V0Jnc9MTUwJmg9MTUwJmlkPTEzODM4ODkzMzQ3NzIzNSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MDE5OTciLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTMyNzkxOTMzODU5MTc1In19XX0sImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkwMTk5NyIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xMzI3OTE5MzM4NTkxNzUifX0seyJjIjoiUGFydGljbGVFbWl0dGVyIiwibiI6ImEiLCJwIjp7IldpbmRBZmZlY3RzRHJhZyI6ZmFsc2UsIlNoYXBlU3R5bGUiOlsiRSIsIlBhcnRpY2xlRW1pdHRlclNoYXBlU3R5bGUiLCJWb2x1bWUiXSwiU3F1YXNoIjpbIk5TIixbMCwwLjE1LDBdLFswLjUxNzQ2LC0wLjQxMjUsMF0sWzEsLTAuMDc1LDBdXSwiRmxpcGJvb2tNb2RlIjpbIkUiLCJQYXJ0aWNsZUZsaXBib29rTW9kZSIsIkxvb3AiXSwiQ29sb3IiOlsiQ1MiLFswLDEsMC43NzI1NSwwLjM4NDMxXSxbMSwxLDAuNzcyNTUsMC4zODQzMV1dLCJEcmFnIjoxMiwiWk9mZnNldCI6LTAuMjUsIlRpbWVTY2FsZSI6MSwiTGlnaHRJbmZsdWVuY2UiOjAsIkZsaXBib29rRnJhbWVyYXRlIjpbIk5SIiwxLDFdLCJGbGlwYm9va1N0YXJ0UmFuZG9tIjpmYWxzZSwiTGlmZXRpbWUiOlsiTlIiLDUsNl0sIlNwZWVkIjpbIk5SIiwwLDBdLCJCcmlnaHRuZXNzIjowLjUxNSwiRmxpcGJvb2tMYXlvdXQiOlsiRSIsIlBhcnRpY2xlRmxpcGJvb2tMYXlvdXQiLCJOb25lIl0sIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vMTgyNzY5MjY2OTgiLCJFbmFibGVkIjp0cnVlLCJBY2NlbGVyYXRpb24iOlsiViIsMCwwLDBdLCJSb3RTcGVlZCI6WyJOUiIsLTIwLDIwXSwiU2hhcGVQYXJ0aWFsIjoxLCJTaGFwZUluT3V0IjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZUluT3V0IiwiSW5BbmRPdXQiXSwiTG9ja2VkVG9QYXJ0Ijp0cnVlLCJSYXRlIjozLCJSb3RhdGlvbiI6WyJOUiIsMCwzNjBdLCJUcmFuc3BhcmVuY3kiOlsiTlMiLFswLDEsMF0sWzAuMDg2NjIsMSwwXSxbMC4xMjIyOSwwLjAzMTI1LDBdLFswLjE5OTc3LDAuMDQzNzUsMF0sWzAuMzIxNDcsMC41NDM3NSwwXSxbMC40NzU2MiwxLDBdLFsxLDEsMF1dLCJPcmllbnRhdGlvbiI6WyJFIiwiUGFydGljbGVPcmllbnRhdGlvbiIsIkZhY2luZ0NhbWVyYSJdLCJWZWxvY2l0eUluaGVyaXRhbmNlIjowLCJMaWdodEVtaXNzaW9uIjoxLCJFbWlzc2lvbkRpcmVjdGlvbiI6WyJFIiwiTm9ybWFsSWQiLCJUb3AiXSwiU2hhcGUiOlsiRSIsIlBhcnRpY2xlRW1pdHRlclNoYXBlIiwiQm94Il0sIlNpemUiOlsiTlMiLFswLDAuNjg3NSwwXSxbMSwxLjUsMF1dfX0seyJjIjoiUGFydGljbGVFbWl0dGVyIiwibiI6ImEiLCJwIjp7IldpbmRBZmZlY3RzRHJhZyI6ZmFsc2UsIlNoYXBlU3R5bGUiOlsiRSIsIlBhcnRpY2xlRW1pdHRlclNoYXBlU3R5bGUiLCJWb2x1bWUiXSwiU3F1YXNoIjpbIk5TIixbMCwwLjE1LDBdLFswLjUxNzQ2LC0wLjQxMjUsMF0sWzEsLTAuMDc1LDBdXSwiRmxpcGJvb2tNb2RlIjpbIkUiLCJQYXJ0aWNsZUZsaXBib29rTW9kZSIsIkxvb3AiXSwiQ29sb3IiOlsiQ1MiLFswLDEsMC40MjM1MywwLjAxMTc2XSxbMSwxLDAuNDIzNTMsMC4wMTE3Nl1dLCJEcmFnIjoxMiwiWk9mZnNldCI6LTAuMjUsIlRpbWVTY2FsZSI6MSwiTGlnaHRJbmZsdWVuY2UiOjAsIkZsaXBib29rRnJhbWVyYXRlIjpbIk5SIiwxLDFdLCJGbGlwYm9va1N0YXJ0UmFuZG9tIjpmYWxzZSwiTGlmZXRpbWUiOlsiTlIiLDIsNF0sIlNwZWVkIjpbIk5SIiwwLDBdLCJCcmlnaHRuZXNzIjowLjUxNSwiRmxpcGJvb2tMYXlvdXQiOlsiRSIsIlBhcnRpY2xlRmxpcGJvb2tMYXlvdXQiLCJOb25lIl0sIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vMTgyNzY5MjY2OTgiLCJFbmFibGVkIjp0cnVlLCJBY2NlbGVyYXRpb24iOlsiViIsMCwwLDBdLCJSb3RTcGVlZCI6WyJOUiIsLTIwLDIwXSwiU2hhcGVQYXJ0aWFsIjoxLCJTaGFwZUluT3V0IjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZUluT3V0IiwiSW53YXJkIl0sIkxvY2tlZFRvUGFydCI6dHJ1ZSwiUmF0ZSI6MSwiUm90YXRpb24iOlsiTlIiLDAsMzYwXSwiVHJhbnNwYXJlbmN5IjpbIk5TIixbMCwxLDBdLFswLjA4NjYyLDEsMF0sWzAuMTIyMjksMC4wMzEyNSwwXSxbMC4xOTk3NywwLjA0Mzc1LDBdLFswLjMyMTQ3LDAuNTQzNzUsMF0sWzAuNDc1NjIsMSwwXSxbMSwxLDBdXSwiT3JpZW50YXRpb24iOlsiRSIsIlBhcnRpY2xlT3JpZW50YXRpb24iLCJGYWNpbmdDYW1lcmEiXSwiVmVsb2NpdHlJbmhlcml0YW5jZSI6MCwiTGlnaHRFbWlzc2lvbiI6MSwiRW1pc3Npb25EaXJlY3Rpb24iOlsiRSIsIk5vcm1hbElkIiwiVG9wIl0sIlNoYXBlIjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZSIsIkJveCJdLCJTaXplIjpbIk5TIixbMCwwLjY4NzUsMF0sWzEsMS42MjUsMF1dfX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiS25pZmUxIjp7InQiOiJLbmlmZSIsInIiOiJDbGFzc2ljIiwibm0iOiJTcGxpdHRlciIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQzODIwNjQxIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MC4wMSwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkRpYW1vbmRQbGF0ZSJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNiwwLjQsMi40XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuMTUsMC4xNSwwLjE1XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0yMjc3MTYxMiIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MjI3NzE1NjAifX1dfSwiYTEiOlswLjAxNzM0LDAuMDE5NjksMC4zMTkwOCwtMC4wMDc1OSwtMC4wODY3NywtMC45OTYyLC0wLjk5NjE5LDAuMDg3MTgsLTFlLTA1LDAuMDg2ODUsMC45OTI0MSwtMC4wODcxXSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLjAxLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiRGlhbW9uZFBsYXRlIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC42LDAuNCwyLjRdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC4xNSwwLjE1LDAuMTVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTIyNzcxNjEyIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0yMjc3MTU2MCJ9fSx7ImMiOiJQYXJ0IiwibiI6IkVmZmVjdEZ1bGwiLCJwIjp7IlJlZmxlY3RhbmNlIjowLjAxLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRyYW5zcGFyZW5jeSI6MSwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiRGlhbW9uZFBsYXRlIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC42LDIuMiwwLjRdfSwiciI6Wy0wLjAwMDI0LDAsMC4xMDAwNCwxLDAsMCwwLDAsLTEsMCwxLDBdfSx7ImMiOiJQYXJ0IiwibiI6IkVmZmVjdEhhbGYiLCJwIjp7IlJlZmxlY3RhbmNlIjowLjAxLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRyYW5zcGFyZW5jeSI6MSwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiRGlhbW9uZFBsYXRlIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC42LDIsMC40XX0sInIiOlswLDAsMCwxLDAsMCwwLDAsLTEsMCwxLDBdfSx7ImMiOiJQYXJ0IiwibiI6IkVmZmVjdENlbnRlciIsInAiOnsiUmVmbGVjdGFuY2UiOjAuMDEsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiVHJhbnNwYXJlbmN5IjoxLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJEaWFtb25kUGxhdGUiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIsMC4yLDAuNF19LCJyIjpbMCwwLC0wLjEwMDAxLDEsMCwwLDAsMCwtMSwwLDEsMF19XX0sImciOlswLDAsLTAuOSwwLDAsMSwxLDAsMCwwLDEsMF0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiV2F0Y2hlcl9LXzIwMjEiOnsidCI6IktuaWZlIiwiciI6IlJhcmUiLCJubSI6IldhdGNoZXIiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTc4MDAyMjc0NzUiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJEaWFtb25kUGxhdGUiXSwiUmVmbGVjdGFuY2UiOjAuMDEsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC40LDMsMC43XSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vNzc1NjYxMzU5NiIsIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXX19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdfSwiT3ZlcnNlZXJLbmlmZSI6eyJ0IjoiS25pZmUiLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJPdmVyc2VlciIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTk4NDU4OTEwIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTk4Mjk5NzkwIn19XX0sImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTk4Mjk5NzkwIn19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIlZpcnR1YWwiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJWaXJ0dWFsIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0zODYyNzY5ODciLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuOF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjYsMC42LDAuN10sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTMwMTAxMjE0IiwiVGV4dHVyZUlkIjoiaHR0cHM6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Mzg2MjUwODY4In19XX0sImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjhdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC42LDAuNiwwLjddLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEzMDEwMTIxNCIsIlRleHR1cmVJZCI6Imh0dHBzOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTM4NjI1MDg2OCJ9fV19LCJnIjpbMCwtMS4zNTA3NSwwLjA1LDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJTaGFya1NlZWtlciI6eyJ0IjoiR3VuIiwiciI6IlVuaXF1ZSIsIm5tIjoiU2hhcmtTZWVrZXIiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTY5Njc3NzEzMjgiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNzQxMTgsMC43NDExOCwwLjc0MTE4XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzY5Njc3NDM2MzciLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82OTY3NzQzNTk4IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbW9vdGhQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMS4xNDIyNSwyLjY2NDQ3LDEuMTk4MzddfX0sImExIjpbMC4xNTAwMSwtMC4xMzI1NCwtMC4yNTk2NywxLC0xZS0wNSwtOWUtMDUsLTFlLTA1LDAuOTc4MTYsLTAuMjA3ODQsOWUtMDUsMC4yMDc4NCwwLjk3ODE2XSwiZyI6WzAuMCwwLjQ2MzQsMC4yOTYxLDEuMCwwLjAsMC4wLDAuMCwwLjAsMS4wLDAuMCwtMS4wLDAuMF19LCJTbmFrZWJpdGVHIjp7InQiOiJHdW4iLCJyIjoiUmFyZSIsIm5tIjoiU25ha2ViaXRlIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD00MjEwOTI1MDI2Iiwic3JjIjoib2xkIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNtb290aFBsYXN0aWMiXSwiUmVmbGVjdGFuY2UiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC4yLDEuODMsMS4wM10sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMS42LDEuNiwxLjZdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vOTMwOTM2NDU5NiIsIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXX19XX0sImciOlswLC0wLjcsLTAuMywxLDAsMCwwLDAsLTEsMCwxLDBdfSwiU2FudGFzTWFnaWMiOnsidCI6IktuaWZlIiwiciI6IkxlZ2VuZGFyeSIsIm5tIjoiU2FudGEncyBNYWdpYyIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9NDUzNTQ4MzA0MiIsInNyYyI6Im9sZCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkRpYW1vbmRQbGF0ZSJdLCJSZWZsZWN0YW5jZSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddLCJUcmFuc3BhcmVuY3kiOjB9LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiTWVzaElkIjoicmJ4YXNzZXRpZDovLzk1NzcyNjU1OCIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzQ1MzU0Nzk3MjYiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXX0sIlJlYXZlcl9Hb2RseSI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IlJlYXZlciIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9Nzc5MTUxMTY0OCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly83Nzc0MTc1MTM1IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNzc3NDE3NDk3NCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjMxOTkzLDMuMzM5OSwwLjkwMjY5XX19LCJnIjpbMC4wLC0xLjIyLDAuMDM2MiwxLDAsMCwwLDEsMCwwLDAsMV19LCJDYXZlcm5fR18yMDE5Ijp7InQiOiJHdW4iLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJDYXZlcm4iLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTQ1MzQ4NzU1MTEiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNtb290aFBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIsMS44MywxLjAzXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEuNSwxLjUsMS41XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD03OTQwMTM5MiIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9NDUzNDgzNzUxMyJ9fV19LCJnIjpbMCwtMC43LC0wLjMsMSwwLDAsMCwwLC0xLDAsMSwwXX0sIlRpZGVzIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiVGlkZXMiLCJpbWciOiJyYnhhc3NldGlkOi8vMzE4NzM5ODgwOSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40NSwwLjcsMy4wNV19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjcsMC45LDAuN10sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MjM4MzE0MzgyIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0yMzgzMTQ0MzEifX1dfSwiYTEiOlstMC4wMDM0LDAuMTI3MjcsLTAuMjE1MTUsMC45OTc5OSwtMC4wNjMyNywtMC4wMDM1NywwLjAwMzYzLDAuMDAwODMsMC45OTk5OSwtMC4wNjMyNiwtMC45OTgsMC4wMDEwNl0sImciOlstMC4wMDEyOSwtMC4wMjA3OCwxLjI3MTgxLDEsMCwwLDAsMCwxLDAsLTEsMF19LCJXYXRjaGVyX0dfMjAyMSI6eyJ0IjoiR3VuIiwiciI6IlJhcmUiLCJubSI6IldhdGNoZXIiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTc4MDAyNTYzMDkiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IkNvbG9yIjpbIkMiLDAuMTA1ODgsMC4xNjQ3MSwwLjIwNzg0XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJSZWZsZWN0YW5jZSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiU2l6ZSI6WyJWIiwwLjIsMS4xOCwxLjM1XSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDEzOTIiLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwxLjUsMS41LDEuNV0sIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly83NzU3OTA3ODUwIiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJMYXR0ZV9LXzIwMjMiOnsidCI6IktuaWZlIiwiciI6IkxlZ2VuZGFyeSIsIm5tIjoiTGF0dGUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTE1NDEzMTE0NzAzIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkwMTk5NyIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xNTMxOTkwNTU1MyJ9fV19LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MDE5OTciLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTUzMTk5MDU1NTMifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiTHVnZXIiOnsidCI6Ikd1biIsInIiOiJHb2RseSIsIm5tIjoiTHVnZXIiLCJpbWciOiJyYnhhc3NldGlkOi8vMzE4NzM5OTE0OCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLDAuNTYwNzgsMC42MTE3Nl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNTEsMS4xOCwxLjM1XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEuOCwxLjgsMS44XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD05NTM1NjA5MCIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTI2NTM0ODY2In19XX0sImExIjpbMC4xNSwwLjAzODM1LDAuMzMzMjEsMSwwLDAsMCwwLDEsMCwtMSwwXSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLDAuNTYwNzgsMC42MTE3Nl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNTEsMS4xOCwxLjM1XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEuOCwxLjgsMS44XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD05NTM1NjA5MCIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTI2NTM0ODY2In19XX0sImciOlswLC0wLjIwNiwwLjUsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJHdW5zaG90IiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjAuNywiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTAyMDk4MDMiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fSx7Im4iOiJSZWxvYWQiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6InJieGFzc2V0aWQ6Ly80NzUzNDE0MTk5IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiU3dlZXRfS18yMDI2Ijp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJZdW1teSIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD0xMTM2Nzc2ODg5NTQxNDYiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTAxOTk3IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzEzOTQ4MTU1ODEwNzkwNyJ9fV19LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MDE5OTciLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTM5NDgxNTU4MTA3OTA3In19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIkNhbmVHdW4iOnsidCI6Ikd1biIsInIiOiJSYXJlIiwibm0iOiJDYW5lIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0zMzI0OTcxODciLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJSZWZsZWN0YW5jZSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiU2l6ZSI6WyJWIiwwLjIsMS44MywxLjAzXSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDEzOTIiLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwxLjUsMS41LDEuNV0sIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9NTM1OTU4OTY4NiIsIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXX19XX0sImciOlswLC0wLjcsLTAuMywxLDAsMCwwLDAsLTEsMCwxLDBdfSwiVHJlZUd1bjIwMjNDaHJvbWEiOnsidCI6Ikd1biIsInIiOiJHb2RseSIsIm5tIjoiQ2hyb21hIEV2ZXJndW4iLCJpbWciOiJyYnhhc3NldGlkOi8vMTU2OTQyMDg5NzEiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMSwwLDAuMjU4ODJdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjgzMywxLjM4NCwyLjUxOV19LCJ0IjpbIkNocm9tYVBhcnQiXSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC4wMjEsMC4wMjEsMC4wMjA1XSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzE1NDA4ODYzNjc2IiwiVGV4dHVyZUlkIjoiIn19LHsiYyI6IkRlY2FsIiwibiI6IkRlY2FsIiwicCI6eyJUcmFuc3BhcmVuY3kiOjAsIkNvbG9yMyI6WyJDIiwxLDEsMV0sIkZhY2UiOlsiRSIsIk5vcm1hbElkIiwiRnJvbnQiXSwiWkluZGV4IjoxLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzE1Njk0NjE1NDQ1In19LHsiYyI6IkRlY2FsIiwibiI6IkRlY2FsIiwicCI6eyJUcmFuc3BhcmVuY3kiOjAuOCwiQ29sb3IzIjpbIkMiLDEsMSwxXSwiRmFjZSI6WyJFIiwiTm9ybWFsSWQiLCJGcm9udCJdLCJaSW5kZXgiOjEsIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vMTU2OTQ2MTYzNDMifX0seyJjIjoiTW9kZWwiLCJuIjoiTGlnaHRQYXJ0cyIsInAiOnt9LCJrIjpbeyJjIjoiTWVzaFBhcnQiLCJuIjoiTGlnaHRQYXJ0IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4xMDU4OCwwLjg5ODA0LDBdLCJUZXh0dXJlSUQiOiIiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xNTQwODg2NDYyMiIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiTmVvbiJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNzI3MjYsMC44MzI5NCwxLjI2Nzg4XX0sInIiOlstMC4wODY4NCwwLjE5OTYyLC0wLjIxMzY4LDEsMCwwLDAsMSwwLDAsMCwxXX0seyJjIjoiTWVzaFBhcnQiLCJuIjoiTGlnaHRQYXJ0IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMCwwLjczNzI1LDAuNzAxOTZdLCJUZXh0dXJlSUQiOiIiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xNTQwODg2NDcxMiIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiTmVvbiJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNjQ2MTMsMC43NzY0LDEuMTAzNDFdfSwiciI6Wy0wLjA0OTM1LDAuMjAzMjgsLTAuMTQxNzIsMSwwLDAsMCwxLDAsMCwwLDFdfSx7ImMiOiJNZXNoUGFydCIsIm4iOiJMaWdodFBhcnQiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjkyMTU3LDAsMF0sIlRleHR1cmVJRCI6IiIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzE1NDA4ODY0ODMzIiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJOZW9uIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4wNTIwMywwLjA5ODcxLDAu",
    "MDY3NzJdfSwiciI6WzAuMDY1OTIsMC4wOTc2NiwtMC44Nzk3MywxLDAsMCwwLDEsMCwwLDAsMV19LHsiYyI6Ik1lc2hQYXJ0IiwibiI6IkxpZ2h0UGFydCIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuOTQxMTgsMC44NzA1OSwwXSwiVGV4dHVyZUlEIjoiIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTU0MDg4NjQ5MjUiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIk5lb24iXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjU5NjQsMC44NzU0MywxLjMwNTE4XX0sInIiOlswLjA5NjU5LDAuMTU2NTIsLTAuMzI3MDksMSwwLDAsMCwxLDAsMCwwLDFdfSx7ImMiOiJNZXNoUGFydCIsIm4iOiJMaWdodFBhcnQiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjg2Mjc1LDAsMC44NjI3NV0sIlRleHR1cmVJRCI6IiIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzE1NDA4ODY0OTk1IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJOZW9uIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC42MTUyLDAuODQ3MjQsMC42NzA1Ml19LCJyIjpbLTAuMDIwMSwwLjE3MDQxLDAuMDMyNDcsMSwwLDAsMCwxLDAsMCwwLDFdfV19XX0sImExIjpbMCwtMC4yLDAuMDg5OTEsMSwwLDAsMCwwLjY0Mjc2LDAuNzY2MDYsMCwtMC43NjYwNiwwLjY0Mjc2XSwiY2giOnRydWUsImciOlswLjAsLTAuNDMxMywwLjY5MTksMS4wLDAuMCwwLjAsMC4wLDEuMCwwLjAsMC4wLDAuMCwxLjBdfSwiQmFjb24iOnsidCI6Ikd1biIsInIiOiJSYXJlIiwibm0iOiJCYWNvbiIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MjM4NTQ2NDY3Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbW9vdGhQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yLDEuODMsMS4wM119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLjUsMS41LDEuNV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDEzOTIiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE3ODI0MDM2MSJ9fV19LCJnIjpbMCwtMC43LC0wLjMsMSwwLDAsMCwwLC0xLDAsMSwwXX0sIkljZUhhbW1lcl9Hb2RseSI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkljZWNydXNoZXIiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTExODU1MjgyNTQ2Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzExODU1NzM3NTk5IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTE4NTU3MzcyODMiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjI4LDMuMTU5LDAuOTU1XX19LCJnIjpbMC4wLC0xLjEyOTUsMC4wLDEsMCwwLDAsMSwwLDAsMCwxXX0sIkdob3N0S25pZmUiOnsidCI6IktuaWZlIiwiciI6IkNsYXNzaWMiLCJubSI6Ikdob3N0IiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDQyNjg4NDEiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLjAxLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiRGlhbW9uZFBsYXRlIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC42LDAuNCwyLjRdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMywyLDJdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTY0MTMxMDE5IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD02NDEzMTA1MSJ9fSx7ImMiOiJQYXJ0IiwibiI6IkVmZmVjdENlbnRlciIsInAiOnsiUmVmbGVjdGFuY2UiOjAuMDEsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiVHJhbnNwYXJlbmN5IjoxLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJEaWFtb25kUGxhdGUiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIsMC4yLDAuNF19LCJyIjpbMCwwLC0wLjEwMDAxLDEsMCwwLDAsMCwtMSwwLDEsMF19LHsiYyI6IlBhcnQiLCJuIjoiRWZmZWN0SGFsZiIsInAiOnsiUmVmbGVjdGFuY2UiOjAuMDEsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiVHJhbnNwYXJlbmN5IjoxLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJEaWFtb25kUGxhdGUiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIsMS42LDAuNF19LCJyIjpbMCwwLDAsMSwwLDAsMCwwLC0xLDAsMSwwXX0seyJjIjoiUGFydCIsIm4iOiJFZmZlY3RGdWxsIiwicCI6eyJSZWZsZWN0YW5jZSI6MC4wMSwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUcmFuc3BhcmVuY3kiOjEsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkRpYW1vbmRQbGF0ZSJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMiwxLjYsMC40XX0sInIiOlswLDAsMCwxLDAsMCwwLDAsLTEsMCwxLDBdfV19LCJhMSI6Wy0wLjA1MTAzLDAuMTgyMTMsMC4xMjkzMywtMC45OTg2NywtMC4wMDYzOSwwLjA1MTEsMC4wNTEzNywtMC4wNTM4NiwwLjk5NzIzLC0wLjAwMzYyLDAuOTk4NTMsMC4wNTQxMl19LCJTbm93c3Rvcm1DaHJvbWEiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJDaHJvbWEgU25vd3N0b3JtIiwiaW1nIjoicmJ4YXNzZXRpZDovLzk0MjAyMjk0MDkyOTMyIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjI2LDMuODUyLDAuOTU4XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuMDc3MDUsMC4wNzcwNSwwLjA3NzA1XSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzg2OTQ0ODM3NjE1MzI3IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzg2MjUzNzU5NTYwMzYyIn19LHsiYyI6IkRlY2FsIiwibiI6IkNocm9tYSIsInAiOnsiVHJhbnNwYXJlbmN5IjowLCJDb2xvcjMiOlsiQyIsMSwwLDAuMzc0ODJdLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIkxlZnQiXSwiWkluZGV4IjoxLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzExODkzOTIxMjY1MDU1MyJ9LCJ0IjpbIkNocm9tYURlY2FsIl19XX0sImNoIjp0cnVlLCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yNiwzLjg1MiwwLjk1OF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjA3NzA1LDAuMDc3MDUsMC4wNzcwNV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly84Njk0NDgzNzYxNTMyNyIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly84NjI1Mzc1OTU2MDM2MiJ9fSx7ImMiOiJEZWNhbCIsIm4iOiJDaHJvbWEiLCJwIjp7IlRyYW5zcGFyZW5jeSI6MCwiQ29sb3IzIjpbIkMiLDAsMC4xNjQyNiwxXSwiRmFjZSI6WyJFIiwiTm9ybWFsSWQiLCJMZWZ0Il0sIlpJbmRleCI6MSwiVGV4dHVyZSI6InJieGFzc2V0aWQ6Ly8xMTg5MzkyMTI2NTA1NTMifSwidCI6WyJDaHJvbWFEZWNhbCJdfV19LCJnIjpbMCwtMS4yNDcsLTAuMjA5LDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJMdWdlcmNhbmUiOnsidCI6Ikd1biIsInIiOiJHb2RseSIsIm5tIjoiTHVnZXJjYW5lIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD00NTM1NDgyNjA5Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC41MSwxLjE4LDEuMzVdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMS44LDEuOCwxLjhdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTk1MzU2MDkwIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD00NTM1NDc5ODI5In19XX0sImExIjpbMC4xNSwwLjAzODM1LDAuMzMzMjEsMSwwLDAsMCwwLDEsMCwtMSwwXSwiZyI6WzAsLTAuMjA2LDAuNSwxLDAsMCwwLDEsMCwwLDAsMV19LCJDYW5kbGVmbGFtZSI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkNhbmRsZWZsYW1lIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD03ODA1ODMzOTcwIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzc3OTEzNjQ5ODgiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly83NzkxMzY0ODYwIiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJCcmljayJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDQ5NzgsMy4zMzc1OSwxLjEwODczXX19LCJoIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly83NzkxMzY0OTg4IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNzc5MTM2NDg2MCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQ0OTc4LDMuMzM3NTksMS4xMDg3M119fSwiZyI6WzAsLTEuMzc4ODQsLTAuMTI4MjgsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIkNhbmRsZWZsYW1lQ2hyb21hIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiQ2hyb21hIENhbmRsZWZsYW1lIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD03ODA2MTQ5NTgyIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQ1LDMuMzM4LDEuMTA5XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuMDY1LDAuMDY1LDAuMDY1XSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzc3OTEzNjQ4NjAiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc4MDYwNzg1ODcifX0seyJjIjoiRGVjYWwiLCJuIjoiQ2hyb21hIiwicCI6eyJUcmFuc3BhcmVuY3kiOjAsIkNvbG9yMyI6WyJDIiwwLDAuNDY3NSwxXSwiRmFjZSI6WyJFIiwiTm9ybWFsSWQiLCJSaWdodCJdLCJaSW5kZXgiOjEsIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vNzgwNjA4ODg2NSJ9LCJ0IjpbIkNocm9tYURlY2FsIl19XX0sImNoIjp0cnVlLCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40NSwzLjMzOCwxLjEwOV19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjA2NSwwLjA2NSwwLjA2NV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly83NzkxMzY0ODYwIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD03ODA2MDc4NTg3In19LHsiYyI6IkRlY2FsIiwibiI6IkNocm9tYSIsInAiOnsiVHJhbnNwYXJlbmN5IjowLCJDb2xvcjMiOlsiQyIsMSwwLjI1MzE2LDAuMDAwMjNdLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIlJpZ2h0Il0sIlpJbmRleCI6MSwiVGV4dHVyZSI6InJieGFzc2V0aWQ6Ly83ODA2MDg4ODY1In0sInQiOlsiQ2hyb21hRGVjYWwiXX1dfSwiZyI6WzAsLTEuMzc4ODQsLTAuMTI4MjgsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIlBlYXJsX0siOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJQZWFybCIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTgzMjI2MjEzMTkiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTgyNzY4NjYzNzMiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xODI3Njg2MTgwMSIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIyMDExLDMuNDg1OTksMC44MDc2N119fSwiaCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTgyNzY4NjYzNzMiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xODI3Njg2MTgwMSIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIyMDExLDMuNDg1OTksMC44MDc2N119fSwiZyI6WzAsLTEuMDg5MzcsMCwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiRGV3Ijp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJCbGFjayIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9NDczNjI2NjQ2Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly80NzM2MjEyNjcifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzQ3MzYyMTI2NyJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJFdGVybmFsMyI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkV0ZXJuYWwgSUlJIiwiaW1nIjoicmJ4YXNzZXRpZDovLzMyODExNzA0MzAiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLjE1LDAuOF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjk1LDAuOTUsMC45NV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8zMTMyOTIzNzc5IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzMyNzk2ODMyNTcifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLjE1LDAuOF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjk1LDAuOTUsMC45NV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8zMTMyOTIzNzc5IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzMyNzk2ODMyNTcifX1dfSwiZyI6WzAuMDE3NzQsLTEuMjE3MzksMC4wNywxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiRXRlcm5hbCI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkV0ZXJuYWwiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTUzODcwNjMxNyIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4zNSwyLjksMC44XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuNSwwLjUsMC41XSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzUzMjE1NTk1NCIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly81MzIxNTYwNDEifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMzUsMi45LDAuOF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjUsMC41LDAuNV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly81MzIxNTU5NTQiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vNTMyMTU2MDQxIn19LHsiYyI6IlBhcnQiLCJuIjoiRWZmZWN0Q2VudGVyIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjEsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjM1LDAuMiwwLjJdfSwiciI6Wy0wLjAwMDI0LC0wLjU0OTgsLTAuMDAwNDksMSwwLDAsMCwxLDAsMCwwLDFdfV19LCJnIjpbMC4wNTAwOCwtMS4yNzUyMywwLjA1LDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJMYXNlciI6eyJ0IjoiR3VuIiwiciI6IkdvZGx5Iiwibm0iOiJMYXNlciIsImltZyI6InJieGFzc2V0aWQ6Ly8zMTg3NDIyNDk2Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4zOCwxLjM0LDEuODhdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC41LDAuNSwwLjVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQ/aWQ9MTMwMDk5NjQxIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0P2lkPTIwOTcyNzczMCJ9fV19LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4zOCwxLjM0LDEuODhdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC41LDAuNSwwLjVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQ/aWQ9MTMwMDk5NjQxIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0P2lkPTIwOTcyNzczMCJ9fV19LCJnIjpbMCwtMC4xLDAuNzUsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJHdW5zaG90IiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjAuNywiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTAyMDk4MDMiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fSx7Im4iOiJSZWxvYWQiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6InJieGFzc2V0aWQ6Ly80NzUzNDE0MTk5IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiTWFnbWFfS18yMDIxIjp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJNYWdtYSAyMDIxIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD03ODAwMjI1OTk2Iiwic3JjIjoib2xkIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiRGlhbW9uZFBsYXRlIl0sIlJlZmxlY3RhbmNlIjowLjAxLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuNCwzLDAuN10sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzc3NTY2MTMwMjIiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXX0sIkNvdHRvbkNhbmR5Ijp7InQiOiJLbmlmZSIsInIiOiJMZWdlbmRhcnkiLCJubSI6IkNvdHRvbiBDYW5keSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9NDM1OTMzMTc5Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIlRleHR1cmVJZCI6Imh0dHBzOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTQzNTc1NzM0OSJ9fV19LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJUZXh0dXJlSWQiOiJodHRwczovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD00MzU3NTczNDkifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiRnJvc3RmbGFtZV9HXzIwMjQiOnsidCI6Ikd1biIsInIiOiJSYXJlIiwibm0iOiJGcm9zdGZsYW1lIiwiaW1nIjoicmJ4dGh1bWI6Ly90eXBlPUFzc2V0Jnc9MTUwJmg9MTUwJmlkPTExNDc4MTc1OTkzNjU3NiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vNzYwNTkxMTg5ODQ2NjciLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTE4MDc0IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbGF0ZSJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDEuODMsMC45NSwwLjMyNV19fSwiYTEiOlswLC0wLjE1LC0wLjA1LDFlLTA1LC0wLjc2NjA3LDAuNjQyNzYsMCwwLjY0Mjc2LDAuNzY2MDcsLTEsMCwxZS0wNV0sImciOlswLjY5OTczLC0wLjMwNTk4LDAuMDAxMDksMCwwLDEsMCwxLDAsLTEsMCwwXX0sIkZsb3JhIjp7InQiOiJHdW4iLCJyIjoiR29kbHkiLCJubSI6IkZsb3JhIiwiaW1nIjoicmJ4YXNzZXRpZDovLzEzOTI3NjA5MTQ1ODAxNiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC41NjA3OCwwLjEzMzMzLDAuMTMzMzNdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTE2NjIxMjI1OTMzMDk2IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTA4MjUzODE2MDg1MDQ3IiwiRG91YmxlU2lkZWQiOnRydWUsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC41ODkwNiwxLjU2NzA1LDIuMjg1MjRdfX0sImExIjpbMCwtMC4yLDAuMDg5OTEsMSwwLDAsMCwwLjY0Mjc2LDAuNzY2MDYsMCwtMC43NjYwNiwwLjY0Mjc2XSwiZyI6WzAuMCwtMC4zNzUzLDAuODY2NywxLjAsMC4wLDAuMCwwLjAsMS4wLDAuMCwwLjAsMC4wLDEuMF19LCJEZWF0aHNoYXJkQ2hyb21hIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiQ2hyb21hIERlYXRoc2hhcmQiLCJpbWciOiJyYnhhc3NldGlkOi8vMzE4NzM5NzMxNyIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuMzg4MjQsMC4zNzI1NSwwLjM4NDMxXSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJDb25jcmV0ZSJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNTUsMi4zOSwwLjJdfSwiayI6W3siYyI6IkRlY2FsIiwibiI6IkNocm9tYSIsInAiOnsiVHJhbnNwYXJlbmN5IjowLCJDb2xvcjMiOlsiQyIsMCwwLjI2ODQ5LDFdLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIkZyb250Il0sIlpJbmRleCI6MSwiVGV4dHVyZSI6InJieGFzc2V0aWQ6Ly8zMTY3MDMzNTI5In0sInQiOlsiQ2hyb21hRGVjYWwiXX0seyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjgsMC44LDAuOF0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9NjIyNzU5NjIiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMzE2NzAyOTczOCJ9fV19LCJhMSI6WzAsMCwwLC0wLjA0NDYsLTAuMDAwMzEsLTAuOTk5LDAuMDM1NDksMC45OTkzNywtMC4wMDE4OSwwLjk5ODM3LC0wLjAzNTUzLC0wLjA0NDU2XSwiY2giOnRydWUsImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4zODgyNCwwLjM3MjU1LDAuMzg0MzFdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkNvbmNyZXRlIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC41NSwyLjM5LDAuMl19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjgsMC44LDAuOF0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9NjIyNzU5NjIiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMzE2NzAyOTczOCJ9fSx7ImMiOiJEZWNhbCIsIm4iOiJDaHJvbWEiLCJwIjp7IlRyYW5zcGFyZW5jeSI6MCwiQ29sb3IzIjpbIkMiLDAsMC45Mjg1MSwxXSwiRmFjZSI6WyJFIiwiTm9ybWFsSWQiLCJGcm9udCJdLCJaSW5kZXgiOjEsIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vMzE2NzAzMzUyOSJ9LCJ0IjpbIkNocm9tYURlY2FsIl19XX0sImciOlswLC0xLDAsMCwwLC0xLDAsMSwwLDEsMCwwXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJTYXdDaHJvbWEiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJDaHJvbWEgU2F3IiwiaW1nIjoicmJ4YXNzZXRpZDovLzMxODczOTgxMzIiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNSwzLDAuOF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIs",
    "InAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjUsMC41LDAuNTVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQ/aWQ9MTY4MTE5Njk4IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzMxNzEwODYzNDcifX0seyJjIjoiRGVjYWwiLCJuIjoiQ2hyb21hIiwicCI6eyJUcmFuc3BhcmVuY3kiOjAsIkNvbG9yMyI6WyJDIiwwLDAuNDk2NjQsMV0sIkZhY2UiOlsiRSIsIk5vcm1hbElkIiwiQmFjayJdLCJaSW5kZXgiOjEsIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vMzE3MTA5MTAzNiJ9LCJ0IjpbIkNocm9tYURlY2FsIl19XX0sImNoIjp0cnVlLCJnIjpbLTAuMSwtMS4xLDAuMiwxLDAsMCwwLDEsMCwwLDAsMV19LCJJY2VTaGFyZCI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkljZSBTaGFyZCIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTI2ODcxMDgyNCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDAuNywzXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xODg1Mzk3NTEiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE4ODUzOTgyMCJ9fSx7ImMiOiJQYXJ0IiwibiI6IkVmZmVjdENlbnRlciIsInAiOnsiUmVmbGVjdGFuY2UiOjAuMDEsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiVHJhbnNwYXJlbmN5IjoxLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJEaWFtb25kUGxhdGUiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjMsMC4yLDAuM119LCJyIjpbNDcuMTE0MTgsLTMzOS40MDYyMiwzNzAuMTMwNjgsLTAuMzU0MDUsMC4yNjg0OSwtMC44OTU4NiwwLjkyNjA2LC0wLjAzMzEsLTAuMzc1OTEsLTAuMTMwNTgsLTAuOTYyNzEsLTAuMjM2OTJdfV19LCJhMSI6Wy0wLjAxLC0wLjEzNzA0LC0wLjE3NjQxLDAuOTk3ODIsLTAuMDY1NzMsLTAuMDA2NTYsMC4wMDA4OCwtMC4wODYxNiwwLjk5NjI4LC0wLjA2NjA1LC0wLjk5NDExLC0wLjA4NTkyXSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwwLjcsM119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTg4NTM5NzUxIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xODg1Mzk4MjAifX0seyJjIjoiUGFydCIsIm4iOiJFZmZlY3RDZW50ZXIiLCJwIjp7IlJlZmxlY3RhbmNlIjowLjAxLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRyYW5zcGFyZW5jeSI6MSwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiRGlhbW9uZFBsYXRlIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4zLDAuMiwwLjNdfSwiciI6WzAuMDUwMDUsMCwwLjUxOTUzLC0xZS0wNSwxZS0wNSwtMSwxLDAsLTFlLTA1LDAsLTEsLTFlLTA1XX1dfSwiZyI6WzAuMDQwNywwLjEzMzEyLDEuMTI5NTUsMSwwLDAsMCwwLDEsMCwtMSwwXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJCb25lYmxhZGUiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJCb25lYmxhZGUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTI1MTM1MDU0NzciLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMjUxNDkzNjYzNyIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzE4NTcxMDY2NjkiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjMzNzU5LDMuMDMwODgsMS4xOTA5NV19LCJrIjpbeyJjIjoiQXR0YWNobWVudCIsIm4iOiJSaWdodEdyaXBBdHRhY2htZW50IiwicCI6eyJWaXNpYmxlIjpmYWxzZSwiQ0ZyYW1lIjpbIkYiLDAsLTAuODg5MDcsMCwxLDAsMCwwLDEsMCwwLDAsMV19fV19LCJoIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly8yNTE0OTM2NjM3IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTg1NzEwNjY2OSIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMzM3NTksMy4wMzA4OCwxLjE5MDk1XX0sImsiOlt7ImMiOiJBdHRhY2htZW50IiwibiI6IlJpZ2h0R3JpcEF0dGFjaG1lbnQiLCJwIjp7IlZpc2libGUiOmZhbHNlLCJDRnJhbWUiOlsiRiIsMCwtMC44ODkwNywwLDEsMCwwLDAsMSwwLDAsMCwxXX19XX0sImciOlswLC0xLjA2MTQxLC0wLjA0NDM5LDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJTd2lybHlHdW4iOnsidCI6Ikd1biIsInIiOiJHb2RseSIsIm5tIjoiU3dpcmx5IEd1biIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9ODMwNTAwMjU2OSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vODI5MzUzOTM3NyIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzgzMTA5MTEzMzkiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40NjksMi41MzksMS4xNTE1XX19LCJnIjpbMC4wLDAuNzU2OCwwLjI4MzcsMS4wLDAuMCwwLjAsMC4wLDAuMCwxLjAsMC4wLC0xLjAsMC4wXX0sIkdyZWVuTWFyYmxlIjp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJHcmVlbiBNYXJibGUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTExMzMzNjY4MzAiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJEaWFtb25kUGxhdGUiXSwiUmVmbGVjdGFuY2UiOjAuMDEsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC40LDMsMC43XSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTc4MjM4NzEyNyIsIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXX19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdfSwiUmVkRmlyZSI6eyJ0IjoiS25pZmUiLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJSZWQgRmlyZSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTI2OTI1Njg2MCIsInNyYyI6Im9sZCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkRpYW1vbmRQbGF0ZSJdLCJSZWZsZWN0YW5jZSI6MC4wMSwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddLCJUcmFuc3BhcmVuY3kiOjB9LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly85MzE2MzAxODY0IiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV19LCJQb3J0YWxfS18yMDIwIjp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJQb3J0YWwiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTU4NjY0NDQ3MjIiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJEaWFtb25kUGxhdGUiXSwiUmVmbGVjdGFuY2UiOjAuMDEsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC40LDMsMC44XSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6InJieGFzc2V0aWQ6Ly85NTc3MjY1NTgiLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly81ODY2MzY0OTAyIiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV19LCJHaW5nZXJzY3l0aGVfR29kbHkiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJHaW5nZXJzY3l0aGUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTE1NjgzMTc1OTcwIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNTYwNzgsMC4xMzMzMywwLjEzMzMzXSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzE1NDA5MDE3ODY5IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTUzOTcyODI1NzEiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yMDE4MSwzLjQ4MTc0LDAuODkxMzldfX0sImciOlswLjAsLTEuMjkwOSwtMC4wMjc1LDEsMCwwLDAsMSwwLDAsMCwxXX0sIkhlYXJ0YnJlYWtfR18yMDI2Ijp7InQiOiJHdW4iLCJyIjoiUmFyZSIsIm5tIjoiSGVhcnRicmVhayIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD03OTIzNTQzODk0ODI2MSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTAyOTU3NDE4NzA4MDM0IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkxODA3NCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU2xhdGUiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwxLjgzLDAuOTUsMC4zMjVdfX0sImExIjpbMCwtMC4xNSwtMC4wNSwxZS0wNSwtMC43NjYwNywwLjY0Mjc2LDAsMC42NDI3NiwwLjc2NjA3LC0xLDAsMWUtMDVdLCJoIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly8xMDI5NTc0MTg3MDgwMzQiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTE4MDc0IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbGF0ZSJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDEuODMsMC45NSwwLjMyNV19fSwiZyI6WzAuNjk5NzMsLTAuMzA1OTgsMC4wMDEwOSwwLDAsMSwwLDEsMCwtMSwwLDBdLCJzb3VuZHMiOlt7Im4iOiJSZWxvYWQiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6InJieGFzc2V0aWQ6Ly80NzUzNDE0MTk5IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX0seyJuIjoiR3Vuc2hvdCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjowLjcsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEwMjA5ODAzIiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX0seyJuIjoiR3VuS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjo1LCJTb3VuZElkIjoicmJ4YXNzZXRpZDovLzI5NjEwMjczNCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIkJ1dHRlcmZsaWVzX0dfMjAyNSI6eyJ0IjoiR3VuIiwiciI6IlJhcmUiLCJubSI6IkJ1dHRlcmZsaWVzIiwiaW1nIjoicmJ4dGh1bWI6Ly90eXBlPUFzc2V0Jnc9MTUwJmg9MTUwJmlkPTEzNTY2Mjg3MjQyNzk3NiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyNDc2MzEyMTIyNTY1NSIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MTgwNzQiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNsYXRlIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMS44MywwLjk1LDAuMzI1XX19LCJhMSI6WzAsLTAuMTUsLTAuMDUsMWUtMDUsLTAuNzY2MDcsMC42NDI3NiwwLDAuNjQyNzYsMC43NjYwNywtMSwwLDFlLTA1XSwiZyI6WzAuNjk5NzMsLTAuMzA1OTgsMC4wMDEwOSwwLDAsMSwwLDEsMCwtMSwwLDBdfSwiSWNlZmxha2UiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJJY2VmbGFrZSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9ODMwNDgxODE4NiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly84MjMxMDQ2MjcwIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vODIzMTA0NTI0MCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjE4NDQ5LDMuMzc2ODgsMC44MjU3Nl19fSwiaCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vODIzMTA0NjI3MCIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzgyMzEwNDUyNDAiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4xODQ0OSwzLjM3Njg4LDAuODI1NzZdfX0sImciOlswLC0xLjM3ODg0LC0wLjEyODI4LDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJpUmV2b2x2ZXIiOnsidCI6Ikd1biIsInIiOiJSYXJlIiwibm0iOiJpUmV2b2x2ZXIiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTIwMzgwOTE2OCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMS41LDEuNSwxLjVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNjAyMTkzOTYifX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJDb25zdGVsbGF0aW9uX0tfMjAyNCI6eyJ0IjoiS25pZmUiLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJOaWdodHN0YXIiLCJpbWciOiJyYnh0aHVtYjovL3R5cGU9QXNzZXQmdz0xNTAmaD0xNTAmaWQ9MTEzOTc5MzIyODY2ODc4Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkwMTk5NyIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xMjU2OTkxNDYwMTczMTkifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTAxOTk3IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzEyNTY5OTE0NjAxNzMxOSJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJXYXZlc19LIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiV2F2ZXMiLCJpbWciOiJyYnhhc3NldGlkOi8vMTM5MzMwNjY1MjIiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTM5MTY5Mzk5NjQiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xMzkxNjkzODcwMiIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjMwNDUyLDMuOTYyMDQsMS4yNjU2MV19fSwiaCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTM5MTY5Mzk5NjQiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xMzkxNjkzODcwMiIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjMwNDUyLDMuOTYyMDQsMS4yNjU2MV19fSwiZyI6WzAsLTEuMTgyMzksLTAuMDM3NzQsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIlBhbG1zX0tfMjAyNCI6eyJ0IjoiS25pZmUiLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJQYWxtcyIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTgzMjIxMzc1NTEiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTAxOTk3IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xODM1MTI2NDcxNiJ9fV19LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MDE5OTciLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE4MzUxMjY0NzE2In19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIkJlYWNoeSI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkJlYWNoeSIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD0xMjA4ODg0NTM1NjU1MTEiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTI4MTQ2ODU3ODUwMTQ1IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vODg2NTI0MjM2NzM1NDciLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjM2OTM2LDMuNTA0NzYsMS4yNTkzOF19fSwiaCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTI4MTQ2ODU3ODUwMTQ1IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vODg2NTI0MjM2NzM1NDciLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjM2OTM2LDMuNTA0NzYsMS4yNTkzOF19fSwiZyI6WzAsLTEsLTAuMDcwMzIsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIlNwcmluZ19LXzIwMjQiOnsidCI6IktuaWZlIiwiciI6IlJhcmUiLCJubSI6IlNwcmluZyIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTY5NTk3NzU5MDIiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTAxOTk3IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzE2ODMwODUwNTcyIn19XX0sImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkwMTk5NyIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xNjgzMDg1MDU3MiJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJHb2xkZW5fS18yMDI2Ijp7InQiOiJLbmlmZSIsInIiOiJMZWdlbmRhcnkiLCJubSI6IkdvbGRlbiIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD0xMTcyODA1MjUxNTQ0NTkiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTAxOTk3IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzgwNDc3ODQwOTA3NTAzIn19XX0sImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkwMTk5NyIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly84MDQ3Nzg0MDkwNzUwMyJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJDb29raWVibGFkZSI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkNvb2tpZWJsYWRlIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD02MTIxNTc0NjIwIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzYxMjMxNjg1ODMiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82MTIzMTY4Mzc3IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJCcmljayJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMjk2OTYsMy4zNzUzNCwxLjAzNjM2XX19LCJoIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly82MTIzMTY4NTgzIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjEyMzE2ODM3NyIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjI5Njk2LDMuMzc1MzQsMS4wMzYzNl19fSwiZyI6WzAsLTEuMzUsMCwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiWm9tYmlmaWVkX0tfMjAyMiI6eyJ0IjoiS25pZmUiLCJyIjoiUmFyZSIsIm5tIjoiWm9tYmlmaWVkIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0xMTI1NDE4MjU2MCIsInNyYyI6Im9sZCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiUmVmbGVjdGFuY2UiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC40LDMsMC43XSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTEyMTg3NDE1MzYiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXX0sIlZhbXBpcmVHMjAxOCI6eyJ0IjoiR3VuIiwiciI6IlJhcmUiLCJubSI6IlZhbXBpcmUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTI1MTM3NDI3NTEiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNtb290aFBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIsMS44MywxLjAzXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEuNSwxLjUsMS41XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD03OTQwMTM5MiIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8yNTEzNzA4NjIyIn19XX0sImciOlswLC0wLjcsLTAuMywxLDAsMCwwLDAsLTEsMCwxLDBdfSwiUmFpbmJvd19HIjp7InQiOiJHdW4iLCJyIjoiR29kbHkiLCJubSI6IlJhaW5ib3cgR3VuIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0xMjk2NjM1NDYwNiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTI5MjEyMzEwODgiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xMjkyMTIyMTIwMCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQyODM5LDEuMjE5ODksMi41OTQ2NF19fSwiYTEiOlswLC0wLjIsMC4wODk5MSwxLDAsMCwwLDAuNjQyNzYsMC43NjYwNiwwLC0wLjc2NjA2LDAuNjQyNzZd",
    "LCJnIjpbMC4wLC0wLjMwNTQsMC45MjMsMS4wLDAuMCwwLjAsMC4wLDEuMCwwLjAsMC4wLDAuMCwxLjBdfSwiSGVhdENocm9tYSI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkNocm9tYSBIZWF0IiwiaW1nIjoicmJ4YXNzZXRpZDovLzMxODc0NDQ4NDkiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjc2ODYzLDAuMTU2ODYsMC4xMDk4XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDIuOSwwLjhdfSwiayI6W3siYyI6IkRlY2FsIiwibiI6IkNocm9tYSIsInAiOnsiVHJhbnNwYXJlbmN5IjowLCJDb2xvcjMiOlsiQyIsMSwwLjQyMzc4LDBdLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIkJhY2siXSwiWkluZGV4IjoxLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzMxNzExOTQ4MzAifSwidCI6WyJDaHJvbWFEZWNhbCJdfSx7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuMywwLjMsMC4zXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMDUzMzM4OTQiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMzE3MTE5NDcwNiJ9fV19LCJjaCI6dHJ1ZSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjc2ODYzLDAuMTU2ODYsMC4xMDk4XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDIuOSwwLjhdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC4zLDAuMywwLjNdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEwNTMzMzg5NCIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8zMTcxMTk0NzA2In19LHsiYyI6IkRlY2FsIiwibiI6IkNocm9tYSIsInAiOnsiVHJhbnNwYXJlbmN5IjowLCJDb2xvcjMiOlsiQyIsMSwwLDAuNzEyMzFdLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIkJhY2siXSwiWkluZGV4IjoxLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzMxNzExOTQ4MzAifSwidCI6WyJDaHJvbWFEZWNhbCJdfV19LCJnIjpbMCwtMS4yLDAuMSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiU3RhcnJ5X0dfMjAyMSI6eyJ0IjoiR3VuIiwiciI6IlJhcmUiLCJubSI6IlN0YXJyeSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9ODMwNDc3Mjc3NCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMS41LDEuNSwxLjVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzgzMDM1MDcwOTEifX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJIZWFydGJsYWRlIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiSGVhcnRibGFkZSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9NjQxMzIxNDM4MiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRleHR1cmVJRCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9NjQxMzA3NDgxOCIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY0MDQxNDAwNzgiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yNzk0OCwzLjI5LDEuMTQ2NTRdfX0sImgiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiVGV4dHVyZUlEIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD02NDEzMDc0ODE4IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjQwNDE0MDA3OCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjI3OTQ4LDMuMjksMS4xNDY1NF19fSwiZyI6WzAuMDE3NzQsLTEuNDE3MzksMC4wMiwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiSGVhcnRfS18yMDIzIjp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJIZWFydCIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTIzMzkzMjcwNjkiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTAxOTk3IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzEyMjQ4NDM1MTMyIn19XX0sImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkwMTk5NyIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xMjI0ODQzNTEzMiJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJSdW5lIjp7InQiOiJLbmlmZSIsInIiOiJMZWdlbmRhcnkiLCJubSI6IlJ1bmUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTMxODM2MDc4OTQiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzMxODM0MDQ0MjMifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzMxODM0MDQ0MjMifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiQmF1YmxlS25pZmUiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJPcm5hbWVudCIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD0xMTEwOTI5NDY3Mjg4MjQiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTM1ODQzNDA0MTA1OTgwIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTE2NTA4MDk2MTA5NDQzIiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40OTI4OCwzLjY1NTkyLDAuODMwMDVdfX0sImgiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzEzNTg0MzQwNDEwNTk4MCIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzExNjUwODA5NjEwOTQ0MyIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDkyODgsMy42NTU5MiwwLjgzMDA1XX19LCJnIjpbMCwtMS4zLDAsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIlNwYXJrbGUiOnsidCI6Ikd1biIsInIiOiJMZWdlbmRhcnkiLCJubSI6IlNwYXJrbGUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTIwMzg2OTExMCIsInNyYyI6Im9sZCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC4xMDU4OCwwLjE2NDcxLDAuMjA3ODRdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuMiwxLjQsMC44XSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDEzOTIiLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwxLjUsMS41LDEuNV0sIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTYyOTc2MjA1IiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJQcmVkYXRvciI6eyJ0IjoiR3VuIiwiciI6IkxlZ2VuZGFyeSIsIm5tIjoiUHJlZGF0b3IiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTIwMzgxMDE3NiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMS42LDEuNiwxLjZdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0yMDI3NzM5NjAifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMS42LDEuNiwxLjZdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0yMDI3NzM5NjAifX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF0sInNvdW5kcyI6W3sibiI6Ikd1bnNob3QiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MC43LCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMDIwOTgwMyIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19LHsibiI6IlJlbG9hZCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoicmJ4YXNzZXRpZDovLzQ3NTM0MTQxOTkiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJIYWxsb3dndW4iOnsidCI6Ikd1biIsInIiOiJHb2RseSIsIm5tIjoiSGFsbG93Z3VuIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD01ODc3MDg5NzIxIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRleHR1cmVJRCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9NTg0MTg2ODMzOCIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzU4NDE4NjY0MzciLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMi4wNCwxLjA3OTg5LDAuMzcxOTNdfX0sImExIjpbLTAuMjI0ODYsMC4wNDQ2NiwwLDAsMC45OTYxOSwtMC4wODcxOSwwLDAuMDg3MTksMC45OTYxOSwxLDAsMF0sImciOlswLjQyNzMsLTAuMzk2OSwwLjAsMC4wLDAuMCwxLjAsMC4wLDEuMCwwLjAsLTEuMCwwLjAsMC4wXX0sIkJsaXp6YXJkIjp7InQiOiJHdW4iLCJyIjoiR29kbHkiLCJubSI6IkJsaXp6YXJkIiwiaW1nIjoicmJ4dGh1bWI6Ly90eXBlPUFzc2V0Jnc9MTUwJmg9MTUwJmlkPTg4OTI4ODk0ODA3NDIyIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly8xMzExMTU0OTM3MzUxNzYiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly83NzIzNTM3MzI5MjM2MyIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDM2NzEsMS40ODg4MywyLjE0OTM3XX19LCJhMSI6WzAsLTAuMiwwLjA4OTkxLDEsMCwwLDAsMC42NDI3NiwwLjc2NjA2LDAsLTAuNzY2MDYsMC42NDI3Nl0sImciOlswLjAsLTAuMzczOSwwLjcyMTYsMS4wLDAuMCwwLjAsMC4wLDEuMCwwLjAsMC4wLDAuMCwxLjBdfSwiUmFpbmJvd19LIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiUmFpbmJvdyIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTI5NjYxODQ2MzAiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTI5MjEyNDE4NjciLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xMjkyMTI0MDk2NiIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjI2MTQyLDMuMjYxMSwxLjAwODkzXX19LCJoIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly8xMjkyMTI0MTg2NyIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzEyOTIxMjQwOTY2IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJCcmljayJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMjYxNDIsMy4yNjExLDEuMDA4OTNdfX0sImciOlswLC0xLjE4MjM5LC0wLjAzNzc0LDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJEdW5nZW9uIjp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJEdW5nZW9uIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD00MjEwOTIwNTEyIiwic3JjIjoib2xkIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiRGlhbW9uZFBsYXRlIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuNCwzLDAuN10sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJyYnhhc3NldGlkOi8vOTU3NzI2NTU4IiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vNDIxMDQwOTgxNCIsIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXX19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdfSwiVmFtcGlyZXNFZGdlIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiVmFtcGlyZSdzIEVkZ2UiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTU4NzMyNTY5OTgiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUZXh0dXJlSUQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTU4NDIzNDM3MzYiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly81ODQxODk1MjM0IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJCcmljayJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMzk1NDcsMy4zNTE0NSwxLjAxNDQxXX19LCJoIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRleHR1cmVJRCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9NTg0MjM0MzczNiIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzU4NDE4OTUyMzQiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4zOTU0NywzLjM1MTQ1LDEuMDE0NDFdfX0sImciOlswLjAxNzc0LC0xLjMxNzM5LDAuMDcsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIkdpbmdlcmJsYWRlIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiR2luZ2VyYmxhZGUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTI2NjkzMzY2NTkiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MSwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDU3MTYsMy4yLDAuNjU3MTRdfSwiayI6W3siYyI6IlBhcnQiLCJuIjoiVkgiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDU3MTYsMC42MDk1MiwwLjQ1NzE0XX0sInIiOlswLjAwMDQ5LC0wLjA3NjE3LDAsMWUtMDUsMCwxLDAuNTczNTMsLTAuODE5MTksMCwwLjgxOTE5LDAuNTczNTMsLTFlLTA1XSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC42MSwwLjYxLDAuNjA5NTJdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMjI0ODM4OTgzMyIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8yMjQ4MzkwNzQ5In19XX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MSwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDU3MTYsMy4yLDAuNjU3MTRdfSwiayI6W3siYyI6IlBhcnQiLCJuIjoiVkgiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDU3MTYsMC42MDk1MiwwLjQ1NzE0XX0sInIiOlswLjAwMDI0LC0wLjA3NjE3LDAsMWUtMDUsMCwxLDAuNTczNTMsLTAuODE5MTksMCwwLjgxOTE5LDAuNTczNTMsLTFlLTA1XSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC42MSwwLjYxLDAuNjA5NTJdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMjI0ODM4OTgzMyIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8yMjQ4MzkwNzQ5In19XX1dfSwiZyI6WzAsLTEsMC4wNjk1NiwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiRW5lcmdpemVkX0dfMjAyNSI6eyJ0IjoiR3VuIiwiciI6IkxlZ2VuZGFyeSIsIm5tIjoiRW5lcmdpemVkIiwiaW1nIjoicmJ4dGh1bWI6Ly90eXBlPUFzc2V0Jnc9MTUwJmg9MTUwJmlkPTExNDQwMzM5MDUzMDMyNiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vOTY5NzUzNzU0Nzc4NjAiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTE4MDc0IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbGF0ZSJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDEuODMsMC45NSwwLjMyNV19fSwiYTEiOlswLC0wLjE1LC0wLjA1LDFlLTA1LC0wLjc2NjA3LDAuNjQyNzYsMCwwLjY0Mjc2LDAuNzY2MDcsLTEsMCwxZS0wNV0sImciOlswLjY5OTczLC0wLjMwNTk4LDAuMDAxMDksMCwwLDEsMCwxLDAsLTEsMCwwXX0sIlZhbXBpcmVBeGUiOnsidCI6IktuaWZlIiwiciI6IkFuY2llbnQiLCJubSI6IlZhbXBpcmUncyBBeGUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTEzMDgzNzY3NjM4MzU2NyIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly83MzAwODk1NDQ3ODMzOCIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzkyMjYzNjAxNTk0MDY0IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbGF0ZSJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMzExOTgsMy42Mjc0OSwxLjkyMjc4XX19LCJoIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly83MzAwODk1NDQ3ODMzOCIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzkyMjYzNjAxNTk0MDY0IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbGF0ZSJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMzExOTgsMy42Mjc0OSwxLjkyMjc4XX19LCJnIjpbMCwtMC42NjI1NCwwLjIzMDQzLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJQaGFudG9tMjAyMiI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IlBoYW50b20iLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTExMjI5NzMyMDM3Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzExMTU4Nzc2MTQwIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTExNTg3NzU5MzgiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjI1NzA4LDMuNDQ4NDYsMS4yMzI2M119fSwiaCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTExNTg3NzYxNDAiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xMTE1ODc3NTkzOCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMjU3MDgsMy40NDg0NiwxLjIzMjYzXX19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJTY3l0aGUiOnsidCI6IktuaWZlIiwiciI6IkFuY2llbnQiLCJubSI6IkJhdHdpbmciLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTM3NTY5MDkyNSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yNSwyLjksMS42XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0zMDU4MjYyNzIiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMjUxMTY3MzUxNSJ9fV19LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yNSwyLjksMS42XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0zMDU4MjYyNzIiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMjUxMTY3MzUxNSJ9fV19LCJnIjpbMCwtMC44NTE1NywwLjMxMDQsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIk5pZ2h0YmxhZGUiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJOaWdodGJsYWRlIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD00NzU0Nzg4NTQiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjM4ODI0LDAuMzcyNTUsMC4zODQzMV0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMiwzLjEsMC42XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwwLjQsMC40LDAuNF0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuNywwLjQ1LDAuNV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTAzODM4NTA1IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMDM4Mzg5OTYifX1dfSwiYTEiOlswLjAwNjA3LDAuMTUwOTksMC4wNDY1MywwLjk5OTk5LDAuMDAyODIsLTAuMDAyNzIsLTAuMDAzMDUsMC45OTYyLC0wLjA4NzEsMC4wMDI0NiwwLjA4NzExLDAuOTk2Ml0sImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4zODgyNCwwLjM3MjU1LDAuMzg0MzFdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIsMy4xLDAuNl19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMC40LDAuNCwwLjRdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjcsMC40NSwwLjVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEwMzgzODUwNSIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTAzODM4OTk2In19LHsiYyI6IlBhcnQiLCJuIjoiRWZmZWN0Q2VudGVyIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4zODgyNCwwLjM3MjU1LDAuMzg0MzFdLCJUcmFuc3BhcmVuY3kiOjEsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIsMC4yLDAu",
    "Ml19LCJyIjpbLTZlLTA1LC0wLjY0OTk2LC0wLjAwMDk4LDEsMCwwLDAsMSwwLDAsMCwxXX1dfSwiZyI6WzAuMDIzNDQsLTEuMjQ4ODcsMC4wNiwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiU3RhcnJ5X0tfMjAyMSI6eyJ0IjoiS25pZmUiLCJyIjoiUmFyZSIsIm5tIjoiU3RhcnJ5IiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD04MzA0NzU3NzA3Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkwMTk5NyIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly84MzAzNTM0MzQ3In19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdfSwiRW1lcmFsZCI6eyJ0IjoiS25pZmUiLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJFbWVyYWxkIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xOTg0NjEyNzYiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNzM5NDY1OTYifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNzM5NDY1OTYifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiU3Vuc2V0S25pZmUiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJTdW5zZXQiLCJpbWciOiJyYnh0aHVtYjovL3R5cGU9QXNzZXQmdz0xNTAmaD0xNTAmaWQ9MTAzNTI2MjY4NTE1MjQwIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIzNjExLDMuODY2LDEuMTgzNjJdfSwiayI6W3siYyI6IkRlY2FsIiwibiI6IkNocm9tYSIsInAiOnsiVHJhbnNwYXJlbmN5IjowLjc1LCJDb2xvcjMiOlsiQyIsMTAuMDE5NjEsOS4xMDU4OCwwLjc4NDMxXSwiRmFjZSI6WyJFIiwiTm9ybWFsSWQiLCJMZWZ0Il0sIlpJbmRleCI6MSwiVGV4dHVyZSI6InJieGFzc2V0aWQ6Ly85NTAwMTU3NTA3NjEzMSJ9fSx7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuMDczOTEsMC4wNzM5MSwwLjA3MzkxXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzEzNzA4MjI4NDA1MTc2NCIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly85Mzc4MjAxNzI2OTY3NyJ9fV19LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yMzYxMSwzLjg2NiwxLjE4MzYyXX0sImsiOlt7ImMiOiJEZWNhbCIsIm4iOiJDaHJvbWEiLCJwIjp7IlRyYW5zcGFyZW5jeSI6MSwiQ29sb3IzIjpbIkMiLDEwLjAxOTYxLDkuMTA1ODgsMC43ODQzMV0sIkZhY2UiOlsiRSIsIk5vcm1hbElkIiwiTGVmdCJdLCJaSW5kZXgiOjEsIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vOTUwMDE1NzUwNzYxMzEifX0seyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjA3MzkxLDAuMDczOTEsMC4wNzM5MV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xMzcwODIyODQwNTE3NjQiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vOTM3ODIwMTcyNjk2NzcifX0seyJjIjoiUGFydGljbGVFbWl0dGVyIiwibiI6ImRvdCIsInAiOnsiV2luZEFmZmVjdHNEcmFnIjpmYWxzZSwiU2hhcGVTdHlsZSI6WyJFIiwiUGFydGljbGVFbWl0dGVyU2hhcGVTdHlsZSIsIlZvbHVtZSJdLCJTcXVhc2giOlsiTlMiLFswLDAsMF0sWzEsMCwwXV0sIkZsaXBib29rTW9kZSI6WyJFIiwiUGFydGljbGVGbGlwYm9va01vZGUiLCJMb29wIl0sIkNvbG9yIjpbIkNTIixbMCwwLjkxNzY1LDAsMV0sWzEsMC45MTc2NSwwLDFdXSwiRHJhZyI6NSwiWk9mZnNldCI6MSwiVGltZVNjYWxlIjowLjM1LCJMaWdodEluZmx1ZW5jZSI6MCwiRmxpcGJvb2tGcmFtZXJhdGUiOlsiTlIiLDEsMV0sIkZsaXBib29rU3RhcnRSYW5kb20iOmZhbHNlLCJMaWZldGltZSI6WyJOUiIsMC43LDFdLCJTcGVlZCI6WyJOUiIsMywzXSwiQnJpZ2h0bmVzcyI6Ny4xMTUsIkZsaXBib29rTGF5b3V0IjpbIkUiLCJQYXJ0aWNsZUZsaXBib29rTGF5b3V0IiwiTm9uZSJdLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzE1MzkzMzI3NzYiLCJFbmFibGVkIjp0cnVlLCJBY2NlbGVyYXRpb24iOlsiViIsMCwwLDBdLCJSb3RTcGVlZCI6WyJOUiIsMCwwXSwiU2hhcGVQYXJ0aWFsIjoxLCJTaGFwZUluT3V0IjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZUluT3V0IiwiT3V0d2FyZCJdLCJMb2NrZWRUb1BhcnQiOnRydWUsIlJhdGUiOjIsIlJvdGF0aW9uIjpbIk5SIiwwLDBdLCJUcmFuc3BhcmVuY3kiOlsiTlMiLFswLDEsMF0sWzAuMDg4NCwxLDBdLFswLjE4ODI5LDAuNzQzNzUsMF0sWzAuMjYyOTIsMC41NSwwXSxbMC4zMzQxLDAuMzgxMjUsMF0sWzAuNDg3OTQsMC4wNjg3NSwwXSxbMC42NzYyMywwLjA3NSwwXSxbMC44MDAyMywwLjIsMF0sWzAuODk4OTcsMC40MTg3NSwwXSxbMC45NTc1MiwwLjYxMjUsMF0sWzEsMC45OTM3NSwwXV0sIk9yaWVudGF0aW9uIjpbIkUiLCJQYXJ0aWNsZU9yaWVudGF0aW9uIiwiRmFjaW5nQ2FtZXJhIl0sIlZlbG9jaXR5SW5oZXJpdGFuY2UiOjAsIkxpZ2h0RW1pc3Npb24iOjEsIkVtaXNzaW9uRGlyZWN0aW9uIjpbIkUiLCJOb3JtYWxJZCIsIlRvcCJdLCJTaGFwZSI6WyJFIiwiUGFydGljbGVFbWl0dGVyU2hhcGUiLCJCb3giXSwiU2l6ZSI6WyJOUyIsWzAsMC4xLDBdLFsxLDAsMF1dfX0seyJjIjoiUGFydGljbGVFbWl0dGVyIiwibiI6ImRvdCIsInAiOnsiV2luZEFmZmVjdHNEcmFnIjpmYWxzZSwiU2hhcGVTdHlsZSI6WyJFIiwiUGFydGljbGVFbWl0dGVyU2hhcGVTdHlsZSIsIlZvbHVtZSJdLCJTcXVhc2giOlsiTlMiLFswLDAsMF0sWzEsMCwwXV0sIkZsaXBib29rTW9kZSI6WyJFIiwiUGFydGljbGVGbGlwYm9va01vZGUiLCJMb29wIl0sIkNvbG9yIjpbIkNTIixbMCwxLDAsMC4wMTU2OV0sWzEsMSwwLDAuMDE1NjldXSwiRHJhZyI6NSwiWk9mZnNldCI6MSwiVGltZVNjYWxlIjowLjM1LCJMaWdodEluZmx1ZW5jZSI6MCwiRmxpcGJvb2tGcmFtZXJhdGUiOlsiTlIiLDEsMV0sIkZsaXBib29rU3RhcnRSYW5kb20iOmZhbHNlLCJMaWZldGltZSI6WyJOUiIsMC43LDFdLCJTcGVlZCI6WyJOUiIsMywzXSwiQnJpZ2h0bmVzcyI6Ny4xMTUsIkZsaXBib29rTGF5b3V0IjpbIkUiLCJQYXJ0aWNsZUZsaXBib29rTGF5b3V0IiwiTm9uZSJdLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzE1MzkzMzI3NzYiLCJFbmFibGVkIjp0cnVlLCJBY2NlbGVyYXRpb24iOlsiViIsMCwwLDBdLCJSb3RTcGVlZCI6WyJOUiIsMCwwXSwiU2hhcGVQYXJ0aWFsIjoxLCJTaGFwZUluT3V0IjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZUluT3V0IiwiT3V0d2FyZCJdLCJMb2NrZWRUb1BhcnQiOnRydWUsIlJhdGUiOjIsIlJvdGF0aW9uIjpbIk5SIiwwLDBdLCJUcmFuc3BhcmVuY3kiOlsiTlMiLFswLDEsMF0sWzAuMDg4NCwxLDBdLFswLjE4ODI5LDAuNzQzNzUsMF0sWzAuMjYyOTIsMC41NSwwXSxbMC4zMzQxLDAuMzgxMjUsMF0sWzAuNDg3OTQsMC4wNjg3NSwwXSxbMC42NzYyMywwLjA3NSwwXSxbMC44MDAyMywwLjIsMF0sWzAuODk4OTcsMC40MTg3NSwwXSxbMC45NTc1MiwwLjYxMjUsMF0sWzEsMC45OTM3NSwwXV0sIk9yaWVudGF0aW9uIjpbIkUiLCJQYXJ0aWNsZU9yaWVudGF0aW9uIiwiRmFjaW5nQ2FtZXJhIl0sIlZlbG9jaXR5SW5oZXJpdGFuY2UiOjAsIkxpZ2h0RW1pc3Npb24iOjEsIkVtaXNzaW9uRGlyZWN0aW9uIjpbIkUiLCJOb3JtYWxJZCIsIlRvcCJdLCJTaGFwZSI6WyJFIiwiUGFydGljbGVFbWl0dGVyU2hhcGUiLCJCb3giXSwiU2l6ZSI6WyJOUyIsWzAsMC4xLDBdLFsxLDAsMF1dfX0seyJjIjoiUGFydGljbGVFbWl0dGVyIiwibiI6ImRvdCIsInAiOnsiV2luZEFmZmVjdHNEcmFnIjpmYWxzZSwiU2hhcGVTdHlsZSI6WyJFIiwiUGFydGljbGVFbWl0dGVyU2hhcGVTdHlsZSIsIlZvbHVtZSJdLCJTcXVhc2giOlsiTlMiLFswLDAsMF0sWzEsMCwwXV0sIkZsaXBib29rTW9kZSI6WyJFIiwiUGFydGljbGVGbGlwYm9va01vZGUiLCJMb29wIl0sIkNvbG9yIjpbIkNTIixbMCwwLDAuMDE1NjksMV0sWzEsMCwwLjAxNTY5LDFdXSwiRHJhZyI6NSwiWk9mZnNldCI6MSwiVGltZVNjYWxlIjowLjM1LCJMaWdodEluZmx1ZW5jZSI6MCwiRmxpcGJvb2tGcmFtZXJhdGUiOlsiTlIiLDEsMV0sIkZsaXBib29rU3RhcnRSYW5kb20iOmZhbHNlLCJMaWZldGltZSI6WyJOUiIsMC43LDFdLCJTcGVlZCI6WyJOUiIsMywzXSwiQnJpZ2h0bmVzcyI6Ny4xMTUsIkZsaXBib29rTGF5b3V0IjpbIkUiLCJQYXJ0aWNsZUZsaXBib29rTGF5b3V0IiwiTm9uZSJdLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzE1MzkzMzI3NzYiLCJFbmFibGVkIjp0cnVlLCJBY2NlbGVyYXRpb24iOlsiViIsMCwwLDBdLCJSb3RTcGVlZCI6WyJOUiIsMCwwXSwiU2hhcGVQYXJ0aWFsIjoxLCJTaGFwZUluT3V0IjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZUluT3V0IiwiT3V0d2FyZCJdLCJMb2NrZWRUb1BhcnQiOnRydWUsIlJhdGUiOjIsIlJvdGF0aW9uIjpbIk5SIiwwLDBdLCJUcmFuc3BhcmVuY3kiOlsiTlMiLFswLDEsMF0sWzAuMDg4NCwxLDBdLFswLjE4ODI5LDAuNzQzNzUsMF0sWzAuMjYyOTIsMC41NSwwXSxbMC4zMzQxLDAuMzgxMjUsMF0sWzAuNDg3OTQsMC4wNjg3NSwwXSxbMC42NzYyMywwLjA3NSwwXSxbMC44MDAyMywwLjIsMF0sWzAuODk4OTcsMC40MTg3NSwwXSxbMC45NTc1MiwwLjYxMjUsMF0sWzEsMC45OTM3NSwwXV0sIk9yaWVudGF0aW9uIjpbIkUiLCJQYXJ0aWNsZU9yaWVudGF0aW9uIiwiRmFjaW5nQ2FtZXJhIl0sIlZlbG9jaXR5SW5oZXJpdGFuY2UiOjAsIkxpZ2h0RW1pc3Npb24iOjEsIkVtaXNzaW9uRGlyZWN0aW9uIjpbIkUiLCJOb3JtYWxJZCIsIlRvcCJdLCJTaGFwZSI6WyJFIiwiUGFydGljbGVFbWl0dGVyU2hhcGUiLCJCb3giXSwiU2l6ZSI6WyJOUyIsWzAsMC4xLDBdLFsxLDAsMF1dfX0seyJjIjoiUGFydGljbGVFbWl0dGVyIiwibiI6ImRvdCIsInAiOnsiV2luZEFmZmVjdHNEcmFnIjpmYWxzZSwiU2hhcGVTdHlsZSI6WyJFIiwiUGFydGljbGVFbWl0dGVyU2hhcGVTdHlsZSIsIlZvbHVtZSJdLCJTcXVhc2giOlsiTlMiLFswLDAsMF0sWzEsMCwwXV0sIkZsaXBib29rTW9kZSI6WyJFIiwiUGFydGljbGVGbGlwYm9va01vZGUiLCJMb29wIl0sIkNvbG9yIjpbIkNTIixbMCwwLDEsMC45MzMzM10sWzEsMCwxLDAuOTMzMzNdXSwiRHJhZyI6NSwiWk9mZnNldCI6MSwiVGltZVNjYWxlIjowLjM1LCJMaWdodEluZmx1ZW5jZSI6MCwiRmxpcGJvb2tGcmFtZXJhdGUiOlsiTlIiLDEsMV0sIkZsaXBib29rU3RhcnRSYW5kb20iOmZhbHNlLCJMaWZldGltZSI6WyJOUiIsMC43LDFdLCJTcGVlZCI6WyJOUiIsMywzXSwiQnJpZ2h0bmVzcyI6Ny4xMTUsIkZsaXBib29rTGF5b3V0IjpbIkUiLCJQYXJ0aWNsZUZsaXBib29rTGF5b3V0IiwiTm9uZSJdLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzE1MzkzMzI3NzYiLCJFbmFibGVkIjp0cnVlLCJBY2NlbGVyYXRpb24iOlsiViIsMCwwLDBdLCJSb3RTcGVlZCI6WyJOUiIsMCwwXSwiU2hhcGVQYXJ0aWFsIjoxLCJTaGFwZUluT3V0IjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZUluT3V0IiwiT3V0d2FyZCJdLCJMb2NrZWRUb1BhcnQiOnRydWUsIlJhdGUiOjIsIlJvdGF0aW9uIjpbIk5SIiwwLDBdLCJUcmFuc3BhcmVuY3kiOlsiTlMiLFswLDEsMF0sWzAuMDg4NCwxLDBdLFswLjE4ODI5LDAuNzQzNzUsMF0sWzAuMjYyOTIsMC41NSwwXSxbMC4zMzQxLDAuMzgxMjUsMF0sWzAuNDg3OTQsMC4wNjg3NSwwXSxbMC42NzYyMywwLjA3NSwwXSxbMC44MDAyMywwLjIsMF0sWzAuODk4OTcsMC40MTg3NSwwXSxbMC45NTc1MiwwLjYxMjUsMF0sWzEsMC45OTM3NSwwXV0sIk9yaWVudGF0aW9uIjpbIkUiLCJQYXJ0aWNsZU9yaWVudGF0aW9uIiwiRmFjaW5nQ2FtZXJhIl0sIlZlbG9jaXR5SW5oZXJpdGFuY2UiOjAsIkxpZ2h0RW1pc3Npb24iOjEsIkVtaXNzaW9uRGlyZWN0aW9uIjpbIkUiLCJOb3JtYWxJZCIsIlRvcCJdLCJTaGFwZSI6WyJFIiwiUGFydGljbGVFbWl0dGVyU2hhcGUiLCJCb3giXSwiU2l6ZSI6WyJOUyIsWzAsMC4xLDBdLFsxLDAsMF1dfX0seyJjIjoiUGFydGljbGVFbWl0dGVyIiwibiI6ImRvdCIsInAiOnsiV2luZEFmZmVjdHNEcmFnIjpmYWxzZSwiU2hhcGVTdHlsZSI6WyJFIiwiUGFydGljbGVFbWl0dGVyU2hhcGVTdHlsZSIsIlZvbHVtZSJdLCJTcXVhc2giOlsiTlMiLFswLDAsMF0sWzEsMCwwXV0sIkZsaXBib29rTW9kZSI6WyJFIiwiUGFydGljbGVGbGlwYm9va01vZGUiLCJMb29wIl0sIkNvbG9yIjpbIkNTIixbMCwwLjA2NjY3LDEsMF0sWzEsMC4wNjY2NywxLDBdXSwiRHJhZyI6NSwiWk9mZnNldCI6MSwiVGltZVNjYWxlIjowLjM1LCJMaWdodEluZmx1ZW5jZSI6MCwiRmxpcGJvb2tGcmFtZXJhdGUiOlsiTlIiLDEsMV0sIkZsaXBib29rU3RhcnRSYW5kb20iOmZhbHNlLCJMaWZldGltZSI6WyJOUiIsMC43LDFdLCJTcGVlZCI6WyJOUiIsMywzXSwiQnJpZ2h0bmVzcyI6Ny4xMTUsIkZsaXBib29rTGF5b3V0IjpbIkUiLCJQYXJ0aWNsZUZsaXBib29rTGF5b3V0IiwiTm9uZSJdLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzE1MzkzMzI3NzYiLCJFbmFibGVkIjp0cnVlLCJBY2NlbGVyYXRpb24iOlsiViIsMCwwLDBdLCJSb3RTcGVlZCI6WyJOUiIsMCwwXSwiU2hhcGVQYXJ0aWFsIjoxLCJTaGFwZUluT3V0IjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZUluT3V0IiwiT3V0d2FyZCJdLCJMb2NrZWRUb1BhcnQiOnRydWUsIlJhdGUiOjIsIlJvdGF0aW9uIjpbIk5SIiwwLDBdLCJUcmFuc3BhcmVuY3kiOlsiTlMiLFswLDEsMF0sWzAuMDg4NCwxLDBdLFswLjE4ODI5LDAuNzQzNzUsMF0sWzAuMjYyOTIsMC41NSwwXSxbMC4zMzQxLDAuMzgxMjUsMF0sWzAuNDg3OTQsMC4wNjg3NSwwXSxbMC42NzYyMywwLjA3NSwwXSxbMC44MDAyMywwLjIsMF0sWzAuODk4OTcsMC40MTg3NSwwXSxbMC45NTc1MiwwLjYxMjUsMF0sWzEsMC45OTM3NSwwXV0sIk9yaWVudGF0aW9uIjpbIkUiLCJQYXJ0aWNsZU9yaWVudGF0aW9uIiwiRmFjaW5nQ2FtZXJhIl0sIlZlbG9jaXR5SW5oZXJpdGFuY2UiOjAsIkxpZ2h0RW1pc3Npb24iOjEsIkVtaXNzaW9uRGlyZWN0aW9uIjpbIkUiLCJOb3JtYWxJZCIsIlRvcCJdLCJTaGFwZSI6WyJFIiwiUGFydGljbGVFbWl0dGVyU2hhcGUiLCJCb3giXSwiU2l6ZSI6WyJOUyIsWzAsMC4xLDBdLFsxLDAsMF1dfX0seyJjIjoiUGFydGljbGVFbWl0dGVyIiwibiI6ImRvdCIsInAiOnsiV2luZEFmZmVjdHNEcmFnIjpmYWxzZSwiU2hhcGVTdHlsZSI6WyJFIiwiUGFydGljbGVFbWl0dGVyU2hhcGVTdHlsZSIsIlZvbHVtZSJdLCJTcXVhc2giOlsiTlMiLFswLDAsMF0sWzEsMCwwXV0sIkZsaXBib29rTW9kZSI6WyJFIiwiUGFydGljbGVGbGlwYm9va01vZGUiLCJMb29wIl0sIkNvbG9yIjpbIkNTIixbMCwxLDAuOTY4NjMsMF0sWzEsMSwwLjk2ODYzLDBdXSwiRHJhZyI6NSwiWk9mZnNldCI6MSwiVGltZVNjYWxlIjowLjM1LCJMaWdodEluZmx1ZW5jZSI6MCwiRmxpcGJvb2tGcmFtZXJhdGUiOlsiTlIiLDEsMV0sIkZsaXBib29rU3RhcnRSYW5kb20iOmZhbHNlLCJMaWZldGltZSI6WyJOUiIsMC43LDFdLCJTcGVlZCI6WyJOUiIsMywzXSwiQnJpZ2h0bmVzcyI6Ny4xMTUsIkZsaXBib29rTGF5b3V0IjpbIkUiLCJQYXJ0aWNsZUZsaXBib29rTGF5b3V0IiwiTm9uZSJdLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzE1MzkzMzI3NzYiLCJFbmFibGVkIjp0cnVlLCJBY2NlbGVyYXRpb24iOlsiViIsMCwwLDBdLCJSb3RTcGVlZCI6WyJOUiIsMCwwXSwiU2hhcGVQYXJ0aWFsIjoxLCJTaGFwZUluT3V0IjpbIkUiLCJQYXJ0aWNsZUVtaXR0ZXJTaGFwZUluT3V0IiwiT3V0d2FyZCJdLCJMb2NrZWRUb1BhcnQiOnRydWUsIlJhdGUiOjIsIlJvdGF0aW9uIjpbIk5SIiwwLDBdLCJUcmFuc3BhcmVuY3kiOlsiTlMiLFswLDEsMF0sWzAuMDg4NCwxLDBdLFswLjE4ODI5LDAuNzQzNzUsMF0sWzAuMjYyOTIsMC41NSwwXSxbMC4zMzQxLDAuMzgxMjUsMF0sWzAuNDg3OTQsMC4wNjg3NSwwXSxbMC42NzYyMywwLjA3NSwwXSxbMC44MDAyMywwLjIsMF0sWzAuODk4OTcsMC40MTg3NSwwXSxbMC45NTc1MiwwLjYxMjUsMF0sWzEsMC45OTM3NSwwXV0sIk9yaWVudGF0aW9uIjpbIkUiLCJQYXJ0aWNsZU9yaWVudGF0aW9uIiwiRmFjaW5nQ2FtZXJhIl0sIlZlbG9jaXR5SW5oZXJpdGFuY2UiOjAsIkxpZ2h0RW1pc3Npb24iOjEsIkVtaXNzaW9uRGlyZWN0aW9uIjpbIkUiLCJOb3JtYWxJZCIsIlRvcCJdLCJTaGFwZSI6WyJFIiwiUGFydGljbGVFbWl0dGVyU2hhcGUiLCJCb3giXSwiU2l6ZSI6WyJOUyIsWzAsMC4xLDBdLFsxLDAsMF1dfX0seyJjIjoiUGFydGljbGVFbWl0dGVyIiwibiI6InJhaW5ib3ciLCJwIjp7IldpbmRBZmZlY3RzRHJhZyI6ZmFsc2UsIlNoYXBlU3R5bGUiOlsiRSIsIlBhcnRpY2xlRW1pdHRlclNoYXBlU3R5bGUiLCJWb2x1bWUiXSwiU3F1YXNoIjpbIk5TIixbMCwxLjQyNSwwXSxbMC4wODIyOSwtMC4yMjUsMF0sWzAuMTMzNDIsMC4wMzc1LDBdLFswLjI0NTY0LC0wLjE4NzUsMF0sWzAuMzgxMDcsLTAuMDM3NSwwXSxbMSwwLDBdXSwiRmxpcGJvb2tNb2RlIjpbIkUiLCJQYXJ0aWNsZUZsaXBib29rTW9kZSIsIkxvb3AiXSwiQ29sb3IiOlsiQ1MiLFswLDEsMSwxXSxbMSwxLDEsMV1dLCJEcmFnIjoxLCJaT2Zmc2V0IjotMSwiVGltZVNjYWxlIjoxLCJMaWdodEluZmx1ZW5jZSI6MCwiRmxpcGJvb2tGcmFtZXJhdGUiOlsiTlIiLDE1LDMwXSwiRmxpcGJvb2tTdGFydFJhbmRvbSI6ZmFsc2UsIkxpZmV0aW1lIjpbIk5SIiwxLDJdLCJTcGVlZCI6WyJOUiIsMC4xLDAuMV0sIkJyaWdodG5lc3MiOjIuOTcsIkZsaXBib29rTGF5b3V0IjpbIkUiLCJQYXJ0aWNsZUZsaXBib29rTGF5b3V0IiwiR3JpZDh4OCJdLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzEyNzU1MjY3NTA3MzU1NSIsIkVuYWJsZWQiOnRydWUsIkFjY2VsZXJhdGlvbiI6WyJWIiwwLDAsMF0sIlJvdFNwZWVkIjpbIk5SIiwtMTAsMTBdLCJTaGFwZVBhcnRpYWwiOjEsIlNoYXBlSW5PdXQiOlsiRSIsIlBhcnRpY2xlRW1pdHRlclNoYXBlSW5PdXQiLCJPdXR3YXJkIl0sIkxvY2tlZFRvUGFydCI6dHJ1ZSwiUmF0ZSI6NywiUm90YXRpb24iOlsiTlIiLC0zNjAsMzYwXSwiVHJhbnNwYXJlbmN5IjpbIk5TIixbMCwxLDBdLFswLjA5NzI2LDAuNzQzNzUsMF0sWzAuMjI1NCwwLjQsMF0sWzAuMzg3NzgsMC4xODc1LDBdLFswLjYyNDY5LDAuNTA2MjUsMF0sWzAuNzU5MzUsMC43MzEyNSwwXSxbMC45MTAyMiwxLDBdLFsxLDEsMF1dLCJPcmllbnRhdGlvbiI6WyJFIiwiUGFydGljbGVPcmllbnRhdGlvbiIsIkZhY2luZ0NhbWVyYSJdLCJWZWxvY2l0eUluaGVyaXRhbmNlIjowLCJMaWdodEVtaXNzaW9uIjoxLCJFbWlzc2lvbkRpcmVjdGlvbiI6WyJFIiwiTm9ybWFsSWQiLCJUb3AiXSwiU2hhcGUiOlsiRSIsIlBhcnRpY2xlRW1pdHRlclNoYXBlIiwiQm94Il0sIlNpemUiOlsiTlMiLFswLDAuNTYyNSwwXSxbMSwwLjg3NSwwXV19fV19LCJnIjpbMCwtMS4xOTk4MSwtMC4wMzc5NCwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiUm9ib3RfS18yMDI0Ijp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJSb2JvdCIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTY5NTk3NzgxODgiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTAxOTk3IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzE2ODMzNTUxOTA4In19XX0sImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkwMTk5NyIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xNjgzMzU1MTkwOCJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJXcmFpdGhfS18yMDIyIjp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJXcmFpdGgiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTExMjU0MTE4Mzk5Iiwic3JjIjoib2xkIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJSZWZsZWN0YW5jZSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddLCJUcmFuc3BhcmVuY3kiOjB9LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xMTIxNTQ0OTc1NyIsIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXX19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdfSwiRGVlcFNlYSI6eyJ0IjoiS25pZmUiLCJyIjoiUmFyZSIsIm5tIjoiRGVlcCBTZWEiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTQ2NTk2MzQwNzIiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly85NTc3MjY1NTgiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTQ2NTk1NzEyNDcifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly85NTc3MjY1NTgiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTQ2NTk1NzEyNDcifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiVHJlYXRDaHJvbWEiOnsidCI6Ikd1biIsInIiOiJHb2RseSIsIm5tIjoiQ2hyb21hIFRyZWF0IiwiaW1nIjoicmJ4YXNzZXRpZDovLzk4NDQ5NDg5MTc1MjY0Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC41NTM1MiwxLjU3MjA4LDIuMzgzODRdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC4wNTM4NCwwLjA1Mzg0LDAuMDUzODRdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTM1NzkwNDgwODE3NzcyIiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzg2NjQ5MjM2NDY0NDU2In19LHsiYyI6IkRlY2FsIiwibiI6IkNocm9tYSIsInAiOnsiVHJhbnNwYXJlbmN5IjowLCJDb2xvcjMiOlsiQyIsMCwwLjY3MDM1LDFdLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIkxlZnQiXSwiWkluZGV4IjoxLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzcxMjYwODE1Nzg5MTEzIn0sInQiOlsiQ2hyb21hRGVjYWwiXX1dfSwiYTEiOlswLC0wLjIsMC4wODk5MSwxLDAsMCwwLDAuNjQyNzYsMC43NjYwNiwwLC0wLjc2NjA2LDAuNjQyNzZdLCJjaCI6dHJ1ZSwiZyI6WzAsLTAuMjE3NjgsMC41MTA4MSwxLDAsMCwwLDEsMCwwLDAsMV19LCJTd2lybHlHdW5DaHJvbWEiOnsidCI6Ikd1biIsInIiOiJHb2RseSIsIm5tIjoiQ2hyb21hIFN3aXJseSBHdW4iLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTgzMTE0NTMzOTYiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQ2OSwyLjUzOSwxLjE1MV19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly84MzEwOTExMzM5IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD04MzIwMjQ5MDczIn19LHsiYyI6IkRlY2FsIiwibiI6IkNocm9tYSIsInAiOnsiVHJhbnNwYXJlbmN5IjowLCJDb2xvcjMiOlsiQyIsMSwwLDAuNzc3MjRdLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIlJpZ2h0Il0sIlpJbmRleCI6MiwiVGV4dHVyZSI6InJieGFzc2V0aWQ6Ly84MzIwMjYwMDkyIn0sInQiOlsiQ2hyb21hRGVjYWwiXX1dfSwiY2giOnRydWUsImciOlswLjAsMC43NTY4LDAuMjgzNywxLjAsMC4wLDAuMCwwLjAsMC4wLDEuMCwwLjAsLTEuMCwwLjBdfSwiRWxkZXJ3b29kS25pZmUiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJFbGRlcndvb2QgQmxhZGUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTExMjU0ODc5NjMxIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzExMjM4MTc2NzU3IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTEyMzgxNjYwMTMiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjI3NTczLDMuNTMxMjYsMS4wNDEwMl19fSwiaCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTEyMzgxNzY3NTciLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xMTIzODE2NjAxMyIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMjc1NzMsMy41MzEyNiwxLjA0MTAyXX19LCJnIjpbMCwtMS40LDAsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIkFtZXJpY2FTd29yZCI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6Ik9sZCBHbG9yeSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9NDQ2MDQ3NzQyIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjI1LDAuNiwzLjA1XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuNiwwLjYsMC42XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0yNjIwMjc0NDkiLCJUZXh0dXJlSWQiOiJodHRwczovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD00NDU4MDU5MzQifX1dfSwiYTEiOlswLjAxNzczLDAuMDgwNzMsLTAuMTI0NzksMC45OTkxOCwwLjAwNzcyLDAuMDM5ODYsLTAuMDQwMzgsMC4wODY3MiwwLjk5NTQxLDAuMDA0MjMsLTAuOTk2MiwwLjA4Njk2XSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMjUsMC42LDMuMDVdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC42LDAuNiwwLjZdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTI2MjAyNzQ0OSIsIlRleHR1cmVJZCI6Imh0dHBzOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTQ0NTgwNTkzNCJ9fSx7ImMiOiJQYXJ0IiwibiI6IkVmZmVjdEZ1bGwiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MSwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMjUsMywwLjY1XX0sInIiOlswLDAsMCwxLDAsMCwwLDAsMSwwLC0xLDBdfSx7ImMiOiJQYXJ0IiwibiI6IkVmZmVjdEhhbGYiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MSwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMjUsMS44LDAuNjVdfSwiciI6WzAsMCwwLjYwMDEsMSwwLDAsMCwwLDEsMCwtMSwwXX0seyJjIjoiUGFydCIsIm4iOiJFZmZlY3RDZW50ZXIiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MSwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMjUsMC4yLDAuNF19LCJyIjpbLTAuMDAwMTIsMC4wNzUyLDAuNDAwMzksMSwwLDAsMCwwLDEsMCwtMSwwXX1dfSwiZyI6WzAuMDU0ODIsMC4xNzk1NiwxLjI0NTk0LDEsMCwwLDAsMCwxLDAsLTEsMF0sInNvdW5kcyI6W3sibiI6IlVuc2hlYXRoIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLjI1LCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMjIyMjI1IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX0seyJuIjoiU2xhc2giLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEuNjksIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIyMjIyMTYiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fSx7Im4iOiJFeHBsb3Npb24iLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIyMjE5ODQiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fSx7Im4iOiJL",
    "aWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIkljZWJsYXN0ZXIiOnsidCI6Ikd1biIsInIiOiJHb2RseSIsIm5tIjoiSWNlYmxhc3RlciIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9NjEyMTU3OTQ2NCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vNjEyMDU2Mzk0OCIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzYxMjU4Mjg1NjciLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40NDMyLDEuOTI5OTgsMS4wMjM4MV19LCJrIjpbeyJjIjoiQXR0YWNobWVudCIsIm4iOiJVcCIsInAiOnsiVmlzaWJsZSI6ZmFsc2UsIkNGcmFtZSI6WyJGIiwwLDAsMSwxLDAsMCwwLDEsMCwwLDAsMV19fSx7ImMiOiJBdHRhY2htZW50IiwibiI6IkZvcndhcmQiLCJwIjp7IlZpc2libGUiOmZhbHNlLCJDRnJhbWUiOlsiRiIsMCwxLDAsMSwwLDAsMCwxLDAsMCwwLDFdfX1dfSwiZyI6WzAuMCwtMC41OTc0LC0wLjI3NjUsMS4wLDAuMCwwLjAsMC4wLDAuMCwtMS4wLDAuMCwxLjAsMC4wXX0sIk51a2VfR18yMDIzIjp7InQiOiJHdW4iLCJyIjoiUmFyZSIsIm5tIjoiTnVrZSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTI5NjUzMzU5MzEiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJSZWZsZWN0YW5jZSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiU2l6ZSI6WyJWIiwwLjIsMS44MywxLjAzXSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDEzOTIiLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwxLjUsMS41LDEuNV0sIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xMjkzNjgyNDAwOCIsIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXX19XX0sImciOlswLC0wLjcsLTAuMywxLDAsMCwwLDAsLTEsMCwxLDBdfSwiVHJhdmVsZXJBeGUiOnsidCI6IktuaWZlIiwiciI6IkFuY2llbnQiLCJubSI6IlRyYXZlbGVyJ3MgQXhlIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0xNTA3MDg3MDI3MSIsInNyYyI6ImZ1bGwiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IkNhc3RTaGFkb3ciOnRydWUsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJCcmljayJdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTUwNTczNDE2MzgiLCJSZWZsZWN0YW5jZSI6MCwiU2l6ZSI6WyJWIiwwLjYwNDQxLDMuNDA2LDIuMTg3MzZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTUwNTc0NjA3MjUiLCJUcmFuc3BhcmVuY3kiOjB9fSwiZyI6WzAuMCwtMS4yNTMsMC4yODkxLDEsMCwwLDAsMSwwLDAsMCwxXX0sIlNwZWFybWludF9LXzIwMjUiOnsidCI6IktuaWZlIiwiciI6IlJhcmUiLCJubSI6IlNwZWFybWludCIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD05ODUwNjQ1NjY0OTU1MiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MDE5OTciLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vNzMzNzI1NTY3MTE2ODcifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTAxOTk3IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzczMzcyNTU2NzExNjg3In19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIkNhbmVfR18yMDE4Ijp7InQiOiJHdW4iLCJyIjoiUmFyZSIsIm5tIjoiQ2FuZSAyMDE4IiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0yNjY5Nzg1NTQ2Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbW9vdGhQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yLDEuODMsMS4wM119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLjUsMS41LDEuNV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDEzOTIiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMjY2OTYyMTcxNCJ9fV19LCJnIjpbMCwtMC43LC0wLjMsMSwwLDAsMCwwLC0xLDAsMSwwXX0sIlNoYXJrQ2hyb21hIjp7InQiOiJHdW4iLCJyIjoiR29kbHkiLCJubSI6IkNocm9tYSBTaGFyayIsImltZyI6InJieGFzc2V0aWQ6Ly8zMTg3NDIxODU2Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yLDEuMDMsMS44M119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjMsMC40MywwLjRdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTExODI2OTc4MyIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8zMTcxMjE0ODM4In19LHsiYyI6IkRlY2FsIiwibiI6IkNocm9tYSIsInAiOnsiVHJhbnNwYXJlbmN5IjowLCJDb2xvcjMiOlsiQyIsMSwwLDAuNDk4MjhdLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIkJhY2siXSwiWkluZGV4IjoxLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzMxNzEyMTQ5NjkifSwidCI6WyJDaHJvbWFEZWNhbCJdfV19LCJhMSI6WzAuMTUsLTAuMjQzNTYsMC4yMzA2MSwxLDAsMCwwLDAsMSwwLC0xLDBdLCJjaCI6dHJ1ZSwiZyI6WzAuMCwtMC40MjYyLDAuNTQ0LDEuMCwwLjAsMC4wLDAuMCwxLjAsMC4wLDAuMCwwLjAsMS4wXX0sIkRhcmtzd29yZCI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkRhcmtzd29yZCIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTUwODAyNjcwNzAiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTUwMjA4OTkyMTgiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xNTAyMDg5OTA2NiIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjE2NzIsMy40OCwwLjg2MTldfX0sImgiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzE1MDIwODk5MjE4IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTUwMjA4OTkwNjYiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4xNjcyLDMuNDgsMC44NjE5XX19LCJnIjpbMCwtMS4xODIyOSwtMC4wMzc3NCwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiR29sZGVuR3VuIjp7InQiOiJHdW4iLCJyIjoiQ2xhc3NpYyIsIm5tIjoiR29sZGVuIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDc4MzUzNTciLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4xMDU4OCwwLjE2NDcxLDAuMjA3ODRdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMS40LDAuOF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDBdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLjUsMS41LDEuNV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MjUyOTg0OTYiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEzNDYzMjcyMyJ9fV19LCJnIjpbMCwtMC42NSwtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJab21iaWVCYXQiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJCYXQiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTExMjI5ODE0MzU3Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzExMTkyMDkwNTE1IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTExODI3OTY0MDMiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjc4MTk1LDMuNzAzMDYsMC43ODM3M119fSwiaCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTExOTIwOTA1MTUiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xMTE4Mjc5NjQwMyIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNzgxOTUsMy43MDMwNiwwLjc4MzczXX19LCJnIjpbMCwtMS4zNSwtMC4wNSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiQXVyb3JhX0dfMjAyMSI6eyJ0IjoiR3VuIiwiciI6IkxlZ2VuZGFyeSIsIm5tIjoiQXVyb3JhIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD04MzA0NzY2MTY1Iiwic3JjIjoib2xkIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJDb2xvciI6WyJDIiwwLjEwNTg4LDAuMTY0NzEsMC4yMDc4NF0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiUmVmbGVjdGFuY2UiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC4yLDEuMTgsMS4zNV0sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMS41LDEuNSwxLjVdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vODI3NTAzMzQ1NSIsIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXX19XX0sImciOlswLC0wLjcsLTAuMywxLDAsMCwwLDAsLTEsMCwxLDBdfSwiU3dpcmx5QmxhZGUiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJTd2lybHkgQmxhZGUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTgzMDQ4MDU2OTMiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vODMwMjk2NTY4MSIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzgzMDI5NjQwOTAiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40NjkwOCwzLjM0NzA0LDAuODU1NzldfX0sImciOlswLC0xLjM3ODg0LC0wLjEyODI4LDEsMCwwLDAsMSwwLDAsMCwxXX0sIkZ1c2lvbiI6eyJ0IjoiS25pZmUiLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJGdXNpb24iLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTM2NTU2OTY4NiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTM2NTU2NjM5OSJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXX0sIkNhbmR5U3dpcmxfS18yMDE5Ijp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJDYW5keSBTd2lybCIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9NDUzNDg2MDIyNiIsInNyYyI6Im9sZCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkRpYW1vbmRQbGF0ZSJdLCJSZWZsZWN0YW5jZSI6MC4wMSwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddLCJUcmFuc3BhcmVuY3kiOjB9LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiTWVzaElkIjoicmJ4YXNzZXRpZDovLzk1NzcyNjU1OCIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzQ1MzQ4Mjk0NDkiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXX0sIkljZXdpbmciOnsidCI6IktuaWZlIiwiciI6IkFuY2llbnQiLCJubSI6IkljZXdpbmciLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTI2Njk5OTcxOTYiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDAwMDMsNC4wNSwxLjhdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC4wODUsMC4wODUsMC4wODVdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMzE4MzQ0OTc4MCIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8yMjc5NTg4MzY5In19XX0sImExIjpbMC4wMDMxLC0wLjAwOTUyLDAuMjA1OTEsLTAuOTk5NzYsMC4wMTY3NCwwLjAxMzg2LDAuMDIwMzcsMC45NDQyLDAuMzI4NzUsLTAuMDA3NTksMC4zMjg5NiwtMC45NDQzMV0sImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQwMDAzLDQuMDUsMS44XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuMDg1LDAuMDg1LDAuMDg1XSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzMxODM0NDk3ODAiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMjI3OTU4ODM2OSJ9fV19LCJnIjpbMC4wOTYyOSwtMC42NTYzMSwwLjE4MDk2LDAuOTk5NTIsLTAuMDA0MzQsLTAuMDMwNzgsLTAuMDA2MDUsMC45NDQxMSwtMC4zMjk1NywwLjAzMDQ5LDAuMzI5NTksMC45NDM2M10sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiS3Jha2VuX0tfMjAyNCI6eyJ0IjoiS25pZmUiLCJyIjoiUmFyZSIsIm5tIjoiS3Jha2VuIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0xMTYwNTkwNDU4MzAyMDUiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuNCwzLDAuN10sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMTI2NTc0NzA2NTU2MjkiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXX0sIkZyb3N0ZmxhbWVfS18yMDI0Ijp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJGcm9zdGZsYW1lIiwiaW1nIjoicmJ4dGh1bWI6Ly90eXBlPUFzc2V0Jnc9MTUwJmg9MTUwJmlkPTEwNDk4ODIxODQ3NzU1MSIsInNyYyI6Im9sZCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiUmVmbGVjdGFuY2UiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC40LDMsMC43XSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTAxOTk3IiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTIxMDE5MDk2NDU3ODAzIiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV19LCJWYW1waXJlX0dfMjAyMiI6eyJ0IjoiR3VuIiwiciI6IkxlZ2VuZGFyeSIsIm5tIjoiVmFtcGlyZSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTEyNTU1MDM1ODMiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNtb290aFBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIsMS44MywxLjAzXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEuNSwxLjUsMS41XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD03OTQwMTM5MiIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xMTIyODgwODMxMiJ9fV19LCJnIjpbMCwtMC43LC0wLjMsMSwwLDAsMCwwLC0xLDAsMSwwXX0sIkF1cm9yYV9LXzIwMjEiOnsidCI6IktuaWZlIiwiciI6IkxlZ2VuZGFyeSIsIm5tIjoiQXVyb3JhIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD04MzA0NzUwODc3Iiwic3JjIjoib2xkIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiRGlhbW9uZFBsYXRlIl0sIlJlZmxlY3RhbmNlIjowLjAxLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuNCwzLDAuN10sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzgyNzUwMzYzNDYiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXX0sIk5pa0tuaWZlIjp7InQiOiJLbmlmZSIsInIiOiJBbmNpZW50Iiwibm0iOiJOaWsncyBTY3l0aGUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTI1MzMzNTA4MTMiLCJzcmMiOiJmdWxsIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IkNhc3RTaGFkb3ciOnRydWUsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiRGlhbW9uZFBsYXRlIl0sIlJlZmxlY3RhbmNlIjowLjAxLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuNCwzLDAuOF0sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTMwNTgyNjI3MiIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzI1MzMzNDU0MTIiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fV19LCJnIjpbMCwtMC44NTE1NywwLjMxMDQsMSwwLDAsMCwxLDAsMCwwLDFdfSwiRG9yaXRvcyI6eyJ0IjoiS25pZmUiLCJyIjoiUmFyZSIsIm5tIjoiUHVycGxlIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD00NzM2MjY3NDAiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzQ3MzYyMTMxMCJ9fV19LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vNDczNjIxMzEwIn19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIkljZWJyZWFrZXIiOnsidCI6IktuaWZlIiwiciI6IkFuY2llbnQiLCJubSI6IkljZWJyZWFrZXIiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTYxMjE1NzI3MjMiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vNjEyNDE3MzgyMSIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzYxMjQxNzM2MTQiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40MTA2MiwzLjA3NDI5LDEuOTU1MzldfX0sImgiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzYxMjQxNzM4MjEiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82MTI0MTczNjE0IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJCcmljayJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDEwNjIsMy4wNzQyOSwxLjk1NTM5XX19LCJnIjpbMCwtMC45NSwwLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJHZW1zdG9uZSI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkdlbXN0b25lIiwiaW1nIjoicmJ4YXNzZXRpZDovLzMxODM2NTc3NDgiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLjE1LDAuOF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwyNSwyNSwyNV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xNjI2NzE0MTYxIiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzMxODM1Nzk2NzcifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLjE1LDAuOF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwyNSwyNSwyNV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xNjI2NzE0MTYxIiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzMxODM1Nzk2NzcifX1dfSwiZyI6WzAuMDE3NzQsLTEuMjE3MzksMC4wNywxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiUGFsbXNfR18yMDI0Ijp7InQiOiJHdW4iLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJQYWxtcyIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTgzMjIxOTI4MTciLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNtb290aFBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIsMS44MywxLjAzXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEuNSwxLjUsMS41XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD03OTQwMTM5MiIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xODMyMTk3MTEwNiJ9fV19LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbW9vdGhQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yLDEuODMsMS4wM119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLjUsMS41LDEuNV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDEzOTIiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTgzMjE5NzExMDYifX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF0sInNvdW5kcyI6W3sibiI6Ikd1bnNob3QiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MC43LCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMDIwOTgwMyIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19LHsibiI6IlJlbG9hZCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoicmJ4YXNzZXRpZDovLzQ3NTM0MTQxOTkiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJUdXJrZXkyMDIzIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiVHVya2V5IiwiaW1nIjoicmJ4YXNzZXRpZDovLzE1NDEzMTYyMzE5Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwxLjA5OSwyLjgxMiwxLjA3Ml19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjA1NiwwLjA1NiwwLjA1Nl0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xNTMyMDU1NzQ4MSIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xNTMyMDU1ODI3MiJ9fSx7ImMiOiJQYXJ0IiwibiI6IkJpdGVMb2FkIiwicCI6eyJS",
    "ZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAuOTk5LCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMS4wOTksMi44MTIsMS4wNzJdfSwiciI6WzAsMCwwLDEsMCwwLDAsMSwwLDAsMCwxXSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC4wNTYsMC4wNTYsMC4wNTZdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTU0MTQ5MDQwNDAiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTU0MTQ5MDU0MDcifX1dfV19fSwiVHJlZV9HXzIwMjIiOnsidCI6Ikd1biIsInIiOiJSYXJlIiwibm0iOiJUcmVlIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0xMTgzNDQ0MTMyMSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMS41LDEuNSwxLjVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzExODEwNjg0NTc2In19XX0sImciOlswLC0wLjcsLTAuMywxLDAsMCwwLDAsLTEsMCwxLDBdfSwiQmx1ZVNlZXIiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJCbHVlIFNlZXIiLCJpbWciOiJyYnhhc3NldGlkOi8vMzE4NDEzOTk5NiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC41LDMuMSwxXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuNywwLjkxLDFdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQ/aWQ9MTU2MDkyMjM4IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzMxODQwNjI5NzcifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNSwzLjEsMV19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjcsMC45MSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0P2lkPTE1NjA5MjIzOCIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8zMTg0MDYyOTc3In19XX0sImciOlswLjA2MSwtMSwwLjIsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIkJhdWJsZUNocm9tYSI6eyJ0IjoiR3VuIiwiciI6IkdvZGx5Iiwibm0iOiJDaHJvbWEgQmF1YmxlIiwiaW1nIjoicmJ4dGh1bWI6Ly90eXBlPUFzc2V0Jnc9MTUwJmg9MTUwJmlkPTEzNzkzODczMTkwMjY4NSIsInNyYyI6ImZ1bGwiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IkNhc3RTaGFkb3ciOnRydWUsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJSZWZsZWN0YW5jZSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiU2l6ZSI6WyJWIiwwLjQ4NDE3LDEuMzc1MTEsMi4wODUxNl0sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTA3ODEzMTE4ODk4NzY5IiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMC4wNDcxLDAuMDQ3MSwwLjA0NzFdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTM3MDEyMjAxOTA4OTQxIiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX0seyJjIjoiRGVjYWwiLCJuIjoiQ2hyb21hIiwicCI6eyJDb2xvcjMiOlsiQyIsMSwwLDBdLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIkxlZnQiXSwiVGV4dHVyZSI6InJieGFzc2V0aWQ6Ly8xMjkzOTE4ODQ5NTY0MzMiLCJUcmFuc3BhcmVuY3kiOjAsIlpJbmRleCI6MX19XX0sImExIjpbMCwtMC4yMzg2MiwwLjEwNzI3LDEsMCwwLDAsMC42NDI3NiwwLjc2NjA3LDAsLTAuNzY2MDcsMC42NDI3Nl0sImNoIjp0cnVlLCJnIjpbMC4wLC0wLjM5MzEsMC43ODcsMS4wLDAuMCwwLjAsMC4wLDEuMCwwLjAsMC4wLDAuMCwxLjBdfSwiVG94aWNHIjp7InQiOiJHdW4iLCJyIjoiUmFyZSIsIm5tIjoiVG94aWMiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTI1MTM3NDI1MTkiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJSZWZsZWN0YW5jZSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiU2l6ZSI6WyJWIiwwLjIsMS44MywxLjAzXSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDEzOTIiLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwxLjYsMS42LDEuNl0sIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly85MzA5MjcwNzkyIiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJHaW5nZXJicmVhZDIwMTciOnsidCI6IktuaWZlIiwiciI6IlJhcmUiLCJubSI6IkdpbmdlcmJyZWFkIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0xMjY4NzA1NTI3Iiwic3JjIjoib2xkIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiRGlhbW9uZFBsYXRlIl0sIlJlZmxlY3RhbmNlIjowLjAxLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuNCwzLDAuN10sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0yMTI0NzIxODMyIiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV19LCJBcmN0aWNfR18yMDIyIjp7InQiOiJHdW4iLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJBcmN0aWMiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTExODM0NDQzNzgzIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbW9vdGhQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yLDEuODMsMS4wM119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLjUsMS41LDEuNV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDEzOTIiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTE4MTAxNTI1MTgifX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJFZ2dibGFkZSI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkVnZ2JsYWRlIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD02NjA3NTEyMzU5Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiVGV4dHVyZUlEIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD02NTk2ODI0Mzk2IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjU5NjgzNDc2MiIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjcyMTM2LDMuNDMxODksMC45MTE5NV19fSwiaCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUZXh0dXJlSUQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTY1OTY4MjQzOTYiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NTk2ODM0NzYyIiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJCcmljayJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNzIxMzYsMy40MzE4OSwwLjkxMTk1XX19LCJnIjpbMCwtMS40NSwtMC4wNSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiR2hhc3RseV9HXzIwMjMiOnsidCI6Ikd1biIsInIiOiJSYXJlIiwibm0iOiJHaGFzdGx5IiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0xNTA5MTM0MjU2NCIsInNyYyI6Im9sZCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbW9vdGhQbGFzdGljIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdLCJUcmFuc3BhcmVuY3kiOjB9LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD03OTQwMTM5MiIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEuNiwxLjYsMS42XSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzE1MDQ1NzE2NzA4IiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJTcGVjdHJlMjAyMiI6eyJ0IjoiR3VuIiwiciI6IkdvZGx5Iiwibm0iOiJTcGVjdHJlIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0xMTIyOTc3OTkzMiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTExNjU3MTUxMjAiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xMTE2NTUzNjI5NCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMzMyNTcsMC45NzYxNCwyLjU5ODE0XX19LCJnIjpbMC4wLC0wLjMyNSwxLjAyMzEsMS4wLDAuMCwwLjAsMC4wLDEuMCwwLjAsMC4wLDAuMCwxLjBdfSwiU2FuZHMiOnsidCI6Ikd1biIsInIiOiJHb2RseSIsIm5tIjoiU2FuZHMiLCJpbWciOiJyYnh0aHVtYjovL3R5cGU9QXNzZXQmdz0xNTAmaD0xNTAmaWQ9MTE5MjEzMDU4NDEyNDUyIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly8xMzg3MjA1OTA5NzYzNjQiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xMDQ2NTgyODMwMjc0MjgiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQwOTkzLDEuMzY2MzIsMS45MDg1OF19fSwiYTEiOlswLDAsMC4wODk5MSwxLDAsMCwwLDAuNjQyNzYsMC43NjYwNiwwLC0wLjc2NjA2LDAuNjQyNzZdLCJnIjpbMC4wLC0wLjM1MDcsMC41NTQyLDEuMCwwLjAsMC4wLDAuMCwxLjAsMC4wLDAuMCwwLjAsMS4wXX0sIlRyYXZlbGVyR3VuQ2hyb21hIjp7InQiOiJHdW4iLCJyIjoiR29kbHkiLCJubSI6IkNocm9tYSBUcmF2ZWxlcidzIEd1biIsImltZyI6InJieGFzc2V0aWQ6Ly8xNTA5NzkyMDE0OSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDgyLDEuMjYzLDIuNDU1XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuMDQ5OSwwLjA0OTksMC4wNDk5XSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzE1MDkwODE0Mzk2IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzE1MDkwODE0NjcyIn19LHsiYyI6IkRlY2FsIiwibiI6IkNocm9tYSIsInAiOnsiVHJhbnNwYXJlbmN5IjowLCJDb2xvcjMiOlsiQyIsMSwwLDAuMTc3MzZdLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIlJpZ2h0Il0sIlpJbmRleCI6MSwiVGV4dHVyZSI6InJieGFzc2V0aWQ6Ly8xNTA5Nzg4NDc5NyJ9LCJ0IjpbIkNocm9tYURlY2FsIl19XX0sImNoIjp0cnVlLCJnIjpbMC4wLC0wLjM5NTksMC44NTE2LDEuMCwwLjAsMC4wLDAuMCwxLjAsMC4wLDAuMCwwLjAsMS4wXX0sIlJheWd1bkNocm9tYSI6eyJ0IjoiR3VuIiwiciI6IkdvZGx5Iiwibm0iOiJDaHJvbWEgUmF5Z3VuIiwiaW1nIjoicmJ4dGh1bWI6Ly90eXBlPUFzc2V0Jnc9MTUwJmg9MTUwJmlkPTgzMjU5NjM0MDcyMjYwIiwic3JjIjoiZnVsbCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiQ2FzdFNoYWRvdyI6dHJ1ZSwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJHbGFzcyJdLCJSZWZsZWN0YW5jZSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiU2l6ZSI6WyJWIiwwLjY5LDEuNjQzLDIuMzU1XSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xMTU0NDcyMjA5NTI5MjYiLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwwLjA0NzIsMC4wNDcyLDAuMDQ3Ml0sIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xMjc4ODE0Mzc2ODUyNDMiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fSx7ImMiOiJEZWNhbCIsIm4iOiJDaHJvbWEiLCJwIjp7IkNvbG9yMyI6WyJDIiwxLDAuMDM5MjIsMF0sIkZhY2UiOlsiRSIsIk5vcm1hbElkIiwiTGVmdCJdLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzczMjMxOTUwNTMyMjE2IiwiVHJhbnNwYXJlbmN5IjowLCJaSW5kZXgiOjB9fSx7ImMiOiJCZWFtIiwibiI6IkN1c3RvbUJlYW0iLCJwIjp7IkNvbG9yIjpbIkNTIixbMCwxLDAsMC4wMTU2OV0sWzAuMTgzMzksMC42NjY2NywwLDAuNjExNzZdLFswLjM5MSwwLDAsMC43NzI1NV0sWzAuNjE5MzgsMCwxLDAuOTY4NjNdLFswLjgwNDUsMCwwLjY1MDk4LDAuMDQzMTRdLFsxLDEsMC45MzMzMywwXV0sIkN1cnZlU2l6ZTAiOjAsIkN1cnZlU2l6ZTEiOjAsIkVuYWJsZWQiOnRydWUsIkZhY2VDYW1lcmEiOmZhbHNlLCJMaWdodEVtaXNzaW9uIjowLjUsIkxpZ2h0SW5mbHVlbmNlIjowLCJTZWdtZW50cyI6MTAsIlRleHR1cmUiOiIiLCJUZXh0dXJlTGVuZ3RoIjoxLCJUZXh0dXJlTW9kZSI6WyJFIiwiVGV4dHVyZU1vZGUiLCJTdHJldGNoIl0sIlRleHR1cmVTcGVlZCI6MSwiVHJhbnNwYXJlbmN5IjpbIk5TIixbMCwwLjUsMF0sWzEsMC41LDBdXSwiV2lkdGgwIjowLjIsIldpZHRoMSI6MC4yLCJaT2Zmc2V0IjowfX1dfSwiYTEiOlswLC0wLjIwMDA0LDAuMDg5OTEsMSwwLDAsMCwwLjY0Mjc2LDAuNzY2MDcsMCwtMC43NjYwNywwLjY0Mjc2XSwiY2giOnRydWUsImciOlswLjAsLTAuNDcxMywwLjY5ODMsMS4wLDAuMCwwLjAsMC4wLDEuMCwwLjAsMC4wLDAuMCwxLjBdfSwiUGllcl9LXzIwMjYiOnsidCI6IktuaWZlIiwiciI6IlJhcmUiLCJubSI6IlBpZXIiLCJpbWciOiJyYnh0aHVtYjovL3R5cGU9QXNzZXQmdz0xNTAmaD0xNTAmaWQ9MTI3NTcwNzczMTIzNjcwIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkwMTk5NyIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xMzM5MTI1MTUxMTk2NTQifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTAxOTk3IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzEzMzkxMjUxNTExOTY1NCJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJTd2lybF9LXzIwMjEiOnsidCI6IktuaWZlIiwiciI6IlJhcmUiLCJubSI6IlN3aXJsIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD04MzA0NzU3MTEwIiwic3JjIjoib2xkIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiRGlhbW9uZFBsYXRlIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuNCwzLDAuN10sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzgyOTQwMTU0MTMiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXX0sIkd1bjEiOnsidCI6Ikd1biIsInIiOiJDbGFzc2ljIiwibm0iOiJDb3dib3kiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0NDI5MDc2OSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjEwNTg4LDAuMTY0NzEsMC4yMDc4NF0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwxLjQsMC44XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEuNSwxLjUsMS41XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD03OTQwMTM5MiIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDE1MDAifX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJOaWdodGZpcmUiOnsidCI6Ikd1biIsInIiOiJSYXJlIiwibm0iOiJOaWdodGZpcmUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTQ2NTk2MjY5NjYiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNtb290aFBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIsMS44MywxLjAzXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEuNSwxLjUsMS41XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD03OTQwMTM5MiIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9NDY1OTU3NzY2NSJ9fV19LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbW9vdGhQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yLDEuODMsMS4wM119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLjUsMS41LDEuNV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDEzOTIiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTQ2NTk1Nzc2NjUifX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF0sInNvdW5kcyI6W3sibiI6Ikd1bnNob3QiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MC43LCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMDIwOTgwMyIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19LHsibiI6IlJlbG9hZCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoicmJ4YXNzZXRpZDovLzQ3NTM0MTQxOTkiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJEZWF0aHNoYXJkIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiRGVhdGhzaGFyZCIsImltZyI6InJieGFzc2V0aWQ6Ly8zMTc1MDE3NzE3Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4zODgyNCwwLjM3MjU1LDAuMzg0MzFdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkNvbmNyZXRlIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC41NSwyLjM5LDAuMl19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjc1LDAuNzUsMC43NV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9NjIyNzU5NjIiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE5MjU2NzM2MCJ9fV19LCJhMSI6WzAsMCwwLC0wLjA0NDYsLTAuMDAwMzEsLTAuOTk5LDAuMDM1NDksMC45OTkzNywtMC4wMDE4OSwwLjk5ODM3LC0wLjAzNTUzLC0wLjA0NDU2XSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjM4ODI0LDAuMzcyNTUsMC4zODQzMV0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQ29uY3JldGUiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjU1LDIuMzksMC4yXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuNzUsMC43NSwwLjc1XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD02MjI3NTk2MiIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTkyNTY3MzYwIn19XX0sImciOlswLC0xLDAsMCwwLC0xLDAsMSwwLDEsMCwwXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJHYWxheHkiOnsidCI6IktuaWZlIiwiciI6IlJhcmUiLCJubSI6IkdhbGF4eSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTkyNDgwOTQxIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTkyMzY3MDEyIn19XX0sImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTkyMzY3MDEyIn19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIldyYWl0aF9HXzIwMjIiOnsidCI6Ikd1biIsInIiOiJSYXJlIiwibm0iOiJXcmFpdGgiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTExMjU1NTA0NDYyIiwic3JjIjoib2xkIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNtb290aFBsYXN0aWMiXSwiUmVmbGVjdGFuY2UiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC4yLDEuODMsMS4wM10sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMS42LDEuNiwxLjZdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTEyMjY4NTg2OTYiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fV19LCJnIjpbMCwtMC43LC0wLjMsMSwwLDAsMCwwLC0xLDAsMSwwXX0sIlN3aXJseUF4ZSI6eyJ0IjoiS25pZmUiLCJyIjoiQW5jaWVudCIsIm5tIjoiU3dpcmx5IEF4ZSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9ODMwNDgwMTAwMCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly84MjkzNDY0MDcwIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vODI5MzQ2Mzg0NCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjUxMzQ2LDIuODk2NDgsMi42Nl19fSwiaCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vODI5MzQ2NDA3MCIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzgyOTM0NjM4NDQiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC41MTM0NiwyLjg5NjQ4LDIuNjZdfX0sImciOlswLC0xLjM3ODg0LC0wLjEyODI4LDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJUcmVlR3VuMjAyMyI6eyJ0IjoiR3VuIiwiciI6IkdvZGx5Iiwibm0iOiJFdmVyZ3VuIiwiaW1nIjoicmJ4YXNzZXRpZDovLzE1Njk0MzU3NzIxIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly8xNTQwODg0OTczMCIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzE1NDA4ODYzNjc2IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC44MzMzOSwxLjM4MzcyLDIuNTE5NV19LCJrIjpbeyJjIjoiTWVzaFBhcnQiLCJuIjoiTGlnaHRzIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC45NzI1NSwwLjg1MDk4LDAuNDI3NDVdLCJUZXh0dXJlSUQiOiIiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xNTQwODg2NDYyMiIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiTmVvbiJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNzI3MjYsMC44MzI5NCwxLjI2Nzg4XX0sInIiOlstMC4wODcwMSwwLjE5OTc0LC0wLjIxMzg0LDEsMCwwLDAsMSwwLDAsMCwxXX0seyJjIjoiTWVzaFBhcnQiLCJuIjoiTGlnaHRzIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC45NzI1NSwwLjg1MDk4LDAuNDI3NDVdLCJUZXh0dXJlSUQiOiIiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xNTQwODg2NDcxMiIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiTmVvbiJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNjQ2MTMsMC43NzY0LDEuMTAzNDFdfSwiciI6Wy0wLjA0OTUxLDAuMjAzNCwtMC4xNDE4OCwxLDAsMCwwLDEsMCwwLDAsMV19LHsiYyI6Ik1lc2hQYXJ0IiwibiI6IkxpZ2h0cyIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuOTcyNTUsMC44NTA5OCwwLjQyNzQ1XSwiVGV4dHVyZUlEIjoiIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTU0MDg4NjQ4MzMiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIk5lb24iXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjA1MjAzLDAuMDk4NzEsMC4wNjc3Ml19LCJyIjpbMC4wNjU3NSwwLjA5Nzc4LC0wLjg3OTg4LDEsMCwwLDAsMSwwLDAsMCwxXX0seyJjIjoiTWVzaFBhcnQiLCJuIjoiTGlnaHRzIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC45NzI1NSwwLjg1MDk4LDAuNDI3NDVdLCJUZXh0dXJlSUQiOiIiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xNTQwODg2NDkyNSIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiTmVvbiJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNTk2NCwwLjg3NTQzLDEuMzA1MThdfSwiciI6WzAuMDk2NDIsMC4xNTY2NSwtMC4zMjcyNCwxLDAsMCwwLDEsMCwwLDAsMV19LHsiYyI6Ik1lc2hQYXJ0IiwibiI6IkxpZ2h0cyIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuOTcyNTUsMC44NTA5OCwwLjQyNzQ1XSwiVGV4dHVyZUlEIjoiIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTU0MDg4NjQ5OTUiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRl",
    "cmlhbCIsIk5lb24iXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjYxNTIsMC44NDcyNCwwLjY3MDUyXX0sInIiOlstMC4wMjAyNiwwLjE3MDUzLDAuMDMyMjcsMSwwLDAsMCwxLDAsMCwwLDFdfV19LCJhMSI6WzAsLTAuMiwwLjA4OTkxLDEsMCwwLDAsMC42NDI3NiwwLjc2NjA2LDAsLTAuNzY2MDYsMC42NDI3Nl0sImciOlswLjAsLTAuNDIwMiwwLjY5MDQsMS4wLDAuMCwwLjAsMC4wLDEuMCwwLjAsMC4wLDAuMCwxLjBdfSwiT2NlYW5fRyI6eyJ0IjoiR3VuIiwiciI6IkdvZGx5Iiwibm0iOiJPY2VhbiIsImltZyI6InJieGFzc2V0aWQ6Ly8xMzkzMzE2NTAxNCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTM5Mjg1OTAwNTQiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xMzkyODU4Nzc1NSIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjM5Nzc3LDEuNjcxNTQsMi40NDU3NF19fSwiYTEiOlswLC0wLjIsMC4wODk5MSwxLDAsMCwwLDAuNjQyNzYsMC43NjYwNiwwLC0wLjc2NjA2LDAuNjQyNzZdLCJnIjpbMC4wLC0wLjQxMjUsMC43MDgsMS4wLDAuMCwwLjAsMC4wLDEuMCwwLjAsMC4wLDAuMCwxLjBdfSwiTHVnZXJDaHJvbWEiOnsidCI6Ikd1biIsInIiOiJHb2RseSIsIm5tIjoiQ2hyb21hIEx1Z2VyIiwiaW1nIjoicmJ4YXNzZXRpZDovLzMxODczOTkyNTgiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMCwwLjU2MDc4LDAuNjExNzZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjUxLDEuMTgsMS4zNV19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLjgsMS44LDEuOF0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9OTUzNTYwOTAiLCJUZXh0dXJlSWQiOiIifX0seyJjIjoiRGVjYWwiLCJuIjoiQ2hyb21hIiwicCI6eyJUcmFuc3BhcmVuY3kiOjAsIkNvbG9yMyI6WyJDIiwwLjM3MzU3LDEsMF0sIkZhY2UiOlsiRSIsIk5vcm1hbElkIiwiQmFjayJdLCJaSW5kZXgiOjEsIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vMzE3MTIwNjk2NiJ9LCJ0IjpbIkNocm9tYURlY2FsIl19XX0sImExIjpbMC4xNSwwLjAzODM1LDAuMzMzMjEsMSwwLDAsMCwwLDEsMCwtMSwwXSwiY2giOnRydWUsImciOlswLC0wLjIwNiwwLjUsMSwwLDAsMCwxLDAsMCwwLDFdfSwiQmVhY2h5Q2hyb21hIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiQ2hyb21hIEJlYWNoeSIsImltZyI6InJieGFzc2V0aWQ6Ly8xMTE3MzQzOTQ5NTYzMTkiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNzE4NzYsMi4wNDEzOSwzLjA5NTQ4XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuMDY5OTIsMC4wNjk5MiwwLjA2OTkyXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzg4NjUyNDIzNjczNTQ3IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzEyODE0Njg1Nzg1MDE0NSJ9fSx7ImMiOiJEZWNhbCIsIm4iOiJDaHJvbWEiLCJwIjp7IlRyYW5zcGFyZW5jeSI6MCwiQ29sb3IzIjpbIkMiLDAsMSwwLjk0MDA3XSwiRmFjZSI6WyJFIiwiTm9ybWFsSWQiLCJMZWZ0Il0sIlpJbmRleCI6MSwiVGV4dHVyZSI6InJieGFzc2V0aWQ6Ly83MzU1OTEwNTIzOTI1MCJ9LCJ0IjpbIkNocm9tYURlY2FsIl19XX0sImExIjpbMCwtMC4zNTQyNiwwLjE1OTI2LDEsMCwwLDAsMC42NDI3NiwwLjc2NjA2LDAsLTAuNzY2MDYsMC42NDI3Nl0sImNoIjp0cnVlLCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC43MTg3NiwyLjA0MTM5LDMuMDk1NDhdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC4wNjk5MiwwLjA2OTkyLDAuMDY5OTJdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vODg2NTI0MjM2NzM1NDciLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTI4MTQ2ODU3ODUwMTQ1In19LHsiYyI6IkRlY2FsIiwibiI6IkNocm9tYSIsInAiOnsiVHJhbnNwYXJlbmN5IjowLCJDb2xvcjMiOlsiQyIsMCwxLDAuMjUyNjVdLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIkxlZnQiXSwiWkluZGV4IjoxLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzczNTU5MTA1MjM5MjUwIn0sInQiOlsiQ2hyb21hRGVjYWwiXX1dfSwiZyI6WzAsLTEsLTAuMDcsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIkdpbmdlcm1pbnRfS0Nocm9tYSI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkNocm9tYSBDb29raWVjYW5lIiwiaW1nIjoicmJ4YXNzZXRpZDovLzExOTc5NTk2NDM3Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjI3LDMuNDYzMTUsMS4wMl19LCJrIjpbeyJjIjoiRGVjYWwiLCJuIjoiQ2hyb21hIiwicCI6eyJUcmFuc3BhcmVuY3kiOjAsIkNvbG9yMyI6WyJDIiwwLjAyNTE1LDAuOTk5OTIsMF0sIkZhY2UiOlsiRSIsIk5vcm1hbElkIiwiUmlnaHQiXSwiWkluZGV4IjoxLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzExODczNTc0OTk1In0sInQiOlsiQ2hyb21hRGVjYWwiXX0seyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjA2ODY1LDAuMDY4NjUsMC4wNjg2NV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xMTgzNzk4NDMyNCIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xMTgzNzk4NDUwNCJ9fV19LCJjaCI6dHJ1ZSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMjcsMy40NjMxNSwxLjAyXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuMDY4NjUsMC4wNjg2NSwwLjA2ODY1XSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzExODM3OTg0MzI0IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzExODM3OTg0NTA0In19LHsiYyI6IkRlY2FsIiwibiI6IkNocm9tYSIsInAiOnsiVHJhbnNwYXJlbmN5IjowLCJDb2xvcjMiOlsiQyIsMC42Mzc0MSwwLjk5ODA1LDBdLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIlJpZ2h0Il0sIlpJbmRleCI6MSwiVGV4dHVyZSI6InJieGFzc2V0aWQ6Ly8xMTg3MzU3NDk5NSJ9LCJ0IjpbIkNocm9tYURlY2FsIl19XX0sImciOlswLC0xLjQsMCwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiUHVtcGtpbmciOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJQdW1wa2luZyIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTEzMzA4MjQyMSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuMzg4MjQsMC4zNzI1NSwwLjM4NDMxXSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJDb25jcmV0ZSJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDYsMy4yNCwwLjY0XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuNDUsMC40NSwwLjQ1XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD05NDg0MDM0MiIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xMTMzMDc4NTUzIn19XX0sImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4zODgyNCwwLjM3MjU1LDAuMzg0MzFdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkNvbmNyZXRlIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40NiwzLjI0LDAuNjRdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC40NSwwLjQ1LDAuNDVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTk0ODQwMzQyIiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzExMzMwNzg1NTMifX1dfSwiZyI6WzAsLTEuNDgxNzEsMC4wNDQ4NSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiSGFsbG93c2N5dGhlIjp7InQiOiJLbmlmZSIsInIiOiJBbmNpZW50Iiwibm0iOiJIYWxsb3dzY3l0aGUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTU4NzcwMTY4NjMiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUZXh0dXJlSUQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTU4NDE4Nzk2NDciLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly81ODQxODc3OTc1IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJCcmljayJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMzkyNDMsMy41NDE1NSwyLjk0MjVdfX0sImExIjpbMC4wMDgyNCwwLjA1NDU5LDAuNjI0MDYsLTAuOTk4NjgsMC4wNDY5MSwwLjAyMDg1LDAuMDQ1NzMsMC45OTc1MSwtMC4wNTM3NCwtMC4wMjMzMiwtMC4wNTI3MSwtMC45OTgzNF0sImgiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiVGV4dHVyZUlEIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD01ODQxODc5NjQ3IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNTg0MTg3Nzk3NSIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjM5MjQzLDMuNTQxNTUsMi45NDI1XX19LCJnIjpbMC4wNzk3OSwtMC44OTU3MSwwLjY3NjU3LDEsMCwwLDAsMC45OTk4OCwwLjAxNTE5LDAsLTAuMDE1MTksMC45OTk4OF0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiU3Vuc2V0R3VuQ2hyb21hIjp7InQiOiJHdW4iLCJyIjoiR29kbHkiLCJubSI6IkNocm9tYSBTdW5yaXNlIiwiaW1nIjoicmJ4dGh1bWI6Ly90eXBlPUFzc2V0Jnc9MTUwJmg9MTUwJmlkPTEyNDc2Njc1NTk3NjkzNyIsInNyYyI6ImZ1bGwiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IkNhc3RTaGFkb3ciOnRydWUsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJSZWZsZWN0YW5jZSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiU2l6ZSI6WyJWIiwwLjQ4NDE3LDEuMzc1MTEsMi4wODUxNl0sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTA5NzQyMzk3NTc0MTUzIiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMC4wNDcxLDAuMDQ3MSwwLjA0NzFdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vNzE3MzE4MDgyMTk2OTAiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fSx7ImMiOiJEZWNhbCIsIm4iOiJDaHJvbWEiLCJwIjp7IkNvbG9yMyI6WyJDIiwxLDAuMDM5MjIsMF0sIkZhY2UiOlsiRSIsIk5vcm1hbElkIiwiTGVmdCJdLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzg3MjM0MjM0NDcwNTE2IiwiVHJhbnNwYXJlbmN5IjowLCJaSW5kZXgiOjF9fSx7ImMiOiJEZWNhbCIsIm4iOiJHbG93IiwicCI6eyJDb2xvcjMiOlsiQyIsMTAuMDE5NjEsOS4xMDU4OCwwLjc4NDMxXSwiRmFjZSI6WyJFIiwiTm9ybWFsSWQiLCJMZWZ0Il0sIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vMTIyNDgwNDk5NDgwODU4IiwiVHJhbnNwYXJlbmN5IjoxLCJaSW5kZXgiOjJ9fV19LCJhMSI6WzAsLTAuMTk5OTgsMC4wODk5MiwxLDAsMCwwLDAuNjQyNzYsMC43NjYwNywwLC0wLjc2NjA3LDAuNjQyNzZdLCJjaCI6dHJ1ZSwiZyI6WzAsLTAuMzEyNCwwLjU5ODk1LDEsMCwwLDAsMSwwLDAsMCwxXX0sIlJhaW5ib3ciOnsidCI6IktuaWZlIiwiciI6IlJhcmUiLCJubSI6IlJhaW5ib3ciLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTE1OTc0NzM3NyIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE1NzAxOTgzNSJ9fV19LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE1NzAxOTgzNSJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJTbmFrZWJpdGVLIjp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJTbmFrZWJpdGUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTQyMTA5MzkzODgiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJEaWFtb25kUGxhdGUiXSwiUmVmbGVjdGFuY2UiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC40LDMsMC43XSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6InJieGFzc2V0aWQ6Ly85NTc3MjY1NTgiLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly80MjEwNDA5OTgxIiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV19LCJQb3BBcnRfR18yMDI1Ijp7InQiOiJHdW4iLCJyIjoiUmFyZSIsIm5tIjoiUG9wIEFydCIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD05MDUyNjA0ODUwMTE2MyIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vOTE2MzI2NzYyMDg5NjYiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTE4MDc0IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbGF0ZSJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDEuODMsMC45NSwwLjMyNV19fSwiYTEiOlswLC0wLjE1LC0wLjA1LDFlLTA1LC0wLjc2NjA3LDAuNjQyNzYsMCwwLjY0Mjc2LDAuNzY2MDcsLTEsMCwxZS0wNV0sImciOlswLjY5OTczLC0wLjMwNTk4LDAuMDAxMDksMCwwLDEsMCwxLDAsLTEsMCwwXX0sIldyYWl0aEtuaWZlIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiU3Bpcml0IiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0xMDcxOTA1MjY5NDA5MzkiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTMxNzg3MTc3NDQ3MDgxIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTEyNDQ0MzMzNDYwOTI4IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbGF0ZSJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMjI1NTYsMy41Njg0NCwwLjk1MjQ4XX19LCJoIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly8xMzE3ODcxNzc0NDcwODEiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xMTI0NDQzMzM0NjA5MjgiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNsYXRlIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yMjU1NiwzLjU2ODQ0LDAuOTUyNDhdfX0sImciOlswLC0xLjA5Njc4LDAuMDEyODEsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIkZsYW1lcyI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkZsYW1lcyIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9NTg1ODczNzQ2Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjI1LDAuNywyLjg1XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuNiwwLjgsMC43M10sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MjM4MzE0MDk4IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0yMzgzMTQxMjQifX1dfSwiYTEiOlswLjAwNjUzLDAuMDg5MywtMC4xMjAzNSwxLDAuMDAyMjcsLTAuMDAyMTQsMC4wMDE4OSwwLjEwNDQzLDAuOTk0NTMsMC4wMDI0OCwtMC45OTQ1MywwLjEwNDQyXX0sIkJlYWNoX0tfMjAyMyI6eyJ0IjoiS25pZmUiLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJCZWFjaCIsImltZyI6InJieGFzc2V0aWQ6Ly8xMzk0NDEzNjE5OCIsInNyYyI6Im9sZCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiUmVmbGVjdGFuY2UiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC40LDMsMC41OTVdLCJUcmFuc3BhcmVuY3kiOjB9LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MDE5OTciLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xMzg5NDM5MTIzMiIsIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXX19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdfSwiU2lsZW50TmlnaHRfS18yMDIwIjp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJTaWxlbnQgTmlnaHQiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTYxMjE4NTEzMTMiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJEaWFtb25kUGxhdGUiXSwiUmVmbGVjdGFuY2UiOjAuMDEsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC40LDMsMC43XSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6InJieGFzc2V0aWQ6Ly85NTc3MjY1NTgiLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly82MTIxODUwNzc4IiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV19LCJHaW5nZXJjb29raWVfS18yMDI1Ijp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJHaW5nZXJjb29raWUiLCJpbWciOiJyYnh0aHVtYjovL3R5cGU9QXNzZXQmdz0xNTAmaD0xNTAmaWQ9MTExNDA4NjgzODIzMDk0Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkwMTk5NyIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly83NzU1MTYzODM1NzgxMCJ9fV19LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MDE5OTciLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vNzc1NTE2MzgzNTc4MTAifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiRmxvcmFsX0dfMjAyNCI6eyJ0IjoiR3VuIiwiciI6IlJhcmUiLCJubSI6IkZsb3JhbCIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTgzMjM3NTEyMTkiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNtb290aFBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIsMS44MywxLjAzXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEuNSwxLjUsMS41XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD03OTQwMTM5MiIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xODMyMzc0MjU0OSJ9fV19LCJnIjpbMCwtMC43LC0wLjMsMSwwLDAsMCwwLC0xLDAsMSwwXX0sIkdpbmdlcnNjb3BlIjp7InQiOiJHdW4iLCJyIjoiQW5jaWVudCIsIm5tIjoiR2luZ2Vyc2NvcGUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTE1NjY2NTk2MjE2Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjU2MDc4LDAuMTMzMzMsMC4xMzMzM10sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly8xNTQwOTA0MTU2NCIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzE1Mzc0NjAyMTgzIiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJCcmljayJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMjY5NywxLjI1ODE1LDQuMjA4NzFdfSwiayI6W3siYyI6IkJlYW0iLCJuIjoiQ3VzdG9tQmVhbSIsInAiOnsiRmFjZUNhbWVyYSI6ZmFsc2UsIkNvbG9yIjpbIkNTIixbMCwxLDEsMV0sWzEsMSwxLDFdXSwiWk9mZnNldCI6MCwiTGlnaHRJbmZsdWVuY2UiOjAsIldpZHRoMCI6MSwiV2lkdGgxIjoxLCJCcmlnaHRuZXNzIjoxLjU1NSwiVGV4dHVyZU1vZGUiOlsiRSIsIlRleHR1cmVNb2RlIiwiV3JhcCJdLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzE1Mzc0NjUzNzk2IiwiRW5hYmxlZCI6dHJ1ZSwiVGV4dHVyZVNwZWVkIjowLCJUcmFuc3BhcmVuY3kiOlsiTlMiLFswLDAsMF0sWzEsMCwwXV0sIlRleHR1cmVMZW5ndGgiOjEuNSwiTGlnaHRFbWlzc2lvbiI6MSwiQ3VydmVTaXplMSI6MCwiU2VnbWVudHMiOjEwLCJDdXJ2ZVNpemUwIjowfX0seyJjIjoiTWVzaFBhcnQiLCJuIjoiU2NvcGUiLCJwIjp7IlJlZmxlY3RhbmNlIjoxLCJDb2xvciI6WyJDIiwwLjUwNTg4LDAuNzA5OCwwLjhdLCJUZXh0dXJlSUQiOiIiLCJUcmFuc3BhcmVuY3kiOjAuMzUsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xNTM3NDY3OTY1MSIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiR2xhc3MiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjE4NzEyLDAuMTg3MTIsMS40MTM1NV19LCJyIjpbLTFlLTA1LDAuNDgzMTIsMC4yMDcyOCwxLDAsMCwwLDEsMCwwLDAsMV19XX0sImExIjpbMC4xMjk5LDAsMC4wNzUsMSwwLDAsMCwwLjcwNzEzLDAuNzA3MDgsMCwtMC43MDcwOCwwLjcwNzEzXSwic291bmRzIjpbeyJuIjoiR3Vuc2hvdCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoicmJ4YXNzZXRpZDovLzE1NjY2MjkwNzA2IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dLCJnIjpbMCwtMC40LDAuOSwxLDAsMCwwLDEsMCwwLDAsMV0sImhvbGQiOiJyYnhhc3NldGlkOi8vMTU2NjYyMzQwMjUifSwiSWNlSGFtbWVyX0FuY2llbnQiOnsidCI6IktuaWZlIiwiciI6IkFuY2llbnQiLCJubSI6IkljZWNydXNoZXIiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTExODU1Mjc0MDE5Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzExODUwNDgzMDI3IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTE4NDg3MTE2ODYiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwxLjAyNTE4LDMuNjgwODUsMi40MTAwN119fSwiaCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTE4NTA0ODMwMjciLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xMTg0ODcxMTY4NiIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDEuMDI1MTgsMy42ODA4NSwyLjQxMDA3XX19LCJnIjpbMCwtMC45MDAwMSwwLjA1LC0xLDAsMCwwLDEsMCwwLDAsLTFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIkVsZGVyd29vZEtuaWZlQ2hyb21hIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiQ2hyb21hIEVsZGVyd29vZCBCbGFkZSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTEyNTUwMjE5NzYiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMjc2LDMuNTMxLDEuMDQxXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuMDcsMC4wNywwLjA3XSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzExMjM4MTY2MDEzIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMTI1NDkzODMyMiJ9fSx7ImMiOiJEZWNhbCIsIm4iOiJDaHJvbWEiLCJwIjp7IlRyYW5zcGFyZW5jeSI6MCwiQ29sb3IzIjpbIkMiLDAsMSwwLjE3NDc2XSwiRmFjZSI6WyJFIiwiTm9ybWFsSWQiLCJSaWdodCJdLCJaSW5kZXgiOjEsIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vMTEyNTQ5NjIwODgifSwidCI6WyJDaHJvbWFEZWNhbCJdfV19LCJjaCI6dHJ1ZSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMjc2LDMuNTMxLDEuMDQxXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuMDcsMC4wNywwLjA3XSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzExMjM4MTY2MDEzIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMTI1NDkzODMyMiJ9fSx7ImMiOiJEZWNhbCIsIm4iOiJDaHJvbWEiLCJwIjp7IlRyYW5zcGFyZW5jeSI6MCwiQ29sb3IzIjpbIkMiLDEsMC4yNTIyOCwwXSwiRmFjZSI6WyJFIiwiTm9ybWFsSWQiLCJSaWdodCJdLCJaSW5kZXgiOjEsIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vMTEyNTQ5NjIwODgifSwidCI6WyJDaHJvbWFEZWNhbCJdfV19LCJnIjpbMCwtMS40LDAsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIkphY2siOnsidCI6IktuaWZlIiwiciI6IlJhcmUiLCJubSI6IkphY2siLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTMxNTA5OTAxMCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNv",
    "bG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLjIsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlBhcnRpY2xlRW1pdHRlciIsIm4iOiJQYXJ0aWNsZUVtaXR0ZXIiLCJwIjp7IldpbmRBZmZlY3RzRHJhZyI6ZmFsc2UsIlNoYXBlU3R5bGUiOlsiRSIsIlBhcnRpY2xlRW1pdHRlclNoYXBlU3R5bGUiLCJWb2x1bWUiXSwiU3F1YXNoIjpbIk5TIixbMCwwLDBdLFsxLDAsMF1dLCJGbGlwYm9va01vZGUiOlsiRSIsIlBhcnRpY2xlRmxpcGJvb2tNb2RlIiwiTG9vcCJdLCJDb2xvciI6WyJDUyIsWzAsMSwxLDFdLFsxLDAuMTk2MDgsMC4xOTYwOCwwLjE5NjA4XV0sIkRyYWciOjAsIlpPZmZzZXQiOjAsIlRpbWVTY2FsZSI6MSwiTGlnaHRJbmZsdWVuY2UiOjAsIkZsaXBib29rRnJhbWVyYXRlIjpbIk5SIiwxLDFdLCJGbGlwYm9va1N0YXJ0UmFuZG9tIjpmYWxzZSwiTGlmZXRpbWUiOlsiTlIiLDIsM10sIlNwZWVkIjpbIk5SIiwxLDFdLCJCcmlnaHRuZXNzIjoxLCJGbGlwYm9va0xheW91dCI6WyJFIiwiUGFydGljbGVGbGlwYm9va0xheW91dCIsIk5vbmUiXSwiVGV4dHVyZSI6Imh0dHBzOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTQxNTk4MzEwMSIsIkVuYWJsZWQiOnRydWUsIkFjY2VsZXJhdGlvbiI6WyJWIiwwLDAsMF0sIlJvdFNwZWVkIjpbIk5SIiwwLDBdLCJTaGFwZVBhcnRpYWwiOjEsIlNoYXBlSW5PdXQiOlsiRSIsIlBhcnRpY2xlRW1pdHRlclNoYXBlSW5PdXQiLCJPdXR3YXJkIl0sIkxvY2tlZFRvUGFydCI6ZmFsc2UsIlJhdGUiOjQsIlJvdGF0aW9uIjpbIk5SIiwtMzAsMTBdLCJUcmFuc3BhcmVuY3kiOlsiTlMiLFswLDAuNSwwXSxbMC4yOTkyNSwwLjUsMF0sWzEsMSwwXV0sIk9yaWVudGF0aW9uIjpbIkUiLCJQYXJ0aWNsZU9yaWVudGF0aW9uIiwiRmFjaW5nQ2FtZXJhIl0sIlZlbG9jaXR5SW5oZXJpdGFuY2UiOjAsIkxpZ2h0RW1pc3Npb24iOjAsIkVtaXNzaW9uRGlyZWN0aW9uIjpbIkUiLCJOb3JtYWxJZCIsIlRvcCJdLCJTaGFwZSI6WyJFIiwiUGFydGljbGVFbWl0dGVyU2hhcGUiLCJCb3giXSwiU2l6ZSI6WyJOUyIsWzAsMC4yLDBdLFsxLDAuMywwXV19fSx7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTMxNTA5NDk0NSJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXX0sIkFtZXJpbGFzZXIiOnsidCI6Ikd1biIsInIiOiJHb2RseSIsIm5tIjoiQW1lcmlsYXNlciIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9NDQ2MDUwNzUzIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC42LDEsMS44XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuNywwLjcsMC43XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMTY2NTcyNTQiLCJUZXh0dXJlSWQiOiJodHRwczovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD00NDU4ODQzNDEifX1dfSwiYTEiOlswLjEsLTAuMjcwMjgsMC4yNDM4MywxLDAsMCwwLDAuMjA3ODksMC45NzgxNSwwLC0wLjk3ODE1LDAuMjA3ODldLCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC42LDEsMS44XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuNywwLjcsMC43XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMTY2NTcyNTQiLCJUZXh0dXJlSWQiOiJodHRwczovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD00NDU4ODQzNDEifX1dfSwiZyI6WzAuMDU0ODIsLTAuMzY2MjYsMC44MTUwNiwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IlNob290IiwicCI6eyJQbGF5YmFja1NwZWVkIjowLjUsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTA2MDE4MTM1IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX0seyJuIjoiQ2hhcmdlIiwicCI6eyJQbGF5YmFja1NwZWVkIjowLjY1LCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vQXNzZXQ/SUQ9OTMxODY5OTUiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fSx7Im4iOiJHdW5zaG90IiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjAuNywiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTAyMDk4MDMiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fSx7Im4iOiJSZWxvYWQiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6InJieGFzc2V0aWQ6Ly80NzUzNDE0MTk5IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiQmF1YmxlIjp7InQiOiJHdW4iLCJyIjoiR29kbHkiLCJubSI6IkJhdWJsZSIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD04NDQ4MTU1OTYzOTM3MSIsInNyYyI6ImZ1bGwiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IkNhc3RTaGFkb3ciOnRydWUsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJSZWZsZWN0YW5jZSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiU2l6ZSI6WyJWIiwwLjQ4NDE3LDEuMzc1MTEsMi4wODUxNl0sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTA3ODEzMTE4ODk4NzY5IiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMC4wNDcxLDAuMDQ3MSwwLjA0NzFdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTM3MDEyMjAxOTA4OTQxIiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiYTEiOlswLC0wLjIzODYyLDAuMTA3MjcsMSwwLDAsMCwwLjY0Mjc2LDAuNzY2MDcsMCwtMC43NjYwNywwLjY0Mjc2XSwiZyI6WzAuMCwtMC4zOTMxLDAuNzg3LDEuMCwwLjAsMC4wLDAuMCwxLjAsMC4wLDAuMCwwLjAsMS4wXX0sIkNvbnN0ZWxsYXRpb25fR18yMDI0Ijp7InQiOiJHdW4iLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJOaWdodHNreSIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD05NDMxMTk2NTcxOTc2OSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTQwNTYyMDA2OTc2Nzc0IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkxODA3NCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU2xhdGUiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwxLjgzLDAuOTUsMC4zMjVdfX0sImExIjpbMCwtMC4xNSwtMC4wNSwxZS0wNSwtMC43NjYwNywwLjY0Mjc2LDAsMC42NDI3NiwwLjc2NjA3LC0xLDAsMWUtMDVdLCJnIjpbMC42OTk3MywtMC4zMDU5OCwwLjAwMTA5LDAsMCwxLDAsMSwwLC0xLDAsMF19LCJMYXR0ZV9HXzIwMjMiOnsidCI6Ikd1biIsInIiOiJMZWdlbmRhcnkiLCJubSI6IkxhdHRlIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0xNTQxMzExNjAyOSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMS41LDEuNSwxLjVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzE1MzIwMjA2Mjc2In19XX0sImciOlswLC0wLjcsLTAuMywxLDAsMCwwLDAsLTEsMCwxLDBdfSwiQ2hyb21hTGlnaHRicmluZ2VyIjp7InQiOiJHdW4iLCJyIjoiR29kbHkiLCJubSI6IkNocm9tYSBMaWdodGJyaW5nZXIiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTQ3NTE1MDcwNzgiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjM5OCwxLjYyLDEuOTY0XX0sImsiOlt7ImMiOiJEZWNhbCIsIm4iOiJDaHJvbWEiLCJwIjp7IlRyYW5zcGFyZW5jeSI6MCwiQ29sb3IzIjpbIkMiLDAuNTY5NTUsMSwwXSwiRmFjZSI6WyJFIiwiTm9ybWFsSWQiLCJSaWdodCJdLCJaSW5kZXgiOjEsIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vNDc1MTQ5ODg2MiJ9LCJ0IjpbIkNocm9tYURlY2FsIl19LHsiYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC4wMzksMC4wMzksMC4wMzldLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNDczMDgxMzg1MiIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9NDcyODQ4Nzc4OSJ9fV19LCJhMSI6WzAsLTAuMTg2NiwwLjEyMzIxLDEsMCwwLDAsMC4xNzM2MiwwLjk4NDgxLDAsLTAuOTg0ODEsMC4xNzM2Ml0sImNoIjp0cnVlLCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4zOTgsMS42MiwxLjk2NF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjAzOSwwLjAzOSwwLjAzOV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly80NzMwODEzODUyIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD00NzI4NDg3Nzg5In19LHsiYyI6IkRlY2FsIiwibiI6IkNocm9tYSIsInAiOnsiVHJhbnNwYXJlbmN5IjowLCJDb2xvcjMiOlsiQyIsMCwxLDAuMzY3MTFdLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIlJpZ2h0Il0sIlpJbmRleCI6MSwiVGV4dHVyZSI6InJieGFzc2V0aWQ6Ly80NzUxNDk4ODYyIn0sInQiOlsiQ2hyb21hRGVjYWwiXX1dfSwiZyI6WzAsLTAuNjA2LDAuNywxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6Ikd1bnNob3QiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MC43LCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMDIwOTgwMyIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19LHsibiI6IlJlbG9hZCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoicmJ4YXNzZXRpZDovLzQ3NTM0MTQxOTkiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJDYW5lX0tfMjAxOCI6eyJ0IjoiS25pZmUiLCJyIjoiUmFyZSIsIm5tIjoiQ2FuZSAyMDE4IiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0yNjY5NjM4NTA4Iiwic3JjIjoib2xkIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiRGlhbW9uZFBsYXRlIl0sIlJlZmxlY3RhbmNlIjowLjAxLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuNCwzLDAuN10sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzI2ODQ3NzY5OTYiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXX0sIkdpbmdlcnNjeXRoZV9BbmNpZW50Ijp7InQiOiJLbmlmZSIsInIiOiJBbmNpZW50Iiwibm0iOiJHaW5nZXJzY3l0aGUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTE1NjgzMTg4Nzc2Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNTYwNzgsMC4xMzMzMywwLjEzMzMzXSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzE1NDA5MTk1MjQ2IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTUzOTU2NjgyNDQiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4xOTMyMSwyLjkzNzYzLDMuMTg4NzFdfX0sImciOlswLjAsLTEuMDE4OCwxLjAwMTgsMSwwLDAsMCwxLDAsMCwwLDFdfSwiRWxkZXJ3b29kU2N5dGhlIjp7InQiOiJLbmlmZSIsInIiOiJBbmNpZW50Iiwibm0iOiJFbGRlcndvb2QgU2N5dGhlIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD00NDY4NTkzNjU0Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD00MjEwMDQ0ODA4IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNDIxNzUyMzI0MSIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMjg4MDksMy44MjE4MiwyLjYxNTI5XX19LCJhMSI6WzAuMTAxNTgsMC4xNTk2NCwwLjE1NjExLDAuOTk5LC0wLjAyOTgyLC0wLjAzMzQ1LDAuMDQwMDMsMC45MjkyNiwwLjM2NzI2LDAuMDIwMTMsLTAuMzY4MjMsMC45Mjk1Ml0sImgiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD00MjEwMDQ0ODA4IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNDIxNzUyMzI0MSIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMjg4MDksMy44MjE4MiwyLjYxNTI5XX19LCJnIjpbMC4wNzk3OSwtMC45MTg5OSwwLjU3Nzg2LDEsMCwwLDAsMC45OTQ3NiwwLjEwMjI0LDAsLTAuMTAyMjQsMC45OTQ3Nl0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiTmVvbl9HXzIwMjMiOnsidCI6Ikd1biIsInIiOiJSYXJlIiwibm0iOiJOZW9uIDIwMjMiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTE1NjM1NTYwODI1Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbW9vdGhQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yLDEuODMsMS4wM119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLjUsMS41LDEuNV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDEzOTIiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTUzODI2NTQxNTcifX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJGcm9zdGJpdGUiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJGcm9zdGJpdGUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTQ1MjgzNzMyNDYiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vNDUyODQzNTYzMCIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzQ1Mjg0MzU1NzEiLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkJyaWNrIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yMjE5MSwzLjAwOTY5LDAuNzk1MDFdfX0sImgiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzQ1Mjg0MzU2MzAiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly80NTI4NDM1NTcxIiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJCcmljayJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMjIxOTEsMy4wMDk2OSwwLjc5NTAxXX19LCJnIjpbMC4wMDU5LC0xLjEyNDY2LDAuMiwwLjk5OTk2LC0wLjAwNjU2LC0wLjAwNjU2LDAuMDA2NTYsMC45OTk5OCwtMmUtMDUsMC4wMDY1NiwtMmUtMDUsMC45OTk5OF0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiVGlkZXNDaHJvbWEiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJDaHJvbWEgVGlkZXMiLCJpbWciOiJyYnhhc3NldGlkOi8vMzE4NzM5ODkwNiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40NSwwLjcsMy4wNV19LCJrIjpbeyJjIjoiRGVjYWwiLCJuIjoiQ2hyb21hIiwicCI6eyJUcmFuc3BhcmVuY3kiOjAsIkNvbG9yMyI6WyJDIiwwLjY4NDQ2LDAsMV0sIkZhY2UiOlsiRSIsIk5vcm1hbElkIiwiQmFjayJdLCJaSW5kZXgiOjEsIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vMzE3MTE2MTc0MSJ9LCJ0IjpbIkNocm9tYURlY2FsIl19LHsiYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC43LDAuOSwwLjddLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTIzODMxNDM4MiIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8zMTcxMTY4NjQxIn19XX0sImExIjpbLTAuMDAzNCwwLjEyNzI3LC0wLjIxNTE1LDAuOTk3OTksLTAuMDYzMjcsLTAuMDAzNTcsMC4wMDM2MywwLjAwMDgzLDAuOTk5OTksLTAuMDYzMjYsLTAuOTk4LDAuMDAxMDZdLCJjaCI6dHJ1ZSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDUsMC43LDMuMDVdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC43LDAuOSwwLjddLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTIzODMxNDM4MiIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8zMTcxMTY4NjQxIn19LHsiYyI6IkRlY2FsIiwibiI6IkNocm9tYSIsInAiOnsiVHJhbnNwYXJlbmN5IjowLCJDb2xvcjMiOlsiQyIsMSwwLjA3NDkzLDBdLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIkJhY2siXSwiWkluZGV4IjoxLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzMxNzExNjE3NDEifSwidCI6WyJDaHJvbWFEZWNhbCJdfSx7ImMiOiJQYXJ0IiwibiI6IkVmZmVjdEhhbGYiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwxLDAsMF0sIlRyYW5zcGFyZW5jeSI6MSwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDUsMS45LDAuNjVdfSwiciI6Wy0wLjAwMDI0LDAsMC42MDAxLDEsMCwwLDAsMCwxLDAsLTEsMF19LHsiYyI6IlBhcnQiLCJuIjoiRWZmZWN0Q2VudGVyIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMSwwLDBdLCJUcmFuc3BhcmVuY3kiOjEsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQ1LDAuMywwLjI1XX0sInIiOlswLDAsMC40OTkwMiwxLDAsMCwwLDAsMSwwLC0xLDBdfSx7ImMiOiJQYXJ0IiwibiI6IkVmZmVjdEZ1bGwiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwxLDAsMF0sIlRyYW5zcGFyZW5jeSI6MSwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDUsMywwLjY1XX0sInIiOlstMC4wMDAxMiwwLC0wLjA1MDc4LDEsMCwwLDAsMCwxLDAsLTEsMF19XX0sImciOlstMC4wMDEyOSwtMC4wMjA3OCwxLjI3MTgxLDEsMCwwLDAsMCwxLDAsLTEsMF0sInNvdW5kcyI6W3sibiI6IlNsYXNoIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTk2NjY3OTEwIiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX0seyJuIjoiVW5zaGVhdGgiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MC41LCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjIyMjIyNSIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19LHsibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiUHJpc21hdGljIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiUHJpc21hdGljIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD01MzYwMzU5OTM1Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiVGV4dHVyZUlEIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD01MzU1NzQ3OTQzIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNTM1NTc1MzcyOCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIxOTg4LDMuMjczMywwLjk2NDA5XX19LCJnIjpbMC4wLC0xLjE4NjYsMC4wLDEsMCwwLDAsMSwwLDAsMCwxXX0sIkdhbGFjdGljIjp7InQiOiJHdW4iLCJyIjoiUmFyZSIsIm5tIjoiR2FsYWN0aWMiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTE3MzkxMzUzMyIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMS41LDEuNSwxLjVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNzM5MTI5OTYifX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJYbWFzIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiWG1hcyIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MzMyMDc3NDQ5Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMC44LDNdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC42LDAuNiwwLjZdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE4Nzg1MjY2NyIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTg3ODUyNjI5In19XX0sImExIjpbMCwwLDAsMC45OTc5OSwtMC4wNjMyNywtMC4wMDM1NywwLjAwMzYzLDAuMDAwODMsMC45OTk5OSwtMC4wNjMyNiwtMC45OTgsMC4wMDEwNl0sImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMC44LDNdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC42LDAuNiwwLjZdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE4Nzg1MjY2NyIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTg3ODUyNjI5In19LHsiYyI6IlBhcnQiLCJuIjoiRWZmZWN0RnVsbCIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjoxLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDIuOCwxXX0sInIiOlswLDAsMCwxLC00ZS0wNSwtMWUtMDUsMWUtMDUsLTVlLTA1LDEsLTRlLTA1LC0xLC01ZS0wNV19LHsiYyI6IlBhcnQiLCJuIjoiRWZmZWN0SGFsZiIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjoxLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDEuNiwxXX0sInIiOlstMC4wMDA0OSwwLDAuNTk5NjEsMSwtNGUtMDUsLTFlLTA1LDFlLTA1LC01ZS0wNSwxLC00ZS0wNSwtMSwtNWUtMDVdfSx7ImMiOiJQYXJ0IiwibiI6IkVmZmVjdENlbnRlciIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjoxLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDAuMiwwLjJdfSwiciI6WzAsLTAuMDIwMDIsMC41LDEsLTRlLTA1LC0xZS0wNSwxZS0wNSwtNWUtMDUsMSwtNGUtMDUsLTEsLTVlLTA1XX1dfSwiZyI6WzAsMCwxLjM3MTYzLDEsMCwwLDAsMCwxLDAsLTEsMF0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiU3BlY3RyYWxfR18yMDIxIjp7InQiOiJHdW4iLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJTcGVjdHJhbCIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9NzgwMDI1NTUzMSIsInNyYyI6Im9sZCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbW9vdGhQbGFzdGljIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdLCJUcmFuc3BhcmVuY3kiOjB9LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD03OTQwMTM5MiIsIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIk9mZnNldCI6WyJWIiwwLDAsMF0sIlNjYWxlIjpbIlYiLDEuNiwxLjYsMS42XSwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzc3NTc4MDI4MDQiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fV19LCJnIjpbMCwtMC43LC0wLjMsMSwwLDAsMCwwLC0xLDAsMSwwXX0sIkRpc2ludCI6eyJ0IjoiR3VuIiwiciI6IkNsYXNzaWMiLCJubSI6Ikxhc2VyIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD01NDc5ODEzNSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjEwNTg4LDAuMTY0NzEsMC4yMDc4NF0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwxLjQsMC44XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xODI2NTYyNyIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTgyNjU2MTQifX1dfSwiZyI6WzAuMCwtMC45MjUzLC0wLjI3NjEsMS4wLDAuMCwwLjAsMC4wLDAuMCwtMS4wLDAuMCwxLjAsMC4wXX0sIkhvbG9ncmFtX0tfMjAyNSI6eyJ0IjoiS25pZmUiLCJyIjoiUmFyZSIsIm5tIjoiSG9sb2dyYW0iLCJpbWciOiJyYnh0aHVtYjovL3R5cGU9QXNzZXQmdz0xNTAmaD0xNTAmaWQ9Nzc3NzM5MTg2NzU4NjAiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTAxOTk3IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzEzOTY3ODA3ODY3NDMxMyJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXX0sIldhdmVzX0tfMjAyNCI6eyJ0IjoiS25pZmUiLCJyIjoiUmFyZSIsIm5tIjoiV2F2ZXMiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTE4MzIyMTc4MDUzIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkwMTk5NyIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xODMyMTg5ODg4NyJ9fV19",
    "LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MDE5OTciLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTgzMjE4OTg4ODcifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiWGVub0d1biI6eyJ0IjoiR3VuIiwiciI6IkdvZGx5Iiwibm0iOiJYZW5vc2hvdCIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD05Njg1OTI3MzAwMjc0MiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC41NjA3OCwwLjEzMzMzLDAuMTMzMzNdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTAzNTY4ODc1MTE4MjIwIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vOTY4Njc0MzY5MTI2NTgiLCJEb3VibGVTaWRlZCI6dHJ1ZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjI4MTU1LDEuMzE4MzQsMi42Njc1Ml19fSwiYTEiOlswLC0wLjIsMC4wODk5MSwxLDAsMCwwLDAuNjQyNzYsMC43NjYwNiwwLC0wLjc2NjA2LDAuNjQyNzZdLCJoIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjU2MDc4LDAuMTMzMzMsMC4xMzMzM10sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly8xMDM1Njg4NzUxMTgyMjAiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly85Njg2NzQzNjkxMjY1OCIsIkRvdWJsZVNpZGVkIjp0cnVlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJCcmljayJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMjgxNTUsMS4zMTgzNCwyLjY2NzUyXX19LCJnIjpbMCwtMC4wMTI0LDAuNzY2ODgsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJHdW5zaG90IiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjAuNywiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTAyMDk4MDMiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fSx7Im4iOiJSZWxvYWQiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6InJieGFzc2V0aWQ6Ly80NzUzNDE0MTk5IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiR2luZ2VyYnJlYWRfR18yMDIyIjp7InQiOiJHdW4iLCJyIjoiUmFyZSIsIm5tIjoiR2luZ2VyYnJlYWQiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTExODM0NDQyNDE0Iiwic3JjIjoib2xkIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNtb290aFBsYXN0aWMiXSwiUmVmbGVjdGFuY2UiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC4yLDEuODMsMS4wM10sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMS42LDEuNiwxLjZdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTE4MTA0MjA1NDYiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fV19LCJnIjpbMCwtMC43LC0wLjMsMSwwLDAsMCwwLC0xLDAsMSwwXX0sIkljZURyYWdvbiI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkljZSBEcmFnb24iLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTU4NTg0NjQ1NCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAuNCwiQ29sb3IiOlsiQyIsMC4zODgyNCwwLjM3MjU1LDAuMzg0MzFdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjM1LDAuNzIsMi45OF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjUsMC41LDAuNV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTY1NzA4ODY5IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNjU3MDg5MDMifX0seyJjIjoiUGFydCIsIm4iOiJFZmZlY3RDZW50ZXIiLCJwIjp7IlJlZmxlY3RhbmNlIjowLjAxLCJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIlRyYW5zcGFyZW5jeSI6MSwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiRGlhbW9uZFBsYXRlIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4zLDAuMiwwLjNdfSwiciI6WzE5LjIyMDQ1LDQxMS40NTQwNCwyOTUuNTE4NzQsMC40NTY0NSwtMC4zNjQ2NywwLjgxMTU4LC0wLjg4NDMyLC0wLjI4NjU3LDAuMzY4NTksMC4wOTgxNiwtMC44ODU5NCwtMC40NTMyOV19XX0sImExIjpbLTAuMDA4OTYsLTAuMTI2ODQsLTAuMTU0MzcsLTAuOTk5OTMsLTAuMDA3ODEsMC4wMDkxMSwtMC4wMDc4MSwtMC4xNTMwOCwtMC45ODgxOCwwLjAwOTExLC0wLjk4ODE4LDAuMTUzMDFdfSwiVHJhdmVsZXJfR18yMDIzIjp7InQiOiJHdW4iLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJUcmF2ZWxlciIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTUwOTEzNDQ0NjIiLCJzcmMiOiJvbGQiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJSZWZsZWN0YW5jZSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiU2l6ZSI6WyJWIiwwLjIsMS44MywxLjAzXSwiVHJhbnNwYXJlbmN5IjowfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDEzOTIiLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwxLjYsMS42LDEuNl0sIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xNTA3MDU5MDcxNiIsIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXX19XX0sImciOlswLC0wLjcsLTAuMywxLDAsMCwwLDAsLTEsMCwxLDBdfSwiTWludHkiOnsidCI6Ikd1biIsInIiOiJHb2RseSIsIm5tIjoiTWludHkiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTQ1MjgyOTE0ODciLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzQ1Mjg0MjQ0NzUiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly80NTI4NDI0NDA5IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJCcmljayJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMzMzNDgsMS4zNTA0MiwxLjg4MDAxXX19LCJhMSI6Wy0wLjA1LC0wLjA3MjU1LDAuMjM5MjQsLTEsMCwwLDAsMCwtMSwwLC0xLDBdLCJnIjpbMC4wLC0wLjU4NjQsMC42MzkyLDEuMCwwLjAsMC4wLDAuMCwxLjAsMC4wLDAuMCwwLjAsMS4wXX0sIkZsb3dlcndvb2RLbmlmZSI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkZsb3dlcndvb2QiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTE2OTYzODYwNTAxIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNTYwNzgsMC4xMzMzMywwLjEzMzMzXSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzE2ODk1NDQxMzM4IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTY4ODM2Mjk5NzIiLCJEb3VibGVTaWRlZCI6dHJ1ZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQ0NDQ3LDMuOTU4MTYsMS4wNzMzNF19fSwiaCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC41NjA3OCwwLjEzMzMzLDAuMTMzMzNdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTY4OTU0NDEzMzgiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xNjg4MzYyOTk3MiIsIkRvdWJsZVNpZGVkIjp0cnVlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJCcmljayJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNDQ0NDcsMy45NTgxNiwxLjA3MzM0XX19LCJnIjpbMCwtMS4zMDAwMSwwLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJWYW1waXJlX0tfMjAyMiI6eyJ0IjoiS25pZmUiLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJWYW1waXJlIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0xMTI1NDEyNTU0NiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MDE5OTciLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTEyMTU0NTAyMzQifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV19LCJDaHJvbWF0aWNfR18yMDIzIjp7InQiOiJHdW4iLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJDaHJvbWF0aWMiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTEyOTY1MzM5Nzc0Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbW9vdGhQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yLDEuODMsMS4wM119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLjUsMS41LDEuNV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDEzOTIiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTI5Mzc1NjI3MjgifX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJBYnN0cmFjdCI6eyJ0IjoiS25pZmUiLCJyIjoiUmFyZSIsIm5tIjoiQWJzdHJhY3QiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTM2NTU2OTQyOCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTM2NTU2NjM4NSJ9fV19LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTM2NTU2NjM4NSJ9fV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJTcGl0ZmlyZSI6eyJ0IjoiR3VuIiwiciI6IlJhcmUiLCJubSI6IlNwaXRmaXJlIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0xNTk5NzEzMjEiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNtb290aFBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIsMS44MywxLjAzXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEuNSwxLjUsMS41XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD03OTQwMTM5MiIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTU5ODgzOTM0In19XX0sImciOlswLC0wLjcsLTAuMywxLDAsMCwwLDAsLTEsMCwxLDBdfSwiQ3VwaWRfS18yMDI2Ijp7InQiOiJLbmlmZSIsInIiOiJMZWdlbmRhcnkiLCJubSI6IkN1cGlkIiwiaW1nIjoicmJ4dGh1bWI6Ly90eXBlPUFzc2V0Jnc9MTUwJmg9MTUwJmlkPTEyMzk1NTMyNDM5ODM1MyIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MDE5OTciLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vOTExMjQ2OTkxMDI3NzAifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTAxOTk3IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzkxMTI0Njk5MTAyNzcwIn19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIkJ1bm5pZXNfS18yMDI1Ijp7InQiOiJLbmlmZSIsInIiOiJMZWdlbmRhcnkiLCJubSI6IkJ1bm5pZXMiLCJpbWciOiJyYnh0aHVtYjovL3R5cGU9QXNzZXQmdz0xNTAmaD0xNTAmaWQ9OTA1NDkyNTI4MTIzMzMiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NjAwOTAxOTk3IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzEwNDg3NTI2MTM4NDM1NCJ9fV19LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MDE5OTciLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTA0ODc1MjYxMzg0MzU0In19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIkJvbmVibGFkZUNocm9tYSI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkNocm9tYSBCb25lYmxhZGUiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTI1MTM1OTc4NDUiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjczLDAuNzMsMC43M10sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xODU3MTA2NjY5IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzI1MTM1NzYyNjUifX0seyJjIjoiRGVjYWwiLCJuIjoiQ2hyb21hIiwicCI6eyJUcmFuc3BhcmVuY3kiOjAsIkNvbG9yMyI6WyJDIiwwLjM1ODczLDAsMV0sIkZhY2UiOlsiRSIsIk5vcm1hbElkIiwiRnJvbnQiXSwiWkluZGV4IjoxLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzI1MTM1NzgxMTUifSwidCI6WyJDaHJvbWFEZWNhbCJdfV19LCJjaCI6dHJ1ZSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjczLDAuNzMsMC43M10sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xODU3MTA2NjY5IiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzI1MTM1NzYyNjUifX0seyJjIjoiRGVjYWwiLCJuIjoiQ2hyb21hIiwicCI6eyJUcmFuc3BhcmVuY3kiOjAsIkNvbG9yMyI6WyJDIiwwLjg5OTY0LDAsMV0sIkZhY2UiOlsiRSIsIk5vcm1hbElkIiwiRnJvbnQiXSwiWkluZGV4IjoxLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzI1MTM1NzgxMTUifSwidCI6WyJDaHJvbWFEZWNhbCJdfV19LCJnIjpbMCwtMSwtMC4xLDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJJbWJ1ZWQiOnsidCI6Ikd1biIsInIiOiJSYXJlIiwibm0iOiJJbWJ1ZWQiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTE2MjY2ODMxMiIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMS41LDEuNSwxLjVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNTYyNjMyODcifX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJOZWJ1bGEiOnsidCI6IktuaWZlIiwiciI6IkdvZGx5Iiwibm0iOiJOZWJ1bGEiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTY1OTgxMjM1MjEiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC4wNjY2NywwLjA2NjY3LDAuMDY2NjddLCJUZXh0dXJlSUQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTYyNTY3NTY4NzkiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly82NTk2ODM5OTQyIiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJCcmljayJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMzE2ODUsMy40MDYyLDEuMTU5MTNdfX0sImgiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuMDY2NjcsMC4wNjY2NywwLjA2NjY3XSwiVGV4dHVyZUlEIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD02MjU2NzU2ODc5IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjU5NjgzOTk0MiIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjMxNjg1LDMuNDA2MiwxLjE1OTEzXX19LCJnIjpbMCwtMS41NSwwLC0xLDAsMCwwLDEsMCwwLDAsLTFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIlNwZWN0cmFsX0tfMjAyMSI6eyJ0IjoiS25pZmUiLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJTcGVjdHJhbCIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9NzgwMDIyNjc5MyIsInNyYyI6Im9sZCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJDb2xvciI6WyJDIiwwLjA2NjY3LDAuMDY2NjcsMC4wNjY2N10sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIkRpYW1vbmRQbGF0ZSJdLCJSZWZsZWN0YW5jZSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddLCJUcmFuc3BhcmVuY3kiOjB9LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMjE5NDQ3NzgiLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJPZmZzZXQiOlsiViIsMCwwLDBdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly83NzU2NjEzMzM3IiwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdfX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV19LCJFbmVyZ2l6ZWRfS18yMDI1Ijp7InQiOiJLbmlmZSIsInIiOiJMZWdlbmRhcnkiLCJubSI6IkVuZXJnaXplZCIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD04NjI1ODI5OTQ5MDcwOSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MDE5OTciLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTA0Mzc5NjU1MjQyNTkwIn19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdfSwiSWNlcGllcmNlciI6eyJ0IjoiR3VuIiwiciI6IkFuY2llbnQiLCJubSI6IkljZXBpZXJjZXIiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTExODc0MDcxMDQxIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRleHR1cmVJRCI6InJieGFzc2V0aWQ6Ly8xMTg2OTA3NTgxNCIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzExODY4OTkxNjQ0IiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMi40NjkzOSwwLjc1MjYzLDIuNzM4MzVdfSwiayI6W3siYyI6IkJlYW0iLCJuIjoiQ3VzdG9tQmVhbSIsInAiOnsiRmFjZUNhbWVyYSI6ZmFsc2UsIkNvbG9yIjpbIkNTIixbMCwwLDAuODk4MDQsMV0sWzEsMCwwLjg5ODA0LDFdXSwiWk9mZnNldCI6MCwiTGlnaHRJbmZsdWVuY2UiOjAsIldpZHRoMCI6MC4yLCJXaWR0aDEiOjAuMiwiQnJpZ2h0bmVzcyI6MSwiVGV4dHVyZU1vZGUiOlsiRSIsIlRleHR1cmVNb2RlIiwiU3RyZXRjaCJdLCJUZXh0dXJlIjoiIiwiRW5hYmxlZCI6dHJ1ZSwiVGV4dHVyZVNwZWVkIjoxLCJUcmFuc3BhcmVuY3kiOlsiTlMiLFswLDAuNSwwXSxbMSwwLjUsMF1dLCJUZXh0dXJlTGVuZ3RoIjoxLCJMaWdodEVtaXNzaW9uIjowLjUsIkN1cnZlU2l6ZTEiOjAsIlNlZ21lbnRzIjoxMCwiQ3VydmVTaXplMCI6MH19XX0sImExIjpbMC4xMjk5LDAsMC4wNzUsMmUtMDUsLTAuNSwtMC44NjYwMywxLC00ZS0wNSw1ZS0wNSwtNmUtMDUsLTAuODY2MDMsMC41XSwiaCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTE4NjkwNzU4MTQiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8xMTg2ODk5MTY0NCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDIuNDY5MzksMC43NTI2MywyLjczODM1XX0sImsiOlt7ImMiOiJCZWFtIiwibiI6IkN1c3RvbUJlYW0iLCJwIjp7IkZhY2VDYW1lcmEiOmZhbHNlLCJDb2xvciI6WyJDUyIsWzAsMCwwLjg5ODA0LDFdLFsxLDAsMC44OTgwNCwxXV0sIlpPZmZzZXQiOjAsIkxpZ2h0SW5mbHVlbmNlIjowLCJXaWR0aDAiOjAuMiwiV2lkdGgxIjowLjIsIkJyaWdodG5lc3MiOjEsIlRleHR1cmVNb2RlIjpbIkUiLCJUZXh0dXJlTW9kZSIsIlN0cmV0Y2giXSwiVGV4dHVyZSI6IiIsIkVuYWJsZWQiOnRydWUsIlRleHR1cmVTcGVlZCI6MSwiVHJhbnNwYXJlbmN5IjpbIk5TIixbMCwwLjUsMF0sWzEsMC41LDBdXSwiVGV4dHVyZUxlbmd0aCI6MSwiTGlnaHRFbWlzc2lvbiI6MC41LCJDdXJ2ZVNpemUxIjowLCJTZWdtZW50cyI6MTAsIkN1cnZlU2l6ZTAiOjB9fV19LCJnIjpbMCwtMC41MzM1OSwwLjMwNTU3LDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiQWx0U291bmQiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEuNCwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoicmJ4YXNzZXRpZDovLzc4MDg0NzI2ODIiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fSx7Im4iOiJSZWxvYWQiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6InJieGFzc2V0aWQ6Ly80NzUzNDE0MTk5IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX0seyJuIjoiR3Vuc2hvdCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MS40LCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJyYnhhc3NldGlkOi8vNzgwODQ3MjY4MiIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIldpbnRlcnNFZGdlIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiV2ludGVyJ3MgRWRnZSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTI2ODcwODk4NyIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAuNCwiQ29sb3IiOlsiQyIsMC4wMTU2OSwwLjY4NjI3LDAuOTI1NDldLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjY2LDMsMC4zOF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjQ1LDAuNDUsMC40NV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9OTMxMDgwNzEiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTkzMTEyNjMxIn19XX0sImExIjpbLTAuMDUxMDksMC4wODU5NiwtMC4wMDA1MSwtMC4wMzQ4MywtMC4wMDE4NCwtMC45OTkzOSwwLjAzNDc0LDAuOTk5MzksLTAuMDAzMDUsMC45OTg3OSwtMC4wMzQ4MiwtMC4wMzQ3NF19LCJBdXJvcmFfS18yMDE5Ijp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJBdXJvcmEiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTQ1MzQ4NjA2ODkiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly85NTc3MjY1NTgiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTQ1MzQ4MjMwMDMifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV19LCJFbGl0ZSI6eyJ0IjoiS25pZmUiLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJFbGl0ZSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MjQxMDk1MzQ0Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFu",
    "c3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MjQxMDc3OTQxIn19XX0sImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTEyMTk0NDc3OCIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MjQxMDc3OTQxIn19XX0sImciOlswLC0xLC0wLjEsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJLaWxsIiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjEsIlNvdW5kSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTE0MjI0Nzc2OCIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19XX0sIlNrdWxscyI6eyJ0IjoiS25pZmUiLCJyIjoiTGVnZW5kYXJ5Iiwibm0iOiJTa3VsbHMiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTQyMTA5MTUwNjAiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly85NTc3MjY1NTgiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTQyMTA0MDk5NjgifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV19LCJPdmVyc2VlciI6eyJ0IjoiR3VuIiwiciI6IkxlZ2VuZGFyeSIsIm5tIjoiT3ZlcnNlZXIiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTE3NTY2ODY4MCIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMS41LDEuNSwxLjVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNjIyNjIyNDgifX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJDYW5kbGVmbGFtZV9HXzIwMjQiOnsidCI6Ikd1biIsInIiOiJSYXJlIiwibm0iOiJDYW5kbGVmbGFtZSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9OTA1OTUxMTEyOTMwMzciLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNtb290aFBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjIsMS44MywxLjAzXX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEuNSwxLjUsMS41XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD03OTQwMTM5MiIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xMTUzNTk1NTk5MDkzNzcifX1dfSwiZyI6WzAsLTAuNywtMC4zLDEsMCwwLDAsMCwtMSwwLDEsMF19LCJDaHJvbWFEYXJrYnJpbmdlciI6eyJ0IjoiR3VuIiwiciI6IkdvZGx5Iiwibm0iOiJDaHJvbWEgRGFya2JyaW5nZXIiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTQ3NTE1MDcwMTEiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjM5OCwxLjYyLDEuOTY0XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuMDM5LDAuMDM5LDAuMDM5XSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzQ3MzA4MTM4NTIiLCJUZXh0dXJlSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTQ3Mjg0OTQ3ODgifX0seyJjIjoiRGVjYWwiLCJuIjoiQ2hyb21hIiwicCI6eyJUcmFuc3BhcmVuY3kiOjAsIkNvbG9yMyI6WyJDIiwwLDEsMC45NzcyMV0sIkZhY2UiOlsiRSIsIk5vcm1hbElkIiwiUmlnaHQiXSwiWkluZGV4IjoxLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzQ3NTE0OTg4NjIifSwidCI6WyJDaHJvbWFEZWNhbCJdfV19LCJhMSI6WzAsLTAuMTg2NiwwLjEyMzIxLDEsMCwwLDAsMC4xNzM2MiwwLjk4NDgxLDAsLTAuOTg0ODEsMC4xNzM2Ml0sImNoIjp0cnVlLCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4zOTgsMS42MiwxLjk2NF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjAzOSwwLjAzOSwwLjAzOV0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly80NzMwODEzODUyIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD00NzI4NDk0Nzg4In19LHsiYyI6IkRlY2FsIiwibiI6IkNocm9tYSIsInAiOnsiVHJhbnNwYXJlbmN5IjowLCJDb2xvcjMiOlsiQyIsMC42NDE1OCwwLDFdLCJGYWNlIjpbIkUiLCJOb3JtYWxJZCIsIlJpZ2h0Il0sIlpJbmRleCI6MSwiVGV4dHVyZSI6InJieGFzc2V0aWQ6Ly80NzUxNDk4ODYyIn0sInQiOlsiQ2hyb21hRGVjYWwiXX1dfSwiZyI6WzAsLTAuNjA2LDAuNywxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6Ikd1bnNob3QiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MC43LCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xMDIwOTgwMyIsIkxvb3BlZCI6ZmFsc2UsIlJvbGxPZmZNb2RlIjpbIkUiLCJSb2xsT2ZmTW9kZSIsIkludmVyc2UiXSwiUm9sbE9mZk1pbkRpc3RhbmNlIjoxMH19LHsibiI6IlJlbG9hZCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoicmJ4YXNzZXRpZDovLzQ3NTM0MTQxOTkiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJTaGFya3lfS18yMDI0Ijp7InQiOiJLbmlmZSIsInIiOiJSYXJlIiwibm0iOiJTaGFya3kiLCJpbWciOiJodHRwOi8vd3d3LnJvYmxveC5jb20vVGh1bWJzL0Fzc2V0LmFzaHg/Zm9ybWF0PXBuZyZ3aWR0aD0yNTAmaGVpZ2h0PTI1MCZhc3NldElkPTE4MzIyMTc5NTYzIiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMSwxLDFdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkwMTk5NyIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xODMyMTg5OTA2NyJ9fV19LCJoIjp7ImMiOiJQYXJ0IiwibiI6IkhhbmRsZSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40LDMsMC43XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDEsMSwxXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzY2MDA5MDE5OTciLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTgzMjE4OTkwNjcifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiSWNpY2xlc19HXzIwMTgiOnsidCI6Ikd1biIsInIiOiJSYXJlIiwibm0iOiJJY2ljbGVzIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0yNjY5Nzg2MDQ0Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbW9vdGhQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yLDEuODMsMS4wM119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLjUsMS41LDEuNV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9Nzk0MDEzOTIiLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMjY2OTYyMjIxNCJ9fV19LCJnIjpbMCwtMC43LC0wLjMsMSwwLDAsMCwwLC0xLDAsMSwwXX0sIlhlbm9fR18yMDI1Ijp7InQiOiJHdW4iLCJyIjoiUmFyZSIsIm5tIjoiWGVubyIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD0xMzk3NTU4NjIyMTE0NDIiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzg4Mjc3ODc5OTk5NTIyIiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vNjYwMDkxODA3NCIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU2xhdGUiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwxLjgzLDAuOTUsMC4zMjVdfX0sImExIjpbMCwtMC4xNSwtMC4wNSwxZS0wNSwtMC43NjYwNywwLjY0Mjc2LDAsMC42NDI3NiwwLjc2NjA3LC0xLDAsMWUtMDVdLCJnIjpbMC42OTk3MywtMC4zMDU5OCwwLjAwMTA5LDAsMCwxLDAsMSwwLC0xLDAsMF19LCJTbGFzaGVyIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiU2xhc2hlciIsImltZyI6InJieGFzc2V0aWQ6Ly8zMTg3Mzk4Mjc0Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjddfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC40NSwwLjQ1LDAuNDVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTI4MzcwOTgyMiIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MzEzODk0OTA0In19XX0sImciOlswLC0xLjEsMCwxLDAsMCwwLDEsMCwwLDAsMV19LCJQcmVkYXRvcktuaWZlIjp7InQiOiJLbmlmZSIsInIiOiJMZWdlbmRhcnkiLCJubSI6IlByZWRhdG9yIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD0yMzUzNzIwMTUiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJLbmlmZURpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xOTk2MTEyNzgifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuN119LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwxLDEsMV0sIk1lc2hJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTIxOTQ0Nzc4IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xOTk2MTEyNzgifX1dfSwiZyI6WzAsLTEsLTAuMSwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiSGFsbG93Ijp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiSGFsbG93J3MgRWRnZSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9NTMxODc4MjA1Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6IlBhcnQiLCJuIjoiS25pZmVEaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQsMywwLjhdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC41NSwwLjU1LDAuNTU1XSwiTWVzaElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0P2lkPTE3OTE1NTA1NSIsIlRleHR1cmVJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldD9pZD0xNzkxNTUxMDUifX1dfSwiaCI6eyJjIjoiUGFydCIsIm4iOiJIYW5kbGUiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuNCwzLDAuOF19LCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjU1LDAuNTUsMC41NTVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQ/aWQ9MTc5MTU1MDU1IiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0P2lkPTE3OTE1NTEwNSJ9fV19LCJnIjpbMC4wMTc3NCwtMS4yMTczOSwwLjA3LDEsMCwwLDAsMSwwLDAsMCwxXSwic291bmRzIjpbeyJuIjoiS2lsbCIsInAiOnsiUGxheWJhY2tTcGVlZCI6MSwiUGxheU9uUmVtb3ZlIjpmYWxzZSwiUm9sbE9mZk1heERpc3RhbmNlIjoxMDAwMCwiVm9sdW1lIjoxLCJTb3VuZElkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD0xNDIyNDc3NjgiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV19LCJTYW5kc0Nocm9tYSI6eyJ0IjoiR3VuIiwiciI6IkdvZGx5Iiwibm0iOiJDaHJvbWEgU2FuZHMiLCJpbWciOiJyYnhhc3NldGlkOi8vODcwMTA5NDU0NjAzMjMiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjM4OTg3LDEuMTA3MywxLjY3OTA2XX0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJPZmZzZXQiOlsiViIsMCwwLDBdLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV0sIk1lc2hUeXBlIjpbIkUiLCJNZXNoVHlwZSIsIkZpbGVNZXNoIl0sIlNjYWxlIjpbIlYiLDAuMDM3OTMsMC4wMzc5MywwLjAzNzkzXSwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzEwNDY1ODI4MzAyNzQyOCIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8xMzg3MjA1OTA5NzYzNjQifX0seyJjIjoiRGVjYWwiLCJuIjoiQ2hyb21hIiwicCI6eyJUcmFuc3BhcmVuY3kiOjAsIkNvbG9yMyI6WyJDIiwwLDAuMzc1MTEsMV0sIkZhY2UiOlsiRSIsIk5vcm1hbElkIiwiTGVmdCJdLCJaSW5kZXgiOjEsIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vOTI4MzEyNjIyMjM0NDYifSwidCI6WyJDaHJvbWFEZWNhbCJdfV19LCJhMSI6WzAsLTAuMTkyMTYsMC4wODYzOCwxLDAsMCwwLDAuNjQyNzYsMC43NjYwNiwwLC0wLjc2NjA2LDAuNjQyNzZdLCJjaCI6dHJ1ZSwiZyI6WzAuMCwtMC4zNDg1LDAuNTUwNiwxLjAsMC4wLDAuMCwwLjAsMS4wLDAuMCwwLjAsMC4wLDEuMF19LCJHaW5nZXJibGFkZUNocm9tYSI6eyJ0IjoiS25pZmUiLCJyIjoiR29kbHkiLCJubSI6IkNocm9tYSBHaW5nZXJibGFkZSIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MjY3MjM1MTY3OSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjoxLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40NTcxNiwzLjIsMC42NTcxNF19LCJrIjpbeyJjIjoiUGFydCIsIm4iOiJWSCIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVHJhbnNwYXJlbmN5IjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40NTcxNiwwLjYwOTUyLDAuNDU3MTRdfSwiciI6WzAsLTAuMDc2NjYsMCwtMWUtMDUsMCwxLDAuNTczNTMsLTAuODE5MTksMCwwLjgxOTE5LDAuNTczNTMsMWUtMDVdLCJrIjpbeyJjIjoiRGVjYWwiLCJuIjoiQ2hyb21hIiwicCI6eyJUcmFuc3BhcmVuY3kiOjAsIkNvbG9yMyI6WyJDIiwxLDAsMC4wMDAyNF0sIkZhY2UiOlsiRSIsIk5vcm1hbElkIiwiRnJvbnQiXSwiWkluZGV4IjoxLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzI2NzIzMzI3MDAifSwidCI6WyJDaHJvbWFEZWNhbCJdfSx7ImMiOiJEZWNhbCIsIm4iOiJDaHJvbWEiLCJwIjp7IlRyYW5zcGFyZW5jeSI6MCwiQ29sb3IzIjpbIkMiLDEsMCwwLjAwMDI4XSwiRmFjZSI6WyJFIiwiTm9ybWFsSWQiLCJGcm9udCJdLCJaSW5kZXgiOjEsIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vMjY3MjMzMjcwNCJ9LCJ0IjpbIkNocm9tYURlY2FsIl19LHsiYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMC42MSwwLjYxLDAuNjA5NTJdLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMjI0ODM4OTgzMyIsIlRleHR1cmVJZCI6InJieGFzc2V0aWQ6Ly8yNjcyMzI3NDAyIn19XX1dfSwiY2giOnRydWUsImgiOnsiYyI6IlBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjEsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQ1NzE2LDMuMiwwLjY1NzE0XX0sImsiOlt7ImMiOiJQYXJ0IiwibiI6IlZIIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUcmFuc3BhcmVuY3kiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjQ1NzE2LDAuNjA5NTIsMC40NTcxNF19LCJyIjpbMC4wMDA0OSwtMC4wNzYxNywtMC4wMDA5OCwtMWUtMDUsMCwxLDAuNTczNTMsLTAuODE5MTksMCwwLjgxOTE5LDAuNTczNTMsMWUtMDVdLCJrIjpbeyJjIjoiU3BlY2lhbE1lc2giLCJuIjoiTWVzaCIsInAiOnsiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiVmVydGV4Q29sb3IiOlsiViIsMSwxLDFdLCJNZXNoVHlwZSI6WyJFIiwiTWVzaFR5cGUiLCJGaWxlTWVzaCJdLCJTY2FsZSI6WyJWIiwwLjYxLDAuNjEsMC42MDk1Ml0sIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly8yMjQ4Mzg5ODMzIiwiVGV4dHVyZUlkIjoicmJ4YXNzZXRpZDovLzI2NzIzMjc0MDIifX0seyJjIjoiRGVjYWwiLCJuIjoiQ2hyb21hIiwicCI6eyJUcmFuc3BhcmVuY3kiOjAsIkNvbG9yMyI6WyJDIiwwLDAuNjQ0MDcsMV0sIkZhY2UiOlsiRSIsIk5vcm1hbElkIiwiRnJvbnQiXSwiWkluZGV4IjoxLCJUZXh0dXJlIjoicmJ4YXNzZXRpZDovLzI2NzIzMzI3MDQifSwidCI6WyJDaHJvbWFEZWNhbCJdfSx7ImMiOiJEZWNhbCIsIm4iOiJDaHJvbWEiLCJwIjp7IlRyYW5zcGFyZW5jeSI6MCwiQ29sb3IzIjpbIkMiLDAsMC42NDQwNywxXSwiRmFjZSI6WyJFIiwiTm9ybWFsSWQiLCJGcm9udCJdLCJaSW5kZXgiOjEsIlRleHR1cmUiOiJyYnhhc3NldGlkOi8vMjY3MjMzMjcwMCJ9LCJ0IjpbIkNocm9tYURlY2FsIl19XX1dfSwiZyI6WzAsLTEsMC4wNjk1NiwxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiU3Vuc2V0X0dfMjAyMyI6eyJ0IjoiR3VuIiwiciI6IlJhcmUiLCJubSI6IlN1biIsImltZyI6InJieGFzc2V0aWQ6Ly8xMzk0NDE1NjA5MCIsInNyYyI6Im9sZCIsImQiOnsiYyI6IlBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJTbW9vdGhQbGFzdGljIl0sIlJlZmxlY3RhbmNlIjowLCJTaGFwZSI6WyJFIiwiUGFydFR5cGUiLCJCbG9jayJdLCJTaXplIjpbIlYiLDAuMiwxLjgzLDAuODc1NV0sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMS41LDEuNSwxLjVdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vMTM4OTYwMTcxMzYiLCJWZXJ0ZXhDb2xvciI6WyJWIiwxLDEsMV19fV19LCJnIjpbMCwtMC43LC0wLjMsMSwwLDAsMCwwLC0xLDAsMSwwXX0sIk1vbnN0ZXIiOnsidCI6Ikd1biIsInIiOiJSYXJlIiwibm0iOiJNb25zdGVyIiwiaW1nIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL1RodW1icy9Bc3NldC5hc2h4P2Zvcm1hdD1wbmcmd2lkdGg9MjUwJmhlaWdodD0yNTAmYXNzZXRJZD00MjEwOTQxNDc0Iiwic3JjIjoib2xkIiwiZCI6eyJjIjoiUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJDb2xvciI6WyJDIiwwLjEwNTg4LDAuMTY0NzEsMC4yMDc4NF0sIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlBsYXN0aWMiXSwiUmVmbGVjdGFuY2UiOjAsIlNoYXBlIjpbIkUiLCJQYXJ0VHlwZSIsIkJsb2NrIl0sIlNpemUiOlsiViIsMC4yLDEuMTgsMS4zNV0sIlRyYW5zcGFyZW5jeSI6MH0sImsiOlt7ImMiOiJTcGVjaWFsTWVzaCIsIm4iOiJNZXNoIiwicCI6eyJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiT2Zmc2V0IjpbIlYiLDAsMCwwXSwiU2NhbGUiOlsiViIsMS41LDEuNSwxLjVdLCJUZXh0dXJlSWQiOiJyYnhhc3NldGlkOi8vNDIxMDQwOTgxMiIsIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXX19XX0sImciOlswLC0wLjcsLTAuMywxLDAsMCwwLDAsLTEsMCwxLDBdfSwiU25vd3N0b3JtIjp7InQiOiJLbmlmZSIsInIiOiJHb2RseSIsIm5tIjoiU25vd3N0b3JtIiwiaW1nIjoicmJ4dGh1bWI6Ly90eXBlPUFzc2V0Jnc9MTUwJmg9MTUwJmlkPTcwOTczMDUwODk0MTU1Iiwic3JjIjoibGl2ZSIsImQiOnsiYyI6Ik1lc2hQYXJ0IiwibiI6IktuaWZlRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzg0ODUzNDI1Mzc5Nzg0IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vODY5NDQ4Mzc2MTUzMjciLCJEb3VibGVTaWRlZCI6ZmFsc2UsIk1hdGVyaWFsIjpbIkUiLCJNYXRlcmlhbCIsIlNsYXRlIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC4yNiwzLjg1MiwwLjk1OF19fSwiaCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vODQ4NTM0MjUzNzk3ODQiLCJUcmFuc3BhcmVuY3kiOjAsIk1lc2hJZCI6InJieGFzc2V0aWQ6Ly84Njk0NDgzNzYxNTMyNyIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU2xhdGUiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjI2LDMuODUyLDAuOTU4XX19LCJnIjpbMCwtMS4yNDY2NCwtMC4yMDg5NywxLDAsMCwwLDEsMCwwLDAsMV0sInNvdW5kcyI6W3sibiI6IktpbGwiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTQyMjQ3NzY4IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiRmxvd2Vyd29vZEd1biI6eyJ0IjoiR3VuIiwiciI6IkdvZGx5Iiwibm0iOiJGbG93ZXJ3b29kIEd1biIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9MTY5NjM4OTQ0NTUiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzE2ODk1NDQ4MjM3IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTY4OTUwOTk4OTMiLCJEb3VibGVTaWRlZCI6dHJ1ZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiQnJpY2siXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjY2NTI0LDEuNTQsMi41OTQ0OV19fSwiYTEiOlswLC0wLjIsMC4wODk5MSwxLDAsMCwwLDAuNjQyNzYsMC43NjYwNiwwLC0wLjc2NjA2LDAuNjQyNzZdLCJnIjpbMC4wLC0wLjQyNzIsMC44MzIyLDEuMCwwLjAsMC4wLDAuMCwxLjAsMC4wLDAuMCwwLjAsMS4wXX0sIlRyZWF0Ijp7InQiOiJHdW4iLCJyIjoiR29kbHkiLCJubSI6IlRyZWF0IiwiaW1nIjoicmJ4dGh1bWI6Ly90eXBlPUFzc2V0Jnc9MTUwJmg9MTUwJmlkPTEzMTYyNjkyNDY0MDY2MyIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJNZXNoUGFydCIsIm4iOiJHdW5EaXNwbGF5IiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTA4MDY3NzY0Njc0NTY1IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTM1NzkwNDgwODE3NzcyIiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40NDg1MywxLjM0NDQzLDEuODk5NDldfX0sImExIjpbMCwtMC4yLDAuMDg5OTEsMSwwLDAsMCwwLjY0Mjc2LDAuNzY2MDYsMCwtMC43NjYwNiwwLjY0Mjc2XSwiaCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiSGFuZGxlIiwicCI6eyJSZWZsZWN0YW5jZSI6MCwiQ29sb3IiOlsiQyIsMC42MzkyMiwwLjYzNTI5LDAuNjQ3MDZdLCJUZXh0dXJlSUQiOiJyYnhhc3NldGlkOi8vMTA4MDY3NzY0Njc0NTY1IiwiVHJhbnNwYXJlbmN5IjowLCJNZXNoSWQiOiJyYnhhc3NldGlkOi8vMTM1NzkwNDgwODE3NzcyIiwiRG91YmxlU2lkZWQiOmZhbHNlLCJNYXRlcmlhbCI6WyJFIiwiTWF0ZXJpYWwiLCJQbGFzdGljIl0sIkNhc3RTaGFkb3ciOnRydWUsIlNpemUiOlsiViIsMC40NDg1MywxLjM0NDQzLDEuODk5NDldfX0sImciOlswLC0wLjIxNzY4LDAuNTEwODEsMSwwLDAsMCwxLDAsMCwwLDFdLCJzb3VuZHMiOlt7Im4iOiJHdW5zaG90IiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLCJQbGF5T25SZW1vdmUiOmZhbHNlLCJSb2xsT2ZmTWF4RGlzdGFuY2UiOjEwMDAwLCJWb2x1bWUiOjAuNywiU291bmRJZCI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9hc3NldC8/aWQ9MTAyMDk4MDMiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fSx7Im4iOiJSZWxvYWQiLCJwIjp7IlBsYXliYWNrU3BlZWQiOjEsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6InJieGFzc2V0aWQ6Ly80NzUzNDE0MTk5IiwiTG9vcGVkIjpmYWxzZSwiUm9sbE9mZk1vZGUiOlsiRSIsIlJvbGxPZmZNb2RlIiwiSW52ZXJzZSJdLCJSb2xsT2ZmTWluRGlzdGFuY2UiOjEwfX1dfSwiR2hvc3RzX0dfMjAyMCI6eyJ0IjoiR3VuIiwiciI6IlJhcmUiLCJubSI6Ikdob3N0cyIsImltZyI6Imh0dHA6Ly93d3cucm9ibG94LmNvbS9UaHVtYnMvQXNzZXQuYXNoeD9mb3JtYXQ9cG5nJndpZHRoPTI1MCZoZWlnaHQ9MjUwJmFzc2V0SWQ9NTg2NjQ2NTA5OSIsInNyYyI6ImxpdmUiLCJkIjp7ImMiOiJQYXJ0IiwibiI6Ikd1bkRpc3BsYXkiLCJwIjp7IlJlZmxlY3RhbmNlIjowLCJDb2xvciI6WyJDIiwwLjYzOTIyLDAuNjM1MjksMC42NDcwNl0sIlRyYW5zcGFyZW5jeSI6MCwiU2hhcGUiOlsiRSIsIlBhcnRUeXBlIiwiQmxvY2siXSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU21vb3RoUGxhc3RpYyJdLCJDYXN0U2hhZG93Ijp0cnVlLCJTaXplIjpbIlYiLDAuMiwxLjgzLDEuMDNdfSwiayI6W3siYyI6IlNwZWNpYWxNZXNoIiwibiI6Ik1lc2giLCJwIjp7Ik9mZnNldCI6WyJWIiwwLDAsMF0sIlZlcnRleENvbG9yIjpbIlYiLDEsMSwxXSwiTWVzaFR5cGUiOlsiRSIsIk1lc2hUeXBlIiwiRmlsZU1lc2giXSwiU2NhbGUiOlsiViIsMS41LDEuNSwxLjVdLCJNZXNoSWQiOiJodHRwOi8vd3d3LnJvYmxveC5jb20vYXNzZXQvP2lkPTc5NDAxMzkyIiwiVGV4dHVyZUlkIjoiaHR0cDovL3d3dy5yb2Jsb3guY29tL2Fzc2V0Lz9pZD01ODY2MzcyMjA4In19XX0sImciOlswLC0wLjcsLTAuMywxLDAsMCwwLDAsLTEsMCwxLDBdfSwiUmF5Z3VuIjp7InQiOiJHdW4iLCJyIjoiR29kbHkiLCJubSI6IlJheWd1biIsImltZyI6InJieHRodW1iOi8vdHlwZT1Bc3NldCZ3PTE1MCZoPTE1MCZpZD0xMzk0MzE5NDMxOTUzODAiLCJzcmMiOiJsaXZlIiwiZCI6eyJjIjoiTWVzaFBhcnQiLCJuIjoiR3VuRGlzcGxheSIsInAiOnsiUmVmbGVjdGFuY2UiOjAsIkNvbG9yIjpbIkMiLDAuNjM5MjIsMC42MzUyOSwwLjY0NzA2XSwiVGV4dHVyZUlEIjoicmJ4YXNzZXRpZDovLzEyNzg4MTQzNzY4NTI0MyIsIlRyYW5zcGFyZW5jeSI6MCwiTWVzaElkIjoicmJ4YXNzZXRpZDovLzExNTQ0NzIyMDk1MjkyNiIsIkRvdWJsZVNpZGVkIjpmYWxzZSwiTWF0ZXJpYWwiOlsiRSIsIk1hdGVyaWFsIiwiU2xhdGUiXSwiQ2FzdFNoYWRvdyI6dHJ1ZSwiU2l6ZSI6WyJWIiwwLjY5MDI0LDEuNjQyOTgsMi4zNTUzOF19LCJrIjpbeyJjIjoiQmVhbSIsIm4iOiJDdXN0b21CZWFtIiwicCI6eyJGYWNlQ2FtZXJhIjpmYWxzZSwiQ29sb3IiOlsiQ1MiLFswLDAsMSwwXSxbMSwwLDEsMF1dLCJaT2Zmc2V0IjowLCJMaWdodEluZmx1ZW5jZSI6MCwiV2lkdGgwIjowLjIsIldpZHRoMSI6MC4yLCJCcmlnaHRuZXNzIjoxLCJUZXh0dXJlTW9kZSI6WyJFIiwiVGV4dHVyZU1vZGUiLCJTdHJldGNoIl0sIlRleHR1cmUiOiIiLCJFbmFibGVkIjp0cnVlLCJUZXh0dXJlU3BlZWQiOjEsIlRyYW5zcGFyZW5jeSI6WyJOUyIsWzAsMC41LDBdLFsxLDAuNSwwXV0sIlRleHR1cmVMZW5ndGgiOjEsIkxpZ2h0RW1pc3Npb24iOjAuNSwiQ3VydmVTaXplMSI6MCwiU2VnbWVudHMiOjEwLCJDdXJ2ZVNpemUwIjowfX1dfSwiYTEiOlswLC0wLjIsMC4wODk5MSwxLDAsMCwwLDAuNjQyNzYsMC43NjYwNiwwLC0wLjc2NjA2LDAuNjQyNzZdLCJzb3VuZHMiOlt7Im4iOiJHdW5zaG90IiwicCI6eyJQbGF5YmFja1NwZWVkIjoxLjQsIlBsYXlPblJlbW92ZSI6ZmFsc2UsIlJvbGxPZmZNYXhEaXN0YW5jZSI6MTAwMDAsIlZvbHVtZSI6MSwiU291bmRJZCI6InJieGFzc2V0aWQ6Ly8xMjc2OTc1NDQ1NDE2NTQiLCJMb29wZWQiOmZhbHNlLCJSb2xsT2ZmTW9kZSI6WyJFIiwiUm9sbE9mZk1vZGUiLCJJbnZlcnNlIl0sIlJvbGxPZmZNaW5EaXN0YW5jZSI6MTB9fV0sImciOlswLjAsLTAuNDcwNCwwLjY5NjksMS4wLDAuMCwwLjAsMC4wLDEuMCwwLjAsMC4wLDAuMCwxLjBdfX0=",
}
local SKINS_B64 = table.concat(SKINS_B64_CHUNKS)

local function ensureSkinsJson()
    local decoded = b64decode(SKINS_B64)
    if type(decoded) ~= "string" or #decoded < 1000 then
        error("skin db decode failed")
    end
    return decoded
end

local SkinModel = {}
function SkinModel.decode(value)
    if type(value) ~= "table" then return value end
    local kind = value[1]
    if kind == "V" then return Vector3.new(value[2], value[3], value[4]) end
    if kind == "C" then return Color3.new(value[2], value[3], value[4]) end
    if kind == "F" then return CFrame.new(table.unpack(value, 2, 13)) end
    if kind == "NR" then return NumberRange.new(value[2], value[3]) end
    if kind == "E" then
        local ok, item = pcall(function() return Enum[value[2]][value[3]] end)
        return ok and item or nil
    end
    if kind == "CS" then
        local points = {}
        for index = 2, #value do
            local point = value[index]
            table.insert(points, ColorSequenceKeypoint.new(point[1], Color3.new(point[2], point[3], point[4])))
        end
        local ok, sequence = pcall(ColorSequence.new, points)
        return ok and sequence or nil
    end
    if kind == "NS" then
        local points = {}
        for index = 2, #value do
            local point = value[index]
            table.insert(points, NumberSequenceKeypoint.new(point[1], point[2], point[3] or 0))
        end
        local ok, sequence = pcall(NumberSequence.new, points)
        return ok and sequence or nil
    end
    return nil
end

function SkinModel.frame(values)
    if type(values) ~= "table" then return CFrame.identity end
    return CFrame.new(table.unpack(values, 1, 12))
end

local meshCache, meshLoading = {}, {}
function SkinModel.mesh(meshId)
    if not meshId or meshId == "" then return nil end
    if type(meshId) ~= "string" then
        meshId = tostring(meshId)
    end
    if meshCache[meshId] then return meshCache[meshId]:Clone() end
    local spins = 0
    while meshLoading[meshId] and spins < 120 do
        task.wait(0.05)
        spins += 1
    end
    if meshCache[meshId] then return meshCache[meshId]:Clone() end
    meshLoading[meshId] = true
    local ok, result = pcall(function()
        return game:GetService("InsertService"):CreateMeshPartAsync(
            meshId, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic)
    end)
    meshLoading[meshId] = nil
    if not ok or not result then
        -- fallback: invisible part so build can continue
        return nil
    end
    meshCache[meshId] = result
    return result:Clone()
end

function SkinModel.node(data, root, references, unresolved)
    if type(data) ~= "table" or not data.c then return nil end
    local object
    if data.c == "MeshPart" then
        local mid = data.p and data.p.MeshId
        if type(mid) == "table" then mid = SkinModel.decode(mid) end
        object = SkinModel.mesh(mid)
        if not object then
            object = Instance.new("Part")
            object.Transparency = 1
        end
    else
        local ok, created = pcall(Instance.new, data.c)
        if not ok or not created then return nil end
        object = created
    end
    object.Name = data.n or data.c
    for property, value in pairs(data.p or {}) do
        if property == "MeshId" and data.c == "MeshPart" then
            -- already applied
        elseif type(value) == "table" and value[1] == "R" then
            table.insert(unresolved, {object, property, value[2]})
        else
            local decoded = SkinModel.decode(value)
            if decoded ~= nil then
                pcall(function() object[property] = decoded end)
            end
        end
    end
    if data.i then references[data.i] = object end
    if object:IsA("BasePart") then
        object.Anchored = false
        object.CanCollide = false
        object.CanQuery = false
        object.CanTouch = false
        object.Massless = true
        pcall(function() object.AudioCanCollide = false end)
        if root and data.r then
            local weld = Instance.new("Weld")
            weld.Name = "PW"
            weld.Part0 = root
            weld.Part1 = object
            weld.C0 = SkinModel.frame(data.r)
            weld.Parent = object
        end
    end
    local parentRoot = root or object
    for _, child in ipairs(data.k or {}) do
        if child.c == "Sound" then
            -- skip
        elseif child.c == "Beam" and child.n == "CustomBeam" then
            -- skip
        else
            local built = SkinModel.node(child, parentRoot, references, unresolved)
            if built then
                built.Parent = object
            end
        end
    end
    return object
end

function SkinModel.build(data)
    if not data then return nil end
    local references, unresolved = {}, {}
    local root = SkinModel.node(data, nil, references, unresolved)
    if not root then return nil end
    for _, reference in ipairs(unresolved) do
        local target = references[reference[3]]
        if target then
            pcall(function() reference[1][reference[2]] = target end)
        end
    end
    return root
end

local SkinState = {
    enabled = false,
    knifeBelt = false,
    selected = { Knife = nil, Gun = nil },
    DB = {},
    tools = {},
    displays = {},
    ready = false,
}

local function toolKind(tool)
    if not tool or not tool:IsA("Tool") then return nil end
    local n = tool.Name
    if n == "Knife" then return "Knife" end
    if n == "Gun" then return "Gun" end
    local lower = string.lower(n)
    if lower:find("knife") then return "Knife" end
    if lower:find("gun") then return "Gun" end
    if tool:FindFirstChild("Shoot") then return "Gun" end
    return nil
end

local function clearTool(tool)
    local entry = SkinState.tools[tool]
    if not entry then return end
    for _, c in ipairs(entry.connections or {}) do
        pcall(function() c:Disconnect() end)
    end
    if entry.visual and entry.visual.Parent then
        pcall(function() entry.visual:Destroy() end)
    end
    for _, r in ipairs(entry.restore or {}) do
        local obj, prop, val = r[1], r[2], r[3]
        if obj and obj.Parent then
            pcall(function() obj[prop] = val end)
        end
    end
    SkinState.tools[tool] = nil
end

local function hideObject(entry, object, keepHidden)
    if object:IsA("BasePart") then
        table.insert(entry.restore, {object, "Transparency", object.Transparency})
        table.insert(entry.restore, {object, "LocalTransparencyModifier", object.LocalTransparencyModifier})
        object.Transparency = 1
        object.LocalTransparencyModifier = 1
        if keepHidden then
            table.insert(entry.connections, object:GetPropertyChangedSignal("Transparency"):Connect(function()
                if object.Transparency < 1 then object.Transparency = 1 end
            end))
        end
    elseif object:IsA("Decal") or object:IsA("Texture") then
        table.insert(entry.restore, {object, "Transparency", object.Transparency})
        object.Transparency = 1
    elseif object:IsA("SpecialMesh") then
        table.insert(entry.restore, {object, "Scale", object.Scale})
        object.Scale = Vector3.zero
    elseif object:IsA("ParticleEmitter") or object:IsA("Fire") or object:IsA("Smoke")
        or object:IsA("Sparkles") or object:IsA("Trail") then
        table.insert(entry.restore, {object, "Enabled", object.Enabled})
        object.Enabled = false
    end
end

local function buildVisual(skin)
    local data = skin.h or skin.d
    if not data then return nil end
    return SkinModel.build(data)
end

local function applyTool(tool)
    if not SkinState.enabled or not SkinState.ready then return end
    local kind = toolKind(tool)
    if not kind then return end
    local key = SkinState.selected[kind]
    if not key then return end
    local skin = SkinState.DB[key]
    if not skin then return end

    clearTool(tool)
    local handle = tool:FindFirstChild("Handle")
    if not handle then
        handle = tool:WaitForChild("Handle", 3)
    end
    if not handle then return end

    local visual = buildVisual(skin)
    if not visual then
        pcall(function() Library:Notify("Skin build failed: " .. tostring(key), 2) end)
        return
    end
    if not visual:IsA("BasePart") then
        -- wrap non-part roots
        local wrap = Instance.new("Part")
        wrap.Name = "VHRoot"
        wrap.Transparency = 1
        wrap.Size = Vector3.new(0.2, 0.2, 0.2)
        wrap.CanCollide = false
        wrap.Massless = true
        visual.Parent = wrap
        visual = wrap
    end

    local entry = { name = key, kind = kind, handle = handle, connections = {}, restore = {}, visual = visual }
    SkinState.tools[tool] = entry

    -- Pulse grip offset: tool.Grip * skin.g:Inverse()
    local offset = CFrame.identity
    local okOff, computed = pcall(function()
        if skin.g then
            local grip = tool.Grip
            if typeof(grip) ~= "CFrame" then grip = CFrame.identity end
            return grip * SkinModel.frame(skin.g):Inverse()
        end
        if skin.a1 then
            return SkinModel.frame(skin.a1):Inverse()
        end
        return CFrame.identity
    end)
    if okOff and computed then offset = computed end

    visual.Name = "VH"
    local weld = Instance.new("Weld")
    weld.Name = "PulseGrip"
    weld.Part0 = handle
    weld.Part1 = visual
    weld.C0 = offset
    weld.Parent = visual
    visual.CFrame = handle.CFrame * offset
    visual.Parent = handle

    hideObject(entry, handle, true)
    for _, object in ipairs(handle:GetDescendants()) do
        if object ~= visual and not object:IsDescendantOf(visual) then
            hideObject(entry, object, object:IsA("BasePart"))
        end
    end

    table.insert(entry.connections, tool.AncestryChanged:Connect(function()
        if not tool:IsDescendantOf(game) then
            clearTool(tool)
        end
    end))
    -- if Handle wasn't ready, retry once
    if not handle:IsDescendantOf(tool) then
        task.delay(0.15, function()
            if SkinState.enabled and tool.Parent then
                pcall(applyTool, tool)
            end
        end)
    end
end

local function clearDisplay(kind)
    local entry = SkinState.displays[kind]
    if not entry then return end
    for _, c in ipairs(entry.connections or {}) do
        pcall(function() c:Disconnect() end)
    end
    if entry.visual and entry.visual.Parent then
        pcall(function() entry.visual:Destroy() end)
    end
    for _, r in ipairs(entry.restore or {}) do
        local obj, prop, val = r[1], r[2], r[3]
        if obj and obj.Parent then pcall(function() obj[prop] = val end) end
    end
    SkinState.displays[kind] = nil
end

-- Knife / gun world display + knife on belt (DisplayRef* or LowerTorso.KnifeBelt)
local function applyDisplay(kind)
    clearDisplay(kind)
    if not SkinState.enabled or not SkinState.ready then return end
    local key = SkinState.selected[kind]
    if not key then return end
    local skin = SkinState.DB[key]
    if not skin then return end

    local char = LocalPlayer.Character
    if not char then return end

    -- If tool is currently equipped, skip world display (tool skin handles it)
    local equippedTool = char:FindFirstChild("Knife") or char:FindFirstChild("Gun")
    if kind == "Knife" and char:FindFirstChild("Knife") then return end
    if kind == "Gun" and char:FindFirstChild("Gun") then return end

    local visual = buildVisual(skin)
    if not visual then return end
    if not visual:IsA("BasePart") then
        local wrap = Instance.new("Part")
        wrap.Name = "VHRoot"
        wrap.Transparency = 1
        wrap.Size = Vector3.new(0.2, 0.2, 0.2)
        wrap.CanCollide = false
        wrap.Massless = true
        visual.Parent = wrap
        visual = wrap
    end

    local mount, offset, displayPart
    local attachmentFrame = skin.a1 and SkinModel.frame(skin.a1) or CFrame.identity

    -- Prefer official DisplayRef + RigidConstraint when present
    local ref = char:FindFirstChild("DisplayRef" .. kind)
    local display = ref and ref.Value
    local rigid = display and display:FindFirstChildWhichIsA("RigidConstraint")
    if rigid and rigid.Attachment1 then
        displayPart = display
        mount = display
        offset = rigid.Attachment1.CFrame * attachmentFrame:Inverse()
        -- hide default display mesh
    end

    -- Knife on belt override
    if kind == "Knife" and SkinState.knifeBelt then
        local torso = char:FindFirstChild("LowerTorso") or char:FindFirstChild("Torso")
        if torso then
            local belt = torso:FindFirstChild("KnifeBelt")
            if belt and belt:IsA("Attachment") then
                mount = torso
                offset = belt.CFrame * attachmentFrame:Inverse()
                displayPart = display
            else
                -- fallback belt position on lower torso / torso
                mount = torso
                offset = CFrame.new(0.6, -0.2, 0.55) * CFrame.Angles(0, math.rad(90), math.rad(15))
                displayPart = display
            end
        end
    end

    if not mount then
        visual:Destroy()
        return
    end

    visual.Name = "PulseSkin" .. kind
    local weld = Instance.new("Weld")
    weld.Name = "PulseMount"
    weld.Part0 = mount
    weld.Part1 = visual
    weld.C0 = offset
    weld.Parent = visual
    visual.CFrame = mount.CFrame * offset
    visual.Parent = displayPart and displayPart.Parent or char

    local entry = { name = key, kind = kind, visual = visual, mount = mount, connections = {}, restore = {} }
    SkinState.displays[kind] = entry

    if displayPart then
        hideObject(entry, displayPart, true)
        for _, d in ipairs(displayPart:GetDescendants()) do
            if d ~= visual and not d:IsDescendantOf(visual) then
                hideObject(entry, d, d:IsA("BasePart"))
            end
        end
    end
end

local function refreshAll()
    local lp = LocalPlayer
    local function scan(container)
        if not container then return end
        for _, t in ipairs(container:GetChildren()) do
            if t:IsA("Tool") then
                pcall(applyTool, t)
            end
        end
    end
    scan(lp:FindFirstChild("Backpack"))
    if lp.Character then
        scan(lp.Character)
    end
    pcall(applyDisplay, "Knife")
    pcall(applyDisplay, "Gun")
end

local function clearAllSkins()
    for tool in pairs(SkinState.tools) do
        clearTool(tool)
    end
    clearDisplay("Knife")
    clearDisplay("Gun")
end

local function saveSelection()
    -- config is handled by SaveManager (Linoria); keep runtime only
    pcall(function()
        local g = (getgenv and getgenv()) or _G
        g.__rndmSkinSel = {
            Knife = SkinState.selected.Knife,
            Gun = SkinState.selected.Gun,
            knifeBelt = SkinState.knifeBelt,
        }
    end)
end

local function loadSelection()
    pcall(function()
        local g = (getgenv and getgenv()) or _G
        local data = g.__rndmSkinSel
        if type(data) ~= "table" then return end
        if type(data.Knife) == "string" then SkinState.selected.Knife = data.Knife end
        if type(data.Gun) == "string" then SkinState.selected.Gun = data.Gun end
        if data.knifeBelt ~= nil then SkinState.knifeBelt = not not data.knifeBelt end
    end)
end

local function bootSkins()
    local ok, body = pcall(ensureSkinsJson)
    if not ok or not body then
        pcall(function() Library:Notify("Skin DB load failed", 4) end)
        warn("[skins] load failed", body)
        return
    end
    local ok2, db = pcall(function() return HttpService:JSONDecode(body) end)
    if not ok2 or type(db) ~= "table" then
        pcall(function() Library:Notify("Skin DB parse failed", 4) end)
        warn("[skins] parse failed", db)
        return
    end
    SkinState.DB = db
    SkinState.ready = true
    loadSelection()

    local lp = LocalPlayer
    local function hookContainer(container)
        if not container then return end
        container.ChildAdded:Connect(function(ch)
            if ch:IsA("Tool") then
                task.defer(function()
                    if SkinState.enabled then
                        pcall(applyTool, ch)
                    end
                    pcall(applyDisplay, "Knife")
                    pcall(applyDisplay, "Gun")
                end)
                -- re-apply when tool is equipped (Parent changes Character <-> Backpack)
                ch:GetPropertyChangedSignal("Parent"):Connect(function()
                    task.spawn(function()
                        if not SkinState.enabled then return end
                        task.wait(0.05)
                        local bp = LocalPlayer:FindFirstChild("Backpack")
                        local char = LocalPlayer.Character
                        if ch.Parent == char then
                            -- equipped: skin on tool handle, clear belt for that kind
                            pcall(applyTool, ch)
                            local kind = toolKind(ch)
                            if kind then
                                pcall(clearDisplay, kind)
                            end
                        elseif ch.Parent == bp then
                            pcall(applyTool, ch)
                            task.wait(0.08)
                            pcall(applyDisplay, "Knife")
                            pcall(applyDisplay, "Gun")
                        end
                        task.wait(0.15)
                        pcall(applyDisplay, "Knife")
                        pcall(applyDisplay, "Gun")
                    end)
                end)
            end
        end)
        container.ChildRemoved:Connect(function(ch)
            if ch:IsA("Tool") then
                -- don't clear if just moving between backpack/character
                task.defer(function()
                    if ch.Parent == LocalPlayer.Character or ch.Parent == LocalPlayer:FindFirstChild("Backpack") then
                        if SkinState.enabled then pcall(applyTool, ch) end
                    else
                        clearTool(ch)
                    end
                    pcall(applyDisplay, "Knife")
                    pcall(applyDisplay, "Gun")
                end)
            end
        end)
    end

    local bp = lp:FindFirstChild("Backpack") or lp:WaitForChild("Backpack", 8)
    hookContainer(bp)
    if bp then
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") then
                t:GetPropertyChangedSignal("Parent"):Connect(function()
                    task.defer(function()
                        if SkinState.enabled then pcall(applyTool, t) end
                        pcall(applyDisplay, "Knife")
                        pcall(applyDisplay, "Gun")
                    end)
                end)
            end
        end
    end

    lp.CharacterAdded:Connect(function(char)
        task.wait(0.5)
        hookContainer(char)
        -- watch DisplayRef changes
        for _, kind in ipairs({"Knife", "Gun"}) do
            local ref = char:FindFirstChild("DisplayRef" .. kind)
            if ref then
                ref:GetPropertyChangedSignal("Value"):Connect(function()
                    task.delay(0.25, function() pcall(applyDisplay, kind) end)
                end)
            end
            char.ChildAdded:Connect(function(child)
                if child.Name == "DisplayRef" .. kind then
                    task.delay(0.25, function() pcall(applyDisplay, kind) end)
                    child:GetPropertyChangedSignal("Value"):Connect(function()
                        task.delay(0.25, function() pcall(applyDisplay, kind) end)
                    end)
                end
            end)
        end
        if SkinState.enabled then refreshAll() end
    end)
    if lp.Character then
        hookContainer(lp.Character)
        if SkinState.enabled then refreshAll() end
    end

    local count = 0
    for _ in pairs(db) do count += 1 end
    pcall(function() Library:Notify("Skins ready (" .. count .. ")", 3) end)
end

task.defer(function()
    task.wait(1.2)
    pcall(bootSkins)
end)

local SkinBox = Tabs.Visuals:AddLeftGroupbox("Weapon Skins")
SkinBox:AddToggle("SkinChanger_On", {
    Text = "Enable Skin Changer",
    Default = false,
    Tooltip = "Client-side weapon skins (you see them)",
    Callback = function(v)
        SkinState.enabled = v
        saveSelection()
        if v then
            -- sync selection from current dropdown labels
            pcall(function()
                local kl = Options.Skin_Knife and Options.Skin_Knife.Value
                local gl = Options.Skin_Gun and Options.Skin_Gun.Value
                if type(kl) == "string" and KnifeMap[kl] then SkinState.selected.Knife = KnifeMap[kl] end
                if type(gl) == "string" and GunMap[gl] then SkinState.selected.Gun = GunMap[gl] end
            end)
            task.defer(function()
                clearAllSkins()
                refreshAll()
            end)
        else
            clearAllSkins()
        end
    end,
})
SkinBox:AddToggle("Skin_KnifeBelt", {
    Text = "Knife On Belt",
    Default = false,
    Tooltip = "Show knife skin on hip when unequipped",
    Callback = function(v)
        SkinState.knifeBelt = v
        saveSelection()
        if SkinState.enabled then
            pcall(applyDisplay, "Knife")
        end
    end,
})
SkinBox:AddDropdown("Skin_Knife", {
    Text = "Knife Skin",
    Default = KnifeLabels[1] or "",
    Values = KnifeLabels,
    Searchable = true,
    MaxVisibleDropdownItems = 12,
    Tooltip = "Search by name (Vampire's Axe, Celestial, ...)",
    Callback = function(label)
        SkinState.selected.Knife = KnifeMap[label]
        saveSelection()
        if SkinState.enabled then
            clearAllSkins()
            refreshAll()
        end
    end,
})
SkinBox:AddDropdown("Skin_Gun", {
    Text = "Gun Skin",
    Default = GunLabels[1] or "",
    Values = GunLabels,
    Searchable = true,
    MaxVisibleDropdownItems = 12,
    Tooltip = "Search by name (Gingerscope, Harvester, Icepiercer, ...)",
    Callback = function(label)
        SkinState.selected.Gun = GunMap[label]
        saveSelection()
        if SkinState.enabled then
            clearAllSkins()
            refreshAll()
        end
    end,
})
SkinBox:AddButton({
    Text = "Reapply Skins",
    Func = function()
        if not SkinState.ready then
            pcall(function() Library:Notify("Skins not loaded yet", 2) end)
            return
        end
        clearAllSkins()
        if SkinState.enabled then refreshAll() end
        pcall(function() Library:Notify("Skins reapplied", 2) end)
    end,
    Tooltip = "Force rebuild knife/gun visuals",
})
SkinBox:AddButton({
    Text = "Reset Knife Skin",
    Func = function()
        SkinState.selected.Knife = nil
        saveSelection()
        for tool, entry in pairs(SkinState.tools) do
            if entry.kind == "Knife" then clearTool(tool) end
        end
        clearDisplay("Knife")
    end,
}):AddButton({
    Text = "Reset Gun Skin",
    Func = function()
        SkinState.selected.Gun = nil
        saveSelection()
        for tool, entry in pairs(SkinState.tools) do
            if entry.kind == "Gun" then clearTool(tool) end
        end
        clearDisplay("Gun")
    end,
})



end
__rndm_scope_skins()


local function __rndm_scope_map_visuals()
-- ============================================================
-- MAP VISUALS (Pulse-style shaders / materials / weather)
-- ============================================================
local Lighting = game:GetService("Lighting")
local MaterialService = game:GetService("MaterialService")

local VISUAL_MATERIALS = { ["HD Realistic"] = { Concrete = { "10443938843", "10443939759", "10443936610",
"10443935964", 10 }, Brick = { "11286302911", "11286304351", "11286305553", "", 10 }, Cobblestone = { "9809148719", "9809147846", "9809147255",
"8474851245", 8 }, Slate = { "11257042356", "11257043180", "11257043424", "", 10 }, Wood = { "10410998493", "10410996854", "10410996270",
"10410994829", 10 }, WoodPlanks = { "10966335665", "9342344580", "9413505842", "9315036917", 4 }, Metal = { "9718503974", "9718569957",
"9718503496", "9718503824", 1 }, DiamondPlate = { "10411448016", "10411447332", "10411446173", "10411446410", 10 }, Pebble = { "9238988114",
"9238996950", "9238997838", "9238989428", 10 }, Marble = { "11257068609", "11257068991", "11257069244", "", 10 }, Granite = { "10443648556",
"10443646185", "10443646640", "10443646034", 10 }, Pavement = { "11286723960", "11286724430", "11286724743", "", 10 }, Asphalt = { "10443946973",
"10443947640", "10443945728", "10443943667", 10 }, Fabric = { "11257395053", "11257395673", "11257395332", "", 10 }, Sand = { "11264837385",
"11264839079", "11264837911", "", 10 } }, ["HD Worn"] = { Concrete = { "10443872402", "10443873501", "10443871824", "10443869736",
10 }, Brick = { "11286485395", "11286488992", "11286488283", "", 10 }, Cobblestone = { "10438628866", "10438630133", "10438627717",
"10438625307", 10 }, Slate = { "11257048246", "11257049051", "11257048107", "", 10 }, Wood = { "10410966681", "10410967489", "10410967165",
"10410965264", 10 }, WoodPlanks = { "10411259989", "10411261300", "10411259790", "10411258647", 10 }, Metal = { "10411439815", "10411439389",
"10411439482", "10411438561", 10 }, DiamondPlate = { "10411461737", "10411459708", "10411460007", "10411461091", 10 }, Pebble = { "11264912848",
"11264913303", "11264913449", "", 10 }, Marble = { "11257084331", "11257084469", "11257084659", "", 10 }, Granite = { "10443624631",
"10443624946", "10443624251", "10443621368", 10 }, Pavement = { "11286615368", "11286615336", "11286615689", "", 10 }, Asphalt = { "10443961930",
"10443960967", "10443961048", "10443957944", 10 }, Fabric = { "11257368544", "11257368931", "11257368858", "", 10 }, Sand = { "11264963943",
"11264966098", "11264966925", "", 10 } }, ["HD Wet"] = { Concrete = { "8785389518", "8785388974", "10696235306", "8785389135", 10 },
Brick = { "11286302911", "11286304351", "11286305553", "", 10 }, Cobblestone = { "9809148719", "", "9781671574", "9781989836", 8 },
Slate = { "11257042356", "11257043180", "11257043424", "", 10 }, Wood = { "10410998493", "10410996854", "10410996270", "10410994829",
10 }, WoodPlanks = { "10966178956", "8387480942", "8387481676", "8378675659", 4 }, Metal = { "10434694300", "10434693710", "10434693479",
"10434693088", 10 }, DiamondPlate = { "10411448016", "10411447332", "10411446173", "10411446410", 10 }, Pebble = { "9812112815", "",
"9781671574", "9781989836", 6 }, Marble = { "18860609525", "18860610576", "18860611250", "18860609910", 10 }, Granite = { "18820825843",
"18820831781", "18820832525", "18820830116", 10 }, Pavement = { "9809148719", "", "9781671574", "9781989836", 8 }, Asphalt = { "9812112815",
"", "9781671574", "9781989836", 6 }, Fabric = { "11257395053", "11257395673", "11257395332", "", 10 }, Sand = { "9812112815", "",
"9781671574", "9781989836", 6 } } }

local MAP_PRESETS = {
    Original = nil,
    Cinematic = {
        ambient = Color3.fromRGB(220, 250, 255), outdoor = Color3.fromRGB(90, 120, 140),
        brightness = 2.3, clock = 15.6, exposure = 0.1,
        fogOn = true, fogStart = 70, fogEnd = 650, fogColor = Color3.fromRGB(52, 74, 88),
        bloom = true, bloomInt = 0.28, bloomSize = 24, bloomThresh = 1.3,
        rays = true, raysInt = 0.07, raysSpread = 0.7,
        cc = true, contrast = 0.22, saturation = 0.04, tint = Color3.fromRGB(255, 240, 222),
        atmos = true, density = 0.32, haze = 1.5, glare = 0.12,
        shiftBottom = Color3.fromRGB(18, 46, 62),
    },
    Night = {
        ambient = Color3.fromRGB(40, 50, 80), outdoor = Color3.fromRGB(30, 40, 70),
        brightness = 1.2, clock = 0.5, exposure = 0.2,
        fogOn = true, fogStart = 40, fogEnd = 400, fogColor = Color3.fromRGB(20, 30, 50),
        bloom = true, bloomInt = 0.25, bloomSize = 20, bloomThresh = 0.9,
        rays = false, raysInt = 0, raysSpread = 0.5,
        cc = true, contrast = 0.15, saturation = -0.1, tint = Color3.fromRGB(180, 200, 255),
        atmos = true, density = 0.4, haze = 0.5, glare = 0.05,
        shiftBottom = Color3.fromRGB(5, 8, 20),
    },
    Frostbite = {
        ambient = Color3.fromRGB(90, 120, 170), outdoor = Color3.fromRGB(70, 100, 150),
        brightness = 1.4, clock = 9, exposure = 0.05,
        fogOn = true, fogStart = 20, fogEnd = 280, fogColor = Color3.fromRGB(120, 150, 190),
        bloom = true, bloomInt = 0.22, bloomSize = 24, bloomThresh = 1.3,
        rays = true, raysInt = 0.04, raysSpread = 0.7,
        cc = true, contrast = 0.18, saturation = -0.15, tint = Color3.fromRGB(180, 200, 230),
        atmos = true, density = 0.48, haze = 2.4, glare = 0.1,
        shiftBottom = Color3.fromRGB(8, 16, 40), weather = "Snow",
    },
    Blizzard = {
        ambient = Color3.fromRGB(200, 210, 220), outdoor = Color3.fromRGB(190, 200, 220),
        brightness = 1.8, clock = 12, exposure = 0.2,
        fogOn = true, fogStart = 5, fogEnd = 120, fogColor = Color3.fromRGB(220, 230, 240),
        bloom = true, bloomInt = 0.2, bloomSize = 20, bloomThresh = 1.3,
        rays = false, raysInt = 0, raysSpread = 0.5,
        cc = true, contrast = 0.1, saturation = -0.15, tint = Color3.fromRGB(230, 240, 255),
        atmos = true, density = 0.55, haze = 2.5, glare = 0.1,
        shiftBottom = Color3.fromRGB(40, 50, 70), weather = "Snow",
    },
    ["Rainy Night"] = {
        ambient = Color3.fromRGB(50, 60, 80), outdoor = Color3.fromRGB(40, 50, 70),
        brightness = 1.4, clock = 21, exposure = 0.15,
        fogOn = true, fogStart = 40, fogEnd = 320, fogColor = Color3.fromRGB(40, 50, 70),
        bloom = true, bloomInt = 0.3, bloomSize = 24, bloomThresh = 1.0,
        rays = false, raysInt = 0, raysSpread = 0.5,
        cc = true, contrast = 0.18, saturation = -0.2, tint = Color3.fromRGB(180, 200, 230),
        atmos = true, density = 0.42, haze = 1.4, glare = 0.08,
        shiftBottom = Color3.fromRGB(5, 10, 20), weather = "Rain", materials = "HD Wet",
    },
    Retrowave = {
        ambient = Color3.fromRGB(60, 20, 80), outdoor = Color3.fromRGB(40, 10, 60),
        brightness = 2.0, clock = 20, exposure = 0.2,
        fogOn = true, fogStart = 80, fogEnd = 600, fogColor = Color3.fromRGB(80, 20, 100),
        bloom = true, bloomInt = 0.8, bloomSize = 45, bloomThresh = 0.6,
        rays = true, raysInt = 0.1, raysSpread = 1,
        cc = true, contrast = 0.3, saturation = 0.5, tint = Color3.fromRGB(255, 100, 200),
        atmos = true, density = 0.3, haze = 1.5, glare = 0.3,
        shiftBottom = Color3.fromRGB(0, 40, 60),
    },
    Abyss = {
        ambient = Color3.fromRGB(10, 20, 40), outdoor = Color3.fromRGB(5, 10, 30),
        brightness = 0.8, clock = 0, exposure = 0.3,
        fogOn = true, fogStart = 5, fogEnd = 150, fogColor = Color3.fromRGB(5, 10, 25),
        bloom = true, bloomInt = 0.5, bloomSize = 35, bloomThresh = 0.8,
        rays = false, raysInt = 0, raysSpread = 0.5,
        cc = true, contrast = 0.35, saturation = -0.3, tint = Color3.fromRGB(100, 140, 255),
        atmos = true, density = 0.6, haze = 0.8, glare = 0.05,
        shiftBottom = Color3.fromRGB(0, 0, 10),
    },
}

local MapVis = {
    enabled = false, preset = "Original", strength = 100,
    materials = "Game", weather = "Off", weatherAmount = 40,
    effects = {}, materialPrevious = {}, materialVariants = {},
    weatherFolder = nil, coreSaved = nil, _weatherConn = nil,
}

local function snapshotCore()
    if MapVis.coreSaved then return end
    MapVis.coreSaved = {}
    for _, prop in ipairs({
        "Ambient", "OutdoorAmbient", "Brightness", "ClockTime", "ExposureCompensation",
        "FogStart", "FogEnd", "FogColor", "GlobalShadows",
    }) do
        local ok, val = pcall(function() return Lighting[prop] end)
        if ok then MapVis.coreSaved[prop] = val end
    end
end

local function restoreCore()
    for name, obj in pairs(MapVis.effects) do
        if obj and obj.Parent then pcall(function() obj:Destroy() end) end
    end
    table.clear(MapVis.effects)
    local s = MapVis.coreSaved
    if s then
        for prop, val in pairs(s) do
            pcall(function() Lighting[prop] = val end)
        end
    end
end

local function ensureEffect(className, name)
    local existing = Lighting:FindFirstChild(name)
    if existing and existing.ClassName == className then
        MapVis.effects[name] = existing
        return existing
    end
    if existing then pcall(function() existing:Destroy() end) end
    local obj = Instance.new(className)
    obj.Name = name
    obj.Parent = Lighting
    MapVis.effects[name] = obj
    return obj
end

local function clearMaterials()
    for material, value in pairs(MapVis.materialPrevious) do
        pcall(function() MaterialService:SetBaseMaterialOverride(Enum.Material[material], value) end)
    end
    for _, variant in ipairs(MapVis.materialVariants) do
        pcall(function() variant:Destroy() end)
    end
    table.clear(MapVis.materialPrevious)
    table.clear(MapVis.materialVariants)
end

local function applyMaterials(packName)
    clearMaterials()
    if not packName or packName == "Game" then return end
    local materials = VISUAL_MATERIALS[packName]
    if not materials then return end
    for material, maps in pairs(materials) do
        pcall(function()
            local variant = Instance.new("MaterialVariant")
            variant.Name = "RndmHD_" .. material
            variant.BaseMaterial = Enum.Material[material]
            local props = {"ColorMap", "NormalMap", "RoughnessMap", "MetalnessMap"}
            for index, property in ipairs(props) do
                if maps[index] and maps[index] ~= "" then
                    variant[property] = "rbxassetid://" .. tostring(maps[index])
                end
            end
            variant.StudsPerTile = maps[5] or 10
            variant.Parent = MaterialService
            table.insert(MapVis.materialVariants, variant)
            MapVis.materialPrevious[material] = MaterialService:GetBaseMaterialOverride(Enum.Material[material])
            MaterialService:SetBaseMaterialOverride(Enum.Material[material], variant.Name)
        end)
    end
end

local function clearWeather()
    if MapVis._weatherConn then
        pcall(function() MapVis._weatherConn:Disconnect() end)
        MapVis._weatherConn = nil
    end
    if MapVis.weatherFolder then
        pcall(function() MapVis.weatherFolder:Destroy() end)
        MapVis.weatherFolder = nil
    end
end

local function applyWeather(kind, amount)
    clearWeather()
    if not kind or kind == "Off" then return end
    local cam = workspace.CurrentCamera
    if not cam then return end
    local folder = Instance.new("Folder")
    folder.Name = "RndmWeatherFX"
    folder.Parent = cam
    MapVis.weatherFolder = folder
    local part = Instance.new("Part")
    part.Name = "EmitterHost"
    part.Anchored = true
    part.CanCollide = false
    part.Transparency = 1
    part.Size = Vector3.new(1, 1, 1)
    part.Parent = folder
    local att = Instance.new("Attachment")
    att.Parent = part
    local em = Instance.new("ParticleEmitter")
    em.Parent = att
    em.Enabled = true
    em.Rate = math.clamp((amount or 40) * 2, 10, 200)
    em.Lifetime = NumberRange.new(1.5, 3)
    em.LockedToPart = true
    em.SpreadAngle = Vector2.new(15, 15)
    if kind == "Rain" then
        em.Color = ColorSequence.new(Color3.fromRGB(180, 200, 255))
        em.Speed = NumberRange.new(40, 70)
        em.Size = NumberSequence.new(0.08, 0.02)
        em.Acceleration = Vector3.new(0, -60, 0)
        em.Transparency = NumberSequence.new(0.2, 1)
    elseif kind == "Snow" then
        em.Color = ColorSequence.new(Color3.new(1, 1, 1))
        em.Speed = NumberRange.new(8, 18)
        em.Size = NumberSequence.new(0.25, 0.1)
        em.Acceleration = Vector3.new(0, -10, 0)
        em.RotSpeed = NumberRange.new(-30, 30)
        em.Transparency = NumberSequence.new(0.1, 1)
    elseif kind == "Ash" then
        em.Color = ColorSequence.new(Color3.fromRGB(80, 80, 80))
        em.Speed = NumberRange.new(5, 12)
        em.Size = NumberSequence.new(0.2, 0.05)
        em.Acceleration = Vector3.new(2, -8, 0)
        em.Transparency = NumberSequence.new(0.3, 1)
    elseif kind == "Dust" then
        em.Color = ColorSequence.new(Color3.fromRGB(210, 170, 100))
        em.Speed = NumberRange.new(10, 25)
        em.Size = NumberSequence.new(0.4, 0.1)
        em.Acceleration = Vector3.new(15, -5, 0)
        em.Transparency = NumberSequence.new(0.4, 1)
    end
    MapVis._weatherConn = RunService.RenderStepped:Connect(function()
        if not part.Parent then return end
        local c = workspace.CurrentCamera
        if c then part.CFrame = c.CFrame * CFrame.new(0, 10, -5) end
    end)
end

local function applyPreset(name)
    snapshotCore()
    restoreCore()
    clearWeather()
    if not MapVis.enabled or not name or name == "Original" then
        clearMaterials()
        return
    end
    local p = MAP_PRESETS[name]
    if not p then return end
    local strength = math.clamp((MapVis.strength or 100) / 100, 0, 1)
    local core = MapVis.coreSaved or {}
    local function mixNum(orig, target)
        orig = tonumber(orig) or target
        return orig + (target - orig) * strength
    end
    local function mixCol(orig, target)
        if typeof(orig) ~= "Color3" then return target end
        return orig:Lerp(target, strength)
    end

    Lighting.Ambient = mixCol(core.Ambient, p.ambient)
    Lighting.OutdoorAmbient = mixCol(core.OutdoorAmbient, p.outdoor)
    Lighting.Brightness = mixNum(core.Brightness, p.brightness)
    Lighting.ClockTime = p.clock
    Lighting.ExposureCompensation = mixNum(core.ExposureCompensation, p.exposure)
    if p.fogOn then
        Lighting.FogStart = mixNum(core.FogStart, p.fogStart)
        Lighting.FogEnd = mixNum(core.FogEnd, p.fogEnd)
        Lighting.FogColor = mixCol(core.FogColor, p.fogColor)
    end
    if p.bloom then
        local bloom = ensureEffect("BloomEffect", "RndmBloom")
        bloom.Enabled = true
        bloom.Intensity = p.bloomInt * strength
        bloom.Size = p.bloomSize
        bloom.Threshold = p.bloomThresh
    end
    if p.rays then
        local rays = ensureEffect("SunRaysEffect", "RndmRays")
        rays.Enabled = true
        rays.Intensity = p.raysInt * strength
        rays.Spread = p.raysSpread
    end
    if p.cc then
        local cc = ensureEffect("ColorCorrectionEffect", "RndmCC")
        cc.Enabled = true
        cc.Contrast = p.contrast * strength
        cc.Saturation = p.saturation * strength
        cc.TintColor = mixCol(Color3.new(1, 1, 1), p.tint)
    end
    if p.atmos then
        local at = ensureEffect("Atmosphere", "RndmAtmosphere")
        at.Density = p.density * strength
        at.Offset = 0.1
        at.Haze = p.haze * strength
        at.Glare = p.glare * strength
        at.Color = p.fogColor or Color3.fromRGB(200, 210, 230)
        at.Decay = p.shiftBottom or Color3.fromRGB(50, 50, 70)
    end
    if p.vignette then
        local blur = ensureEffect("BlurEffect", "RndmVignetteBlur")
        blur.Enabled = true
        blur.Size = 4 * p.vignette * strength
    end

    local mat = MapVis.materials
    if (not mat or mat == "Game") and p.materials then mat = p.materials end
    if mat and mat ~= "Game" then applyMaterials(mat) else clearMaterials() end

    local weather = MapVis.weather
    if (not weather or weather == "Off") and p.weather then weather = p.weather end
    if weather and weather ~= "Off" then applyWeather(weather, MapVis.weatherAmount) end
end

local function setMapEnabled(on)
    MapVis.enabled = on
    if on then
        applyPreset(MapVis.preset)
    else
        clearWeather()
        restoreCore()
        clearMaterials()
    end
end

local MapBox = Tabs.Visuals:AddRightGroupbox("Map Shaders")
MapBox:AddToggle("MapVis_On", {
    Text = "Enable Map Visuals",
    Default = false,
    Tooltip = "Lighting, atmosphere, bloom, materials, weather — changes how the map looks",
    Callback = function(v)
        if v and (not MapVis.preset or MapVis.preset == "") then
            MapVis.preset = "Original"
        end
        setMapEnabled(v)
    end,
})
local MapDep = MapBox:AddDependencyBox()
local presetNames = {
    "Original", "Cinematic", "Night", "Frostbite", "Blizzard",
    "Rainy Night", "Retrowave", "Abyss",
}
MapDep:AddDropdown("MapVis_Preset", {
    Text = "Look / Preset",
    Values = presetNames,
    Default = 1,
    Searchable = true,
    MaxVisibleDropdownItems = 12,
    Tooltip = "Full map look (Pulse-style shaders)",
    Callback = function(v)
        MapVis.preset = v
        if MapVis.enabled then applyPreset(v) end
    end,
})
MapDep:AddSlider("MapVis_Strength", {
    Text = "Strength", Default = 100, Min = 0, Max = 100, Rounding = 0, Suffix = "%",
    Callback = function(v)
        MapVis.strength = v
        if MapVis.enabled then applyPreset(MapVis.preset) end
    end,
})
-- Material Pack + Weather controls removed; presets that want their own weather
-- (e.g. Frostbite/Blizzard snow, Rainy Night) still apply it automatically.
MapDep:AddButton({
    Text = "Reapply Map Visuals",
    Func = function()
        if MapVis.enabled then applyPreset(MapVis.preset) end
        pcall(function() Library:Notify("Map visuals reapplied", 2) end)
    end,
}):AddButton({
    Text = "Reset To Game Default",
    Func = function()
        MapVis.preset = "Original"
        setMapEnabled(false)
        if Toggles and Toggles.MapVis_On then
            pcall(function() Toggles.MapVis_On:SetValue(false) end)
        end
        pcall(function() Library:Notify("Map visuals reset", 2) end)
    end,
})
--MapDep:SetupDependencies({ { Toggles.MapVis_On, true } })

local QuickBox = Tabs.Visuals:AddRightGroupbox("Quick Lighting")
QuickBox:AddToggle("Vis_Fullbright", {
    Text = "Fullbright", Default = false,
    Callback = function(v)
        snapshotCore()
        if v then
            -- toned down from pure-white max brightness, still lights everything evenly
            Lighting.Ambient = Color3.fromRGB(195, 195, 195)
            Lighting.OutdoorAmbient = Color3.fromRGB(195, 195, 195)
            Lighting.Brightness = 1.5
            Lighting.GlobalShadows = false
        elseif MapVis.enabled then
            applyPreset(MapVis.preset)
        elseif MapVis.coreSaved then
            Lighting.Ambient = MapVis.coreSaved.Ambient
            Lighting.OutdoorAmbient = MapVis.coreSaved.OutdoorAmbient
            Lighting.Brightness = MapVis.coreSaved.Brightness
            Lighting.GlobalShadows = MapVis.coreSaved.GlobalShadows
        end
    end,
})
QuickBox:AddToggle("Vis_NightMode", {
    Text = "Night Mode", Default = false,
    Tooltip = "Quick time-of-day switch to night, independent of the Look/Preset system",
    Callback = function(v)
        snapshotCore()
        if v then
            Lighting.ClockTime = 0
            Lighting.GeographicLatitude = 0
        elseif MapVis.enabled then
            applyPreset(MapVis.preset)
        elseif MapVis.coreSaved then
            Lighting.ClockTime = MapVis.coreSaved.ClockTime
        end
    end,
})
QuickBox:AddToggle("Vis_NoFog", {
    Text = "No Fog", Default = false,
    Callback = function(v)
        snapshotCore()
        if v then
            Lighting.FogStart = 1e6
            Lighting.FogEnd = 1e6
        elseif MapVis.enabled then
            applyPreset(MapVis.preset)
        elseif MapVis.coreSaved then
            Lighting.FogStart = MapVis.coreSaved.FogStart
            Lighting.FogEnd = MapVis.coreSaved.FogEnd
        end
    end,
})
QuickBox:AddToggle("Vis_NoShadows", {
    Text = "Disable Shadows", Default = false,
    Callback = function(v)
        snapshotCore()
        Lighting.GlobalShadows = not v
    end,
})



end
__rndm_scope_map_visuals()



local function __rndm_scope_char_ff()
-- Character becomes ForceField material (Visuals tab)
local CharFF = {
    on = false,
    color = Color3.fromRGB(74, 43, 255),
    saved = {}, -- [BasePart] = {Material=, Color=, Transparency=}
}

local function restoreCharFF()
    for part, data in pairs(CharFF.saved) do
        if part and part.Parent then
            pcall(function()
                part.Material = data.Material
                part.Color = data.Color
                part.Transparency = data.Transparency
            end)
        end
    end
    table.clear(CharFF.saved)
end

local function applyCharFF(char)
    restoreCharFF()
    if not CharFF.on or not char then return end
    -- Body ForceField only — color from picker (default #4b2cff)
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
            CharFF.saved[part] = {
                Material = part.Material,
                Color = part.Color,
                Transparency = part.Transparency,
            }
            pcall(function()
                part.Material = Enum.Material.ForceField
                part.Color = CharFF.color
                part.Transparency = 0
            end)
        end
    end
end

LocalPlayer.CharacterAdded:Connect(function(char)
    task.wait(0.4)
    if CharFF.on then applyCharFF(char) end
end)

local FFBox = Tabs.Visuals:AddLeftGroupbox("Character FX")
FFBox:AddToggle("Vis_CharFF", {
    Text = "ForceField Body",
    Default = false,
    Tooltip = "Your character parts become ForceField (#4b2cff default)",
    Callback = function(v)
        CharFF.on = v
        if v then
            applyCharFF(LocalPlayer.Character)
        else
            restoreCharFF()
        end
    end,
})
FFBox:AddLabel("FF Color"):AddColorPicker("Vis_CharFFColor", {
    Default = Color3.fromRGB(74, 43, 255),
    Title = "ForceField Color",
    Callback = function(c)
        CharFF.color = c
        if CharFF.on then
            for part in pairs(CharFF.saved) do
                if part and part.Parent then
                    pcall(function() part.Color = c end)
                end
            end
        end
    end,
})

end
__rndm_scope_char_ff()

-- ============================================================
-- Trade Value Helper (always on — not a menu toggle)
-- supremevalues.com badges on trade / inventory
-- ============================================================
local function __rndm_scope_trade()
local TradeValues = {}
TradeValues.categories = {"godlies", "chromas", "ancients", "legendaries", "rares", "uncommons", "commons", "vintages", "misc", "pets"}
TradeValues.minimum = {godlies = 80, chromas = 30, commons = 150, uncommons = 100, rares = 80, legendaries = 40, ancients = 8, pets = 40}
TradeValues.rarities = {godlies = "Godly", ancients = "Ancient", legendaries = "Legendary", rares = "Rare", uncommons = "Uncommon", commons = "Common", vintages = "Classic"}
function TradeValues.normalize(value)
	return (string.lower(tostring(value or "")):gsub("[^%w]", ""))
end
function TradeValues.assetId(value)
	local id
	for match in tostring(value or ""):gmatch("%d%d%d%d%d+") do id = match end
	return id
end
function TradeValues.text(value)
	local text = tostring(value or "")
	local function codepoint(value, base)
		local number = tonumber(value, base)
		if not number or number >= 1114112 or number >= 0xD800 and number <= 0xDFFF then return "" end
		return utf8.char(number)
	end
	return (text:gsub("<[^>]+>", " "):gsub("&#(%d+);", function(value) return codepoint(value, 10) end)
		:gsub("&#[xX](%x+);", function(value) return codepoint(value, 16) end):gsub("&amp;", "&"):gsub("&quot;", '"')
		:gsub("&apos;", "'"):gsub("&nbsp;", " "):gsub("&lt;", "<"):gsub("&gt;", ">")
		:gsub("%s+", " "):match("^%s*(.-)%s*$"))
end
function TradeValues.parse(category, html, yieldTask)
	local result, cursor, scanned = {}, 1, 0
	while true do
		local first = html:find('<div class="itemcolumn"', cursor, true)
		if not first then break end
		local nextItem = html:find('<div class="itemcolumn"', first + 23, true)
		local item = html:sub(first, (nextItem or #html + 1) - 1)
		cursor = nextItem or #html + 1
		scanned += 1
		if yieldTask and scanned % 60 == 0 then yieldTask() end
		local value = tonumber(item:match('data%-value="([%d%.]+)"') or "")
		local name = item:match('<div class="itemhead">(.-)</div>')
		local origin = TradeValues.text(item:match('class="itemorigin">([^<]*)<') or "")
		if value and value < 500000 and name and not origin:find("Deletion", 1, true) then
			table.insert(result, {c = category, n = TradeValues.text(name), v = value, y = item:match('data%-year="(%d%d%d%d)"'),
				e = item:match('data%-event="([^"]+)"'), o = origin ~= "" and origin or nil,
				cl = item:match("Class %- <b>([^<]+)</b>"), dm = item:match('data%-demand="(%d+)"')})
		end
	end
	return result
end
function TradeValues.candidates(index, name, category, chroma)
	local result = {}
	local function eligible(entry)
		local item = entry.item
		if entry.kind == "p" then return (item.Chroma == true) == chroma and (category == "pets" or category == "chromas") end
		if category == "pets" then return false end
		if chroma then return item.Chroma == true end
		if item.Chroma then return false end
		if category == "misc" then return item.ItemType == "Misc" or item.Rarity == "Christmas" or item.Rarity == "Halloween" end
		return item.Rarity == TradeValues.rarities[category]
	end
	local prefix = category == "pets" and "pet:" or ""
	for _, entry in ipairs(index[prefix .. TradeValues.normalize(name)] or {}) do if eligible(entry) then table.insert(result, entry) end end
	if chroma and #result == 0 then
		for _, entry in ipairs(index["pet:" .. TradeValues.normalize(name)] or {}) do if eligible(entry) then table.insert(result, entry) end end
	end
	return result
end
function TradeValues.filter(entries, predicate)
	local filtered = {}
	for _, entry in ipairs(entries) do if predicate(entry.item) then table.insert(filtered, entry) end end
	return #filtered > 0 and filtered or entries
end
function TradeValues.build(items, database, yieldTask)
	if type(database) ~= "table" or type(database.Item) ~= "table" then return nil end
	local weapons, pets = database.Item, type(database.Pets) == "table" and database.Pets or {}
	local index, petEntries = {}, {}
	local function addIndex(name, entry)
		index[name] = index[name] or {}
		table.insert(index[name], entry)
	end
	for id, item in pairs(weapons) do
		if type(item) ~= "table" then continue end
		local name = tostring(item.ItemName or item.Name or "")
		local entry = {kind = "i", id = tostring(id), item = item}
		addIndex(TradeValues.normalize(name), entry)
		local withoutYear = name:gsub("%s*%d%d%d%d%s*$", "")
		if withoutYear ~= name then addIndex(TradeValues.normalize(withoutYear), entry) end
	end
	for id, item in pairs(pets) do
		if type(item) ~= "table" then continue end
		local entry = {kind = "p", id = tostring(id), item = item}
		addIndex("pet:" .. TradeValues.normalize(item.Name), entry)
		table.insert(petEntries, entry)
	end
	local byKey, count = {}, 0
	for itemIndex, value in ipairs(items) do
		if yieldTask and itemIndex % 150 == 0 then yieldTask() end
		local category, amount = value.c, tonumber(value.v)
		if type(category) ~= "string" or not amount then continue end
		local name, kind = tostring(value.n or ""), nil
		local base, suffix = name:match("^(.-)%s*%((%a+)%)%s*$")
		if base and (suffix == "Knife" or suffix == "Gun") then name, kind = base, suffix end
		local year = value.y
		base, suffix = name:match("^(.-)%s*%((%d%d%d%d)%)%s*$")
		if base then name, year = base, suffix end
		if not year and value.o then year = tostring(value.o):match("(20%d%d)") end
		local chroma = category == "chromas"
		if chroma then name = name:gsub("^Chroma%s+", ""):gsub("^C%.%s+", "") end
		local aliases = {name}
		local wrapping = name:match("^(%a+) Papers$")
		if wrapping then table.insert(aliases, "Box of " .. wrapping .. " Wrapping Paper") end
		if name == "Ultra Wrap" then table.insert(aliases, "Box of Ultra Wrapping Paper") end
		if name:sub(-1) == "s" then table.insert(aliases, name:sub(1, -2)) end
		if category == "legendaries" then
			local short = name:match("^%S+%s+(.+)$")
			if short then table.insert(aliases, short) end
		end
		local matches = {}
		for _, alias in ipairs(aliases) do
			matches = TradeValues.candidates(index, alias, category, chroma)
			if #matches > 0 then break end
		end
		if category == "pets" and year then
			local correct = {}
			for _, entry in ipairs(matches) do if tostring(entry.item.Year or "") == tostring(year) then table.insert(correct, entry) end end
			if #correct == 0 then
				local prefix = TradeValues.normalize(name)
				for _, entry in ipairs(petEntries) do
					if TradeValues.normalize(entry.id):sub(1, #prefix) == prefix and tostring(entry.item.Year or "") == tostring(year) and not entry.item.Chroma then
						table.insert(correct, entry)
					end
				end
			end
			if #correct > 0 then matches = correct end
		end
		if kind then matches = TradeValues.filter(matches, function(item) return item.ItemType == kind end) end
		if #matches > 1 and value.cl then matches = TradeValues.filter(matches, function(item) return item.Rarity == value.cl end) end
		if #matches > 1 then
			local previous = matches
			if year then matches = TradeValues.filter(matches, function(item) return tostring(item.Year or "") == tostring(year) end) end
			if matches == previous then matches = TradeValues.filter(matches, function(item) return not item.Year end) end
		end
		if #matches > 1 then
			local previous = matches
			if value.e then matches = TradeValues.filter(matches, function(item) return tostring(item.Event or "") == value.e end) end
			if matches == previous then matches = TradeValues.filter(matches, function(item) return not item.Event end) end
		end
		for _, entry in ipairs(matches) do
			local key = entry.kind .. ":" .. entry.id
			local previous = byKey[key]
			if not previous then count += 1 end
			if not previous or previous.n >= #matches then byKey[key] = {v = amount, n = #matches} end
		end
	end
	local icon, chromaOf, byName = {}, {}, {}
	local function addIcon(item, key)
		local image = TradeValues.assetId(item.Image)
		if image and not icon[image] then icon[image] = key end
	end
	for id, item in pairs(weapons) do if type(item) == "table" then addIcon(item, "i:" .. tostring(id)) end end
	for id, item in pairs(weapons) do
		if type(item) == "table" and not item.Chroma and item.ItemID then
			local key = tostring(item.ItemID)
			if not icon[key] then icon[key] = "i:" .. tostring(id) end
		end
	end
	for id, item in pairs(pets) do if type(item) == "table" then addIcon(item, "p:" .. tostring(id)) end end
	for _, group in ipairs({{kind = "i", items = weapons, field = "ItemName"}, {kind = "p", items = pets, field = "Name"}}) do
		local regular = {}
		for id, item in pairs(group.items) do
			if type(item) ~= "table" or item.Chroma then continue end
			local key = TradeValues.normalize(item[group.field]) .. (group.kind == "i" and "|" .. tostring(item.ItemType) or "")
			if not regular[key] then regular[key] = group.kind .. ":" .. tostring(id) end
		end
		for id, item in pairs(group.items) do
			if type(item) ~= "table" then continue end
			local key = group.kind .. ":" .. tostring(id)
			local name = TradeValues.normalize(item[group.field])
			if item.Chroma then
				local base = regular[name .. (group.kind == "i" and "|" .. tostring(item.ItemType) or "")]
				if base then chromaOf[base] = key end
			end
			if byKey[key] then
				byName[name] = byName[name] or {}
				table.insert(byName[name], {key = key, chroma = item.Chroma == true})
			end
		end
	end
	return {byKey = byKey, icon = icon, chromaOf = chromaOf, byName = byName, n = count}
end
function TradeValues.format(value)
	if value >= 1000000 then return string.format("%.2fM", value / 1000000) end
	if value >= 10000 then return string.format("%.1fK", value / 1000) end
	if value >= 1000 then return string.format("%.2fK", value / 1000) end
	if value >= 100 then return tostring(math.floor(value + 0.5)) end
	if value >= 10 then return (string.format("%.1f", value):gsub("%.0$", "")) end
	return (string.format("%.2f", value):gsub("%.?0+$", ""))
end
function TradeValues.verdict(give, get)
	local difference = get - give
	if math.abs(difference) <= math.max(0.02 * math.max(give, get), 0.005) then return "even", nil end
	local sign = difference > 0 and "+" or "-"
	local percent = give > 0 and math.floor(math.abs(difference) / math.max(give, 0.0001) * 100 + 0.5) or nil
	return difference > 0 and "win" or "loss", sign .. TradeValues.format(math.abs(difference)) .. (percent and "  " .. sign .. math.min(percent, 99999) .. "%" or "")
end
function TradeValues.valueOf(state, tile, name)
	local mapped = state.mapped
	if not mapped then return nil end
	local tags = tile:FindFirstChild("Tags")
	local tag = tags and tags:FindFirstChild("Chroma")
	local chroma = tag ~= nil and tag.Visible == true
	local container = tile:FindFirstChild("Container")
	local icon = container and container:FindFirstChild("Icon")
	local id = icon and TradeValues.assetId(icon.Image)
	local key = id and mapped.icon[id]
	if key and chroma then key = mapped.chromaOf[key] or key end
	if key and mapped.byKey[key] then return mapped.byKey[key].v end
	for _, candidate in ipairs(mapped.byName[TradeValues.normalize(name)] or {}) do
		if candidate.chroma == chroma and mapped.byKey[candidate.key] then return mapped.byKey[candidate.key].v end
	end
	return nil
end
function TradeValues.database(state)
	local env = state.context.environment
	local ok, result = pcall(function()
		local database = state.context.storage:FindFirstChild("Database")
		local module = database and database:FindFirstChild("Sync")
		if module then return env.require(module) end
	end)
	return ok and result or nil
end
function TradeValues.readCache(state)
	local context, env = state.context, state.context.environment
	local ok, value = pcall(function()
		if not env.isfile("PulseHub/sv_values.json") then return nil end
		return context.http:JSONDecode(env.readfile("PulseHub/sv_values.json"))
	end)
	if not ok or type(value) ~= "table" or type(value.items) ~= "table" or not tonumber(value.t) then return nil end
	return value
end
function TradeValues.fetch(state)
	local env = state.context.environment
	local values = {}
	for _, category in ipairs(TradeValues.categories) do
		if not state.context.isAlive() then return nil end
		local url = "https://supremevalues.com/mm2/" .. category
		local ok, html = pcall(function() return env.game:HttpGet(url) end)
		if not ok or type(html) ~= "string" or #html <= 5000 or not html:find("itemcolumn", 1, true) then
			local success, response = pcall(env.request, {
				Url = url,
				Method = "GET",
				Headers = {
					Accept = "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
					["User-Agent"] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36",
				},
			})
			html = success and type(response) == "table" and (response.Body or response.body) or nil
		end
		if type(html) ~= "string" or #html <= 5000 or not html:find("itemcolumn", 1, true) then return nil end
		local entries = TradeValues.parse(category, html, env.task.wait)
		if #entries < (TradeValues.minimum[category] or 1) then return nil end
		for _, entry in ipairs(entries) do table.insert(values, entry) end
		env.task.wait(0.3)
	end
	return #values >= 650 and values or nil
end
function TradeValues.accept(state, timestamp, items, source)
	local mapping = TradeValues.build(items, TradeValues.database(state), state.context.environment.task.wait)
	if not mapping or mapping.n <= 300 then return false end
	state.mapped, state.status = mapping, "ok"
	state.t, state.n, state.src = tonumber(timestamp) or os.time(), mapping.n, source
	return true
end
function TradeValues.load(state, force)
	if state.busy then return end
	if not force and state.status == "ok" and os.time() - state.t < 7200 then return end
	if not force and os.clock() < state.nextTry then return end
	state.busy = true
	state.context.environment.task.spawn(function()
		local loaded = false
		pcall(function()
			local cached = TradeValues.readCache(state)
			if cached and not force and os.time() - cached.t < 7200 and state.status ~= "ok" then
				loaded = TradeValues.accept(state, cached.t, cached.items, "cache")
				if loaded then return end
			end
			local fresh = TradeValues.fetch(state)
			if fresh then
				local timestamp = os.time()
				pcall(function() state.context.environment.writefile("PulseHub/sv_values.json", state.context.http:JSONEncode({t = timestamp, items = fresh})) end)
				loaded = TradeValues.accept(state, timestamp, fresh, "site")
				if loaded then return end
			end
			if cached and (state.status ~= "ok" or cached.t > state.t) then loaded = TradeValues.accept(state, cached.t, cached.items, "old") end
		end)
		if loaded then state.tries, state.nextTry = 0, 0
		else
			if not state.mapped then state.status = "fail" end
			state.tries = math.min(state.tries + 1, 6)
			state.nextTry = os.clock() + 15 * 2 ^ state.tries
		end
		state.busy = false
	end)
end
function TradeValues.item(tile)
	local name = tile:FindFirstChild("ItemName")
	local label = name and name:FindFirstChild("Label")
	local text = label and label.Text or ""
	if text == "" or text:find("^Loading") then return nil, 1 end
	local container = tile:FindFirstChild("Container")
	local amount = container and container:FindFirstChild("Amount")
	local quantity = amount and amount:IsA("TextLabel") and tonumber(tostring(amount.Text):match("%d+")) or 1
	return text, quantity or 1
end
function TradeValues.label(state, parent, name, group)
	local env = state.context.environment
	local label = parent:FindFirstChild(name)
	if label and (not label:IsA("TextLabel") or label:GetAttribute("st") ~= "troll") then label:Destroy(); label = nil end
	if not label then
		label = env.Instance.new("TextLabel")
		label.Name, label.BackgroundColor3, label.BackgroundTransparency = name, env.Color3.fromRGB(10, 10, 14), 0.15
		label.TextColor3, label.TextStrokeTransparency = env.Color3.new(1, 1, 1), 0.45
		label.TextXAlignment, label.Font, label.TextSize = env.Enum.TextXAlignment.Left, env.Enum.Font.GothamBold, 14
		label.BorderSizePixel, label.ZIndex = 0, 61
		label:SetAttribute("st", "troll")
		label.Parent = parent
	end
	state.labels[label] = group
	return label
end
function TradeValues.scale(object)
	local current, scale = object, 1
	while current and not current:IsA("LayerCollector") do
		local ok, item = pcall(current.FindFirstChildOfClass, current, "UIScale")
		if ok and item then scale *= item.Scale end
		current = current.Parent
	end
	return math.max(scale, 0.05)
end
function TradeValues.badge(state, tile, value, force, group)
	local env = state.context.environment
	local container = tile:FindFirstChild("Container") or tile
	local label = container:FindFirstChild("__PulseIV")
	if value == nil and not force then if label then label.Visible = false end; return end
	label = TradeValues.label(state, container, "__PulseIV", group)
	local size = math.clamp(math.floor(container.AbsoluteSize.Y / TradeValues.scale(container) * 0.19 + 0.5), 14, 24)
	local text = value ~= nil and TradeValues.format(value) or "?"
	label.Position, label.Size, label.TextSize = env.UDim2.fromOffset(3, 3), env.UDim2.fromOffset(math.max(size * 2, #text * size * 0.65 + 14), size), math.max(10, math.floor(size * 0.86 + 0.5))
	label.Text, label.Visible = " " .. text, true
	label.TextColor3 = value ~= nil and env.Color3.new(1, 1, 1) or env.Color3.fromRGB(184, 186, 196)
end
function TradeValues.offer(state, offer, group)
	local container = offer and offer:FindFirstChild("Container")
	if not container then return 0, 0, 0 end
	local total, known, count = 0, 0, 0
	for _, tile in ipairs(container:GetChildren()) do
		if not tile:IsA("GuiObject") then continue end
		local name, quantity
		if tile.Visible then name, quantity = TradeValues.item(tile) end
		if not name then TradeValues.badge(state, tile, nil, false, group); continue end
		local value = TradeValues.valueOf(state, tile, name)
		count += quantity
		if value ~= nil then total += value * quantity; known += quantity end
		TradeValues.badge(state, tile, value, true, group)
	end
	return total, known, count
end
function TradeValues.summary(state, offer, total, known, count, verdict)
	if not offer then return end
	local label = offer:FindFirstChild("__PulseSum")
	if count == 0 then
		if label then label.Visible = false end
		local verdictLabel = offer:FindFirstChild("__PulseVerdict")
		if verdictLabel then verdictLabel.Visible = false end
		return
	end
	local env = state.context.environment
	label = TradeValues.label(state, offer, "__PulseSum", "trade")
	label.Position, label.Size, label.TextSize = env.UDim2.new(0.5, 0, 0, 5), env.UDim2.fromOffset(115, 24), 14
	label.Text, label.Visible = " " .. TradeValues.format(total) .. (known < count and " +?" or ""), true
	local result = offer:FindFirstChild("__PulseVerdict")
	if not verdict then if result then result.Visible = false end; return end
	result = TradeValues.label(state, offer, "__PulseVerdict", "trade")
	result.Position, result.Size, result.TextSize = env.UDim2.new(0.5, 120, 0, 5), env.UDim2.fromOffset(140, 24), 14
	result.Text, result.Visible = " " .. verdict, true
end
function TradeValues.tiles(state, root, group)
	local total = 0
	if not root then return total end
	state.tileCache = state.tileCache or setmetatable({}, {__mode = "k"})
	local now, cached = os.clock(), state.tileCache[root]
	local interval = group == "tradeInventory" and 1.2 or 2
	if not cached or now - cached.at >= interval then
		cached = {at = now, tiles = {}}
		for _, child in ipairs(root:GetDescendants()) do
			if child.Name ~= "ItemName" or not child:IsA("GuiObject") then continue end
			local tile = child.Parent
			if tile and tile:FindFirstChild("Container") then table.insert(cached.tiles, tile) end
		end
		state.tileCache[root] = cached
	end
	for _, tile in ipairs(cached.tiles) do
		if not tile.Parent or tile.Visible == false then continue end
		local name, quantity = TradeValues.item(tile)
		local value = name and TradeValues.valueOf(state, tile, name) or nil
		if value ~= nil then total += value * quantity end
		TradeValues.badge(state, tile, value, false, group)
	end
	return total
end
function TradeValues.visible(object)
	local current = object
	while current and current:IsA("GuiObject") do
		if not current.Visible then return false end
		current = current.Parent
	end
	if current and current:IsA("ScreenGui") then return current.Enabled end
	return current ~= nil
end
function TradeValues.clear(state, group)
	for label, owner in pairs(state.labels) do
		if group and owner ~= group then continue end
		pcall(function() label:Destroy() end)
		state.labels[label] = nil
	end
end
function TradeValues.playerGui(state)
	return state.context.player:FindFirstChildOfClass("PlayerGui")
end
function TradeValues.tradeGui(state)
	local gui = TradeValues.playerGui(state)
	if not gui then return nil end
	for _, name in ipairs({"TradeGUI", "TradeGUI_Phone"}) do
		local screen = gui:FindFirstChild(name)
		local container = screen and screen.Enabled and screen:FindFirstChild("Container")
		local trade = container and container:FindFirstChild("Trade")
		if trade and trade.Visible ~= false then return screen, container, trade end
	end
	return nil
end
function TradeValues.inventoryGui(state)
	local gui = TradeValues.playerGui(state)
	if not gui then return nil end
	for _, name in ipairs({"MainGUI", "MainMobile"}) do
		local screen = gui:FindFirstChild(name)
		local game = screen and screen.Enabled and screen:FindFirstChild("Game")
		local inventory = game and game:FindFirstChild("Inventory")
		if inventory and TradeValues.visible(inventory) then return inventory, name == "MainMobile" end
	end
	return nil
end
function TradeValues.tradePanel(state, container, give, get, knownGive, countGive, knownGet, countGet, inventory)
	local env = state.context.environment
	local panel = container:FindFirstChild("__PulsePanel")
	if panel and (not panel:IsA("Frame") or panel:GetAttribute("v") ~= 4) then panel:Destroy(); panel = nil end
	if not panel then
		panel = env.Instance.new("Frame")
		panel.Name, panel.BackgroundTransparency, panel.BorderSizePixel, panel.ZIndex = "__PulsePanel", 1, 0, 40
		panel.Position, panel.Size = env.UDim2.new(0, 12, 0, 8), env.UDim2.new(0.5, -24, 0.25, -14)
		panel:SetAttribute("v", 4)
		panel.Parent = container
		for _, entry in ipairs({{"GiveL", "Left"}, {"GiveV", "Left"}, {"GiveS", "Left"},
			{"GetL", "Right"}, {"GetV", "Right"}, {"GetS", "Right"}, {"Src", "Right"}, {"Inv", "Left"}, {"Verdict", "Center"}}) do
			local label = env.Instance.new("TextLabel")
			label.Name, label.BackgroundTransparency, label.BorderSizePixel, label.ZIndex = entry[1], 1, 0, 42
			label.TextColor3, label.TextXAlignment, label.Font = env.Color3.new(1, 1, 1), env.Enum.TextXAlignment[entry[2]], env.Enum.Font.GothamBold
			label.Parent = panel
		end
		for _, name in ipairs({"GiveLine", "GetLine"}) do
			local line = env.Instance.new("Frame")
			line.Name, line.BackgroundColor3, line.BorderSizePixel, line.ZIndex = name, env.Color3.fromRGB(226, 46, 58), 0, 42
			if name == "GetLine" then line.AnchorPoint = env.Vector2.new(1, 0) end
			line.Parent = panel
		end
		local face = env.Instance.new("ImageLabel")
		face.Name, face.AnchorPoint, face.BackgroundTransparency, face.ZIndex = "Face", env.Vector2.new(0.5, 0.5), 1, 42
		face.Image, face.ScaleType, face.Parent = "rbxthumb://type=Asset&id=9631028060&w=150&h=150", env.Enum.ScaleType.Fit, panel
	end
	state.labels[panel] = "trade"
	local uiScale = TradeValues.scale(panel)
	local width, height = panel.AbsoluteSize.X / uiScale, panel.AbsoluteSize.Y / uiScale
	if width < 40 or height < 30 then return end
	local texts = {"YOU GIVE", "YOU GET", "WIN", "LOSS", "FAIR", "items", "no value", "inventory", "min", "h"}
	local kind, difference = TradeValues.verdict(give, get)
	local result = ({win = texts[3], loss = texts[4], even = texts[5]})[kind]
	local function countLabel(count, known)
		return tostring(count) .. " " .. texts[6] .. (count > known and " · " .. (count - known) .. " " .. texts[7] or "")
	end
	local scale, sideWidth = height / 120, width * 0.36
	local function place(name, x, y, w, h, size, text)
		local label = panel:FindFirstChild(name)
		label.Position, label.Size, label.TextSize, label.Text = env.UDim2.fromOffset(math.floor(x), math.floor(y)),
			env.UDim2.fromOffset(math.floor(w), math.floor(h)), math.max(8, math.floor(size)), text
	end
	place("GiveL", 0, 4 * scale, sideWidth, 15 * scale, 14 * scale, texts[1])
	place("GiveV", 0, 18 * scale, sideWidth, 42 * scale, 44 * scale, TradeValues.format(give))
	place("GiveS", 0, 68 * scale, sideWidth, 14 * scale, 13 * scale, countLabel(countGive, knownGive))
	place("GetL", width - sideWidth, 4 * scale, sideWidth, 15 * scale, 14 * scale, texts[2])
	place("GetV", width - sideWidth, 18 * scale, sideWidth, 42 * scale, 44 * scale, TradeValues.format(get))
	place("GetS", width - sideWidth, 68 * scale, sideWidth, 14 * scale, 13 * scale, countLabel(countGet, knownGet))
	local lineWidth = math.floor(math.min(72, sideWidth * 0.5))
	local giveLine, getLine = panel:FindFirstChild("GiveLine"), panel:FindFirstChild("GetLine")
	giveLine.Position, giveLine.Size = env.UDim2.fromOffset(0, math.floor(62 * scale)), env.UDim2.fromOffset(lineWidth, 3)
	getLine.Position, getLine.Size = env.UDim2.fromOffset(math.floor(width), math.floor(62 * scale)), env.UDim2.fromOffset(lineWidth, 3)
	local face = panel:FindFirstChild("Face")
	local faceSize = math.floor(math.min(58 * scale, width * 0.16))
	face.Size, face.Position = env.UDim2.fromOffset(faceSize, faceSize), env.UDim2.fromOffset(math.floor(width / 2), math.floor(38 * scale))
	face.ImageTransparency, face.Rotation = countGive + countGet == 0 and 0.55 or (kind == "loss" and 0.45 or 0), kind == "win" and -8 or 0
	local verdict = panel:FindFirstChild("Verdict")
	place("Verdict", width * 0.32, 84 * scale, width * 0.36, 24 * scale, 14 * scale,
		result .. (difference and "  " .. difference or ""))
	verdict.Visible = countGive + countGet > 0
	verdict.TextColor3 = kind == "win" and env.Color3.fromRGB(40, 196, 104) or kind == "loss" and env.Color3.fromRGB(226, 46, 58) or env.Color3.new(1, 1, 1)
	local age = math.max(0, os.time() - state.t)
	local source = state.t > 0 and "supremevalues · " .. (age < 3600 and math.floor(age / 60) .. " " .. texts[9] or math.floor(age / 3600) .. " " .. texts[10]) or ""
	place("Src", width - sideWidth, 108 * scale, sideWidth, 12 * scale, 11 * scale, source)
	place("Inv", 0, 108 * scale, sideWidth, 12 * scale, 11 * scale, inventory > 0 and texts[8] .. " " .. TradeValues.format(inventory) or "")
	panel.Visible = true
end
function TradeValues.scanTrade(state)
	local screen, container, trade = TradeValues.tradeGui(state)
	if not screen then
		TradeValues.clear(state, "trade")
		TradeValues.clear(state, "tradeInventory")
		return
	end
	TradeValues.load(state, false)
	if state.status ~= "ok" then return end
	local yours, theirs = trade:FindFirstChild("YourOffer"), trade:FindFirstChild("TheirOffer")
	local give, knownGive, countGive = TradeValues.offer(state, yours, "trade")
	local get, knownGet, countGet = TradeValues.offer(state, theirs, "trade")
	local kind, difference = TradeValues.verdict(give, get)
	local labels = {win = "WIN", loss = "LOSS", even = "FAIR"}
	local verdict = labels[kind] .. (difference and "  " .. difference or "")
	TradeValues.summary(state, yours, give, knownGive, countGive)
	TradeValues.summary(state, theirs, get, knownGet, countGet, screen.Name == "TradeGUI_Phone" and verdict or nil)
	local inventory = 0
	local items = container:FindFirstChild("Items")
	local main = items and items:FindFirstChild("Main")
	if main and TradeValues.visible(main) then inventory = TradeValues.tiles(state, main, "tradeInventory") end
	if screen.Name ~= "TradeGUI_Phone" then TradeValues.tradePanel(state, container, give, get, knownGive, countGive, knownGet, countGet, inventory) end
end
function TradeValues.scanInventory(state)
	local inventory, mobile = TradeValues.inventoryGui(state)
	if not inventory then TradeValues.clear(state, "inventory"); return end
	TradeValues.load(state, false)
	if state.status ~= "ok" then return end
	local main = inventory:FindFirstChild("Main")
	local weapons, pets = main and main:FindFirstChild("Weapons"), main and main:FindFirstChild("Pets")
	local weaponTotal = TradeValues.tiles(state, weapons and weapons:FindFirstChild("Items"), "inventory")
	local petTotal = TradeValues.tiles(state, pets and pets:FindFirstChild("Items"), "inventory")
	local total = weaponTotal + petTotal
	local badge = inventory:FindFirstChild("__PulseInvBadge")
	if mobile or total <= 0 then if badge then badge.Visible = false end; return end
	local env = state.context.environment
	badge = TradeValues.label(state, inventory, "__PulseInvBadge", "inventory")
	badge.AnchorPoint, badge.Position, badge.Size = env.Vector2.new(0, 1), env.UDim2.new(0, 4, 0, -6), env.UDim2.fromOffset(360, 44)
	badge.Text, badge.TextSize, badge.Visible = " INVENTORY  " .. TradeValues.format(total) .. "   ·   weapons "
		.. TradeValues.format(weaponTotal) .. "   ·   pets " .. TradeValues.format(petTotal), 15, true
end

-- Always-on install (no toggle)
do
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local oldGui = pg and pg:FindFirstChild("__PulseTradeGUI")
	if oldGui then oldGui:Destroy() end
	local state = {
		context = {
			player = LocalPlayer,
			storage = game:GetService("ReplicatedStorage"),
			runService = RunService,
			http = HttpService,
			configuration = { ui = { lang = "en" }, trade = { value = true, inv = true } },
			environment = {
				Instance = Instance, Color3 = Color3, Vector2 = Vector2, UDim2 = UDim2, UDim = UDim, Enum = Enum,
				game = game, task = task, require = require,
				request = (syn and syn.request) or http_request or request,
				isfile = isfile or function() return false end,
				readfile = readfile or function() return "" end,
				writefile = writefile or function() end,
				getgenv = getgenv or function() return _G end,
			},
			connect = function(signal, fn) return signal:Connect(fn) end,
			isAlive = function() return true end,
		},
		settings = { value = true, inv = true },
		status = "idle", t = 0, n = 0, busy = false, tries = 0, nextTry = 0, src = "", labels = {},
	}
	local tradeTime, inventoryTime, refreshTime = 0, 0, 0
	RunService.Heartbeat:Connect(function(delta)
		tradeTime += delta
		inventoryTime += delta
		refreshTime += delta
		if tradeTime >= 0.3 then tradeTime = 0; pcall(TradeValues.scanTrade, state) end
		if inventoryTime >= 0.6 then inventoryTime = 0; pcall(TradeValues.scanInventory, state) end
		if refreshTime >= 300 then
			refreshTime = 0
			TradeValues.load(state, false)
		end
	end)
	task.delay(1, function() TradeValues.load(state, true) end)
	pcall(function() Library:Notify("Trade values loading (always on)", 3) end)
end

end
__rndm_scope_trade()



local function __rndm_scope_fling()
-- Fling (Misc) — suspends desync while active
local FlingState = {
    Enabled = false,
    Auto = false,
    TargetName = nil,
    Power = 10000,
    Duration = 1.5,
    Following = false,
    OriginalCFrame = nil,
    Since = 0,
    Connections = {},
    SavedCollision = setmetatable({}, { __mode = "k" }),
    LoopJob = nil,
    DesyncSaved = nil,
}

local function flingRoot(character)
    return character and (character:FindFirstChild("HumanoidRootPart")
        or character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso"))
end

local function flingAlive(character)
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    return humanoid ~= nil and humanoid.Health > 0
end

local function flingTargetRoot()
    local player = PlayersService:FindFirstChild(FlingState.TargetName or "")
    local character = player and player.Character
    return flingAlive(character) and flingRoot(character) or nil
end

local function flingListen(key, signal, callback)
    local previous = FlingState.Connections[key]
    if previous then previous:Disconnect() end
    FlingState.Connections[key] = signal:Connect(callback)
end

local function flingSuspendDesync()
    if FlingState.DesyncSaved ~= nil then return end
    FlingState.DesyncSaved = MiscConfig.CFrameDesync.Enabled
    MiscConfig.CFrameDesync.Enabled = false
    pcall(function() if HideClone then HideClone() end end)
end

local function flingRestoreDesync()
    if FlingState.DesyncSaved == nil then return end
    local was = FlingState.DesyncSaved
    FlingState.DesyncSaved = nil
    if was then MiscConfig.CFrameDesync.Enabled = true end
end

local function flingSetNoclip()
    local character = LocalPlayer.Character
    if not character then return end
    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") then
            if FlingState.SavedCollision[part] == nil then
                FlingState.SavedCollision[part] = part.CanCollide
            end
            part.CanCollide = false
        end
    end
end

local function flingGroundLift(character)
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local hip = humanoid and humanoid.HipHeight or 0
    return math.max(hip, 2) + 0.25
end

local function flingResetPhysics()
    for part, canCollide in pairs(FlingState.SavedCollision) do
        if part.Parent then part.CanCollide = canCollide end
        FlingState.SavedCollision[part] = nil
    end
    local localRoot = flingRoot(LocalPlayer.Character)
    if localRoot then
        localRoot.AssemblyLinearVelocity = Vector3.zero
        localRoot.AssemblyAngularVelocity = Vector3.zero
    end
end

local function flingLoop()
    while FlingState.Enabled or FlingState.Following do
        RunService.Heartbeat:Wait()
        local character = LocalPlayer.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local localRoot = flingRoot(character)
        if localRoot and humanoid and humanoid.Health > 0 then
            if tick() - FlingState.Since < 0.3 then
                localRoot.AssemblyLinearVelocity = Vector3.zero
            else
                local velocity = localRoot.AssemblyLinearVelocity
                localRoot.AssemblyLinearVelocity = velocity * FlingState.Power
                    + Vector3.new(FlingState.Power / 2, 5, FlingState.Power / 2)
                RunService.RenderStepped:Wait()
                if localRoot.Parent then localRoot.AssemblyLinearVelocity = velocity end
                RunService.Stepped:Wait()
                if localRoot.Parent then
                    localRoot.AssemblyLinearVelocity = velocity + Vector3.new(0, 0.1, 0)
                end
            end
        end
    end
end

local function flingSync()
    -- Fling Plus (touch fling / FlingState.Enabled) alone no longer suspends desync.
    -- Only Fling Target / Auto Fling Target (FlingState.Following) suspends it.
    if FlingState.Enabled or FlingState.Following then
        if not FlingState.LoopJob then
            FlingState.Since = tick()
            flingListen("Noclip", RunService.Stepped, flingSetNoclip)
            FlingState.LoopJob = task.spawn(flingLoop)
        end
    elseif FlingState.LoopJob then
        task.cancel(FlingState.LoopJob)
        FlingState.LoopJob = nil
        local connection = FlingState.Connections.Noclip
        if connection then connection:Disconnect() FlingState.Connections.Noclip = nil end
        flingResetPhysics()
    end
    if FlingState.Following then
        flingSuspendDesync()
    else
        flingRestoreDesync()
    end
end

local function flingStopFollow(returnToStart)
    if not FlingState.Following then return end
    FlingState.Following = false
    local connection = FlingState.Connections.Follow
    if connection then connection:Disconnect() FlingState.Connections.Follow = nil end
    flingSync()
    local character = LocalPlayer.Character
    local localRoot = flingRoot(character)
    if returnToStart and localRoot and FlingState.OriginalCFrame then
        local lift = flingGroundLift(character)
        local cf = FlingState.OriginalCFrame
        local targetPos = cf.Position + Vector3.new(0, lift, 0)
        local targetCFrame = CFrame.new(targetPos) * (cf - cf.Position)
        localRoot.CFrame = targetCFrame
        localRoot.AssemblyLinearVelocity = Vector3.zero
        localRoot.AssemblyAngularVelocity = Vector3.zero
        task.defer(function()
            RunService.Heartbeat:Wait()
            if localRoot and localRoot.Parent then
                localRoot.CFrame = targetCFrame
                localRoot.AssemblyLinearVelocity = Vector3.zero
                localRoot.AssemblyAngularVelocity = Vector3.zero
            end
            RunService.Heartbeat:Wait()
            if localRoot and localRoot.Parent then
                if localRoot.Position.Y < targetPos.Y - 0.5 then
                    localRoot.CFrame = CFrame.new(targetPos) * (cf - cf.Position)
                    localRoot.AssemblyLinearVelocity = Vector3.zero
                end
            end
        end)
        FlingState.Since = tick()
    end
    FlingState.OriginalCFrame = nil
end

local function flingFollowTarget(duration)
    if not flingTargetRoot() or not flingRoot(LocalPlayer.Character) then
        pcall(function() Library:Notify("Select a living player first", 3) end)
        return false
    end
    flingStopFollow(true)
    FlingState.Following = true
    local expiresAt = duration and (tick() + duration) or nil
    flingListen("Follow", RunService.Heartbeat, function()
        local target = flingTargetRoot()
        if not target or (expiresAt and tick() > expiresAt) then
            flingStopFollow(true)
            return
        end
        local localRoot = flingRoot(LocalPlayer.Character)
        if localRoot then
            FlingState.OriginalCFrame = FlingState.OriginalCFrame or localRoot.CFrame
            localRoot.CFrame = target.CFrame
        end
    end)
    flingSync()
    return true
end

local function flingLaunch()
    flingFollowTarget(FlingState.Duration)
end

local function flingSetAuto(enabled)
    FlingState.Auto = enabled
    if enabled then
        flingListen("Auto", RunService.Heartbeat, function()
            if not FlingState.Following then flingFollowTarget(nil) end
        end)
        flingSync()
    else
        local connection = FlingState.Connections.Auto
        if connection then connection:Disconnect() FlingState.Connections.Auto = nil end
        flingStopFollow(true)
    end
end

local function flingPlayerNames()
    local names = {}
    for _, player in ipairs(PlayersService:GetPlayers()) do
        if player ~= LocalPlayer then names[#names + 1] = player.Name end
    end
    table.sort(names)
    return names
end

local FlingBox = Tabs.Misc:AddLeftGroupbox("Fling")
FlingBox:AddToggle("Fling_On", {
    Text = "Fling Plus",
    Default = false,
    Callback = function(on)
        FlingState.Enabled = on
        if not on and not FlingState.Auto then flingStopFollow(true) end
        flingSync()
    end,
})
FlingBox:AddSlider("Fling_Power", {
    Text = "Fling Power",
    Default = 10000,
    Min = 1,
    Max = 1000000,
    Rounding = 0,
    Callback = function(v) FlingState.Power = v end,
})
FlingBox:AddDropdown("Fling_Target", {
    Text = "Target",
    Default = "",
    Values = flingPlayerNames(),
    Callback = function(v)
        FlingState.TargetName = type(v) == "table" and v[1] or v
    end,
})
FlingBox:AddButton({
    Text = "Refresh Players",
    Func = function()
        pcall(function()
            Options.Fling_Target:SetValues(flingPlayerNames())
        end)
    end,
}):AddButton({
    Text = "Fling Target",
    Func = function() flingLaunch() end,
})
FlingBox:AddSlider("Fling_Duration", {
    Text = "Hold Duration",
    Default = 1.5,
    Min = 0.5,
    Max = 10,
    Rounding = 1,
    Callback = function(v) FlingState.Duration = v end,
})
FlingBox:AddToggle("Fling_Auto", {
    Text = "Auto Fling Target",
    Default = false,
    Callback = function(v) flingSetAuto(v) end,
})

PlayersService.PlayerAdded:Connect(function()
    pcall(function() Options.Fling_Target:SetValues(flingPlayerNames()) end)
end)
PlayersService.PlayerRemoving:Connect(function(player)
    if FlingState.TargetName == player.Name then FlingState.TargetName = nil end
    pcall(function() Options.Fling_Target:SetValues(flingPlayerNames()) end)
end)

end
__rndm_scope_fling()


-- Configs handled by new UI library (UI Settings tab)
pcall(function()
	if type(ui) == "table" and type(ui.apply) == "function" then
		-- optional autoload if library supports it
	end
end)
        
        
