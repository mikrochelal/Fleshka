--!strict
-- What a door does when a player uses it. Pure logic: no Roblox API, so it is unit tested
-- (tests/doors.luau). DoorSystem gathers the facts and acts on the decision.

export type State = {
	isOpen: boolean,
	-- The panel is moving right now.
	busy: boolean,
	locked: boolean,
	requiresPower: boolean,
	powerOn: boolean,
	-- A player stands in the doorway, so the door cannot close.
	obstructed: boolean,
}

export type Decision = {
	allowed: boolean,
	action: "Open" | "Close" | "None",
	-- "Manual" opens a powered door by hand while the power is out: slow and loud.
	mode: "Normal" | "Manual",
	-- Why the use was refused: "busy", "locked" or "blocked".
	reason: string?,
}

local Rules = {}

local function refuse(reason: string): Decision
	return { allowed = false, action = "None", mode = "Normal", reason = reason }
end

function Rules.decide(state: State): Decision
	if state.busy then
		return refuse("busy")
	end
	if state.isOpen then
		if state.obstructed then
			return refuse("blocked")
		end
		return { allowed = true, action = "Close", mode = "Normal", reason = nil }
	end
	if state.locked then
		return refuse("locked")
	end
	local manual = state.requiresPower and not state.powerOn
	return {
		allowed = true,
		action = "Open",
		mode = if manual then "Manual" else "Normal",
		reason = nil,
	}
end

-- Wording of the interaction prompt: (action, object).
function Rules.promptText(state: State): (string, string)
	if state.isOpen then
		return "Close", "Door"
	elseif state.locked then
		return "Locked", "Security door"
	elseif state.requiresPower and not state.powerOn then
		return "Force open", "Door (no power)"
	end
	return "Open", "Door"
end

return Rules
