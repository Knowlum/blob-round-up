--!strict
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Participants = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Participants"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local player = Players.LocalPlayer
local font = Enum.Font.FredokaOne

local function label(name: string, parent: Instance): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.BackgroundTransparency = 1
	text.Font = font
	text.TextColor3 = Color3.new(1, 1, 1)
	text.TextStrokeTransparency = 0.4
	text.TextScaled = true
	text.Text = ""
	text.Parent = parent
	return text
end

local ui = Config.UI

local gui = Instance.new("ScreenGui")
gui.Name = "HUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local function corner(parent: Instance, radius: UDim)
	local round = Instance.new("UICorner")
	round.CornerRadius = radius
	round.Parent = parent
end

local function pill(name: string, parent: Instance, order: number): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.LayoutOrder = order
	frame.Size = UDim2.fromOffset(0, ui.PillHeight)
	frame.AutomaticSize = Enum.AutomaticSize.X
	frame.BackgroundColor3 = ui.Cream
	corner(frame, UDim.new(0, 14))
	local stroke = Instance.new("UIStroke")
	stroke.Color = ui.Border
	stroke.Thickness = ui.BorderThickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = frame
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 14)
	pad.Parent = frame
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Padding = UDim.new(0, 8)
	row.Parent = frame
	frame.Parent = parent
	return frame
end

local function pillText(name: string, parent: Instance, order: number, size: number): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.LayoutOrder = order
	text.BackgroundTransparency = 1
	text.Font = ui.Font
	text.TextSize = size
	text.TextColor3 = ui.Ink
	text.Size = UDim2.new(0, 0, 1, 0)
	text.AutomaticSize = Enum.AutomaticSize.X
	text.Text = ""
	text.Parent = parent
	return text
end

local function dot(parent: Instance, size: UDim2, position: UDim2, anchor: Vector2, color: Color3, radius: UDim)
	local frame = Instance.new("Frame")
	frame.AnchorPoint = anchor
	frame.Position = position
	frame.Size = size
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	corner(frame, radius)
	frame.Parent = parent
	return frame
end

local bar = Instance.new("Frame")
bar.Name = "TopBar"
bar.AnchorPoint = Vector2.new(0.5, 0.5)
bar.Size = UDim2.fromOffset(0, ui.PillHeight)
bar.AutomaticSize = Enum.AutomaticSize.X
bar.BackgroundTransparency = 1
bar.Parent = gui

local barLayout = Instance.new("UIListLayout")
barLayout.FillDirection = Enum.FillDirection.Horizontal
barLayout.VerticalAlignment = Enum.VerticalAlignment.Center
barLayout.SortOrder = Enum.SortOrder.LayoutOrder
barLayout.Padding = UDim.new(0, ui.PillGap)
barLayout.Parent = bar

local blobPill = pill("Blobs", bar, 1)
local blobIcon = Instance.new("Frame")
blobIcon.Name = "Icon"
blobIcon.LayoutOrder = 0
blobIcon.Size = UDim2.fromOffset(30, 24)
blobIcon.BackgroundColor3 = ui.Purple
corner(blobIcon, UDim.new(0.5, 0))
dot(blobIcon, UDim2.fromOffset(5, 8), UDim2.fromScale(0.36, 0.45), Vector2.new(0.5, 0.5), Color3.new(1, 1, 1), UDim.new(1, 0))
dot(blobIcon, UDim2.fromOffset(5, 8), UDim2.fromScale(0.64, 0.45), Vector2.new(0.5, 0.5), Color3.new(1, 1, 1), UDim.new(1, 0))
blobIcon.Parent = blobPill
local held = pillText("Count", blobPill, 1, 30)
local heldWord = pillText("Word", blobPill, 2, 20)
heldWord.Text = "Blobs"

local timerPill = pill("Timer", bar, 2)
local clock = Instance.new("Frame")
clock.Name = "Icon"
clock.LayoutOrder = 0
clock.Size = UDim2.fromOffset(24, 24)
clock.BackgroundTransparency = 1
corner(clock, UDim.new(1, 0))
local clockStroke = Instance.new("UIStroke")
clockStroke.Color = ui.Purple
clockStroke.Thickness = 3
clockStroke.Parent = clock
dot(clock, UDim2.fromOffset(3, 9), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 1), ui.Purple, UDim.new(1, 0))
dot(clock, UDim2.fromOffset(7, 3), UDim2.fromScale(0.5, 0.5), Vector2.new(0, 0.5), ui.Purple, UDim.new(1, 0))
clock.Parent = timerPill
local status = pillText("Time", timerPill, 1, 30)

