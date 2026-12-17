--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local SwingArea = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SwingArea"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local BlobAI = require(script.Parent:WaitForChild("BlobAI"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local swingEvent = remotes:WaitForChild("Swing") :: RemoteEvent
local resultEvent = remotes:WaitForChild("SwingResult") :: RemoteEvent
local blobs = workspace:WaitForChild("Blobs")

local minInterval = Config.Swing.Cooldown - Config.Swing.ServerCooldownGrace
local bonkLandTime = Config.Overhead.WindUpTime + Config.Swing.SweepTime
local lastSwing: { [Player]: number } = {}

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

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function targets(swinger: Player): { { subject: Instance, root: BasePart } }
	local list = {}
	for _, other in Players:GetPlayers() do
		local otherRoot = if other ~= swinger then rootOf(other) else nil
		if otherRoot then
			table.insert(list, { subject = other :: Instance, root = otherRoot })
		end
	end
	return list
end

local function findTarget(swinger: Player, root: BasePart): (Instance?, BasePart?)
	local best: Instance? = nil
	local bestRoot: BasePart? = nil
	local bestDistance = math.huge
	for _, candidate in targets(swinger) do
		if PlayerData.canBeBonked(candidate.subject) then
			local hit, distance = inSwing(root, candidate.root.Position, Config.Swing.BonkServerMargin, Config.Swing.BonkReach)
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

local function canSwing(player: Player): boolean
	return workspace:GetAttribute("RoundState") == "Play" and PlayerData.isInRound(player) and not PlayerData.isStunned(player)
end

local function tryCatch(player: Player): boolean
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
	resultEvent:FireAllClients(player, "Catch", position)
	return true
end

local function tryBonk(player: Player): boolean
	local root = rootOf(player)
	if not root or not canSwing(player) then
		return false
	end
	local target, targetRoot = findTarget(player, root)
	if not target or not targetRoot then
		return false
	end
	local dropped = bonk(target, targetRoot)
	resultEvent:FireAllClients(player, "Bonk", targetRoot.Position, target, dropped)
	return true
end

swingEvent.OnServerEvent:Connect(function(player: Player, mode: any)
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
	resultEvent:FireAllClients(player, "Start", root.Position, if bonkSwing then "Bonk" else "Catch")

	if bonkSwing then
		local blocked = blobInFront(root)
		local landsAt = now + bonkLandTime
		while os.clock() < landsAt do
			RunService.Heartbeat:Wait()
		end
		if blocked or not tryBonk(player) then
			resultEvent:FireAllClients(player, "Miss", root.Position, "Bonk")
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
	resultEvent:FireAllClients(player, "Miss", root.Position)
end)

Players.PlayerRemoving:Connect(function(player: Player)
	lastSwing[player] = nil
end)
