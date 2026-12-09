--!strict
-- Creates Roblox instances from a plan. Returns an unparented tree: nothing appears in the
-- place unless the whole build succeeded and the caller parents it.
--
-- Uses Roblox materials plus optional, place-owned MaterialVariants. No external asset IDs.
--
-- STAGE 7: Environmental Graphics Overhaul - Enhanced materials, room-specific details,
-- environmental effect markers, and visual identity per area.

local DevOverlay = require(script.Parent.DevOverlay)
local Plan = require(script.Parent.Plan)
local PassagePlacement = require(script.Parent.PassagePlacement)
local RoomDressing = require(script.Parent.RoomDressing)
local Shell = require(script.Parent.Shell)
local MaterialService = game:GetService("MaterialService")

type Look = { material: Enum.Material, color: Color3, reflectance: number? }
type Lamp = { color: Color3, fixture: Color3, brightness: number, range: number }

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- One restrained palette for the whole station: dark, cold, low saturation, with every
-- surface in a similar brightness range so no room reads as white or blue. Each wing has
-- its own wall material and tone, enough to tell where you are without a sign.
-- STAGE 7: Enhanced with reflectance for more realistic surfaces.
local FLOOR: { [string]: Look } = {
	default = { material = Enum.Material.Concrete, color = rgb(68, 72, 76), reflectance = 0.05 },
	metal = { material = Enum.Material.DiamondPlate, color = rgb(72, 76, 80), reflectance = 0.15 },
	lab = { material = Enum.Material.Concrete, color = rgb(84, 87, 89), reflectance = 0.08 },
	tiles = { material = Enum.Material.Concrete, color = rgb(78, 82, 79), reflectance = 0.12 }, -- Medical/Containment
	grating = { material = Enum.Material.DiamondPlate, color = rgb(62, 64, 66), reflectance = 0.2 }, -- Power/Ventilation
}
local CEILING: Look = { material = Enum.Material.Metal, color = rgb(48, 50, 53), reflectance = 0.1 }
local CEILING_VENT: Look =
	{ material = Enum.Material.Metal, color = rgb(44, 46, 49), reflectance = 0.15 }
local WALLS: { [string]: Look } = {
	A = { material = Enum.Material.Concrete, color = rgb(105, 111, 117), reflectance = 0.06 },
	B = { material = Enum.Material.Concrete, color = rgb(98, 106, 112), reflectance = 0.05 },
	C = { material = Enum.Material.Concrete, color = rgb(110, 114, 117), reflectance = 0.08 }, -- Clean lab walls
	D = { material = Enum.Material.Concrete, color = rgb(90, 101, 108), reflectance = 0.05 }, -- Server room grey
	-- Medical: pale, slightly green painted walls (clinical).
	E = { material = Enum.Material.Concrete, color = rgb(109, 117, 107), reflectance = 0.07 },
	-- Archives: old brick, warmer and darker.
	F = { material = Enum.Material.Brick, color = rgb(110, 98, 80), reflectance = 0.03 },
	-- Power: bare metal with industrial wear.
	G = { material = Enum.Material.Metal, color = rgb(100, 89, 65), reflectance = 0.2 },
	-- Containment: dark corroded plating, oppressive.
	H = { material = Enum.Material.CorrodedMetal, color = rgb(78, 76, 94), reflectance = 0.04 },
	I = { material = Enum.Material.Metal, color = rgb(81, 81, 75), reflectance = 0.08 },
	J = { material = Enum.Material.Concrete, color = rgb(87, 84, 78), reflectance = 0.04 },
	K = { material = Enum.Material.Concrete, color = rgb(79, 86, 76), reflectance = 0.05 },
	L = { material = Enum.Material.Concrete, color = rgb(71, 82, 88), reflectance = 0.07 },
	M = { material = Enum.Material.Slate, color = rgb(61, 62, 58), reflectance = 0.02 },
	N = { material = Enum.Material.CorrodedMetal, color = rgb(55, 57, 70), reflectance = 0.04 },
}
local ROCK: Look = { material = Enum.Material.Slate, color = rgb(38, 38, 41), reflectance = 0.02 }
local PROPS: { [string]: Look } = {
	wall = { material = Enum.Material.Metal, color = rgb(70, 72, 76), reflectance = 0.12 },
	furniture = {
		material = Enum.Material.SmoothPlastic,
		color = rgb(104, 104, 108),
		reflectance = 0.08,
	},
	-- Muted cyan marks everything a puzzle will later attach to.
	puzzle = {
		material = Enum.Material.SmoothPlastic,
		color = rgb(70, 130, 140),
		reflectance = 0.15,
	},
	medical = {
		material = Enum.Material.SmoothPlastic,
		color = rgb(180, 190, 185),
		reflectance = 0.1,
	}, -- White medical equipment
	industrial = { material = Enum.Material.Metal, color = rgb(80, 82, 85), reflectance = 0.18 }, -- Generators, transformers
	server = { material = Enum.Material.Metal, color = rgb(60, 65, 70), reflectance = 0.15 }, -- Server racks
	archive = { material = Enum.Material.Wood, color = rgb(90, 80, 70), reflectance = 0.05 }, -- Wooden shelves
}
local DOOR: Look = { material = Enum.Material.Metal, color = rgb(82, 86, 89), reflectance = 0.2 }
local DOOR_LOCKED: Look =
	{ material = Enum.Material.Metal, color = rgb(82, 86, 89), reflectance = 0.2 }
