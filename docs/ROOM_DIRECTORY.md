# STATION-09 room directory

Generated from `src/ServerStorage/DevTools/MapGenerator/Layout.luau` (layout v8):
**150 rooms** in 8 zones, 63 doors, 103 archways.

Room sizes are width × depth × ceiling height, in studs. Connections are room names.

## A — Entrance

| # | Room | Size | Purpose | Connections |
| -: | ---- | ---- | ------- | ----------- |
| 1 | `A_Elevator` | 16 × 20 × 12 | Arrival point and exit. Spawn. | A_Lobby, J_BunkHall |
| 2 | `A_Lobby` | 36 × 40 × 14 | Reception hall; first document; hub of the entrance. | A_Elevator, A_SecurityBooth, A_Checkpoint, A_Lockers, A_AdminOffice, A_AccessControl |
| 3 | `A_SecurityBooth` | 24 × 14 × 12 | Security desk; breaker 1; start-up memo. | A_Lobby, A_Checkpoint |
| 4 | `A_Checkpoint` | 24 × 12 × 12 | Bulkhead between the entrance and the facility. | A_Lobby, A_SecurityBooth, B_MainCorridor |
| 5 | `A_Lockers` | 24 × 14 × 12 | Staff lockers; battery pack. | A_Lobby |
| 30 | `A_AdminOffice` | 28 × 24 × 12 | Administration; director's paperwork and personnel decisions. | A_Lobby |
| 31 | `A_AccessControl` | 16 × 10 × 12 | Restricted gate from the lobby to the freight wing. | A_Lobby, H_CargoCorridor |
| 80 | `J_DormitoryEast` | 26 × 24 × 12 | An east dormitory with bolted bunks and abandoned staff effects. | J_BunkHall |
| 81 | `J_DormitoryWest` | 30 × 24 × 12 | A second dormitory with a different bunk arrangement and damaged lockers. | J_BunkHall |
| 82 | `J_KitchenColdStore` | 34 × 24 × 14 | Food cold store serving the staff kitchen before the evacuation. | J_BunkHall |
| 83 | `J_MessHall` | 28 × 24 × 16 | Staff mess hall with overturned tables and a serving counter. | J_BunkHall |
| 84 | `J_ShowerBlock` | 32 × 24 × 12 | Communal washroom with cracked tile and stalled water pipes. | J_BunkHall |
| 85 | `J_LaundryRoom` | 36 × 24 × 14 | Laundry room with industrial washers and linen racks. | J_BunkHall |
| 86 | `J_StaffLounge` | 38 × 24 × 12 | A quiet lounge with an old sofa, table and dead wall display. | J_BunkHall |
| 87 | `J_QuartersAlpha` | 30 × 24 × 12 | Compact quarters assigned to the first research shift. | J_BunkHall |
| 88 | `J_QuartersBeta` | 30 × 24 × 12 | Compact quarters assigned to the overnight engineering shift. | J_BunkHall |
| 89 | `J_CommonRoom` | 30 × 24 × 14 | A shared common room with personal effects left in place. | J_BunkHall |
| 90 | `J_StorageCloset` | 32 × 24 × 10 | Household supply closet with empty shelves and a collapsed cart. | J_BunkHall |
| 91 | `J_QuietRoom` | 32 × 24 × 12 | A small quiet room intended for staff after long isolation shifts. | J_BunkHall |
| 92 | `J_BunkHall` | 224 × 12 × 16 | The staff housing spine, with sleeping rooms branching from both sides. | J_DormitoryEast, J_DormitoryWest, J_KitchenColdStore, J_MessHall, J_ShowerBlock, J_LaundryRoom, J_StaffLounge, J_QuartersAlpha, J_QuartersBeta, J_CommonRoom, J_StorageCloset, J_QuietRoom, J_Housekeeping, J_DutyOfficerRoom, A_Elevator |
| 93 | `J_Housekeeping` | 34 × 24 × 12 | Housekeeping store with a utility sink and sealed cleaning drums. | J_BunkHall |
| 94 | `J_DutyOfficerRoom` | 36 × 24 × 14 | Duty officer's room with a desk facing the residential corridor. | J_BunkHall |

## B — Corridors

