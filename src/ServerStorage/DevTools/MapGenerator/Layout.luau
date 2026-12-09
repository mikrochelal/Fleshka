--!nonstrict
-- STATION-09 draft layout: pure data, no Roblox API, so it can be unit tested.
--
-- Coordinates are studs in the station's own space: X grows east, Z grows south, floors sit
-- at Y = 0. `origin` moves the whole station in the world.
--
-- The plan is one building: an east-west spine corridor with rooms wall to wall on both
-- sides, ending in a junction hall. From there wings run north (laboratory, archives),
-- south (communication center), and east (medical and quarantine). The power and
-- maintenance wing lies south of the spine and leads west to the freight and containment
-- wing, which loops back to the entrance. Everything between and around the rooms is
-- filled with solid rock by the generator.
--
-- The original footprint checksum is pinned by tests/map.luau. Layout v8 widens the main
-- corridor by four studs and trims the eight directly attached bays to preserve clear edges.
--
-- Rules checked by Plan.validate (and by tests/map.luau):
--   * rooms are rectangles that never overlap;
--   * connected rooms share an edge, and the opening fits inside the shared part of it;
--   * every room can be reached from the first one.

local WALL = "wall"
local FURNITURE = "furniture"
local PUZZLE = "puzzle"

local Layout = {
	-- Bumped whenever the generated result changes; stored on the generated map.
	version = 8,

	rootName = "Station09",

	-- Below the default Baseplate, so the station is underground and shielded from sunlight.
	origin = { x = 0, y = -60, z = 0 },

	wallThickness = 1,
	slabThickness = 1,
	doorHeight = 8,
	-- Roughly one ceiling light per this many studs, in each direction.
	lightSpacing = 48,
	-- Solid rock kept around the outermost rooms.
	shellMargin = 6,

	areas = {
		{ id = "A", folder = "A_Entrance", name = "Entrance" },
		{ id = "B", folder = "B_Corridors", name = "Corridors" },
		{ id = "C", folder = "C_Laboratory", name = "Laboratory" },
		{ id = "D", folder = "D_CommCenter", name = "CommCenter" },
		{ id = "E", folder = "E_Medical", name = "Medical" },
		{ id = "F", folder = "F_Archives", name = "Archives" },
		{ id = "G", folder = "G_Power", name = "Power" },
		{ id = "H", folder = "H_Containment", name = "Containment" },
	},

	-- stylua: ignore start
	rooms = {
		-- A. Entrance / Security: elevator -> lobby -> checkpoint, which lines up with the spine.
		{ name = "A_Elevator", area = "A", x0 = 0, x1 = 16, z0 = 0, z1 = 20, height = 12, style = "metal" },
		{ name = "A_Lobby", area = "A", x0 = 16, x1 = 52, z0 = -10, z1 = 30, height = 14 },
		{ name = "A_SecurityBooth", area = "A", x0 = 52, x1 = 76, z0 = -10, z1 = 4, height = 12 },
		{ name = "A_Checkpoint", area = "A", x0 = 52, x1 = 76, z0 = 4, z1 = 16, height = 12, style = "metal" },
		{ name = "A_Lockers", area = "A", x0 = 52, x1 = 76, z0 = 16, z1 = 30, height = 12 },

		-- B. Research Corridors: the spine, the rooms along it, the junction and both wings.
		{ name = "B_MainCorridor", area = "B", x0 = 76, x1 = 196, z0 = 2, z1 = 18, height = 12, style = "metal" },
		{ name = "B_Office101", area = "B", x0 = 76, x1 = 104, z0 = -16, z1 = 2, height = 12 },
		{ name = "B_Storage102", area = "B", x0 = 104, x1 = 128, z0 = -16, z1 = 2, height = 12 },
		{ name = "B_MonitorRoom", area = "B", x0 = 128, x1 = 164, z0 = -16, z1 = 2, height = 12 },
		{ name = "B_Records104", area = "B", x0 = 164, x1 = 196, z0 = -16, z1 = 2, height = 12 },
		{ name = "B_PowerRoom", area = "B", x0 = 76, x1 = 112, z0 = 18, z1 = 40, height = 12, style = "metal" },
		{ name = "B_Maintenance", area = "B", x0 = 112, x1 = 140, z0 = 18, z1 = 40, height = 12 },
		{ name = "B_BreakRoom", area = "B", x0 = 140, x1 = 172, z0 = 18, z1 = 40, height = 12 },
		{ name = "B_Infirmary", area = "B", x0 = 172, x1 = 196, z0 = 18, z1 = 40, height = 12, style = "lab" },
		{ name = "B_Junction", area = "B", x0 = 196, x1 = 224, z0 = -2, z1 = 22, height = 14, style = "metal" },
		{ name = "B_NorthCorridor", area = "B", x0 = 204, x1 = 216, z0 = -50, z1 = -2, height = 12, style = "metal" },
		{ name = "B_SouthCorridor", area = "B", x0 = 204, x1 = 216, z0 = 22, z1 = 62, height = 12, style = "metal" },
		{ name = "B_ServiceTunnel", area = "B", x0 = 140, x1 = 204, z0 = -24, z1 = -16, height = 10, style = "metal", emergency = true },

		-- C. Experimental Laboratory: north wing, entered through the airlock.
		{ name = "C_Airlock", area = "C", x0 = 200, x1 = 216, z0 = -66, z1 = -50, height = 12, style = "metal", emergency = true },
		{ name = "C_MainLab", area = "C", x0 = 216, x1 = 276, z0 = -92, z1 = -44, height = 16, style = "lab" },
		{ name = "C_SignalChamber", area = "C", x0 = 276, x1 = 304, z0 = -82, z1 = -54, height = 14, style = "metal" },
		{ name = "C_Archive", area = "C", x0 = 228, x1 = 264, z0 = -116, z1 = -92, height = 12 },
		{ name = "C_Observation", area = "C", x0 = 216, x1 = 246, z0 = -44, z1 = -20, height = 12, style = "lab" },
		{ name = "C_ColdStorage", area = "C", x0 = 246, x1 = 276, z0 = -44, z1 = -24, height = 12, style = "lab" },

		-- D. Communication Center: south wing, behind the security-code door.
		{ name = "D_OperatorOffice", area = "D", x0 = 216, x1 = 246, z0 = 22, z1 = 44, height = 12 },
		{ name = "D_Antechamber", area = "D", x0 = 196, x1 = 216, z0 = 62, z1 = 80, height = 12, style = "metal" },
		{ name = "D_CommCenter", area = "D", x0 = 216, x1 = 280, z0 = 44, z1 = 100, height = 16 },
		{ name = "D_ServerRoom", area = "D", x0 = 280, x1 = 308, z0 = 52, z1 = 80, height = 12, style = "metal" },
		{ name = "D_RadioMast", area = "D", x0 = 234, x1 = 262, z0 = 100, z1 = 128, height = 16, style = "metal" },
		-- ---- Expansion (layout v4). Appended only; the rooms above never move. ----

		-- A. Administration and access control.
		{ name = "A_AdminOffice", area = "A", x0 = 16, x1 = 44, z0 = -34, z1 = -10, height = 12 },
		{ name = "A_AccessControl", area = "A", x0 = 24, x1 = 40, z0 = 30, z1 = 40, height = 12, style = "metal" },

		-- C. Laboratory: analysis and containment behind the signal chamber.
		{ name = "C_SignalAnalysis", area = "C", x0 = 276, x1 = 304, z0 = -54, z1 = -30, height = 12, style = "lab" },
		{ name = "C_Containment", area = "C", x0 = 304, x1 = 328, z0 = -80, z1 = -56, height = 12, style = "metal", emergency = true },

		-- D. Radio control beside the communication center.
		{ name = "D_RadioControl", area = "D", x0 = 192, x1 = 216, z0 = 80, z1 = 104, height = 12 },

		-- E. Medical and quarantine: east of the junction.
		{ name = "E_MedCorridor", area = "E", x0 = 224, x1 = 284, z0 = 4, z1 = 16, height = 12, style = "lab" },
		{ name = "E_MedReception", area = "E", x0 = 224, x1 = 252, z0 = -18, z1 = 4, height = 12, style = "lab" },
		{ name = "E_Examination", area = "E", x0 = 252, x1 = 284, z0 = -18, z1 = 4, height = 12, style = "lab" },
		{ name = "E_QuarantineCorridor", area = "E", x0 = 284, x1 = 324, z0 = 4, z1 = 16, height = 12, style = "lab", emergency = true },
		{ name = "E_PatientRoom", area = "E", x0 = 284, x1 = 312, z0 = -18, z1 = 4, height = 12, style = "lab" },
		{ name = "E_IsolationChamber", area = "E", x0 = 324, x1 = 352, z0 = -4, z1 = 24, height = 14, style = "metal", emergency = true },

		-- F. Archives: north-west, off the north corridor.
		{ name = "F_ArchiveCorridor", area = "F", x0 = 120, x1 = 204, z0 = -40, z1 = -30, height = 12 },
		{ name = "F_DocumentArchive", area = "F", x0 = 120, x1 = 152, z0 = -66, z1 = -40, height = 12 },
		{ name = "F_TapeStorage", area = "F", x0 = 152, x1 = 184, z0 = -66, z1 = -40, height = 12 },
		{ name = "F_PersonnelRecords", area = "F", x0 = 92, x1 = 120, z0 = -52, z1 = -24, height = 12 },
		{ name = "F_RestrictedArchive", area = "F", x0 = 120, x1 = 152, z0 = -92, z1 = -66, height = 12, style = "metal" },

		-- G. Power and maintenance: south of the spine, behind the emergency power room.
		{ name = "G_ServiceCorridor", area = "G", x0 = 76, x1 = 204, z0 = 40, z1 = 50, height = 12, style = "metal" },
		{ name = "G_GeneratorHall", area = "G", x0 = 76, x1 = 124, z0 = 50, z1 = 86, height = 16, style = "metal" },
		{ name = "G_ElectricalControl", area = "G", x0 = 124, x1 = 156, z0 = 50, z1 = 76, height = 12, style = "metal" },
		{ name = "G_Ventilation", area = "G", x0 = 164, x1 = 196, z0 = 50, z1 = 78, height = 14, style = "metal" },
		{ name = "G_PipeTunnel", area = "G", x0 = 40, x1 = 76, z0 = 58, z1 = 68, height = 10, style = "metal", emergency = true },

		-- H. Freight and containment: the deepest part of the station.
		{ name = "H_CargoCorridor", area = "H", x0 = 24, x1 = 40, z0 = 40, z1 = 120, height = 14, style = "metal" },
		{ name = "H_FreightElevator", area = "H", x0 = 4, x1 = 24, z0 = 44, z1 = 64, height = 14, style = "metal" },
		{ name = "H_Checkpoint", area = "H", x0 = 20, x1 = 44, z0 = 120, z1 = 140, height = 12, style = "metal", emergency = true },
		{ name = "H_ObservationChamber", area = "H", x0 = 44, x1 = 80, z0 = 116, z1 = 144, height = 12, style = "metal" },
		{ name = "H_SignalSource", area = "H", x0 = 80, x1 = 132, z0 = 104, z1 = 156, height = 20, style = "metal", emergency = true },
		-- ---- Expansion (layout v5). Appended only; the rooms above never move. ----

		-- E. Medical expansion: deep medical wing east of isolation chamber.
		{ name = "E_Morgue", area = "E", x0 = 352, x1 = 392, z0 = -4, z1 = 24, height = 12, style = "lab", emergency = true },
		{ name = "E_Pharmacy", area = "E", x0 = 352, x1 = 392, z0 = -18, z1 = -4, height = 12, style = "lab" },
		{ name = "E_Surgery", area = "E", x0 = 352, x1 = 392, z0 = -40, z1 = -18, height = 14, style = "lab", emergency = true },

		-- F. Archives expansion: north of restricted archive and tape storage.
		{ name = "F_DeepArchive", area = "F", x0 = 152, x1 = 184, z0 = -92, z1 = -66, height = 12, style = "metal" },
		{ name = "F_ServerBackup", area = "F", x0 = 92, x1 = 120, z0 = -92, z1 = -52, height = 12, style = "metal" },

		-- G. Power expansion: south of ventilation and generator hall.
		{ name = "G_FuelStorage", area = "G", x0 = 164, x1 = 192, z0 = 78, z1 = 100, height = 12, style = "metal" },
		{ name = "G_TransformerRoom", area = "G", x0 = 76, x1 = 124, z0 = 86, z1 = 100, height = 12, style = "metal" },

		-- H. Containment expansion: north of checkpoint, east of signal source.
		{ name = "H_ContainmentCells", area = "H", x0 = 24, x1 = 40, z0 = 140, z1 = 180, height = 14, style = "metal", emergency = true },
		{ name = "H_ResearchLab", area = "H", x0 = 132, x1 = 180, z0 = 104, z1 = 156, height = 16, style = "lab" },
	},
	-- stylua: ignore end

	-- `at` is the centre of the opening along the shared edge (a Z value when the rooms sit
	-- side by side in X, an X value otherwise). `door = true` leaves a framed archway.
	connections = {
		{ a = "A_Elevator", b = "A_Lobby", at = 10, width = 8, door = true },
		{ a = "A_Lobby", b = "A_SecurityBooth", at = -3, width = 5, door = true },
		{ a = "A_Lobby", b = "A_Checkpoint", at = 10, width = 8, door = false },
		{ a = "A_Lobby", b = "A_Lockers", at = 23, width = 5, door = true },
		{ a = "A_SecurityBooth", b = "A_Checkpoint", at = 64, width = 4, door = true },
		-- Bulkhead between the entrance and the facility proper.
		{
			a = "A_Checkpoint",
			b = "B_MainCorridor",
			at = 10,
			width = 8,
			door = true,
			requiresPower = true,
		},

		{ a = "B_MainCorridor", b = "B_Office101", at = 90, width = 5, door = true },
		{ a = "B_MainCorridor", b = "B_Storage102", at = 116, width = 5, door = true },
		{ a = "B_MainCorridor", b = "B_MonitorRoom", at = 146, width = 5, door = true },
		{ a = "B_MainCorridor", b = "B_Records104", at = 180, width = 5, door = true },
		{ a = "B_MainCorridor", b = "B_PowerRoom", at = 94, width = 6, door = true },
		{ a = "B_MainCorridor", b = "B_Maintenance", at = 126, width = 5, door = true },
		{ a = "B_MainCorridor", b = "B_BreakRoom", at = 156, width = 5, door = true },
		{ a = "B_MainCorridor", b = "B_Infirmary", at = 184, width = 5, door = true },
		{ a = "B_MainCorridor", b = "B_Junction", at = 10, width = 8, door = false },
		{ a = "B_Junction", b = "B_NorthCorridor", at = 210, width = 8, door = false },
		{ a = "B_Junction", b = "B_SouthCorridor", at = 210, width = 8, door = false },
		-- Shortcut loop that opens once power is back.
		{
			a = "B_MonitorRoom",
			b = "B_ServiceTunnel",
			at = 152,
			width = 4,
			door = true,
			requiresPower = true,
		},
		{
			a = "B_ServiceTunnel",
			b = "B_NorthCorridor",
			at = -20,
			width = 5,
			door = true,
			requiresPower = true,
		},

		{
			a = "B_NorthCorridor",
			b = "C_Airlock",
			at = 210,
			width = 6,
			door = true,
			requiresPower = true,
		},
		{ a = "C_Airlock", b = "C_MainLab", at = -58, width = 6, door = true },
		{ a = "C_MainLab", b = "C_SignalChamber", at = -68, width = 6, door = true },
		{ a = "C_MainLab", b = "C_Archive", at = 246, width = 5, door = true },
		{ a = "C_MainLab", b = "C_Observation", at = 231, width = 5, door = true },
		{ a = "C_MainLab", b = "C_ColdStorage", at = 261, width = 5, door = true },

		{ a = "B_SouthCorridor", b = "D_OperatorOffice", at = 33, width = 5, door = true },
		{ a = "B_SouthCorridor", b = "D_Antechamber", at = 210, width = 6, door = true },
		-- The security-code door.
		{ a = "D_Antechamber", b = "D_CommCenter", at = 71, width = 6, door = true, locked = true },
		{ a = "D_CommCenter", b = "D_ServerRoom", at = 66, width = 5, door = true },
		{ a = "D_CommCenter", b = "D_RadioMast", at = 248, width = 6, door = true },
		-- ---- Expansion (layout v4) ----
		{ a = "A_Lobby", b = "A_AdminOffice", at = 30, width = 5, door = true },
		{ a = "A_Lobby", b = "A_AccessControl", at = 32, width = 6, door = true },
		-- Restricted link between the entrance and the freight wing.
		{
			a = "A_AccessControl",
			b = "H_CargoCorridor",
			at = 32,
			width = 6,
			door = true,
			locked = true,
		},

		{ a = "C_SignalChamber", b = "C_SignalAnalysis", at = 290, width = 5, door = true },
		{
			a = "C_SignalChamber",
			b = "C_Containment",
			at = -62,
			width = 5,
			door = true,
			requiresPower = true,
		},

		{ a = "D_CommCenter", b = "D_RadioControl", at = 90, width = 5, door = true },

		{ a = "B_Junction", b = "E_MedCorridor", at = 10, width = 8, door = true },
		{ a = "E_MedCorridor", b = "E_MedReception", at = 238, width = 5, door = true },
		{ a = "E_MedCorridor", b = "E_Examination", at = 268, width = 5, door = true },
		-- Quarantine seal.
		{
			a = "E_MedCorridor",
			b = "E_QuarantineCorridor",
			at = 10,
			width = 6,
			door = true,
			requiresPower = true,
		},
		{ a = "E_QuarantineCorridor", b = "E_PatientRoom", at = 298, width = 5, door = true },
		{ a = "E_QuarantineCorridor", b = "E_IsolationChamber", at = 10, width = 6, door = true },

		{ a = "B_NorthCorridor", b = "F_ArchiveCorridor", at = -35, width = 6, door = true },
		{ a = "F_ArchiveCorridor", b = "F_DocumentArchive", at = 136, width = 5, door = true },
		{ a = "F_ArchiveCorridor", b = "F_TapeStorage", at = 168, width = 5, door = true },
		{ a = "F_ArchiveCorridor", b = "F_PersonnelRecords", at = -35, width = 5, door = true },
		{
			a = "F_DocumentArchive",
			b = "F_RestrictedArchive",
			at = 136,
			width = 5,
			door = true,
			locked = true,
		},

		{ a = "B_PowerRoom", b = "G_ServiceCorridor", at = 93, width = 6, door = true },
		{ a = "B_Maintenance", b = "G_ServiceCorridor", at = 134, width = 5, door = true },
		-- Shortcut from the power wing to the south corridor, open once power is back.
		{
			a = "G_ServiceCorridor",
			b = "B_SouthCorridor",
			at = 45,
			width = 6,
			door = true,
			requiresPower = true,
		},
		{ a = "G_ServiceCorridor", b = "G_GeneratorHall", at = 100, width = 8, door = false },
		{ a = "G_ServiceCorridor", b = "G_ElectricalControl", at = 140, width = 5, door = true },
		{ a = "G_ServiceCorridor", b = "G_Ventilation", at = 180, width = 5, door = true },
		{ a = "G_GeneratorHall", b = "G_PipeTunnel", at = 63, width = 5, door = true },

		{
			a = "G_PipeTunnel",
			b = "H_CargoCorridor",
			at = 63,
			width = 5,
			door = true,
			requiresPower = true,
		},
		{
			a = "H_CargoCorridor",
			b = "H_FreightElevator",
			at = 54,
			width = 8,
			door = true,
			requiresPower = true,
		},
		{ a = "H_CargoCorridor", b = "H_Checkpoint", at = 32, width = 8, door = false },
		{
			a = "H_Checkpoint",
			b = "H_ObservationChamber",
			at = 130,
			width = 6,
			door = true,
			locked = true,
		},
		{ a = "H_ObservationChamber", b = "H_SignalSource", at = 130, width = 8, door = false },
		-- ---- Expansion (layout v5) ----

		-- E. Medical expansion connections (east of isolation chamber).
		{
			a = "E_IsolationChamber",
			b = "E_Morgue",
			at = 10,
			width = 8,
			door = true,
		},
		{ a = "E_Morgue", b = "E_Pharmacy", at = 372, width = 8, door = true },
		{ a = "E_Pharmacy", b = "E_Surgery", at = 372, width = 8, door = true },

		-- F. Archives expansion connections (north of restricted archive & tape storage).
		{
			a = "F_TapeStorage",
			b = "F_DeepArchive",
			at = 168,
			width = 5,
			door = true,
			locked = true,
		},
		{
			a = "F_RestrictedArchive",
			b = "F_DeepArchive",
			at = -79,
			width = 20,
			door = true,
			locked = true,
		},
		{ a = "F_PersonnelRecords", b = "F_ServerBackup", at = 106, width = 5, door = true },
		{
			a = "F_RestrictedArchive",
			b = "F_ServerBackup",
			at = -79,
			width = 20,
			door = true,
			locked = true,
		},

		-- G. Power expansion connections (south of ventilation & generator hall).
		{ a = "G_Ventilation", b = "G_FuelStorage", at = 178, width = 5, door = true },
		{ a = "G_GeneratorHall", b = "G_TransformerRoom", at = 100, width = 8, door = true },

		-- H. Containment expansion connections (north of checkpoint, east of signal source).
		{
			a = "H_Checkpoint",
			b = "H_ContainmentCells",
			at = 32,
			width = 8,
			door = true,
			requiresPower = true,
		},
		{ a = "H_SignalSource", b = "H_ResearchLab", at = 130, width = 26, door = true },
	},

	-- Blockout stand-ins for landmarks and puzzle pieces. `x`/`z` is the centre, `y` the
	-- height of the bottom above the floor (default 0). All are plain coloured boxes.
	-- stylua: ignore start
	props = {
		{ name = "Placeholder_CheckpointDesk", room = "A_SecurityBooth", x = 64, z = -1, sx = 10, sy = 3.5, sz = 3, look = FURNITURE },
		{ name = "BreakerPanel_1", room = "A_SecurityBooth", x = 74.6, z = -6, y = 3, sx = 0.6, sy = 4, sz = 3, look = PUZZLE, tag = "TLS_BreakerPanel", panelId = 1 },
		{ name = "Placeholder_Lockers", room = "A_Lockers", x = 64, z = 28, sx = 16, sy = 7, sz = 2, look = FURNITURE },

		{ name = "Placeholder_MonitorWall", room = "B_MonitorRoom", x = 138, z = -14.4, y = 2, sx = 14, sy = 7, sz = 1, look = PUZZLE },
		{ name = "Placeholder_Generator", room = "B_PowerRoom", x = 86, z = 30, sx = 8, sy = 6, sz = 10, look = FURNITURE },
		{ name = "BreakerPanel_2", room = "B_PowerRoom", x = 100, z = 38.6, y = 3, sx = 3, sy = 4, sz = 0.6, look = PUZZLE, tag = "TLS_BreakerPanel", panelId = 2 },
		{ name = "Placeholder_MainLever", room = "B_PowerRoom", x = 110.6, z = 30, y = 3, sx = 0.6, sy = 4, sz = 2, look = PUZZLE },
		{ name = "BreakerPanel_3", room = "B_Maintenance", x = 126, z = 38.6, y = 3, sx = 3, sy = 4, sz = 0.6, look = PUZZLE, tag = "TLS_BreakerPanel", panelId = 3 },

		{ name = "Placeholder_LabBench_1", room = "C_MainLab", x = 236, z = -68, sx = 14, sy = 3.5, sz = 5, look = FURNITURE },
		{ name = "Placeholder_LabBench_2", room = "C_MainLab", x = 256, z = -68, sx = 14, sy = 3.5, sz = 5, look = FURNITURE },
		{ name = "Placeholder_Receiver", room = "C_SignalChamber", x = 298, z = -68, sx = 6, sy = 4, sz = 4, look = PUZZLE },
		{ name = "Placeholder_TapeShelves", room = "C_Archive", x = 246, z = -113.6, sx = 24, sy = 8, sz = 2, look = FURNITURE },

		{ name = "Placeholder_Keypad", room = "D_Antechamber", x = 214.6, z = 66, y = 4, sx = 0.6, sy = 2, sz = 1.5, look = PUZZLE },
		{ name = "Placeholder_CentralComputer", room = "D_CommCenter", x = 248, z = 48, sx = 20, sy = 6, sz = 4, look = PUZZLE },
		{ name = "Placeholder_RadioStation", room = "D_CommCenter", x = 270, z = 94, sx = 10, sy = 5, sz = 4, look = PUZZLE },
		{ name = "Placeholder_ServerRacks", room = "D_ServerRoom", x = 305, z = 66, sx = 3, sy = 9, sz = 18, look = FURNITURE },
		{ name = "Placeholder_MastBase", room = "D_RadioMast", x = 248, z = 118, sx = 8, sy = 15, sz = 8, look = WALL },
		-- ---- Expansion (layout v4) ----
		{ name = "Placeholder_AdminDesk", room = "A_AdminOffice", x = 30, z = -28, sx = 10, sy = 3.5, sz = 3, look = FURNITURE },
		{ name = "Placeholder_AccessTerminal", room = "A_AccessControl", x = 38.6, z = 35, y = 3, sx = 0.6, sy = 3, sz = 2, look = PUZZLE },

		{ name = "Placeholder_AnalysisConsole", room = "C_SignalAnalysis", x = 290, z = -33, sx = 14, sy = 4, sz = 2, look = PUZZLE },
		{ name = "Placeholder_ContainmentCell", room = "C_Containment", x = 320, z = -68, sx = 8, sy = 8, sz = 8, look = WALL },

		{ name = "Placeholder_RadioDesk", room = "D_RadioControl", x = 204, z = 100, sx = 12, sy = 4, sz = 3, look = PUZZLE },

		{ name = "Placeholder_MedDesk", room = "E_MedReception", x = 238, z = -12, sx = 10, sy = 3.5, sz = 3, look = FURNITURE },
		{ name = "Placeholder_ExamTable", room = "E_Examination", x = 268, z = -10, sx = 4, sy = 3, sz = 8, look = FURNITURE },
		{ name = "Placeholder_PatientBed", room = "E_PatientRoom", x = 306, z = -12, sx = 5, sy = 2.5, sz = 9, look = FURNITURE },
		{ name = "Placeholder_IsolationCell", room = "E_IsolationChamber", x = 342, z = 10, sx = 8, sy = 9, sz = 8, look = WALL },

		{ name = "Placeholder_Shelves_1", room = "F_DocumentArchive", x = 128, z = -56, sx = 3, sy = 8, sz = 14, look = FURNITURE },
		{ name = "Placeholder_Shelves_2", room = "F_DocumentArchive", x = 144, z = -56, sx = 3, sy = 8, sz = 14, look = FURNITURE },
		{ name = "Placeholder_TapeRacks", room = "F_TapeStorage", x = 168, z = -63.6, sx = 22, sy = 8, sz = 2, look = FURNITURE },
		{ name = "Placeholder_FileCabinets", room = "F_PersonnelRecords", x = 95, z = -40, sx = 2, sy = 6, sz = 16, look = FURNITURE },
		{ name = "Placeholder_ArchiveTerminal", room = "F_DocumentArchive", x = 136, z = -58, sx = 8, sy = 4, sz = 3, look = PUZZLE },

		{ name = "Placeholder_MainGenerator", room = "G_GeneratorHall", x = 100, z = 72, sx = 20, sy = 10, sz = 14, look = WALL },
		{ name = "Placeholder_SwitchGear", room = "G_ElectricalControl", x = 140, z = 73.6, sx = 20, sy = 7, sz = 2, look = PUZZLE },
		{ name = "Placeholder_FanHousing", room = "G_Ventilation", x = 180, z = 70, sx = 12, sy = 8, sz = 8, look = WALL },

		{ name = "Placeholder_CargoCrates", room = "H_CargoCorridor", x = 37, z = 100, sx = 4, sy = 5, sz = 8, look = FURNITURE },
		{ name = "Placeholder_FreightPlatform", room = "H_FreightElevator", x = 13, z = 54, sx = 14, sy = 0.2, sz = 16, look = WALL },
		{ name = "Placeholder_CheckpointDesk_H", room = "H_Checkpoint", x = 24, z = 130, sx = 4, sy = 4, sz = 8, look = FURNITURE },
		{ name = "Placeholder_ObservationWindow", room = "H_ObservationChamber", x = 78.6, z = 121, y = 2, sx = 0.6, sy = 6, sz = 8, look = PUZZLE },
		{ name = "Placeholder_SignalCore", room = "H_SignalSource", x = 110, z = 130, sx = 10, sy = 16, sz = 10, look = PUZZLE },
		-- ---- STAGE 6.2: PARTIAL room content enhancement ----
		-- B_Storage102: General storage - hidden cache, battery, document
		{ name = "Placeholder_StorageShelves", room = "B_Storage102", x = 116, z = -10, sx = 12, sy = 8, sz = 3, look = FURNITURE },
		{ name = "Placeholder_HiddenCache", room = "B_Storage102", x = 124, z = -10, y = 0.5, sx = 2, sy = 1, sz = 2, look = PUZZLE, tag = "TLS_Interactable", interactType = "HiddenCache" },
		{ name = "Placeholder_Battery_Storage", room = "B_Storage102", x = 110, z = -6, y = 1, sx = 1, sy = 0.5, sz = 1, look = PUZZLE, tag = "TLS_Interactable", interactType = "Battery" },
		{ name = "Placeholder_Document_Storage", room = "B_Storage102", x = 124, z = -6, y = 1, sx = 1, sy = 1.5, sz = 1, look = PUZZLE, tag = "TLS_Interactable", interactType = "Document" },

		-- B_Records104: Day-to-day research records - document terminal, lore logs
		{ name = "Placeholder_RecordsShelves", room = "B_Records104", x = 180, z = -13, sx = 20, sy = 8, sz = 3, look = FURNITURE },
		{ name = "Placeholder_RecordsTerminal", room = "B_Records104", x = 172, z = -8, y = 1, sx = 4, sy = 3, sz = 2, look = PUZZLE, tag = "TLS_Interactable", interactType = "DocumentTerminal" },
		{ name = "Placeholder_LogBook_1", room = "B_Records104", x = 184, z = -6, y = 1, sx = 1, sy = 1.5, sz = 1, look = PUZZLE, tag = "TLS_Interactable", interactType = "Document" },
		{ name = "Placeholder_LogBook_2", room = "B_Records104", x = 188, z = -6, y = 1, sx = 1, sy = 1.5, sz = 1, look = PUZZLE, tag = "TLS_Interactable", interactType = "Document" },

		-- B_BreakRoom: Staff break room - personal effects, radio, battery
		{ name = "Placeholder_BreakTable", room = "B_BreakRoom", x = 156, z = 32, sx = 10, sy = 3, sz = 6, look = FURNITURE },
		{ name = "Placeholder_BreakChairs", room = "B_BreakRoom", x = 156, z = 26, sx = 8, sy = 4, sz = 6, look = FURNITURE },
		{ name = "Placeholder_PersonalRadio", room = "B_BreakRoom", x = 148, z = 30, y = 1, sx = 2, sy = 1.5, sz = 2, look = PUZZLE, tag = "TLS_Interactable", interactType = "Radio" },
		{ name = "Placeholder_CoffeeMug", room = "B_BreakRoom", x = 162, z = 34, y = 1, sx = 0.8, sy = 1, sz = 0.8, look = PUZZLE, tag = "TLS_Interactable", interactType = "Document" },
		{ name = "Placeholder_Battery_BreakRoom", room = "B_BreakRoom", x = 152, z = 36, y = 1, sx = 1, sy = 0.5, sz = 1, look = PUZZLE, tag = "TLS_Interactable", interactType = "Battery" },
		{ name = "Placeholder_VendingMachine", room = "B_BreakRoom", x = 144, z = 22, sx = 4, sy = 7, sz = 3, look = FURNITURE },

		-- B_Infirmary: First-aid room - medkit, battery, document about signal exposure
		{ name = "Placeholder_MedCabinet", room = "B_Infirmary", x = 184, z = 36, sx = 8, sy = 6, sz = 2, look = FURNITURE },
		{ name = "Placeholder_Medkit", room = "B_Infirmary", x = 184, z = 34, y = 1, sx = 2, sy = 1.5, sz = 1.5, look = PUZZLE, tag = "TLS_Interactable", interactType = "Medkit" },
		{ name = "Placeholder_Battery_Infirmary", room = "B_Infirmary", x = 178, z = 26, y = 1, sx = 1, sy = 0.5, sz = 1, look = PUZZLE, tag = "TLS_Interactable", interactType = "Battery" },
		{ name = "Placeholder_Document_Infirmary", room = "B_Infirmary", x = 190, z = 26, y = 1, sx = 1, sy = 1.5, sz = 1, look = PUZZLE, tag = "TLS_Interactable", interactType = "Document" },

		-- C_Observation: Observation room over lab - window view, document, keypad for C_Containment
		{ name = "Placeholder_ObservationWindow", room = "C_Observation", x = 244.6, z = -32, y = 3, sx = 0.6, sy = 4, sz = 10, look = WALL },
		{ name = "Placeholder_ObservationDesk", room = "C_Observation", x = 231, z = -26, sx = 8, sy = 3.5, sz = 3, look = FURNITURE },
		{ name = "Placeholder_Keypad_Containment", room = "C_Observation", x = 220, z = -28, y = 3, sx = 0.6, sy = 2, sz = 1.5, look = PUZZLE, tag = "TLS_Interactable", interactType = "Keypad" },
		{ name = "Placeholder_Document_Observation", room = "C_Observation", x = 238, z = -24, y = 1, sx = 1, sy = 1.5, sz = 1, look = PUZZLE, tag = "TLS_Interactable", interactType = "Document" },

		-- C_ColdStorage: Sample cold storage - frozen sample puzzle, document
		{ name = "Placeholder_ColdShelves", room = "C_ColdStorage", x = 261, z = -34, sx = 10, sy = 8, sz = 3, look = FURNITURE },
		{ name = "Placeholder_FrozenSample", room = "C_ColdStorage", x = 261, z = -28, y = 1, sx = 2, sy = 2, sz = 2, look = PUZZLE, tag = "TLS_Interactable", interactType = "FrozenSample" },
		{ name = "Placeholder_TemperatureControl", room = "C_ColdStorage", x = 254, z = -38, y = 3, sx = 3, sy = 4, sz = 2, look = PUZZLE, tag = "TLS_Interactable", interactType = "TemperatureControl" },
		{ name = "Placeholder_Document_ColdStorage", room = "C_ColdStorage", x = 268, z = -38, y = 1, sx = 1, sy = 1.5, sz = 1, look = PUZZLE, tag = "TLS_Interactable", interactType = "Document" },

		-- C_Archive: Has TapeShelves but no interactive puzzle - tape player, frequency clue
		{ name = "Placeholder_TapePlayer", room = "C_Archive", x = 246, z = -104, y = 1, sx = 4, sy = 2, sz = 3, look = PUZZLE, tag = "TLS_Interactable", interactType = "TapePlayer" },
		{ name = "Placeholder_FrequencyTape", room = "C_Archive", x = 236, z = -102, y = 1, sx = 1, sy = 0.5, sz = 1, look = PUZZLE, tag = "TLS_Interactable", interactType = "Document" },
		{ name = "Placeholder_PlaybackTerminal", room = "C_Archive", x = 256, z = -104, y = 1, sx = 5, sy = 3, sz = 3, look = PUZZLE, tag = "TLS_Interactable", interactType = "PlaybackTerminal" },

		-- D_OperatorOffice: Radio operator's office - battery, document
		{ name = "Placeholder_OperatorDesk", room = "D_OperatorOffice", x = 231, z = 33, sx = 10, sy = 3.5, sz = 3, look = FURNITURE },
		{ name = "Placeholder_Battery_OperatorOffice", room = "D_OperatorOffice", x = 225, z = 37, y = 1, sx = 1, sy = 0.5, sz = 1, look = PUZZLE, tag = "TLS_Interactable", interactType = "Battery" },
		{ name = "Placeholder_Document_OperatorOffice", room = "D_OperatorOffice", x = 237, z = 37, y = 1, sx = 1, sy = 1.5, sz = 1, look = PUZZLE, tag = "TLS_Interactable", interactType = "Document" },
		{ name = "Placeholder_RadioHeadset", room = "D_OperatorOffice", x = 228, z = 30, y = 1, sx = 1.5, sy = 1, sz = 2, look = PUZZLE, tag = "TLS_Interactable", interactType = "Radio" },

		-- D_RadioMast: Base of antenna mast - climbable ladder, signal strength meter
		{ name = "Placeholder_MastLadder", room = "D_RadioMast", x = 254.6, z = 114, y = 0, sx = 1, sy = 16, sz = 1, look = WALL, tag = "TLS_Interactable", interactType = "Ladder" },
		{ name = "Placeholder_SignalMeter", room = "D_RadioMast", x = 242, z = 118, y = 3, sx = 3, sy = 4, sz = 2, look = PUZZLE, tag = "TLS_Interactable", interactType = "SignalMeter" },
		{ name = "Placeholder_AntennaAlignment", room = "D_RadioMast", x = 248, z = 108, y = 2, sx = 4, sy = 5, sz = 4, look = PUZZLE, tag = "TLS_Interactable", interactType = "AntennaAlignment" },

		-- D_ServerRoom: Has ServerRacks but no interactive element - server terminal, data log
		{ name = "Placeholder_ServerTerminal", room = "D_ServerRoom", x = 290, z = 66, y = 1, sx = 6, sy = 4, sz = 3, look = PUZZLE, tag = "TLS_Interactable", interactType = "ServerTerminal" },
		{ name = "Placeholder_DataLog", room = "D_ServerRoom", x = 298, z = 58, y = 1, sx = 1, sy = 1.5, sz = 1, look = PUZZLE, tag = "TLS_Interactable", interactType = "Document" },
		{ name = "Placeholder_CoolingSystem", room = "D_ServerRoom", x = 288, z = 74, sx = 4, sy = 6, sz = 4, look = PUZZLE, tag = "TLS_Interactable", interactType = "CoolingSystem" },

		-- E_MedReception: Has MedDesk but no interactive - check-in terminal, patient logs
		{ name = "Placeholder_CheckInTerminal", room = "E_MedReception", x = 238, z = -6, y = 1, sx = 5, sy = 3, sz = 2, look = PUZZLE, tag = "TLS_Interactable", interactType = "CheckInTerminal" },
		{ name = "Placeholder_PatientLogs", room = "E_MedReception", x = 230, z = -10, y = 1, sx = 1, sy = 1.5, sz = 1, look = PUZZLE, tag = "TLS_Interactable", interactType = "Document" },
		{ name = "Placeholder_TriageTerminal", room = "E_MedReception", x = 246, z = -10, y = 1, sx = 4, sy = 3, sz = 2, look = PUZZLE, tag = "TLS_Interactable", interactType = "TriageTerminal" },

		-- E_PatientRoom: Has PatientBed but no interactive - patient monitor, document
		{ name = "Placeholder_PatientMonitor", room = "E_PatientRoom", x = 298, z = -8, y = 2, sx = 3, sy = 2, sz = 1.5, look = PUZZLE, tag = "TLS_Interactable", interactType = "PatientMonitor" },
		{ name = "Placeholder_CallButton", room = "E_PatientRoom", x = 302, z = -16, y = 1, sx = 0.8, sy = 0.5, sz = 0.8, look = PUZZLE, tag = "TLS_Interactable", interactType = "CallButton" },
		{ name = "Placeholder_Document_PatientRoom", room = "E_PatientRoom", x = 294, z = -14, y = 1, sx = 1, sy = 1.5, sz = 1, look = PUZZLE, tag = "TLS_Interactable", interactType = "Document" },
		-- ---- STAGE 6.3: New room content (layout v5) ----

		-- E_Morgue: Body storage; autopsy records (x=352-392, z=-4 to 24)
		{ name = "Placeholder_MorgueShelves", room = "E_Morgue", x = 372, z = 10, sx = 20, sy = 8, sz = 3, look = FURNITURE },
		{ name = "Placeholder_AutopsyTable", room = "E_Morgue", x = 372, z = 4, sx = 8, sy = 3, sz = 4, look = FURNITURE },
		{ name = "Placeholder_AutopsyReport", room = "E_Morgue", x = 380, z = 4, y = 1, sx = 1, sy = 1.5, sz = 1, look = PUZZLE, tag = "TLS_Interactable", interactType = "Document" },
		{ name = "Placeholder_BodyLocker", room = "E_Morgue", x = 358, z = 8, y = 1, sx = 2, sy = 2, sz = 1.5, look = PUZZLE, tag = "TLS_Interactable", interactType = "BodyLocker" },

		-- E_Pharmacy: Medication dispensary; battery, medkits (x=352-392, z=-18 to -4)
		-- Doorways: south to E_Morgue at z=-4 (x=368-376), north to E_Surgery at z=-18 (x=368-376)
		-- Keep center corridor x=368-376 clear from z=-18 to -4
		-- Props inset 1 stud from walls (wallThickness), leave 3+ stud clearance to corridor
		-- sz=2 for shelves so collision expansion (radius 0.9) doesn't block south corridor at z=-9
		-- sx=4 for east shelves (was 8) so collision doesn't block path to far east cells
		{ name = "Placeholder_PharmacyShelves_W", room = "E_Pharmacy", x = 357, z = -11, sx = 8, sy = 8, sz = 2, look = FURNITURE },
		{ name = "Placeholder_PharmacyShelves_E", room = "E_Pharmacy", x = 387, z = -11, sx = 4, sy = 8, sz = 2, look = FURNITURE },
		{ name = "Placeholder_DispensingTerminal", room = "E_Pharmacy", x = 380, z = -9, y = 1, sx = 4, sy = 3, sz = 1, look = PUZZLE, tag = "TLS_Interactable", interactType = "DispensingTerminal" },
		-- sy=0.2 (flat) so collision expansion doesn't block corridor at z=-8,-7
		{ name = "Placeholder_Medkit_Pharmacy", room = "E_Pharmacy", x = 386, z = -7, y = 0.1, sx = 2, sy = 0.2, sz = 0.5, look = PUZZLE, tag = "TLS_Interactable", interactType = "Medkit" },
		{ name = "Placeholder_Battery_Pharmacy", room = "E_Pharmacy", x = 388, z = -7, y = 0.1, sx = 1, sy = 0.2, sz = 0.5, look = PUZZLE, tag = "TLS_Interactable", interactType = "Battery" },

		-- E_Surgery: Operating theater; surgical log puzzle (x=352-392, z=-40 to -18)
		{ name = "Placeholder_SurgeryTable", room = "E_Surgery", x = 372, z = -29, sx = 12, sy = 3, sz = 6, look = FURNITURE },
		{ name = "Placeholder_SurgicalLights", room = "E_Surgery", x = 372, z = -29, y = 8, sx = 6, sy = 1, sz = 4, look = WALL },
		{ name = "Placeholder_SurgicalLog", room = "E_Surgery", x = 380, z = -35, y = 1, sx = 1, sy = 1.5, sz = 1, look = PUZZLE, tag = "TLS_Interactable", interactType = "Document" },
		{ name = "Placeholder_AnesthesiaMachine", room = "E_Surgery", x = 364, z = -25, sx = 3, sy = 4, sz = 2, look = PUZZLE, tag = "TLS_Interactable", interactType = "AnesthesiaMachine" },

		-- F_DeepArchive: Classified documents; security clearance puzzle (x=152-184, z=-92 to -66)
		-- Doorway to F_TapeStorage at z=-66 (south wall), keep clear zone z=-66 to -63
		{ name = "Placeholder_DeepArchiveShelves", room = "F_DeepArchive", x = 172, z = -82, sx = 22, sy = 10, sz = 3, look = FURNITURE },
		{ name = "Placeholder_SecurityTerminal", room = "F_DeepArchive", x = 176, z = -85, y = 1, sx = 4, sy = 3, sz = 2, look = PUZZLE, tag = "TLS_Interactable", interactType = "SecurityTerminal" },
		{ name = "Placeholder_ClassifiedDoc", room = "F_DeepArchive", x = 160, z = -85, y = 1, sx = 1, sy = 1.5, sz = 1, look = PUZZLE, tag = "TLS_Interactable", interactType = "Document" },

		-- F_ServerBackup: Offline server backup; data recovery (x=92-120, z=-92 to -52)
		{ name = "Placeholder_BackupServerRacks", room = "F_ServerBackup", x = 106, z = -72, sx = 10, sy = 9, sz = 12, look = FURNITURE },
		{ name = "Placeholder_DataRecoveryTerminal", room = "F_ServerBackup", x = 114, z = -78, y = 1, sx = 5, sy = 4, sz = 3, look = PUZZLE, tag = "TLS_Interactable", interactType = "DataRecoveryTerminal" },
		{ name = "Placeholder_BackupTape", room = "F_ServerBackup", x = 100, z = -78, y = 1, sx = 1, sy = 0.5, sz = 1, look = PUZZLE, tag = "TLS_Interactable", interactType = "Document" },

		-- G_FuelStorage: Diesel fuel tanks; fuel gauge puzzle (x=164-192, z=78 to 100)
		{ name = "Placeholder_FuelTanks", room = "G_FuelStorage", x = 178, z = 89, sx = 16, sy = 10, sz = 8, look = WALL },
		{ name = "Placeholder_FuelGauge", room = "G_FuelStorage", x = 167, z = 89, y = 2, sx = 3, sy = 4, sz = 2, look = PUZZLE, tag = "TLS_Interactable", interactType = "FuelGauge" },
		{ name = "Placeholder_FuelValve", room = "G_FuelStorage", x = 190, z = 89, y = 2, sx = 2, sy = 3, sz = 2, look = PUZZLE, tag = "TLS_Interactable", interactType = "FuelValve" },

		-- G_TransformerRoom: High-voltage transformers; breaker puzzle (x=76-124, z=86 to 100)
		-- Doorway to G_GeneratorHall at z=86 (north wall), keep clear zone z=86 to 89
		{ name = "Placeholder_Transformers", room = "G_TransformerRoom", x = 100, z = 95, sx = 28, sy = 8, sz = 6, look = WALL },
		{ name = "Placeholder_TransformerBreaker", room = "G_TransformerRoom", x = 110, z = 98.6, y = 3, sx = 3, sy = 4, sz = 0.6, look = PUZZLE, tag = "TLS_BreakerPanel", panelId = 4 },
		{ name = "Placeholder_HighVoltageWarning", room = "G_TransformerRoom", x = 82, z = 93, y = 2, sx = 4, sy = 3, sz = 2, look = PUZZLE, tag = "TLS_Interactable", interactType = "Document" },

		-- H_ContainmentCells: Multiple isolation cells; prisoner logs (x=24-40, z=140 to 180)
		-- Doorway from H_Checkpoint at z=140 (south wall), x=28-36. Keep center corridor clear.
		-- Cells along east and west walls, central corridor open
		-- Cells only 5 studs tall (below head height) so corridor stays passable
		-- z=162, sz=16 so collision expansion (radius 0.9) doesn't block corridor at z=150-153
		-- Terminals moved to sides (x=29, x=35) to keep center corridor (x=30-34) clear
		{ name = "Placeholder_ContainmentCells_W", room = "H_ContainmentCells", x = 27, z = 162, sx = 4, sy = 5, sz = 16, look = WALL },
		{ name = "Placeholder_ContainmentCells_E", room = "H_ContainmentCells", x = 37, z = 162, sx = 4, sy = 5, sz = 16, look = WALL },
		{ name = "Placeholder_CellLogTerminal", room = "H_ContainmentCells", x = 29, z = 152, y = 1, sx = 2, sy = 3, sz = 2, look = PUZZLE, tag = "TLS_Interactable", interactType = "CellLogTerminal" },
		{ name = "Placeholder_PrisonerLog", room = "H_ContainmentCells", x = 26, z = 145, y = 1, sx = 1, sy = 1.5, sz = 1, look = PUZZLE, tag = "TLS_Interactable", interactType = "Document" },
		{ name = "Placeholder_ContainmentOverride", room = "H_ContainmentCells", x = 35, z = 148, y = 1, sx = 2, sy = 3, sz = 1.5, look = PUZZLE, tag = "TLS_Interactable", interactType = "ContainmentOverride" },

		-- H_ResearchLab: Signal research; final lore documents (x=132-180, z=104 to 156)
		-- Doorway to H_SignalSource at x=132 (west wall), keep clear zone x=132 to 135
		{ name = "Placeholder_ResearchBenches", room = "H_ResearchLab", x = 156, z = 130, sx = 24, sy = 3.5, sz = 5, look = FURNITURE },
		{ name = "Placeholder_SignalAnalyzer", room = "H_ResearchLab", x = 156, z = 136, y = 1, sx = 6, sy = 4, sz = 4, look = PUZZLE, tag = "TLS_Interactable", interactType = "SignalAnalyzer" },
		{ name = "Placeholder_FinalLog", room = "H_ResearchLab", x = 170, z = 124, y = 1, sx = 1, sy = 1.5, sz = 1, look = PUZZLE, tag = "TLS_Interactable", interactType = "Document" },
		{ name = "Placeholder_ResearchTerminal", room = "H_ResearchLab", x = 172, z = 118, y = 1, sx = 5, sy = 4, sz = 3, look = PUZZLE, tag = "TLS_Interactable", interactType = "ResearchTerminal" },
	},
	-- stylua: ignore end

	-- Invisible points used by gameplay code (see the world contract in the GDD).
	markers = {
		{
			name = "Spawn_Start",
			room = "A_Elevator",
			x = 8,
			z = 10,
			tag = "TLS_Spawn",
			checkpoint = "Start",
		},
		{ name = "CopyVantage_Lobby", room = "A_Lobby", x = 48, z = -6, tag = "TLS_CopyVantage" },
		{
			name = "CopyVantage_MainCorridorEast",
			room = "B_MainCorridor",
			x = 192,
			z = 10,
			tag = "TLS_CopyVantage",
		},
		{
			name = "CopyVantage_Junction",
			room = "B_Junction",
			x = 220,
			z = 18,
			tag = "TLS_CopyVantage",
		},
		{
			name = "CopyVantage_NorthCorridor",
			room = "B_NorthCorridor",
			x = 210,
			z = -46,
			tag = "TLS_CopyVantage",
		},
		{
			name = "CopyVantage_SouthCorridor",
			room = "B_SouthCorridor",
			x = 210,
			z = 58,
			tag = "TLS_CopyVantage",
		},
		{
			name = "CopyVantage_MainLab",
			room = "C_MainLab",
			x = 272,
			z = -48,
			tag = "TLS_CopyVantage",
		},
		{
			name = "CopyVantage_CommCenter",
			room = "D_CommCenter",
			x = 276,
			z = 96,
			tag = "TLS_CopyVantage",
		},
		-- ---- Expansion (layout v4) ----
		{
			name = "CopyVantage_MedCorridor",
			room = "E_MedCorridor",
			x = 280,
			z = 10,
			tag = "TLS_CopyVantage",
		},
		{
			name = "CopyVantage_Quarantine",
			room = "E_QuarantineCorridor",
			x = 320,
			z = 10,
			tag = "TLS_CopyVantage",
		},
		{
			name = "CopyVantage_ArchiveCorridor",
			room = "F_ArchiveCorridor",
			x = 124,
			z = -35,
			tag = "TLS_CopyVantage",
		},
		{
			name = "CopyVantage_ServiceCorridor",
			room = "G_ServiceCorridor",
			x = 80,
			z = 45,
			tag = "TLS_CopyVantage",
		},
		{
			name = "CopyVantage_GeneratorHall",
			room = "G_GeneratorHall",
			x = 120,
			z = 82,
			tag = "TLS_CopyVantage",
		},
		{
			name = "CopyVantage_CargoCorridor",
			room = "H_CargoCorridor",
			x = 32,
			z = 116,
			tag = "TLS_CopyVantage",
		},
		{
			name = "CopyVantage_SignalSource",
			room = "H_SignalSource",
			x = 128,
			z = 152,
			tag = "TLS_CopyVantage",
		},
		-- ---- Expansion (layout v5) ----
		{
			name = "CopyVantage_Morgue",
			room = "E_Morgue",
			x = 372,
			z = 18,
			tag = "TLS_CopyVantage",
		},
		{
			name = "CopyVantage_Pharmacy",
			room = "E_Pharmacy",
			x = 372,
			z = -10,
			tag = "TLS_CopyVantage",
		},
		{
			name = "CopyVantage_Surgery",
			room = "E_Surgery",
			x = 372,
			z = -22,
			tag = "TLS_CopyVantage",
		},
		{
			name = "CopyVantage_DeepArchive",
			room = "F_DeepArchive",
			x = 168,
			z = -85,
			tag = "TLS_CopyVantage",
		},
		{
			name = "CopyVantage_ServerBackup",
			room = "F_ServerBackup",
			x = 106,
			z = -64,
			tag = "TLS_CopyVantage",
		},
		{
			name = "CopyVantage_FuelStorage",
			room = "G_FuelStorage",
			x = 176,
			z = 82,
			tag = "TLS_CopyVantage",
		},
		{
			name = "CopyVantage_TransformerRoom",
			room = "G_TransformerRoom",
			x = 100,
			z = 89,
			tag = "TLS_CopyVantage",
		},
		{
			name = "CopyVantage_ContainmentCells",
			room = "H_ContainmentCells",
			x = 32,
			z = 145,
			tag = "TLS_CopyVantage",
		},
		{
			name = "CopyVantage_ResearchLab",
			room = "H_ResearchLab",
			x = 162,
			z = 124,
			tag = "TLS_CopyVantage",
		},
	},

	-- What each room is for: shown by the developer overlay and in docs/ROOM_DIRECTORY.md.
	purposes = {
		A_Elevator = "Arrival point and exit. Spawn.",
		A_Lobby = "Reception hall; first document; hub of the entrance.",
		A_SecurityBooth = "Security desk; breaker 1; start-up memo.",
		A_Checkpoint = "Bulkhead between the entrance and the facility.",
		A_Lockers = "Staff lockers; battery pack.",
		A_AdminOffice = "Administration; director's paperwork and personnel decisions.",
		A_AccessControl = "Restricted gate from the lobby to the freight wing.",
		B_MainCorridor = "The spine of the station; main landmark; first sighting.",
		B_Office101 = "Research office; Dr. Hale's note.",
		B_Storage102 = "General storage.",
		B_MonitorRoom = "Camera monitors; the radio receiver.",
		B_Records104 = "Day-to-day research records.",
		B_PowerRoom = "Emergency power: breaker 2 and the main lever.",
		B_Maintenance = "Maintenance shop; breaker 3; battery pack.",
		B_BreakRoom = "Staff break room; abandoned personal belongings.",
		B_Infirmary = "First-aid room on the main corridor.",
		B_Junction = "Crossing hall: north to the lab, south to comms, east to medical.",
		B_NorthCorridor = "Route to the laboratory and the archives.",
		B_SouthCorridor = "Route to the communication center.",
		B_ServiceTunnel = "Shortcut loop behind the north rooms, opens with power.",
		C_Airlock = "Decontamination lock into the laboratory.",
		C_MainLab = "Main laboratory.",
		C_SignalChamber = "Shielded chamber where the signal was received.",
		C_Archive = "Laboratory tape archive.",
		C_Observation = "Observation room over the laboratory.",
		C_ColdStorage = "Sample cold storage.",
		C_SignalAnalysis = "Signal analysis; frequency clues.",
		C_Containment = "Isolated containment room behind the signal chamber.",
		D_OperatorOffice = "Radio operator's office; battery pack.",
		D_Antechamber = "Security-code door into the communication center.",
		D_CommCenter = "Main communication room; central computer.",
		D_ServerRoom = "Signal recording servers.",
		D_RadioMast = "Base of the antenna mast.",
		D_RadioControl = "Radio control room; frequency calibration.",
		E_MedCorridor = "Medical wing corridor.",
		E_MedReception = "Medical reception; staff examination logs.",
		E_Examination = "Examination room for staff exposed to the signal.",
		E_QuarantineCorridor = "Sealed quarantine corridor.",
		E_PatientRoom = "Patient room under observation.",
		E_IsolationChamber = "Isolation chamber at the end of quarantine.",
		F_ArchiveCorridor = "Archive wing corridor.",
		F_DocumentArchive = "Paper archive.",
		F_TapeStorage = "Audio tape storage; recordings.",
		F_PersonnelRecords = "Personnel files.",
		F_RestrictedArchive = "Restricted archive behind a code lock.",
		G_ServiceCorridor = "Service corridor of the power wing; shortcut to the south corridor.",
		G_GeneratorHall = "Main generator hall.",
		G_ElectricalControl = "Electrical control room; subsystem switchgear.",
		G_Ventilation = "Ventilation plant.",
		G_PipeTunnel = "Pipe tunnel to the freight wing.",
		H_CargoCorridor = "Cargo corridor of the freight wing.",
		H_FreightElevator = "Freight elevator; final extraction route.",
		H_Checkpoint = "Restricted-access checkpoint before containment.",
		H_ObservationChamber = "Observation chamber facing the signal source.",
		H_SignalSource = "The signal source.",
		-- ---- Expansion (layout v5) ----
		E_Morgue = "Body storage; autopsy records.",
		E_Pharmacy = "Medication dispensary; battery, medkits.",
		E_Surgery = "Operating theater; surgical log puzzle.",
		F_DeepArchive = "Classified documents; security clearance puzzle.",
		F_ServerBackup = "Offline server backup; data recovery.",
		G_FuelStorage = "Diesel fuel tanks; fuel gauge puzzle.",
		G_TransformerRoom = "High-voltage transformers; breaker puzzle.",
		H_ContainmentCells = "Multiple isolation cells; prisoner logs.",
		H_ResearchLab = "Signal research; final lore documents.",
	},
}

