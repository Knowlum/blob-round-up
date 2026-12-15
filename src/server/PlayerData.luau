--!strict
local Players = game:GetService("Players")

local PlayerData = {}

local function crittersValue(player: Player): IntValue?
	local stats = player:FindFirstChild("leaderstats")
	local value = stats and stats:FindFirstChild("Critters")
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
	local critters = Instance.new("IntValue")
	critters.Name = "Critters"
	critters.Value = 0
	critters.Parent = stats
	stats.Parent = player
end

function PlayerData.getCritters(player: Player): number
	local value = crittersValue(player)
	return if value then value.Value else 0
end

function PlayerData.addCritters(player: Player, amount: number)
	local value = crittersValue(player)
	if value then
		value.Value = math.max(0, value.Value + amount)
	end
end

Players.PlayerAdded:Connect(setup)
for _, player in Players:GetPlayers() do
	setup(player)
end

return PlayerData
