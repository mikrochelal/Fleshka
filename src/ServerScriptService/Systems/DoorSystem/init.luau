--!strict
-- Automatic story doors. Ordinary doors start open; story gates open when their objective
-- completes. Doors never receive player interaction prompts and never close during play.
--
--   * Closed panels block movement and sight (so THE COPY cannot see through them) but not
--     its path planning (a PathfindingModifier lets routes pass through).
--   * A door with `Locked` remains closed until DoorSystem.unlockAndOpen(id).
--
-- Everything is created at runtime on map parts and lasts for the session only.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local DoorConfig = require(ReplicatedStorage.Config.DoorConfig)
local Logger = require(ReplicatedStorage.Shared.Logger)
local NetService = require(script.Parent.Parent.Services.NetService)
local NoiseService = require(script.Parent.Parent.Services.NoiseService)
local ObjectiveService = require(script.Parent.Parent.Services.ObjectiveService)
local WorldService = require(script.Parent.Parent.Services.WorldService)
local Rules = require(script.Rules)

type Door = {
	id: string,
	model: Model,
	panel: BasePart,
	closedCFrame: CFrame,
	openCFrame: CFrame,
	isOpen: boolean,
	busy: boolean,
}

local DOOR_TAG = "TLS_Door"
local HANDLE_NAME = "TLS_DoorHandle"
local PROMPT_NAME = "TLS_Prompt"
local INTERACTABLE_TAG = "TLS_Interactable"

local log = Logger.new("Doors")

local DoorSystem = {}

local Theme = require(ReplicatedStorage.Config.ThemeConfig)
local function indicator(door: Door)
	local panel = door.panel
	local home = WorldService.runtimeFolder()
	local name = "Status_" .. door.id
	if home:FindFirstChild(name) then
		return
	end
	local lamp = Instance.new("Part")
	lamp.Name = name
	lamp.Anchored = true
	lamp.CanCollide = false
	lamp.CanTouch = false
	lamp.CanQuery = false
	lamp.Material = Enum.Material.Neon
	local across = panel.Size.X >= panel.Size.Z
	lamp.Size = if across then Vector3.new(2, 0.12, 0.19) else Vector3.new(0.19, 0.12, 2)
	lamp.CFrame = door.closedCFrame * CFrame.new(0, panel.Size.Y / 2 + 0.24, 0)
	lamp.Parent = home
	local function update()
		lamp.Color = if door.model:GetAttribute("DoorOpen")
			then Theme.Ready
			elseif door.model:GetAttribute("Locked") then Theme.Error
			else Theme.Wait
	end
	door.model:GetAttributeChangedSignal("DoorOpen"):Connect(update)
	door.model:GetAttributeChangedSignal("Locked"):Connect(update)
	update()
end
local doors: { [string]: Door } = {}
-- Slides the panel and waits until it arrives.
local function slideOpen(door: Door)
	local kind = tostring(door.model:GetAttribute("DoorType"))
	local seconds = DoorConfig.DoorSeconds[kind] or DoorConfig.OpenSeconds
	if kind == "Jammed" then
		NetService.fireAll("Sound", "Metal", door.panel.Position)
		local hop = TweenService:Create(
			door.panel,
			TweenInfo.new(0.3),
			{ CFrame = door.closedCFrame + Vector3.new(0, 0.43, 0) }
		)
		hop:Play()
		hop.Completed:Wait()
	elseif kind == "Card" then
		NetService.fireAll("Sound", "Pickup", door.panel.Position)
	elseif kind == "Airlock" then
		NetService.fireAll("Sound", "RadioStatic", door.panel.Position)
		task.wait(0.35)
	end
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local panelTween = TweenService:Create(door.panel, info, { CFrame = door.openCFrame })
	panelTween:Play()
	panelTween.Completed:Wait()
end

local function openDoor(door: Door)
	local position = door.closedCFrame.Position
	door.panel.CanCollide = false
	door.panel.CanQuery = false

	NetService.fireAll("Sound", "DoorOpen", position)
	NoiseService.emit(position, DoorConfig.OpenNoiseRadius, "DoorOpen")
	slideOpen(door)
	door.isOpen = true
	door.model:SetAttribute("DoorOpen", true)
	log:info(`{door.id} opened by story progression`)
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
	-- Older place versions tagged the whole door as an interactable. Remove that tag so
	-- InteractionSystem cannot recreate a manual Open/Close prompt on the door model.
	if CollectionService:HasTag(model, INTERACTABLE_TAG) then
		CollectionService:RemoveTag(model, INTERACTABLE_TAG)
	end
	if CollectionService:HasTag(panel, INTERACTABLE_TAG) then
		CollectionService:RemoveTag(panel, INTERACTABLE_TAG)
	end

	-- Remove only the legacy interaction object created by the previous DoorSystem.
	local legacyHandle = panel:FindFirstChild(HANDLE_NAME)
	if legacyHandle then
		if CollectionService:HasTag(legacyHandle, "TLS_Interactable") then
			CollectionService:RemoveTag(legacyHandle, "TLS_Interactable")
		end
		legacyHandle:Destroy()
	end
	local legacyPrompt = panel:FindFirstChild(PROMPT_NAME)
	if legacyPrompt and legacyPrompt:IsA("ProximityPrompt") then
		legacyPrompt:Destroy()
	end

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

	local door: Door = {
		id = id,
		model = model,
		panel = panel,
		closedCFrame = panel.CFrame,
		openCFrame = panel.CFrame + Vector3.new(0, panel.Size.Y, 0),
		isOpen = false,
		busy = false,
	}
	doors[id] = door
	-- The explicit ID allowlist is authoritative; stale saved `Locked` and `StoryLocked`
	-- attributes from earlier versions cannot keep ordinary doors shut.
	local isStoryLocked = DoorConfig.LockedAtStart[id] == true
	local initialState = Rules.initialState(isStoryLocked, DoorConfig.StartOpenWhenUnlocked)
	model:SetAttribute("Locked", initialState.locked)
	door.isOpen = initialState.isOpen
	panel.CFrame = if door.isOpen then door.openCFrame else door.closedCFrame
	panel.CanCollide = not door.isOpen
	panel.CanQuery = not door.isOpen
	-- Keep the door palette consistent; legacy blue panels are cleared for this session.
	panel.Color = if initialState.locked then DoorConfig.LockedColor else DoorConfig.UnlockedColor
	model:SetAttribute("DoorOpen", door.isOpen)
	model:SetAttribute("DoorType", DoorConfig.Types[id] or "Powered")
	indicator(door)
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
		openDoor(door)
		door.busy = false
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
	WorldService.onReady(function()
		for _, instance in WorldService.getTaggedInstances(DOOR_TAG) do
			setup(instance)
		end
		CollectionService:GetInstanceAddedSignal(DOOR_TAG):Connect(setup)

		local count = 0
		for _ in doors do
			count += 1
		end
		log:info(`{count} door(s) set up`)
	end)

	ObjectiveService.completed:Connect(function(completedId: string)
		local unlock = DoorConfig.UnlockedByObjective[completedId]
		if not unlock then
			return
		end
		local any = false
		for _, id in unlock do
			if DoorSystem.hasDoor(id) then
				any = DoorSystem.unlockAndOpen(id) or any
			end
		end
		if any then
			NetService.fireAll("Notify", "A security route is now open.", "info")
		end
	end)
end

return DoorSystem
