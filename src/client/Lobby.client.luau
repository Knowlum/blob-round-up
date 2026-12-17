--!strict
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Participants = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Participants"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Rules = require(script.Parent:WaitForChild("Rules"))

local player = Players.LocalPlayer
local ui = Config.UI
local cfg = Config.Lobby
local images = cfg.Images
local slices = cfg.Slices

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local readyEvent = remotes:WaitForChild("LobbyReady") :: RemoteEvent
local startEvent = remotes:WaitForChild("StartMatch") :: RemoteEvent

local gui = Instance.new("ScreenGui")
gui.Name = "Lobby"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 20
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Enabled = false

local function image(name: string, parent: Instance, asset: string, position: UDim2, size: UDim2, slice: Rect?): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Image = asset
	label.Position = position
	label.Size = size
	if slice then
		label.ScaleType = Enum.ScaleType.Slice
		label.SliceCenter = slice
		label.SliceScale = cfg.SliceScale
	else
		label.ScaleType = Enum.ScaleType.Fit
	end
	label.Parent = parent
	return label
end

local function text(name: string, parent: Instance, value: string, size: number, color: Color3, position: UDim2, box: UDim2): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = ui.Font
	label.TextSize = size
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = value
	label.Position = position
	label.Size = box
	label.Parent = parent
	return label
end

local panelSize = cfg.PanelSize
local titleSize = cfg.TitleSize

local dim = Instance.new("Frame")
dim.Name = "Dim"
dim.Size = UDim2.fromScale(1, 1)
dim.BackgroundColor3 = Color3.new(0, 0, 0)
dim.BackgroundTransparency = 1
dim.BorderSizePixel = 0
dim.Parent = gui

local column = Instance.new("CanvasGroup")
column.Name = "Column"
column.AnchorPoint = Vector2.new(0.5, 0.5)
column.Position = UDim2.fromScale(0.5, 0.5)
column.Size = UDim2.fromOffset(panelSize.X, panelSize.Y + cfg.TitleRise)
column.BackgroundTransparency = 1
column.GroupTransparency = 1
column.Parent = gui

local columnScale = Instance.new("UIScale")
columnScale.Parent = column

local panel = image("Panel", column, images.Panel, UDim2.fromOffset(0, cfg.TitleRise), UDim2.fromOffset(panelSize.X, panelSize.Y), slices.Panel)

local title = image("Title", column, images.Title, UDim2.fromOffset((panelSize.X - titleSize.X) / 2, 0), UDim2.fromOffset(titleSize.X, titleSize.Y))
title.ZIndex = 2

local left = 40
local leftWidth = 440
local right = 525
local rightWidth = 505
local top = 160

text("Heading", panel, cfg.Heading, 46, cfg.Text, UDim2.fromOffset(left + 8, top), UDim2.fromOffset(300, 56))
local count = text("Count", panel, "", 32, cfg.Text, UDim2.fromOffset(left, top + 4), UDim2.fromOffset(leftWidth - 30, 56))
count.TextXAlignment = Enum.TextXAlignment.Right

local roster = Instance.new("Frame")
roster.Name = "Roster"
roster.Position = UDim2.fromOffset(left, top + 68)
roster.Size = UDim2.fromOffset(leftWidth, 360)
roster.BackgroundTransparency = 1
roster.Parent = panel
local rosterLayout = Instance.new("UIListLayout")
rosterLayout.SortOrder = Enum.SortOrder.LayoutOrder
rosterLayout.Padding = UDim.new(0, 9)
rosterLayout.Parent = roster

image("Divider", panel, images.Divider, UDim2.fromOffset(496, top + 20), UDim2.fromOffset(12, 350)).ScaleType = Enum.ScaleType.Stretch

text("HowTo", panel, cfg.HowTo, 46, cfg.Text, UDim2.fromOffset(right + 10, top), UDim2.fromOffset(rightWidth, 56))

local card = image("Story", panel, images.Instructions, UDim2.fromOffset(right, top + 68), UDim2.fromOffset(rightWidth, 112), slices.Instructions)
local story = text("Text", card, cfg.Story, 26, cfg.Headline, UDim2.fromOffset(24, 0), UDim2.new(1, -40, 1, 0))
story.TextWrapped = true

