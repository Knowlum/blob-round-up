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
	dust: { ParticleEmitter },
	angle: number,
	slammedAt: number,
}

local doors: { Door } = {}
local openAngle = math.rad(cfg.OpenAngleDeg)
local bounceAngle = math.rad(cfg.SlamBounceDeg)
local dustCfg = cfg.Dust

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

local dust = Instance.new("ParticleEmitter")
dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
dust.Color = ColorSequence.new(dustCfg.Color)
dust.LightEmission = 0.2
dust.Lifetime = dustCfg.Lifetime
dust.Speed = dustCfg.Speed
dust.SpreadAngle = Vector2.new(180, 25)
dust.Drag = 5
dust.Acceleration = Vector3.new(0, 2, 0)
dust.Rotation = NumberRange.new(0, 360)
dust.RotSpeed = NumberRange.new(-90, 90)
dust.Size = NumberSequence.new({
	NumberSequenceKeypoint.new(0, dustCfg.Size),
	NumberSequenceKeypoint.new(1, dustCfg.GrowTo),
})
dust.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.05),
	NumberSequenceKeypoint.new(0.6, 0.35),
	NumberSequenceKeypoint.new(1, 1),
})
dust.Rate = 0
dust.Enabled = false

local function dustAt(plate: Plate): { ParticleEmitter }
	local center = swung(plate, plate.sign * openAngle).Position
	local tip = center * 2 - plate.hinge
	local floorY = plate.closed.Position.Y - plate.part.Size.Y / 2
	local emitters = {}
	for _, at in { center, tip } do
		local attachment = Instance.new("Attachment")
		attachment.Name = "DoorDust"
		attachment.WorldPosition = Vector3.new(at.X, floorY + dustCfg.Height, at.Z)
		attachment.Parent = workspace.Terrain
		local emitter = dust:Clone()
		emitter.Parent = attachment
		table.insert(emitters, emitter)
	end
	return emitters
end

local function addDoor(model: Instance)
	local postLeft = model:WaitForChild("PostLeft") :: BasePart
	local left = model:WaitForChild("PanelLeft") :: BasePart
	local right = model:WaitForChild("PanelRight") :: BasePart
	local leftSide = if (left.CFrame:PointToObjectSpace(postLeft.Position)).X < 0 then -1 else 1
	local plates = { newPlate(left, leftSide), newPlate(right, -leftSide) }
	local emitters = {}
	for _, plate in plates do
		for _, emitter in dustAt(plate) do
			table.insert(emitters, emitter)
		end
	end
	table.insert(doors, {
		model = model,
		plates = plates,
		dust = emitters,
		angle = -1,
		slammedAt = -1,
	})
	model:GetAttributeChangedSignal("Open"):Connect(function()
		if model:GetAttribute("Open") == true then
			task.delay(cfg.OpenTime, Sounds.blobsReleased)
		end
	end)
end

for _, model in doorsFolder:GetChildren() do
	addDoor(model)
end

local function smooth(x: number): number
	return x * x * (3 - 2 * x)
end

local function puff(door: Door)
	for _, emitter in door.dust do
		emitter:Emit(math.ceil(dustCfg.PerPanel / 2))
	end
end

local function openAngleAt(elapsed: number): number
	if elapsed < cfg.OpenTime then
		local u = elapsed / cfg.OpenTime
		return openAngle * u * u * u
	end
	local u = (elapsed - cfg.OpenTime) / cfg.SlamSettleTime
	if u >= 1 then
		return openAngle
	end
	return openAngle - bounceAngle * math.abs(math.sin(2 * math.pi * u)) * (1 - u)
end

RunService.RenderStepped:Connect(function()
	local now = workspace:GetServerTimeNow()
	for _, door in doors do
		local movedAt = door.model:GetAttribute("MovedAt")
		local isOpen = door.model:GetAttribute("Open") == true
		local angle
		if typeof(movedAt) ~= "number" then
			angle = if isOpen then openAngle else 0
		elseif isOpen then
			local elapsed = now - movedAt
			angle = openAngleAt(elapsed)
			if elapsed >= cfg.OpenTime and door.slammedAt ~= movedAt then
				door.slammedAt = movedAt
				if elapsed < cfg.OpenTime + cfg.SlamSettleTime then
					puff(door)
				end
			end
		else
			angle = openAngle * (1 - smooth(math.clamp((now - movedAt) / cfg.CloseTime, 0, 1)))
		end
		if angle ~= door.angle then
			door.angle = angle
			for _, plate in door.plates do
				plate.part.CFrame = swung(plate, plate.sign * angle)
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
