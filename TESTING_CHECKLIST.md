# Testing Checklist

## Station 09 walk-in · 2026-12-21

- **Tested** in Studio solo. Start the local run with F5. Film samples showed the yard, cabin and corridor without game panels, name tags or prompts. Native Roblox menu icons and the desktop pointer can remain. Before and after the last line the view stays at 09-102. Output confirms release without movement. Check the right-side RU route hint.
- **Tested** on the movement QA copy. A client drove Humanoid movement along the stripe, right up the stairs and right into A_Lobby. EnterStation completed and UnlockAccessControl started. The [last six-leg run](build/Station09/studio-final-walk.log) verified contrast on the Checkpoint and Lockers signs and separation of the completion toast from the next objective at 880 × 545. The release excludes the test driver. The radio header cleared the native controls, and the archive note appeared with objective 2 / 51 in the lobby.
- **Partially tested.** The server applied the finish to 150 rooms. Inspect every sector, extreme avatar sizes, portrait and landscape, alternate language and FOV, controller and weak-device frame times. Repeat these UI checks in portrait orientation and with a split group.
- **Not tested.** Start 2–4 Studio clients with matching StudioPartySize. Check a slow member, host exit, reconnect, late join, streamed landing, character reset, collision on the stairs, split routes, shared tape progress, trials, revive, wipe and both endings.
- **Blocked.** Verify production transfers, return, persistence, audio permissions and receipt retries in approved test places with actual IDs. No purchases or publication were performed.

[Reproduction steps and static results](docs/STATION09.md)

## Departmental redistribution and widened spine — layout v8 — 2026-12-09

`luau tests/map.luau` reports 7,786/7,786; all 150 rooms are reachable with no room or prop
overlaps, in eight departments, through 166 passages (63 doors, 103 archways). The plan has
175 lights. Studio regenerated v8 with a 16-stud `B_MainCorridor`; its eight attached rooms
were shortened by two studs at the shared edge. Studio confirms 86 room-number plates,
79 set-piece models (409 BaseParts), and no pieces outside room footprints, below floors, or
above ceilings. Screenshot capture returned a black viewport; visual review and task/doorway
clearance remain open.

| # | Test | Expected | Result | Date |
| --- | --- | --- | --- | --- |
| V8.1 | Run `regenerate()` in Edit mode | Layout v8 has 150 rooms, 63 doors, 103 archways and 175 room lights; prior v7 map is backed up | Passed: regenerated; backup `Station09_v7_backup_20261209_173514` present | 2026-12-09 |
| V8.2 | Inspect `Workspace.Station09` in Explorer | Eight department folders, 150 rooms, 86 room-number plates and 79 set-piece models | Passed by Studio query: 8 departments, 150 rooms, 86 plates, 79 models/409 BaseParts | 2026-12-09 |
| V8.3 | Check the main spine and attached rooms | Main corridor is 16 studs wide; all eight neighboring bays meet it without overlaps; exterior wing boundaries remain in place | Passed by source geometry test; viewport capture returned black, so visual impression remains unverified | 2026-12-09 |
| V8.4 | Inspect room models and interactable clearance | Themed set-pieces fit their room/floor/ceiling bounds and leave doors and task prompts clear | Partially tested: all 409 model parts passed footprint/floor/ceiling bounds; door and prompt clearance was not visually verified | 2026-12-09 |
| V8.5 | Walk from spawn through new branches and return | No blocked routes or falls; original objectives and doors initialize; all wings connect | Not run | |
| V8.6 | Profile representative rooms on PC and mobile | No severe frame-time drop; room lights and detailed models stay within performance budget | Not run | |
| V8.7 | Run source checks for layout and room builders | Map tests pass; generated modules format and build through Rojo | Passed: map 7,786/7,786; StyLua and Rojo build passed. Selene could not start because its Roblox API dump was unavailable; full `scripts/check.sh` and LSP analysis were not completed | 2026-12-09 |

## Departmental redistribution — layout v7 — 2026-12-09

`luau tests/map.luau` reports 7,776/7,776; all 150 rooms are reachable with no room overlaps,
in eight departments, through 166 passages (63 doors, 103 archways). The plan creates 175
room lights. Studio regenerated v7 and confirmed 150 rooms, 86 room-number plates, and 79
themed set-piece models (409 BaseParts). Bounds checks found no set-piece parts outside room
footprints, below floors, or above ceilings. Studio screenshot capture returned a black
viewport, so the visual layout and task/doorway clearance still need an owner review.

| # | Test | Expected | Result | Date |
| --- | --- | --- | --- | --- |
| V7.1 | Run `regenerate()` in Edit mode | v6 map remains in `ServerStorage.TLS_MapBackups`; layout v7 reports 150 rooms, 63 doors, 103 archways and 175 lights | Passed: regenerated; backup `Station09_v7_backup_20261209_172055`; v6 backup `Station09_v6_backup_20261209_164820` remained present | 2026-12-09 |
| V7.2 | Inspect `Workspace.Station09` in Explorer | Eight department folders A–H, 150 room folders, 86 room-number plates and 79 thematic set-piece models | Passed by Studio query: 8 departments, 150 rooms, 86 plates, 79 models/409 BaseParts | 2026-12-09 |
| V7.3 | Use top view and inspect department wings | No separate grid; themed wings fit their department routes | Partially tested: A–H hierarchy and room placement are present; screenshot capture returned a black viewport, so visual review remains open | 2026-12-09 |
| V7.4 | Inspect room models and interactable clearance | Themed set-pieces sit within room/floor/ceiling bounds and leave doors and task prompts clear | Partially tested: all 409 parts in 79 models passed footprint/floor/ceiling bounds; door and prompt clearance was not visually verified | 2026-12-09 |
| V7.5 | Walk from spawn through new branches and return | No blocked routes or falls; original objectives and doors initialize; all new wings connect to the existing station | Not run | |
| V7.6 | Profile representative rooms on PC and mobile | No severe frame-time drop; room lights and detailed models remain readable and within performance budget | Not run | |
| V7.7 | Run source checks for the redistributed map and its room builders | Map tests pass; generated modules format and build through Rojo | Passed: map 7,776/7,776; StyLua and Rojo build passed. Selene could not start because its Roblox API dump was unavailable; full `scripts/check.sh` and LSP analysis were not completed | 2026-12-09 |

## Expanded station — layout v6 — 2026-12-08

These are Studio checks for the 150-room layout. Static tests verify the geometric plan,
not the generated Workspace models, playability, or device performance.

