--!strict
-- The mission script. It starts the session, turns what happens in the world into
-- objective progress, raises THE COPY's escalation stage as objectives are completed, and
-- owns the objects that belong to the mission itself.
--
--   Objective                    Completed when                                  THE COPY becomes
--   EnterStation                 a player leaves the elevator room
--   ReadIncidentLog              read incident log in lobby
--   ReadStartupMemo              read memo in security booth
--   FindAdminRecords             read admin office document
--   UnlockAccessControl          use access terminal in access control
--   FindPowerControls            a player reaches the power room or a breaker
--   RestorePower                 the power puzzle is solved (4 breakers + lever)   Aware
--   CheckStorage102              interact with hidden cache in storage
--   ReadRecords104               read logbook in records room
--   CheckMonitorRoom             interact with monitor wall
--   CheckBreakRoom               interact with personal radio in break room
--   CheckInfirmary               interact with medkit in infirmary
--   RestoreSystems               the switchgear in Electrical Control is used      (radio wakes)
--   EnterLab                     player enters lab through airlock
--   InvestigateRadio             the transmission has been heard to the end        Hunting
--   ReadSignalAnalysis           read analysis console in signal analysis
--   TraceSignal                  the analysis console has traced the source        Hostile
--   CheckColdStorage             interact with frozen sample in cold storage
--   CheckObservation             interact with containment keypad in observation
--   AccessContainment            unlock containment via observation keypad
--   CheckOperatorOffice          read document in operator office
--   ReadRadioControl             use radio desk in radio control
--   ReachCommCenter              the central computer recalls the elevator         FinalPursuit
--   CheckServerRoom              use server terminal in server room
--   AlignAntenna                 align antenna on radio mast
--   EnterMedical                 player enters medical corridor
--   CheckMedReception            use check-in terminal in med reception
--   CheckExamination             use exam table in examination
--   EnterQuarantine              player enters quarantine corridor (needs power)
--   CheckPatientRoom             use patient monitor in patient room
--   CheckIsolationChamber        interact with isolation cell
--   CheckMorgue                  read autopsy report in morgue
--   AccessPharmacy               use dispensing terminal in pharmacy
--   CheckSurgery                 read surgical log in surgery
--   EnterArchives                player enters archive corridor
--   CheckDocumentArchive         read document in document archive
--   PlayTapes                    use tape player in tape storage
--   CheckPersonnelRecords        read file cabinet in personnel records
--   AccessRestrictedArchive      use archive terminal in restricted archive
--   AccessDeepArchive            use security terminal in deep archive
--   RecoverServerBackup          use data recovery terminal in server backup
--   CheckGeneratorHall           interact with main generator
--   CheckElectricalControl       use switchgear in electrical control
--   CheckVentilation             interact with fan housing in ventilation
--   CheckPipeTunnel              traverse pipe tunnel
--   CheckFuelStorage             use fuel gauge in fuel storage
--   EngageTransformerBreaker     engage breaker 4 in transformer room
--   EnterFreight                 player enters cargo corridor
--   CheckFreightElevator         interact with freight platform
--   CheckCheckpoint              pass checkpoint (needs power)
--   CheckObservationChamber      use observation window
--   ReachSignalSource            interact with signal core
--   CheckContainmentCells        use cell log terminal in containment cells
--   AccessResearchLab            use signal analyzer in research lab
--   Escape                       a player uses the recalled elevator
--
-- Milestones are remembered when they happen early or out of order, and an objective whose
-- object does not exist on the current map is skipped, so the mission can never get stuck.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Config.GameConfig)
local ObjectiveConfig = require(ReplicatedStorage.Config.ObjectiveConfig)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Logger = require(ReplicatedStorage.Shared.Logger)
local Transmissions = require(script.Parent.Parent.Data.Transmissions)
local NetService = require(script.Parent.Parent.Services.NetService)
local NoiseService = require(script.Parent.Parent.Services.NoiseService)
local ObjectiveService = require(script.Parent.Parent.Services.ObjectiveService)
local PlayerService = require(script.Parent.Parent.Services.PlayerService)
local SessionService = require(script.Parent.Parent.Services.SessionService)
local WorldService = require(script.Parent.Parent.Services.WorldService)
local CopyAI = require(script.Parent.CopyAI)
local HorrorDirector = require(script.Parent.HorrorDirector)
local InteractionSystem = require(script.Parent.InteractionSystem)
local DoorSystem = require(script.Parent.DoorSystem)
local PowerSystem = require(script.Parent.PowerSystem)
local RadioSystem = require(script.Parent.RadioSystem)
local SecurityPuzzle = require(script.Parent.SecurityPuzzle)
local WorldProps = require(script.Parent.WorldProps)
local AudioService = require(script.Parent.AudioService)
local DocumentSystem = require(script.Parent.DocumentSystem)
local LocalizationManager = require(ReplicatedStorage.Shared.LocalizationManager)

