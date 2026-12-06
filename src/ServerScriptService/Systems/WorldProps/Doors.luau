--!strict
-- Door System: server-authoritative door behaviour for TLS_Door tagged models.
--
-- Doors are created by the map generator (Builder.buildPassage) as Models with a Panel part,
-- tagged TLS_Door and attributed with DoorId, RequiresPower, Locked, Sealed, RoomA, RoomB.
-- This system makes them interactive, animates open/close/lock, and enforces lock/power/seal rules.
-- Visual state indicators (status lights on frame) show door state to players.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local DoorConfig = require(ReplicatedStorage.Config.DoorConfig)
local GameState = require(ReplicatedStorage.Shared.GameState)
local InteractionSystem = require(script.Parent.Parent.InteractionSystem)
local Logger = require(ReplicatedStorage.Shared.Logger)
local PowerSystem = require(script.Parent.Parent.PowerSystem)
local SessionService = require(script.Parent.Parent.Parent.Services.SessionService)
local WorldProps = require(script.Parent)
local WorldService = require(script.Parent.Parent.Parent.Services.WorldService)
local AudioService = require(script.Parent.Parent.AudioService)

local DOOR_TAG = "TLS_Door"
local INTERACTABLE_TAG = "TLS_Interactable"

local log = Logger.new("Doors")

local Doors = {}

-- Door state stored on the model via attributes (replicates to clients):
--   Locked (bool)   - requires code/key to unlock
--   Powered (bool)  - requires facility power (TLS_PowerOn)
--   Sealed (bool)   - cannot be opened at all (quarantine, containment)
--   Open (bool)     - current open/closed state
--   Opening/Closing (bool) - intermediate animation states for visual feedback

export type DoorState = {
	model: Model,
	panel: BasePart,
	doorId: string,
	roomA: string,
	roomB: string,
	requiresPower: boolean,
	-- Runtime state (mirrored to attributes)
	locked: boolean,
	powered: boolean,
	sealed: boolean,
	open: boolean,
	opening: boolean,
	closing: boolean,
	-- Animation
	tween: Tween?,
	originalCFrame: CFrame,
	openCFrame: CFrame,
	-- Visual: status lights on frame
	statusLights: { BasePart },
}

local doors: { [string]: DoorState } = {} -- keyed by DoorId
local doorCount = 0

-- How far the door slides open (studs). Matches panel thickness + clearance.
local SLIDE_DISTANCE = DoorConfig.SlideDistance
local OPEN_TIME = DoorConfig.OpenTime
local CLOSE_TIME = DoorConfig.CloseTime
local LOCK_TIME = 0.4 -- Time for lock/unlock animation

-- Status light colors for different states
local LIGHT_COLORS = {
	Locked = Color3.fromRGB(180, 40, 40), -- Red
	Unpowered = Color3.fromRGB(220, 160, 30), -- Amber/Warning
	Sealed = Color3.fromRGB(180, 30, 30), -- Bright Red
	Closed = Color3.fromRGB(170, 50, 40), -- Dim Red
	Open = Color3.fromRGB(70, 170, 120), -- Green
	Opening = Color3.fromRGB(220, 180, 40), -- Yellow (animating)
	Closing = Color3.fromRGB(220, 180, 40), -- Yellow (animating)
}

-- Returns the door's panel part (the moving door leaf).
local function getPanel(model: Model): BasePart?
	return model.PrimaryPart
end

-- Determines the slide axis for a door panel based on its dimensions.
-- The panel is a thin slab (thickness = 0.4) in a doorway. The smaller dimension is the
-- thickness (wall normal), the larger is the width (along the wall).
-- Returns the local axis ("X" or "Z") that runs ALONG the wall.
local function getSlideAxis(panel: BasePart): string
	-- Thickness is always the smaller dimension (DOOR_THICKNESS = 0.4, clearWidth >= 4)
	if panel.Size.X < panel.Size.Z then
		-- X is thickness (East/West wall), Z runs along the wall
		return "Z"
	else
		-- Z is thickness (North/South wall), X runs along the wall
		return "X"
	end
end

