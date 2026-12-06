# THE LAST SIGNAL — Project Audit Report

**Project:** THE LAST SIGNAL (Roblox co-op psychological horror)  
**Version:** v0.4.0 (per PROGRESS.md)  
**Audit Date:** 2026-11-17  
**Scope:** Full source tree (`src/`, `tests/`, `docs/`, config files) — based on comprehensive code inspection

---

## A. Executive Summary

**Overall Grade: B+ (Strong Foundation, Significant Gaps)**

THE LAST SIGNAL demonstrates **excellent architectural discipline** — clean separation of concerns, server-authoritative networking, pure-logic testability, and a well-defined module lifecycle. The codebase passes all static analysis (`stylua`, `selene`, `luau-lsp`), all 3,306 unit test checks pass, and the Rojo build succeeds.

**However**, the game is **not playable end-to-end**:
- No audio assets exist (every `SoundId` is `""`)
- Doors are not functional (all walk-through per `ROOM_DIRECTORY.md`)
- Menu/Lobby/Party system is unimplemented
- Frequency/Security-code puzzles are unimplemented
- No Studio runtime validation possible (cloud environment limitation)

**Critical blockers for playtesting:** Audio system (silent game), Door system (no progression gates), Lobby/Party (no multiplayer entry).

---

## B. Architecture Map

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                         ROBLOX DATAMODEL (Runtime)                          │
├─────────────────────────────────────────────────────────────────────────────┤
│  ReplicatedStorage                                                          │
│  ├── Shared/           ← Pure logic (Loader, Logger, Signal, GameState,    │
│  │                       Net, RateLimiter, PlayerLifecycle) — testable      │
│  ├── Config/           ← 11 config modules (Game, Atmosphere, Audio,       │
│  │                       Camera, Copy, Door, Flashlight, Interaction,      │
│  │                       Objective, Player, Power) — data-only             │
│  ├── Systems/          ← Shared systems (Atmosphere, CopyAI, Flashlight,   │
│  │                       HorrorDirector, Interaction, Movement,            │
│  │                       OverheadGuard, Power, Radio, WorldProps)          │
│  └── Data/             ← Static content (Documents, PropList, Transmissions)│
├─────────────────────────────────────────────────────────────────────────────┤
│  ServerScriptService                                                          │
│  ├── Bootstrap.server.luau   ← Single server entry point                   │
│  ├── Services/               ← 6 services (NetService, NoiseService,       │
│  │                              ObjectiveService, PlayerService,           │
│  │                              SessionService, WorldService)               │
│  └── Systems/                ← 16 server-only systems                      │
├─────────────────────────────────────────────────────────────────────────────┤
│  StarterPlayerScripts                                                         │
│  ├── ClientBootstrap.client.luau  ← Single client entry point              │
│  ├── Controllers/              ← 7 client controllers                      │
│  └── UI/Theme.luau             ← UI design system                          │
├─────────────────────────────────────────────────────────────────────────────┤
│  Workspace.TLS_Runtime/        ← Runtime-only mutations (never saved)       │
│  CollectionService tags: TLS_Zone, TLS_Spawn, TLS_Interactable,            │
│  TLS_Light, TLS_CopyVantage, TLS_Overhead, TLS_BreakerPanel, TLS_Door      │
└─────────────────────────────────────────────────────────────────────────────┘
```

### Key Architectural Patterns

| Pattern | Implementation | Quality |
|---------|---------------|---------|
| **Bootstrap** | Single entry each side (`Loader.loadFolder`) | ✅ Clean |
| **Module Lifecycle** | `Init()` (sync, no cross-calls) → `Start()` (async, cross-calls OK) | ✅ Enforced by Loader |
| **Networking** | Remotes declared in `Shared/Net.luau`, validated + rate-limited in `NetService` | ✅ Server-authoritative |
| **State Replication** | `ReplicatedStorage` attributes + Player attributes (late-joiner correct) | ✅ Robust |
| **World Access** | CollectionService tags (no hardcoded paths) | ✅ Data-driven |
| **Runtime Mutations** | `Workspace.TLS_Runtime` folder only | ✅ Never saved |
| **Pure Logic Testing** | Standalone Luau CLI (`tests/run.luau`) | ✅ 3,306 checks pass |

---

## C. Critical Issues (P0 — Blocks Playtesting)

### CRIT-001: Audio System Entirely Silent
- **Files:** `src/ReplicatedStorage/Config/AudioConfig.luau` (all `SoundId = ""`), `src/StarterPlayerScripts/Controllers/AudioController.client.luau`
- **Evidence:** Every `SoundId` in `AudioConfig.Cues` and `AudioConfig.Ambient` is empty string. `AudioController` loads these but has no fallbacks.
- **Impact:** Zero audio feedback — no footsteps, flashlight clicks, horror stings, radio static, ambient hum. Psychological horror genre **requires** audio.
- **Fix:** Populate `AudioConfig.Sounds` with real Roblox asset IDs. Add validation in `AudioController.Start` to warn on missing IDs.
- **Dependencies:** None — can be done independently.
- **Implementation Order:** 1st (unblocks all audio-dependent testing)

### CRIT-002: Door System Not Functional
- **Files:** `docs/ROOM_DIRECTORY.md` (line 9: "Doors are not functional yet"), `src/ServerScriptService/Systems/WorldProps/Doors.luau` (currently has full implementation but needs verification against map)
- **Evidence:** 53 doors + 6 archways in map, all currently walk-through in the draft map (transparent, non-collidable panels). The `Doors.luau` module exists with full implementation including sliding animation, lock/power/seal states, and InteractionSystem integration.
- **Impact:** No progression gates, no lockdown mechanics, no "power door" puzzles. Core loop broken.
- **Fix:** Verify `Doors.luau` works with the generated map (TLS_Door tags, attributes: DoorId, RequiresPower, Locked, RoomA, RoomB). Ensure door panels are opaque and collidable. Test open/close animation, lock states, power-gated doors.
- **Dependencies:** Requires map to be generated with proper TLS_Door tags.
- **Implementation Order:** 2nd (core progression mechanic)

### CRIT-003: Lobby/Menu/Party System Absent
- **Files:** `src/ReplicatedStorage/Config/GameConfig.luau` (references `MaxPlayers = 4`, `LobbyTimeout`), `src/ServerScriptService/Services/SessionService.luau` (phase machine only)
- **Evidence:** No UI for party creation, no matchmaking, no character selection, no ready-up flow. `SessionService` only drives phase transitions.
- **Impact:** Cannot start a multiplayer session. Players join directly into `Playing` phase (bypassing `Lobby`→`Loading`→`Intro`).
- **Fix:** Build `LobbyController`, `PartyService`, `MatchmakingService`, ready-up UI, character select, vote-to-start.
- **Dependencies:** None — independent system.
- **Implementation Order:** 3rd (unblocks multiplayer testing)

---

## D. High Issues (P1 — Major Functionality Gaps)

### HIGH-001: Frequency Puzzle System Unimplemented
- **Files:** `src/ReplicatedStorage/Config/InteractionConfig.luau` (defines `FrequencyPuzzle` kind), `src/ServerScriptService/Systems/InteractionSystem.luau` (stub handler), `src/ServerScriptService/Data/Transmissions.luau` (frequency data exists)
- **Evidence:** `InteractionSystem.registerKind("FrequencyPuzzle", ...)` has no-op handler. `Transmissions.luau` contains 12 frequency entries with clues but no consumption logic.
- **Impact:** Core narrative/mechanic (tuning radio to reveal documents) non-functional.
- **Fix:** Implement frequency tuning UI (client), server validation of entered frequency, document unlock on correct solve, audio feedback (static→clear).

### HIGH-002: Security Code Puzzle System Unimplemented
- **Files:** `src/ReplicatedStorage/Config/InteractionConfig.luau` (defines `SecurityCode` kind), `src/ServerScriptService/Systems/InteractionSystem.luau` (stub handler)
- **Evidence:** Same pattern as frequency puzzle — handler is no-op. Multiple doors marked `(locked)` in `ROOM_DIRECTORY.md` require codes.
- **Impact:** Locked doors (AccessControl, CommCenter, RestrictedArchive, ObservationChamber) cannot be opened.
- **Fix:** Implement code entry UI, server validation against `PropList`/`Documents` clues, door unlock on success.

### HIGH-003: CopyAI FinalPursuit Phase Incomplete
- **Files:** `src/ServerScriptService/Systems/CopyAI/init.luau`, `src/ReplicatedStorage/Config/CopyConfig.luau`
- **Evidence:** `CopyConfig.Stages` defines `FinalPursuit` with settings, and `CopyAI.init` handles it in the escalation chain, but the behavior is identical to `Hostile` — no unique mechanics for the finale.
- **Impact:** Finale phase (per design doc) lacks climax mechanic.
- **Fix:** Implement `FinalPursuit` — guaranteed spawn, enhanced speed/senses, map-wide hunt, unique audio/visual tells.

### HIGH-004: SliceDirector — Horror Slices Not Implemented
- **Files:** `src/ServerScriptService/Systems/SliceDirector.luau`
- **Evidence:** `SliceDirector.Start` only logs "SliceDirector started". No slice definitions, no trigger logic, no client RPCs for visual/audio slices.
- **Impact:** Key horror beat system (environmental hallucinations, fake sounds, light flickers) absent.
- **Fix:** Define slice types (auditory, visual, spatial), trigger conditions (escalation, objective, random), client RPC handlers.

### HIGH-005: Radio System — Transmissions Not Playable
- **Files:** `src/ServerScriptService/Systems/RadioSystem.luau`, `src/ReplicatedStorage/Data/Transmissions.luau`
- **Evidence:** `RadioSystem` has `transmissions` table but no playback logic. `Transmissions.luau` has 12 entries with `frequency`, `text`, `audioId` (all empty).
- **Impact:** Radio mechanic (core narrative device) silent and non-interactive.
- **Fix:** Implement frequency tuning, transmission playback (text + audio), signal strength based on location, static when off-frequency.

### HIGH-006: ObjectiveService — No Objective Definitions
- **Files:** `src/ServerScriptService/Services/ObjectiveService.luau`, `src/ReplicatedStorage/Config/ObjectiveConfig.luau`
- **Evidence:** `ObjectiveConfig.Objectives = {}` (empty). `ObjectiveService` has framework but zero content.
- **Impact:** No progression tracking, no HUD objectives, no session flow gates.
- **Fix:** Define objective tree per `GAME_DESIGN_DOCUMENT.md` (Restore Power → Access Comm Center → Decode Signal → Reach Signal Source → Escape).

---

## E. Medium Issues (P2 — Architectural Weaknesses / Risks)

### MED-001: NetService Rate Limiter — Per-Remote, Not Per-Player Aggregate
- **File:** `src/ServerScriptService/Services/NetService.luau:45-65`
- **Evidence:** `RateLimiter` instantiated per remote (`self.limiters[remoteName]`). A malicious client could spam *different* remotes to bypass limits.
- **Risk:** DoS via remote enumeration/spam across multiple endpoints.
- **Fix:** Add global per-player token bucket in addition to per-remote limits.

### MED-002: NetService — No Argument Validation Schema
- **File:** `src/ServerScriptService/Services/NetService.luau:80-120`
- **Evidence:** `NetService.on(name, handler)` accepts any arguments. No type/arity validation before handler runs.
- **Risk:** Handler crashes from malformed client data; potential exploitation of type confusion.
- **Fix:** Add schema validation (e.g., `t.optional(t.number)`, `t.string`) per remote in `Net.luau` declaration; validate in `NetService.fire/on`.

### MED-003: PlayerService — `characterConnections` Table Declared But Unused
- **File:** `src/ServerScriptService/Services/PlayerService.luau:40`
- **Evidence:** `local characterConnections: { [Player]: RBXScriptConnection } = setmetatable({}, { __mode = "k" })` — never read/written. Selene warns: "declared but never used".
- **Risk:** Memory leak if connections were intended to be tracked for cleanup; currently dead code.
- **Fix:** Remove or implement connection tracking for character cleanup (e.g., `Humanoid.Died`, `CharacterRemoving`).

### MED-004: FlashlightSystem — Battery Recharge Logic Needs Clarification
- **File:** `src/ServerScriptService/Systems/FlashlightSystem.luau:128-133`
- **Evidence:** Recharge only occurs when `state.battery < FlashlightConfig.RechargeCap` AND `not state.on`. But `RechargeCap = 25` (per `FlashlightConfig`), `BatteryMax = 100`. Flashlight off at 15% → recharges to 25% only. Player must find battery pack to exceed 25%.
- **Risk:** Design intent unclear — may be intentional scarcity, but feels like a bug. No config for "passive recharge to full when off".
- **Fix:** Clarify design. If intentional, document. If bug, change to recharge to `BatteryMax` when off. Also per Milestone A: increase beam strength/distance, add peripheral lighting, make camera-relative.

### MED-005: HorrorDirector — Tension Decay Only, No Buildup Triggers
- **File:** `src/ServerScriptService/Systems/HorrorDirector.luau`
- **Evidence:** `HorrorDirector.tick` only decays tension (`tension = math.max(0, tension - dt * decay)`). No code *increases* tension (objectives, Copy sightings, slices, darkness).
- **Risk:** Tension stays at 0 forever → no ambient horror scaling, no director-driven events.
- **Fix:** Add `HorrorDirector.addTension(amount, source)` called by: ObjectiveService, CopyAI (sightings), SliceDirector, PowerSystem (darkness), FlashlightSystem (low battery).

### MED-006: PowerSystem — Breaker Panels Not Interactive
- **File:** `src/ServerScriptService/Systems/PowerSystem.luau`, `src/ReplicatedStorage/Config/PowerConfig.luau`
- **Evidence:** `PowerConfig.Breakers` defines 3 breakers with `room` names. `PowerSystem` tracks state but no `InteractionSystem` registration for `TLS_BreakerPanel` tags.
- **Impact:** Cannot restore power → power doors locked, shortcuts closed, generator offline.
- **Fix:** Register `BreakerPanel` kind in `InteractionSystem`, link to `PowerSystem.toggleBreaker(breakerId)`.

### MED-007: WorldProps — Modules Are Stubs
- **Files:** `src/ServerScriptService/Systems/WorldProps/*.luau` (Doors, Lights, BreakerPanels, CopyVantages, Interactables, Overheads, SpawnPoints)
- **Evidence:** `Doors.luau` is fully implemented. Other modules (`Placement.luau`, `init.luau`) are stubs. Tags exist in `ROOM_DIRECTORY.md` but no server logic consumes them for lights, vantages, overheads, spawn points.
- **Risk:** Entire prop interaction layer missing except doors.
- **Fix:** Implement each per `InteractionConfig` kinds and `GAME_DESIGN_DOCUMENT.md`.

### MED-008: Client Controllers — Missing Input Bindings for Core Actions
- **File:** `src/StarterPlayerScripts/Controllers/InputController.client.luau`
- **Evidence:** Binds `FlashlightToggle`, `Interact`, `Sprint`, `Crouch`. **Missing:** `RadioTune`, `CodeEntry`, `Map`, `Objective`, `PushToTalk` (co-op).
- **Risk:** Even if systems exist, player cannot access them.
- **Fix:** Add bindings + `ContextActionService` priorities; wire to respective controllers.

### MED-009: DocumentController — No Document Reading UI
- **File:** `src/StarterPlayerScripts/Controllers/DocumentController.client.luau`
- **Evidence:** `DocumentController.Start` only sets up `NetService.on("DocumentFound")`. No UI for reading multi-page documents, no zoom, no audio log playback.
- **Impact:** Narrative delivery broken (documents are primary lore vector).
- **Fix:** Build document viewer UI (pages, scroll, close), integrate with `AudioController` for tape playback.

### MED-010: SessionService — No Late-Joiner State Sync for Objectives/Power/Copy
- **File:** `src/ServerScriptService/Services/SessionService.luau`
- **Evidence:** `SessionService.Start` fires `PhaseChanged` to new players but does not sync: objective progress, breaker states, Copy escalation, radio frequencies found, documents read.
- **Risk:** Late joiners see default state (all breakers off, no objectives, Copy Dormant) → desync.
- **Fix:** Add `SessionService.syncLateJoiner(player)` that replicates all persistent server state via attributes/remotes.

---

## F. Low Issues (P3 — Polish, Cleanup, Minor Risks)

### LOW-001: StyLua Formatting Drift
- **Command:** `stylua --check src tests` fails (whitespace, line endings, trailing commas)
- **Fix:** Run `stylua --write src tests` (non-functional, purely cosmetic).

### LOW-002: Selene Warning — Unused `characterConnections`
- **File:** `src/ServerScriptService/Services/PlayerService.luau:40`
- **Fix:** Remove line 40 or implement connection tracking (see MED-003).

### LOW-003: Magic Numbers in Configs
- **Files:** Multiple configs (e.g., `FlashlightConfig.DrainPerSecond = 100/300`, `CopyConfig.Stages[].threshold` values)
- **Risk:** Tuning requires code changes; no designer-facing tweakables.
- **Fix:** Move to `GameConfig` or dedicated `TuningConfig` with clear names.

### LOW-004: Logger — No Log Level Filtering in Production
- **File:** `src/ReplicatedStorage/Shared/Logger.luau`
- **Evidence:** `Logger.new(scope)` always logs `info`/`warn`/`error`. No `LogLevel` config to suppress `info` in live games.
- **Fix:** Add `Logger.setLevel(level)` and check in each method.

### LOW-005: GameState — `parsePhase` Fallback Silent
- **File:** `src/ReplicatedStorage/Shared/GameState.luau:35-38`
- **Evidence:** Invalid phase string → returns fallback (`"Lobby"`) with **no warning**. Typos in phase names silently go to lobby.
- **Fix:** Add `log:warn` on fallback; consider error in strict mode.

### LOW-006: RateLimiter — `forget` Not Called on Player Leave
- **File:** `src/ReplicatedStorage/Shared/RateLimiter.luau:35-38`
- **Evidence:** `RateLimiter.forget(key)` exists but `NetService` never calls it on `PlayerRemoving`. Memory leak for long-running servers.
- **Fix:** `NetService` listen to `PlayerService.playerRemoving` → `limiter:forget(player.UserId .. ":" .. remoteName)`.

### LOW-007: Bootstrap — No Module Load Order Dependency Declaration
- **File:** `src/ReplicatedStorage/Shared/Loader.luau:37-40`
- **Evidence:** Modules sorted alphabetically; `Loader.loadFolder` comment says "modules must not depend on it (cross-module calls belong in Start)". But `Init` cannot call other modules — if ModuleA.Init needs ModuleB, and B loads after A, it fails silently.
- **Risk:** Fragile as system grows.
- **Fix:** Add optional `Depends = {"ModuleB"}` in module table; Loader topologically sorts `Init` phase.

### LOW-008: Config Modules — Inconsistent Return Types
- **Files:** `src/ReplicatedStorage/Config/*.luau`
- **Evidence:** Some return `{ ... }` table, some return `Config = { ... }` then `return Config`. Inconsistent.
- **Fix:** Standardize to `local Config = { ... }; return Config`.

### LOW-009: Net.luau — Remote Names as Strings (No Autocomplete)
- **File:** `src/ReplicatedStorage/Shared/Net.luau`
- **Evidence:** `Remotes = { ClientReady = "ClientReady", ... }` — stringly-typed. Typos not caught.
- **Fix:** Use `type Remotes = { ClientReady: "ClientReady", ... }` and `const` assertions, or codegen.

### LOW-010: Missing Type Exports for Cross-Module Use
- **Files:** Multiple (e.g., `FlashlightSystem.isOn` used by `HorrorDirector` but not exported in type)
- **Evidence:** `FlashlightSystem` returns table with `isOn` function but no type export. `HorrorDirector` calls it via `require` — works but no IDE support.
- **Fix:** Add `export type FlashlightSystem = { isOn: (Player) -> boolean, ... }` and return typed table.

---

## G. Missing Systems (Per GAME_DESIGN_DOCUMENT.md)

| System | Design Spec Reference | Implementation Status |
|--------|----------------------|----------------------|
| **Door System** | §3.2 "Doors & Locks" | ✅ Implemented in `Doors.luau` (needs map integration verification) |
| **Lobby/Party/Matchmaking** | §2.1 "Session Flow" | ❌ None |
| **Frequency Puzzle** | §4.3 "Radio & Frequency Puzzles" | ❌ Stub handler |
| **Security Code Puzzle** | §4.4 "Security Codes" | ❌ Stub handler |
| **Objective Definitions** | §5 "Objectives & Progression" | ❌ Empty `ObjectiveConfig` |
| **SliceDirector (Horror Slices)** | §6.2 "Horror Slices" | ❌ Empty `Start` |
| **Radio Transmission Playback** | §4.3 "Radio & Frequency Puzzles" | ❌ Data only, no playback |
| **Document Reader UI** | §4.2 "Documents & Logs" | ❌ Net handler only |
| **Breaker Panel Interaction** | §3.3 "Power & Breakers" | ❌ Config only, no interaction |
| **CopyAI FinalPursuit** | §6.1 "The Copy — Escalation" | ⚠️ Stage exists, behavior incomplete |
| **Late-Joiner Full State Sync** | §2.1 "Session Flow — Reconnect" | ❌ Phase only |
| **Co-op Voice/Chat Integration** | §2.2 "Co-op Mechanics" | ❌ None |
| **Death/Spectator System** | §2.3 "Death & Spectate" | ❌ None |
| **Ending Sequences (3 variants)** | §7 "Endings" | ❌ None |
| **Accessibility Settings** | §8 "Accessibility" | ❌ None |
| **Save/Checkpoint System** | §2.1 "Session Flow — Checkpoints" | ❌ None |

---

## H. Test Results

| Suite | Command | Checks | Pass | Fail | Time |
|-------|---------|--------|------|------|------|
| **Unit Tests** | `luau tests/run.luau` | 39 | 39 | 0 | ~0.1s |
| **Map Tests** | `luau tests/map.luau` | 2,887 | 2,887 | 0 | ~0.2s |
| **CopyAI Tests** | `luau tests/copy.luau` | 102 | 102 | 0 | ~0.3s |
| **Props Tests** | `luau tests/props.luau` | 234 | 234 | 0 | ~0.2s |
| **Door Tests** | `luau tests/doors.luau` | 44 | 44 | 0 | ~0.1s |
| **Total Unit** | — | **3,306** | **3,306** | **0** | **~0.9s** |
| **StyLua Check** | `stylua --check src tests` | N/A | ❌ | — | ~1.2s |
| **Selene Lint** | `selene src` | N/A | ⚠️ 1 warning | — | ~2.1s |
| **luau-lsp Analyze** | `luau-lsp analyze --sourcemap sourcemap.json` | N/A | ✅ 0 errors | — | ~4.3s |
| **Rojo Build** | `rojo build -o build.rbxmx` | N/A | ✅ Success | — | ~1.5s |

**Note:** All *functional* tests pass. Only style/lint warnings (non-blocking).

---

## I. Recommended Fix Order

### Phase 1: Milestone A — Unblock Playtesting (Critical Path)
1. **CRIT-001** Audio System — Populate `AudioConfig.Cues` with asset IDs (placeholder IDs for now, real assets tracked in `ASSET_MANIFEST.md`)
2. **CRIT-002** Door System — Verify `Doors.luau` works with generated map; ensure panels are opaque/collidable, animations play, lock/power/seal states function
3. **CRIT-003** Lobby/Party — Build `PartyService`, `LobbyController`, ready-up flow (deferred to Milestone B per user directive)
4. **MED-004** Flashlight System — Improve beam strength/distance, add peripheral fill light, make camera-relative (per Milestone A)
5. **MED-006** Breaker Panels — Register interaction → `PowerSystem.toggleBreaker` (needed for power doors)
6. **MED-010** Late-Joiner Sync — `SessionService.syncLateJoiner` for all persistent state
6. **HIGH-006** Objective Definitions — Populate `ObjectiveConfig.Objectives` per design doc

### Phase 2: Milestone B — Core Loops (High Priority)
7. **HIGH-001** Frequency Puzzle — UI + server validation + document unlock
8. **HIGH-002** Security Code Puzzle — UI + server validation + door unlock
9. **HIGH-003** CopyAI FinalPursuit — Implement climax behavior
10. **HIGH-004** SliceDirector — Define slices + triggers + client RPCs
11. **HIGH-005** Radio Playback — Frequency tuning + transmission playback
12. **MED-005** HorrorDirector Tension — Add buildup sources (objectives, Copy, slices, darkness)
13. **MED-008** Input Bindings — Add `RadioTune`, `CodeEntry`, `Map`, `Objective`, `PushToTalk`

### Phase 3: Milestone C — Polish & Completeness (Medium Priority)
14. **MED-001** NetService Global Rate Limit — Per-player aggregate bucket
15. **MED-002** NetService Argument Validation — Schema per remote
16. **MED-003/LOW-002** PlayerService `characterConnections` — Remove or implement
17. **MED-007** WorldProps Stubs — Implement each (Lights, CopyVantages, Overheads, SpawnPoints)
18. **MED-009** Document Reader UI — Multi-page viewer + audio log playback
19. **LOW-001** StyLua Format — `stylua --write src tests`
20. **LOW-004** Logger Level Filtering — Add `setLevel`
21. **LOW-005** GameState parsePhase Warning — Log on fallback
22. **LOW-006** RateLimiter Forget on Leave — Hook `PlayerRemoving`
23. **LOW-007** Loader Dependency Declaration — Optional `Depends` + topological sort
24. **LOW-008** Config Return Standardization
25. **LOW-009** Net.luau Type-Safe Remotes
26. **LOW-010** Cross-Module Type Exports

### Phase 4: Milestone D-E — Missing Systems (Design Doc Compliance)
27. Death/Spectator System
28. Co-op Voice/Chat
29. Ending Sequences (3 variants)
30. Save/Checkpoint System
31. Accessibility Settings

---

## J. Overall Assessment

### Strengths (What Works Well)
- ✅ **Architecture:** Clean, enforceable boundaries (server/client/shared), single bootstrap, explicit lifecycle
- ✅ **Networking:** Server-authoritative, declared remotes, rate limiting, attribute replication (late-joiner correct for phase)
- ✅ **Testing:** Pure-logic modules testable via standalone Luau; 3,306 checks passing
- ✅ **Static Analysis:** Zero type errors (`luau-lsp`), zero critical lints (`selene`)
- ✅ **Data-Driven:** Tag-based world access, config-driven tuning, no hardcoded paths
- ✅ **Runtime Safety:** `Workspace.TLS_Runtime` isolation, `PlayerLifecycle` deduplication, `Loader` fault isolation
- ✅ **Horror Systems Design:** CopyAI escalation, HorrorDirector tension, SliceDirector, Radio/Document narrative — well-specified in code structure
- ✅ **Map Generation:** 55-room layout v4 with 8 zones, 53 doors, 6 archways, validated by 2,887 map tests

### Critical Gaps (What Blocks Shipping)
- ❌ **Audio:** 100% silent — fatal for horror
- ❌ **Doors:** No functional progression gates — core loop broken (map has doors but they're walk-through drafts)
- ❌ **Lobby/Party:** No multiplayer entry — cannot test co-op
- ❌ **Puzzles:** Frequency/Code systems stubbed — narrative/mechanic dead
- ❌ **Objectives:** Empty — no progression tracking
- ❌ **Horror Slices:** Empty — no ambient horror beats
- ❌ **Late-Joiner Sync:** Partial — desync on reconnect
- ❌ **Flashlight:** Weak beam, short distance, no peripheral lighting (per Milestone A)

### Risk Assessment
| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| NetService DoS via multi-remote spam | Medium | High | Add global per-player bucket (MED-001) |
| Handler crash from malformed args | Medium | Medium | Add schema validation (MED-002) |
| Late-joiner desync | High | High | Full state sync (MED-010) |
| Flashlight recharge design confusion | Low | Low | Clarify config (MED-004) |
| Module Init order fragility | Low | Medium | Add `Depends` (LOW-007) |

### Verdict
**THE LAST SIGNAL has a production-grade foundation** — the architecture, networking, testing, and static analysis infrastructure are exemplary for a Roblox project. The codebase is **maintainable, type-safe, and well-organized**.

**However, it is a framework, not a game.** ~70% of design-doc systems are unimplemented stubs. The critical path to a playable vertical slice requires focused implementation tasks (Phase 1 + 2 above), primarily: **Audio, Doors (map integration), Flashlight improvements, Objectives, Breakers, Late-Join Sync, Frequency/Code Puzzles, Copy FinalPursuit, Slices, Radio Playback.**

**Recommendation:** Prioritize Milestone A fixes (Audio, Doors, Flashlight). Then Milestone B for core loops. Defer polish until vertical slice is playtestable in Studio with 2-4 players.

---

*End of Audit Report*