| # | Room | Size | Purpose | Connections |
| -: | ---- | ---- | ------- | ----------- |
| 6 | `B_MainCorridor` | 120 × 16 × 12 | The spine of the station; main landmark; first sighting. | A_Checkpoint, B_Office101, B_Storage102, B_MonitorRoom, B_Records104, B_PowerRoom, B_Maintenance, B_BreakRoom, B_Infirmary, B_Junction |
| 7 | `B_Office101` | 28 × 18 × 12 | Research office; Dr. Hale's note. | B_MainCorridor |
| 8 | `B_Storage102` | 24 × 18 × 12 | General storage. | B_MainCorridor |
| 9 | `B_MonitorRoom` | 36 × 18 × 12 | Camera monitors; the radio receiver. | B_MainCorridor, B_ServiceTunnel |
| 10 | `B_Records104` | 32 × 18 × 12 | Day-to-day research records. | B_MainCorridor |
| 11 | `B_PowerRoom` | 36 × 22 × 12 | Emergency power: breaker 2 and the main lever. | B_MainCorridor, G_ServiceCorridor |
| 12 | `B_Maintenance` | 28 × 22 × 12 | Maintenance shop; breaker 3; battery pack. | B_MainCorridor, G_ServiceCorridor |
| 13 | `B_BreakRoom` | 32 × 22 × 12 | Staff break room; abandoned personal belongings. | B_MainCorridor |
| 14 | `B_Infirmary` | 24 × 22 × 12 | First-aid room on the main corridor. | B_MainCorridor |
| 15 | `B_Junction` | 28 × 24 × 14 | Crossing hall: north to the lab, south to comms, east to medical. | B_MainCorridor, B_NorthCorridor, B_SouthCorridor, E_MedCorridor |
| 16 | `B_NorthCorridor` | 12 × 48 × 12 | Route to the laboratory and the archives. | B_Junction, B_ServiceTunnel, C_Airlock, F_ArchiveCorridor, I_ConduitShaft |
| 17 | `B_SouthCorridor` | 12 × 40 × 12 | Route to the communication center. | B_Junction, D_OperatorOffice, D_Antechamber, G_ServiceCorridor, I_RelayWorkshop |
| 18 | `B_ServiceTunnel` | 64 × 8 × 10 | Shortcut loop behind the north rooms, opens with power. | B_MonitorRoom, B_NorthCorridor |
| 72 | `I_ConduitShaft` | 8 × 18 × 20 | Vertical conduit transfer bay linking electrical and ventilation runs. | B_NorthCorridor, C_Observation |
| 73 | `I_RelayWorkshop` | 8 × 12 × 12 | A maintenance bench for relay assemblies and field repairs. | B_SouthCorridor, D_Antechamber, G_ServiceCorridor, G_Ventilation |

## C — Laboratory

| # | Room | Size | Purpose | Connections |
| -: | ---- | ---- | ------- | ----------- |
| 19 | `C_Airlock` | 16 × 16 × 12 | Decontamination lock into the laboratory. | B_NorthCorridor, C_MainLab |
| 20 | `C_MainLab` | 60 × 48 × 16 | Main laboratory. | C_Airlock, C_SignalChamber, C_Archive, C_Observation, C_ColdStorage |
| 21 | `C_SignalChamber` | 28 × 28 × 14 | Shielded chamber where the signal was received. | C_MainLab, C_SignalAnalysis, C_Containment |
| 22 | `C_Archive` | 36 × 24 × 12 | Laboratory tape archive. | C_MainLab |
| 23 | `C_Observation` | 30 × 24 × 12 | Observation room over the laboratory. | C_MainLab, I_ConduitShaft |
| 24 | `C_ColdStorage` | 30 × 20 × 12 | Sample cold storage. | C_MainLab |
| 32 | `C_SignalAnalysis` | 28 × 24 × 12 | Signal analysis; frequency clues. | C_SignalChamber |
| 33 | `C_Containment` | 24 × 24 × 12 | Isolated containment room behind the signal chamber. | C_SignalChamber |
| 110 | `L_Cryogenics` | 24 × 20 × 18 | Cryogenic plant used to preserve signal-sensitive specimens. | L_ResearchSilo |
| 111 | `L_CognitiveTest` | 28 × 20 × 14 | A test chamber designed to measure perception under signal exposure. | L_ResearchSilo |
| 112 | `L_AnimalLab` | 32 × 20 × 14 | A restricted animal study room with empty observation cages. | L_ResearchSilo |
| 113 | `L_SignalArray` | 20 × 20 × 18 | A calibration bay for directional signal receiver arrays. | L_ResearchSilo |
| 114 | `L_FaradayCage` | 30 × 20 × 16 | Shielded Faraday enclosure used to isolate test equipment. | L_ResearchSilo |
| 115 | `L_PrototypeChamber` | 26 × 20 × 16 | Prototype workshop for a failed signal amplification device. | L_ResearchSilo |
| 117 | `L_AnomalyLab` | 28 × 20 × 18 | Anomaly lab where recorded readings stopped matching instruments. | L_ResearchSilo |
| 118 | `L_ResonanceRoom` | 32 × 20 × 16 | Resonance test room with suspended acoustic measurement panels. | L_ResearchSilo |
| 119 | `L_ContainmentAnnex` | 24 × 20 × 16 | Secondary containment annex for unstable experimental equipment. | L_ResearchSilo |
| 120 | `L_ExperimentControl` | 30 × 20 × 14 | Control room for the deep research experiment sequence. | L_ResearchSilo |
| 122 | `L_TestChamber` | 32 × 20 × 20 | A modular test chamber with adjustable observation positions. | L_ResearchSilo |
| 123 | `L_ResearchSilo` | 32 × 140 × 22 | A long shielded research gallery extending north from the deep archive. | F_DeepArchive, L_Cryogenics, L_AnomalyLab, L_CognitiveTest, L_ResonanceRoom, L_AnimalLab, L_ContainmentAnnex, L_SignalArray, L_ExperimentControl, L_FaradayCage, L_SpecimenArchive, L_PrototypeChamber, L_TestChamber, L_ObservationVault, L_FieldLab |
| 124 | `L_FieldLab` | 26 × 20 × 16 | A field lab for comparing raw sensor recordings with station data. | L_ResearchSilo |

