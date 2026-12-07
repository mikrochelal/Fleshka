--!strict
-- Working doors. The map generator builds every door as a Model tagged `TLS_Door` whose
-- panel is see-through and walkable (a draft). At runtime this system makes each panel
-- solid and gives it an interaction prompt; using the door slides the panel up into the
-- header and back.
--
--   * Closed panels block movement and sight (so THE COPY cannot see through them) but not
--     its path planning (a PathfindingModifier lets routes pass through).
--   * A door with `RequiresPower` and no power can still be forced open by hand: slow and
--     loud, so THE COPY may hear it. This keeps the entrance bulkhead passable.
--   * A door with `Locked` refuses to open until DoorSystem.setLocked(id, false).
--   * A door never closes on a player standing in the doorway.
--
-- Everything is created at runtime on map parts and lasts for the session only.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local DoorConfig = require(ReplicatedStorage.Config.DoorConfig)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Logger = require(ReplicatedStorage.Shared.Logger)
local InteractionSystem = require(script.Parent.InteractionSystem)
local NetService = require(script.Parent.Parent.Services.NetService)
local NoiseService = require(script.Parent.Parent.Services.NoiseService)
local ObjectiveService = require(script.Parent.Parent.Services.ObjectiveService)
local WorldService = require(script.Parent.Parent.Services.WorldService)
local Rules = require(script.Rules)

type Door = {
	id: string,
	model: Model,
	panel: BasePart,
	-- Interaction target. It rides on the panel but is tweened the opposite way, so the
	-- prompt always stays in the middle of the doorway.
	handle: Attachment,
	closedCFrame: CFrame,
	openCFrame: CFrame,
	lift: number,
	isOpen: boolean,
	busy: boolean,
}

local DOOR_TAG = "TLS_Door"
local INTERACTABLE_TAG = "TLS_Interactable"
local HANDLE_NAME = "TLS_DoorHandle"

local log = Logger.new("Doors")

local DoorSystem = {}

local doors: { [string]: Door } = {}

local function stateOf(door: Door, obstructed: boolean): Rules.State
	return {
		isOpen = door.isOpen,
		busy = door.busy,
		locked = door.model:GetAttribute("Locked") == true,
		requiresPower = door.model:GetAttribute("RequiresPower") == true,
		powerOn = ReplicatedStorage:GetAttribute(GameState.POWER_ATTRIBUTE) == true,
		obstructed = obstructed,
	}
end

local function refreshPrompt(door: Door)
	local actionText, objectText = Rules.promptText(stateOf(door, false))
	door.handle:SetAttribute("ActionText", actionText)
	door.handle:SetAttribute("ObjectText", objectText)
end

-- Whether a player's character is in (or right next to) the doorway.
local function isObstructed(door: Door): boolean
	local characters: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(characters, player.Character)
		end
	end
	if #characters == 0 then
		return false
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = characters
	local size = door.panel.Size + Vector3.one * (2 * DoorConfig.ClearancePadding)
	return #Workspace:GetPartBoundsInBox(door.closedCFrame, size, params) > 0
end

-- Slides the panel and waits until it arrives.
local function slide(door: Door, open: boolean, seconds: number)
	local info = TweenInfo.new(
		seconds,
		Enum.EasingStyle.Quad,
		if open then Enum.EasingDirection.Out else Enum.EasingDirection.In
	)
	local panelTween = TweenService:Create(
		door.panel,
		info,
		{ CFrame = if open then door.openCFrame else door.closedCFrame }
	)
	local handleTween = TweenService:Create(door.handle, info, {
		Position = if open then Vector3.new(0, -door.lift, 0) else Vector3.zero,
	})
	handleTween:Play()
	panelTween:Play()
	panelTween.Completed:Wait()
end

local function openDoor(door: Door, player: Player?, manual: boolean)
	local position = door.closedCFrame.Position
	local seconds = if manual then DoorConfig.ManualOpenSeconds else DoorConfig.OpenSeconds
	-- A normal door is passable at once. A forced one stays solid until it has been
	-- dragged most of the way up, so nobody slips through the gap early.
	local function release()
		door.panel.CanCollide = false
		door.panel.CanQuery = false
	end
	if manual then
		task.delay(seconds * DoorConfig.ManualPassableAt, release)
	else
		release()
	end

	NetService.fireAll("Sound", "DoorOpen", position)
	NoiseService.emit(
		position,
		if manual then DoorConfig.ManualNoiseRadius else DoorConfig.OpenNoiseRadius
	)
	if manual and player then
		NetService.fire("Notify", player, "No power. You force the door open by hand.", "info")
	end

	slide(door, true, seconds)
	door.isOpen = true
	door.model:SetAttribute("DoorOpen", true)
	local actor = if player then player.Name else "mission progression"
	log:info(`{door.id} opened by {actor}{if manual then " (by hand, no power)" else ""}`)
end

local function closeDoor(door: Door, player: Player)
	local position = door.closedCFrame.Position
	NetService.fireAll("Sound", "DoorClose", position)
	NoiseService.emit(position, DoorConfig.CloseNoiseRadius)

	slide(door, false, DoorConfig.CloseSeconds)
	if isObstructed(door) then
		-- Someone stepped into the doorway while it was closing: never trap them.
		slide(door, true, DoorConfig.OpenSeconds)
		return
	end
	door.panel.CanCollide = true
	door.panel.CanQuery = true
	door.isOpen = false
	door.model:SetAttribute("DoorOpen", false)
	log:info(`{door.id} closed by {player.Name}`)
