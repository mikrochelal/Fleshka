--!strict
-- Unit tests for AudioService: `luau tests/audio.luau`
-- Tests audio cue triggers, per-monster sounds, environmental audio, integration points.

-- Mocks are already set up by run_integration.luau
local Mocks = require("./mocks")

local AudioService = require("../src/ServerScriptService/Systems/AudioService")
local AudioConfig = require("../src/ReplicatedStorage/Config/AudioConfig")
local NetService = require("../src/ServerScriptService/Services/NetService")

local failures = 0
local total = 0

local function check(name: string, condition: boolean)
	total += 1
	if not condition then
		failures += 1
		print(`FAIL: {name}`)
	end
end

local function assertEqual(name: string, actual: any, expected: any)
	total += 1
	if actual ~= expected then
		failures += 1
		print(`FAIL: {name} - expected {expected}, got {actual}`)
	end
end

-- Test 1: AudioConfig structure validation
print("=== Test 1: AudioConfig Structure ===")
do
	check("AudioConfig.Cues exists", AudioConfig.Cues ~= nil)
	check("AudioConfig.Cues is a table", type(AudioConfig.Cues) == "table")
end

-- Test 2: Required cue categories exist
print("\n=== Test 2: Required Cue Categories ===")
local requiredCategories = {
	Ambient = { "Ventilation", "ElectricalHum", "CopyBreathing", "ListenerIdle" },
	UI = { "Click", "Hum", "Static", "Metal", "PowerUp", "Door", "Heartbeat", "Alert", "Pickup" },
	BreakerPower = { "BreakerEngage", "BreakerTrip", "PowerOn", "PowerOff", "Machinery" },
	Radio = { "RadioStatic", "RadioVoice" },
	Doors = { "DoorOpen", "DoorClose" },
	Environment = { "DistantMetal", "LightFlicker" },
	Copy = {
		"CopyPresence",
		"CopyAlert",
		"Caught",
		"CopyFootstepWalk",
		"CopyFootstepRun",
		"CopyBreathing",
		"CopyDisappear",
	},
	Listener = {
		"ListenerAlert",
		"ListenerFootstep",
		"ListenerHeadTurn",
		"ListenerDisappear",
		"ListenerIdle",
	},
	Crawler = {
		"CrawlerCrawl",
		"CrawlerFastCrawl",
		"CrawlerScrape",
		"CrawlerAmbush",
		"CrawlerEmerge",
		"CrawlerDisappear",
	},
	Warden = {
		"WardenFootstepHeavy",
		"WardenPatrol",
		"WardenAlert",
		"WardenArmorClank",
		"WardenDisappear",
	},
	Ending = { "FinalSignal" },
}

for category, cues in requiredCategories do
	for _, cueName in cues do
		local fullName = (
			category == "UI"
			or category == "Ambient"
			or category == "Environment"
			or category == "Ending"
		)
				and cueName
			or (category .. "." .. cueName)
		-- Check both prefixed and non-prefixed
		local found = AudioConfig.Cues[fullName] ~= nil
			or AudioConfig.Cues[category .. "." .. cueName] ~= nil
			or AudioConfig.Cues[cueName] ~= nil
		check(`Cue exists: {category}.{cueName}`, found)
	end
end

-- Test 3: Each cue has required fields
print("\n=== Test 3: Cue Field Validation ===")
for cueName, cue in AudioConfig.Cues do
	check(`{cueName} has id field`, cue.id ~= nil)
	check(`{cueName} has volume field`, cue.volume ~= nil)
	check(`{cueName} has looped field`, cue.looped ~= nil)
	check(`{cueName} has rollOffMode field`, cue.rollOffMode ~= nil)
	check(`{cueName} id is string`, type(cue.id) == "string")
	check(`{cueName} volume is number`, type(cue.volume) == "number")
	check(`{cueName} looped is boolean`, type(cue.looped) == "boolean")
end

