--!strict
-- Unit tests for AnimationController: `luau tests/animation.luau`
-- Tests procedural animation logic, state transitions, per-monster configs, smooth transitions.

-- Mocks are already set up by run_integration.luau
local Mocks = require("./mocks")

local AnimationController = require("../src/ServerScriptService/Systems/AnimationController")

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

-- Mock model builder for testing
local function createMockModel(monsterType: string): Model
	local model = Mocks.Instance.new("Model")
	model.Name = monsterType .. "Test"

	local root = Mocks.Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(4, 4, 4)
	root.Anchored = true
	root.CFrame = Mocks.CFrame.new(0, 5, 0)
	root.Parent = model
	model.PrimaryPart = root

	local torso = Mocks.Instance.new("Part")
	torso.Name = "Torso"
	torso.Size = Vector3.new(2, 3, 2)
	torso.Anchored = true
	torso.CFrame = root.CFrame * Mocks.CFrame.new(0, 1, 0)
	torso.Parent = model

	local head = Mocks.Instance.new("Part")
	head.Name = "Head"
	head.Size = Vector3.new(1.5, 1.5, 1.5)
	head.Anchored = true
	head.CFrame = root.CFrame * Mocks.CFrame.new(0, 3, 0)
	head.Parent = model

	local leftArm = Mocks.Instance.new("Part")
	leftArm.Name = "ArmLeft"
	leftArm.Size = Vector3.new(0.8, 2, 0.8)
	leftArm.Anchored = true
	leftArm.CFrame = root.CFrame * Mocks.CFrame.new(-1.5, 1.5, 0)
	leftArm.Parent = model

	local rightArm = Mocks.Instance.new("Part")
	rightArm.Name = "ArmRight"
	rightArm.Size = Vector3.new(0.8, 2, 0.8)
	rightArm.Anchored = true
	rightArm.CFrame = root.CFrame * Mocks.CFrame.new(1.5, 1.5, 0)
	rightArm.Parent = model

	local leftLeg = Mocks.Instance.new("Part")
	leftLeg.Name = "LegLeft"
	leftLeg.Size = Vector3.new(0.8, 2, 0.8)
	leftLeg.Anchored = true
	leftLeg.CFrame = root.CFrame * Mocks.CFrame.new(-0.8, -1.5, 0)
	leftLeg.Parent = model

	local rightLeg = Mocks.Instance.new("Part")
	rightLeg.Name = "LegRight"
	rightLeg.Size = Vector3.new(0.8, 2, 0.8)
	rightLeg.Anchored = true
	rightLeg.CFrame = root.CFrame * Mocks.CFrame.new(0.8, -1.5, 0)
	rightLeg.Parent = model

	-- Monster-specific parts
	if monsterType == "Listener" then
		for i = 1, 2 do
			local ear = Mocks.Instance.new("Part")
			ear.Name = "Ear" .. i
			ear.Size = Vector3.new(0.5, 0.8, 0.3)
			ear.Anchored = true
			ear.CFrame = head.CFrame * Mocks.CFrame.new((i == 1 and -0.8 or 0.8), 0.5, 0)
			ear.Parent = model
		end
	elseif monsterType == "Crawler" then
		local body = Mocks.Instance.new("Part")
		body.Name = "Body"
		body.Size = Vector3.new(3, 1.5, 2)
		body.Anchored = true
		body.CFrame = root.CFrame * Mocks.CFrame.new(0, -0.5, 0)
		body.Parent = model

		for i = 1, 6 do
			local leg = Mocks.Instance.new("Part")
			leg.Name = "Leg" .. i
			leg.Size = Vector3.new(0.5, 2, 0.5)
			leg.Anchored = true
			leg.CFrame = root.CFrame
				* Mocks.CFrame.new(
					math.cos((i - 1) * math.pi / 3) * 1.5,
					-1.5,
					math.sin((i - 1) * math.pi / 3) * 1.5
				)
			leg.Parent = model
		end

		for i = 1, 2 do
			local mandible = Mocks.Instance.new("Part")
			mandible.Name = "Mandible" .. i
			mandible.Size = Vector3.new(0.3, 0.5, 0.8)
			mandible.Anchored = true
			mandible.CFrame = head.CFrame * Mocks.CFrame.new((i == 1 and -0.4 or 0.4), -0.5, 0.8)
			mandible.Parent = model
		end
	elseif monsterType == "Warden" then
		local helm = Mocks.Instance.new("Part")
		helm.Name = "Helm"
		helm.Size = Vector3.new(1.8, 1.2, 1.8)
		helm.Anchored = true
		helm.CFrame = head.CFrame * Mocks.CFrame.new(0, 0.5, 0)
		helm.Parent = model

		for i = 1, 4 do
			local plate = Mocks.Instance.new("Part")
			plate.Name = "Plate" .. i
			plate.Size = Vector3.new(1.5, 0.3, 1.5)
			plate.Anchored = true
			plate.CFrame = torso.CFrame * Mocks.CFrame.new(0, -0.5 + (i - 1) * 0.8, 0)
			plate.Parent = model
		end
	end

	return model
