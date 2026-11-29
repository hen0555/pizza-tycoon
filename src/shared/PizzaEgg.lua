--[[
	PIZZA EGG  -  ModuleScript (ReplicatedStorage > PizzaEgg)
	A pizza egg on a pedestal made only from parts (Neon / Glass / Metal), Beams and
	ParticleEmitters: a melted cheese cage, crispy pepperoni armour plates that breathe open,
	a pulsing sauce core with a slice silhouette inside and two orbiting crust rings.

	SERVER
	  PizzaEgg.build(cframe, eggKey) -> Model   pedestal + egg standing on `cframe` (front = -Z)
	  PizzaEgg.hatch(model, pizzaId)            every player sees that egg hatch that pizza
	CLIENT (PizzaEggClient does this for every egg)
	  PizzaEgg.animate(model) -> controller     starts the idle loop
	  controller:hatch(pizzaId)                 the hatch (yields ~5.6 s; the slice is out at ~2.5 s)

	Everything moves on each player's own screen (smooth, no network traffic); the server only
	builds the parts and says "hatch".
]]

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local PizzaEgg = {}

-- shape (studs)
local RX, RY = 2.6, 3.4 -- egg radii: ~7 studs tall
local PED_H = 3 -- pedestal height
local CENTER_Y = PED_H + RY + 0.3 -- egg middle above the floor
PizzaEgg.CENTER_Y = CENTER_Y

-- hatch timeline (seconds from the start of the hatch)
local BURST = 1.3 -- the shell blows apart
local REVEALED = 2.5 -- the slice has spun up to full size
local HOLD_END = 4.4 -- the slice starts to go
local RESET_END = 5.6 -- the egg has re-formed
PizzaEgg.REVEAL_TIME = HOLD_END -- when a result card can go up

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- one palette per egg in PizzaCatalog (anything else uses classic)
PizzaEgg.PALETTES = {
	classic = {
		cheese = rgb(255, 196, 60), plate = rgb(178, 44, 36), rim = rgb(112, 26, 20),
		sauce = rgb(255, 62, 34), hot = rgb(255, 160, 90), crust = rgb(222, 158, 82), crustDark = rgb(168, 104, 50),
		glass = rgb(255, 232, 180), accent = rgb(255, 110, 40), stone = rgb(62, 54, 60), steam = rgb(255, 246, 236),
	},
	gourmet = {
		cheese = rgb(255, 216, 98), plate = rgb(214, 112, 108), rim = rgb(150, 62, 60),
		sauce = rgb(96, 210, 70), hot = rgb(206, 255, 150), crust = rgb(240, 190, 72), crustDark = rgb(196, 138, 40),
		glass = rgb(240, 255, 214), accent = rgb(255, 214, 60), stone = rgb(54, 62, 52), steam = rgb(250, 255, 240),
	},
	cosmic = {
		cheese = rgb(190, 122, 255), plate = rgb(62, 40, 112), rim = rgb(255, 214, 110),
		sauce = rgb(255, 80, 200), hot = rgb(255, 200, 245), crust = rgb(96, 74, 168), crustDark = rgb(54, 38, 104),
		glass = rgb(196, 176, 255), accent = rgb(120, 240, 255), stone = rgb(36, 30, 56), steam = rgb(220, 210, 255),
	},
}

---------------------------------------------------------------------
-- PART HELPERS
---------------------------------------------------------------------
local FLAT = CFrame.Angles(0, 0, math.pi / 2) -- stands a cylinder up
local FACE_Z = CFrame.Angles(0, math.pi / 2, 0) -- points a cylinder's round face along Z

local function part(parent, props)
	local p = Instance.new(props.ClassName or "Part")
	props.ClassName = nil
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		p[k] = v
	end
	p.Parent = parent
	return p
end

