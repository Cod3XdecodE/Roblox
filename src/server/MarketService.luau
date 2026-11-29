-- Le marché : des trésors défilent sur un tapis roulant, premier arrivé premier servi.
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Treasures = require(ReplicatedStorage.Shared.Treasures)
local Format = require(ReplicatedStorage.Shared.Format)
local Net = require(script.Parent.Net)
local Visuals = require(script.Parent.Visuals)
local MapBuilder = require(script.Parent.MapBuilder)

local MarketService = {}

local S
local itemsFolder: Folder

local function pickTreasure()
	local total = 0
	for _, rarity in Treasures.Rarities do
		total += rarity.weight
	end
	local roll = math.random() * total
	local chosen = Treasures.Rarities[1]
	for _, rarity in Treasures.Rarities do
		roll -= rarity.weight
		if roll <= 0 then
			chosen = rarity
			break
		end
	end
	local pool = Treasures.ByRarity[chosen.id]
	return pool[math.random(1, #pool)]
end

local function spawnItem()
	local def = pickTreasure()
	local rarity = Treasures.RarityById[def.rarity]
	local part = Visuals.MakeTreasure(def, {
		billboard = true,
		line3 = "💰 " .. Format.Number(def.price) .. "  •  +" .. Format.Number(def.income) .. "/s",
	})
	local y = MapBuilder.BeltTopY + def.size / 2 + 0.3
	local half = MapBuilder.BeltHalfLength
	part.CFrame = CFrame.new(-half, y, 0)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Acheter"
	prompt.ObjectText = def.name .. " (" .. Format.Number(def.price) .. ")"
	prompt.HoldDuration = 0.25
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	part.Parent = itemsFolder

	local tween = TweenService:Create(part, TweenInfo.new(Config.MarketTravelTime, Enum.EasingStyle.Linear), {
		CFrame = CFrame.new(half, y, 0),
	})
	tween.Completed:Connect(function()
		if part.Parent then
			part:Destroy()
		end
	end)
	tween:Play()

	local sold = false
	prompt.Triggered:Connect(function(player)
		if sold then
			return
		end
		local data = S.Data.Get(player)
		if not data or not S.Plot.GetPlot(player) then
			return
		end
		if data.Cash < def.price then
			Net.Notify(player, "💸 Pas assez d'argent (" .. Format.Number(def.price) .. " nécessaires)", "bad")
			return
		end
		if not S.Plot.FreePedestal(player) then
			Net.Notify(player, "📦 Ta base est pleine ! Vends un trésor (maintiens E dessus).", "bad")
			return
		end
		sold = true
		S.Data.AddCash(player, -def.price)
		S.Plot.AddTreasure(player, def.id)
		tween:Cancel()
		part:Destroy()
		Net.Notify(player, "🛒 Acheté : " .. def.name .. " ! Il est dans ta salle forte.", "good")
		if rarity.order >= 4 then
			Net.NotifyAll("💎 " .. player.DisplayName .. " a acheté " .. def.name .. " !", "epic")
		end
	end)

	if rarity.order >= 4 then
		Net.NotifyAll("✨ Un trésor " .. rarity.label .. " est au marché : " .. def.name .. " !", "epic")
	end
end

function MarketService.Init(services, map)
	S = services
	itemsFolder = map.marketItems
	task.spawn(function()
		while true do
			local ok, err = pcall(spawnItem)
			if not ok then
				warn("[Market] " .. tostring(err))
			end
			task.wait(Config.MarketSpawnInterval)
		end
	end)
end

return MarketService
