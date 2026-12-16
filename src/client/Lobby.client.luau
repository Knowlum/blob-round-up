--!strict
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Rules = require(script.Parent:WaitForChild("Rules"))

local player = Players.LocalPlayer
local ui = Config.UI
local cfg = Config.Lobby

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local readyEvent = remotes:WaitForChild("LobbyReady") :: RemoteEvent
local startEvent = remotes:WaitForChild("StartMatch") :: RemoteEvent

local gui = Instance.new("ScreenGui")
gui.Name = "Lobby"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 20
gui.Enabled = false

local function corner(parent: Instance, radius: UDim)
	local round = Instance.new("UICorner")
	round.CornerRadius = radius
	round.Parent = parent
end

local function border(parent: Instance)
	local stroke = Instance.new("UIStroke")
	stroke.Color = ui.Border
	stroke.Thickness = ui.BorderThickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
end

local function list(parent: Instance, gap: number)
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, gap)
	layout.Parent = parent
	return layout
end

local function pad(parent: Instance, vertical: number, horizontal: number)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, vertical)
	padding.PaddingBottom = UDim.new(0, vertical)
	padding.PaddingLeft = UDim.new(0, horizontal)
	padding.PaddingRight = UDim.new(0, horizontal)
	padding.Parent = parent
end