-- an animated piece: remembers its role and its resting spot (relative to the egg's middle)
local function piece(parent, role, rest, props)
	props.CFrame = rest
	local p = part(parent, props)
	p:SetAttribute("Role", role)
	p:SetAttribute("Rest", rest)
	return p
end

-- the egg profile: a little fuller at the bottom
local function radiusAt(y)
	local k = math.clamp(1 - (y / RY) ^ 2, 0, 1)
	return RX * math.sqrt(k) * (1 - 0.1 * y / RY)
end
local function surface(theta, y, out)
	local r = radiusAt(y) + (out or 0)
	return Vector3.new(math.cos(theta) * r, y, math.sin(theta) * r)
end
local function normalAt(theta, y)
	local d = 0.02
	local dr = (radiusAt(math.clamp(y + d, -RY, RY)) - radiusAt(math.clamp(y - d, -RY, RY))) / (2 * d)
	return (Vector3.new(math.cos(theta), 0, math.sin(theta)) - Vector3.new(0, dr, 0)).Unit
end
-- a box lying from p1 to p2 with its face toward n
local function along(p1, p2, n)
	local y = (p2 - p1).Unit
	local z = (n - y * n:Dot(y)).Unit
	return CFrame.fromMatrix((p1 + p2) / 2, y:Cross(z), y, z), (p2 - p1).Magnitude
end

---------------------------------------------------------------------
-- A PIZZA SLICE (tip down, face toward -Z), as a list of pieces round its pivot
---------------------------------------------------------------------
-- look = { crust, sauce, cheese = Color3, toppings = { Color3 }, face = bool }
local function sliceSpec(look, s)
	local W, H = 2.0 * s, 2.4 * s
	local spec = {}
	local function add(props, cf)
		props.CFrame = cf
		table.insert(spec, props)
	end
	-- a triangle from two wedges (the halves either side of the middle line)
	local function triangle(name, w, h, z, thick, color, material)
		local size = Vector3.new(thick, h, w / 2)
		add({ Name = name, ClassName = "WedgePart", Size = size, Color = color, Material = material }, CFrame.fromMatrix(Vector3.new(-w / 4, 0, z), Vector3.new(0, 0, 1), Vector3.new(0, -1, 0), Vector3.new(1, 0, 0)))
		add({ Name = name, ClassName = "WedgePart", Size = size, Color = color, Material = material }, CFrame.fromMatrix(Vector3.new(w / 4, 0, z), Vector3.new(0, 0, -1), Vector3.new(0, -1, 0), Vector3.new(-1, 0, 0)))
	end
	triangle("SliceSauce", W * 1.06, H * 1.03, 0.07 * s, 0.16 * s, look.sauce, Enum.Material.SmoothPlastic)
	triangle("SliceCheese", W * 0.94, H * 0.94, -0.06 * s, 0.16 * s, look.cheese, Enum.Material.SmoothPlastic)
	add({ Name = "SliceCrust", Shape = Enum.PartType.Cylinder, Size = Vector3.new(W * 1.14, 0.46 * s, 0.46 * s), Color = look.crust }, CFrame.new(0, H / 2 + 0.1 * s, 0))
	if look.face then
		for _, x in { -0.3, 0.3 } do
			add({ Name = "SliceEye", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.24 * s, Color = rgb(40, 30, 30) }, CFrame.new(x * s, 0.38 * s, -0.17 * s))
		end
		for k = -2, 2 do
			add({ Name = "SliceSmile", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.11 * s, Color = rgb(40, 30, 30) }, CFrame.new(k * 0.09 * s, (-0.02 + math.abs(k) * 0.04) * s, -0.17 * s))
		end
	else
		local spots = { { -0.32, 0.52 }, { 0.34, 0.46 }, { 0.02, 0.02 }, { -0.1, -0.52 }, { 0.2, -0.22 } }
		local tops = look.toppings and #look.toppings > 0 and look.toppings or nil
		for k, xy in spots do
			if tops or k <= 3 then
				local c = tops and tops[(k - 1) % #tops + 1] or look.cheese:Lerp(rgb(255, 255, 255), 0.35)
				add({ Name = "SliceTopping", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.08 * s, (tops and 0.44 or 0.26) * s, (tops and 0.44 or 0.26) * s), Color = c }, CFrame.new(xy[1] * s, xy[2] * s, -0.17 * s) * FACE_Z)
			end
		end
	end
	-- a cheese drip off the tip
	add({ Name = "SliceDrip", Shape = Enum.PartType.Ball, Size = Vector3.new(0.2, 0.42, 0.2) * s, Color = look.cheese }, CFrame.new(0, -H / 2 - 0.05 * s, -0.04 * s))
	return spec
end

---------------------------------------------------------------------
-- BUILD (server, or anywhere for a preview)
---------------------------------------------------------------------
function PizzaEgg.build(cframe, eggKey)
	local pal = PizzaEgg.PALETTES[eggKey] or PizzaEgg.PALETTES.classic
	local model = Instance.new("Model")
	model.Name = "PizzaEgg"
	model:SetAttribute("EggKey", eggKey)
	local center = cframe * CFrame.new(0, CENTER_Y, 0)
	model:SetAttribute("Center", center)
	local function at(cf)
		return center * cf
	end

	-- the pedestal (doesn't move)
	local ped = Instance.new("Folder")
	ped.Name = "Pedestal"
	ped.Parent = model
	local base = part(ped, { Name = "PedBase", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 7.2, 7.2), CFrame = cframe * CFrame.new(0, 0.3, 0) * FLAT, Color = pal.stone, Material = Enum.Material.Marble, CanCollide = true, CanQuery = true, CastShadow = true })
	part(ped, { Name = "PedStep", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 6.4, 6.4), CFrame = cframe * CFrame.new(0, 0.8, 0) * FLAT, Color = pal.crust, Material = Enum.Material.Wood, CanCollide = true })
	part(ped, { Name = "PedColumn", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 5, 5), CFrame = cframe * CFrame.new(0, 1.7, 0) * FLAT, Color = pal.stone, Material = Enum.Material.Marble, CanCollide = true, CastShadow = true })
	part(ped, { Name = "PedGlow", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, 6.76, 6.76), CFrame = cframe * CFrame.new(0, 2.45, 0) * FLAT, Color = pal.accent, Material = Enum.Material.Neon })
	part(ped, { Name = "PedCap", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 6.6, 6.6), CFrame = cframe * CFrame.new(0, 2.75, 0) * FLAT, Color = pal.stone, Material = Enum.Material.Marble, CanCollide = true })
	part(ped, { Name = "PedPan", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.18, 5.8, 5.8), CFrame = cframe * CFrame.new(0, 3.06, 0) * FLAT, Color = rgb(196, 198, 204), Material = Enum.Material.Metal, CanCollide = true })
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		part(ped, { Name = "PedStud", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.42, CFrame = cframe * CFrame.new(math.cos(a) * 2.55, 1.7, math.sin(a) * 2.55), Color = pal.accent, Material = Enum.Material.Neon })
	end
	model.PrimaryPart = base

	-- the middle: lights, beams, particles and the prompts hang off this (it never moves)
	local anchor = part(model, { Name = "PromptAnchor", Size = Vector3.one, CFrame = center, Transparency = 1 })
	local light = Instance.new("PointLight")
	light.Name = "CoreLight"
	light.Color = pal.sauce
	light.Range = 16
	light.Brightness = 1.6
	light.Shadows = false
	light.Parent = anchor

	local egg = Instance.new("Folder")
	egg.Name = "Egg"
	egg.Parent = model

	-- the sauce core (two glowing layers) inside a glass shell
	piece(egg, "Core", CFrame.new(), { Name = "Core", Shape = Enum.PartType.Ball, Size = Vector3.new(2.9, 3.9, 2.9), Color = pal.sauce, Material = Enum.Material.Neon, Transparency = 0.12 })
	piece(egg, "CoreHot", CFrame.new(0, 0.1, 0), { Name = "CoreHot", Shape = Enum.PartType.Ball, Size = Vector3.new(1.7, 2.3, 1.7), Color = pal.hot, Material = Enum.Material.Neon })
	piece(egg, "Shell", CFrame.new(), { Name = "Shell", Shape = Enum.PartType.Ball, Size = Vector3.new(RX * 2 * 0.98, RY * 2 * 0.98, RX * 2 * 0.98), Color = pal.glass, Material = Enum.Material.Glass, Transparency = 0.6, Reflectance = 0.1 })
	-- a dark slice shape in front of the core (seen through the glass)
	local dark = { crust = rgb(48, 14, 10), sauce = rgb(40, 10, 8), cheese = rgb(52, 16, 10), toppings = { rgb(30, 6, 6) } }
	for _, props in sliceSpec(dark, 0.62) do
		local rest = CFrame.new(0, 0.05, -1.62) * props.CFrame
		props.CFrame = nil
		props.Name = "Silhouette"
		piece(egg, "Silhouette", rest, props)
	end

	-- melted cheese cage: 8 bands top to bottom between the plate columns, 2 rings round, drips
	local N = 8
	for k = 0, N - 1 do
		local theta = (k + 0.5) / N * math.pi * 2
		local steps = 9
		for j = 0, steps - 1 do
			local y1 = -RY * 0.93 + (j / steps) * RY * 1.9
			local y2 = -RY * 0.93 + ((j + 1) / steps) * RY * 1.9
			local p1, p2 = surface(theta, y1, 0.14), surface(theta, y2, 0.14)
			local cf, len = along(p1, p2, normalAt(theta, (y1 + y2) / 2))
			local w = 0.42 + 0.14 * math.sin(j * 1.7 + k * 2.3)
			piece(egg, "Cheese", cf, { Name = "CheeseBand", Size = Vector3.new(w, len + 0.14, 0.24), Color = pal.cheese, Reflectance = 0.06 })
		end
	end
	for ringIndex, y in { 1.2, -1.7 } do
		local M = 20
		for i = 0, M - 1 do
			local a1, a2 = i / M * math.pi * 2, (i + 1) / M * math.pi * 2
			local p1, p2 = surface(a1, y, 0.2), surface(a2, y, 0.2)
			local cf, len = along(p1, p2, normalAt((a1 + a2) / 2, y))
			piece(egg, "Cheese", cf, { Name = "CheeseRing", Size = Vector3.new(0.3, len + 0.12, 0.26), Color = pal.cheese, Reflectance = 0.06 })
			if ringIndex == 2 and i % 2 == 0 then
				local am = (a1 + a2) / 2
				local len2 = 0.5 + ((i * 37) % 7) / 10
				local d = piece(egg, "Drip", CFrame.new(surface(am, y - len2 / 2 - 0.1, 0.26)), { Name = "CheeseDrip", Shape = Enum.PartType.Ball, Size = Vector3.new(0.32, len2, 0.32), Color = pal.cheese })
				d:SetAttribute("Len", len2)
				d:SetAttribute("Phase", i * 0.7)
			end
		end
	end
	piece(egg, "Cheese", CFrame.new(0, RY * 0.96, 0), { Name = "CheeseCap", Shape = Enum.PartType.Ball, Size = Vector3.new(1.5, 0.6, 1.5), Color = pal.cheese })

	-- crispy pepperoni armour plates (with a darker crisp rim behind), 4 rows x 8 columns; the
	-- middle of the front column is left open as a window onto the core and its slice
	local rows = { { -2.3, 0.95 }, { -0.95, 1.32 }, { 0.45, 1.36 }, { 1.85, 1.02 } }
	local FRONT = 6 -- the column at -Z
	for k = 0, N - 1 do
		local theta = k / N * math.pi * 2
		for r, row in rows do
			if k == FRONT and (r == 2 or r == 3) then
				continue
			end
			local y, d = row[1], row[2]
			local n = normalAt(theta, y)
			local up = (surface(theta, y + 0.05) - surface(theta, y - 0.05)).Unit
			up = (up - n * up:Dot(n)).Unit
			local cf = CFrame.fromMatrix(surface(theta, y, 0.22), n, up, n:Cross(up))
			local phase = k * 0.8 + r * 1.3
			local plate = piece(egg, "Plate", cf, { Name = "Pepperoni", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.22, d, d), Color = pal.plate, Reflectance = 0.04 })
			plate:SetAttribute("Hinge", d / 2)
			plate:SetAttribute("Phase", phase)
			local rim = piece(egg, "Plate", cf * CFrame.new(-0.07, 0, 0), { Name = "PepperoniRim", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.14, d + 0.2, d + 0.2), Color = pal.rim })
			rim:SetAttribute("Hinge", d / 2)
			rim:SetAttribute("Phase", phase)
		end
	end

	-- cracks (hidden until the hatch)
	for c = 0, 2 do
		local theta = -math.pi / 2 + (c - 1) * 1.15
		local prev = surface(theta, 2.9, 0.04)
		for j = 1, 5 do
			local y = 2.9 - j * 0.75
			local nxt = surface(theta + ((j % 2 == 0) and 0.22 or -0.22), y, 0.04)
			local cf, len = along(prev, nxt, normalAt(theta, y))
			local p = piece(egg, "Crack", cf, { Name = "Crack", Size = Vector3.new(0.12, len + 0.08, 0.1), Color = pal.hot, Material = Enum.Material.Neon, Transparency = 1 })
			p:SetAttribute("Order", c * 5 + j)
			prev = nxt
		end
	end

	-- two crust rings orbiting the egg
	local RINGS = PizzaEgg.RINGS
	for ri, R in RINGS do
		for i = 0, R.count - 1 do
			local a = i / R.count * math.pi * 2
			local len = 2 * math.pi * R.radius / R.count * 1.05
			local p = piece(egg, "Ring", CFrame.new(), { Name = "CrustRing", Shape = Enum.PartType.Ball, Size = Vector3.new(R.thick, R.thick * 0.9, len), Color = i % 2 == 0 and pal.crust or pal.crustDark })
			p:SetAttribute("Ring", ri)
			p:SetAttribute("Angle", a)
		end
	end

	-- beams: sauce energy arcing up from the pan into the core
	for k = 0, 3 do
		local a = (k + 0.5) / 4 * math.pi * 2
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		-- a beam bends along its attachments' X axis: rise up out of the pan, bow outward, dip into the core
		local a0 = Instance.new("Attachment")
		a0.Name = "BeamFoot" .. k
		a0.Position = out * 2.3 - Vector3.new(0, CENTER_Y - PED_H - 0.15, 0)
		a0.Axis = (out * 0.4 + Vector3.yAxis).Unit
		a0.Parent = anchor
		local a1 = Instance.new("Attachment")
		a1.Name = "BeamTop" .. k
		a1.Position = out * 0.5 - Vector3.new(0, 1.4, 0)
		a1.Axis = -out
		a1.Parent = anchor
		local beam = Instance.new("Beam")
		beam.Name = "SauceBeam"
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.Color = ColorSequence.new(pal.sauce, pal.hot)
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Width0, beam.Width1 = 0.45, 0.12
		beam.CurveSize0, beam.CurveSize1 = 1.6, 1.0
		beam.Segments = 12
		beam.FaceCamera = true
		beam.Transparency = NumberSequence.new(0.35)
		beam.Parent = anchor
	end

	-- particles: steam off the top, sparks round the core, and bursts for the hatch (off until then)
	local function emitter(name, pos, props)
		local att = Instance.new("Attachment")
		att.Name = name
		att.Position = pos
		att.Parent = anchor
		local e = Instance.new("ParticleEmitter")
		e.Name = name
		for k, v in props do
			e[k] = v
		end
		e.Parent = att
		return e
	end
	emitter("Steam", Vector3.new(0, RY + 0.3, 0), {
		Rate = 5, Lifetime = NumberRange.new(2, 3), Speed = NumberRange.new(1.2, 2), SpreadAngle = Vector2.new(14, 14),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1.8) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.65), NumberSequenceKeypoint.new(1, 1) }),
		Color = ColorSequence.new(pal.steam), LightEmission = 0.1, Acceleration = Vector3.new(0, 0.6, 0),
	})
	emitter("Sparks", Vector3.new(), {
		Rate = 8, Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(1.5, 3), SpreadAngle = Vector2.new(180, 180),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0) }),
		Color = ColorSequence.new(pal.hot, pal.sauce), LightEmission = 1, Drag = 2,
	})
	emitter("BurstCrumbs", Vector3.new(), {
		Enabled = false, Lifetime = NumberRange.new(1, 1.6), Speed = NumberRange.new(14, 24), SpreadAngle = Vector2.new(180, 180),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0.2) }),
		Color = ColorSequence.new(pal.crust, pal.crustDark), Acceleration = Vector3.new(0, -32, 0), Drag = 1, RotSpeed = NumberRange.new(-200, 200),
	})
	emitter("BurstCheese", Vector3.new(), {
		Enabled = false, Lifetime = NumberRange.new(0.8, 1.3), Speed = NumberRange.new(10, 18), SpreadAngle = Vector2.new(180, 180),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0.1) }),
		Color = ColorSequence.new(pal.cheese), Acceleration = Vector3.new(0, -26, 0), Drag = 1.5,
	})
	emitter("BurstGlow", Vector3.new(), {
		Enabled = false, Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(6, 12), SpreadAngle = Vector2.new(180, 180),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0) }),
		Color = ColorSequence.new(pal.hot), LightEmission = 1,
	})

	-- put everything in place round the middle
	for _, p in egg:GetChildren() do
		p.CFrame = center * p:GetAttribute("Rest")
	end
	model:SetAttribute("Palette", eggKey)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- the client animates every part
	game:GetService("CollectionService"):AddTag(model, "PizzaEgg")
	return model
