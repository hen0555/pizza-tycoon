--[[
	PIZZA EGG CLIENT  -  LocalScript (StarterPlayer > StarterPlayerScripts > PizzaEggClient)
	Runs the idle loop on every pizza egg (tagged "PizzaEgg") and plays the hatch when the server
	says so (ReplicatedStorage > PizzaEgg > Hatch). When the hatch is right in front of you it sets
	the "Egg3DUntil" attribute, so the UI's result card waits until the slice is out.
]]

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PizzaEgg = require(ReplicatedStorage:WaitForChild("PizzaEgg"))
local player = Players.LocalPlayer

local controllers = {}
local function add(model)
	if controllers[model] or not model:IsA("Model") then
		return
	end
	controllers[model] = PizzaEgg.animate(model)
end
local function remove(model)
	local c = controllers[model]
	if c then
		c:destroy()
		controllers[model] = nil
	end
end
CollectionService:GetInstanceAddedSignal("PizzaEgg"):Connect(add)
CollectionService:GetInstanceRemovedSignal("PizzaEgg"):Connect(remove)
for _, m in CollectionService:GetTagged("PizzaEgg") do
	task.spawn(add, m)
end

PizzaEgg.remote().OnClientEvent:Connect(function(model, pizzaId)
	if not model then
		return
	end
	add(model)
	local c = controllers[model]
	if not c then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root and (root.Position - model:GetAttribute("Center").Position).Magnitude < 50 then
		player:SetAttribute("Egg3DUntil", os.clock() + PizzaEgg.REVEAL_TIME)
	end
	task.spawn(c.hatch, c, pizzaId)
end)