local function controlRow(index: number, icon: string, iconSize: Vector2, chipText: string): (TextLabel, ImageLabel)
	local y = top + 200 + (index - 1) * 64
	local holder = Instance.new("Frame")
	holder.Name = chipText
	holder.Position = UDim2.fromOffset(right, y)
	holder.Size = UDim2.fromOffset(rightWidth, 58)
	holder.BackgroundTransparency = 1
	holder.Parent = panel
	local glyph = image("Icon", holder, icon, UDim2.fromOffset(52, 29), UDim2.fromOffset(iconSize.X, iconSize.Y))
	glyph.AnchorPoint = Vector2.new(0.5, 0.5)
	local chip = image("Chip", holder, images.Chip, UDim2.fromOffset(118, 6), UDim2.fromOffset(104, 46), slices.Chip)
	local chipLabel = text("Text", chip, chipText, 26, cfg.Headline, UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1))
	chipLabel.TextXAlignment = Enum.TextXAlignment.Center
	local detail = text("Detail", holder, "", 25, cfg.Text, UDim2.fromOffset(240, 0), UDim2.new(1, -240, 1, 0))
	detail.TextWrapped = true
	return detail, glyph
end

local moveLine, moveIcon = controlRow(1, images.Move, Vector2.new(96, 64), "Move")
local catchLine, catchIcon = controlRow(2, images.Catch, Vector2.new(56, 56), "Catch")
local bonkLine = controlRow(3, images.Bonk, Vector2.new(60, 60), "Bonk")
bonkLine.Text = Rules.Bonk

local function updateControls()
	local set = Rules.controls()
	moveLine.Text = set.move
	catchLine.Text = set.catch
	local keyboard = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	moveIcon.Visible = keyboard
	catchIcon.Visible = keyboard
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateControls)
updateControls()

local startButton = Instance.new("ImageButton")
startButton.Name = "Start"
startButton.AnchorPoint = Vector2.new(0.5, 0)
startButton.Position = UDim2.fromOffset(panelSize.X / 2, 552)
startButton.Size = UDim2.fromOffset(cfg.StartSize.X, cfg.StartSize.Y)
startButton.BackgroundTransparency = 1
startButton.Image = images.Start
startButton.ScaleType = Enum.ScaleType.Fit
startButton.Parent = panel
local startLabel = text("Text", startButton, cfg.StartText, 52, ui.ButtonText, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0.88, 0))
startLabel.TextXAlignment = Enum.TextXAlignment.Center

Sounds.hoverOn(startButton)
startButton.Activated:Connect(function()
	if not startButton.Active then
		return
	end
	Sounds.click()
	startButton.Active = false
	startButton.AutoButtonColor = false
	startLabel.Text = "Starting..."
	startEvent:FireServer()
end)

type Row = { frame: ImageLabel, avatar: ImageLabel, name: TextLabel, word: TextLabel, toggle: ImageButton, on: boolean, owner: Instance? }
local rows: { Row } = {}
local headshots: { [number]: string } = {}

local function setToggle(row: Row, on: boolean)
	row.on = on
	row.toggle.Image = if on then images.SwitchOn else images.SwitchOff
end

for i = 1, Config.Player.MaxPlayers do
	local frame = image("Row" .. i, roster, images.WaitingRow, UDim2.new(), UDim2.new(1, 0, 0, 52), slices.WaitingRow)
	frame.LayoutOrder = i

	local avatar = Instance.new("ImageLabel")
	avatar.Name = "Avatar"
	avatar.AnchorPoint = Vector2.new(0, 0.5)
	avatar.Position = UDim2.new(0, 12, 0.5, 0)
	avatar.Size = UDim2.fromOffset(52, 52)
	avatar.BackgroundTransparency = 1
	avatar.Parent = frame

	local name = text("Name", frame, cfg.Waiting, 26, cfg.Muted, UDim2.fromOffset(28, 0), UDim2.new(1, -200, 1, 0))
	name.TextTruncate = Enum.TextTruncate.AtEnd

	local word = text("Ready", frame, cfg.ReadyWord, 22, cfg.Headline, UDim2.new(1, -160, 0, 0), UDim2.new(0, 70, 1, 0))
	word.TextXAlignment = Enum.TextXAlignment.Right

	local toggle = Instance.new("ImageButton")
	toggle.Name = "Switch"
	toggle.AnchorPoint = Vector2.new(1, 0.5)
	toggle.Position = UDim2.new(1, -8, 0.5, 0)
	toggle.Size = UDim2.fromOffset(78, 42)
	toggle.BackgroundTransparency = 1
	toggle.ScaleType = Enum.ScaleType.Fit
	toggle.AutoButtonColor = false
	toggle.Parent = frame

	local row: Row = { frame = frame, avatar = avatar, name = name, word = word, toggle = toggle, on = false, owner = nil }
	setToggle(row, false)
	table.insert(rows, row)

	Sounds.hoverOn(toggle)
	toggle.Activated:Connect(function()
		if row.owner ~= player then
			return
		end
		Sounds.click()
		local value = not row.on
		setToggle(row, value)
		readyEvent:FireServer(value)
	end)
end