end

-- the orbiting crust rings (shared by build + animate)
PizzaEgg.RINGS = {
	{ radius = 3.55, y = -0.45, tilt = CFrame.Angles(math.rad(16), 0, math.rad(10)), spin = 0.8, count = 16, thick = 0.55 },
	{ radius = 3.95, y = 0.75, tilt = CFrame.Angles(math.rad(-22), 0, math.rad(-12)), spin = -0.6, count = 18, thick = 0.46 },
}

---------------------------------------------------------------------
-- SERVER: tell everyone to play a hatch
---------------------------------------------------------------------
local function remote()
	if RunService:IsServer() then
		local r = script:FindFirstChild("Hatch")
		if not r then
			r = Instance.new("RemoteEvent")
			r.Name = "Hatch"
			r.Parent = script
		end
		return r
	end
	return script:WaitForChild("Hatch")
end
PizzaEgg.remote = remote

function PizzaEgg.hatch(model, pizzaId)
	remote():FireAllClients(model, pizzaId)
end
if RunService:IsServer() then
	remote() -- made straight away, so every player's PizzaEggClient can hook up to it
end

---------------------------------------------------------------------
-- CLIENT: the idle loop + the hatch
---------------------------------------------------------------------
local Controller = {}
Controller.__index = Controller

local function easeOut(x)
	return 1 - (1 - x) ^ 3
