--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local SwingArea = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SwingArea"))
local Participants = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Participants"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local BlobAI = require(script.Parent:WaitForChild("BlobAI"))
local History = require(script.Parent:WaitForChild("History"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local resultEvent = remotes:WaitForChild("SwingResult") :: RemoteEvent
local blobs = workspace:WaitForChild("Blobs")

local minInterval = Config.Swing.Cooldown - Config.Swing.ServerCooldownGrace
local bonkLandTime = Config.Overhead.WindUpTime + Config.Swing.SweepTime
local lastSwing: { [Instance]: number } = {}
local events = Instance.new("BindableEvent")

local Swing = {}

Swing.Events = events.Event

local function broadcast(player: Instance, result: string, position: Vector3, extra: any?, dropped: number?)
	resultEvent:FireAllClients(player, result, position, extra, dropped)
	events:Fire(player, result, extra, dropped)
end

local function inSwing(root: BasePart, target: Vector3, margin: number, reach: number?): (boolean, number)
	return SwingArea.contains(root.CFrame, target, margin, reach)
end

local function findBlob(root: BasePart): BasePart?
	local best: BasePart? = nil
	local bestDistance = math.huge
	for _, blob in blobs:GetChildren() do
		if blob:IsA("BasePart") then
			local hit, distance = inSwing(root, blob.Position, Config.Blob.Radius)
			if hit and distance < bestDistance then
				best = blob
				bestDistance = distance
			end
		end
	end
	return best
end

local function blobInFront(root: BasePart): boolean
	for _, blob in blobs:GetChildren() do
		if blob:IsA("BasePart") and inSwing(root, blob.Position, 0) then
			return true
		end
	end
	return false
end

local rootOf = Participants.root

local function targets(swinger: Instance): { { subject: Instance, root: BasePart } }
	local list = {}
	for _, other in Participants.list() do
		local otherRoot = if other ~= swinger then rootOf(other) else nil
		if otherRoot then
			table.insert(list, { subject = other, root = otherRoot })
		end
	end
	return list
end

local function findTarget(swinger: Instance, root: BasePart): (Instance?, BasePart?)
	local best: Instance? = nil
	local bestRoot: BasePart? = nil
	local bestDistance = math.huge
	local rewind = History.rewindFor(swinger)
	local seenAt = os.clock() - rewind
	for _, candidate in targets(swinger) do
		if PlayerData.canBeBonked(candidate.subject) then
			local position = if rewind > 0 then History.positionAt(candidate.subject, seenAt) or candidate.root.Position else candidate.root.Position
			local hit, distance = inSwing(root, position, Config.Swing.BonkServerMargin, Config.Swing.BonkReach)
			if hit and distance < bestDistance then
				best = candidate.subject
				bestRoot = candidate.root
				bestDistance = distance
			end
		end
	end
	return best, bestRoot
end

local function bonk(target: Instance, targetRoot: BasePart): number
	local dropped = math.min(Config.Bonk.BlobsDropped, PlayerData.getBlobs(target))
	PlayerData.addBlobs(target, -dropped)
	PlayerData.stun(target)
	for _ = 1, dropped do
		BlobAI.drop(targetRoot.Position)
	end
	return dropped
end

local function canSwing(player: Instance): boolean
	return workspace:GetAttribute("RoundState") == "Play" and PlayerData.isInRound(player) and not PlayerData.isStunned(player)
end

local function tryCatch(player: Instance): boolean
	local root = rootOf(player)
	if not root or not canSwing(player) then
		return true
	end
	local blob = findBlob(root)
	if not blob then
		return false
	end
	local position = blob.Position
	blob:Destroy()
	PlayerData.addBlobs(player, 1)
	broadcast(player, "Catch", position)
	return true
end

local function tryBonk(player: Instance): boolean
	local root = rootOf(player)
	if not root or not canSwing(player) then
		return false
	end
	local target, targetRoot = findTarget(player, root)
	if not target or not targetRoot then
		return false
	end
	local dropped = bonk(target, targetRoot)
	broadcast(player, "Bonk", targetRoot.Position, target, dropped)
	return true
end

function Swing.request(player: Instance, mode: any)
	local now = os.clock()
	local last = lastSwing[player]
	if last and now - last < minInterval then
		return
	end
	if not canSwing(player) then
		return
	end
	local root = rootOf(player)
	if not root then
		return
	end
	lastSwing[player] = now
	local bonkSwing = mode == "Bonk"
	broadcast(player, "Start", root.Position, if bonkSwing then "Bonk" else "Catch")

	if bonkSwing then
		local blocked = blobInFront(root)
		local landsAt = now + bonkLandTime
		while os.clock() < landsAt do
			RunService.Heartbeat:Wait()
		end
		if blocked or not tryBonk(player) then
			broadcast(player, "Miss", root.Position, "Bonk")
		end
		return
	end

	local catchDeadline = now + Config.Swing.CheckTime
	while true do
		if tryCatch(player) then
			return
		end
		if os.clock() >= catchDeadline then
			break
		end
		RunService.Heartbeat:Wait()
	end
	broadcast(player, "Miss", root.Position)
end

function Swing.forget(player: Instance)
	lastSwing[player] = nil
end

return Swing
