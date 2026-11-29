-- Vol de trésors : prendre, porter, réussir ou lâcher.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Treasures = require(ReplicatedStorage.Shared.Treasures)
local Net = require(script.Parent.Net)
local Visuals = require(script.Parent.Visuals)

local StealService = {}

local S
local carrying: { [Player]: any } = {}
local stolenKeys: { [string]: Player } = {}
local slowUntil: { [Player]: number } = {}

local function key(plot, ped: number): string
	return plot.index .. ":" .. ped
end

function StealService.IsBeingStolen(plot, ped: number): boolean
	return stolenKeys[key(plot, ped)] ~= nil
end

function StealService.IsCarrying(player: Player): boolean
	return carrying[player] ~= nil
end

function StealService.RefreshSpeed(player: Player)
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local speed = if player:GetAttribute("SpeedPass") then Config.SpeedPassWalkSpeed else Config.DefaultWalkSpeed
	if carrying[player] then
		speed = Config.CarryWalkSpeed
	end
	if (slowUntil[player] or 0) > os.clock() then
		speed = Config.SlowWalkSpeed
	end
	humanoid.WalkSpeed = speed
end

function StealService.Slow(player: Player, duration: number)
	slowUntil[player] = os.clock() + duration
	StealService.RefreshSpeed(player)
	task.delay(duration + 0.05, function()
		if player.Parent then
			StealService.RefreshSpeed(player)
		end
	end)
end

-- Retire l'état "porte un trésor" sans toucher aux données.
local function clear(thief: Player, info)
	carrying[thief] = nil
	stolenKeys[key(info.plot, info.ped)] = nil
	if info.diedConn then
		info.diedConn:Disconnect()
	end
	if info.visual then
		info.visual:Destroy()
	end
	if thief.Parent then
		thief:SetAttribute("Carrying", nil)
		StealService.RefreshSpeed(thief)
	end
end

function StealService.TryStart(thief: Player, plot, ped: number)
	local owner = plot.owner
	if not owner or owner == thief then
		return
	end
	if carrying[thief] then
		Net.Notify(thief, "Tu portes déjà un trésor !", "bad")
		return
	end
	if stolenKeys[key(plot, ped)] then
		return
	end
	local ownerData = S.Data.Get(owner)
	local thiefData = S.Data.Get(thief)
	if not ownerData or not thiefData or not S.Plot.GetPlot(thief) then
		return
	end
	local id = ownerData.Treasures[tostring(ped)]
	local def = id and Treasures.ById[id]
	if not def then
		return
	end
	if not S.Plot.FreePedestal(thief) then
		Net.Notify(thief, "📦 Ta base est pleine ! Vends un trésor avant de voler.", "bad")
		return
	end
	local char = thief.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	-- Anti-triche : il faut être DANS la salle forte (pas derrière un mur).
	if not S.Plot.IsInVault(plot, root.Position) then
		return
	end

	-- Le trésor flotte au-dessus de la tête du voleur.
	local visual = Visuals.MakeTreasure(def)
	visual.Anchored = false
	visual.Massless = true
	visual.CFrame = root.CFrame * CFrame.new(0, 3.4 + def.size / 2, 0)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = visual
	weld.Parent = visual
	visual.Parent = char

	local info = {
		plot = plot,
		ped = ped,
		id = id,
		def = def,
		owner = owner,
		visual = visual,
		startedAt = os.clock(),
		diedConn = nil :: RBXScriptConnection?,
	}
	info.diedConn = humanoid.Died:Connect(function()
		StealService.Drop(thief)
	end)
	carrying[thief] = info
	stolenKeys[key(plot, ped)] = thief

	thief:SetAttribute("Carrying", def.name)
	StealService.RefreshSpeed(thief)
	S.Plot.RenderPedestal(plot, ped)

	Net.Notify(owner, "🚨 " .. thief.DisplayName .. " vole ton " .. def.name .. " !", "bad")
	Net.Notify(thief, "🏃 Ramène le " .. def.name .. " dans ta salle forte !", "info")
end

-- Le voleur lâche le trésor : il retourne chez son propriétaire.
-- reason : nil (normal), "silent", "ownerLeft", "timeout"
function StealService.Drop(thief: Player, reason: string?): boolean
	local info = carrying[thief]
	if not info then
		return false
	end
	clear(thief, info)
	S.Plot.RenderPedestal(info.plot, info.ped)

	if reason ~= "ownerLeft" and info.owner.Parent and info.plot.owner == info.owner then
		Net.Notify(info.owner, "🛡️ Ton " .. info.def.name .. " est revenu dans ta base !", "good")
	end
	if thief.Parent and reason ~= "silent" then
		local text = "💥 Tu as lâché le " .. info.def.name .. " !"
		if reason == "ownerLeft" then
			text = "👋 Le propriétaire est parti, le " .. info.def.name .. " a disparu."
		elseif reason == "timeout" then
			text = "⌛ Trop lent ! Le " .. info.def.name .. " est retourné chez son propriétaire."
		end
		Net.Notify(thief, text, "bad")
	end
	return true
end

local function complete(thief: Player, info)
	local owner = info.owner
	local ownerData = S.Data.Get(owner)
	local thiefData = S.Data.Get(thief)
	local free = S.Plot.FreePedestal(thief)
	local pedKey = tostring(info.ped)
	if not ownerData or not thiefData or not free or ownerData.Treasures[pedKey] ~= info.id then
		StealService.Drop(thief)
		return
	end

	clear(thief, info)
	ownerData.Treasures[pedKey] = nil
	thiefData.Treasures[tostring(free)] = info.id
	S.Data.AddSteal(thief)

	S.Plot.RenderPedestal(info.plot, info.ped)
	S.Plot.RenderPedestal(S.Plot.GetPlot(thief), free)
	S.Plot.UpdateIncome(owner)
	S.Plot.UpdateIncome(thief)

	Net.Notify(thief, "🎉 Vol réussi : " .. info.def.name .. " !", "epic")
	Net.Notify(owner, "😭 " .. thief.DisplayName .. " t'a volé ton " .. info.def.name .. " !", "bad")
	local rarity = Treasures.RarityById[info.def.rarity]
	if rarity.order >= 4 then
		Net.NotifyAll("💎 " .. thief.DisplayName .. " a volé un trésor " .. rarity.label .. " : " .. info.def.name .. " !", "epic")
	end
end

function StealService.OnPlayerRemoving(player: Player)
	StealService.Drop(player, "silent")
	for thief, info in carrying do
		if info.owner == player then
			StealService.Drop(thief, "ownerLeft")
		end
	end
	slowUntil[player] = nil
end

local function step()
	local now = os.clock()
	for thief, info in carrying do
		local char = thief.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then
			continue
		end
		if S.Plot.IsInVault(S.Plot.GetPlot(thief), root.Position) then
			complete(thief, info)
		elseif now - info.startedAt > Config.StealTimeout then
			StealService.Drop(thief, "timeout")
		end
	end
end

function StealService.Init(services)
	S = services
	task.spawn(function()
		while true do
			task.wait(0.1)
			local ok, err = pcall(step)
			if not ok then
				warn("[Steal] " .. tostring(err))
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		slowUntil[player] = nil
	end)
end

return StealService