end

local function onInteract(player: Player, target: Instance, id: string)
	local door = doors[id]
	if not door or target ~= door.handle then
		return
	end

	local decision = Rules.decide(stateOf(door, door.isOpen and isObstructed(door)))
	if not decision.allowed then
		if decision.reason == "locked" then
			NetService.fire("Notify", player, "This door is locked.", "warning")
		elseif decision.reason == "blocked" then
			NetService.fire("Notify", player, "Something is in the way.", "warning")
		end
		return
	end

	door.busy = true
	task.spawn(function()
		if decision.action == "Open" then
			openDoor(door, player, decision.mode == "Manual")
		else
			closeDoor(door, player)
		end
		door.busy = false
		refreshPrompt(door)
	end)
end

local function setup(instance: Instance)
	if not instance:IsA("Model") or not instance:IsDescendantOf(Workspace) then
		return
	end
	local model = instance
	local id = model:GetAttribute("DoorId")
	local panel = model.PrimaryPart
	if type(id) ~= "string" or not panel then
		log:warn(`{model:GetFullName()} is tagged {DOOR_TAG} but has no DoorId or PrimaryPart`)
		return
	end
	if doors[id] then
		return
	end

	-- Reuse a handle left by an earlier setup so a door never collects duplicates.
	local existing = panel:FindFirstChild(HANDLE_NAME)
	local handle: Attachment
	if existing and existing:IsA("Attachment") then
		handle = existing
	else
		handle = Instance.new("Attachment")
		handle.Name = HANDLE_NAME
	end
	handle.Position = Vector3.zero
	handle:SetAttribute("Kind", "Door")
	handle:SetAttribute("Id", id)
	handle.Parent = panel

	-- Path planning ignores the panel: THE COPY finds routes as if the door were open.
	if not panel:FindFirstChildOfClass("PathfindingModifier") then
		local modifier = Instance.new("PathfindingModifier")
		modifier.PassThrough = true
		modifier.Parent = panel
	end

	-- The draft panel is half transparent and walkable; this is the real, closed door.
	panel.Transparency = 0
	panel.CanCollide = true
	panel.CanQuery = true

	local lift = panel.Size.Y
	local door: Door = {
		id = id,
		model = model,
		panel = panel,
		handle = handle,
		closedCFrame = panel.CFrame,
		openCFrame = panel.CFrame + Vector3.new(0, lift, 0),
		lift = lift,
		isOpen = false,
		busy = false,
	}
	doors[id] = door
	if DoorConfig.LockedAtStart[id] then
		model:SetAttribute("Locked", true)
		panel.Color = DoorConfig.LockedColor
	end
	model:SetAttribute("DoorOpen", false)
	refreshPrompt(door)
	handle:AddTag(INTERACTABLE_TAG)
end

-- Locks or unlocks a door by its `DoorId`. Returns false when there is no such door.
function DoorSystem.setLocked(id: string, locked: boolean): boolean
	local door = doors[id]
	if not door then
		log:warn(`setLocked: no door named "{id}"`)
		return false
	end
	door.model:SetAttribute("Locked", locked)
	door.panel.Color = if locked then DoorConfig.LockedColor else DoorConfig.UnlockedColor
	refreshPrompt(door)
	log:info(`{id} {if locked then "locked" else "unlocked"}`)
	return true
end

-- Unlocks a progression door and opens it with the normal door animation.
function DoorSystem.unlockAndOpen(id: string): boolean
	local door = doors[id]
	if not door then
		return false
	end

	if door.model:GetAttribute("Locked") == true then
		DoorSystem.setLocked(id, false)
	end
	if door.isOpen or door.busy then
		return true
	end

	door.busy = true
	task.spawn(function()
		openDoor(door, nil, false)
		door.busy = false
		refreshPrompt(door)
	end)
	return true
end

function DoorSystem.hasDoor(id: string): boolean
	return doors[id] ~= nil
end

function DoorSystem.isOpen(id: string): boolean
	local door = doors[id]
	return door ~= nil and door.isOpen
end

function DoorSystem.Start(_self: any)
	InteractionSystem.registerKind("Door", onInteract)

	WorldService.onReady(function()
		for _, instance in CollectionService:GetTagged(DOOR_TAG) do
			setup(instance)
		end
		CollectionService:GetInstanceAddedSignal(DOOR_TAG):Connect(setup)

		local count = 0
		for _ in doors do
			count += 1
		end
		log:info(`{count} door(s) set up`)
	end)

	-- Powered doors change wording when the power comes back.
	ReplicatedStorage:GetAttributeChangedSignal(GameState.POWER_ATTRIBUTE):Connect(function()
		for _, door in doors do
			refreshPrompt(door)
		end
	end)

	ObjectiveService.completed:Connect(function(completedId: string)
		local unlock = DoorConfig.UnlockedByObjective[completedId]
		if not unlock then
			return
		end
		local any = false
		for _, id in unlock do
			if DoorSystem.hasDoor(id) then
				local openOnUnlock = DoorConfig.OpenOnUnlock[completedId]
				if openOnUnlock and openOnUnlock[id] then
					any = DoorSystem.unlockAndOpen(id) or any
				else
					any = DoorSystem.setLocked(id, false) or any
				end
			end
		end
		if any then
			NetService.fireAll("Notify", "A security door has been unlocked.", "info")
		end
	end)
end

return DoorSystem
