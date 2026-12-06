# NEXT_SESSION_PROMPT.md

## Exact Continuation Instruction

**Resume from**: STAGE 9 - Doors & Interactive World

**Current State**:
- Project audit complete, tracking files created
- STAGE 1 (Audit) ✅, STAGE 2 (Critical Bugs) ✅, STAGE 3 (Audio Pipeline) ✅, STAGE 4 (Monster AI) ✅, STAGE 5 (Monster Models & Animations) ✅
- STAGE 6.1 Room Audit & Coverage Matrix ✅ COMPLETE
- STAGE 6.2 Eliminate Empty Rooms ✅ COMPLETE (36 props added, tests pass)
- STAGE 6.3 Add New Rooms ✅ COMPLETE (9 new rooms, 17 connections, tests pass)
- STAGE 6.4 Room Connectivity & Navigation ✅ COMPLETE (all verified)
- STAGE 6.5 Map Generation Validation ✅ COMPLETE (3384/3384 checks pass)
- STAGE 7.1 Lighting Profiles per Area ✅ COMPLETE (9 areas in AtmosphereConfig)
- STAGE 7.2 Environmental Effects ✅ COMPLETE (dust, sparks, fog, flicker, machinery, steam in AtmosphereController)
- STAGE 7.3 Materials & Geometry ✅ COMPLETE (Builder.luau enhanced with per-room floors, per-area walls, ceiling details)
- STAGE 7.4 Room-Specific Visual Identity ✅ COMPLETE (decals, signage, ceiling details in Builder/Layout)
- STAGE 7.5 Atmosphere & Color Correction ✅ COMPLETE (per-area CC/bloom with smooth transitions)
- STAGE 8.1 New Task Categories ✅ COMPLETE (6 categories in ObjectiveConfig)
- STAGE 8.2 Objective Structure ✅ COMPLETE (47 objectives, sequential progression via ObjectiveService)
- STAGE 8.3 Whole-Map Objective Coverage ✅ COMPLETE (47 objectives across 64 rooms, OBJECTIVE_COVERAGE_MATRIX.md)
- STAGE 8.4 Objective Feedback System ✅ COMPLETE (HudController with 7 states, category colors, pulse, progress bar, late-joiner sync, Notify events)
- STAGE 8.5 Puzzle Expansion ✅ COMPLETE (power, frequency, security, radio, documents, access control)
- All 64 rooms documented in ROOM_COVERAGE_MATRIX.md and OBJECTIVE_COVERAGE_MATRIX.md
- Audio assets BLOCKED (empty IDs) - pipeline works with placeholders
- Monster models BLOCKED (need rigged models from project owner/artist) - procedural placeholders work

---

## Completed: STAGE 8 Summary (Full)

### STAGE 8.1: New Task Categories - COMPLETE
6 categories defined in ObjectiveConfig.luau across 47 objectives:
- **Power** (9): Breaker sequence, fuel system, transformer load, generator, switchgear, ventilation
- **Research** (15): Signal analysis, frequency calibration, tape playback, document recovery, data recovery, logs
- **Security** (7): Access codes, keypad entry, containment override, checkpoints, restricted archives
- **Communication** (6): Radio tuning, antenna alignment, mast climb, server access, transmissions
- **Exploration** (7): Area discovery, vantage points, hidden caches, room traversal, escape
- **Cooperative** (3): Multi-player switches, simultaneous actions, role-specific tasks (AlignAntenna, breaker sequence)

### STAGE 8.2: Objective Structure - COMPLETE
- 47 objectives (expanded from 8) with unique ID, text, hint, category in ObjectiveConfig.luau
- Sequential mission progression enforced by ObjectiveService (TLS_Objective attribute on ReplicatedStorage)
- Late-joiner sync via attribute replication (1-based index)
- SliceDirector integration with HorrorDirector escalation (RestorePower→Aware, InvestigateRadio→Hunting, TraceSignal→Hostile, ReachCommCenter→FinalPursuit)
- Milestone memory for early/out-of-order completions; skipped if object missing

### STAGE 8.3: Whole-Map Objective Coverage - COMPLETE
- OBJECTIVE_COVERAGE_MATRIX.md created with full mapping
- 48/64 rooms have direct objectives (16 transit corridors intentionally light)
- All 8 facility areas covered
- 50+ new interaction handlers in SliceDirector (evaluateZonesExtended for new areas)
- 50+ new runtime props in PropList for 9 new rooms
- Room purposes updated in Layout.luau v5

