--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local cfg = Config.Blob
local arena = workspace:WaitForChild("Arena")
local folder = workspace:WaitForChild("Blobs")

local arenaRadius = Config.Arena.Diameter / 2
local turnRate = math.rad(cfg.TurnRateDeg)
local steerAngles = { 0, 30, -30, 60, -60, 90, -90, 120, -120, 150, -150 }

local castParams = RaycastParams.new()
castParams.FilterType = Enum.RaycastFilterType.Include
castParams.FilterDescendantsInstances = {
	arena:WaitForChild("Walls"),
	arena:WaitForChild("Doors"),
	workspace:WaitForChild("PropModels"),
}

type Blob = {
	part: BasePart,
	state: string,
	position: Vector3,
	heading: Vector3,
	releaseDirection: Vector3,
	target: Vector3?,
	timer: number,
	pause: number,
	calm: number,
	bob: number,
}

local blobs: { Blob } = {}
local nextId = 0
local generation = 0
local rng = Random.new()

local BlobAI = {}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function rotate(v: Vector3, degrees: number): Vector3
	return CFrame.Angles(0, math.rad(degrees), 0):VectorToWorldSpace(v)
end

local function setState(blob: Blob, state: string)
	blob.state = state
	blob.timer = 0
	blob.part:SetAttribute("State", state)
end

local function randomPoint(): Vector3
	local r = cfg.WanderRadius * math.sqrt(rng:NextNumber())
	local a = rng:NextNumber() * 2 * math.pi
	return Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
end

local function nearestPlayer(position: Vector3): (Vector3?, number)
	local best: Vector3? = nil
	local bestDistance = math.huge
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("InRound") ~= true then
			continue
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
			local at = flat(root.Position)
			local distance = (at - position).Magnitude
			if distance < bestDistance then
				best = at
				bestDistance = distance
			end
		end
	end
	return best, bestDistance
end

local function isClear(position: Vector3, direction: Vector3, distance: number): boolean
	local origin = position + Vector3.new(0, cfg.Radius, 0)
	return workspace:Spherecast(origin, cfg.Radius * 0.9, direction * distance, castParams) == nil
end

local function steer(position: Vector3, desired: Vector3, distance: number): Vector3?
	for _, degrees in steerAngles do
		local direction = rotate(desired, degrees)
		if isClear(position, direction, distance) then
			return direction
		end
	end
	return nil
end

local function turnToward(heading: Vector3, desired: Vector3, maxAngle: number): Vector3
	local angle = math.acos(math.clamp(heading:Dot(desired), -1, 1))
	if angle <= maxAngle then
		return desired
	end
	local sign = if heading:Cross(desired).Y >= 0 then 1 else -1
	return rotate(heading, math.deg(maxAngle) * sign)
end

local function slideOffWall(position: Vector3, desired: Vector3, heading: Vector3): Vector3
	if position.Magnitude < arenaRadius - cfg.WallMargin or position.Magnitude < 0.01 then
		return desired
	end
	local outward = position.Unit
	local push = desired:Dot(outward)
	if push <= 0 then
		return desired
	end
	local slide = desired - outward * push
	if slide.Magnitude > 0.2 then
		return slide.Unit
	end
	local tangent = outward:Cross(Vector3.yAxis)
	return if tangent:Dot(heading) >= 0 then tangent else -tangent
end

local function place(blob: Blob, hop: number)
	local at = blob.position + Vector3.new(0, cfg.Radius + hop, 0)
	blob.part.CFrame = CFrame.lookAt(at, at + blob.heading)
end

local function update(blob: Blob, dt: number): boolean
	if blob.part.Parent ~= folder then
		return false
	end

	blob.timer += dt
	local playerAt, playerDistance = nearestPlayer(blob.position)
	local desired: Vector3? = nil
	local speed = 0
	local hop = 0

	if blob.state == "Release" then
		desired = blob.releaseDirection
		speed = cfg.FleeSpeed
		if blob.timer >= cfg.ReleaseTime then
			setState(blob, "Wander")
			blob.target = nil
		end
	elseif blob.state == "Wander" then
		if playerDistance <= cfg.ScareRadius then
			setState(blob, "Scared")
		elseif blob.pause > 0 then
			blob.pause -= dt
		else
			local target = blob.target
			if not target or (target - blob.position).Magnitude < 1 or blob.timer > cfg.WanderRetarget then
				if target and (target - blob.position).Magnitude < 1 then
					blob.pause = rng:NextNumber(cfg.WanderPauseMin, cfg.WanderPauseMax)
				end
				target = randomPoint()
				blob.target = target
				blob.timer = 0
			end
			local offset = (target :: Vector3) - blob.position
			if offset.Magnitude > 0.01 then
				desired = offset.Unit
				speed = cfg.WanderSpeed
			end
		end
	elseif blob.state == "Scared" then
		hop = cfg.HopHeight * math.sin(math.pi * math.min(blob.timer / cfg.HopTime, 1))
		if blob.timer >= cfg.HopTime then
			setState(blob, "Flee")
			blob.calm = 0
		end
	elseif blob.state == "Flee" then
		if playerDistance <= cfg.CalmRadius then
			blob.calm = 0
		else
			blob.calm += dt
		end
		if blob.calm >= cfg.CalmTime then
			setState(blob, "Wander")
			blob.target = nil
		elseif playerAt then
			local away = blob.position - playerAt
			local direction = if away.Magnitude > 0.01 then away.Unit else blob.heading
			desired = slideOffWall(blob.position, direction, blob.heading)
			speed = cfg.FleeSpeed
		end
	end

	if desired and speed > 0 then
		local step = speed * dt
		local steered = steer(blob.position, desired, step + cfg.LookAhead)
		if steered then
			blob.heading = turnToward(blob.heading, steered, turnRate * dt)
			if isClear(blob.position, blob.heading, step + 0.05) then
				blob.position += blob.heading * step
				blob.bob += dt * cfg.BobRate * speed / cfg.WanderSpeed
				if hop == 0 then
					hop = cfg.BobHeight * math.abs(math.sin(blob.bob))
				end
			end
		elseif blob.state == "Wander" then
			blob.target = nil
		end
	end

	local limit = arenaRadius - cfg.Radius
	if blob.position.Magnitude > limit then
		blob.position = blob.position.Unit * limit
	end

	place(blob, hop)
	return true