-- Expansion room specifications are first collected on a temporary authoring grid; the
-- department reflow below replaces those coordinates with connected A-H branches.
local expansionRows = {
	{
		area = "I",
		theme = "industrial",
		style = "grating",
		rooms = {
			{
				name = "I_BulkheadService",
				purpose = "A reinforced service vestibule with a manually operated bulkhead drive.",
				height = 12,
			},
			{
				name = "I_PumpGallery",
				purpose = "A straight service gallery linking the freight-side machinery rooms.",
				height = 14,
			},
			{
				name = "I_CoolingPlant",
				purpose = "Cooling plant with paired heat exchangers and a local pressure panel.",
				height = 16,
			},
			{
				name = "I_HeatExchanger",
				purpose = "A scarred heat-exchange bay with insulated pipe runs.",
				height = 14,
				emergency = true,
			},
			{
				name = "I_CableVault",
				purpose = "Cable vault where bundled power lines descend into the lower station.",
				height = 12,
			},
			{
				name = "I_WaterTreatment",
				purpose = "Water treatment room with a settling tank and residue filters.",
				height = 14,
			},
			{
				name = "I_SumpRoom",
				purpose = "Low sump chamber with a service pump and a shallow drainage channel.",
				height = 12,
				emergency = true,
			},
			{
				name = "I_ConduitShaft",
				purpose = "Vertical conduit transfer bay linking electrical and ventilation runs.",
				height = 20,
			},
			{
				name = "I_RelayWorkshop",
				purpose = "A maintenance bench for relay assemblies and field repairs.",
				height = 12,
			},
			{
				name = "I_CompressorBay",
				purpose = "Compressed-air machinery bay with a wall-mounted distribution manifold.",
				height = 16,
			},
			{
				name = "I_FilterRoom",
				purpose = "Dust and chemical filter room with oversized removable cartridges.",
				height = 12,
			},
			{
				name = "I_SteamControl",
				purpose = "A steam control station with pressure gauges and manual valves.",
				height = 14,
				emergency = true,
			},
			{
				name = "I_ValveHall",
				purpose = "Valve hall separating coolant, waste water and fire-suppression lines.",
				height = 18,
			},
			{
				name = "I_TransitJunction",
				purpose = "A broad junction between the cargo pipe tunnel and the generator hall.",
				height = 16,
			},
			{
				name = "I_GratingCatwalk",
				purpose = "A grated transfer bay above a deep drainage trench.",
				height = 20,
				emergency = true,
			},
		},
	},
	{
		area = "J",
		theme = "residential",
		style = "default",
		rooms = {
			{
				name = "J_DormitoryEast",
				purpose = "An east dormitory with bolted bunks and abandoned staff effects.",
				height = 12,
			},
			{
				name = "J_DormitoryWest",
				purpose = "A second dormitory with a different bunk arrangement and damaged lockers.",
				height = 12,
			},
			{
				name = "J_KitchenColdStore",
				purpose = "Food cold store serving the staff kitchen before the evacuation.",
				height = 14,
				emergency = true,
			},
			{
				name = "J_MessHall",
				purpose = "Staff mess hall with overturned tables and a serving counter.",
				height = 16,
			},
			{
				name = "J_ShowerBlock",
				purpose = "Communal washroom with cracked tile and stalled water pipes.",
				height = 12,
			},
			{
				name = "J_LaundryRoom",
				purpose = "Laundry room with industrial washers and linen racks.",
				height = 14,
			},
			{
				name = "J_StaffLounge",
				purpose = "A quiet lounge with an old sofa, table and dead wall display.",
				height = 12,
			},
			{
				name = "J_QuartersAlpha",
				purpose = "Compact quarters assigned to the first research shift.",
				height = 12,
			},
			{
				name = "J_QuartersBeta",
				purpose = "Compact quarters assigned to the overnight engineering shift.",
				height = 12,
			},
			{
				name = "J_CommonRoom",
				purpose = "A shared common room with personal effects left in place.",
				height = 14,
			},
			{
				name = "J_StorageCloset",
				purpose = "Household supply closet with empty shelves and a collapsed cart.",
				height = 10,
			},
			{
				name = "J_QuietRoom",
				purpose = "A small quiet room intended for staff after long isolation shifts.",
				height = 12,
			},
			{
				name = "J_BunkHall",
				purpose = "The staff housing spine, with sleeping rooms branching from both sides.",
				height = 16,
			},
			{
				name = "J_Housekeeping",
				purpose = "Housekeeping store with a utility sink and sealed cleaning drums.",
				height = 12,
				emergency = true,
			},
			{
				name = "J_DutyOfficerRoom",
				purpose = "Duty officer's room with a desk facing the residential corridor.",
				height = 14,
			},
		},
	},
	{
		area = "K",
		theme = "medical",
		style = "tiles",
		rooms = {
			{
				name = "K_Triage",
				purpose = "Triage bay where exposed staff were sorted by symptom severity.",
				height = 14,
			},
			{
				name = "K_ImagingSuite",
				purpose = "Imaging suite with a shielded diagnostic gantry.",
				height = 16,
			},
			{
				name = "K_XRayControl",
				purpose = "Lead-lined control booth overlooking the imaging suite.",
				height = 12,
			},
			{
				name = "K_BloodLab",
				purpose = "Blood analysis laboratory with a refrigerated sample station.",
				height = 12,
				emergency = true,
			},
			{
				name = "K_SterileSupply",
				purpose = "Sterile supply room with sealed cabinets and wrapped instrument trays.",
				height = 12,
			},
			{
				name = "K_RehabRoom",
				purpose = "A rehabilitation room with support rails and a damaged exercise cycle.",
				height = 14,
			},
			{
				name = "K_DentalBay",
				purpose = "Dental treatment bay abandoned mid-procedure.",
				height = 12,
			},
			{
				name = "K_RecoveryWard",
				purpose = "Recovery ward with two beds divided by privacy screens.",
				height = 16,
			},
			{
				name = "K_InfectionControl",
				purpose = "The clean-side medical corridor and contamination-control checkpoint.",
				height = 12,
				emergency = true,
			},
			{
				name = "K_CleanRoom",
				purpose = "A small clean room for preparing sealed medical equipment.",
				height = 14,
			},
			{
				name = "K_MedRecords",
				purpose = "Medical records station holding treatment histories and exposure charts.",
				height = 12,
			},
			{
				name = "K_TreatmentBay",
				purpose = "General treatment bay with a trolley, monitor and instrument stand.",
				height = 14,
			},
			{
				name = "K_DeconRoom",
				purpose = "Decontamination room with floor drains and a disabled wash cycle.",
				height = 14,
				emergency = true,
			},
			{
				name = "K_ObservationWard",
				purpose = "Observation ward with one-way viewing panels facing patient spaces.",
				height = 16,
			},
			{
				name = "K_AutoclaveRoom",
				purpose = "Instrument sterilization room with a heavy pressure vessel.",
				height = 14,
			},
		},
	},
	{
		area = "L",
		theme = "research",
		style = "lab",
		rooms = {
			{
				name = "L_Cryogenics",
				purpose = "Cryogenic plant used to preserve signal-sensitive specimens.",
				height = 18,
			},
			{
				name = "L_CognitiveTest",
				purpose = "A test chamber designed to measure perception under signal exposure.",
				height = 14,
				emergency = true,
			},
			{
				name = "L_AnimalLab",
				purpose = "A restricted animal study room with empty observation cages.",
				height = 14,
			},
			{
				name = "L_SignalArray",
				purpose = "A calibration bay for directional signal receiver arrays.",
				height = 18,
			},
			{
				name = "L_FaradayCage",
				purpose = "Shielded Faraday enclosure used to isolate test equipment.",
				height = 16,
			},
			{
				name = "L_PrototypeChamber",
				purpose = "Prototype workshop for a failed signal amplification device.",
				height = 16,
				emergency = true,
			},
			{
				name = "L_ObservationVault",
				purpose = "Sealed observation vault with a narrow reinforced viewing slit.",
				height = 14,
			},
			{
				name = "L_AnomalyLab",
				purpose = "Anomaly lab where recorded readings stopped matching instruments.",
				height = 18,
			},
			{
				name = "L_ResonanceRoom",
				purpose = "Resonance test room with suspended acoustic measurement panels.",
				height = 16,
			},
			{
				name = "L_ContainmentAnnex",
				purpose = "Secondary containment annex for unstable experimental equipment.",
				height = 16,
				emergency = true,
			},
			{
				name = "L_ExperimentControl",
				purpose = "Control room for the deep research experiment sequence.",
				height = 14,
			},
			{
				name = "L_SpecimenArchive",
				purpose = "Cold specimen archive with numbered sample cabinets.",
				height = 14,
			},
			{
				name = "L_TestChamber",
				purpose = "A modular test chamber with adjustable observation positions.",
				height = 20,
			},
			{
				name = "L_ResearchSilo",
				purpose = "A long shielded research gallery extending north from the deep archive.",
				height = 22,
				emergency = true,
			},
			{
				name = "L_FieldLab",
				purpose = "A field lab for comparing raw sensor recordings with station data.",
				height = 16,
			},
		},
	},
	{
		area = "M",
		theme = "ruined",
		style = "default",
		rooms = {
			{
				name = "M_FloodedPassage",
				purpose = "A shallow flooded passage marked by waterline stains and debris.",
				height = 12,
				emergency = true,
			},
			{
				name = "M_SubsidenceHall",
				purpose = "A settling hall with cracked supports and a dropped ceiling line.",
				height = 16,
			},
			{
				name = "M_RedSector",
				purpose = "A sealed emergency sector lit only by its remaining warning circuit.",
				height = 14,
				emergency = true,
			},
			{
				name = "M_RubbleTunnel",
				purpose = "A partially collapsed service tunnel with a clear path through rubble.",
				height = 12,
			},
			{
				name = "M_EmergencyShelter",
				purpose = "A temporary shelter assembled during the first containment failure.",
				height = 14,
			},
			{
				name = "M_ServiceCollapse",
				purpose = "A damaged maintenance bay with fallen panels along one wall.",
				height = 16,
				emergency = true,
			},
			{
				name = "M_QuarantineOverflow",
				purpose = "Overflow quarantine space hastily divided by portable barriers.",
				height = 14,
			},
			{
				name = "M_LowWaterPump",
				purpose = "A low pump room draining the station's lowest damaged sector.",
				height = 12,
				emergency = true,
			},
			{
				name = "M_BreachCorridor",
				purpose = "A reinforced corridor with a patched breach in its outer shell.",
				height = 14,
			},
			{
				name = "M_ShelterStore",
				purpose = "Emergency stores stripped of most food and medical supplies.",
				height = 12,
			},
			{
				name = "M_AbandonedDorm",
				purpose = "A dormitory abandoned before its occupants could collect their belongings.",
				height = 14,
				emergency = true,
			},
			{
				name = "M_SealedStairwell",
				purpose = "A stairwell sealed after structural movement below the landing.",
				height = 20,
			},
			{
				name = "M_SpillResponse",
				purpose = "A response station for containing chemical and coolant spills.",
				height = 14,
				emergency = true,
			},
			{
				name = "M_DamagedCrossing",
				purpose = "A damaged crossing with exposed supports and alternate routes around debris.",
				height = 18,
			},
			{
				name = "M_RubbleBay",
				purpose = "A quiet rubble bay where the emergency lights still hold steady.",
				height = 16,
			},
		},
	},
	{
		area = "N",
		theme = "signal",
		style = "metal",
		rooms = {
			{
				name = "N_SignalDescent",
				purpose = "The main signal transfer corridor leading east from the original source lab.",
				height = 18,
				emergency = true,
			},
			{
				name = "N_DeepCore",
				purpose = "A deep equipment core built around the earliest recorded signal source.",
				height = 24,
			},
			{
				name = "N_ResonanceCore",
				purpose = "A resonant chamber where the signal pattern repeats without a transmitter.",
				height = 22,
				emergency = true,
			},
			{
				name = "N_ObservationRing",
				purpose = "A ring-shaped observation bay facing the sealed core chamber.",
				height = 20,
			},
			{
				name = "N_ColdVault",
				purpose = "A cold vault holding the station's first physical signal recordings.",
				height = 16,
			},
			{
				name = "N_ExperimentPit",
				purpose = "A sunken experiment bay with a safe perimeter path around the pit.",
				height = 24,
				emergency = true,
			},
			{
				name = "N_CentralArray",
				purpose = "The central array that distributed the signal through the facility.",
				height = 24,
			},
			{
				name = "N_SignalLocus",
				purpose = "The strongest measured point of the signal, with no known power feed.",
				height = 22,
				emergency = true,
			},
			{
				name = "N_LastControl",
				purpose = "The final manual control station for the core containment system.",
				height = 16,
			},
			{
				name = "N_ContainmentLock",
				purpose = "A reinforced containment lock protecting the evacuation route.",
				height = 18,
				emergency = true,
			},
			{
				name = "N_FinalAirlock",
				purpose = "The terminal airlock leading to the lower lift shaft.",
				height = 18,
			},
		},
	},
}

