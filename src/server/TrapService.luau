--[[
	Pièges : apparence + détection des voleurs.
	Chaque piège a des "zones" (boîtes) dans le repère de sa case.
	La case fait 16 de large (X de -8 à 8) et 8 de long (Z de -4 à 4).
	-Z = vers l'entrée de la base.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Traps = require(ReplicatedStorage.Shared.Traps)
local Net = require(script.Parent.Net)
local Build = require(script.Parent.Build)

local TrapService = {}

local S
local instances: { [number]: { [number]: any } } = {} -- [plotIndex][slot] = instance
local lastOwnerNotice: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any

local function part(inst, props)
	props.CanCollide = false
	props.CanQuery = false
	props.CanTouch = false
	props.Parent = inst.model
	return Build.Part(props)
end

-- Constructeurs visuels -------------------------------------------------------

local Builders = {}

Builders.Banane = function(inst)
	local xs = if inst.slot % 2 == 0 then { -5, 3 } else { -3, 5 }
	local zs = { -2, 2 }
	for k = 1, 2 do
		part(inst, {
			Name = "Peel",
			Size = Vector3.new(2.2, 0.3, 1.2),
			CFrame = inst.cf * CFrame.new(xs[k], 0.15, zs[k]) * CFrame.Angles(0, math.rad(20 + k * 50), 0),
			Color = Color3.fromRGB(255, 225, 50),
			Material = Enum.Material.SmoothPlastic,
		})
		table.insert(inst.boxes, { x = xs[k], z = zs[k], hx = 1.6, hz = 1.6 })
	end
	inst.maxY = 5
end

Builders.Colle = function(inst)
	local x = if inst.slot % 2 == 1 then 4 else -4
	part(inst, {
		Name = "Glue",
		Size = Vector3.new(8, 0.12, 7.6),
		CFrame = inst.cf * CFrame.new(x, 0.06, 0),
		Color = Color3.fromRGB(130, 220, 60),
		Material = Enum.Material.Glass,
		Transparency = 0.15,
	})
	table.insert(inst.boxes, { x = x, z = 0, hx = 4, hz = 3.8 })
	inst.maxY = 5
end

Builders.Trampoline = function(inst)
	part(inst, {
		Name = "Base",
		Size = Vector3.new(10, 0.5, 5),
		CFrame = inst.cf * CFrame.new(0, 0.25, 0),
		Color = Color3.fromRGB(30, 30, 35),
		Material = Enum.Material.SmoothPlastic,
	})
	part(inst, {
		Name = "Pad",
		Size = Vector3.new(9, 0.3, 4),
		CFrame = inst.cf * CFrame.new(0, 0.55, 0),
		Color = Color3.fromRGB(40, 150, 255),
		Material = Enum.Material.Neon,
	})
	table.insert(inst.boxes, { x = 0, z = 0, hx = 5, hz = 2.5 })
	inst.maxY = 5
end

Builders.Ventilateur = function(inst)
	local fan = part(inst, {
		Name = "Fan",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.5, 6, 6),
		CFrame = inst.cf * CFrame.new(0, 13, 3.5) * CFrame.Angles(0, math.rad(90), 0),
		Color = Color3.fromRGB(150, 155, 165),
		Material = Enum.Material.Metal,
	})
	local wind = part(inst, {
		Name = "Wind",
		Size = Vector3.new(15.8, 10, 7.6),
		CFrame = inst.cf * CFrame.new(0, 5, 0),
		Color = Color3.fromRGB(220, 240, 255),
		Material = Enum.Material.ForceField,
		Transparency = 1,
	})
	table.insert(inst.boxes, { x = 0, z = 0, hx = 8, hz = 4 })
	inst.maxY = 12
	inst.period = 4
	inst.onTime = 2
	inst.warn = 0.6
	inst.render = function(state)
		wind.Transparency = if state == "on" then 0.3 else 1
		fan.Color = if state == "on" then Color3.fromRGB(90, 200, 255)
			elseif state == "warn" then Color3.fromRGB(255, 200, 60)
			else Color3.fromRGB(150, 155, 165)
	end
end

Builders.Laser = function(inst)
	for _, x in { -7.6, 7.6 } do
		part(inst, {
			Name = "Post",
			Size = Vector3.new(0.8, 7, 0.8),
			CFrame = inst.cf * CFrame.new(x, 3.5, 0),
			Color = Color3.fromRGB(40, 40, 45),
			Material = Enum.Material.Metal,
		})
	end
	local beams = {}
	for _, y in { 1.2, 3.2, 5.2 } do
		table.insert(beams, part(inst, {
			Name = "Beam",
			Size = Vector3.new(15, 0.25, 0.25),
			CFrame = inst.cf * CFrame.new(0, y, 0),
			Color = Color3.fromRGB(255, 30, 30),
			Material = Enum.Material.Neon,
		}))
	end
	table.insert(inst.boxes, { x = 0, z = 0, hx = 8, hz = 0.9 })
	inst.maxY = 12
	inst.period = 3
	inst.onTime = 1.6
	inst.render = function(state)
		for _, beam in beams do
			beam.Transparency = if state == "on" then 0 else 0.92
		end
	end
end

Builders.Trappe = function(inst)
	part(inst, {
		Name = "Hole",
		Size = Vector3.new(15.8, 0.06, 7.6),
		CFrame = inst.cf * CFrame.new(0, 0.07, 0),
		Color = Color3.new(0, 0, 0),
		Material = Enum.Material.SmoothPlastic,
	})
	local door = part(inst, {
		Name = "Door",
		Size = Vector3.new(15.8, 0.2, 7.6),
		CFrame = inst.cf * CFrame.new(0, 0.12, 0),
		Color = Color3.fromRGB(150, 110, 60),
		Material = Enum.Material.WoodPlanks,
	})
	table.insert(inst.boxes, { x = 0, z = 0, hx = 8, hz = 3.8 })
	inst.maxY = 5
	inst.period = 4.5
	inst.onTime = 1.5
	inst.warn = 0.8
	inst.render = function(state)
		door.Transparency = if state == "on" then 1 else 0
		door.Color = if state == "warn" then Color3.fromRGB(230, 60, 40) else Color3.fromRGB(150, 110, 60)
	end
end

-- Effets sur le voleur ---------------------------------------------------------

local function notifyOwner(inst, victim: Player, dropped: boolean)
	local owner = inst.plot.owner
	if not owner then
		return
	end
	local now = os.clock()
	if (lastOwnerNotice[owner] or 0) + 2 > now and not dropped then
		return
	end
	lastOwnerNotice[owner] = now
	local def = Traps.ById[inst.id]
	local text = def.icon .. " Ton piège a eu " .. victim.DisplayName .. " !"
	if dropped then
		text ..= " Il a lâché ton trésor !"
	end
	Net.Notify(owner, text, "good")
end

local Effects = {}

Effects.Banane = function(inst, victim)
	Net.Effect(victim, "fling", { velocity = Vector3.new(0, 25, 0) + inst.cf.LookVector * 10, time = 1.6 })
	notifyOwner(inst, victim, S.Steal.Drop(victim))
end

Effects.Colle = function(_inst, victim)
	S.Steal.Slow(victim, 1.2)
end

Effects.Trampoline = function(inst, victim)
	Net.Effect(victim, "fling", { velocity = inst.cf.LookVector * 85 + Vector3.new(0, 65, 0), time = 1.1 })
	notifyOwner(inst, victim, S.Steal.Drop(victim))
end

Effects.Ventilateur = function(inst, victim)
	Net.Effect(victim, "fling", { velocity = inst.cf.LookVector * 70 + Vector3.new(0, 12, 0), time = 0.5 })
	local dropped = S.Steal.Drop(victim)
	if dropped then
		notifyOwner(inst, victim, true)
	end
end

Effects.Laser = function(inst, victim)
	local dropped = S.Steal.Drop(victim)
	S.Plot.SendToMarket(victim)
	Net.Effect(victim, "flash", Color3.fromRGB(255, 60, 60))
	Net.Notify(victim, "⚡ Grillé par un laser ! Retour au marché.", "bad")
	notifyOwner(inst, victim, dropped)
end

Effects.Trappe = function(inst, victim)
	local dropped = S.Steal.Drop(victim)
	S.Plot.SendToMarket(victim)
	Net.Effect(victim, "flash", Color3.new(0, 0, 0))
	Net.Notify(victim, "🕳️ Tombé dans une trappe ! Retour au marché.", "bad")
	notifyOwner(inst, victim, dropped)
end

-- API ---------------------------------------------------------------------------

function TrapService.SetTrap(plot, slot: number, trapId: string?)
	local plotTraps = instances[plot.index]
	if not plotTraps then
		plotTraps = {}
		instances[plot.index] = plotTraps
	end
	local old = plotTraps[slot]
	if old then
		old.model:Destroy()
		plotTraps[slot] = nil
	end
	if not trapId or not Builders[trapId] then
		return
	end

	local model = Instance.new("Model")
	model.Name = "Trap" .. slot
	local inst = {
		id = trapId,
		plot = plot,
		slot = slot,
		cf = plot.slotCFs[slot],
		model = model,
		boxes = {},
		maxY = 5,
		period = nil :: number?,
		onTime = 0,
		warn = nil :: number?,
		offset = slot * 0.7,
		state = "",
		render = nil :: ((string) -> ())?,
		cooldowns = setmetatable({}, { __mode = "k" }),
	}
	Builders[trapId](inst)
	model.Parent = plot.model
	plotTraps[slot] = inst
end

local function computeState(inst, t: number): string
	if not inst.period then
		return "on"
	end
	local phase = (t + inst.offset) % inst.period
	if phase < inst.onTime then
		return "on"
	end
	if inst.warn and inst.period - phase < inst.warn then
		return "warn"
	end
	return "off"
end

local function step()
	local t = os.clock()

	for _, plotTraps in instances do
		for _, inst in plotTraps do
			local state = computeState(inst, t)
			if state ~= inst.state then
				inst.state = state
				if inst.render then
					inst.render(state)
				end
			end
		end
	end

	for _, player in Players:GetPlayers() do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local humanoid = char and char:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid or humanoid.Health <= 0 then
			continue
		end
		local position = root.Position
		for _, plotTraps in instances do
			for _, inst in plotTraps do
				if inst.state ~= "on" or inst.plot.owner == nil or inst.plot.owner == player then
					continue
				end
				local rel = inst.cf:PointToObjectSpace(position)
				if rel.Y < -2 or rel.Y > inst.maxY or math.abs(rel.Z) > 4.5 or math.abs(rel.X) > 9 then
					continue
				end
				if (inst.cooldowns[player] or 0) > t then
					continue
				end
				for _, box in inst.boxes do
					if math.abs(rel.X - box.x) <= box.hx and math.abs(rel.Z - box.z) <= box.hz then
						inst.cooldowns[player] = t + Traps.ById[inst.id].cooldown
						Effects[inst.id](inst, player)
						break
					end
				end
			end
		end
	end
end

function TrapService.Init(services)
	S = services
	RunService.Heartbeat:Connect(function()
		local ok, err = pcall(step)
		if not ok then
			warn("[Traps] " .. tostring(err))
		end
	end)
end

return TrapService
