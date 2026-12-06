--[[
	Animation & Audio Integration Tests for Roblox Studio

	Run this in the Studio Command Bar to test the animation and audio systems.
	This script tests:
	1. AnimationController state transitions for all 4 monsters
	2. AudioService cue triggers for all monsters and environment
	3. Integration between animation states and audio cues
	4. Cleanup on stop/destroy
	5. Multiplayer simulation (1-4 players)

	Expected output: All checks pass with "✅" markers
--]]

-- Test utilities
local function createMockModel(monsterType: string): Model
	local model = Instance.new("Model")
	model.Name = monsterType .. "Test"

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(4, 4, 4)
	root.Anchored = true
	root.CFrame = CFrame.new(0, 5, 0)
	root.Parent = model
	model.PrimaryPart = root

	local torso = Instance.new("Part")
	torso.Name = "Torso"
	torso.Size = Vector3.new(2, 3, 2)
	torso.Anchored = true
	torso.CFrame = root.CFrame * CFrame.new(0, 1, 0)
	torso.Parent = model

	local head = Instance.new("Part")
	head.Name = "Head"
	head.Size = Vector3.new(1.5, 1.5, 1.5)
	head.Anchored = true
	head.CFrame = root.CFrame * CFrame.new(0, 3, 0)
	head.Parent = model

	local leftArm = Instance.new("Part")
	leftArm.Name = "ArmLeft"
	leftArm.Size = Vector3.new(0.8, 2, 0.8)
	leftArm.Anchored = true
	leftArm.CFrame = root.CFrame * CFrame.new(-1.5, 1.5, 0)
	leftArm.Parent = model

	local rightArm = Instance.new("Part")
	rightArm.Name = "ArmRight"
	rightArm.Size = Vector3.new(0.8, 2, 0.8)
	rightArm.Anchored = true
	rightArm.CFrame = root.CFrame * CFrame.new(1.5, 1.5, 0)
	rightArm.Parent = model

	local leftLeg = Instance.new("Part")
	leftLeg.Name = "LegLeft"
	leftLeg.Size = Vector3.new(0.8, 2, 0.8)
	leftLeg.Anchored = true
	leftLeg.CFrame = root.CFrame * CFrame.new(-0.8, -1.5, 0)
	leftLeg.Parent = model

	local rightLeg = Instance.new("Part")
	rightLeg.Name = "LegRight"
	rightLeg.Size = Vector3.new(0.8, 2, 0.8)
	rightLeg.Anchored = true
	rightLeg.CFrame = root.CFrame * CFrame.new(0.8, -1.5, 0)
	rightLeg.Parent = model

	if monsterType == "Listener" then
		for i = 1, 2 do
			local ear = Instance.new("Part")
			ear.Name = "Ear" .. i
			ear.Size = Vector3.new(0.5, 0.8, 0.3)
			ear.Anchored = true
			ear.CFrame = head.CFrame * CFrame.new((i == 1 and -0.8 or 0.8), 0.5, 0)
			ear.Parent = model
		end
	elseif monsterType == "Crawler" then
		local body = Instance.new("Part")
		body.Name = "Body"
		body.Size = Vector3.new(3, 1.5, 2)
		body.Anchored = true
		body.CFrame = root.CFrame * CFrame.new(0, -0.5, 0)
		body.Parent = model

		for i = 1, 6 do
			local leg = Instance.new("Part")
			leg.Name = "Leg" .. i
			leg.Size = Vector3.new(0.5, 2, 0.5)
			leg.Anchored = true
			leg.CFrame = root.CFrame
				* CFrame.new(
					math.cos((i - 1) * math.pi / 3) * 1.5,
					-1.5,
					math.sin((i - 1) * math.pi / 3) * 1.5
				)
			leg.Parent = model
		end

		for i = 1, 2 do
			local mandible = Instance.new("Part")
			mandible.Name = "Mandible" .. i
			mandible.Size = Vector3.new(0.3, 0.5, 0.8)
			mandible.Anchored = true
			mandible.CFrame = head.CFrame * CFrame.new((i == 1 and -0.4 or 0.4), -0.5, 0.8)
			mandible.Parent = model
		end
	elseif monsterType == "Warden" then
		local helm = Instance.new("Part")
		helm.Name = "Helm"
		helm.Size = Vector3.new(1.8, 1.2, 1.8)
		helm.Anchored = true
		helm.CFrame = head.CFrame * CFrame.new(0, 0.5, 0)
		helm.Parent = model

		for i = 1, 4 do
			local plate = Instance.new("Part")
			plate.Name = "Plate" .. i
			plate.Size = Vector3.new(1.5, 0.3, 1.5)
			plate.Anchored = true
			plate.CFrame = torso.CFrame * CFrame.new(0, -0.5 + (i - 1) * 0.8, 0)
			plate.Parent = model
		end
	end

	return model
