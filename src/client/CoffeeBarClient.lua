--[[
	COFFEE BAR CLIENT  -  LOCALSCRIPT  (StarterPlayer > StarterPlayerScripts > CoffeeBarClient)
	The coffee minigame, after Good Coffee, Great Coffee. When the owner takes a special customer's
	order at the floor-2 Coffee Bar, the camera swoops behind the counter and slides from station to
	station while they make the drink step by step:

	  ice      scoop ice into the glass (tap 3 times)
	  grind    hold to grind beans into the portafilter, let go in the green
	  tamp     press when the marker is in the green
	  brew     lock the portafilter in, hold to pull the shot, let go in the green
	  syrup    pick the right syrup
	  steam    hold to steam the milk, let go when the thermometer is in the green; it's poured with a heart
	  milk_cold / water_hot / water_cold   hold to pour up to the line

	Every step scores 0..1; the average goes to the server, which pays by stars. The machines are the
	Blender models on the bar; the moving bits (portafilter, tamper, cup, pitcher) are local copies.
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
local Event = remotes:WaitForChild("Coffee")

-- cozy café palette
local CREAM = Color3.fromRGB(255, 246, 230)
local PAPER = Color3.fromRGB(250, 238, 216)
local BROWN = Color3.fromRGB(110, 72, 50)
local BROWN_D = Color3.fromRGB(78, 50, 36)
local MINT = Color3.fromRGB(84, 158, 96) -- (dark enough for white button text)
local GREEN = Color3.fromRGB(96, 190, 110)
local PINK = Color3.fromRGB(240, 150, 160)
local GOLD = Color3.fromRGB(255, 200, 60)
local FONT = Enum.Font.FredokaOne

local SFX = {
	grind = "rbxassetid://76494041032200", -- "Coffee Grinder"
	click = "rbxassetid://9126229267",
	steam = "rbxassetid://9119625943", -- "Steam Screech Espresso Machine 1" (Pro Sound Effects)
	pour = "rbxassetid://9117865590", -- "Pour Tea From Pot Into Cup" (Pro Sound Effects)
	ding = "rbxassetid://135994245531128", -- "Ding"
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

local function sound(id, volume, looped)
	if player:GetAttribute("SetSfx") == false then
		return nil
	end
	local s = make("Sound", { SoundId = id, Volume = volume or 0.5, Looped = looped or false }, SoundService)
	s:Play()
	if not looped then
		task.delay(4, function()
			s:Destroy()
		end)
	end
	return s
end

local function round(o, r)
	make("UICorner", { CornerRadius = UDim.new(0, r or 14) }, o)
end
local function outline(o, t, c)
	make("UIStroke", { Thickness = t or 3, Color = c or BROWN, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
local function text(parent, props)
	props.BackgroundTransparency = 1
	props.Font = props.Font or FONT
	props.TextColor3 = props.TextColor3 or BROWN_D
	props.TextScaled = true
	return make("TextLabel", props, parent)
end

local function scoreFor(v, lo, hi)
	if v >= lo and v <= hi then
		return 1
	end
	local d = v < lo and lo - v or v - hi
	return math.clamp(1 - d / 0.3, 0, 1)
end

---------------------------------------------------------------------
-- 3D helpers: copies of the kit models, moved as one
---------------------------------------------------------------------
local kit = ReplicatedStorage:WaitForChild("FurnitureMeshes"):WaitForChild("CoffeeBar", 30)

local function prop(parent, name, cf)
	local tpl = kit and kit:FindFirstChild(name)
	local model = Instance.new("Model")
	model.Name = name
	local root = make("Part", { Name = "Root", Size = Vector3.one * 0.1, Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CFrame = cf }, model)
	model.PrimaryPart = root
	if tpl then
		for _, src in tpl:GetChildren() do
			local c = src:Clone()
			c.CFrame = cf * CFrame.new(src.Position) * src.CFrame.Rotation
			c.CanCollide = false
			c.Parent = model
		end
	end
	model.Parent = parent
	return model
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

local function liquid(parent, color, radius, material)
	return make("Part", {
		Name = "Liquid",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.01, radius * 2, radius * 2),
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CastShadow = false,
	}, parent)
end

---------------------------------------------------------------------
-- THE MINIGAME
---------------------------------------------------------------------
local active = nil

local function run(order)
	if active then
		return
	end
	local plot = workspace:FindFirstChild("Plot_" .. player.Name)
	local bar = plot and plot:FindFirstChild("CoffeeBar")
	if not bar then
		Event:FireServer("cancel", order.token)
		return
	end
	local base = bar:GetAttribute("BarCF")
	local function S(name)
		local p = bar:FindFirstChild(name)
		return p and p.CFrame or base
	end
	active = { order = order }
	local scores = {}
	local cancelled = false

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
		if g:IsA("ScreenGui") and g.Enabled and g.Name ~= "CoffeeUI" then
			g.Enabled = false
			table.insert(hiddenGuis, g)
		end
	end
	-- the upgrade guide line would cut through the shots
	local guide = workspace:FindFirstChild("PizzaGuide")
	if guide then
		guide.Parent = nil
	end
	-- a cosy, warmer grade while at the bar (the floor's lights wash the pastels out)
	local grade = make("ColorCorrectionEffect", { Name = "CoffeeGrade", Brightness = -0.07, Contrast = 0.1, Saturation = -0.08, TintColor = Color3.fromRGB(250, 248, 246) }, game:GetService("Lighting"))
	local fov = camera.FieldOfView
	camera.FieldOfView = 55

	-- the static copies on the bar we animate stand-ins for
	local hidden = {}
	for _, name in { "Portafilter", "Tamper", "MilkPitcher" } do
		local m = bar:FindFirstChild(name)
		if m then
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					d.LocalTransparencyModifier = 1
					table.insert(hidden, d)
				end
			end
		end
	end

	local stage = make("Folder", { Name = "CoffeeStage" }, workspace)
	local porta = prop(stage, "Portafilter", S("SpotTamp"))
	local tamper = prop(stage, "Tamper", bar:FindFirstChild("Tamper") and bar.Tamper:GetPivot() or S("SpotTamp"))
	local pitcher = prop(stage, "MilkPitcher", S("SpotPitcher"))
	local cupName = order.iced and "IcedGlass" or "LatteCup"
	local cup = prop(stage, cupName, S("SpotCup"))
	local cupTop = order.iced and 0.85 or 0.46
	local cupR = order.iced and 0.24 or 0.3
	local grounds = porta:FindFirstChild("Bean")
	local groundsSize = grounds and grounds.Size
	if grounds then
		grounds.Transparency = 1
	end
	-- the drink inside the cup (grows as things go in)
	local fill = 0 -- 0..1 of the cup
	local layer = liquid(cup, Color3.fromRGB(70, 40, 24), cupR - 0.02) -- (in the cup model, so it moves with it)
	layer.Transparency = 1
	-- the drink's surface: a thin disc at the fill height, as wide as the (tapered) cup is there
	local function setFill(f, color)
		fill = f
		local cf = cup:GetPivot()
		local h = 0.05 + f * (cupTop - 0.08)
		local t = h / cupTop
		local r = order.iced and (0.24 + 0.06 * t - 0.03) or (0.2 + 0.15 * t - 0.03)
		layer.Size = Vector3.new(0.02, r * 2, r * 2)
		layer.CFrame = cf * CFrame.new(0, h, 0) * CFrame.Angles(0, 0, math.pi / 2)
		layer.Transparency = f > 0 and 0 or 1
		if color then
			layer.Color = color
		end
	end

	---------------------------------------------------------------- UI
	local gui = make("ScreenGui", { Name = "CoffeeUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 40 }, player.PlayerGui)
	-- order ticket (top left), like a café order card
	local ticket = make("Frame", { Size = UDim2.fromOffset(250, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.fromOffset(20, 70), BackgroundColor3 = PAPER }, gui)
	round(ticket, 12)
	outline(ticket, 3)
	make("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, ticket)
	make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, ticket)
	text(ticket, { Size = UDim2.new(1, 0, 0, 26), Text = order.vip and "👑 VIP ORDER" or "☕ ORDER", TextColor3 = order.vip and Color3.fromRGB(190, 120, 0) or BROWN, LayoutOrder = 0, TextXAlignment = Enum.TextXAlignment.Left })
	text(ticket, { Size = UDim2.new(1, 0, 0, 34), Text = order.name, LayoutOrder = 1, TextXAlignment = Enum.TextXAlignment.Left })
	local STEP_NAMES = {
		ice = "🧊 Ice",
		grind = "⚙️ Grind beans",
		tamp = "🔨 Tamp",
		brew = "☕ Pull a shot",
		syrup = "🍯 " .. ((order.syrup or "syrup"):gsub("^%l", string.upper)) .. " syrup",
		steam = order.foam and "🥛 Foamy milk" or "🥛 Steamed milk",
		milk_cold = "🥛 Cold milk",
		water_hot = "💧 Hot water",
		water_cold = "💧 Cold water",
	}
	local stepRows = {}
	for i, st in order.steps do
		stepRows[i] = text(ticket, { Size = UDim2.new(1, 0, 0, 22), Text = "○  " .. (STEP_NAMES[st] or st), LayoutOrder = 1 + i, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(150, 120, 100) })
	end
	-- the step panel (bottom middle)
	local panel = make("Frame", { Size = UDim2.fromOffset(460, 150), Position = UDim2.new(0.5, 0, 1, -20), AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = CREAM }, gui)
	round(panel, 18)
	outline(panel, 4)
	local title = text(panel, { Size = UDim2.new(1, -24, 0, 34), Position = UDim2.fromOffset(12, 8), Text = "" })
	local hint = text(panel, { Size = UDim2.new(1, -24, 0, 20), Position = UDim2.fromOffset(12, 42), Text = "", Font = Enum.Font.GothamBold, TextColor3 = Color3.fromRGB(150, 110, 90) })
	local action = make("TextButton", { Size = UDim2.fromOffset(220, 56), Position = UDim2.new(0.5, 0, 1, -12), AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = MINT, Font = FONT, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Text = "", AutoButtonColor = true }, panel)
	round(action, 16)
	outline(action, 3, Color3.fromRGB(70, 120, 70))
	make("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }, action)
	local close = make("TextButton", { Size = UDim2.fromOffset(44, 44), Position = UDim2.new(1, -20, 0, 70), AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = PINK, Font = FONT, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Text = "✕" }, gui)
	round(close, 22)
	outline(close, 3)
	-- the meter on the right (a vertical gauge with a green zone, or a thermometer)
	local meter = make("Frame", { Size = UDim2.fromOffset(46, 260), Position = UDim2.new(1, -40, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5), BackgroundColor3 = CREAM, Visible = false }, gui)
	round(meter, 23)
	outline(meter, 4)
	local zone = make("Frame", { BackgroundColor3 = GREEN, BorderSizePixel = 0, Size = UDim2.fromScale(1, 0.2), Position = UDim2.fromScale(0, 0.3) }, meter)
	local meterFill = make("Frame", { BackgroundColor3 = Color3.fromRGB(150, 95, 60), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0) }, meter)
	round(meterFill, 23)
	local meterIcon = text(meter, { Size = UDim2.fromOffset(60, 40), Position = UDim2.new(0.5, 0, 1, 8), AnchorPoint = Vector2.new(0.5, 0), Text = "" })
	local meterLabel = text(meter, { Size = UDim2.fromOffset(80, 26), Position = UDim2.new(0.5, 0, 0, -10), AnchorPoint = Vector2.new(0.5, 1), Text = "" })
	-- the tamp bar (horizontal, with a sliding marker)
	local slider = make("Frame", { Size = UDim2.fromOffset(360, 30), Position = UDim2.new(0.5, 0, 1, -190), AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = CREAM, Visible = false }, gui)
	round(slider, 15)
	outline(slider, 3)
	local sliderZone = make("Frame", { BackgroundColor3 = GREEN, BorderSizePixel = 0, Size = UDim2.fromScale(0.16, 1), Position = UDim2.fromScale(0.42, 0) }, slider)
	local marker = make("Frame", { Size = UDim2.fromOffset(8, 44), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = BROWN_D }, slider)
	round(marker, 4)
	-- feedback pop ("PERFECT!", "Good", "Oops")
	local pop = text(gui, { Size = UDim2.fromOffset(360, 60), Position = UDim2.fromScale(0.5, 0.36), AnchorPoint = Vector2.new(0.5, 0.5), Text = "", TextColor3 = GOLD })
	make("UIStroke", { Thickness = 3, Color = BROWN_D }, pop)
	local function feedback(s)
		pop.Text = s >= 0.95 and "PERFECT! ✨" or s >= 0.7 and "Great!" or s >= 0.4 and "Okay" or "Oops..."
		pop.TextColor3 = s >= 0.7 and GOLD or s >= 0.4 and Color3.fromRGB(255, 255, 255) or PINK
		local sc = pop:FindFirstChildOfClass("UIScale") or make("UIScale", {}, pop)
		sc.Scale = 0.5
		tween(sc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		task.delay(0.9, function()
			if pop.Parent then
				pop.Text = ""
			end
		end)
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
	local inputConn = UserInputService.InputBegan:Connect(function(i, gp)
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
	local camCF = camera.CFrame
	local camV = make("CFrameValue", { Value = camCF }, stage)
	RunService:BindToRenderStep("CoffeeCam", Enum.RenderPriority.Camera.Value + 15, function()
		camera.CFrame = camV.Value
	end)
	-- looking at the back counter from the aisle, centred on a station (bar-local x)
	local function station(x, time)
		local eye = base * CFrame.new(x, 6.2, 1.4)
		local look = base * CFrame.new(x, 4.3, 6.4)
		return tween(camV, time or 0.7, { Value = CFrame.lookAt(eye.Position, look.Position) }, Enum.EasingStyle.Sine)
	end
	local function stationAt(cf, time) -- centre on a world spot
		local l = base:PointToObjectSpace(cf.Position)
		return station(l.X, time)
	end
	-- intro swoop: from over the customer's shoulder, round behind the counter
	local cust = base * CFrame.new(-1.5, 6.5, -9)
	camV.Value = CFrame.lookAt(cust.Position, (base * CFrame.new(-1.5, 4, 2)).Position)
	task.wait(0.05)
	station(-1.5, 1.4).Completed:Wait()

	local function stepStart(i, ttl, hintText, buttonText, color)
		for k, row in stepRows do
			row.TextColor3 = k < i and GREEN or k == i and BROWN_D or Color3.fromRGB(150, 120, 100)
			row.Text = (k < i and "✔  " or k == i and "▶  " or "○  ") .. (STEP_NAMES[order.steps[k]] or order.steps[k])
		end
		title.Text = ttl
		hint.Text = hintText
		action.Text = buttonText
		action.BackgroundColor3 = color or MINT
	end

	-- a hold meter: returns the value 0..1 where they let go
	local function holdMeter(icon, unit, lo, hi, speed, onValue)
		meter.Visible = true
		zone.Position = UDim2.fromScale(0, 1 - hi)
		zone.Size = UDim2.fromScale(1, hi - lo)
		meterFill.Size = UDim2.fromScale(1, 0)
		meterIcon.Text = icon
		meterLabel.Text = ""
		waitHold()
		local v = 0
		local loop = nil
		while holding and not cancelled do
			local dt = RunService.RenderStepped:Wait()
			v = math.min(1, v + dt * speed)
			meterFill.Size = UDim2.fromScale(1, v)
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

	STEPS.ice = function(i)
		stationAt(S("SpotIce"))
		cup:PivotTo(S("SpotIce") * CFrame.new(-1.3, -0.8, -0.6))
		stepStart(i, "Scoop the ice", "Tap 3 times to fill the glass", "SCOOP 🧊")
		local scoops = 0
		while scoops < 3 and not cancelled do
			waitPress()
			if cancelled then
				break
			end
			scoops += 1
			sound(SFX.click, 0.6)
			for _ = 1, 3 do
				local c = make("Part", { Size = Vector3.one * 0.16, Color = Color3.fromRGB(210, 236, 248), Material = Enum.Material.Glass, Transparency = 0.3, Anchored = true, CanCollide = false, CanQuery = false, CFrame = cup:GetPivot() * CFrame.new((math.random() - 0.5) * 0.25, 1.4, (math.random() - 0.5) * 0.25) * CFrame.Angles(math.random(), math.random(), 0) }, cup)
				tween(c, 0.35, { CFrame = cup:GetPivot() * CFrame.new((math.random() - 0.5) * 0.25, 0.1 + scoops * 0.16 + math.random() * 0.08, (math.random() - 0.5) * 0.25) }, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)
			end
		end
		feedback(1)
		return 1
	end

	STEPS.grind = function(i)
		stationAt(S("SpotGrind"))
		move(porta, S("SpotGrind"), 0.5)
		stepStart(i, "Grind the beans", "Hold to grind - let go in the green", "HOLD TO GRIND")
		local grinder = bar:FindFirstChild("Grinder")
		local g0 = grinder and grinder:GetPivot()
		local hum
		local v = holdMeter("⚙️", function(x)
			return math.floor(x * 22) .. "g"
		end, 0.62, 0.78, 0.45, function(x)
			if grinder then
				grinder:PivotTo(g0 * CFrame.new((math.random() - 0.5) * 0.03, 0, (math.random() - 0.5) * 0.03))
			end
			if not hum then
				hum = sound(SFX.grind, 0.5, true)
			end
			if grounds then
				grounds.Transparency = 0
				grounds.Size = Vector3.new(groundsSize.X, groundsSize.Y * (0.3 + x), groundsSize.Z)
			end
		end)
		if hum then
			hum:Destroy()
		end
		if grinder then
			grinder:PivotTo(g0)
		end
		return scoreFor(v, 0.62, 0.78)
	end

	STEPS.tamp = function(i)
		move(porta, S("SpotTamp"), 0.5).Completed:Wait()
		stationAt(S("SpotTamp"))
		stepStart(i, "Tamp it down", "Press when the marker is in the green", "TAMP!", Color3.fromRGB(200, 150, 100))
		slider.Visible = true
		local t0 = os.clock()
		local pos = 0
		pressed = false
		while not pressed and not cancelled do
			RunService.RenderStepped:Wait()
			pos = 0.5 + 0.5 * math.sin((os.clock() - t0) * 3.2 - math.pi / 2)
			marker.Position = UDim2.fromScale(pos, 0.5)
		end
		pressed = false
		slider.Visible = false
		-- the tamper presses down on the grounds
		local above = S("SpotTamp") * CFrame.new(0, 0.9, 0)
		move(tamper, above, 0.3).Completed:Wait()
		move(tamper, S("SpotTamp") * CFrame.new(0, 0.12, 0), 0.15).Completed:Wait()
		sound(SFX.click, 0.7)
		task.wait(0.15)
		move(tamper, bar:FindFirstChild("Tamper") and bar.Tamper:GetPivot() or above, 0.3)
		return scoreFor(pos, 0.42, 0.58)
	end

	STEPS.brew = function(i)
		stationAt(S("SpotGroup"))
		if not order.iced then
			cup:PivotTo(S("SpotCup"))
		else
			move(cup, S("SpotCup"), 0.5)
		end
		stepStart(i, "Lock in the portafilter", "Press to lock it into the machine", "LOCK IN 🔒", Color3.fromRGB(150, 160, 200))
		waitPress()
		move(porta, S("SpotGroup") * CFrame.Angles(0, math.rad(40), 0), 0.4).Completed:Wait()
		move(porta, S("SpotGroup"), 0.25).Completed:Wait()
		sound(SFX.click, 0.7)
		stepStart(i, "Pull the shot", "Hold to brew - let go in the green", "HOLD TO BREW")
		-- a thin espresso stream from the spouts while brewing
		local stream = make("Part", { Size = Vector3.new(0.06, 0.4, 0.06), Color = Color3.fromRGB(80, 44, 24), Material = Enum.Material.SmoothPlastic, Anchored = true, CanCollide = false, CanQuery = false, Transparency = 1, CastShadow = false }, stage)
		local hiss
		local shotTop = order.iced and 0.45 or 0.55
		local v = holdMeter("☕", function(x)
			return math.floor(x * 40) .. "ml"
		end, 0.55, 0.72, 0.38, function(x)
			if not hiss then
				hiss = sound(SFX.pour, 0.4, true)
			end
			local from = S("SpotGroup").Position - Vector3.new(0, 0.3, 0)
			local to = cup:GetPivot().Position + Vector3.new(0, 0.1 + fill * cupTop, 0)
			stream.Size = Vector3.new(0.06, math.max(0.05, (from - to).Magnitude), 0.06)
			stream.CFrame = CFrame.new((from + to) / 2)
			stream.Transparency = 0
			setFill(x * shotTop, Color3.fromRGB(80, 44, 24))
		end)
		stream:Destroy()
		if hiss then
			hiss:Destroy()
		end
		return scoreFor(v, 0.55, 0.72)
	end

	STEPS.syrup = function(i)
		stationAt(S("SpotSyrup"))
		stepStart(i, "Add the syrup", "Pick the " .. (order.syrup or "") .. " syrup!", "", nil)
		action.Visible = false
		local picked
		local row = make("Frame", { Size = UDim2.fromOffset(420, 60), Position = UDim2.new(0.5, 0, 1, -14), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1 }, panel)
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 10) }, row)
		for _, opt in { { "caramel", "🍯 Caramel", Color3.fromRGB(210, 140, 60) }, { "chocolate", "🍫 Chocolate", Color3.fromRGB(110, 66, 44) }, { "vanilla", "🍦 Vanilla", Color3.fromRGB(220, 200, 140) } } do
			local b = make("TextButton", { Size = UDim2.fromOffset(130, 52), BackgroundColor3 = opt[3], Font = FONT, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Text = opt[2] }, row)
			round(b, 14)
			outline(b, 3)
			make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, b)
			b.Activated:Connect(function()
				picked = picked or opt[1]
			end)
		end
		while not picked and not cancelled do
			RunService.RenderStepped:Wait()
		end
		row:Destroy()
		action.Visible = true
		sound(SFX.click, 0.6)
		local colors = { caramel = Color3.fromRGB(190, 110, 40), chocolate = Color3.fromRGB(70, 36, 24), vanilla = Color3.fromRGB(200, 170, 110) }
		setFill(math.min(1, fill + 0.08), colors[picked])
		return picked == order.syrup and 1 or 0
	end

	-- steamed milk: the pitcher under the wand, a thermometer, then poured with a heart on top
	STEPS.steam = function(i)
		stationAt(S("SpotWand"))
		local lo, hi = order.foam and 0.66 or 0.58, order.foam and 0.76 or 0.68
		stepStart(i, order.foam and "Foam the milk" or "Steam the milk", "Hold to steam - let go when it's in the green", "HOLD TO STEAM", Color3.fromRGB(230, 140, 140))
		move(pitcher, S("SpotWand") * CFrame.new(0, -0.5, -0.45), 0.4)
		local steamPart = make("Part", { Size = Vector3.one * 0.2, Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CFrame = S("SpotWand") }, stage)
		local emitter = make("ParticleEmitter", { Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(Color3.new(1, 1, 1)), Size = NumberSequence.new(0.3, 1.2), Transparency = NumberSequence.new(0.4, 1), Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(1, 2), SpreadAngle = Vector2.new(30, 30), Rate = 0, EmissionDirection = Enum.NormalId.Top }, steamPart)
		local fizz
		local v = holdMeter("🌡️", function(x)
			return math.floor(20 + x * 60) .. "°C"
		end, lo, hi, 0.33, function(x)
			emitter.Rate = 30
			if not fizz then
				fizz = sound(SFX.steam, 0.5, true)
			end
			pitcher:PivotTo(S("SpotWand") * CFrame.new((math.random() - 0.5) * 0.02, -0.5, -0.45))
		end)
		emitter.Rate = 0
		if fizz then
			fizz:Destroy()
		end
		-- pour it over the cup (tilted) and draw a heart in the foam
		stationAt(cup:GetPivot())
		local over = cup:GetPivot() * CFrame.new(0.5, cupTop + 0.6, 0) * CFrame.Angles(0, 0, math.rad(55))
		move(pitcher, over, 0.5).Completed:Wait()
		sound(SFX.pour, 0.4)
		local from = fill
		for t = 0, 1, 0.05 do
			setFill(from + (0.95 - from) * t, Color3.fromRGB(196, 150, 110):Lerp(Color3.fromRGB(230, 200, 160), t))
			task.wait(0.04)
		end
		local top = cup:GetPivot() * CFrame.new(0, 0.05 + 0.95 * (cupTop - 0.08) + 0.015, 0)
		for _, d in { { -0.06, 0.05, 0.12 }, { 0.06, 0.05, 0.12 } } do -- a little heart: two dots and a point
			make("Part", { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.01, d[3], d[3]), Color = Color3.fromRGB(250, 240, 220), Anchored = true, CanCollide = false, CanQuery = false, CFrame = top * CFrame.new(d[1], 0, d[2]) * CFrame.Angles(0, 0, math.pi / 2) }, cup)
		end
		make("WedgePart", { Size = Vector3.new(0.01, 0.12, 0.16), Color = Color3.fromRGB(250, 240, 220), Anchored = true, CanCollide = false, CanQuery = false, CFrame = top * CFrame.new(0, 0, -0.06) * CFrame.Angles(0, 0, math.pi / 2) }, cup)
		move(pitcher, S("SpotPitcher"), 0.4)
		return scoreFor(v, lo, hi)
	end

	-- hold to pour from a thermos up to the line
	local function pourStep(i, ttl, spot, color)
		local th = S(spot)
		stationAt(th)
		move(cup, th * CFrame.new(0, 0, -0.9), 0.4).Completed:Wait()
		stepStart(i, ttl, "Hold to pour - stop at the line", "HOLD TO POUR", Color3.fromRGB(120, 170, 220))
		local from = fill
		local glug
		local v = holdMeter(color == "milk" and "🥛" or "💧", nil, 0.86, 0.96, 0.3, function(x)
			if not glug then
				glug = sound(SFX.pour, 0.4, true)
			end
			local mix = color == "milk" and Color3.fromRGB(220, 190, 160) or Color3.fromRGB(110, 70, 44)
			setFill(math.max(from, x), layer.Color:Lerp(mix, 0.04))
		end)
		if glug then
			glug:Destroy()
		end
		return scoreFor(v, 0.86, 0.96)
	end
	STEPS.milk_cold = function(i)
		return pourStep(i, "Pour the cold milk", "SpotThermosCold", "milk")
	end
	STEPS.water_hot = function(i)
		return pourStep(i, "Add hot water", "SpotThermosHot", "water")
	end
	STEPS.water_cold = function(i)
		return pourStep(i, "Add cold water", "SpotThermosCold", "water")
	end

	for i, st in order.steps do
		if cancelled then
			break
		end
		local fn = STEPS[st]
		if fn then
			local ok, s = pcall(fn, i)
			s = ok and s or 0.5
			if not ok then
				warn("[CoffeeBar] " .. tostring(s))
			end
			scores[i] = s
			if not cancelled and st ~= "ice" then
				feedback(s)
			end
			task.wait(0.5)
		end
	end

	---------------------------------------------------------------- serve + result
	local resultConn
	local result
	if not cancelled then
		for k, row in stepRows do
			row.TextColor3 = GREEN
			row.Text = "✔  " .. (STEP_NAMES[order.steps[k]] or order.steps[k])
		end
		local total = 0
		for _, s in scores do
			total += s
		end
		local avg = total / math.max(1, #scores)
		resultConn = Event.OnClientEvent:Connect(function(kind, data)
			if kind == "result" then
				result = data
			end
		end)
		Event:FireServer("done", order.token, avg)
		-- the drink slides across to the customer
		title.Text = "Order up! ☕"
		hint.Text = ""
		action.Visible = false
		local serve = S("SpotServe")
		local custView = base * CFrame.new(-1.5, 6, 1.2)
		tween(camV, 1, { Value = CFrame.lookAt(custView.Position, (base * CFrame.new(-1.5, 4.2, -4)).Position) }, Enum.EasingStyle.Sine)
		move(cup, cup:GetPivot() + Vector3.new(0, 1.5, 0), 0.4).Completed:Wait()
		move(cup, serve * CFrame.new(0, 0.05, 0), 0.8, Enum.EasingStyle.Sine).Completed:Wait()
		sound(SFX.ding, 0.7)
		local t0 = os.clock()
		while not result and os.clock() - t0 < 4 do
			task.wait()
		end
		-- the score card
		local card = make("Frame", { Size = UDim2.fromOffset(380, 210), Position = UDim2.fromScale(0.5, 0.45), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = PAPER }, gui)
		round(card, 20)
		outline(card, 4)
		local stars = result and result.stars or 0
		text(card, { Size = UDim2.new(1, -20, 0, 40), Position = UDim2.fromOffset(10, 12), Text = ({ "Not quite...", "Nice!", "Delicious!", "PERFECT CUP!" })[stars + 1] })
		text(card, { Size = UDim2.new(1, -20, 0, 64), Position = UDim2.fromOffset(10, 56), Text = string.rep("⭐", stars) .. string.rep("☆", 3 - stars), TextColor3 = GOLD })
		local money = text(card, { Size = UDim2.new(1, -20, 0, 40), Position = UDim2.fromOffset(10, 128), Text = result and ("+$" .. tostring(result.reward)) or "", TextColor3 = GREEN })
		if result and result.vip then
			money.Text ..= "  👑 VIP x3"
		end
		local sc = make("UIScale", { Scale = 0.4 }, card)
		tween(sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		task.wait(2.6)
	else
		Event:FireServer("cancel", order.token)
	end

	---------------------------------------------------------------- clean up
	if resultConn then
		resultConn:Disconnect()
	end
	inputConn:Disconnect()
	inputEnd:Disconnect()
	RunService:UnbindFromRenderStep("CoffeeCam")
	camera.CameraType = Enum.CameraType.Custom
	gui:Destroy()
	stage:Destroy()
	for _, d in hidden do
		d.LocalTransparencyModifier = 0
	end
	hideChar(false)
	grade:Destroy()
	camera.FieldOfView = fov
	if guide then
		guide.Parent = workspace
	end
	for _, g in hiddenGuis do
		g.Enabled = true
	end
	if hum and hum.Parent then
		hum.WalkSpeed, hum.JumpPower = walk, jump
	end
	active = nil
end

-- the reveal when the Coffee Bar is first built: a slow orbit round the new bar with a title
local function reveal()
	local plot = workspace:FindFirstChild("Plot_" .. player.Name)
	local bar = plot and plot:WaitForChild("CoffeeBar", 5)
	if not bar or active then
		return
	end
	active = { reveal = true }
	local base = bar:GetAttribute("BarCF")
	local gui = make("ScreenGui", { Name = "CoffeeRevealUI", IgnoreGuiInset = true, DisplayOrder = 45, ResetOnSpawn = false }, player.PlayerGui)
	local bars = {}
	for _, top in { true, false } do
		local b = make("Frame", { Size = UDim2.new(1, 0, 0, 0), Position = top and UDim2.fromScale(0, 0) or UDim2.fromScale(0, 1), AnchorPoint = top and Vector2.zero or Vector2.new(0, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, gui)
		tween(b, 0.4, { Size = UDim2.new(1, 0, 0.1, 0) })
		table.insert(bars, b)
	end
	local title = text(gui, { Size = UDim2.fromScale(0.6, 0.1), Position = UDim2.fromScale(0.5, 0.2), AnchorPoint = Vector2.new(0.5, 0.5), Text = "☕ NEW: THE COFFEE BAR ☕", TextColor3 = CREAM })
	make("UIStroke", { Thickness = 4, Color = BROWN_D }, title)
	local sub = text(gui, { Size = UDim2.fromScale(0.6, 0.05), Position = UDim2.fromScale(0.5, 0.82), AnchorPoint = Vector2.new(0.5, 0.5), Text = "Special customers and VIPs will order drinks here - make them for big tips!", TextColor3 = CREAM, Font = Enum.Font.GothamBold })
	make("UIStroke", { Thickness = 2, Color = BROWN_D }, sub)
	camera.CameraType = Enum.CameraType.Scriptable
	local centre = (base * CFrame.new(0, 4, 2)).Position
	local t0 = os.clock()
	sound(SFX.ding, 0.7)
	while os.clock() - t0 < 5 do
		local t = (os.clock() - t0) / 5
		local a = math.rad(-60 + t * 120)
		local eye = base * CFrame.new(math.sin(a) * 13, 7 - t * 1.5, 2 - math.cos(a) * 13)
		camera.CFrame = CFrame.lookAt(eye.Position, centre)
		RunService.RenderStepped:Wait()
	end
	for _, b in bars do
		tween(b, 0.3, { Size = UDim2.new(1, 0, 0, 0) })
	end
	task.wait(0.3)
	gui:Destroy()
	camera.CameraType = Enum.CameraType.Custom
	active = nil
end

Event.OnClientEvent:Connect(function(kind, data)
	if kind == "reveal" then
		task.spawn(reveal)
		return
	end
	if kind == "start" and type(data) == "table" then
		local ok, err = pcall(run, data)
		if not ok then
			warn("[CoffeeBar] " .. tostring(err))
			RunService:UnbindFromRenderStep("CoffeeCam")
			camera.CameraType = Enum.CameraType.Custom
			local g = player.PlayerGui:FindFirstChild("CoffeeUI")
			if g then
				g:Destroy()
			end
			local grade = game:GetService("Lighting"):FindFirstChild("CoffeeGrade")
			if grade then
				grade:Destroy()
			end
			local st = workspace:FindFirstChild("CoffeeStage")
			if st then
				st:Destroy()
			end
			active = nil
			Event:FireServer("cancel", data.token)
		end
	end
end)
