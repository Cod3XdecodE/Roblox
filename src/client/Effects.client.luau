-- Effets physiques (éjections, chutes), flash d'écran, rotation des trésors
-- et affichage des bons ProximityPrompts (Voler pour les autres, Vendre pour soi).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")

local player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

-- Éjection : le personnage part en vrille pendant `time` secondes.
local function fling(velocity: Vector3, duration: number)
	local char = player.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	humanoid.PlatformStand = true
	root.AssemblyLinearVelocity = velocity
	root.AssemblyAngularVelocity = Vector3.new(math.random(-10, 10), math.random(-6, 6), math.random(-10, 10))
	task.delay(duration, function()
		if humanoid.Parent and humanoid.Health > 0 then
			humanoid.PlatformStand = false
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end)
end

local flashGui = Instance.new("ScreenGui")
flashGui.Name = "Flash"
flashGui.IgnoreGuiInset = true
flashGui.ResetOnSpawn = false
flashGui.DisplayOrder = 10
local flashFrame = Instance.new("Frame")
flashFrame.Size = UDim2.fromScale(1, 1)
flashFrame.BackgroundTransparency = 1
flashFrame.BorderSizePixel = 0
flashFrame.Parent = flashGui
flashGui.Parent = player:WaitForChild("PlayerGui")

local function flash(color: Color3)
	flashFrame.BackgroundColor3 = color
	flashFrame.BackgroundTransparency = 0.2
	TweenService:Create(flashFrame, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
end

Remotes:WaitForChild("Effect").OnClientEvent:Connect(function(kind, value)
	if kind == "fling" and type(value) == "table" then
		fling(value.velocity, value.time or 1)
	elseif kind == "flash" then
		flash(value)
	end
end)

-- Prompts : on cache "Voler" sur ses propres trésors et "Vendre" sur ceux des autres.
local function applyPrompt(prompt: ProximityPrompt)
	local owner = prompt:GetAttribute("OwnerUserId")
	local mode = prompt:GetAttribute("Mode")
	if owner == nil or mode == nil then
		return
	end
	local mine = owner == player.UserId
	local visible = (mode == "steal" and not mine) or (mode == "sell" and mine)
	if not visible and prompt.Enabled then
		prompt.Enabled = false
	end
end

local function watchPrompt(instance: Instance)
	if instance:IsA("ProximityPrompt") then
		applyPrompt(instance)
		instance:GetPropertyChangedSignal("Enabled"):Connect(function()
			applyPrompt(instance)
		end)
	end
end

for _, descendant in workspace:GetDescendants() do
	watchPrompt(descendant)
end
workspace.DescendantAdded:Connect(watchPrompt)

-- Les trésors posés sur les piédestaux tournent doucement.
RunService.RenderStepped:Connect(function(dt)
	local rotation = CFrame.Angles(0, dt * 1.2, 0)
	for _, part in CollectionService:GetTagged("Spin") do
		if part:IsA("BasePart") and part:IsDescendantOf(workspace) then
			part.CFrame *= rotation
		end
	end
end)