end
local function backOut(x)
	local c1, c3 = 1.9, 2.9
	return 1 + c3 * (x - 1) ^ 3 + c1 * (x - 1) ^ 2
end

function PizzaEgg.animate(model)
	local self = setmetatable({}, Controller)
	self.model = model
	self.center = model:GetAttribute("Center")
	self.pal = PizzaEgg.PALETTES[model:GetAttribute("EggKey")] or PizzaEgg.PALETTES.classic
	self.anchor = model:WaitForChild("PromptAnchor")
	self.light = self.anchor:FindFirstChild("CoreLight")
	self.items = {}
	for _, p in model:WaitForChild("Egg"):GetChildren() do
		table.insert(self.items, {
			part = p,
			role = p:GetAttribute("Role"),
			rest = p:GetAttribute("Rest"),
			size = p.Size,
			t0 = p.Transparency,
			hinge = p:GetAttribute("Hinge"),
			phase = p:GetAttribute("Phase") or 0,
			ring = p:GetAttribute("Ring"),
			angle = p:GetAttribute("Angle"),
			len = p:GetAttribute("Len"),
			order = p:GetAttribute("Order"),
			seed = math.random() * 100,
		})
	end
	self.beams = {}
	for _, b in self.anchor:GetChildren() do
		if b:IsA("Beam") then
			table.insert(self.beams, b)
		end
	end
	self.emitters = {}
	for _, att in self.anchor:GetChildren() do
		local e = att:FindFirstChildOfClass("ParticleEmitter")
		if e then
			self.emitters[e.Name] = e
		end
	end
	self.parts, self.cfs = {}, {}
	self.conn = RunService.RenderStepped:Connect(function()
		self:update(os.clock())
	end)
	return self