| # | Test | Expected | Result | Date |
| --- | --- | --- | --- | --- |
| V6.1 | Run `regenerate()` in Edit mode | v5 map is moved intact to `ServerStorage.TLS_MapBackups`; new map reports 150 rooms, 63 doors, 159 archways, 156 lights, layout v6 | Passed: v6 generated; backup `Station09_v5_backup_20261208_222720` present | 2026-12-08 |
| V6.2 | Inspect `Workspace.Station09` in Explorer | 14 zone folders; 150 room folders; 86 new room set-piece models and numbered plates; no other Workspace content moved | Passed by Studio inspection: 150 `TLS_Zone` parts, 86 set-piece models, 4,452 BaseParts; other Workspace content remained outside the replaced generated root | 2026-12-08 |
| V6.3 | Use top view and inspect each I–N district | Each district has its own subdued palette, room scale/height variation and theme-appropriate equipment; no set-piece floats or covers its doorway | Partially tested: six themed families and varied room dimensions are in place, but the underground overview was occluded and room screenshots were too dark/unclear for visual approval; owner art review remains | 2026-12-08 |
| V6.4 | Walk from the original mission into I and through N, then back | All archways are passable; no gaps, blocked routes or falls; return to the original spawn route works | Partially tested: character navigation succeeded H_ResearchLab → I_BulkheadService → N_FinalAirlock; return route and all passages were not individually walked | 2026-12-08 |
| V6.5 | Inspect lighting in several rooms with ceilings shown | Room light stays dim; the map creates no more than 156 PointLights; no bright white/blue wash | Partially tested: 156 map lights confirmed by generation; 282 total PointLights in Station09 include 126 door indicator lights; visual calibration remains | 2026-12-08 |
| V6.6 | Start Play, check Output and walk across original and new sectors | No new map-generation/gameplay errors; original objectives, doors and props still initialize | Partially tested: fresh v6 Play had 150 zone tags and 86 set-pieces; H→I→N navigation succeeded. Output repeated `[TLS:Navigator] Pathfinding status: NoPath` (344 captured messages), so monster navigation needs follow-up | 2026-12-08 |
| V6.7 | Use Mobile emulator and profile representative original/new rooms | Streaming behaves correctly; no missing collision/props and acceptable frame time; record instance/light counts | Not run | |
| V6.8 | Confirm `Workspace.StreamingEnabled` and target radius in Properties | Streaming is enabled only after a Play check confirms mission systems work with streamed-out rooms | Partially tested: `StreamingEnabled=true`, target radius 512; a Play navigation across H→I→N succeeded, but streamed-out room behavior and mobile profiling were not tested | 2026-12-08 |

Static checks on source: `tests/map.luau` passed 8,961/8,961 checks; `tests/zone_lighting.luau`
passed 72/72. The v6 map was regenerated and navigation was exercised in Studio; final art review, complete route coverage, streaming under unload, and mobile profiling remain open.

## Follow-up — doors, notes, breakers and flashlight — 2026-12-08

| # | Test | Expected | Result | Date |
| --- | --- | --- | --- | --- |
| D.1 | Start a fresh Play session on the existing saved map | Ordinary doors are open despite old `Locked`/`StoryLocked` attributes; configured story gates stay closed; no door has an `Open` or `Close` prompt | Tested: 63 door models initialized, 52 open, 11 story-locked, zero interactable door tags or prompts | 2026-12-08 |
| D.2 | Complete `UnlockAccessControl` and inspect the Cargo Corridor gate | The gate opens automatically; no manual door action is offered | Not run — Studio MCP disconnected during this source update | |
| D.3 | Reopen the incident log and maintenance memo at different objective steps | Each document opens every time and reading it does not advance the objective | Not run — Studio MCP disconnected during this source update | |
| D.4 | Use the archive terminal without first reading ArchiveCodeNote | The terminal can be opened at its active objective; the note remains optional; invalid codes still fail safely | Not run — Studio MCP disconnected during this source update | |
| P.8 | Start on an older map with three saved breaker anchors | Four runtime panels appear at four available randomized wall stations; legacy anchors are hidden only for this Play session | Not run — Studio MCP disconnected during this source update | |
| P.9 | Engage all four breaker panels in a mixed order, then use the main lever | Every breaker stays engaged; no order warning or trip occurs; power restores only after the fourth | Not run — Studio MCP disconnected during this source update | |
| F.7 | Start Play and inspect the equipped flashlight | The decorated Tool is in the hand, with one forward SpotLight and no camera copy, head light, or surrounding glow | Partially tested: Tool auto-equipped; one SpotLight only; head light and camera copy absent; light axis dot 0.96 to camera forward. MCP viewport capture stayed black, so model and wall illumination need owner visual review | 2026-12-08 |
| F.8 | Click the game view, press F, then press 1 to unequip | Mouse activation and F toggle the server-owned beam; unequipping hides the model and switches off the beam | Tested in fresh Play: mouse click toggled the beam on; F also works; hotbar 1 moved the Tool to Backpack and turned the light off | 2026-12-08 |
| F.9 | Walk, sprint, stop, and turn the camera in first person | Handheld Tool follows body animation and movement without a floating copy | Not visually verified: the Studio game capture remained black | |
| M.1 | Start a fresh Play session and read Output | No `[TLS:Slice] Objective ... cannot be completed` warnings; all required task IDs resolve, including the Transformer Room breaker | Tested: all ten required props bound and no missing-objective warnings appeared | 2026-12-08 |

## Historical checkpoint — flashlight and mission start — 2026-12-08 (superseded by the held Tool checks above)

| # | Test | Expected | Result | Date |
| --- | --- | --- | --- | --- |
| F.1 | Start Play, click the game view, press F twice | HUD and server-owned state switch on then off; local camera SpotLight follows the view | Tested: F toggled both ways; on state reported `Range 80`, `Angle 76`, `Brightness 11` | 2026-12-08 |
| F.2 | Turn on the flashlight in the dark Morgue | Floor and wall ahead are visible inside the beam; the player does not have a 360-degree glow | Tested in Play: forward cone lit the path; the unlit area outside the beam remained dark | 2026-12-08 |
| F.3 | Turn on the flashlight in the entrance | Nearby surfaces remain readable without a white wash | Tested in Play: wall and floor detail remained visible | 2026-12-08 |
| F.4 | Start a fresh Play session and wait for auto-start | Lobby transitions to Playing; runtime props finish binding without a task-art exception | Tested in Play: phase reached `Playing`; no runtime errors | 2026-12-08 |
| F.5 | Verify the flashlight from a second player in a local server | Other player sees the forward beam from the equipped Tool | Not run | |
| F.6 | Run StyLua, `rojo build`, `tests/run.luau`, and `git diff --check` | All pass | Tested: StyLua and build passed; 39/39 unit checks passed; diff check passed | 2026-12-08 |

## Follow-up — doors, objective HUD and lighting — 2026-12-08

| # | Test | Expected | Result | Date |
| --- | --- | --- | --- | --- |
| D.1 | Start Play and inspect tagged door models under `Workspace` | 63 doors initialize; ordinary doors are open and passable; only the 14 configured story gates are closed | Tested: 49 open, 14 locked/closed, 0 unlocked-but-closed, 0 collision mismatches | 2026-12-08 |
| D.2 | Inspect door panels in Play | Every panel has the same neutral steel color | Tested: all 63 panels matched | 2026-12-08 |
| H.1 | Start a fresh Play session in Lobby | Objective card shows the current task, a practical story hint, and the next two tasks | Tested in Play and screenshot; all text was readable and human-facing | 2026-12-08 |
| H.2 | Temporarily set the local objective index to 0 | HUD remains visible and falls back to the first readable task | Tested: first task stayed visible; test value was restored | 2026-12-08 |
| L.1 | Inspect lighting in the entrance zone | Dark emergency tint remains readable; global shadows and quality priority are enabled; haze and bloom do not wash out the room | Tested in Play in area A; other areas/mobile remain unchecked | 2026-12-08 |
| L.2 | Inspect the overall visual result | Mood is darker and controlled; final geometry and art assets are still identified as blockout/placeholders | Partially tested: lighting improved; screenshot still shows plain blockout walls | 2026-12-08 |
| C.1 | Run the project validation components | Rojo build/sourcemap, StyLua, Workspace guard, and 9 Luau test files pass | Tested: 4,216 Luau checks; Rojo, sourcemap, StyLua, diff check, Workspace guard and ServerStorage mapping pass. Selene could not fetch Roblox API definitions; targeted Luau LSP has no engine type definitions in this environment | 2026-12-08 |