local noticePill = pill("Notice", gui, 0)
noticePill.AnchorPoint = Vector2.new(0.5, 0)
noticePill.Size = UDim2.fromOffset(0, 32)
local notice = pillText("Text", noticePill, 1, 18)
notice.Text = "Round in progress: you'll join the next one"
noticePill.Visible = false

local function placeBar()
	local inset = GuiService.TopbarInset
	local height = if inset.Height > 0 then inset.Max.Y else ui.TopbarHeight
	bar.Position = UDim2.new(0.5, 0, 0, height / 2)
	noticePill.Position = UDim2.new(0.5, 0, 0, height / 2 + ui.PillHeight / 2 + 8)
end
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(placeBar)
placeBar()

local trophyCfg = Config.Trophy

local stack = Instance.new("Frame")
stack.Name = "ResultsStack"
stack.AnchorPoint = Vector2.new(0.5, 0.5)
stack.Position = UDim2.fromScale(0.5, 0.5)
stack.Size = UDim2.fromOffset(ui.ResultsWidth, 0)
stack.AutomaticSize = Enum.AutomaticSize.Y
stack.BackgroundTransparency = 1
stack.Visible = false
stack.Parent = gui

local stackLayout = Instance.new("UIListLayout")
stackLayout.SortOrder = Enum.SortOrder.LayoutOrder
stackLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
stackLayout.Padding = UDim.new(0, -trophyCfg.Overlap)
stackLayout.Parent = stack

local trophy = Instance.new("Frame")
trophy.Name = "Trophy"
trophy.LayoutOrder = 1
trophy.ZIndex = 2
trophy.Size = UDim2.fromOffset(ui.ResultsWidth, trophyCfg.WordSize + trophyCfg.Size)
trophy.BackgroundTransparency = 1
trophy.Visible = false
trophy.Parent = stack

local trophyScale = Instance.new("UIScale")
trophyScale.Parent = trophy

local burst = Instance.new("Frame")
burst.Name = "Burst"
burst.AnchorPoint = Vector2.new(0.5, 0.5)
burst.Size = UDim2.fromOffset(trophyCfg.RayLength * 2, trophyCfg.RayLength * 2)
burst.BackgroundTransparency = 1
burst.ZIndex = 0
burst.Visible = false
burst.Parent = gui

local burstScale = Instance.new("UIScale")
burstScale.Parent = burst

for i = 1, trophyCfg.RayCount do
	local holder = Instance.new("Frame")
	holder.Name = "Ray" .. i
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(1, 1)
	holder.Rotation = (i - 1) * 360 / trophyCfg.RayCount
	holder.BackgroundTransparency = 1
	holder.Parent = burst
	local ray = Instance.new("Frame")
	ray.Name = "Beam"
	ray.AnchorPoint = Vector2.new(0.5, 1)
	ray.Position = UDim2.fromScale(0.5, 0.5)
	local long = i % 2 == 1
	ray.Size = UDim2.fromOffset(if long then trophyCfg.RayWidth else trophyCfg.RayWidth * 0.6, if long then trophyCfg.RayLength else trophyCfg.RayLength * 0.75)
	ray.BackgroundColor3 = trophyCfg.RayColor
	ray.BorderSizePixel = 0
	corner(ray, UDim.new(0.5, 0))
	local fade = Instance.new("UIGradient")
	fade.Rotation = 90
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.75, trophyCfg.RayTransparency),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = ray
	ray.Parent = holder
end

local vase = Instance.new("ViewportFrame")
vase.Name = "Vase"
vase.AnchorPoint = Vector2.new(0.5, 0)
vase.Position = UDim2.new(0.5, 0, 0, trophyCfg.WordSize)
vase.Size = UDim2.fromOffset(trophyCfg.Size, trophyCfg.Size)
vase.BackgroundTransparency = 1
vase.Ambient = Color3.fromRGB(200, 200, 200)
vase.LightColor = Color3.fromRGB(255, 250, 235)
vase.LightDirection = Vector3.new(-1, -1, -1)
vase.Parent = trophy

local vaseCamera = Instance.new("Camera")
vaseCamera.FieldOfView = trophyCfg.CameraFieldOfView
vaseCamera.Parent = vase
vase.CurrentCamera = vaseCamera

