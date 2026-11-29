--[[
	PIE DODGE CINEMATICS  -  LOCALSCRIPT  (StarterPlayer > StarterPlayerScripts > PieDodgeCinematics)
	* THE THROW: every fighter (players and Chef Bots) winds the pie back behind their head, twists
	  away, steps in and whips it forward with a trail - drawn on every screen from the server's
	  "windup" message. The pie leaves the hand at the release (the server spawns it then).
	* THE INTRO (fighters only): letterbox, both teams shown off, VS, two clashers picked, then a
	  clash scene - close-ups in each fighter's colour with debris floating up, the impact, and a
	  split screen of both faces that shatters - then a boxing bell and a big FIGHT!
	* THE FINAL CLASH: the last two are pulled into a button-mashing tug of war - one big MASH
	  button (Space / click, tap on phones, A / R2 on controllers), a two-colour bar; the loser
	  gets pied
	Everything is timed off the server's clock, so every screen sees the same moment.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remotes = ReplicatedStorage:WaitForChild("PizzaRemotes")
local Event = remotes:WaitForChild("PieDodge")

local FONT = Enum.Font.LuckiestGuy
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local STROKE = Color3.fromRGB(43, 26, 20)
local YELLOW = Color3.fromRGB(255, 218, 40)
local CREAM = Color3.fromRGB(255, 246, 232)
local TEAM_COLORS = { Pie = Color3.fromRGB(255, 110, 165), Soda = Color3.fromRGB(80, 165, 255) }
local FFA_COLORS = { Color3.fromRGB(255, 150, 40), Color3.fromRGB(170, 95, 255) }
local TEAM_NAMES = { Pie = "🥧 TEAM PIE", Soda = "🥤 TEAM SODA" }

local SND = {
	whoosh = "rbxassetid://9126229267", -- Whoosh By (Pro Sound Effects)
	bell = "rbxassetid://135309651997361", -- Boxing Bell
	glass = "rbxassetid://139826391278483", -- glass_shatter_09
	crowd = "rbxassetid://7755719721", -- Crowd cheering
	clang = "rbxassetid://9116688837", -- Metal Impacts 6 (Pro Sound Effects)
	hit = "rbxassetid://1842491883", -- Trailer Hit 1 (APM)
	sting = "rbxassetid://9047100306", -- Hustler Sting 2 (APM)
	bass = "rbxassetid://137930068038244", -- bass drop + boom
	guard = "rbxassetid://73482428636033", -- guard break
	splat = "rbxasset://sounds/impact_water.mp3",
}

---------------------------------------------------------------------
-- HELPERS
---------------------------------------------------------------------
local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function tween(obj, time, props, style, dir)
	local t = TweenService:Create(obj, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

-- a sound on the screen (pos = nil) or at a spot in the world; stopAfter cuts long music stings short
local function sound(id, volume, speed, pos, stopAfter)
	if player:GetAttribute("SetSfx") == false then
		return
	end
	local holder = pos and make("Attachment", { WorldPosition = pos }, workspace.Terrain) or nil
	local s = make("Sound", { SoundId = id, Volume = volume or 0.6, PlaybackSpeed = speed or 1, RollOffMaxDistance = 160 }, holder or workspace)
	s:Play()
	if stopAfter then
		task.delay(stopAfter, function()
			tween(s, 0.4, { Volume = 0 })
		end)
	end
	Debris:AddItem(holder or s, (stopAfter or 6) + 1)
end

local function rootOf(model)
	return model and model:FindFirstChild("HumanoidRootPart")
end
local function headOf(model)
	return model and model:FindFirstChild("Head")
end
local function handOf(model)
	return model and (model:FindFirstChild("RightHand") or model:FindFirstChild("Right Arm"))
end

local function waitUntil(startAt, t)
	local d = startAt + t - workspace:GetServerTimeNow()
	if d > 0 then
		task.wait(d)
	end
end

---------------------------------------------------------------------
-- POSES: joint offsets layered on top of the normal animations (in RunService.Stepped, after the
-- Animator), so they show on every screen without uploading animation assets
---------------------------------------------------------------------
local function V(x, y, z)
	return Vector3.new(x or 0, y or 0, z or 0)
end
local rad = math.rad

-- the overhand throw (degrees). rs = right shoulder, re = right elbow, ls = left shoulder, rh / lh =
-- hips, waist = upper body twist (y) and lean (x), root = whole-body lean
local THROW = {
	{ t = 0, j = {} },
	{ t = 0.17, ease = "out", j = { waist = V(14, -38), root = V(6), rs = V(205, 0, -12), re = V(100), ls = V(80, 0, 12), rh = V(-18), lh = V(22) } },
	{ t = 0.27, ease = "in", j = { waist = V(-16, 32), root = V(-8), rs = V(95), re = V(15), ls = V(20), rh = V(10), lh = V(26) } },
	{ t = 0.42, ease = "out", j = { waist = V(-22, 40), root = V(-6), rs = V(40, 0, 6), re = V(25), ls = V(-10), rh = V(28), lh = V(10) } },
	{ t = 0.72, ease = "inout", j = {} },
}
-- the clash: raise the pie overhead, then lunge and hold it out against the other one's
local CLASH_READY = {
	{ t = 0, j = {} },
	{ t = 0.5, ease = "out", j = { waist = V(10, -20), root = V(4), rs = V(190, 0, -10), re = V(80), ls = V(60, 0, 15), rh = V(-12), lh = V(18) } },
	{ t = 99, j = { waist = V(10, -20), root = V(4), rs = V(190, 0, -10), re = V(80), ls = V(60, 0, 15), rh = V(-12), lh = V(18) } },
}
local CLASH_PUSH = {
	{ t = 0, j = { waist = V(10, -20), root = V(4), rs = V(190, 0, -10), re = V(80), ls = V(60, 0, 15), rh = V(-12), lh = V(18) } },
	{ t = 0.18, ease = "in", j = { waist = V(-18, 12), root = V(-12), rs = V(92, 0, 8), re = V(10), ls = V(70, 0, -10), rh = V(-30), lh = V(34) } },
	{ t = 99, j = { waist = V(-18, 12), root = V(-12), rs = V(92, 0, 8), re = V(10), ls = V(70, 0, -10), rh = V(-30), lh = V(34) } },
}

local EASE = {
	out = function(a)
		return 1 - (1 - a) * (1 - a)
	end,
	["in"] = function(a)
		return a * a
	end,
	inout = function(a)
		return a < 0.5 and 2 * a * a or 1 - (-2 * a + 2) ^ 2 / 2
	end,
}

local function sample(poses, t)
	for i = 1, #poses - 1 do
		local p0, p1 = poses[i], poses[i + 1]
		if t <= p1.t then
			local a = math.clamp((t - p0.t) / math.max(p1.t - p0.t, 1e-3), 0, 1)
			a = (EASE[p1.ease] or function(x)
				return x
			end)(a)
			local out = {}
			for name, v in p0.j do
				out[name] = v:Lerp(p1.j[name] or Vector3.zero, a)
			end
			for name, v in p1.j do
				if not out[name] then
					out[name] = Vector3.zero:Lerp(v, a)
				end
			end
			return out
		end
	end
	return poses[#poses].j
end

local function jointsOf(model)
	local function j(partName, jointName)
		local p = model:FindFirstChild(partName)
		local m = p and p:FindFirstChild(jointName)
		if m and (m:IsA("Motor6D") or m:IsA("AnimationConstraint")) then
			return m
		end
		return nil
	end
	if model:FindFirstChild("UpperTorso") then
		return { r15 = true, waist = j("UpperTorso", "Waist"), root = j("LowerTorso", "Root"), rs = j("RightUpperArm", "RightShoulder"), re = j("RightLowerArm", "RightElbow"), ls = j("LeftUpperArm", "LeftShoulder"), rh = j("RightUpperLeg", "RightHip"), lh = j("LeftUpperLeg", "LeftHip") }
	end
	return { r15 = false, rs = j("Torso", "Right Shoulder"), ls = j("Torso", "Left Shoulder"), root = j("HumanoidRootPart", "RootJoint"), rh = j("Torso", "Right Hip"), lh = j("Torso", "Left Hip") }
end

local function offset(r15, name, v)
	if r15 then
		return CFrame.Angles(rad(v.X), rad(v.Y), rad(v.Z))
	end
	-- R6 joints are turned 90 degrees: limbs swing round their Z
	if name == "rs" or name == "rh" then
		return CFrame.Angles(0, 0, rad(v.X))
	elseif name == "ls" or name == "lh" then
		return CFrame.Angles(0, 0, -rad(v.X))
	elseif name == "root" then
		return CFrame.Angles(rad(-v.X), 0, rad(v.Y))
	end
	return CFrame.identity
end

local anims = {} -- [model] = { start, poses, js, toolComp, done }
-- what we last did to each joint: an idle Chef Bot has no animation resetting its joints every
-- frame, so we take our own offset back off before adding this frame's (no build-up)
local applied = {} -- [joint] = { base = CFrame, result = CFrame }
-- (joints read back with tiny float differences, so "unchanged" means "within a hair")
local function same(a, b)
	if (a.Position - b.Position).Magnitude > 1e-3 then
		return false
	end
	local _, angle = a:ToObjectSpace(b):ToAxisAngle()
	return math.abs(angle) < 1e-3
end
local function setJoint(joint, off)
	local cur = joint.Transform
	local last = applied[joint]
	local base = (last and same(cur, last.result)) and last.base or cur
	local result = base * off
	joint.Transform = result
	applied[joint] = { base = base, result = result }
end
local function releaseJoints(js)
	for _, joint in js do
		if typeof(joint) == "Instance" then
			local last = applied[joint]
			if last then
				pcall(function()
					if same(joint.Transform, last.result) then
						joint.Transform = last.base
					end
				end)
				applied[joint] = nil
			end
		end
	end
end
local function playPose(model, poses, opts)
	if not model or not model.Parent then
		return
	end
	opts = opts or {}
	anims[model] = {
		start = os.clock(),
		poses = poses,
		js = jointsOf(model),
		tool = opts.tool,
		length = opts.length or poses[#poses].t,
	}
end
local function stopPose(model)
	local a = anims[model]
	if a then
		releaseJoints(a.js)
	end
	anims[model] = nil
end

RunService.Stepped:Connect(function()
	local nowT = os.clock()
	for model, a in anims do
		local t = nowT - a.start
		if t > a.length or not model.Parent then
			releaseJoints(a.js)
			anims[model] = nil
			continue
		end
		local pose = sample(a.poses, t)
		if not a.js.r15 and pose.waist then
			pose.root = (pose.root or Vector3.zero) + pose.waist
		end
		-- a held Tool already points the arm forward (90): the throw takes the arm over from it
		local w = 0
		if a.tool then
			w = t < 0.12 and t / 0.12 or (t > 0.42 and math.max(0, 1 - (t - 0.42) / 0.3) or 1)
		end
		for name, v in pose do
			local joint = a.js[name]
			if joint then
				if name == "rs" then
					v -= Vector3.new(90 * w, 0, 0)
				end
				pcall(setJoint, joint, offset(a.js.r15, name, v))
			end
		end
	end
end)

---------------------------------------------------------------------
-- PIE PROPS (a pie in the hand for bots and for the clashes)
---------------------------------------------------------------------
local fx = make("Folder", { Name = "PieCinemaFX" }, workspace)
local props = {} -- [prop] = hand

local function fxPart(p)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = p.Material or Enum.Material.SmoothPlastic
	return make("Part", p, fx)
end

local function pieProp(model)
	local hand = handOf(model)
	if not hand then
		return nil
	end
	local m = make("Model", { Name = "HandPie" }, fx)
	local base = fxPart({ Name = "Base", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.45, 1.9, 1.9), Color = Color3.fromRGB(214, 160, 90) })
	base.Parent = m
	local cream = fxPart({ Name = "Cream", Shape = Enum.PartType.Ball, Size = Vector3.new(1.5, 0.7, 1.5), Color = CREAM })
	cream.Parent = m
	local cherry = fxPart({ Name = "Cherry", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.4, Color = Color3.fromRGB(220, 40, 50) })
	cherry.Parent = m
	props[m] = hand
	return m
end
local function placeProp(m, cf)
	m.Base.CFrame = cf * CFrame.Angles(0, 0, math.pi / 2)
	m.Cream.CFrame = cf * CFrame.new(0, 0.3, 0)
	m.Cherry.CFrame = cf * CFrame.new(0, 0.62, 0)
end
RunService.RenderStepped:Connect(function()
	for m, hand in props do
		if not m.Parent or not hand.Parent then
			props[m] = nil
			if m.Parent then
				m:Destroy()
			end
		else
			-- flat on the palm, under the hand
			placeProp(m, hand.CFrame * CFrame.new(0, -hand.Size.Y / 2 - 0.25, 0) * CFrame.Angles(math.pi, 0, 0))
		end
	end
end)

---------------------------------------------------------------------
-- THE THROW (every fighter, on every screen)
---------------------------------------------------------------------
local function setToolHidden(model, hidden)
	local tool = model:FindFirstChildOfClass("Tool")
	if tool then
		for _, d in tool:GetDescendants() do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = hidden and 1 or 0
			end
		end
	end
end

local function throwAnim(model, kind)
	if not model or not model.Parent then
		return
	end
	local hasTool = model:FindFirstChildOfClass("Tool") ~= nil
	playPose(model, THROW, { tool = hasTool })
	-- bots don't hold a pie: give them one until the release
	local prop = (not hasTool and kind == "pie") and pieProp(model) or nil
	-- a swoosh trail off the hand during the whip
	local hand = handOf(model)
	local trail
	if hand then
		local a0 = make("Attachment", { Position = Vector3.new(0, -hand.Size.Y / 2, 0.35) }, hand)
		local a1 = make("Attachment", { Position = Vector3.new(0, -hand.Size.Y / 2, -0.35) }, hand)
		local team = model:GetAttribute("PieTeam")
		local col = TEAM_COLORS[team] or YELLOW
		trail = make("Trail", {
			Attachment0 = a0,
			Attachment1 = a1,
			Lifetime = 0.16,
			MinLength = 0,
			FaceCamera = true,
			Color = ColorSequence.new(WHITE, col),
			Transparency = NumberSequence.new(0.15, 1),
			WidthScale = NumberSequence.new(1, 0.2),
			LightEmission = 0.6,
			Enabled = false,
		}, hand)
		Debris:AddItem(a0, 0.8)
		Debris:AddItem(a1, 0.8)
		Debris:AddItem(trail, 0.8)
	end
	task.delay(0.12, function()
		if trail then
			trail.Enabled = true
		end
	end)
	task.delay(0.2, function()
		-- release: the pie leaves the hand (the flying one is drawn by PieDodgeClient)
		if prop then
			prop:Destroy()
		end
		setToolHidden(model, true)
		local r = rootOf(model)
		sound(SND.whoosh, 0.5, kind == "pie" and 1.0 or 1.25, r and r.Position)
		if model == player.Character then
			local fov = camera.FieldOfView
			tween(camera, 0.08, { FieldOfView = fov + 3 }).Completed:Connect(function()
				tween(camera, 0.25, { FieldOfView = fov })
			end)
		end
	end)
	task.delay(0.38, function()
		if trail then
			trail.Enabled = false
		end
	end)
	task.delay(0.62, function()
		if model.Parent then
			setToolHidden(model, false) -- a fresh pie in the hand
		end
	end)
end

---------------------------------------------------------------------
-- CINEMA KIT: letterbox, camera, colour grade, shake, big text
---------------------------------------------------------------------
local cinema = nil -- the running cinematic (one at a time)

local function startCinema()
	local c = {}
	c.gui = make("ScreenGui", { Name = "PieCinemaUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player.PlayerGui)
	c.top = make("Frame", { Size = UDim2.fromScale(1, 0), BackgroundColor3 = BLACK, BorderSizePixel = 0, ZIndex = 40 }, c.gui)
	c.bottom = make("Frame", { Size = UDim2.fromScale(1, 0), Position = UDim2.fromScale(0, 1), AnchorPoint = Vector2.new(0, 1), BackgroundColor3 = BLACK, BorderSizePixel = 0, ZIndex = 40 }, c.gui)
	c.flash = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 50 }, c.gui)
	c.hidden = {}
	for _, g in player.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled and g ~= c.gui then
			g.Enabled = false
			table.insert(c.hidden, g)
		end
	end
	c.grade = make("ColorCorrectionEffect", { Name = "PieCinemaGrade" }, Lighting)
	c.camV = make("CFrameValue", { Value = camera.CFrame }, c.gui)
	c.fov = camera.FieldOfView
	c.fovV = make("NumberValue", { Value = 70 }, c.gui)
	c.shake = 0
	camera.CameraType = Enum.CameraType.Scriptable
	RunService:BindToRenderStep("PieCinemaCam", Enum.RenderPriority.Camera.Value + 20, function(dt)
		camera.CameraType = Enum.CameraType.Scriptable
		local s = c.shake
		local jitter = s > 0 and CFrame.Angles((math.random() - 0.5) * s * 0.06, (math.random() - 0.5) * s * 0.06, (math.random() - 0.5) * s * 0.03) or CFrame.identity
		camera.CFrame = c.camV.Value * jitter
		camera.FieldOfView = c.fovV.Value
		c.shake = math.max(0, s - dt * 2.2)
	end)
	cinema = c
	return c
end

local function bars(c, size, time)
	tween(c.top, time or 0.4, { Size = UDim2.fromScale(1, size) })
	tween(c.bottom, time or 0.4, { Size = UDim2.fromScale(1, size) })
end

local function grade(c, tint, sat, contrast, time)
	tween(c.grade, time or 0.25, { TintColor = tint or WHITE, Saturation = sat or 0, Contrast = contrast or 0 })
end

local function flash(c, from, time)
	c.flash.BackgroundTransparency = from or 0
	tween(c.flash, time or 0.4, { BackgroundTransparency = 1 })
end

local function shot(c, eye, look, time, style)
	local cf = CFrame.lookAt(eye, look)
	if not time or time <= 0 then
		c.camV.Value = cf
		return nil
	end
	return tween(c.camV, time, { Value = cf }, style or Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
end

-- big chunky stamped text that slams in
local function stamp(c, text, color, size, pos, life, rot)
	local l = make("TextLabel", {
		Size = size or UDim2.fromScale(0.8, 0.22),
		Position = pos or UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Font = FONT,
		TextScaled = true,
		Text = text,
		TextColor3 = color or YELLOW,
		Rotation = rot or 0,
		ZIndex = 45,
	}, c.gui)
	make("UIStroke", { Thickness = 6, Color = STROKE }, l)
	local sc = make("UIScale", { Scale = 2.6 }, l)
	l.TextTransparency = 1
	tween(sc, 0.22, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	tween(l, 0.12, { TextTransparency = 0 })
	if life then
		task.delay(life, function()
			if l.Parent then
				tween(sc, 0.2, { Scale = 1.3 })
				tween(l, 0.2, { TextTransparency = 1 })
				local s = l:FindFirstChildOfClass("UIStroke")
				if s then
					tween(s, 0.2, { Transparency = 1 })
				end
				Debris:AddItem(l, 0.25)
			end
		end)
	end
	return l
end

local function endCinema(c)
	if not c or cinema ~= c then
		return
	end
	cinema = nil
	RunService:UnbindFromRenderStep("PieCinemaCam")
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = c.fov
	c.grade:Destroy()
	for _, g in c.hidden do
		if g.Parent then
			g.Enabled = true
		end
	end
	if c.stage then
		c.stage:Destroy()
	end
	c.gui:Destroy()
end

---------------------------------------------------------------------
-- 3D EFFECTS: floating debris, shockwave, sparks
---------------------------------------------------------------------
local function arenaCenter()
	local arena = workspace:FindFirstChild("PieDodgeArena")
	local line = arena and arena:FindFirstChild("CenterLine", true)
	return line and Vector3.new(line.Position.X, 0.4, line.Position.Z) or Vector3.new(550, 0.4, 455)
end

-- chunks of floor tile that float up slowly (the "domain clash" look), then get blasted outward
local function debrisField(c, center, count)
	c.stage = c.stage or make("Folder", { Name = "PieCinemaStage" }, workspace)
	local chunks = {}
	local colors = { CREAM, Color3.fromRGB(255, 196, 218), Color3.fromRGB(196, 222, 255), Color3.fromRGB(255, 225, 120) }
	for _ = 1, count do
		local a, d = math.random() * math.pi * 2, 5 + math.random() * 14
		local s = 0.5 + math.random() * 1.6
		local p = make("Part", {
			Size = Vector3.new(s, s * 0.45, s * (0.7 + math.random() * 0.6)),
			CFrame = CFrame.new(center + Vector3.new(math.cos(a) * d, 0.3, math.sin(a) * d)) * CFrame.Angles(math.random(), math.random(), math.random()),
			Color = colors[math.random(#colors)],
			Material = Enum.Material.SmoothPlastic,
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CastShadow = true,
		}, c.stage)
		local up = p.CFrame + Vector3.new(0, 2.5 + math.random() * 7, 0)
		tween(p, 4 + math.random() * 1.5, { CFrame = up * CFrame.Angles(math.random() * 2, math.random() * 2, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		table.insert(chunks, p)
	end
	return chunks
end
local function blastDebris(chunks, center)
	for _, p in chunks do
		if p.Parent then
			local out = (p.Position - center) * Vector3.new(1, 0, 1)
			out = out.Magnitude > 0.1 and out.Unit or Vector3.new(1, 0, 0)
			tween(p, 0.9, { CFrame = (p.CFrame + out * (10 + math.random() * 12) + Vector3.new(0, math.random() * 4, 0)) * CFrame.Angles(math.random() * 4, math.random() * 4, 0), Transparency = 1 }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		end
	end
end

local function shockwave(c, pos, color)
	c.stage = c.stage or make("Folder", { Name = "PieCinemaStage" }, workspace)
	for k, col in { color or WHITE, WHITE } do
		local ring = make("Part", {
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.2, 1, 1),
			CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2),
			Color = col,
			Material = Enum.Material.Neon,
			Transparency = 0.15,
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CastShadow = false,
		}, c.stage)
		tween(ring, 0.55 + k * 0.15, { Size = Vector3.new(0.05, 46 - k * 10, 46 - k * 10), Transparency = 1 }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	end
	local light = make("Part", { Size = Vector3.one, CFrame = CFrame.new(pos), Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false }, c.stage)
	local pl = make("PointLight", { Brightness = 12, Range = 40, Color = color or WHITE, Shadows = false }, light)
	tween(pl, 0.7, { Brightness = 0 })
end

local function sparks(c, pos, color, rate)
	c.stage = c.stage or make("Folder", { Name = "PieCinemaStage" }, workspace)
	local holder = make("Part", { Size = Vector3.one * 0.2, CFrame = CFrame.new(pos), Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false }, c.stage)
	local e = make("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(WHITE, color or YELLOW),
		LightEmission = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = NumberSequence.new(0, 1),
		Lifetime = NumberRange.new(0.25, 0.6),
		Speed = NumberRange.new(14, 30),
		SpreadAngle = Vector2.new(180, 180),
		Rate = rate or 0,
		Drag = 3,
	}, holder)
	return holder, e
end

---------------------------------------------------------------------
-- SPLIT SCREEN: both fighters' faces in their colours, a slash and VS between, then it shatters
---------------------------------------------------------------------
local function faceViewport(parent, model, color, flip)
	local vp = make("ViewportFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = color,
		Ambient = Color3.fromRGB(170, 170, 170),
		LightColor = WHITE,
		LightDirection = Vector3.new(flip and 1 or -1, -0.6, -1),
		ZIndex = parent.ZIndex,
	}, parent)
	make("UIGradient", { Color = ColorSequence.new(color:Lerp(WHITE, 0.25), color:Lerp(BLACK, 0.45)), Rotation = flip and 200 or -20 }, vp)
	local head = headOf(model)
	if not head then
		return vp
	end
	local was = model.Archivable
	model.Archivable = true
	local ok, clone = pcall(function()
		return model:Clone()
	end)
	model.Archivable = was
	if not ok or not clone then
		return vp
	end
	for _, d in clone:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("BillboardGui") or d:IsA("Highlight") or d:IsA("Tool") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	clone.Parent = vp
	local cam = make("Camera", { FieldOfView = 30 }, vp)
	vp.CurrentCamera = cam
	local h = clone:FindFirstChild("Head") or head
	local front = h.CFrame.LookVector
	local side = h.CFrame.RightVector * (flip and -1 or 1)
	cam.CFrame = CFrame.lookAt(h.Position + front * 4.6 + side * 1.1 + Vector3.new(0, 0.2, 0), h.Position + Vector3.new(0, -0.15, 0))
	return vp
end

local function splitScreen(c, a, b, colA, colB)
	local holder = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 30, ClipsDescendants = true }, c.gui)
	local left = make("Frame", { Size = UDim2.fromScale(0.54, 1), Position = UDim2.fromScale(-0.6, 0), BackgroundTransparency = 1, ZIndex = 31, ClipsDescendants = true }, holder)
	local right = make("Frame", { Size = UDim2.fromScale(0.54, 1), Position = UDim2.fromScale(1.06, 0), BackgroundTransparency = 1, ZIndex = 31, ClipsDescendants = true }, holder)
	faceViewport(left, a.model, colA, false)
	faceViewport(right, b.model, colB, true)
	-- name plates
	for _, side in { { left, a, colA, 0.06, Enum.TextXAlignment.Left }, { right, b, colB, 0.94, Enum.TextXAlignment.Right } } do
		local l = make("TextLabel", {
			Size = UDim2.fromScale(0.8, 0.12),
			Position = UDim2.fromScale(side[4] == 0.06 and 0.06 or 0.14, 0.72),
			BackgroundTransparency = 1,
			Font = FONT,
			TextScaled = true,
			Text = string.upper(side[2].name),
			TextColor3 = WHITE,
			TextXAlignment = side[5],
			ZIndex = 33,
		}, side[1])
		make("UIStroke", { Thickness = 5, Color = STROKE }, l)
	end
	tween(left, 0.32, { Position = UDim2.fromScale(0, 0) }, Enum.EasingStyle.Quart)
	tween(right, 0.32, { Position = UDim2.fromScale(0.46, 0) }, Enum.EasingStyle.Quart)
	-- the slash down the middle
	local slash = make("Frame", { Size = UDim2.new(0, 22, 1.5, 0), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 14, BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 34 }, holder)
	make("UIStroke", { Thickness = 5, Color = STROKE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, slash)
	slash.Size = UDim2.new(0, 22, 0, 0)
	tween(slash, 0.25, { Size = UDim2.new(0, 22, 1.5, 0) })
	return holder, left, right
end

local function shatter(c, holder, colA, colB)
	sound(SND.glass, 0.8, 1)
	for _ = 1, 22 do
		local s = math.random(60, 220)
		local shard = make("Frame", {
			Size = UDim2.fromOffset(s, s * (0.3 + math.random() * 0.6)),
			Position = UDim2.fromScale(0.25 + math.random() * 0.5, 0.2 + math.random() * 0.6),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = math.random(0, 360),
			BackgroundColor3 = ({ colA, colB, WHITE, WHITE })[math.random(4)],
			BorderSizePixel = 0,
			ZIndex = 36,
		}, c.gui)
		make("UIStroke", { Thickness = 3, Color = STROKE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, shard)
		local dx, dy = (shard.Position.X.Scale - 0.5) * 1.6, (shard.Position.Y.Scale - 0.5) * 1.6
		tween(shard, 0.6 + math.random() * 0.3, {
			Position = shard.Position + UDim2.fromScale(dx + (math.random() - 0.5) * 0.3, dy + 0.25),
			Rotation = shard.Rotation + math.random(-260, 260),
			BackgroundTransparency = 1,
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		Debris:AddItem(shard, 1)
	end
	holder:Destroy()
end

---------------------------------------------------------------------
-- THE INTRO
---------------------------------------------------------------------
local function teamBanner(c, title, names, color, fromLeft)
	local f = make("Frame", {
		Size = UDim2.fromScale(0.46, 0.5),
		Position = UDim2.fromScale(fromLeft and -0.6 or 1.1, 0.25),
		BackgroundTransparency = 1,
		ZIndex = 20,
	}, c.gui)
	local ribbon = make("TextLabel", {
		Size = UDim2.fromScale(1, 0.3),
		BackgroundColor3 = color,
		Font = FONT,
		TextScaled = true,
		Text = title,
		TextColor3 = WHITE,
		Rotation = fromLeft and -5 or 5,
		ZIndex = 21,
	}, f)
	make("UICorner", { CornerRadius = UDim.new(0, 14) }, ribbon)
	make("UIStroke", { Thickness = 5, Color = STROKE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ribbon)
	make("UIStroke", { Thickness = 4, Color = STROKE }, ribbon)
	make("UIPadding", { PaddingTop = UDim.new(0.1, 0), PaddingBottom = UDim.new(0.06, 0), PaddingLeft = UDim.new(0.04, 0), PaddingRight = UDim.new(0.04, 0) }, ribbon)
	local list = make("Frame", { Size = UDim2.fromScale(1, 0.66), Position = UDim2.fromScale(0, 0.34), BackgroundTransparency = 1, ZIndex = 21 }, f)
	make("UIListLayout", { Padding = UDim.new(0.02, 0), HorizontalAlignment = fromLeft and Enum.HorizontalAlignment.Left or Enum.HorizontalAlignment.Right }, list)
	for i, n in names do
		if i > 6 then
			break
		end
		local l = make("TextLabel", { Size = UDim2.fromScale(0.85, 0.15), BackgroundTransparency = 1, Font = FONT, TextScaled = true, Text = n, TextColor3 = WHITE, TextTransparency = 1, LayoutOrder = i, TextXAlignment = fromLeft and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right, ZIndex = 22 }, list)
		local s = make("UIStroke", { Thickness = 3, Color = STROKE, Transparency = 1 }, l)
		task.delay(0.15 + i * 0.12, function()
			tween(l, 0.15, { TextTransparency = 0 })
			tween(s, 0.15, { Transparency = 0 })
		end)
	end
	tween(f, 0.35, { Position = UDim2.fromScale(fromLeft and 0.04 or 0.5, 0.25) }, Enum.EasingStyle.Back)
	return f
end
local function sweepOut(f, toLeft)
	if f and f.Parent then
		tween(f, 0.25, { Position = UDim2.fromScale(toLeft and -0.7 or 1.2, f.Position.Y.Scale) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(f, 0.3)
	end
end

local function runIntro(data)
	-- only the fighters get the show
	local mine = false
	for _, f in data.fighters do
		if f.model == player.Character then
			mine = true
		end
	end
	if not mine or cinema then
		return
	end
	local startAt = data.startAt
	local c = startCinema()
	local center = arenaCenter()
	local up = Vector3.new(0, 1, 0)
	local teams = data.mode == "teams"
	local colA = teams and (TEAM_COLORS[data.a.team] or FFA_COLORS[1]) or FFA_COLORS[1]
	local colB = teams and (TEAM_COLORS[data.b.team] or FFA_COLORS[2]) or FFA_COLORS[2]

	-- 0.0 black, bars in, title
	c.flash.BackgroundColor3 = BLACK
	c.flash.BackgroundTransparency = 0
	shot(c, center + Vector3.new(0, 30, -70), center + Vector3.new(0, 2, 0))
	shot(c, center + Vector3.new(0, 16, -52), center + Vector3.new(0, 2, 0), 1.1)
	bars(c, 0.11, 0.4)
	tween(c.flash, 0.6, { BackgroundTransparency = 1 })
	sound(SND.sting, 0.55, 1, nil, 4)
	stamp(c, "PIE DODGE", YELLOW, UDim2.fromScale(0.7, 0.2), UDim2.fromScale(0.5, 0.42), 0.75)
	stamp(c, teams and "TEAM PIE  vs  TEAM SODA" or "FREE-FOR-ALL", WHITE, UDim2.fromScale(0.6, 0.08), UDim2.fromScale(0.5, 0.58), 0.75)

	-- 0.8 - 4.4: the teams
	waitUntil(startAt, 0.8)
	c.flash.BackgroundColor3 = WHITE
	local names = { Pie = {}, Soda = {}, all = {} }
	for _, f in data.fighters do
		table.insert(names.all, f.name)
		if names[f.team] then
			table.insert(names[f.team], f.name)
		end
	end
	if teams then
		grade(c, Color3.fromRGB(255, 225, 238), 0.15, 0.1)
		shot(c, center + Vector3.new(-22, 5, -26), center + Vector3.new(-38, 3, -8))
		shot(c, center + Vector3.new(-22, 5, 26), center + Vector3.new(-38, 3, 8), 1.8, Enum.EasingStyle.Linear)
		local b1 = teamBanner(c, TEAM_NAMES.Pie, names.Pie, TEAM_COLORS.Pie, false)
		sound(SND.whoosh, 0.6, 0.8)
		waitUntil(startAt, 2.6)
		sweepOut(b1, false)
		flash(c, 0.4, 0.25)
		grade(c, Color3.fromRGB(222, 236, 255), 0.15, 0.1)
		shot(c, center + Vector3.new(22, 5, 26), center + Vector3.new(38, 3, 8))
		shot(c, center + Vector3.new(22, 5, -26), center + Vector3.new(38, 3, -8), 1.8, Enum.EasingStyle.Linear)
		local b2 = teamBanner(c, TEAM_NAMES.Soda, names.Soda, TEAM_COLORS.Soda, true)
		sound(SND.whoosh, 0.6, 0.9)
		waitUntil(startAt, 4.4)
		sweepOut(b2, true)
	else
		-- a slow orbit round everyone
		local b1 = teamBanner(c, "🥧 FREE-FOR-ALL 🥤", names.all, FFA_COLORS[1], true)
		sound(SND.whoosh, 0.6, 0.85)
		local t0 = os.clock()
		while workspace:GetServerTimeNow() < startAt + 4.4 do
			local k = (os.clock() - t0) / 3.6
			local ang = math.rad(-120 + k * 140)
			c.camV.Value = CFrame.lookAt(center + Vector3.new(math.sin(ang) * 40, 9, math.cos(ang) * 28), center + Vector3.new(0, 2, 0))
			RunService.RenderStepped:Wait()
		end
		sweepOut(b1, true)
	end

	-- 4.4 - 5.2: wide shot, VS
	grade(c, WHITE, 0.05, 0.12)
	flash(c, 0.3, 0.3)
	shot(c, center + Vector3.new(0, 46, -30), center)
	shot(c, center + Vector3.new(0, 40, -24), center, 0.8)
	stamp(c, "VS", YELLOW, UDim2.fromScale(0.3, 0.28), UDim2.fromScale(0.5, 0.5), 0.6, -8)
	sound(SND.bass, 0.6, 1, nil, 2)
	c.shake = 1

	-- 5.2 - 6.3: who's clashing? names spin, then lock in
	waitUntil(startAt, 5.2)
	local pick = make("Frame", { Size = UDim2.fromScale(0.86, 0.2), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 25 }, c.gui)
	local slotA = make("TextLabel", { Size = UDim2.fromScale(0.42, 0.62), Position = UDim2.fromScale(0, 0.38), BackgroundColor3 = colA, Font = FONT, TextScaled = true, Text = "?", TextColor3 = WHITE, ZIndex = 26 }, pick)
	local slotB = make("TextLabel", { Size = UDim2.fromScale(0.42, 0.62), Position = UDim2.fromScale(0.58, 0.38), BackgroundColor3 = colB, Font = FONT, TextScaled = true, Text = "?", TextColor3 = WHITE, ZIndex = 26 }, pick)
	for _, s in { slotA, slotB } do
		make("UICorner", { CornerRadius = UDim.new(0, 14) }, s)
		make("UIStroke", { Thickness = 5, Color = STROKE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, s)
		make("UIStroke", { Thickness = 3, Color = STROKE }, s)
		make("UIPadding", { PaddingTop = UDim.new(0.12, 0), PaddingBottom = UDim.new(0.08, 0), PaddingLeft = UDim.new(0.04, 0), PaddingRight = UDim.new(0.04, 0) }, s)
	end
	local head = make("TextLabel", { Size = UDim2.fromScale(0.5, 0.36), Position = UDim2.fromScale(0.25, 0), BackgroundTransparency = 1, Font = FONT, TextScaled = true, Text = "⚔ CLASH ⚔", TextColor3 = YELLOW, ZIndex = 26 }, pick)
	make("UIStroke", { Thickness = 4, Color = STROKE }, head)
	shot(c, center + Vector3.new(0, 14, -26), center + Vector3.new(0, 3, 0), 1)
	local spin = 0
	while workspace:GetServerTimeNow() < startAt + 5.95 do
		spin += 1
		slotA.Text = names.all[math.random(#names.all)]
		slotB.Text = names.all[math.random(#names.all)]
		sound(SND.whoosh, 0.15, 2.2)
		task.wait(0.05 + spin * 0.006)
	end
	slotA.Text, slotB.Text = data.a.name, data.b.name
	sound(SND.guard, 0.7, 1)
	c.shake = 0.6
	for _, s in { slotA, slotB } do
		local sc = make("UIScale", { Scale = 1.25 }, s)
		tween(sc, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	end

	-- 6.3: the clash. The server has moved the two to the middle by now.
	waitUntil(startAt, 6.3)
	pick:Destroy()
	local ma, mb = data.a.model, data.b.model
	local ra, rb = rootOf(ma), rootOf(mb)
	if not (ra and rb) then
		waitUntil(startAt, 10.4)
	else
		bars(c, 0.14, 0.25)
		local chunks = debrisField(c, center, 26)
		local propA, propB = pieProp(ma), pieProp(mb)
		playPose(ma, CLASH_READY, { length = 99 })
		playPose(mb, CLASH_READY, { length = 99 })
		-- close-up: fighter A, in their colour
		grade(c, colA:Lerp(WHITE, 0.55), -0.15, 0.22, 0.1)
		flash(c, 0.2, 0.2)
		local ca = ra.CFrame
		shot(c, (ca * CFrame.new(2.6, 2.2, -4.2)).Position, (ca * CFrame.new(0.6, 2.6, 0)).Position)
		shot(c, (ca * CFrame.new(1.8, 2.3, -3.2)).Position, (ca * CFrame.new(0.6, 2.7, 0)).Position, 0.7)
		sound(SND.whoosh, 0.5, 0.7)
		-- close-up: fighter B
		waitUntil(startAt, 7.0)
		grade(c, colB:Lerp(WHITE, 0.55), -0.15, 0.22, 0.1)
		flash(c, 0.2, 0.2)
		local cb = rb.CFrame
		shot(c, (cb * CFrame.new(-2.6, 2.2, -4.2)).Position, (cb * CFrame.new(-0.6, 2.6, 0)).Position)
		shot(c, (cb * CFrame.new(-1.8, 2.3, -3.2)).Position, (cb * CFrame.new(-0.6, 2.7, 0)).Position, 0.7)
		sound(SND.whoosh, 0.5, 0.8)
		-- wide, low: they lunge at each other
		waitUntil(startAt, 7.7)
		grade(c, WHITE, 0.1, 0.25, 0.1)
		local mid = (ra.Position + rb.Position) / 2
		local dir = (rb.Position - ra.Position) * Vector3.new(1, 0, 1)
		dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(1, 0, 0)
		local perp = dir:Cross(up)
		shot(c, mid + perp * 19 + Vector3.new(0, 1.6, 0), mid + Vector3.new(0, 2.4, 0))
		shot(c, mid + perp * 15 + Vector3.new(0, 1.3, 0), mid + Vector3.new(0, 2.6, 0), 0.9)
		playPose(ma, CLASH_PUSH, { length = 99 })
		playPose(mb, CLASH_PUSH, { length = 99 })
		task.wait(0.2)
		-- IMPACT
		local hit = mid + Vector3.new(0, 3, 0)
		shockwave(c, hit, YELLOW)
		local _, e = sparks(c, hit, YELLOW)
		e:Emit(90)
		blastDebris(chunks, center)
		flash(c, 0, 0.35)
		c.shake = 2.2
		c.fovV.Value = 82
		tween(c.fovV, 0.6, { Value = 70 })
		sound(SND.clang, 0.9, 0.9)
		sound(SND.hit, 0.8, 1, nil, 2.2)
		-- 8.6: split screen of both faces
		waitUntil(startAt, 8.6)
		grade(c, WHITE, 0, 0, 0.1)
		local holder = splitScreen(c, { model = ma, name = data.a.name }, { model = mb, name = data.b.name }, colA, colB)
		sound(SND.whoosh, 0.7, 0.6)
		task.wait(0.35)
		stamp(c, "VS", YELLOW, UDim2.fromScale(0.22, 0.26), UDim2.fromScale(0.5, 0.48), 1.0, -10)
		c.shake = 0.8
		waitUntil(startAt, 10.0)
		shatter(c, holder, colA, colB)
		c.shake = 1.2
		stopPose(ma)
		stopPose(mb)
		if propA then
			propA:Destroy()
		end
		if propB then
			propB:Destroy()
		end
		waitUntil(startAt, 10.2)
		flash(c, 0, 0.7)
	end

	-- 10.4: back to you, the bars open up, the bell rings
	local my = rootOf(player.Character)
	if my then
		local look = Vector3.new(center.X, my.Position.Y + 1, center.Z)
		local back = (my.Position - look) * Vector3.new(1, 0, 1)
		back = back.Magnitude > 0.1 and back.Unit or Vector3.new(0, 0, 1)
		shot(c, my.Position + back * 14 + Vector3.new(0, 7, 0), look)
		shot(c, my.Position + back * 10 + Vector3.new(0, 4.5, 0), look, 1.6)
	end
	grade(c, WHITE, 0, 0, 0.3)
	waitUntil(startAt, 11.0)
	bars(c, 0, 0.6)
	waitUntil(startAt, 11.3)
	sound(SND.bell, 0.9, 1, nil, 2.5)
	sound(SND.crowd, 0.5, 1, nil, 3)
	waitUntil(startAt, 11.9)
	stamp(c, "FIGHT!", YELLOW, UDim2.fromScale(0.62, 0.3), UDim2.fromScale(0.5, 0.42), 0.9, -6)
	c.shake = 1.6
	c.fovV.Value = 78
	tween(c.fovV, 0.5, { Value = 70 })
	sound(SND.hit, 0.6, 1.2, nil, 1.5)
	waitUntil(startAt, 12.45)
	endCinema(c)
end

---------------------------------------------------------------------
-- THE FINAL CLASH (quick-time tug of war)
---------------------------------------------------------------------
local qte = nil
-- one button for everyone: Space / left click on a computer, tap the big button on a phone,
-- A or R2 on a controller
local MASH_KEYS = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.ButtonA] = true, [Enum.KeyCode.ButtonR2] = true, [Enum.KeyCode.ButtonX] = true }
local function inputLabel()
	local last = UserInputService:GetLastInputType()
	if string.find(last.Name, "Gamepad") then
		return "Ⓐ / R2"
	elseif last == Enum.UserInputType.Touch or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) then
		return "TAP!"
	end
	return "SPACE / CLICK"
end

local function press()
	if not qte or not qte.mine or workspace:GetServerTimeNow() < qte.openAt then
		return
	end
	Event:FireServer("qte")
	-- the button squishes and flashes white
	local sc = qte.buttonScale
	sc.Scale = 0.86
	tween(sc, 0.12, { Scale = 1 }, Enum.EasingStyle.Back)
	qte.button.BackgroundColor3 = WHITE
	tween(qte.button, 0.12, { BackgroundColor3 = qte.myColor })
end

local function runQte(data)
	local mine = data.a.model == player.Character or data.b.model == player.Character
	local watching = mine or player:GetAttribute("PieLives") ~= nil
	if not watching then
		return
	end
	if cinema then
		endCinema(cinema)
	end
	local c = startCinema()
	local center = arenaCenter()
	local colA = TEAM_COLORS[data.a.team] or FFA_COLORS[1]
	local colB = TEAM_COLORS[data.b.team] or FFA_COLORS[2]
	local ma, mb = data.a.model, data.b.model
	qte = { c = c, mine = mine, openAt = data.startAt + data.open, endsAt = data.startAt + data.open + data.time, a = ma, b = mb, myColor = data.a.model == player.Character and colA or colB }
	bars(c, 0.1, 0.35)
	grade(c, Color3.fromRGB(255, 240, 230), -0.1, 0.22)
	sound(SND.sting, 0.6, 0.95, nil, 4)
	stamp(c, "⚔ FINAL CLASH ⚔", YELLOW, UDim2.fromScale(0.7, 0.16), UDim2.fromScale(0.5, 0.3), 1.3)
	c.shake = 1
	local propA, propB = pieProp(ma), pieProp(mb)
	playPose(ma, CLASH_PUSH, { length = 99 })
	playPose(mb, CLASH_PUSH, { length = 99 })
	local holder, emitter = sparks(c, center + Vector3.new(0, 3, 0), YELLOW, 50)

	-- the tug-of-war bar: A's colour from the left, B's from the right, a spark where they meet
	local barFrame = make("Frame", { Size = UDim2.fromScale(0.56, 0.05), Position = UDim2.fromScale(0.5, 0.16), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = colB, ZIndex = 30 }, c.gui)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, barFrame)
	make("UIStroke", { Thickness = 4, Color = STROKE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, barFrame)
	local fillA = make("Frame", { Size = UDim2.fromScale(0.5, 1), BackgroundColor3 = colA, BorderSizePixel = 0, ZIndex = 31 }, barFrame)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, fillA)
	local knot = make("Frame", { Size = UDim2.new(0, 14, 1.8, 0), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, ZIndex = 32 }, barFrame)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, knot)
	make("UIStroke", { Thickness = 3, Color = STROKE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, knot)
	for _, side in { { data.a.name, 0, Enum.TextXAlignment.Left, colA }, { data.b.name, 0.5, Enum.TextXAlignment.Right, colB } } do
		local l = make("TextLabel", { Size = UDim2.fromScale(0.5, 1.2), Position = UDim2.fromScale(side[2], 1.25), BackgroundTransparency = 1, Font = FONT, TextScaled = true, Text = string.upper(side[1]), TextColor3 = side[4]:Lerp(WHITE, 0.4), TextXAlignment = side[3], ZIndex = 31 }, barFrame)
		make("UIStroke", { Thickness = 3, Color = STROKE }, l)
	end
	local timer = make("TextLabel", { Size = UDim2.fromScale(0.12, 0.06), Position = UDim2.fromScale(0.5, 0.205), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, Font = FONT, TextScaled = true, Text = "", TextColor3 = WHITE, ZIndex = 31 }, c.gui)
	make("UIStroke", { Thickness = 3, Color = STROKE }, timer)
	local function refreshBar()
		local v = Event:GetAttribute("ClashBar") or 0.5
		tween(fillA, 0.12, { Size = UDim2.fromScale(v, 1) })
		tween(knot, 0.12, { Position = UDim2.fromScale(v, 0.5) })
		-- the sparks slide toward whoever is losing
		local ra, rb = rootOf(ma), rootOf(mb)
		if ra and rb and holder.Parent then
			local mid = ra.Position:Lerp(rb.Position, 0.5 + (v - 0.5) * 0.35)
			holder.CFrame = CFrame.new(mid + Vector3.new(0, 1.2, 0))
		end
	end
	qte.barConn = Event:GetAttributeChangedSignal("ClashBar"):Connect(refreshBar)
	refreshBar()

	-- one big MASH button (only for the two clashing). Works with Space / click, a tap on the
	-- button (or anywhere) on a phone, and A / R2 on a controller.
	if mine then
		local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		local size = touch and 200 or 160
		local b = make("TextButton", {
			Size = UDim2.fromOffset(size, size),
			-- phones: bottom right, under the thumb; everyone else: bottom middle
			Position = touch and UDim2.new(1, -30, 1, -30) or UDim2.fromScale(0.5, 0.74),
			AnchorPoint = touch and Vector2.new(1, 1) or Vector2.new(0.5, 0.5),
			BackgroundColor3 = qte.myColor,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 33,
		}, c.gui)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, b)
		make("UIStroke", { Thickness = 7, Color = WHITE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		qte.button = b
		qte.buttonScale = make("UIScale", {}, b)
		local word = make("TextLabel", { Size = UDim2.fromScale(0.8, 0.42), Position = UDim2.fromScale(0.5, 0.42), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Font = FONT, TextScaled = true, Text = "MASH!", TextColor3 = WHITE, ZIndex = 34 }, b)
		make("UIStroke", { Thickness = 4, Color = STROKE }, word)
		qte.inputText = make("TextLabel", { Size = UDim2.fromScale(0.7, 0.16), Position = UDim2.fromScale(0.5, 0.72), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Font = FONT, TextScaled = true, Text = inputLabel(), TextColor3 = YELLOW, ZIndex = 34 }, b)
		make("UIStroke", { Thickness = 3, Color = STROKE }, qte.inputText)
		b.Activated:Connect(press)
		qte.input = UserInputService.InputBegan:Connect(function(input, processed)
			if MASH_KEYS[input.KeyCode] then
				press()
			elseif (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and not processed then
				press() -- (a click / tap anywhere else counts too)
			end
		end)
	end

	-- a slow orbit round the two
	task.spawn(function()
		local t0 = os.clock()
		while qte and qte.c == c and cinema == c do
			local ra, rb = rootOf(ma), rootOf(mb)
			if ra and rb and not qte.ending then
				local mid = (ra.Position + rb.Position) / 2
				local dir = (rb.Position - ra.Position) * Vector3.new(1, 0, 1)
				dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(1, 0, 0)
				local perp = dir:Cross(Vector3.new(0, 1, 0))
				local ang = math.sin((os.clock() - t0) * 0.35) * 0.5
				local eye = mid + (perp * math.cos(ang) + dir * math.sin(ang)) * 12 + Vector3.new(0, 2.2, 0)
				c.camV.Value = c.camV.Value:Lerp(CFrame.lookAt(eye, mid + Vector3.new(0, 2.6, 0)), 0.12)
			end
			local left = math.max(0, qte.endsAt - workspace:GetServerTimeNow())
			if workspace:GetServerTimeNow() < qte.openAt then
				timer.Text = "GET READY"
			else
				if not qte.saidGo then
					qte.saidGo = true
					stamp(c, "MASH!", YELLOW, UDim2.fromScale(0.4, 0.16), UDim2.fromScale(0.5, 0.45), 0.5, 6)
					sound(SND.bell, 0.6, 1.2, nil, 1.5)
				end
				timer.Text = ("%.1f"):format(left)
			end
			-- the hint under MASH! follows whatever you last used (keyboard / phone / controller)
			if qte.inputText then
				qte.inputText.Text = inputLabel()
			end
			RunService.RenderStepped:Wait()
		end
	end)

	qte.cleanup = function()
		if qte.input then
			qte.input:Disconnect()
		end
		if qte.barConn then
			qte.barConn:Disconnect()
		end
		stopPose(ma)
		stopPose(mb)
		if propA then
			propA:Destroy()
		end
		if propB then
			propB:Destroy()
		end
		emitter.Enabled = false
		qte = nil
		endCinema(c)
	end
end

local function endQte(data)
	if not qte then
		return
	end
	local q = qte
	local c = q.c
	q.ending = true
	-- the winner's pie goes in the loser's face
	local rl = rootOf(data.loser)
	local rw = rootOf(data.winner)
	if rl and rw then
		local dir = (rl.Position - rw.Position) * Vector3.new(1, 0, 1)
		dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(1, 0, 0)
		local perp = dir:Cross(Vector3.new(0, 1, 0))
		shot(c, rl.Position + perp * 6 - dir * 2 + Vector3.new(0, 2.5, 0), rl.Position + Vector3.new(0, 2, 0), 0.25)
		local pie = pieProp(data.winner)
		if pie then
			props[pie] = nil
			placeProp(pie, CFrame.new(rw.Position + Vector3.new(0, 2.5, 0)))
			local goal = rl.Position + Vector3.new(0, 1.6, 0) - dir * 0.8
			local cfv = make("CFrameValue", { Value = CFrame.new(rw.Position + Vector3.new(0, 2.5, 0) + dir) }, pie)
			cfv.Changed:Connect(function(v)
				placeProp(pie, v)
			end)
			tween(cfv, 0.22, { Value = CFrame.new(goal) * CFrame.Angles(math.pi / 2, 0, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Debris:AddItem(pie, 1.6)
		end
		task.delay(0.22, function()
			shockwave(c, rl.Position + Vector3.new(0, 2, 0), CREAM)
			local _, e = sparks(c, rl.Position + Vector3.new(0, 2, 0), CREAM)
			e:Emit(70)
			flash(c, 0, 0.5)
			c.shake = 2.4
			sound(SND.splat, 1, 0.8)
			sound(SND.hit, 0.8, 1, nil, 1.8)
			stamp(c, "K.O.!", YELLOW, UDim2.fromScale(0.5, 0.26), UDim2.fromScale(0.5, 0.38), 1.1, -8)
			stamp(c, string.upper(data.winnerName) .. " WINS THE CLASH!", WHITE, UDim2.fromScale(0.7, 0.08), UDim2.fromScale(0.5, 0.56), 1.1)
		end)
	end
	task.delay(1.85, function()
		if q.cleanup then
			q.cleanup()
		end
	end)
end

---------------------------------------------------------------------
-- MESSAGES
---------------------------------------------------------------------
Event.OnClientEvent:Connect(function(kind, data)
	if kind == "windup" then
		throwAnim(data.model, data.kind)
	elseif kind == "intro" then
		task.spawn(function()
			local ok, err = pcall(runIntro, data)
			if not ok then
				warn("[PieDodgeCinematics] " .. tostring(err))
				if cinema then
					endCinema(cinema)
				end
			end
		end)
	elseif kind == "qte" then
		local ok, err = pcall(runQte, data)
		if not ok then
			warn("[PieDodgeCinematics] " .. tostring(err))
			if cinema then
				endCinema(cinema)
			end
			qte = nil
		end
	elseif kind == "qtePress" then
		if qte and cinema then
			if data.model == player.Character then
				cinema.shake = math.max(cinema.shake, data.good and 0.5 or 0.25)
			end
			if data.good then
				sound(SND.clang, 0.25, 0.9 + math.random() * 0.5)
			end
		end
	elseif kind == "qteEnd" then
		endQte(data)
	elseif kind == "start" then
		-- safety: never leave the camera stuck
		if cinema and not qte then
			endCinema(cinema)
		end
	end
end)
