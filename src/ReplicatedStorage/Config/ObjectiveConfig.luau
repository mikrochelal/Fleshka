--!strict
-- The mission, in order. The server completes objectives by id (ObjectiveService); clients
-- only display them. `hint` is the one line of practical help shown under the objective.
--
-- STAGE 8: Expanded objectives covering all 64 rooms across 6 task categories:
-- Power, Research, Security, Communication, Exploration, Cooperative

export type Objective = { id: string, text: string, hint: string?, category: string? }

local list: { Objective } = {
	-- A. ENTRANCE / SECURITY (Category: Exploration)
	{
		id = "EnterStation",
		text = "Investigate the elevator and enter STATION-09.",
		hint = "F switches your flashlight. Hold Shift to run.",
		category = "Exploration",
	},
	{
		id = "ReadIncidentLog",
		text = "Read the incident log in the lobby.",
		hint = "The log is on a stand in the lobby.",
		category = "Research",
	},
	{
		id = "ReadStartupMemo",
		text = "Read the maintenance memo in the security booth.",
		hint = "The memo lists the breaker start-up order. You'll need this to restore power.",
		category = "Power",
	},
	{
		id = "FindAdminRecords",
		text = "Check the admin office for personnel records.",
		hint = "The admin office is north of the lobby.",
		category = "Research",
	},
	{
		id = "UnlockAccessControl",
		text = "Unlock the access control gate to the freight wing.",
		hint = "The access terminal is in the Access Control room, north of the lobby.",
		category = "Security",
	},

	-- B. CORRIDORS / MAIN FACILITY (Category: Exploration, Power)
	{
		id = "FindPowerControls",
		text = "Find the emergency power controls.",
		hint = "The Power Room is on the south side of the main corridor.",
		category = "Power",
	},
	{
		id = "RestorePower",
		text = "Restore the facility power.",
		hint = "Engage the four breakers in the order on the maintenance memo, then throw the main lever.",
		category = "Power",
	},
	{
		id = "CheckStorage102",
		text = "Search Storage 102 for supplies.",
		hint = "Storage 102 is on the north side of the main corridor.",
		category = "Exploration",
	},
	{
		id = "ReadRecords104",
		text = "Review the research records.",
		hint = "Records 104 is on the north side of the main corridor, past Storage 102.",
		category = "Research",
	},
	{
		id = "CheckMonitorRoom",
		text = "Check the monitor room for active feeds.",
		hint = "The Monitor Room is on the north side, past Records 104.",
		category = "Communication",
	},
	{
		id = "CheckBreakRoom",
		text = "Search the break room for personal effects.",
		hint = "The Break Room is on the south side of the main corridor.",
		category = "Exploration",
	},
	{
		id = "CheckInfirmary",
		text = "Check the infirmary for medical supplies.",
		hint = "The Infirmary is at the east end of the main corridor.",
		category = "Research",
	},

	-- C. LABORATORY (Category: Research, Security)
	{
		id = "RestoreSystems",
		text = "Bring the communications relay online.",
		hint = "The switchgear is in Electrical Control, behind the Power Room.",
		category = "Communication",
	},
	{
		id = "EnterLab",
		text = "Enter the laboratory through the airlock.",
		hint = "The airlock is at the end of the North Corridor.",
		category = "Exploration",
	},
	{
		id = "InvestigateRadio",
		text = "Investigate the anomalous radio transmission.",
		hint = "A receiver is active in the Monitor Room, north of the main corridor.",
		category = "Communication",
	},
	{
		id = "ReadSignalAnalysis",
		text = "Analyze the signal frequency data.",
		hint = "Signal Analysis is in the laboratory, past the Signal Chamber.",
		category = "Research",
	},
	{
		id = "TraceSignal",
		text = "Trace the source of the signal.",
		hint = "Use the analysis console in Signal Analysis to run the trace.",
		category = "Research",
	},
	{
		id = "CheckColdStorage",
		text = "Check the cold storage for samples.",
		hint = "Cold Storage is in the laboratory wing, off the Main Lab.",
		category = "Research",
	},
	{
		id = "CheckObservation",
		text = "Check the observation room for containment controls.",
		hint = "The Observation Room overlooks the Main Lab.",
		category = "Security",
	},
	{
		id = "AccessContainment",
		text = "Access the containment room behind the signal chamber.",
		hint = "Requires power and the keypad code from Observation.",
		category = "Security",
	},

	-- D. COMMUNICATION CENTER (Category: Communication, Cooperative)
	{
		id = "CheckOperatorOffice",
		text = "Check the operator's office for radio logs.",
		hint = "The Operator Office is south of the South Corridor.",
		category = "Research",
	},
	{
		id = "ReadRadioControl",
		text = "Calibrate the radio frequency in Radio Control.",
		hint = "Radio Control is west of the Comm Center antechamber.",
		category = "Communication",
	},
	{
		id = "ReachCommCenter",
		text = "Reach the communication center.",
		hint = "South from the junction. Use the central computer to recall the elevator.",
		category = "Communication",
	},
	{
		id = "CheckServerRoom",
		text = "Access the server room for signal recordings.",
		hint = "The Server Room is east of the Comm Center.",
		category = "Research",
	},
	{
		id = "AlignAntenna",
		text = "Align the antenna mast for maximum signal strength.",
		hint = "The Radio Mast is above the Comm Center. Climb the ladder.",
		category = "Cooperative",
	},

	-- E. MEDICAL / QUARANTINE (Category: Research, Security, Power)
	{
		id = "EnterMedical",
		text = "Enter the medical wing.",
		hint = "The Medical Corridor branches east from the Junction.",
		category = "Exploration",
	},
	{
		id = "CheckMedReception",
		text = "Check the medical reception for patient logs.",
		hint = "Medical Reception is the first room in the Medical Corridor.",
		category = "Research",
	},
	{
		id = "CheckExamination",
		text = "Check the examination room for exposure records.",
		hint = "The Examination Room is across from Medical Reception.",
		category = "Research",
	},
	{
		id = "EnterQuarantine",
		text = "Enter the sealed quarantine corridor.",
		hint = "Requires power. The Quarantine Corridor is east of Medical Corridor.",
		category = "Security",
	},
	{
		id = "CheckPatientRoom",
		text = "Check the patient room for monitoring data.",
		hint = "The Patient Room is in the Quarantine Corridor.",
		category = "Research",
	},
	{
		id = "CheckIsolationChamber",
		text = "Check the isolation chamber at the end of quarantine.",
		hint = "The Isolation Chamber is at the end of the Quarantine Corridor.",
		category = "Security",
	},
	-- NEW: Deep Medical Wing (E_Morgue, E_Pharmacy, E_Surgery)
	{
		id = "CheckMorgue",
		text = "Examine the morgue for autopsy records.",
		hint = "The Morgue is east of the Isolation Chamber.",
		category = "Research",
	},
	{
		id = "AccessPharmacy",
		text = "Access the pharmacy for medical supplies.",
		hint = "The Pharmacy is north of the Morgue. Use the dispensing terminal.",
		category = "Power",
	},
	{
		id = "CheckSurgery",
		text = "Review the surgical log in the operating theater.",
		hint = "The Surgery is north of the Pharmacy.",
		category = "Research",
	},

	-- F. ARCHIVES (Category: Research, Security)
	{
		id = "EnterArchives",
		text = "Enter the archives wing.",
		hint = "The Archive Corridor branches north from the North Corridor.",
		category = "Exploration",
	},
	{
		id = "CheckDocumentArchive",
		text = "Search the document archive for records.",
		hint = "The Document Archive is west in the Archive Corridor.",
		category = "Research",
	},
	{
		id = "PlayTapes",
		text = "Play the audio tapes in Tape Storage.",
		hint = "Tape Storage is east in the Archive Corridor. Use the tape player.",
		category = "Communication",
	},
	{
		id = "CheckPersonnelRecords",
		text = "Review personnel files for clues.",
		hint = "Personnel Records is north of the Archive Corridor entrance.",
		category = "Research",
	},
	{
		id = "FindArchiveCode",
		text = "Find the restricted archive access code.",
		hint = "Read the security note in Personnel Records.",
		category = "Security",
	},
	{
		id = "AccessRestrictedArchive",
		text = "Access the restricted archive behind the code lock.",
		hint = "The Restricted Archive is north of Document Archive. Needs a code.",
		category = "Security",
	},
	-- NEW: Archives Expansion (F_DeepArchive, F_ServerBackup)
	{
		id = "AccessDeepArchive",
		text = "Access the deep archive for classified documents.",
		hint = "The Deep Archive is north of Tape Storage. Requires security clearance.",
		category = "Security",
	},
	{
		id = "RecoverServerBackup",
		text = "Recover data from the offline server backup.",
		hint = "The Server Backup is west of Personnel Records. Use the recovery terminal.",
		category = "Research",
	},

	-- G. POWER / MAINTENANCE (Category: Power, Cooperative)
	{
		id = "CheckGeneratorHall",
		text = "Inspect the main generator hall.",
		hint = "The Generator Hall is south of the Service Corridor.",
		category = "Power",
	},
	{
		id = "CheckElectricalControl",
		text = "Check the electrical control room for subsystem status.",
		hint = "Electrical Control is east of the Generator Hall.",
		category = "Power",
	},
	{
		id = "CheckVentilation",
		text = "Check the ventilation plant.",
		hint = "Ventilation is east of Electrical Control.",
		category = "Power",
	},
	{
		id = "CheckPipeTunnel",
		text = "Traverse the pipe tunnel to the freight wing.",
		hint = "The Pipe Tunnel is west of the Generator Hall. Requires power.",
		category = "Exploration",
	},
	-- NEW: Power Expansion (G_FuelStorage, G_TransformerRoom)
	{
		id = "CheckFuelStorage",
		text = "Check the fuel storage and read the fuel gauge.",
		hint = "Fuel Storage is south of Ventilation. Check the gauge and valve.",
		category = "Power",
	},
	{
		id = "EngageTransformerBreaker",
		text = "Engage the transformer bus breaker.",
		hint = "The Transformer Room is south of the Generator Hall. Breaker 4.",
		category = "Power",
	},

	-- H. FREIGHT / CONTAINMENT (Category: Exploration, Security, Cooperative)
	{
		id = "EnterFreight",
		text = "Enter the freight wing.",
		hint = "The Cargo Corridor is west of the Pipe Tunnel.",
		category = "Exploration",
	},
	{
		id = "CheckFreightElevator",
		text = "Check the freight elevator status.",
		hint = "The Freight Elevator is at the south end of the Cargo Corridor.",
		category = "Exploration",
	},
	{
		id = "CheckCheckpoint",
		text = "Pass the containment checkpoint.",
		hint = "The Checkpoint is at the north end of the Cargo Corridor. Requires power.",
		category = "Security",
	},
	{
		id = "CheckObservationChamber",
		text = "Check the observation chamber facing the signal source.",
		hint = "The Observation Chamber is east of the Checkpoint.",
		category = "Research",
	},
	{
		id = "ReachSignalSource",
		text = "Reach the signal source.",
		hint = "The Signal Source is east of the Observation Chamber.",
		category = "Research",
	},
	-- NEW: Containment Expansion (H_ContainmentCells, H_ResearchLab)
	{
		id = "CheckContainmentCells",
		text = "Check the containment cells for prisoner logs.",
		hint = "The Containment Cells are north of the Checkpoint.",
		category = "Research",
	},
	{
		id = "AccessResearchLab",
		text = "Access the signal research lab for final data.",
		hint = "The Research Lab is east of the Signal Source.",
		category = "Research",
	},

	-- FINAL
	{
		id = "Escape",
		text = "Escape through the freight elevator.",
		hint = "Return to the Freight Elevator in the cargo wing.",
		category = "Exploration",
	},
}

return table.freeze({ List = table.freeze(list) })