local DOOR_POWERED: Look =
	{ material = Enum.Material.Metal, color = rgb(82, 86, 89), reflectance = 0.2 }
local DOOR_SEALED: Look =
	{ material = Enum.Material.Metal, color = rgb(82, 86, 89), reflectance = 0.2 }
-- Plot state is shown by the small indicator lamps, never by changing the door palette.
local FRAME: Look = { material = Enum.Material.Metal, color = rgb(44, 46, 50), reflectance = 0.1 }
local FRAME_POWERED: Look =
	{ material = Enum.Material.Metal, color = rgb(44, 46, 50), reflectance = 0.1 }
local FRAME_LOCKED: Look =
	{ material = Enum.Material.Metal, color = rgb(44, 46, 50), reflectance = 0.1 }
local FRAME_SEALED: Look =
	{ material = Enum.Material.Metal, color = rgb(44, 46, 50), reflectance = 0.1 }

-- Door state indicator lights (positioned on door frame)
local LIGHT_OFF: Look = { material = Enum.Material.Neon, color = rgb(170, 50, 40), reflectance = 1 }

-- Lamps stay local enough to preserve dark corners, but leave enough light to read the room.
-- Emergency lamps use amber so blackout areas remain navigable without a red wash.
local function lamp(r: number, g: number, b: number, brightness: number, range: number): Lamp
	return {
		color = rgb(r, g, b),
		fixture = rgb(math.floor(r * 0.8), math.floor(g * 0.8), math.floor(b * 0.8)),
		brightness = brightness,
		range = range,
	}
end
local LAMPS: { [string]: Lamp } = {
	A = lamp(186, 200, 206, 2.2, 32), -- stable cold white
	B = lamp(176, 198, 204, 1.5, 26), -- muted cyan-white
	C = lamp(204, 212, 214, 1.6, 26), -- clinical
	D = lamp(150, 176, 190, 1.2, 22), -- screens carry the room
	E = lamp(190, 204, 204, 1.25, 22), -- weak cold white
	F = lamp(184, 180, 168, 1.0, 20), -- low and local
	G = lamp(214, 176, 124, 1.15, 22), -- warm electrical
	H = lamp(150, 160, 172, 0.75, 16), -- minimal
	I = lamp(174, 151, 111, 0.7, 18), -- local amber work lights
	J = lamp(151, 152, 145, 0.62, 18), -- failing residential fluorescents
	K = lamp(151, 166, 145, 0.72, 18), -- sickly medical green
	L = lamp(124, 149, 160, 0.68, 18), -- deep research spill
	M = lamp(120, 132, 119, 0.5, 16), -- damaged sectors, sparse fixtures
	N = lamp(105, 117, 143, 0.52, 16), -- low signal-core light
}
local EMERGENCY_LAMP: Lamp = lamp(214, 157, 92, 0.85, 22)

local SIGN_COLOR = rgb(170, 180, 184)
local SIGN_COLOR_EMERGENCY = rgb(220, 60, 50)
local SIGN_COLOR_POWER = rgb(220, 160, 50)
local SIGN_COLOR_MEDICAL = rgb(100, 200, 120)
local SIGN_COLOR_ARCHIVE = rgb(180, 160, 100)

-- Get sign color based on area and room properties
local function getSignColor(areaId: string, roomName: string, isEmergency: boolean): Color3
	if isEmergency then
		return SIGN_COLOR_EMERGENCY
	end
	if areaId == "G" then -- Power
		return SIGN_COLOR_POWER
	elseif areaId == "E" then -- Medical
		return SIGN_COLOR_MEDICAL
	elseif areaId == "F" then -- Archives
		return SIGN_COLOR_ARCHIVE
	elseif areaId == "H" then -- Containment
		return SIGN_COLOR_EMERGENCY
	elseif areaId == "I" then
		return SIGN_COLOR_POWER
	elseif areaId == "J" then
		return SIGN_COLOR
	elseif areaId == "K" then
		return SIGN_COLOR_MEDICAL
	elseif areaId == "L" then
		return rgb(126, 158, 171)
	elseif areaId == "M" then
		return rgb(142, 131, 109)
	elseif areaId == "N" then
		return rgb(145, 155, 184)
	end
	return SIGN_COLOR
end

-- Room-specific visual detail markers (decals, vents, pipes, etc.)
type RoomDetail = {
	type: string,
	position: Vector3,
	size: Vector3,
	rotation: CFrame?,
	properties: { [string]: any },
}

