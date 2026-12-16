--!strict
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))
local Rules = require(script.Parent:WaitForChild("Rules"))

local player = Players.LocalPlayer
local ui = Config.UI

local gui = Instance.new("ScreenGui")
gui.Name = "Help"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 10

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

local card = Instance.new("Frame")
card.Name = "Card"
card.AnchorPoint = Vector2.new(0.5, 1)
card.Position = UDim2.new(0.5, 0, 1, -ui.CardMargin)
card.Size = UDim2.fromOffset(ui.CardWidth, 0)
card.AutomaticSize = Enum.AutomaticSize.Y
card.BackgroundColor3 = ui.Cream
corner(card, UDim.new(0, 22))
border(card)
card.Parent = gui

local cardScale = Instance.new("UIScale")
cardScale.Parent = card

local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 10)
padding.PaddingBottom = UDim.new(0, 14)
padding.PaddingLeft = UDim.new(0, 20)
padding.PaddingRight = UDim.new(0, 20)
padding.Parent = card

local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.Padding = UDim.new(0, 6)
layout.Parent = card

local title = text("Title", card, 1, 40, ui.Purple)
title.Text = "Blob Round-Up"
text("Goal", card, 2, 20, ui.Ink).Text = "Catch the most blobs before time runs out."

Rules.build(card, 3)

local play = Instance.new("TextButton")
play.Name = "Play"
play.LayoutOrder = 4
play.Size = UDim2.fromOffset(236, 46)
play.BackgroundColor3 = ui.Button
play.AutoButtonColor = true
play.Font = ui.Font
play.TextSize = 30
play.TextColor3 = ui.ButtonText
play.Text = "Play"
corner(play, UDim.new(0, 14))
play.Parent = card

local reopen = Instance.new("TextButton")
reopen.Name = "Reopen"
reopen.AnchorPoint = Vector2.new(1, 0.5)
reopen.Size = UDim2.fromOffset(ui.HelpButtonSize, ui.HelpButtonSize)
reopen.BackgroundColor3 = ui.Cream
reopen.Font = ui.Font
reopen.TextSize = 30
reopen.TextColor3 = ui.Purple
reopen.Text = "?"
corner(reopen, UDim.new(0, 12))
border(reopen)
reopen.Parent = gui

local function placeOnScreen()
	local inset = GuiService.TopbarInset
	local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, ui.CardReferenceHeight)
	local height = if inset.Height > 0 then inset.Max.Y else ui.TopbarHeight
	local right = if inset.Width > 0 then inset.Max.X else viewport.X
	reopen.Position = UDim2.fromOffset(right - ui.EdgeMargin, height / 2)
	cardScale.Scale = math.clamp(viewport.Y / ui.CardReferenceHeight, ui.CardMinScale, ui.CardMaxScale)
end

GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(placeOnScreen)
local function watchCamera()
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(placeOnScreen)
	end
	placeOnScreen()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
watchCamera()

local function updateControls()
	if card.Visible and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = play
	end
end

local open = false

local function inLobby(): boolean
	return workspace:GetAttribute("RoundState") == "Lobby"
end

local function refresh()
	card.Visible = open and not inLobby()
	reopen.Visible = not open and not inLobby()
	if not card.Visible and GuiService.SelectedObject == play then
		GuiService.SelectedObject = nil
	end
end

local function show(visible: boolean)
	open = visible and not inLobby()
	refresh()
	if card.Visible then
		Sounds.open()
		updateControls()
	elseif GuiService.SelectedObject == play then
		GuiService.SelectedObject = nil
	end
end

Sounds.hoverOn(play)
Sounds.hoverOn(reopen)
play.Activated:Connect(function()
	Sounds.click()
	show(false)
end)
reopen.Activated:Connect(function()
	show(true)
end)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateControls)

gui.Parent = player:WaitForChild("PlayerGui")
workspace:GetAttributeChangedSignal("RoundState"):Connect(function()
	if inLobby() then
		open = false
	end
	refresh()
end)
show(not inLobby() and not (RunService:IsStudio() and workspace:GetAttribute("SkipHelpCard") == true))
