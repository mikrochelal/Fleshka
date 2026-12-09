--!strict
-- Task prompts are available only during their matching objective. Readable documents are
-- intentionally exempt so lore can be opened at any time and never gates progression.

local byProp = {
	ElevatorPanel = { "Escape" },
	AccessTerminal = { "UnlockAccessControl" },
	MainLever = { "RestorePower" },
	Radio = { "InvestigateRadio" },
	CommConsole = { "ReachCommCenter", "Escape" },
	Switchgear = { "RestoreSystems", "CheckElectricalControl" },
	SwitchGear = { "CheckElectricalControl" },
	AnalysisConsole = { "ReadSignalAnalysis", "TraceSignal" },
	HiddenCache_Storage102 = { "CheckStorage102" },
	RecordsTerminal = { "ReadRecords104" },
	MonitorWall = { "CheckMonitorRoom" },
	PersonalRadio_BreakRoom = { "CheckBreakRoom" },
	Medkit_Infirmary = { "CheckInfirmary" },
	FrozenSample_ColdStorage = { "CheckColdStorage" },
	TemperatureControl_ColdStorage = { "CheckColdStorage" },
	ContainmentKeypad_Observation = { "CheckObservation", "AccessContainment" },
	TapePlayer_Archive = { "PlayTapes" },
	PlaybackTerminal_Archive = { "PlayTapes" },
	RadioDesk_RadioControl = { "ReadRadioControl" },
	ServerTerminal_ServerRoom = { "CheckServerRoom" },
	CoolingSystem_ServerRoom = { "CheckServerRoom" },
	AntennaAlignment_RadioMast = { "AlignAntenna" },
	SignalMeter_RadioMast = { "AlignAntenna" },
	MastLadder_RadioMast = { "AlignAntenna" },
	CheckInTerminal_MedReception = { "CheckMedReception" },
	TriageTerminal_MedReception = { "CheckMedReception" },
	ExamTable_Examination = { "CheckExamination" },
	CallButton_PatientRoom = { "CheckExamination" },
	PatientMonitor_PatientRoom = { "CheckPatientRoom" },
	IsolationCell_IsolationChamber = { "CheckIsolationChamber" },
	BodyLocker_Morgue = { "CheckMorgue" },
	DispensingTerminal_Pharmacy = { "AccessPharmacy" },
	AnesthesiaMachine_Surgery = { "CheckSurgery" },
	ArchiveTerminal_RestrictedArchive = { "AccessRestrictedArchive" },
	FileCabinets_PersonnelRecords = { "CheckPersonnelRecords" },
	SecurityTerminal_DeepArchive = { "AccessDeepArchive" },
	DataRecoveryTerminal_ServerBackup = { "RecoverServerBackup" },
	MainGenerator_GeneratorHall = { "CheckGeneratorHall" },
	FanHousing_Ventilation = { "CheckVentilation" },
	FuelGauge_FuelStorage = { "CheckFuelStorage" },
	FuelValve_FuelStorage = { "CheckFuelStorage" },
	TransformerBreaker_TransformerRoom = { "EngageTransformerBreaker" },
	FreightPlatform_FreightElevator = { "CheckFreightElevator", "Escape" },
	ObservationWindow_ObservationChamber = { "CheckObservationChamber" },
	SignalCore_SignalSource = { "ReachSignalSource" },
	CellLogTerminal_ContainmentCells = { "CheckContainmentCells" },
	ContainmentOverride_ContainmentCells = { "AccessContainment" },
	SignalAnalyzer_ResearchLab = { "AccessResearchLab" },
	ResearchTerminal_ResearchLab = { "AccessResearchLab" },
}

local byKind = {
	BreakerPanel = { "FindPowerControls", "RestorePower" },
}

local readableKinds = {
	Document = true,
	ClassifiedDoc = true,
	PrisonerLog = true,
	BackupTape = true,
	FinalLog = true,
}

for _, ids in byProp do
	table.freeze(ids)
end
for _, ids in byKind do
	table.freeze(ids)
end

return table.freeze({
	ByProp = table.freeze(byProp),
	ByKind = table.freeze(byKind),
	ReadableKinds = table.freeze(readableKinds),
})