local ROOM_DETAILS: { [string]: { RoomDetail } } = {
	-- Medical: Clean tiles, sterile surfaces
	["E_Morgue"] = {
		{
			type = "Decal",
			position = Vector3.new(0, 2, 0),
			size = Vector3.new(4, 3, 0.1),
			properties = {
				Texture = "rbxassetid://0",
				Face = Enum.NormalId.Front,
				Color3 = rgb(120, 130, 125),
				Transparency = 0.3,
			},
		}, -- Autopsy room sign
	},
	["E_Pharmacy"] = {
		{
			type = "Decal",
			position = Vector3.new(0, 2, 0),
			size = Vector3.new(3, 2, 0.1),
			properties = {
				Texture = "rbxassetid://0",
				Face = Enum.NormalId.Front,
				Color3 = rgb(100, 110, 105),
				Transparency = 0.3,
			},
		}, -- Pharmacy sign
	},
	["E_Surgery"] = {
		{
			type = "Decal",
			position = Vector3.new(0, 2, 0),
			size = Vector3.new(4, 3, 0.1),
			properties = {
				Texture = "rbxassetid://0",
				Face = Enum.NormalId.Front,
				Color3 = rgb(140, 150, 145),
				Transparency = 0.3,
			},
		}, -- Surgery sign
	},
	-- Archives: Dusty, paper-heavy
	["F_DeepArchive"] = {
		{
			type = "Decal",
			position = Vector3.new(0, 2, 0),
			size = Vector3.new(3, 2, 0.1),
			properties = {
				Texture = "rbxassetid://0",
				Face = Enum.NormalId.Front,
				Color3 = rgb(90, 85, 80),
				Transparency = 0.3,
			},
		}, -- Classified sign
	},
	["F_ServerBackup"] = {
		{
			type = "Decal",
			position = Vector3.new(0, 2, 0),
			size = Vector3.new(3, 2, 0.1),
			properties = {
				Texture = "rbxassetid://0",
				Face = Enum.NormalId.Front,
				Color3 = rgb(80, 85, 90),
				Transparency = 0.3,
			},
		}, -- Server backup sign
	},
	-- Power: Industrial, warning signs, pipes
	["G_FuelStorage"] = {
		{
			type = "Decal",
			position = Vector3.new(0, 2, 0),
			size = Vector3.new(4, 3, 0.1),
			properties = {
				Texture = "rbxassetid://0",
				Face = Enum.NormalId.Front,
				Color3 = rgb(200, 140, 50),
				Transparency = 0.2,
			},
		}, -- Fuel warning
	},
	["G_TransformerRoom"] = {
		{
			type = "Decal",
			position = Vector3.new(0, 2, 0),
			size = Vector3.new(4, 3, 0.1),
			properties = {
				Texture = "rbxassetid://0",
				Face = Enum.NormalId.Front,
				Color3 = rgb(220, 80, 40),
				Transparency = 0.2,
			},
		}, -- High voltage
	},
	["G_PipeTunnel"] = {
		{
			type = "ParticleEmitter",
			position = Vector3.new(0, 1, 0),
			size = Vector3.new(2, 2, 2),
			properties = {
				Rate = 10,
				Lifetime = NumberRange.new(2, 4),
				Size = NumberSequence.new(1, 3),
				Color = ColorSequence.new(rgb(180, 185, 190)),
				Transparency = NumberSequence.new(0.5, 1),
				Speed = NumberRange.new(1, 3),
				SpreadAngle = Vector2.new(45, 45),
				Acceleration = Vector3.new(0, 3, 0),
			},
		}, -- Steam
	},
	-- Containment: Security, observation, oppressive
	["H_ContainmentCells"] = {
		{
			type = "Decal",
			position = Vector3.new(0, 2, 0),
			size = Vector3.new(3, 2, 0.1),
			properties = {
				Texture = "rbxassetid://0",
				Face = Enum.NormalId.Front,
				Color3 = rgb(140, 100, 110),
				Transparency = 0.3,
			},
		}, -- Containment sign
	},
	["H_ResearchLab"] = {
		{
			type = "Decal",
			position = Vector3.new(0, 2, 0),
			size = Vector3.new(4, 3, 0.1),
			properties = {
				Texture = "rbxassetid://0",
				Face = Enum.NormalId.Front,
				Color3 = rgb(100, 110, 130),
				Transparency = 0.3,
			},
		}, -- Research sign
	},
}

local Builder = {}

-- Tag on every ceiling, roof section and rock cap: everything that covers the interior from
-- above. The ceiling commands hide exactly these parts and nothing else.
Builder.OVERHEAD_TAG = "TLS_Overhead"

local function newFolder(name: string, parent: Instance): Folder
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

local function newPart(layout: Plan.Layout, box: Plan.Box, look: Look, parent: Instance): Part
	local origin = layout.origin
	local part = Instance.new("Part")
	part.Name = box.name
	part.Anchored = true
	part.Size = Vector3.new(box.sx, box.sy, box.sz)
	part.Position = Vector3.new(origin.x + box.x, origin.y + box.y, origin.z + box.z)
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

