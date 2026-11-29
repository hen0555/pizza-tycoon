--[[
	GAME ANALYTICS  -  ModuleScript (ServerScriptService > GameAnalytics)
	Sends Roblox's own analytics events, so the Creator Dashboard (Analytics > Funnels / Economy /
	Custom events) shows where new players stop and what they spend their cash on.

	FUNNEL (Analytics > Funnels > Onboarding): the steps below, in order. Each is logged the first
	time a player reaches it; the dashboard shows how many players get to each step.
	ECONOMY (Analytics > Economy): every cash spend is a "sink" with the item as its SKU (the top
	SKUs = your most-bought items) and where it was bought in Custom Field 01. Cash earned is a
	"source", added up and sent once a minute per player (sales happen every few seconds).
	CUSTOM EVENTS: "Session Minutes" when a player leaves (with their rebirth count) and
	"Robux Purchase" for each developer product.

	The PizzaTycoon script calls: join, step, spend, earn, robux, leave.
]]

local AnalyticsService = game:GetService("AnalyticsService")

local A = {}

A.STEPS = {
	{ key = "joined", name = "Joined" },
	{ key = "shop", name = "Got a pizza shop" },
	{ key = "upgrade", name = "Bought first upgrade" },
	{ key = "staff", name = "Hired staff" },
	{ key = "cash10k", name = "Had $10K" },
	{ key = "egg", name = "Opened an egg" },
	{ key = "floor2", name = "Built on floor 2" },
	{ key = "cash1m", name = "Had $1M" },
	{ key = "rebirth", name = "First rebirth" },
}
local stepIndex = {}
for i, s in A.STEPS do
	stepIndex[s.key] = i
end

local FIELD1 = Enum.AnalyticsCustomFieldKeys.CustomField01.Name
local reached = {} -- [player] = { [stepKey] = true } (this session)
local pending = {} -- [player] = { [sku] = cash earned since the last send }
local joinedAt = {}

local function cashOf(player)
	local ls = player:FindFirstChild("leaderstats")
	local cash = ls and ls:FindFirstChild("Cash")
	return cash and math.floor(cash.Value) or 0
end

-- every call is wrapped: analytics must never break the game (it's also off in Studio playtests)
local function safe(fn, ...)
	local ok, err = pcall(fn, AnalyticsService, ...)
	if not ok and not game:GetService("RunService"):IsStudio() then
		warn("[Analytics] " .. tostring(err))
	end
end

function A.step(player, key)
	local i = stepIndex[key]
	if not i then
		return
	end
	reached[player] = reached[player] or {}
	if reached[player][key] then
		return
	end
	reached[player][key] = true
	safe(AnalyticsService.LogOnboardingFunnelStepEvent, player, i, A.STEPS[i].name)
end

-- cash spent on something: sku = what ("Upgrade: Pizza Oven"), where = which part of the game
function A.spend(player, amount, sku, where)
	if amount <= 0 then
		return
	end
	safe(AnalyticsService.LogEconomyEvent, player, Enum.AnalyticsEconomyFlowType.Sink, "Cash", math.floor(amount), cashOf(player), Enum.AnalyticsEconomyTransactionType.Shop.Name, sku, { [FIELD1] = where or "Shop" })
end

-- cash earned (batched)
function A.earn(player, amount, sku)
	if amount <= 0 then
		return
	end
	pending[player] = pending[player] or {}
	pending[player][sku] = (pending[player][sku] or 0) + amount
end

local function flush(player)
	local p = pending[player]
	pending[player] = nil
	if not p then
		return
	end
	for sku, amount in p do
		if amount >= 1 then
			safe(AnalyticsService.LogEconomyEvent, player, Enum.AnalyticsEconomyFlowType.Source, "Cash", math.floor(amount), cashOf(player), Enum.AnalyticsEconomyTransactionType.Gameplay.Name, sku)
		end
	end
end

function A.robux(player, what)
	safe(AnalyticsService.LogCustomEvent, player, "Robux Purchase", 1, { [FIELD1] = what })
end

function A.join(player)
	joinedAt[player] = os.clock()
	A.step(player, "joined")
	-- cash milestones
	task.spawn(function()
		local ls = player:WaitForChild("leaderstats", 30)
		local cash = ls and ls:WaitForChild("Cash", 30)
		if not cash then
			return
		end
		local function check()
			if cash.Value >= 10000 then
				A.step(player, "cash10k")
			end
			if cash.Value >= 1000000 then
				A.step(player, "cash1m")
			end
		end
		check()
		cash.Changed:Connect(check)
	end)
end

function A.leave(player)
	flush(player)
	local minutes = joinedAt[player] and (os.clock() - joinedAt[player]) / 60 or 0
	local ls = player:FindFirstChild("leaderstats")
	local rebirths = ls and ls:FindFirstChild("Rebirths") and ls.Rebirths.Value or 0
	local bucket = rebirths == 0 and "0 rebirths" or rebirths < 5 and "1-4 rebirths" or rebirths < 10 and "5-9 rebirths" or "10+ rebirths"
	safe(AnalyticsService.LogCustomEvent, player, "Session Minutes", math.floor(minutes * 10) / 10, { [FIELD1] = bucket })
	reached[player], pending[player], joinedAt[player] = nil, nil, nil
end

task.spawn(function()
	while true do
		task.wait(60)
		for player in pending do
			flush(player)
		end
	end
end)

return A