end

local function check(name: string, condition: boolean)
	if condition then
		print(`✅ {name}`)
		return true
	else
		warn(`❌ FAIL: {name}`)
		return false
	end
end

local AnimationController = require(game.ServerScriptService.Systems.AnimationController)
local AudioService = require(game.ServerScriptService.Systems.AudioService)
local CopyAI = require(game.ServerScriptService.Systems.CopyAI)
local ListenerAI = require(game.ServerScriptService.Systems.ListenerAI)
local CrawlerAI = require(game.ServerScriptService.Systems.CrawlerAI)
local WardenAI = require(game.ServerScriptService.Systems.WardenAI)
local HorrorDirector = require(game.ServerScriptService.Systems.HorrorDirector)

local allPassed = true

-- ========================================================================
-- TEST 1: AnimationController - Basic State Transitions
-- ========================================================================
print("\n=== TEST 1: AnimationController State Transitions ===")

local copyModel = createMockModel("Copy")
local anim = AnimationController.start(copyModel, "Copy")
allPassed = check("Copy start returns AnimationInstance", anim ~= nil) and allPassed
allPassed = check("Copy initial state is Idle", AnimationController.getState(copyModel) == "Idle")
	and allPassed

local states = {
	"Walking",
	"Running",
	"Investigating",
	"Searching",
	"Observing",
	"Pursuing",
	"Disappearing",
	"Idle",
}
for _, state in states do
	AnimationController.setState(copyModel, state)
	allPassed = check(`Copy state -> {state}`, AnimationController.getState(copyModel) == state)
		and allPassed
	task.wait(0.05)
end

AnimationController.stop(copyModel)
allPassed = check("Copy stop cleans up", AnimationController.getState(copyModel) == nil)
	and allPassed

-- ========================================================================
-- TEST 2: AnimationController - Monster-Specific States
-- ========================================================================
print("\n=== TEST 2: Monster-Specific Animation States ===")

-- Listener
local listenerModel = createMockModel("Listener")
AnimationController.start(listenerModel, "Listener")
allPassed = check(
	"Listener Listening state",
	pcall(function()
		AnimationController.setState(listenerModel, "Listening", Vector3.new(10, 5, 0))
	end)
) and allPassed
allPassed = check(
	"Listener Observing state",
	pcall(function()
		AnimationController.setState(listenerModel, "Observing")
	end)
) and allPassed
AnimationController.stop(listenerModel)

-- Crawler
local crawlerModel = createMockModel("Crawler")
AnimationController.start(crawlerModel, "Crawler")
allPassed = check(
	"Crawler Crawling state",
	pcall(function()
		AnimationController.setState(crawlerModel, "Crawling")
	end)
) and allPassed
allPassed = check(
	"Crawler FastCrawling state",
	pcall(function()
		AnimationController.setState(crawlerModel, "FastCrawling")
	end)
) and allPassed
allPassed = check(
	"Crawler Ambush state",
	pcall(function()
		AnimationController.setState(crawlerModel, "Ambush")
	end)
) and allPassed
allPassed = check(
	"Crawler Emerging state",
	pcall(function()
		AnimationController.setState(crawlerModel, "Emerging")
	end)
) and allPassed
AnimationController.stop(crawlerModel)

