--!strict
-- Pure rule for exposing a task prompt during the matching mission step.

local MissionGateRules = {}

export type Objective = { id: string, text: string?, hint: string?, category: string? }

function MissionGateRules.currentObjectiveId(index: number?, objectives: { Objective }): string?
	if index == nil or index < 1 or index % 1 ~= 0 then
		return nil
	end
	local objective = objectives[index]
	return if objective then objective.id else nil
end

function MissionGateRules.isAvailable(
	currentObjective: string?,
	requiredObjectives: { string }?,
	readableDocument: boolean?
): boolean
	if readableDocument then
		return true
	end
	if requiredObjectives == nil then
		return true
	end

	for _, objectiveId in requiredObjectives do
		if objectiveId == currentObjective then
			return true
		end
	end
	return false
end

return MissionGateRules
