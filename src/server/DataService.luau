-- Chargement / sauvegarde des données joueurs + leaderstats.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local DataService = {}

type Profile = { data: any, canSave: boolean, stats: { Cash: IntValue, Steals: IntValue } }
local profiles: { [Player]: Profile } = {}

local store: DataStore? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.DataStoreName)
	end)
	if ok then
		store = result
	else
		warn("[Data] DataStore indisponible :", result)
	end
end

local function keyFor(player: Player): string
	return "player_" .. player.UserId
end

local function defaultData()
	return {
		Cash = Config.StartingCash,
		Steals = 0,
		Treasures = { ["1"] = Config.StarterTreasure },
		Traps = {},
		PurchaseIds = {},
	}
end

local function reconcile(data: any)
	if type(data) ~= "table" then
		return defaultData()
	end
	if type(data.Cash) ~= "number" then
		data.Cash = Config.StartingCash
	end
	if type(data.Steals) ~= "number" then
		data.Steals = 0
	end
	if type(data.Treasures) ~= "table" then
		data.Treasures = {}
	end
	if type(data.Traps) ~= "table" then
		data.Traps = {}
	end
	if type(data.PurchaseIds) ~= "table" then
		data.PurchaseIds = {}
	end
	return data
end

-- Renvoie (data, canSave). Si le chargement échoue, on joue avec des données
-- neuves mais on NE sauvegarde PAS, pour ne pas écraser la vraie progression.
function DataService.Load(player: Player)
	local data = nil
	local canSave = false
	if store then
		for attempt = 1, 3 do
			local ok, result = pcall(function()
				return (store :: DataStore):GetAsync(keyFor(player))
			end)
			if ok then
				data = result
				canSave = true
				break
			end
			warn("[Data] Échec de chargement (essai " .. attempt .. ") :", result)
			if attempt < 3 then
				task.wait(attempt)
			end
		end
	end
	data = reconcile(data)

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local cash = Instance.new("IntValue")
	cash.Name = "Argent"
	cash.Value = data.Cash
	cash.Parent = leaderstats
	local steals = Instance.new("IntValue")
	steals.Name = "Vols"
	steals.Value = data.Steals
	steals.Parent = leaderstats
	leaderstats.Parent = player

	profiles[player] = { data = data, canSave = canSave, stats = { Cash = cash, Steals = steals } }
	return data, canSave
end

function DataService.Get(player: Player)
	local profile = profiles[player]
	return profile and profile.data
end

function DataService.AddCash(player: Player, amount: number)
	local profile = profiles[player]
	if not profile then
		return
	end
	profile.data.Cash = math.max(0, math.floor(profile.data.Cash + amount))
	profile.stats.Cash.Value = profile.data.Cash
end

-- Dépense si possible. Renvoie true si l'achat est passé.
function DataService.TrySpend(player: Player, amount: number): boolean
	local profile = profiles[player]
	if not profile or profile.data.Cash < amount then
		return false
	end
	DataService.AddCash(player, -amount)
	return true
end

function DataService.AddSteal(player: Player)
	local profile = profiles[player]
	if not profile then
		return
	end
	profile.data.Steals += 1
	profile.stats.Steals.Value = profile.data.Steals
end

function DataService.Save(player: Player)
	local profile = profiles[player]
	if not profile or not profile.canSave or not store then
		return
	end
	local data = profile.data
	for attempt = 1, 3 do
		local ok, err = pcall(function()
			(store :: DataStore):UpdateAsync(keyFor(player), function()
				return data
			end)
		end)
		if ok then
			return
		end
		warn("[Data] Échec de sauvegarde (essai " .. attempt .. ") :", err)
		if attempt < 3 then
			task.wait(attempt)
		end
	end
end

function DataService.Release(player: Player)
	DataService.Save(player)
	profiles[player] = nil
end

function DataService.SaveAll()
	local pending = 0
	for player in profiles do
		pending += 1
		task.spawn(function()
			DataService.Save(player)
			pending -= 1
		end)
	end
	local started = os.clock()
	while pending > 0 and os.clock() - started < 25 do
		task.wait(0.2)
	end
end

return DataService
