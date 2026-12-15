--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local BlobAI = require(script.Parent:WaitForChild("BlobAI"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local swingEvent = remotes:WaitForChild("Swing") :: RemoteEvent
local resultEvent = remotes:WaitForChild("SwingResult") :: RemoteEvent
local blobs = workspace:WaitForChild("Blobs")

local minInterval = Config.Swing.Cooldown - Config.Swing.ServerCooldownGrace
local lastSwing: { [Player]: number } = {}

local function inSwing(root: BasePart, target: Vector3, margin: number): (boolean, number)
	local offset = target - root.Position
	local flat = Vector3.new(offset.X, 0, offset.Z)
	local look = root.CFrame.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	if flatLook.Magnitude < 0.01 then
		return false, flat.Magnitude
	end
	flatLook = flatLook.Unit
	local forward = flat:Dot(flatLook)
	local side = math.abs(flat:Dot(Vector3.new(-flatLook.Z, 0, flatLook.X)))
	local hit = forward >= -margin and forward <= Config.Swing.Reach + margin and side <= Config.Swing.Width / 2 + margin
	return hit, flat.Magnitude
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

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function findTarget(swinger: Player, root: BasePart): (Player?, BasePart?)
	local best: Player? = nil
	local bestRoot: BasePart? = nil
	local bestDistance = math.huge
	for _, other in Players:GetPlayers() do
		if other ~= swinger and PlayerData.canBeBonked(other) then
			local otherRoot = rootOf(other)
			if otherRoot then
				local hit, distance = inSwing(root, otherRoot.Position, 0)
				if hit and distance < bestDistance then
					best = other
					bestRoot = otherRoot
					bestDistance = distance
				end
			end
		end
	end
	return best, bestRoot
end

local function bonk(target: Player, targetRoot: BasePart)
	local dropped = math.min(Config.Bonk.BlobsDropped, PlayerData.getBlobs(target))
	PlayerData.addBlobs(target, -dropped)
	PlayerData.stun(target)
	for _ = 1, dropped do
		BlobAI.drop(targetRoot.Position)
	end
end

local function canSwing(player: Player): boolean
	return workspace:GetAttribute("RoundState") == "Play" and PlayerData.isInRound(player) and not PlayerData.isStunned(player)
end

local function resolve(player: Player): boolean
	local root = rootOf(player)
	if not root or not canSwing(player) then
		return true
	end

	local blob = findBlob(root)
	if blob then
		local position = blob.Position
		blob:Destroy()
		PlayerData.addBlobs(player, 1)
		resultEvent:FireAllClients(player, "Catch", position)
		return true
	end

	local target, targetRoot = findTarget(player, root)
	if target and targetRoot then
		bonk(target, targetRoot)
		resultEvent:FireAllClients(player, "Bonk", targetRoot.Position, target)
		return true
	end

	return false
end

swingEvent.OnServerEvent:Connect(function(player: Player)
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
	resultEvent:FireAllClients(player, "Start", root.Position)

	local deadline = now + Config.Swing.CheckTime
	while not resolve(player) do
		if os.clock() >= deadline then
			resultEvent:FireAllClients(player, "Miss", root.Position)
			return
		end
		RunService.Heartbeat:Wait()
	end
end)

Players.PlayerRemoving:Connect(function(player: Player)
	lastSwing[player] = nil
end)