## D — CommCenter

| # | Room | Size | Purpose | Connections |
| -: | ---- | ---- | ------- | ----------- |
| 25 | `D_OperatorOffice` | 30 × 22 × 12 | Radio operator's office; battery pack. | B_SouthCorridor |
| 26 | `D_Antechamber` | 20 × 18 × 12 | Security-code door into the communication center. | B_SouthCorridor, D_CommCenter, I_RelayWorkshop |
| 27 | `D_CommCenter` | 64 × 56 × 16 | Main communication room; central computer. | D_Antechamber, D_ServerRoom, D_RadioMast, D_RadioControl |
| 28 | `D_ServerRoom` | 28 × 28 × 12 | Signal recording servers. | D_CommCenter |
| 29 | `D_RadioMast` | 28 × 28 × 16 | Base of the antenna mast. | D_CommCenter |
| 34 | `D_RadioControl` | 24 × 24 × 12 | Radio control room; frequency calibration. | D_CommCenter |

## E — Medical

| # | Room | Size | Purpose | Connections |
| -: | ---- | ---- | ------- | ----------- |
| 35 | `E_MedCorridor` | 60 × 12 × 12 | Medical wing corridor. | B_Junction, E_MedReception, E_Examination, E_QuarantineCorridor |
| 36 | `E_MedReception` | 28 × 22 × 12 | Medical reception; staff examination logs. | E_MedCorridor |
| 37 | `E_Examination` | 32 × 22 × 12 | Examination room for staff exposed to the signal. | E_MedCorridor |
| 38 | `E_QuarantineCorridor` | 40 × 12 × 12 | Sealed quarantine corridor. | E_MedCorridor, E_PatientRoom, E_IsolationChamber, M_DamagedCrossing |
| 39 | `E_PatientRoom` | 28 × 22 × 12 | Patient room under observation. | E_QuarantineCorridor |
| 40 | `E_IsolationChamber` | 28 × 28 × 14 | Isolation chamber at the end of quarantine. | E_QuarantineCorridor, E_Morgue, M_QuarantineOverflow |
| 56 | `E_Morgue` | 40 × 28 × 12 | Body storage; autopsy records. | E_IsolationChamber, E_Pharmacy, K_InfectionControl, M_SpillResponse |
| 57 | `E_Pharmacy` | 40 × 14 × 12 | Medication dispensary; battery, medkits. | E_Morgue, E_Surgery |
| 58 | `E_Surgery` | 40 × 22 × 14 | Operating theater; surgical log puzzle. | E_Pharmacy |
| 95 | `K_Triage` | 24 × 20 × 14 | Triage bay where exposed staff were sorted by symptom severity. | K_InfectionControl |
| 96 | `K_ImagingSuite` | 24 × 20 × 16 | Imaging suite with a shielded diagnostic gantry. | K_InfectionControl |
| 97 | `K_XRayControl` | 24 × 24 × 12 | Lead-lined control booth overlooking the imaging suite. | K_InfectionControl |
| 98 | `K_BloodLab` | 24 × 28 × 12 | Blood analysis laboratory with a refrigerated sample station. | K_InfectionControl |
| 99 | `K_SterileSupply` | 24 × 22 × 12 | Sterile supply room with sealed cabinets and wrapped instrument trays. | K_InfectionControl |
| 100 | `K_RehabRoom` | 24 × 24 × 14 | A rehabilitation room with support rails and a damaged exercise cycle. | K_InfectionControl |
| 101 | `K_DentalBay` | 24 × 26 × 12 | Dental treatment bay abandoned mid-procedure. | K_InfectionControl |
| 102 | `K_RecoveryWard` | 24 × 30 × 16 | Recovery ward with two beds divided by privacy screens. | K_InfectionControl |
| 103 | `K_InfectionControl` | 168 × 12 × 12 | The clean-side medical corridor and contamination-control checkpoint. | E_Morgue, K_ImagingSuite, K_Triage, K_XRayControl, K_RehabRoom, K_BloodLab, K_CleanRoom, K_SterileSupply, K_TreatmentBay, K_DentalBay, K_DeconRoom, K_RecoveryWard, K_ObservationWard, K_MedRecords, K_AutoclaveRoom |
| 104 | `K_CleanRoom` | 24 × 28 × 14 | A small clean room for preparing sealed medical equipment. | K_InfectionControl |
| 105 | `K_MedRecords` | 24 × 24 × 12 | Medical records station holding treatment histories and exposure charts. | K_InfectionControl |
| 106 | `K_TreatmentBay` | 24 × 22 × 14 | General treatment bay with a trolley, monitor and instrument stand. | K_InfectionControl |
| 107 | `K_DeconRoom` | 24 × 26 × 14 | Decontamination room with floor drains and a disabled wash cycle. | K_InfectionControl |
| 108 | `K_ObservationWard` | 24 × 30 × 16 | Observation ward with one-way viewing panels facing patient spaces. | K_InfectionControl |
| 109 | `K_AutoclaveRoom` | 24 × 24 × 14 | Instrument sterilization room with a heavy pressure vessel. | K_InfectionControl |
| 131 | `M_QuarantineOverflow` | 28 × 28 × 14 | Overflow quarantine space hastily divided by portable barriers. | M_DamagedCrossing, E_IsolationChamber, M_SpillResponse |
| 137 | `M_SpillResponse` | 40 × 28 × 14 | A response station for containing chemical and coolant spills. | M_QuarantineOverflow, E_Morgue |
| 138 | `M_DamagedCrossing` | 40 × 28 × 18 | A damaged crossing with exposed supports and alternate routes around debris. | E_QuarantineCorridor, M_QuarantineOverflow |

