--!strict
local Config = require(script.Parent:WaitForChild("Config"))

local SwingArea = {}

function SwingArea.contains(origin: CFrame, target: Vector3, margin: number, reach: number?): (boolean, number)
	local offset = target - origin.Position
	local flat = Vector3.new(offset.X, 0, offset.Z)
	local look = origin.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	if flatLook.Magnitude < 0.01 then
		return false, flat.Magnitude
	end
	flatLook = flatLook.Unit
	local forward = flat:Dot(flatLook)
	local side = math.abs(flat:Dot(Vector3.new(-flatLook.Z, 0, flatLook.X)))
	local hit = forward >= -margin
		and forward <= (reach or Config.Swing.Reach) + margin
		and side <= Config.Swing.Width / 2 + margin
	return hit, flat.Magnitude
end

return SwingArea