## Stage 4 — zone lighting, objective HUD and monster director — 2026-12-07

Automated results below were run from the project root. The 2026-12-07 Play session was partial; a fresh Studio connection and focused Play checks are recorded above.

| # | Test | Expected | Result | Date |
| - | ---- | -------- | ------ | ---- |
| Z.1 | Run `rojo build`, `rojo sourcemap`, `stylua --check src tests`, and the Workspace guard | All pass; no `Workspace` mapping | Pass | 2026-12-08 |
| Z.2 | Run the nine standalone Luau test files | All 4,216 checks pass | Pass | 2026-12-08 |
| Z.3 | Run `selene src` | Linter completes | Blocked — Selene could not download the Roblox API dump | 2026-12-07 |
| Z.4 | Run `luau-lsp analyze` for `src` | No diagnostics | Fail — 1,270 output lines of project diagnostics; the pass is not clean | 2026-12-07 |
| Z.5 | Start one-player Play and inspect the HUD and objective hint | Readable story hint under the objective; no in-game Settings panel or floating gear appears | Partially tested — HUD and hint appeared before the latest UI removal; absence of the panel needs a fresh Play check | 2026-12-07 |
| Z.6 | Toggle flashlight and look at the beam | One forward-facing beam; no glow around the player; sufficient range | Partially tested — the client creates a SpotLight and no PointLight; visual range/aim not checked | 2026-12-07 |
| Z.7 | Make sprint noise and inspect Output | Director issues an investigation order; AI follows the clue | Partially tested — Output logged Listener investigation orders after sprint noise; pathing, sighting and catch not verified | 2026-12-07 |
| Z.8 | Press F7 with a monster active | X-ray label shows state, order and target | Not run — no active tagged monster was available in the observed Play session |
| Z.9 | Trigger the Crawler's vent ambush | Crawler selects a safe vent outside player sight/range | Blocked — current Workspace has 0 `TLS_Vent` tags |
| Z.10 | Observe Warden patrol and pursuit, then other monsters | Rigs patrol, chase after seeing/hearing a player, and catch fairly | Not run — initialization logs were observed, but no live patrol/chase was confirmed |

At the end of the 2026-12-07 session, Studio MCP reported no connected Studio instances. A working `THE LAST SIGNAL` Studio connection was available again on 2026-12-08; see the focused verification table above.

## Stage 0 — Access Control door and freight route — 2026-12-07

These checks are **Not run**. Use Roblox Studio with the game stopped before pressing Play.

| # | Test | Expected | Result | Date |
| - | ---- | -------- | ------ | ---- |
| D.1 | Reach the active `UnlockAccessControl` objective and use the Access Control terminal | Terminal changes to its unlocked state; the neutral-steel Cargo Corridor door unlocks and slides open; Output logs the door opening | Not run | |
| D.2 | Use the Access Control terminal before its objective becomes active | No progression; localized blocked-interaction message; door stays locked | Not run | |
| D.3 | Close the Access Control door, then use its terminal again after the objective is complete | The same door slides open again | Not run | |
| D.4 | Before `EngageTransformerBreaker`, approach Pipe Tunnel → Cargo Corridor and try to force the door | It remains locked, including while power is off; the tunnel cannot be used to enter Cargo early | Not run | |
| D.5 | Complete `EngageTransformerBreaker` and return to the Pipe Tunnel door | Door unlocks and can be opened; the route is passable | Not run | |
| D.6 | Stop and start a fresh session | Both story gates return to their configured locked-at-start state | Not run | |

The broader gate matrix, early interactions, asynchronous puzzle completion and late-join
cases are tracked in `docs/AAA_HORROR_REWORK_ROADMAP.md` Stage 1 and are not covered by this
small door fix.

## Stage 3 — THE WARDEN persistent patrol — 2026-12-07

These checks are **Not run**. THE WARDEN code changed after the last saved place version.
Sync source through Rojo, start Play to check each item, then stop Play when finished.

| # | Test | Expected | Result | Date |
| - | ---- | -------- | ------ | ---- |
| W.1 | Restore emergency power | One Warden enters at an authored patrol point away from players; Output logs `Persistent patrol started`; it does not appear beside the player | Not run | |
| W.2 | Watch the Warden from a safe distance | It walks between different patrol points, pauses, and stays in the world when players leave its area | Not run | |
| W.3 | Let the Warden see a player after power is restored | It gives its warning, then runs after the visible player in any room; Output logs `[TLS:THE_WARDEN]` state changes | Not run | |
| W.4 | Break line of sight during pursuit | It follows the last known position and searches nearby points; it returns to patrol without fading out or teleporting | Not run | |
| W.5 | Let the Warden catch one player | The player receives the existing catch/return behavior; the same Warden model remains and resumes patrol | Not run | |
| W.6 | Trigger the scripted Warden sighting | The Warden walks along a route toward the sighting room; it does not spawn directly at the destination | Not run | |

The code was synced and saved to Team Create as version 153. Play behavior remains **Not
tested**; the owner can now start the W.1–W.6 checks from the Studio place.

Record the result and date for every test. Result values: **Pass**, **Fail**, **Not run**,
**Blocked**. Never mark Pass without actually running the test.

## Automated checks

Run `scripts/check.sh` before every commit.

| Check                           | Result | Date       | Notes                         |
| ------------------------------- | ------ | ---------- | ----------------------------- |
| Workspace not mapped in Rojo    | Pass   | 2026-11-12 |                               |
| `rojo build`                    | Pass   | 2026-11-12 | Rojo 7.7.1                    |
| `stylua --check src tests`      | Pass   | 2026-11-12 |                               |
| `selene src`                    | Pass   | 2026-11-12 | 0 errors, 0 warnings          |
| Unit tests (`tests/run.luau`)   | Pass   | 2026-11-12 | 28/28, Luau CLI 0.746         |
| Map unit tests (`tests/map.luau`) | Pass | 2026-11-12 | 2887/2887, layout v4 (55 rooms): original 29 rooms unchanged, no overlapping parts, character flood fill reaches every room, two door signs per connection |
| THE COPY rules (`tests/copy.luau`) | Pass | 2026-11-12 | 102/102: state rules, escalation (forward only, no skipped stage), per-stage fairness limits, tuning |
| Gameplay data (`tests/props.luau`) | Pass | 2026-11-12 | 234/234 against layout v4: 15 objects, 6 documents, 3 transmissions, 8 objectives |
| `luau-lsp analyze` (strict)     | Pass   | 2026-11-12 |                               |

## Phase 1 — manual tests in Roblox Studio

