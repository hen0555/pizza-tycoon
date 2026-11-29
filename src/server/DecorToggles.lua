---------------------------------------------------------------------
-- DECOR ON EVERY FLOOR + THE MAIN LIGHTS
-- Anything built through Exterior.asDecor is tagged with a decor key ("Decor" attribute), so one
-- switch in the decor settings hides or shows it on every floor (Exterior.showDecor).
-- (Kept on the Upstairs / Exterior tables: this script is near Luau's local limit.)
---------------------------------------------------------------------
Upstairs.LIGHT_ROWS = { [1] = { 4, 16, 28 }, [2] = { -22, -11, 0, 11 }, [3] = { -20, -8, 4, 16 }, [4] = { -18, -6, 6, 18 }, [5] = { -16, -4, 8, 20 } }

-- the warm string-light canopy (first made for floor 2), now the main lights on every floor.
-- rich = the Cafe Lights upgrade: more of the bulbs light up the room
function Upstairs.ceilingLights(plot, floor, rich)
	local old = plot.model:FindFirstChild("CeilingLights" .. floor)
	if old then
		old:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = "CeilingLights" .. floor
	local warm = Color3.fromRGB(255, 214, 150)
	local top = floor == 1 and 21 or Shop.TIERS[floor].h - 2.6
	local R = Shop.FLOOR_R[floor]
	for _, z in Upstairs.LIGHT_ROWS[floor] do
		local half = math.sqrt(math.max(0, R * R - z * z)) - 0.5
		local count = math.max(2, math.floor(half * 2 / 2.4))
		local prev
		for b = 0, count do
			local t = b / count
			local pos = onFloor(plot, floor, -half + t * half * 2, top - math.sin(t * math.pi) * 1.6, z).Position -- sags in the middle
			if prev then
				part(f, { Name = "LightWire", Size = Vector3.new(0.06, 0.06, (pos - prev).Magnitude), CFrame = CFrame.lookAt((prev + pos) / 2, pos), Color = Color3.fromRGB(40, 35, 30), CanCollide = false, CanQuery = false })
			end
			local bulb = part(f, { Name = "CafeBulb", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.45, CFrame = CFrame.new(pos - Vector3.new(0, 0.3, 0)), Color = warm, Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
			if b % (rich and 3 or 5) == 2 then
				local light = Instance.new("PointLight")
				light.Color = Color3.fromRGB(255, 190, 120)
				light.Range = 12
				light.Brightness = rich and 0.75 or 0.6
				light.Shadows = false
				light.Parent = bulb
			end
			prev = pos
		end
	end
	f.Parent = plot.model
	return f
end

-- shows or hides one thing (and keeps what it looked like, to put it back)
function Exterior.decorVisible(x, on)
	if x:IsA("BasePart") or x:IsA("Decal") then
		if not on then
			if x:GetAttribute("DecorT") == nil then
				x:SetAttribute("DecorT", x.Transparency)
				if x:IsA("BasePart") then
					x:SetAttribute("DecorC", x.CanCollide)
				end
			end
			x.Transparency = 1
			if x:IsA("BasePart") then
				x.CanCollide = false
			end
		elseif x:GetAttribute("DecorT") ~= nil then
			x.Transparency = x:GetAttribute("DecorT")
			if x:IsA("BasePart") then
				x.CanCollide = x:GetAttribute("DecorC")
			end
			x:SetAttribute("DecorT", nil)
			x:SetAttribute("DecorC", nil)
		end
	elseif x:IsA("Light") or x:IsA("SurfaceGui") or x:IsA("BillboardGui") or x:IsA("ParticleEmitter") or x:IsA("Fire") or x:IsA("Beam") or x:IsA("Sparkles") or x:IsA("Smoke") or x:IsA("ProximityPrompt") then
		x.Enabled = on
	end
end

-- every piece of that decor on every floor
function Exterior.showDecor(plot, key, on)
	if not plot.model then
		return
	end
	for _, d in plot.model:GetDescendants() do
		if d:GetAttribute("Decor") == key then
			Exterior.decorVisible(d, on)
			for _, x in d:GetDescendants() do
				Exterior.decorVisible(x, on)
			end
		end
	end
end

-- runs a builder and tags what it added to the shop with the decor key (hidden straight away if
-- that decor is switched off)
function Exterior.asDecor(plot, key, fn, ...)
	local before = {}
	for _, c in plot.model:GetChildren() do
		before[c] = true
	end
	local result = table.pack(fn(...))
	for _, c in plot.model:GetChildren() do
		if not before[c] then
			c:SetAttribute("Decor", key)
		end
	end
	if plot.cosmetics and plot.cosmetics[key] == false then
		Exterior.showDecor(plot, key, false)
	end
	return table.unpack(result, 1, result.n)
end

-- the upper floors' decorations belong to the same switches as floor 1's
for name, key in {
	pottedPlant = "plants",
	buildRooftopGarden = "plants",
	sconce = "lanterns",
	buildChandelier = "lanterns",
	buildVintagePosters = "memorabilia",
	ceilingLights = "stringLights",
} do
	local orig = Upstairs[name]
	Upstairs[name] = function(plot, ...)
		return Exterior.asDecor(plot, key, orig, plot, ...)
	end
end

