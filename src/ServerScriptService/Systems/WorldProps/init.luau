--!strict
-- Creates the gameplay objects listed in Data/PropList when the game starts, inside
-- Workspace.TLS_Runtime. They exist only while the game runs and are never saved, so the
-- Studio-built map is not modified. Where the map already has a suitable part (`reuse`),
-- that part is made interactive instead; the tags and attributes added to it are likewise
-- runtime-only.
--
-- STAGE 9: Enhanced with per-kind visual details (screen glows, indicator lights, particle effects)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.Logger)
local PropList = require(script.Parent.Parent.Data.PropList) :: any
local WorldService = require(script.Parent.Parent.Services.WorldService)
local Placement = require(script.Placement)
local TaskArt = require(script.TaskArt)
local StateVisuals = require(script.StateVisuals)

type Look = { material: Enum.Material, color: Color3, reflectance: number? }

local INTERACTABLE_TAG = "TLS_Interactable"
local RUNTIME_ATTRIBUTE = "TLS_RuntimeProp"
local LABEL_NAME = "TLS_Label"

-- Base material looks for different prop types
local LOOKS: { [string]: Look } = {
	paper = {
		material = Enum.Material.SmoothPlastic,
		color = Color3.fromRGB(196, 194, 180),
		reflectance = 0.02,
	},
	panel = {
		material = Enum.Material.Metal,
		color = Color3.fromRGB(70, 130, 140),
		reflectance = 0.15,
	},
	radio = {
		material = Enum.Material.Metal,
		color = Color3.fromRGB(48, 52, 56),
		reflectance = 0.1,
	},
	battery = {
		material = Enum.Material.SmoothPlastic,
		color = Color3.fromRGB(150, 128, 60),
		reflectance = 0.05,
	},
	terminal = {
		material = Enum.Material.Metal,
		color = Color3.fromRGB(60, 80, 90),
		reflectance = 0.2,
	},
	screen = {
		material = Enum.Material.Neon,
		color = Color3.fromRGB(70, 170, 120),
		reflectance = 1,
	},
	warning = {
		material = Enum.Material.Neon,
		color = Color3.fromRGB(220, 160, 30),
		reflectance = 1,
	},
	danger = { material = Enum.Material.Neon, color = Color3.fromRGB(220, 50, 40), reflectance = 1 },
	keypad = {
		material = Enum.Material.Metal,
		color = Color3.fromRGB(40, 42, 46),
		reflectance = 0.3,
	},
	breaker = {
		material = Enum.Material.Metal,
		color = Color3.fromRGB(80, 85, 90),
		reflectance = 0.25,
	},
	medical = {
		material = Enum.Material.SmoothPlastic,
		color = Color3.fromRGB(180, 190, 185),
		reflectance = 0.1,
	},
	industrial = {
		material = Enum.Material.Metal,
		color = Color3.fromRGB(80, 82, 85),
		reflectance = 0.18,
	},
	archive = {
		material = Enum.Material.Wood,
		color = Color3.fromRGB(90, 80, 70),
		reflectance = 0.05,
	},
	locker = {
		material = Enum.Material.Metal,
		color = Color3.fromRGB(70, 72, 76),
		reflectance = 0.12,
	},
}
local STAND_LOOK: Look =
	{ material = Enum.Material.Metal, color = Color3.fromRGB(58, 60, 64), reflectance = 0.1 }

local log = Logger.new("WorldProps")

local WorldProps = {}

local built = false
local props: { [string]: Instance } = {}