| #   | Test                                                        | Expected                                             | Result  | Date       |
| --- | ----------------------------------------------------------- | ---------------------------------------------------- | ------- | ---------- |
| 1.1 | `rojo serve`, then Connect in the Studio Rojo plugin        | Plugin shows "Connected"; no errors                  | Pass    | 2026-11-12 (implied by 1.4) |
| 1.2 | Look at Explorer after connecting                           | `ReplicatedStorage.Shared`, `ReplicatedStorage.Config`, `ServerScriptService.TheLastSignal`, `StarterPlayerScripts.TheLastSignal` exist | Not run |  |
| 1.3 | Put a test Part in Workspace, disconnect and reconnect Rojo | The Part is still there                              | Not run |            |
| 1.4 | Press Play, read Output                                     | Server and client startup lines, no TLS warnings     | Pass    | 2026-11-12 (owner, v0.1.0) |
| 1.5 | Connect Rojo twice in a row                                 | No duplicated folders or scripts                     | Not run |            |

## Phase 2 — manual tests in Roblox Studio

### One-time setup: debug test objects

With the game **stopped**, open **View → Command Bar**, paste this single line and press
Enter. It creates two test cubes in `Workspace.TLS_DebugTest`. It is safe to run twice: if
the folder exists it changes nothing. Delete the folder when it is no longer needed.

```lua
local f = workspace:FindFirstChild("TLS_DebugTest") if f then print("TLS_DebugTest already exists - nothing changed") else f = Instance.new("Folder") f.Name = "TLS_DebugTest" local function make(name, kind, text, pos, color) local p = Instance.new("Part") p.Name = name p.Anchored = true p.Size = Vector3.new(3, 3, 3) p.Position = pos p.Color = color p:SetAttribute("Kind", kind) p:SetAttribute("Id", name) p:SetAttribute("ActionText", text) p:AddTag("TLS_Interactable") p.Parent = f end make("ToggleTest", "DebugToggle", "Toggle", Vector3.new(8, 2, -8), Color3.fromRGB(80, 200, 200)) make("PhaseTest", "DebugAdvancePhase", "Next phase", Vector3.new(-8, 2, -8), Color3.fromRGB(200, 60, 60)) f.Parent = workspace print("Created TLS_DebugTest") end
```

The positions assume the default Baseplate with the spawn near the centre; move the cubes
if your place is different.

### Tests

| #    | Test                                              | Expected                                                                                       | Result  | Date |
| ---- | ------------------------------------------------- | ---------------------------------------------------------------------------------------------- | ------- | ---- |
| 2.1  | Press Play, read Output                           | `[TLS:SessionService] Mode: Studio, phase: Lobby`; `[TLS:Interaction] 2 tagged object(s) found`; `[TLS:Server] … started: 6 services, 15 systems`; `[TLS:Client] Client started: 8 controllers`; `[TLS:Session] Phase: Lobby`; no TLS warnings | Pass (owner; build with 2 systems, before OverheadGuard) | 2026-11-12 |
| 2.2  | Ready handshake                                   | Output shows `[TLS:PlayerService] <name> joined` then `<name> is ready`                         | Pass (owner) | 2026-11-12 |
| 2.3  | Walk to the cyan cube, press E (tap on mobile)    | Prompt "Toggle" appears within about 10 studs; cube glows; Output `[TLS:Debug] <name> toggled "ToggleTest" -> on`; again → off | Not run | |
| 2.4  | Hold/spam E on the cyan cube                      | Never more than about 4 toggles per second                                                     | Not run |      |
| 2.5  | Walk to the red cube, press E six times (slowly)  | Server: `Phase: Lobby -> Loading` … `Ending -> Lobby`; client `[TLS:Session]` prints the same changes | Not run | |
| 2.6  | Reset character (Esc → Reset), interact again     | Interaction still works after respawn                                                          | Not run |      |
| 2.7  | Local Server with 2 players: player 1 toggles     | Player 2 sees the cube glow; both clients log phase changes from the red cube                  | Not run |      |
| 2.8  | Local Server with 4 players                       | Four `joined` / `is ready` pairs; interaction works for each                                   | Not run |      |
| 2.9  | Close one client window during 2.7                | Output `[TLS:PlayerService] <name> left`; no errors; other player unaffected                   | Not run |      |
| 2.10 | Stop and Play again                               | Still exactly one `TLS_Prompt` per cube and one `TLS_Remotes` folder                           | Not run |      |
| 2.11 | Exploit paths (trigger from too far / through a wall / forged remote arguments) | Request ignored by the server                               | Not run — needs a custom test client | |
| 2.12 | Reconnect within 120 s                            | Output shows `<name> reconnected`                                                              | Blocked — needs a published place | |

## Draft map generator — manual tests in Roblox Studio

Commands are in `docs/MAP_GENERATOR.md`. Run them in the Command Bar with the game stopped.

| #    | Test                                                   | Expected                                                                                  | Result  | Date |
| ---- | ------------------------------------------------------ | ----------------------------------------------------------------------------------------- | ------- | ---- |
| M.1  | After Rojo sync, look at Explorer                      | `ServerStorage.TLS_DevTools.MapGenerator` exists with children `Builder`, `Layout`, `Plan`, `Shell` | Pass (owner, v1 files) | 2026-11-12 |
| M.2  | Run `generate()` (no map yet)                          | Output `[TLS:MapGenerator] Created Workspace.Station09: 29 rooms, 26 doors, 4 archways, 53 lights, … parts (layout v3, ceilings shown)` | Partially — the owner generated layout v2 in Studio; v3 not run | 2026-11-12 |
| M.3  | Run `generate()` again                                 | Warning "already exists - nothing changed"; still exactly one `Station09`                 | Not run |      |
| M.4  | Run `regenerate()` over the v2 map                     | Old map moved to `ServerStorage.TLS_MapBackups.Station09_v2_backup_…`; one new `Station09`; Output shows layout v3; room positions identical to v2 | Not run | |
| M.5  | Run `viewFromAbove()`                                  | Ceilings hidden; camera looks straight down; if the Baseplate is above, Output explains the limited view | Not run | |
| M.6  | Run `viewFromAbove("MainLab")`, then `"CommCenter"`, `"MainCorridor"` | Each room is framed from above with its interior visible; no dark slab covers it | Not run | |
| M.7  | With ceilings hidden, look at the station at an angle  | Rock between rooms is no higher than the lowest walls; floors, walls and door frames all still present | Not run | |
| M.8  | With ceilings hidden, click inside a room              | A wall, floor or prop is selected, never a ceiling or roof part                           | Not run |      |
| M.9  | Run `showCeilings()`                                   | Ceilings and roof are back; from outside the station is one closed block                  | Not run |      |
| M.10 | Run `hideCeilings()`, then press Play                  | Output `[TLS:OverheadGuard] N hidden ceiling part(s) shown for this play session`; ceilings visible in game; after Stop they are hidden again in Edit mode | Not run | |
| M.11 | Run `hideCeilings()`, then `regenerate()`              | New map is generated with ceilings still hidden                                           | Not run |      |
| M.12 | Lighting check with ceilings shown (Play Here in several rooms) | All rooms similarly lit: cold, dim, no white-out and no blue cast; tunnel and airlock red | Not run | |
| M.13 | Run `applyLightingPreset()`, look around, then `restoreLighting()` | Preset: no daylight, dark cold ambient. Restore: `Lighting` properties back to their previous values. Running the preset twice changes nothing the second time | Not run | |
| M.14 | Visual check inside                                    | No gaps between walls, floors and rock; no flickering surfaces; every doorway has a frame; lights on in every room | Not run | |
| M.15 | Play Here in the Elevator; walk to the Radio Mast, the Archive and through the Service Tunnel | Every passage is passable; thresholds do not stop the character; nowhere to fall out | Not run | |
| M.16 | Rename a hand-made Folder to `Station09` (generated one moved away), run `generate()` and `regenerate()` | Both refuse; the folder is untouched | Not run | |
| M.17 | Press Ctrl+Z after `regenerate()`                      | Previous state is restored                                                                | Not run |      |
| M.18 | Run `generate()` while the game is playing             | Refuses with "Stop the game first"                                                        | Not run |      |
| M.19 | Mobile emulator (Test → Device) walking the map        | Acceptable frame rate                                                                     | Not run |      |

