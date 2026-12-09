--!strict
-- PropList IDs required by objectives. Kept in plain server data so tests can validate coverage.

return table.freeze({
	RestoreSystems = "Switchgear",
	TraceSignal = "AnalysisConsole",
	AccessDeepArchive = "SecurityTerminal_DeepArchive",
	RecoverServerBackup = "DataRecoveryTerminal_ServerBackup",
	AccessPharmacy = "DispensingTerminal_Pharmacy",
	CheckSurgery = "AnesthesiaMachine_Surgery",
	CheckFuelStorage = "FuelGauge_FuelStorage",
	EngageTransformerBreaker = "TransformerBreaker_TransformerRoom",
	CheckContainmentCells = "CellLogTerminal_ContainmentCells",
	AccessResearchLab = "SignalAnalyzer_ResearchLab",
})
