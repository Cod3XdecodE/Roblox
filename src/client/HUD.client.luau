-- Interface : argent, notifications, menu des pièges, verrou, boutique.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Traps = require(Shared:WaitForChild("Traps"))
local Format = require(Shared:WaitForChild("Format"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local FONT = Enum.Font.FredokaOne
local NOTIFY_COLORS = {
	good = Color3.fromRGB(110, 255, 130),
	bad = Color3.fromRGB(255, 110, 110),
	info = Color3.fromRGB(255, 255, 255),
	epic = Color3.fromRGB(255, 215, 80),
}

-- Petits constructeurs ------------------------------------------------------------

local function corner(parent: Instance, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 12)
	c.Parent = parent
end

local function stroke(parent: Instance, color: Color3?, thickness: number?)
	local s = Instance.new("UIStroke")
	s.Color = color or Color3.new(0, 0, 0)
	s.Thickness = thickness or 2
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
end

local function new(className: string, props: { [string]: any }): any
	local obj = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			(obj :: any)[key] = value
		end
	end
	obj.Parent = props.Parent
	return obj
end

local function textLabel(props: { [string]: any }): TextLabel
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = FONT
	props.TextScaled = true
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	local label = new("TextLabel", props)
	local s = Instance.new("UIStroke")
	s.Thickness = 1.5
	s.Parent = label
	return label
end

local function textButton(props: { [string]: any }): TextButton
	props.Font = FONT
	props.TextScaled = true
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	props.AutoButtonColor = true
	local button = new("TextButton", props)
	corner(button, 10)
	stroke(button, Color3.fromRGB(20, 20, 30), 2)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 5)
	padding.PaddingBottom = UDim.new(0, 5)
	padding.PaddingLeft = UDim.new(0, 6)
	padding.PaddingRight = UDim.new(0, 6)
	padding.Parent = button
	return button
end

local gui = new("ScreenGui", {
	Name = "HUD",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

-- Argent ------------------------------------------------------------------------------

local cashFrame = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 6),
	Size = UDim2.new(0, 250, 0, 56),
	BackgroundColor3 = Color3.fromRGB(25, 25, 35),
	BackgroundTransparency = 0.2,
	Parent = gui,
})
corner(cashFrame, 14)
stroke(cashFrame, Color3.fromRGB(255, 200, 60), 2)
local cashLabel = textLabel({
	Position = UDim2.new(0, 8, 0, 2),
	Size = UDim2.new(1, -16, 0.62, 0),
	Text = "💰 0",
	TextColor3 = Color3.fromRGB(255, 220, 90),
	Parent = cashFrame,
})
local incomeLabel = textLabel({
	Position = UDim2.new(0, 8, 0.62, 0),
	Size = UDim2.new(1, -16, 0.34, 0),
	Text = "+0/s",
	TextColor3 = Color3.fromRGB(130, 255, 130),
	Parent = cashFrame,
})

local cash = 0
local function refreshCash()
	cashLabel.Text = "💰 " .. Format.Number(cash)
	local income = player:GetAttribute("Income") or 0
	local vip = if player:GetAttribute("VIP") then "  👑" else ""
	incomeLabel.Text = "+" .. Format.Number(income) .. "/s" .. vip
end

-- Porte un trésor ------------------------------------------------------------------------

local carryBanner = textLabel({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 68),
	Size = UDim2.new(0, 440, 0, 36),
	BackgroundTransparency = 0.25,
	BackgroundColor3 = Color3.fromRGB(200, 60, 40),
	Visible = false,
	Parent = gui,
})
corner(carryBanner, 10)

local function refreshCarry()
	local carrying = player:GetAttribute("Carrying")
	carryBanner.Visible = carrying ~= nil
	if carrying then
		carryBanner.Text = "🏃 Ramène le " .. tostring(carrying) .. " dans ta salle forte !"
	end
end
player:GetAttributeChangedSignal("Carrying"):Connect(refreshCarry)

-- Notifications ------------------------------------------------------------------------------