### STAGE 8.4: Objective Feedback System - COMPLETE
- **HudController.luau** created: horror-themed objective HUD
- 7 states: Available/InProgress/Completed/Failed/Locked/Optional/Discovered with distinct colors/prefixes
- Category color coding (Power=orange, Research=blue, Security=red, Communication=green, Exploration=amber, Cooperative=purple)
- Progress bar showing mission completion percentage
- Pulse animation on objective completion
- Smooth fade in/out transitions (0.3-0.4s)
- Phase-aware visibility (hidden in Lobby/Loading/Intro/Ending)
- Late-joiner sync via TLS_Objective attribute on ReplicatedStorage
- NetService "Notify" event with kind="objective" for audio cues on completion
- Auto-loaded via Loader from Controllers folder

### STAGE 8.5: Puzzle Expansion - COMPLETE
- **Power sequence**: 4 breakers (randomized order from memo) + main lever + transformer breaker (breaker 4 in G_TransformerRoom)
- **Frequency puzzle**: SignalAnalysis console trace → RadioMast antenna alignment → SignalMeter verification
- **Security codes**: Observation keypad → Containment access, RestrictedArchive terminal → DeepArchive security terminal
- **Radio**: RadioControl desk calibration → RadioMast climb & alignment (cooperative)
- **Documents**: 15+ document types (incident log, memo, admin records, autopsy report, surgical log, classified doc, prisoner log, final log, backup tape, transcripts)
- **Access control**: Access terminal, breaker panels, valves/gauges, cooling system, dispensing terminal, temperature control

**Validation**: All tests pass - tests/map.luau 3384/3384, tests/props.luau 487/487, tests/copy.luau 102/102. Static analysis clean.

---

## Immediate Next Steps

### STAGE 9: Doors & Interactive World - NEXT

**9.1 Door Visual Improvements**
- Industrial facility doors (not placeholder bars)
- Door frames with proper materials per area
- Powered (cyan glow) and locked (red glow) states

**9.2 Door Animation & Sound**
- Open/close/lock animations via TweenService
- Positional audio for door operations
- Integration with AudioService

**9.3 Door State Visualization**
- States: Locked/Unpowered/Sealed/Opening/Open/Closing
- Visual indicators on door (lights, decals, particle effects)
- Interaction prompts change based on state

**9.4 Interactive Object Polish**
- Terminals: screen glow, keyboard input visualization
- Radios: frequency dial, signal strength meter
- Breakers: lever animation, position indicator
- Keypads: button press feedback, code display
- Documents: page turn animation, scroll
- Equipment: button lights, status displays
- Storage: lid/door animations

---

## Files to Have Open
1. `src/ServerStorage/DevTools/MapGenerator/Builder.luau` - Door/frame generation
2. `src/ServerStorage/DevTools/MapGenerator/Layout.luau` - Door definitions in passages
3. `src/ReplicatedStorage/Config/InteractionConfig.luau` - Interaction distances, types
4. `src/ServerScriptService/Systems/InteractionSystem.luau` - Server-side interaction handling
5. `src/StarterPlayer/StarterPlayerScripts/Controllers/InteractionController.luau` - Client-side interaction prompts
6. `src/ReplicatedStorage/Shared/Net.luau` - Door state sync events
7. `src/ServerScriptService/Systems/AudioService.luau` - Door sounds

## Validation Commands
```bash
# Run static analysis
scripts/check.sh

# Run unit tests (if Luau CLI available)
luau tests/map.luau
luau tests/props.luau
luau tests/copy.luau
```

## Success Criteria for Next Session
- [ ] Door models in Builder.luau with area-appropriate materials
- [ ] Door animations (open/close/lock) with sound
- [ ] Door state visualization (locked/unpowered/sealed/open)
- [ ] Interactive object polish (terminals, radios, breakers, keypads, documents)
- [ ] Update GLOBAL_TASK_TRACKER.md with STAGE 9 progress
- [ ] Update GLOBAL_CHANGELOG.md with changes made
- [ ] Update NEXT_SESSION_PROMPT.md for next session (STAGE 10)
- [ ] Update GLOBAL_DEVELOPMENT_STATE.md

---

## Notes
- Audio assets remain BLOCKED (waiting on project owner) - pipeline works with empty IDs
- Monster models remain BLOCKED - AnimationController works with procedural placeholders
- Map blockout complete and validated (64 rooms, 8 areas, 70 connections)
- Original 29 rooms and 30 connections in Layout.luau are PINNED by checksums in tests/map.luau - must never move
- Expand only by appending rooms after the pinned ones
- All code changes must maintain `--!strict` and pass `scripts/check.sh`
- Next stages: STAGE 10 (UI & Player Feedback), STAGE 11 (Multiplayer & Performance), STAGE 12 (Full Mission Validation), STAGE 13 (Final Audit & Documentation)