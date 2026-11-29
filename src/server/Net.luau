-- Crée les RemoteEvents et fournit des raccourcis pour parler aux clients.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = {}

local folder = ReplicatedStorage:FindFirstChild("Remotes")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "Remotes"
end

local function remote(name: string): RemoteEvent
	local existing = folder:FindFirstChild(name)
	if existing then
		return existing
	end
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = folder
	return event
end

Net.NotifyEvent = remote("Notify") -- serveur -> client : (texte, type)
Net.EffectEvent = remote("Effect") -- serveur -> client : (effet, valeur)
Net.BuyTrap = remote("BuyTrap") -- client -> serveur : (case, idPiège)
Net.SellTrap = remote("SellTrap") -- client -> serveur : (case)
Net.Lock = remote("Lock") -- client -> serveur

folder.Parent = ReplicatedStorage

-- kind : "good" | "bad" | "info" | "epic"
function Net.Notify(player: Player, text: string, kind: string?)
	if player.Parent then
		Net.NotifyEvent:FireClient(player, text, kind or "info")
	end
end

function Net.NotifyAll(text: string, kind: string?)
	Net.NotifyEvent:FireAllClients(text, kind or "info")
end

function Net.Effect(player: Player, kind: string, value: any)
	if player.Parent then
		Net.EffectEvent:FireClient(player, kind, value)
	end
end

return Net
