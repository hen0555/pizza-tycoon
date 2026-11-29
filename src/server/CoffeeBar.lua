-- COFFEE BAR on floor 2's right wall, after Good Coffee, Great Coffee: a front counter for the
-- customers (register, pastry case, stools) and a back counter with the Blender-made mint espresso
-- machine, grinder, thermoses, ice bin and syrups (ReplicatedStorage > FurnitureMeshes > CoffeeBar).
-- Special customers (and VIPs) come up and order a drink; the owner makes it in the coffee minigame
-- (CoffeeBarClient LocalScript) and gets paid by how well it went.
Upstairs.COFFEE = {
	BASE = 400, -- cash for a 1-star drink, before the income multiplier, level and VIP bonus
	PAY = { 0.4, 1, 1.6, 2.5 }, -- x by stars (0-3)
	VIP_PAY = 3,
	WAIT = 240, -- seconds a customer waits for their drink
	RECIPES = {
		{ key = "espresso", name = "Espresso", steps = { "grind", "tamp", "brew" } },
		{ key = "americano", name = "Americano", steps = { "grind", "tamp", "brew", "water_hot" } },
		{ key = "iced_americano", name = "Iced Americano", iced = true, steps = { "ice", "grind", "tamp", "brew", "water_cold" } },
		{ key = "latte", name = "Latte", steps = { "grind", "tamp", "brew", "steam" } },
		{ key = "cappuccino", name = "Cappuccino", foam = true, steps = { "grind", "tamp", "brew", "steam" } },
		{ key = "iced_latte", name = "Iced Latte", iced = true, steps = { "ice", "grind", "tamp", "brew", "milk_cold" } },
		{ key = "caramel_latte", name = "Caramel Latte", syrup = "caramel", steps = { "grind", "tamp", "brew", "syrup", "steam" } },
		{ key = "mocha", name = "Mocha", syrup = "chocolate", steps = { "grind", "tamp", "brew", "syrup", "steam" } },
		{ key = "vanilla_iced_latte", name = "Vanilla Iced Latte", iced = true, syrup = "vanilla", steps = { "ice", "grind", "tamp", "brew", "syrup", "milk_cold" } },
	},
}

-- copies a CoffeeBar kit model (made in Blender) to a spot; returns the new Model
function Upstairs.coffeeKit(parent, name, cf)
	local kit = ReplicatedStorage:FindFirstChild("FurnitureMeshes") and ReplicatedStorage.FurnitureMeshes:FindFirstChild("CoffeeBar")
	local tpl = kit and kit:FindFirstChild(name)
	if not tpl then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = name
	for _, src in tpl:GetChildren() do
		local c = src:Clone()
		c.CFrame = cf * CFrame.new(src.Position) * src.CFrame.Rotation
		c.Parent = model
	end
	model.Parent = parent
	return model
end

