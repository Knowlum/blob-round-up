--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local BlobAI = require(script.Parent:WaitForChild("BlobAI"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local swingEvent = remotes:WaitForChild("Swing") :: RemoteEvent
local resultEvent = remotes:WaitForChild("SwingResult") :: RemoteEvent
local blobs = workspace:WaitForChild("Blobs")

local minCos = math.cos(math.rad(Config.Swing.ConeHalfAngle))
local minInterval = Config.Swing.Cooldown - Config.Swing.ServerCooldownGrace
local lastSwing: { [Player]: number } = {}

local function inSwing(root: BasePart, target: Vector3): (boolean, number)
	local offset = target - root.Position
	local flat = Vector3.new(offset.X, 0, offset.Z)
	local distance = flat.Magnitude
	if distance > Config.Swing.Reach then
		return false, distance
	end
	if distance < 0.01 then
		return true, distance
	end
	local look = root.CFrame.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	if flatLook.Magnitude < 0.01 then
		return false, distance
	end
	return flat.Unit:Dot(flatLook.Unit) >= minCos, distance
end

local function findBlob(root: BasePart): BasePart?
	local best: BasePart? = nil
	local bestDistance = math.huge
	for _, blob in blobs:GetChildren() do
		if blob:IsA("BasePart") then
			local hit, distance = inSwing(root, blob.Position)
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
				local hit, distance = inSwing(root, otherRoot.Position)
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

swingEvent.OnServerEvent:Connect(function(player: Player)
	local now = os.clock()
	local last = lastSwing[player]
	if last and now - last < minInterval then
		return
	end

	if workspace:GetAttribute("RoundState") ~= "Play" or not PlayerData.isInRound(player) or PlayerData.isStunned(player) then
		return
	end
	local root = rootOf(player)
	if not root then
		return
	end
	lastSwing[player] = now

	local blob = findBlob(root)
	if blob then
		local position = blob.Position
		blob:Destroy()
		PlayerData.addBlobs(player, 1)
		resultEvent:FireAllClients(player, "Catch", position)
		return
	end

	local target, targetRoot = findTarget(player, root)
	if target and targetRoot then
		bonk(target, targetRoot)
		resultEvent:FireAllClients(player, "Bonk", targetRoot.Position, target)
		return
	end

	resultEvent:FireAllClients(player, "Miss", root.Position)
end)

Players.PlayerRemoving:Connect(function(player: Player)
	lastSwing[player] = nil
end)
