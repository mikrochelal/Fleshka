# Progress

What actually exists, and how far each item has been verified.

Status vocabulary: **Implemented** (code written) · **Tested** (verified at runtime) ·
**Partially tested** · **Not tested** · **Blocked**.

"Static checks" means `scripts/check.sh`: Rojo build, StyLua, Selene, Luau strict type
analysis and the unit tests in `tests/`. Static checks do not prove runtime behaviour in
Roblox; that is recorded in `TESTING_CHECKLIST.md`.

_Last updated: 2026-12-07 — version 0.6.0_

## Update — Access Control door and story route — 2026-12-07

| Item | Files / place content | Status |
| ---- | -------------------- | ------ |
| Access Control terminal is accepted only while `UnlockAccessControl` is active; completing it unlocks and animates the red Access Control → Cargo Corridor door | `SliceDirector`, `DoorSystem`, `DoorConfig` | Implemented in source; **Not tested in Play** |
| Reusing the terminal after its objective is complete reopens the same door if it has been closed | `SliceDirector`, `DoorSystem` | Implemented in source; **Not tested in Play** |
| Pipe Tunnel → Cargo Corridor starts locked and only unlocks after `EngageTransformerBreaker`, removing the early tunnel bypass | `DoorConfig` | Implemented in source; **Not tested in Play** |
| Full strict story gating across every room, puzzle, radio event and interaction | `docs/AAA_HORROR_REWORK_ROADMAP.md` | Planned; early milestones are still remembered by the current mission system |
| Exact wall/desk/shelf placement for every task model | `WorldProps/Placement`, `PropList`, Studio-authored anchors | Planned; prototypes exist, runtime mounting is not complete |
| THE WARDEN starts at a safe authored point after power, patrols between vantage points, chases visible players at the Aware stage, searches after lost sight, and returns to patrol without despawning | `WardenAI`, `WardenConfig` | Implemented in source; **Not tested in Play** |
| Persistent patrol/chase for THE COPY, THE LISTENER and THE CRAWLER, distinct final models, and full graphics pass | AI systems, Studio art, `AtmosphereConfig` | Planned; current non-Warden AI still uses temporary appearances; review models remain placeholders |

No Studio-owned objects changed in this source-only update. No Play session or test suite was
run; see the new Stage 0 checks in `TESTING_CHECKLIST.md`.

Rojo-synced code was saved to Team Create as place version 153. The map and its authored
props were not changed.

## Update - interaction prompts, room props and entrance lighting

| Item | Files / place content | Status |
| ---- | -------------------- | ------ |
| Custom prompts render for all four breaker anchors and the main lever; state text is wired to BreakerState/LeverState | InteractionPromptController, InteractionVisualController, PowerSystem | Implemented; **Partially tested in Play** (all prompts observed; one simulated lever press reached the server and was refused at 0/4; handle animation and full sequence remain) |
| ArchiveTerminal now has a task-art profile, allowing WorldProps.ensure to finish and PowerSystem to register all breakers | WorldProps/TaskArt, PowerSystem | Implemented; **Partially tested in Play** (four breaker IDs, states and interaction tags initialized) |
| Atmosphere flicker no longer disconnects a not-yet-assigned Heartbeat connection; flicker work is cancelled when leaving an area | AtmosphereController | Implemented; **Partially tested in one Play run** (no Disconnect error observed; full area-transition cycle not checked) |
| Entrance circuit A remains on and is brighter; area A has a clearer warm profile | Studio place lights, AtmosphereConfig | Implemented; **Partially tested in Play** (entrance was readable at spawn) |
| Six wall controls face into their rooms; 21 small task models sit on shelves or worktops across 13 rooms; the pharmacy battery and medkit are on the pharmacy shelf | Studio place, TLS_ArtPreview models and existing anchors | Implemented; placement and clearances checked in Edit; Play walk-through remains |

## Stage 1 — THE_WARDEN visual prototype — 2026-12-06/07