## F — Archives

| # | Room | Size | Purpose | Connections |
| -: | ---- | ---- | ------- | ----------- |
| 41 | `F_ArchiveCorridor` | 84 × 10 × 12 | Archive wing corridor. | B_NorthCorridor, F_DocumentArchive, F_TapeStorage, F_PersonnelRecords |
| 42 | `F_DocumentArchive` | 32 × 26 × 12 | Paper archive. | F_ArchiveCorridor, F_RestrictedArchive |
| 43 | `F_TapeStorage` | 32 × 26 × 12 | Audio tape storage; recordings. | F_ArchiveCorridor, F_DeepArchive |
| 44 | `F_PersonnelRecords` | 28 × 28 × 12 | Personnel files. | F_ArchiveCorridor, F_ServerBackup |
| 45 | `F_RestrictedArchive` | 32 × 26 × 12 | Restricted archive behind a code lock. | F_DocumentArchive, F_DeepArchive, F_ServerBackup |
| 59 | `F_DeepArchive` | 32 × 26 × 12 | Classified documents; security clearance puzzle. | F_TapeStorage, F_RestrictedArchive, L_ResearchSilo |
| 60 | `F_ServerBackup` | 28 × 40 × 12 | Offline server backup; data recovery. | F_PersonnelRecords, F_RestrictedArchive |
| 116 | `L_ObservationVault` | 32 × 20 × 14 | Sealed observation vault with a narrow reinforced viewing slit. | L_ResearchSilo |
| 121 | `L_SpecimenArchive` | 22 × 20 × 14 | Cold specimen archive with numbered sample cabinets. | L_ResearchSilo |

## G — Power

