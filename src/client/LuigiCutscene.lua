--[[
	LUIGI CUTSCENE  -  LOCALSCRIPT  (StarterPlayer > StarterPlayerScripts > LuigiCutscene)
	"Chef Luigi Max Level Awakening": a 10-second gag that plays when the shop reaches its max level
	(the server fires PizzaRemotes.LuigiMax). Everything is local to the owner's screen:

	  0.0 - 2.0  close-up on blocky Luigi, golden sparkles + level-up chime, the music cuts out,
	             he hops and nods
	  2.0 - 3.5  golden aura pulses, bass drop + the aria swells, slow push-in with a little shake,
	             he raises his hand for a chef's kiss
	  3.5 - 7.0  blinding flash: a detailed "realistic" Luigi (built from smooth parts) turns to the
	             camera in slow motion, tears up and throws his arms wide, warm cinematic lighting
	  7.0 - 9.0  depth-of-field close-up on his face with the subtitle
	  9.0 - 10   POP! a puff of smoke, back to blocky Luigi with his MAX LEVEL tag, a quick wave

	The blocky Luigi in the shop is posed by the server, so the cutscene animates a local copy and
	hides the real one until it's over.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remotes = ReplicatedStorage:WaitForChild("PizzaRemotes")

local SOUNDS = {
	chime = "rbxassetid://135996502799215", -- "Upgrade"
	bass = "rbxassetid://137930068038244", -- bass drop + boom
	aria = "rbxassetid://9042834363", -- Carmen, "L'amour est un oiseau rebelle" (APM)
	whoosh = "rbxassetid://9126229267",
	pop = "rbxassetid://106984966606682", -- cartoon pop
}
local LINE = "Mamma Mia... You have pushed my culinary craft beyond human limits. I am complete, boss."
local GOLD = Color3.fromRGB(255, 205, 60)
local SKIN = Color3.fromRGB(212, 150, 128) -- (a touch pink: the oven light makes everything look yellow)
local WHITE = Color3.fromRGB(226, 222, 214) -- (pure white blows out under the oven light)
local HAIR = Color3.fromRGB(46, 30, 22)

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function tween(obj, time, props, style, dir)
	local t = TweenService:Create(obj, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.InOut), props)
	t:Play()
	return t
end

local function sound(id, volume, looped)
	local s = make("Sound", { SoundId = id, Volume = volume or 0.6, Looped = looped or false }, SoundService)
	s:Play()
	return s
end

-- a smooth, anchored, non-colliding part (the cutscene pieces never touch anything)
local function piece(parent, props)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		p[k] = v
	end
	p.Parent = parent
	return p
end

---------------------------------------------------------------------
-- THE "REALISTIC" LUIGI: human proportions, a tall pleated toque, a double-breasted chef coat,
-- a red neckerchief, a big moustache. Every piece is placed relative to `root` (his chest,
-- facing -Z) so the whole man can be turned by re-placing it; the arms swing at the shoulders.
---------------------------------------------------------------------
local function buildRealLuigi(parent)
	local model = Instance.new("Model")
	model.Name = "RealLuigi"
	local parts = {} -- { part, offset (from root), arm = "L"/"R" or nil }
	local function add(arm, offset, props)
		local p = piece(model, props)
		table.insert(parts, { part = p, offset = offset, arm = arm })
		return p
	end
	local FLAT = CFrame.Angles(0, 0, math.pi / 2) -- stands a cylinder up
	-- chest + coat (chest = the root, at 0,0,0)
	add(nil, CFrame.new(0, -0.4, 0), { Name = "Coat", Size = Vector3.new(2.4, 3.2, 1.35), Color = WHITE, Material = Enum.Material.Fabric })
	for _, s in { -1, 1 } do
		add(nil, CFrame.new(s * 1.05, 0.95, 0), { Name = "Shoulder", Shape = Enum.PartType.Ball, Size = Vector3.new(1.05, 1.05, 1.3), Color = WHITE, Material = Enum.Material.Fabric })
		for row = 0, 3 do -- double-breasted buttons
			add(nil, CFrame.new(s * 0.42, 0.6 - row * 0.62, -0.69) * CFrame.Angles(0, math.pi / 2, 0), { Name = "Button", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.08, 0.2, 0.2), Color = Color3.fromRGB(235, 232, 225), Material = Enum.Material.SmoothPlastic })
		end
	end
	add(nil, CFrame.new(0, -0.1, -0.68), { Name = "CoatFold", Size = Vector3.new(0.06, 2.6, 0.04), Color = Color3.fromRGB(215, 212, 205) })
	-- neck, neckerchief
	add(nil, CFrame.new(0, 1.5, -0.05) * FLAT, { Name = "Neck", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.7, 0.75, 0.75), Color = SKIN })
	add(nil, CFrame.new(0, 1.22, -0.12), { Name = "Kerchief", Shape = Enum.PartType.Ball, Size = Vector3.new(1.35, 0.5, 1.05), Color = Color3.fromRGB(196, 32, 36), Material = Enum.Material.Fabric })
	add(nil, CFrame.new(0, 0.85, -0.62) * CFrame.Angles(math.rad(-15), 0, math.rad(45)), { Name = "KerchiefTip", Size = Vector3.new(0.42, 0.42, 0.12), Color = Color3.fromRGB(196, 32, 36), Material = Enum.Material.Fabric })
	-- head
	local H = CFrame.new(0, 2.55, -0.05)
	add(nil, H, { Name = "Head", Shape = Enum.PartType.Ball, Size = Vector3.new(1.45, 1.75, 1.55), Color = SKIN })
	add(nil, H * CFrame.new(0, -0.55, -0.12), { Name = "Jaw", Shape = Enum.PartType.Ball, Size = Vector3.new(1.25, 0.8, 1.25), Color = SKIN })
	add(nil, H * CFrame.new(0, -0.05, -0.78) * CFrame.Angles(math.rad(-10), 0, 0), { Name = "Nose", Shape = Enum.PartType.Ball, Size = Vector3.new(0.3, 0.42, 0.36), Color = Color3.fromRGB(216, 156, 124) })
	for _, s in { -1, 1 } do
		add(nil, H * CFrame.new(s * 0.74, 0.02, 0), { Name = "Ear", Shape = Enum.PartType.Ball, Size = Vector3.new(0.18, 0.42, 0.3), Color = Color3.fromRGB(216, 160, 128) })
		add(nil, H * CFrame.new(s * 0.27, 0.22, -0.67), { Name = "EyeWhite", Shape = Enum.PartType.Ball, Size = Vector3.new(0.3, 0.2, 0.12), Color = Color3.fromRGB(250, 248, 244) })
		add(nil, H * CFrame.new(s * 0.27, 0.22, -0.73), { Name = "Iris", Shape = Enum.PartType.Ball, Size = Vector3.new(0.13, 0.13, 0.05), Color = Color3.fromRGB(60, 38, 24) })
		add(nil, H * CFrame.new(s * 0.29, 0.42, -0.66) * CFrame.Angles(0, 0, s * math.rad(-12)), { Name = "Brow", Size = Vector3.new(0.4, 0.09, 0.1), Color = HAIR })
		add(nil, H * CFrame.new(s * 0.36, -0.12, -0.6), { Name = "Cheek", Shape = Enum.PartType.Ball, Size = Vector3.new(0.4, 0.3, 0.2), Color = Color3.fromRGB(226, 150, 128) })
		-- the moustache: three overlapping lobes curling up at the ends
		for k = 0, 2 do
			add(nil, H * CFrame.new(s * (0.12 + k * 0.17), -0.29 + k * 0.06, -0.74 + k * 0.06) * CFrame.Angles(0, 0, s * math.rad(-12 - k * 16)), { Name = "Moustache", Shape = Enum.PartType.Ball, Size = Vector3.new(0.48, 0.24, 0.2), Color = HAIR })
		end
		add(nil, H * CFrame.new(s * 0.6, 0.35, 0.05), { Name = "Sideburn", Shape = Enum.PartType.Ball, Size = Vector3.new(0.2, 0.55, 0.55), Color = HAIR })
	end
	add(nil, H * CFrame.new(0, -0.48, -0.66), { Name = "Lip", Shape = Enum.PartType.Ball, Size = Vector3.new(0.34, 0.08, 0.1), Color = Color3.fromRGB(176, 104, 96) })
	-- the toque: a band, a tall pleated column and a puffy top
	add(nil, H * CFrame.new(0, 0.82, 0) * FLAT, { Name = "ToqueBand", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 1.55, 1.55), Color = WHITE, Material = Enum.Material.Fabric })
	add(nil, H * CFrame.new(0, 1.65, 0) * FLAT, { Name = "Toque", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 1.62, 1.62), Color = WHITE, Material = Enum.Material.Fabric })
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		add(nil, H * CFrame.new(math.cos(a) * 0.8, 1.7, math.sin(a) * 0.8) * FLAT, { Name = "Pleat", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.3, 0.2, 0.2), Color = Color3.fromRGB(236, 234, 228), Material = Enum.Material.Fabric })
	end
	add(nil, H * CFrame.new(0, 2.5, 0), { Name = "ToquePuff", Shape = Enum.PartType.Ball, Size = Vector3.new(2.1, 1.0, 2.1), Color = WHITE, Material = Enum.Material.Fabric })
	-- arms: offsets are from each shoulder joint, hanging straight down
	local arms = {}
	for _, s in { -1, 1 } do
		local key = s < 0 and "L" or "R"
		arms[key] = {
			joint = CFrame.new(s * 1.2, 0.95, 0),
			list = {
				add(key, CFrame.new(0, -0.8, 0) * FLAT, { Name = "Sleeve", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.7, 0.78, 0.78), Color = WHITE, Material = Enum.Material.Fabric }),
				add(key, CFrame.new(0, -1.75, 0) * FLAT, { Name = "Cuff", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 0.82, 0.82), Color = Color3.fromRGB(236, 234, 228), Material = Enum.Material.Fabric }),
				add(key, CFrame.new(0, -2.15, 0), { Name = "Hand", Shape = Enum.PartType.Ball, Size = Vector3.new(0.48, 0.6, 0.38), Color = SKIN }),
			},
		}
	end
	-- tears (they slide down later)
	local tears = {}
	for _, s in { -1, 1 } do
		local tear = add(nil, H * CFrame.new(s * 0.3, 0.1, -0.74), { Name = "Tear", Shape = Enum.PartType.Ball, Size = Vector3.new(0.09, 0.13, 0.09), Color = Color3.fromRGB(170, 215, 255), Material = Enum.Material.Glass, Transparency = 0.25, Reflectance = 0.3, CastShadow = false })
		table.insert(tears, tear)
	end
	model.Parent = parent

	local real = { model = model, parts = parts, arms = arms, tears = tears, armAngle = { L = 0, R = 0 }, tearDrop = 0 }
	-- re-places everything: root = chest CFrame; arm angles open the arms out sideways
	function real.place(root)
		for _, e in parts do
			if e.arm then
				local s = e.arm == "L" and -1 or 1
				local j = arms[e.arm].joint
				local swing = CFrame.Angles(0, 0, s * math.rad(real.armAngle[e.arm])) * CFrame.Angles(math.rad(-real.armAngle[e.arm] * 0.25), 0, 0)
				e.part.CFrame = root * j * swing * e.offset
			elseif e.part.Name == "Tear" then
				e.part.CFrame = root * e.offset * CFrame.new(0, -real.tearDrop, -0.02 * real.tearDrop)
			else
				e.part.CFrame = root * e.offset
			end
		end
	end
	return real
