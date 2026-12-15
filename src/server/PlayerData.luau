--!strict
local Players = game:GetService("Players")

local PlayerData = {}

local function blobsValue(player: Player): IntValue?
	local stats = player:FindFirstChild("leaderstats")
	local value = stats and stats:FindFirstChild("Blobs")
	if value and value:IsA("IntValue") then
		return value
	end
	return nil
end

local function setup(player: Player)
	if player:FindFirstChild("leaderstats") then
		return
	end
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local blobs = Instance.new("IntValue")
	blobs.Name = "Blobs"
	blobs.Value = 0
	blobs.Parent = stats
	stats.Parent = player
end

function PlayerData.getBlobs(player: Player): number
	local value = blobsValue(player)
	return if value then value.Value else 0
end

function PlayerData.addBlobs(player: Player, amount: number)
	local value = blobsValue(player)
	if value then
		value.Value = math.max(0, value.Value + amount)
	end
end

Players.PlayerAdded:Connect(setup)
for _, player in Players:GetPlayers() do
	setup(player)
end

return PlayerData
