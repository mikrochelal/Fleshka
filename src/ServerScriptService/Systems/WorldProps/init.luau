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

-- Creates visual enhancements for specific kinds of interactive objects
local function addKindVisuals(model: Model, kind: string, item: BasePart)
	-- Terminal: add screen glow
	if
		kind:find("Terminal")
		or kind:find("Console")
		or kind:find("Analyzer")
		or kind:find("Keypad")
	then
		local screen = Instance.new("Part")
		screen.Name = "Screen"
		screen.Anchored = true
		screen.Size = Vector3.new(item.Size.X * 0.8, item.Size.Y * 0.6, 0.1)
		screen.CFrame = item.CFrame * CFrame.new(0, 0, item.Size.Z / 2 + 0.05)
		screen.Material = Enum.Material.Neon
		screen.Color = Color3.fromRGB(70, 170, 120)
		screen.Reflectance = 1
		screen.Transparency = 0.3
		screen.CanCollide = false
		screen.CanQuery = false
		screen.CanTouch = false
		screen.CastShadow = false
		screen.Parent = model

		local pointLight = Instance.new("PointLight")
		pointLight.Color = Color3.fromRGB(70, 170, 120)
		pointLight.Range = 8
		pointLight.Brightness = 0.5
		pointLight.Shadows = false
		pointLight.Parent = screen

		screen:SetAttribute("ScreenActive", true)
		model:SetAttribute("HasScreen", true)

	-- Keypad: add button indicators
	elseif kind == "Keypad" then
		for i = 1, 4 do
			local btn = Instance.new("Part")
			btn.Name = "KeyBtn_" .. i
			btn.Anchored = true
			btn.Size = Vector3.new(0.4, 0.4, 0.1)
			btn.CFrame = item.CFrame
				* CFrame.new(-0.5 + (i - 1) * 0.35, -item.Size.Y / 2 + 0.5, item.Size.Z / 2 + 0.05)
			btn.Material = Enum.Material.Neon
			btn.Color = Color3.fromRGB(170, 50, 40)
			btn.Reflectance = 1
			btn.Transparency = 0.5
			btn.CanCollide = false
			btn.CanQuery = false
			btn.CanTouch = false
			btn.CastShadow = false
			btn.Parent = model
		end
		model:SetAttribute("KeypadState", "Locked")

	-- Breaker panel: add lever indicators
	elseif kind:find("Breaker") then
		local lever = Instance.new("Part")
		lever.Name = "Lever"
		lever.Anchored = true
		lever.Size = Vector3.new(0.3, 1.5, 0.3)
		lever.CFrame = item.CFrame
			* CFrame.new(item.Size.X / 2 + 0.2, 0, 0)
			* CFrame.Angles(0, 0, math.rad(30))
		lever.Material = Enum.Material.Metal
		lever.Color = Color3.fromRGB(170, 50, 40)
		lever.Reflectance = 0.2
		lever.Parent = model

		local pointLight = Instance.new("PointLight")
		pointLight.Color = Color3.fromRGB(170, 50, 40)
		pointLight.Range = 5
		pointLight.Brightness = 0.5
		pointLight.Shadows = false
		pointLight.Parent = lever

		model:SetAttribute("BreakerState", "Off")
		lever:SetAttribute("LeverPart", true)

	-- Radio: add frequency display glow
	elseif kind == "Radio" or kind == "RadioDesk" then
		local display = Instance.new("Part")
		display.Name = "FrequencyDisplay"
		display.Anchored = true
		display.Size = Vector3.new(item.Size.X * 0.6, 0.6, 0.1)
		display.CFrame = item.CFrame * CFrame.new(0, item.Size.Y / 2 + 0.3, item.Size.Z / 2 + 0.05)
		display.Material = Enum.Material.Neon
		display.Color = Color3.fromRGB(220, 160, 30)
		display.Reflectance = 1
		display.Transparency = 0.4
		display.CanCollide = false
		display.CanQuery = false
		display.CanTouch = false
		display.CastShadow = false
		display.Parent = model

		local pointLight = Instance.new("PointLight")
		pointLight.Color = Color3.fromRGB(220, 160, 30)
		pointLight.Range = 6
		pointLight.Brightness = 0.4
		pointLight.Shadows = false
		pointLight.Parent = display

		model:SetAttribute("RadioState", "Static")

	-- Battery: add charge indicator
	elseif kind == "Battery" then
		local indicator = Instance.new("Part")
		indicator.Name = "ChargeIndicator"
		indicator.Anchored = true
		indicator.Size = Vector3.new(0.4, 0.4, 0.4)
		indicator.CFrame = item.CFrame * CFrame.new(0, item.Size.Y / 2 + 0.3, 0)
		indicator.Material = Enum.Material.Neon
		indicator.Color = Color3.fromRGB(70, 170, 120)
		indicator.Reflectance = 1
		indicator.Shape = Enum.PartType.Ball
		indicator.CanCollide = false
		indicator.CanQuery = false
		indicator.CanTouch = false
		indicator.CastShadow = false
		indicator.Parent = model

		local pointLight = Instance.new("PointLight")
		pointLight.Color = Color3.fromRGB(70, 170, 120)
		pointLight.Range = 4
		pointLight.Brightness = 0.6
		pointLight.Shadows = false
		pointLight.Parent = indicator

	-- Medical equipment: add cross indicator
	elseif
		kind:find("Med")
		or kind:find("Medkit")
		or kind:find("Dispensing")
		or kind:find("Anesthesia")
	then
		local cross = Instance.new("Part")
		cross.Name = "MedicalCross"
		cross.Anchored = true
		cross.Size = Vector3.new(0.6, 0.6, 0.1)
		cross.CFrame = item.CFrame * CFrame.new(0, item.Size.Y / 2 + 0.4, item.Size.Z / 2 + 0.05)
		cross.Material = Enum.Material.Neon
		cross.Color = Color3.fromRGB(220, 50, 40)
		cross.Reflectance = 1
		cross.Transparency = 0.3
		cross.CanCollide = false
		cross.CanQuery = false
		cross.CanTouch = false
		cross.CastShadow = false
		cross.Parent = model

		local pointLight = Instance.new("PointLight")
		pointLight.Color = Color3.fromRGB(220, 50, 40)
		pointLight.Range = 5
		pointLight.Brightness = 0.4
		pointLight.Shadows = false
		pointLight.Parent = cross

	-- Document: add paper flutter effect (particle)
	elseif
		kind == "Document"
		or kind:find("Log")
		or kind:find("Report")
		or kind:find("Doc")
		or kind:find("Tape")
		or kind:find("Transcript")
	then
		local attachment = Instance.new("Attachment")
		attachment.Name = "PaperParticles"
		attachment.Position = Vector3.new(0, item.Size.Y / 2 + 0.2, 0)
		attachment.Parent = item

		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "DustMotes"
		emitter.Rate = 2
		emitter.Lifetime = NumberRange.new(3, 6)
		emitter.Size = NumberSequence.new(0.1, 0.3)
		emitter.Color = ColorSequence.new(Color3.fromRGB(200, 190, 170))
		emitter.Transparency = NumberSequence.new(0.7, 1)
		emitter.Speed = NumberRange.new(0.2, 0.5)
		emitter.SpreadAngle = Vector2.new(30, 30)
		emitter.Acceleration = Vector3.new(0, 0.1, 0)
		emitter.Drag = 2
		emitter.Enabled = true
		emitter.Parent = attachment

	-- Generator/Industrial: add warning lights
	elseif
		kind:find("Generator")
		or kind:find("Generator")
		or kind:find("SwitchGear")
		or kind:find("Switchgear")
		or kind:find("Transformer")
		or kind:find("Fuel")
	then
		for i = 1, 3 do
			local light = Instance.new("Part")
			light.Name = "StatusLight_" .. i
			light.Anchored = true
			light.Size = Vector3.new(0.5, 0.5, 0.5)
			light.CFrame = item.CFrame
				* CFrame.new(
					-item.Size.X / 2 + (i - 1) * item.Size.X / 2,
					item.Size.Y / 2 + 0.5,
					item.Size.Z / 2 + 0.5
				)
			light.Material = Enum.Material.Neon
			light.Color = Color3.fromRGB(170, 50, 40)
			light.Reflectance = 1
			light.Shape = Enum.PartType.Ball
			light.CanCollide = false
			light.CanQuery = false
			light.CanTouch = false
			light.CastShadow = false
			light.Parent = model

			local pointLight = Instance.new("PointLight")
			pointLight.Color = Color3.fromRGB(170, 50, 40)
			pointLight.Range = 6
			pointLight.Brightness = 0.6
			pointLight.Shadows = false
			pointLight.Enabled = false
			pointLight.Parent = light

			light:SetAttribute("IndustrialLight", true)
			light:SetAttribute("LightIndex", i)
		end
		model:SetAttribute("IndustrialState", "Offline")

	-- Ventilation/Fan: add spinning indicator
	elseif kind:find("Fan") or kind:find("Ventilation") then
		local fanBlade = Instance.new("Part")
		fanBlade.Name = "FanBlade"
		fanBlade.Anchored = true
		fanBlade.Size = Vector3.new(item.Size.X * 0.8, 0.1, item.Size.Z * 0.8)
		fanBlade.CFrame = item.CFrame * CFrame.new(0, item.Size.Y / 2 + 0.1, 0)
		fanBlade.Material = Enum.Material.Metal
		fanBlade.Color = Color3.fromRGB(80, 82, 85)
		fanBlade.Reflectance = 0.2
		fanBlade.CanCollide = false
		fanBlade.CanQuery = false
		fanBlade.CanTouch = false
		fanBlade.CastShadow = false
		fanBlade.Parent = model

		fanBlade:SetAttribute("FanBlade", true)
		model:SetAttribute("FanState", "Off")

	-- Locker/Storage: add handle
	elseif kind:find("Locker") or kind:find("Cache") or kind:find("BodyLocker") then
		local handle = Instance.new("Part")
		handle.Name = "Handle"
		handle.Anchored = true
		handle.Size = Vector3.new(1, 0.2, 0.3)
		handle.CFrame = item.CFrame * CFrame.new(0, 0, item.Size.Z / 2 + 0.15)
		handle.Material = Enum.Material.Metal
		handle.Color = Color3.fromRGB(90, 92, 96)
		handle.Reflectance = 0.2
		handle.Parent = model

		model:SetAttribute("LockerState", "Closed")

	-- Valve/Gauge: add rotating indicator
	elseif kind:find("Valve") or kind:find("Gauge") then
		local needle = Instance.new("Part")
		needle.Name = "Needle"
		needle.Anchored = true
		needle.Size = Vector3.new(0.1, item.Size.Y * 0.4, 0.1)
		needle.CFrame = item.CFrame * CFrame.new(0, 0, item.Size.Z / 2 + 0.1)
		needle.Material = Enum.Material.Neon
		needle.Color = Color3.fromRGB(220, 160, 30)
		needle.Reflectance = 1
		needle.CanCollide = false
		needle.CanQuery = false
		needle.CanTouch = false
		needle.CastShadow = false
		needle.Parent = model

		needle:SetAttribute("NeedlePart", true)
		model:SetAttribute("ValveState", "Closed")

	-- Antenna/Mast: add signal indicator
	elseif kind:find("Antenna") or kind:find("SignalMeter") or kind:find("Mast") then
		for i = 1, 5 do
			local bar = Instance.new("Part")
			bar.Name = "SignalBar_" .. i
			bar.Anchored = true
			bar.Size = Vector3.new(0.3, 0.5 + i * 0.3, 0.3)
			bar.CFrame = item.CFrame
				* CFrame.new(-1 + (i - 1) * 0.5, item.Size.Y / 2 + 1, item.Size.Z / 2 + 0.5)
			bar.Material = Enum.Material.Neon
			bar.Color = Color3.fromRGB(220, 160, 30)
			bar.Reflectance = 1
			bar.Transparency = 0.5
			bar.CanCollide = false
			bar.CanQuery = false
			bar.CanTouch = false
			bar.CastShadow = false
			bar.Parent = model

			bar:SetAttribute("SignalBar", true)
			bar:SetAttribute("BarLevel", i)
		end
		model:SetAttribute("SignalStrength", 0)

	-- Cooling/Server: add temperature/status display
	elseif kind:find("Cooling") or kind:find("Server") or kind:find("DataRecovery") then
		local display = Instance.new("Part")
		display.Name = "StatusDisplay"
		display.Anchored = true
		display.Size = Vector3.new(item.Size.X * 0.7, 0.8, 0.1)
		display.CFrame = item.CFrame * CFrame.new(0, item.Size.Y / 2 + 1, item.Size.Z / 2 + 0.05)
		display.Material = Enum.Material.Neon
		display.Color = Color3.fromRGB(70, 170, 120)
		display.Reflectance = 1
		display.Transparency = 0.3
		display.CanCollide = false
		display.CanQuery = false
		display.CanTouch = false
		display.CastShadow = false
		display.Parent = model

		local pointLight = Instance.new("PointLight")
		pointLight.Color = Color3.fromRGB(70, 170, 120)
		pointLight.Range = 6
		pointLight.Brightness = 0.4
		pointLight.Shadows = false
		pointLight.Parent = display

		model:SetAttribute("SystemState", "Standby")
	end
