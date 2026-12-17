--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Participants = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Participants"))
local SpawnRing = require(script.Parent:WaitForChild("SpawnRing"))

local spawnPad = workspace:WaitForChild("Arena"):WaitForChild("SpawnLocation") :: BasePart

local function rescue(character: Model, root: BasePart)
	local offset = Vector3.new(0, spawnPad.Size.Y / 2 + root.Size.Y / 2 + 3, 0)
	local at = spawnPad.Position + offset
	character:PivotTo(CFrame.lookAt(at, Vector3.new(Config.Arena.Center.X, at.Y, Config.Arena.Center.Z)))
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

local function onCharacterAdded(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.WalkSpeed = Config.Player.WalkSpeed
	humanoid.AutoRotate = true
	if not Config.Player.JumpEnabled then
		humanoid.UseJumpPower = true
		humanoid.JumpPower = 0
	end
end

local function placeOnRing(player: Player, character: Model)
	character:WaitForChild("HumanoidRootPart", 10)
	if not character.Parent then
		character.AncestryChanged:Wait()
	end
	RunService.Heartbeat:Wait()
	if player.Character == character then
		SpawnRing.place(player)
	end
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character: Model)
		onCharacterAdded(character)
		placeOnRing(player, character)
	end)
	if player.Character then
		onCharacterAdded(player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end

RunService.Heartbeat:Connect(function()
	for _, player in Participants.list() do
		local character = Participants.character(player)
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if character and root and root:IsA("BasePart") and root.Position.Y < Config.Player.RescueBelowY then
			rescue(character, root)
		end
	end
end)
