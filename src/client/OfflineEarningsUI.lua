--[[
	OFFLINE EARNINGS UI  -  LOCALSCRIPT  (StarterPlayer > StarterPlayerScripts > OfflineEarningsUI)
	The welcome-back card: how long you were away, what your pizzeria made meanwhile, and the half
	of it you get (the server has already added it to your cash - the button just closes the card).
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local Event = ReplicatedStorage:WaitForChild("PizzaRemotes"):WaitForChild("OfflineEarnings")

local CREAM = Color3.fromRGB(255, 246, 230)
local BROWN = Color3.fromRGB(110, 72, 50)
local GREEN = Color3.fromRGB(84, 170, 96)
local FONT = Enum.Font.FredokaOne

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function abbr(n)
	local units = { "", "K", "M", "B", "T", "Qa" }
	local i = 1
	while n >= 1000 and i < #units do
		n /= 1000
		i += 1
	end
	return (i == 1 and tostring(math.floor(n)) or (("%.2f"):format(n):gsub("%.?0+$", ""))) .. units[i]
end

local function duration(sec)
	local h, m = math.floor(sec / 3600), math.floor(sec % 3600 / 60)
	if h > 0 then
		return ("%dh %dm"):format(h, m)
	end
	return ("%d min"):format(math.max(1, m))
end

Event.OnClientEvent:Connect(function(data)
	if type(data) ~= "table" then
		return
	end
	local gui = make("ScreenGui", { Name = "OfflineEarningsUI", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30 }, player:WaitForChild("PlayerGui"))
	local shade = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1 }, gui)
	TweenService:Create(shade, TweenInfo.new(0.3), { BackgroundTransparency = 0.45 }):Play()
	local card = make("Frame", { Size = UDim2.fromOffset(420, 300), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = CREAM }, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 22) }, card)
	make("UIStroke", { Thickness = 4, Color = BROWN }, card)
	local scale = make("UIScale", { Scale = 0.4 }, card)
	TweenService:Create(scale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	local function label(text, y, h, color, font)
		return make("TextLabel", { Size = UDim2.new(1, -40, 0, h), Position = UDim2.fromOffset(20, y), BackgroundTransparency = 1, Font = font or FONT, TextScaled = true, TextColor3 = color or BROWN, Text = text }, card)
	end
	label("🍕 Welcome back!", 18, 44)
	label("You were away " .. duration(data.away or 0) .. (data.capped and " (8h max)" or ""), 70, 24, Color3.fromRGB(150, 110, 90), Enum.Font.GothamBold)
	label("Your pizzeria made $" .. abbr(data.earned or 0) .. " while you were gone", 100, 24, Color3.fromRGB(150, 110, 90), Enum.Font.GothamBold)
	label("You get half:", 140, 26)
	label("+$" .. abbr(data.paid or 0), 168, 52, GREEN)
	local btn = make("TextButton", { Size = UDim2.fromOffset(200, 52), Position = UDim2.new(0.5, 0, 1, -18), AnchorPoint = Vector2.new(0.5, 1), BackgroundColor3 = GREEN, Font = FONT, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Text = "COLLECT" }, card)
	make("UICorner", { CornerRadius = UDim.new(0, 16) }, btn)
	make("UIStroke", { Thickness = 3, Color = Color3.fromRGB(50, 110, 60), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, btn)
	make("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }, btn)
	local closed = false
	local function close()
		if closed then
			return
		end
		closed = true
		local t = TweenService:Create(scale, TweenInfo.new(0.2), { Scale = 0 })
		TweenService:Create(shade, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
		t:Play()
		t.Completed:Wait()
		gui:Destroy()
	end
	btn.Activated:Connect(close)
	task.delay(20, close)
end)
