--!strict
-- Routes room names to compact, theme-specific set-piece builders.

local Plan = require(script.Parent.Plan)

local BUILDERS = {
	require(script.Parent.RoomSignatureAirlock),
	require(script.Parent.RoomSignatureResidential),
	require(script.Parent.RoomSignatureMedical),
	require(script.Parent.RoomSignatureIndustrial),
	require(script.Parent.RoomSignatureResearch),
	require(script.Parent.RoomSignatureResidentialTail),
	require(script.Parent.RoomSignatureRuined),
	require(script.Parent.RoomSignatureIndustrialTail),
	require(script.Parent.RoomSignatureSignal),
	require(script.Parent.RoomSignatureResearchTail),
}

local RoomSignatures = {}

function RoomSignatures.build(
	parent: Instance,
	pivot: CFrame,
	room: Plan.Room,
	scale: number
): boolean
	for _, builder in ipairs(BUILDERS) do
		if builder.build(parent, pivot, room, scale) then
			return true
		end
	end
	return false
end

return RoomSignatures
