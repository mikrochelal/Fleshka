--!strict
-- The mission script. It starts the session, turns what happens in the world into
-- objective progress, raises THE COPY's escalation stage as objectives are completed, and
-- owns the objects that belong to the mission itself.
--
--   Objective                    Completed when                                  THE COPY becomes
--   EnterStation                 a player leaves the elevator room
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
--   CheckDocumentArchive         player enters the document archive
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
--   EngageTransformerBreaker     engage the transformer breaker
--   EnterFreight                 player enters cargo corridor
--   CheckFreightElevator         interact with freight platform
--   CheckCheckpoint              pass checkpoint (needs power)
--   CheckObservationChamber      use observation window
--   ReachSignalSource            interact with signal core
--   CheckContainmentCells        use cell log terminal in containment cells
--   AccessResearchLab            use signal analyzer in research lab
--   Escape                       a player uses the recalled elevator
--
-- Progress is strictly ordered. Interactions and room-entry milestones only advance the
-- current objective; completing a later task early never queues it for automatic completion.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Config.GameConfig)
local PlayerConfig = require(ReplicatedStorage.Config.PlayerConfig)
local GameState = require(ReplicatedStorage.Shared.GameState)
local Logger = require(ReplicatedStorage.Shared.Logger)
local Transmissions = require(script.Parent.Parent.Data.Transmissions)
local ObjectiveStory = require(script.Parent.Parent.Data.ObjectiveStory)
local ObjectivePropIds = require(script.Parent.Parent.Data.ObjectivePropIds)
local NetService = require(script.Parent.Parent.Services.NetService)
local NoiseService = require(script.Parent.Parent.Services.NoiseService)
local ObjectiveService = require(script.Parent.Parent.Services.ObjectiveService)
local PlayerService = require(script.Parent.Parent.Services.PlayerService)
local SessionService = require(script.Parent.Parent.Services.SessionService)
local WorldService = require(script.Parent.Parent.Services.WorldService)
local SceneService = require(script.Parent.Parent.Services.SceneService)
local Journal = require(script.Parent.Parent.Services.RunJournal)
local CopyAI = require(script.Parent.CopyAI)
local MonsterDirector = require(script.Parent.MonsterDirector)
local HorrorDirector = require(script.Parent.HorrorDirector)
local InteractionSystem = require(script.Parent.InteractionSystem)
local PowerSystem = require(script.Parent.PowerSystem)
local RadioSystem = require(script.Parent.RadioSystem)
local SecurityPuzzle = require(script.Parent.SecurityPuzzle)
local WorldProps = require(script.Parent.WorldProps)
local PowerArtController = require(script.Parent.PowerArtController)
local AudioService = require(script.Parent.AudioService)
local LocalizationManager = require(ReplicatedStorage.Shared.LocalizationManager)

-- Reaching this room counts as finding the power controls.
local POWER_ROOM = "B_PowerRoom"
local SPAWN_TAG = "TLS_Spawn"
local RECALL_NOISE_RADIUS = 400
local COLOR_ONLINE = Color3.fromRGB(70, 170, 120)

-- Completing an objective raises THE COPY to this stage.
local STAGE_AFTER: { [string]: string } = {
	RestorePower = "Aware",
	RestoreSystems = "Hunting",
	InvestigateRadio = "Hunting",
	TraceSignal = "Hostile",
	ReachCommCenter = "FinalPursuit",
}
local log = Logger.new("Slice")

local SliceDirector = {}

local startedAt = 0
local finishing = false
local tracing = false

local function notify(player: Player, key: string, kind: string, params: { [string]: string }?)
	NetService.fire("Notify", player, LocalizationManager.translate(key, params, player), kind)
end

local function notifyAll(key: string, kind: string, params: { [string]: string }?)
	for _, player in Players:GetPlayers() do
		notify(player, key, kind, params)
	end
end

-- Completes only the active step. Later events are discarded, never queued.
local function reach(id: string): boolean
	if not SessionService.isPlaying() or not ObjectiveService.isActive(id) then
		return false
	end
	return ObjectiveService.complete(id)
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