end

function Controller:destroy()
	if self.conn then
		self.conn:Disconnect()
		self.conn = nil
	end
	if self.slice then
		self.slice:Destroy()
	end
end

-- where a piece sits at time t (idle), relative to the egg's middle
function Controller:idleCF(it, t, open)
	local role = it.role
	if role == "Plate" then
		-- breathe: each plate swings out from its top edge, a little out of step with the others
		local a = math.rad(3 + 9 * (0.5 + 0.5 * math.sin(t * 1.7 + it.phase)) + (open or 0))
		return it.rest * CFrame.new(0, it.hinge, 0) * CFrame.Angles(0, 0, a) * CFrame.new(0.05 + a * 0.15, -it.hinge, 0)
	elseif role == "Ring" then
		local R = PizzaEgg.RINGS[it.ring]
		local spin = self.ringSpin[it.ring]
		return CFrame.new(0, R.y, 0) * R.tilt * CFrame.Angles(0, it.angle + spin, 0) * CFrame.new(R.radius * (self.ringScale or 1), 0, 0)
	elseif role == "Silhouette" then
		return CFrame.new(0, math.sin(t * 2.2) * 0.05, 0) * it.rest
	end
	return it.rest
end

function Controller:update(now)
	local cam = Workspace.CurrentCamera
	if not self.hatchStart and cam and (cam.CFrame.Position - self.center.Position).Magnitude > 160 then
		return -- too far away to see: save the work
	end
	local dt = now - (self.last or now)
	self.last = now
	local t = now
	local h = self.hatchStart and (now - self.hatchStart) or nil

	-- rings spin faster as the hatch builds
	self.ringSpin = self.ringSpin or { 0, 0 }
	local boost = h and h < BURST and 1 + 5 * (h / BURST) ^ 2 or 1
	for i, R in PizzaEgg.RINGS do
		self.ringSpin[i] += R.spin * boost * dt
	end
	self.ringScale = (h and h >= BURST and h < HOLD_END) and (1 + 3 * (h - BURST)) or 1

	-- the whole egg bobs and sways; it shakes harder and harder before the burst
	local shake = h and h < BURST and (h / BURST) ^ 2 * 0.28 or 0
	local function n(k)
		return math.noise(t * 18, k, 0.5) * shake
	end
	local eggCF = self.center * CFrame.new(n(1), math.sin(t * 1.3) * 0.12 + n(2), n(3)) * CFrame.Angles(n(4) * 0.3, math.sin(t * 0.35) * 0.18, n(5) * 0.3)

	local open = h and h < BURST and (h / BURST) * 22 or 0
	local parts, cfs = self.parts, self.cfs
	table.clear(parts)
	table.clear(cfs)
	local flying = h and h >= BURST and h < HOLD_END
	local fly = flying and (h - BURST) or 0
	for _, it in self.items do
		local cf = eggCF * self:idleCF(it, t, open)
		local p = it.part
		if flying then
			if it.role == "Ring" then
				p.Transparency = math.clamp(fly / 0.8, 0, 1)
			elseif it.role ~= "Crack" then
				-- blown outward from the middle, spinning, falling, fading
				local dir = (cf.Position - eggCF.Position)
				dir = dir.Magnitude > 0.01 and dir.Unit or Vector3.yAxis
				local speed = (it.role == "Plate" and 11 or 7) * (0.8 + 0.4 * ((it.seed % 1)))
				local pos = cf.Position + dir * speed * fly + Vector3.new(0, 6 * fly - 16 * fly * fly, 0)
				cf = CFrame.new(pos) * cf.Rotation * CFrame.Angles(fly * (3 + it.seed % 4), fly * (2 + it.seed % 3), 0)
				local fade = (it.role == "Core" or it.role == "CoreHot" or it.role == "Shell" or it.role == "Silhouette") and 0.25 or 0.7
				p.Transparency = it.t0 + (1 - it.t0) * math.clamp(fly / fade, 0, 1)
				if it.role == "Core" or it.role == "CoreHot" then
					p.Size = it.size * (1 + 2.2 * math.clamp(fly / 0.3, 0, 1))
				end
			else
				p.Transparency = 1
			end
		elseif h and h >= HOLD_END then
			-- re-forming: everything fades back in where it belongs
			local k = math.clamp((h - HOLD_END) / (RESET_END - HOLD_END), 0, 1)
			if it.role == "Crack" then
				p.Transparency = 1
			else
				p.Transparency = 1 - (1 - it.t0) * k
				p.Size = it.size
			end
		elseif h then
			-- building up: cracks light up one after another, the core swells and flickers
			if it.role == "Crack" then
				p.Transparency = h > 0.1 + it.order * 0.06 and (0.1 * (math.noise(t * 30, it.order) + 0.5)) or 1
			elseif it.role == "Core" or it.role == "CoreHot" then
				p.Size = it.size * (1 + 0.25 * (h / BURST) + 0.08 * math.sin(t * 28))
			end
		elseif it.role == "Core" or it.role == "CoreHot" then
			-- idle heartbeat
			local beat = math.max(0, math.sin(t * 2.6)) ^ 3
			p.Size = it.size * (1 + 0.07 * beat)
			p.Transparency = it.t0 + (it.role == "Core" and 0.12 * (1 - beat) or 0)
		elseif it.role == "Drip" then
			local s = 1 + 0.25 * math.sin(t * 1.4 + it.phase)
			p.Size = Vector3.new(it.size.X, it.size.Y * s, it.size.Z)
			cf = cf * CFrame.new(0, -(s - 1) * it.size.Y / 2, 0)
		end
		table.insert(parts, p)
		table.insert(cfs, cf)
	end
	Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)

	-- glow
	local beat = math.max(0, math.sin(t * 2.6)) ^ 3
	if self.light then
		if h and h < BURST then
			self.light.Brightness = 1.6 + 5 * (h / BURST)
		elseif h and h < BURST + 0.6 then
			self.light.Brightness = 8 * (1 - (h - BURST) / 0.6)
		elseif h and h < RESET_END then
			self.light.Brightness = 0.6
		else
			self.light.Brightness = 1.4 + 1.2 * beat
		end
	end
	local bt = (h and h >= BURST and h < RESET_END) and 1 or (0.25 + 0.35 * (1 - beat))
	for _, b in self.beams do
		b.Transparency = NumberSequence.new(bt)
	end

	if self.slice then
		self:updateSlice(h, t)
	end
