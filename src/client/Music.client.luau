--!strict
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local cfg = Config.Music

local folder = Instance.new("Folder")
folder.Name = "Music"
folder.Parent = SoundService

local output = Instance.new("AudioDeviceOutput")
output.Name = "Output"
output.Parent = folder

local function track(name: string, asset: string, looping: boolean): AudioPlayer
	local player = Instance.new("AudioPlayer")
	player.Name = name
	player.Asset = asset
	player.Looping = looping
	player.Volume = 0
	player.Parent = folder
	local wire = Instance.new("Wire")
	wire.Name = name .. "Wire"
	wire.SourceInstance = player
	wire.TargetInstance = output
	wire.Parent = folder
	return player
end

local gameplay: { AudioPlayer } = {}
for i, asset in cfg.Gameplay do
	table.insert(gameplay, track("Gameplay" .. i, asset, true))
end
local leaderboard = track("Leaderboard", cfg.Leaderboard, false)
local winner = track("Winner", cfg.Winner, false)
local resultsLoop = track("ResultsLoop", cfg.ResultsLoop, true)
local lobby = track("Lobby", cfg.Lobby, true)
local ambience = track("Ambience", cfg.Ambience, true)
ambience.Volume = cfg.AmbienceVolume
ambience:Play()

local fades: { [AudioPlayer]: Tween } = {}

local function fadeTo(player: AudioPlayer, volume: number, time: number, stopAfter: boolean)
	local previous = fades[player]
	if previous then
		previous:Cancel()
	end
	local tween = TweenService:Create(player, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Volume = volume })
	fades[player] = tween
	tween.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed and stopAfter and fades[player] == tween then
			player:Stop()
		end
	end)
	tween:Play()
end

local function start(player: AudioPlayer, volume: number)
	player.TimePosition = 0
	player.Volume = 0
	player:Play()
	fadeTo(player, volume, cfg.FadeIn, false)
end

local function fadeOut(player: AudioPlayer)
	if player.IsPlaying then
		fadeTo(player, 0, cfg.FadeOut, true)
	end
end

local function fadeOutGameplay()
	for _, player in gameplay do
		fadeOut(player)
	end
end

local function startGameplay()
	fadeOut(leaderboard)
	fadeOut(winner)
	fadeOut(resultsLoop)
	fadeOutGameplay()
	local round = workspace:GetAttribute("Round")
	local index = if typeof(round) == "number" then cfg.RoundTracks[round] else nil
	start(gameplay[index or 1] or gameplay[1], cfg.GameplayVolume)
end

local leaderboardToken = 0

local function localPlayerWon(): boolean
	local raw = workspace:GetAttribute("Results")
	if typeof(raw) ~= "string" or raw == "" then
		return false
	end
	local ok, list = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not ok or typeof(list) ~= "table" then
		return false
	end
	for _, entry in list do
		if typeof(entry) == "table" and entry.userId == Players.LocalPlayer.UserId then
			return entry.place == 1
		end
	end
	return false
end

local function onState()
	local state = workspace:GetAttribute("RoundState")
	leaderboardToken += 1
	if state == "Lobby" then
		if not lobby.IsPlaying then
			start(lobby, cfg.LobbyVolume)
		end
	else
		fadeOut(lobby)
	end
	if state == "Play" then
		startGameplay()
	elseif state == "Results" then
		fadeOutGameplay()
		local token = leaderboardToken
		task.delay(Config.RoundFX.ResultsDelay, function()
			if token == leaderboardToken and workspace:GetAttribute("RoundState") == "Results" then
				local fanfare = if localPlayerWon() then winner else leaderboard
				start(fanfare, if fanfare == winner then cfg.WinnerVolume else cfg.LeaderboardVolume)
				local ended
				ended = fanfare.Ended:Connect(function()
					ended:Disconnect()
					if token == leaderboardToken and workspace:GetAttribute("RoundState") == "Results" then
						start(resultsLoop, cfg.ResultsLoopVolume)
					end
				end)
			end
		end)
	else
		fadeOutGameplay()
		fadeOut(leaderboard)
		fadeOut(winner)
		fadeOut(resultsLoop)
	end
end

workspace:GetAttributeChangedSignal("RoundState"):Connect(onState)
onState()
