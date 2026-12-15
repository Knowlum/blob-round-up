--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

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