local notifyFrame = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 110),
	Size = UDim2.new(0, 480, 0, 220),
	BackgroundTransparency = 1,
	Parent = gui,
})
new("UIListLayout", {
	Padding = UDim.new(0, 4),
	SortOrder = Enum.SortOrder.LayoutOrder,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	Parent = notifyFrame,
})
new("UISizeConstraint", { MaxSize = Vector2.new(480, 220), Parent = notifyFrame })

local notifyCount = 0
local function notify(text: string, kind: string?)
	notifyCount += 1
	local label = textLabel({
		LayoutOrder = notifyCount,
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundTransparency = 0.35,
		BackgroundColor3 = Color3.fromRGB(15, 15, 20),
		Text = text,
		TextColor3 = NOTIFY_COLORS[kind or "info"] or NOTIFY_COLORS.info,
		Parent = notifyFrame,
	})
	corner(label, 8)
	-- 5 messages maximum à l'écran
	local labels = {}
	for _, child in notifyFrame:GetChildren() do
		if child:IsA("TextLabel") then
			table.insert(labels, child)
		end
	end
	table.sort(labels, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for i = 1, #labels - 5 do
		labels[i]:Destroy()
	end
	task.delay(4, function()
		if label.Parent then
			local info = TweenInfo.new(0.5)
			TweenService:Create(label, info, { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
			local s = label:FindFirstChildOfClass("UIStroke")
			if s then
				TweenService:Create(s, info, { Transparency = 1 }):Play()
			end
			task.wait(0.5)
			label:Destroy()
		end
	end)
end
Remotes:WaitForChild("Notify").OnClientEvent:Connect(notify)

-- Boutons à gauche ---------------------------------------------------------------------------

local sideFrame = new("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 10, 0.5, 0),
	Size = UDim2.new(0, 150, 0, 184),
	BackgroundTransparency = 1,
	Parent = gui,
})
new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = sideFrame })

local trapsButton = textButton({
	LayoutOrder = 1,
	Size = UDim2.new(1, 0, 0, 52),
	Text = "🪤 Pièges",
	BackgroundColor3 = Color3.fromRGB(230, 120, 40),
	Parent = sideFrame,
})
local lockButton = textButton({
	LayoutOrder = 2,
	Size = UDim2.new(1, 0, 0, 52),
	Text = "🔒 Verrou",
	BackgroundColor3 = Color3.fromRGB(60, 170, 80),
	Parent = sideFrame,
})
local shopButton = textButton({
	LayoutOrder = 3,
	Size = UDim2.new(1, 0, 0, 52),
	Text = "⭐ Boutique",
	BackgroundColor3 = Color3.fromRGB(140, 80, 220),
	Parent = sideFrame,
})

lockButton.Activated:Connect(function()
	Remotes.Lock:FireServer()
end)

task.spawn(function()
	while true do
		local now = workspace:GetServerTimeNow()
		local lockedUntil = player:GetAttribute("LockedUntil") or 0
		local readyAt = player:GetAttribute("LockReadyAt") or 0
		if now < lockedUntil then
			lockButton.Text = "🔒 Actif " .. math.ceil(lockedUntil - now) .. "s"
			lockButton.BackgroundColor3 = Color3.fromRGB(200, 60, 60)
		elseif now < readyAt then
			lockButton.Text = "⏳ " .. math.ceil(readyAt - now) .. "s"
			lockButton.BackgroundColor3 = Color3.fromRGB(90, 90, 100)
		else
			lockButton.Text = "🔒 Verrou"
			lockButton.BackgroundColor3 = Color3.fromRGB(60, 170, 80)
		end
		task.wait(0.25)
	end
end)

-- Fenêtre générique --------------------------------------------------------------------------

local openPanel: Frame? = nil