| # | Room | Size | Purpose | Connections |
| -: | ---- | ---- | ------- | ----------- |
| 46 | `G_ServiceCorridor` | 128 × 10 × 12 | Service corridor of the power wing; shortcut to the south corridor. | B_PowerRoom, B_Maintenance, B_SouthCorridor, G_GeneratorHall, G_ElectricalControl, G_Ventilation, I_RelayWorkshop |
| 47 | `G_GeneratorHall` | 48 × 36 × 16 | Main generator hall. | G_ServiceCorridor, G_PipeTunnel, G_TransformerRoom, I_TransitJunction |
| 48 | `G_ElectricalControl` | 32 × 26 × 12 | Electrical control room; subsystem switchgear. | G_ServiceCorridor |
| 49 | `G_Ventilation` | 32 × 28 × 14 | Ventilation plant. | G_ServiceCorridor, G_FuelStorage, I_RelayWorkshop |
| 50 | `G_PipeTunnel` | 36 × 10 × 10 | Pipe tunnel to the freight wing. | G_GeneratorHall, H_CargoCorridor, I_TransitJunction |
| 61 | `G_FuelStorage` | 28 × 22 × 12 | Diesel fuel tanks; fuel gauge puzzle. | G_Ventilation |
| 62 | `G_TransformerRoom` | 48 × 14 × 12 | High-voltage transformers; breaker puzzle. | G_GeneratorHall, I_HeatExchanger |
| 68 | `I_HeatExchanger` | 36 × 24 × 14 | A scarred heat-exchange bay with insulated pipe runs. | I_TransitJunction, G_TransformerRoom, H_ObservationChamber |
| 78 | `I_TransitJunction` | 36 × 24 × 16 | A broad junction between the cargo pipe tunnel and the generator hall. | H_CargoCorridor, G_PipeTunnel, G_GeneratorHall, I_HeatExchanger |

## H — Containment