end

-- the slice that breaks out
function Controller:makeSlice(pizzaId)
	local Catalog = require(ReplicatedStorage:WaitForChild("PizzaCatalog"))
	local p = Catalog.byId[pizzaId]
	local look, glowColor
	if p then
		local function c(t)
			return Color3.fromRGB(t[1], t[2], t[3])
		end
		local tops = {}
		for _, tp in p.toppings or {} do
			table.insert(tops, c(tp))
		end
		look = { crust = c(p.crust), sauce = c(p.sauce), cheese = c(p.cheese), toppings = tops, face = p.face }
		glowColor = c(Catalog.rarityByKey[p.rarity].color)
	else
		look = { crust = self.pal.crust, sauce = self.pal.sauce, cheese = self.pal.cheese, toppings = { self.pal.plate } }
		glowColor = self.pal.accent
	end
	local m = Instance.new("Model")
	m.Name = "HatchedSlice"
	self.sliceItems = {}
	for _, props in sliceSpec(look, 1.45) do
		local rest = props.CFrame
		props.CFrame = self.center * rest
		props.Transparency = 1
		local part0 = part(m, props)
		table.insert(self.sliceItems, { part = part0, rest = rest, size = part0.Size })
	end
	local glow = part(m, { Name = "RarityGlow", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 4.6, 4.6), CFrame = self.center, Color = glowColor, Material = Enum.Material.Neon, Transparency = 1 })
	table.insert(self.sliceItems, { part = glow, rest = CFrame.new(0, 0.2, 0.45) * FACE_Z, size = glow.Size, glow = true })
	local light = Instance.new("PointLight")
	light.Color = glowColor
	light.Range = 18
	light.Brightness = 0
	light.Parent = glow
	self.sliceLight = light
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Rate = 0
	sparkle.Lifetime = NumberRange.new(0.6, 1.2)
	sparkle.Speed = NumberRange.new(2, 5)
	sparkle.SpreadAngle = Vector2.new(180, 180)
	sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	sparkle.Color = ColorSequence.new(glowColor, Color3.new(1, 1, 1))
	sparkle.LightEmission = 1
	sparkle.Parent = glow
	self.sliceSparkle = sparkle
	m.Parent = self.model
	self.slice = m