## Expanded station (layout v4) — manual tests in Roblox Studio

| #    | Test | Expected | Result | Date |
| ---- | ---- | -------- | ------ | ---- |
| X.1  | Run `regenerate()` | Old map moved to `ServerStorage.TLS_MapBackups.Station09_v3_backup_…`; Output `Created Workspace.Station09: 55 rooms, 53 doors, 6 archways, 99 lights, … parts (layout v4, …)` (about 1,230 parts) | Not run | |
| X.2  | Explorer: `Workspace.Station09` | Eight zone folders `A_Entrance` … `H_Containment`, plus `Doors`, `Archways`, `Shell`, `Markers` | Not run | |
| X.3  | `viewFromAbove()` then `showOverlay()` | Every room labelled with name and purpose; the original rooms where they were; SPAWN, COPY VANTAGE, BREAKER, LOCKED and NEEDS POWER markers visible | Not run | |
| X.4  | `hideOverlay()`; and separately press Play with the overlay shown | Labels gone; in Play Output shows `Developer overlay hidden for this play session` and no labels are visible | Not run | |
| X.5  | `listRooms()` | 55 lines in Output | Not run | |
| X.6  | Walk: Junction → east to the Isolation Chamber | Passable; medical wing looks different from the corridors; quarantine part lit red before power | Not run | |
| X.7  | Walk: North Corridor → Archive Corridor → all four archive rooms | Passable; brick walls | Not run | |
| X.8  | Walk: Power Room → Service Corridor → Generator Hall → Pipe Tunnel → Cargo Corridor → Checkpoint → Observation Chamber → Signal Source | Passable; the Signal Source is a tall room with a large core | Not run | |
| X.9  | Walk: Cargo Corridor → Access Control → Lobby; Service Corridor east door → South Corridor | Both loops passable | Not run | |
| X.10 | Look above doorways from both sides | The wall above each door shows the name of the room beyond; text upright, not mirrored | Not run | |
| X.11 | Visual check of new wings | No gaps, no flickering surfaces, no light leaking through walls | Not run | |
| X.12 | Play the slice on the new map (sections below) | Still completable; breakers, lever, radio, console, elevator where they were | Not run | |
| X.13 | Frame rate while walking the whole station, PC and mobile emulator | Acceptable (about 1,230 parts, 99 lights without shadows) | Not run | |

## Version 0.5.0 — working doors, manual tests in Roblox Studio

Press **Play** with the generated map. Watch the Output window for `[TLS:Doors]` lines.
Start-up should log `63 door(s) set up` on layout v5.

| # | Test | Expected | Result |
| - | ---- | -------- | ------ |
| 1 | Walk through an ordinary lobby door (Elevator → Lobby) without pressing anything | Door is already open and passable | Partially tested: runtime state/collision confirmed; walking through not exercised |
| 2 | Stand in front of an ordinary open door | Prompt "Close — Door" appears in the middle of the doorway, not on the floor | Not tested |
| 3 | Press E | Panel slides down in about half a second and blocks the way; log `closed` | Not tested |
| 4 | Stand in the doorway and press E to close | Message "Something is in the way."; the door stays open | Not tested |
| 5 | Step away and press E | Door closes and blocks the way | Not tested |
| 6 | Walk into the doorway just as it closes | It reopens; you are not stuck inside the panel | Not tested |
| 7 | Try the Access Control → Cargo gate before its objective | Prompt "Locked"; the gate stays physically closed | Partially tested: runtime locked state confirmed; prompt was not pressed |
| 8 | Complete `UnlockAccessControl` | Direct Access Control → Cargo gate unlocks and animates open; the remaining gates follow their objective mapping | Not tested |
| 9 | Try the Airlock, Restricted Archive, Pipe Tunnel → Cargo, and final containment gates before their story events | Each configured story gate remains locked; ordinary side doors remain open | Partially tested: 14 locked gates confirmed at startup; each gate was not walked individually |
| 12 | Close a door between you and THE COPY | It cannot see you through it; it still finds its way (check `[TLS:THE_COPY]` log for path failures) | Not tested |
| 13 | Two players use the same door at once | One action at a time, no duplicate prompts, state matches for both | Not tested |
| 14 | Stop and Play again | Ordinary doors reset open; story gates reset closed/locked; no duplicate prompts or handles | Not tested |

## Version 0.4.0 — regression tests for the two reported bugs and the new systems

None of these has been run in Studio yet.