| Item | Location / files | Status |
| ---- | ---------------- | ------ |
| Generated a 7.3-stud-tall, 37-part armoured Warden concept with a helmet visor, chest armour, segmented limbs and warning details | `Workspace.TLS_ArtReview.TLS_Review_Warden_Model`; generator source preserved under `ServerStorage.TLS_ArtReviewSource` | Implemented; **Partially tested in Edit** (bounds and zero collision/query/touch flags verified; visual review still pending) |
| Kept the concept isolated off-map at approximately `(1000, 0, 1000)`; all preview parts are anchored and non-interactive | Studio place | Implemented; verified by Studio inspection |
| WardenAI clones a six-segment rig template and drives its art groups through animation bones | `ServerStorage.TLS_ArtAssets.WardenRigTemplate`, `Systems/WardenAI/Body`, `Systems/AnimationController` | Implemented; template size and six bindings verified in Studio Edit; **Play chase not tested** |
| Copy, Listener and Crawler concepts displayed as separate off-map review models | `Workspace.TLS_ArtReview` | Implemented as static previews; not connected to gameplay AI |
| Crawler animation binds its body and six legs | `Systems/AnimationController` | Implemented; code change not runtime tested |
| Custom player sprint animation | None | Not added; Studio animation generation failed twice without returning an asset ID; Roblox default character locomotion remains available |

The current Studio place was saved to Team Create as Roblox version 146 on 2026-12-07.

The Studio viewport capture returned a black frame, so the owner still needs to inspect the model directly in Explorer/viewport before its style is used for the other monsters. The three other previews remain static while their generated geometry is reviewed for safe rigging.


## Summary

| Area                         | State |
| ---------------------------- | ----- |
| Project foundation, tooling  | Tested in Studio |
| Core systems (net, session, players, interaction) | Partially tested in Studio |
| Map generator, layout v3 (29 rooms) | Tested in Studio by the owner (generation, top view, ceilings, lighting preset) |
| Map generator, layout v4 (55 rooms, 8 zones) | Implemented; unit tested; **Not tested in Studio** |
| Playable slice v0.3.0 (everything in the next section) | **Partially tested** — the owner saw the objective panel, document reader, stamina and battery indicators and interactions working in Studio; the rest is unverified |
| Main menu, lobby, party system, settings | Not implemented |
| Frequency and security-code puzzles | Not implemented |
| Door system (working doors, powered and locked doors) | Implemented in 0.5.0; rules unit tested; **Not tested in Studio** |
| Audio assets                 | Blocked — no verified assets chosen; every cue id is empty |

## Version 0.5.0 — working doors

