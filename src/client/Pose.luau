--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Pose = {}

type Offset = {
	written: CFrame,
	offset: CFrame,
}

local swing = Config.Swing

local startedAt: { [Player]: number } = {}
local jointCache: { [Model]: { [string]: Instance } } = {}
local offsets: { [Instance]: Offset } = {}

local function smooth(x: number): number
	return x * x * (3 - 2 * x)
end

local function elapsed(player: Player, now: number): number?
	local started = startedAt[player]
	if not started then
		return nil
	end
	local t = now - started
	if t < 0 then
		return nil
	end
	if t >= swing.HopTime then
		startedAt[player] = nil
		return nil
	end
	return t
end

local function hopHeight(t: number): number
	return swing.HopHeight * math.sin(math.pi * t / swing.HopTime)
end

local function poseWeight(t: number): number
	local u = t / swing.HopTime
	local ramp = swing.PoseRamp
	return smooth(math.min(1, u / ramp)) * smooth(math.min(1, (1 - u) / ramp))
end

function Pose.play(player: Player, delay: number?)
	startedAt[player] = os.clock() + (delay or 0)
end

function Pose.lift(player: Player): number
	local t = elapsed(player, os.clock())
	return if t then hopHeight(t) else 0
end

local function findJoint(character: Model, name: string): Instance?
	local cache = jointCache[character]
	if not cache then
		cache = {}
		jointCache[character] = cache
	end
	local cached = cache[name]
	if cached and cached.Parent then
		return cached
	end
	for _, item in character:GetDescendants() do
		if item.Name == name and (item:IsA("Motor6D") or item:IsA("AnimationConstraint")) then
			cache[name] = item
			return item
		end
	end
	return nil
end

local function jointFrame(joint: Instance): CFrame?
	if joint:IsA("Motor6D") then
		local part0 = joint.Part0
		return if part0 then part0.CFrame * joint.C0 else nil
	elseif joint:IsA("AnimationConstraint") then
		local attachment0 = joint.Attachment0
		return if attachment0 then attachment0.WorldCFrame else nil
	end
	return nil
end

local function sameCFrame(a: CFrame, b: CFrame): boolean
	return (a.Position - b.Position).Magnitude < 1e-4
		and a.LookVector:Dot(b.LookVector) > 0.99999
		and a.UpVector:Dot(b.UpVector) > 0.99999
end

local function setOffset(joint: Instance, offset: CFrame?)
	local previous = offsets[joint]
	if not offset and not previous then
		return
	end
	local animated: any = joint
	local current: CFrame = animated.Transform
	local base = current
	if previous and sameCFrame(current, previous.written) then
		base = previous.offset:Inverse() * current
	end
	if offset then
		local written = offset * base
		animated.Transform = written
		offsets[joint] = { written = written, offset = offset }
	else
		if base ~= current then
			animated.Transform = base
		end
		offsets[joint] = nil
	end
end

local function apply(character: Model, t: number?)
	local lift = if t then hopHeight(t) else 0
	local root = findJoint(character, "Root") or findJoint(character, "RootJoint")
	if root then
		local frame = jointFrame(root)
		setOffset(root, if lift > 0 and frame then CFrame.new(frame:VectorToObjectSpace(Vector3.new(0, lift, 0))) else nil)
	end
	local weight = if t then poseWeight(t) else 0
	for name, degrees in swing.PoseDeg do
		local joint = findJoint(character, name)
		if joint then
			local angles = degrees * (math.pi / 180 * weight)
			setOffset(joint, if weight > 0 then CFrame.Angles(angles.X, angles.Y, angles.Z) else nil)
		end
	end
end

RunService.PreSimulation:Connect(function()
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character then
			apply(character, elapsed(player, now))
		end
	end
	for joint in offsets do
		if not joint.Parent then
			offsets[joint] = nil
		end
	end
	for character in jointCache do
		if not character.Parent then
			jointCache[character] = nil
		end
	end
end)

Players.PlayerRemoving:Connect(function(player: Player)
	startedAt[player] = nil
end)

return Pose