end

local function create(def: Placement.PropDef, zone: BasePart): Instance
	local placement = Placement.resolve(def, zone.Size.X, zone.Size.Z)
	local model = Instance.new("Model")
	model.Name = def.id

	if placement.stand then
		newPart("Stand", zone, placement.stand, STAND_LOOK, model)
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
	model.PrimaryPart = item
	model:SetAttribute(RUNTIME_ATTRIBUTE, true)
	model.Parent = WorldService.runtimeFolder()

	-- Add kind-specific visuals
	addKindVisuals(model, def.kind, item)

	return model
end

local function findReusable(def: Placement.PropDef): Instance?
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

		local target = findReusable(def) or create(def, zone)
		local isReused = findReusable(def) ~= nil
		target:SetAttribute("Kind", def.kind)
		target:SetAttribute("Id", def.id)
		target:SetAttribute("ActionText", def.action)
		target:SetAttribute("ObjectText", def.object)
		target:SetAttribute("InteractEnabled", def.enabled ~= false)
		-- Tagged last: the interaction system binds as soon as the tag appears.
		-- For reused placeholders (created by MapGenerator), the tag already exists.
		-- Remove and re-add to fire InstanceAddedSignal so InteractionSystem binds with correct Kind/Id.
		if isReused then
			target:RemoveTag(INTERACTABLE_TAG)
		end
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