local function applyMaterialVariant(
	part: BasePart,
	baseMaterial: Enum.Material,
	variantName: string
)
	local variant = MaterialService:FindFirstChild(variantName, true)
	if variant and variant:IsA("MaterialVariant") and variant.BaseMaterial == baseMaterial then
		part.Material = baseMaterial
		part.MaterialVariant = variantName
	end
end

-- Markers, zones and light fixtures must never block movement, raycasts or touches.
local function makeGhost(part: BasePart)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
end

-- Stencilled room name on the wall above a doorway.
local function addSign(
	part: BasePart,
	roomName: string,
	faceName: string,
	areaId: string,
	isEmergency: boolean
)
	local face = (Enum.NormalId :: any)[faceName]
	if not face then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sign"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	-- Lit by the room, so signs are dark in the dark like everything else.
	gui.LightInfluence = 1

	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.new(0.5, 0, 0, 14)
	label.Size = UDim2.new(1, -16, 0, 44)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = getSignColor(areaId, roomName, isEmergency)
	label.TextTransparency = 0.15
	label.Text = DevOverlay.displayName(roomName)
	label.Parent = gui
	gui.Parent = part
end

-- Check if room name contains a substring
local function roomNameHas(name: string, substr: string): boolean
	return name:find(substr) ~= nil
end

