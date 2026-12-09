--!strict
-- Pure start-state rule for automatic doors; player interaction is not part of this system.

export type InitialState = {
	locked: boolean,
	isOpen: boolean,
}

local Rules = {}

-- Non-story doors can start open; story gates always start closed until progression unlocks them.
function Rules.initialState(isStoryLocked: boolean, startOpenWhenUnlocked: boolean): InitialState
	return {
		locked = isStoryLocked,
		isOpen = not isStoryLocked and startOpenWhenUnlocked,
	}
end

return Rules
