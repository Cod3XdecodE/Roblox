-- Gestion des bases : attribution, trésors sur les piédestaux, pièges, verrou.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Treasures = require(ReplicatedStorage.Shared.Treasures)
local Traps = require(ReplicatedStorage.Shared.Traps)
local Format = require(ReplicatedStorage.Shared.Format)
local Net = require(script.Parent.Net)
local Visuals = require(script.Parent.Visuals)

local PlotService = {}

local S -- tous les services (injectés par Main)
local plots = {}
local playerPlot: { [Player]: any } = {}

local function setBarrier(plot, on: boolean)
	plot.locked = on
	plot.barrier.Transparency = if on then 0.35 else 1
end

function PlotService.GetPlots()
	return plots
end

function PlotService.GetPlot(player: Player)
	return playerPlot[player]
end

-- Position dans le repère de la base
local function toLocal(plot, position: Vector3): Vector3
	return plot.cf:PointToObjectSpace(position)
end

function PlotService.IsInVault(plot, position: Vector3): boolean
	if not plot then
		return false
	end
	local rel = toLocal(plot, position)
	return math.abs(rel.X) <= 20 and rel.Z >= 15 and rel.Z <= 45 and rel.Y > -3 and rel.Y < 22
end

function PlotService.IsInPlot(plot, position: Vector3): boolean
	local rel = toLocal(plot, position)
	if rel.Y < -3 or rel.Y > 22 then
		return false
	end
	local inCorridor = math.abs(rel.X) <= 9 and rel.Z >= -46 and rel.Z <= 15
	return inCorridor or PlotService.IsInVault(plot, position)
end

function PlotService.FreePedestal(player: Player): number?
	local data = S.Data.Get(player)
	if not data then
		return nil
	end
	for i = 1, Config.Pedestals do
		if data.Treasures[tostring(i)] == nil then
			return i
		end
	end
	return nil
end

function PlotService.UpdateIncome(player: Player)
	local data = S.Data.Get(player)
	if not data then
		return
	end
	local total = 0
	for _, id in data.Treasures do
		local def = Treasures.ById[id]
		if def then
			total += def.income
		end
	end
	if player:GetAttribute("VIP") then
		total *= Config.VipIncomeMultiplier
	end
	player:SetAttribute("Income", total)
end

-- (Re)dessine le trésor d'un piédestal à partir des données du propriétaire.
function PlotService.RenderPedestal(plot, ped: number)
	local old = plot.treasureVisuals[ped]
	if old then
		old:Destroy()
		plot.treasureVisuals[ped] = nil
	end
	local owner = plot.owner
	if not owner then
		return
	end
	local data = S.Data.Get(owner)
	local id = data and data.Treasures[tostring(ped)]
	local def = id and Treasures.ById[id]
	if not def then
		return
	end

	local baseCF = plot.pedestalCFs[ped] * CFrame.new(0, def.size / 2 + 0.6, 0)

	-- Trésor en cours de vol : on affiche juste un fantôme.
	if S.Steal.IsBeingStolen(plot, ped) then
		local ghost = Visuals.MakeTreasure(def, { ghost = true })
		ghost.CFrame = baseCF
		ghost.Parent = plot.model
		plot.treasureVisuals[ped] = ghost
		return
	end

	local part = Visuals.MakeTreasure(def, { billboard = true })
	part.CFrame = baseCF

	local steal = Instance.new("ProximityPrompt")
	steal.Name = "StealPrompt"
	steal.ActionText = "Voler"
	steal.ObjectText = def.name
	steal.HoldDuration = Config.StealHoldDuration
	steal.MaxActivationDistance = 7 -- assez court pour ne pas atteindre à travers les murs
	steal.RequiresLineOfSight = false
	steal:SetAttribute("OwnerUserId", owner.UserId)
	steal:SetAttribute("Mode", "steal")
	steal.Parent = part

	local sell = Instance.new("ProximityPrompt")
	sell.Name = "SellPrompt"
	sell.ActionText = "Vendre (+" .. Format.Number(def.price * Config.SellRefund) .. ")"
	sell.ObjectText = def.name
	sell.HoldDuration = 1
	sell.MaxActivationDistance = 9
	sell.RequiresLineOfSight = false
	sell:SetAttribute("OwnerUserId", owner.UserId)
	sell:SetAttribute("Mode", "sell")
	sell.Parent = part

	steal.Triggered:Connect(function(who)
		S.Steal.TryStart(who, plot, ped)
	end)
	sell.Triggered:Connect(function(who)
		PlotService.SellTreasure(who, plot, ped)
	end)

	CollectionService:AddTag(part, "Spin")
	part.Parent = plot.model
	plot.treasureVisuals[ped] = part
