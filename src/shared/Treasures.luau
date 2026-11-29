-- Liste des trésors. price = prix au marché, income = argent gagné par seconde.
local Treasures = {}

Treasures.Rarities = {
	{ id = "Commun", label = "COMMUN", order = 1, weight = 62, color = Color3.fromRGB(205, 205, 205) },
	{ id = "Rare", label = "RARE", order = 2, weight = 26, color = Color3.fromRGB(70, 150, 255) },
	{ id = "Epique", label = "ÉPIQUE", order = 3, weight = 9, color = Color3.fromRGB(185, 95, 255) },
	{ id = "Legendaire", label = "LÉGENDAIRE", order = 4, weight = 2.5, color = Color3.fromRGB(255, 175, 30) },
	{ id = "Mythique", label = "MYTHIQUE", order = 5, weight = 0.5, color = Color3.fromRGB(255, 70, 190) },
}

Treasures.List = {
	-- Communs
	{ id = "Caillou", name = "Caillou Brillant", rarity = "Commun", price = 25, income = 1, shape = "Ball", size = 1.6, color = Color3.fromRGB(165, 165, 175), material = "Slate" },
	{ id = "Botte", name = "Vieille Botte", rarity = "Commun", price = 60, income = 2, shape = "Block", size = 1.8, color = Color3.fromRGB(115, 78, 45), material = "Fabric" },
	{ id = "Piece", name = "Pièce Rouillée", rarity = "Commun", price = 120, income = 4, shape = "Cylinder", size = 1.7, color = Color3.fromRGB(175, 115, 60), material = "CorrodedMetal" },
	-- Rares
	{ id = "Lampe", name = "Lampe Magique", rarity = "Rare", price = 400, income = 12, shape = "Ball", size = 2, color = Color3.fromRGB(240, 200, 60), material = "Metal" },
	{ id = "Crane", name = "Crâne de Cristal", rarity = "Rare", price = 900, income = 25, shape = "Ball", size = 2.2, color = Color3.fromRGB(150, 230, 255), material = "Glass" },
	{ id = "Montre", name = "Montre en Or", rarity = "Rare", price = 1600, income = 42, shape = "Cylinder", size = 2, color = Color3.fromRGB(255, 210, 60), material = "Metal" },
	-- Épiques
	{ id = "Couronne", name = "Couronne Royale", rarity = "Epique", price = 5000, income = 110, shape = "Cylinder", size = 2.4, color = Color3.fromRGB(255, 200, 40), material = "Foil" },
	{ id = "OeilDragon", name = "Œil de Dragon", rarity = "Epique", price = 9500, income = 190, shape = "Ball", size = 2.4, color = Color3.fromRGB(255, 70, 40), material = "Neon" },
	{ id = "Grimoire", name = "Grimoire Interdit", rarity = "Epique", price = 16000, income = 300, shape = "Block", size = 2.4, color = Color3.fromRGB(95, 35, 130), material = "Fabric" },
	-- Légendaires
	{ id = "Statue", name = "Statue Dorée", rarity = "Legendaire", price = 40000, income = 650, shape = "Block", size = 3, color = Color3.fromRGB(255, 200, 50), material = "Foil" },
	{ id = "CoffrePirate", name = "Coffre de Pirate", rarity = "Legendaire", price = 75000, income = 1100, shape = "Block", size = 3, color = Color3.fromRGB(140, 90, 40), material = "Wood" },
	-- Mythiques
	{ id = "Meteorite", name = "Météorite Arc-en-ciel", rarity = "Mythique", price = 200000, income = 2800, shape = "Ball", size = 3.2, color = Color3.fromRGB(255, 90, 200), material = "Neon" },
	{ id = "CoeurVolcan", name = "Cœur du Volcan", rarity = "Mythique", price = 500000, income = 6000, shape = "Ball", size = 3.4, color = Color3.fromRGB(255, 85, 0), material = "Neon" },
}

Treasures.ById = {}
Treasures.RarityById = {}
Treasures.ByRarity = {}

for _, rarity in Treasures.Rarities do
	Treasures.RarityById[rarity.id] = rarity
	Treasures.ByRarity[rarity.id] = {}
end

for _, def in Treasures.List do
	Treasures.ById[def.id] = def
	table.insert(Treasures.ByRarity[def.rarity], def)
end

return Treasures