function Upstairs.buildEspressoBar(plot)
	local old = plot.model:FindFirstChild("CoffeeBar")
	if old then
		old:Destroy()
	end
	local m = Instance.new("Folder")
	m.Name = "CoffeeBar"
	-- the bar's own frame: local X runs along the counters, -Z faces into the room (the customers),
	-- +Z is the wall behind the barista
	local base = onFloor(plot, 2, 33, 0, -5) * CFrame.Angles(0, math.rad(90), 0)
	local function L(x, y, z)
		return base * CFrame.new(x, y, z)
	end
	local CREAM = Color3.fromRGB(250, 240, 222)
	local MINT = Color3.fromRGB(176, 214, 170)
	local PINK = Color3.fromRGB(240, 186, 186)
	local WOOD = Color3.fromRGB(196, 140, 96)
	local DARKWOOD = Color3.fromRGB(120, 78, 52)
	local function box(name, size, cf, color, material, props)
		local p = part(m, { Name = name, Size = size, CFrame = cf, Color = color, Material = material or Enum.Material.SmoothPlastic })
		for k, v in props or {} do
			p[k] = v
		end
		return p
	end
	-- a counter: cabinet, a wood top with a rounded front lip, a tiled front, a kick plate
	local function counter(x0, x1, z, depth, front)
		local w, cx = x1 - x0, (x0 + x1) / 2
		box("CafeCabinet", Vector3.new(w, 3.3, depth - 0.2), L(cx, 1.65, z), front == "pink" and PINK or MINT)
		box("CafeTop", Vector3.new(w + 0.3, 0.3, depth + 0.2), L(cx, 3.45, z), WOOD, Enum.Material.WoodPlanks)
		box("CafeLip", Vector3.new(w + 0.3, 0.3, 0.3), L(cx, 3.45, z - (depth + 0.2) / 2) * CFrame.Angles(0, 0, math.rad(90)), WOOD, Enum.Material.WoodPlanks, { Shape = Enum.PartType.Cylinder })
		box("CafeKick", Vector3.new(w, 0.35, 0.1), L(cx, 0.18, z - depth / 2 + 0.05), DARKWOOD)
		-- cream tiles on the side facing out (a grid of slightly inset squares)
		local faceZ = front == "pink" and (z - depth / 2 - 0.02) or (z - depth / 2 - 0.02)
		for tx = x0 + 0.5, x1 - 0.4, 1 do
			for ty = 0.75, 2.85, 1 do
				box("CafeTile", Vector3.new(0.88, 0.88, 0.05), L(tx, ty, faceZ), CREAM, Enum.Material.SmoothPlastic, { CanCollide = false })
			end
		end
	end
	counter(-8, 8, -2, 2.4, "pink") -- front counter (customers)
	counter(-7.5, 7.5, 6.5, 2.4, "mint") -- back counter (the machines)
	-- a checker mat behind the bar
	for ix = -7, 6 do
		for iz = 0, 4 do
			box("CafeMat", Vector3.new(1, 0.06, 1), L(ix + 0.5, 0.03, iz + 0.6), (ix + iz) % 2 == 0 and CREAM or Color3.fromRGB(150, 110, 90), Enum.Material.SmoothPlastic, { CanCollide = false })
		end
	end
	-- a back-wall shelf for the syrups and spare cups, and a menu chalkboard
	box("CafeShelf", Vector3.new(6, 0.25, 1.2), L(3.6, 6.05, 7.4), WOOD, Enum.Material.WoodPlanks)
	local menu = box("CafeMenu", Vector3.new(8, 3.4, 0.2), L(-2, 8.6, 7.7), Color3.fromRGB(46, 54, 48))
	box("CafeMenuFrame", Vector3.new(8.4, 3.8, 0.15), L(-2, 8.6, 7.8), WOOD, Enum.Material.WoodPlanks)
	do
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Front
		sg.CanvasSize = Vector2.new(800, 340)
		sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		sg.LightInfluence = 0.3
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.PatrickHand
		t.TextScaled = true
		t.TextColor3 = Color3.fromRGB(245, 240, 225)
		t.Text = "☕ COFFEE MENU ☕\nEspresso · Americano · Latte\nCappuccino · Mocha · Caramel Latte\nIced Latte · Iced Americano · Vanilla Iced Latte"
		t.Parent = sg
		sg.Parent = menu
	end
	-- the equipment (Blender models): on the back counter, facing the aisle
	local top = 3.6
	Upstairs.coffeeKit(m, "Grinder", L(-5.6, top, 6.5))
	Upstairs.coffeeKit(m, "CoffeeMachine", L(-1.5, top, 6.3))
	Upstairs.coffeeKit(m, "MilkPitcher", L(1.4, top, 5.8))
	Upstairs.coffeeKit(m, "Thermos", L(3.3, top, 6.6))
	Upstairs.coffeeKit(m, "IceBin", L(5.7, top, 6.4))
	Upstairs.coffeeKit(m, "CupStack", L(-7.0, top, 6.7))
	Upstairs.coffeeKit(m, "Syrups", L(3.6, 6.18, 7.4))
	Upstairs.coffeeKit(m, "Portafilter", L(-3.9, top + 0.12, 5.7))
	Upstairs.coffeeKit(m, "Tamper", L(-4.3, top, 7.1))
	-- the front counter: register + tip jar, pastry case
	Upstairs.coffeeKit(m, "Register", L(-6, top, -2) * CFrame.Angles(0, math.rad(180), 0))
	Upstairs.coffeeKit(m, "PastryCase", L(4.5, top, -2))
	for _, x in { -5, 2, 5.5 } do
		Upstairs.coffeeKit(m, "CafeStool", L(x, 0, -4.4))
	end
	-- pendant lamps over the front counter
	for _, x in { -5, -1.5, 2.5 } do
		box("CafeLampCord", Vector3.new(0.06, 3.5, 0.06), L(x, 9.4, -2), Color3.fromRGB(40, 40, 40))
		box("CafeLampShade", Vector3.new(1.2, 0.7, 1.2), L(x, 7.4, -2), MINT, Enum.Material.SmoothPlastic, { Shape = Enum.PartType.Ball })
		local bulb = box("CafeLampBulb", Vector3.new(0.45, 0.45, 0.45), L(x, 7.05, -2), Color3.fromRGB(255, 236, 190), Enum.Material.Neon, { Shape = Enum.PartType.Ball, CanCollide = false })
		local light = Instance.new("PointLight")
		light.Range, light.Brightness, light.Color, light.Shadows = 12, 0.7, Color3.fromRGB(255, 220, 170), false
		light.Parent = bulb
	end
	-- named spots the minigame camera and animations use (invisible)
	local function spot(name, cf)
		box(name, Vector3.one * 0.2, cf, CREAM, Enum.Material.SmoothPlastic, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	end
	local M = L(-1.5, top, 6.3)
	spot("SpotGroup", M * CFrame.new(-1.0, 0.72, -1.15)) -- where the portafilter locks in
	spot("SpotCup", M * CFrame.new(-1.0, 0.36, -1.15)) -- the cup under the spouts
	spot("SpotWand", M * CFrame.new(2.45, 0.55, -0.8)) -- steam wand tip
	spot("SpotPitcher", M * CFrame.new(2.4, 0.02, -1.35))
	spot("SpotGrind", L(-5.6, top + 0.42, 5.8)) -- portafilter under the grinder chute
	spot("SpotTamp", L(-3.9, top + 0.12, 5.7))
	spot("SpotIce", L(5.7, top + 0.8, 6.4))
	spot("SpotThermosHot", L(2.9, top, 6.6))
	spot("SpotThermosCold", L(3.7, top, 6.6))
	spot("SpotSyrup", L(3.6, 6.18, 7.4))
	spot("SpotServe", L(-1.5, top, -2))
	spot("SpotCustomer", L(-1.5, 0, -4.6))
	m:SetAttribute("BarCF", base)
	m.Parent = plot.model

	-- the order prompt (only while someone is waiting)
	local promptPart = box("CoffeePromptSpot", Vector3.new(2, 1, 1), L(-1.5, 4.2, -1.6), CREAM, Enum.Material.SmoothPlastic, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Make Coffee"
	prompt.ObjectText = "Coffee Bar"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = promptPart

	Upstairs.boardSign(plot, tierSpot(plot, 2, 92, 9.7, -0.6), 6, 2.2, Color3.fromRGB(70, 110, 80), "COFFEE BAR", Color3.fromRGB(255, 236, 200), nil, "gold")
	plot.state.value += 12

	local cb = plot.coffee or {}
	cb.folder, cb.base, cb.prompt = m, base, prompt
	plot.coffee = cb
	prompt.Triggered:Connect(function(player)
		Upstairs.startCoffee(plot, player)
	end)
	if not cb.loop then
		cb.loop = true
		task.spawn(function()
			task.wait(25)
			while plot.alive and plot.coffee do
				if not plot.coffee.customer then
					Upstairs.coffeeCustomer(plot)
				end
				task.wait(math.random(60, 100))
			end
		end)
	end
end

-- a special customer walks up to the front counter and orders a drink (sometimes a VIP)
function Upstairs.coffeeCustomer(plot)
	local cb = plot.coffee
	if not cb or not cb.folder.Parent or cb.customer then
		return
	end
	local recipes = Upstairs.COFFEE.RECIPES
	local recipe = recipes[math.random(#recipes)]
	local vip = math.random() < 0.3
	local stand = cb.folder:FindFirstChild("SpotCustomer")
	local pos = stand.Position + Vector3.new(0, 3, 0)
	local dir = cb.base:VectorToWorldSpace(Vector3.new(0, 0, 1)) -- facing the counter
	local tpls = plot.friendTemplates
	local rig
	if tpls and #tpls > 0 then
		rig = newAvatarRig(plot.model, pos, tpls[math.random(#tpls)])
	else
		rig = newRig(plot.model, pos, {
			shirt = vip and Color3.fromRGB(120, 40, 140) or Color3.fromHSV(math.random(), 0.45, 0.85),
			pants = Color3.fromRGB(50, 50, 60),
			skin = SKIN[math.random(#SKIN)],
			hat = vip and Color3.fromRGB(255, 205, 60) or nil,
			modelName = "CoffeeCustomer",
		})
	end
	rig.model.Name = "CoffeeCustomer"
	rig.dir = dir
	pose(rig, pos, dir, 0, 0, 0)
	local bubble = label(rig.head, (vip and "👑 VIP: " or "☕ ") .. recipe.name .. " please!", Vector3.new(0, 3.2, 0), Vector2.new(8, 1.6))
	bubble.TextColor3 = vip and Color3.fromRGB(255, 215, 80) or Color3.fromRGB(255, 255, 255)
	local cust = { rig = rig, recipe = recipe, vip = vip, bubble = bubble, expires = os.clock() + Upstairs.COFFEE.WAIT }
	cb.customer = cust
	cb.prompt.ObjectText = (vip and "👑 VIP · " or "") .. recipe.name
	cb.prompt.Enabled = true
	notify(plot.owner, (vip and "👑 A VIP" or "☕ A special customer") .. " wants a " .. recipe.name .. " at the Coffee Bar (floor 2)!")
	playSound(plot.owner, vip and "vip" or "daily")
	task.delay(Upstairs.COFFEE.WAIT, function()
		if cb.customer == cust and not cust.inProgress then
			Upstairs.coffeeLeave(plot, "😢 Too slow...")
		end
	end)
end

function Upstairs.coffeeLeave(plot, text)
	local cb = plot.coffee
	local cust = cb and cb.customer
	if not cust then
		return
	end
	cb.customer = nil
	cb.prompt.Enabled = false
	if cust.bubble and cust.bubble.Parent then
		cust.bubble.Text = text
	end
	task.delay(3, function()
		if cust.rig.model.Parent then
			cust.rig.model:Destroy()
		end
	end)
end

-- the owner takes the order: their screen runs the minigame
function Upstairs.startCoffee(plot, player)
	local cb = plot.coffee
	local cust = cb and cb.customer
	if player ~= plot.owner or not cust or cust.inProgress then
		return
	end
	cust.inProgress = true
	cust.token = HttpService:GenerateGUID(false)
	cust.startedAt = os.clock()
	cb.prompt.Enabled = false
	local r = cust.recipe
	Events.CoffeeEvent:FireClient(player, "start", {
		token = cust.token,
		key = r.key,
		name = r.name,
		steps = r.steps,
		iced = r.iced == true,
		foam = r.foam == true,
		syrup = r.syrup,
		vip = cust.vip,
	})
end

-- the minigame's result: score 0..1 from the client (clamped), paid by stars
function Upstairs.finishCoffee(plot, player, token, action, score)
	local cb = plot.coffee
	local cust = cb and cb.customer
	if not cust or not cust.inProgress or cust.token ~= token then
		return
	end
	if action == "cancel" then
		cust.inProgress = false
		cb.prompt.Enabled = true
		return
	end
	if type(score) ~= "number" or score ~= score or os.clock() - cust.startedAt < 6 then
		return -- (too quick to be real)
	end
	score = math.clamp(score, 0, 1)
	local stars = score >= 0.85 and 3 or score >= 0.6 and 2 or score >= 0.3 and 1 or 0
	local C = Upstairs.COFFEE
	local reward = math.floor(C.BASE * (player:GetAttribute("Mult") or 1) * (1 + Shop.DAILY_LEVEL_BONUS * (player:GetAttribute("Level") or 0)) * (cust.vip and C.VIP_PAY or 1) * C.PAY[stars + 1])
	giveCash(player, reward)
	Shop.Analytics.earn(player, reward, "Coffee bar")
	Events.CoffeeEvent:FireClient(player, "result", { stars = stars, reward = reward, vip = cust.vip })
	playSound(player, stars >= 2 and "vip" or "collect")
	local faces = { "😕 Hmm...", "🙂 Thanks!", "😊 Delicious!", "😍 PERFECT!" }
	task.delay(2.5, function()
		if cb.customer == cust then
			Upstairs.coffeeLeave(plot, faces[stars + 1])
		end
	end)
end
