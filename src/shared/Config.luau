-- Réglages globaux du jeu. Modifie les valeurs ici pour équilibrer le jeu.
local Config = {}

-- Économie
Config.StartingCash = 100
Config.StarterTreasure = "Caillou" -- trésor offert aux nouveaux joueurs
Config.SellRefund = 0.5 -- un trésor vendu rapporte 50 % de son prix
Config.TrapSellRefund = 0.5 -- un piège vendu/remplacé rend 50 % de son prix

-- Carte
Config.PlotCount = 8 -- nombre de bases (= nombre max de joueurs par serveur)
Config.PlotRadius = 150 -- distance entre le marché (centre) et les bases
Config.TrapSlots = 6 -- cases de pièges dans le couloir
Config.Pedestals = 6 -- emplacements de trésors dans la salle forte

-- Verrou de base
Config.LockDuration = 20 -- secondes de verrouillage
Config.LockCooldown = 60 -- secondes entre deux verrouillages (durée incluse)

-- Déplacements
Config.DefaultWalkSpeed = 16
Config.SpeedPassWalkSpeed = 21
Config.CarryWalkSpeed = 11 -- vitesse quand on porte un trésor volé
Config.SlowWalkSpeed = 5 -- vitesse dans la colle

-- Vol
Config.StealHoldDuration = 1.2 -- secondes à maintenir pour voler
Config.StealTimeout = 90 -- au-delà, le trésor retourne chez son propriétaire

-- Gifle
Config.SlapCooldown = 1.2
Config.SlapRange = 8

-- Marché
Config.MarketSpawnInterval = 3
Config.MarketTravelTime = 28

-- Sauvegarde
Config.DataStoreName = "VoleursVsPieges_v1"
Config.AutosaveInterval = 120

-- Monétisation : remplace les 0 par les ID créés sur create.roblox.com
Config.GamePasses = {
	VIP = 0, -- argent x2
	Speed = 0, -- course plus rapide
}
Config.VipIncomeMultiplier = 2

-- Packs d'argent (Developer Products).
-- Le joueur reçoit le maximum entre `minCash` et `seconds` secondes de ses revenus actuels.
Config.CashProducts = {
	{ id = 0, name = "Petit sac", minCash = 500, seconds = 300 },
	{ id = 0, name = "Gros sac", minCash = 2500, seconds = 1800 },
	{ id = 0, name = "Coffre d'or", minCash = 15000, seconds = 7200 },
}

return Config
