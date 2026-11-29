-- La gifle : chaque joueur en a une. Elle repousse et fait lâcher les trésors volés.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(script.Parent.Net)

local SlapService = {}

local S
local lastSlap: { [Player]: number } = {}

local function slap(player: Player)
	local now = os.clock()
	if (lastSlap[player] or 0) + Config.SlapCooldown > now then
		return
	end
	lastSlap[player] = now

	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end

	local best: Player? = nil
	local bestDist = math.huge
	for _, other in Players:GetPlayers() do
		if other == player then
			continue
		end
		local otherChar = other.Character
		local otherRoot = otherChar and otherChar:FindFirstChild("HumanoidRootPart") :: BasePart?
		local otherHum = otherChar and otherChar:FindFirstChildOfClass("Humanoid")
		if not otherRoot or not otherHum or otherHum.Health <= 0 then
			continue
		end
		local offset = otherRoot.Position - root.Position
		local dist = offset.Magnitude
		local inFront = dist < 2 or root.CFrame.LookVector:Dot(offset.Unit) > 0.2
		if dist <= Config.SlapRange and inFront and dist < bestDist then
			best = other
			bestDist = dist
		end
	end
	if not best then
		return
	end

	local targetRoot = (best.Character :: Model):FindFirstChild("HumanoidRootPart") :: BasePart
	local flat = (targetRoot.Position - root.Position) * Vector3.new(1, 0, 1)
	local direction = if flat.Magnitude > 0.01 then flat.Unit else root.CFrame.LookVector
	Net.Effect(best, "fling", { velocity = direction * 55 + Vector3.new(0, 35, 0), time = 0.8 })
	if S.Steal.Drop(best) then
		Net.Notify(player, "👋 " .. best.DisplayName .. " a lâché le trésor !", "good")
	end
end

function SlapService.Give(player: Player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	local char = player.Character
	if not backpack then
		return
	end
	if backpack:FindFirstChild("Gifle") or (char and char:FindFirstChild("Gifle")) then
		return
	end
	local tool = Instance.new("Tool")
	tool.Name = "Gifle"
	tool.ToolTip = "Gifle les voleurs pour leur faire lâcher ton trésor !"
	tool.RequiresHandle = false
	tool.CanBeDropped = false
	tool.Activated:Connect(function()
		slap(player)
	end)
	tool.Parent = backpack
end

function SlapService.Init(services)
	S = services
	Players.PlayerRemoving:Connect(function(player)
		lastSlap[player] = nil
	end)
end

return SlapService