local originalConnectionCount = #Layout.connections
local COLUMN_WIDTHS = { 20, 28, 22, 36, 18, 30, 24, 40, 20, 26, 34, 18, 28, 22, 32 }
local ROW_DEPTHS = { 18, 26, 34, 20, 30, 24 }
local GRID_COLUMNS = #COLUMN_WIDTHS
local GRID_ORIGIN_X = 180
local GRID_ORIGIN_Z = 132
local columnStarts = {}
local rowStarts = {}
local cursor = 0
for column, width in COLUMN_WIDTHS do
	columnStarts[column] = cursor
	cursor += width
end
cursor = 0
for row, depth in ROW_DEPTHS do
	rowStarts[row] = cursor
	cursor += depth
end

local roomByCell: { [string]: any } = {}
local generatedRoomCount = 0
for rowIndex, zone in expansionRows do
	for slot, spec in zone.rooms do
		generatedRoomCount += 1
		local columnIndex = if rowIndex % 2 == 1 then slot else GRID_COLUMNS - slot + 1
		local x0 = GRID_ORIGIN_X + columnStarts[columnIndex]
		local z0 = GRID_ORIGIN_Z + rowStarts[rowIndex]
		local room = {
			name = spec.name,
			area = zone.area,
			x0 = x0,
			x1 = x0 + COLUMN_WIDTHS[columnIndex],
			z0 = z0,
			z1 = z0 + ROW_DEPTHS[rowIndex],
			height = spec.height,
			style = zone.style,
			emergency = spec.emergency == true,
			roomNumber = 64 + generatedRoomCount,
			theme = zone.theme,
			variation = (generatedRoomCount - 1) % 4,
		}
		table.insert(Layout.rooms, room)
		Layout.purposes[room.name] = spec.purpose
		roomByCell[`{rowIndex}:{columnIndex}`] = room

		local function connect(a: any, b: any)
			local at: number
			if a.x1 == b.x0 or b.x1 == a.x0 then
				at = (math.max(a.z0, b.z0) + math.min(a.z1, b.z1)) / 2
			else
				at = (math.max(a.x0, b.x0) + math.min(a.x1, b.x1)) / 2
			end
			table.insert(
				Layout.connections,
				{ a = a.name, b = b.name, at = at, width = 6, door = false }
			)
		end

		if generatedRoomCount == 1 then
			connect(Layout.rooms[64], room)
		end
	end