end

-- Test 1: AnimationController.new creates config for all monster types
print("=== Test 1: AnimationConfig Creation ===")
do
	local model = createMockModel("Copy")
	local config = AnimationController.new(model, "Copy")

	check("Copy config exists", config ~= nil)
	check("Copy has idleSpeed", config.idleSpeed > 0)
	check("Copy has walkSpeed", config.walkSpeed > 0)
	check("Copy has runSpeed", config.runSpeed > 0)
	check("Copy has parts table", config.parts ~= nil)
	check("Copy has originalCFrames", config.originalCFrames ~= nil)
	check("Copy root part captured", config.parts.root ~= nil)
	check("Copy torso captured", config.parts.torso ~= nil)
	check("Copy head captured", config.parts.head ~= nil)
	check("Copy leftArm captured", config.parts.leftArm ~= nil)
	check("Copy rightArm captured", config.parts.rightArm ~= nil)
	check("Copy leftLeg captured", config.parts.leftLeg ~= nil)
	check("Copy rightLeg captured", config.parts.rightLeg ~= nil)
end

do
	local model = createMockModel("Listener")
	local config = AnimationController.new(model, "Listener")

	check("Listener config exists", config ~= nil)
	check("Listener has ears", #config.parts.ears == 2)
	check("Listener idleSpeed slower than Copy", config.idleSpeed < 0.3)
end

do
	local model = createMockModel("Crawler")
	local config = AnimationController.new(model, "Crawler")

	check("Crawler config exists", config ~= nil)
	check("Crawler has body part", config.parts.body ~= nil)
	check("Crawler has 6 legs", #config.parts.legs == 6)
	check("Crawler has 2 mandibles", #config.parts.mandibles == 2)
	check("Crawler walkSpeed faster than Copy", config.walkSpeed > 1.8)
end

do
	local model = createMockModel("Warden")
	local config = AnimationController.new(model, "Warden")

	check("Warden config exists", config ~= nil)
	check("Warden has helm", config.parts.helm ~= nil)
	check("Warden has 4 plates", #config.parts.plates == 4)
	check("Warden idleSpeed slowest", config.idleSpeed < 0.2)
	check("Warden walkSpeed slowest", config.walkSpeed < 1.5)
end

-- Test 2: start/stop lifecycle
print("\n=== Test 2: Start/Stop Lifecycle ===")
do
	local model = createMockModel("Copy")
	local anim = AnimationController.start(model, "Copy")

	check("start returns AnimationInstance", anim ~= nil)
	check("anim has config", anim.config ~= nil)
	check("anim initial state is Idle", anim.currentState == "Idle")
	check("anim stateTime is 0", anim.stateTime == 0)
	check("anim walkCycle is 0", anim.walkCycle == 0)
	check("anim breathingPhase is 0", anim.breathingPhase == 0)
	check("anim has connections", #anim.connections > 0)

	AnimationController.stop(model)
	check("stop removes from activeAnimations", AnimationController.getState(model) == nil)
end

-- Test 3: State transitions
print("\n=== Test 3: State Transitions ===")
do
	local model = createMockModel("Copy")
	AnimationController.start(model, "Copy")

	-- Test basic state changes
	AnimationController.setState(model, "Walking")
	check("state changes to Walking", AnimationController.getState(model) == "Walking")

	AnimationController.setState(model, "Running")
	check("state changes to Running", AnimationController.getState(model) == "Running")

	AnimationController.setState(model, "Investigating")
	check("state changes to Investigating", AnimationController.getState(model) == "Investigating")

	AnimationController.setState(model, "Searching")
	check("state changes to Searching", AnimationController.getState(model) == "Searching")

	AnimationController.setState(model, "Observing")
	check("state changes to Observing", AnimationController.getState(model) == "Observing")

	AnimationController.setState(model, "Pursuing")
	check("state changes to Pursuing", AnimationController.getState(model) == "Pursuing")

	AnimationController.setState(model, "Disappearing")
	check("state changes to Disappearing", AnimationController.getState(model) == "Disappearing")

	AnimationController.setState(model, "Idle")
	check("state returns to Idle", AnimationController.getState(model) == "Idle")

	AnimationController.stop(model)
end

-- Test 4: Monster-specific states
print("\n=== Test 4: Monster-Specific States ===")
do
	-- Listener: Listening state
	local model = createMockModel("Listener")
	AnimationController.start(model, "Listener")

	AnimationController.setState(model, "Listening", Vector3.new(10, 5, 0))
	check("Listener enters Listening state", AnimationController.getState(model) == "Listening")

	AnimationController.stop(model)
end

do
	-- Crawler: Crawling, FastCrawling, Ambush, Emerging
	local model = createMockModel("Crawler")
	AnimationController.start(model, "Crawler")

	AnimationController.setState(model, "Crawling")
	check("Crawler enters Crawling state", AnimationController.getState(model) == "Crawling")

	AnimationController.setState(model, "FastCrawling")
	check(
		"Crawler enters FastCrawling state",
		AnimationController.getState(model) == "FastCrawling"
	)

	AnimationController.setState(model, "Ambush")
	check("Crawler enters Ambush state", AnimationController.getState(model) == "Ambush")

	AnimationController.setState(model, "Emerging")
	check("Crawler enters Emerging state", AnimationController.getState(model) == "Emerging")

	AnimationController.stop(model)
end

do
	-- Warden: Patrolling, Alert, HeavyIdle
	local model = createMockModel("Warden")
	AnimationController.start(model, "Warden")

	AnimationController.setState(model, "Patrolling")
	check("Warden enters Patrolling state", AnimationController.getState(model) == "Patrolling")

	AnimationController.setState(model, "Alert", Vector3.new(10, 5, 0))
	check("Warden enters Alert state", AnimationController.getState(model) == "Alert")

	AnimationController.setState(model, "HeavyIdle")
	check("Warden enters HeavyIdle state", AnimationController.getState(model) == "HeavyIdle")

	AnimationController.stop(model)
end

-- Test 5: setLookTarget
print("\n=== Test 5: Look Target ===")
do
	local model = createMockModel("Copy")
	AnimationController.start(model, "Copy")

	AnimationController.setState(model, "Investigating")
	AnimationController.setLookTarget(model, Vector3.new(10, 5, 10))

	local anim = AnimationController.getState(model) -- This won't give us the internal anim, but we can verify it doesn't error
	check("setLookTarget doesn't error", true)

	AnimationController.setLookTarget(model, nil)
	check("setLookTarget with nil doesn't error", true)

	AnimationController.stop(model)
end

-- Test 6: Walk cycle reset on state change
print("\n=== Test 6: Walk Cycle Reset ===")
do
	local model = createMockModel("Copy")
	AnimationController.start(model, "Copy")

	AnimationController.setState(model, "Walking")
	-- Simulate some walk cycles by accessing internal (we can't directly, but we test the API)
	AnimationController.setState(model, "Running")
	AnimationController.setState(model, "Walking")
	AnimationController.setState(model, "Crawling")
	AnimationController.setState(model, "FastCrawling")
	AnimationController.setState(model, "Patrolling")

	check("Walk cycle states don't error", true)

	AnimationController.stop(model)
end

-- Test 7: Multiple models independent
print("\n=== Test 7: Multiple Models Independence ===")
do
	local model1 = createMockModel("Copy")
	local model2 = createMockModel("Copy")

	AnimationController.start(model1, "Copy")
	AnimationController.start(model2, "Copy")

	AnimationController.setState(model1, "Walking")
	AnimationController.setState(model2, "Running")

	check("model1 is Walking", AnimationController.getState(model1) == "Walking")
	check("model2 is Running", AnimationController.getState(model2) == "Running")

	AnimationController.stop(model1)
	AnimationController.stop(model2)
end

-- Test 8: stop on non-existent model
print("\n=== Test 8: Stop on Non-existent Model ===")
do
	local model = createMockModel("Copy")
	AnimationController.stop(model) -- Should not error
	check("stop on unstarted model doesn't error", true)
end

-- Test 9: setState on non-existent model
print("\n=== Test 9: setState on Non-existent Model ===")
do
	local model = createMockModel("Copy")
	AnimationController.setState(model, "Walking") -- Should not error
	check("setState on unstarted model doesn't error", true)
end

-- Test 10: getState on non-existent model
print("\n=== Test 10: getState on Non-existent Model ===")
do
	local model = createMockModel("Copy")
	local state = AnimationController.getState(model)
	check("getState on unstarted model returns nil", state == nil)
end

-- Test 11: AnimationState type coverage
print("\n=== Test 11: All Animation States Accessible ===")
local allStates: { AnimationController.AnimationState } = {
	"Idle",
	"Walking",
	"Running",
	"Investigating",
	"Searching",
	"Observing",
	"Pursuing",
	"Disappearing",
	"Listening",
	"Crawling",
	"FastCrawling",
	"Ambush",
	"Emerging",
	"Patrolling",
	"Alert",
	"HeavyIdle",
}

for _, state in allStates do
	local model = createMockModel("Copy")
	AnimationController.start(model, "Copy")
	AnimationController.setState(model, state)
	check(`state {state} is valid`, AnimationController.getState(model) == state)
	AnimationController.stop(model)
end

-- Test 12: Error handling - model without PrimaryPart
print("\n=== Test 12: Error Handling ===")
do
	local model = Mocks.Instance.new("Model")
	model.Name = "NoRoot"
	local part = Mocks.Instance.new("Part")
	part.Parent = model
	-- No PrimaryPart set

	local success, err = pcall(function()
		AnimationController.new(model, "Copy")
	end)
	check("new throws error without PrimaryPart", not success and err:find("PrimaryPart"))
end

print(`\n=== SUMMARY: {total - failures}/{total} checks passed ===`)
if failures > 0 then
	error("animation unit tests failed")
end