-- Test 4: Ambient loops are looped
print("\n=== Test 4: Ambient Loops Configuration ===")
local ambientCues = { "Ventilation", "ElectricalHum", "CopyBreathing", "ListenerIdle" }
for _, cueName in ambientCues do
	local cue = AudioConfig.Cues[cueName] or AudioConfig.Cues["Ambient." .. cueName]
	if cue then
		check(`{cueName} is looped`, cue.looped == true)
		check(`{cueName} volume in range`, cue.volume >= 0 and cue.volume <= 1)
	end
end

-- Test 5: Monster-specific cue counts
print("\n=== Test 5: Monster Cue Counts ===")
local monsterCueCounts = {
	Copy = 7,
	Listener = 5,
	Crawler = 6,
	Warden = 5,
}

for monster, expectedCount in monsterCueCounts do
	local count = 0
	for cueName in AudioConfig.Cues do
		if cueName:lower():find(monster:lower()) then
			count += 1
		end
	end
	check(`{monster} has at least {expectedCount} cues`, count >= expectedCount)
end

-- Test 6: AudioService.play with invalid cue
print("\n=== Test 6: AudioService.play Error Handling ===")
do
	-- This should not error, just warn
	AudioService.play("NonExistentCue", Vector3.new(0, 5, 0))
	check("play with invalid cue doesn't error", true)
end

-- Test 7: AudioService.play with empty ID (placeholder)
print("\n=== Test 7: AudioService.play Empty ID ===")
do
	-- Should skip silently
	AudioService.play("CopyFootstepWalk", Vector3.new(0, 5, 0))
	check("play with empty ID doesn't error", true)
end

-- Test 8: AudioService.startLoop/stopLoop
print("\n=== Test 8: Looping Sounds ===")
do
	local stopFunc = AudioService.startLoop("Ventilation", Vector3.new(0, 5, 0), "TestRoom")
	check("startLoop returns a function", type(stopFunc) == "function")
	stopFunc()
	check("stopLoop function executes", true)
end

-- Test 9: Monster-specific audio functions exist
print("\n=== Test 9: Monster Audio Functions Exist ===")
local monsterFunctions = {
	-- Copy
	"onCopyPresence",
	"onCopyAlert",
	"onCaught",
	"onCopyFootstep",
	"onCopyBreathing",
	"onCopyDisappear",
	-- Listener
	"onListenerAlert",
	"onListenerFootstep",
	"onListenerHeadTurn",
	"onListenerDisappear",
	-- Crawler
	"onCrawlerCrawl",
	"onCrawlerScrape",
	"onCrawlerAmbush",
	"onCrawlerEmerge",
	"onCrawlerDisappear",
	-- Warden
	"onWardenFootstep",
	"onWardenPatrol",
	"onWardenAlert",
	"onWardenArmorClank",
	"onWardenDisappear",
}

for _, funcName in monsterFunctions do
	check(`AudioService.{funcName} exists`, AudioService[funcName] ~= nil)
	check(`AudioService.{funcName} is function`, type(AudioService[funcName]) == "function")
end

-- Test 10: Environmental audio functions exist
print("\n=== Test 10: Environmental Audio Functions ===")
local envFunctions = {
	"onDistantMetal",
	"onLightFlicker",
	"onDoorStateChanged",
	"onFlashlightToggled",
	"onBatteryPickup",
	"onBreakerEngaged",
	"onBreakerTripped",
	"onInteract",
	"onDocumentOpened",
	"onPowerRestored",
	"onPowerFailed",
	"onDoorOpen",
	"onDoorClose",
	"onRadioStatic",
	"onRadioVoice",
	"onObjectiveCompleted",
	"onFinalSignal",
}

for _, funcName in envFunctions do
	check(`AudioService.{funcName} exists`, AudioService[funcName] ~= nil)
	check(`AudioService.{funcName} is function`, type(AudioService[funcName]) == "function")
end

-- Test 11: onCopyFootstep selects correct cue
print("\n=== Test 11: Copy Footstep Selection ===")
do
	-- We can't easily test the actual NetService call, but we can verify the function exists
	-- and doesn't error when called
	AudioService.onCopyFootstep(Vector3.new(0, 5, 0), false) -- walking
	AudioService.onCopyFootstep(Vector3.new(0, 5, 0), true) -- running
	check("onCopyFootstep with walking/running doesn't error", true)