| #    | Test | Expected | Result | Date |
| ---- | ---- | -------- | ------ | ---- |
| V.1  | Press Play, read Output | `v0.4.0 started: 6 services, 15 systems`; `8 controllers`; `[TLS:THE_COPY] AI initialized: N observation points, stage Dormant` (15 on the v4 map); `[TLS:Atmosphere] Underground lighting, haze and colour grade applied…`; no red errors | Not run | |
| V.2  | **Power, any breaker.** Engage any one of the four breakers | Its handle stays engaged; count advances to `BREAKERS 1/4`; no order warning or trip | Not run | |
| V.3  | **Power, lever early.** Throw the lever with fewer than 4 breakers | "The lever will not move yet: n of 4 breakers engaged"; other breaker states remain unchanged | Not run | |
| V.4  | **Power, success.** Engage all four in any order, then throw the lever | "Emergency power starting…", surge, lights on, "Emergency power restored."; HUD `EMERGENCY POWER ONLINE`; objective becomes "Bring the communications relay online."; Output `[TLS:Power] Power state: OFF -> ON` and `[TLS:THE_COPY] Escalation: DORMANT -> AWARE` | Not run | |
| V.5  | Press E on the lever again; two players press it at once | "already on" / one start-up only; objectives never go back | Not run | |
| V.6  | Switchgear in Electrical Control (v4 map) | Before power: "dead". After: cabinet turns green, "Communications relay online.", radio shows INCOMING SIGNAL | Not run | |
| V.7  | Radio transmission to the end | Output `Escalation: AWARE -> HUNTING`, `Corridor sighting armed` | Not run | |
| V.8  | **THE COPY appears.** Walk into the main corridor after the transmission | Output `Spawn requested (scripted sighting)`, `Spawn successful: B_MainCorridor`; a tall dark figure with a faint glow at the far end; visible to every player | Not run | |
| V.9  | Wait about a minute in one room during stage Aware or later | Output `Spawn requested (a visit)…` then `Spawn successful: <room>`, or `Spawn failed: … no observation point…` explaining why not | Not run | |
| V.10 | Analysis console (v4 map), before and after the radio | Before: "only noise". After: console subtitles, then `Escalation: HUNTING -> HOSTILE` | Not run | |
| V.11 | Central computer after the trace | Elevator recalled; `Escalation: HOSTILE -> FINALPURSUIT`; it arrives quickly and chases | Not run | |
| V.12 | Final pursuit fairness | Sprinting and breaking line of sight still escapes it; it never appears in view | Not run | |
| V.13 | Elevator panel | Fade to black; subtitles of the rising signal with heavy interference; silence; "Thank you for bringing it outside."; completion card | Not run | |
| V.14 | Never more than one figure | At any time `Workspace.TLS_Runtime` contains at most one `TheCopy` | Not run | |
| V.15 | Reset your character during a chase; a second player joins late | No errors; it keeps working; the late joiner sees the current objective and power state | Not run | |
| V.16 | **First person.** During play | Camera is first person; own body not in the way; other players' characters fully visible; slight step bob, stronger when running; no nausea-inducing shake | Not run | |
| V.17 | First person after respawn, and with a document open | Still first person after Reset; with a document open the mouse is free and CLOSE can be clicked | Not run | |
| V.18 | **Flashlight in first person.** Press F, look up and down | The beam follows the view, including up and down; one beam only (no second light from the head) | Not run | |
| V.19 | Flashlight in multiplayer | The other player sees the forward beam from the character's equipped Tool; its state matches | Not run | |
| V.20 | Atmosphere | Dark but navigable with the flashlight; distant corridor ends fade; not foggy up close; after Stop, Lighting in Studio is as before | Not run | |
| V.21 | Disturbances | From stage Aware, the lights of your room stutter briefly now and then while the figure is away; never before power | Not run | |
| V.22 | HUD | Hint line under the objective; power line under it; completed objectives struck through; nothing overlaps on a phone-sized screen | Not run | |
| V.23 | Old map (29 rooms) | Two yellow lines `Objective RestoreSystems / TraceSignal will be skipped…`; the mission still completes | Not run | |
| V.24 | Frame rate on the v4 map during a chase | Acceptable on PC and in the mobile emulator | Not run | |

The tables below were written for 0.3.0. Where they differ from 0.4.0 (breakers no longer
reset, the radio wakes after the relay, the console needs the trace), the table above wins.

## Playable slice (version 0.3.0) — manual tests in Roblox Studio

Needs the generated map. None of these has been run yet. Controls: Shift sprint, F
flashlight, E interact, X close document.

### Start-up and spawning

| #    | Test | Expected | Result | Date |
| ---- | ---- | -------- | ------ | ---- |
| S.1  | Press Play, read Output | `[TLS:Power] 4 breaker panel(s); any-order operation enabled`; phase lines `Lobby -> Loading -> Intro -> Playing`; no power setup warnings or red errors | Not run | |
| S.2  | Watch the screen at start | Title card "STATION-09" for about 7 s, then the elevator room; character stands on the floor, not in a wall | Not run | |
| S.3  | Reset the character (Esc → Reset) | Respawns in the elevator | Not run | |
| S.4  | Play in a place without the map | One warning from WorldService explaining how to generate the map; no errors | Not run | |
| S.5  | Local Server, 4 players | All four in the elevator at different spots | Not run | |
| S.6  | Stop the game and look at Lighting properties | Same values as before Play (the dark lighting is runtime only) | Not run | |
| S.7  | Co-op: during the title card one player walks to the Power Room; after it, restore power before anyone else moves | Objectives catch up in order and end on the radio objective; nothing gets stuck | Not run | |

### Movement, stamina, flashlight

| #    | Test | Expected | Result | Date |
| ---- | ---- | -------- | ------ | ---- |
| P.1  | Hold Shift while walking | Faster; STAMINA bar drains in about 7 s; at zero the bar turns red and speed drops to walking | Not run | |
| P.2  | Release Shift | After about 1 s the bar refills; sprint works again from 25% | Not run | |
| P.3  | Hold Shift while standing still | Bar does not drain | Not run | |
| P.4  | Press F | A beam lights the walls ahead; HUD shows FLASHLIGHT ON; F again turns it off | Not run | |
| P.5  | Two players: one turns the light on | The other sees the beam | Not run | |
| P.6  | Leave the light on (or lower `BatteryMax` temporarily) | Percentage falls; below 15% the beam flickers and the bar is red; at 0 it switches off with a warning | Not run | |
| P.7  | With an empty battery, wait with the light off | Recharges slowly, never above 25% | Not run | |
| P.8  | Take a battery pack (Lockers) with a partly used battery | "Battery replaced", 100%, the pack disappears; with a full battery it is not consumed | Not run | |
| P.9  | Mobile emulator | RUN and LIGHT buttons on the right; both work; HUD readable | Not run | |

### Objectives, documents, power puzzle

| #    | Test | Expected | Result | Date |
| ---- | ---- | -------- | ------ | ---- |
| O.1  | Walk from the elevator into the lobby | Objective changes to "Find the emergency power controls"; the old one stays above it, dimmed and struck through | Not run | |
| O.2  | Read the document in the lobby | Viewer opens with title, date and text; CLOSE and X both close it | Not run | |
| O.3  | Read the memo in the Security Booth | Lists four breaker locations; the order is irrelevant | Not run | |
| O.4  | Enter the Power Room or switch any breaker | Objective changes to "Restore the facility power" | Not run | |
| O.5  | Before power: look around the corridors | Corridors dark; entrance lit; red lamps in the service tunnel and airlock | Not run | |
| O.6  | Switch any breaker | Panel turns amber and stays engaged; count advances toward 4/4; using it again does not disengage it | Not run | |
| O.7  | Pull the lever with fewer than four breakers | Warning "The lever will not move" with the remaining count; no breaker resets | Not run | |
| O.8  | Engage all four in any order, pull the lever | No order warning; all breaker states stay engaged | Not run | |
| O.9  | Pull the lever after all four breakers are engaged | Lights surge, corridor lights come on, emergency lamps go out, panels green, "Emergency power restored", objective changes | Not run | |
| O.10 | Two players at different panels | Both see every panel change | Not run | |
| O.11 | Inspect and use a breaker on each supported wall orientation | Panel housing clears the wall; its prompt appears within 10 studs and the interaction increases breaker progress | Partially tested: Studio Play found prompts on all 73 tagged interactables; BreakerPanel_2 prompt was enabled and projected onscreen, E changed 0/4→1/4, and repeated E stayed 1/4. The four wall orientations were not all exercised in Play. | 2026-12-09 |

### Radio, sighting, THE COPY, ending