local function text(name: string, parent: Instance, order: number, size: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.LayoutOrder = order
	label.BackgroundTransparency = 1
	label.Font = ui.Font
	label.TextSize = size
	label.TextColor3 = color
	label.Size = UDim2.new(1, 0, 0, size + 6)
	label.Parent = parent
	return label
end

local function section(name: string, parent: Instance, order: number, tinted: boolean): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.LayoutOrder = order
	frame.Size = UDim2.new(1, 0, 0, 0)
	frame.AutomaticSize = Enum.AutomaticSize.Y
	frame.BackgroundColor3 = ui.Chip
	frame.BackgroundTransparency = if tinted then cfg.SectionTransparency else 1
	corner(frame, UDim.new(0, 14))
	frame.Parent = parent
	return frame
end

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
column.Size = UDim2.fromOffset(cfg.Width, 0)
column.AutomaticSize = Enum.AutomaticSize.Y
column.BackgroundTransparency = 1
column.GroupTransparency = 1
column.Parent = gui
pad(column, 4, 4)

local columnScale = Instance.new("UIScale")
columnScale.Parent = column

local body = Instance.new("Frame")
body.Name = "Card"
body.Size = UDim2.new(1, 0, 0, 0)
body.AutomaticSize = Enum.AutomaticSize.Y
body.BackgroundColor3 = ui.Cream
corner(body, UDim.new(0, 24))
border(body)
body.Parent = column
list(body, 8)
local bodyPad = Instance.new("UIPadding")
bodyPad.PaddingTop = UDim.new(0, 8)
bodyPad.PaddingBottom = UDim.new(0, 18)
bodyPad.PaddingLeft = UDim.new(0, 20)
bodyPad.PaddingRight = UDim.new(0, 20)
bodyPad.Parent = body

local title = text("Title", body, 1, 48, ui.Purple)
title.Text = cfg.Title

local subtitle = text("Subtitle", body, 2, 22, ui.Ink)
subtitle.Text = cfg.Subtitle
subtitle.Size = UDim2.new(1, 0, 0, 22)

local playersCard = section("Players", body, 3, false)
list(playersCard, 4)

type Row = { frame: Frame, name: TextLabel, toggle: TextButton, knob: Frame, on: boolean?, owner: Player? }
local rows: { Row } = {}

local function setToggle(row: Row, on: boolean, animate: boolean)
	if row.on == on then
		return
	end
	row.on = on
	local goal = {
		Position = if on then UDim2.new(1, -3, 0.5, 0) else UDim2.new(0, 3, 0.5, 0),
		AnchorPoint = if on then Vector2.new(1, 0.5) else Vector2.new(0, 0.5),
	}
	local color = if on then cfg.ToggleOn else cfg.ToggleOff
	if animate then
		local info = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(row.knob, info, goal):Play()
		TweenService:Create(row.toggle, info, { BackgroundColor3 = color }):Play()
	else
		row.knob.Position = goal.Position
		row.knob.AnchorPoint = goal.AnchorPoint
		row.toggle.BackgroundColor3 = color
	end
end

for i = 1, Config.Player.MaxPlayers do
	local frame = Instance.new("Frame")
	frame.Name = "Row" .. i
	frame.LayoutOrder = i
	frame.Size = UDim2.new(1, 0, 0, cfg.RowHeight)
	frame.BackgroundColor3 = ui.Chip
	frame.BackgroundTransparency = 1
	corner(frame, UDim.new(0, 10))
	frame.Parent = playersCard
	local rowPad = Instance.new("UIPadding")
	rowPad.PaddingLeft = UDim.new(0, 12)
	rowPad.PaddingRight = UDim.new(0, 8)
	rowPad.Parent = frame

	local name = Instance.new("TextLabel")
	name.Name = "Name"
	name.Size = UDim2.new(1, -90, 1, 0)
	name.BackgroundTransparency = 1
	name.Font = ui.Font
	name.TextSize = 22
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.Parent = frame

	local toggle = Instance.new("TextButton")
	toggle.Name = "Ready"
	toggle.AnchorPoint = Vector2.new(1, 0.5)
	toggle.Position = UDim2.fromScale(1, 0.5)
	toggle.Size = UDim2.fromOffset(58, 30)
	toggle.BackgroundColor3 = cfg.ToggleOff
	toggle.AutoButtonColor = false
	toggle.Text = ""
	corner(toggle, UDim.new(1, 0))
	toggle.Parent = frame

	local knob = Instance.new("Frame")
	knob.Name = "Knob"
	knob.AnchorPoint = Vector2.new(0, 0.5)
	knob.Position = UDim2.new(0, 3, 0.5, 0)
	knob.Size = UDim2.fromOffset(24, 24)
	knob.BackgroundColor3 = Color3.new(1, 1, 1)
	corner(knob, UDim.new(1, 0))
	knob.Parent = toggle

	local row: Row = { frame = frame, name = name, toggle = toggle, knob = knob, on = nil, owner = nil }
	setToggle(row, false, false)
	table.insert(rows, row)

	Sounds.hoverOn(toggle)
	toggle.Activated:Connect(function()
		if row.owner ~= player then
			return
		end
		Sounds.click()
		local value = not row.on
		setToggle(row, value, true)
		readyEvent:FireServer(value)
	end)
end

local rulesCard = section("Rules", body, 4, true)
pad(rulesCard, 10, 16)
list(rulesCard, 2)
text("Story", rulesCard, 1, 20, ui.Purple).Text = cfg.Story
local goal = text("Goal", rulesCard, 2, 20, ui.Purple)
goal.Text = cfg.Goal
local gap = Instance.new("Frame")
gap.Name = "Gap"
gap.LayoutOrder = 3
gap.Size = UDim2.fromOffset(0, 6)
gap.BackgroundTransparency = 1
gap.Parent = rulesCard
Rules.build(rulesCard, 4, 18)

local startButton = Instance.new("TextButton")
startButton.Name = "Start"
startButton.LayoutOrder = 5
startButton.Size = UDim2.fromOffset(256, 50)
startButton.BackgroundColor3 = ui.Button
startButton.Font = ui.Font
startButton.TextSize = 30
startButton.TextColor3 = ui.ButtonText
startButton.Text = cfg.StartText
corner(startButton, UDim.new(0, 14))
startButton.Parent = body

Sounds.hoverOn(startButton)
startButton.Activated:Connect(function()
	if not startButton.Active then
		return
	end
	Sounds.click()
	startButton.Active = false
	startButton.AutoButtonColor = false
	startButton.Text = "Starting..."
	startEvent:FireServer()
end)

local function refreshRows()
	local present = Players:GetPlayers()
	for i, row in rows do
		local owner = present[i]
		row.owner = owner
		local own = owner == player
		row.frame.BackgroundTransparency = if own then 0.35 else 1
		row.toggle.Visible = owner ~= nil
		row.toggle.Active = own
		row.toggle.Selectable = own
		if owner then
			row.name.Text = owner.DisplayName
			row.name.TextColor3 = ui.Ink
			setToggle(row, owner:GetAttribute("LobbyReady") == true, true)
		else
			row.name.Text = cfg.Waiting
			row.name.TextColor3 = cfg.Muted
			setToggle(row, false, false)
		end
	end
end

local watched: { [Player]: RBXScriptConnection } = {}

local function watch(target: Player)
	watched[target] = target:GetAttributeChangedSignal("LobbyReady"):Connect(refreshRows)
	refreshRows()
end

Players.PlayerAdded:Connect(watch)
Players.PlayerRemoving:Connect(function(target: Player)
	local connection = watched[target]
	if connection then
		connection:Disconnect()
		watched[target] = nil
	end
	task.defer(refreshRows)
end)
for _, target in Players:GetPlayers() do
	watch(target)
end

local function fit()
	local camera = workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(1280, ui.CardReferenceHeight)
	local current = columnScale.Scale
	local height = column.AbsoluteSize.Y / current
	local width = column.AbsoluteSize.X / current
	if height <= 0 or width <= 0 then
		return
	end
	local scale = math.min(viewport.Y * cfg.ScreenFill / height, viewport.X * cfg.ScreenFill / width, ui.CardMaxScale)
	if math.abs(scale - current) > 0.001 then
		columnScale.Scale = scale
	end
end

column:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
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
		startButton.Text = cfg.StartText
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
