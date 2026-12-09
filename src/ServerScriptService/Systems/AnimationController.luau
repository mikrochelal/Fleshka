--!strict
-- Procedural animation controller for monsters. Uses Motor6D/CFrame manipulation
-- to animate body parts without external animation assets. Works with any
-- procedural model built from Parts with a Root part as PrimaryPart.

local RunService = game:GetService("RunService")
local MonsterAnimator = require(script.Parent.MonsterAnimator)

export type AnimationState =
	| "Idle"
	| "Walking"
	| "Running"
	| "Investigating"
	| "Searching"
	| "Observing"
	| "Pursuing"
	| "Disappearing"
	| "Listening"
	| "Crawling"
	| "FastCrawling"
	| "Ambush"
	| "Emerging"
	| "Patrolling"
	| "Alert"
	| "HeavyIdle"

type ArtGroupBinding = {
	model: Model,
	bone: BasePart,
	originalBoneCFrame: CFrame,
	originalPivot: CFrame,
}

export type AnimationConfig = {
	-- Base animation speeds (cycles per second)
	idleSpeed: number,
	walkSpeed: number,
	runSpeed: number,
	-- Intensity multipliers for different states
	walkIntensity: number,
	runIntensity: number,
	-- Part references for animation (empty arrays for missing parts - iteration works fine)
	parts: {
		root: BasePart,
		torso: BasePart?,
		head: BasePart?,
		leftArm: BasePart?,
		rightArm: BasePart?,
		leftLeg: BasePart?,
		rightLeg: BasePart?,
		-- Monster-specific parts (empty array if monster doesn't have these)
		ears: { BasePart },
		mandibles: { BasePart },
		helm: BasePart?,
		pauldrons: BasePart?,
		plates: { BasePart },
		body: BasePart?,
		legs: { BasePart },
	},
	-- Original CFrames for each part (relative to root)
	originalCFrames: { [string]: CFrame },
	-- Detailed anchored art groups that follow the procedural animation bones
	artGroups: { ArtGroupBinding },
}

local AnimationController = {}

-- Creates the animation controller for a monster model
function AnimationController.new(model: Model, monsterType: string): AnimationConfig
	local root = model.PrimaryPart
	if not root then
		error("Model must have a PrimaryPart set as Root")
	end

	-- Gather all parts
	local parts: {
		root: BasePart,
		torso: BasePart?,
		head: BasePart?,
		leftArm: BasePart?,
		rightArm: BasePart?,
		leftLeg: BasePart?,
		rightLeg: BasePart?,
		ears: { BasePart },
		mandibles: { BasePart },
		helm: BasePart?,
		pauldrons: BasePart?,
		plates: { BasePart },
		body: BasePart?,
		legs: { BasePart },
	} =
		{
			root = root,
			torso = (model:FindFirstChild("Torso") or model:FindFirstChild("Body")) :: BasePart?,
			body = model:FindFirstChild("Body") :: BasePart?,
			head = model:FindFirstChild("Head") :: BasePart?,
			leftArm = model:FindFirstChild("ArmLeft") :: BasePart?,
			rightArm = model:FindFirstChild("ArmRight") :: BasePart?,
			leftLeg = (
					model:FindFirstChild("LegLeft") or model:FindFirstChild("LegFL")
				) :: BasePart?,
			rightLeg = (
					model:FindFirstChild("LegRight") or model:FindFirstChild("LegFR")
				) :: BasePart?,
			ears = {} :: { BasePart },
			mandibles = {} :: { BasePart },
			plates = {} :: { BasePart },
			legs = {} :: { BasePart },
		}

	-- Collect monster-specific parts
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") then
			local name = child.Name
			if name:match("^Ear") then
				table.insert(parts.ears, child)
			elseif name:match("^Mandible") then
				table.insert(parts.mandibles, child)
			elseif name == "Helm" then
				parts.helm = child
			elseif name == "Pauldrons" then
				parts.pauldrons = child
			elseif name:match("^Plate") then
				table.insert(parts.plates, child)
			elseif name:match("^Leg") then
				if monsterType == "Crawler" or (not parts.leftLeg and not parts.rightLeg) then
					table.insert(parts.legs, child)
				end
			end
		end
	end

	-- Store original CFrames relative to root
	local originalCFrames: { [string]: CFrame } = {}
	for name, part in pairs(parts) do
		if typeof(part) == "Instance" and part:IsA("BasePart") then
			originalCFrames[name] = root.CFrame:ToObjectSpace(part.CFrame)
		elseif type(part) == "table" then
			for i, subPart in part do
				if subPart:IsA("BasePart") then
					originalCFrames[name .. i] = root.CFrame:ToObjectSpace(subPart.CFrame)
				end
			end
		end
	end

	local artGroups: { ArtGroupBinding } = {}
	for _, definition in
		{
			{ "ArtTorso", "Torso" },
			{ "ArtHead", "Head" },
			{ "ArtArmLeft", "ArmLeft" },
			{ "ArtArmRight", "ArmRight" },
			{ "ArtLegLeft", "LegLeft" },
			{ "ArtLegRight", "LegRight" },
		}
	do
		local group = model:FindFirstChild(definition[1])
		local bone = model:FindFirstChild(definition[2])
		if group and group:IsA("Model") and bone and bone:IsA("BasePart") then
			table.insert(artGroups, {
				model = group,
				bone = bone,
				originalBoneCFrame = bone.CFrame,
				originalPivot = group:GetPivot(),
			})
		end
	end
	if #artGroups > 0 and #artGroups ~= 6 then
		error(`Warden art rig needs six model/bone pairs; found {#artGroups}`)
	end

	-- Monster-specific configs
	local configs: { [string]: AnimationConfig } = {
		Copy = {
			idleSpeed = 0.3,
			walkSpeed = 1.8,
			runSpeed = 3.5,
			walkIntensity = 1.0,
			runIntensity = 1.5,
			parts = parts,
			originalCFrames = originalCFrames,
			artGroups = artGroups,
		},
		Listener = {
			idleSpeed = 0.25,
			walkSpeed = 1.5,
			runSpeed = 3.0,
			walkIntensity = 0.8,
			runIntensity = 1.3,
			parts = parts,
			originalCFrames = originalCFrames,
			artGroups = artGroups,
		},
		Crawler = {
			idleSpeed = 0.4,
			walkSpeed = 2.5,
			runSpeed = 4.5,
			walkIntensity = 1.2,
			runIntensity = 1.8,
			parts = parts,
			originalCFrames = originalCFrames,
			artGroups = artGroups,
		},
		Warden = {
			idleSpeed = 0.15,
			walkSpeed = 1.0,
			runSpeed = 2.2,
			walkIntensity = 0.7,
			runIntensity = 1.2,
			parts = parts,
			originalCFrames = originalCFrames,
			artGroups = artGroups,
		},
	}

	return configs[monsterType] or configs.Copy
end

-- Animation state for a monster
export type AnimationInstance = {
	config: AnimationConfig,
	model: Model,
	monsterType: string,
	currentState: AnimationState,
	stateTime: number,
	connections: { RBXScriptConnection },
	tweens: { Tween },
	walkCycle: number,
	-- For smooth transitions
	targetState: AnimationState?,
	transitionProgress: number,
	-- Procedural animation parameters
	breathingPhase: number,
	headTurnTarget: Vector3?,
	bodyLean: Vector3,
}

local activeAnimations: { [Model]: AnimationInstance } = {}

-- Helper: safely get a part's original CFrame
local function getOriginalCFrame(config: AnimationConfig, name: string, index: number?): CFrame
	if index then
		return config.originalCFrames[name .. index] or CFrame.identity
	else
		return config.originalCFrames[name] or CFrame.identity
	end
end

-- Helper: apply a CFrame offset to a part relative to root
local function applyOffset(root: BasePart, part: BasePart, offset: CFrame)
	local target = root.CFrame * offset
	local motor = part:FindFirstChildWhichIsA("Motor6D")
	if motor and motor.Part1 == part and motor.Part0 then
		motor.Transform = motor.C0:Inverse() * motor.Part0.CFrame:ToObjectSpace(target) * motor.C1
	else
		part.CFrame = target
	end
end

-- Stop all tweens for an animation instance
local function stopTweens(anim: AnimationInstance)
	for _, tween in anim.tweens do
		tween:Cancel()
	end
	table.clear(anim.tweens)
end

-- Stop all connections
local function stopConnections(anim: AnimationInstance)
	for _, conn in anim.connections do
		conn:Disconnect()
	end
	table.clear(anim.connections)
end

-- Idle animation: subtle breathing and micro-movements
local function animateIdle(anim: AnimationInstance, dt: number)
	local config = anim.config
	local root = config.parts.root
	local torso = config.parts.torso
	local head = config.parts.head

	anim.breathingPhase += dt * config.idleSpeed * 2 * math.pi
	local breath = math.sin(anim.breathingPhase) * 0.02

	if torso then
		local orig = getOriginalCFrame(config, "torso")
		applyOffset(root, torso, orig * CFrame.new(0, breath, 0))
	end

	if head then
		local orig = getOriginalCFrame(config, "head")
		-- Very subtle head breathing
		applyOffset(
			root,
			head,
			orig
				* CFrame.new(0, breath * 0.5, 0)
				* CFrame.Angles(0, math.sin(anim.breathingPhase * 0.3) * 0.05, 0)
		)
	end

	-- Subtle arm sway
	if config.parts.leftArm then
		local orig = getOriginalCFrame(config, "leftArm")
		applyOffset(
			root,
			config.parts.leftArm,
			orig * CFrame.Angles(math.sin(anim.breathingPhase * 0.5) * 0.02, 0, 0)
		)
	end
	if config.parts.rightArm then
		local orig = getOriginalCFrame(config, "rightArm")
		applyOffset(
			root,
			config.parts.rightArm,
			orig * CFrame.Angles(math.sin(anim.breathingPhase * 0.5 + math.pi) * 0.02, 0, 0)
		)
	end
end

-- Walking animation: alternating leg/arm movement
local function animateWalking(anim: AnimationInstance, dt: number, intensity: number)
	local config = anim.config
	local root = config.parts.root
	local torso = config.parts.torso
	local head = config.parts.head
	local leftArm = config.parts.leftArm
	local rightArm = config.parts.rightArm
	local leftLeg = config.parts.leftLeg
	local rightLeg = config.parts.rightLeg

	anim.walkCycle += dt * config.walkSpeed * intensity * 2 * math.pi
	local cycle = anim.walkCycle

	-- Legs: alternating forward/back
	if leftLeg then
		local orig = getOriginalCFrame(config, "leftLeg")
		local angle = math.sin(cycle) * 0.8 * intensity
		applyOffset(
			root,
			leftLeg,
			orig
				* CFrame.Angles(angle, 0, 0)
				* CFrame.new(0, math.max(0, -math.sin(cycle)) * 0.15 * intensity, 0)
		)
	end
	if rightLeg then
		local orig = getOriginalCFrame(config, "rightLeg")
		local angle = math.sin(cycle + math.pi) * 0.8 * intensity
		applyOffset(
			root,
			rightLeg,
			orig
				* CFrame.Angles(angle, 0, 0)
				* CFrame.new(0, math.max(0, -math.sin(cycle + math.pi)) * 0.15 * intensity, 0)
		)
	end

	-- Arms: opposite to legs
	if leftArm then
		local orig = getOriginalCFrame(config, "leftArm")
		local angle = math.sin(cycle + math.pi) * 0.6 * intensity
		applyOffset(root, leftArm, orig * CFrame.Angles(angle, 0, 0))
	end
	if rightArm then
		local orig = getOriginalCFrame(config, "rightArm")
		local angle = math.sin(cycle) * 0.6 * intensity
		applyOffset(root, rightArm, orig * CFrame.Angles(angle, 0, 0))
	end

	-- Torso: slight bob and twist
	if torso then
		local orig = getOriginalCFrame(config, "torso")
		local bob = math.abs(math.sin(cycle * 2)) * 0.05 * intensity
		local twist = math.sin(cycle) * 0.03 * intensity
		applyOffset(root, torso, orig * CFrame.new(0, bob, 0) * CFrame.Angles(0, twist, 0))
	end

	-- Head: counter-rotate slightly to look stable
	if head then
		local orig = getOriginalCFrame(config, "head")
		applyOffset(root, head, orig * CFrame.Angles(0, -math.sin(cycle) * 0.05 * intensity, 0))
	end

	-- Monster-specific additions
	-- Copy: subtle ear twitch
	for i, ear in config.parts.ears do
		if ear then
			local orig = getOriginalCFrame(config, "ears", i)
			applyOffset(
				root,
				ear,
				orig * CFrame.Angles(0, math.sin(cycle * 3) * 0.1 * intensity, 0)
			)
		end
	end

	-- Crawler: mandible movement
	for i, mandible in config.parts.mandibles do
		if mandible then
			local orig = getOriginalCFrame(config, "mandibles", i)
			applyOffset(
				root,
				mandible,
				orig * CFrame.Angles(math.sin(cycle * 4) * 0.15 * intensity, 0, 0)
			)
		end
	end

	-- Warden: plate clank
	for i, plate in config.parts.plates do
		if plate then
			local orig = getOriginalCFrame(config, "plates", i)
			local clank = math.sin(cycle * 2) * 0.02 * intensity
			applyOffset(root, plate, orig * CFrame.new(0, clank, 0))
		end
	end
end

-- Running animation: faster, more intense
local function animateRunning(anim: AnimationInstance, dt: number)
	animateWalking(anim, dt, anim.config.runIntensity)
end

-- Investigating: slow head/body turns toward target
local function animateInvestigating(anim: AnimationInstance, dt: number)
	local config = anim.config
	local root = config.parts.root
	local torso = config.parts.torso
	local head = config.parts.head

	anim.stateTime += dt

	if anim.headTurnTarget and head then
		local orig = getOriginalCFrame(config, "head")
		local direction = (anim.headTurnTarget - root.Position).Unit
		local lookCFrame = CFrame.lookAt(Vector3.zero, Vector3.new(direction.X, 0, direction.Z))
		local targetAngle = math.atan2(lookCFrame.LookVector.X, lookCFrame.LookVector.Z)

		-- Smooth turn
		local currentAngle = 0 -- Track current head angle
		currentAngle = currentAngle + (targetAngle - currentAngle) * math.min(dt * 3, 1)
		applyOffset(root, head, orig * CFrame.Angles(0, currentAngle, 0))
	end

	-- Slow body sway
	if torso then
		local orig = getOriginalCFrame(config, "torso")
		local sway = math.sin(anim.stateTime * 0.5) * 0.03
		applyOffset(root, torso, orig * CFrame.Angles(0, sway, 0))
	end

	-- Arms slightly raised
	if config.parts.leftArm then
		local orig = getOriginalCFrame(config, "leftArm")
		applyOffset(root, config.parts.leftArm, orig * CFrame.Angles(-0.3, 0, 0.1))
	end
	if config.parts.rightArm then
		local orig = getOriginalCFrame(config, "rightArm")
		applyOffset(root, config.parts.rightArm, orig * CFrame.Angles(-0.3, 0, -0.1))
	end
end

-- Searching: scanning movements
local function animateSearching(anim: AnimationInstance, dt: number)
	local config = anim.config
	local root = config.parts.root
	local torso = config.parts.torso
	local head = config.parts.head

	anim.stateTime += dt

	-- Head scanning left-right
	if head then
		local orig = getOriginalCFrame(config, "head")
		local scanAngle = math.sin(anim.stateTime * 1.2) * 0.8
		applyOffset(root, head, orig * CFrame.Angles(0, scanAngle, 0))
	end

	-- Torso follows head with delay
	if torso then
		local orig = getOriginalCFrame(config, "torso")
		local sway = math.sin(anim.stateTime * 0.8) * 0.3
		applyOffset(root, torso, orig * CFrame.Angles(0, sway, 0))
	end
end

-- Observing: unnaturally still with occasional micro-movements
local function animateObserving(anim: AnimationInstance, dt: number)
	local config = anim.config
	local root = config.parts.root
	local head = config.parts.head

	anim.stateTime += dt

	-- Mostly still - only very rare micro-movements
	if head and anim.stateTime % 3 < 0.1 then
		local orig = getOriginalCFrame(config, "head")
		local twitch = math.random() * 0.1 - 0.05
		applyOffset(root, head, orig * CFrame.Angles(0, twitch, 0))
	end
end

-- Pursuing: aggressive running with strong body language
local function animatePursuing(anim: AnimationInstance, dt: number)
	animateRunning(anim, dt)

	-- Additional aggressive posture
	local config = anim.config
	local root = config.parts.root
	local torso = config.parts.torso
	local head = config.parts.head

	if torso then
		local orig = getOriginalCFrame(config, "torso")
		-- Lean forward
		applyOffset(root, torso, orig * CFrame.Angles(-0.15, 0, 0) * CFrame.new(0, -0.1, 0))
	end

	if head then
		local orig = getOriginalCFrame(config, "head")
		-- Head forward, focused
		applyOffset(root, head, orig * CFrame.Angles(-0.1, 0, 0))
	end
end

-- Disappearing: fade out animation
local function animateDisappearing(anim: AnimationInstance, dt: number)
	-- Handled by Body.setTransparency, but we can add a collapse effect
	local config = anim.config
	local root = config.parts.root
	local torso = config.parts.torso

	anim.stateTime += dt
	local progress = math.clamp(anim.stateTime / 1.2, 0, 1) -- FadeTime from config

	if torso then
		local orig = getOriginalCFrame(config, "torso")
		-- Slight collapse
		applyOffset(
			root,
			torso,
			orig * CFrame.new(0, -0.5 * progress, 0) * CFrame.Angles(0.2 * progress, 0, 0)
		)
	end

	-- Limbs fold in
	for _, partName in { "leftArm", "rightArm", "leftLeg", "rightLeg" } do
		local part = config.parts[partName]
		if part then
			local orig = getOriginalCFrame(config, partName)
			applyOffset(root, part, orig * CFrame.Angles(0.5 * progress, 0, 0))
		end
	end
end

-- Listener-specific: Listening state (head/ears orient to sound)
local function animateListening(anim: AnimationInstance, dt: number)
	local config = anim.config
	local root = config.parts.root
	local head = config.parts.head
	local ears = config.parts.ears

	anim.stateTime += dt

	if anim.headTurnTarget and head then
		local orig = getOriginalCFrame(config, "head")
		local direction = (anim.headTurnTarget - root.Position).Unit
		local lookCFrame = CFrame.lookAt(Vector3.zero, Vector3.new(direction.X, 0, direction.Z))
		local targetAngle = math.atan2(lookCFrame.LookVector.X, lookCFrame.LookVector.Z)

		-- Smooth turn toward sound
		local currentAngle = 0
		currentAngle = currentAngle + (targetAngle - currentAngle) * math.min(dt * 4, 1)
		applyOffset(root, head, orig * CFrame.Angles(0, currentAngle, 0))
	end

	-- Ears twitch toward sound
	for i, ear in ears do
		if ear then
			local orig = getOriginalCFrame(config, "ears", i)
			local twitch = math.sin(anim.stateTime * 8) * 0.2
			applyOffset(root, ear, orig * CFrame.Angles(0, twitch * (i == 1 and 1 or -1), 0))
		end
	end

	-- Slow breathing
	animateIdle(anim, dt)
end

-- Crawler-specific: crawling animation
local function animateCrawling(anim: AnimationInstance, dt: number, intensity: number)
	local config = anim.config
	local root = config.parts.root
	local body = config.parts.body
	local head = config.parts.head
	local legs = config.parts.legs

	anim.walkCycle += dt * config.walkSpeed * intensity * 2 * math.pi
	local cycle = anim.walkCycle

	-- Body undulates
	if body then
		local orig = getOriginalCFrame(config, "body")
		local wave = math.sin(cycle) * 0.1 * intensity
		applyOffset(
			root,
			body,
			orig
				* CFrame.Angles(0, wave * 0.5, wave * 0.3)
				* CFrame.new(0, math.abs(math.sin(cycle * 2)) * 0.05 * intensity, 0)
		)
	end

	-- Head follows body
	if head then
		local orig = getOriginalCFrame(config, "head")
		applyOffset(root, head, orig * CFrame.Angles(0, math.sin(cycle * 0.5) * 0.2 * intensity, 0))
	end

	-- Legs move in wave pattern
	for i, leg in legs do
		if leg then
			local orig = getOriginalCFrame(config, "legs", i)
			local phase = cycle + (i - 1) * math.pi / 3
			local angle = math.sin(phase) * 0.6 * intensity
			applyOffset(
				root,
				leg,
				orig * CFrame.Angles(angle, math.sin(phase) * 0.3 * intensity, 0)
			)
		end
	end

	-- Mandibles click
	for i, mandible in config.parts.mandibles do
		if mandible then
			local orig = getOriginalCFrame(config, "mandibles", i)
			applyOffset(
				root,
				mandible,
				orig * CFrame.Angles(math.sin(cycle * 6) * 0.2 * intensity, 0, 0)
			)
		end
	end
end

-- Crawler fast crawling
local function animateFastCrawling(anim: AnimationInstance, dt: number)
	animateCrawling(anim, dt, anim.config.runIntensity)
end

-- Crawler ambush preparation
local function animateAmbush(anim: AnimationInstance, dt: number)
	local config = anim.config
	local root = config.parts.root
	local body = config.parts.body
	local head = config.parts.head

	anim.stateTime += dt

	-- Low, tense posture
	if body then
		local orig = getOriginalCFrame(config, "body")
		local tension = math.sin(anim.stateTime * 3) * 0.02
		applyOffset(root, body, orig * CFrame.new(0, -0.2 + tension, 0))
	end

	if head then
		local orig = getOriginalCFrame(config, "head")
		-- Fixed stare forward
		applyOffset(root, head, orig)
	end
end

-- Crawler emerging
local function animateEmerging(anim: AnimationInstance, dt: number)
	local config = anim.config
	local root = config.parts.root
	local body = config.parts.body

	anim.stateTime += dt
	local progress = math.clamp(anim.stateTime / 1.5, 0, 1)

	if body then
		local orig = getOriginalCFrame(config, "body")
		-- Rise up from low position
		applyOffset(root, body, orig * CFrame.new(0, -0.5 + progress * 0.5, 0))
	end
end

-- Warden-specific: heavy patrol
local function animatePatrolling(anim: AnimationInstance, dt: number)
	animateWalking(anim, dt, anim.config.walkIntensity * 0.8)

	-- Heavy footfalls - slower, more deliberate
	local config = anim.config
	local root = config.parts.root
	local torso = config.parts.torso

	anim.walkCycle += dt * config.walkSpeed * 0.7 * 2 * math.pi

	if torso then
		local orig = getOriginalCFrame(config, "torso")
		-- Heavy side-to-side sway
		local sway = math.sin(anim.walkCycle * 0.5) * 0.04
		applyOffset(
			root,
			torso,
			orig
				* CFrame.new(0, math.abs(math.sin(anim.walkCycle)) * 0.03, 0)
				* CFrame.Angles(0, sway, 0)
		)
	end
end

-- Warden alert
local function animateAlert(anim: AnimationInstance, dt: number)
	local config = anim.config
	local root = config.parts.root
	local torso = config.parts.torso
	local head = config.parts.head
	local helm = config.parts.helm

	anim.stateTime += dt

	-- Tense, ready posture
	if torso then
		local orig = getOriginalCFrame(config, "torso")
		applyOffset(root, torso, orig * CFrame.Angles(-0.05, 0, 0) * CFrame.new(0, -0.05, 0))
	end

	if head then
		local orig = getOriginalCFrame(config, "head")
		if anim.headTurnTarget then
			local direction = (anim.headTurnTarget - root.Position).Unit
			local lookCFrame = CFrame.lookAt(Vector3.zero, Vector3.new(direction.X, 0, direction.Z))
			local targetAngle = math.atan2(lookCFrame.LookVector.X, lookCFrame.LookVector.Z)
			applyOffset(root, head, orig * CFrame.Angles(0, targetAngle, 0))
		else
			applyOffset(root, head, orig)
		end
	end

	if helm then
		local orig = getOriginalCFrame(config, "helm")
		-- Helm glow pulse
		local pulse = math.sin(anim.stateTime * 6) * 0.1
		applyOffset(root, helm, orig * CFrame.new(0, pulse, 0))
	end
end

-- Warden heavy idle
local function animateHeavyIdle(anim: AnimationInstance, dt: number)
	local config = anim.config
	local root = config.parts.root
	local torso = config.parts.torso
	local head = config.parts.head

	anim.breathingPhase += dt * config.idleSpeed * 2 * math.pi
	local breath = math.sin(anim.breathingPhase) * 0.03

	if torso then
		local orig = getOriginalCFrame(config, "torso")
		applyOffset(
			root,
			torso,
			orig
				* CFrame.new(0, breath, 0)
				* CFrame.Angles(math.sin(anim.breathingPhase * 0.3) * 0.01, 0, 0)
		)
	end

	if head then
		local orig = getOriginalCFrame(config, "head")
		applyOffset(root, head, orig * CFrame.new(0, breath * 0.3, 0))
	end

	-- Occasional armor shift
	if math.random() < 0.005 then
		for i, plate in config.parts.plates do
			if plate then
				local orig = getOriginalCFrame(config, "plates", i)
				local shift = (math.random() - 0.5) * 0.02
				applyOffset(root, plate, orig * CFrame.new(shift, 0, 0))
				task.delay(0.5, function()
					if plate and plate.Parent then
						applyOffset(root, plate, orig)
					end
				end)
			end
		end
	end
end

-- Main animation update function
local function updateAnimation(anim: AnimationInstance, dt: number)
	local state = anim.currentState
	if MonsterAnimator.setState(anim.model, anim.monsterType, state) then
		return
	end

	if state == "Idle" then
		animateIdle(anim, dt)
	elseif state == "HeavyIdle" then
		animateHeavyIdle(anim, dt)
	elseif state == "Walking" then
		animateWalking(anim, dt, anim.config.walkIntensity)
	elseif state == "Patrolling" then
		animatePatrolling(anim, dt)
	elseif state == "Running" then
		animateRunning(anim, dt)
	elseif state == "FastCrawling" then
		animateFastCrawling(anim, dt)
	elseif state == "Pursuing" then
		animatePursuing(anim, dt)
	elseif state == "Investigating" then
		animateInvestigating(anim, dt)
	elseif state == "Searching" then
		animateSearching(anim, dt)
	elseif state == "Observing" then
		animateObserving(anim, dt)
	elseif state == "Disappearing" then
		animateDisappearing(anim, dt)
	elseif state == "Listening" then
		animateListening(anim, dt)
	elseif state == "Crawling" then
		animateCrawling(anim, dt, anim.config.walkIntensity)
	elseif state == "Ambush" then
		animateAmbush(anim, dt)
	elseif state == "Emerging" then
		animateEmerging(anim, dt)
	elseif state == "Alert" then
		animateAlert(anim, dt)
	end

	for _, binding in anim.config.artGroups do
		if binding.model.Parent and binding.bone.Parent then
			local motion = binding.bone.CFrame * binding.originalBoneCFrame:Inverse()
			binding.model:PivotTo(motion * binding.originalPivot)
		end
	end
end

-- Public API

-- Starts animating a monster model
function AnimationController.start(model: Model, monsterType: string): AnimationInstance
	if activeAnimations[model] then
		AnimationController.stop(model)
	end

	local config = AnimationController.new(model, monsterType)
	local anim: AnimationInstance = {
		config = config,
		model = model,
		monsterType = monsterType,
		currentState = "Idle",
		stateTime = 0,
		connections = {},
		tweens = {},
		walkCycle = 0,
		targetState = nil,
		transitionProgress = 0,
		breathingPhase = 0,
		headTurnTarget = nil,
		bodyLean = Vector3.zero,
	}

	activeAnimations[model] = anim

	-- Connect to RunService.Heartbeat for per-frame updates
	local connection = RunService.Heartbeat:Connect(function(dt)
		updateAnimation(anim, dt)
	end)
	table.insert(anim.connections, connection)

	return anim
end

-- Stops animating a monster model
function AnimationController.stop(model: Model)
	local anim = activeAnimations[model]
	if not anim then
		return
	end

	stopTweens(anim)
	stopConnections(anim)
	MonsterAnimator.stop(model)
	activeAnimations[model] = nil
end

-- Sets the animation state
function AnimationController.setState(model: Model, state: AnimationState, targetPosition: Vector3?)
	local anim = activeAnimations[model]
	if not anim then
		return
	end

	anim.currentState = state
	anim.stateTime = 0
	anim.headTurnTarget = targetPosition

	-- Reset walk cycle on state changes that use it
	if
		state == "Walking"
		or state == "Running"
		or state == "Crawling"
		or state == "FastCrawling"
		or state == "Patrolling"
	then
		anim.walkCycle = 0
	end
end

-- Gets the current animation state
function AnimationController.getState(model: Model): AnimationState?
	local anim = activeAnimations[model]
	return anim and anim.currentState
end

-- Sets the head turn target (for investigating, listening, alert states)
function AnimationController.setLookTarget(model: Model, target: Vector3?)
	local anim = activeAnimations[model]
	if anim then
		anim.headTurnTarget = target
	end
end

return AnimationController