end

function PlotService.AddTreasure(player: Player, id: string): boolean
	local plot = playerPlot[player]
	local data = S.Data.Get(player)
	local ped = PlotService.FreePedestal(player)
	if not plot or not data or not ped then
		return false
	end
	data.Treasures[tostring(ped)] = id
	PlotService.RenderPedestal(plot, ped)
	PlotService.UpdateIncome(player)
	return true
end

function PlotService.SellTreasure(player: Player, plot, ped: number)
	if plot.owner ~= player or S.Steal.IsBeingStolen(plot, ped) then
		return
	end
	local data = S.Data.Get(player)
	local id = data and data.Treasures[tostring(ped)]
	local def = id and Treasures.ById[id]
	if not def then
		return
	end
	data.Treasures[tostring(ped)] = nil
	local refund = math.floor(def.price * Config.SellRefund)
	S.Data.AddCash(player, refund)
	PlotService.RenderPedestal(plot, ped)
	PlotService.UpdateIncome(player)
	Net.Notify(player, "💰 " .. def.name .. " vendu pour " .. Format.Number(refund) .. " !", "good")
end

-- Pièges --------------------------------------------------------------------

local function validSlot(slot: any): boolean
	return type(slot) == "number" and slot % 1 == 0 and slot >= 1 and slot <= Config.TrapSlots
end

local function applyTrap(plot, slot: number, trapId: string?)
	S.Traps.SetTrap(plot, slot, trapId)
	plot.model:SetAttribute("Trap" .. slot, trapId)
end

function PlotService.BuyTrap(player: Player, slot: any, trapId: any)
	if not validSlot(slot) or type(trapId) ~= "string" then
		return
	end
	local def = Traps.ById[trapId]
	local plot = playerPlot[player]
	local data = S.Data.Get(player)
	if not def or not plot or not data then
		return
	end
	local key = tostring(slot)
	local current = data.Traps[key]
	if current == trapId then
		return
	end
	local refund = 0
	local currentDef = current and Traps.ById[current]
	if currentDef then
		refund = math.floor(currentDef.price * Config.TrapSellRefund)
	end
	if data.Cash + refund < def.price then
		Net.Notify(player, "💸 Il te manque " .. Format.Number(def.price - data.Cash - refund) .. " pour ce piège.", "bad")
		return
	end
	S.Data.AddCash(player, refund - def.price)
	data.Traps[key] = trapId
	applyTrap(plot, slot, trapId)
	Net.Notify(player, def.icon .. " " .. def.name .. " installé sur la case " .. slot .. " !", "good")
end

function PlotService.SellTrap(player: Player, slot: any)
	if not validSlot(slot) then
		return
	end
	local plot = playerPlot[player]
	local data = S.Data.Get(player)
	if not plot or not data then
		return
	end
	local key = tostring(slot)
	local def = data.Traps[key] and Traps.ById[data.Traps[key]]
	if not def then
		return
	end
	local refund = math.floor(def.price * Config.TrapSellRefund)
	data.Traps[key] = nil
	S.Data.AddCash(player, refund)
	applyTrap(plot, slot, nil)
	Net.Notify(player, "🗑️ " .. def.name .. " vendu (+" .. Format.Number(refund) .. ")", "info")
end

-- Verrou ---------------------------------------------------------------------

local function tryLock(player: Player, quietIfCooldown: boolean)
	local plot = playerPlot[player]
	if not plot then
		return
	end
	local now = workspace:GetServerTimeNow()
	if now < plot.lockReadyAt then
		if not quietIfCooldown then
			Net.Notify(player, "⏳ Verrou disponible dans " .. math.ceil(plot.lockReadyAt - now) .. " s", "bad")
		end
		return
	end
	plot.lockedUntil = now + Config.LockDuration
	plot.lockReadyAt = now + Config.LockCooldown
	player:SetAttribute("LockedUntil", plot.lockedUntil)
	player:SetAttribute("LockReadyAt", plot.lockReadyAt)
	setBarrier(plot, true)
	Net.Notify(player, "🔒 Base verrouillée pendant " .. Config.LockDuration .. " s !", "good")
