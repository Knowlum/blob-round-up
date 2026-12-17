--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Participants = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Participants"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local cfg = Config.Sounds
local travelled: { [Instance]: number } = {}

local function muteDefault(sound: Instance)
	if sound.Name == "Running" and sound:IsA("Sound") then
		sound.Volume = 0
		sound:GetPropertyChangedSignal("Volume"):Connect(function()
			if sound.Volume ~= 0 then
				sound.Volume = 0
			end
		end)
	end
end

local function watchCharacter(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root then
		return
	end
	root.ChildAdded:Connect(muteDefault)
	for _, child in root:GetChildren() do
		muteDefault(child)
	end
end

local function watchPlayer(player: Instance)
	if player:IsA("Player") then
		player.CharacterAdded:Connect(watchCharacter)
	end
	local character = Participants.character(player)
	if character then
		task.spawn(watchCharacter, character)
	end
end

Participants.watch(watchPlayer, function(player: Instance)
	travelled[player] = nil
end)

RunService.Heartbeat:Connect(function(dt: number)
	for _, player in Participants.list() do
		local character = Participants.character(player)
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not humanoid or not root or not root:IsA("BasePart") or humanoid.Health <= 0 then
			travelled[player] = nil
			continue
		end
		local velocity = root.AssemblyLinearVelocity
		local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
		if humanoid.FloorMaterial == Enum.Material.Air or speed < cfg.MinStepSpeed then
			travelled[player] = cfg.StepDistance * 0.5
			continue
		end
		local distance = (travelled[player] or 0) + speed * dt
		if distance >= cfg.StepDistance then
			distance -= cfg.StepDistance
			Sounds.footstep(player)
		end
		travelled[player] = distance
	end
end)
