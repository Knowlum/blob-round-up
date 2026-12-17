--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Participants = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Participants"))
local Spoon = require(script.Parent:WaitForChild("Spoon"))
local SwingArea = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SwingArea"))

local player = Players.LocalPlayer

local playContext = Instance.new("InputContext")
playContext.Name = "PlayContext"
playContext.Priority = 2000
playContext.Sink = true

local moveAction = Instance.new("InputAction")
moveAction.Name = "Move"
moveAction.Type = Enum.InputActionType.Direction2D
moveAction.Parent = playContext

for i, keys in Config.Input.MoveKeys do
	local binding = Instance.new("InputBinding")
	binding.Name = "Keyboard" .. i
	binding.Up = keys.Up
	binding.Down = keys.Down
	binding.Left = keys.Left
	binding.Right = keys.Right
	binding.Parent = moveAction
end

local swingAction = Instance.new("InputAction")
swingAction.Name = "Swing"
swingAction.Type = Enum.InputActionType.Bool
swingAction.Parent = playContext

for _, key in Config.Input.SwingKeys do
	local binding = Instance.new("InputBinding")
	binding.Name = key.Name
	binding.KeyCode = key
	binding.Parent = swingAction
end

local swingGui = Instance.new("ScreenGui")
swingGui.Name = "SwingGui"
swingGui.ResetOnSpawn = false

local swingButton = Instance.new("TextButton")
swingButton.Name = "SwingButton"
swingButton.AnchorPoint = Vector2.new(1, 1)
swingButton.Position = UDim2.new(1, -40, 1, -40)
swingButton.Size = UDim2.fromOffset(120, 120)
swingButton.Text = "SWING"
swingButton.TextScaled = true
swingButton.Font = Enum.Font.FredokaOne
swingButton.TextColor3 = Color3.new(1, 1, 1)
swingButton.BackgroundColor3 = Color3.fromRGB(255, 140, 40)
swingButton.BackgroundTransparency = 0.15
swingButton.AutoButtonColor = true
swingButton.Parent = swingGui

local swingButtonCorner = Instance.new("UICorner")
swingButtonCorner.CornerRadius = UDim.new(0.5, 0)
swingButtonCorner.Parent = swingButton

local touchBinding = Instance.new("InputBinding")
touchBinding.Name = "Touch"
touchBinding.UIButton = swingButton
touchBinding.Parent = swingAction

local function updateSwingButton()
	swingGui.Enabled = UserInputService.PreferredInput == Enum.PreferredInput.Touch
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateSwingButton)
updateSwingButton()
swingGui.Parent = player:WaitForChild("PlayerGui")

local swingEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Swing") :: RemoteEvent
local lastSwing = -math.huge

local function canSwing(): boolean
	return workspace:GetAttribute("RoundState") == "Play"
		and player:GetAttribute("InRound") == true
		and player:GetAttribute("Stunned") ~= true
end

local blobs = workspace:WaitForChild("Blobs")

local function bonkable(subject: Instance): boolean
	return subject:GetAttribute("InRound") == true
		and subject:GetAttribute("Stunned") ~= true
		and subject:GetAttribute("Immune") ~= true
end

local function predictMode(): string
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return "Catch"
	end
	local origin = root.CFrame
	for _, blob in blobs:GetChildren() do
		if blob:IsA("BasePart") and SwingArea.contains(origin, blob.Position, Config.Blob.Radius) then
			return "Catch"
		end
	end
	local candidates: { { subject: Instance, model: Instance? } } = {}
	for _, other in Participants.list() do
		if other ~= player then
			table.insert(candidates, { subject = other, model = Participants.character(other) })
		end
	end
	for _, candidate in candidates do
		local model = candidate.model
		local otherRoot = model and model:FindFirstChild("HumanoidRootPart")
		if otherRoot and otherRoot:IsA("BasePart") and bonkable(candidate.subject) then
			if SwingArea.contains(origin, otherRoot.Position, Config.Swing.BonkGuessMargin, Config.Swing.BonkReach) then
				return "Bonk"
			end
		end
	end
	return "Catch"
end

local buffered = false

local function swing(now: number)
	lastSwing = now
	local mode = predictMode()
	Spoon.play(player, mode)
	swingEvent:FireServer(mode)
end

swingAction.Pressed:Connect(function()
	local now = os.clock()
	if not canSwing() then
		return
	end
	local wait = Config.Swing.Cooldown - (now - lastSwing)
	if wait <= 0 then
		buffered = false
		swing(now)
	elseif wait <= Config.Swing.BufferTime then
		buffered = true
	end
end)

RunService.PreRender:Connect(function()
	if not buffered then
		return
	end
	if not canSwing() then
		buffered = false
		return
	end
	local now = os.clock()
	if now - lastSwing >= Config.Swing.Cooldown then
		buffered = false
		swing(now)
	end
end)

playContext.Parent = player:WaitForChild("PlayerScripts")

local humanoid: Humanoid? = nil

RunService:BindToRenderStep("KeyboardMove", Enum.RenderPriority.Input.Value + 1, function()
	if not humanoid then
		return
	end
	local state: Vector2 = moveAction:GetState()
	if state.Magnitude > 0 then
		humanoid:Move(Vector3.new(state.X, 0, -state.Y).Unit, false)
	end
end)

local function onCharacterAdded(character: Model)
	local h = character:WaitForChild("Humanoid") :: Humanoid
	humanoid = h
	if not Config.Player.JumpEnabled then
		h:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	end
end

player.CharacterAdded:Connect(onCharacterAdded)
if player.Character then
	onCharacterAdded(player.Character)
end