-- Computes the open CFrame by sliding the panel along the wall toward the room
-- that has more wall space on that side of the doorway.
-- Uses WorldService zone centers to determine which room extends further in the
-- positive slide-axis direction.
local function computeOpenCFrame(panel: BasePart, roomA: string, roomB: string): CFrame
	local slideAxis = getSlideAxis(panel)
	local slideVector = if slideAxis == "X"
		then Vector3.new(SLIDE_DISTANCE, 0, 0)
		else Vector3.new(0, 0, SLIDE_DISTANCE)

	-- Get room zone centers from WorldService (available during collection)
	local zoneA = WorldService.getZone(roomA)
	local zoneB = WorldService.getZone(roomB)

	-- Default to positive slide direction if zones aren't available yet
	local direction = 1

	if zoneA and zoneB then
		local centerA = zoneA.CFrame.Position
		local centerB = zoneB.CFrame.Position

		-- Project room centers onto the panel's slide axis (in world space)
		local panelCFrame = panel.CFrame
		local worldSlideDir = panelCFrame:VectorToWorldSpace(slideVector).Unit

		local projA = centerA:Dot(worldSlideDir)
		local projB = centerB:Dot(worldSlideDir)

		-- Slide toward the room with the larger projection (further in +slide direction)
		direction = if projA > projB then 1 else -1
	end

	return panel.CFrame * (slideVector * direction)
end

-- Applies collision state: solid when closed, ghost when open.
local function setCollidable(panel: BasePart, collidable: boolean)
	panel.CanCollide = collidable
	panel.CanQuery = collidable
	panel.CanTouch = collidable
end

-- Finds status lights on the door model
local function getStatusLights(model: Model): { BasePart }
	local lights: { BasePart } = {}
	for _, child in model:GetDescendants() do
		if child:IsA("BasePart") and child.Name:find("StatusLight") then
			table.insert(lights, child)
		end
	end
	return lights
end

-- Updates status lights based on door state
local function updateStatusLights(state: DoorState)
	for _, light in state.statusLights do
		local pointLight = light:FindFirstChild("PointLight")
		if not pointLight then
			continue
		end

		local color: Color3
		local enabled = true
		local blink = false

		if state.sealed then
			color = LIGHT_COLORS.Sealed
			blink = true
		elseif state.locked then
			color = LIGHT_COLORS.Locked
			blink = true
		elseif state.requiresPower and not state.powered then
			color = LIGHT_COLORS.Unpowered
			blink = true
		elseif state.opening then
			color = LIGHT_COLORS.Opening
			blink = true
		elseif state.closing then
			color = LIGHT_COLORS.Closing
			blink = true
		elseif state.open then
			color = LIGHT_COLORS.Open
		else
			color = LIGHT_COLORS.Closed
		end

		light.Color = color
		pointLight.Color = color
		pointLight.Enabled = enabled

		-- Handle blinking for warning states
		if blink then
			-- Use a simple sine wave for pulsing (handled client-side ideally, but server sets base state)
			-- We'll set a Blink attribute for client to pick up
			light:SetAttribute("Blink", true)
		else
			light:SetAttribute("Blink", false)
		end
	end
end

-- Updates the model's attributes to match runtime state (replicates to clients).
local function publish(state: DoorState)
	local model = state.model
	model:SetAttribute("Locked", state.locked)
	model:SetAttribute("Powered", state.powered)
	model:SetAttribute("Sealed", state.sealed)
	model:SetAttribute("Open", state.open)
	model:SetAttribute("Opening", state.opening)
	model:SetAttribute("Closing", state.closing)

	-- Interaction prompt text based on state
	local promptText = if state.sealed
		then "Sealed"
		elseif state.locked then "Locked"
		elseif state.requiresPower and not state.powered then "Unpowered"
		elseif state.opening then "Opening..."
		elseif state.closing then "Closing..."
		elseif state.open then "Close"
		else "Open"
	model:SetAttribute("ActionText", promptText)
	model:SetAttribute("InteractEnabled", not state.sealed)

	-- Update visual status lights
	updateStatusLights(state)
end

