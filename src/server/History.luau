--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Participants = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Participants"))

type Sample = { t: number, position: Vector3 }

local tracks: { [Instance]: { Sample } } = {}
local keep = Config.Swing.MaxRewind + 0.2

local History = {}

function History.rewindFor(swinger: Instance): number
	if not Config.Swing.LagCompensation or not swinger:IsA("Player") then
		return 0
	end
	local rewind = swinger:GetNetworkPing() * Config.Swing.PingToRewind + Config.Swing.ViewDelay
	return math.clamp(rewind, 0, Config.Swing.MaxRewind)
end

function History.positionAt(subject: Instance, t: number): Vector3?
	local track = tracks[subject]
	if not track or #track == 0 then
		return nil
	end
	local last = track[#track]
	if t >= last.t then
		return last.position
	end
	for i = #track, 2, -1 do
		local a = track[i - 1]
		if a.t <= t then
			local b = track[i]
			local u = (t - a.t) / math.max(b.t - a.t, 1e-6)
			return a.position:Lerp(b.position, u)
		end
	end
	return track[1].position
end

RunService.Heartbeat:Connect(function()
	local now = os.clock()
	local seen: { [Instance]: boolean } = {}
	for _, subject in Participants.list() do
		local root = Participants.root(subject)
		if root then
			seen[subject] = true
			local track = tracks[subject]
			if not track then
				track = {}
				tracks[subject] = track
			end
			table.insert(track, { t = now, position = root.Position })
			while #track > 1 and now - track[1].t > keep do
				table.remove(track, 1)
			end
		end
	end
	for subject in tracks do
		if not seen[subject] then
			tracks[subject] = nil
		end
	end
end)

return History
