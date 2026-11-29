-- stepped hills round the edge of the map, classic stud style: stacked dirt blocks, each with a
-- studded grass cap that sticks out a little (like old Roblox terrain). Two rings: lower ones
-- closer in, taller ones behind them.
local hills = Instance.new("Folder")
hills.Name = "Hills"
hills.Parent = folder
do
	local CX, CZ = 385, 150 -- middle of the map
	local GRASS = Color3.fromRGB(112, 176, 84)
	local DIRT = Color3.fromRGB(110, 84, 62)
	local function terrace(cf, w, d, y0, h)
		part(hills, {
			Name = "HillDirt",
			Size = Vector3.new(w, h - 0.8, d),
			CFrame = cf * CFrame.new(0, y0 + (h - 0.8) / 2, 0),
			Color = DIRT,
			Material = Enum.Material.Ground,
			CanQuery = false,
		})
		part(hills, {
			Name = "HillGrass",
			Size = Vector3.new(w + 0.8, 0.8, d + 0.8),
			CFrame = cf * CFrame.new(0, y0 + h - 0.4, 0),
			Color = GRASS:Lerp(Color3.fromRGB(140, 196, 96), rand(0, 0.5)),
			Material = Enum.Material.Plastic,
			TopSurface = Enum.SurfaceType.Studs,
			BottomSurface = Enum.SurfaceType.Inlet,
			CanQuery = false,
		})
	end
	-- one hill: a big base block with smaller ones stacked on it, each nudged off-centre
	local function hill(x, z, yaw, w, d, tiers)
		local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw, 0)
		local y = 0
		local ox, oz = 0, 0
		for t = 1, tiers do
			local h = rng:NextInteger(5, 8)
			terrace(cf * CFrame.new(ox, 0, oz), w, d, y, h)
			-- a smaller side step now and then, like the ledges in the picture
			if rng:NextInteger(1, 3) == 1 and w > 40 then
				local sw, sd = w * rand(0.3, 0.45), d * rand(0.25, 0.4)
				terrace(cf * CFrame.new(ox + rand(-w, w) * 0.3, 0, oz + d / 2 + sd / 2 - 2), sw, sd, y, math.ceil(h * 0.5))
			end
			y += h
			w *= rand(0.6, 0.78)
			d *= rand(0.6, 0.78)
			ox += rand(-0.12, 0.12) * w
			oz += rand(-0.18, 0.08) * d -- lean back, away from the map (local +Z faces the middle)
			if w < 18 or d < 14 then
				break
			end
		end
	end
	-- rings: an ellipse round the map (the shops, road, plaza, Pie Dodge and the Decor Store all fit inside)
	for ringIndex, R in ipairs({ { rx = 660, rz = 500, tiers = { 2, 4 }, size = 1 }, { rx = 800, rz = 620, tiers = { 4, 7 }, size = 1.5 } }) do
		local n = ringIndex == 1 and 30 or 34
		for i = 0, n - 1 do
			local a = (i + rand(-0.2, 0.2) + (ringIndex - 1) * 0.5) / n * math.pi * 2
			local x, z = CX + math.cos(a) * R.rx, CZ + math.sin(a) * R.rz
			-- long side along the ring (local X = the ellipse's tangent), local +Z toward the middle
			local yaw = math.atan2(-math.cos(a) * R.rz, -math.sin(a) * R.rx)
			hill(x, z, yaw, rand(90, 150) * R.size, rand(55, 85) * R.size, rng:NextInteger(R.tiers[1], R.tiers[2]))
		end
	end
end