end

-- Open every shared grid edge to provide alternate, legible routes and avoid doubled walls.
for rowIndex, zone in expansionRows do
	for slot, _spec in zone.rooms do
		local columnIndex = if rowIndex % 2 == 1 then slot else GRID_COLUMNS - slot + 1
		local room = roomByCell[`{rowIndex}:{columnIndex}`]
		local right = roomByCell[`{rowIndex}:{columnIndex + 1}`]
		local below = roomByCell[`{rowIndex + 1}:{columnIndex}`]
		local function connect(a: any, b: any)
			local at: number
			if a.x1 == b.x0 or b.x1 == a.x0 then
				at = (math.max(a.z0, b.z0) + math.min(a.z1, b.z1)) / 2
			else
				at = (math.max(a.x0, b.x0) + math.min(a.x1, b.x1)) / 2
			end
			table.insert(
				Layout.connections,
				{ a = a.name, b = b.name, at = at, width = 6, door = false }
			)
		end
		if right then
			local a, b = room, right
			if a.x0 > b.x0 then
				a, b = b, a
			end
			connect(a, b)
		end
		if below then
			connect(room, below)
		end
	end
end

-- Reflow the 86 added rooms into existing A-H departments. The old v6 grid is discarded.
-- Layout v8 also widens the original spine and adjusts its eight attached bay footprints;
-- authored mission connections remain unchanged.
local placements: { [string]: any } = {}
local expansionConnections: { { a: string, b: string, width: number? } } = {}
local placementCount = 0

