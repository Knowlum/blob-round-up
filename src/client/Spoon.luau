--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local Spoon = {}

type Visual = {
	model: Model,
	handle: Part,
	bowl: Part,
}

type Hop = {
	joint: Instance,
	written: CFrame,
	offset: Vector3,
}

local swing = Config.Swing
local look = Config.Spoon
local midSweep = swing.GrowTime + swing.SweepTime / 2
local swingLength = swing.GrowTime + swing.SweepTime + swing.ShrinkTime
local halfAngle = math.rad(swing.ConeHalfAngle)
local pitch = math.rad(look.PitchDeg)
local restTilt = CFrame.Angles(math.rad(look.RestTiltDeg), 0, 0)
local handleTurn = CFrame.Angles(0, math.rad(90), 0)

local folder = Instance.new("Folder")
folder.Name = "Spoons"
folder.Parent = workspace

local visuals: { [Player]: Visual } = {}
local startedAt: { [Player]: number } = {}
local rootJoints: { [Model]: Instance } = {}
local hops: { [Model]: Hop } = {}

local function spoonPart(name: string): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = Enum.Material.Metal
	part.Color = look.Color
	part.Reflectance = look.Reflectance
	return part
end

local function newVisual(player: Player): Visual
	local model = Instance.new("Model")
	model.Name = player.Name

	local handle = spoonPart("Handle")
	handle.Shape = Enum.PartType.Cylinder
	handle.Parent = model

	local bowl = spoonPart("Bowl")
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = bowl
	bowl.Parent = model

	model.Parent = folder
	return { model = model, handle = handle, bowl = bowl }
end

local function place(visual: Visual, grip: CFrame, scale: number)
	local handleLength = look.HandleLength * scale
	local thickness = look.HandleThickness * scale
	local bowlLength = look.BowlLength * scale
	visual.handle.Size = Vector3.new(handleLength, thickness, thickness)
	visual.handle.CFrame = grip * CFrame.new(0, 0, -handleLength / 2) * handleTurn
	visual.bowl.Size = Vector3.new(look.BowlWidth * scale, look.BowlThickness * scale, bowlLength)
	visual.bowl.CFrame = grip * CFrame.new(0, 0, -(handleLength + bowlLength * 0.45))
end

local function handGrip(character: Model): CFrame?
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	if hand and hand:IsA("BasePart") then
		return hand.CFrame * CFrame.new(0, -hand.Size.Y / 2, 0) * restTilt
	end
	return nil
end

local function smooth(x: number): number
	return x * x * (3 - 2 * x)
end

local function lerp(a: number, b: number, x: number): number
	return a + (b - a) * x
end

local function hopHeight(t: number): number
	local u = (t - (midSweep - swing.HopTime / 2)) / swing.HopTime
	if u <= 0 or u >= 1 then
		return 0
	end
	return swing.HopHeight * math.sin(math.pi * u)
end

local function arcGrip(root: BasePart, yaw: number, lift: number): CFrame
	local forward = root.CFrame.LookVector
	local flat = Vector3.new(forward.X, 0, forward.Z)
	if flat.Magnitude < 0.01 then
		flat = Vector3.new(0, 0, -1)
	end
	local base = CFrame.lookAt(root.Position, root.Position + flat.Unit)
	return base
		* CFrame.new(0, look.PivotHeight + lift, -look.PivotForward)
		* CFrame.Angles(0, yaw, 0)
		* CFrame.Angles(-pitch, 0, 0)
end

local function elapsed(player: Player, now: number): number?
	local started = startedAt[player]
	if not started then
		return nil
	end
	local t = now - started
	if t >= swingLength then
		return nil
	end
	return t
end

local function slowDown(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local normal = Config.Player.WalkSpeed
	local slowed = normal * swing.SlowFactor
	if math.abs(humanoid.WalkSpeed - normal) > 0.01 then
		return
	end
	humanoid.WalkSpeed = slowed
	task.delay(swing.SlowTime, function()
		if math.abs(humanoid.WalkSpeed - slowed) < 0.01 then
			humanoid.WalkSpeed = normal
		end
	end)
end

function Spoon.play(player: Player)
	startedAt[player] = os.clock()
	if player == Players.LocalPlayer then
		slowDown(player)
	end
end

function Spoon.midSweepDelay(player: Player): number
	local started = startedAt[player]
	if not started then
		return 0
	end
	return math.max(0, started + midSweep - os.clock())
end

local function update(player: Player, now: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local rest = character and handGrip(character)
	local visual = visuals[player]
	if not character or not root or not root:IsA("BasePart") or not rest then
		if visual then
			visual.model.Parent = nil
		end
		return
	end
	if not visual then
		visual = newVisual(player)
		visuals[player] = visual
	end
	visual.model.Parent = folder

	local t = elapsed(player, now)
	if not t then
		startedAt[player] = nil
		place(visual, rest, look.RestScale)
	else
		local lift = hopHeight(t)
		if t < swing.GrowTime then
			local a = smooth(t / swing.GrowTime)
			place(visual, rest:Lerp(arcGrip(root, -halfAngle, lift), a), lerp(look.RestScale, 1, a))
		elseif t < swing.GrowTime + swing.SweepTime then
			local a = smooth((t - swing.GrowTime) / swing.SweepTime)
			place(visual, arcGrip(root, lerp(-halfAngle, halfAngle, a), lift), 1)
		else
			local a = smooth((t - swing.GrowTime - swing.SweepTime) / swing.ShrinkTime)
			place(visual, arcGrip(root, halfAngle, lift):Lerp(rest, a), lerp(1, look.RestScale, a))
		end
	end

	local head = character:FindFirstChild("Head")
	local fade = if head and head:IsA("BasePart") then head.LocalTransparencyModifier else 0
	visual.handle.LocalTransparencyModifier = fade
	visual.bowl.LocalTransparencyModifier = fade
end

local function findRootJoint(character: Model): Instance?
	local cached = rootJoints[character]
	if cached and cached.Parent then
		return cached
	end
	for _, item in character:GetDescendants() do
		if (item.Name == "Root" or item.Name == "RootJoint") and (item:IsA("Motor6D") or item:IsA("AnimationConstraint")) then
			rootJoints[character] = item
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

local function applyHop(character: Model, lift: number)
	local previous = hops[character]
	if lift <= 0 and not previous then
		return
	end
	local joint = if previous then previous.joint else findRootJoint(character)
	if not joint then
		return
	end
	local animated: any = joint
	local current: CFrame = animated.Transform
	local base = current
	if previous and sameCFrame(current, previous.written) then
		base = CFrame.new(-previous.offset) * current
	end
	local frame = jointFrame(joint)
	if lift > 0 and frame then
		local offset = frame:VectorToObjectSpace(Vector3.new(0, lift, 0))
		local written = CFrame.new(offset) * base
		animated.Transform = written
		hops[character] = { joint = joint, written = written, offset = offset }
	else
		if base ~= current then
			animated.Transform = base
		end
		hops[character] = nil
	end
end

RunService.PreSimulation:Connect(function()
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character then
			local t = elapsed(player, now)
			applyHop(character, if t then hopHeight(t) else 0)
		end
	end
	for character in hops do
		if not character.Parent then
			hops[character] = nil
		end
	end
	for character in rootJoints do
		if not character.Parent then
			rootJoints[character] = nil
		end
	end
end)

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		update(player, now)
	end
end)

Players.PlayerRemoving:Connect(function(player: Player)
	local visual = visuals[player]
	if visual then
		visual.model:Destroy()
	end
	visuals[player] = nil
	startedAt[player] = nil
end)

return Spoon