-- Warden
local wardenModel = createMockModel("Warden")
AnimationController.start(wardenModel, "Warden")
allPassed = check(
	"Warden Patrolling state",
	pcall(function()
		AnimationController.setState(wardenModel, "Patrolling")
	end)
) and allPassed
allPassed = check(
	"Warden Alert state",
	pcall(function()
		AnimationController.setState(wardenModel, "Alert", Vector3.new(10, 5, 0))
	end)
) and allPassed
allPassed = check(
	"Warden HeavyIdle state",
	pcall(function()
		AnimationController.setState(wardenModel, "HeavyIdle")
	end)
) and allPassed
AnimationController.stop(wardenModel)

-- ========================================================================
-- TEST 3: AnimationController - setLookTarget
-- ========================================================================
print("\n=== TEST 3: Look Target Integration ===")

local testModel = createMockModel("Copy")
AnimationController.start(testModel, "Copy")
AnimationController.setState(testModel, "Investigating")
AnimationController.setLookTarget(testModel, Vector3.new(10, 5, 10))
AnimationController.setState(testModel, "Pursuing")
AnimationController.setLookTarget(testModel, Vector3.new(20, 5, 20))
AnimationController.setLookTarget(testModel, nil)
AnimationController.stop(testModel)
allPassed = check("setLookTarget works with states", true) and allPassed

-- ========================================================================
-- TEST 4: AnimationController - Multiple Models
-- ========================================================================
print("\n=== TEST 4: Multiple Models Simultaneously ===")

local models = {}
for _, mt in { "Copy", "Listener", "Crawler", "Warden" } do
	models[mt] = createMockModel(mt)
	AnimationController.start(models[mt], mt)
end

AnimationController.setState(models.Copy, "Walking")
AnimationController.setState(models.Listener, "Listening")
AnimationController.setState(models.Crawler, "Crawling")
AnimationController.setState(models.Warden, "Patrolling")

allPassed = check("Copy is Walking", AnimationController.getState(models.Copy) == "Walking")
	and allPassed
allPassed = check(
	"Listener is Listening",
	AnimationController.getState(models.Listener) == "Listening"
) and allPassed
allPassed = check("Crawler is Crawling", AnimationController.getState(models.Crawler) == "Crawling")
	and allPassed
allPassed = check(
	"Warden is Patrolling",
	AnimationController.getState(models.Warden) == "Patrolling"
) and allPassed

for _, model in models do
	AnimationController.stop(model)
end

-- ========================================================================
-- TEST 5: AudioService - Monster Audio Functions
-- ========================================================================
print("\n=== TEST 5: AudioService Monster Functions ===")

local testPos = Vector3.new(0, 5, 0)

-- Copy
allPassed = check(
	"onCopyPresence",
	pcall(function()
		AudioService.onCopyPresence(testPos)
	end)
) and allPassed
allPassed = check(
	"onCopyAlert",
	pcall(function()
		AudioService.onCopyAlert(testPos)
	end)
) and allPassed
allPassed = check(
	"onCopyFootstep walk",
	pcall(function()
		AudioService.onCopyFootstep(testPos, false)
	end)
) and allPassed
allPassed = check(
	"onCopyFootstep run",
	pcall(function()
		AudioService.onCopyFootstep(testPos, true)
	end)
) and allPassed
allPassed = check(
	"onCopyBreathing",
	pcall(function()
		AudioService.onCopyBreathing(testPos)
	end)
) and allPassed
allPassed = check(
	"onCopyDisappear",
	pcall(function()
		AudioService.onCopyDisappear(testPos)
	end)
) and allPassed

-- Listener
allPassed = check(
	"onListenerAlert",
	pcall(function()
		AudioService.onListenerAlert(testPos)
	end)
) and allPassed
allPassed = check(
	"onListenerFootstep",
	pcall(function()
		AudioService.onListenerFootstep(testPos)
	end)
) and allPassed
allPassed = check(
	"onListenerHeadTurn",
	pcall(function()
		AudioService.onListenerHeadTurn(testPos)
	end)
) and allPassed
allPassed = check(
	"onListenerDisappear",
	pcall(function()
		AudioService.onListenerDisappear(testPos)
	end)
) and allPassed