-- STAGE 7: Build ceiling details (vents, pipes, cable trays) based on area
local function buildCeilingDetails(
	layout: Plan.Layout,
	ceilingBox: Plan.Box,
	areaId: string,
	roomName: string,
	theme: string?,
	parent: Instance
)
	local detailsFolder = Instance.new("Folder")
	detailsFolder.Name = "CeilingDetails"
	detailsFolder.Parent = parent

	local origin = layout.origin
	local cx = origin.x + ceilingBox.x + ceilingBox.sx / 2
	local cz = origin.z + ceilingBox.z + ceilingBox.sz / 2
	local cy = origin.y + ceilingBox.y + ceilingBox.sy / 2

	-- Keep department colors tied to A-H, while expansion-room ceiling hardware follows its theme.
	local detailProfile = areaId
	if theme == "industrial" then
		detailProfile = "I"
	elseif theme == "residential" then
		detailProfile = "J"
	elseif theme == "medical" then
		detailProfile = "K"
	elseif theme == "research" then
		detailProfile = "L"
	elseif theme == "ruined" then
		detailProfile = "M"
	elseif theme == "signal" then
		detailProfile = "N"
	end

	-- Department-specific ceilings, with a matching detail profile for expansion rooms.
	if detailProfile == "G" then -- Power: cable trays, pipes
		-- Cable tray along center
		local tray = Instance.new("Part")
		tray.Name = "CableTray"
		tray.Anchored = true
		tray.Size = Vector3.new(ceilingBox.sx * 0.8, 1, 2)
		tray.Position = Vector3.new(cx, cy - 0.5, cz)
		tray.Material = Enum.Material.Metal
		tray.Color = rgb(50, 52, 55)
		tray.Reflectance = 0.2
		tray.Parent = detailsFolder

		-- Pipes along walls
		for i = 1, 2 do
			local pipe = Instance.new("Part")
			pipe.Name = "CeilingPipe_" .. i
			pipe.Anchored = true
			pipe.Size = Vector3.new(1.5, ceilingBox.sx * 0.9, 1.5)
			pipe.Position = Vector3.new(
				cx,
				cy - 1.5,
				cz + (i == 1 and -ceilingBox.sz * 0.35 or ceilingBox.sz * 0.35)
			)
			pipe.Material = Enum.Material.Metal
			pipe.Color = rgb(70, 72, 75)
			pipe.Reflectance = 0.15
			pipe.Shape = Enum.PartType.Cylinder
			pipe.Orientation = Vector3.new(0, 0, 90)
			pipe.Parent = detailsFolder
		end
	elseif detailProfile == "F" then -- Archives: ventilation ducts
		local duct = Instance.new("Part")
		duct.Name = "VentDuct"
		duct.Anchored = true
		duct.Size = Vector3.new(ceilingBox.sx * 0.7, 3, 3)
		duct.Position = Vector3.new(cx, cy - 2, cz)
		duct.Material = Enum.Material.Metal
		duct.Color = rgb(60, 62, 65)
		duct.Reflectance = 0.1
		duct.Parent = detailsFolder
	elseif detailProfile == "H" then -- Containment: reinforced ceiling with vents
		for i = 1, 3 do
			local vent = Instance.new("Part")
			vent.Name = "ContainmentVent_" .. i
			vent.Anchored = true
			vent.Size = Vector3.new(4, 1, 4)
			vent.Position =
				Vector3.new(cx - ceilingBox.sx * 0.3 + (i - 1) * ceilingBox.sx * 0.3, cy - 0.5, cz)
			vent.Material = Enum.Material.Metal
			vent.Color = rgb(40, 38, 38)
			vent.Reflectance = 0.15
			vent.Parent = detailsFolder
		end
	elseif detailProfile == "E" then -- Medical: clean ceiling panels
		local panel = Instance.new("Part")
		panel.Name = "CeilingPanel"
		panel.Anchored = true
		panel.Size = Vector3.new(ceilingBox.sx * 0.9, 0.5, ceilingBox.sz * 0.9)
		panel.Position = Vector3.new(cx, cy - 0.25, cz)
		panel.Material = Enum.Material.SmoothPlastic
		panel.Color = rgb(70, 74, 72)
		panel.Reflectance = 0.08
		panel.Parent = detailsFolder
	elseif detailProfile == "C" then -- Lab: fume hood vents
		local vent = Instance.new("Part")
		vent.Name = "LabVent"
		vent.Anchored = true
		vent.Size = Vector3.new(6, 2, 4)
		vent.Position = Vector3.new(cx, cy - 1.5, cz)
		vent.Material = Enum.Material.Metal
		vent.Color = rgb(80, 84, 86)
		vent.Reflectance = 0.1
		vent.Parent = detailsFolder
	elseif detailProfile == "I" then -- Industrial reclamation: insulated service pipes
		for index = 1, 3 do
			local pipe = Instance.new("Part")
			pipe.Name = `ReclamationPipe_{index}`
			pipe.Anchored = true
			pipe.Size = Vector3.new(0.8, ceilingBox.sx * 0.78, 0.8)
			pipe.Position = Vector3.new(cx, cy - 1.0 - index * 0.8, cz - ceilingBox.sz * 0.28)
			pipe.Shape = Enum.PartType.Cylinder
			pipe.Orientation = Vector3.new(0, 0, 90)
			pipe.Material = Enum.Material.Metal
			pipe.Color = rgb(67 + index * 3, 64 + index * 2, 57)
			pipe.CanCollide = false
			pipe.CastShadow = false
			pipe.Parent = detailsFolder
		end
	elseif detailProfile == "J" then -- Residential: exposed conduit
		local conduit = Instance.new("Part")
		conduit.Name = "ResidentialConduit"
		conduit.Anchored = true
		conduit.Size = Vector3.new(0.25, ceilingBox.sx * 0.72, 0.25)
		conduit.Position = Vector3.new(cx, cy - 0.45, cz - ceilingBox.sz * 0.34)
		conduit.Shape = Enum.PartType.Cylinder
		conduit.Orientation = Vector3.new(0, 0, 90)
		conduit.Material = Enum.Material.CorrodedMetal
		conduit.Color = rgb(69, 66, 60)
		conduit.CanCollide = false
		conduit.CastShadow = false
		conduit.Parent = detailsFolder
	elseif detailProfile == "K" then -- Clinical wing: suspended service rail
		local rail = Instance.new("Part")
		rail.Name = "ClinicalServiceRail"
		rail.Anchored = true
		rail.Size = Vector3.new(ceilingBox.sx * 0.65, 0.3, 0.45)
		rail.Position = Vector3.new(cx, cy - 0.6, cz)
		rail.Material = Enum.Material.Metal
		rail.Color = rgb(82, 91, 83)
		rail.CanCollide = false
		rail.CastShadow = false
		rail.Parent = detailsFolder
	elseif detailProfile == "L" then -- Deep research: shielded exhaust hoods
		for index = 1, 2 do
			local hood = Instance.new("Part")
			hood.Name = `ResearchExhaust_{index}`
			hood.Anchored = true
			hood.Size = Vector3.new(5, 1.2, 4)
			hood.Position = Vector3.new(
				cx + (index == 1 and -ceilingBox.sx * 0.22 or ceilingBox.sx * 0.22),
				cy - 1.2,
				cz
			)
			hood.Material = Enum.Material.Metal
			hood.Color = rgb(58, 68, 73)
			hood.CanCollide = false
			hood.CastShadow = false
			hood.Parent = detailsFolder
		end
	elseif detailProfile == "M" then -- Failure sectors: restrained damaged beamwork
		local beam = Instance.new("Part")
		beam.Name = "DamagedSupportBeam"
		beam.Anchored = true
		beam.Size = Vector3.new(ceilingBox.sx * 0.86, 0.55, 0.65)
		beam.Position = Vector3.new(cx, cy - 0.35, cz + ceilingBox.sz * 0.3)
		beam.Material = Enum.Material.CorrodedMetal
		beam.Color = rgb(66, 61, 54)
		beam.CanCollide = false
		beam.CastShadow = false
		beam.Parent = detailsFolder
	elseif detailProfile == "N" then -- Signal core: isolated metallic cross braces
		for index = 1, 2 do
			local brace = Instance.new("Part")
			brace.Name = `CoreBrace_{index}`
			brace.Anchored = true
			brace.Size = Vector3.new(ceilingBox.sx * 0.52, 0.45, 0.55)
			brace.Position = Vector3.new(
				cx,
				cy - 0.45,
				cz + (index == 1 and -ceilingBox.sz * 0.22 or ceilingBox.sz * 0.22)
			)
			brace.Material = Enum.Material.CorrodedMetal
			brace.Color = rgb(53, 56, 68)
			brace.CanCollide = false
			brace.CastShadow = false
			brace.Parent = detailsFolder
		end
	end

	-- Room-specific ceiling details
	if roomNameHas(roomName, "PipeTunnel") then
		-- Steam pipes in pipe tunnel
		for i = 1, 4 do
			local pipe = Instance.new("Part")
			pipe.Name = "SteamPipe_" .. i
			pipe.Anchored = true
			pipe.Size = Vector3.new(2, ceilingBox.sx * 0.95, 2)
			pipe.Position = Vector3.new(cx, cy - 2 - (i - 1) * 1.5, cz)
			pipe.Material = Enum.Material.Metal
			pipe.Color = rgb(90, 92, 95)
			pipe.Reflectance = 0.2
			pipe.Shape = Enum.PartType.Cylinder
			pipe.Orientation = Vector3.new(0, 0, 90)
			pipe.Parent = detailsFolder
		end
	elseif roomNameHas(roomName, "GeneratorHall") then
		-- Exhaust ducts
		for i = 1, 2 do
			local duct = Instance.new("Part")
			duct.Name = "ExhaustDuct_" .. i
			duct.Anchored = true
			duct.Size = Vector3.new(8, 4, 4)
			duct.Position = Vector3.new(
				cx + (i == 1 and -ceilingBox.sx * 0.25 or ceilingBox.sx * 0.25),
				cy - 2.5,
				cz
			)
			duct.Material = Enum.Material.Metal
			duct.Color = rgb(50, 52, 55)
			duct.Reflectance = 0.15
			duct.Parent = detailsFolder
		end
	elseif roomNameHas(roomName, "Ventilation") then
		-- Large ventilation fans
		for i = 1, 2 do
			local fan = Instance.new("Part")
			fan.Name = "VentFan_" .. i
			fan.Anchored = true
			fan.Size = Vector3.new(6, 6, 1)
			fan.Position = Vector3.new(
				cx + (i == 1 and -ceilingBox.sx * 0.2 or ceilingBox.sx * 0.2),
				cy - 3.5,
				cz
			)
			fan.Material = Enum.Material.Metal
			fan.Color = rgb(60, 62, 65)
			fan.Reflectance = 0.15
			fan.Parent = detailsFolder
		end
	end
