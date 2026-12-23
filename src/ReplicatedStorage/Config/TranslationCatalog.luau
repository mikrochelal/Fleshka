--!strict
-- Complete translation catalog for THE LAST SIGNAL.
-- All player-facing text organized by category with stable keys preserving placeholders.
-- Source language: English. Keys use dot notation: category.subcategory.key
-- Placeholders use {placeholderName} format for Roblox LocalizationService compatibility.

export type TranslationCatalog = { [string]: string }

local catalog: TranslationCatalog = {

	-- ============================================================
	-- UI: LANGUAGE SELECTOR
	-- ============================================================
	["ui.language.automatic"] = "Automatic (Roblox Locale)",
	["ui.language.select"] = "Select Language",
	["ui.language.current"] = "Current: {locale}",
	["ui.language.changed"] = "Language changed to {locale}",

	-- ============================================================
	-- UI: SETTINGS
	-- ============================================================
	["ui.settings.title"] = "Settings",
	["ui.settings.language"] = "Language",
	["ui.settings.apply"] = "Apply",
	["ui.settings.cancel"] = "Cancel",
	["ui.settings.close"] = "Close",
	["ui.settings.gameplay"] = "Gameplay",
	["ui.settings.audio"] = "Audio",
	["ui.settings.video"] = "Video",
	["ui.settings.controls"] = "Controls",
	["ui.settings.graphics_quality"] = "Graphics quality",
	["ui.settings.quality.auto"] = "Automatic",
	["ui.settings.quality.low"] = "Low",
	["ui.settings.quality.medium"] = "Medium",
	["ui.settings.quality.high"] = "High",

	-- ============================================================
	-- HUD: CORE ELEMENTS
	-- ============================================================
	["hud.stamina"] = "STAMINA",
	["hud.battery"] = "BATTERY",
	["hud.flashlight"] = "FLASHLIGHT",
	["hud.flashlight_status"] = "{label} {status} {percent}%",
	["hud.objective"] = "OBJECTIVE",
	["hud.power"] = "POWER",
	["hud.breakers"] = "BREAKERS: {current}/{total}",
	["hud.power_on"] = "ONLINE",
	["hud.power_off"] = "OFFLINE",
	["hud.dread"] = "DREAD",
	["hud.exhausted"] = "EXHAUSTED",
	["hud.light_btn"] = "LIGHT",
	["hud.run_btn"] = "RUN",
	["hud.mission_complete"] = "MISSION COMPLETE",
	["hud.escape_facility"] = "Escape the facility.",

	-- ============================================================
	-- NOTIFICATIONS: TOAST MESSAGES (Notify event)
	-- ============================================================
	-- Power system
	["notify.power_restored"] = "Facility power restored.",
	["notify.power_failed"] = "Restore facility power before using the relay.",
	["notify.breaker_engaged"] = "Breaker {breakerName} engaged.",
	["notify.main_lever_pulled"] = "Main lever engaged. Power restored.",
	["notify.main_lever_failed"] = "Main lever failed. All breakers must be engaged first.",
	["notify.relay_engaged"] = "Communications relay engaged.",
	["notify.relay_disengaged"] = "Communications relay disengaged.",

	-- Objectives
	["notify.objective_complete"] = "Objective complete: {objective}",
	["notify.objective_updated"] = "New objective: {objective}",
	["notify.objective_hint"] = "{hint}",

	-- Radio
	["notify.radio_signal_detected"] = "Radio signal detected on channel {channel}.",
	["notify.radio_signal_lost"] = "Radio signal lost.",
	["notify.radio_calibrated"] = "Frequency calibrated: {frequency} MHz.",
	["notify.radio_calibration_failed"] = "Calibration failed. Interference too strong.",

	-- Documents
	["notify.document_found"] = "Document found: {title}",
	["notify.document_read"] = "Read: {title}",

	-- Interaction feedback
	["notify.interaction_blocked"] = "Cannot interact now.",
	["notify.interaction_requires_power"] = "Requires power.",
	["notify.interaction_requires_item"] = "Requires: {item}",

	-- Flashlight
	["notify.flashlight_low"] = "Flashlight battery low: {percent}%.",
	["notify.flashlight_empty"] = "Flashlight battery depleted.",
	["notify.flashlight_recharging"] = "Flashlight recharging...",

	-- Generic
	["notify.generic_info"] = "{message}",
	["notify.generic_warning"] = "{message}",
	["notify.generic_objective"] = "{message}",

	-- ============================================================
	-- SUBTITLES: BOTTOM SCREEN TEXT (Subtitle event)
	-- ============================================================
	-- Radio transmissions (from Transmissions.luau)
	["subtitle.first_contact.1"] = 'PETROV: "This is Petrov. Anyone receiving? Channel 4 is... active."',
	["subtitle.first_contact.2"] = "PETROV: \"The signal... it's clean tonight. They don't know we're listening.\"",
	["subtitle.first_contact.3"] = 'UNKNOWN: "They never know. That\'s the point."',
	["subtitle.first_contact.4"] = 'PETROV: *laughs* "Ghosts on the air, huh? Director\'s gonna love that."',
	["subtitle.first_contact.5"] = 'HALE: "Petrov. Kill the receiver. Now."',
	["subtitle.first_contact.6"] = "PETROV: \"I... I can't. It switches itself back on. Display says 'LISTENING'.\"",
	["subtitle.first_contact.7"] = 'HALE: "Test one fourteen. Transmitting call sign."',
	["subtitle.first_contact.8"] = 'VOICE: "Test one fifteen. Transmitting call sign."',
	["subtitle.first_contact.9"] = "HALE: \"...That's tomorrow's test.\"",
	["subtitle.first_contact.10"] = "VOICE: \"That's tomorrow's test.\"",
	["subtitle.first_contact.11"] = 'HALE: "Who is this?"',
	["subtitle.first_contact.12"] = 'VOICE: "Hale."',

	["subtitle.trace.1"] = 'SYSTEM: "Trace initiated. Analyzing signal propagation..."',
	["subtitle.trace.2"] = 'SYSTEM: "Source depth confirmed: below Station 09 foundation."',
	["subtitle.trace.3"] = 'SYSTEM: "Signal exhibits memetic properties. Replicating vocal patterns."',
	["subtitle.trace.4"] = 'SYSTEM: "Replication fidelity: 94%. Exposure duration correlated."',
	["subtitle.trace.5"] = 'SYSTEM: "WARNING: Signal source is internal. The Station IS the antenna."',
	["subtitle.trace.6"] = 'HALE: "It doesn\'t come from below. It comes from US."',
	["subtitle.trace.7"] = 'HALE: "Every person who heard it. We\'re the broadcast."',

	["subtitle.final_words.1"] = 'DIRECTOR: "Seal the freight elevator. No one leaves. No one."',
	["subtitle.final_words.2"] = 'REYES: "Power failing. Emergency supply only."',
	["subtitle.final_words.3"] = 'HALE: "If the main breaker is thrown... the signal rides it."',
	["subtitle.final_words.4"] = 'DIRECTOR: "I\'m not leaving. None of us are. We stay. We keep it here."',
	["subtitle.final_words.5"] = "UNKNOWN: \"It's in the walls. It's in the pipes. It's in the air we breathe.\"",
	["subtitle.final_words.6"] = 'UNKNOWN: "Don\'t let it reach the surface."',
	["subtitle.final_words.7"] = 'UNKNOWN: "Don\'t let it reach the surface."',
	["subtitle.final_words.8"] = 'UNKNOWN: "Don\'t let it reach the surface."',

	-- Monster warnings (from AI systems)
	["subtitle.copy.seen_you"] = "IT HAS SEEN YOU.",
	["subtitle.copy.intruder_detected"] = "INTRUDER DETECTED.",
	["subtitle.copy.player_taken"] = "{player} was taken by the Copy.",
	["subtitle.crawler.senses_you"] = "IT SENSES YOU.",
	["subtitle.crawler.player_taken"] = "{player} was taken by the Crawler.",
	["subtitle.warden.intruder_detected"] = "INTRUDER DETECTED.",
	["subtitle.warden.player_taken"] = "{player} was taken by the Warden.",
	["subtitle.listener.player_taken"] = "{player} was taken by the Listener.",

	-- ============================================================
	-- INTERACTIONS: PROXIMITY PROMPTS (ActionText/ObjectText)
	-- ============================================================
	-- Generic actions
	["interact.open"] = "Open",
	["interact.close"] = "Close",
	["interact.read"] = "Read",
	["interact.use"] = "Use",
	["interact.pull"] = "Pull",
	["interact.push"] = "Push",
	["interact.turn"] = "Turn",
	["interact.press"] = "Press",
	["interact.flip"] = "Flip",
	["interact.calibrate"] = "Calibrate",
	["interact.engage"] = "Engage",
	["interact.disengage"] = "Disengage",
	["interact.throw"] = "Throw",
	["interact.insert"] = "Insert",
	["interact.remove"] = "Remove",
	["interact.scan"] = "Scan",
	["interact.activate"] = "Activate",
	["interact.deactivate"] = "Deactivate",

	-- Doors
	["interact.door.unlock"] = "Unlock",
	["interact.door.locked"] = "Locked",
	["interact.door.power_required"] = "Power Required",
	["interact.door.keycard_required"] = "Keycard Required",
	["interact.door.code_required"] = "Code Required",

	-- Breakers
	["interact.breaker.engage"] = "Engage Breaker",
	["interact.breaker.disengage"] = "Disengage Breaker",

	-- Main lever
	["interact.lever.pull"] = "Pull Main Lever",

	-- Radio
	["interact.radio.tune"] = "Tune Frequency",
	["interact.radio.calibrate"] = "Calibrate",
	["interact.radio.power"] = "Power",

	-- Documents
	["interact.document.read"] = "Read Document",
	["interact.document.close"] = "Close",

	-- Elevator
	["interact.elevator.call"] = "Call Elevator",
	["interact.elevator.recall"] = "Recall Elevator",
	["interact.elevator.use"] = "Use Elevator",

	-- Terminals/Computers
	["interact.terminal.access"] = "Access Terminal",
	["interact.terminal.unlock"] = "Unlock Access",
	["interact.terminal.code"] = "Enter Code",

	-- Containers
	["interact.container.open"] = "Open",
	["interact.container.search"] = "Search",
	["interact.container.locked"] = "Locked",

	-- ============================================================
	-- RADIO UI (RadioInterfaceController)
	-- ============================================================
	["radio_ui.title"] = "RADIO COMMUNICATIONS",
	["radio_ui.signal_strength"] = "SIGNAL STRENGTH",
	["radio_ui.calibrated"] = "CALIBRATED",
	["radio_ui.strong_signal"] = "STRONG SIGNAL",
	["radio_ui.weak_signal"] = "WEAK SIGNAL",
	["radio_ui.no_signal"] = "NO SIGNAL",
	["radio_ui.calibrating"] = "CALIBRATING...",
	["radio_ui.calibrated_btn"] = "CALIBRATED",
	["radio_ui.frequency_locked"] = "FREQUENCY LOCKED - TRANSMISSION ACTIVE",
	["radio_ui.calibrate_btn"] = "CALIBRATE",
	["radio_ui.calibration_failed"] = "CALIBRATION FAILED - FREQUENCY MISMATCH",
	["radio_ui.calibrated_notify"] = "Radio calibrated on {freq}.",
	["radio_ui.close_btn"] = "CLOSE",

	-- ============================================================
	-- DOCUMENTS: TITLES (from Documents.luau)
	-- ============================================================
	["document.title.incident_log"] = "INCIDENT LOG - SECURITY DESK",
	["document.title.startup_memo"] = "MAINTENANCE MEMO 14 - EMERGENCY START-UP",
	["document.title.research_note"] = "RESEARCH NOTE - SIGNAL 9",
	["document.title.feeder_note"] = "SHIFT HANDOVER - ELECTRICAL CONTROL",
	["document.title.examination_log"] = "MEDICAL - STAFF EXAMINATION LOG",
	["document.title.tape_transcript"] = "TRANSCRIPT - TAPE 9-114",
	["document.title.admin_document"] = "ADMIN OFFICE - PERSONNEL RECORDS",
	["document.title.autopsy_report"] = "AUTOPSY REPORT - CASE 98-0441",
	["document.title.surgical_log"] = "SURGICAL LOG - OPERATING THEATER",
	["document.title.classified_doc"] = "CLASSIFIED - PROJECT: LISTENER",
	["document.title.prisoner_log"] = "CONTAINMENT LOG - CELL BLOCK H",
	["document.title.final_log"] = "FINAL LOG - SIGNAL RESEARCH LAB",
	["document.title.backup_tape"] = "BACKUP TAPE - SERVER ROOM ARCHIVE",
	["document.title.operator_log"] = "RADIO OPERATOR'S LOG - STATION 09",

	-- Document dates (keys match document IDs)
	["document.date.incident_log"] = "17 OCT 1998",
	["document.date.startup_memo"] = "02 SEP 1998",
	["document.date.research_note"] = "11 OCT 1998",
	["document.date.feeder_note"] = "16 OCT 1998",
	["document.date.examination_log"] = "14 OCT 1998",
	["document.date.tape_transcript"] = "12 OCT 1998",
	["document.date.admin_document"] = "15 OCT 1998",
	["document.date.autopsy_report"] = "13 OCT 1998",
	["document.date.surgical_log"] = "14 OCT 1998",
	["document.date.classified_doc"] = "01 SEP 1998",
	["document.date.prisoner_log"] = "16 OCT 1998",
	["document.date.final_log"] = "17 OCT 1998",
	["document.date.backup_tape"] = "16 OCT 1998",
	["document.date.operator_log"] = "15 OCT 1998",

	-- ============================================================
	-- OBJECTIVES: TEXT & HINTS (from ObjectiveConfig.luau)
	-- ============================================================
	-- Each objective has .text and .hint keys
	["objective.enter_station.text"] = "Investigate the elevator and enter STATION-09.",
	["objective.enter_station.hint"] = "F switches your flashlight. Hold Shift to run.",
	["objective.unlock_access_control.text"] = "Unlock the access control gate to the freight wing.",
	["objective.unlock_access_control.hint"] = "The access terminal is in the Access Control room, north of the lobby.",
	["objective.find_power_controls.text"] = "Find the emergency power controls.",
	["objective.find_power_controls.hint"] = "The Power Room is on the south side of the main corridor.",
	["objective.restore_power.text"] = "Restore the facility power.",
	["objective.restore_power.hint"] = "Engage all four breakers in any order, then throw the main lever.",
	["objective.check_storage_102.text"] = "Search Storage 102 for supplies.",
	["objective.check_storage_102.hint"] = "Storage 102 is on the north side of the main corridor.",
	["objective.read_records_104.text"] = "Review the research records.",
	["objective.read_records_104.hint"] = "Records 104 is on the north side of the main corridor, past Storage 102.",
	["objective.check_monitor_room.text"] = "Check the monitor room for active feeds.",
	["objective.check_monitor_room.hint"] = "The Monitor Room is on the north side, past Records 104.",
	["objective.check_break_room.text"] = "Search the break room for personal effects.",
	["objective.check_break_room.hint"] = "The Break Room is on the south side of the main corridor.",
	["objective.check_infirmary.text"] = "Check the infirmary for medical supplies.",
	["objective.check_infirmary.hint"] = "The Infirmary is at the east end of the main corridor.",
	["objective.restore_systems.text"] = "Bring the communications relay online.",
	["objective.restore_systems.hint"] = "The switchgear is in Electrical Control, behind the Power Room.",
	["objective.enter_lab.text"] = "Enter the laboratory through the airlock.",
	["objective.enter_lab.hint"] = "The airlock is at the end of the North Corridor.",
	["objective.investigate_radio.text"] = "Investigate the anomalous radio transmission.",
	["objective.investigate_radio.hint"] = "A receiver is active in the Monitor Room, north of the main corridor.",
	["objective.read_signal_analysis.text"] = "Analyze the signal frequency data.",
	["objective.read_signal_analysis.hint"] = "Signal Analysis is in the laboratory, past the Signal Chamber.",
	["objective.trace_signal.text"] = "Trace the source of the signal.",
	["objective.trace_signal.hint"] = "Use the analysis console in Signal Analysis to run the trace.",
	["objective.check_cold_storage.text"] = "Check the cold storage for samples.",
	["objective.check_cold_storage.hint"] = "Cold Storage is in the laboratory wing, off the Main Lab.",
	["objective.check_observation.text"] = "Check the observation room for containment controls.",
	["objective.check_observation.hint"] = "The Observation Room overlooks the Main Lab.",
	["objective.access_containment.text"] = "Access the containment room behind the signal chamber.",
	["objective.access_containment.hint"] = "Requires power and the keypad code from Observation.",
	["objective.read_radio_control.text"] = "Calibrate the radio frequency in Radio Control.",
	["objective.read_radio_control.hint"] = "Radio Control is west of the Comm Center antechamber.",
	["objective.reach_comm_center.text"] = "Reach the communication center.",
	["objective.reach_comm_center.hint"] = "South from the junction. Use the central computer to recall the elevator.",
	["objective.check_server_room.text"] = "Access the server room for signal recordings.",
	["objective.check_server_room.hint"] = "The Server Room is east of the Comm Center.",
	["objective.align_antenna.text"] = "Align the antenna mast for maximum signal strength.",
	["objective.align_antenna.hint"] = "The Radio Mast is above the Comm Center. Climb the ladder.",
	["objective.enter_medical.text"] = "Enter the medical wing.",
	["objective.enter_medical.hint"] = "The Medical Corridor branches east from the Junction.",
	["objective.check_med_reception.text"] = "Check the medical reception for patient logs.",
	["objective.check_med_reception.hint"] = "Medical Reception is the first room in the Medical Corridor.",
	["objective.check_examination.text"] = "Check the examination room for exposure records.",
	["objective.check_examination.hint"] = "The Examination Room is across from Medical Reception.",
	["objective.enter_quarantine.text"] = "Enter the sealed quarantine corridor.",
	["objective.enter_quarantine.hint"] = "Requires power. The Quarantine Corridor is east of Medical Corridor.",
	["objective.check_patient_room.text"] = "Check the patient room for monitoring data.",
	["objective.check_patient_room.hint"] = "The Patient Room is in the Quarantine Corridor.",
	["objective.check_isolation_chamber.text"] = "Check the isolation chamber at the end of quarantine.",
	["objective.check_isolation_chamber.hint"] = "The Isolation Chamber is at the end of the Quarantine Corridor.",
	["objective.check_morgue.text"] = "Examine the morgue for autopsy records.",
	["objective.check_morgue.hint"] = "The Morgue is east of the Isolation Chamber.",
	["objective.access_pharmacy.text"] = "Access the pharmacy for medical supplies.",
	["objective.access_pharmacy.hint"] = "The Pharmacy is north of the Morgue. Use the dispensing terminal.",
	["objective.check_surgery.text"] = "Review the surgical log in the operating theater.",
	["objective.check_surgery.hint"] = "The Surgery is north of the Pharmacy.",
	["objective.enter_archives.text"] = "Enter the archives wing.",
	["objective.enter_archives.hint"] = "The Archive Corridor branches north from the North Corridor.",
	["objective.check_document_archive.text"] = "Search the document archive for records.",
	["objective.check_document_archive.hint"] = "The Document Archive is west in the Archive Corridor.",
	["objective.play_tapes.text"] = "Play the audio tapes in Tape Storage.",
	["objective.play_tapes.hint"] = "Tape Storage is east in the Archive Corridor. Use the tape player.",
	["objective.check_personnel_records.text"] = "Review personnel files for clues.",
	["objective.check_personnel_records.hint"] = "Personnel Records is north of the Archive Corridor entrance.",
	["objective.access_restricted_archive.text"] = "Enter the recovered code at the archive terminal.",
	["objective.access_restricted_archive.hint"] = "Read the security note in Personnel Records, then use the terminal in Document Archive.",
	["objective.access_deep_archive.text"] = "Access the deep archive for classified documents.",
	["objective.access_deep_archive.hint"] = "The Deep Archive is north of Tape Storage. Requires security clearance.",
	["objective.recover_server_backup.text"] = "Recover data from the offline server backup.",
	["objective.recover_server_backup.hint"] = "The Server Backup is west of Personnel Records. Use the recovery terminal.",
	["objective.check_generator_hall.text"] = "Inspect the main generator hall.",
	["objective.check_generator_hall.hint"] = "The Generator Hall is south of the Service Corridor.",
	["objective.check_electrical_control.text"] = "Check the electrical control room for subsystem status.",
	["objective.check_electrical_control.hint"] = "Electrical Control is east of the Generator Hall.",
	["objective.check_ventilation.text"] = "Check the ventilation plant.",
	["objective.check_ventilation.hint"] = "Ventilation is east of Electrical Control.",
	["objective.check_pipe_tunnel.text"] = "Traverse the pipe tunnel to the freight wing.",
	["objective.check_pipe_tunnel.hint"] = "The Pipe Tunnel is west of the Generator Hall. Requires power.",
	["objective.check_fuel_storage.text"] = "Check the fuel storage and read the fuel gauge.",
	["objective.check_fuel_storage.hint"] = "Fuel Storage is south of Ventilation. Check the gauge and valve.",
	["objective.engage_transformer_breaker.text"] = "Engage the transformer bus breaker.",
	["objective.engage_transformer_breaker.hint"] = "The Transformer Room is south of the Generator Hall. Breaker 4.",
	["objective.enter_freight.text"] = "Enter the freight wing.",
	["objective.enter_freight.hint"] = "The Cargo Corridor is west of the Pipe Tunnel.",
	["objective.check_freight_elevator.text"] = "Check the freight elevator status.",
	["objective.check_freight_elevator.hint"] = "The Freight Elevator is at the south end of the Cargo Corridor.",
	["objective.check_checkpoint.text"] = "Pass the containment checkpoint.",
	["objective.check_checkpoint.hint"] = "The Checkpoint is at the north end of the Cargo Corridor. Requires power.",
	["objective.check_observation_chamber.text"] = "Check the observation chamber facing the signal source.",
	["objective.check_observation_chamber.hint"] = "The Observation Chamber is east of the Checkpoint.",
	["objective.reach_signal_source.text"] = "Reach the signal source.",
	["objective.reach_signal_source.hint"] = "The Signal Source is east of the Observation Chamber.",
	["objective.check_containment_cells.text"] = "Check the containment cells for prisoner logs.",
	["objective.check_containment_cells.hint"] = "The Containment Cells are north of the Checkpoint.",
	["objective.access_research_lab.text"] = "Access the signal research lab for final data.",
	["objective.access_research_lab.hint"] = "The Research Lab is east of the Signal Source.",
	["objective.escape.text"] = "Escape through the freight elevator.",
	["objective.escape.hint"] = "Return to the Freight Elevator in the cargo wing.",

	-- Objective categories (for UI grouping)
	["objective.category.exploration"] = "Exploration",
	["objective.category.power"] = "Power",
	["objective.category.research"] = "Research",
	["objective.category.security"] = "Security",
	["objective.category.communication"] = "Communication",
	["objective.category.cooperative"] = "Cooperative",

	-- ============================================================
	-- MONSTER WARNINGS (dynamic from AI systems)
	-- ============================================================
	["warning.copy_detected"] = "IT HAS SEEN YOU.",
	["warning.copy_pursuing"] = "INTRUDER DETECTED.",
	["warning.copy_player_taken"] = "{player} was taken by the Copy.",
	["warning.crawler_senses"] = "IT SENSES YOU.",
	["warning.crawler_pursuing"] = "IT SENSES YOU.",
	["warning.crawler_player_taken"] = "{player} was taken by the Crawler.",
	["warning.warden_detected"] = "INTRUDER DETECTED.",
	["warning.warden_pursuing"] = "INTRUDER DETECTED.",
	["warning.warden_player_taken"] = "{player} was taken by the Warden.",
	["warning.listener_player_taken"] = "{player} was taken by the Listener.",
	["warning.listener_hears_you"] = "IT HEARS YOU.",
	["warning.listener_hears_something"] = "IT HEARS SOMETHING...",

	-- ============================================================
	-- FLASHLIGHT SYSTEM
	-- ============================================================
	["flashlight.low_battery"] = "Flashlight battery low: {percent}%.",
	["flashlight.empty"] = "Flashlight battery depleted.",
	["flashlight.recharging"] = "Flashlight recharging...",
	["flashlight.full"] = "Flashlight fully charged.",

	-- ============================================================
	-- DOORS (WorldProps/Doors.luau)
	-- ============================================================
	["door.locked"] = "Locked",
	["door.power_required"] = "Power Required",
	["door.keycard_required"] = "Keycard Required",
	["door.code_required"] = "Code Required",
	["door.to_room"] = "To {roomName}",

	-- ============================================================
	-- POWER SYSTEM (PowerSystem.luau)
	-- ============================================================
	["power.main_lever"] = "MAIN LEVER",
	["power.engage_breakers_first"] = "Engage all breakers first.",
	["power.restored"] = "Power restored.",
	["power.failed"] = "Power restoration failed.",
	["power.relay_status_on"] = "RELAY: ENGAGED",
	["power.relay_status_off"] = "RELAY: DISENGAGED",
	["notify.power.breaker_live"] = "{breakerName} is live.",
	["notify.power.breaker_already_engaged"] = "{breakerName} is already engaged.",
	["notify.power.breaker_engaged"] = "{breakerName} engaged ({current}/{total}).",
	["notify.power.all_breakers_engaged"] = "All breakers engaged. Throw the main lever in the Power Room.",
	["notify.power.already_on"] = "Emergency power is already on.",
	["notify.power.lever_not_ready"] = "The lever will not move yet: {current} of {total} breakers engaged.",
	["notify.power.starting"] = "Emergency power starting...",
	["notify.power.restored"] = "Emergency power restored.",

	-- ============================================================
	-- LOADING SCREENS / PHASE TRANSITIONS
	-- ============================================================
	["loading.preparing"] = "Preparing session...",
	["loading.generating_map"] = "Generating facility layout...",
	["loading.spawning_entities"] = "Initializing systems...",
	["loading.syncing"] = "Synchronizing...",
	["loading.ready"] = "Ready. Press any key to begin.",

	["phase.lobby"] = "LOBBY",
	["phase.loading"] = "LOADING",
	["phase.intro"] = "INTRO",
	["phase.playing"] = "PLAYING",
	["phase.finale"] = "FINALE",
	["phase.ending"] = "ENDING",

	-- ============================================================
	-- SESSION CONTROLLER / GAME FLOW
	-- ============================================================
	["session.waiting_players"] = "Waiting for players... ({current}/{required})",
	["session.starting"] = "Session starting in {seconds}...",
	["session.ended"] = "Session ended. Duration: {duration}",
	["session.escaped"] = "ESCAPED. Time: {duration}",
	["session.failed"] = "All personnel lost. Time: {duration}",

	-- ============================================================
	-- MISC / GENERIC
	-- ============================================================
	["misc.yes"] = "Yes",
	["misc.no"] = "No",
	["misc.ok"] = "OK",
	["misc.cancel"] = "Cancel",
	["misc.continue"] = "Continue",
	["misc.back"] = "Back",
	["misc.next"] = "Next",
	["misc.previous"] = "Previous",
	["misc.done"] = "Done",
	["misc.loading"] = "Loading...",
	["misc.please_wait"] = "Please wait...",
	["misc.unknown"] = "Unknown",
	["misc.none"] = "None",
	["misc.enabled"] = "Enabled",
	["misc.disabled"] = "Disabled",
	["misc.on"] = "On",
	["misc.off"] = "Off",

	-- ============================================================
	-- ADDITIONAL NOTIFICATIONS FOR SLICEDIRECTOR
	-- ============================================================
	["notify.elevator_recalled"] = "Recall signal sent. The elevator is on its way down. Something heard it.",
	["notify.elevator_doors_close"] = "The elevator doors close.",
	["notify.door_unlocked"] = "Door unlocked.",
	["notify.pharmacy_authorized"] = "Pharmacy dispensing authorized.",
	["notify.archive_unlocked"] = "Restricted archive unlocked.",
	["notify.deep_archive_cleared"] = "Deep archive security clearance granted.",
	["notify.backup_recovered"] = "Server backup data recovered.",
	["notify.cell_logs_accessed"] = "Containment cell logs accessed.",
	["notify.containment_override"] = "CONTAINMENT OVERRIDE ACTIVATED. All cells unlocked.",
	["notify.signal_analysis_complete"] = "Signal analysis complete. Final frequency locked.",
	["notify.radio.receiver_online"] = "A receiver has come back to life somewhere in the research corridors.",

	-- ============================================================
	-- Archive security puzzle and freight extraction
	["document.archive_code_note.title"] = "Security Audit — Archive Doors",
	["document.archive_code_note.date"] = "09/14/2014",
	["document.archive_code_note.body"] = "Manual override for the restricted collection is still active. The four-digit code is {code}. Enter it at the terminal in Document Archive. Failed attempts are logged.",
	["keypad.archive_title"] = "ARCHIVE CLEARANCE",
	["keypad.instruction"] = "Enter the four-digit code from Personnel Records.",
	["keypad.clear"] = "CLEAR",
	["keypad.backspace"] = "BACK",
	["keypad.submit"] = "UNLOCK",
	["keypad.cancel"] = "CLOSE",
	["keypad.checking"] = "VERIFYING...",
	["keypad.enter_four_digits"] = "Enter all four digits.",
	["keypad.session_expired"] = "SESSION EXPIRED. Reopen the terminal.",
	["keypad.too_far"] = "Move closer to the terminal.",
	["keypad.wrong_code"] = "CODE REJECTED. The failed attempt echoes through the archive.",
	["keypad.unlocked"] = "ACCESS GRANTED",
	["notify.use_freight_elevator"] = "The arrival elevator is unavailable. Extract through the Freight Elevator in the cargo wing.",
	["notify.freight_elevator_close"] = "Freight elevator doors closing.",

	-- RADIO TRANSMISSIONS (Transmissions.luau)
	-- ============================================================
	["radio.static"] = "[static]",
	["radio.first_contact.1"] = "Station Nine... can anyone hear me?",
	["radio.first_contact.2"] = "Do not trust the voices.",
	["radio.first_contact.3"] = "IT KNOWS WE ARE LISTENING.",
	["radio.trace.1"] = "TRACE RUNNING...",
	["radio.trace.2"] = "SOURCE IS NOT EXTERNAL.",
	["radio.trace.3"] = "SOURCE DEPTH: BELOW STATION. BEARING: THIS ROOM.",
	["radio.trace.4"] = "SOURCE IS RESPONDING TO THIS TERMINAL.",
	["radio.final.1"] = "[the signal climbs - layered static, something like voices, all of them yours]",
	["radio.final.2"] = "[it rises into a shriek no throat could make]",
	["radio.final.3"] = "Thank you for bringing it outside.",

	-- ============================================================
	-- DOCUMENTS (Documents.luau)
	-- ============================================================
	["document.incident_log.title"] = "INCIDENT LOG - SECURITY DESK",
	["document.incident_log.date"] = "17 OCT 1998",
	["document.incident_log.body"] = table.concat({
		"02:10  Night shift reports voices on channel 4. Channel 4 has been unassigned since August.",
		"02:40  Dr. Hale called the desk from the laboratory. Dr. Hale is standing in front of me.",
		"03:05  Camera 6 shows someone at the east end of the main corridor. The corridor is empty. I checked twice.",
		"03:30  Director orders every receiver switched off. They keep switching themselves back on.",
		"03:52  Main power lost. Emergency breakers tripped. Evacuating through the freight elevator.",
		"",
		"The last line is in different handwriting:",
		"IT KNOWS WE ARE LISTENING.",
	}, "\n"),

	["document.startup_memo.title"] = "MAINTENANCE MEMO 14 - EMERGENCY START-UP",
	["document.startup_memo.date"] = "02 SEP 1998",
	["document.startup_memo.body.1"] = "If main power is lost, the emergency supply has to be brought up by hand.",
	["document.startup_memo.body.2"] = "Breaker locations (engage them in any order):",
	["document.startup_memo.body.3"] = "When all four are engaged, throw the main lever in the Power Room.",
	["document.startup_memo.body.4"] = "Do not operate the main lever before all four breakers are engaged.",
	["document.startup_memo.body.5"] = "- R. Okafor, Maintenance",

	["document.research_note.title"] = "RESEARCH NOTE - SIGNAL 9",
	["document.research_note.date"] = "11 OCT 1998",
	["document.research_note.body"] = table.concat({
		"The signal is not a message. We spent a year trying to decode it and there is nothing to decode.",
		"",
		"It is closer to a mirror. Whatever we transmit toward it comes back hours later, slightly wrong. First tones. Then our call signs. Last week it was Weller's voice, reading a report he has not written yet.",
		"",
		"The recordings never repeat what we said. They say what we would say.",
		"",
		"Recommendation: stop listening. I am aware of how that sounds.",
		"",
		"- Dr. M. Hale",
	}, "\n"),

	["document.feeder_note.title"] = "SHIFT HANDOVER - ELECTRICAL CONTROL",
	["document.feeder_note.date"] = "16 OCT 1998",
	["document.feeder_note.body"] = table.concat({
		"Okafor to night shift:",
		"",
		"Emergency supply only feeds lighting. Anything else has to be switched in by hand from this room. The communications relay is on the big cabinet behind you - it will not take until the lever in the Power Room is up.",
		"",
		"Director wants the relay left OFF tonight. Says the receivers are 'more than switched on'. I do not know what that means and I did not ask.",
		"",
		"If you hear the relay close by itself, do not go and look. Call the desk.",
	}, "\n"),

	["document.examination_log.title"] = "MEDICAL - STAFF EXAMINATION LOG",
	["document.examination_log.date"] = "14 OCT 1998",
	["document.examination_log.body"] = table.concat({
		"Fourth technician this week reporting the same thing: hearing their own voice on the intercom while they were not speaking.",
		"",
		"Hearing normal. No fever. Each of them can repeat, word for word, what the voice said. None of them remembers ever saying it.",
		"",
		"Weller asked me today whether a recording can be made of something that has not happened yet. I have moved him to the patient room for observation.",
		"",
		"Requesting the quarantine corridor be sealed until we understand what is being copied, and from whom.",
		"",
		"- Dr. A. Reyes, Station Physician",
	}, "\n"),

	["document.tape_transcript.title"] = "TRANSCRIPT - TAPE 9-114",
	["document.tape_transcript.date"] = "12 OCT 1998",
	["document.tape_transcript.body"] = table.concat({
		"[Recorded in the signal chamber. Dr. Hale alone.]",
		"",
		"HALE: Test one hundred fourteen. Transmitting call sign.",
		"[11 seconds of carrier]",
		"VOICE: Test one hundred fifteen. Transmitting call sign.",
		"HALE: ...That is tomorrow's test.",
		"VOICE: That is tomorrow's test.",
		"HALE: Who is this?",
		"VOICE: Hale.",
		"",
		"[Note in margin, Hale's handwriting:] It answered before I finished asking.",
	}, "\n"),

	["document.admin_document.title"] = "ADMIN OFFICE - PERSONNEL RECORDS",
	["document.admin_document.date"] = "15 OCT 1998",
	["document.admin_document.body"] = table.concat({
		"Staff roster current as of 15 OCT. Total complement: 47 personnel.",
		"",
		"SCIENCE DIVISION (12): Hale, Reyes, Weller, Chen, Okonkwo, Vasquez, Mori, Dubois, Singh, Kowalski, Petersen, Zhao",
		"ENGINEERING (14): Okafor, Miller, Andersson, Ferrara, Ng, Rossi, Takahashi, Weber, Lima, Cohen, Hoffmann, Nowak, Silva, Berger",
		"SECURITY (8): Vega, Kovač, Okafor Jr., Baptiste, Lund, Moreau, Akintola, Reyes Jr.",
		"COMMUNICATIONS (6): Petrov, Schmidt, Okafor Sr., Rios, Dvorak, Okonkwo Sr.",
		"MEDICAL (4): Reyes, Bergman, Kowalski, Zhao",
		"ADMINISTRATION (3): Director, Deputy, Okafor",
		"",
		"NOTICE: All personnel report to assigned stations at 0600. Emergency drill scheduled 19 OCT.",
		"",
		"[Red ink annotation:] Weller transferred to Patient Room. Observation only. - Reyes",
	}, "\n"),

	["document.autopsy_report.title"] = "AUTOPSY REPORT - CASE 98-0441",
	["document.autopsy_report.date"] = "13 OCT 1998",
	["document.autopsy_report.body"] = table.concat({
		"SUBJECT: Weller, K. (Technician, Science Division)",
		"TIME OF DEATH: Estimated 12 OCT 1998, 22:47",
		"CAUSE: Undetermined. No external trauma. No toxicological findings.",
		"",
		"ANOMALOUS FINDINGS:",
		"- Vocal cords show micro-fractures consistent with sustained high-frequency vibration",
		"- Cochlear hair cells completely absent - bilateral, as if never developed",
		"- Pineal gland calcified to degree consistent with 30+ years age advancement (subject was 28)",
		"- Trace compound in cerebrospinal fluid: does not match any known substance",
		"",
		"NOTE: Subject's last known location: Signal Chamber. Last recorded words (from transcript):",
		"'Test one hundred fourteen. Transmitting call sign.'",
		"",
		"- Dr. A. Reyes, Station Physician",
	}, "\n"),

	["document.surgical_log.title"] = "SURGICAL LOG - OPERATING THEATER",
	["document.surgical_log.date"] = "14 OCT 1998",
	["document.surgical_log.body"] = table.concat({
		"PROCEDURE: Exploratory craniotomy - Subject: Weller, K.",
		"SURGEON: Dr. A. Reyes  ANESTHESIA: Dr. B. Kowalski",
		"",
		"10:15  Incision. Standard approach. Skull thickness normal.",
		"10:28  Dura opened. Brain surface... altered. Grey matter exhibits faint bioluminescence. Not inflammation. Not tumor. Pattern resembles... circuitry.",
		"10:35  Subject woke during procedure. Restraints held. Vocalized: 'It knows we are listening.' Subject had been under general anesthesia. No reflex response to stimuli prior.",
		"10:42  EEG flatline. Subject pronounced. Time of death: 10:42.",
		"10:45  Post-mortem: Bioluminescence fading. Tissue reverting to normal appearance. As if whatever was there... left.",
		"",
		"CLASSIFIED - DO NOT REMOVE FROM SURGERY",
	}, "\n"),

	["document.classified_doc.title"] = "CLASSIFIED - PROJECT: LISTENER",
	["document.classified_doc.date"] = "01 SEP 1998",
	["document.classified_doc.body"] = table.concat({
		"CLEARANCE: DIRECTOR ONLY",
		"",
		"OBJECTIVE: Determine origin and nature of Signal 9. Assess weaponization potential.",
		"",
		"STATUS: Signal confirmed non-terrestrial. Source depth: below Station 09 foundation. Signal exhibits memetic properties - replicates vocal patterns of personnel exposed >4 hours. Replication fidelity increases with exposure duration. 100% match achieved at 72 hours.",
		"",
		"CONTAINMENT: Signal Chamber shielded. All receivers hardwired OFF. Quarantine protocol active. Emergency power circuits isolated. If power restored, relay MUST remain disengaged.",
		"",
		"INCIDENT 98-0441: Technician Weller breached containment. Vocal replication confirmed. Subject terminated. Autopsy reveals physiological adaptation to signal exposure. RECOMMENDATION: Full facility lockdown. Signal source must be severed at depth.",
		"",
		"- Director, Station 09",
	}, "\n"),

	["document.prisoner_log.title"] = "CONTAINMENT LOG - CELL BLOCK H",
	["document.prisoner_log.date"] = "16 OCT 1998",
	["document.prisoner_log.body"] = table.concat({
		"CELL 1: Empty. Prepped for Subject: Weller, K. (never occupied - subject deceased)",
		"CELL 2: Occupied - Subject: 'The Listener' (designation: Entity 9-Alpha) Captured 14 OCT. Vocal replication confirmed. Sedation ineffective. Subject mimics voices of all personnel within 50m radius. NOTE: Do not speak near Cell 2. It learns.",
		"",
		"CELL 3: Occupied - Subject: Unknown (recovered from ventilation shaft G-7) Humanoid but... wrong. Joints articulate backwards. Moves silently. Reacts violently to light. Sedation: 4x standard dose required.",
		"",
		"CELL 4: Empty. Prepped. CELL 5: Empty. Prepped.",
		"",
		"OVERRIDE CODE: 7-3-9-1 (Director authorization required)",
		"",
		"- Security Chief Vega",
	}, "\n"),

	["document.final_log.title"] = "FINAL LOG - SIGNAL RESEARCH LAB",
	["document.final_log.date"] = "17 OCT 1998",
	["document.final_log.body"] = table.concat({
		"03:00  Signal trace complete. Source confirmed: this facility. The Station IS the antenna.",
		"03:15  The signal doesn't come from below. It comes from US. Every person who heard it.",
		"03:30  We are the broadcast. The Station was built to amplify us. To make us loud enough.",
		"03:45  It wants out. It needs a carrier. The elevator reaches the surface. The signal goes with it.",
		"04:00  Director's order: Seal the freight elevator. No one leaves. No one.",
		"04:15  Power failing. Emergency supply only. If the main breaker is thrown... the signal rides it.",
		"04:30  I'm not leaving. None of us are. We stay. We keep it here.",
		"",
		"[Final entry, different hand, shaky:]",
		"It's in the walls. It's in the pipes. It's in the air we breathe.",
		"Don't let it reach the surface.",
		"Don't let it reach the surface.",
		"Don't let it reach the surface.",
	}, "\n"),

	["document.backup_tape.title"] = "BACKUP TAPE - SERVER ROOM ARCHIVE",
	["document.backup_tape.date"] = "16 OCT 1998",
	["document.backup_tape.body"] = table.concat({
		"[Automated backup log - Server Room, 16 OCT 1998]",
		"",
		"00:00  Daily backup initiated.",
		"00:03  Communications relay data: 47.2 GB",
		"00:07  Signal recordings: 12.8 TB (COMPRESSED)",
		"00:45  ERROR: Signal recordings corrupt. Attempting recovery...",
		"00:46  RECOVERY FAILED: Data exhibits self-modifying properties.",
		"00:47  WARNING: Recovered fragments contain voice patterns of CURRENT personnel.",
		"00:48  Fragments dated: TOMORROW. 17 OCT. 18 OCT. 19 OCT.",
		"00:49  Fragment 17 OCT 04:00: 'Don't let it reach the surface.' (Voice: Reyes)",
		"00:50  Fragment 17 OCT 04:15: 'It's in the walls.' (Voice: Hale)",
		"00:51  Fragment 17 OCT 04:30: 'We stay. We keep it here.' (Voice: Director)",
		"00:52  BACKUP ABORTED. Server isolated.",
		"",
		"[Manual note appended by Okafor:]",
		"The server is clean now. I wiped it. But the tape... the tape remembers.",
	}, "\n"),

	["document.operator_log.title"] = "RADIO OPERATOR'S LOG - STATION 09",
	["document.operator_log.date"] = "15 OCT 1998",
	["document.operator_log.body"] = table.concat({
		"CHANNEL 4 ACTIVITY LOG",
		"",
		"02:08  Picked up carrier on ch. 4. No scheduled traffic. Frequency was decommissioned in August.",
		"02:15  Voice transmission. Male. Identifies as 'Petrov' but voice print doesn't match. Says: 'The signal is clean tonight. They don't know we're listening.'",
		"02:22  Second voice. Female. 'They never know. That's the point.' Petrov laughs. Transmission cuts.",
		"02:30  Director's office calls. Orders ch. 4 shut down permanently. 'No more ghosts on the air.'",
		"02:35  Tried to kill the receiver. Switches itself back on. Display shows 'LISTENING' in green.",
		"02:40  Dr. Hale's voice on the speaker. But Hale is in the lab. I can see him on Camera 6.",
		"02:45  The voice on ch. 4 says: 'Test one hundred fifteen. Transmitting call sign.'",
		"02:50  That's tomorrow's test number. Hale hasn't run it yet.",
		"",
		"[Margin note, hurried handwriting:]",
		"It answers before the question is asked. It knows what we're going to say. Petrov says the signal isn't coming FROM anywhere. It's coming from US. Every person who heard it. We're the antenna.",
		"",
		"Requesting transfer. Anyone. Anywhere. Just not here.",
		"",
		"- Petrov, Senior Comms Officer",
	}, "\n"),

	["objective.enter_station.story_hint"] = "The elevator went back up without you. Find a way to call the surface.",
	["objective.unlock_access_control.story_hint"] = "Open the freight gate now, so there is a way out later.",
	["objective.find_power_controls.story_hint"] = "Nothing works without power. Find the emergency controls.",
	["objective.restore_power.story_hint"] = "Restore power: it opens doors and wakes the radio.",
	["objective.check_storage_102.story_hint"] = "Your flashlight is dying. Spare batteries are in storage 102.",
	["objective.read_records_104.story_hint"] = "The research records show how long they studied the signal.",
	["objective.check_monitor_room.story_hint"] = "The cameras show the way to the lab.",
	["objective.check_break_room.story_hint"] = "A pocket radio is still playing the station channel.",
	["objective.check_infirmary.story_hint"] = "Take the medkit. Read the exposure log.",
	["objective.enter_lab.story_hint"] = "The signal was studied here. Find out where it comes from.",
	["objective.investigate_radio.story_hint"] = "The receiver is still receiving. Listen to the end.",
	["objective.read_signal_analysis.story_hint"] = "The analysis shows whose voices are in the signal.",
	["objective.trace_signal.story_hint"] = "Trace the signal to its source.",
	["objective.check_cold_storage.story_hint"] = "The samples show it copies more than voices.",
	["objective.check_observation.story_hint"] = "The observation log has the containment code.",
	["objective.access_containment.story_hint"] = "Find out what was kept in containment.",
	["objective.read_radio_control.story_hint"] = "Calibrate the transmitter.",
	["objective.reach_comm_center.story_hint"] = "The central computer can call the elevator.",
	["objective.check_server_room.story_hint"] = "The servers are overheating. The transmission needs them.",
	["objective.align_antenna.story_hint"] = "One climbs, one reads the meter. Align the antenna.",
	["objective.enter_medical.story_hint"] = "The exposed staff were taken to medical.",
	["objective.check_med_reception.story_hint"] = "Check who was admitted.",
	["objective.check_examination.story_hint"] = "Read the hearing tests of the exposed staff.",
	["objective.enter_quarantine.story_hint"] = "Quarantine was sealed from the inside.",
	["objective.check_patient_room.story_hint"] = "The monitor shows a heartbeat. The bed is empty.",
	["objective.check_isolation_chamber.story_hint"] = "Inspect the isolation cell.",
	["objective.check_morgue.story_hint"] = "Read the autopsy report.",
	["objective.access_pharmacy.story_hint"] = "Dispense the last medkit.",
	["objective.check_surgery.story_hint"] = "Read the surgical log.",
	["objective.enter_archives.story_hint"] = "Retrieving the archive is part of your mission.",
	["objective.check_document_archive.story_hint"] = "Find the 1998 signal archive.",
	["objective.play_tapes.story_hint"] = "Play the tapes.",
	["objective.check_personnel_records.story_hint"] = "The personnel files hold the archive code.",
	["objective.access_restricted_archive.story_hint"] = "Enter the code at the archive terminal.",
	["objective.access_deep_archive.story_hint"] = "Open the classified file.",
	["objective.recover_server_backup.story_hint"] = "Recover the backup of the last transmission.",
	["objective.check_generator_hall.story_hint"] = "Emergency power is not enough. Check the main generator.",
	["objective.check_electrical_control.story_hint"] = "Find which systems are off.",
	["objective.restore_systems.story_hint"] = "Switch the subsystems back on.",
	["objective.check_ventilation.story_hint"] = "Ventilation is down and steam blocks the way.",
	["objective.check_pipe_tunnel.story_hint"] = "The pipe tunnel is another way to the freight wing.",
	["objective.check_fuel_storage.story_hint"] = "Send fuel to the generator.",
	["objective.engage_transformer_breaker.story_hint"] = "The transformer breaker opens the cargo corridor.",
	["objective.enter_freight.story_hint"] = "This is the way out.",
	["objective.check_freight_elevator.story_hint"] = "The freight elevator needs a call from the comm center.",
	["objective.check_checkpoint.story_hint"] = "Pass the last checkpoint.",
	["objective.check_observation_chamber.story_hint"] = "Look at the source through the glass.",
	["objective.reach_signal_source.story_hint"] = "Reach the signal source.",
	["objective.check_containment_cells.story_hint"] = "Read the cell log.",
	["objective.access_research_lab.story_hint"] = "Read the final log.",
	["objective.escape.story_hint"] = "Get to the freight elevator.",

	-- ============================================================
	-- UI: TITLE / ENDING CARDS, DOCUMENT READER, CONTROLS PANEL
	-- ============================================================
	["ui.intro.title"] = "STATION-09",
	["ui.intro.body.1"] = "17 October 1998. All contact with the station is lost.",
	["ui.intro.body.2"] = 'The last transmission: "IT KNOWS WE ARE LISTENING."',
	["ui.intro.body.3"] = "Years later, a new signal. You have been sent down to find out why.",
	["ui.ending.title"] = "SIGNAL LOST",
	["ui.ending.body"] = "You reached the surface. Something came with you.",
	["ui.ending.build"] = "End of the current build ({version}).",
	["ui.ending.time_inside"] = "Time inside: {time}",
	["ui.ending.keep_exploring"] = "KEEP EXPLORING",
	["ui.document.close_button"] = "CLOSE  [X]",
	["hud.controls.heading"] = "CONTROLS",
	["hud.controls.flashlight_toggle"] = "TAKE OUT / PUT AWAY FLASHLIGHT",
	["hud.controls.switch_beam"] = "LMB  —  SWITCH BEAM",
}

return table.freeze(catalog)
