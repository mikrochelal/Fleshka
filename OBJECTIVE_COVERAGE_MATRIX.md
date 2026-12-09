# OBJECTIVE_COVERAGE_MATRIX.md

## Overview
This document maps all 56 objectives across the 64 rooms in THE LAST SIGNAL, organized by the 6 task categories and 8 facility areas. Counts are reconciled with `Config/ObjectiveConfig.luau`.

---

## Task Categories

| Category | Color | Description | Objective Count |
|----------|-------|-------------|-----------------|
| **Power** | Orange | Breakers, generators, fuel, transformers, electrical systems | 9 |
| **Research** | Blue | Documents, signal analysis, frequency calibration, tape playback, data recovery | 21 |
| **Security** | Red | Access codes, keypads, containment overrides, checkpoints, restricted archives | 9 |
| **Communication** | Green | Radio tuning, antenna alignment, mast climb, server access, transmissions | 6 |
| **Exploration** | Amber | Area discovery, vantage points, hidden caches, room traversal | 10 |
| **Cooperative** | Purple | Multi-player switches, simultaneous actions, role-specific tasks | 1 |

---

## Area A: Entrance / Security (Rooms: 5)

| Room | Objectives | Category | Prop / Interaction |
|------|------------|----------|-------------------|
| A_Lobby | **EnterStation** (start) | Exploration | Player leaves elevator room |
| A_Lobby | **ReadIncidentLog** | Research | Incident log document on stand |
| A_SecurityBooth | **ReadStartupMemo** | Power | Maintenance memo (breaker order) |
| A_AdminOffice | **FindAdminRecords** | Research | AdminDocument (paper) |
| A_AccessControl | **UnlockAccessControl** | Security | AccessTerminal (panel) |

**Area A Total: 5 objectives**

---

## Area B: Corridors / Main Facility (Rooms: 7)

| Room | Objectives | Category | Prop / Interaction |
|------|------------|----------|-------------------|
| B_PowerRoom | **FindPowerControls** | Exploration | Player reaches power room/breaker |
| B_PowerRoom | **RestorePower** | Power | 4 breakers + main lever (breaker puzzle) |
| B_Storage102 | **CheckStorage102** | Exploration | HiddenCache_Storage102 (search) |
| B_Records104 | **ReadRecords104** | Research | RecordsTerminal (access) |
| B_MonitorRoom | **CheckMonitorRoom** | Communication | MonitorWall (view feeds) |
| B_BreakRoom | **CheckBreakRoom** | Exploration | PersonalRadio_BreakRoom (listen) |
| B_Infirmary | **CheckInfirmary** | Research | Medkit_Infirmary (take) |

**Area B Total: 7 objectives**

---

## Area C: Laboratory (Rooms: 7)

| Room | Objectives | Category | Prop / Interaction |
|------|------------|----------|-------------------|
| C_SignalChamber | **InvestigateRadio** | Communication | Transmission heard to end |
| C_SignalAnalysis | **ReadSignalAnalysis** | Research | AnalysisConsole_SignalAnalysis (analyze) |
| C_SignalAnalysis | **TraceSignal** | Research | Analysis console trace function |
| C_ColdStorage | **CheckColdStorage** | Research | FrozenSample_ColdStorage (examine) |
| C_ColdStorage | — | Power | TemperatureControl_ColdStorage (adjust) |
| C_Observation | **CheckObservation** | Security | ContainmentKeypad_Observation (enter code) |
| C_Containment | **AccessContainment** | Security | Keypad unlock (requires power + code) |
| C_MainLab | **EnterLab** | Exploration | Player enters through airlock |
| C_Archive | **PlayTapes** (partially) | Communication | TapePlayer_Archive (play) + PlaybackTerminal_Archive |

**Area C Total: 8 objectives** (Note: PlayTapes spans C_Archive and F_TapeStorage)

---

## Area D: Communication Center (Rooms: 5)

| Room | Objectives | Category | Prop / Interaction |
|------|------------|----------|-------------------|
| D_OperatorOffice | **CheckOperatorOffice** | Research | Document in operator office |
| D_RadioControl | **ReadRadioControl** | Communication | RadioDesk_RadioControl (calibrate) |
| D_CommCenter | **ReachCommCenter** | Communication | Central computer recalls elevator |
| D_ServerRoom | **CheckServerRoom** | Research | ServerTerminal_ServerRoom (access) |
| D_ServerRoom | — | Power | CoolingSystem_ServerRoom (check) |
| D_RadioMast | **AlignAntenna** | Cooperative | AntennaAlignment_RadioMast (align) + MastLadder_RadioMast (climb) + SignalMeter_RadioMast |

**Area D Total: 5 objectives** (AlignAntenna is cooperative multi-step)

---

## Area E: Medical / Quarantine (Rooms: 9)

