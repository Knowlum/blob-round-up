--!strict
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local BlobAI = require(script.Parent:WaitForChild("BlobAI"))
local Doors = require(script.Parent:WaitForChild("Doors"))

local cfg = Config.Round
local readyEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ready") :: RemoteEvent
local resultsShownAt = math.huge
local ready = false

readyEvent.OnServerEvent:Connect(function()
	if workspace:GetAttribute("RoundState") == "Results" and os.clock() >= resultsShownAt then
		ready = true
	end
end)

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

local function standings(): { { name: string, userId: number, score: number, place: number } }
	local list = {}
	for _, player in Players:GetPlayers() do
		local total = player:GetAttribute("MatchBlobs")
		if typeof(total) == "number" then
			table.insert(list, { name = player.DisplayName, userId = player.UserId, score = total, place = 0 })
		end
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

local function lobby(extra: number)
	local countdown = cfg.LobbyCountdown + extra
	BlobAI.clear()
	setState("Lobby")
	while true do
		while not enoughPlayers() do
			task.wait(0.5)
		end
		setState("Lobby", countdown)
		local endsAt = now() + countdown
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
		if player:GetAttribute("MatchBlobs") == nil then
			player:SetAttribute("MatchBlobs", 0)
		end
	end
	setState("Play", cfg.PlayTime)

	local endsAt = now() + cfg.PlayTime
	local releasing = true
	task.spawn(function()
		Doors.open()
		task.wait(Config.Door.MoveTime)
		BlobAI.release(Config.Blob.CountPerRound)
		releasing = false
		task.wait(Config.Door.HoldOpen)
		Doors.close()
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

local function endRound()
	for _, player in Players:GetPlayers() do
		if PlayerData.isInRound(player) then
			local total = player:GetAttribute("MatchBlobs")
			player:SetAttribute("MatchBlobs", (if typeof(total) == "number" then total else 0) + PlayerData.getBlobs(player))
		end
		PlayerData.setInRound(player, false)
	end
	BlobAI.clear()
	Doors.close()
end

local function results()
	workspace:SetAttribute("Results", HttpService:JSONEncode(standings()))
	ready = false
	resultsShownAt = os.clock() + Config.RoundFX.ResultsDelay
	setState("Results")
	while not ready do
		task.wait(0.1)
	end
	resultsShownAt = math.huge
end

local function match()
	workspace:SetAttribute("Results", "")
	for _, player in Players:GetPlayers() do
		player:SetAttribute("MatchBlobs", nil)
	end
	for round = 1, cfg.RoundsPerMatch do
		workspace:SetAttribute("Round", round)
		lobby(if round > 1 then cfg.BetweenRounds else 0)
		play()
		endRound()
	end
	results()
end

workspace:SetAttribute("Rounds", cfg.RoundsPerMatch)
while true do
	match()
end