local function portrait(target: Instance, row: Row)
	row.avatar.Image = ""
	local head = target:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return
	end
	local view = Instance.new("ViewportFrame")
	view.Name = "Portrait"
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(170, 170, 170)
	view.LightColor = Color3.new(1, 1, 1)
	view.LightDirection = Vector3.new(-0.4, -0.6, 1)
	local copy = head:Clone()
	for _, item in copy:GetChildren() do
		if not (item:IsA("Decal") or item:IsA("SpecialMesh") or item:IsA("SurfaceAppearance")) then
			item:Destroy()
		end
	end
	copy.Anchored = true
	copy.CFrame = CFrame.new()
	copy.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 0.1, -copy.Size.Y * 3.4), Vector3.zero)
	camera.Parent = view
	view.CurrentCamera = camera
	view.Parent = row.avatar
end

local function headshot(target: Instance, row: Row)
	local old = row.avatar:FindFirstChild("Portrait")
	if old then
		old:Destroy()
	end
	if not target:IsA("Player") then
		portrait(target, row)
		return
	end
	local cached = headshots[target.UserId]
	if cached then
		row.avatar.Image = cached
		return
	end
	row.avatar.Image = ""
	task.spawn(function()
		local ok, content = pcall(function()
			return Players:GetUserThumbnailAsync(target.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		end)
		if ok then
			headshots[target.UserId] = content
			if row.owner == target then
				row.avatar.Image = content
			end
		end
	end)
end

local function refreshRows()
	local present = Participants.list()
	count.Text = string.format("%d / %d", math.min(#present, #rows), #rows)
	for i, row in rows do
		local owner = present[i]
		local changed = row.owner ~= owner
		row.owner = owner
		local own = owner == player
		row.toggle.Visible = owner ~= nil
		row.toggle.Active = own
		row.toggle.Selectable = own
		row.word.Visible = owner ~= nil
		row.avatar.Visible = owner ~= nil
		if owner then
			row.frame.Image = images.PlayerRow
			row.frame.SliceCenter = slices.PlayerRow
			row.frame.Size = UDim2.new(1, 0, 0, 64)
			row.name.Text = Participants.displayName(owner)
			row.name.TextColor3 = cfg.Text
			row.name.Position = UDim2.fromOffset(78, 0)
			if changed then
				headshot(owner, row)
			end
			setToggle(row, owner:GetAttribute("LobbyReady") == true)
		else
			row.frame.Image = images.WaitingRow
			row.frame.SliceCenter = slices.WaitingRow
			row.frame.Size = UDim2.new(1, 0, 0, 52)
			row.name.Text = cfg.Waiting
			row.name.TextColor3 = cfg.Muted
			row.name.Position = UDim2.fromOffset(28, 0)
			setToggle(row, false)
		end
	end
end

local watched: { [Instance]: RBXScriptConnection } = {}

local function watch(target: Instance)
	watched[target] = target:GetAttributeChangedSignal("LobbyReady"):Connect(refreshRows)
	refreshRows()
end

Participants.watch(watch, function(target: Instance)
	local connection = watched[target]
	if connection then
		connection:Disconnect()
		watched[target] = nil
	end
	task.defer(refreshRows)
end)

local function fit()
	local camera = workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(1280, ui.CardReferenceHeight)
	local size = column.Size
	columnScale.Scale = math.min(viewport.Y * cfg.ScreenFill / size.Y.Offset, viewport.X * cfg.ScreenFill / size.X.Offset, ui.CardMaxScale)
end

local function watchCamera()
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end
	fit()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
watchCamera()

local fadeInfo = TweenInfo.new(cfg.FadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local showing = false
local token = 0

local function setShown(visible: boolean)
	if visible == showing then
		return
	end
	showing = visible
	token += 1
	local mine = token
	if visible then
		startButton.Active = true
		startButton.AutoButtonColor = true
		startLabel.Text = cfg.StartText
		refreshRows()
		gui.Enabled = true
		TweenService:Create(dim, fadeInfo, { BackgroundTransparency = cfg.DimTransparency }):Play()
		TweenService:Create(column, fadeInfo, { GroupTransparency = 0 }):Play()
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = startButton
		end
	else
		TweenService:Create(dim, fadeInfo, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(column, fadeInfo, { GroupTransparency = 1 }):Play()
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(gui) then
			GuiService.SelectedObject = nil
		end
		task.delay(cfg.FadeTime, function()
			if mine == token then
				gui.Enabled = false
			end
		end)
	end
end

local function onState()
	setShown(workspace:GetAttribute("RoundState") == "Lobby")
end

gui.Parent = player:WaitForChild("PlayerGui")
workspace:GetAttributeChangedSignal("RoundState"):Connect(onState)
onState()