local vasePart: BasePart? = nil
task.spawn(function()
	local scene = workspace:WaitForChild("SceneModels", 30)
	local model = scene and scene:WaitForChild("MP_YogurtCup", 30)
	local source = model and model:FindFirstChildWhichIsA("BasePart", true)
	if not source then
		return
	end
	local part = source:Clone()
	for _, child in part:GetChildren() do
		if not child:IsA("SurfaceAppearance") then
			child:Destroy()
		end
	end
	part.Anchored = true
	part.CFrame = CFrame.new()
	part.Parent = vase
	vasePart = part
	local reach = math.max(part.Size.X, part.Size.Y, part.Size.Z) * trophyCfg.CameraDistance
	local tilt = math.rad(trophyCfg.CameraTiltDeg)
	vaseCamera.CFrame = CFrame.lookAt(Vector3.new(0, math.sin(tilt) * reach, math.cos(tilt) * reach), Vector3.zero)
end)

local word = Instance.new("TextLabel")
word.Name = "Word"
word.Size = UDim2.new(1, 0, 0, trophyCfg.WordSize)
word.BackgroundTransparency = 1
word.Font = ui.Font
word.TextSize = trophyCfg.WordSize
word.TextColor3 = Config.Lobby.TitleColor
word.Text = trophyCfg.Word
local wordStroke = Instance.new("UIStroke")
wordStroke.Color = ui.Ink
wordStroke.Thickness = 3
wordStroke.Parent = word
word.Parent = trophy

local panel = Instance.new("Frame")
panel.Name = "Results"
panel.LayoutOrder = 2
panel.ZIndex = 1
panel.Size = UDim2.fromOffset(ui.ResultsWidth, 0)
panel.AutomaticSize = Enum.AutomaticSize.Y
panel.BackgroundColor3 = ui.Cream
corner(panel, UDim.new(0, 22))
local panelStroke = Instance.new("UIStroke")
panelStroke.Color = ui.Border
panelStroke.Thickness = ui.BorderThickness
panelStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
panelStroke.Parent = panel
panel.Parent = stack

local panelScale = Instance.new("UIScale")
panelScale.Parent = stack

local panelPadding = Instance.new("UIPadding")
panelPadding.PaddingTop = UDim.new(0, 10)
panelPadding.PaddingBottom = UDim.new(0, 18)
panelPadding.PaddingLeft = UDim.new(0, 20)
panelPadding.PaddingRight = UDim.new(0, 20)
panelPadding.Parent = panel

local panelLayout = Instance.new("UIListLayout")
panelLayout.SortOrder = Enum.SortOrder.LayoutOrder
panelLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
panelLayout.Padding = UDim.new(0, 6)
panelLayout.Parent = panel

local title = Instance.new("TextLabel")
title.Name = "Title"
title.LayoutOrder = 0
title.Size = UDim2.new(1, 0, 0, 46)
title.BackgroundTransparency = 1
title.Font = ui.Font
title.TextSize = 40
title.TextColor3 = ui.Purple
title.Text = "Winners"
title.Parent = panel

local readyButton = Instance.new("TextButton")
readyButton.Name = "Ready"
readyButton.LayoutOrder = 1000
readyButton.Size = UDim2.fromOffset(236, 46)
readyButton.BackgroundColor3 = ui.Button
readyButton.Font = ui.Font
readyButton.TextSize = 28
readyButton.TextColor3 = ui.ButtonText
readyButton.Text = "Back to Lobby"
corner(readyButton, UDim.new(0, 14))
readyButton.Parent = panel

local readyEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Ready") :: RemoteEvent
Sounds.hoverOn(readyButton)
readyButton.Activated:Connect(function()
	if not readyButton.Active then
		return
	end
	Sounds.click()
	readyButton.Active = false
	readyButton.AutoButtonColor = false
	readyButton.Text = "Returning..."
	readyEvent:FireServer()
end)

local function resetReady()
	readyButton.Active = true
	readyButton.AutoButtonColor = true
	readyButton.Text = "Back to Lobby"
end

local function scalePanel()
	local camera = workspace.CurrentCamera
	local height = if camera then camera.ViewportSize.Y else ui.CardReferenceHeight
	panelScale.Scale = math.clamp(height / ui.CardReferenceHeight, ui.CardMinScale, ui.CardMaxScale)
end
local function watchCamera()
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(scalePanel)
	end
	scalePanel()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
watchCamera()

gui.Parent = player:WaitForChild("PlayerGui")

local placeColors = {
	[1] = ui.Gold,
	[2] = ui.Silver,
	[3] = ui.Bronze,
}

local function ordinal(n: number): string
	local lastTwo = n % 100
	if lastTwo >= 11 and lastTwo <= 13 then
		return n .. "th"
	end
	local last = n % 10
	if last == 1 then
		return n .. "st"
	elseif last == 2 then
		return n .. "nd"
	elseif last == 3 then
		return n .. "rd"
	end
	return n .. "th"