end

local function addEye(body: BasePart, side: number)
	local function piece(name: string, size: number, offset: Vector3, color: Color3)
		local part = Instance.new("Part")
		part.Name = name
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.one * size
		part.Color = color
		part.Material = Enum.Material.SmoothPlastic
		part.Anchored = false
		part.Massless = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.CFrame = body.CFrame * CFrame.new(offset * cfg.Radius)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = body
		weld.Part1 = part
		weld.Parent = part
		part.Parent = body
	end
	piece("Eye", 0.6 * cfg.Radius, Vector3.new(0.38 * side, 0.35, -0.75), Color3.new(1, 1, 1))
	piece("Pupil", 0.3 * cfg.Radius, Vector3.new(0.4 * side, 0.38, -0.98), Color3.fromRGB(25, 25, 35))
end

function BlobAI.spawn(position: Vector3, direction: Vector3, state: string?)
	nextId += 1
	local part = Instance.new("Part")
	part.Name = "Blob" .. nextId
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.one * cfg.Radius * 2
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.Color = cfg.Colors[rng:NextInteger(1, #cfg.Colors)]
	part.Material = Enum.Material.SmoothPlastic

	local heading = flat(direction)
	heading = if heading.Magnitude > 0.01 then heading.Unit else Vector3.new(0, 0, -1)
	local blob: Blob = {
		part = part,
		state = "",
		position = flat(position),
		heading = heading,
		releaseDirection = heading,
		target = nil,
		timer = 0,
		pause = 0,
		calm = 0,
		bob = rng:NextNumber(0, math.pi),
	}
	setState(blob, state or "Wander")
	place(blob, 0)
	addEye(part, -1)
	addEye(part, 1)
	part.Parent = folder
	table.insert(blobs, blob)
end

function BlobAI.drop(position: Vector3)
	local from = flat(position)
	local start = rng:NextNumber(0, 360)
	for _, degrees in steerAngles do
		local direction = rotate(Vector3.new(1, 0, 0), start + degrees)
		local distance = cfg.DropDistance
		if isClear(from, direction, distance + cfg.Radius) then
			local at = from + direction * distance
			local limit = arenaRadius - cfg.Radius - 1
			if at.Magnitude > limit then
				at = at.Unit * limit
			end
			BlobAI.spawn(at, direction, "Flee")
			return
		end
	end
	BlobAI.spawn(from, Vector3.new(0, 0, -1), "Flee")
end

function BlobAI.clear()
	generation += 1
	for _, blob in blobs do
		blob.part:Destroy()
	end
	table.clear(blobs)
	folder:ClearAllChildren()
end

function BlobAI.release(count: number)
	local myGeneration = generation
	local doors = arena:WaitForChild("Doors"):GetChildren()
	table.sort(doors, function(a, b)
		return a.Name < b.Name
	end)
	for i = 1, count do
		if generation ~= myGeneration then
			return
		end
		local door = doors[(i - 1) % #doors + 1]
		local left = door:FindFirstChild("PostLeft")
		local right = door:FindFirstChild("PostRight")
		if left and right and left:IsA("BasePart") and right:IsA("BasePart") then
			local doorAt = flat((left.Position + right.Position) / 2)
			local inward = -doorAt.Unit
			local start = doorAt + inward * cfg.ReleaseInset
			local spread = rng:NextNumber(-cfg.ReleaseSpreadDeg, cfg.ReleaseSpreadDeg)
			BlobAI.spawn(start, rotate(inward, spread), "Release")
		end
		if i % #doors == 0 and i < count then
			task.wait(cfg.ReleaseInterval)
		end
	end
end

function BlobAI.count(): number
	return #folder:GetChildren()
end

RunService.Heartbeat:Connect(function(dt: number)
	for i = #blobs, 1, -1 do
		if not update(blobs[i], dt) then
			table.remove(blobs, i)
		end
	end
end)

return BlobAI
