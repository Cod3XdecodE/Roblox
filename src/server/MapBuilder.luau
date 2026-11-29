--[[
	Construit toute la carte en code :
	- un marché au centre avec un tapis roulant de trésors
	- des bases en cercle autour. Chaque base = un couloir piégé + une salle forte.

	Repère local d'une base (Z négatif = vers le marché) :
	  entrée z = -45  |  couloir (largeur 16) jusqu'à z = 15  |  salle forte z = 15 -> 45 (largeur 40)
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Build = require(script.Parent.Build)

local MapBuilder = {}

local PLOT_COLORS = {
	Color3.fromRGB(231, 76, 60),
	Color3.fromRGB(52, 152, 219),
	Color3.fromRGB(46, 204, 113),
	Color3.fromRGB(241, 196, 15),
	Color3.fromRGB(155, 89, 182),
	Color3.fromRGB(230, 126, 34),
	Color3.fromRGB(26, 188, 156),
	Color3.fromRGB(236, 100, 170),
}

local WALL_HEIGHT = 18
local FLOOR_TOP = 1

MapBuilder.BeltTopY = 1.7
MapBuilder.BeltHalfLength = 40

local function buildPlot(index: number, cf: CFrame, parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Plot" .. index
	local color = PLOT_COLORS[(index - 1) % #PLOT_COLORS + 1]
	local wallY = FLOOR_TOP + WALL_HEIGHT / 2

	local function P(name: string, size: Vector3, localPos: Vector3, props: { [string]: any }?)
		local p = props or {}
		p.Name = name
		p.Size = size
		p.CFrame = cf * CFrame.new(localPos)
		p.Parent = model
		if p.Color == nil then
			p.Color = color
		end
		return Build.Part(p)
	end

	-- Sols
	P("CorridorFloor", Vector3.new(16, 1, 60), Vector3.new(0, 0.5, -15), {
		Color = Color3.fromRGB(70, 72, 84),
		Material = Enum.Material.SmoothPlastic,
	})
	P("VaultFloor", Vector3.new(40, 1, 30), Vector3.new(0, 0.5, 30), {
		Color = color:Lerp(Color3.new(0, 0, 0), 0.45),
		Material = Enum.Material.SmoothPlastic,
	})

	-- Murs du couloir et de la salle forte
	local wallProps = function()
		return { Material = Enum.Material.Brick }
	end
	P("WallCorridorL", Vector3.new(1, WALL_HEIGHT, 60), Vector3.new(-8.5, wallY, -15), wallProps())
	P("WallCorridorR", Vector3.new(1, WALL_HEIGHT, 60), Vector3.new(8.5, wallY, -15), wallProps())
	P("WallBack", Vector3.new(42, WALL_HEIGHT, 1), Vector3.new(0, wallY, 45.5), wallProps())
	P("WallVaultL", Vector3.new(1, WALL_HEIGHT, 31), Vector3.new(-20.5, wallY, 30), wallProps())
	P("WallVaultR", Vector3.new(1, WALL_HEIGHT, 31), Vector3.new(20.5, wallY, 30), wallProps())
	P("WallFrontL", Vector3.new(12, WALL_HEIGHT, 1), Vector3.new(-14.5, wallY, 14.5), wallProps())
	P("WallFrontR", Vector3.new(12, WALL_HEIGHT, 1), Vector3.new(14.5, wallY, 14.5), wallProps())

	-- Panneau au-dessus de l'entrée
	local signAnchor = P("Sign", Vector3.new(1, 1, 1), Vector3.new(0, FLOOR_TOP + WALL_HEIGHT + 4, -45), {
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	})
	local signLabel = Build.Billboard(signAnchor, "Base libre", Vector2.new(22, 4), 0, color)

	-- Barrière du verrou (visible seulement quand la base est verrouillée)
	local barrier = P("Barrier", Vector3.new(16, WALL_HEIGHT, 0.4), Vector3.new(0, wallY, -45), {
		Color = Color3.fromRGB(255, 40, 40),
		Material = Enum.Material.ForceField,
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	})

	-- Bouton de verrou dans la salle forte
	local lockPad = P("LockPad", Vector3.new(5, 0.4, 5), Vector3.new(-15, FLOOR_TOP + 0.2, 20), {
		Color = Color3.fromRGB(60, 220, 90),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	Build.Billboard(lockPad, "🔒 VERROU", Vector2.new(8, 2), 2.5)

	-- Cases de pièges dans le couloir (case 1 = la plus proche de l'entrée)
	local slotCFs = {}
	for slot = 1, Config.TrapSlots do
		local z = -37 + (slot - 1) * 8
		local slotCF = cf * CFrame.new(0, FLOOR_TOP, z)
		slotCFs[slot] = slotCF
		local marker = P("Slot" .. slot, Vector3.new(15.8, 0.05, 7.6), Vector3.new(0, FLOOR_TOP + 0.025, z), {
			Color = if slot % 2 == 0 then Color3.fromRGB(85, 88, 102) else Color3.fromRGB(78, 80, 94),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
		})
		local surface = Instance.new("SurfaceGui")
		surface.Face = Enum.NormalId.Top
		surface.LightInfluence = 0
		surface.CanvasSize = Vector2.new(316, 152)
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = tostring(slot)
		label.TextScaled = true
		label.TextTransparency = 0.75
		label.Font = Enum.Font.FredokaOne
		label.TextColor3 = Color3.new(1, 1, 1)
		label.Parent = surface
		surface.Parent = marker
	end

	-- Piédestaux des trésors
	local pedestalCFs = {}
	local positions = {
		Vector2.new(-12, 26), Vector2.new(0, 26), Vector2.new(12, 26),
		Vector2.new(-12, 38), Vector2.new(0, 38), Vector2.new(12, 38),
	}
	for i = 1, Config.Pedestals do
		local pos = positions[i]
		P("Pedestal" .. i, Vector3.new(5, 3, 5), Vector3.new(pos.X, FLOOR_TOP + 1.5, pos.Y), {
			Color = Color3.fromRGB(235, 235, 240),
			Material = Enum.Material.Marble,
		})
		pedestalCFs[i] = cf * CFrame.new(pos.X, FLOOR_TOP + 3, pos.Y)
	end

	model.Parent = parent

	return {
		index = index,
		cf = cf,
		model = model,
		color = color,
		signLabel = signLabel,
		barrier = barrier,
		lockPad = lockPad,
		slotCFs = slotCFs,
		pedestalCFs = pedestalCFs,
		spawnCF = cf * CFrame.new(0, FLOOR_TOP + 4, 21),
		owner = nil :: Player?,
		lockedUntil = 0,
		lockReadyAt = 0,
		locked = false,
		treasureVisuals = {},
	}
end

local function buildMarket(parent: Instance)
	local market = Instance.new("Model")
	market.Name = "Market"

	Build.Part({
		Name = "Platform",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, 84, 84),
		CFrame = CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(240, 220, 170),
		Material = Enum.Material.WoodPlanks,
		Parent = market,
	})
	Build.Part({
		Name = "Belt",
		Size = Vector3.new(MapBuilder.BeltHalfLength * 2 + 4, 1.2, 8),
		CFrame = CFrame.new(0, 1.1, 0),
		Color = Color3.fromRGB(40, 40, 45),
		Material = Enum.Material.DiamondPlate,
		Parent = market,
	})
	local signAnchor = Build.Part({
		Name = "Sign",
		Size = Vector3.new(1, 1, 1),
		CFrame = CFrame.new(0, 16, 0),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Parent = market,
	})
	Build.Billboard(signAnchor, "🏪 MARCHÉ AUX TRÉSORS", Vector2.new(30, 5), 0, Color3.fromRGB(255, 220, 90))

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = CFrame.new(0, 1.5, -24)
	spawn.Color = Color3.fromRGB(255, 255, 255)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Duration = 0
	spawn.Parent = market

	market.Parent = parent
	return market
end

function MapBuilder.Build()
	local ground = Build.Part({
		Name = "Ground",
		Size = Vector3.new(480, 2, 480),
		CFrame = CFrame.new(0, -1, 0),
		Color = Color3.fromRGB(100, 175, 80),
		Material = Enum.Material.Grass,
		Parent = workspace,
	})
	ground.Locked = true

	local market = buildMarket(workspace)

	local plotsFolder = Instance.new("Folder")
	plotsFolder.Name = "Plots"
	local plots = {}
	for index = 1, Config.PlotCount do
		local angle = (index - 1) / Config.PlotCount * math.pi * 2
		local position = Vector3.new(math.cos(angle) * Config.PlotRadius, 0, math.sin(angle) * Config.PlotRadius)
		-- La base "regarde" vers le marché : son entrée est face au centre.
		local cf = CFrame.lookAt(position, Vector3.new(0, 0, 0))
		plots[index] = buildPlot(index, cf, plotsFolder)
	end
	plotsFolder.Parent = workspace

	local marketItems = Instance.new("Folder")
	marketItems.Name = "MarketItems"
	marketItems.Parent = workspace

	return {
		plots = plots,
		market = market,
		marketItems = marketItems,
	}
end

return MapBuilder
