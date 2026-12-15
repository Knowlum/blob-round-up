--!strict
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

if not RunService:IsStudio() or workspace:GetAttribute("BonkDummy") ~= true then
	return
end

local held = 3
local position = Vector3.new(8, 0, 2)

local dummy = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
dummy.Name = "Dummy"

local humanoid = dummy:FindFirstChildOfClass("Humanoid") :: Humanoid
humanoid.DisplayName = "Dummy"
humanoid.WalkSpeed = 0
humanoid.UseJumpPower = true
humanoid.JumpPower = 0

local root = dummy:WaitForChild("HumanoidRootPart") :: BasePart
root.Anchored = true
local height = humanoid.HipHeight + root.Size.Y / 2
dummy:PivotTo(CFrame.lookAt(position + Vector3.new(0, height, 0), Vector3.new(0, height, 10)))

local stats = Instance.new("Folder")
stats.Name = "leaderstats"
local blobs = Instance.new("IntValue")
blobs.Name = "Blobs"
blobs.Value = held
blobs.Parent = stats
stats.Parent = dummy

dummy:SetAttribute("InRound", true)
dummy:SetAttribute("StunnedUntil", 0)
dummy:SetAttribute("ImmuneUntil", 0)
dummy:SetAttribute("Stunned", false)
dummy:SetAttribute("Immune", false)

dummy:GetAttributeChangedSignal("Immune"):Connect(function()
	if dummy:GetAttribute("Immune") == false and dummy:GetAttribute("Stunned") ~= true then
		blobs.Value = held
	end
end)

CollectionService:AddTag(dummy, "BonkDummy")
dummy.Parent = workspace