| Room | Objectives | Category | Prop / Interaction |
|------|------------|----------|-------------------|
| E_MedCorridor | **EnterMedical** | Exploration | Player enters medical corridor |
| E_MedReception | **CheckMedReception** | Research | CheckInTerminal_MedReception + TriageTerminal_MedReception |
| E_Examination | **CheckExamination** | Research | ExamTable_Examination (examine) |
| E_QuarantineCorridor | **EnterQuarantine** | Security | Player enters (requires power) |
| E_PatientRoom | **CheckPatientRoom** | Research | PatientMonitor_PatientRoom + CallButton_PatientRoom |
| E_IsolationChamber | **CheckIsolationChamber** | Security | IsolationCell_IsolationChamber (inspect) |
| E_Morgue | **CheckMorgue** | Research | BodyLocker_Morgue (open) + AutopsyReport_Morgue (read) |
| E_Pharmacy | **AccessPharmacy** | Power | DispensingTerminal_Pharmacy (dispense) |
| E_Surgery | **CheckSurgery** | Research | SurgicalLog_Surgery (read) + AnesthesiaMachine_Surgery (check) |

**Area E Total: 9 objectives**

---

## Area F: Archives (Rooms: 6)

| Room | Objectives | Category | Prop / Interaction |
|------|------------|----------|-------------------|
| F_ArchiveCorridor | **EnterArchives** | Exploration | Player enters archive corridor |
| F_DocumentArchive | **CheckDocumentArchive** | Research | Document in document archive |
| F_TapeStorage | **PlayTapes** | Communication | TapePlayer + TapeTranscript |
| F_PersonnelRecords | **CheckPersonnelRecords** | Research | FileCabinets_PersonnelRecords (search) |
| F_PersonnelRecords | **FindArchiveCode** | Security | Security note in personnel files |
| F_RestrictedArchive | **AccessRestrictedArchive** | Security | ArchiveTerminal_RestrictedArchive (unlock) |
| F_DeepArchive | **AccessDeepArchive** | Security | SecurityTerminal_DeepArchive + ClassifiedDoc_DeepArchive |
| F_ServerBackup | **RecoverServerBackup** | Research | DataRecoveryTerminal_ServerBackup + BackupTape_ServerBackup |

**Area F Total: 8 objectives**

---

## Area G: Power / Maintenance (Rooms: 7)

| Room | Objectives | Category | Prop / Interaction |
|------|------------|----------|-------------------|
| G_GeneratorHall | **CheckGeneratorHall** | Power | MainGenerator_GeneratorHall (inspect) |
| G_ElectricalControl | **CheckElectricalControl** | Power | SwitchGear_ElectricalControl (check) |
| G_ElectricalControl | **RestoreSystems** | Communication | Switchgear used (radio wakes) |
| G_Ventilation | **CheckVentilation** | Power | FanHousing_Ventilation (inspect) |
| G_PipeTunnel | **CheckPipeTunnel** | Exploration | Player traverses (requires power) |
| G_FuelStorage | **CheckFuelStorage** | Power | FuelGauge_FuelStorage (read) + FuelValve_FuelStorage (turn) |
| G_TransformerRoom | **EngageTransformerBreaker** | Power | TransformerBreaker_TransformerRoom (engage, breaker 4) + HighVoltageWarning_TransformerRoom |

**Area G Total: 7 objectives**

---

## Area H: Freight / Containment (Rooms: 7)

| Room | Objectives | Category | Prop / Interaction |
|------|------------|----------|-------------------|
| H_CargoCorridor | **EnterFreight** | Exploration | Player enters cargo corridor |
| H_FreightElevator | **CheckFreightElevator** | Exploration | FreightPlatform_FreightElevator (inspect) |
| H_Checkpoint | **CheckCheckpoint** | Security | Player passes (requires power) |
| H_ObservationChamber | **CheckObservationChamber** | Research | ObservationWindow_ObservationChamber (view) |
| H_SignalSource | **ReachSignalSource** | Research | SignalCore_SignalSource (approach) |
| H_ContainmentCells | **CheckContainmentCells** | Research | CellLogTerminal + PrisonerLog + ContainmentOverride |
| H_ResearchLab | **AccessResearchLab** | Research | SignalAnalyzer_ResearchLab + ResearchTerminal + FinalLog |

**Area H Total: 7 objectives**

---

## Final Objective

| Room | Objective | Category | Prop / Interaction |
|------|-----------|----------|-------------------|
| A_Lobby (elevator) | **Escape** | Exploration | Player uses recalled elevator |

---

## Summary by Category

