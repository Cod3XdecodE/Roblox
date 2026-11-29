-- Game Passes et Developer Products. Les ID se règlent dans Shared/Config.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Format = require(ReplicatedStorage.Shared.Format)
local Net = require(script.Parent.Net)

local Monetization = {}

local S

local function applyPass(player: Player, passId: number, announce: boolean)
	if passId == 0 then
		return
	end
	if passId == Config.GamePasses.VIP then
		player:SetAttribute("VIP", true)
		S.Plot.UpdateIncome(player)
		if announce then
			Net.Notify(player, "👑 VIP activé : argent x" .. Config.VipIncomeMultiplier .. " !", "epic")
		end
	elseif passId == Config.GamePasses.Speed then
		player:SetAttribute("SpeedPass", true)
		S.Steal.RefreshSpeed(player)
		if announce then
			Net.Notify(player, "⚡ Vitesse activée !", "epic")
		end
	end
end

function Monetization.SetupPlayer(player: Player)
	task.spawn(function()
		for _, passId in Config.GamePasses do
			if passId ~= 0 then
				local ok, owns = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
				end)
				if ok and owns and player.Parent then
					applyPass(player, passId, false)
				end
			end
		end
	end)
end

local function processReceipt(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local data = S.Data.Get(player)
	if not data then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if data.PurchaseIds[info.PurchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	for _, product in Config.CashProducts do
		if product.id ~= 0 and product.id == info.ProductId then
			local income = player:GetAttribute("Income") or 0
			local amount = math.max(product.minCash, income * product.seconds)
			S.Data.AddCash(player, amount)
			data.PurchaseIds[info.PurchaseId] = true
			S.Data.Save(player)
			Net.Notify(player, "💰 +" .. Format.Number(amount) .. " ! Merci pour ton achat !", "epic")
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function Monetization.Init(services)
	S = services
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if purchased then
			applyPass(player, passId, true)
		end
	end)
	MarketplaceService.ProcessReceipt = processReceipt
end

return Monetization
