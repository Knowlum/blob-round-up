--!strict
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Participants = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Participants"))
local Spoon = require(script.Parent:WaitForChild("Spoon"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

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

local function impact(position: Vector3)
	local part = effectPart()
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(0.2, 2, 2)
	part.CFrame = CFrame.new(position.X, 0.15, position.Z) * CFrame.Angles(0, 0, math.rad(90))
	part.Color = Color3.fromRGB(255, 80, 80)
	part.Parent = workspace
	TweenService:Create(part, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.2, 9, 9),
		Transparency = 1,
	}):Play()
	Debris:AddItem(part, 0.4)
end

local orbits: { [Folder]: { BillboardGui } } = {}
local stunLook = Config.Stun

local function setStars(player: Instance)
	local character = Participants.character(player)
	local head = character and character:FindFirstChild("Head")
	if not head then
		return
	end
	local existing = head:FindFirstChild("StunStars")
	local stunned = player:GetAttribute("Stunned") == true
	if not stunned then
		if existing then
			existing:Destroy()
		end
		return
	end
	if existing then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "StunStars"
	local boards = {}
	for _ = 1, stunLook.StarCount do
		local billboard = Instance.new("BillboardGui")
		billboard.Size = UDim2.fromScale(stunLook.StarSize, stunLook.StarSize)
		billboard.LightInfluence = 0
		billboard.Adornee = head :: BasePart
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Text = "★"
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(255, 225, 60)
		label.TextStrokeTransparency = 0.3
		label.Parent = billboard
		billboard.Parent = folder
		table.insert(boards, billboard)
	end
	folder.Parent = head
	orbits[folder] = boards
end

RunService.RenderStepped:Connect(function()
	local angle = os.clock() * stunLook.StarTurnsPerSecond * 2 * math.pi
	for folder, boards in orbits do
		if not folder.Parent then
			orbits[folder] = nil
			continue
		end
		for i, billboard in boards do
			local a = angle + (i - 1) * 2 * math.pi / #boards
			billboard.StudsOffsetWorldSpace = Vector3.new(math.cos(a) * stunLook.StarRadius, stunLook.StarHeight, math.sin(a) * stunLook.StarRadius)
		end
	end
end)

local blinking: { [Model]: boolean } = {}

local function setFade(character: Model, amount: number)
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = amount
		end
	end
end

local function blink(subject: Instance, character: Model?, hidden: boolean)
	if not character then
		return
	end
	if subject:GetAttribute("Immune") == true then
		setFade(character, if hidden then Config.Bonk.BlinkTransparency else 0)
		blinking[character] = true
	elseif blinking[character] then
		setFade(character, 0)
		blinking[character] = nil
	end
end

RunService.RenderStepped:Connect(function()
	local hidden = math.floor(os.clock() * Config.Bonk.BlinkHz * 2) % 2 == 1
	for _, player in Participants.list() do
		blink(player, Participants.character(player), hidden)
	end
	for character in blinking do
		if not character.Parent then
			blinking[character] = nil
		end
	end
end)

local function watchPlayer(player: Instance)
	player:GetAttributeChangedSignal("Stunned"):Connect(function()
		setStars(player)
		Sounds.stun(player, player:GetAttribute("Stunned") == true)
	end)
	local wasImmune = player:GetAttribute("Immune") == true
	player:GetAttributeChangedSignal("Immune"):Connect(function()
		local immune = player:GetAttribute("Immune") == true
		if wasImmune and not immune and workspace:GetAttribute("RoundState") == "Play" then
			Sounds.immunityEnds(player)
		end
		wasImmune = immune
	end)
	if player:IsA("Player") then
		player.CharacterAdded:Connect(function(character: Model)
			character:WaitForChild("Head")
			setStars(player)
		end)
	end
	setStars(player)
end

Participants.watch(watchPlayer)

local function watchBlob(blob: Instance)
	blob:GetAttributeChangedSignal("State"):Connect(function()
		if blob:GetAttribute("State") == "Scared" then
			Sounds.blobScared()
		end
	end)
end

local blobFolder = workspace:WaitForChild("Blobs")
blobFolder.ChildAdded:Connect(watchBlob)
for _, blob in blobFolder:GetChildren() do
	watchBlob(blob)
end

resultEvent.OnClientEvent:Connect(function(player: Instance, result: string, position: Vector3, extra: any, dropped: any)
	local target: Instance? = if typeof(extra) == "Instance" then extra else nil
	if result == "Start" then
		if player ~= Players.LocalPlayer then
			Spoon.play(player, if extra == "Bonk" then "Bonk" else "Catch")
		end
		return
	end
	local landed = result == "Bonk" or (result == "Miss" and extra == "Bonk")
	task.delay(if landed then Spoon.hitDelay(player) else Spoon.midSweepDelay(player), function()
		if result == "Catch" then
			pop(position)
			Sounds.catch(player)
		elseif result == "Bonk" then
			impact(position)
			Sounds.bonkHit(player, target)
			if typeof(dropped) == "number" and dropped > 0 then
				Sounds.blobsDropped(dropped)
			end
			if target == Players.LocalPlayer then
				workspace.CurrentCamera:SetAttribute("ShakeUntil", os.clock() + Config.Bonk.ShakeTime)
			end
		elseif result == "Miss" and extra == "Bonk" then
			Sounds.bonkMiss(player)
		end
	end)
end)


local faded: { [Model]: number } = {}

RunService.RenderStepped:Connect(function()
	local playing = workspace:GetAttribute("RoundState") == "Play"
	for _, player in Participants.list() do
		local character = Participants.character(player)
		if character then
			local target = if playing and player:GetAttribute("InRound") ~= true then 0.6 else 0
			if (faded[character] or 0) ~= target then
				faded[character] = target
				for _, item in character:GetDescendants() do
					if item:IsA("BasePart") or item:IsA("Decal") then
						item.LocalTransparencyModifier = target
					end
				end
			end
		end
	end
	for character in faded do
		if not character.Parent then
			faded[character] = nil
		end
	end
end)
