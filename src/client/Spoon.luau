--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Pose = require(script.Parent:WaitForChild("Pose"))

local Spoon = {}

type Visual = {
	model: Model,
	spoon: Model,
	handle: Part,
	bowl: Part,
	mace: Model,
	maceHandle: Part,
	maceHead: Part,
	spoonMesh: MeshPart?,
	maceMesh: MeshPart?,
	parts: { BasePart },
}

local swing = Config.Swing
local look = Config.Spoon
local startAngle = -math.rad(swing.SweepStartDeg)
local endAngle = math.rad(swing.SweepEndDeg)
local sweepStart = swing.WindUpTime
local sweepEnd = sweepStart + swing.SweepTime
local shrinkStart = sweepEnd + swing.HoldTime
local midSweep = sweepStart + swing.SweepTime * (1 - (1 - swing.SweepStartDeg / (swing.SweepStartDeg + swing.SweepEndDeg)) ^ (1 / 3))
local swingLength = shrinkStart + swing.ShrinkTime
local pitch = math.rad(look.PitchDeg)
local restTilt = CFrame.Angles(math.rad(look.RestTiltDeg), 0, 0)
local handleTurn = CFrame.Angles(0, math.rad(90), 0)

local folder = Instance.new("Folder")
folder.Name = "Spoons"
folder.Parent = workspace

local mace = Config.Mace
local overhead = Config.Overhead
local bonkSweepStart = overhead.WindUpTime
local bonkSweepEnd = bonkSweepStart + swing.SweepTime
local bonkShrinkStart = bonkSweepEnd + swing.HoldTime
local bonkLength = bonkShrinkStart + swing.ShrinkTime
local overheadStart = math.rad(overhead.StartPitchDeg)
local overheadEnd = math.rad(overhead.EndPitchDeg)

local toolModels = ReplicatedStorage:FindFirstChild("ToolModels")
local spoonTurn = CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, math.rad(-90), 0)
local maceTurn = CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, math.rad(90), 0)

local function template(name: string): MeshPart?
	local holder = toolModels and toolModels:FindFirstChild(name)
	local mesh = holder and holder:FindFirstChildWhichIsA("MeshPart", true)
	return mesh
end

local spoonTemplate = template("MP_Spoon")
local maceTemplate = template("MP_Mallet")

local visuals: { [Player]: Visual } = {}
local startedAt: { [Player]: number } = {}
local modes: { [Player]: string } = {}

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

local function macePart(name: string, color: Color3, shape: Enum.PartType): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color
	part.Shape = shape
	return part
end

local function newVisual(player: Player): Visual
	local model = Instance.new("Model")
	model.Name = player.Name

	local spoon = Instance.new("Model")
	spoon.Name = "Spoon"
	local handle = spoonPart("Handle")
	handle.Shape = Enum.PartType.Cylinder
	handle.Parent = spoon
	local bowl = spoonPart("Bowl")
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = bowl
	bowl.Parent = spoon
	spoon.Parent = model

	local maceModel = Instance.new("Model")
	maceModel.Name = "Mace"
	local maceHandle = macePart("Handle", mace.HandleColor, Enum.PartType.Cylinder)
	maceHandle.Parent = maceModel
	local maceHead = macePart("Head", mace.HeadColor, Enum.PartType.Cylinder)
	maceHead.Parent = maceModel
	local parts: { BasePart } = { handle, bowl, maceHandle, maceHead }

	local function meshFrom(source: MeshPart?, parent: Model): MeshPart?
		if not source then
			return nil
		end
		local mesh = source:Clone()
		mesh.Anchored = true
		mesh.CanCollide = false
		mesh.CanQuery = false
		mesh.CanTouch = false
		mesh.CastShadow = true
		mesh.Parent = parent
		table.insert(parts, mesh)
		return mesh
	end
	local spoonMesh = meshFrom(spoonTemplate, spoon)
	if spoonMesh then
		handle.Parent = nil
		bowl.Parent = nil
	end
	local maceMesh = meshFrom(maceTemplate, maceModel)
	if maceMesh then
		maceHandle.Parent = nil
		maceHead.Parent = nil
	end

	model.Parent = folder
	return {
		model = model,
		spoon = spoon,
		handle = handle,
		bowl = bowl,
		mace = maceModel,
		maceHandle = maceHandle,
		maceHead = maceHead,
		spoonMesh = spoonMesh,
		maceMesh = maceMesh,
		parts = parts,
	}
end

local function show(visual: Visual, which: string)
	visual.spoon.Parent = if which == "spoon" then visual.model else nil
	visual.mace.Parent = if which == "mace" then visual.model else nil
end

local function placeMesh(mesh: MeshPart, source: MeshPart, turn: CFrame, grip: CFrame, scale: number)
	local size = source.Size * scale
	mesh.Size = size
	mesh.CFrame = grip * CFrame.new(0, 0, -size.X / 2) * turn