-- Reaching this room counts as finding the power controls.
local POWER_ROOM = "B_PowerRoom"
local SPAWN_TAG = "TLS_Spawn"
local RECALL_NOISE_RADIUS = 400
local COLOR_ONLINE = Color3.fromRGB(70, 170, 120)

-- Completing an objective raises THE COPY to this stage.
local STAGE_AFTER: { [string]: string } = {
	RestorePower = "Aware",
	InvestigateRadio = "Hunting",
	TraceSignal = "Hostile",
	ReachCommCenter = "FinalPursuit",
}
-- Objectives that need an object from the expanded map (layout v4/v5). On an older map the
-- object is missing and the objective is skipped.
local REQUIRED_PROP: { [string]: string } = {
	RestoreSystems = "Switchgear",
	TraceSignal = "AnalysisConsole",
	AccessDeepArchive = "SecurityTerminal",
	RecoverServerBackup = "DataRecoveryTerminal",
	AccessPharmacy = "DispensingTerminal",
	CheckSurgery = "AnesthesiaMachine",
	CheckFuelStorage = "FuelGauge",
	EngageTransformerBreaker = "TransformerBreaker",
	CheckContainmentCells = "CellLogTerminal",
	AccessResearchLab = "SignalAnalyzer",
}

local log = Logger.new("Slice")

local SliceDirector = {}

local startedAt = 0
local finishing = false
local tracing = false
-- Milestones that have happened, by objective id.
local reached: { [string]: boolean } = {}
local skipped: { [string]: boolean } = {}

local function notify(player: Player, key: string, kind: string, params: { [string]: string }?)
	NetService.fire("Notify", player, LocalizationManager.translate(key, params, player), kind)
end

local function notifyAll(key: string, kind: string, params: { [string]: string }?)
	for _, player in Players:GetPlayers() do
		notify(player, key, kind, params)
	end
end

-- Completes the current objective for as long as its milestone has been reached.
local function reconcile()
	if not SessionService.isPlaying() then
		return
	end
	local current = ObjectiveService.currentId()
	while current and (reached[current] or skipped[current]) do
		ObjectiveService.complete(current)
		current = ObjectiveService.currentId()
	end
end

-- Records a milestone. Prerequisites are enforced by the ObjectiveConfig order and reconcile().
local function reach(id: string)
	reached[id] = true
	reconcile()
end

-- The rooms players start in; standing in any other room means they have entered.
local function startRooms(): { [string]: boolean }
	local rooms: { [string]: boolean } = {}
	for _, marker in WorldService.getTagged(SPAWN_TAG) do
		local room = WorldService.zoneAt(marker.Position)
		if room then
			rooms[room] = true
		end
	end
	return rooms
end

-- Checks the milestones that depend on where players are.
local function evaluateZones()
	if not SessionService.isPlaying() then
		return
	end
	local start = startRooms()
	for _, player in Players:GetPlayers() do
		local room = WorldService.getPlayerZone(player)
		if room == POWER_ROOM then
			reach("FindPowerControls")
		elseif room and not start[room] then
			reach("EnterStation")
		end
	end
end

local function onObjectiveCompleted(id: string, nextId: string?)
	log:info(`Objective state: {id} complete -> {nextId or "mission complete"}`)
	if id == "RestoreSystems" then
		RadioSystem.wake()
	end
	local stage = STAGE_AFTER[id]
	if stage then
		CopyAI.setStage(stage)
	end
end