end

-- Test 12: onCrawlerCrawl selects correct cue
print("\n=== Test 12: Crawler Crawl Selection ===")
do
	AudioService.onCrawlerCrawl(Vector3.new(0, 5, 0), false) -- normal crawl
	AudioService.onCrawlerCrawl(Vector3.new(0, 5, 0), true) -- fast crawl
	check("onCrawlerCrawl with normal/fast doesn't error", true)
end

-- Test 13: onDoorStateChanged
print("\n=== Test 13: Door Audio ===")
do
	AudioService.onDoorStateChanged("door1", Vector3.new(0, 5, 0), true) -- open
	AudioService.onDoorStateChanged("door1", Vector3.new(0, 5, 0), false) -- close
	check("onDoorStateChanged open/close doesn't error", true)
end

-- Test 14: onObjectiveCompleted
print("\n=== Test 14: Objective Audio ===")
do
	AudioService.onObjectiveCompleted("RestorePower")
	AudioService.onObjectiveCompleted("RestoreSystems")
	AudioService.onObjectiveCompleted("InvestigateRadio")
	AudioService.onObjectiveCompleted("TraceSignal")
	AudioService.onObjectiveCompleted("ReachCommCenter")
	AudioService.onObjectiveCompleted("UnknownObjective")
	check("onObjectiveCompleted doesn't error", true)
end

-- Test 15: Volume ranges
print("\n=== Test 15: Volume Ranges ===")
for cueName, cue in AudioConfig.Cues do
	if cue.volume < 0 or cue.volume > 1 then
		failures += 1
		total += 1
		print(`FAIL: {cueName} volume out of range: {cue.volume}`)
	else
		total += 1
	end
end

-- Test 16: rollOffMode values
print("\n=== Test 16: RollOffMode Values ===")
local validRollOffModes = { "Linear", "Inverse", "InverseTapered", "LinearSquare" }
for cueName, cue in AudioConfig.Cues do
	local valid = false
	for _, mode in validRollOffModes do
		if cue.rollOffMode == mode then
			valid = true
			break
		end
	end
	if not valid then
		failures += 1
		total += 1
		print(`FAIL: {cueName} invalid rollOffMode: {cue.rollOffMode}`)
	else
		total += 1
	end
end

-- Test 17: stopAllLoops
print("\n=== Test 17: Stop All Loops ===")
do
	AudioService.startLoop("Ventilation", Vector3.new(0, 5, 0), "Room1")
	AudioService.startLoop("ElectricalHum", Vector3.new(10, 5, 0), "Room2")
	AudioService.stopAllLoops()
	check("stopAllLoops executes", true)
end

-- Test 18: onCaught plays to player and globally
print("\n=== Test 18: Caught Audio ===")
do
	local mockPlayer = { Name = "TestPlayer" }
	AudioService.onCaught(mockPlayer)
	check("onCaught executes", true)
end

-- Test 19: onFlashlightToggled
print("\n=== Test 19: Flashlight Audio ===")
do
	local mockPlayer = { Name = "TestPlayer" }
	AudioService.onFlashlightToggled(mockPlayer, true)
	AudioService.onFlashlightToggled(mockPlayer, false)
	check("onFlashlightToggled executes", true)
end

-- Test 20: AudioConfig cue ID format (empty string or rbxassetid://)
print("\n=== Test 20: Cue ID Format ===")
for cueName, cue in AudioConfig.Cues do
	local valid = cue.id == "" or cue.id:match("^rbxassetid://%d+$")
	if not valid then
		failures += 1
		total += 1
		print(`FAIL: {cueName} invalid ID format: {cue.id}`)
	else
		total += 1
	end
end

print(`\n=== SUMMARY: {total - failures}/{total} checks passed ===`)
if failures > 0 then
	error("audio unit tests failed")
end
