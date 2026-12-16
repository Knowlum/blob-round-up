--!strict
local CollectionService = game:GetService("CollectionService")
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
local overhead = Config.Overhead
local overheadJoints = { LeftShoulder = true, RightShoulder = true }
local stun = Config.Stun
local stunTime = Config.Bonk.StunTime
local managed: { [string]: boolean } = {}
for name in swing.PoseDeg do
	managed[name] = true
end
for name in stun.PoseDeg do
	managed[name] = true
end
for name in overhead.WindUpPoseDeg do
	managed[name] = true
end

local startedAt: { [Player]: number } = {}
local pressedAt: { [Player]: number } = {}
local modes: { [Player]: string } = {}
local jointCache: { [Model]: { [string]: Instance } } = {}
local offsets: { [Instance]: Offset } = {}

local function smooth(x: number): number
	return x * x * (3 - 2 * x)
end

local function snap(x: number): number
	return 1 - (1 - x) ^ 3
end

local function elapsed(player: Player, now: number): number?
	local started = startedAt[player]
	if not started then
		return nil
	end
	local t = now - started
	if t >= swing.HopTime then
		startedAt[player] = nil
		pressedAt[player] = nil
		modes[player] = nil
		return nil
	end
	local pressed = pressedAt[player]
	if t < 0 and not (modes[player] == "Bonk" and pressed and now >= pressed) then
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

function Pose.play(player: Player, delay: number?, mode: string?)
	local now = os.clock()
	startedAt[player] = now + (delay or 0)
	pressedAt[player] = now
	modes[player] = mode or "Catch"
end

local function windUpWeight(t: number): number
	if t <= 0 then
		return 1
	end
	return 1 - smooth(math.min(1, t / overhead.WindUpBlend))
end

local function liftAt(t: number?, mode: string?): number
	if not t then
		return 0
	end
	local hop = if t > 0 then hopHeight(t) else 0
	if mode == "Bonk" then
		return math.max(hop, overhead.WindUpLift * windUpWeight(t))
	end
	return hop
end

function Pose.lift(player: Player): number
	return liftAt(elapsed(player, os.clock()), modes[player])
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

local function overheadArm(t: number): Vector3
	local a = snap(math.clamp(t / swing.SweepTime, 0, 1))
	return overhead.ShoulderUp:Lerp(overhead.ShoulderFront, a)
end

local function stunProgress(subject: Instance): number?
	if subject:GetAttribute("Stunned") ~= true then
		return nil
	end
	local stunEnd = subject:GetAttribute("StunnedUntil")
	if typeof(stunEnd) ~= "number" then
		return nil
	end
	local u = 1 - (stunEnd - workspace:GetServerTimeNow()) / stunTime
	if u >= 1 then
		return nil
	end
	return math.max(0, u)
end

local function stunWeight(u: number): number
	return smooth(math.min(1, (1 - u) * stunTime / stun.RampOut))
end

local function spinProgress(u: number): number
	return 1 - (1 - u) * (1 - u)
end

local function swingTarget(name: string, t: number?, mode: string?): (Vector3?, number)
	if not t then
		return nil, 0
	end
	if mode == "Bonk" and overheadJoints[name] then
		local weight = if t <= 0 then 1 else smooth(math.min(1, (1 - t / swing.HopTime) / swing.PoseRamp))
		return overheadArm(t), weight
	end
	if mode == "Bonk" then
		local windUp = overhead.WindUpPoseDeg[name]
		local swung = if t > 0 then swing.PoseDeg[name] else nil
		local total = Vector3.zero
		if windUp then
			total += windUp * windUpWeight(t)
		end
		if swung then
			total += swung * poseWeight(t)
		end
		return if total.Magnitude > 0 then total else nil, 1
	end
	if t <= 0 then
		return nil, 0
	end
	return swing.PoseDeg[name], poseWeight(t)
end

local function apply(character: Model, t: number?, mode: string?, u: number?)
	local root = findJoint(character, "Root") or findJoint(character, "RootJoint")
	if root then
		local frame = jointFrame(root)
		local offset: CFrame? = nil
		if frame and u then
			local up = frame:VectorToObjectSpace(Vector3.yAxis)
			local spin = 2 * math.pi * stun.SpinTurns * spinProgress(u)
			offset = CFrame.fromAxisAngle(up, spin) * CFrame.Angles(math.rad(stun.LeanDeg) * stunWeight(u), 0, 0)
		elseif frame and t then
			local lift = liftAt(t, mode)
			if lift > 0 then
				offset = CFrame.new(frame:VectorToObjectSpace(Vector3.new(0, lift, 0)))
			end
		end
		setOffset(root, offset)
	end
	for name in managed do
		local joint = findJoint(character, name)
		if joint then
			local target: Vector3?
			local weight: number
			if u then
				target, weight = stun.PoseDeg[name], stunWeight(u)
			else
				target, weight = swingTarget(name, t, mode)
			end
			if target and weight > 0 then
				local angles = target * (math.pi / 180 * weight)
				setOffset(joint, CFrame.Angles(angles.X, angles.Y, angles.Z))
			else
				setOffset(joint, nil)
			end
		end
	end
end

RunService.PreSimulation:Connect(function()
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character then
			apply(character, elapsed(player, now), modes[player], stunProgress(player))
		end
	end
	for _, dummy in CollectionService:GetTagged("BonkDummy") do
		if dummy:IsA("Model") then
			apply(dummy, nil, nil, stunProgress(dummy))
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
	pressedAt[player] = nil
	modes[player] = nil
end)

return Pose