local function onSwitchgear(player: Player, target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	if not PowerSystem.isOn() then
		notify(player, "notify.power_failed", "info")
	elseif ObjectiveService.isCompleted("RestoreSystems") then
		notify(player, "notify.relay_engaged", "info")
	else
		log:info(`{player.Name} switched the communications relay on`)
		local part = WorldProps.partOf(target)
		if part then
			part.Color = COLOR_ONLINE
			WorldProps.setLabel(target, "COMMS RELAY\nONLINE", COLOR_ONLINE)
			AudioService.onBreakerEngaged(part.Position) -- Machinery sound
		end
		notifyAll("notify.relay_engaged", "info")
		reach("RestoreSystems")
	end
end

local function onAnalysis(player: Player, target: Instance, _id: string)
	if not SessionService.isPlaying() or tracing then
		return
	end
	if not ObjectiveService.isCompleted("InvestigateRadio") then
		notify(player, "notify.radio_signal_lost", "info")
	elseif ObjectiveService.isCompleted("TraceSignal") then
		notify(player, "notify.radio_calibrated", "info")
	else
		tracing = true
		log:info(`{player.Name} started the signal trace`)
		local part = WorldProps.partOf(target)
		local position = if part then part.Position else nil
		RadioSystem.play(
			Transmissions.Trace,
			position,
			if position then WorldService.zoneAt(position) else nil
		)
		reach("TraceSignal")
	end
end

local function onConsole(player: Player, target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	if not PowerSystem.isOn() then
		notify(player, "notify.interaction_requires_power", "info")
	elseif ObjectiveService.isActive("ReachCommCenter") then
		log:info(`{player.Name} recalled the elevator`)
		notifyAll("notify.elevator_recalled", "warning")
		local panel = WorldProps.get("ElevatorPanel")
		if panel then
			panel:SetAttribute("InteractEnabled", true)
		end
		reach("ReachCommCenter")
		-- The recall is loud: it comes straight away.
		local part = WorldProps.partOf(target)
		if part then
			NoiseService.emit(part.Position, RECALL_NOISE_RADIUS)
		end
	elseif ObjectiveService.isCompleted("ReachCommCenter") then
		notify(player, "notify.interaction_blocked", "info")
	else
		notify(player, "notify.radio_signal_lost", "info")
	end
end

local function finish(origin: Vector3?)
	finishing = true
	log:info("Freight elevator extraction begins")
	reach("Escape")
	ReplicatedStorage:SetAttribute(GameState.DURATION_ATTRIBUTE, math.floor(os.clock() - startedAt))
	CopyAI.shutdown()
	SessionService.setPhase(GameState.Phase.Finale)
	notifyAll("notify.freight_elevator_close", "info")

	local finalPosition = origin
	if not finalPosition then
		local platform = WorldProps.get("FreightPlatform_FreightElevator")
		local part = platform and WorldProps.partOf(platform)
		finalPosition = if part then part.Position else Vector3.zero
	end
	AudioService.onFinalSignal(finalPosition)
	RadioSystem.play(Transmissions.FinalWords, finalPosition, nil)
	SessionService.setPhase(GameState.Phase.Ending)
	log:info("Mission complete")
end

local function onElevator(player: Player, _target: Instance, _id: string)
	if finishing or not SessionService.isPlaying() then
		return
	end
	if ObjectiveService.isActive("Escape") then
		notify(player, "notify.use_freight_elevator", "info")
	else
		notify(player, "notify.interaction_blocked", "info")
	end
end

local function anyPlayerReady(): boolean
	for _, player in Players:GetPlayers() do
		local data = PlayerService.getData(player)
		if data and data.ready then
			return true
		end
	end
	return false
end

-- Lobby -> Loading -> Intro -> Playing, once the map and a player are there.
local function autoStart()
	while not anyPlayerReady() do
		task.wait(0.5)
	end
	if SessionService.getPhase() ~= GameState.Phase.Lobby then
		return
	end
	SessionService.setPhase(GameState.Phase.Loading)
	task.wait(1)
	SessionService.setPhase(GameState.Phase.Intro)
	task.wait(GameConfig.IntroSeconds)
	SessionService.setPhase(GameState.Phase.Playing)
end

-- ============================================================================
-- NEW INTERACTION HANDLERS (STAGE 8: Expanded objectives)
-- ============================================================================

-- A. Entrance / Security
local function onIncidentLog(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("ReadIncidentLog")
end

local function onStartupMemo(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("ReadStartupMemo")
end

local function onAdminDocument(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("FindAdminRecords")
end

local function onAccessTerminal(player: Player, target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	if ObjectiveService.isCompleted("UnlockAccessControl") then
		local doorId = "Door_A_AccessControl_H_CargoCorridor"
		if DoorSystem.hasDoor(doorId) then
			DoorSystem.unlockAndOpen(doorId)
		end
		notify(player, "notify.door_unlocked", "info")
		return
	elseif not ObjectiveService.isActive("UnlockAccessControl") then
		notify(player, "notify.interaction_blocked", "info")
		return
	end
	local part = WorldProps.partOf(target)
	if part then
		part.Color = COLOR_ONLINE
		WorldProps.setLabel(target, "ACCESS CONTROL\nUNLOCKED", COLOR_ONLINE)
		AudioService.onBreakerEngaged(part.Position)
	end
	NetService.fireAll("Notify", "Freight wing access granted.", "info")
	reach("UnlockAccessControl")
end

-- B. Corridors / Main Facility
local function onHiddenCache(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckStorage102")
end

local function onRecordsTerminal(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("ReadRecords104")
end

local function onMonitorWall(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckMonitorRoom")
end

local function onPersonalRadio(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckBreakRoom")
end

local function onMedkit(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckInfirmary")
end

-- C. Laboratory
local function onSignalAnalysis(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("ReadSignalAnalysis")
end

local function onFrozenSample(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckColdStorage")
end

local function onContainmentKeypad(player: Player, target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	if not PowerSystem.isOn() then
		notify(player, "notify.interaction_requires_power", "info")
		return
	end
	if ObjectiveService.isCompleted("AccessContainment") then
		notify(player, "notify.interaction_blocked", "info")
		return
	end
	local part = WorldProps.partOf(target)
	if part then
		part.Color = COLOR_ONLINE
		WorldProps.setLabel(target, "CONTAINMENT\nUNLOCKED", COLOR_ONLINE)
		AudioService.onBreakerEngaged(part.Position)
	end
	notifyAll("notify.door_unlocked", "info")
	reach("CheckObservation")
	reach("AccessContainment")
end

-- D. Communication Center
local function onRadioDesk(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("ReadRadioControl")
end

local function onServerTerminal(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	if not PowerSystem.isOn() then
		notify(player, "notify.interaction_requires_power", "info")
		return
	end
	reach("CheckServerRoom")
end

local function onAntennaAlignment(player: Player, target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	if not PowerSystem.isOn() then
		notify(player, "notify.interaction_requires_power", "info")
		return
	end
	if ObjectiveService.isCompleted("AlignAntenna") then
		notify(player, "notify.interaction_blocked", "info")
		return
	end
	local part = WorldProps.partOf(target)
	if part then
		part.Color = COLOR_ONLINE
		WorldProps.setLabel(target, "ANTENNA\nALIGNED", COLOR_ONLINE)
		AudioService.onBreakerEngaged(part.Position)
	end
	notifyAll("notify.radio_calibrated", "info")
	reach("AlignAntenna")
end

-- E. Medical / Quarantine
local function onCheckInTerminal(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckMedReception")
end

local function onExamTable(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckExamination")
end

local function onPatientMonitor(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckPatientRoom")
end

local function onIsolationCell(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckIsolationChamber")
end

-- NEW: Deep Medical Wing
local function onAutopsyReport(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckMorgue")
end

local function onDispensingTerminal(player: Player, target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	if not PowerSystem.isOn() then
		notify(player, "notify.interaction_requires_power", "info")
		return
	end
	if ObjectiveService.isCompleted("AccessPharmacy") then
		notify(player, "notify.interaction_blocked", "info")
		return
	end
	local part = WorldProps.partOf(target)
	if part then
		part.Color = COLOR_ONLINE
		WorldProps.setLabel(target, "DISPENSING\nAUTHORIZED", COLOR_ONLINE)
		AudioService.onBreakerEngaged(part.Position)
	end
	notifyAll("notify.pharmacy_authorized", "info")
	reach("AccessPharmacy")
end

local function onSurgicalLog(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckSurgery")
end

local function onAnesthesiaMachine(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckSurgery")
end

-- F. Archives
local function onDocumentArchive(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckDocumentArchive")
end

local function onTapePlayer(player: Player, target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	if ObjectiveService.isCompleted("PlayTapes") then
		notify(player, "The tape has already been played.", "info")
		return
	end
	local part = WorldProps.partOf(target)
	if part then
		AudioService.onRadioStatic(part.Position)
	end
	NetService.fireAll("Subtitle", "TAPE", "[playing recovered audio...]", 3)
	task.wait(3)
	NetService.fireAll(
		"Subtitle",
		"TAPE",
		"The signal... it's not from outside. It's from below.",
		4
	)
	task.wait(1)
	reach("PlayTapes")
end

local function onFileCabinets(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckPersonnelRecords")
end

-- NEW: Archives Expansion
local function onSecurityTerminal(player: Player, target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	if not PowerSystem.isOn() then
		notify(player, "notify.interaction_requires_power", "info")
		return
	end
	if ObjectiveService.isCompleted("AccessDeepArchive") then
		notify(player, "notify.interaction_blocked", "info")
		return
	end
	local part = WorldProps.partOf(target)
	if part then
		part.Color = COLOR_ONLINE
		WorldProps.setLabel(target, "DEEP ARCHIVE\nCLEARED", COLOR_ONLINE)
		AudioService.onBreakerEngaged(part.Position)
	end
	notifyAll("notify.deep_archive_cleared", "info")
	reach("AccessDeepArchive")
end

local function onDataRecoveryTerminal(player: Player, target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	if not PowerSystem.isOn() then
		notify(player, "notify.interaction_requires_power", "info")
		return
	end
	if ObjectiveService.isCompleted("RecoverServerBackup") then
		notify(player, "notify.interaction_blocked", "info")
		return
	end
	local part = WorldProps.partOf(target)
	if part then
		part.Color = COLOR_ONLINE
		WorldProps.setLabel(target, "DATA RECOVERY\nCOMPLETE", COLOR_ONLINE)
		AudioService.onBreakerEngaged(part.Position)
	end
	notifyAll("notify.backup_recovered", "info")
	reach("RecoverServerBackup")
end

-- G. Power / Maintenance
local function onMainGenerator(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckGeneratorHall")
end

local function onSwitchgearElectrical(player: Player, target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	if not PowerSystem.isOn() then
		notify(player, "The switchgear is dead. Restore emergency power first.", "info")
	elseif ObjectiveService.isCompleted("CheckElectricalControl") then
		notify(player, "The electrical control has already been checked.", "info")
	else
		log:info(`{player.Name} checked the switchgear`)
		local part = WorldProps.partOf(target)
		if part then
			WorldProps.setLabel(target, "SWITCHGEAR\nCHECKED", Color3.fromRGB(180, 180, 180))
			AudioService.onBreakerEngaged(part.Position)
		end
		reach("CheckElectricalControl")
	end
end

local function onFanHousing(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckVentilation")
end

-- NEW: Power Expansion
local function onFuelGauge(player: Player, target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	if ObjectiveService.isCompleted("CheckFuelStorage") then
		notify(player, "notify.interaction_blocked", "info")
		return
	end
	reach("CheckFuelStorage")
end

local function onFuelValve(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckFuelStorage")
end

local function onTransformerBreaker(player: Player, target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	if not PowerSystem.isOn() then
		notify(player, "notify.interaction_requires_power", "info")
		return
	end
	if ObjectiveService.isCompleted("EngageTransformerBreaker") then
		notify(player, "notify.interaction_blocked", "info")
		return
	end
	-- This is breaker 4 - check if it's the correct one in the sequence
	local panel = target
	if panel:GetAttribute("Id") == "4" then
		local part = WorldProps.partOf(target)
		if part then
			part.Color = COLOR_ONLINE
			WorldProps.setLabel(target, "TRANSFORMER BUS\nENGAGED", COLOR_ONLINE)
			AudioService.onBreakerEngaged(part.Position)
		end
		notifyAll("notify.breaker_engaged", "info", { breakerName = "Transformer Bus" })
		reach("EngageTransformerBreaker")
	else
		notify(player, "notify.breaker_failed", "warning", { breakerName = "Transformer Breaker" })
	end
end

-- H. Freight / Containment
local function onFreightPlatform(player: Player, target: Instance, _id: string)
	if finishing or not SessionService.isPlaying() then
		return
	end
	if ObjectiveService.isActive("Escape") then
		local part = WorldProps.partOf(target)
		finish(if part then part.Position else nil)
	else
		reach("CheckFreightElevator")
	end
end

local function onObservationWindow(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckObservationChamber")
end

local function onSignalCore(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("ReachSignalSource")
end

-- NEW: Containment Expansion
local function onCellLogTerminal(player: Player, target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	if not PowerSystem.isOn() then
		notify(player, "notify.interaction_requires_power", "info")
		return
	end
	if ObjectiveService.isCompleted("CheckContainmentCells") then
		notify(player, "notify.interaction_blocked", "info")
		return
	end
	local part = WorldProps.partOf(target)
	if part then
		part.Color = COLOR_ONLINE
		WorldProps.setLabel(target, "CELL LOGS\nACCESSED", COLOR_ONLINE)
		AudioService.onBreakerEngaged(part.Position)
	end
	notifyAll("notify.cell_logs_accessed", "info")
	reach("CheckContainmentCells")
end

local function onContainmentOverride(player: Player, target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	if not PowerSystem.isOn() then
		notify(player, "notify.interaction_requires_power", "info")
		return
	end
	local part = WorldProps.partOf(target)
	if part then
		part.Color = Color3.fromRGB(230, 60, 50)
		WorldProps.setLabel(target, "OVERRIDE\nACTIVATED", Color3.fromRGB(230, 60, 50))
		AudioService.onBreakerEngaged(part.Position)
	end
	notifyAll("notify.containment_override", "warning")
end

local function onSignalAnalyzer(player: Player, target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	if not PowerSystem.isOn() then
		notify(player, "notify.interaction_requires_power", "info")
		return
	end
	if ObjectiveService.isCompleted("AccessResearchLab") then
		notify(player, "notify.interaction_blocked", "info")
		return
	end
	local part = WorldProps.partOf(target)
	if part then
		part.Color = COLOR_ONLINE
		WorldProps.setLabel(target, "SIGNAL ANALYSIS\nCOMPLETE", COLOR_ONLINE)
		AudioService.onBreakerEngaged(part.Position)
	end
	notifyAll("notify.signal_analysis_complete", "info")
	reach("AccessResearchLab")
end

local function onResearchTerminal(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("AccessResearchLab")
end

local function onFinalLog(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("AccessResearchLab")
end

-- Zone evaluation for new areas
local function evaluateZonesExtended()
	if not SessionService.isPlaying() then
		return
	end
	local start = startRooms()
	for _, player in Players:GetPlayers() do
		local room = WorldService.getPlayerZone(player)
		if not room then
			continue
		end
		if room == POWER_ROOM then
			reach("FindPowerControls")
		elseif room == "C_Airlock" or room == "C_MainLab" then
			reach("EnterLab")
		elseif room == "E_MedCorridor" then
			reach("EnterMedical")
		elseif room == "E_QuarantineCorridor" then
			reach("EnterQuarantine")
		elseif room == "F_ArchiveCorridor" then
			reach("EnterArchives")
		elseif room == "H_CargoCorridor" then
			reach("EnterFreight")
		elseif room and not start[room] then
			reach("EnterStation")
		end
	end
end

-- Additional document handlers (must be defined before SliceDirector.Start)
local function onExaminationLog(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckMedReception")
end

local function onTapeTranscript(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("PlayTapes")
end

local function onFeederNote(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckElectricalControl")
end

local function onPrisonerLog(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckContainmentCells")
end

local function onClassifiedDoc(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("AccessDeepArchive")
end

local function onBackupTape(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("RecoverServerBackup")
end

local function onHighVoltageWarning(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("EngageTransformerBreaker")
end

function SliceDirector.Start(_self: any)
	-- Original interactions
	InteractionSystem.registerKind("Switchgear", onSwitchgear)
	InteractionSystem.registerKind("AnalysisConsole", function(player, target, _id)
		-- Dispatch based on objective state: TraceSignal uses onAnalysis, ReadSignalAnalysis uses onSignalAnalysis
		if
			ObjectiveService.isActive("TraceSignal") or ObjectiveService.isCompleted("TraceSignal")
		then
			onAnalysis(player, target, _id)
		else
			onSignalAnalysis(player, target, _id)
		end
	end)
	InteractionSystem.registerKind("CommConsole", onConsole)
	InteractionSystem.registerKind("ElevatorPanel", onElevator)

	-- A. Entrance / Security
	-- NOTE: "Document" kind is registered by DocumentSystem.Start() for showing document UI.
	-- SliceDirector listens to DocumentSystem.opened signal for objective progression.
	-- Do NOT register "Document" here to avoid duplicate registration error.

	InteractionSystem.registerKind("AccessTerminal", onAccessTerminal)

	-- B. Corridors
	InteractionSystem.registerKind("HiddenCache", onHiddenCache)
	InteractionSystem.registerKind("DocumentTerminal", onRecordsTerminal)
	InteractionSystem.registerKind("MonitorWall", onMonitorWall)
	InteractionSystem.registerKind("PersonalRadio", onPersonalRadio)
	InteractionSystem.registerKind("Medkit", onMedkit)

	-- C. Laboratory
	InteractionSystem.registerKind("FrozenSample", onFrozenSample)
	InteractionSystem.registerKind("TemperatureControl", onFrozenSample)
	InteractionSystem.registerKind("Keypad", onContainmentKeypad)
	InteractionSystem.registerKind("PlaybackTerminal", onTapePlayer)
	InteractionSystem.registerKind("TapePlayer", onTapePlayer)

	-- D. Communication Center
	InteractionSystem.registerKind("RadioDesk", function(player, target, _id)
		-- Two behaviors: onRadioDesk for ReadRadioControl objective, and OpenRadio for calibration
		if
			ObjectiveService.isActive("ReadRadioControl")
			or ObjectiveService.isCompleted("ReadRadioControl")
		then
			onRadioDesk(player, target, _id)
		else
			NetService.fire("OpenRadio", player, "RadioDesk_RadioControl")
		end
	end)
	InteractionSystem.registerKind("ServerTerminal", onServerTerminal)
	InteractionSystem.registerKind("AntennaAlignment", onAntennaAlignment)
	InteractionSystem.registerKind("SignalMeter", onAntennaAlignment)
	InteractionSystem.registerKind("MastLadder", function(player, target, id)
		reach("AlignAntenna")
	end)
	InteractionSystem.registerKind("CoolingSystem", onServerTerminal)

	-- E. Medical / Quarantine
	InteractionSystem.registerKind("CheckInTerminal", onCheckInTerminal)
	InteractionSystem.registerKind("TriageTerminal", onCheckInTerminal)
	InteractionSystem.registerKind("ExamTable", onExamTable)
	InteractionSystem.registerKind("PatientMonitor", onPatientMonitor)
	InteractionSystem.registerKind("CallButton", onExamTable)
	InteractionSystem.registerKind("IsolationCell", onIsolationCell)

	-- Deep Medical Wing
	InteractionSystem.registerKind("BodyLocker", onAutopsyReport)
	InteractionSystem.registerKind("DispensingTerminal", onDispensingTerminal)
	InteractionSystem.registerKind("AnesthesiaMachine", onAnesthesiaMachine)

	-- F. Archives
	InteractionSystem.registerKind("FileCabinets", onFileCabinets)

	-- Archives Expansion
	InteractionSystem.registerKind("SecurityTerminal", onSecurityTerminal)
	InteractionSystem.registerKind("DataRecoveryTerminal", onDataRecoveryTerminal)
	InteractionSystem.registerKind("ClassifiedDoc", onClassifiedDoc)
	InteractionSystem.registerKind("BackupTape", onBackupTape)

	-- G. Power / Maintenance
	InteractionSystem.registerKind("MainGenerator", onMainGenerator)
	InteractionSystem.registerKind("SwitchGear", onSwitchgearElectrical)
	InteractionSystem.registerKind("FanHousing", onFanHousing)

	-- Power Expansion
	InteractionSystem.registerKind("FuelGauge", onFuelGauge)
	InteractionSystem.registerKind("FuelValve", onFuelValve)
	InteractionSystem.registerKind("TransformerBreaker", onTransformerBreaker)
	InteractionSystem.registerKind("HighVoltageWarning", onHighVoltageWarning)

	-- Battery pickups (restore flashlight battery) - handler registered by FlashlightSystem
	-- InteractionSystem.registerKind("Battery", ...) is handled by FlashlightSystem.Start()

	-- H. Freight / Containment
	InteractionSystem.registerKind("FreightPlatform", onFreightPlatform)
	InteractionSystem.registerKind("ObservationWindow", onObservationWindow)
	InteractionSystem.registerKind("SignalCore", onSignalCore)

	-- Containment Expansion
	InteractionSystem.registerKind("CellLogTerminal", onCellLogTerminal)
	InteractionSystem.registerKind("ContainmentOverride", onContainmentOverride)
	InteractionSystem.registerKind("SignalAnalyzer", onSignalAnalyzer)
	InteractionSystem.registerKind("ResearchTerminal", onResearchTerminal)

	-- I. Communications (RadioDesk handler registered earlier with full objective logic)
	-- Duplicate registration removed to avoid "Interaction kind already registered" error

	-- Server handler for radio calibration attempts
	NetService.on("RadioCalibrate", function(player: Player, radioId: string, frequency: number)
		if not SessionService.isPlaying() then
			NetService.fire("RadioCalibrationResult", player, false, frequency)
			return
		end
		-- Validate frequency is close to calibration frequency (94.5 MHz)
		local CALIBRATION_FREQ = 94.5
		local diff = math.abs(frequency - CALIBRATION_FREQ)
		local success = diff < 0.15
		NetService.fire("RadioCalibrationResult", player, success, frequency)
		if success then
			reach("AlignAntenna")
		end
	end)

	ObjectiveService.completed:Connect(onObjectiveCompleted)
	WorldService.zoneEntered:Connect(evaluateZonesExtended)
	SessionService.phaseChanged:Connect(function(phase: GameState.Phase)
		if phase == GameState.Phase.Playing then
			startedAt = os.clock()
			evaluateZonesExtended()
			reconcile()
		end
	end)

	PowerSystem.controlsUsed:Connect(function()
		reach("FindPowerControls")
	end)
	PowerSystem.restored:Connect(function()
		reach("RestorePower")
	end)
	RadioSystem.finished:Connect(function()
		reach("InvestigateRadio")
		HorrorDirector.armCopySighting()
	end)
	SecurityPuzzle.solved:Connect(function(_player: Player)
		reach("AccessRestrictedArchive")
	end)

	-- Listen for document opens to complete document-based objectives
	DocumentSystem.opened:Connect(function(player: Player, documentId: string)
		if not SessionService.isPlaying() then
			return
		end
		-- Map document IDs to objectives
		local docToObjective: { [string]: string } = {
			IncidentLog = "ReadIncidentLog",
			StartupMemo = "ReadStartupMemo",
			AdminDocument = "FindAdminRecords",
			ExaminationLog = "CheckMedReception",
			TapeTranscript = "PlayTapes",
			AutopsyReport_Morgue = "CheckMorgue",
			SurgicalLog_Surgery = "CheckSurgery",
			FeederNote = "CheckElectricalControl",
			FinalLog_ResearchLab = "AccessResearchLab",
			PrisonerLog_ContainmentCells = "CheckContainmentCells",
			ClassifiedDoc_DeepArchive = "AccessDeepArchive",
			BackupTape_ServerBackup = "RecoverServerBackup",
			OperatorLog = "CheckOperatorOffice",
			ArchiveCodeNote = "FindArchiveCode",
		}
		local objectiveId = docToObjective[documentId]
		if objectiveId then
			reach(objectiveId)
		end
	end)

	WorldService.onReady(function()
		WorldProps.ensure()
		for objective, prop in REQUIRED_PROP do
			if not WorldProps.get(prop) then
				skipped[objective] = true
				log:warn(
					`Objective {objective} will be skipped: this map has no "{prop}". `
						.. "Regenerate the map to get the expanded station (docs/MAP_GENERATOR.md)."
				)
			end
		end
		if GameConfig.AutoStartSession then
			autoStart()
		end
	end)
end

return SliceDirector