| # | Room | Size | Purpose | Connections |
| -: | ---- | ---- | ------- | ----------- |
| 51 | `H_CargoCorridor` | 16 × 80 × 14 | Cargo corridor of the freight wing. | A_AccessControl, G_PipeTunnel, H_FreightElevator, H_Checkpoint, I_TransitJunction |
| 52 | `H_FreightElevator` | 20 × 20 × 14 | Freight elevator; final extraction route. | H_CargoCorridor, I_BulkheadService |
| 53 | `H_Checkpoint` | 24 × 20 × 12 | Restricted-access checkpoint before containment. | H_CargoCorridor, H_ObservationChamber, H_ContainmentCells |
| 54 | `H_ObservationChamber` | 36 × 28 × 12 | Observation chamber facing the signal source. | H_Checkpoint, H_SignalSource, I_HeatExchanger |
| 55 | `H_SignalSource` | 52 × 52 × 20 | The signal source. | H_ObservationChamber, H_ResearchLab |
| 63 | `H_ContainmentCells` | 16 × 40 × 14 | Multiple isolation cells; prisoner logs. | H_Checkpoint, M_BreachCorridor |
| 64 | `H_ResearchLab` | 48 × 52 × 16 | Signal research; final lore documents. | H_SignalSource, N_SignalDescent |
| 65 | `I_BulkheadService` | 12 × 20 × 12 | A reinforced service vestibule with a manually operated bulkhead drive. | I_PumpGallery, H_FreightElevator |
| 66 | `I_PumpGallery` | 16 × 200 × 14 | A straight service gallery linking the freight-side machinery rooms. | I_BulkheadService, I_CoolingPlant, I_CableVault, I_WaterTreatment, I_SumpRoom, I_CompressorBay, I_FilterRoom, I_SteamControl, I_ValveHall, I_GratingCatwalk |
| 67 | `I_CoolingPlant` | 32 × 20 × 16 | Cooling plant with paired heat exchangers and a local pressure panel. | I_PumpGallery |
| 69 | `I_CableVault` | 28 × 20 × 12 | Cable vault where bundled power lines descend into the lower station. | I_PumpGallery |
| 70 | `I_WaterTreatment` | 36 × 20 × 14 | Water treatment room with a settling tank and residue filters. | I_PumpGallery |
| 71 | `I_SumpRoom` | 30 × 20 × 12 | Low sump chamber with a service pump and a shallow drainage channel. | I_PumpGallery |
| 74 | `I_CompressorBay` | 24 × 20 × 16 | Compressed-air machinery bay with a wall-mounted distribution manifold. | I_PumpGallery |
| 75 | `I_FilterRoom` | 34 × 20 × 12 | Dust and chemical filter room with oversized removable cartridges. | I_PumpGallery |
| 76 | `I_SteamControl` | 26 × 20 × 14 | A steam control station with pressure gauges and manual valves. | I_PumpGallery |
| 77 | `I_ValveHall` | 32 × 20 × 18 | Valve hall separating coolant, waste water and fire-suppression lines. | I_PumpGallery |
| 79 | `I_GratingCatwalk` | 36 × 20 × 20 | A grated transfer bay above a deep drainage trench. | I_PumpGallery |
| 125 | `M_FloodedPassage` | 32 × 20 × 12 | A shallow flooded passage marked by waterline stains and debris. | M_BreachCorridor |
| 126 | `M_SubsidenceHall` | 28 × 20 × 16 | A settling hall with cracked supports and a dropped ceiling line. | M_BreachCorridor |
| 127 | `M_RedSector` | 26 × 20 × 14 | A sealed emergency sector lit only by its remaining warning circuit. | M_BreachCorridor |
| 128 | `M_RubbleTunnel` | 24 × 20 × 12 | A partially collapsed service tunnel with a clear path through rubble. | M_BreachCorridor |
| 129 | `M_EmergencyShelter` | 30 × 20 × 14 | A temporary shelter assembled during the first containment failure. | M_BreachCorridor |
| 130 | `M_ServiceCollapse` | 26 × 20 × 16 | A damaged maintenance bay with fallen panels along one wall. | M_BreachCorridor |
| 132 | `M_LowWaterPump` | 32 × 20 × 12 | A low pump room draining the station's lowest damaged sector. | M_BreachCorridor |
| 133 | `M_BreachCorridor` | 16 × 120 × 14 | A reinforced corridor with a patched breach in its outer shell. | H_ContainmentCells, M_FloodedPassage, M_SubsidenceHall, M_RubbleTunnel, M_EmergencyShelter, M_ServiceCollapse, M_LowWaterPump, M_RedSector, M_ShelterStore, M_AbandonedDorm, M_SealedStairwell, M_RubbleBay |
| 134 | `M_ShelterStore` | 32 × 20 × 12 | Emergency stores stripped of most food and medical supplies. | M_BreachCorridor |
| 135 | `M_AbandonedDorm` | 28 × 20 × 14 | A dormitory abandoned before its occupants could collect their belongings. | M_BreachCorridor |
| 136 | `M_SealedStairwell` | 24 × 20 × 20 | A stairwell sealed after structural movement below the landing. | M_BreachCorridor |
| 139 | `M_RubbleBay` | 30 × 20 × 16 | A quiet rubble bay where the emergency lights still hold steady. | M_BreachCorridor |
| 140 | `N_SignalDescent` | 280 × 12 × 18 | The main signal transfer corridor leading east from the original source lab. | H_ResearchLab, N_DeepCore, N_ObservationRing, N_ColdVault, N_CentralArray, N_ResonanceCore, N_ExperimentPit, N_SignalLocus, N_LastControl, N_ContainmentLock, N_FinalAirlock |
| 141 | `N_DeepCore` | 40 × 24 × 24 | A deep equipment core built around the earliest recorded signal source. | N_SignalDescent |
| 142 | `N_ResonanceCore` | 40 × 28 × 22 | A resonant chamber where the signal pattern repeats without a transmitter. | N_SignalDescent |
| 143 | `N_ObservationRing` | 40 × 24 × 20 | A ring-shaped observation bay facing the sealed core chamber. | N_SignalDescent |
| 144 | `N_ColdVault` | 40 × 24 × 16 | A cold vault holding the station's first physical signal recordings. | N_SignalDescent |
| 145 | `N_ExperimentPit` | 40 × 28 × 24 | A sunken experiment bay with a safe perimeter path around the pit. | N_SignalDescent |
| 146 | `N_CentralArray` | 40 × 24 × 24 | The central array that distributed the signal through the facility. | N_SignalDescent |
| 147 | `N_SignalLocus` | 40 × 28 × 22 | The strongest measured point of the signal, with no known power feed. | N_SignalDescent |
| 148 | `N_LastControl` | 40 × 28 × 16 | The final manual control station for the core containment system. | N_SignalDescent |
| 149 | `N_ContainmentLock` | 40 × 28 × 18 | A reinforced containment lock protecting the evacuation route. | N_SignalDescent |
| 150 | `N_FinalAirlock` | 32 × 24 × 18 | The terminal airlock leading to the lower lift shaft. | N_SignalDescent |
