--!strict
-- Pure state rules for the four breaker controls and main lever.

local PowerRules = {}

export type EngageResult = { engaged: { number }, changed: boolean }

function PowerRules.engage(engaged: { number }, panelId: number, total: number): EngageResult
	if panelId % 1 ~= 0 or panelId < 1 or panelId > total or table.find(engaged, panelId) then
		return { engaged = engaged, changed = false }
	end

	local updated = table.clone(engaged)
	table.insert(updated, panelId)
	return { engaged = updated, changed = true }
end

function PowerRules.isComplete(engaged: { number }, total: number): boolean
	-- A map with no breaker anchors keeps the documented emergency fallback: lever-only.
	return total == 0 or #engaged >= total
end

function PowerRules.remaining(engaged: { number }, total: number): number
	return math.max(total - #engaged, 0)
end

return PowerRules
