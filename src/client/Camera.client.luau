--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local camera = workspace.CurrentCamera
local cfg = Config.Camera
local position = cfg.LookAt + Vector3.new(0, cfg.Height, cfg.Back)
local fixedCFrame = CFrame.lookAt(position, cfg.LookAt)
local rng = Random.new()

local player = Players.LocalPlayer
player.CameraMinZoomDistance = 20
player.CameraMaxZoomDistance = 20

RunService:BindToRenderStep("FixedArenaCamera", Enum.RenderPriority.Camera.Value + 1, function()
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable
	end
	camera.FieldOfView = cfg.FieldOfView
	local shakeUntil = camera:GetAttribute("ShakeUntil")
	if typeof(shakeUntil) == "number" and os.clock() < shakeUntil then
		local strength = Config.Bonk.ShakeStrength
		local offset = Vector3.new(rng:NextNumber(-strength, strength), rng:NextNumber(-strength, strength), 0)
		camera.CFrame = fixedCFrame * CFrame.new(offset)
	else
		camera.CFrame = fixedCFrame
	end
end)
