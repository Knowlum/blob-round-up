--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Participants = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Participants"))
local Pose = require(script.Parent:WaitForChild("Pose"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local Spoon = {}

type Visual = {
	model: Model,
	spoon: MeshPart,
	mace: MeshPart,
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

local toolModels = ReplicatedStorage:WaitForChild("ToolModels")
local spoonTurn = CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, math.rad(-90), 0)
local maceTurn = CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, math.rad(90), 0)

local function template(name: string): MeshPart
	return toolModels:WaitForChild(name):FindFirstChildWhichIsA("MeshPart", true) :: MeshPart
end

local spoonTemplate = template("MP_Spoon")
local maceTemplate = template("MP_Mallet")

local visuals: { [Instance]: Visual } = {}
local startedAt: { [Instance]: number } = {}
local modes: { [Instance]: string } = {}

local function meshFrom(source: MeshPart, name: string): MeshPart
	local mesh = source:Clone()
	mesh.Name = name
	mesh.Anchored = true
	mesh.CanCollide = false
	mesh.CanQuery = false
	mesh.CanTouch = false
	mesh.CastShadow = true
	return mesh
end

local function newVisual(player: Instance): Visual
	local model = Instance.new("Model")
	model.Name = player.Name
	local spoon = meshFrom(spoonTemplate, "Spoon")
	spoon.Parent = model
	local maceMesh = meshFrom(maceTemplate, "Mace")
	model.Parent = folder
	return {
		model = model,
		spoon = spoon,
		mace = maceMesh,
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
	placeMesh(visual.mace, maceTemplate, maceTurn, grip, scale)
end

local function place(visual: Visual, grip: CFrame, scale: number)
	placeMesh(visual.spoon, spoonTemplate, spoonTurn, grip, scale)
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

local function elapsed(player: Instance, now: number): number?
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

local function slowDown(player: Instance)
	local character = Participants.character(player)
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

function Spoon.play(player: Instance, mode: string?)
	local chosen = mode or "Catch"
	startedAt[player] = os.clock()
	modes[player] = chosen
	Pose.play(player, if chosen == "Bonk" then bonkSweepStart else sweepStart, chosen)
	Sounds.swing(player, chosen)
	if player == Players.LocalPlayer then
		slowDown(player)
	end
end

function Spoon.midSweepDelay(player: Instance): number
	local started = startedAt[player]
	if not started then
		return 0
	end
	return math.max(0, started + (if modes[player] == "Bonk" then bonkSweepEnd else midSweep) - os.clock())
end

function Spoon.hitDelay(player: Instance): number
	local started = startedAt[player]
	if not started then
		return 0
	end
	return math.max(0, started + bonkSweepEnd - os.clock())
end

local function update(player: Instance, now: number)
	local character = Participants.character(player)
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
	visual.spoon.LocalTransparencyModifier = fade
	visual.mace.LocalTransparencyModifier = fade
end

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for _, player in Participants.list() do
		update(player, now)
	end
end)

Participants.watch(function() end, function(player: Instance)
	local visual = visuals[player]
	if visual then
		visual.model:Destroy()
	end
	visuals[player] = nil
	startedAt[player] = nil
	modes[player] = nil
end)

return Spoon
