-- Fabrique l'apparence 3D des trésors.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Treasures = require(ReplicatedStorage.Shared.Treasures)

local Visuals = {}

export type TreasureOptions = {
	billboard: boolean?,
	line3: string?,
	ghost: boolean?,
}

function Visuals.MakeTreasure(def, options: TreasureOptions?): Part
	local opts = options or {}
	local rarity = Treasures.RarityById[def.rarity]

	local part = Instance.new("Part")
	part.Name = def.id
	part.Shape = Enum.PartType[def.shape]
	part.Size = Vector3.new(def.size, def.size, def.size)
	part.Color = def.color
	part.Material = Enum.Material[def.material] or Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth

	if opts.ghost then
		part.Transparency = 0.85
		return part
	end

	if rarity.order >= 2 then
		local light = Instance.new("PointLight")
		light.Color = rarity.color
		light.Brightness = 1 + rarity.order * 0.5
		light.Range = 6 + rarity.order * 2
		light.Parent = part
	end
	if rarity.order >= 4 then
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = rarity.color
		sparkles.Parent = part
	end

	if opts.billboard then
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.new(9, 0, 3, 0)
		gui.StudsOffset = Vector3.new(0, def.size / 2 + 1.8, 0)
		gui.MaxDistance = 70
		gui.LightInfluence = 0

		local layout = Instance.new("UIListLayout")
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		layout.Parent = gui

		local lines = {
			{ def.name, Color3.new(1, 1, 1) },
			{ rarity.label, rarity.color },
			{ opts.line3 or ("+" .. def.income .. "/s"), Color3.fromRGB(120, 255, 120) },
		}
		for index, line in lines do
			local label = Instance.new("TextLabel")
			label.LayoutOrder = index
			label.Size = UDim2.fromScale(1, 1 / 3)
			label.BackgroundTransparency = 1
			label.Text = line[1]
			label.TextColor3 = line[2]
			label.TextScaled = true
			label.Font = Enum.Font.FredokaOne
			label.TextStrokeTransparency = 0.2
			label.Parent = gui
		end
		gui.Parent = part
	end

	return part
end

return Visuals