end

---------------------------------------------------------------------
-- THE CUTSCENE
---------------------------------------------------------------------
local playing = false

local function play()
	if playing then
		return
	end
	local plotIndex = player:GetAttribute("PlotIndex")
	local plot = plotIndex and workspace:FindFirstChild("Plot_" .. player.Name)
	local luigi = plot and plot:FindFirstChild("Chef Luigi")
	local torso = luigi and luigi:FindFirstChild("Torso")
	local head = luigi and luigi:FindFirstChild("Head")
	if not torso or not head then
		return
	end
	playing = true

	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local walk, jump = hum and hum.WalkSpeed, hum and hum.JumpPower
	if hum then
		hum.WalkSpeed, hum.JumpPower = 0, 0
	end
	local hiddenGuis = {}
	for _, g in player.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled and g.Name ~= "LuigiCutsceneUI" then
			g.Enabled = false
			table.insert(hiddenGuis, g)
		end
	end
	-- the music goes silent
	local muted = {}
	for _, s in game:GetDescendants() do
		local ok, isSound = pcall(function()
			return s:IsA("Sound") and s.IsPlaying and s.Volume > 0
		end)
		if ok and isSound then
			muted[s] = s.Volume
			tween(s, 0.35, { Volume = 0 })
		end
	end

	local folder = make("Folder", { Name = "LuigiCutscene" }, workspace)
	-- a local copy of blocky Luigi to animate (the real one is posed by the server), the original hidden
	local clone = luigi:Clone()
	for _, d in clone:GetDescendants() do
		if d:IsA("BillboardGui") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	clone.Parent = folder
	local function hideOriginal(hidden)
		for _, d in luigi:GetDescendants() do
			if d:IsA("BasePart") or d:IsA("Decal") then
				d.LocalTransparencyModifier = hidden and 1 or 0
			elseif d:IsA("BillboardGui") then
				d.Enabled = not hidden
			end
		end
	end
	hideOriginal(true)
	local function showClone(visible)
		for _, d in clone:GetDescendants() do
			if d:IsA("BasePart") or d:IsA("Decal") then
				d.LocalTransparencyModifier = visible and 0 or 1
			end
		end
	end
	local base = {} -- every clone part's starting CFrame
	for _, d in clone:GetDescendants() do
		if d:IsA("BasePart") then
			base[d] = d.CFrame
		end
	end
	local cTorso, cHead, cArm = clone.Torso, clone.Head, clone:FindFirstChild("ArmR")
	local fwd = torso.CFrame.LookVector -- the way Luigi faces (his face decal is on the front)
	fwd = Vector3.new(fwd.X, 0, fwd.Z).Unit
	local up = Vector3.yAxis
	local face = cHead.Position
	-- moves the whole clone (hop) and optionally turns the head / raises the right arm
	local hop, nod, armUp = 0, 0, 0
	local function poseClone()
		local lift = Vector3.new(0, hop, 0)
		for p, cf in base do
			if p.Parent then
				p.CFrame = cf + lift
			end
		end
		-- head + everything stuck on it (hat, moustache) nods together
		if nod ~= 0 then
			local pivot = base[cHead].Position + lift - up * 0.9
			local rot = CFrame.fromAxisAngle(fwd:Cross(up), math.rad(nod))
			for p, cf in base do
				if p.Parent and cf.Position.Y > base[cHead].Position.Y - 0.85 then -- the head and what sits on it
					p.CFrame = CFrame.new(pivot) * rot * CFrame.new(-pivot) * (cf + lift)
				end
			end
		end
		if cArm and armUp ~= 0 then
			local shoulder = base[cArm] * CFrame.new(0, 0.9, 0)
			local right = fwd:Cross(up)
			local rot = CFrame.fromAxisAngle(right, math.rad(armUp))
			local pivot = shoulder.Position + lift
			cArm.CFrame = CFrame.new(pivot) * rot * CFrame.new(-pivot) * (base[cArm] + lift)
		end
	end

	-- screen: letterbox bars, flash, subtitles
	local gui = make("ScreenGui", { Name = "LuigiCutsceneUI", IgnoreGuiInset = true, DisplayOrder = 60, ResetOnSpawn = false }, player.PlayerGui)
	local topBar = make("Frame", { Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, gui)
	local botBar = make("Frame", { Size = UDim2.new(1, 0, 0, 0), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, gui)
	tween(topBar, 0.35, { Size = UDim2.new(1, 0, 0.1, 0) })
	tween(botBar, 0.35, { Size = UDim2.new(1, 0, 0.1, 0) })
	local flash = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 10 }, gui)
	local banner = make("TextLabel", {
		Size = UDim2.fromScale(0.6, 0.1),
		Position = UDim2.fromScale(0.5, 0.2),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Font = Enum.Font.LuckiestGuy,
		TextScaled = true,
		TextColor3 = GOLD,
		Text = "⭐ CHEF LUIGI: MAX LEVEL ⭐",
		ZIndex = 5,
	}, gui)
	make("UIStroke", { Thickness = 4, Color = Color3.fromRGB(90, 50, 0) }, banner)
	local bannerScale = make("UIScale", { Scale = 0 }, banner)
	TweenService:Create(bannerScale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	local subtitle = make("TextLabel", {
		Size = UDim2.fromScale(0.8, 0.12),
		Position = UDim2.fromScale(0.5, 0.78),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		FontFace = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold, Enum.FontStyle.Italic),
		TextScaled = true,
		TextWrapped = true,
		TextColor3 = GOLD,
		Text = "",
		ZIndex = 6,
	}, gui)
	make("UIStroke", { Thickness = 3, Color = Color3.fromRGB(40, 22, 0) }, subtitle)

	-- camera: chest-up on Luigi, a little below eye level
	local function shot(dist, height, lookY)
		local eye = face + fwd * dist + up * height
		return CFrame.lookAt(eye, face + up * lookY)
	end
	camera.CameraType = Enum.CameraType.Scriptable
	local camCF = shot(8, -1.1, -0.8)
	local shake = 0
	RunService:BindToRenderStep("LuigiCam", Enum.RenderPriority.Camera.Value + 20, function()
		local s = shake > 0 and CFrame.new((math.random() - 0.5) * shake, (math.random() - 0.5) * shake, 0) or CFrame.identity
		camera.CFrame = camCF * s
	end)
	local camValue = make("CFrameValue", { Value = camCF }, folder)
	camValue.Changed:Connect(function(v)
		camCF = v
	end)

	local fx = {}
	local function effect(class, props)
		local e = make(class, props, Lighting)
		table.insert(fx, e)
		return e
	end

	---------------------------------------------------------------- 0.0 - 2.0  the setup
	local sounds = {}
	table.insert(sounds, sound(SOUNDS.chime, 0.8))
	local sparkleAnchor = piece(folder, { Name = "Sparkles", Size = Vector3.new(4, 6, 4), CFrame = cTorso.CFrame, Transparency = 1, CastShadow = false })
	local sparkles = make("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(GOLD, Color3.fromRGB(255, 245, 190)),
		LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) }),
		Lifetime = NumberRange.new(0.6, 1.2),
		Speed = NumberRange.new(4, 9),
		SpreadAngle = Vector2.new(180, 180),
		Rate = 0,
	}, sparkleAnchor)
	sparkles:Emit(80)
	sparkles.Rate = 40
	task.spawn(function() -- two little hops and a nod
		for _ = 1, 2 do
			for t = 0, 1, 0.1 do
				hop = math.sin(t * math.pi) * 0.9
				poseClone()
				task.wait(0.03)
			end
		end
		hop = 0
		for t = 0, 1, 0.08 do
			nod = math.sin(t * math.pi) * 18
			poseClone()
			task.wait(0.03)
		end
		nod = 0
		poseClone()
	end)
	task.wait(2)

	---------------------------------------------------------------- 2.0 - 3.5  the trigger
	tween(bannerScale, 0.25, { Scale = 0 })
	table.insert(sounds, sound(SOUNDS.bass, 0.7))
	local aria = sound(SOUNDS.aria, 0.15)
	table.insert(sounds, aria)
	tween(aria, 1.5, { Volume = 0.6 })
	-- (kept small enough that the camera stays outside it)
	local aura = piece(folder, { Name = "Aura", Shape = Enum.PartType.Ball, Size = Vector3.one * 3.5, CFrame = cTorso.CFrame * CFrame.new(0, 0.8, 0), Color = GOLD, Material = Enum.Material.Neon, Transparency = 0.82, CastShadow = false })
	tween(aura, 0.25, { Size = Vector3.one * 5.2, Transparency = 0.72 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	task.delay(0.25, function()
		if aura.Parent then
			TweenService:Create(aura, TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Size = Vector3.one * 4.4, Transparency = 0.85 }):Play()
		end
	end)
	make("PointLight", { Color = GOLD, Range = 12, Brightness = 1.5 }, aura)
	shake = 0.08
	tween(camValue, 1.5, { Value = shot(5.2, -0.5, -0.25) }, Enum.EasingStyle.Sine)
	local blur = effect("BlurEffect", { Size = 0 })
	tween(blur, 1.5, { Size = 4 })
	-- the chef's kiss: the right hand comes up to his mouth, a little 🤌 pops out
	task.spawn(function()
		for t = 0, 1, 0.06 do
			armUp = -150 * TweenService:GetValue(t, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			poseClone()
			task.wait(0.03)
		end
	end)
	task.delay(0.8, function()
		if not cArm or not cArm.Parent then
			return
		end
		local bb = make("BillboardGui", { Size = UDim2.fromScale(1.6, 1.6), StudsOffsetWorldSpace = Vector3.new(0, 1.4, 0), AlwaysOnTop = true, LightInfluence = 0 }, cArm)
		local l = make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, TextScaled = true, Text = "🤌" }, bb)
		local s = make("UIScale", { Scale = 0 }, l)
		TweenService:Create(s, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end)
	task.wait(1.5)

	---------------------------------------------------------------- 3.5 - 7.0  the reveal
	shake = 0
	flash.BackgroundTransparency = 0
	table.insert(sounds, sound(SOUNDS.whoosh, 0.6))
	tween(aria, 0.4, { Volume = 1 })
	aura:Destroy()
	sparkles.Rate = 0
	showClone(false)
	blur.Size = 0
	-- warm, filmic light and depth of field
	-- (the kitchen is already bright and orange: pull the exposure down rather than adding glow)
	effect("ColorCorrectionEffect", { TintColor = Color3.fromRGB(255, 244, 236), Contrast = 0.18, Saturation = -0.18, Brightness = -0.12 })
	local dof = effect("DepthOfFieldEffect", { FarIntensity = 0.45, FocusDistance = 6, InFocusRadius = 3, NearIntensity = 0 })
	local real = buildRealLuigi(folder)
	-- he stands where blocky Luigi stood; chest about where the blocky torso was, a little taller
	local spot = cTorso.Position + up * 0.4
	local turn = 40 -- starts turned away, then turns to the camera
	local function realRoot()
		return CFrame.lookAt(spot, spot - fwd) * CFrame.Angles(0, math.rad(turn), 0) * CFrame.Angles(0, math.pi, 0)
	end
	real.place(realRoot())
	local warm = piece(folder, { Name = "OvenGlow", Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(spot - fwd * 3 + up * 1.5), CastShadow = false })
	make("PointLight", { Color = Color3.fromRGB(255, 150, 70), Range = 10, Brightness = 0.8, Shadows = false }, warm)
	local key = piece(folder, { Name = "KeyLight", Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(spot + fwd * 4 + up * 3 + fwd:Cross(up) * 2), CastShadow = false })
	make("PointLight", { Color = Color3.fromRGB(255, 236, 210), Range = 10, Brightness = 0.5, Shadows = true }, key)
	face = spot + up * 2.55
	camValue.Value = shot(6.5, -1.6, -0.9)
	tween(flash, 0.45, { BackgroundTransparency = 1 })
	tween(camValue, 3.5, { Value = shot(5.2, -1.2, -0.6) }, Enum.EasingStyle.Sine)
	-- slow-motion turn to the camera, then the arms open wide and the tears roll
	local t0 = os.clock()
	while os.clock() - t0 < 3.5 do
		local t = os.clock() - t0
		turn = 40 * (1 - TweenService:GetValue(math.clamp(t / 1.6, 0, 1), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut))
		local open = TweenService:GetValue(math.clamp((t - 1.2) / 1.3, 0, 1), Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		real.armAngle.L, real.armAngle.R = 78 * open, 78 * open
		real.tearDrop = math.clamp((t - 1.6) / 1.9, 0, 1) * 0.55
		real.place(realRoot())
		RunService.RenderStepped:Wait()
	end

	---------------------------------------------------------------- 7.0 - 9.0  the monologue
	camValue.Value = CFrame.lookAt(face + fwd * 3.1 + up * -0.1 + fwd:Cross(up) * 0.5, face + up * 0.05)
	tween(camValue, 2, { Value = CFrame.lookAt(face + fwd * 2.5 + up * -0.05 + fwd:Cross(up) * 0.35, face + up * 0.05) }, Enum.EasingStyle.Sine)
	dof.FocusDistance, dof.InFocusRadius, dof.FarIntensity = 2.8, 1.2, 1
	task.spawn(function() -- the subtitle types on
		for i = 1, #LINE do
			if not subtitle.Parent then
				return
			end
			subtitle.Text = LINE:sub(1, i)
			task.wait(1.3 / #LINE)
		end
	end)
	local t1 = os.clock()
	while os.clock() - t1 < 2 do
		real.tearDrop = 0.55 + math.clamp((os.clock() - t1) / 2, 0, 1) * 0.35
		real.place(realRoot())
		RunService.RenderStepped:Wait()
	end

	---------------------------------------------------------------- 9.0 - 10  snap back
	table.insert(sounds, sound(SOUNDS.pop, 1))
	aria:Stop()
	subtitle.Text = ""
	for _, e in fx do
		e:Destroy()
	end
	fx = {}
	real.model:Destroy()
	warm:Destroy()
	key:Destroy()
	face = cHead.Position
	camValue.Value = shot(8, -1.1, -0.8)
	showClone(true)
	armUp, nod, hop = 0, 0, 0
	poseClone()
	-- a cartoon puff of smoke
	local puff = make("Part", { Anchored = true, CanCollide = false, CanQuery = false, Transparency = 1, Size = Vector3.one, CFrame = cTorso.CFrame }, folder)
	local smoke = make("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(235, 235, 235)),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.5), NumberSequenceKeypoint.new(1, 6) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.5, 0.8),
		Speed = NumberRange.new(6, 12),
		SpreadAngle = Vector2.new(180, 180),
		Rate = 0,
	}, puff)
	smoke:Emit(40)
	for k = 1, 8 do -- and a ring of chunky cartoon puffs
		local a = k / 8 * math.pi * 2
		local b = piece(folder, { Name = "Puff", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.6, Color = Color3.fromRGB(245, 245, 245), CFrame = cTorso.CFrame + Vector3.new(math.cos(a) * 1.2, math.sin(a) * 1.4 + 0.6, 0), CastShadow = false })
		tween(b, 0.5, { Size = Vector3.one * 3.4, Transparency = 1, CFrame = b.CFrame + Vector3.new(math.cos(a) * 2.5, math.sin(a) * 2.5, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	end
	for s, v in muted do
		if s.Parent then
			s.Volume = v -- the restaurant music snaps straight back
		end
	end
	-- a quick wave
	task.spawn(function()
		for t = 0, 1, 0.05 do
			armUp = -170 + math.sin(t * math.pi * 4) * 20
			if t < 0.15 then
				armUp = -170 * (t / 0.15)
			end
			poseClone()
			task.wait(0.035)
		end
		armUp = 0
		poseClone()
	end)
	task.wait(1)

	---------------------------------------------------------------- done
	RunService:UnbindFromRenderStep("LuigiCam")
	camera.CameraType = Enum.CameraType.Custom
	tween(topBar, 0.3, { Size = UDim2.new(1, 0, 0, 0) })
	tween(botBar, 0.3, { Size = UDim2.new(1, 0, 0, 0) })
	task.wait(0.3)
	gui:Destroy()
	folder:Destroy()
	for _, s in sounds do
		s:Destroy()
	end
	hideOriginal(false)
	for _, g in hiddenGuis do
		g.Enabled = true
	end
	if hum and hum.Parent then
		hum.WalkSpeed, hum.JumpPower = walk, jump
	end
	playing = false
end

remotes:WaitForChild("LuigiMax").OnClientEvent:Connect(function()
	local ok, err = pcall(play)
	if not ok then
		warn("[LuigiCutscene] " .. tostring(err))
		RunService:UnbindFromRenderStep("LuigiCam")
		camera.CameraType = Enum.CameraType.Custom
		playing = false
	end
end)
