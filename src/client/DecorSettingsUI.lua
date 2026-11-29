---------------------------------------------------------------------
-- DECOR ON / OFF (bottom of the Shop panel): a carousel of cards, one per decoration. The middle
-- card is the one you change: tap it to switch that decoration on or off on every floor; tap a
-- side card or the arrows to roll to the next one. (Themes, floors, walls, signs and the outside
-- are picked in the Decor Store.)
---------------------------------------------------------------------
local cos = readJson(remotes, "CosmeticOptions") or {}
local refreshDecor
do
	local DECOR_Y = 680
	sectionHeader(shopBody, "DECOR ON / OFF", DECOR_Y, shopW, Color3.fromRGB(255, 160, 220))
	local decor = cos.decor or {}
	local CARD_W, CARD_H = 360, 190
	local STEP = 250 -- how far apart the cards sit
	local ON = ColorSequence.new(Color3.fromRGB(162, 98, 255), Color3.fromRGB(90, 72, 232))
	local OFF = ColorSequence.new(Color3.fromRGB(128, 126, 150), Color3.fromRGB(78, 76, 100))
	local view = make("Frame", {
		Size = UDim2.fromOffset(shopW, CARD_H + 44),
		Position = UDim2.fromOffset(16, DECOR_Y + 44),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	}, shopBody)
	local dots = make("Frame", { Size = UDim2.fromOffset(shopW, 14), Position = UDim2.fromOffset(16, DECOR_Y + 44 + CARD_H + 52), BackgroundTransparency = 1 }, shopBody)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8) }, dots)
	newLabel(shopBody, {
		Size = UDim2.fromOffset(shopW, 24),
		Position = UDim2.fromOffset(16, DECOR_Y + 44 + CARD_H + 76),
		Font = Enum.Font.GothamBold,
		Text = "Tap the middle card to switch it on or off on every floor",
		TextSize = 16,
		TextColor3 = Color3.fromRGB(90, 86, 120),
	}, 0)

	local cards, current = {}, 1
	local function emoji(name)
		return name:match("^([^%w%(]+)") or "✨"
	end
	local function plain(name)
		return (name:gsub("^[^%w%(]+", ""))
	end
	local function wrap(rel)
		local n = #cards
		rel = (rel + math.floor(n / 2)) % n - math.floor(n / 2)
		return rel
	end
	local function place(animate)
		for k, c in cards do
			local rel = wrap(k - current)
			local near = math.abs(rel) <= 1
			c.holder.Visible = near
			c.holder.ZIndex = near and (rel == 0 and 12 or 11) or 10
			local goal = {
				pos = UDim2.new(0.5, rel * STEP, 0.5, 6),
				scale = rel == 0 and 1 or 0.78,
				fade = rel == 0 and 0 or 0.45,
			}
			if animate then
				local info = TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
				TweenService:Create(c.holder, info, { Position = goal.pos }):Play()
				TweenService:Create(c.scale, info, { Scale = goal.scale }):Play()
				TweenService:Create(c.group, info, { GroupTransparency = goal.fade }):Play()
				TweenService:Create(c.icon, info, { TextTransparency = goal.fade }):Play()
			else
				c.holder.Position, c.scale.Scale, c.group.GroupTransparency, c.icon.TextTransparency = goal.pos, goal.scale, goal.fade, goal.fade
			end
			c.dot.BackgroundColor3 = rel == 0 and Color3.fromRGB(120, 80, 240) or Color3.fromRGB(190, 186, 210)
			c.dot.Size = rel == 0 and UDim2.fromOffset(22, 10) or UDim2.fromOffset(10, 10)
		end
	end
	local function go(k)
		current = (k - 1) % #cards + 1
		playSfx("click")
		place(true)
	end

	for k, d in decor do
		local holder = make("Frame", { Size = UDim2.fromOffset(CARD_W, CARD_H + 26), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1 }, view)
		local scale = make("UIScale", {}, holder)
		-- the card: a tilted block clipped by a rounded box, so the top edge slopes down to the right
		local group = make("CanvasGroup", { Size = UDim2.new(1, 0, 0, CARD_H), Position = UDim2.fromOffset(0, 26), BackgroundTransparency = 1 }, holder)
		make("UICorner", { CornerRadius = UDim.new(0, 22) }, group)
		local shape = make("Frame", { Size = UDim2.new(1.3, 0, 1.6, 0), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 22), Rotation = 6, BackgroundColor3 = WHITE, BorderSizePixel = 0 }, group)
		make("UICorner", { CornerRadius = UDim.new(0, 28) }, shape)
		local grad = make("UIGradient", { Color = ON, Rotation = -6 }, shape)
		local function text(props)
			props.BackgroundTransparency = 1
			props.TextColor3 = props.TextColor3 or WHITE
			props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
			return make("TextLabel", props, group)
		end
		local state = text({ Size = UDim2.fromOffset(200, 70), Position = UDim2.fromOffset(22, 26), Font = Enum.Font.GothamMedium, TextSize = 64, Text = "ON" })
		local line = text({ Size = UDim2.fromOffset(250, 22), Position = UDim2.fromOffset(24, 102), Font = Enum.Font.GothamMedium, TextSize = 17, Text = "" })
		text({ Size = UDim2.fromOffset(200, 28), Position = UDim2.fromOffset(24, 144), Font = Enum.Font.GothamBold, TextSize = 22, Text = plain(d.name) })
		local hint = text({ Size = UDim2.fromOffset(150, 28), Position = UDim2.new(1, -174, 0, 144), Font = Enum.Font.GothamBold, TextSize = 17, Text = "", TextXAlignment = Enum.TextXAlignment.Right })
		-- the big picture sits over the card's top-right corner, like the weather icon
		local icon = make("TextLabel", { Size = UDim2.fromOffset(96, 96), Position = UDim2.new(1, -112, 0, -6), BackgroundTransparency = 1, Text = emoji(d.name), TextScaled = true, Rotation = -8, ZIndex = 2 }, holder)
		local hit = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 3 }, holder)
		local dot = make("Frame", { Size = UDim2.fromOffset(10, 10), BorderSizePixel = 0 }, dots)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
		local c = { d = d, holder = holder, scale = scale, group = group, grad = grad, state = state, line = line, hint = hint, icon = icon, dot = dot }
		cards[k] = c
		hit.Activated:Connect(function()
			local rel = wrap(k - current)
			if rel == 0 then
				playSfx("click")
				remotes.Cosmetic:FireServer(d.key, not (player:GetAttribute(d.attr) ~= false))
			else
				go(k)
			end
		end)
		dot.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				go(k)
			end
		end)
		player:GetAttributeChangedSignal(d.attr):Connect(function()
			refreshDecor()
		end)
	end
	-- arrows either side
	for _, side in { -1, 1 } do
		local b = styledButton(view, {
			Size = UDim2.fromOffset(46, 46),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(side < 0 and 0 or 1, side * -30, 0.5, 18),
			BackgroundColor3 = Color3.fromRGB(110, 80, 230),
			Text = side < 0 and "<" or ">",
			ZIndex = 20,
		}, 5)
		b.Activated:Connect(function()
			go(current + side)
		end)
	end

	function refreshDecor()
		for _, c in cards do
			local on = player:GetAttribute(c.d.attr) ~= false
			c.grad.Color = on and ON or OFF
			c.state.Text = on and "ON" or "OFF"
			c.line.Text = on and "Showing on every floor" or "Hidden on every floor"
			c.hint.Text = on and "Tap to hide" or "Tap to show"
		end
	end
	if #cards > 0 then
		place(false)
	end
	refreshDecor()
end