local function newPart(
	name: string,
	zone: BasePart,
	box: Placement.Box,
	look: Look,
	parent: Instance
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = Vector3.new(box.sx, box.sy, box.sz)
	-- Offsets are relative to the room's centre and floor; the zone box gives both.
	part.CFrame = zone.CFrame * CFrame.new(box.ox, -zone.Size.Y / 2 + box.oy, box.oz)
	part.Material = look.material
	part.Color = look.color
	if look.reflectance then
		part.Reflectance = look.reflectance
	end
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function buildWorktable(zone: BasePart, box: Placement.Box, parent: Instance)
	local topThickness = math.clamp(box.sy * 0.08, 0.12, 0.22)
	local legWidth = math.clamp(math.min(box.sx, box.sz) * 0.08, 0.12, 0.22)
	local legHeight = math.max(box.sy - topThickness, 0.2)
	local insetX = math.max(box.sx / 2 - legWidth / 2, 0)
	local insetZ = math.max(box.sz / 2 - legWidth / 2, 0)
	local railHeight = math.min(0.16, legHeight * 0.16)
	local railY = box.sy - topThickness - railHeight / 2

	newPart("Worktop", zone, {
		ox = box.ox,
		oy = box.sy - topThickness / 2,
		oz = box.oz,
		sx = box.sx,
		sy = topThickness,
		sz = box.sz,
	}, STAND_LOOK, parent)
	for xSign = -1, 1, 2 do
		for zSign = -1, 1, 2 do
			newPart(`Leg_{if xSign < 0 then "L" else "R"}_{if zSign < 0 then "F" else "B"}`, zone, {
				ox = box.ox + xSign * insetX,
				oy = legHeight / 2,
				oz = box.oz + zSign * insetZ,
				sx = legWidth,
				sy = legHeight,
				sz = legWidth,
			}, STAND_LOOK, parent)
		end
	end
	for _, zSign in { -1, 1 } do
		newPart(`Apron_{if zSign < 0 then "Front" else "Back"}`, zone, {
			ox = box.ox,
			oy = railY,
			oz = box.oz + zSign * insetZ,
			sx = math.max(box.sx - legWidth, legWidth),
			sy = railHeight,
			sz = legWidth * 0.55,
		}, STAND_LOOK, parent)
	end
	for _, xSign in { -1, 1 } do
		newPart(`Apron_{if xSign < 0 then "Left" else "Right"}`, zone, {
			ox = box.ox + xSign * insetX,
			oy = railY,
			oz = box.oz,
			sx = legWidth * 0.55,
			sy = railHeight,
			sz = math.max(box.sz - legWidth, legWidth),
		}, STAND_LOOK, parent)
	end
end

local function mountedCFrame(
	def: Placement.PropDef,
	zone: BasePart,
	placement: Placement.Result,
	authoredAnchor: BasePart?
): CFrame
	local item = placement.item
	local localPosition = Vector3.new(item.ox, -zone.Size.Y / 2 + item.oy, item.oz)
	if authoredAnchor and def.wallMount then
		local hint = zone.CFrame:PointToObjectSpace(authoredAnchor.Position)
		local half = zone.Size / 2
		local distanceX = half.X - math.abs(hint.X)
		local distanceZ = half.Z - math.abs(hint.Z)
		local normalX = distanceX <= distanceZ
		local sign = if normalX
			then (if hint.X >= 0 then 1 else -1)
			else (if hint.Z >= 0 then 1 else -1)
		local yaw = if normalX
			then (if sign > 0 then math.pi / 2 else -math.pi / 2)
			else (if sign > 0 then 0 else math.pi)
		return CFrame.new(authoredAnchor.Position) * CFrame.Angles(0, yaw, 0)
	end
	if authoredAnchor and not def.stand then
		return authoredAnchor.CFrame
	end
	if not def.wallMount then
		return zone.CFrame * CFrame.new(localPosition)
	end

	local hint = if authoredAnchor
		then zone.CFrame:PointToObjectSpace(authoredAnchor.Position)
		else localPosition
	local half = zone.Size / 2
	local distanceX = half.X - math.abs(hint.X)
	local distanceZ = half.Z - math.abs(hint.Z)
	local normalX = distanceX <= distanceZ
	local sign = if normalX
		then (if hint.X >= 0 then 1 else -1)
		else (if hint.Z >= 0 then 1 else -1)
	local yaw = if normalX
		then (if sign > 0 then math.pi / 2 else -math.pi / 2)
		else (if sign > 0 then 0 else math.pi)
	local x = if normalX then sign * (half.X - item.sz / 2 + 0.035) else item.ox
	local z = if normalX then item.oz else sign * (half.Z - item.sz / 2 + 0.035)
	return zone.CFrame * CFrame.new(x, localPosition.Y, z) * CFrame.Angles(0, yaw, 0)
end

local function create(def: Placement.PropDef, zone: BasePart, authoredAnchor: BasePart?): Instance
	local placement = Placement.resolve(def, zone.Size.X, zone.Size.Z)
	local model = Instance.new("Model")
	model.Name = def.id

	if authoredAnchor and placement.stand and not def.wallMount then
		local anchorPosition = zone.CFrame:PointToObjectSpace(authoredAnchor.Position)
		placement.stand.ox = anchorPosition.X
		placement.stand.oz = anchorPosition.Z
		placement.item.ox = anchorPosition.X
		placement.item.oz = anchorPosition.Z
	end
	if placement.stand and not def.wallMount then
		buildWorktable(zone, placement.stand, model)
	end
	-- Determine look based on kind for more specific materials
	local lookKey = def.look
	if
		def.kind:find("Terminal")
		or def.kind:find("Console")
		or def.kind:find("Analyzer")
		or def.kind:find("Keypad")
		or def.kind:find("Cooling")
		or def.kind:find("Server")
		or def.kind:find("DataRecovery")
	then
		lookKey = "terminal"
	elseif def.kind:find("Breaker") then
		lookKey = "breaker"
	elseif def.kind:find("Med") or def.kind:find("Dispensing") or def.kind:find("Anesthesia") then
		lookKey = "medical"
	elseif
		def.kind:find("Generator")
		or def.kind:find("SwitchGear")
		or def.kind:find("Transformer")
		or def.kind:find("Fuel")
		or def.kind:find("Fan")
		or def.kind:find("Ventilation")
		or def.kind:find("Valve")
		or def.kind:find("Gauge")
	then
		lookKey = "industrial"
	elseif def.kind:find("Archive") or def.kind:find("File") or def.kind:find("Tape") then
		lookKey = "archive"
	elseif def.kind:find("Locker") or def.kind:find("BodyLocker") then
		lookKey = "locker"
	elseif def.kind:find("Antenna") or def.kind:find("Signal") or def.kind:find("Mast") then
		lookKey = "panel"
	end

	local item = newPart("Item", zone, placement.item, LOOKS[lookKey] or LOOKS.panel, model)
	item.CFrame = mountedCFrame(def, zone, placement, authoredAnchor)
	model.PrimaryPart = item
	model:SetAttribute(RUNTIME_ATTRIBUTE, true)
	model.Parent = WorldService.runtimeFolder()

	-- Add kind-specific visuals
	TaskArt.build(model, def.id, def.kind, item)

	return model
end

local function hideAuthoredPlaceholder(anchor: BasePart)
	anchor:RemoveTag(INTERACTABLE_TAG)
	anchor.Transparency = 1
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	local preview = anchor:FindFirstChild("TLS_ArtPreview", true)
	if preview then
		for _, descendant in preview:GetDescendants() do
			if descendant:IsA("BasePart") then
				descendant.Transparency = 1
				descendant.CanCollide = false
				descendant.CanQuery = false
				descendant.CanTouch = false
			end
		end
	end
end

local function findReusable(def: Placement.PropDef): BasePart?
	local name = def.reuse
	local folder = WorldService.getRoomFolder(def.room)
	if not name or not folder then
		return nil
	end
	local found = folder:FindFirstChild(name, true)
	return if found and found:IsA("BasePart") then found else nil
end

-- Builds every prop once. Safe to call from any system, any number of times, after the map
-- is ready.
function WorldProps.ensure()
	if built then
		return
	end
	built = true

	local count = 0
	local list: { Placement.PropDef } = PropList
	for _, def in list do
		local zone = WorldService.getZone(def.room)
		if not zone then
			log:warn(`Room "{def.room}" not found; prop "{def.id}" was not placed`)
			continue
		end

		local authoredAnchor = findReusable(def)
		local target = create(def, zone, authoredAnchor)
		if authoredAnchor then
			hideAuthoredPlaceholder(authoredAnchor)
		end
		target:SetAttribute("Kind", def.kind)
		target:SetAttribute("Id", def.id)
		target:SetAttribute("ActionText", def.action)
		target:SetAttribute("ObjectText", def.object)
		target:SetAttribute("InteractEnabled", def.enabled ~= false)
		-- Tagged last: the interaction system binds as soon as the tag appears.
		-- The runtime model owns both the art and prompt. Saved placeholders are hidden for
		-- this play session only and never moved or deleted.
		target:AddTag(INTERACTABLE_TAG)

		props[def.id] = target
		count += 1
	end

	-- Clean up decorative placeholders: MapGenerator tags many Placeholder_* objects as
	-- TLS_Interactable, but only those with PropList entries get Kind/Id attributes.
	-- Remove the tag from untagged ones so InteractionSystem doesn't warn about them.
	local CollectionService = game:GetService("CollectionService")
	local Workspace = game:GetService("Workspace")
	local cleaned = 0
	for _, obj in CollectionService:GetTagged(INTERACTABLE_TAG) do
		if obj:IsDescendantOf(Workspace) then
			local kind = obj:GetAttribute("Kind")
			local id = obj:GetAttribute("Id")
			if type(kind) ~= "string" or type(id) ~= "string" then
				obj:RemoveTag(INTERACTABLE_TAG)
				cleaned += 1
			end
		end
	end
	if cleaned > 0 then
		log:info(
			`Removed TLS_Interactable tag from {cleaned} decorative placeholder(s) without Kind/Id`
		)
	end

	log:info(`{count} gameplay object(s) placed`)
end

function WorldProps.get(id: string): Instance?
	return props[id]
end

-- The part that represents the object in the world (for position, colour and labels).
function WorldProps.partOf(target: Instance): BasePart?
	if target:IsA("BasePart") then
		return target
	elseif target:IsA("Model") then
		return target.PrimaryPart
	end
	return nil
end

local function modelOrSelf(target: Instance): Instance
	if target:IsA("Model") then
		return target
	end
	local model = target:FindFirstAncestorOfClass("Model")
	if model and model:GetAttribute(RUNTIME_ATTRIBUTE) == true then
		return model
	end
	return target
end

-- Shows status on the task display, with a small label above the object as a fallback.
function WorldProps.setLabel(target: Instance, text: string, color: Color3)
	local labelTarget = modelOrSelf(target)
	local part = WorldProps.partOf(target) or WorldProps.partOf(labelTarget)
	if not part then
		return
	end
	local display: BasePart? = nil
	for _, descendant in labelTarget:GetDescendants() do
		if descendant:IsA("BasePart") and descendant:GetAttribute("TaskDisplay") == true then
			display = descendant
			break
		end
	end
	if display then
		local existingSurface = display:FindFirstChild(LABEL_NAME)
		local surface: SurfaceGui
		if existingSurface and existingSurface:IsA("SurfaceGui") then
			surface = existingSurface
		else
			surface = Instance.new("SurfaceGui")
			surface.Name = LABEL_NAME
			surface.Face = Enum.NormalId.Front
			surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
			surface.CanvasSize = Vector2.new(640, 240)
			surface.LightInfluence = 0
			surface.AlwaysOnTop = true
			local label = Instance.new("TextLabel")
			label.Name = "Text"
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundColor3 = Color3.fromRGB(10, 12, 14)
			label.BackgroundTransparency = 0.08
			label.BorderSizePixel = 0
			label.Font = Enum.Font.Code
			label.TextScaled = true
			label.TextWrapped = true
			label.Parent = surface
			surface.Parent = display
		end
		local surfaceLabel = surface:FindFirstChild("Text")
		if surfaceLabel and surfaceLabel:IsA("TextLabel") then
			surfaceLabel.Text = text
			surfaceLabel.TextColor3 = color
		end
		return
	end
	local existing = part:FindFirstChild(LABEL_NAME)
	local gui: BillboardGui
	if existing and existing:IsA("BillboardGui") then
		gui = existing
	else
		gui = Instance.new("BillboardGui")
		gui.Name = LABEL_NAME
		gui.Size = UDim2.fromScale(7, 1.6)
		gui.StudsOffsetWorldSpace = Vector3.new(0, part.Size.Y / 2 + 1.4, 0)
		gui.MaxDistance = 36
		gui.LightInfluence = 0
		gui.ResetOnSpawn = false

		local label = Instance.new("TextLabel")
		label.Name = "Text"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundColor3 = Color3.fromRGB(10, 12, 14)
		label.BackgroundTransparency = 0.35
		label.BorderSizePixel = 0
		label.Font = Enum.Font.GothamMedium
		label.TextScaled = true
		label.Parent = gui
		gui.Parent = part
	end
	local label = gui:FindFirstChild("Text")
	if label and label:IsA("TextLabel") then
		label.Text = text
		label.TextColor3 = color
	end
end

-- Updates visual state for interactive objects (called by interaction handlers)
function WorldProps.setState(idOrTarget: string | Instance, state: string, color: Color3?)
	local target = if typeof(idOrTarget) == "string"
		then props[idOrTarget]
		else modelOrSelf(idOrTarget)
	if not target then
		return
	end

	local primary = WorldProps.partOf(target)
	if not primary then
		return
	end

	-- Update model attribute for client-side visual sync
	target:SetAttribute("VisualState", state)
	if color then
		target:SetAttribute("VisualColor", color)
	end

	StateVisuals.apply(target, primary, state, color)
end

return WorldProps