end

local ownWon = false

local function showResults()
	ownWon = false
	for _, child in panel:GetChildren() do
		if child:IsA("Frame") then
		child:Destroy()
		end
	end
	local raw = workspace:GetAttribute("Results")
	if typeof(raw) ~= "string" or raw == "" then
		return
	end
	local ok, list = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not ok or typeof(list) ~= "table" then
		return
	end
	for i, entry in list do
		local own = entry.userId == player.UserId
		if own and entry.place == 1 then
			ownWon = true
		end
		local row = Instance.new("Frame")
		row.Name = "Row" .. i
		row.LayoutOrder = i
		row.Size = UDim2.new(1, 0, 0, 40)
		row.BackgroundColor3 = ui.Chip
		row.BackgroundTransparency = if own then 0.35 else 1
		corner(row, UDim.new(0, 10))
		row.Parent = panel
		local rowPad = Instance.new("UIPadding")
		rowPad.PaddingLeft = UDim.new(0, 6)
		rowPad.PaddingRight = UDim.new(0, 10)
		rowPad.Parent = row
		local chip = Instance.new("TextLabel")
		chip.Name = "Place"
		chip.AnchorPoint = Vector2.new(0, 0.5)
		chip.Position = UDim2.fromScale(0, 0.5)
		chip.Size = UDim2.fromOffset(56, 30)
		chip.BackgroundColor3 = placeColors[entry.place] or ui.Chip
		chip.Font = ui.Font
		chip.TextSize = 20
		chip.TextColor3 = ui.Ink
		chip.Text = ordinal(entry.place)
		corner(chip, UDim.new(0, 8))
		chip.Parent = row
		local name = Instance.new("TextLabel")
		name.Name = "Name"
		name.Position = UDim2.fromOffset(70, 0)
		name.Size = UDim2.new(1, -150, 1, 0)
		name.BackgroundTransparency = 1
		name.Font = ui.Font
		name.TextSize = 22
		name.TextColor3 = ui.Ink
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextTruncate = Enum.TextTruncate.AtEnd
		name.Text = entry.name
		name.Parent = row
		local score = Instance.new("TextLabel")
		score.Name = "Score"
		score.AnchorPoint = Vector2.new(1, 0)
		score.Position = UDim2.new(1, -38, 0, 0)
		score.Size = UDim2.new(0, 60, 1, 0)
		score.BackgroundTransparency = 1
		score.Font = ui.Font
		score.TextSize = 24
		score.TextColor3 = ui.Ink
		score.TextXAlignment = Enum.TextXAlignment.Right
		score.Text = tostring(entry.score)
		score.Parent = row
		local icon = dot(row, UDim2.fromOffset(28, 22), UDim2.new(1, 0, 0.5, 0), Vector2.new(1, 0.5), ui.Purple, UDim.new(0.5, 0))
		icon.Name = "Blob"
		dot(icon, UDim2.fromOffset(4, 7), UDim2.fromScale(0.36, 0.45), Vector2.new(0.5, 0.5), Color3.new(1, 1, 1), UDim.new(1, 0))
		dot(icon, UDim2.fromOffset(4, 7), UDim2.fromScale(0.64, 0.45), Vector2.new(0.5, 0.5), Color3.new(1, 1, 1), UDim.new(1, 0))
	end
end

local resultsShownAt = 0

local function updateState()
	local state = workspace:GetAttribute("RoundState")
	if state == "Results" then
		showResults()
		if not stack.Visible and resultsShownAt == 0 then
			resultsShownAt = os.clock() + Config.RoundFX.ResultsDelay
		end
	else
		resultsShownAt = 0
		stack.Visible = false
		trophy.Visible = false
		burst.Visible = false
	end
end

workspace:GetAttributeChangedSignal("RoundState"):Connect(updateState)
workspace:GetAttributeChangedSignal("Results"):Connect(updateState)
updateState()