local function makePanel(title: string)
	local panel = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.55),
		Size = UDim2.fromScale(0.82, 0.74),
		BackgroundColor3 = Color3.fromRGB(30, 30, 42),
		Visible = false,
		Parent = gui,
	})
	corner(panel, 16)
	stroke(panel, Color3.fromRGB(255, 255, 255), 2)
	new("UISizeConstraint", { MaxSize = Vector2.new(720, 440), Parent = panel })
	textLabel({
		Position = UDim2.new(0, 14, 0, 8),
		Size = UDim2.new(1, -80, 0, 38),
		Text = title,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = panel,
	})
	local close = textButton({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 8),
		Size = UDim2.new(0, 44, 0, 40),
		Text = "✕",
		BackgroundColor3 = Color3.fromRGB(200, 60, 60),
		Parent = panel,
	})
	close.Activated:Connect(function()
		panel.Visible = false
		openPanel = nil
	end)
	return panel
end

local function toggle(panel: Frame)
	if openPanel and openPanel ~= panel then
		openPanel.Visible = false
	end
	panel.Visible = not panel.Visible
	openPanel = if panel.Visible then panel else nil
end

local function scrollList(parent: Instance, position: UDim2, size: UDim2): ScrollingFrame
	local list = new("ScrollingFrame", {
		Position = position,
		Size = size,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = parent,
	})
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = list })
	return list
end

-- Menu des pièges ------------------------------------------------------------------------------

local trapPanel = makePanel("🪤 Tes pièges  (case 1 = entrée)")
local slotList = scrollList(trapPanel, UDim2.new(0, 12, 0, 54), UDim2.new(0.34, -18, 1, -66))
local trapList = scrollList(trapPanel, UDim2.new(0.34, 4, 0, 54), UDim2.new(0.66, -16, 1, -66))

local selectedSlot = 1
local slotButtons = {}
local trapRows = {}

local function myPlotModel(): Model?
	local index = player:GetAttribute("PlotIndex")
	local folder = workspace:FindFirstChild("Plots")
	if not index or not folder then
		return nil
	end
	return folder:FindFirstChild("Plot" .. index) :: Model?
end

local function trapInSlot(slot: number): string?
	local model = myPlotModel()
	return model and model:GetAttribute("Trap" .. slot)
end

local refreshTraps

for slot = 1, Config.TrapSlots do
	local button = textButton({
		LayoutOrder = slot,
		Size = UDim2.new(1, -8, 0, 42),
		Text = "Case " .. slot,
		BackgroundColor3 = Color3.fromRGB(60, 60, 80),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = slotList,
	})
	button.Activated:Connect(function()
		selectedSlot = slot
		refreshTraps()
	end)
	slotButtons[slot] = button
end

local sellTrapButton = textButton({
	LayoutOrder = 100,
	Size = UDim2.new(1, -8, 0, 40),
	Text = "🗑️ Vendre",
	BackgroundColor3 = Color3.fromRGB(170, 60, 60),
	Parent = slotList,
})
sellTrapButton.Activated:Connect(function()
	Remotes.SellTrap:FireServer(selectedSlot)
end)

for _, def in Traps.List do
	local row = new("Frame", {
		LayoutOrder = def.order,
		Size = UDim2.new(1, -10, 0, 72),
		BackgroundColor3 = Color3.fromRGB(45, 45, 62),
		Parent = trapList,
	})
	corner(row, 10)
	textLabel({
		Position = UDim2.new(0, 10, 0, 4),
		Size = UDim2.new(1, -140, 0, 30),
		Text = def.icon .. " " .. def.name,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})
	textLabel({
		Position = UDim2.new(0, 10, 0, 36),
		Size = UDim2.new(1, -140, 0, 30),
		Text = def.description,
		TextColor3 = Color3.fromRGB(200, 200, 215),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = row,
	})
	local buy = textButton({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.new(0, 118, 0, 48),
		Text = "💰 " .. Format.Number(def.price),
		BackgroundColor3 = Color3.fromRGB(60, 170, 80),
		Parent = row,
	})
	buy.Activated:Connect(function()
		Remotes.BuyTrap:FireServer(selectedSlot, def.id)
	end)
	trapRows[def.id] = buy
end

