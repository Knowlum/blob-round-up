--!strict
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))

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

local gui = Instance.new("ScreenGui")
gui.Name = "HUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false

local status = label("Status", gui)
status.AnchorPoint = Vector2.new(0.5, 0)
status.Position = UDim2.new(0.5, 0, 0, 8)
status.Size = UDim2.fromOffset(420, 48)

local notice = label("Notice", gui)
notice.AnchorPoint = Vector2.new(0.5, 0)
notice.Position = UDim2.new(0.5, 0, 0, 58)
notice.Size = UDim2.fromOffset(520, 30)
notice.TextColor3 = Color3.fromRGB(255, 225, 140)
notice.Text = "Round in progress: you'll join the next one"
notice.Visible = false

local held = label("Held", gui)
held.AnchorPoint = Vector2.new(0, 0)
held.Position = UDim2.fromOffset(16, 8)
held.Size = UDim2.fromOffset(200, 40)
held.TextXAlignment = Enum.TextXAlignment.Left

local panel = Instance.new("Frame")
panel.Name = "Results"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(360, 80)
panel.AutomaticSize = Enum.AutomaticSize.Y
panel.BackgroundColor3 = Color3.fromRGB(30, 32, 40)
panel.BackgroundTransparency = 0.15
panel.Visible = false
panel.Parent = gui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 16)
panelCorner.Parent = panel

local panelPadding = Instance.new("UIPadding")
panelPadding.PaddingTop = UDim.new(0, 12)
panelPadding.PaddingBottom = UDim.new(0, 16)
panelPadding.PaddingLeft = UDim.new(0, 20)
panelPadding.PaddingRight = UDim.new(0, 20)
panelPadding.Parent = panel

local panelLayout = Instance.new("UIListLayout")
panelLayout.SortOrder = Enum.SortOrder.LayoutOrder
panelLayout.Padding = UDim.new(0, 6)
panelLayout.Parent = panel

local title = label("Title", panel)
title.Size = UDim2.new(1, 0, 0, 44)
title.Text = "Winners"
title.LayoutOrder = 0

gui.Parent = player:WaitForChild("PlayerGui")

local placeColors = {
	[1] = Color3.fromRGB(255, 215, 70),
	[2] = Color3.fromRGB(210, 215, 225),
	[3] = Color3.fromRGB(225, 150, 90),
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

local function showResults()
	for _, child in panel:GetChildren() do
		if child:IsA("TextLabel") and child ~= title then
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
		local row = label("Row" .. i, panel)
		row.Size = UDim2.new(1, 0, 0, 34)
		row.LayoutOrder = i
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.Text = string.format("%s   %s   %d", ordinal(entry.place), entry.name, entry.score)
		row.TextColor3 = placeColors[entry.place] or Color3.new(1, 1, 1)
	end
end

local resultsShownAt = 0

local function updateState()
	local state = workspace:GetAttribute("RoundState")
	if state == "Results" then
		showResults()
		if not panel.Visible and resultsShownAt == 0 then
			resultsShownAt = os.clock() + Config.RoundFX.ResultsDelay
		end
	else
		resultsShownAt = 0
		panel.Visible = false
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
	if state == "Lobby" then
		local round = workspace:GetAttribute("Round")
		local rounds = workspace:GetAttribute("Rounds")
		local roundText = if typeof(round) == "number" and typeof(rounds) == "number"
			then string.format("Round %d of %d", round, rounds)
			else "Round"
		status.Text = if left then roundText else "Waiting for players"
	elseif state == "Play" then
		status.Text = if left then string.format("%d:%02d", left // 60, left % 60) else ""
	elseif state == "Results" then
		status.Text = if left then "Next match in " .. left else ""
	else
		status.Text = ""
	end
	notice.Visible = state == "Play" and player:GetAttribute("InRound") ~= true
	held.Visible = state ~= "Lobby"
	if resultsShownAt > 0 and os.clock() >= resultsShownAt then
		resultsShownAt = 0
		panel.Visible = state == "Results"
	end
end)

local function blobsValue(target: Player): IntValue?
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

local function overhead(target: Player, character: Model)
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

	local function refresh(previous: number?)
		local value = blobsValue(target)
		local count = if value then value.Value else 0
		text.Text = tostring(count)
		billboard.Enabled = count > 0
		if previous and count > previous then
			bump(text)
		end
	end

	local last = 0
	local function watchValue(value: IntValue)
		last = value.Value
		refresh()
		value.Changed:Connect(function()
			local previous = last
			last = value.Value
			refresh(previous)
		end)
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

local function watchPlayer(target: Player)
	target.CharacterAdded:Connect(function(character: Model)
		overhead(target, character)
	end)
	if target.Character then
		task.spawn(overhead, target, target.Character)
	end
end

Players.PlayerAdded:Connect(watchPlayer)
for _, target in Players:GetPlayers() do
	watchPlayer(target)
end

local ownLast = 0
local function updateHeld()
	local value = blobsValue(player)
	local count = if value then value.Value else 0
	held.Text = "Blobs: " .. count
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