end

function Controller:updateSlice(h, t)
	if not h or h < BURST then
		return
	end
	local scale, rise, yaw, alpha
	if h < REVEALED then
		local k = (h - BURST) / (REVEALED - BURST)
		scale = math.max(0.15, backOut(k))
		rise = -0.4 + 2.0 * easeOut(k)
		yaw = (1 - easeOut(k)) * math.pi * 4 -- two turns, ending face-on
		alpha = math.clamp(k * 4, 0, 1)
	elseif h < HOLD_END then
		scale, rise, alpha = 1, 1.6 + math.sin((h - REVEALED) * 2.4) * 0.15, 1
		yaw = math.sin((h - REVEALED) * 1.6) * 0.22
	else
		local k = math.clamp((h - HOLD_END) / 0.6, 0, 1)
		scale, rise, yaw, alpha = 1 - easeOut(k), 1.6 + k * 1.5, k * 3, 1 - k
	end
	local pivot = self.center * CFrame.new(0, rise, 0) * CFrame.Angles(0, yaw, 0)
	local parts, cfs = {}, {}
	for _, it in self.sliceItems do
		local s = math.max(scale, 0.01)
		it.part.Size = it.size * s
		table.insert(parts, it.part)
		table.insert(cfs, pivot * CFrame.new(it.rest.Position * s) * it.rest.Rotation)
		it.part.Transparency = it.glow and (1 - 0.28 * alpha * (0.85 + 0.15 * math.sin(t * 6))) or (1 - alpha)
	end
	Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	self.sliceLight.Brightness = 3 * alpha
	self.sliceSparkle.Rate = (h > REVEALED - 0.3 and h < HOLD_END) and 30 or 0