refreshTraps = function()
	for slot, button in slotButtons do
		local id = trapInSlot(slot)
		local def = id and Traps.ById[id]
		button.Text = (if slot == selectedSlot then "▶ " else "") .. slot .. " : " .. (if def then def.icon .. " " .. def.name else "vide")
		button.BackgroundColor3 = if slot == selectedSlot then Color3.fromRGB(230, 120, 40) else Color3.fromRGB(60, 60, 80)
	end
	local current = trapInSlot(selectedSlot)
	sellTrapButton.Visible = current ~= nil
	for id, buy in trapRows do
		local def = Traps.ById[id]
		if id == current then
			buy.Text = "✓ Installé"
			buy.BackgroundColor3 = Color3.fromRGB(90, 90, 100)
		else
			buy.Text = "💰 " .. Format.Number(def.price)
			buy.BackgroundColor3 = if cash >= def.price then Color3.fromRGB(60, 170, 80) else Color3.fromRGB(130, 70, 70)
		end
	end
end

trapsButton.Activated:Connect(function()
	refreshTraps()
	toggle(trapPanel)
end)

-- Boutique Robux ---------------------------------------------------------------------------------

local shopPanel = makePanel("⭐ Boutique")
local shopList = scrollList(shopPanel, UDim2.new(0, 12, 0, 54), UDim2.new(1, -24, 1, -66))

local function shopRow(order: number, title: string, description: string, id: number, isPass: boolean)
	local row = new("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, -10, 0, 72),
		BackgroundColor3 = Color3.fromRGB(45, 45, 62),
		Parent = shopList,
	})
	corner(row, 10)
	textLabel({
		Position = UDim2.new(0, 10, 0, 4),
		Size = UDim2.new(1, -150, 0, 30),
		Text = title,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})
	textLabel({
		Position = UDim2.new(0, 10, 0, 36),
		Size = UDim2.new(1, -150, 0, 28),
		Text = description,
		TextColor3 = Color3.fromRGB(200, 200, 215),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = row,
	})
	local available = id ~= 0
	local buy = textButton({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.new(0, 128, 0, 48),
		Text = if available then "Acheter" else "Bientôt",
		BackgroundColor3 = if available then Color3.fromRGB(0, 170, 90) else Color3.fromRGB(90, 90, 100),
		Parent = row,
	})
	buy.Activated:Connect(function()
		if not available then
			return
		end
		if isPass then
			MarketplaceService:PromptGamePassPurchase(player, id)
		else
			MarketplaceService:PromptProductPurchase(player, id)
		end
	end)
end

shopRow(1, "👑 VIP", "Tous tes revenus x" .. Config.VipIncomeMultiplier .. " pour toujours", Config.GamePasses.VIP, true)
shopRow(2, "⚡ Vitesse", "Cours plus vite pour voler et t'enfuir", Config.GamePasses.Speed, true)
for index, product in Config.CashProducts do
	local minutes = math.floor(product.seconds / 60)
	shopRow(10 + index, "💰 " .. product.name, minutes .. " min de revenus (min. " .. Format.Number(product.minCash) .. ")", product.id, false)
end

shopButton.Activated:Connect(function()
	toggle(shopPanel)
end)

-- Branchements ------------------------------------------------------------------------------------

task.spawn(function()
	local leaderstats = player:WaitForChild("leaderstats")
	local cashValue = leaderstats:WaitForChild("Argent") :: IntValue
	cash = cashValue.Value
	refreshCash()
	cashValue.Changed:Connect(function(value)
		cash = value
		refreshCash()
		if trapPanel.Visible then
			refreshTraps()
		end
	end)
end)
player:GetAttributeChangedSignal("Income"):Connect(refreshCash)
player:GetAttributeChangedSignal("VIP"):Connect(refreshCash)

local watchedPlot: Model? = nil
local function watchPlot()
	local model = myPlotModel()
	if model and model ~= watchedPlot then
		watchedPlot = model
		model.AttributeChanged:Connect(function()
			if trapPanel.Visible then
				refreshTraps()
			end
		end)
	end
end
player:GetAttributeChangedSignal("PlotIndex"):Connect(watchPlot)
watchPlot()
refreshCash()
refreshCarry()
