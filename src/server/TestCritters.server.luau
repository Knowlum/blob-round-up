--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local critters = workspace:WaitForChild("Critters")

local function spawnAll()
	for i, position in Config.TestCritters.Positions do
		local critter = Instance.new("Part")
		critter.Name = "Critter" .. i
		critter.Shape = Enum.PartType.Ball
		critter.Size = Vector3.new(2, 2, 2)
		critter.Position = position
		critter.Anchored = true
		critter.CanCollide = false
		critter.Color = Color3.fromRGB(255, 170, 60)
		critter.Material = Enum.Material.SmoothPlastic
		critter.Parent = critters
	end
end

spawnAll()

critters.ChildRemoved:Connect(function()
	if #critters:GetChildren() == 0 then
		task.delay(Config.TestCritters.RespawnDelay, function()
			if #critters:GetChildren() == 0 then
				spawnAll()
			end
		end)
	end
end)