end

-- STAGE 7: Build room-specific visual details (decals, environmental effects, signage)
local function buildRoomDetails(layout: Plan.Layout, roomName: string, parent: Instance)
	local details = ROOM_DETAILS[roomName]
	if not details then
		return
	end

	local detailsFolder = Instance.new("Folder")
	detailsFolder.Name = "Details"
	detailsFolder.Parent = parent

	for _, detail in details do
		if detail.type == "Decal" then
			-- Create a thin part for the decal
			local part = Instance.new("Part")
			part.Name = "Detail_Decal"
			part.Anchored = true
			part.Size = detail.size
			part.Position = detail.position
			part.Material = Enum.Material.SmoothPlastic
			part.Color = detail.properties.Color3 or Color3.new(1, 1, 1)
			part.Transparency = detail.properties.Transparency or 0
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Parent = detailsFolder

			-- Add the decal
			local decal = Instance.new("Decal")
			decal.Texture = detail.properties.Texture or ""
			decal.Face = detail.properties.Face or Enum.NormalId.Front
			decal.Color3 = detail.properties.Color3 or Color3.new(1, 1, 1)
			decal.Transparency = detail.properties.Transparency or 0
			decal.Parent = part
		elseif detail.type == "ParticleEmitter" then
			-- Create an attachment for particle emitter
			local attachment = Instance.new("Attachment")
			attachment.Name = "Detail_Particles"
			attachment.Position = detail.position
			attachment.Parent = detailsFolder

			local emitter = Instance.new("ParticleEmitter")
			emitter.Name = "EnvironmentalEffect"
			emitter.Rate = detail.properties.Rate or 5
			emitter.Lifetime = detail.properties.Lifetime or NumberRange.new(1, 3)
			emitter.Size = detail.properties.Size or NumberSequence.new(1)
			emitter.Color = detail.properties.Color or ColorSequence.new(Color3.new(1, 1, 1))
			emitter.Transparency = detail.properties.Transparency or NumberSequence.new(0)
			emitter.Speed = detail.properties.Speed or NumberRange.new(1, 2)
			emitter.SpreadAngle = detail.properties.SpreadAngle or Vector2.new(180, 180)
			emitter.Acceleration = detail.properties.Acceleration or Vector3.new(0, 0, 0)
			emitter.Enabled = true
			emitter.Parent = attachment
		end
	end
end

