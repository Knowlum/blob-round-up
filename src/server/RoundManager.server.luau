--!strict
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local BlobAI = require(script.Parent:WaitForChild("BlobAI"))

local cfg = Config.Round

local function now(): number
	return workspace:GetServerTimeNow()
end

local function setState(state: string, duration: number?)
	workspace:SetAttribute("RoundEndsAt", if duration then now() + duration else 0)
	workspace:SetAttribute("RoundState", state)
end

local function enoughPlayers(): boolean
	return #Players:GetPlayers() >= cfg.MinPlayers
end

local function roundPlayers(): { Player }
	local list = {}
	for _, player in Players:GetPlayers() do
		if PlayerData.isInRound(player) then
			table.insert(list, player)
		end
	end
	return list
end

local function placePlayers()
	local players = roundPlayers()
	for i, player in players do
		local character = player.Character
		if character then
			local angle = (i - 1) / #players * 2 * math.pi
			local at = Vector3.new(math.cos(angle), 0, math.sin(angle)) * cfg.StartRadius
			local position = at + Vector3.new(0, 3, 0)
			local facing = if at.Magnitude > 0.01 then position + at else position + Vector3.new(0, 0, -1)
			character:PivotTo(CFrame.lookAt(position, facing))
		end
	end
end

local function standings(): { { name: string, score: number, place: number } }
	local list = {}
	for _, player in roundPlayers() do
		table.insert(list, { name = player.DisplayName, score = PlayerData.getBlobs(player), place = 0 })
	end
	table.sort(list, function(a, b)
		if a.score ~= b.score then
			return a.score > b.score
		end
		return a.name < b.name
	end)
	for i, entry in list do
		if i > 1 and entry.score == list[i - 1].score then
			entry.place = list[i - 1].place
		else
			entry.place = i
		end
	end
	return list
end

local function lobby()
	BlobAI.clear()
	setState("Lobby")
	while true do
		while not enoughPlayers() do
			task.wait(0.5)
		end
		setState("Lobby", cfg.LobbyCountdown)
		local endsAt = now() + cfg.LobbyCountdown
		local ready = true
		while now() < endsAt do
			if not enoughPlayers() then
				ready = false
				setState("Lobby")
				break
			end
			task.wait(0.1)
		end
		if ready then
			return
		end
	end
end

local function play()
	for _, player in Players:GetPlayers() do
		PlayerData.reset(player)
		PlayerData.setInRound(player, true)
	end
	workspace:SetAttribute("Results", "")
	placePlayers()
	setState("Play", cfg.PlayTime)

	local endsAt = now() + cfg.PlayTime
	local releasing = true
	task.spawn(function()
		BlobAI.release(Config.Blob.CountPerRound)
		releasing = false
	end)

	while now() < endsAt do
		if not releasing and BlobAI.count() == 0 then
			break
		end
		if #roundPlayers() == 0 then
			break
		end
		task.wait(0.1)
	end
end

local function results()
	workspace:SetAttribute("Results", HttpService:JSONEncode(standings()))
	for _, player in Players:GetPlayers() do
		PlayerData.setInRound(player, false)
	end
	BlobAI.clear()
	setState("Results", cfg.ResultsTime)
	task.wait(cfg.ResultsTime)
end

while true do
	lobby()
	play()
	results()
end