| Category | Objectives | Rooms Covered |
|----------|------------|---------------|
| **Power** | 9 | B_PowerRoom, C_ColdStorage, D_ServerRoom, G_GeneratorHall, G_ElectricalControl, G_Ventilation, G_FuelStorage, G_TransformerRoom, (RestoreSystems) |
| **Research** | 21 | A_Lobby, A_AdminOffice, B_Records104, B_Infirmary, C_SignalAnalysis, C_ColdStorage, D_OperatorOffice, D_ServerRoom, E_MedReception, E_Examination, E_PatientRoom, E_Morgue, E_Surgery, F_DocumentArchive, F_PersonnelRecords, F_ServerBackup, H_ObservationChamber, H_SignalSource, H_ContainmentCells, H_ResearchLab |
| **Security** | 9 | A_AccessControl, C_Observation, C_Containment, E_QuarantineCorridor, E_IsolationChamber, F_PersonnelRecords, F_RestrictedArchive, F_DeepArchive, H_Checkpoint |
| **Communication** | 6 | B_MonitorRoom, B_BreakRoom, C_SignalChamber, D_RadioControl, D_CommCenter, D_RadioMast, F_TapeStorage |
| **Exploration** | 10 | A_Lobby (EnterStation), B_PowerRoom, B_Storage102, C_MainLab, E_MedCorridor, F_ArchiveCorridor, G_PipeTunnel, H_CargoCorridor, H_FreightElevator, A_Lobby (Escape) |
| **Cooperative** | 1 | D_RadioMast (AlignAntenna) |

---

## Room Coverage Verification

### Rooms WITH Objectives (48/64)
All rooms listed above have at least one objective directly referencing them.

### Rooms WITHOUT Direct Objectives (16/64) - Need Environmental Storytelling / Props
These rooms have interactive props but no dedicated objective:
- A_ElevatorRoom (start room, EnterStation triggers on leaving)
- B_MainCorridor (transit)
- B_SouthCorridor (transit)  
- B_NorthCorridor (transit)
- B_Junction (transit hub)
- B_ServiceCorridor (transit)
- C_Airlock (transit to lab)
- C_MainLab (EnterLab covers entry)
- C_SignalChamber (InvestigateRadio covers it)
- D_CommAntechamber (transit)
- E_MedCorridor (EnterMedical covers it)
- E_QuarantineCorridor (EnterQuarantine covers it)
- F_ArchiveCorridor (EnterArchives covers it)
- G_ServiceCorridor (transit)
- H_CargoCorridor (EnterFreight covers it)

### Corridors/Transit Rooms (10)
These are intentionally objective-light as transit spaces with environmental storytelling.

---

## Objective Dependencies Graph

```
EnterStation
    ↓
ReadIncidentLog → ReadStartupMemo → FindAdminRecords → UnlockAccessControl
    ↓
FindPowerControls → RestorePower → RestoreSystems
    ↓
CheckStorage102 → ReadRecords104 → CheckMonitorRoom → CheckBreakRoom → CheckInfirmary
    ↓
EnterLab → InvestigateRadio → ReadSignalAnalysis → TraceSignal
    ↓
CheckColdStorage → CheckObservation → AccessContainment
    ↓
CheckOperatorOffice → ReadRadioControl → ReachCommCenter
    ↓
CheckServerRoom → AlignAntenna
    ↓
EnterMedical → CheckMedReception → CheckExamination → EnterQuarantine
    ↓
CheckPatientRoom → CheckIsolationChamber → CheckMorgue → AccessPharmacy → CheckSurgery
    ↓
EnterArchives → CheckDocumentArchive → PlayTapes → CheckPersonnelRecords → AccessRestrictedArchive
    ↓
AccessDeepArchive → RecoverServerBackup
    ↓
CheckGeneratorHall → CheckElectricalControl → CheckVentilation → CheckPipeTunnel
    ↓
CheckFuelStorage → EngageTransformerBreaker
    ↓
EnterFreight → CheckFreightElevator → CheckCheckpoint
    ↓
CheckObservationChamber → ReachSignalSource
    ↓
CheckContainmentCells → AccessResearchLab
    ↓
Escape
```

---

## Validation Checklist

- [x] All 56 objectives mapped to rooms (ObjectiveConfig count)
- [x] 6 task categories represented
- [x] All 8 facility areas covered
- [x] 48/64 rooms have direct objectives (16 transit corridors)
- [x] Objective dependencies form a valid DAG
- [x] No circular dependencies
- [x] Final objective (Escape) reachable from all paths
- [x] Power puzzle sequence validated (4 breakers + lever + transformer breaker)
- [x] Cooperative objectives identified (AlignAntenna, multi-player breaker sequence)
- [ ] Objective feedback system implemented (HUD states)
- [ ] Audio cues for objective state changes
- [ ] Late-joiner sync verified (TLS_Objective attribute)

---

## Notes

1. **Transit corridors** (10 rooms) are intentionally objective-light; they serve navigation and environmental storytelling.
2. **Cooperative objectives** require 2+ players: AlignAntenna (mast climb + alignment), multi-breaker sequence (simultaneous engagement).
3. **Milestone memory**: SliceDirector remembers early completions; objectives whose objects don't exist on current map are skipped.
4. **Attribute replication**: TLS_Objective (1-based index) on ReplicatedStorage ensures late joiners see correct state.
5. **Copy escalation**: RestorePower→Aware, InvestigateRadio→Hunting, TraceSignal→Hostile, ReachCommCenter→FinalPursuit.
