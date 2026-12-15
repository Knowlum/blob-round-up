--!strict

local Config = {}

Config.Arena = {
	Diameter = 60,
	WallHeight = 6,
	Center = Vector3.new(0, 0, 0),
}

Config.Player = {
	WalkSpeed = 16,
	JumpEnabled = false,
	MaxPlayers = 5,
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
	ConeHalfAngle = 35,
	Cooldown = 0.6,
	ServerCooldownGrace = 0.1,
}

Config.TestCritters = {
	Positions = {
		Vector3.new(0, 1, -2),
		Vector3.new(-4, 1, -16),
		Vector3.new(9, 1, 2),
		Vector3.new(-19, 1, 4),
		Vector3.new(21, 1, -3),
		Vector3.new(3, 1, -22),
	},
	RespawnDelay = 2,
}

Config.Bonk = {
	StunTime = 1.5,
	ImmunityAfterStun = 3,
	CrittersDropped = 2,
}

Config.Critter = {
	CountPerRound = 12,
	WanderSpeed = 6,
	FleeSpeed = 14,
	ScareRadius = 12,
	CalmRadius = 20,
	CalmTime = 2,
}

Config.Round = {
	LobbyCountdown = 10,
	PlayTime = 90,
	ResultsTime = 8,
}

return Config
