--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Sounds = require(script.Parent:WaitForChild("Sounds"))

local fx = Config.RoundFX
local player = Players.LocalPlayer
local font = Enum.Font.FredokaOne

local gui = Instance.new("ScreenGui")
gui.Name = "RoundFX"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5

local border = Instance.new("Frame")
border.Name = "Border"
border.Size = UDim2.fromScale(1, 1)
border.BackgroundTransparency = 1
border.Parent = gui

local edges: { Frame } = {}

local function edge(name: string, anchor: Vector2, position: UDim2, size: UDim2, rotation: number)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = anchor
	frame.Position = position
	frame.Size = size
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = rotation
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Parent = frame
	frame.Parent = border
	table.insert(edges, frame)
end

local t = fx.BorderThickness
edge("Top", Vector2.new(0, 0), UDim2.fromScale(0, 0), UDim2.fromScale(1, t), 90)
edge("Bottom", Vector2.new(0, 1), UDim2.fromScale(0, 1), UDim2.fromScale(1, t), -90)
edge("Left", Vector2.new(0, 0), UDim2.fromScale(0, 0), UDim2.fromScale(t, 1), 0)
edge("Right", Vector2.new(1, 0), UDim2.fromScale(1, 0), UDim2.fromScale(t, 1), 180)

local flash = Instance.new("Frame")
flash.Name = "Flash"
flash.Size = UDim2.fromScale(1, 1)
flash.BackgroundColor3 = Color3.new(1, 1, 1)
flash.BackgroundTransparency = 1
flash.BorderSizePixel = 0
flash.Parent = gui

local function bigText(name: string): (TextLabel, UIStroke)
	local text = Instance.new("TextLabel")
	text.Name = name
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.Position = UDim2.fromScale(0.5, 0.45)
	text.BackgroundTransparency = 1
	text.Font = font
	text.TextScaled = true
	text.TextTransparency = 1
	text.TextColor3 = Color3.new(1, 1, 1)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(60, 40, 20)
	stroke.Transparency = 1
	stroke.Parent = text
	text.Parent = gui
	return text, stroke
end

local endText, endStroke = bigText("RoundEnd")
endText.Text = "ROUND END!"

local countText, countStroke = bigText("Count")
countText.Size = UDim2.fromScale(0.3, 0.22)
countText.TextColor3 = fx.TextColor

local ready = Instance.new("Frame")
ready.Name = "Ready"
ready.AnchorPoint = Vector2.new(0.5, 0.5)
ready.Position = UDim2.fromScale(0.5, 0.45)
ready.Size = UDim2.fromScale(1, 0.14)
ready.BackgroundTransparency = 1
ready.Parent = gui

local readyLayout = Instance.new("UIListLayout")
readyLayout.FillDirection = Enum.FillDirection.Horizontal
readyLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
readyLayout.VerticalAlignment = Enum.VerticalAlignment.Center
readyLayout.SortOrder = Enum.SortOrder.LayoutOrder
readyLayout.Parent = ready

gui.Parent = player:WaitForChild("PlayerGui")

