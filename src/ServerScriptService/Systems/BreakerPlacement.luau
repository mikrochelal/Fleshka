--!strict
-- Pure placement math for wall-mounted breaker panels.

export type RoomSize = { x: number, y: number, z: number }
export type LocalTransform = { x: number, y: number, z: number, yaw: number }

local BreakerPlacement = {}

function BreakerPlacement.localTransform(
	face: string,
	along: number,
	room: RoomSize,
	anchorDepth: number,
	wallThickness: number,
	wallClearance: number,
	centerAboveFloor: number
): LocalTransform?
	local position = math.clamp(along, 0.12, 0.88)
	local mountInset = wallThickness + anchorDepth / 2 + wallClearance
	local x = 0
	local z = 0
	local yaw = 0
	if face == "North" then
		x = (position - 0.5) * (room.x - 4)
		z = room.z / 2 - mountInset
	elseif face == "South" then
		x = (position - 0.5) * (room.x - 4)
		z = -room.z / 2 + mountInset
		yaw = math.pi
	elseif face == "East" then
		x = room.x / 2 - mountInset
		z = (position - 0.5) * (room.z - 4)
		yaw = math.pi / 2
	elseif face == "West" then
		x = -room.x / 2 + mountInset
		z = (position - 0.5) * (room.z - 4)
		yaw = -math.pi / 2
	else
		return nil
	end

	return {
		x = x,
		y = -room.y / 2 + centerAboveFloor,
		z = z,
		yaw = yaw,
	}
end

return BreakerPlacement
