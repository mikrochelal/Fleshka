--!strict
-- Unit tests for the door rules: `luau tests/doors.luau`

local Rules = require("../src/ServerScriptService/Systems/DoorSystem/Rules")

local failures = 0
local total = 0

local function check(name: string, condition: boolean)
	total += 1
	if not condition then
		failures += 1
		print(`FAIL: {name}`)
	end
end

local function state(overrides: { [string]: any }?): Rules.State
	local base: any = {
		isOpen = false,
		busy = false,
		locked = false,
		requiresPower = false,
		powerOn = false,
		obstructed = false,
	}
	for key, value in overrides or {} do
		base[key] = value
	end
	return base :: Rules.State
end

-- An ordinary closed door opens normally, with or without power.
local plain = Rules.decide(state())
check("plain door opens", plain.allowed and plain.action == "Open")
check("plain door is not manual", plain.mode == "Normal")
check("plain door ignores power", Rules.decide(state({ powerOn = true })).mode == "Normal")

-- A powered door: by hand without power, normally with it. Never refused for lack of power.
local forced = Rules.decide(state({ requiresPower = true, powerOn = false }))
check("unpowered powered door still opens", forced.allowed and forced.action == "Open")
check("unpowered powered door is forced by hand", forced.mode == "Manual")
local powered = Rules.decide(state({ requiresPower = true, powerOn = true }))
check("powered door opens normally", powered.allowed and powered.mode == "Normal")

-- A locked door refuses, whatever the power.
local locked = Rules.decide(state({ locked = true }))
check("locked door refuses", not locked.allowed and locked.reason == "locked")
check("locked door does nothing", locked.action == "None")
check(
	"locked powered door refuses with power",
	not Rules.decide(state({ locked = true, requiresPower = true, powerOn = true })).allowed
)

-- Closing.
local closing = Rules.decide(state({ isOpen = true }))
check("open door closes", closing.allowed and closing.action == "Close")
check("closing is never manual", closing.mode == "Normal")
check(
	"open powered door closes without power",
	Rules.decide(state({ isOpen = true, requiresPower = true })).action == "Close"
)
check(
	"open locked door can still close",
	Rules.decide(state({ isOpen = true, locked = true })).allowed
)
local blocked = Rules.decide(state({ isOpen = true, obstructed = true }))
check("door does not close on a player", not blocked.allowed and blocked.reason == "blocked")
check(
	"an obstruction does not stop a door opening",
	Rules.decide(state({ obstructed = true })).allowed
)

-- A moving door ignores further use.
local busy = Rules.decide(state({ busy = true }))
check("moving door refuses", not busy.allowed and busy.reason == "busy")
check("moving open door refuses", not Rules.decide(state({ busy = true, isOpen = true })).allowed)

-- Prompt wording.
local action, object = Rules.promptText(state())
check("closed door says Open", action == "Open" and object == "Door")
action = Rules.promptText(state({ isOpen = true }))
check("open door says Close", action == "Close")
action, object = Rules.promptText(state({ locked = true }))
check("locked door says Locked", action == "Locked" and object == "Security door")
action, object = Rules.promptText(state({ requiresPower = true }))
check("unpowered door says Force open", action == "Force open" and object == "Door (no power)")
action = Rules.promptText(state({ requiresPower = true, powerOn = true }))
check("powered door says Open", action == "Open")
action = Rules.promptText(state({ locked = true, requiresPower = true }))
check("locked wins over power wording", action == "Locked")

print(`doors: {total - failures}/{total} checks passed`)
if failures > 0 then
	error(`{failures} door test(s) failed`)
end
