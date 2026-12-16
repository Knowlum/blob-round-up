--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Pose = require(script.Parent:WaitForChild("Pose"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local cfg = Config.Door
local player = Players.LocalPlayer
local pushedEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Pushed") :: RemoteEvent
local arena = workspace:WaitForChild("Arena")
local doorsFolder = arena:WaitForChild("Doors")

type Plate = {
	part: BasePart,
	closed: CFrame,
	hinge: Vector3,
	sign: number,
}

type Door = {
	model: Instance,
	plates: { Plate },
	amount: number,
}

local doors: { Door } = {}
local openAngle = math.rad(cfg.OpenAngleDeg)

local function swung(plate: Plate, angle: number): CFrame
	return CFrame.new(plate.hinge) * CFrame.Angles(0, angle, 0) * CFrame.new(-plate.hinge) * plate.closed
end

local function newPlate(part: BasePart, outward: number): Plate
	local closed = part.CFrame
	local hinge = (closed * CFrame.new(outward * part.Size.X / 2, 0, 0)).Position
	local plate: Plate = { part = part, closed = closed, hinge = hinge, sign = 1 }
	local positive = swung(plate, openAngle).Position
	local negative = swung(plate, -openAngle).Position
	plate.sign = if positive.Magnitude < negative.Magnitude then 1 else -1
	return plate
end

local function addDoor(model: Instance)
	local postLeft = model:WaitForChild("PostLeft") :: BasePart
	local left = model:WaitForChild("PanelLeft") :: BasePart
	local right = model:WaitForChild("PanelRight") :: BasePart
	local leftSide = if (left.CFrame:PointToObjectSpace(postLeft.Position)).X < 0 then -1 else 1
	table.insert(doors, {
		model = model,
		plates = { newPlate(left, leftSide), newPlate(right, -leftSide) },
		amount = 0,
	})
	model:GetAttributeChangedSignal("Open"):Connect(function()
		if model:GetAttribute("Open") == true then
			task.delay(cfg.MoveTime, Sounds.blobsReleased)
		end
	end)
end

for _, model in doorsFolder:GetChildren() do
	addDoor(model)
end

local function smooth(x: number): number
	return x * x * (3 - 2 * x)
end

RunService.RenderStepped:Connect(function()
	local now = workspace:GetServerTimeNow()
	for _, door in doors do
		local movedAt = door.model:GetAttribute("MovedAt")
		local progress = if typeof(movedAt) == "number" then math.clamp((now - movedAt) / cfg.MoveTime, 0, 1) else 1
		local eased = smooth(progress)
		local amount = if door.model:GetAttribute("Open") == true then eased else 1 - eased
		if amount ~= door.amount then
			door.amount = amount
			for _, plate in door.plates do
				plate.part.CFrame = swung(plate, plate.sign * openAngle * amount)
			end
		end
	end
end)

local castParams = RaycastParams.new()
castParams.FilterType = Enum.RaycastFilterType.Include
castParams.FilterDescendantsInstances = { arena, workspace:WaitForChild("PropModels") }

local function slide(direction: Vector3, doorAt: Vector3)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not root or not root:IsA("BasePart") then
		return
	end
	local position = root.Position
	character:PivotTo(CFrame.lookAt(position, Vector3.new(doorAt.X, position.Y, doorAt.Z)))
	local travelled = 0
	local started = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.PreSimulation:Connect(function()
		local u = math.min(1, (os.clock() - started) / cfg.PushTime)
		local target = cfg.PushDistance * (1 - (1 - u) ^ 2)
		local step = target - travelled
		if step > 0 and root.Parent then
			local hit = workspace:Spherecast(root.Position, 1, direction * (step + 0.5), castParams)
			if hit then
				step = math.max(0, hit.Distance - 0.5)
				u = 1
			end
			character:PivotTo(character:GetPivot() + direction * step)
			travelled += step
		end
		if u >= 1 or not root.Parent then
			connection:Disconnect()
		end
	end)
end

pushedEvent.OnClientEvent:Connect(function(pushed: Player, direction: Vector3, doorAt: Vector3)
	Pose.play(pushed)
	if pushed == player then
		slide(direction, doorAt)
	end
end)