RunService.RenderStepped:Connect(function()
	local state = workspace:GetAttribute("RoundState")
	local endsAt = workspace:GetAttribute("RoundEndsAt")
	local left = if typeof(endsAt) == "number" and endsAt > 0
		then math.max(0, math.ceil(endsAt - workspace:GetServerTimeNow()))
		else nil
	local text = ""
	if state == "Countdown" then
		local round = workspace:GetAttribute("Round")
		local rounds = workspace:GetAttribute("Rounds")
		local roundText = if typeof(round) == "number" and typeof(rounds) == "number"
			then string.format("Round %d of %d", round, rounds)
			else "Round"
		text = if left then roundText else "Waiting for players"
	elseif state == "Play" then
		text = if left then string.format("%d:%02d", left // 60, left % 60) else ""
	elseif state == "Results" then
		text = ""
	end
	status.Text = text
	status.TextSize = if string.find(text, "^%d+:%d+$") then 30 else 22
	timerPill.Visible = text ~= ""
	noticePill.Visible = state == "Play" and player:GetAttribute("InRound") ~= true
	blobPill.Visible = state ~= "Countdown" and state ~= "Lobby"
	if resultsShownAt > 0 and os.clock() >= resultsShownAt then
		resultsShownAt = 0
		stack.Visible = state == "Results"
		if stack.Visible then
			trophy.Visible = ownWon
			if ownWon then
				trophyScale.Scale = 0
				TweenService:Create(trophyScale, TweenInfo.new(trophyCfg.PopTime, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			end
			resetReady()
			if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
				GuiService.SelectedObject = readyButton
			end
		end
	end
	burst.Visible = trophy.Visible and stack.Visible
	if burst.Visible then
		local t = os.clock()
		local center = vase.AbsolutePosition + vase.AbsoluteSize / 2
		burst.Position = UDim2.fromOffset(center.X, center.Y)
		burstScale.Scale = panelScale.Scale * trophyScale.Scale
		burst.Rotation = (t * 360 / trophyCfg.RaySeconds) % 360
		local part = vasePart
		if part then
			part.CFrame = CFrame.Angles(0, (t * 2 * math.pi / trophyCfg.SpinSeconds) % (2 * math.pi), 0)
		end
	end
	if not stack.Visible and GuiService.SelectedObject == readyButton then
		GuiService.SelectedObject = nil
	end
end)

local function blobsValue(target: Instance): IntValue?
	local stats = target:FindFirstChild("leaderstats")
	local value = stats and stats:FindFirstChild("Blobs")
	if value and value:IsA("IntValue") then
		return value
	end
	return nil
end

local function bump(object: GuiObject)
	local scale = object:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = object
	scale.Scale = 1.5
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local function overhead(target: Instance, character: Model)
	local head = character:WaitForChild("Head", 10)
	if not head then
		return
	end
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "HeldCounter"
	billboard.Size = UDim2.fromOffset(60, 36)
	billboard.StudsOffset = Vector3.new(0, 4, 0)
	billboard.AlwaysOnTop = true
	local text = label("Count", billboard)
	text.Size = UDim2.fromScale(1, 1)
	text.TextColor3 = Color3.fromRGB(255, 190, 90)
	billboard.Parent = head

	local function total(): number
		local value = blobsValue(target)
		local held = if value and target:GetAttribute("InRound") == true then value.Value else 0
		local banked = target:GetAttribute("MatchBlobs")
		return held + (if typeof(banked) == "number" then banked else 0)
	end

	local last = 0
	local function refresh()
		local count = total()
		text.Text = tostring(count)
		billboard.Enabled = count > 0
		if count > last then
			bump(text)
		end
		last = count
	end

	local pending = false
	local function schedule()
		if pending then
			return
		end
		pending = true
		task.defer(function()
			pending = false
			refresh()
		end)
	end

	target:GetAttributeChangedSignal("MatchBlobs"):Connect(schedule)
	target:GetAttributeChangedSignal("InRound"):Connect(schedule)

	local function watchValue(value: IntValue)
		last = total()
		refresh()
		value.Changed:Connect(schedule)
	end

	local value = blobsValue(target)
	if value then
		watchValue(value)
	else
		refresh()
		task.spawn(function()
			local stats = target:WaitForChild("leaderstats", 10)
			local found = stats and stats:WaitForChild("Blobs", 10)
			if found and found:IsA("IntValue") and billboard.Parent then
				watchValue(found)
			end
		end)
	end
end

local function watchPlayer(target: Instance)
	if target:IsA("Player") then
		target.CharacterAdded:Connect(function(character: Model)
			overhead(target, character)
		end)
	end
	local character = Participants.character(target)
	if character then
		task.spawn(overhead, target, character)
	end
end

Participants.watch(watchPlayer)

local ownLast = 0
local function updateHeld()
	local value = blobsValue(player)
	local count = if value then value.Value else 0
	held.Text = tostring(count)
	heldWord.Text = if count == 1 then "Blob" else "Blobs"
	if count > ownLast then
		bump(held)
	end
	ownLast = count
end

task.spawn(function()
	local stats = player:WaitForChild("leaderstats")
	local value = stats:WaitForChild("Blobs") :: IntValue
	value.Changed:Connect(updateHeld)
	updateHeld()
end)
