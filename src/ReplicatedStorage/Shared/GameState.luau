--!strict
-- Session phases and the transitions the server is allowed to make between them.
-- The server owns the current phase; clients only ever receive it.

export type Phase = "Lobby" | "Loading" | "Intro" | "Playing" | "Finale" | "Ending"

local GameState = {}
GameState.Decor = table.freeze({
	Frame = "TLS_DecorFrame",
	Scale = "TLS_DecorScale",
	Kind = "TLS_DecorKind",
	Plate = "TLS_DecorPlate",
})
GameState.Station = table.freeze({
	Scene = "TLS_Scene",
	Paused = "TLS_ScenePaused",
	Roster = "TLS_Roster",
	Profile = "TLS_Profile",
	Loaded = "TLS_Loaded",
	Board = "TLS_Parties",
	Notice = "TLS_Notice",
	Results = "TLS_Transmission",
	Difficulty = "TLS_Difficulty",
	Seed = "TLS_Seed",
	Ready = "TLS_Ready",
	Dead = "TLS_Dead",
	Guard = "TLS_Guard",
	Journal = "TLS_Journal",
	Tension = "TLS_Tension",
	Challenge = "TLS_Challenge",
	Hidden = "TLS_Hidden",
	Checkpoint = "TLS_Checkpoint",
	Tokens = "TLS_Tokens",
	Sanity = "TLS_Sanity",
	Supplies = "TLS_Supplies",
	Seen = "TLS_Seen",
	Escape = "TLS_Escape",
	Badge = "TLS_Badge",
	Personal = "TLS_Personal",
	Truth = "TLS_Truth",
	Started = "TLS_Started",
	Cause = "TLS_Cause",
})

-- Attributes on ReplicatedStorage through which the server replicates shared state.
GameState.PHASE_ATTRIBUTE = "TLS_Phase"
GameState.MODE_ATTRIBUTE = "TLS_Mode"
-- True only when the installed cinematic owns the opening of this session.
GameState.DESCENT_ATTRIBUTE = "TLS_Descent"
-- A character's arrival is independent of the party's mission phase.
GameState.FILM_EXIT_ATTRIBUTE = "TLS_OnFootArrival"
GameState.ARRIVED_ATTRIBUTE = "Signal09Arrived"
GameState.ARRIVAL_TARGET_ATTRIBUTE = "TLS_ArrivalTarget"
GameState.MARK_ATTRIBUTE = "TLS_Mark"

-- A terminal scene flag alone does not mean the station is playable.
function GameState.canStartAfterDescent(
	state: unknown,
	playable: unknown,
	arrived: boolean
): boolean
	return arrived and playable == true and (state == "Complete" or state == "Cancelled")
end

function GameState.waitingForStation(phase: unknown): boolean
	return phase == nil or phase == "Lobby" or phase == "Loading" or phase == "Intro"
end
-- Index (1-based) of the current objective in Config/ObjectiveConfig; one past the end when
-- every objective is complete.
GameState.OBJECTIVE_ATTRIBUTE = "TLS_Objective"
-- Localized story hint for the current objective, set per player by ObjectiveService.
GameState.OBJECTIVE_HINT_ATTRIBUTE = "TLS_ObjectiveStoryHint"
GameState.POWER_ATTRIBUTE = "TLS_PowerOn"
-- Seconds the session took, set when it ends.
GameState.DURATION_ATTRIBUTE = "TLS_SessionSeconds"
-- Power puzzle progress, for the HUD.
GameState.BREAKERS_ENGAGED_ATTRIBUTE = "TLS_BreakersEngaged"
GameState.BREAKERS_TOTAL_ATTRIBUTE = "TLS_BreakersTotal"
-- THE COPY's escalation stage name (for diagnostics; clients do not act on it).
GameState.COPY_STAGE_ATTRIBUTE = "TLS_CopyStage"

-- Attributes on each Player through which the server replicates that player's state.
GameState.PlayerAttribute = table.freeze({
	Stamina = "TLS_Stamina", -- 0..100
	Exhausted = "TLS_Exhausted", -- boolean
	Battery = "TLS_Battery", -- 0..100
	FlashlightOn = "TLS_FlashlightOn", -- boolean
	FlashlightEquipped = "TLS_FlashlightEquipped", -- boolean, server-owned Tool state
	FlashlightAvailable = "TLS_FlashlightAvailable", -- boolean, Tool is in Backpack or Character
	Dread = "TLS_Dread", -- 0..1, how close THE COPY is
})

GameState.Phase = table.freeze({
	Lobby = "Lobby" :: Phase,
	Loading = "Loading" :: Phase,
	Intro = "Intro" :: Phase,
	Playing = "Playing" :: Phase,
	Finale = "Finale" :: Phase,
	Ending = "Ending" :: Phase,
})

local TRANSITIONS: { [string]: { Phase } } = {
	Lobby = { "Loading" },
	Loading = { "Intro", "Lobby" },
	Intro = { "Playing" },
	Playing = { "Finale", "Lobby" },
	Finale = { "Ending", "Lobby" },
	Ending = { "Lobby" },
}

-- Returns the value as a Phase, or `fallback` when it is not a phase name.
function GameState.parsePhase(value: string, fallback: Phase): Phase
	if TRANSITIONS[value] == nil then
		return fallback
	end
	return (value :: any) :: Phase
end

function GameState.canTransition(from: Phase, to: Phase): boolean
	local allowed = TRANSITIONS[from]
	return allowed ~= nil and table.find(allowed, to) ~= nil
end

return GameState