end

local function placeMace(visual: Visual, grip: CFrame, scale: number)
	local maceMesh = visual.maceMesh
	if maceMesh and maceTemplate then
		placeMesh(maceMesh, maceTemplate, maceTurn, grip, scale)
		return
	end
	local handleLength = mace.HandleLength * scale
	local thickness = mace.HandleThickness * scale
	local diameter = mace.HeadDiameter * scale
	visual.maceHandle.Size = Vector3.new(handleLength, thickness, thickness)
	visual.maceHandle.CFrame = grip * CFrame.new(0, 0, -handleLength / 2) * handleTurn
	local headLength = mace.HeadLength * scale
	visual.maceHead.Size = Vector3.new(headLength, diameter, diameter)
	visual.maceHead.CFrame = grip * CFrame.new(0, 0, -(handleLength + diameter * 0.45)) * CFrame.Angles(0, 0, math.rad(90))
end

local function place(visual: Visual, grip: CFrame, scale: number)
	local spoonMesh = visual.spoonMesh
	if spoonMesh and spoonTemplate then
		placeMesh(spoonMesh, spoonTemplate, spoonTurn, grip, scale)
		return
	end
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

local function snap(x: number): number
	return 1 - (1 - x) ^ 3
end

local function lerp(a: number, b: number, x: number): number
	return a + (b - a) * x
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

local function overheadGrip(root: BasePart, a: number, lift: number): CFrame
	local forward = root.CFrame.LookVector
	local flat = Vector3.new(forward.X, 0, forward.Z)
	if flat.Magnitude < 0.01 then
		flat = Vector3.new(0, 0, -1)
	end
	local base = CFrame.lookAt(root.Position, root.Position + flat.Unit)
	return base
		* CFrame.new(0, lerp(overhead.PivotUpStart, overhead.PivotUpEnd, a) + lift, -lerp(overhead.PivotForwardStart, look.PivotForward, a))
		* CFrame.Angles(lerp(overheadStart, overheadEnd, a), 0, 0)
end

local function elapsed(player: Player, now: number): number?
	local started = startedAt[player]
	if not started then
		return nil
	end
	local t = now - started
	if t >= (if modes[player] == "Bonk" then bonkLength else swingLength) then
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

function Spoon.play(player: Player, mode: string?)
	local chosen = mode or "Catch"
	startedAt[player] = os.clock()
	modes[player] = chosen
	Pose.play(player, if chosen == "Bonk" then bonkSweepStart else sweepStart, chosen)
	if player == Players.LocalPlayer then
		slowDown(player)
	end
end

function Spoon.midSweepDelay(player: Player): number
	local started = startedAt[player]
	if not started then
		return 0
	end
	return math.max(0, started + (if modes[player] == "Bonk" then bonkSweepEnd else midSweep) - os.clock())
end

function Spoon.hitDelay(player: Player): number
	local started = startedAt[player]
	if not started then
		return 0
	end
	return math.max(0, started + bonkSweepEnd - os.clock())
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
		show(visual, "spoon")
		place(visual, rest, look.RestScale)
	else
		local lift = Pose.lift(player)
		if modes[player] == "Bonk" then
			show(visual, "mace")
			if t < bonkSweepStart then
				placeMace(visual, overheadGrip(root, 0, lift), 1)
			elseif t < bonkSweepEnd then
				placeMace(visual, overheadGrip(root, snap((t - bonkSweepStart) / swing.SweepTime), lift), 1)
			elseif t < bonkShrinkStart then
				placeMace(visual, overheadGrip(root, 1, lift), 1)
			else
				local a = (t - bonkShrinkStart) / swing.ShrinkTime
				placeMace(visual, overheadGrip(root, 1, lift):Lerp(rest, a * a * a), lerp(1, mace.EndScale, snap(a)))
			end
		else
			show(visual, "spoon")
			if t < sweepStart then
				place(visual, arcGrip(root, startAngle, lift), 1)
			elseif t < sweepEnd then
				local a = snap((t - sweepStart) / swing.SweepTime)
				place(visual, arcGrip(root, lerp(startAngle, endAngle, a), lift), 1)
			elseif t < shrinkStart then
				place(visual, arcGrip(root, endAngle, lift), 1)
			else
				local a = (t - shrinkStart) / swing.ShrinkTime
				place(visual, arcGrip(root, endAngle, lift):Lerp(rest, a * a * a), lerp(1, look.RestScale, snap(a)))
			end
		end
	end

	local head = character:FindFirstChild("Head")
	local fade = if head and head:IsA("BasePart") then head.LocalTransparencyModifier else 0
	for _, part in visual.parts do
		part.LocalTransparencyModifier = fade
	end
end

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
	modes[player] = nil
end)

return Spoon