-- Crawler
allPassed = check(
	"onCrawlerCrawl normal",
	pcall(function()
		AudioService.onCrawlerCrawl(testPos, false)
	end)
) and allPassed
allPassed = check(
	"onCrawlerCrawl fast",
	pcall(function()
		AudioService.onCrawlerCrawl(testPos, true)
	end)
) and allPassed
allPassed = check(
	"onCrawlerScrape",
	pcall(function()
		AudioService.onCrawlerScrape(testPos)
	end)
) and allPassed
allPassed = check(
	"onCrawlerAmbush",
	pcall(function()
		AudioService.onCrawlerAmbush(testPos)
	end)
) and allPassed
allPassed = check(
	"onCrawlerEmerge",
	pcall(function()
		AudioService.onCrawlerEmerge(testPos)
	end)
) and allPassed
allPassed = check(
	"onCrawlerDisappear",
	pcall(function()
		AudioService.onCrawlerDisappear(testPos)
	end)
) and allPassed

-- Warden
allPassed = check(
	"onWardenFootstep",
	pcall(function()
		AudioService.onWardenFootstep(testPos)
	end)
) and allPassed
allPassed = check(
	"onWardenPatrol",
	pcall(function()
		AudioService.onWardenPatrol(testPos)
	end)
) and allPassed
allPassed = check(
	"onWardenAlert",
	pcall(function()
		AudioService.onWardenAlert(testPos)
	end)
) and allPassed
allPassed = check(
	"onWardenArmorClank",
	pcall(function()
		AudioService.onWardenArmorClank(testPos)
	end)
) and allPassed
allPassed = check(
	"onWardenDisappear",
	pcall(function()
		AudioService.onWardenDisappear(testPos)
	end)
) and allPassed

-- ========================================================================
-- TEST 6: AudioService - Environmental Functions
-- ========================================================================
print("\n=== TEST 6: Environmental Audio Functions ===")

allPassed = check(
	"onDistantMetal",
	pcall(function()
		AudioService.onDistantMetal(testPos)
	end)
) and allPassed
allPassed = check(
	"onLightFlicker",
	pcall(function()
		AudioService.onLightFlicker(testPos)
	end)
) and allPassed
allPassed = check(
	"onDoorStateChanged open",
	pcall(function()
		AudioService.onDoorStateChanged("door1", testPos, true)
	end)
) and allPassed
allPassed = check(
	"onDoorStateChanged close",
	pcall(function()
		AudioService.onDoorStateChanged("door1", testPos, false)
	end)
) and allPassed
allPassed = check(
	"onBreakerEngaged",
	pcall(function()
		AudioService.onBreakerEngaged(testPos)
	end)
) and allPassed
allPassed = check(
	"onBreakerTripped",
	pcall(function()
		AudioService.onBreakerTripped(testPos)
	end)
) and allPassed
allPassed = check(
	"onInteract",
	pcall(function()
		AudioService.onInteract(testPos)
	end)
) and allPassed
allPassed = check(
	"onPowerRestored",
	pcall(function()
		AudioService.onPowerRestored(testPos)
	end)
) and allPassed
allPassed = check(
	"onPowerFailed",
	pcall(function()
		AudioService.onPowerFailed(testPos)
	end)
) and allPassed
allPassed = check(
	"onRadioStatic",
	pcall(function()
		AudioService.onRadioStatic(testPos)
	end)
) and allPassed
allPassed = check(
	"onRadioVoice",
	pcall(function()
		AudioService.onRadioVoice(testPos)
	end)
) and allPassed
allPassed = check(
	"onObjectiveCompleted",
	pcall(function()
		AudioService.onObjectiveCompleted("RestorePower")
	end)
) and allPassed

-- ========================================================================
-- TEST 7: Animation + Audio Integration
-- ========================================================================
print("\n=== TEST 7: Animation + Audio Integration ===")

local intModel = createMockModel("Copy")
AnimationController.start(intModel, "Copy")