end

function PlotService.Lock(player: Player)
	tryLock(player, false)
end

function PlotService.SendToMarket(player: Player)
	local char = player.Character
	if not char then
		return
	end
	-- Un point au bord du marché, en évitant le tapis roulant (axe X).
	local angle = math.random() * (math.pi - 0.8) + 0.4
	if math.random() < 0.5 then
		angle += math.pi
	end
	char:PivotTo(CFrame.new(math.cos(angle) * 30, 5, math.sin(angle) * 30))
end

-- Attribution ------------------------------------------------------------------

function PlotService.Assign(player: Player)
	local data = S.Data.Get(player)
	if not data then
		return nil
	end
	local plot = nil
	for _, candidate in plots do
		if candidate.owner == nil then
			plot = candidate
			break
		end
	end
	if not plot then
		return nil
	end

	-- Nettoyage des données invalides (objets supprimés du jeu, etc.)
	for key, id in data.Treasures do
		local n = tonumber(key)
		if not Treasures.ById[id] or not n or n < 1 or n > Config.Pedestals then
			data.Treasures[key] = nil
		end
	end
	for key, id in data.Traps do
		local n = tonumber(key)
		if not Traps.ById[id] or not n or n < 1 or n > Config.TrapSlots then
			data.Traps[key] = nil
		end
	end

	plot.owner = player
	playerPlot[player] = plot
	plot.signLabel.Text = "Base de " .. player.DisplayName
	plot.model:SetAttribute("OwnerUserId", player.UserId)
	plot.lockedUntil = 0
	plot.lockReadyAt = 0
	setBarrier(plot, false)
	player:SetAttribute("PlotIndex", plot.index)
	player:SetAttribute("LockedUntil", 0)
	player:SetAttribute("LockReadyAt", 0)

	for ped = 1, Config.Pedestals do
		PlotService.RenderPedestal(plot, ped)
	end
	for slot = 1, Config.TrapSlots do
		applyTrap(plot, slot, data.Traps[tostring(slot)])
	end
	PlotService.UpdateIncome(player)
	return plot
end

function PlotService.Release(player: Player)
	local plot = playerPlot[player]
	if not plot then
		return
	end
	playerPlot[player] = nil
	plot.owner = nil
	for ped = 1, Config.Pedestals do
		PlotService.RenderPedestal(plot, ped) -- owner nil => efface
	end
	for slot = 1, Config.TrapSlots do
		applyTrap(plot, slot, nil)
	end
	plot.signLabel.Text = "Base libre"
	plot.model:SetAttribute("OwnerUserId", nil)
	setBarrier(plot, false)
end

-- Boucle : fin du verrou, éjection des intrus, bouton de verrou -----------------

local function step()
	local now = workspace:GetServerTimeNow()
	for _, plot in plots do
		local owner = plot.owner
		if not owner then
			continue
		end
		if plot.locked and now >= plot.lockedUntil then
			setBarrier(plot, false)
		end

		-- Bouton de verrou au sol
		local ownerChar = owner.Character
		local ownerRoot = ownerChar and ownerChar:FindFirstChild("HumanoidRootPart")
		if ownerRoot and not plot.locked then
			local offset = ownerRoot.Position - plot.lockPad.Position
			if math.abs(offset.X) < 3.5 and math.abs(offset.Z) < 3.5 and math.abs(offset.Y) < 6 then
				tryLock(owner, true)
			end
		end

		-- Base verrouillée : on éjecte les autres joueurs
		if plot.locked then
			for _, other in Players:GetPlayers() do
				if other == owner then
					continue
				end
				local char = other.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if root and PlotService.IsInPlot(plot, root.Position) then
					S.Steal.Drop(other)
					char:PivotTo(plot.cf * CFrame.new(0, 5, -55))
					Net.Notify(other, "🔒 Cette base est verrouillée !", "bad")
				end
			end
		end
	end
end

function PlotService.Init(services, builtPlots)
	S = services
	plots = builtPlots
	task.spawn(function()
		while true do
			task.wait(0.1)
			local ok, err = pcall(step)
			if not ok then
				warn("[Plot] " .. tostring(err))
			end
		end
	end)
end

return PlotService
