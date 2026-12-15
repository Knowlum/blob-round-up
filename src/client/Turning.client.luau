--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local player = Players.LocalPlayer
local turnSpeed = math.rad(Config.Player.TurnSpeedDeg)
local targetYaw: number? = nil

local function yawOf(direction: Vector3): number
	return math.atan2(-direction.X, -direction.Z)
end

local function wrap(angle: number): number
	return (angle + math.pi) % (2 * math.pi) - math.pi
end

player.CharacterAdded:Connect(function()
	targetYaw = nil
end)

RunService.PreSimulation:Connect(function(dt: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") then
		return
	end
	if not humanoid.AutoRotate or humanoid.Health <= 0 or root.Anchored then
		targetYaw = nil
		return
	end
	local move = humanoid.MoveDirection
	local flat = Vector3.new(move.X, 0, move.Z)
	if flat.Magnitude > 0.1 then
		targetYaw = yawOf(flat)
	end
	local goal = targetYaw
	if not goal then
		return
	end
	local look = root.CFrame.LookVector
	local current = yawOf(Vector3.new(look.X, 0, look.Z))
	local difference = wrap(goal - current)
	if math.abs(difference) < math.rad(0.5) then
		if flat.Magnitude <= 0.1 then
			targetYaw = nil
		end
		return
	end
	local step = math.clamp(difference, -turnSpeed * dt, turnSpeed * dt)
	root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, current + step, 0)
end)
