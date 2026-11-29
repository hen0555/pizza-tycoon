--[[
	PREP TABLE CLIENT  -  LOCALSCRIPT  (StarterPlayer > StarterPlayerScripts > PrepTableClient)
	The pizza minigame, after Good Pizza, Great Pizza, played the same way as the Coffee Bar: the
	camera swoops behind the prep counter and slides from station to station while a customer's
	order gets made step by step with one big button (tap / hold) and pick rows:

	  dough     tap 4 times to stretch the dough ball into a base
	  sauce     ladle it from the sauce pan; hold to spread, let go when it reaches the crust
	  cheese    ADD or NO cheese (listen to the order!), then hold to sprinkle
	  toppings  pick the topping, pick where (whole / left half / right half), tap to place, DONE
	  bake      into the brick oven; hold to bake, let go in the green
	  cut       tap CUT for every cut (each one makes 2 more slices), then SERVE

	The server times the bake itself ("cookBake" on hold, "cookStop" on release) and decides the
	pay; how well the pizza matches the order goes up as a 0..1 tip score ("cook", grade, score).
	Colours follow the Pizza Tycoon design system (cream panels, burnt-crust outlines, lime buttons).
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remotes = ReplicatedStorage:WaitForChild("PizzaRemotes")
local Event = remotes:WaitForChild("Minigame")

-- Pizza Tycoon design tokens
local PANEL = Color3.fromRGB(255, 248, 236) -- dough cream
local PANEL2 = Color3.fromRGB(255, 230, 176) -- cheese
local STROKE = Color3.fromRGB(43, 26, 20) -- burnt crust
local MUTED = Color3.fromRGB(110, 74, 54)
local LIME = Color3.fromRGB(78, 214, 36)
local YELLOW = Color3.fromRGB(255, 218, 40)
local RED = Color3.fromRGB(226, 32, 32)
local MONEY = Color3.fromRGB(47, 174, 26)
local LOCKED = Color3.fromRGB(138, 143, 153)
local WHITE = Color3.new(1, 1, 1)
local FONT = Enum.Font.LuckiestGuy
local BODY = Enum.Font.FredokaOne

-- the bake bar: must match BAKE_TIME / BAKE_ZONES in PizzaTycoon (the server grades it)
local BAKE_TIME = 3
local GOOD_FROM, PERFECT_FROM, PERFECT_TO, GOOD_TO = 0.5, 0.62, 0.74, 0.84

local SFX = {
	click = "rbxassetid://9126229267",
	squish = "rbxasset://sounds/switch.mp3",
	pour = "rbxassetid://9117865590", -- "Pour Tea From Pot Into Cup" (Pro Sound Effects)
	fire = "rbxassetid://9119625943",
	ding = "rbxassetid://135994245531128", -- "Ding"
	pop = "rbxassetid://119520002461268", -- ui_hover_bubble_pop_01
}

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

local function sound(id, volume, looped, speed)
	if player:GetAttribute("SetSfx") == false then
		return nil
	end
	local s = make("Sound", { SoundId = id, Volume = volume or 0.5, Looped = looped or false, PlaybackSpeed = speed or 1 }, SoundService)
	s:Play()
	if not looped then
		task.delay(4, function()
			s:Destroy()
		end)
	end
	return s
end

local function round(o, r)
	make("UICorner", { CornerRadius = UDim.new(0, r or 12) }, o)
end
local function outline(o, t)
	make("UIStroke", { Thickness = t or 3, Color = STROKE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
local function text(parent, props)
	props.BackgroundTransparency = 1
	props.Font = props.Font or FONT
	props.TextColor3 = props.TextColor3 or STROKE
	props.TextScaled = true
	return make("TextLabel", props, parent)
end
-- a chunky design-system button: outlined, with a solid drop underneath
local function chunky(parent, props, color, darkText)
	props.BackgroundColor3 = color
	props.Font = FONT
	props.TextScaled = true
	props.TextColor3 = darkText and STROKE or WHITE
	props.AutoButtonColor = true
	local b = make("TextButton", props, parent)
	round(b, 12)
	outline(b, 3)
	make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, b)
	if not darkText then
		make("UIStroke", { Thickness = 1.5, Color = STROKE, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, b)
	end
	return b
end

local function scoreFor(v, lo, hi)
	if v >= lo and v <= hi then
		return 1
	end
	local d = v < lo and lo - v or v - hi
	return math.clamp(1 - d / 0.3, 0, 1)
end

---------------------------------------------------------------------
-- THE ORDER (what the customer asks for)
---------------------------------------------------------------------
local TOPPINGS = {
	pepperoni = { name = "Pepperoni", icon = "🍕", color = Color3.fromRGB(178, 40, 33) },
	mushroom = { name = "Mushroom", icon = "🍄", color = Color3.fromRGB(224, 205, 175) },
	olive = { name = "Olive", icon = "🫒", color = Color3.fromRGB(40, 36, 40) },
	pineapple = { name = "Pineapple", icon = "🍍", color = Color3.fromRGB(255, 220, 70) },
	pepper = { name = "Pepper", icon = "🫑", color = Color3.fromRGB(70, 160, 60) },
}
local TOPPING_KEYS = { "pepperoni", "mushroom", "olive", "pineapple", "pepper" }
local CUSTOMERS = { "🧑‍🍳", "👵", "🧔", "👩", "🧒", "👨‍🦰", "🤠", "🧙", "👮", "🦸" }

local function makeOrder()
	local order = { slices = ({ 4, 6, 8 })[math.random(3)], cheese = math.random() < 0.85, wants = {} }
	local a = TOPPING_KEYS[math.random(#TOPPING_KEYS)]
	local roll = math.random()
	if roll < 0.4 then
		table.insert(order.wants, { kind = a, side = "all", count = math.random(5, 8) })
	elseif roll < 0.8 then
		local b
		repeat
			b = TOPPING_KEYS[math.random(#TOPPING_KEYS)]
		until b ~= a
		table.insert(order.wants, { kind = a, side = "left", count = math.random(3, 5) })
		table.insert(order.wants, { kind = b, side = "right", count = math.random(3, 5) })
	else
		table.insert(order.wants, { kind = a, side = math.random() < 0.5 and "left" or "right", count = math.random(3, 5) })
	end
	return order
end

local function orderSpeech(order)
	local parts = {}
	for _, w in order.wants do
		local where = w.side == "all" and "" or (w.side == "left" and " on the LEFT half" or " on the RIGHT half")
		table.insert(parts, ("%d %s%s"):format(w.count, TOPPINGS[w.kind].name, where))
	end
	return ("%sI'd like %s, cut into %d slices!"):format(order.cheese and "" or "NO cheese please! ", table.concat(parts, " and "), order.slices)
end

---------------------------------------------------------------------
-- THE MINIGAME
---------------------------------------------------------------------
local active = false

local function run()
	if active then
		return
	end
	local plot = workspace:FindFirstChild("Plot_" .. player.Name)
	local station = plot and plot:FindFirstChild("CookStation", true)
	local board = station and station:FindFirstChild("DoughBoard")
	if not board then
		Event:FireServer("cook", "raw", 0)
		return
	end
	active = true
	local order = makeOrder()
	local base = board.CFrame -- local frame: x = along the counter (+x is screen-left), -z = towards the player
	local R = 1 -- pizza radius
	local LEFT = 1 -- local x sign of the screen's left half
	local cancelled = false
	local scores = {}

	-- freeze + hide the player, hide the normal UI
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local walk, jump = hum and hum.WalkSpeed, hum and hum.JumpPower
	if hum then
		hum.WalkSpeed, hum.JumpPower = 0, 0
	end
	local function hideChar(h)
		if char then
			for _, d in char:GetDescendants() do
				if d:IsA("BasePart") or d:IsA("Decal") then
					d.LocalTransparencyModifier = h and 1 or 0
				end
			end
		end
	end
	hideChar(true)
	local hiddenGuis = {}
	for _, g in player.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled and g.Name ~= "PrepTableUI" then
			g.Enabled = false
			table.insert(hiddenGuis, g)
		end
	end
	local guide = workspace:FindFirstChild("PizzaGuide")
	if guide then
		guide.Parent = nil
	end
	local fov = camera.FieldOfView
	camera.FieldOfView = 55

	-- the static props we stand in for: the dough ball, rolling pin, flour, the display pizza on the
	-- peel, and the floating signs
	local hidden, hiddenGui = {}, {}
	local peel = station:FindFirstChild("PeelPaddle")
	for _, d in station:GetDescendants() do
		if d:IsA("BasePart") then
			local hide = d.Name == "Dough" or d.Name == "RollingPin" or d.Name == "Flour"
			if not hide and peel and d ~= peel and d.Name ~= "PeelHandle" then
				local off = d.Position - peel.Position
				hide = Vector2.new(off.X, off.Z).Magnitude < 1.45 and off.Y > -0.05 and off.Y < 0.6
			end
			if hide then
				d.LocalTransparencyModifier = 1
				table.insert(hidden, d)
			end
		elseif (d:IsA("BillboardGui") or d:IsA("ProximityPrompt")) and d.Enabled then
			d.Enabled = false
			table.insert(hiddenGui, d)
		end
	end

	-- the ingredient pans (sauce, cheese, pepperoni, mushroom, basil), nearest the board first
	local pans = {}
	for _, d in station:GetChildren() do
		if d.Name == "IngredientPan" then
			table.insert(pans, d)
		end
	end
	table.sort(pans, function(a, b)
		return base:PointToObjectSpace(a.Position).X > base:PointToObjectSpace(b.Position).X
	end)
	local function panTop(k)
		local p = pans[k]
		return p and p.CFrame * CFrame.new(0, 0.3, 0) or base * CFrame.new(-4.8, 0.3, 0)
	end

	---------------------------------------------------------------- the 3D pizza
	local stage = make("Folder", { Name = "PrepStage" }, workspace)
	local pizza = make("Model", { Name = "PrepPizza" }, stage)
	local P = base * CFrame.new(0, 0.1, 0) -- the pizza's centre, on the board
	local root = make("Part", { Name = "Root", Size = Vector3.one * 0.1, Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CFrame = P }, pizza)
	pizza.PrimaryPart = root
	local FLAT = CFrame.Angles(0, 0, math.pi / 2)
	local function bit(props)
		props.Anchored = true
		props.CanCollide = false
		props.CanQuery = false
		props.CastShadow = false
		props.Material = props.Material or Enum.Material.SmoothPlastic
		return make("Part", props, pizza)
	end
	local function at(x, y, z)
		return pizza:GetPivot() * CFrame.new(x, y, z)
	end
	local function disc(name, x, y, z, d, color, thick)
		return bit({ Name = name, Shape = Enum.PartType.Cylinder, Size = Vector3.new(thick or 0.02, d, d), CFrame = at(x, y, z) * FLAT, Color = color })
	end
	-- tweens a Model's pivot (via a CFrameValue)
	local function move(model, cf, time, style)
		local v = make("CFrameValue", { Value = model:GetPivot() }, model)
		v.Changed:Connect(function(x)
			model:PivotTo(x)
		end)
		local t = tween(v, time, { Value = cf }, style or Enum.EasingStyle.Quad)
		t.Completed:Connect(function()
			v:Destroy()
		end)
		return t
	end
	local function randomIn(maxR, side)
		for _ = 1, 30 do
			local a, d = math.random() * math.pi * 2, math.sqrt(math.random()) * maxR
			local x, z = math.cos(a) * d, math.sin(a) * d
			if side == "all" or (side == "left") == (x * LEFT > 0.05) and math.abs(x) > 0.08 then
				return x, z
			end
		end
		return 0, 0
	end

	local CRUST_RAW, CRUST_BAKED, CRUST_BURNT = Color3.fromRGB(246, 228, 190), Color3.fromRGB(226, 160, 80), Color3.fromRGB(70, 40, 25)
	local CHEESE_RAW, CHEESE_BAKED, CHEESE_BURNT = Color3.fromRGB(255, 240, 190), Color3.fromRGB(255, 200, 70), Color3.fromRGB(90, 60, 30)
	local function bakeColor(raw, baked, burnt, t)
		return t < 0.68 and raw:Lerp(baked, t / 0.68) or baked:Lerp(burnt, (t - 0.68) / 0.32)
	end

	local doughBall = bit({ Name = "DoughBall", Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 0.8, 1.2), CFrame = at(0, 0.4, 0), Color = CRUST_RAW })
	local doughBase, sauce, cheese
	local crust, shreds, placed, cuts = {}, {}, {}, {}

	---------------------------------------------------------------- UI
	local gui = make("ScreenGui", { Name = "PrepTableUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 40 }, player.PlayerGui)
	local fade = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, ZIndex = 50 }, gui)
	-- the order ticket (top left): the customer, what they said, and the steps
	local ticket = make("Frame", { Size = UDim2.fromOffset(280, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.fromOffset(20, 70), BackgroundColor3 = PANEL }, gui)
	round(ticket, 14)
	outline(ticket, 4)
	make("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, ticket)
	make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, ticket)
	local head = make("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, LayoutOrder = 0 }, ticket)
	local face = text(head, { Size = UDim2.fromOffset(44, 44), Text = CUSTOMERS[math.random(#CUSTOMERS)], Font = Enum.Font.GothamBold })
	text(head, { Size = UDim2.new(1, -52, 0, 30), Position = UDim2.fromOffset(52, 8), Text = "🍕 PIZZA ORDER", TextXAlignment = Enum.TextXAlignment.Left })
	local speechBox = make("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = PANEL2, LayoutOrder = 1 }, ticket)
	round(speechBox, 10)
	outline(speechBox, 2)
	make("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, speechBox)
	local speech = make("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Font = BODY, TextSize = 17, TextWrapped = true, TextColor3 = STROKE, TextXAlignment = Enum.TextXAlignment.Left, Text = "\"" .. orderSpeech(order) .. "\"" }, speechBox)
	local STEP_NAMES = {
		dough = "🫓 Stretch the dough",
		sauce = "🥫 Sauce",
		cheese = order.cheese and "🧀 Cheese" or "🧀 Cheese?",
		toppings = "🍕 Toppings",
		bake = "🔥 Bake",
		cut = ("🔪 Cut %d slices"):format(order.slices),
	}
	local STEPS_ORDER = { "dough", "sauce", "cheese", "toppings", "bake", "cut" }
	local stepRows = {}
	for i, st in STEPS_ORDER do
		stepRows[i] = text(ticket, { Size = UDim2.new(1, 0, 0, 22), Text = "○  " .. STEP_NAMES[st], LayoutOrder = 1 + i, Font = BODY, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = MUTED })
	end
	-- the step panel (bottom middle): title, hint, the one big button, and a row for picks
	local panel = make("Frame", { Size = UDim2.fromOffset(500, 160), Position = UDim2.new(0.5, 0, 1, -20), AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = PANEL }, gui)
	round(panel, 18)
	outline(panel, 4)
	local title = text(panel, { Size = UDim2.new(1, -24, 0, 34), Position = UDim2.fromOffset(12, 8), Text = "" })
	local hint = text(panel, { Size = UDim2.new(1, -24, 0, 20), Position = UDim2.fromOffset(12, 44), Text = "", Font = BODY, TextColor3 = MUTED })
	local action = chunky(panel, { Size = UDim2.fromOffset(240, 58), Position = UDim2.new(0.5, 0, 1, -14), AnchorPoint = Vector2.new(0.5, 1), Text = "" }, LIME)
	local close = chunky(gui, { Size = UDim2.fromOffset(46, 46), Position = UDim2.new(1, -20, 0, 70), AnchorPoint = Vector2.new(1, 0), Text = "X" }, RED)
	-- the meter on the right: a vertical gauge with a good (yellow) and a perfect (green) zone
	local meter = make("Frame", { Size = UDim2.fromOffset(48, 270), Position = UDim2.new(1, -40, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = PANEL, Visible = false, ClipsDescendants = false }, gui)
	round(meter, 14)
	outline(meter, 4)
	local goodZone = make("Frame", { BackgroundColor3 = YELLOW, BorderSizePixel = 0, Size = UDim2.fromScale(1, 0) }, meter)
	local zone = make("Frame", { BackgroundColor3 = LIME, BorderSizePixel = 0, Size = UDim2.fromScale(1, 0.2), Position = UDim2.fromScale(0, 0.3) }, meter)
	local meterFill = make("Frame", { BackgroundColor3 = STROKE, BackgroundTransparency = 0.6, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0) }, meter)
	round(meterFill, 14)
	local marker = make("Frame", { Size = UDim2.new(1, 16, 0, 6), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 1), BackgroundColor3 = STROKE }, meter)
	round(marker, 3)
	local meterIcon = text(meter, { Size = UDim2.fromOffset(60, 40), Position = UDim2.new(0.5, 0, 1, 8), AnchorPoint = Vector2.new(0.5, 0), Text = "", Font = Enum.Font.GothamBold })
	local meterLabel = text(meter, { Size = UDim2.fromOffset(90, 26), Position = UDim2.new(0.5, 0, 0, -10), AnchorPoint = Vector2.new(0.5, 1), Text = "" })
	-- feedback pop ("PERFECT!", "Great!", "Oops")
	local pop = text(gui, { Size = UDim2.fromOffset(420, 64), Position = UDim2.fromScale(0.5, 0.3), AnchorPoint = Vector2.new(0.5, 0.5), Text = "", TextColor3 = YELLOW })
	make("UIStroke", { Thickness = 3, Color = STROKE }, pop)
	local function feedback(s)
		pop.Text = s >= 0.95 and "PERFECT!" or s >= 0.7 and "GREAT!" or s >= 0.4 and "OKAY" or "OOPS..."
		pop.TextColor3 = s >= 0.7 and YELLOW or s >= 0.4 and WHITE or RED
		local sc = pop:FindFirstChildOfClass("UIScale") or make("UIScale", {}, pop)
		sc.Scale = 0.5
		tween(sc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		task.delay(0.9, function()
			if pop.Parent then
				pop.Text = ""
			end
		end)
	end
	-- a row of pick buttons in the panel (in place of the big button); returns the picked id
	local function pick(options)
		action.Visible = false
		local picked
		local row = make("Frame", { Size = UDim2.new(1, -24, 0, 62), Position = UDim2.new(0.5, 0, 1, -12), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1 }, panel)
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8) }, row)
		local w = math.min(150, math.floor((476 - 8 * (#options - 1)) / #options))
		for _, opt in options do
			local b = chunky(row, { Size = UDim2.fromOffset(w, 56), Text = opt.text }, opt.color or PANEL2, opt.dark)
			b.Activated:Connect(function()
				picked = picked or opt.id
			end)
		end
		while not picked and not cancelled do
			RunService.RenderStepped:Wait()
		end
		row:Destroy()
		action.Visible = true
		sound(SFX.pop, 0.6)
		return picked
	end

	close.Activated:Connect(function()
		cancelled = true
	end)

	-- one input (the big button / Space / gamepad A) that can be held
	local holding, pressed = false, false
	action.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			holding, pressed = true, true
		end
	end)
	action.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			holding = false
		end
	end)
	local inputConn = UserInputService.InputBegan:Connect(function(i)
		if i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonA then
			holding, pressed = true, true
		end
	end)
	local inputEnd = UserInputService.InputEnded:Connect(function(i)
		if i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonA then
			holding = false
		end
	end)
	local function waitPress()
		pressed = false
		while not pressed and not cancelled do
			RunService.RenderStepped:Wait()
		end
		pressed = false
	end
	local function waitHold()
		pressed = false
		while not holding and not cancelled do
			RunService.RenderStepped:Wait()
		end
		pressed = false
	end

	---------------------------------------------------------------- camera
	camera.CameraType = Enum.CameraType.Scriptable
	local camV = make("CFrameValue", { Value = camera.CFrame }, stage)
	RunService:BindToRenderStep("PrepCam", Enum.RenderPriority.Camera.Value + 15, function()
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = camV.Value
	end)
	-- looking down at the counter from the player's side, centred on a spot (board-local x)
	local function stationAt(x, time)
		local eye = base * CFrame.new(x, 3.6, -2.6)
		local look = base * CFrame.new(x, 0, 0.15)
		return tween(camV, time or 0.6, { Value = CFrame.lookAt(eye.Position, look.Position) }, Enum.EasingStyle.Sine)
	end
	local function stationWorld(cf, time)
		return stationAt(base:PointToObjectSpace(cf.Position).X, time)
	end
	-- a quick dip to black for the long hops (the oven is across the kitchen)
	local function blink(fn)
		tween(fade, 0.25, { BackgroundTransparency = 0 }).Completed:Wait()
		fn()
		task.wait(0.1)
		tween(fade, 0.3, { BackgroundTransparency = 1 })
	end
	-- intro swoop: from over the player's shoulder down onto the board
	local start = base * CFrame.new(0, 6, -9)
	camV.Value = CFrame.lookAt(start.Position, (base * CFrame.new(0, 0.5, 0)).Position)
	task.wait(0.05)
	stationAt(0, 1.2).Completed:Wait()

	local function stepStart(i, ttl, hintText, buttonText, color)
		for k, row in stepRows do
			row.TextColor3 = k < i and MONEY or k == i and STROKE or MUTED
			row.Text = (k < i and "✔  " or k == i and "▶  " or "○  ") .. STEP_NAMES[STEPS_ORDER[k]]
		end
		title.Text = ttl
		hint.Text = hintText
		action.Text = buttonText
		action.BackgroundColor3 = color or LIME
	end

	-- a hold meter: returns the value 0..1 where they let go. good = {lo, hi} draws a yellow zone
	local function holdMeter(icon, unit, lo, hi, speed, onValue, good, onHoldStart)
		meter.Visible = true
		zone.Position = UDim2.fromScale(0, 1 - hi)
		zone.Size = UDim2.fromScale(1, hi - lo)
		goodZone.Visible = good ~= nil
		if good then
			goodZone.Position = UDim2.fromScale(0, 1 - good[2])
			goodZone.Size = UDim2.fromScale(1, good[2] - good[1])
		end
		meterFill.Size = UDim2.fromScale(1, 0)
		marker.Position = UDim2.fromScale(0.5, 1)
		meterIcon.Text = icon
		meterLabel.Text = ""
		waitHold()
		if onHoldStart and not cancelled then
			onHoldStart()
		end
		local v = 0
		local t0 = os.clock()
		while holding and not cancelled do
			RunService.RenderStepped:Wait()
			v = math.min(1, (os.clock() - t0) * speed)
			meterFill.Size = UDim2.fromScale(1, v)
			marker.Position = UDim2.fromScale(0.5, 1 - v)
			meterLabel.Text = unit and unit(v) or ""
			if onValue then
				onValue(v)
			end
			if v >= 1 then
				break
			end
		end
		holding = false
		task.wait(0.25)
		meter.Visible = false
		return v
	end

	---------------------------------------------------------------- the steps
	local STEPS = {}

	-- 1) tap 4 times: the dough ball squashes flat into a base with a puffy crust
	STEPS.dough = function(i)
		stepStart(i, "Stretch the dough", "Tap 4 times to press it out", "PRESS 👐")
		local taps = 0
		while taps < 4 and not cancelled do
			waitPress()
			if cancelled then
				break
			end
			taps += 1
			sound(SFX.squish, 0.6, false, 0.7 + taps * 0.1)
			local f = taps / 4
			local w, h = 1.2 + f * (2 * R - 1.2), 0.8 - f * 0.66
			tween(doughBall, 0.18, { Size = Vector3.new(w, h, w), CFrame = at(0, h / 2, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			action.Text = ("PRESS 👐  %d/4"):format(taps)
		end
		task.wait(0.2)
		doughBall:Destroy()
		doughBase = disc("DoughBase", 0, 0.06, 0, 2 * R, CRUST_RAW, 0.12)
		local n, cr = 22, R - 0.08
		for k = 0, n - 1 do
			local a = (k + 0.5) / n * math.pi * 2
			local pos = Vector3.new(math.cos(a) * cr, 0.13, math.sin(a) * cr)
			local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
			table.insert(crust, bit({ Name = "Crust", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2 * math.pi * cr / n * 1.3, 0.2, 0.2), CFrame = pizza:GetPivot() * CFrame.lookAt(pos, pos + tangent) * CFrame.Angles(0, math.rad(90), 0), Color = CRUST_RAW }))
		end
		return 1
	end

	-- 2) the ladle goes to the sauce pan and back; hold to spread it out to the crust
	STEPS.sauce = function(i)
		local ladle = make("Model", { Name = "Ladle" }, stage)
		local lroot = make("Part", { Name = "Root", Size = Vector3.one * 0.1, Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CFrame = panTop(1) }, ladle)
		ladle.PrimaryPart = lroot
		make("Part", { Name = "Bowl", Shape = Enum.PartType.Ball, Size = Vector3.new(0.5, 0.3, 0.5), CFrame = panTop(1) * CFrame.new(0, 0.1, 0), Color = Color3.fromRGB(200, 205, 212), Material = Enum.Material.Metal, Anchored = true, CanCollide = false, CanQuery = false }, ladle)
		make("Part", { Name = "Scoop", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.02, 0.4, 0.4), CFrame = panTop(1) * CFrame.new(0, 0.22, 0) * FLAT, Color = Color3.fromRGB(196, 44, 32), Anchored = true, CanCollide = false, CanQuery = false }, ladle)
		make("Part", { Name = "Handle", Size = Vector3.new(0.08, 0.08, 1.2), CFrame = panTop(1) * CFrame.new(0, 0.5, -0.55) * CFrame.Angles(math.rad(30), 0, 0), Color = Color3.fromRGB(200, 205, 212), Material = Enum.Material.Metal, Anchored = true, CanCollide = false, CanQuery = false }, ladle)
		stationWorld(panTop(1), 0.6).Completed:Wait()
		stepStart(i, "Spread the sauce", "Hold to spread - let go when it reaches the crust", "HOLD TO SPREAD", RED)
		task.wait(0.25)
		move(ladle, at(0, 0.5, 0), 0.6)
		stationAt(0, 0.6).Completed:Wait()
		sauce = disc("Sauce", 0, 0.125, 0, 0.05, Color3.fromRGB(196, 44, 32))
		local glug
		local full = 2 * (R - 0.12)
		local v = holdMeter("🥫", nil, 0.78, 0.92, 0.42, function(x)
			if not glug then
				glug = sound(SFX.pour, 0.35, true, 0.8)
			end
			local d = math.max(0.05, full * x / 0.85)
			sauce.Size = Vector3.new(0.02, d, d)
			sauce.CFrame = at(0, 0.125, 0) * FLAT
			local a = os.clock() * 7
			ladle:PivotTo(at(math.cos(a) * d * 0.32, 0.45, math.sin(a) * d * 0.32))
		end)
		if glug then
			glug:Destroy()
		end
		move(ladle, panTop(1), 0.5).Completed:Connect(function()
			ladle:Destroy()
		end)
		return scoreFor(v, 0.78, 0.92)
	end

	-- 3) listen to the order: cheese or no cheese; then hold to sprinkle it on
	STEPS.cheese = function(i)
		stepStart(i, "Cheese?", "Did they want cheese? Check the order!", "")
		local choice = pick({
			{ id = "yes", text = "🧀 ADD CHEESE", color = YELLOW, dark = true },
			{ id = "no", text = "🚫 NO CHEESE", color = LOCKED },
		})
		if cancelled then
			return 0
		end
		if choice == "no" then
			return order.cheese and 0 or 1
		end
		stationWorld(panTop(2), 0.5).Completed:Wait()
		task.wait(0.15)
		stationAt(0, 0.5).Completed:Wait()
		stepStart(i, "Sprinkle the cheese", "Hold to sprinkle - let go when it covers the sauce", "HOLD TO SPRINKLE", YELLOW)
		action.TextColor3 = STROKE
		cheese = disc("Cheese", 0, 0.14, 0, 0.05, CHEESE_RAW)
		local full = 2 * (R - 0.2)
		local last = 0
		local v = holdMeter("🧀", nil, 0.74, 0.9, 0.45, function(x)
			local d = math.max(0.05, full * x / 0.82)
			cheese.Size = Vector3.new(0.02, d, d)
			cheese.CFrame = at(0, 0.14, 0) * FLAT
			if os.clock() - last > 0.05 then
				last = os.clock()
				local sx, sz = randomIn(d / 2, "all")
				local s = bit({ Name = "Shred", Size = Vector3.new(0.22, 0.04, 0.05), CFrame = at(sx, 1.2, sz) * CFrame.Angles(0, math.random() * 3, 0), Color = math.random() < 0.3 and Color3.fromRGB(255, 244, 200) or Color3.fromRGB(255, 226, 130) })
				tween(s, 0.25, { CFrame = at(sx, 0.16, sz) * CFrame.Angles(0, math.random() * 3, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				table.insert(shreds, s)
			end
		end)
		action.TextColor3 = WHITE
		if not order.cheese then
			return 0 -- they said NO cheese!
		end
		return scoreFor(v, 0.74, 0.9)
	end

	-- 4) for each part of the order: which topping, where, then tap to drop them on one by one
	local function topping(kind, x, z)
		local t = TOPPINGS[kind]
		local parts = {}
		local y = 0.17
		if kind == "pepperoni" then
			table.insert(parts, disc("PepEdge", x, y, z, 0.32, Color3.fromRGB(115, 22, 18), 0.03))
			table.insert(parts, disc("Pep", x, y + 0.012, z, 0.27, t.color, 0.03))
		elseif kind == "mushroom" then
			table.insert(parts, disc("MushCap", x, y, z, 0.24, t.color, 0.03))
			table.insert(parts, bit({ Name = "MushStem", Size = Vector3.new(0.08, 0.03, 0.14), CFrame = at(x, y + 0.01, z - 0.1), Color = Color3.fromRGB(236, 222, 196) }))
		elseif kind == "olive" then
			table.insert(parts, disc("Olive", x, y, z, 0.16, t.color, 0.04))
			table.insert(parts, disc("OliveHole", x, y + 0.012, z, 0.06, Color3.fromRGB(255, 210, 105), 0.04))
		elseif kind == "pineapple" then
			table.insert(parts, bit({ Name = "Pineapple", Size = Vector3.new(0.18, 0.06, 0.13), CFrame = at(x, y + 0.02, z) * CFrame.Angles(0, math.random() * 3, 0), Color = t.color }))
		else
			table.insert(parts, disc("Pepper", x, y, z, 0.2, t.color, 0.03))
			table.insert(parts, disc("PepperHole", x, y + 0.01, z, 0.12, Color3.fromRGB(255, 226, 130), 0.03))
		end
		-- drop in from above with a little bounce
		for _, p in parts do
			local goal = p.CFrame
			p.CFrame = goal + Vector3.new(0, 0.9, 0)
			tween(p, 0.3, { CFrame = goal }, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)
		end
		table.insert(placed, { kind = kind, x = x, parts = parts })
	end
	STEPS.toppings = function(i)
		local midLine = bit({ Name = "HalfLine", Size = Vector3.new(0.03, 0.01, 2 * R), CFrame = at(0, 0.25, 0), Color = WHITE, Transparency = 0.4, Material = Enum.Material.Neon })
		local rounds = math.max(1, #order.wants)
		for r = 1, rounds do
			if cancelled then
				break
			end
			stepStart(i, rounds > 1 and ("Topping %d of %d"):format(r, rounds) or "Toppings", "Which topping did they ask for?", "")
			local opts = {}
			for _, k in TOPPING_KEYS do
				table.insert(opts, { id = k, text = TOPPINGS[k].icon .. "\n" .. TOPPINGS[k].name, color = PANEL2, dark = true })
			end
			local kind = pick(opts)
			if cancelled then
				break
			end
			hint.Text = "Where does it go?"
			local side = pick({
				{ id = "left", text = "◐ LEFT HALF", color = PANEL2, dark = true },
				{ id = "all", text = "● WHOLE PIZZA", color = PANEL2, dark = true },
				{ id = "right", text = "◑ RIGHT HALF", color = PANEL2, dark = true },
			})
			if cancelled then
				break
			end
			-- tap to place; DONE moves on
			local count = 0
			stepStart(i, ("Add the %s"):format(TOPPINGS[kind].name), "Tap to place one - count them! Then press DONE", TOPPINGS[kind].icon .. " PLACE", LIME)
			action.Size = UDim2.fromOffset(200, 58)
			action.Position = UDim2.new(0.5, -110, 1, -14)
			local done = false
			local doneBtn = chunky(panel, { Size = UDim2.fromOffset(150, 58), Position = UDim2.new(0.5, 110, 1, -14), AnchorPoint = Vector2.new(0.5, 1), Text = "DONE ✔" }, YELLOW, true)
			doneBtn.Activated:Connect(function()
				done = true
			end)
			while not done and not cancelled do
				pressed = false
				while not pressed and not done and not cancelled do
					RunService.RenderStepped:Wait()
				end
				if pressed and not done and not cancelled then
					pressed = false
					count += 1
					local x, z = randomIn(R - 0.3, side)
					topping(kind, x, z)
					sound(SFX.pop, 0.5, false, 0.9 + math.random() * 0.3)
					action.Text = ("%s PLACE  x%d"):format(TOPPINGS[kind].icon, count)
				end
			end
			doneBtn:Destroy()
			action.Size = UDim2.fromOffset(240, 58)
			action.Position = UDim2.new(0.5, 0, 1, -14)
		end
		midLine:Destroy()
		-- score: how close each wanted topping's count is, on the right side; extras cost a bit
		local topS, extra, wanted = 0, 0, {}
		for _, w in order.wants do
			wanted[w.kind] = true
			local n = 0
			for _, p in placed do
				if p.kind == w.kind and (w.side == "all" or (w.side == "left") == (p.x * LEFT > 0)) then
					n += 1
				end
			end
			topS += math.max(0, 1 - math.abs(n - w.count) / w.count)
		end
		topS /= math.max(1, #order.wants)
		for _, p in placed do
			if not wanted[p.kind] then
				extra += 1
			end
		end
		return math.max(0, topS - extra * 0.1)
	end

	-- 5) into the brick oven: hold to bake (the server times it), let go in the green
	local grade = "raw"
	STEPS.bake = function(i)
		local oven = plot:FindFirstChild("Oven", true)
		local mouth = oven and oven:FindFirstChild("OvenMouth")
		local inside, eye, look
		if mouth then
			-- the mouth faces away from the oven's middle
			local out = mouth.Position - oven:GetPivot().Position
			out = Vector3.new(out.X, 0, out.Z).Unit
			-- the pizza sits in the (solid, dark) mouth, which turns see-through while it bakes
			local floorY = mouth.Position.Y - mouth.Size.Y / 2
			local spot = Vector3.new(mouth.Position.X, floorY + 0.05, mouth.Position.Z) - out * 0.1
			inside = CFrame.lookAt(spot, spot - out)
			for _, n in { "OvenMouth", "OvenMouthTop" } do
				local p = oven:FindFirstChild(n)
				if p then
					p.LocalTransparencyModifier = 0.7
					table.insert(hidden, p)
				end
			end
			eye = mouth.Position + out * 7 + Vector3.new(0, 1.6, 0)
			look = mouth.Position - out * 1 - Vector3.new(0, 0.6, 0)
		else
			-- no oven built: bake it right here under the heat lamps
			inside = pizza:GetPivot()
			eye = (base * CFrame.new(0, 3.6, -2.6)).Position
			look = (base * CFrame.new(0, 0, 0.15)).Position
		end
		-- afterwards it comes out onto the wooden peel, lined up with the counter
		local onPeel = peel and CFrame.new(peel.Position + Vector3.new(0, 0.05, 0)) * base.Rotation or base * CFrame.new(3.7, 0, -0.15)
		local outside = inside * CFrame.new(0, 0.9, 4)
		blink(function()
			pizza:PivotTo(outside)
			camV.Value = CFrame.lookAt(eye, look)
		end)
		move(pizza, inside, 0.7, Enum.EasingStyle.Sine).Completed:Wait()
		stepStart(i, "Bake it!", "Hold to bake - let go in the green", "HOLD TO BAKE 🔥", Color3.fromRGB(255, 120, 40))
		local glow = make("PointLight", { Color = Color3.fromRGB(255, 140, 60), Range = 6, Brightness = 0, Shadows = false }, root)
		local roar
		local v = holdMeter("🔥", function(x)
			return x < GOOD_FROM and "RAW" or x <= GOOD_TO and "READY" or "BURNT"
		end, PERFECT_FROM, PERFECT_TO, 1 / BAKE_TIME, function(x)
			glow.Brightness = 1.5 + math.sin(os.clock() * 16) * 0.4
			local crustC = bakeColor(CRUST_RAW, CRUST_BAKED, CRUST_BURNT, x)
			for _, c in crust do
				c.Color = crustC
			end
			if doughBase then
				doughBase.Color = crustC
			end
			local cheeseC = bakeColor(CHEESE_RAW, CHEESE_BAKED, CHEESE_BURNT, x)
			if cheese then
				cheese.Color = cheeseC
			end
			for _, s in shreds do
				s.Color = cheeseC:Lerp(Color3.fromRGB(255, 236, 150), 0.25)
			end
			if not roar then
				roar = sound(SFX.fire, 0.25, true, 0.6)
			end
		end, { GOOD_FROM, GOOD_TO }, function()
			Event:FireServer("cookBake")
		end)
		Event:FireServer("cookStop")
		if roar then
			roar:Destroy()
		end
		glow:Destroy()
		if v >= PERFECT_FROM and v <= PERFECT_TO then
			grade = "perfect"
		elseif v >= GOOD_FROM and v <= GOOD_TO then
			grade = "good"
		elseif v > GOOD_TO then
			grade = "burnt"
		end
		task.wait(0.2)
		move(pizza, outside, 0.5).Completed:Wait()
		blink(function()
			pizza:PivotTo(onPeel)
			stationWorld(onPeel, 0.01)
			task.wait(0.02)
		end)
		return grade == "perfect" and 1 or grade == "good" and 0.7 or 0.15
	end

	-- 6) cut it: each cut makes 2 more slices, then serve
	local slices = 0
	STEPS.cut = function(i)
		stepStart(i, ("Cut it into %d slices"):format(order.slices), "Each cut makes 2 more slices - then SERVE", "CUT 🔪", Color3.fromRGB(40, 150, 230))
		action.Size = UDim2.fromOffset(200, 58)
		action.Position = UDim2.new(0.5, -110, 1, -14)
		local served = false
		local serveBtn = chunky(panel, { Size = UDim2.fromOffset(150, 58), Position = UDim2.new(0.5, 110, 1, -14), AnchorPoint = Vector2.new(0.5, 1), Text = "SERVE 🍽" }, LIME)
		serveBtn.Activated:Connect(function()
			served = true
		end)
		local function redraw()
			for _, c in cuts do
				c:Destroy()
			end
			cuts = {}
			local n = slices / 2
			for k = 0, n - 1 do
				table.insert(cuts, bit({ Name = "Cut", Size = Vector3.new(2 * R - 0.05, 0.015, 0.035), CFrame = at(0, 0.24, 0) * CFrame.Angles(0, k * math.pi / math.max(n, 1), 0), Color = Color3.fromRGB(110, 55, 28) }))
			end
		end
		while not served and not cancelled do
			pressed = false
			while not pressed and not served and not cancelled do
				RunService.RenderStepped:Wait()
			end
			if pressed and not served and not cancelled and slices < 12 then
				pressed = false
				slices += 2
				sound(SFX.click, 0.6, false, 1.4)
				redraw()
				-- the cutter wheel rolls across along the newest cut
				local n = slices / 2
				local wheelCF = at(0, 0.45, 0) * CFrame.Angles(0, (n - 1) * math.pi / math.max(n, 1), 0)
				local wheel = bit({ Name = "Cutter", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.04, 0.5, 0.5), CFrame = wheelCF * CFrame.new(-R, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), Color = Color3.fromRGB(200, 205, 212), Material = Enum.Material.Metal })
				tween(wheel, 0.25, { CFrame = wheelCF * CFrame.new(R, 0, 0) * CFrame.Angles(0, math.pi / 2, 0) }).Completed:Connect(function()
					wheel:Destroy()
				end)
				action.Text = ("CUT 🔪  %d slices"):format(slices)
			end
		end
		serveBtn:Destroy()
		action.Size = UDim2.fromOffset(240, 58)
		action.Position = UDim2.new(0.5, 0, 1, -14)
		return slices == order.slices and 1 or 0.4
	end

	for i, st in STEPS_ORDER do
		if cancelled then
			break
		end
		local ok, s = pcall(STEPS[st], i)
		s = ok and s or 0.5
		if not ok then
			warn("[PrepTable] " .. tostring(s))
		end
		scores[st] = s
		if not cancelled and st ~= "dough" and st ~= "cut" then
			feedback(s)
		end
		task.wait(0.4)
	end

	---------------------------------------------------------------- serve + result
	if not cancelled then
		for k, row in stepRows do
			row.TextColor3 = MONEY
			row.Text = "✔  " .. STEP_NAMES[STEPS_ORDER[k]]
		end
		local orderScore = (scores.sauce or 0) * 0.15 + (scores.cheese or 0) * 0.15 + (scores.toppings or 0) * 0.4 + (scores.cut or 0) * 0.1 + (scores.bake or 0) * 0.2
		Event:FireServer("cook", grade, orderScore)
		title.Text = "Order up! 🍕"
		hint.Text = ""
		action.Visible = false
		-- the box folds up round it
		local P2 = pizza:GetPivot()
		local cardboard = Color3.fromRGB(205, 160, 105)
		local boxBits = {}
		table.insert(boxBits, bit({ Name = "BoxBase", Size = Vector3.new(2 * R + 0.3, 0.06, 2 * R + 0.3), CFrame = P2 * CFrame.new(0, -0.02, 0), Color = cardboard }))
		for _, s in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local wide = s[1] == 0
			table.insert(boxBits, bit({ Name = "BoxWall", Size = Vector3.new(wide and 2 * R + 0.3 or 0.06, 0.32, wide and 0.06 or 2 * R + 0.3), CFrame = P2 * CFrame.new(s[1] * (R + 0.15), 0.15, s[2] * (R + 0.15)), Color = cardboard }))
		end
		local lid = bit({ Name = "BoxLid", Size = Vector3.new(2 * R + 0.34, 0.06, 2 * R + 0.34), CFrame = P2 * CFrame.new(0, 2.2, 0), Color = Color3.fromRGB(226, 60, 40) })
		task.wait(0.3)
		tween(lid, 0.35, { CFrame = P2 * CFrame.new(0, 0.34, 0) }, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out).Completed:Wait()
		sound(SFX.ding, 0.7)
		-- the score card
		local stars = orderScore >= 0.9 and 3 or orderScore >= 0.7 and 2 or orderScore >= 0.45 and 1 or 0
		if grade == "raw" or grade == "burnt" then
			stars = math.min(stars, 1) -- nobody's happy with a raw or burnt pizza
		end
		local REACT = {
			[3] = { "😍", "PERFECTO!" },
			[2] = { "😋", "Mmm, pretty good!" },
			[1] = { "😐", "Not quite what I ordered..." },
			[0] = { "🤢", "That's NOT my pizza!" },
		}
		face.Text = REACT[stars][1]
		speech.Text = "\"" .. REACT[stars][2] .. "\"" .. (grade == "burnt" and "  (it's burnt!)" or grade == "raw" and "  (it's raw!)" or "")
		local card = make("Frame", { Size = UDim2.fromOffset(400, 230), Position = UDim2.fromScale(0.5, 0.45), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = PANEL }, gui)
		round(card, 20)
		outline(card, 4)
		local cardTitle = text(card, { Size = UDim2.new(1, -20, 0, 46), Position = UDim2.fromOffset(10, 12), Text = ({ "NOT QUITE...", "NICE!", "DELICIOUS!", "PERFECT PIZZA!" })[stars + 1], TextColor3 = WHITE })
		make("UIStroke", { Thickness = 2.5, Color = STROKE }, cardTitle)
		text(card, { Size = UDim2.new(1, -20, 0, 60), Position = UDim2.fromOffset(10, 62), Text = string.rep("⭐", stars) .. string.rep("☆", 3 - stars), TextColor3 = YELLOW, Font = Enum.Font.GothamBold })
		text(card, { Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 130), Text = ("Order match %d%%  ·  Bake: %s"):format(math.floor(orderScore * 100), grade:upper()), Font = BODY, TextColor3 = MUTED })
		text(card, { Size = UDim2.new(1, -20, 0, 34), Position = UDim2.fromOffset(10, 170), Text = (grade == "perfect" or grade == "good") and "💰 Tip on the way!" or "No pay for that one...", TextColor3 = (grade == "perfect" or grade == "good") and MONEY or RED })
		local sc = make("UIScale", { Scale = 0.4 }, card)
		tween(sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		move(pizza, P2 * CFrame.new(0, 0.6, -1.2), 0.8, Enum.EasingStyle.Sine)
		task.wait(2.8)
	else
		Event:FireServer("cook", "raw", 0)
	end

	---------------------------------------------------------------- clean up
	inputConn:Disconnect()
	inputEnd:Disconnect()
	RunService:UnbindFromRenderStep("PrepCam")
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = fov
	gui:Destroy()
	stage:Destroy()
	for _, d in hidden do
		d.LocalTransparencyModifier = 0
	end
	for _, d in hiddenGui do
		if d.Parent then
			d.Enabled = true
		end
	end
	hideChar(false)
	if guide then
		guide.Parent = workspace
	end
	for _, g in hiddenGuis do
		if g.Parent then
			g.Enabled = true
		end
	end
	if hum and hum.Parent then
		hum.WalkSpeed, hum.JumpPower = walk, jump
	end
	active = false
end

Event.OnClientEvent:Connect(function(kind)
	if kind ~= "cook" then
		return
	end
	local ok, err = pcall(run)
	if not ok then
		warn("[PrepTable] " .. tostring(err))
		RunService:UnbindFromRenderStep("PrepCam")
		camera.CameraType = Enum.CameraType.Custom
		local g = player.PlayerGui:FindFirstChild("PrepTableUI")
		if g then
			g:Destroy()
		end
		local st = workspace:FindFirstChild("PrepStage")
		if st then
			st:Destroy()
		end
		active = false
		Event:FireServer("cook", "raw", 0)
	end
end)
