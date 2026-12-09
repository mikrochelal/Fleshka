--!strict
-- Pure interaction policy helpers shared by runtime code and standalone tests.

local InteractionRules = {}

function InteractionRules.requiresLineOfSight(
	defaultValue: boolean,
	targetOverride: boolean?
): boolean
	if targetOverride ~= nil then
		return targetOverride
	end
	return defaultValue
end

function InteractionRules.promptOffsetY(partHeight: number): number
	return math.clamp(0.35 + math.max(partHeight, 0) * 0.18, 0.85, 1.55)
end

return InteractionRules