end

-- plays the hatch (yields until the egg has re-formed)
function Controller:hatch(pizzaId)
	while self.hatchStart do
		task.wait(0.2) -- one at a time
	end
	self:makeSlice(pizzaId)
	self.hatchStart = os.clock()
	local burstDone = false
	while os.clock() - self.hatchStart < RESET_END do
		if not burstDone and os.clock() - self.hatchStart >= BURST then
			burstDone = true
			for _, name in { "BurstCrumbs", "BurstCheese", "BurstGlow" } do
				local e = self.emitters[name]
				if e then
					e:Emit(name == "BurstGlow" and 40 or 30)
				end
			end
			-- a white flash ball
			local flash = part(self.model, { Name = "Flash", Shape = Enum.PartType.Ball, Size = Vector3.one * 2, CFrame = self.center, Color = Color3.new(1, 1, 1), Material = Enum.Material.Neon, Transparency = 0.1 })
			TweenService:Create(flash, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.one * 13, Transparency = 1 }):Play()
			task.delay(0.45, function()
				flash:Destroy()
			end)
		end
		task.wait()
	end
	self.hatchStart = nil
	for _, it in self.items do
		it.part.Transparency = it.t0
		it.part.Size = it.size
	end
	if self.slice then
		self.slice:Destroy()
		self.slice = nil
	end
end

return PizzaEgg
