--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local cfg = Config.Door
local pushedEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Pushed") :: RemoteEvent
local doorsFolder = workspace:WaitForChild("Arena"):WaitForChild("Doors")

type Zone = {
	center: Vector3,
	inward: Vector3,
	lateral: Vector3,
	halfWidth: number,
	depth: number,
}

local Doors = {}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function zoneOf(door: Instance): Zone?
	local postLeft = door:FindFirstChild("PostLeft")
	local postRight = door:FindFirstChild("PostRight")
	local plateLeft = door:FindFirstChild("PanelLeft")
	local plateRight = door:FindFirstChild("PanelRight")
	if not (postLeft and postRight and plateLeft and plateRight) then
		return nil
	end
	if not (postLeft:IsA("BasePart") and postRight:IsA("BasePart") and plateLeft:IsA("BasePart") and plateRight:IsA("BasePart")) then
		return nil
	end
	local center = flat((postLeft.Position + postRight.Position) / 2)
	local inward = -center.Unit
	return {
		center = center,
		inward = inward,
		lateral = Vector3.new(-inward.Z, 0, inward.X),
		halfWidth = (plateLeft.Size.X + plateRight.Size.X) / 2,
		depth = math.max(plateLeft.Size.X, plateRight.Size.X),
	}
end

local function inZone(zone: Zone, position: Vector3): boolean
	local offset = flat(position) - zone.center
	local depth = offset:Dot(zone.inward)
	local side = math.abs(offset:Dot(zone.lateral))
	return depth >= -cfg.ZoneMargin and depth <= zone.depth + cfg.ZoneMargin and side <= zone.halfWidth + cfg.ZoneMargin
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

local function push(player: Player, zone: Zone)
	pushedEvent:FireAllClients(player, zone.inward, zone.center)
	task.delay(cfg.PushTime, function()
		if player.Parent and PlayerData.isInRound(player) and not PlayerData.isStunned(player) and not PlayerData.isImmune(player) then
			PlayerData.stun(player)
		end
	end)
end

local function watch(zone: Zone, duration: number)
	local pushed: { [Player]: boolean } = {}
	local deadline = os.clock() + duration
	while os.clock() < deadline do
		for _, player in Players:GetPlayers() do
			if not pushed[player] and PlayerData.isInRound(player) then
				local root = rootOf(player)
				if root and inZone(zone, root.Position) then
					pushed[player] = true
					push(player, zone)
				end
			end
		end
		RunService.Heartbeat:Wait()
	end
end

local function move(open: boolean)
	for _, door in doorsFolder:GetChildren() do
		if (door:GetAttribute("Open") == true) ~= open then
			door:SetAttribute("Open", open)
			door:SetAttribute("MovedAt", workspace:GetServerTimeNow())
			local zone = zoneOf(door)
			if zone then
				task.spawn(watch, zone, if open then cfg.OpenTime else cfg.CloseTime)
			end
		end
	end
end

function Doors.open()
	move(true)
end

function Doors.close()
	move(false)
end

for _, door in doorsFolder:GetChildren() do
	door:SetAttribute("Open", false)
	door:SetAttribute("MovedAt", 0)
end

return Doors