local function buildRoom(
	layout: Plan.Layout,
	plan: Plan.RoomPlan,
	area: Plan.Area,
	parent: Instance
)
	local room = plan.room
	local folder = newFolder(room.name, parent)
	if room.roomNumber then
		folder:SetAttribute("RoomNumber", room.roomNumber)
		folder:SetAttribute("Theme", room.theme or "")
		folder:SetAttribute("LayoutRole", room.layoutRole or "")
		folder:SetAttribute("Purpose", layout.purposes[room.name] or "")
	end

	-- STAGE 7: Enhanced floor materials per room type
	local floorStyle = room.style or "default"
	if roomNameHas(room.name, "PipeTunnel") or roomNameHas(room.name, "Ventilation") then
		floorStyle = "grating"
	elseif
		roomNameHas(room.name, "Morgue")
		or roomNameHas(room.name, "Surgery")
		or roomNameHas(room.name, "PatientRoom")
		or roomNameHas(room.name, "Examination")
		or roomNameHas(room.name, "Containment")
		or roomNameHas(room.name, "Isolation")
		or roomNameHas(room.name, "Quarantine")
	then
		floorStyle = "tiles"
	end
	local floorLook = FLOOR[floorStyle] or FLOOR.default
	local floor = newPart(layout, plan.floor, floorLook, folder)
	if floorStyle == "grating" or floorStyle == "metal" then
		applyMaterialVariant(floor, Enum.Material.DiamondPlate, "TLS_WornDeckPlate")
	elseif floorStyle == "tiles" then
		applyMaterialVariant(floor, Enum.Material.CeramicTiles, "TLS_ClinicalCeramicTile")
	else
		applyMaterialVariant(floor, Enum.Material.Concrete, "TLS_ColdIndustrialConcrete")
	end

	-- STAGE 7: Ceiling with area-specific details (vents, pipes)
	local ceilingLook = CEILING
	if area.id == "G" or room.theme == "industrial" or room.theme == "ruined" then -- exposed mechanical ceiling
		ceilingLook = CEILING_VENT
	end
	local ceiling = newPart(layout, plan.ceiling, ceilingLook, folder)
	ceiling:AddTag(Builder.OVERHEAD_TAG)

	-- STAGE 7: Add ceiling details (vents, pipes, cable trays)
	buildCeilingDetails(layout, plan.ceiling, area.id, room.name, room.theme, folder)

	local walls = newFolder("Walls", folder)
	for _, box in plan.walls do
		local wall = newPart(layout, box, WALLS[area.id] or WALLS.A, walls)
		applyMaterialVariant(wall, Enum.Material.Concrete, "TLS_ColdIndustrialConcrete")
		if box.sign and box.face then
			addSign(wall, box.sign, box.face, area.id, room.emergency == true)
		end
	end

	local lights = newFolder("Lights", folder)
	local emergency = room.emergency == true
	local roomLamp = if emergency then EMERGENCY_LAMP else (LAMPS[area.id] or LAMPS.A)
	for _, box in plan.lights do
		local fixture = newPart(
			layout,
			box,
			{ material = Enum.Material.Neon, color = roomLamp.fixture },
			lights
		)
		makeGhost(fixture)
		fixture:SetAttribute("Circuit", if emergency then "Emergency" else area.id)
		fixture:AddTag("TLS_Light")

		local light = Instance.new("PointLight")
		light.Color = roomLamp.color
		light.Range = roomLamp.range
		light.Brightness = roomLamp.brightness
		-- Shadows from dozens of lights are too expensive for mobile.
		light.Shadows = false
		light.Parent = fixture
	end

	local zone = newPart(layout, plan.zone, CEILING, folder)
	zone.Transparency = 1
	makeGhost(zone)
	zone:SetAttribute("Area", area.id)
	zone:SetAttribute("ZoneId", room.name)
	zone:AddTag("TLS_Zone")

	-- STAGE 7: Add room-specific visual details (decals, particle effects, etc.)
	buildRoomDetails(layout, room.name, folder)
	RoomDressing.build(layout, room, folder)
end

local function buildPassage(layout: Plan.Layout, passage: Plan.PassagePlan, parent: Instance)
	local model = Instance.new("Model")
	model.Name = passage.name

	-- Frame material per area (matches wall materials)
	local frameLook = FRAME
	if passage.locked then
		frameLook = FRAME_LOCKED
	elseif passage.requiresPower then
		frameLook = FRAME_POWERED
	elseif passage.sealed then
		frameLook = FRAME_SEALED
	end
	local frame = newFolder("Frame", model)
	for _, box in passage.frame do
		newPart(layout, box, frameLook, frame)
	end

	local panelBox = passage.panel
	if panelBox then
		-- Choose door panel material based on state
		local panelLook = DOOR
		if passage.locked then
			panelLook = DOOR_LOCKED
		elseif passage.requiresPower then
			panelLook = DOOR_POWERED
		elseif passage.sealed then
			panelLook = DOOR_SEALED
		end

		local panel = newPart(layout, panelBox, panelLook, model)
		-- Draft only: doors are see-through and walkable until the door system exists.
		panel.Transparency = 0.5
		panel.CanCollide = false
		panel.CanQuery = false
		model.PrimaryPart = panel

		-- The panel box is in layout-local coordinates; newPart adds layout.origin.
		-- Locate indicators on the frame header and distribute them along the door width.
		-- Create two indicator lights (left and right) for door state
		for side = -1, 1, 2 do
			local position = PassagePlacement.statusLightPosition(panelBox, side)
			local lightBox = {
				name = "StatusLight_" .. (side == -1 and "Left" or "Right"),
				x = position.x,
				y = position.y,
				z = position.z,
				sx = 0.4,
				sy = 0.4,
				sz = 0.4,
			}
			local light = newPart(layout, lightBox, LIGHT_OFF, model)
			light.Name = "StatusLight_" .. (side == -1 and "Left" or "Right")
			makeGhost(light)
			light.CanCollide = false
			light.CanQuery = false
			light.CanTouch = false
			light.CastShadow = false
			local pointLight = Instance.new("PointLight")
			pointLight.Color = LIGHT_OFF.color
			pointLight.Range = 4
			pointLight.Brightness = 1
			pointLight.Shadows = false
			pointLight.Enabled = false
			pointLight.Parent = light
		end

		model:SetAttribute("DoorId", passage.name)
		model:SetAttribute("RequiresPower", passage.requiresPower)
		model:SetAttribute("Locked", passage.locked)
		model:SetAttribute("Sealed", passage.sealed == true)
		model:SetAttribute("RoomA", passage.a)
		model:SetAttribute("RoomB", passage.b)
		model:AddTag("TLS_Door")
	end
	model.Parent = parent