| #    | Test | Expected | Result | Date |
| ---- | ---- | -------- | ------ | ---- |
| R.1  | Before power, look at the radio (Monitor Room) | Label "NO POWER", no prompt | Not run | |
| R.2  | After power | Label "INCOMING SIGNAL", notification about a receiver | Not run | |
| R.3  | Listen | Subtitles: static, "Station Nine... can anyone hear me?", pause, "Do not trust the voices.", pause with flicker, "IT KNOWS WE ARE LISTENING." with screen interference; then the objective changes | Not run | |
| R.4  | Walk into the main corridor afterwards | Lights flicker; a tall dark figure stands at the far end for a few seconds, or vanishes when approached; happens once | Not run | |
| R.5  | Use the console in the Comm Center before the radio | Message "No carrier signal"; no progress | Not run | |
| R.6  | Use the console after the radio | "Recall signal sent"; objective "Find a way to escape"; elevator panel gets a prompt | Not run | |
| C.1  | Fail the power puzzle, then wait near the lever with the flashlight on | Within about half a minute the figure may approach, stop and stare, then vanish; it does not chase | Not run | |
| C.2  | After R.6, walk back toward the elevator | Output shows `[TLS:Copy]` state changes; on sight: "IT HAS SEEN YOU.", interference, 2 s pause, then it follows | Not run | |
| C.3  | Sprint away and break line of sight | It loses you within about 5 s, searches, then disappears | Not run | |
| C.4  | Let it reach you | Screen fades to black, you wake in the Comm Center, others see "<name> was taken." | Not run | |
| C.5  | Watch it move through doorways | Follows corridors and doors, does not pass through walls | Not run | |
| C.6  | Check fairness over several minutes | Never appears in view or right next to a player; quiet periods between encounters | Not run | |
| E.1  | Activate FreightPlatform during "Escape through the freight elevator" | Final sequence starts at the cargo wing; arrival elevator cannot bypass extraction | Not run | |
| E.2  | Player joins mid-session | Sees the current objective and lighting state; is placed in the elevator | Not run | |
| E.3  | A player leaves during the puzzle or a chase | No errors; the others continue | Not run | |

## Standard scenarios (apply to every gameplay system)

Use **Test → Clients and Servers → Local Server** in Studio with the listed player count.

| Scenario                              | How                                                         |
| ------------------------------------- | ----------------------------------------------------------- |
| One player                            | Play (F5)                                                   |
| Two players                           | Local Server, 2 players                                     |
| Four players                          | Local Server, 4 players                                     |
| Player reconnecting                   | Published test place: leave and rejoin the same session     |
| Player leaving during an objective    | Close one client window mid-puzzle                          |
| Invalid interactions                  | Out of range, wrong phase, spammed input                    |
| Character respawning                  | Reset character during each system                          |
| Puzzle synchronisation                | Change puzzle state on one client, observe on the other     |
| Enemy AI behaviour                    | Trigger each state; confirm fairness rules                  |

Per-system tables are added here as each system is implemented.

## HUD, localization and lighting follow-up

| Test | Expected | Result | Date |
| ---- | -------- | ------ | ---- |
| Start Play in several facility zones | Areas are a little more readable while the flashlight remains the primary beam | Not run | |
| Advance the mission through several objectives | HUD shows readable localized current objective, hint, next two chain steps and progress | Not run | |
| Open each available note/document | Title and body display text, never localization keys such as `document.*` | Not run | |
| Switch the in-game language | HUD refreshes in the selected language when the experience table has a translation; otherwise readable English fallback appears | Not run | |

### Archive clearance and freight extraction

| # | Test | Expected | Result | Date |
| --- | --- | --- | --- | --- |
| A.1 | Read the optional archive security note in Personnel Records | Document shows a four-digit code and can be reopened; objective does not advance because of reading | Not run | |
| A.2 | Use the archive terminal when `AccessRestrictedArchive` is active, without reading the note | The keypad opens; the note is optional; the server still validates every submitted code | Not run | |
| A.3 | Enter an incorrect code | Keypad shows rejection, creates noise, and does not reset completed objectives | Not run | |
| A.4 | Enter the correct code | Restricted archive doors open; the objective chain advances | Not run | |
| A.5 | Walk away before submitting a code, or wait past the keypad session timeout | Server rejects the stale or out-of-range submission | Not run | |
| A.6 | Complete the final research objective and activate the FreightPlatform | Finale starts at the cargo wing and the mission ends; the arrival elevator cannot bypass extraction | Not run | |
| A.7 | Start on an older generated map | Existing archive door still locks at runtime; absent deep-archive doors do not cause errors | Not run | |

### Studio art sample — power equipment

| Test | Expected | Result | Date |
| --- | --- | --- | --- |
| Enter the Generator Hall in Play and inspect the generator from floor level | Generator silhouette, control face, gauges and status lamps are readable under the scene lighting | Not run | |
| Use each of the four breaker panels | Existing prompts still work; the correct panel state and objective feedback update | Not run | |
| Use the separate main pull lever after the required breakers | Lever interaction still works and starts the existing power sequence | Not run | |
| Inspect the art assemblies for collision and sightline issues | Decorations do not block player movement, prompts or line of sight to interactable anchors | Not run | |
| Test with two players at different panels | Both players see the same server-owned power state | Not run | |


### Studio task-prop art and power handles

| # | Test | Expected | Result | Date |
| --- | --- | --- | --- | --- |
| P.1 | In Play, use the next correct breaker | Its handle swings down and stays engaged; indicators show the new sequence state | Partially tested: BreakerPanel_2 prompt worked; server state changed to Engaged 1/4, the handle moved, and repeated E did not increment twice. Full four-panel sequence remains untested. | 2026-12-09 |
| P.2 | In Play, use any breaker in any order | Its handle moves to the engaged position and stays there; no breaker trips | Not run | |
| P.3 | Pull the main lever before all breakers are engaged | The lever moves down and returns; power remains off | Not run | |
| P.4 | Engage all breakers and pull the main lever | The main lever stays down and the existing power-restoration sequence completes | Not run | |
| P.5 | Walk through rooms containing the new task models and use their prompts | Props remain within their intended areas; prompts are visible and usable; no intended path is blocked | Not run | |
| P.6 | Walk into the main generator housing and approach its interaction face | Housing/base block movement; the interaction prompt remains reachable | Not run | |
| P.7 | Inspect task props in a second-player session | Shared task state and visible indicators agree for both players | Not run | |

## Phase 3 - December 2026 interaction and lighting update

| # | Test | Expected | Result | Date |
| --- | --- | --- | --- | --- |
| 3.1 | Play and approach a breaker panel and the main lever | Custom prompt appears over each BasePart anchor; action text and current breaker/lever state are readable | Partially tested — all five prompts appeared; one simulated lever press reached the server and was refused at 0/4; physical-key input and handle animation remain unchecked | 2026-12-06 |
| 3.2 | Engage all four breakers in any order, then use the main lever | All four stay engaged; lever reports remaining count until ready, then power restores | Not run | |
| 3.3 | Enter the station entrance at the start of a session | Circuit A lights are on and the entrance is readable; other circuits remain governed by the power puzzle | Partially tested — entrance readable at spawn; brightness balance not calibrated on mobile | 2026-12-06 |
| 3.4 | Move between areas with flicker enabled | No AtmosphereController Disconnect errors; only the current area runs its flicker effect | Partially tested — no Disconnect error observed in one Play run; area transitions not fully checked | 2026-12-06 |
| 3.5 | Inspect task placement and wall controls across rooms | Portable task models rest on shelves or worktops; the reviewed wall controls face into their rooms; anchors and walls remain intact | Partially tested in Edit — 21 placements across 13 rooms plus two pharmacy items; 0.03-stud clearances and no model overlaps; Play walk-through remains | 2026-12-06 |
| 3.6 | Start a fresh Play session and approach the breaker controls | Runtime prop setup completes without a TaskArt profile error; four breakers receive IDs/states/tags and all prompts render | Partially tested — startup, attributes, and prompts confirmed; simulated single lever press reached its handler; full breaker order and animation not exercised | 2026-12-06 |