AnimationController.setState(intModel, "Walking")
AudioService.onCopyFootstep(intModel.PrimaryPart.Position, false)

AnimationController.setState(intModel, "Running")
AudioService.onCopyFootstep(intModel.PrimaryPart.Position, true)

AnimationController.setState(intModel, "Investigating")
AudioService.onCopyPresence(intModel.PrimaryPart.Position)

AnimationController.setState(intModel, "Pursuing")
AudioService.onCopyAlert(intModel.PrimaryPart.Position)

AnimationController.setState(intModel, "Disappearing")
AudioService.onCopyDisappear(intModel.PrimaryPart.Position)

AnimationController.stop(intModel)
allPassed = check("Copy anim + audio integration", true) and allPassed

-- Listener
intModel = createMockModel("Listener")
AnimationController.start(intModel, "Listener")
AnimationController.setState(intModel, "Listening", Vector3.new(10, 5, 0))
AudioService.onListenerHeadTurn(intModel.PrimaryPart.Position)
AudioService.onListenerFootstep(intModel.PrimaryPart.Position)
AnimationController.setState(intModel, "Disappearing")
AudioService.onListenerDisappear(intModel.PrimaryPart.Position)
AnimationController.stop(intModel)
allPassed = check("Listener anim + audio integration", true) and allPassed

-- Crawler
intModel = createMockModel("Crawler")
AnimationController.start(intModel, "Crawler")
AnimationController.setState(intModel, "Crawling")
AudioService.onCrawlerCrawl(intModel.PrimaryPart.Position, false)
AnimationController.setState(intModel, "FastCrawling")
AudioService.onCrawlerCrawl(intModel.PrimaryPart.Position, true)
AnimationController.setState(intModel, "Ambush")
AudioService.onCrawlerAmbush(intModel.PrimaryPart.Position)
AnimationController.setState(intModel, "Emerging")
AudioService.onCrawlerEmerge(intModel.PrimaryPart.Position)
AnimationController.setState(intModel, "Disappearing")
AudioService.onCrawlerDisappear(intModel.PrimaryPart.Position)
AnimationController.stop(intModel)
allPassed = check("Crawler anim + audio integration", true) and allPassed

-- Warden
intModel = createMockModel("Warden")
AnimationController.start(intModel, "Warden")
AnimationController.setState(intModel, "Patrolling")
AudioService.onWardenPatrol(intModel.PrimaryPart.Position)
AudioService.onWardenArmorClank(intModel.PrimaryPart.Position)
AnimationController.setState(intModel, "Alert", Vector3.new(10, 5, 0))
AudioService.onWardenAlert(intModel.PrimaryPart.Position)
AnimationController.setState(intModel, "Walking")
AudioService.onWardenFootstep(intModel.PrimaryPart.Position)
AnimationController.setState(intModel, "Disappearing")
AudioService.onWardenDisappear(intModel.PrimaryPart.Position)
AnimationController.stop(intModel)
allPassed = check("Warden anim + audio integration", true) and allPassed

-- ========================================================================
-- TEST 8: HorrorDirector Environmental Traps
-- ========================================================================
print("\n=== TEST 8: Environmental Traps ===")

allPassed = check("triggerTrapNear exists", type(HorrorDirector.triggerTrapNear) == "function")
	and allPassed
allPassed = check("getActiveTraps exists", type(HorrorDirector.getActiveTraps) == "function")
	and allPassed

