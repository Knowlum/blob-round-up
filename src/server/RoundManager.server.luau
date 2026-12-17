--!strict
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Participants = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Participants"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local BlobAI = require(script.Parent:WaitForChild("BlobAI"))
local Doors = require(script.Parent:WaitForChild("Doors"))

local cfg = Config.Round
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local readyEvent = remotes:WaitForChild("Ready") :: RemoteEvent
local lobbyReadyEvent = remotes:WaitForChild("LobbyReady") :: RemoteEvent
local startEvent = remotes:WaitForChild("StartMatch") :: RemoteEvent
local resultsShownAt = math.huge
local ready = false
local starting = false

local control = Instance.new("Folder")
control.Name = "MatchControl"
local startSignal = Instance.new("BindableEvent")
startSignal.Name = "StartMatch"
startSignal.Parent = control
local lobbySignal = Instance.new("BindableEvent")
lobbySignal.Name = "BackToLobby"
lobbySignal.Parent = control
control.Parent = ServerStorage

local function backToLobby()
	if workspace:GetAttribute("RoundState") == "Results" and os.clock() >= resultsShownAt then
		ready = true
	end
end

local function startMatch()
	if workspace:GetAttribute("RoundState") == "Lobby" then
		starting = true
	end
end

readyEvent.OnServerEvent:Connect(backToLobby)
lobbySignal.Event:Connect(backToLobby)
startEvent.OnServerEvent:Connect(startMatch)
startSignal.Event:Connect(startMatch)

lobbyReadyEvent.OnServerEvent:Connect(function(player: Player, value: any)
	if workspace:GetAttribute("RoundState") == "Lobby" and typeof(value) == "boolean" then
		player:SetAttribute("LobbyReady", value)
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
	return #Participants.list() >= cfg.MinPlayers
end

local function roundPlayers(): { Instance }
	local list = {}
	for _, player in Participants.list() do
		if PlayerData.isInRound(player) then
			table.insert(list, player)
		end
	end
	return list
end

local function standings(): { { name: string, userId: number, score: number, place: number } }
	local list = {}
	for _, player in Participants.list() do
		local total = player:GetAttribute("MatchBlobs")
		if typeof(total) == "number" then
			table.insert(list, { name = Participants.displayName(player), userId = Participants.userId(player), score = total, place = 0 })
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

local function lobby()
	BlobAI.clear()
	for _, player in Participants.list() do
		player:SetAttribute("LobbyReady", false)
	end
	starting = false
	setState("Lobby")
	while not starting do
		task.wait(0.1)
	end
end

local function countdown(extra: number)
	local length = cfg.LobbyCountdown + extra
	BlobAI.clear()
	setState("Countdown")
	while true do
		while not enoughPlayers() do
			task.wait(0.5)
		end
		setState("Countdown", length)
		local endsAt = now() + length
		local ready = true
		while now() < endsAt do
			if not enoughPlayers() then
				ready = false
				setState("Countdown")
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
	for _, player in Participants.list() do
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
		task.wait(Config.Door.OpenTime)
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
	for _, player in Participants.list() do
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
	for _, player in Participants.list() do
		player:SetAttribute("MatchBlobs", nil)
	end
	workspace:SetAttribute("Round", 1)
	lobby()
	for round = 1, cfg.RoundsPerMatch do
		workspace:SetAttribute("Round", round)
		countdown(if round > 1 then cfg.BetweenRounds else 0)
		play()
		endRound()
	end
	results()
end

workspace:SetAttribute("Rounds", cfg.RoundsPerMatch)
while true do
	local ok, err = xpcall(match, debug.traceback)
	if not ok then
		warn("[RoundManager] match failed, back to lobby:\n" .. tostring(err))
		pcall(BlobAI.clear)
		pcall(Doors.close)
		for _, player in Participants.list() do
			pcall(PlayerData.setInRound, player, false)
		end
		ready = false
		resultsShownAt = math.huge
		task.wait(1)
	end
end
