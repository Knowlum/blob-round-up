--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local ui = Config.UI
local cfg = Config.Sounds
local Sounds = {}

local folder = Instance.new("Folder")
folder.Name = "GameSounds"
folder.Parent = SoundService

local output = Instance.new("AudioDeviceOutput")
output.Name = "Output"
output.Parent = folder

local function wired(name: string, asset: string, volume: number): AudioPlayer
	local player = Instance.new("AudioPlayer")
	player.Name = name
	player.Asset = asset
	player.Volume = volume
	player.Parent = folder
	local wire = Instance.new("Wire")
	wire.Name = "Wire"
	wire.SourceInstance = player
	wire.TargetInstance = output
	wire.Parent = player
	return player
end

local function playWhenReady(player: AudioPlayer, startAt: number?)
	if player.IsReady then
		player.TimePosition = startAt or 0
		player:Play()
		return
	end
	task.spawn(function()
		local deadline = os.clock() + ui.SoundLoadWait
		while not player.IsReady and os.clock() < deadline and player.Parent do
			task.wait(0.05)
		end
		if player.IsReady and player.Parent then
			player.TimePosition = startAt or 0
			player:Play()
		end
	end)
end

local click = wired("Click", ui.ClickSound, ui.ClickVolume)
local open = wired("Open", ui.OpenSound, ui.OpenVolume)
wired("StunPreload", cfg.Stun, 0)
wired("SpoonSwingPreload", cfg.SpoonSwing, 0)
wired("CatchPreload", cfg.Catch, 0)
wired("ImmunityEndsPreload", cfg.ImmunityEnds, 0)
wired("BonkMissPreload", cfg.BonkMiss, 0)
wired("BlobDroppedPreload", cfg.BlobDropped, 0)
wired("LetterPopPreload", cfg.LetterPop, 0)
wired("MalletWindupPreload", cfg.MalletWindup, 0)
wired("RoundEndPreload", cfg.RoundEnd, 0)
wired("BlobsReleasedPreload", cfg.BlobsReleased, 0)
wired("FootstepPreload", cfg.Footstep, 0)
wired("BonkHitPreload", cfg.BonkHit, 0)

function Sounds.click()
	playWhenReady(click)
end

function Sounds.open()
	playWhenReady(open)
end

local hover = wired("Hover", ui.HoverSound, ui.HoverVolume)

function Sounds.hoverOn(button: GuiButton)
	local function play()
		if button.Active and button.Visible then
			playWhenReady(hover)
		end
	end
	button.MouseEnter:Connect(play)
	button.SelectionGained:Connect(play)
end

local rng = Random.new()

local function scaleFor(subject: Instance): number
	return if subject == Players.LocalPlayer then 1 else cfg.OthersScale
end

local function oneShot(name: string, asset: string, volume: number, pitched: boolean, basePitch: number?, variation: number?, startAt: number?)
	local player = wired(name, asset, volume)
	if pitched then
		local spread = variation or cfg.PitchVariation
		player.PlaybackSpeed = (basePitch or 1) + rng:NextNumber(-spread, spread)
	end
	player.Ended:Connect(function()
		player:Destroy()
	end)
	playWhenReady(player, startAt)
	task.delay(ui.SoundLoadWait + 5, function()
		if player.Parent and not player.IsPlaying then
			player:Destroy()
		end
	end)
end

local function windup(subject: Instance)
	local player = Instance.new("AudioPlayer")
	player.Name = "MalletWindup"
	player.Asset = cfg.MalletWindup
	player.Volume = cfg.MalletWindupVolume * scaleFor(subject)
	player.Parent = folder
	local boost = Instance.new("AudioFader")
	boost.Name = "Boost"
	boost.Volume = cfg.MalletWindupBoost
	boost.Parent = player
	local toBoost = Instance.new("Wire")
	toBoost.SourceInstance = player
	toBoost.TargetInstance = boost
	toBoost.Parent = player
	local toOutput = Instance.new("Wire")
	toOutput.SourceInstance = boost
	toOutput.TargetInstance = output
	toOutput.Parent = player
	local speed = (cfg.MalletWindupTo - cfg.MalletWindupFrom) / cfg.MalletWindupLength
	player.PlaybackSpeed = math.min(20, speed * (1 + rng:NextNumber(-cfg.PitchVariation, cfg.PitchVariation)))
	playWhenReady(player, cfg.MalletWindupFrom)
	task.delay(cfg.MalletWindupLength + ui.SoundLoadWait, function()
		player:Destroy()
	end)
	task.spawn(function()
		while player.Parent and not player.IsPlaying do
			task.wait()
		end
		task.wait(cfg.MalletWindupLength)
		if player.Parent then
			player:Destroy()
		end
	end)
end