-- Shows (or updates) a small floating text label above an object.
function WorldProps.setLabel(target: Instance, text: string, color: Color3)
	local part = WorldProps.partOf(target)
	if not part then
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
function WorldProps.setState(id: string, state: string, color: Color3?)
	local target = props[id]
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

	-- Kind-specific state updates
	local kind = (target:GetAttribute("Kind") :: string?) or ""

	if kind:find("Terminal") or kind:find("Console") or kind:find("Analyzer") then
		local screen = target:FindFirstChild("Screen") :: BasePart?
		if screen then
			screen.Color = color or Color3.fromRGB(70, 170, 120)
			local pl = screen:FindFirstChild("PointLight") :: PointLight?
			if pl then
				pl.Color = screen.Color
			end
		end
		target:SetAttribute("ScreenState", state)
	elseif kind == "Keypad" then
		target:SetAttribute("KeypadState", state)
		for _, child in target:GetDescendants() do
			if child.Name:find("KeyBtn") then
				(child :: BasePart).Color = color
					or (
						state == "Unlocked" and Color3.fromRGB(70, 170, 120)
						or Color3.fromRGB(170, 50, 40)
					)
			end
		end
	elseif kind:find("Breaker") then
		target:SetAttribute("BreakerState", state)
		local lever = target:FindFirstChild("Lever") :: BasePart?
		if lever then
			if state == "Engaged" then
				lever.CFrame = primary.CFrame
					* CFrame.new(primary.Size.X / 2 + 0.2, 0, 0)
					* CFrame.Angles(0, 0, math.rad(-30))
				lever.Color = Color3.fromRGB(70, 170, 120)
				local pl = lever:FindFirstChild("PointLight") :: PointLight?
				if pl then
					pl.Color = Color3.fromRGB(70, 170, 120)
				end
			else
				lever.CFrame = primary.CFrame
					* CFrame.new(primary.Size.X / 2 + 0.2, 0, 0)
					* CFrame.Angles(0, 0, math.rad(30))
				lever.Color = Color3.fromRGB(170, 50, 40)
				local pl = lever:FindFirstChild("PointLight") :: PointLight?
				if pl then
					pl.Color = Color3.fromRGB(170, 50, 40)
				end
			end
		end
	elseif kind == "Radio" or kind == "RadioDesk" then
		target:SetAttribute("RadioState", state)
		local display = target:FindFirstChild("FrequencyDisplay") :: BasePart?
		if display then
			if state == "Calibrated" then
				display.Color = Color3.fromRGB(70, 170, 120)
				local pl = display:FindFirstChild("PointLight") :: PointLight?
				if pl then
					pl.Color = Color3.fromRGB(70, 170, 120)
				end
			elseif state == "Active" then
				display.Color = Color3.fromRGB(52, 180, 200)
				local pl = display:FindFirstChild("PointLight") :: PointLight?
				if pl then
					pl.Color = Color3.fromRGB(52, 180, 200)
				end
			else
				display.Color = Color3.fromRGB(220, 160, 30)
				local pl = display:FindFirstChild("PointLight") :: PointLight?
				if pl then
					pl.Color = Color3.fromRGB(220, 160, 30)
				end
			end
		end
	elseif
		kind:find("Generator")
		or kind:find("SwitchGear")
		or kind:find("Transformer")
		or kind:find("Fuel")
	then
		target:SetAttribute("IndustrialState", state)
		for _, child in target:GetDescendants() do
			if child:GetAttribute("IndustrialLight") then
				if state == "Online" then
					(child :: BasePart).Color = Color3.fromRGB(70, 170, 120)
					local pl = child:FindFirstChild("PointLight") :: PointLight?
					if pl then
						pl.Color = Color3.fromRGB(70, 170, 120)
						pl.Enabled = true
					end
				elseif state == "Warning" then
					(child :: BasePart).Color = Color3.fromRGB(220, 160, 30)
					local pl = child:FindFirstChild("PointLight") :: PointLight?
					if pl then
						pl.Color = Color3.fromRGB(220, 160, 30)
						pl.Enabled = true
					end
				else
					(child :: BasePart).Color = Color3.fromRGB(170, 50, 40)
					local pl = child:FindFirstChild("PointLight") :: PointLight?
					if pl then
						pl.Color = Color3.fromRGB(170, 50, 40)
						pl.Enabled = false
					end
				end
			end
		end
	elseif kind:find("Fan") or kind:find("Ventilation") then
		target:SetAttribute("FanState", state)
		local blade = target:FindFirstChild("FanBlade") :: BasePart?
		if blade then
			blade:SetAttribute("FanSpinning", state == "Running")
		end
	elseif kind:find("Locker") or kind:find("Cache") or kind:find("BodyLocker") then
		target:SetAttribute("LockerState", state)
	elseif kind:find("Valve") or kind:find("Gauge") then
		target:SetAttribute("ValveState", state)
		local needle = target:FindFirstChild("Needle") :: BasePart?
		if needle and state == "Open" then
			needle.CFrame = primary.CFrame
				* CFrame.new(0, 0, primary.Size.Z / 2 + 0.1)
				* CFrame.Angles(0, math.rad(90), 0)
			needle.Color = Color3.fromRGB(70, 170, 120)
		elseif needle then
			needle.CFrame = primary.CFrame * CFrame.new(0, 0, primary.Size.Z / 2 + 0.1)
			needle.Color = Color3.fromRGB(220, 160, 30)
		end
	elseif kind:find("Antenna") or kind:find("SignalMeter") or kind:find("Mast") then
		target:SetAttribute("SignalStrength", state)
		if type(state) == "number" then
			for _, child in target:GetDescendants() do
				if child:GetAttribute("SignalBar") then
					local level = child:GetAttribute("BarLevel")
					if level <= state then
						(child :: BasePart).Transparency = 0.1
						(child :: BasePart).Color = Color3.fromRGB(70, 170, 120)
					else
						(child :: BasePart).Transparency = 0.7
						(child :: BasePart).Color = Color3.fromRGB(220, 160, 30)
					end
				end
			end
		end
	elseif kind:find("Cooling") or kind:find("Server") or kind:find("DataRecovery") then
		target:SetAttribute("SystemState", state)
		local display = target:FindFirstChild("StatusDisplay") :: BasePart?
		if display then
			if state == "Active" then
				display.Color = Color3.fromRGB(70, 170, 120)
				local pl = display:FindFirstChild("PointLight") :: PointLight?
				if pl then
					pl.Color = Color3.fromRGB(70, 170, 120)
				end
			elseif state == "Warning" then
				display.Color = Color3.fromRGB(220, 160, 30)
				local pl = display:FindFirstChild("PointLight") :: PointLight?
				if pl then
					pl.Color = Color3.fromRGB(220, 160, 30)
				end
			else
				display.Color = Color3.fromRGB(100, 100, 100)
				local pl = display:FindFirstChild("PointLight") :: PointLight?
				if pl then
					pl.Color = Color3.fromRGB(100, 100, 100)
				end
			end
		end
	end
end

return WorldProps
