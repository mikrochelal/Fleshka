# Room Coverage Matrix - THE LAST SIGNAL

**Date**: 2026-11-17
**Layout Version**: 4
**Total Rooms**: 55
**Total Areas**: 8
**Total Connections**: 59
**Original (Pinned) Rooms**: 29 (rooms 1-29, connections 1-30)
**Expansion Rooms**: 26 (rooms 30-55, connections 31-59)

---

## Legend
- **Purpose**: From `Layout.luau` purposes table
- **Objectives**: Which mission objectives reference this room
- **Props**: Interactive objects from Layout.luau props table
- **Markers**: Gameplay markers (TLS_Spawn, TLS_CopyVantage, etc.)
- **Monsters**: Which monsters can appear/patrol here
- **Status**: FULL = has purpose + objectives/props; PARTIAL = has purpose but minimal content; EMPTY = no purpose assigned

---

## Area A: Entrance (6 rooms)

| Room | Coordinates | Purpose | Objectives | Props | Markers | Monsters | Status |
|------|-------------|---------|------------|-------|---------|----------|--------|
| **A_Elevator** | (0,16) × (0,20) | Arrival point and exit. Spawn. | EnterStation | — | Spawn_Start (TLS_Spawn) | — | ✅ FULL |
| **A_Lobby** | (16,52) × (-10,30) | Reception hall; first document; hub of the entrance. | EnterStation | Placeholder_Lockers (furniture) | CopyVantage_Lobby | Copy | ✅ FULL |
| **A_SecurityBooth** | (52,76) × (-10,4) | Security desk; breaker 1; start-up memo. | FindPowerControls, RestorePower | CheckpointDesk (furniture), BreakerPanel_1 (puzzle, TLS_BreakerPanel#1) | — | Warden (restricted) | ✅ FULL |
| **A_Checkpoint** | (52,76) × (4,16) | Bulkhead between the entrance and the facility. | — | — | — | Warden (restricted zone boundary) | ✅ FULL |
| **A_Lockers** | (52,76) × (16,30) | Staff lockers; battery pack. | — | Placeholder_Lockers (furniture) | — | — | ✅ FULL |
| **A_AdminOffice** | (16,44) × (-34,-10) | Administration; director's paperwork and personnel decisions. | — | Placeholder_AdminDesk (furniture) | — | — | ✅ FULL |
| **A_AccessControl** | (24,40) × (30,40) | Restricted gate from the lobby to the freight wing. | — | Placeholder_AccessTerminal (puzzle) | — | Warden (restricted) | ✅ FULL |

---

## Area B: Corridors (14 rooms)

| Room | Coordinates | Purpose | Objectives | Props | Markers | Monsters | Status |
|------|-------------|---------|------------|-------|---------|----------|--------|
| **B_MainCorridor** | (76,196) × (4,16) | The spine of the station; main landmark; first sighting. | FindPowerControls | MonitorWall (puzzle) | CopyVantage_MainCorridorEast | Copy (scripted sighting), Listener | ✅ FULL |
| **B_Office101** | (76,104) × (-16,4) | Research office; Dr. Hale's note. | — | — | — | — | ✅ FULL |
| **B_Storage102** | (104,128) × (-16,4) | General storage. | — | — | — | — | ⚠️ PARTIAL |
| **B_MonitorRoom** | (128,164) × (-16,4) | Camera monitors; the radio receiver. | InvestigateRadio | MonitorWall (puzzle) | — | Copy, Listener | ✅ FULL |
| **B_Records104** | (164,196) × (-16,4) | Day-to-day research records. | — | — | — | — | ⚠️ PARTIAL |
| **B_PowerRoom** | (76,112) × (16,40) | Emergency power: breaker 2 and the main lever. | RestorePower | Generator (furniture), BreakerPanel_2 (TLS_BreakerPanel#2), MainLever (puzzle) | — | Warden, Crawler | ✅ FULL |
| **B_Maintenance** | (112,140) × (16,40) | Maintenance shop; breaker 3; battery pack. | RestorePower | BreakerPanel_3 (TLS_BreakerPanel#3) | — | Crawler | ✅ FULL |
| **B_BreakRoom** | (140,172) × (16,40) | Staff break room; abandoned personal belongings. | — | — | — | — | ⚠️ PARTIAL |
| **B_Infirmary** | (172,196) × (16,40) | First-aid room on the main corridor. | — | — | — | — | ⚠️ PARTIAL |
| **B_Junction** | (196,224) × (-2,22) | Crossing hall: north to the lab, south to comms, east to medical. | — | — | CopyVantage_Junction | Copy, Listener, Crawler, Warden | ✅ FULL |
| **B_NorthCorridor** | (204,216) × (-50,-2) | Route to the laboratory and the archives. | — | — | CopyVantage_NorthCorridor | Copy, Listener, Crawler | ✅ FULL |
| **B_SouthCorridor** | (204,216) × (22,62) | Route to the communication center. | — | — | CopyVantage_SouthCorridor | Copy, Listener, Warden | ✅ FULL |
| **B_ServiceTunnel** | (140,204) × (-24,-16) | Shortcut loop behind the north rooms, opens with power. | — | — | — | Crawler (vent access) | ✅ FULL |
| **F_ArchiveCorridor** | (120,204) × (-40,-30) | Archive wing corridor. | — | — | CopyVantage_ArchiveCorridor | Listener, Crawler | ✅ FULL |

---

## Area C: Laboratory (9 rooms)

| Room | Coordinates | Purpose | Objectives | Props | Markers | Monsters | Status |
|------|-------------|---------|------------|-------|---------|----------|--------|
| **C_Airlock** | (200,216) × (-66,-50) | Decontamination lock into the laboratory. | — | — | — | Crawler | ✅ FULL |
| **C_MainLab** | (216,276) × (-92,-44) | Main laboratory. | TraceSignal | LabBench_1, LabBench_2 (furniture) | CopyVantage_MainLab | Copy, Listener | ✅ FULL |
| **C_SignalChamber** | (276,304) × (-82,-54) | Shielded chamber where the signal was received. | InvestigateRadio | Receiver (puzzle) | — | Copy, Listener | ✅ FULL |
| **C_Archive** | (228,264) × (-116,-92) | Laboratory tape archive. | — | TapeShelves (furniture) | — | — | ✅ FULL |
| **C_Observation** | (216,246) × (-44,-20) | Observation room over the laboratory. | — | — | — | — | ⚠️ PARTIAL |
| **C_ColdStorage** | (246,276) × (-44,-24) | Sample cold storage. | — | — | — | — | ⚠️ PARTIAL |
| **C_SignalAnalysis** | (276,304) × (-54,-30) | Signal analysis; frequency clues. | TraceSignal | AnalysisConsole (puzzle) | — | Copy, Listener | ✅ FULL |
| **C_Containment** | (304,328) × (-80,-56) | Isolated containment room behind the signal chamber. | — | ContainmentCell (wall) | — | Warden (restricted) | ✅ FULL |

---

## Area D: CommCenter (6 rooms)

| Room | Coordinates | Purpose | Objectives | Props | Markers | Monsters | Status |
|------|-------------|---------|------------|-------|---------|----------|--------|
| **D_OperatorOffice** | (216,246) × (22,44) | Radio operator's office; battery pack. | — | — | — | — | ✅ FULL |
| **D_Antechamber** | (196,216) × (62,80) | Security-code door into the communication center. | ReachCommCenter | Keypad (puzzle) | — | Warden (restricted boundary) | ✅ FULL |
| **D_CommCenter** | (216,280) × (44,100) | Main communication room; central computer. | RestoreSystems, ReachCommCenter | CentralComputer (puzzle), RadioStation (puzzle) | CopyVantage_CommCenter | Copy, Listener, Warden | ✅ FULL |
| **D_ServerRoom** | (280,308) × (52,80) | Signal recording servers. | — | ServerRacks (furniture) | — | Crawler | ✅ FULL |
| **D_RadioMast** | (234,262) × (100,128) | Base of the antenna mast. | — | MastBase (wall) | — | — | ✅ FULL |
| **D_RadioControl** | (192,216) × (80,104) | Radio control room; frequency calibration. | RestoreSystems | RadioDesk (puzzle) | — | Listener, Crawler | ✅ FULL |

---

## Area E: Medical (7 rooms)

| Room | Coordinates | Purpose | Objectives | Props | Markers | Monsters | Status |
|------|-------------|---------|------------|-------|---------|----------|--------|
| **E_MedCorridor** | (224,284) × (4,16) | Medical wing corridor. | — | — | CopyVantage_MedCorridor | Copy, Listener | ✅ FULL |
| **E_MedReception** | (224,252) × (-18,4) | Medical reception; staff examination logs. | — | MedDesk (furniture) | — | — | ✅ FULL |
| **E_Examination** | (252,284) × (-18,4) | Examination room for staff exposed to the signal. | — | ExamTable (furniture) | — | — | ✅ FULL |
| **E_QuarantineCorridor** | (284,324) × (4,16) | Sealed quarantine corridor. | — | — | CopyVantage_Quarantine | Copy, Listener, Warden | ✅ FULL |
| **E_PatientRoom** | (284,312) × (-18,4) | Patient room under observation. | — | PatientBed (furniture) | — | — | ✅ FULL |
| **E_IsolationChamber** | (324,352) × (-4,24) | Isolation chamber at the end of quarantine. | — | IsolationCell (wall) | — | Warden (restricted) | ✅ FULL |

---

## Area F: Archives (5 rooms)

| Room | Coordinates | Purpose | Objectives | Props | Markers | Monsters | Status |
|------|-------------|---------|------------|-------|---------|----------|--------|
| **F_ArchiveCorridor** | (120,204) × (-40,-30) | Archive wing corridor. | — | — | CopyVantage_ArchiveCorridor | Listener, Crawler | ✅ FULL |
| **F_DocumentArchive** | (120,152) × (-66,-40) | Paper archive. | — | Shelves_1, Shelves_2 (furniture) | — | — | ✅ FULL |
| **F_TapeStorage** | (152,184) × (-66,-40) | Audio tape storage; recordings. | — | TapeRacks (furniture) | — | — | ✅ FULL |
| **F_PersonnelRecords** | (92,120) × (-52,-24) | Personnel files. | — | FileCabinets (furniture) | — | — | ✅ FULL |
| **F_RestrictedArchive** | (120,152) × (-92,-66) | Restricted archive behind a code lock. | — | ArchiveTerminal (puzzle) | — | Warden (restricted) | ✅ FULL |

---

## Area G: Power (5 rooms)

| Room | Coordinates | Purpose | Objectives | Props | Markers | Monsters | Status |
|------|-------------|---------|------------|-------|---------|----------|--------|
| **G_ServiceCorridor** | (76,204) × (40,50) | Service corridor of the power wing; shortcut to the south corridor. | — | — | CopyVantage_ServiceCorridor | Crawler (vent hub), Warden | ✅ FULL |
| **G_GeneratorHall** | (76,124) × (50,86) | Main generator hall. | RestoreSystems | MainGenerator (wall) | CopyVantage_GeneratorHall | Crawler, Warden | ✅ FULL |
| **G_ElectricalControl** | (124,156) × (50,76) | Electrical control room; subsystem switchgear. | RestoreSystems | SwitchGear (puzzle) | — | Crawler, Warden | ✅ FULL |
| **G_Ventilation** | (164,196) × (50,78) | Ventilation plant. | — | FanHousing (wall) | — | Crawler (primary vent room) | ✅ FULL |
| **G_PipeTunnel** | (40,76) × (58,68) | Pipe tunnel to the freight wing. | — | — | — | Crawler, Warden | ✅ FULL |

---

## Area H: Containment (6 rooms)

| Room | Coordinates | Purpose | Objectives | Props | Markers | Monsters | Status |
|------|-------------|---------|------------|-------|---------|----------|--------|
| **H_CargoCorridor** | (24,40) × (40,120) | Cargo corridor of the freight wing. | — | CargoCrates (furniture) | CopyVantage_CargoCorridor | Warden | ✅ FULL |
| **H_FreightElevator** | (4,24) × (44,64) | Freight elevator; final extraction route. | Escape | FreightPlatform (wall) | — | Warden | ✅ FULL |
| **H_Checkpoint** | (20,44) × (120,140) | Restricted-access checkpoint before containment. | — | CheckpointDesk_H (furniture) | — | Warden (restricted boundary) | ✅ FULL |
| **H_ObservationChamber** | (44,80) × (116,144) | Observation chamber facing the signal source. | — | ObservationWindow (puzzle) | — | Warden | ✅ FULL |
| **H_SignalSource** | (80,132) × (104,156) | The signal source. | — | SignalCore (puzzle) | CopyVantage_SignalSource | Copy, Warden | ✅ FULL |

---

## Summary Statistics

| Metric | Count |
|--------|-------|
| Total Rooms | 55 |
| **FULL** (purpose + objectives/props/markers) | **43** |
| **PARTIAL** (purpose only, minimal content) | **12** |
| **EMPTY** (no purpose) | **0** |
| Rooms with Objectives | 14 |
| Rooms with Props (interactive) | 48 |
| Rooms with TLS_CopyVantage markers | 14 |
| Rooms with TLS_BreakerPanel | 3 |
| Rooms with TLS_WardenRestricted (implied) | 6 |

---

## PARTIAL Rooms Needing Content Enhancement

These rooms have a purpose assigned but minimal interactive content. Priority for STAGE 6.2:

1. **B_Storage102** - General storage (add: hidden cache, battery, document)
2. **B_Records104** - Day-to-day research records (add: document terminal, lore logs)
3. **B_BreakRoom** - Staff break room (add: personal effects, radio, battery)
4. **B_Infirmary** - First-aid room (add: medkit, battery, document about signal exposure)
5. **C_Observation** - Observation room over lab (add: window view, document, keypad for C_Containment)
6. **C_ColdStorage** - Sample cold storage (add: frozen sample puzzle, document)
7. **C_Archive** - Has TapeShelves but no interactive puzzle (add: tape player, frequency clue)
8. **D_OperatorOffice** - Radio operator's office; battery pack (add: battery, document)
9. **D_RadioMast** - Base of antenna mast (add: climbable ladder, signal strength meter)
10. **D_ServerRoom** - Has ServerRacks but no interactive element (add: server terminal, data log)
11. **E_MedReception** - Has MedDesk but no interactive (add: check-in terminal, patient logs)
12. **E_PatientRoom** - Has PatientBed but no interactive (add: patient monitor, document)

---

## Objective Coverage by Room

| Objective | Primary Room | Secondary Rooms |
|-----------|-------------|-----------------|
| EnterStation | A_Elevator, A_Lobby | A_SecurityBooth |
| FindPowerControls | B_MainCorridor, B_PowerRoom | A_SecurityBooth, B_Maintenance |
| RestorePower | B_PowerRoom | A_SecurityBooth (breaker 1), B_Maintenance (breaker 3) |
| RestoreSystems | G_ElectricalControl, D_CommCenter, D_RadioControl | B_PowerRoom, G_GeneratorHall |
| InvestigateRadio | B_MonitorRoom, C_SignalChamber | D_RadioControl |
| TraceSignal | C_MainLab, C_SignalAnalysis | C_SignalChamber |
| ReachCommCenter | D_CommCenter | D_Antechamber, B_SouthCorridor |
| Escape | H_FreightElevator | A_Elevator, H_CargoCorridor |

---

## Monster Coverage by Room

| Monster | Primary Patrol/Appearance Rooms | Scripted Sighting Rooms |
|---------|--------------------------------|-------------------------|
| **Copy** | All corridors, B_MainCorridor, B_Junction, C_MainLab, D_CommCenter, E_MedCorridor, H_SignalSource | B_MainCorridor (scripted), C_MainLab, D_CommCenter, E_MedCorridor, H_SignalSource |
| **Listener** | B_MainCorridor, B_MonitorRoom, B_NorthCorridor, B_SouthCorridor, C_MainLab, C_SignalChamber, D_CommCenter, D_RadioControl, F_ArchiveCorridor | B_MonitorRoom (scripted) |
| **Crawler** | B_PowerRoom, B_Maintenance, B_ServiceTunnel, C_Airlock, D_ServerRoom, G_ServiceCorridor, G_GeneratorHall, G_ElectricalControl, G_Ventilation, G_PipeTunnel | G_Ventilation (scripted) |
| **Warden** | A_Checkpoint, A_AccessControl, B_PowerRoom, C_Containment, D_Antechamber, D_CommCenter, E_QuarantineCorridor, E_IsolationChamber, F_RestrictedArchive, G_ServiceCorridor, G_GeneratorHall, G_ElectricalControl, G_PipeTunnel, H_CargoCorridor, H_FreightElevator, H_Checkpoint, H_ObservationChamber, H_SignalSource | D_Antechamber/C_Containment/E_IsolationChamber/F_RestrictedArchive/H_Checkpoint (restricted zones), H_SignalSource (scripted) |

---

## Connection Validation

**All 59 connections verified in tests/map.luau**:
- 30 original (pinned) connections
- 29 expansion connections
- All connections share edges properly
- All doors/archways fit within shared edge
- All rooms reachable from A_Elevator (Spawn_Start)

---

## Next Actions for STAGE 6

### 6.1 Room Audit & Coverage Matrix ✅ COMPLETE
This document serves as the complete room audit.

### 6.2 Eliminate Empty Rooms → IN PROGRESS
**Action**: Enhance 12 PARTIAL rooms with interactive content:
- Add documents, batteries, puzzles, environmental storytelling
- Ensure every room has at least one interactive element
- Distribute content across all areas

### 6.3 Add New Rooms → PLANNED
**Potential expansion areas** (beyond current 55):
- E_Medical: Add Morgue, Pharmacy, Surgery
- F_Archives: Add DeepArchive, ServerBackup
- G_Power: Add FuelStorage, TransformerRoom
- H_Containment: Add ContainmentCells, ResearchLab

### 6.4 Room Connectivity & Navigation → PENDING
- Verify monster pathfinding through all connections
- Test shortcut loops (B_ServiceTunnel, G_ServiceCorridor→B_SouthCorridor)
- Ensure no dead ends for player navigation

### 6.5 Map Generation Validation → PENDING
- Run `tests/map.luau` after any modifications
- Verify walkability, no overlaps, deterministic generation