end

local function buildShell(layout: Plan.Layout, shell: Shell.Result, parent: Instance)
	local folder = newFolder("Shell", parent)
	local rock = newFolder("Rock", folder)
	for _, box in shell.rock do
		newPart(layout, box, ROCK, rock)
	end
	local caps = newFolder("RockCaps", folder)
	for _, box in shell.rockCaps do
		newPart(layout, box, ROCK, caps):AddTag(Builder.OVERHEAD_TAG)
	end
	local roof = newFolder("Roof", folder)
	for _, box in shell.roofSections do
		newPart(layout, box, ROCK, roof):AddTag(Builder.OVERHEAD_TAG)
	end
end

local function buildProp(layout: Plan.Layout, prop: Plan.Prop, parent: Instance)
	local part = newPart(layout, {
		name = prop.name,
		x = prop.x,
		y = (prop.y or 0) + prop.sy / 2,
		z = prop.z,
		sx = prop.sx,
		sy = prop.sy,
		sz = prop.sz,
	}, PROPS[prop.look] or PROPS.furniture, parent)
	part:SetAttribute("Placeholder", true)
	if prop.panelId then
		part:SetAttribute("PanelId", prop.panelId)
	end
	if prop.tag then
		part:AddTag(prop.tag)
	end
end

local function buildMarker(
	layout: Plan.Layout,
	marker: Plan.Marker,
	area: Plan.Area,
	parent: Instance
)
	local part = newPart(layout, {
		name = marker.name,
		x = marker.x,
		y = 3,
		z = marker.z,
		sx = 2,
		sy = 2,
		sz = 2,
	}, CEILING, parent)
	part.Transparency = 1
	makeGhost(part)
	part:SetAttribute("Area", area.id)
	if marker.checkpoint then
		part:SetAttribute("Checkpoint", marker.checkpoint)
	end
	part:AddTag(marker.tag)
end

export type Summary = {
	rooms: number,
	doors: number,
	archways: number,
	lights: number,
	parts: number,
}

function Builder.build(
	layout: Plan.Layout,
	plan: Plan.Result,
	shell: Shell.Result
): (Folder, Summary)
	local root = Instance.new("Folder")
	root.Name = layout.rootName

	local areas: { [string]: Plan.Area } = {}
	local areaFolders: { [string]: Folder } = {}
	for _, area in layout.areas do
		areas[area.id] = area
		areaFolders[area.id] = newFolder(area.folder, root)
	end

	local roomFolders: { [string]: Instance } = {}
	local roomAreas: { [string]: Plan.Area } = {}
	local lightCount = 0
	for _, roomPlan in plan.rooms do
		local area = areas[roomPlan.room.area]
		buildRoom(layout, roomPlan, area, areaFolders[area.id])
		roomFolders[roomPlan.room.name] =
			areaFolders[area.id]:FindFirstChild(roomPlan.room.name) :: Instance
		roomAreas[roomPlan.room.name] = area
		lightCount += #roomPlan.lights
	end

	local doors = newFolder("Doors", root)
	local archways = newFolder("Archways", root)
	local doorCount = 0
	for _, passage in plan.passages do
		if passage.isDoor then
			doorCount += 1
		end
		buildPassage(layout, passage, if passage.isDoor then doors else archways)
	end

	buildShell(layout, shell, root)

	for _, prop in layout.props do
		local roomFolder = roomFolders[prop.room]
		local props = roomFolder:FindFirstChild("Props") or newFolder("Props", roomFolder)
		buildProp(layout, prop, props)
	end

	local markers = newFolder("Markers", root)
	for _, marker in layout.markers do
		buildMarker(layout, marker, roomAreas[marker.room], markers)
	end

	local partCount = 0
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") then
			partCount += 1
		end
	end

	return root,
		{
			rooms = #plan.rooms,
			doors = doorCount,
			archways = #plan.passages - doorCount,
			lights = lightCount,
			parts = partCount,
		}
end

return Builder