| Item | Files | Status |
| ---- | ----- | ------ |
| Doors made solid at runtime (the generator's draft panels stay see-through in the place file); the panel slides up into the header and back | `Systems/DoorSystem`, `Config/DoorConfig` | Implemented; **Not tested** |
| Use prompt "Open / Close" in the middle of the doorway (rides on an Attachment that is tweened against the panel) | `Systems/DoorSystem` | Implemented; **Not tested** |
| Doors with `RequiresPower`: without power they are forced open by hand (3.2 s, noise radius 60, below the 80 that wakes THE COPY); with power they open normally | `Systems/DoorSystem/Rules`, `Config/DoorConfig` | Rules unit tested (23 checks); behaviour **Not tested** |
| Locked doors refuse and say so; `DoorSystem.setLocked(id, false)` opens the way. Until the code puzzle exists, `Door_D_Antechamber_D_CommCenter` unlocks when `TraceSignal` is completed. The other three locked doors stay locked | `Config/DoorConfig.UnlockedByObjective` | Implemented; **Not tested** |
| A door never closes on a player: refused while someone stands in the doorway, and re-opens if someone steps in while it closes | `Systems/DoorSystem` | Implemented; **Not tested** |
| THE COPY: closed doors block its sight but not its path planning (PathfindingModifier, PassThrough) | `Systems/DoorSystem` | Implemented; **Not tested** — needs a Studio check that the planner really routes through closed doors |
| Door noise: open 8, close 14, forced 60 studs, through `NoiseService` | `Config/DoorConfig` | Implemented; **Not tested** |

Known limits: no door sounds yet (cues `DoorOpen`/`DoorClose` are sent, ids are empty);
THE COPY does not open doors itself (it passes through them); a door cannot be locked
again by the player; doors are not yet reset by a session restart (there is no restart).
`selene` could not run in the build container (it needs to download the Roblox API dump);
StyLua, `luau-lsp` strict analysis, the Rojo build and all unit tests passed.

## Version 0.4.0 — bug fixes, first person, escalation

### The two reported bugs

**"EMERGENCY POWER says everything must be done again."** Found by code inspection, not
reproduced (no Studio). The lever did exactly what it was written to do: if the three
breakers had been engaged in any order other than the memo's, `PowerSystem.trip()` reset
all of them and showed "Wrong start-up order. Every breaker has tripped." With three
breakers, five of the six possible orders did this, and nothing on screen said where the
order came from. Not a broken remote or objective reset — a punishing rule with poor
feedback. Fixed by removing the reset: a breaker out of turn trips back out on its own and
the rest stay engaged; the lever always works once all are in; the HUD shows the breaker
count and a hint pointing at the memo.

**"THE COPY stopped appearing."** No code path of THE COPY changed between 0.3.0 and the
map expansion, so no regression was found in its own code. What the audit did find:

- Every way it could appear was behind restored power (the scripted sighting needs the
  radio, the radio needed power), except one: the noise of a failed start-up. With the
  lever bug above, a session never got past the power puzzle.
- Its body is almost black and the station is unlit before power, so even when it came to
  a failed start-up it stood in a dark room for a second or two and left.
- Nothing was logged when it could not find a fair place to appear, so "it is not coming"
  and "it is broken" looked the same.

Fixed by the power change, a faint glow on the body, regular visits from the moment power
is restored, and `[TLS:THE_COPY]` logs for every request, success, refusal (with the
reason) and stage change. **Whether this was the cause in the owner's session is not
confirmed**; the new logs will show it on the next run.

### What is new

| System | Files | Status |
| ------ | ----- | ------ |
| Power puzzle without resets; start-up sequence; state logs | `Systems/PowerSystem` | Implemented; **Not tested** |
| Power status and objective hints on the HUD | `Controllers/HudController`, `Config/ObjectiveConfig` | Implemented; **Not tested** |
| Mission of eight objectives through the power wing and the laboratory; objectives skipped when the map lacks their object | `Systems/SliceDirector` | Implemented; **Not tested** |
| Switchgear (communications relay) and signal-trace console | `Data/PropList`, `Data/Transmissions` | Implemented; placement unit tested; **Not tested** |
| Three more documents (6 in total) in the power, medical and archive wings | `Data/Documents` | Implemented; content unit tested |
| THE COPY escalation: Dormant → Aware → Hunting → Hostile → FinalPursuit, driven by objectives, one step at a time | `Systems/CopyAI/Escalation`, `Config/CopyConfig` | Implemented; **unit tested** (forward only, no skipped stage, per-stage fairness limits); behaviour in play **Not tested** |
| THE COPY diagnostics and glow | `Systems/CopyAI/init`, `Body` | Implemented; **Not tested** |
| Environmental disturbances by stage | `Systems/HorrorDirector` | Implemented; **Not tested** |
| First-person camera with step bob; camera-aligned local flashlight | `Controllers/CameraController`, `Config/CameraConfig` | Implemented; **Not tested** — depends on engine behaviour that could not be checked here |
| Haze, colour grade, template effects disabled, at runtime only | `Systems/AtmosphereSystem`, `Config/AtmosphereConfig` | Implemented; values are a first guess, **Not tested** |
| Ending: rising-signal sequence before the last line | `Data/Transmissions` | Implemented as subtitles and interference; **no audio** |

### Not done from the 0.4.0 brief

- Environmental props (cables, pipes, panels, signs beyond door names, particles): none.
- Audio: still no assets, so no machinery, ambience, flashlight click or final scream can
  be heard. The cues exist and are named.
- Working doors: still walk-through, so "the next area becomes accessible" is told by
  objectives and light, not by a door opening.
- The escape is a return to the arrival elevator, not a chase set-piece with a dedicated
  route; the freight elevator is not used yet.
- Settings (camera bob on/off, volumes) exist only as config values, not as a menu.

## Production milestones (the "ultimate" brief)

| # | Milestone | State |
| - | --------- | ----- |
| 1 | Full technical audit | Done |
| 2 | Expanded station | **Done in code**: 55 rooms, 8 zones, original 29 preserved; needs Studio verification |
| 3 | Visual transformation | **Started**: per-zone wall materials and lamp tones, door signs. Not done: props and decoration, pipes, fog and post-processing, per-zone Lighting, graphics fallback |
| 4 | Core gameplay | Slice plus first-person camera (0.4.0). Not done: working doors |
| 5 | Puzzles and story | Power puzzle, 8-objective mission, 6 documents. Not done: frequency, archive code and containment puzzles; the remaining lore discoveries |
| 6 | THE COPY | Six states plus five escalation stages (0.4.0). Not done: stalking state, field of view, new silhouette, animation |
| 7 | Cinematic horror | One scripted sighting and stage-driven disturbances. Not done: the other scare types, camera impulses |
| 8 | Final presentation | Not done: menu, lobby, settings, pause, credits, volume groups |
| 9 | Testing | Static only; Studio testing is the owner's |

The new wings are **architecture without gameplay**: they can be walked and are lit and
labelled, but nothing in them is interactive yet, and the mission still runs through the
original rooms.

## Expanded station — layout v4

| Item | Status |
| ---- | ------ |
| 26 new rooms appended; original 29 rooms and 30 connections pinned by checksum | Implemented; unit tested |
| 59 connections; every room reachable by a character-sized flood fill; no overlapping solids (a blocked door found by this test was fixed) | Unit tested |
| Zones E Medical, F Archives, G Power, H Containment with own materials and lamps | Implemented; appearance **Not tested** |
| Door signs (room name above each doorway, both sides) | Implemented; sign data unit tested; rendering and orientation **Not tested** |
| Placeholder landmarks in new rooms (generator, signal core, cells, shelves…) | Implemented; placement unit tested |
| THE COPY observation points in new wings (7 more) | Implemented; unit tested for reachability |
| Lighting circuits E–H dead until power is restored | Implemented; **Not tested** |
| Developer overlay: `showOverlay`, `hideOverlay`, `listRooms`; removed automatically in play | Implemented; **Not tested** |
| Room directory | `docs/ROOM_DIRECTORY.md`, generated from the layout |

## Playable slice — version 0.3.0

None of this has run inside Roblox yet. "Unit tested" means the pure logic was executed with
the standalone Luau CLI.

| System | Files | Status |
| ------ | ----- | ------ |
| Map lookup by tags, room tracking, runtime folder | `Services/WorldService` | Implemented; **Not tested** |
| Player placement in the elevator (floor found by raycast, slots for 4 players, respawn) | `Systems/SpawnSystem` | Implemented; **Not tested** |
| Walk / sprint / stamina, server-owned | `Systems/MovementSystem`, `Config/PlayerConfig` | Implemented; **Not tested** |
| Flashlight: real SpotLight, battery drain, low-battery flicker, slow recharge to 25%, battery packs | `Systems/FlashlightSystem`, `Config/FlashlightConfig` | Implemented; **Not tested** |
| Interaction: prompts on Parts, Attachments and Models; enable/disable and text through attributes | `Systems/InteractionSystem` | Implemented; earlier version partially tested in Studio; new version **Not tested** |
| Runtime gameplay objects (documents, radio, batteries, elevator panel; reuse of map placeholders) | `Systems/WorldProps`, `Data/PropList` | Implemented; placements unit tested against the map layout (inside rooms, clear of doorways, map props and the spawn point); creation **Not tested** |
| Objectives: six, strictly ordered, server-owned, replicated by attribute | `Services/ObjectiveService`, `Config/ObjectiveConfig` | Implemented; **Not tested** |
| Facility lights: circuits and flicker | `Systems/FacilityLights` | Implemented; **Not tested** |
| Dark underground base lighting, applied at runtime only | `Systems/AtmosphereSystem`, `Config/AtmosphereConfig` | Implemented; **Not tested** |
| Power Restoration puzzle: three breakers in a per-session order from the memo, main lever, trip on a wrong order | `Systems/PowerSystem`, `Config/PowerConfig` | Implemented; data unit tested; **Not tested** |
| Documents: three, sent by the server on reading; memo text generated per session | `Systems/DocumentSystem`, `Data/Documents` | Implemented; content unit tested; **Not tested** |
| Radio transmission with subtitles, pauses, light flicker, interference | `Systems/RadioSystem`, `Data/Transmissions` | Implemented; script unit tested; **Not tested** |
| Scripted corridor sighting | `Systems/HorrorDirector` | Implemented; **Not tested** |
| THE COPY: six-state brain | `Systems/CopyAI/Brain` | Implemented; **unit tested** (45 checks: waking, fairness, warning, losing sight, time limit, catch, cooldowns) |
| THE COPY: senses, pathfinding walker, placeholder body, catch and return | `Systems/CopyAI/*` | Implemented; **Not tested** — pathfinding and sight need Studio |
| Mission script: auto-start, objective wiring, console, elevator, ending | `Systems/SliceDirector` | Implemented; **Not tested** |
| HUD: objectives, stamina, battery, touch buttons | `Controllers/HudController`, `InputController` | Implemented; **Not tested** |
| Notifications and subtitles | `Controllers/MessageController` | Implemented; **Not tested** |
| Document viewer | `Controllers/DocumentController` | Implemented; **Not tested** |
| Interference, blackout, title card, completion card | `Controllers/EffectsController` | Implemented; **Not tested** |
| Audio architecture (named cues, positional playback, ambient loops) | `Controllers/AudioController`, `Config/AudioConfig` | Implemented; silent by design until assets are chosen; **Not tested** |

### Known limitations of the slice

- **Reviewed, not run.** An independent code review for runtime problems was done and its
  findings fixed (objective catch-up, subtitles over the blackout, a HUD layout cycle, sprint
  state after respawn). That is still not a substitute for running the game.
- **No sound.** Every audio cue is defined but has no asset id. Footsteps are Roblox's
  default character sounds. The radio and the entity rely on subtitles, lights and screen
  interference.
- **Doors do not work yet.** Door panels are half-transparent and walk-through. The
  red-framed code door is passable.
- **The flashlight follows the head, not the camera pitch.** Looking up or down in first
  person does not tilt the beam.
- **THE COPY is a placeholder figure that glides** (it is moved directly along the path
  rather than animated).
- **Before power is restored** the corridors, laboratory and communication center are dark
  by design; only the entrance and the red emergency lamps are lit. After power returns the
  emergency lamps go out, which leaves the service tunnel and the airlock dark.
- **No menu or lobby.** The session starts by itself when the first player is ready
  (`GameConfig.AutoStartSession`). Everyone on the server shares one mission.
- **Being caught** returns the player to the communication center; there is no death.
- **Session restart** needs Stop and Play again.
- **Mobile** layout and touch buttons exist but have never been seen on a device.

## Phase 1 — Project foundation

| Item                                         | Status                                             |
| -------------------------------------------- | -------------------------------------------------- |
| Tooling pinned in `rokit.toml` (Rojo 7.7.1)  | Implemented; versions installed and run on Linux   |
| `default.project.json` (code only)           | **Tested** — synced into the owner's Studio        |
| Workspace safety guard in `scripts/check.sh` | Implemented; runs on every check                   |
| `Shared/Loader`, `Logger`, bootstraps        | **Tested** — startup lines seen in Studio Output   |
| Roblox Studio MCP                            | **Blocked** — not reachable from the cloud development environment |

## Phase 2 — Core systems

| Item                                                        | Status                                         |
| ----------------------------------------------------------- | ---------------------------------------------- |
| `Shared/GameState`, `Shared/RateLimiter`                    | Implemented; unit tested                       |
| `Shared/Net` + `NetService`                                 | **Partially tested** — the ready event reached the server in Studio; server-to-client events added in 0.3.0 are **Not tested** |
| `SessionService`                                            | **Partially tested** — mode and initial phase confirmed in Studio; phase changes not yet seen |
| `PlayerService`                                             | **Partially tested** — join and ready confirmed in Studio |
| `OverheadGuard` (shows hidden ceilings during play)         | Implemented; **Not tested**                    |

## Phase 6 (early) — Draft map generator

| Item                                                      | Status                                         |
| --------------------------------------------------------- | ---------------------------------------------- |
| Layout v3: 29 rooms, 30 connections, pinned by a test     | Implemented; unit tested; **generated in Studio by the owner** (29 rooms, 26 doors, 4 archways, 53 lights, 636 parts) |
| Commands `regenerate`, `viewFromAbove`, `hideCeilings`, `showCeilings`, `applyLightingPreset`, `restoreLighting` | **Tested** — reported working by the owner |
| Walkability of the generated map                          | Unit tested (flood fill); the owner reached the elevator floor in Play; a full walk-through is **Not tested** |

## Known limitations of the environment

- Development runs in a cloud workspace with no Roblox Studio, so nothing can be executed
  inside Roblox there. Runtime verification depends on the owner running the checklist.
- `Session` and `Lobby` server modes and reconnecting need a published place.
- The map lives in the Studio place file, not in this repository.

## HUD localization and lighting update

| Item | Status |
| ---- | ------ |
| Slightly brighter zone lighting while retaining the existing flashlight settings | Implemented; **Not tested in Studio** |
| Objective HUD uses localized objective and hint text, shows the next two steps and mission progress | Implemented; **Not tested in Studio** |
| Missing localization keys fall back to readable catalog text; locale translators can use the experience localization table | Implemented; **Not tested in Studio** |
| Slightly brighter underground profiles and thinner global haze; compact HUD scales between 280 and 420 px with higher text contrast | `Config/AtmosphereConfig`, `Controllers/HudController` | Implemented; **not visually checked in Play or on mobile** |
| Blender model replacement for station props | Not started; waiting for the first model target/export |

## Version 0.6.0 — archive clearance and freight extraction

| Feature | Files | Status |
| --- | --- | --- |
| Personnel Records clue reveals a server-only four-digit archive code | Data/Documents, Data/SecurityCodes, Systems/DocumentSystem | Implemented; **Not tested** |
| Touch-friendly keypad sends an attempt to a server-authoritative validator; failures create noise | Controllers/KeypadController, Systems/SecurityPuzzle, Shared/Net | Implemented; **Not tested** |
| Archive security doors are locked at runtime, including on older generated maps, and open after clearance | Config/DoorConfig, Systems/DoorSystem, MapGenerator/Layout | Implemented; **Not tested** |
| Final objective routes players to the cargo wing and completes at the Freight Elevator | Config/ObjectiveConfig, Systems/SliceDirector, TranslationCatalog | Implemented; **Not tested** |

## Studio visual sample — power equipment (2026-12-06)

| Feature | Location | Status |
| --- | --- | --- |
| Four breaker-panel art assemblies, a separate main pull lever and a generator assembly added over the existing Studio interactable anchors. Original breaker tags and `PanelId` attributes remain; hidden anchor visibility/collision values are stored on the anchors for rollback. | Saved Roblox Studio place, `Workspace.Station09` | Implemented; structural properties checked; **Play not tested** |
| Cold practical work light added above the generator; a restrained cold base-lighting preview is saved in `Lighting`, with original brightness and ambient values stored in `TLS_ArtPreview_*` attributes. | Generator Hall and `Lighting` | Implemented; Edit-time screenshots now show the room and props; gameplay lighting still needs a Play review |

No external model assets or asset IDs were used. The six art previews are assembled from Roblox parts. The place was saved as Roblox version 122.

## Studio task-prop model pass — 2026-12-06

| Feature | Location / files | Status |
| --- | --- | --- |
| Purpose-built art assemblies for all 115 Placeholder_* anchors: 111 added, four existing previews preserved; three breaker-panel assemblies remain on their tagged anchors | Workspace.Station09, saved as Roblox place version 130 | Implemented; model structure inspected in Edit mode; saved as Roblox place version 130; Play not tested |
| Task-specific runtime prop art for the elevator panel, documents, batteries, radio and archive terminal; moving power-control handles and state indicators | Systems/WorldProps/TaskArt, Systems/WorldProps/StateVisuals, Systems/PowerArtController, Systems/PowerSystem | Implemented; partially tested in Play (runtime props initialized and four breaker prompts appeared) |
| Main generator skid and housing collision enabled | Workspace.Station09.Placeholder_MainGenerator.TLS_ArtPreview | Implemented; CanCollide checked on both parts; Play not tested |

Models use built-in Roblox parts and authored colors only. No external meshes, textures, sounds or asset IDs were added. The assemblies are stylized prototypes; final Blender meshes remain a later art pass.