function Sounds.swing(subject: Instance, mode: string)
	local volume = cfg.SpoonSwingVolume * scaleFor(subject)
	if mode == "Bonk" then
		if cfg.MalletWindup ~= "" then
			windup(subject)
		end
		task.delay(Config.Overhead.WindUpTime, oneShot, "MalletSwing", cfg.SpoonSwing, volume, true)
	else
		oneShot("SpoonSwing", cfg.SpoonSwing, volume, true)
	end
end

function Sounds.footstep(subject: Instance)
	oneShot("Footstep", cfg.Footstep, cfg.FootstepVolume * scaleFor(subject), true, cfg.FootstepPitch, cfg.FootstepPitchVariation)
end

local scared = wired("BlobScared", cfg.BlobScared, cfg.BlobScaredVolume)

local scaredUntil = 0

function Sounds.blobScared()
	local now = os.clock()
	if now < scaredUntil or scared.IsPlaying or not scared.IsReady then
		return
	end
	local speed = 1 + rng:NextNumber(-cfg.PitchVariation, cfg.PitchVariation)
	scaredUntil = now + scared.TimeLength / speed
	scared.PlaybackSpeed = speed
	scared.TimePosition = 0
	scared:Play()
end

local countdown = wired("Countdown", cfg.Countdown, cfg.CountdownVolume)

function Sounds.countdown(secondsLeft: number)
	if countdown.IsPlaying or not countdown.IsReady then
		return
	end
	local start = cfg.CountdownLead - secondsLeft
	if start < 0 or start >= countdown.TimeLength then
		return
	end
	countdown.TimePosition = start
	countdown:Play()
end

local finalTick = wired("FinalTick", cfg.Countdown, cfg.FinalTickVolume)
finalTick.PlaybackSpeed = cfg.FinalTickPitch
local finalTickToken = 0

function Sounds.finalTick()
	if not finalTick.IsReady then
		return
	end
	finalTickToken += 1
	local token = finalTickToken
	finalTick.TimePosition = 0
	finalTick:Play()
	task.delay(cfg.FinalTickLength / cfg.FinalTickPitch, function()
		if token == finalTickToken then
			finalTick:Stop()
		end
	end)
end

function Sounds.stopCountdown()
	countdown:Stop()
end

function Sounds.letterPop()
	oneShot("LetterPop", cfg.LetterPop, cfg.LetterPopVolume, true, 1, cfg.LetterPopPitchVariation)
end

function Sounds.immunityEnds(subject: Instance)
	for i = 1, cfg.ImmunityEndsCount do
		task.delay((i - 1) * cfg.ImmunityEndsGap, oneShot, "ImmunityEnds", cfg.ImmunityEnds, cfg.ImmunityEndsVolume * scaleFor(subject), true)
	end
end

function Sounds.roundEnd()
	oneShot("RoundEnd", cfg.RoundEnd, cfg.RoundEndVolume, false)
end

local lastRelease = 0

function Sounds.blobsReleased()
	local now = os.clock()
	if now - lastRelease < 1 then
		return
	end
	lastRelease = now
	oneShot("BlobsReleased", cfg.BlobsReleased, cfg.BlobsReleasedVolume, false)
end

function Sounds.blobsDropped(count: number)
	for i = 1, count do
		task.delay((i - 1) * cfg.BlobDroppedGap, oneShot, "BlobDropped", cfg.BlobDropped, cfg.BlobDroppedVolume, true, 1, cfg.BlobDroppedPitchVariation)
	end
end

function Sounds.catch(subject: Instance)
	oneShot("Catch", cfg.Catch, cfg.CatchVolume * scaleFor(subject), true, 1, cfg.CatchPitchVariation)
end

function Sounds.bonkHit(swinger: Instance, target: Instance?)
	local scale = if swinger == Players.LocalPlayer or target == Players.LocalPlayer then 1 else cfg.OthersScale
	oneShot("BonkHit", cfg.BonkHit, cfg.BonkHitVolume * scale, true, nil, nil, cfg.BonkHitSkip)
end

function Sounds.bonkMiss(subject: Instance)
	oneShot("BonkMiss", cfg.BonkMiss, cfg.BonkMissVolume * scaleFor(subject), true)
end

local stuns: { [Instance]: AudioPlayer } = {}

function Sounds.stun(subject: Instance, on: boolean)
	local current = stuns[subject]
	if on then
		if current then
			return
		end
		local volume = cfg.StunVolume * scaleFor(subject)
		local player = wired("Stun", cfg.Stun, volume)
		stuns[subject] = player
		playWhenReady(player)
		player.Ended:Connect(function()
			if stuns[subject] == player then
				stuns[subject] = nil
			end
			player:Destroy()
		end)
	elseif current then
		stuns[subject] = nil
		local fade = TweenService:Create(current, TweenInfo.new(cfg.StunFade), { Volume = 0 })
		fade.Completed:Connect(function()
			current:Destroy()
		end)
		fade:Play()
	end
end

return Sounds