local function place(
	name: string,
	area: string,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	layoutRole: string?
)
	assert(placements[name] == nil, "duplicate expansion placement: " .. name)
	placements[name] = { area = area, x0 = x0, x1 = x1, z0 = z0, z1 = z1, layoutRole = layoutRole }
	placementCount += 1
end

local function connect(a: string, b: string, width: number?)
	table.insert(expansionConnections, { a = a, b = b, width = width or 8 })
end

-- A. Staff housing: a straight hall with sleeping, dining and wash rooms on both sides.
place("J_BunkHall", "A", -224, 0, 4, 16, "corridor")
local housingNorth = {
	"J_DormitoryEast",
	"J_DormitoryWest",
	"J_KitchenColdStore",
	"J_MessHall",
	"J_ShowerBlock",
	"J_LaundryRoom",
	"J_StaffLounge",
}
local housingNorthWidths = { 26, 30, 34, 28, 32, 36, 38 }
local housingCursor = -224
for index, name in housingNorth do
	local width = housingNorthWidths[index]
	place(name, "A", housingCursor, housingCursor + width, -20, 4)
	connect("J_BunkHall", name)
	housingCursor += width
end

local housingSouth = {
	"J_QuartersAlpha",
	"J_QuartersBeta",
	"J_CommonRoom",
	"J_StorageCloset",
	"J_QuietRoom",
	"J_Housekeeping",
	"J_DutyOfficerRoom",
}
local housingSouthWidths = { 30, 30, 30, 32, 32, 34, 36 }
housingCursor = -224
for index, name in housingSouth do
	local width = housingSouthWidths[index]
	place(name, "A", housingCursor, housingCursor + width, 16, 40)
	connect("J_BunkHall", name)
	housingCursor += width
