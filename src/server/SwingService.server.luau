--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Swing = require(script.Parent:WaitForChild("Swing"))

local swingEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Swing") :: RemoteEvent

swingEvent.OnServerEvent:Connect(function(player: Player, mode: any)
	Swing.request(player, mode)
end)

Players.PlayerRemoving:Connect(Swing.forget)
