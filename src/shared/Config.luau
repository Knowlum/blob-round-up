--!strict

local Config = {}

Config.Arena = {
	Diameter = 60,
	WallHeight = 6,
	Center = Vector3.new(0, 0, 0),
}

Config.Player = {
	WalkSpeed = 16,
	TurnSpeedDeg = 720,
	JumpEnabled = false,
	MaxPlayers = 5,
	RescueBelowY = -10,
}

Config.Input = {
	MoveKeys = {
		{ Up = Enum.KeyCode.W, Down = Enum.KeyCode.S, Left = Enum.KeyCode.A, Right = Enum.KeyCode.D },
		{ Up = Enum.KeyCode.Up, Down = Enum.KeyCode.Down, Left = Enum.KeyCode.Left, Right = Enum.KeyCode.Right },
	},
	SwingKeys = { Enum.KeyCode.Space, Enum.KeyCode.MouseLeftButton, Enum.KeyCode.ButtonX },
}

Config.Camera = {
	Height = 64,
	Back = 34,
	LookAt = Vector3.new(0, 0, 3),
	FieldOfView = 55,
}

Config.Swing = {
	Reach = 7,
	Width = 6,
	CheckTime = 0.2,
	BonkReach = 9,
	BonkGuessMargin = 0,
	BonkServerMargin = 1.5,
	Cooldown = 0.6,
	ServerCooldownGrace = 0.1,
	WindUpTime = 0.035,
	SweepTime = 0.13,
	HoldTime = 0.07,
	ShrinkTime = 0.15,
	SweepStartDeg = 90,
	SweepEndDeg = 90,
	HopHeight = 1,
	HopTime = 0.2,
	PoseRamp = 0.25,
	PoseDeg = {
		LeftHip = Vector3.new(60, 0, -20),
		RightHip = Vector3.new(60, 0, 20),
		LeftShoulder = Vector3.new(-45, 0, 0),
		RightShoulder = Vector3.new(80, 0, 0),
		Waist = Vector3.new(-15, 0, 0),
		Neck = Vector3.new(-30, 0, 0),
	},
	SlowFactor = 0.7,
	SlowTime = 0.35,
}

Config.Overhead = {
	WindUpTime = 0.15,
	StartPitchDeg = 180,
	EndPitchDeg = -14,
	PivotUpStart = 1.9,
	PivotForwardStart = -1.1,
	PivotUpEnd = 0.3,
	ShoulderUp = Vector3.new(195, 0, 0),
	WindUpLift = 0.7,
	WindUpBlend = 0.08,
	WindUpPoseDeg = {
		LeftHip = Vector3.new(-15, 0, -8),
		RightHip = Vector3.new(-15, 0, 8),
		Waist = Vector3.new(12, 0, 0),
		Neck = Vector3.new(10, 0, 0),
	},
	ShoulderFront = Vector3.new(80, 0, 0),
}

Config.Mace = {
	EndScale = 0.15,
}

Config.Spoon = {
	RestScale = 0.35,
	RestTiltDeg = 70,
	PivotHeight = -0.5,
	PivotForward = 0.6,
	PitchDeg = 15,
}

Config.Door = {
	MoveTime = 0.4,
	OpenAngleDeg = 90,
	HoldOpen = 1,
	PushDistance = 6,
	PushTime = 0.25,
	ZoneMargin = 1,
}

Config.Bonk = {
	StunTime = 1.5,
	ImmunityAfterStun = 3,
	BlobsDropped = 2,
	ShakeTime = 0.3,
	ShakeStrength = 0.6,
	BlinkHz = 7,
	BlinkTransparency = 0.8,
}

Config.Stun = {
	SpinTurns = 2,
	RampOut = 0.15,
	LeanDeg = 14,
	PoseDeg = {
		RightHip = Vector3.new(80, 0, 0),
		RightKnee = Vector3.new(-85, 0, 0),
		LeftShoulder = Vector3.new(0, 0, -45),
		RightShoulder = Vector3.new(0, 0, 45),
		Waist = Vector3.new(8, 0, 0),
		Neck = Vector3.new(15, 0, 0),
	},
	StarCount = 3,
	StarRadius = 1.7,
	StarHeight = 1.7,
	StarTurnsPerSecond = 1.3,
	StarSize = 1.8,
}

Config.Blob = {
	CountPerRound = 12,
	WanderSpeed = 6,
	FleeSpeed = 14,
	ScareRadius = 12,
	CalmRadius = 20,
	CalmTime = 2,
	Radius = 1,
	TurnRateDeg = 540,
	LookAhead = 1.5,
	WallMargin = 4,
	WanderRadius = 26,
	WanderRetarget = 4,
	WanderPauseMin = 0.5,
	WanderPauseMax = 1.5,
	HopHeight = 1.5,
	HopTime = 0.35,
	ReleaseInset = 3,
	ReleaseTime = 1,
	ReleaseInterval = 0.3,
	ReleaseSpreadDeg = 25,
	DropDistance = 3,
	BobHeight = 0.35,
	BobRate = 9,
	Colors = {
		Color3.fromRGB(255, 150, 60),
		Color3.fromRGB(255, 95, 95),
		Color3.fromRGB(90, 170, 255),
		Color3.fromRGB(240, 100, 170),
		Color3.fromRGB(255, 215, 70),
		Color3.fromRGB(170, 120, 240),
	},
}

Config.RoundFX = {
	WarningTime = 3,
	BorderMaxOpacity = 0.65,
	BorderThickness = 0.14,
	PulseFade = 0.6,
	FlashTime = 0.35,
	EndTextDelay = 0.7,
	EndTextShrink = 0.35,
	EndTextHold = 0.7,
	EndTextFade = 0.25,
	ReadyTime = 2.5,
	LetterTime = 1,
	LetterPop = 0.3,
	GoHold = 0.6,
	TextColor = Color3.fromRGB(255, 200, 60),
	ResultsDelay = 2.1,
}

Config.UI = {
	Font = Enum.Font.FredokaOne,
	Cream = Color3.fromRGB(255, 250, 240),
	Border = Color3.fromRGB(180, 140, 235),
	Purple = Color3.fromRGB(140, 60, 220),
	Ink = Color3.fromRGB(60, 25, 85),
	Chip = Color3.fromRGB(228, 214, 255),
	Button = Color3.fromRGB(100, 20, 140),
	Gold = Color3.fromRGB(250, 200, 40),
	Silver = Color3.fromRGB(222, 224, 235),
	Bronze = Color3.fromRGB(242, 178, 125),
	ButtonText = Color3.new(1, 1, 1),
	BorderThickness = 2.5,
	PillHeight = 42,
	PillGap = 10,
	TopbarHeight = 58,
	HelpButtonSize = 44,
	EdgeMargin = 12,
	CardWidth = 560,
	CardReferenceHeight = 610,
	CardMinScale = 0.6,
	CardMaxScale = 2,
	CardMargin = 12,
	ResultsWidth = 400,
}

Config.Round = {
	MinPlayers = 1,
	LobbyCountdown = 6.5,
	RoundsPerMatch = 3,
	PlayTime = 90,
	ResultsTime = 8,
}

return Config