local function onObjectiveCompleted(id: string, nextId: string?)
	log:info(`Objective state: {id} complete -> {nextId or "mission complete"}`)
	if nextId == "Escape" then
		ReplicatedStorage:SetAttribute(GameState.Station.Escape, true)
		require(script.Parent.Parent.Services.SignalQueue).push("Escape", 3, nil)
		SceneService.play("Breach", nil, nil)
	end
	if id == "RestoreSystems" then
		RadioSystem.wake()
	end
	local stage = STAGE_AFTER[id]
	if stage then
		CopyAI.setStage(stage)
		MonsterDirector.setCopyStage(stage)
	end
end

local function syncDirectorObjective()
	local objectiveId = ObjectiveService.currentId()
	local story = objectiveId and ObjectiveStory[objectiveId]
	local roomName = story and story.room
	local position: Vector3? = nil
	if roomName then
		for _, zone in WorldService.getTagged("TLS_Zone") do
			if zone:GetAttribute("ZoneId") == roomName then
				position = zone.Position
				break
			end
		end
	end
	if objectiveId and not position then
		log:warn(
			`MonsterDirector has no tagged zone for objective {objectiveId} ({roomName or "no room"})`
		)
	end
	MonsterDirector.setObjective(position)
end

local function onSwitchgear(player: Player, target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	if not PowerSystem.isOn() then
		notify(player, "notify.power_failed", "info")
	elseif ObjectiveService.isActive("RestoreSystems") then
		log:info(`{player.Name} switched the communications relay on`)
		local part = WorldProps.partOf(target)
		if part then
			part.Color = COLOR_ONLINE
			WorldProps.setLabel(target, "COMMS RELAY\nONLINE", COLOR_ONLINE)
			AudioService.onBreakerEngaged(part.Position) -- Machinery sound
		end
		notifyAll("notify.relay_engaged", "info")
		reach("RestoreSystems")
	elseif ObjectiveService.isActive("CheckElectricalControl") then
		log:info(`{player.Name} inspected the electrical switchgear`)
		local part = WorldProps.partOf(target)
		if part then
			WorldProps.setLabel(target, "SWITCHGEAR\nCHECKED", COLOR_ONLINE)
			AudioService.onBreakerEngaged(part.Position)
		end
		reach("CheckElectricalControl")
	elseif ObjectiveService.isCompleted("RestoreSystems") then
		notify(player, "notify.relay_engaged", "info")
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
			NoiseService.emit(part.Position, RECALL_NOISE_RADIUS, "ElevatorRecall", player)
		end
	elseif ObjectiveService.isCompleted("ReachCommCenter") then
		notify(player, "notify.interaction_blocked", "info")
	else
		notify(player, "notify.radio_signal_lost", "info")
	end
end

local function finish(origin: Vector3?)
	if not Journal.arrived("H_FreightElevator") then
		notifyAll("notify.use_freight_elevator", "info")
		return
	end
	finishing = true
	log:info("Freight elevator extraction begins")
	reach("Escape")
	ReplicatedStorage:SetAttribute(GameState.DURATION_ATTRIBUTE, math.floor(os.clock() - startedAt))
	CopyAI.shutdown()
	SessionService.setPhase(GameState.Phase.Finale)
	notifyAll("notify.freight_elevator_close", "info")

	local finalPosition: Vector3 = origin or Vector3.zero
	if origin == nil then
		local platform = WorldProps.get("FreightPlatform_FreightElevator")
		local part = platform and WorldProps.partOf(platform)
		if part then
			finalPosition = part.Position
		end
	end
	AudioService.onFinalSignal(finalPosition)
	task.spawn(RadioSystem.play, Transmissions.FinalWords, finalPosition, nil)
	local function complete(id: string)
		Journal.finish(id)
		SessionService.setPhase(GameState.Phase.Ending)
		log:info("Mission complete " .. id)
	end
	local function ending()
		local id = Journal.ending()
		if id == "Lost" or not SceneService.play(id, nil, function()
			complete(id)
		end) then
			complete(id)
		end
	end
	if not SceneService.play("Seal", nil, ending) then
		ending()
	end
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
	local scene = SessionService.getDescentState()
	if scene then
		-- The film owns its own ready handshake. Gameplay clients load after Playing.
		-- Only a living character placed by the server can start the station.
		while SessionService.getPhase() == GameState.Phase.Lobby do
			local party = Players:GetPlayers()
			local allArrived = #party > 0
			for _, player in party do
				local character = player.Character
				local root = PlayerService.getAliveRoot(player)
				if
					not character
					or not character:GetAttribute(GameState.ARRIVED_ATTRIBUTE)
					or not root
					or WorldService.zoneAt(root.Position) ~= PlayerConfig.SpawnRoom
				then
					allArrived = false
					break
				end
			end
			if
				GameState.canStartAfterDescent(
					scene:GetAttribute("State"),
					scene:GetAttribute("Playable"),
					allArrived
				)
			then
				SessionService.setPhase(GameState.Phase.Loading)
				SessionService.setPhase(GameState.Phase.Intro)
				SessionService.setPhase(GameState.Phase.Playing)
				log:info(`Station ready after descent. Objective: {ObjectiveService.currentId()}`)
				return
			end
			task.wait(GameConfig.DescentPollSeconds)
		end
		return
	end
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

local function onAccessTerminal(player: Player, target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	if
		ObjectiveService.isCompleted("UnlockAccessControl")
		or not ObjectiveService.isActive("UnlockAccessControl")
	then
		notify(player, "notify.interaction_blocked", "info")
		return
	end
	local part = WorldProps.partOf(target)
	if part then
		part.Color = COLOR_ONLINE
		WorldProps.setState(target, "Unlocked", COLOR_ONLINE)
		WorldProps.setLabel(target, "ACCESS CONTROL\nUNLOCKED", COLOR_ONLINE)
		AudioService.onBreakerEngaged(part.Position)
	end
	NetService.fireAll("Notify", "Freight wing access granted.", "info")
	reach("UnlockAccessControl")
end

-- B. Corridors / Main Facility
local function onHiddenCache(_player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckStorage102")
end

local function onRecordsTerminal(_player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("ReadRecords104")
end

local function onMonitorWall(_player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckMonitorRoom")
end

local function onPersonalRadio(_player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckBreakRoom")
end

local function onMedkit(_player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckInfirmary")
end

-- C. Laboratory
local function onSignalAnalysis(_player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("ReadSignalAnalysis")
end

local function onFrozenSample(_player: Player, _target: Instance, _id: string)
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
local function onRadioDesk(_player: Player, _target: Instance, _id: string)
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
local function onCheckInTerminal(_player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckMedReception")
end

local function onExamTable(_player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckExamination")
end

local function onPatientMonitor(_player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckPatientRoom")
end

local function onIsolationCell(_player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckIsolationChamber")
end

-- NEW: Deep Medical Wing
local function onAutopsyReport(_player: Player, _target: Instance, _id: string)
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

local function onAnesthesiaMachine(_player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckSurgery")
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

local function onFileCabinets(_player: Player, _target: Instance, _id: string)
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
local function onMainGenerator(_player: Player, _target: Instance, _id: string)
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

local function onFanHousing(_player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckVentilation")
end

-- NEW: Power Expansion
local function onFuelGauge(player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	if ObjectiveService.isCompleted("CheckFuelStorage") then
		notify(player, "notify.interaction_blocked", "info")
		return
	end
	reach("CheckFuelStorage")
end

local function onFuelValve(_player: Player, _target: Instance, _id: string)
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
	if not ObjectiveService.isActive("EngageTransformerBreaker") then
		notify(player, "notify.interaction_blocked", "info")
		return
	end
	local part = WorldProps.partOf(target)
	if not part then
		log:warn("Transformer breaker has no interaction part")
		return
	end
	PowerArtController.setHandle(part, false, true)
	PowerArtController.setIndicators(part, COLOR_ONLINE, "Engaged")
	part.Color = COLOR_ONLINE
	WorldProps.setLabel(target, "TRANSFORMER BUS\nENGAGED", COLOR_ONLINE)
	AudioService.onBreakerEngaged(part.Position)
	notifyAll("notify.breaker_engaged", "info", { breakerName = "Transformer Bus" })
	reach("EngageTransformerBreaker")
end

-- H. Freight / Containment
local function onFreightPlatform(_player: Player, target: Instance, _id: string)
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

local function onObservationWindow(_player: Player, _target: Instance, _id: string)
	if not SessionService.isPlaying() then
		return
	end
	reach("CheckObservationChamber")
end

local function onSignalCore(_player: Player, _target: Instance, _id: string)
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

local function onResearchTerminal(_player: Player, _target: Instance, _id: string)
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
		elseif room == "F_DocumentArchive" then
			reach("CheckDocumentArchive")
		elseif room == "H_CargoCorridor" then
			reach("EnterFreight")
		elseif room and not start[room] then
			reach("EnterStation")
		end
	end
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
		if ObjectiveService.isActive("AlignAntenna") then
			NetService.fire("OpenRadio", player, "RadioDesk_RadioControl")
		else
			onRadioDesk(player, target, _id)
		end
	end)
	InteractionSystem.registerKind("ServerTerminal", onServerTerminal)
	InteractionSystem.registerKind("AntennaAlignment", onAntennaAlignment)
	InteractionSystem.registerKind("SignalMeter", onAntennaAlignment)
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

	-- G. Power / Maintenance
	InteractionSystem.registerKind("MainGenerator", onMainGenerator)
	InteractionSystem.registerKind("SwitchGear", onSwitchgearElectrical)
	InteractionSystem.registerKind("FanHousing", onFanHousing)

	-- Power Expansion
	InteractionSystem.registerKind("FuelGauge", onFuelGauge)
	InteractionSystem.registerKind("FuelValve", onFuelValve)
	InteractionSystem.registerKind("TransformerBreaker", onTransformerBreaker)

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
		local root = PlayerService.getAliveRoot(player)
		local desk = WorldProps.get("RadioDesk_RadioControl")
		local part = desk and WorldProps.partOf(desk)
		if
			not SessionService.isPlaying()
			or radioId ~= "RadioDesk_RadioControl"
			or not part
			or not root
			or (part.Position - root.Position).Magnitude > require(
				ReplicatedStorage.Config.InteractionConfig
			).MaxDistance
			or not ObjectiveService.isActive("AlignAntenna")
			or frequency ~= frequency
			or math.abs(frequency) > 200
		then
			NetService.fire("RadioCalibrationResult", player, false, 0)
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

	ObjectiveService.completed:Connect(function(id: string, nextId: string?)
		onObjectiveCompleted(id, nextId)
		syncDirectorObjective()
		task.defer(evaluateZonesExtended)
	end)
	WorldService.onReady(syncDirectorObjective)
	WorldService.zoneEntered:Connect(evaluateZonesExtended)
	SessionService.phaseChanged:Connect(function(phase: GameState.Phase)
		if phase == GameState.Phase.Playing then
			startedAt = os.clock()
			Journal.begin()
			if SessionService.getDescentState() then
				task.spawn(function()
					while SessionService.getPhase() == "Playing" and not finishing do
						task.wait(0.5)
						if
							not finishing
							and SessionService.isPlaying()
							and Journal.count() == 0
						then
							finishing = true
							CopyAI.shutdown()
							SessionService.setPhase(GameState.Phase.Finale)
							Journal.finish("Lost")
							SessionService.setPhase(GameState.Phase.Ending)
						end
					end
				end)
			end
			evaluateZonesExtended()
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

	WorldService.onReady(function()
		WorldProps.ensure()
		for objective, prop in ObjectivePropIds do
			if type(prop) ~= "string" or not WorldProps.get(prop) then
				log:warn(
					`Objective {objective} cannot be completed: this map has no "{prop}". `
						.. "Add the missing task object before starting the mission."
				)
			end
		end
		if GameConfig.AutoStartSession or SessionService.getDescentState() then
			autoStart()
		end
	end)
end

return SliceDirector
