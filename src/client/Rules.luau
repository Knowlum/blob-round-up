--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local ui = Config.UI

local controls = {
	[Enum.PreferredInput.KeyboardAndMouse] = { move = "WASD or arrow keys", catch = "Space or left click" },
	[Enum.PreferredInput.Gamepad] = { move = "Left stick", catch = "X button" },
	[Enum.PreferredInput.Touch] = { move = "Thumbstick", catch = "Swing button" },
}

local Rules = {}

Rules.Bonk = "Swing at another player to steal blobs."

function Rules.controls(): { move: string, catch: string }
	return controls[UserInputService.PreferredInput] or controls[Enum.PreferredInput.KeyboardAndMouse]
end

function Rules.build(parent: Instance, order: number, textSize: number?): Frame
	local size = textSize or 20
	local rows = Instance.new("Frame")
	rows.Name = "Rows"
	rows.LayoutOrder = order
	rows.Size = UDim2.fromOffset(0, 0)
	rows.AutomaticSize = Enum.AutomaticSize.XY
	rows.BackgroundTransparency = 1

	local rowsLayout = Instance.new("UIListLayout")
	rowsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rowsLayout.Padding = UDim.new(0, 5)
	rowsLayout.Parent = rows

	local function row(name: string, index: number): TextLabel
		local frame = Instance.new("Frame")
		frame.Name = name
		frame.LayoutOrder = index
		frame.Size = UDim2.fromOffset(0, size + 8)
		frame.AutomaticSize = Enum.AutomaticSize.X
		frame.BackgroundTransparency = 1
		frame.Parent = rows
		local line = Instance.new("UIListLayout")
		line.FillDirection = Enum.FillDirection.Horizontal
		line.VerticalAlignment = Enum.VerticalAlignment.Center
		line.SortOrder = Enum.SortOrder.LayoutOrder
		line.Padding = UDim.new(0, 14)
		line.Parent = frame
		local chip = Instance.new("TextLabel")
		chip.Name = "Chip"
		chip.LayoutOrder = 1
		chip.Size = UDim2.fromOffset(math.floor(size * 3.6), size + 8)
		chip.BackgroundColor3 = ui.Chip
		chip.Font = ui.Font
		chip.TextSize = size
		chip.TextColor3 = ui.Purple
		chip.Text = name
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0, 6)
		round.Parent = chip
		chip.Parent = frame
		local detail = Instance.new("TextLabel")
		detail.Name = "Detail"
		detail.LayoutOrder = 2
		detail.Size = UDim2.new(0, 0, 1, 0)
		detail.AutomaticSize = Enum.AutomaticSize.X
		detail.BackgroundTransparency = 1
		detail.Font = ui.Font
		detail.TextSize = size
		detail.TextColor3 = ui.Ink
		detail.TextXAlignment = Enum.TextXAlignment.Left
		detail.Parent = frame
		return detail
	end

	local moveLine = row("Move", 1)
	local catchLine = row("Catch", 2)
	row("Bonk", 3).Text = Rules.Bonk

	local function update()
		local set = Rules.controls()
		moveLine.Text = set.move
		catchLine.Text = set.catch
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(update)
	update()

	rows.Parent = parent
	return rows
end

return Rules
