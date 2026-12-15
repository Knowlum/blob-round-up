--!strict
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local player = Players.LocalPlayer
local font = Enum.Font.FredokaOne

local controls = {
	[Enum.PreferredInput.KeyboardAndMouse] = { move = "WASD or arrow keys", catch = "Space or left click" },
	[Enum.PreferredInput.Gamepad] = { move = "Left stick", catch = "X button" },
	[Enum.PreferredInput.Touch] = { move = "Thumbstick", catch = "Swing button" },
}

local gui = Instance.new("ScreenGui")
gui.Name = "Help"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10

local card = Instance.new("Frame")
card.Name = "Card"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.5)
card.Size = UDim2.new(0, 440, 0, 0)
card.AutomaticSize = Enum.AutomaticSize.Y
card.BackgroundColor3 = Color3.fromRGB(30, 32, 40)
card.BackgroundTransparency = 0.1
card.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 16)
corner.Parent = card

local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 16)
padding.PaddingBottom = UDim.new(0, 18)
padding.PaddingLeft = UDim.new(0, 24)
padding.PaddingRight = UDim.new(0, 24)
padding.Parent = card

local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.Padding = UDim.new(0, 10)
layout.Parent = card

local function line(name: string, order: number, size: number, color: Color3): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.LayoutOrder = order
	text.BackgroundTransparency = 1
	text.Font = font
	text.TextSize = size
	text.TextColor3 = color
	text.TextWrapped = true
	text.Size = UDim2.new(1, 0, 0, 0)
	text.AutomaticSize = Enum.AutomaticSize.Y
	text.Parent = card
	return text
end

local white = Color3.new(1, 1, 1)
local soft = Color3.fromRGB(200, 205, 220)
local gold = Color3.fromRGB(255, 215, 70)

line("Title", 1, 36, gold).Text = "Blob Round-Up"
line("Goal", 2, 22, white).Text = "Catch more blobs than anyone before time runs out."
local moveLine = line("Move", 3, 20, soft)
local catchLine = line("Catch", 4, 20, soft)
line("Bonk", 5, 20, soft).Text = string.format(
	"Swing at another player to bonk them: they drop %d blobs.",
	Config.Bonk.BlobsDropped
)

local play = Instance.new("TextButton")
play.Name = "Play"
play.LayoutOrder = 6
play.Size = UDim2.fromOffset(180, 50)
play.BackgroundColor3 = Color3.fromRGB(110, 200, 110)
play.Font = font
play.TextSize = 28
play.TextColor3 = white
play.Text = "Play"
play.Parent = card

local playCorner = Instance.new("UICorner")
playCorner.CornerRadius = UDim.new(0, 12)
playCorner.Parent = play

local reopen = Instance.new("TextButton")
reopen.Name = "Reopen"
reopen.Position = UDim2.fromOffset(16, 56)
reopen.Size = UDim2.fromOffset(40, 40)
reopen.BackgroundColor3 = Color3.fromRGB(30, 32, 40)
reopen.BackgroundTransparency = 0.2
reopen.Font = font
reopen.TextSize = 26
reopen.TextColor3 = white
reopen.Text = "?"
reopen.Parent = gui

local reopenCorner = Instance.new("UICorner")
reopenCorner.CornerRadius = UDim.new(1, 0)
reopenCorner.Parent = reopen

local function updateControls()
	local set = controls[UserInputService.PreferredInput] or controls[Enum.PreferredInput.KeyboardAndMouse]
	moveLine.Text = "Move: " .. set.move
	catchLine.Text = "Catch: " .. set.catch
	if card.Visible and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = play
	end
end

local function show(visible: boolean)
	card.Visible = visible
	reopen.Visible = not visible
	if visible then
		updateControls()
	elseif GuiService.SelectedObject == play then
		GuiService.SelectedObject = nil
	end
end

play.Activated:Connect(function()
	show(false)
end)
reopen.Activated:Connect(function()
	show(true)
end)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateControls)

gui.Parent = player:WaitForChild("PlayerGui")
show(not (RunService:IsStudio() and workspace:GetAttribute("SkipHelpCard") == true))
