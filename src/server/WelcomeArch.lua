-- welcome arch over the road: a sandstone arch (two block pillars with a ledge on top and a ring of
-- wedge blocks), with the PIZZA STREET banner hanging inside it.
-- (x = -80: past the first shop's flower beds, lamps and trees, so nothing clips into it)
do
	local archX = -80
	local SPAN = 14 -- middle of each pillar, either side of the road (just outside both sidewalks)
	local PW = 4.6 -- pillar width (along the road's cross-section) = ring thickness
	local DEPTH = 4.2 -- how thick the arch is along the road
	local BASE = 17 -- pillar height
	local ROW = 1.7 -- one course of blocks
	local MORTAR = Color3.fromRGB(120, 108, 88)
	local m = Instance.new("Model")
	m.Name = "WelcomeArch"
	local function stone()
		local t = rand(-1, 1)
		return Color3.fromRGB(196 + t * 18, 178 + t * 18, 138 + t * 16):Lerp(Color3.fromRGB(214, 190, 120), rand(0, 0.35))
	end
	local function block(cf, size)
		part(m, { Name = "ArchStone", Size = size, CFrame = cf, Color = stone(), Material = Enum.Material.Limestone })
	end

	-- pillars: courses of blocks with staggered joints over a mortar core
	for _, side in { -1, 1 } do
		local z0 = roadZ + side * SPAN
		part(m, { Name = "ArchMortar", Size = Vector3.new(DEPTH - 0.3, BASE, PW - 0.3), CFrame = CFrame.new(archX, BASE / 2, z0), Color = MORTAR, Material = Enum.Material.Concrete })
		local rows = math.floor(BASE / ROW)
		for r = 0, rows - 1 do
			local y = r * ROW + ROW / 2
			local widths = r % 2 == 0 and { PW / 2, PW / 2 } or { PW / 4, PW / 2, PW / 4 }
			local zc = z0 - PW / 2
			for _, w in widths do
				block(CFrame.new(archX, y, zc + w / 2), Vector3.new(DEPTH, ROW - 0.14, w - 0.14))
				zc += w
			end
		end
		-- the ledge the arch springs from: a round moulding under a wider slab
		part(m, { Name = "ArchLedge", Size = Vector3.new(DEPTH + 0.9, 0.7, PW + 1.2), CFrame = CFrame.new(archX, BASE + 0.35, z0), Color = stone(), Material = Enum.Material.Limestone })
		part(m, { Name = "ArchMoulding", Shape = Enum.PartType.Cylinder, Size = Vector3.new(PW + 1.0, 0.6, 0.6), CFrame = CFrame.new(archX - (DEPTH / 2 + 0.2), BASE - 0.2, z0) * CFrame.Angles(0, math.rad(90), 0), Color = stone(), Material = Enum.Material.Limestone })
		part(m, { Name = "ArchMoulding", Shape = Enum.PartType.Cylinder, Size = Vector3.new(PW + 1.0, 0.6, 0.6), CFrame = CFrame.new(archX + (DEPTH / 2 + 0.2), BASE - 0.2, z0) * CFrame.Angles(0, math.rad(90), 0), Color = stone(), Material = Enum.Material.Limestone })
		-- a plinth at the foot
		part(m, { Name = "ArchPlinth", Size = Vector3.new(DEPTH + 0.6, 1.2, PW + 0.6), CFrame = CFrame.new(archX, 0.6, z0), Color = stone(), Material = Enum.Material.Limestone })
	end

	-- the ring: two courses of wedge-ish blocks round a half circle (Y/Z plane), joints staggered
	local spring = BASE + 0.7
	local Ri, Ro = SPAN - PW / 2, SPAN + PW / 2
	local Rm = (Ri + Ro) / 2
	local centre = Vector3.new(archX, spring, roadZ)
	local function ring(r0, r1, n, offset)
		local rm = (r0 + r1) / 2
		for i = 0, n - 1 do
			local a = math.pi * (i + offset) / n
			if a > 0 and a < math.pi then
				local radial = Vector3.new(0, math.sin(a), math.cos(a))
				local tangent = Vector3.new(0, math.cos(a), -math.sin(a))
				local len = math.pi * rm / n
				local key = math.abs(a - math.pi / 2) < math.pi / n * 0.6
				block(CFrame.lookAt(centre + radial * rm, centre + radial * rm + tangent, radial), Vector3.new(DEPTH + (key and 0.5 or 0), r1 - r0 - 0.12 + (key and 0.4 or 0), len - 0.14))
			end
		end
	end
	ring(Ri, Rm, 19, 0.5)
	ring(Rm, Ro, 23, 0.5)
	-- mortar behind the ring so the joints read dark
	for i = 0, 35 do
		local a = math.pi * (i + 0.5) / 36
		local radial = Vector3.new(0, math.sin(a), math.cos(a))
		local tangent = Vector3.new(0, math.cos(a), -math.sin(a))
		part(m, { Name = "ArchMortar", Size = Vector3.new(DEPTH - 0.3, Ro - Ri - 0.3, math.pi * Rm / 36 * 1.15), CFrame = CFrame.lookAt(centre + radial * Rm, centre + radial * Rm + tangent, radial), Color = MORTAR, Material = Enum.Material.Concrete })
	end

	-- banner hanging inside the arch (sized so its corners stay under the curve)
	local banner = part(m, {
		Name = "Banner",
		Size = Vector3.new(1, 4.6, 14),
		CFrame = CFrame.new(archX, spring + 5.6, roadZ),
		Color = Color3.fromRGB(255, 240, 210),
		Material = Enum.Material.SmoothPlastic,
	})
	for _, dz in { -4, 4 } do
		local top = spring + math.sqrt(Ri * Ri - dz * dz)
		local y0 = spring + 5.6 + 2.3
		part(m, {
			Name = "BannerRope",
			Size = Vector3.new(0.2, top - y0 + 0.3, 0.2),
			CFrame = CFrame.new(archX, (top + y0) / 2, roadZ + dz),
			Color = Color3.fromRGB(60, 40, 30),
			CanCollide = false,
		})
	end
	-- big colourful 3D letters on both sides of the banner
	local Letters = require(game:GetService("ServerScriptService"):WaitForChild("BlockLetters"))
	for _, face in { Enum.NormalId.Right, Enum.NormalId.Left } do
		Letters.onFace(banner, face, "PIZZA STREET", "candy")
	end
	m.Parent = folder
end

