--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local blobs = workspace:WaitForChild("Blobs")

local function spawnAll()
	for i, position in Config.TestBlobs.Positions do
		local blob = Instance.new("Part")
		blob.Name = "Blob" .. i
		blob.Shape = Enum.PartType.Ball
		blob.Size = Vector3.new(2, 2, 2)
		blob.Position = position
		blob.Anchored = true
		blob.CanCollide = false
		blob.Color = Color3.fromRGB(255, 170, 60)
		blob.Material = Enum.Material.SmoothPlastic
		blob.Parent = blobs
	end
end

spawnAll()

blobs.ChildRemoved:Connect(function()
	if #blobs:GetChildren() == 0 then
		task.delay(Config.TestBlobs.RespawnDelay, function()
			if #blobs:GetChildren() == 0 then
				spawnAll()
			end
		end)
	end
end)