## Stage 1 — THE_WARDEN visual prototype

| # | Test | Expected | Result | Date |
| --- | --- | --- | --- | --- |
| W.1 | In Edit mode, focus `Workspace.TLS_ArtReview.TLS_Review_Warden_Model` in Explorer and inspect its front, side and silhouette | Full 7.3-stud character is visible; helmet visor, layered armour and separated limbs read clearly | Not run | |
| W.2 | Inspect preview parts and their placement | All 37 parts are anchored with `CanCollide`, `CanQuery` and `CanTouch` disabled; the preview sits away from Station09 | Partially tested — verified through Studio Luau inspection; viewport capture returned a black frame | 2026-12-06 |
| W.3 | Start Play and inspect the station and Output | WardenAI clones the rig template and starts without errors; the off-map review asset does not affect the station | Not run | |
| W.4 | Observe THE_WARDEN during patrol and pursuit | Torso, head, arms and legs follow their motion bones; the Warden remains functional through its AI states | Not run | |
| W.5 | Observe Crawler in crawl and pursuit states | Body undulates and all six legs cycle without detached parts or Output errors | Not run | |
| W.6 | In Edit, inspect Copy, Listener and Crawler under `Workspace.TLS_ArtReview` | Static concepts remain off-map and are not mistaken for gameplay replacements | Not run | |
| W.7 | Show the objective HUD on a narrow viewport and advance a task chain | HUD stays onscreen; current objective, hint and next two localized steps remain readable | Not run | |
| W.8 | Start Play in several rooms, including the entrance and Generator Hall | Slightly brighter ambient profile keeps the station dark and readable; haze does not obscure nearby props | Not run | |

## Door, prop, interface and lighting repair — 2026-12-08

| # | Test | Expected | Result | Date |
| --- | --- | --- | --- | --- |
| R.1 | In Edit, inspect `Workspace.Station09.Doors` | All 63 Station09 panels and frames are neutral steel; only the 14 named plot gates have `Locked=true`; status lights retain their state colors | Edit check passed — all 63 panel/frame sets use neutral steel, 14 named plot gates retained; saved as place version 183; Play not run | 2026-12-08 |
| R.2 | In Play, open an optional room door before its objective | It opens normally; no stale place attribute blocks it | Not run | |
| R.3 | Activate Access Control during its active objective | Terminal display changes to unlocked and the direct Cargo Corridor door slides open | Not run | |
| R.4 | Approach the archive keypad and enter the correct code | Display changes on the terminal face; the restricted archive gate opens after success | Not run | |
| R.5 | Walk through all task rooms, including Access Control, Archives, Generator Hall and Comm Center | Wall-mounted task models align with their anchors; notes and pickups rest on visible worktops; no prop floats or blocks the intended route | Not run | |
| R.6 | Open and close a document, radio and archive keypad in first person | Cursor is available while each interface is open and camera capture returns after close | Not run | |
| R.7 | Enter the Airlock/lab and compare the Generator Hall with the corridors | White glare is gone; corners remain dark while nearby prompts and the forward flashlight beam remain readable | Not run | |
| R.8 | Advance the objective sequence on PC and a narrow/mobile viewport | The active objective is marked in progress, localized text and the next two chain steps remain readable, and no blank icon is shown | Not run | |

## Held tactical flashlight — 2026-12-08

| # | Test | Expected | Result | Date |
| --- | --- | --- | --- | --- |
| F.10 | Inspect `StarterPack.Tactical Flashlight` in Edit | Tool has a dark metal body, lens bezel, glass lens, grip rings, clip and switch; PointLight is absent; the legacy independent toggle script is disabled | Tested in Edit: 12 detail parts added; PointLight removed; legacy script disabled; Tool grip rotated 90 degrees; saved in Team Create version 216 | 2026-12-08 |
| F.11 | Turn the light off and respawn | The Tool starts in Backpack, its beam is off, and no duplicate camera/head light is created | Superseded by manual-equip follow-up below | |

## Manual tactical flashlight — 2026-12-08

| # | Test | Expected | Result | Date |
| --- | --- | --- | --- | --- |
| F.12 | Start a fresh Play session without pressing F | One existing Tactical Flashlight is in Backpack; hands are empty; beam, near fill and LED are off | Tested in Studio Play: count 1, parent Backpack, equipped/on false, both beams and LED off | 2026-12-08 |
| F.13 | Tap F once, then tap F again | Existing Weld eases the Tool into/out of the right-hand hold; beam starts off; no other inventory item is lost | Tested: Tool moved Backpack → Character → Backpack; `RightHand.RightGrip` Weld found; draw/stow video capture completed without warnings. First-person hand remains visually obscured by the existing large mesh | 2026-12-08 |
| F.14 | Hold F for one second | Exactly one draw/stow request occurs until F is released | Tested: one held press caused one transition; state remained unchanged during the hold | 2026-12-08 |
| F.15 | Focus a TextBox and press F | TextBox focus blocks the flashlight action | Tested with a focused runtime TextBox; server remained stowed and beam-off | 2026-12-08 |
| F.16 | With the Tool drawn, click twice; click again while stowed | Click toggles only the forward beam; clicking never draws a stowed Tool | Tested: LMB switched SpotLight/SurfaceLight/LED on then off; click while stowed left Tool in Backpack | 2026-12-08 |
| F.17 | Inspect beam, hand and casing in a dark corridor | One forward SpotLight at 70 studs, 45 degrees and Brightness 64 (8× previous config); no self-shadowed beam, subtle forward fill and dim casing LED | Tested in fresh Play: config/runtime values matched 64/70/45; F drew the Tool and click enabled it. Capture showed the doorway and floor ahead lit with the surrounding corridor dark. Existing model still obscures much of the lower view | 2026-12-09 |
| F.18 | Die while holding the Tool with beam on, then respawn | Beam switches off, Tool is stowed in Backpack, and a single usable Tool is available after respawn | Tested in Studio Play: new character, one Tool in Backpack, available true, equipped/on false, beam off | 2026-12-08 |
| F.19 | Remove the Tool during Play, then press F and respawn | No stale state; control panel hides while missing and a single Tool returns on respawn | Tested: available false, HUD hidden, F no-op; respawn restored one Backpack Tool and availability | 2026-12-08 |
| F.20 | Draw, stow and switch the beam with uploaded audio enabled | Draw/stow/click cues play quietly for the local player; other players do not hear UI clicks | Implemented with existing uploaded IDs; playback/permissions not verified | 2026-12-08 |
