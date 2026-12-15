--!strict
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local resultEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SwingResult") :: RemoteEvent

local function effectPart(): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	return part
end

local function swish(player: Player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local reach = Config.Swing.Reach
	local width = 2 * reach * math.sin(math.rad(Config.Swing.ConeHalfAngle))
	local look = root.CFrame.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	if flatLook.Magnitude < 0.01 then
		return
	end
	flatLook = flatLook.Unit
	local center = Vector3.new(root.Position.X, 0.1, root.Position.Z) + flatLook * (reach / 2)

	local part = effectPart()
	part.Size = Vector3.new(width, 0.1, reach)
	part.CFrame = CFrame.lookAt(center, center + flatLook)
	part.Color = Color3.new(1, 1, 1)
	part.Transparency = 0.4
	part.Parent = workspace
	TweenService:Create(part, TweenInfo.new(0.2), { Transparency = 1 }):Play()
	Debris:AddItem(part, 0.25)
end

local function pop(position: Vector3)
	local part = effectPart()
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(2, 2, 2)
	part.Position = position
	part.Color = Color3.fromRGB(255, 230, 90)
	part.Parent = workspace
	TweenService:Create(part, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(6, 6, 6),
		Transparency = 1,
	}):Play()
	Debris:AddItem(part, 0.35)
end

resultEvent.OnClientEvent:Connect(function(player: Player, result: string, position: Vector3)
	swish(player)
	if result == "Catch" then
		pop(position)
	end
end)
