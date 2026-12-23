--!strict
-- Working doors (Systems/DoorSystem). The doors themselves are built by the map generator
-- (tag `TLS_Door`, attributes `DoorId`, `RequiresPower`, `Locked`).

return table.freeze({
	-- Seconds the panel takes to slide up when a story objective opens it.
	OpenSeconds = 0.55,
	DoorSeconds = { Airlock = 1.35, Card = 0.54, Powered = 0.86, Jammed = 1.62 } :: { [string]: number },
	Types = {
		Door_A_SecurityBooth_A_Checkpoint = "Card",
		Door_A_Checkpoint_B_MainCorridor = "Card",
		Door_B_NorthCorridor_C_Airlock = "Airlock",
		Door_C_Airlock_C_MainLab = "Airlock",
		Door_G_PipeTunnel_H_CargoCorridor = "Jammed",
		Door_F_RestrictedArchive_F_DeepArchive = "Jammed",
		Door_H_CargoCorridor_H_FreightElevator = "Powered",
	} :: { [string]: string },
	-- Ordinary routes start open. Only explicit plot gates start closed.
	StartOpenWhenUnlocked = true,

	-- How far a story door opening can be heard, in studs.
	OpenNoiseRadius = 8,

	-- Door panels stay the same neutral steel colour regardless of plot state.
	LockedColor = Color3.fromRGB(82, 86, 89),
	UnlockedColor = Color3.fromRGB(82, 86, 89),

	-- Only these routes remain sealed until their story objective is complete.
	LockedAtStart = table.freeze({
		Door_A_SecurityBooth_A_Checkpoint = true,
		Door_A_Checkpoint_B_MainCorridor = true,
		Door_A_AccessControl_H_CargoCorridor = true,
		Door_B_NorthCorridor_C_Airlock = true,
		Door_C_Airlock_C_MainLab = true,
		Door_F_DocumentArchive_F_RestrictedArchive = true,
		Door_F_RestrictedArchive_F_DeepArchive = true,
		Door_G_PipeTunnel_H_CargoCorridor = true,
		Door_H_CargoCorridor_H_FreightElevator = true,
		Door_H_Checkpoint_H_ContainmentCells = true,
		Door_H_SignalSource_H_ResearchLab = true,
	}),

	-- Doors (by `DoorId`) that unlock when an objective is completed.
	UnlockedByObjective = table.freeze({
		UnlockAccessControl = table.freeze({
			"Door_A_AccessControl_H_CargoCorridor",
			"Door_A_SecurityBooth_A_Checkpoint",
			"Door_A_Checkpoint_B_MainCorridor",
			"Door_B_MainCorridor_B_PowerRoom",
			"Door_B_MainCorridor_B_Maintenance",
			"Door_B_PowerRoom_G_ServiceCorridor",
			"Door_B_Maintenance_G_ServiceCorridor",
			"Door_G_ServiceCorridor_G_ElectricalControl",
			"Door_G_ServiceCorridor_G_Ventilation",
			"Door_G_Ventilation_G_FuelStorage",
			"Door_G_GeneratorHall_G_TransformerRoom",
		}),
		RestorePower = table.freeze({ "Door_B_MainCorridor_B_Storage102" }),
		CheckStorage102 = table.freeze({ "Door_B_MainCorridor_B_Records104" }),
		ReadRecords104 = table.freeze({ "Door_B_MainCorridor_B_MonitorRoom" }),
		CheckMonitorRoom = table.freeze({ "Door_B_MainCorridor_B_BreakRoom" }),
		CheckBreakRoom = table.freeze({ "Door_B_MainCorridor_B_Infirmary" }),
		CheckInfirmary = table.freeze({
			"Door_B_MonitorRoom_B_ServiceTunnel",
			"Door_B_ServiceTunnel_B_NorthCorridor",
		}),
		RestoreSystems = table.freeze({ "Door_B_NorthCorridor_C_Airlock" }),
		EnterLab = table.freeze({ "Door_C_Airlock_C_MainLab" }),
		InvestigateRadio = table.freeze({
			"Door_C_MainLab_C_SignalChamber",
			"Door_C_SignalChamber_C_SignalAnalysis",
		}),
		TraceSignal = table.freeze({ "Door_C_MainLab_C_ColdStorage" }),
		CheckColdStorage = table.freeze({ "Door_C_MainLab_C_Observation" }),
		CheckObservation = table.freeze({ "Door_C_SignalChamber_C_Containment" }),
		AccessContainment = table.freeze({
			"Door_B_SouthCorridor_D_Antechamber",
			"Door_B_SouthCorridor_D_OperatorOffice",
			"Door_D_Antechamber_D_CommCenter",
		}),
		ReachCommCenter = table.freeze({
			"Door_D_CommCenter_D_ServerRoom",
			"Door_D_CommCenter_D_RadioMast",
		}),
		AlignAntenna = table.freeze({ "Door_B_Junction_E_MedCorridor" }),
		EnterMedical = table.freeze({ "Door_E_MedCorridor_E_MedReception" }),
		CheckMedReception = table.freeze({ "Door_E_MedCorridor_E_Examination" }),
		CheckExamination = table.freeze({ "Door_E_MedCorridor_E_QuarantineCorridor" }),
		EnterQuarantine = table.freeze({
			"Door_E_QuarantineCorridor_E_PatientRoom",
			"Door_E_QuarantineCorridor_E_IsolationChamber",
		}),
		CheckIsolationChamber = table.freeze({ "Door_E_IsolationChamber_E_Morgue" }),
		CheckMorgue = table.freeze({ "Door_E_Morgue_E_Pharmacy" }),
		AccessPharmacy = table.freeze({ "Door_E_Pharmacy_E_Surgery" }),
		CheckSurgery = table.freeze({ "Door_B_NorthCorridor_F_ArchiveCorridor" }),
		EnterArchives = table.freeze({
			"Door_F_ArchiveCorridor_F_DocumentArchive",
			"Door_F_ArchiveCorridor_F_TapeStorage",
		}),
		PlayTapes = table.freeze({ "Door_F_ArchiveCorridor_F_PersonnelRecords" }),
		AccessRestrictedArchive = table.freeze({
			"Door_F_DocumentArchive_F_RestrictedArchive",
			"Door_F_RestrictedArchive_F_DeepArchive",
		}),
		AccessDeepArchive = table.freeze({
			"Door_F_PersonnelRecords_F_ServerBackup",
			"Door_F_RestrictedArchive_F_ServerBackup",
		}),
		CheckVentilation = table.freeze({
			"Door_G_GeneratorHall_G_PipeTunnel",
			"Door_G_Ventilation_G_FuelStorage",
		}),
		EngageTransformerBreaker = table.freeze({ "Door_G_PipeTunnel_H_CargoCorridor" }),
		EnterFreight = table.freeze({ "Door_H_CargoCorridor_H_FreightElevator" }),
		CheckCheckpoint = table.freeze({ "Door_H_Checkpoint_H_ObservationChamber" }),
		ReachSignalSource = table.freeze({ "Door_H_Checkpoint_H_ContainmentCells" }),
		CheckContainmentCells = table.freeze({ "Door_H_SignalSource_H_ResearchLab" }),
	} :: { [string]: { string } }),
})