end
connect("A_Elevator", "J_BunkHall")

-- B/C. Add a broad transfer hall and small north/south service rooms. The v8 main spine is
-- 16 studs wide, with its adjoining rooms shortened by two studs along their shared edge.
place("M_DamagedCrossing", "E", 284, 324, 16, 44, "hub")
connect("E_QuarantineCorridor", "M_DamagedCrossing")
connect("M_DamagedCrossing", "M_QuarantineOverflow", 4)
place("I_ConduitShaft", "B", 216, 224, -20, -2, "passage")
connect("B_NorthCorridor", "I_ConduitShaft")
connect("I_ConduitShaft", "C_Observation", 4)
place("I_RelayWorkshop", "B", 196, 204, 50, 62, "service")
connect("B_SouthCorridor", "I_RelayWorkshop", 4)
connect("I_RelayWorkshop", "D_Antechamber", 4)
connect("G_ServiceCorridor", "I_RelayWorkshop", 4)
connect("G_Ventilation", "I_RelayWorkshop", 4)

-- C/F. Deep research branches north from the archive as a straight gallery with room bays.
place("L_ResearchSilo", "C", 152, 184, -232, -92, "corridor")
connect("F_DeepArchive", "L_ResearchSilo")
local researchWest = {
	"L_Cryogenics",
	"L_CognitiveTest",
	"L_AnimalLab",
	"L_SignalArray",
	"L_FaradayCage",
	"L_PrototypeChamber",
	"L_ObservationVault",
}
local researchWestWidths = { 24, 28, 32, 20, 30, 26, 32 }
local researchEast = {
	"L_AnomalyLab",
	"L_ResonanceRoom",
	"L_ContainmentAnnex",
	"L_ExperimentControl",
	"L_SpecimenArchive",
	"L_TestChamber",
	"L_FieldLab",
}
local researchEastWidths = { 28, 32, 24, 30, 22, 32, 26 }
for index = 1, 7 do
	local z0 = -232 + (index - 1) * 20
	local z1 = z0 + 20
	local westName = researchWest[index]
	local westWidth = researchWestWidths[index]
	local westArea = if westName == "L_ObservationVault" then "F" else "C"
	place(westName, westArea, 152 - westWidth, 152, z0, z1)
	connect("L_ResearchSilo", westName)
	local eastName = researchEast[index]
	local eastWidth = researchEastWidths[index]
	local eastArea = if eastName == "L_SpecimenArchive" then "F" else "C"
	place(eastName, eastArea, 184, 184 + eastWidth, z0, z1)
	connect("L_ResearchSilo", eastName)
