--!strict
-- Airlock room-specific set-pieces.

local Plan = require(script.Parent.Plan)
local Parts = require(script.Parent.RoomSignatureParts)

local Builder = {}

function Builder.build(parent: Instance, pivot: CFrame, room: Plan.Room, scale: number): boolean
	local palette = Parts.palette(room.theme or "")
	if not palette then
		return false
	end

	if room.layoutRole == "airlock" then
		Parts.airlock(parent, pivot, palette, scale)
		return true
	end

	return false
end

return Builder
