--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local BlobAI = require(script.Parent:WaitForChild("BlobAI"))

local folder = workspace:WaitForChild("Blobs")
local releasing = false

local function release()
	if releasing then
		return
	end
	releasing = true
	BlobAI.release(Config.Blob.CountPerRound)
	releasing = false
end

task.spawn(release)

folder.ChildRemoved:Connect(function()
	if releasing or BlobAI.count() > 0 then
		return
	end
	task.delay(Config.Blob.RefillDelay, function()
		if BlobAI.count() == 0 then
			release()
		end
	end)
end)