-- Lock/unlock animation: quick rotation + color flash
local function animateLock(state: DoorState, locking: boolean)
	local panel = state.panel
	if not panel then
		return
	end

	-- Quick "thunk" animation - slight rotation then back
	local originalCFrame = panel.CFrame
	local lockAngle = if locking then 0.15 else -0.15
	local lockAxis = getSlideAxis(panel)
	local rotationCFrame = if lockAxis == "X"
		then CFrame.Angles(0, lockAngle, 0)
		else CFrame.Angles(0, -lockAngle, 0)

	local tweenInfo = TweenInfo.new(LOCK_TIME / 2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tween1 =
		TweenService:Create(panel, tweenInfo, { CFrame = originalCFrame * rotationCFrame })
	tween1:Play()

	tween1.Completed:Connect(function()
		local tween2 = TweenService:Create(panel, tweenInfo, { CFrame = originalCFrame })
		tween2:Play()
	end)

	-- Play lock/unlock sound
	AudioService.play(if locking then "BreakerEngage" else "BreakerTrip", panel.Position)
end

-- Animates the door panel to open or closed position.
local function animate(state: DoorState, opening: boolean)
	local panel = state.panel
	if not panel then
		return
	end

	if state.tween then
		state.tween:Cancel()
		state.tween = nil
	end

	-- Set intermediate state for visual feedback
	if opening then
		state.opening = true
		state.closing = false
	else
		state.opening = false
		state.closing = true
	end
	publish(state)

	local targetCFrame = if opening then state.openCFrame else state.originalCFrame
	local tweenInfo = TweenInfo.new(
		if opening then OPEN_TIME else CLOSE_TIME,
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.Out
	)
	local tween = TweenService:Create(panel, tweenInfo, { CFrame = targetCFrame })
	state.tween = tween
	tween:Play()

	-- Collision changes at the end of the animation
	tween.Completed:Connect(function()
		setCollidable(panel, not opening)
		state.tween = nil
		state.opening = false
		state.closing = false
		publish(state)
	end)
end

-- Checks if the door can be opened right now.
local function canOpen(state: DoorState): boolean
	if state.sealed then
		return false
	end
	if state.locked then
		return false
	end
	if state.requiresPower and not state.powered then
		return false
	end
	return true
end

-- Toggles the door open/closed if allowed.
local function toggleDoor(player: Player, state: DoorState): boolean
	if state.open then
		-- Closing is always allowed
		state.open = false
		animate(state, false)
		AudioService.onDoorStateChanged(state.doorId, state.panel.Position, false)
		log:info(`{player.Name} closed {state.doorId}`)
		return true
	else
		if not canOpen(state) then
			local reason = if state.sealed
				then "sealed"
				elseif state.locked then "locked"
				elseif state.requiresPower and not state.powered then "unpowered"
				else "unknown"
			-- Play denied sound/feedback
			if state.locked then
				animateLock(state, true) -- Lock animation as feedback
			end
			log:info(`{player.Name} tried to open {state.doorId} but it is {reason}`)
			return false
		end
		state.open = true
		animate(state, true)
		AudioService.onDoorStateChanged(state.doorId, state.panel.Position, true)
		log:info(`{player.Name} opened {state.doorId}`)
		return true
	end
end

-- Called when facility power is restored.
local function onPowerRestored()
	for _, state in doors do
		if state.requiresPower and not state.powered then
			state.powered = true
			publish(state)
			log:info(`{state.doorId} is now powered`)
			-- Play power-on sound at door
			AudioService.onPowerRestoredAt(state.panel.Position)
		end
	end
end

-- Called when an objective is completed (may unlock doors).
local function onObjectiveCompleted(objectiveId: string, _nextId: string?)
	-- Map of objectives to door IDs they unlock.
	-- Pattern: completing an objective in one area unlocks a progression gate to the next area.
	-- RestoreSystems (Electrical Control, G) → CommCenter (D) security door
	-- TraceSignal (Signal Analysis, C) → ObservationChamber (H) checkpoint
	-- InvestigateRadio (Monitor Room, B) → RestrictedArchive (F) archive code puzzle
	-- ReachCommCenter (CommCenter, D) → AccessControl (A) freight elevator escape route
	local unlockMap: { [string]: { string } } = {
		RestorePower = {}, -- Power doors handled by onPowerRestored
		RestoreSystems = { "Door_D_Antechamber_D_CommCenter" }, -- Security code door
		TraceSignal = { "Door_H_Checkpoint_H_ObservationChamber" }, -- Locked checkpoint
		InvestigateRadio = { "Door_F_DocumentArchive_F_RestrictedArchive" }, -- Archive code puzzle
		ReachCommCenter = { "Door_A_AccessControl_H_CargoCorridor" }, -- Freight elevator escape
	}
	local toUnlock = unlockMap[objectiveId]
	if toUnlock then
		for _, doorId in toUnlock do
			local state = doors[doorId]
			if state and state.locked then
				state.locked = false
				animateLock(state, false) -- Unlock animation
				publish(state)
				log:info(`Objective {objectiveId} unlocked {doorId}`)
			end
		end
	end
end

-- Collects all TLS_Door models from the world and initializes them.
local function collectDoors()
	for _, model in CollectionService:GetTagged(DOOR_TAG) do
		if not model:IsA("Model") or not model:IsDescendantOf(workspace) then
			continue
		end
		local panel = getPanel(model)
		if not panel then
			log:warn(`{model.Name} has no PrimaryPart (panel)`)
			continue
		end

		local doorId = model:GetAttribute("DoorId")
		if type(doorId) ~= "string" then
			log:warn(`{model.Name} missing DoorId attribute`)
			continue
		end
		if doors[doorId] then
			log:warn(`Duplicate DoorId: {doorId}`)
			continue
		end

		local requiresPower = model:GetAttribute("RequiresPower") == true
		local locked = model:GetAttribute("Locked") == true
		local sealed = model:GetAttribute("Sealed") == true
		local roomA = model:GetAttribute("RoomA")
		local roomB = model:GetAttribute("RoomB")
		if type(roomA) ~= "string" or type(roomB) ~= "string" then
			log:warn(`{doorId} missing RoomA/RoomB attributes`)
			continue
		end

		-- The panel starts transparent and non-collidable (draft state).
		-- We make it solid and opaque now.
		panel.Transparency = 0
		setCollidable(panel, true)

		local originalCFrame = panel.CFrame
		local openCFrame = computeOpenCFrame(panel, roomA, roomB)

		-- Find status lights
		local statusLights = getStatusLights(model)

		local state: DoorState = {
			model = model,
			panel = panel,
			doorId = doorId,
			roomA = roomA,
			roomB = roomB,
			requiresPower = requiresPower,
			locked = locked,
			powered = false, -- becomes true when power is restored
			sealed = sealed,
			open = false,
			opening = false,
			closing = false,
			originalCFrame = originalCFrame,
			openCFrame = openCFrame,
			statusLights = statusLights,
		}
		doors[doorId] = state
		doorCount += 1

		-- Tag as interactable so InteractionSystem adds a ProximityPrompt
		model:SetAttribute("Kind", "Door")
		model:SetAttribute("Id", doorId)
		model:SetAttribute("ObjectText", `Door to {roomB}`)
		publish(state)
		model:AddTag(INTERACTABLE_TAG)
	end
	log:info(`Collected {doorCount} door(s)`)
end

-- Interaction handler for Kind = "Door".
local function onDoorInteraction(player: Player, _target: Instance, id: string)
	local state = doors[id]
	if not state then
		return
	end

	-- Validate: player must be alive and in the session
	if not SessionService.isPlaying() then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end

	-- The InteractionSystem already validated distance and line of sight.
	-- We just toggle the door.
	toggleDoor(player, state)
end

function Doors.Start(_self: any)
	-- Wait for the map to be ready, then collect doors
	WorldService.onReady(function()
		WorldProps.ensure() -- ensures runtime props are placed (though doors are map-built)
		collectDoors()

		-- Register interaction handler
		InteractionSystem.registerKind("Door", onDoorInteraction)

		-- Listen for power restoration
		PowerSystem.restored:Connect(onPowerRestored)

		-- Listen for objective completion (may unlock doors)
		local ObjectiveService = require(script.Parent.Parent.Parent.Services.ObjectiveService)
		ObjectiveService.completed:Connect(onObjectiveCompleted)

		-- Check if power is already on (e.g., during testing)
		if ReplicatedStorage:GetAttribute(GameState.POWER_ATTRIBUTE) == true then
			task.defer(onPowerRestored)
		end
	end)
end

-- Exported for other systems (e.g., scripts that need to seal/unseal doors)
function Doors.setSealed(doorId: string, sealed: boolean)
	local state = doors[doorId]
	if state then
		state.sealed = sealed
		if sealed and state.open then
			-- Force close a sealed door
			state.open = false
			animate(state, false)
		end
		publish(state)
	end
end

function Doors.setLocked(doorId: string, locked: boolean)
	local state = doors[doorId]
	if state then
		local wasLocked = state.locked
		state.locked = locked
		if locked ~= wasLocked then
			animateLock(state, locked)
		end
		publish(state)
	end
end

function Doors.isOpen(doorId: string): boolean
	local state = doors[doorId]
	return state and state.open or false
end

function Doors.getDoorIds(): { string }
	local ids = {}
	for id in doors do
		table.insert(ids, id)
	end
	return ids
end

return Doors