end

-- E. Medical wing: a wide corridor grows east from the morgue, with treatment rooms on both sides.
place("K_InfectionControl", "E", 392, 560, 4, 16, "corridor")
connect("E_Morgue", "K_InfectionControl")
local medicalNorth = {
	"K_ImagingSuite",
	"K_XRayControl",
	"K_BloodLab",
	"K_SterileSupply",
	"K_DentalBay",
	"K_RecoveryWard",
	"K_MedRecords",
}
local medicalSouth = {
	"K_Triage",
	"K_RehabRoom",
	"K_CleanRoom",
	"K_TreatmentBay",
	"K_DeconRoom",
	"K_ObservationWard",
	"K_AutoclaveRoom",
}
local medicalDepths = { 20, 24, 28, 22, 26, 30, 24 }
for index = 1, 7 do
	local x0 = 392 + (index - 1) * 24
	local x1 = x0 + 24
	local depth = medicalDepths[index]
	local northName = medicalNorth[index]
	place(northName, "E", x0, x1, 4 - depth, 4)
	connect("K_InfectionControl", northName)
	local southName = medicalSouth[index]
	place(southName, "E", x0, x1, 16, 16 + depth)
	connect("K_InfectionControl", southName)
end
place("M_QuarantineOverflow", "E", 324, 352, 24, 52)
place("M_SpillResponse", "E", 352, 392, 24, 52)
connect("E_IsolationChamber", "M_QuarantineOverflow")
connect("M_QuarantineOverflow", "M_SpillResponse")
connect("E_Morgue", "M_SpillResponse")

