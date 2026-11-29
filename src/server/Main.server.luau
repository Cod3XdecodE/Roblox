-- Point d'entrée du serveur : construit la carte, démarre les services, gère les joueurs.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")

local Server = script.Parent
local Net = require(Server.Net)
local MapBuilder = require(Server.MapBuilder)

local S = {
	Data = require(Server.DataService),
	Plot = require(Server.PlotService),
	Traps = require(Server.TrapService),
	Steal = require(Server.StealService),
	Market = require(Server.MarketService),
	Slap = require(Server.SlapService),
	Monetization = require(Server.Monetization),
}

-- Ambiance
Lighting.ClockTime = 14
Lighting.Brightness = 2.5
Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 160)
Lighting.GlobalShadows = true

local map = MapBuilder.Build()

S.Plot.Init(S, map.plots)
S.Traps.Init(S)
S.Steal.Init(S)
S.Market.Init(S, map)
S.Slap.Init(S)
S.Monetization.Init(S)

-- Requêtes des clients (toujours vérifiées côté serveur)
Net.BuyTrap.OnServerEvent:Connect(function(player, slot, trapId)
	S.Plot.BuyTrap(player, slot, trapId)
end)
Net.SellTrap.OnServerEvent:Connect(function(player, slot)
	S.Plot.SellTrap(player, slot)
end)
Net.Lock.OnServerEvent:Connect(function(player)
	S.Plot.Lock(player)
end)

local function onCharacter(player: Player, char: Model)
	local humanoid = char:WaitForChild("Humanoid", 10)
	local root = char:WaitForChild("HumanoidRootPart", 10)
	if not humanoid or not root or char.Parent == nil then
		return
	end
	S.Slap.Give(player)
	S.Steal.RefreshSpeed(player)
	local plot = S.Plot.GetPlot(player)
	if plot then
		task.wait(0.15) -- laisse Roblox finir de placer le personnage avant de le téléporter
		if char.Parent then
			char:PivotTo(plot.spawnCF)
		end
	end
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(char)
		onCharacter(player, char)
	end)

	local _, canSave = S.Data.Load(player)
	if not player.Parent then
		S.Data.Release(player)
		return
	end

	local plot = S.Plot.Assign(player)
	if not plot then
		player:Kick("Ce serveur est plein, réessaie dans un autre serveur !")
		return
	end
	S.Monetization.SetupPlayer(player)

	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end

	task.delay(3, function()
		Net.Notify(player, "👋 Achète des trésors au marché, protège-les avec des pièges, et vole ceux des autres !", "info")
		if not canSave then
			Net.Notify(player, "⚠️ Sauvegarde indisponible : ta progression ne sera pas enregistrée.", "bad")
		end
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	S.Steal.OnPlayerRemoving(player)
	S.Plot.Release(player)
	S.Data.Release(player)
end)

-- Revenus passifs
task.spawn(function()
	while true do
		task.wait(1)
		for _, player in Players:GetPlayers() do
			local income = player:GetAttribute("Income")
			if type(income) == "number" and income > 0 then
				S.Data.AddCash(player, income)
			end
		end
	end
end)

-- Sauvegarde automatique
task.spawn(function()
	local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
	while true do
		task.wait(Config.AutosaveInterval)
		for _, player in Players:GetPlayers() do
			task.spawn(S.Data.Save, player)
		end
	end
end)

game:BindToClose(function()
	S.Data.SaveAll()
end)
