--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Participants = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Participants"))

local PlayerData = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function timeAttribute(player: Instance, name: string): number
	local value = player:GetAttribute(name)
	return if typeof(value) == "number" then value else 0
end

local function blobsValue(player: Instance): IntValue?
	local stats = player:FindFirstChild("leaderstats")
	local value = stats and stats:FindFirstChild("Blobs")
	if value and value:IsA("IntValue") then
		return value
	end
	return nil
end

local function setup(player: Instance)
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

function PlayerData.getBlobs(player: Instance): number
	local value = blobsValue(player)
	return if value then value.Value else 0
end

function PlayerData.addBlobs(player: Instance, amount: number)
	local value = blobsValue(player)
	if value then
		value.Value = math.max(0, value.Value + amount)
	end
end

local function humanoidOf(player: Instance): Humanoid?
	local character = Participants.character(player)
	return character and character:FindFirstChildOfClass("Humanoid")
end

function PlayerData.isStunned(player: Instance): boolean
	return now() < timeAttribute(player, "StunnedUntil")
end

function PlayerData.isImmune(player: Instance): boolean
	return now() < timeAttribute(player, "ImmuneUntil")
end

function PlayerData.isInRound(player: Instance): boolean
	return player:GetAttribute("InRound") == true
end

function PlayerData.setInRound(player: Instance, inRound: boolean)
	player:SetAttribute("InRound", inRound)
end

function PlayerData.canBeBonked(player: Instance): boolean
	return PlayerData.isInRound(player) and not PlayerData.isStunned(player) and not PlayerData.isImmune(player)
end

function PlayerData.stun(player: Instance)
	local stunEnd = now() + Config.Bonk.StunTime
	player:SetAttribute("StunnedUntil", stunEnd)
	player:SetAttribute("ImmuneUntil", stunEnd + Config.Bonk.ImmunityAfterStun)
	player:SetAttribute("Stunned", true)
	player:SetAttribute("Immune", false)

	local humanoid = humanoidOf(player)
	if humanoid then
		humanoid.WalkSpeed = 0
		humanoid.AutoRotate = false
	end

	task.delay(Config.Bonk.StunTime, function()
		if player:GetAttribute("StunnedUntil") ~= stunEnd then
			return
		end
		player:SetAttribute("Stunned", false)
		player:SetAttribute("Immune", true)
		local h = humanoidOf(player)
		if h then
			h.WalkSpeed = Config.Player.WalkSpeed
			h.AutoRotate = true
		end
	end)

	task.delay(Config.Bonk.StunTime + Config.Bonk.ImmunityAfterStun, function()
		if player:GetAttribute("StunnedUntil") == stunEnd then
			player:SetAttribute("Immune", false)
		end
	end)
end

local function clearStun(player: Instance)
	player:SetAttribute("StunnedUntil", 0)
	player:SetAttribute("ImmuneUntil", 0)
	player:SetAttribute("Stunned", false)
	player:SetAttribute("Immune", false)
end

function PlayerData.reset(player: Instance)
	clearStun(player)
	local value = blobsValue(player)
	if value then
		value.Value = 0
	end
	local humanoid = humanoidOf(player)
	if humanoid then
		humanoid.WalkSpeed = Config.Player.WalkSpeed
		humanoid.AutoRotate = true
	end
end

local function watch(player: Instance)
	setup(player)
	clearStun(player)
	if player:GetAttribute("InRound") == nil then
		PlayerData.setInRound(player, false)
	end
	if player:IsA("Player") then
		player.CharacterAdded:Connect(function()
			clearStun(player)
		end)
	end
end

Participants.watch(watch)

return PlayerData
