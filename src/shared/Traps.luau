-- Liste des pièges, du moins cher au plus cher.
local Traps = {}

Traps.List = {
	{ id = "Banane", name = "Peau de banane", icon = "🍌", price = 40, cooldown = 1.5, description = "Le voleur glisse, tombe et lâche son butin." },
	{ id = "Colle", name = "Flaque de colle", icon = "🟢", price = 150, cooldown = 0.3, description = "Ralentit énormément le voleur." },
	{ id = "Trampoline", name = "Trampoline", icon = "🦘", price = 600, cooldown = 1.2, description = "Éjecte le voleur vers la sortie !" },
	{ id = "Ventilateur", name = "Ventilateur géant", icon = "🌀", price = 2000, cooldown = 0.3, description = "Souffle les voleurs dehors, par intermittence." },
	{ id = "Laser", name = "Barrière laser", icon = "⚡", price = 7500, cooldown = 1, description = "Clignote. S'il te touche : retour au marché !" },
	{ id = "Trappe", name = "Trappe secrète", icon = "🕳️", price = 25000, cooldown = 1, description = "S'ouvre régulièrement sous les pieds des voleurs." },
}

Traps.ById = {}
for index, def in Traps.List do
	def.order = index
	Traps.ById[def.id] = def
end

return Traps