local function tween(instance: Instance, time: number, props: { [string]: any }, style: Enum.EasingStyle?, direction: Enum.EasingDirection?)
	local info = TweenInfo.new(time, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
	local playing = TweenService:Create(instance, info, props)
	playing:Play()
	return playing
end

local function setBorder(opacity: number)
	for _, frame in edges do
		frame.BackgroundTransparency = 1 - opacity
	end
end

local function clearReady()
	for _, child in ready:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
end

local function showReady(round: number)
	clearReady()
	countText.TextTransparency = 1
	countStroke.Transparency = 1
	local phrase = string.format("Round %d Get Ready!", round)
	local count = #phrase
	local step = if count > 1 then (fx.LetterTime - fx.LetterPop) / (count - 1) else 0
	for i = 1, count do
		local char = string.sub(phrase, i, i)
		local letter = Instance.new("TextLabel")
		letter.Name = "Letter" .. i
		letter.LayoutOrder = i
		letter.BackgroundTransparency = 1
		letter.Font = font
		letter.TextSize = 72
		letter.Text = char
		letter.TextColor3 = fx.TextColor
		letter.AutomaticSize = Enum.AutomaticSize.X
		letter.Size = UDim2.new(0, if char == " " then 24 else 0, 1, 0)
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 3
		stroke.Color = Color3.fromRGB(60, 40, 20)
		stroke.Parent = letter
		local scale = Instance.new("UIScale")
		scale.Scale = 0
		scale.Parent = letter
		letter.Parent = ready
		task.delay((i - 1) * step, function()
			if scale.Parent then
				tween(scale, fx.LetterPop, { Scale = 1 }, Enum.EasingStyle.Back)
				if char ~= " " then
					Sounds.letterPop()
				end
			end
		end)
	end
end

local function showCount(text: string)
	clearReady()
	countText.Text = text
	countText.TextTransparency = 0
	countStroke.Transparency = 0
	countText.Size = UDim2.fromScale(0.45, 0.33)
	tween(countText, 0.25, { Size = UDim2.fromScale(0.3, 0.22) }, Enum.EasingStyle.Back)
end

local function hideCount()
	tween(countText, 0.2, { TextTransparency = 1 })
	tween(countStroke, 0.2, { Transparency = 1 })
end

local function playRoundEnd()
	Sounds.roundEnd()
	setBorder(0)
	flash.BackgroundTransparency = 0
	tween(flash, fx.FlashTime, { BackgroundTransparency = 1 })
	task.delay(fx.EndTextDelay, function()
		endText.Size = UDim2.fromScale(1, 1)
		endText.TextTransparency = 1
		endText.TextColor3 = Color3.new(1, 1, 1)
		endStroke.Transparency = 1
		tween(endText, fx.EndTextShrink, {
			Size = UDim2.fromScale(0.55, 0.2),
			TextTransparency = 0,
			TextColor3 = fx.TextColor,
		})
		tween(endStroke, fx.EndTextShrink, { Transparency = 0 })
		task.delay(fx.EndTextShrink + fx.EndTextHold, function()
			tween(endText, fx.EndTextFade, { TextTransparency = 1 })
			tween(endStroke, fx.EndTextFade, { Transparency = 1 })
		end)
	end)
end

local lastState: any = workspace:GetAttribute("RoundState")
local countdownKey: number? = nil
local lastTick = 0
local stage = ""

RunService.RenderStepped:Connect(function()
	local state = workspace:GetAttribute("RoundState")
	local endsAt = workspace:GetAttribute("RoundEndsAt")
	local now = workspace:GetServerTimeNow()
	local left = if typeof(endsAt) == "number" and endsAt > 0 then endsAt - now else nil

	if state ~= lastState then
		if lastState == "Play" then
			playRoundEnd()
		end
		if state == "Play" and lastState == "Countdown" and stage ~= "" then
			stage = "go"
			showCount("Go!")
			task.delay(fx.GoHold, function()
				if stage == "go" then
					hideCount()
					stage = ""
				end
			end)
		end
		lastState = state
	end

	if state == "Play" and left and left > 0 and left <= fx.WarningTime then
		local second = math.ceil(left)
		if second ~= lastTick then
			lastTick = second
			Sounds.finalTick()
		end
		local sinceTick = math.ceil(left) - left
		local fade = math.max(0, 1 - sinceTick / fx.PulseFade)
		setBorder(fx.BorderMaxOpacity * fade * fade)
	elseif state == "Play" then
		lastTick = 0
		setBorder(0)
	end

	if state == "Countdown" and left and typeof(endsAt) == "number" then
		if countdownKey ~= endsAt then
			countdownKey = endsAt
			stage = ""
		end
		local nextStage = if left <= 1 then "1" elseif left <= 2 then "2" elseif left <= 3 then "3" elseif left <= fx.ReadyTime + 3 then "ready" else ""
		if nextStage ~= stage then
			stage = nextStage
			if nextStage == "ready" then
				local round = workspace:GetAttribute("Round")
				showReady(if typeof(round) == "number" then round else 1)
			elseif nextStage ~= "" then
				showCount(nextStage)
				Sounds.countdown(left)
			end
		end
	elseif state ~= "Play" and stage ~= "" and stage ~= "go" then
		stage = ""
		Sounds.stopCountdown()
		clearReady()
		hideCount()
	end
end)