-- G/H. The cargo service wing is a single aisle with equipment bays along one side.
place("I_PumpGallery", "H", -24, -8, 44, 244, "corridor")
place("I_BulkheadService", "H", -8, 4, 44, 64, "airlock")
connect("I_PumpGallery", "I_BulkheadService")
connect("I_BulkheadService", "H_FreightElevator")
local cargoServiceRooms = {
	"I_CoolingPlant",
	"I_CableVault",
	"I_WaterTreatment",
	"I_SumpRoom",
	"I_CompressorBay",
	"I_FilterRoom",
	"I_SteamControl",
	"I_ValveHall",
	"I_GratingCatwalk",
}
local cargoServiceWidths = { 32, 28, 36, 30, 24, 34, 26, 32, 36 }
for index, name in cargoServiceRooms do
	local z0 = 64 + (index - 1) * 20
	local width = cargoServiceWidths[index]
	place(name, "H", -24 - width, -24, z0, z0 + 20)
	connect("I_PumpGallery", name)
end

-- Power/cargo junction: bridge the pipe tunnel, generator hall, cargo route and observation wing.
place("I_TransitJunction", "G", 40, 76, 68, 92, "hub")
connect("H_CargoCorridor", "I_TransitJunction")
connect("G_PipeTunnel", "I_TransitJunction")
connect("G_GeneratorHall", "I_TransitJunction")
place("I_HeatExchanger", "G", 40, 76, 92, 116)
connect("I_TransitJunction", "I_HeatExchanger")
connect("G_TransformerRoom", "I_HeatExchanger", 4)
connect("H_ObservationChamber", "I_HeatExchanger")

-- H. Damaged containment rooms follow the existing cells as a straight southbound branch.
place("M_BreachCorridor", "H", 24, 40, 180, 300, "corridor")
connect("H_ContainmentCells", "M_BreachCorridor")
local failureWest = {
	"M_FloodedPassage",
	"M_SubsidenceHall",
	"M_RubbleTunnel",
	"M_EmergencyShelter",
	"M_ServiceCollapse",
	"M_LowWaterPump",
}
local failureWestWidths = { 32, 28, 24, 30, 26, 32 }
local failureEast = {
	"M_RedSector",
	"M_ShelterStore",
	"M_AbandonedDorm",
	"M_SealedStairwell",
	"M_RubbleBay",
}
local failureEastWidths = { 26, 32, 28, 24, 30 }
for index, name in failureWest do
	local z0 = 180 + (index - 1) * 20
	local width = failureWestWidths[index]
	place(name, "H", 24 - width, 24, z0, z0 + 20)
	connect("M_BreachCorridor", name)
end
for index, name in failureEast do
	local z0 = 180 + (index - 1) * 20
	local width = failureEastWidths[index]
	place(name, "H", 40, 40 + width, z0, z0 + 20)
	connect("M_BreachCorridor", name)
end

-- H. Signal Core: a straight eastbound gallery with grouped rooms and a terminal airlock.
place("N_SignalDescent", "H", 180, 460, 128, 140, "corridor")
connect("H_ResearchLab", "N_SignalDescent")
local signalNorth = {
	{ name = "N_DeepCore", x0 = 192, x1 = 232 },
	{ name = "N_ObservationRing", x0 = 270, x1 = 310 },
	{ name = "N_ColdVault", x0 = 326, x1 = 366 },
	{ name = "N_CentralArray", x0 = 382, x1 = 422 },
}
for _, room in signalNorth do
	place(room.name, "H", room.x0, room.x1, 104, 128)
	connect("N_SignalDescent", room.name)
end
local signalSouth = {
	{ name = "N_ResonanceCore", x0 = 196, x1 = 236 },
	{ name = "N_ExperimentPit", x0 = 252, x1 = 292 },
	{ name = "N_SignalLocus", x0 = 308, x1 = 348 },
	{ name = "N_LastControl", x0 = 364, x1 = 404 },
	{ name = "N_ContainmentLock", x0 = 408, x1 = 448 },
}
for _, room in signalSouth do
	place(room.name, "H", room.x0, room.x1, 140, 168)
	connect("N_SignalDescent", room.name)
end
place("N_FinalAirlock", "H", 460, 492, 122, 146, "airlock")
connect("N_SignalDescent", "N_FinalAirlock")

assert(placementCount == 86, "expected 86 placements, got " .. tostring(placementCount))
for index = 65, #Layout.rooms do
	local room = Layout.rooms[index]
	local placement = placements[room.name]
	assert(placement ~= nil, "missing expansion placement: " .. room.name)
	room.area = placement.area
	room.x0 = placement.x0
	room.x1 = placement.x1
	room.z0 = placement.z0
	room.z1 = placement.z1
	room.layoutRole = placement.layoutRole
end

-- Remove the temporary v6 grid edges; keep every original connection intact.
for index = #Layout.connections, originalConnectionCount + 1, -1 do
	table.remove(Layout.connections, index)
end

local roomByName: { [string]: any } = {}
for _, room in Layout.rooms do
	roomByName[room.name] = room
end
for _, connection in expansionConnections do
	local a = roomByName[connection.a]
	local b = roomByName[connection.b]
	assert(a and b, "unknown expansion connection: " .. connection.a .. " <-> " .. connection.b)
	local at: number
	if a.x1 == b.x0 or b.x1 == a.x0 then
		local low = math.max(a.z0, b.z0)
		local high = math.min(a.z1, b.z1)
		assert(
			high > low,
			"rooms do not share an edge: " .. connection.a .. " <-> " .. connection.b
		)
		at = (low + high) / 2
	else
		local low = math.max(a.x0, b.x0)
		local high = math.min(a.x1, b.x1)
		assert(
			high > low,
			"rooms do not share an edge: " .. connection.a .. " <-> " .. connection.b
		)
		at = (low + high) / 2
	end
	table.insert(Layout.connections, {
		a = connection.a,
		b = connection.b,
		at = at,
		width = connection.width or 8,
		door = false,
	})
end

return Layout
