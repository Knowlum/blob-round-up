--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Participants = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Participants"))

local cfg = Config.Spawn
local arena = workspace:WaitForChild("Arena")
local center = Config.Arena.Center

local floorParams = RaycastParams.new()
floorParams.FilterType = Enum.RaycastFilterType.Include
floorParams.FilterDescendantsInstances = { arena }

local propParams = OverlapParams.new()
propParams.FilterType = Enum.RaycastFilterType.Include
propParams.FilterDescendantsInstances = { workspace:WaitForChild("PropModels"), arena:WaitForChild("Walls") }

local SpawnRing = {}

local function isClear(point: Vector3): boolean
	local probe = point + Vector3.new(0, 3, 0)
	return #workspace:GetPartBoundsInRadius(probe, cfg.Clearance, propParams) == 0
end

local function ringPoint(radius: number, degrees: number): Vector3
	local a = math.rad(degrees)
	return center + Vector3.new(math.cos(a) * radius, 0, math.sin(a) * radius)
end

function SpawnRing.point(index: number): Vector3
	local count = Config.Player.MaxPlayers
	local base = cfg.FirstAngleDeg + (index - 1) % count * 360 / count
	for _, radius in cfg.Radii do
		for step = 0, cfg.SearchSteps do
			for _, sign in { 1, -1 } do
				local point = ringPoint(radius, base + sign * step * cfg.SearchStepDeg)
				if isClear(point) then
					return point
				end
				if step == 0 then
					break
				end
			end
		end
	end
	return ringPoint(cfg.Radii[1], base)
end

function SpawnRing.freePoint(subject: Instance): Vector3
	local count = Config.Player.MaxPlayers
	local others = {}
	for _, other in Participants.list() do
		local otherRoot = if other ~= subject then Participants.root(other) else nil
		if otherRoot then
			table.insert(others, Vector3.new(otherRoot.Position.X, 0, otherRoot.Position.Z))
		end
	end
	local fromBack = Participants.isBot(subject)
	for i = 1, count do
		local index = if fromBack then count - i + 1 else i
		local point = SpawnRing.point(index)
		local flatPoint = Vector3.new(point.X, 0, point.Z)
		local free = true
		for _, position in others do
			if (position - flatPoint).Magnitude < cfg.Clearance * 2 then
				free = false
				break
			end
		end
		if free then
			return point
		end
	end
	return SpawnRing.point(if fromBack then count else 1)
end

function SpawnRing.place(subject: Instance)
	local character = Participants.character(subject)
	local root = Participants.root(subject)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not root or not humanoid then
		return
	end
	local point = SpawnRing.freePoint(subject)
	local hit = workspace:Raycast(point + Vector3.new(0, 40, 0), Vector3.new(0, -80, 0), floorParams)
	local floorY = if hit then hit.Position.Y else center.Y
	local at = Vector3.new(point.X, floorY + humanoid.HipHeight + root.Size.Y / 2 + 0.2, point.Z)
	local rootToPivot = root.CFrame:ToObjectSpace(character:GetPivot())
	character:PivotTo(CFrame.lookAt(at, Vector3.new(center.X, at.Y, center.Z)) * rootToPivot)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
end

return SpawnRing