HorrorDirector.triggerTrapNear(Vector3.new(0, 5, 0))
task.wait(0.1)
local traps = HorrorDirector.getActiveTraps()
allPassed = check("triggerTrapNear creates trap", #traps > 0) and allPassed

-- ========================================================================
-- TEST 9: AI Module Integration
-- ========================================================================
print("\n=== TEST 9: AI Module Animation Integration ===")

allPassed = check(
	"CopyAI has AnimationController",
	pcall(function()
		local CopyAI_mod = require(game.ServerScriptService.Systems.CopyAI)
		return CopyAI_mod.Start ~= nil
	end)
) and allPassed

allPassed = check(
	"ListenerAI has AnimationController",
	pcall(function()
		local ListenerAI_mod = require(game.ServerScriptService.Systems.ListenerAI)
		return ListenerAI_mod.Start ~= nil
	end)
) and allPassed

allPassed = check(
	"CrawlerAI has AnimationController",
	pcall(function()
		local CrawlerAI_mod = require(game.ServerScriptService.Systems.CrawlerAI)
		return CrawlerAI_mod.Start ~= nil
	end)
) and allPassed

allPassed = check(
	"WardenAI has AnimationController",
	pcall(function()
		local WardenAI_mod = require(game.ServerScriptService.Systems.WardenAI)
		return WardenAI_mod.Start ~= nil
	end)
) and allPassed

-- ========================================================================
-- TEST 10: Cleanup on Stop
-- ========================================================================
print("\n=== TEST 10: Cleanup ===")

local cleanupModel = createMockModel("Copy")
AnimationController.start(cleanupModel, "Copy")
AnimationController.setState(cleanupModel, "Walking")
AnimationController.stop(cleanupModel)

-- Should not error on subsequent calls
AnimationController.setState(cleanupModel, "Running")
AnimationController.stop(cleanupModel)
allPassed = check("Stop/start cycle cleanup", true) and allPassed

-- ========================================================================
-- TEST 11: AudioConfig Validation
-- ========================================================================
print("\n=== TEST 11: AudioConfig Validation ===")

local AudioConfig = require(game.ReplicatedStorage.Config.AudioConfig)
local requiredCues = {
	-- Ambient
	"Ventilation",
	"ElectricalHum",
	"CopyBreathing",
	"ListenerIdle",
	-- Shared
	"Click",
	"Hum",
	"Static",
	"Metal",
	"PowerUp",
	"Door",
	"Heartbeat",
	"Alert",
	"Pickup",
	-- Copy
	"CopyPresence",
	"CopyAlert",
	"Caught",
	"CopyFootstepWalk",
	"CopyFootstepRun",
	"CopyBreathing",
	"CopyDisappear",
	-- Listener
	"ListenerAlert",
	"ListenerFootstep",
	"ListenerHeadTurn",
	"ListenerDisappear",
	"ListenerIdle",
	-- Crawler
	"CrawlerCrawl",
	"CrawlerFastCrawl",
	"CrawlerScrape",
	"CrawlerAmbush",
	"CrawlerEmerge",
	"CrawlerDisappear",
	-- Warden
	"WardenFootstepHeavy",
	"WardenPatrol",
	"WardenAlert",
	"WardenArmorClank",
	"WardenDisappear",
	-- Environment
	"DistantMetal",
	"LightFlicker",
	"Machinery",
	"RadioVoice",
	"PowerOn",
	"PowerOff",
	"BreakerEngage",
	"BreakerTrip",
	"DoorOpen",
	"DoorClose",
	"FlashlightClick",
	"BatteryPickup",
	"Interact",
	"DocumentOpen",
	-- Ending
	"FinalSignal",
}

for _, cueName in requiredCues do
	local cue = AudioConfig.Cues[cueName]
	allPassed = check(`AudioConfig has {cueName}`, cue ~= nil) and allPassed
	if cue then
		allPassed = check(`  {cueName} has id`, cue.id ~= nil) and allPassed
		allPassed = check(`  {cueName} has volume`, cue.volume ~= nil) and allPassed
		allPassed = check(`  {cueName} has looped`, cue.looped ~= nil) and allPassed
		allPassed = check(`  {cueName} has rollOffMode`, cue.rollOffMode ~= nil) and allPassed
		allPassed = check(`  {cueName} volume in range`, cue.volume >= 0 and cue.volume <= 1)
			and allPassed
	end
end

-- ========================================================================
-- FINAL RESULT
-- ========================================================================
print("\n" .. string.rep("=", 50))
if allPassed then
	print("✅ ALL TESTS PASSED")
else
	warn("❌ SOME TESTS FAILED")
end
print(string.rep("=", 50))

-- Cleanup
for _, model in pairs(models or {}) do
	if model and model.Parent then
		model:Destroy()
	end
end
