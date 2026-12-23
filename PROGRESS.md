# Progress

## Station 09 walk-in · 2026-12-21

**Partially tested.** The last film frame is now the playable corridor at 09-102. A marked staircase connects it to the original elevator room and lobby. A solo Studio run confirmed the handoff and a separate movement test completed EnterStation on foot. The station finish runs across 150 rooms. Party transfers, later scenes, survival systems and recovery need multiplayer testing. See [build, evidence and open work](docs/STATION09.md).

What actually exists, and how far each item has been verified.

Status vocabulary: **Implemented** (code written) · **Tested** (verified at runtime) ·
**Partially tested** · **Not tested** · **Blocked**.

"Static checks" means `scripts/check.sh`: Rojo build, StyLua, Selene, Luau strict type
analysis and the unit tests in `tests/`. Static checks do not prove runtime behaviour in
Roblox; that is recorded in `TESTING_CHECKLIST.md`.

_Last updated: 2026-12-09 — layout v8 room redistribution_

## Departmental redistribution and widened spine — layout v8 — 2026-12-09

| Item | Files | Status |
| ---- | ----- | ------ |
| Remove the separate grid arrangement, distribute the 86 added rooms among the eight color-coded departments, and widen `B_MainCorridor` from 12 to 16 studs | `MapGenerator/Layout`, `Plan`, `tests/map.luau` | Implemented and regenerated in Studio. The map has 150 reachable rooms, 166 passages (63 doors, 103 archways), and 175 lights; map test passed 7,786/7,786. Eight attached rooms were trimmed by two studs along the shared edge. Backup `Station09_v7_backup_20261209_173514` is present. |
| Give the themed wings room-specific equipment and keep long routes unobstructed | `MapGenerator/Builder`, `RoomDressing`, `RoomSignature*` | Implemented with residential, clinical, utility, research, damaged-sector, signal and airlock set-pieces. Studio confirms 79 models/409 parts; all fit within their room footprints and between floors and ceilings. Door/task clearance and visual appearance remain unverified because Studio screenshots are black. |
| Regenerate the room directory and map design notes | `docs/ROOM_DIRECTORY.md`, `docs/MAP_GENERATOR.md`, `GAME_DESIGN_DOCUMENT.md`, `PROJECT_PLAN.md`, `TESTING_CHECKLIST.md` | Updated from layout v8. |

## Map expansion — layout v6 — 2026-12-08

| Item | Files | Status |
| ---- | ----- | ------ |
| Append 86 rooms in six new districts; keep the original 64-room layout and pinned first 29 rooms unchanged | `MapGenerator/Layout`, `Plan`, `tests/map.luau` | Implemented; map geometry test passed 8,961/8,961; regenerated in Studio as layout v6, with v5 kept under `ServerStorage.TLS_MapBackups` |
| Give each new room a distinct size/height profile, zone palette, room number and one anchored themed set-piece from six procedural families | `MapGenerator/Builder`, `MapGenerator/RoomDressing`, `ZoneLightingConfig` | Implemented with built-in Roblox parts; 86 set-piece models present in Studio; final visual approval and device review remain pending |
| Connect all 150 rooms and keep map light count bounded | `MapGenerator/Layout`, `tests/map.luau` | 222 passages and 156 map lights; geometry flood-fill passed; Play character navigation succeeded from H_ResearchLab through I_BulkheadService to N_FinalAirlock. Studio Output also repeated `[TLS:Navigator] NoPath`, which needs a separate AI investigation |
| Extend zone lighting and regenerate room directory from layout data | `Shared/ZoneLighting`, `ZoneLightingConfig`, `scripts/generate_room_directory.luau`, `docs/ROOM_DIRECTORY.md` | 72 zone-light tests passed; room directory generated; `StreamingEnabled=true` and target radius 512 confirmed in Studio; streamed-out/mobile behavior remains unverified |
| Add story puzzles, secrets, room-specific narrative and finished art for the new districts | — | Not implemented; tracked as the next content phase |

## Follow-up — manual tactical flashlight — 2026-12-08

| Item | Files | Status |
| ---- | ----- | ------ |
| The existing Studio flashlight Tool stays in the Backpack until F is tapped. F only draws/stows; Tool activation switches the beam. TextBox focus and held-key repeats are ignored. Server state covers the Tool, beam, battery, death, respawn and loss cases. | `Systems/FlashlightSystem`, `Systems/FlashlightToolRig`, `Controllers/InputController`, `Controllers/FlashlightHudController`, `Shared/GameState` | Studio Play passed: one Tool in Backpack at spawn, F held for one second caused one transition, TextBox focus ignored F, LMB toggled only the beam, removal hid controls, and death/respawn restored one stowed Tool |
| Forward beam tuned to Range 70, Angle 45, Brightness 64 (8× the previous config); SpotLight shadows are off to stop the existing large MeshPart handle from self-shadowing the beam. The restrained SurfaceLight fill and dim casing LED are unchanged; original geometry and Tool grip are retained. | `Config/FlashlightConfig`, `Systems/FlashlightSystem`, `Systems/FlashlightToolRig`, `Controllers/CameraController`, existing `StarterPack.Tactical Flashlight` | Tested in fresh Studio Play: config and runtime SpotLight both read 64/70/45; F drew the Tool and click enabled the beam. Screen capture shows the doorway and floor ahead lit while the side corridor stays dark. The existing model still occupies much of the lower view; final hand/pose review remains |
| Bottom-left controls panel fades in when the Tool is available and after input. Existing owner-uploaded pickup, interact and flashlight-click recordings are used at reduced volume for draw, stow and beam switching. | `Controllers/FlashlightHudController`, `Config/AudioConfig`, `Systems/AudioService` | Panel text and fade appeared in Studio capture; draw/stow animation capture completed without warnings. Uploaded audio permission/playback remains unverified |

## Follow-up — doors, notes, breaker puzzle and handheld flashlight — 2026-12-08

| Item | Files | Status |
| ---- | ----- | ------ |
| Doors no longer receive Open/Close prompts, including doors tagged by an older place version. Ordinary routes start open despite stale lock attributes; only the explicit story-gate allowlist starts closed and opens on objective completion. The retired duplicate controller now forwards to `DoorSystem`. | `Systems/DoorSystem`, `Systems/WorldProps/Doors`, `Config/DoorConfig`, `Systems/DoorSystem/Rules` | Source, Rojo build, and format checks passed; Studio Play check pending |
| Documents and logs stay readable at any mission step and reopening them shows the same document again. Reading lore no longer completes or blocks objectives. | `Systems/InteractionSystem`, `Systems/DocumentSystem`, `Config/MissionGateConfig`, `Systems/SliceDirector`, `Config/ObjectiveConfig` | Source and static checks passed; Studio Play check pending |
| Mission object checks now use the full IDs from `PropList`; the missing transformer-room breaker has its own wall-mounted procedural model, animated handle and objective gate. | `Data/ObjectivePropIds`, `Data/PropList`, `Systems/SliceDirector`, `WorldProps/TaskArtIndustrial`, `Config/MissionGateConfig` | Implemented; prop-contract coverage and fresh Play Output passed with no missing objective props; transformer interaction remains untested |
| Four interactive breaker panels are selected from valid wall stations each run. Placement accounts for the station's one-stud wall thickness; interaction prompts are positioned within view and repaired after streamed/runtime prop creation. Locator light uses Range 14 and Brightness 1.5. | `Systems/PowerSystem`, `Systems/BreakerPlacement`, `Shared/PowerRules`, `Config/PowerConfig`, `Controllers/InteractionPromptController`, `tests/run.luau` | Tested in Studio Play on 2026-12-09: 73/73 tagged interactables had prompts; panel prompt was enabled and projected onscreen; E changed breaker state to 1/4 and moved the handle; a repeated E left it at 1/4. Full four-panel sequence remains untested. |
| Historical v216 flashlight behavior: `StarterPack.Tactical Flashlight` auto-equipped and F/click toggled its beam at Range 110, Angle 76, Brightness 30. The F-only draw/stow behavior and beam values were replaced by the manual-equip update above. | `Systems/FlashlightSystem`, `Controllers/CameraController`, `Config/FlashlightConfig`, Studio `StarterPack.Tactical Flashlight` | Tested at v216; this behavior is superseded. Current behavior and its pending Play checks are recorded in the section above. |

Validation for v216: 4,216 standalone checks across nine test files passed; Rojo build, sourcemap, StyLua, and `git diff --check` passed. `selene` could not fetch Roblox's API dump, and the targeted `luau-lsp` run lacked Roblox definitions. Studio Play verified the then-current automatic-equip behavior; the manual-equip update above has not yet been Play tested. The place model was saved as Team Create version 216; not published.

## Historical checkpoint — flashlight beam and mission start — 2026-12-08 (superseded by the held Tool update above)

| Item | Files / place content | Status |
| ---- | -------------------- | ------ |
| The local first-person flashlight now uses a forward camera SpotLight with `Range = 80`, `Angle = 76`, and `Brightness = 11`; F toggles it and the existing battery still drains. | `Config/FlashlightConfig`, `CameraController`, `FlashlightSystem`, `InputController` | Tested in Play: F toggled on and off; the beam lit the floor and wall ahead in the dark Morgue, and the entrance view did not wash out. |
| THE WARDEN and other players use the server-created head SpotLight with the same config. | `FlashlightSystem` | Implemented; visibility from a second player has not been tested. |
| Runtime task-art setup recognizes `FinalLog` as a document, so it no longer errors before the session auto-starts. | `WorldProps/TaskArt`, `SliceDirector` | Tested in Play: phase reached `Playing` and the error log was empty. |
| Access Control progression opens its three configured story doors; ordinary doors remain passable. | `DoorSystem`, `DoorConfig`, `Workspace.Station09.Doors` | Tested in Play: all three doors unlocked/open with non-collidable panels; zero ordinary doors were closed. |

That checkpoint used a camera light and a head light. The current implementation is the saved hand-held Tool described above.

The Studio place and map edits were saved to Team Create as version 198 after these Play checks.

## Update — zone lighting, monster director, objectives and HUD — 2026-12-07

| Item | Files / place content | Status |
| ---- | -------------------- | ------ |
| Zone lighting accepts legacy room-area labels and stable A–H IDs; new generator zones write A–H | `Shared/ZoneLighting`, `MapGenerator/Builder`, `ZoneLightingController` | Implemented; aliases and the A-area profile were checked; full room-transition review remains |
| Blackout and radio moments request zone-light overrides; AtmosphereController leaves Lighting ownership to ZoneLightingController | `EffectsController`, `AtmosphereController`, `AtmosphereSystem` | Implemented; source and Studio startup checked; each override still needs a visual trigger test |
| HUD receives per-player story hints for the objective chain; the in-game settings panel has been removed; lighting quality is selected automatically | `ObjectiveService`, `ObjectiveStory`, `TranslationCatalog`, `ZoneLightingController` | HUD hint appeared in Play; the current objective indicator and automatic quality selection still need a fresh runtime pass |
| All four monster AIs registered with MonsterDirector; a sprint noise produced Listener investigation orders | `MonsterDirector`, `NoiseService`, `CopyAI`, `ListenerAI`, `CrawlerAI`, `WardenAI` | Partially tested in Play; chase/catch and persistent patrol were not verified, and no active monster appeared for the X-ray check |
| Crawler ambush vent points | Studio map | Blocked for the current map: `TLS_Vent` tag count was 0. The map contains vent-shaped scenery, but none is authored as an ambush point |
| Local flashlight uses only its forward SpotLight; removed missing FillRange / FillBrightness accesses and the peripheral PointLight | `CameraController`, `FlashlightConfig` | Partially tested in a fresh Play: camera light contained one SpotLight and no PointLight; beam range and aim still need a visual walk-through |
| Legacy room-area names normalize to A–H; objective and lighting helpers have standalone coverage | `tests/zone_lighting.luau` and related test files | Tested: 9 Luau test files, 4,180 checks passed |

At that earlier checkpoint, the Studio MCP connection dropped during the final Play check. It reconnected on 2026-12-08; the fresh Play verification is recorded below. The `scripts/check.sh` wrapper could not launch because this Windows environment denied its `bash.exe` alias, so its components were run individually: Rojo build/sourcemap, StyLua, Workspace guard, and all 4,180 standalone Luau checks passed. `selene src` could not fetch Roblox's API dump. Repository-wide `luau-lsp analyze` still reports existing project diagnostics; the touched HUD helper introduced no new diagnostic.

## Update — Access Control door and story route — 2026-12-07

| Item | Files / place content | Status |
| ---- | -------------------- | ------ |
| Access Control terminal is accepted only while `UnlockAccessControl` is active; completing it unlocks and animates the neutral steel Access Control → Cargo Corridor door | `SliceDirector`, `DoorSystem`, `DoorConfig` | Implemented in source; **Not tested in Play** |
| Reusing the terminal after its objective is complete leaves the story door open; doors no longer have manual close interactions | `SliceDirector`, `DoorSystem`, `InteractionSystem` | Implemented in source; **Not tested in Play** |
| Pipe Tunnel → Cargo Corridor starts locked and only unlocks after `EngageTransformerBreaker`, removing the early tunnel bypass | `DoorConfig` | Implemented in source; **Not tested in Play** |
| Full strict story gating across every room, puzzle, radio event and interaction | `docs/AAA_HORROR_REWORK_ROADMAP.md` | Planned; early milestones are still remembered by the current mission system |
| Runtime task props use their authored wall anchors or sit on visible four-leg worktables; state text is placed on task displays | `WorldProps`, `WorldProps/Placement`, `PropList`, `TaskArt` | Implemented in source; Studio Play walk-through remains |
| THE WARDEN starts at a safe authored point after power, patrols between vantage points, chases visible players at the Aware stage, searches after lost sight, and returns to patrol without despawning | `WardenAI`, `WardenConfig` | Implemented in source; **Not tested in Play** |
| Persistent patrol/chase for THE COPY, THE LISTENER and THE CRAWLER, distinct final models, and full graphics pass | AI systems, Studio art, `AtmosphereConfig` | Planned; current non-Warden AI still uses temporary appearances; review models remain placeholders |

The preceding source-only update changed no Studio-owned objects. The map follow-up changed
only door colors and lock attributes under `Workspace.Station09.Doors`; other Studio map
objects were left untouched. The initial source pass had not run Play or tests; the later
validation below records the checks completed after the task-placement and UI fixes.

## Update — door access, task placement, cursor and darker lighting — 2026-12-08

| Item | Files / place content | Status |
| ---- | -------------------- | ------ |
| Ordinary Station09 doors ignore stale saved `Locked=true`; 11 explicit story gates stay locked until their configured objective. Access Control unlocks and opens the direct Cargo Corridor gate and the checkpoint route. Door panels use one neutral steel color. | `Config/DoorConfig`, `Systems/DoorSystem`, `Systems/SliceDirector`, `MapGenerator/Builder`, `Workspace.Station09.Doors` | Earlier version tested in Play with 14 saved locks; current allowlist changed to 11 and needs a fresh Studio check |
| Runtime task props use their authored map anchor; wall terminals face into their room. Unanchored props with a support entry get a four-leg worktable instead of a solid floating-looking plinth. | `Systems/WorldProps`, `Systems/WorldProps/Placement`, `Data/PropList` | Implemented and Rojo-synced; startup bound 93 tagged objects; room-by-room placement still needs visual review |
| Terminal status text and state colors appear on the task display; the objective HUD marks the current task as active and no longer renders a blank image icon. | `WorldProps/TaskArtParts`, `WorldProps/TaskArt`, `WorldProps/StateVisuals`, `HudController`, `SliceDirector`, `SecurityPuzzle` | Objective HUD tested in Play: readable current task, story hint, and next two tasks visible in Lobby; simulated objective index 0 kept the first task visible |
| Document, radio and archive keypad interfaces release the first-person mouse lock while open, then restore it on close. The in-game Settings panel and floating gear have been removed. | `InputController`, `DocumentController`, `RadioInterfaceController`, `KeypadController` | Implemented; not yet play-tested |
| A–H local lighting was darkened; bloom and haze were reduced, and the runtime base enables global shadows and prioritizes lighting quality. | `Config/AtmosphereConfig`, `Config/ZoneLightingConfig` | Tested in Play in area A: dark emergency tint, global shadows enabled, quality priority enabled, softness 0.25, HUD readable. Other areas and mobile performance still need review |

No room layout or external asset was added in this pass. The 200-room map is a future design
target; the current layout has 64 rooms. Grow toward 200 in checksum-safe district batches
after the upcoming map prompts are reviewed, with loops and shortcuts so one mission does not
require sprinting through every room.

Earlier Rojo-synced code was saved to Team Create as place version 153. The Studio door edits
were saved separately as place version 183. The current Rojo-synced scripts were saved to
Team Create as place version 188 after the Play checks. No room geometry or external asset
was added. The lighting mood is a tested first pass; the screenshot still shows blockout
walls and requires the planned art prompts and final environment assets.

## Update - interaction prompts, room props and entrance lighting

| Item | Files / place content | Status |
| ---- | -------------------- | ------ |
| Custom prompts render for all four breaker anchors and the main lever; state text is wired to BreakerState/LeverState | InteractionPromptController, InteractionVisualController, PowerSystem | Implemented; **Partially tested in Play** (all prompts observed; one simulated lever press reached the server and was refused at 0/4; handle animation and full sequence remain) |
| ArchiveTerminal now has a task-art profile, allowing WorldProps.ensure to finish and PowerSystem to register all breakers | WorldProps/TaskArt, PowerSystem | Implemented; **Partially tested in Play** (four breaker IDs, states and interaction tags initialized) |
| Atmosphere flicker no longer disconnects a not-yet-assigned Heartbeat connection; flicker work is cancelled when leaving an area | AtmosphereController | Implemented; **Partially tested in one Play run** (no Disconnect error observed; full area-transition cycle not checked) |
| Entrance circuit A remains on and is brighter; area A has a clearer warm profile | Studio place lights, AtmosphereConfig | Implemented; **Partially tested in Play** (entrance was readable at spawn) |
| Six wall controls face into their rooms; 21 small task models sit on shelves or worktops across 13 rooms; the pharmacy battery and medkit are on the pharmacy shelf | Studio place, TLS_ArtPreview models and existing anchors | Implemented; placement and clearances checked in Edit; Play walk-through remains |

## Runtime follow-up — breaker visibility and interaction — 2026-12-09

The client prompt controller now subscribes before scanning, retries binding to tagged objects that arrive later, and limits descendant tracking to world targets so creating BillboardGuis cannot recursively retrigger itself. In Studio Play, the client found prompts for all 73 tagged interactables; BreakerPanel_2 showed an enabled `Switch breaker` prompt. Pressing E engaged it (`ENGAGED 1/4`) and the handle moved; pressing E again kept the count at 1/4. The prompt's projection was confirmed onscreen in the same Play run. The screenshot tool did not render the 3D world, so this does not verify the panel's full visual appearance. All edits were in Rojo-owned source/config/docs; Play-only runtime state was discarded when Play stopped.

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
| Map generator, layout v8 (150 rooms, 8 departments) | Source geometry passed 7,786 checks; Studio regeneration and set-piece bounds passed. Visual approval, route playtest, mobile/streaming profile, and repeated monster `NoPath` logs remain open |
| Playable slice v0.3.0 (everything in the next section) | **Partially tested** — the owner saw the objective panel, document reader, stamina and battery indicators and interactions working in Studio; the rest is unverified |
| Main menu, lobby, party system, settings | Not implemented |
| Frequency and security-code puzzles | Not implemented |
| Door system (working doors, powered and locked doors) | Implemented; initial open/locked/collision state tested in Play; player-operated prompts and objective unlock sequence still need testing |
| Audio assets                 | 48 user-supplied IDs are configured; playback and experience permissions remain unverified |

## Version 0.5.0 — working doors

| Item | Files | Status |
| ---- | ----- | ------ |
| Doors become solid only while closed; ordinary doors start open, and story gates start closed | `Systems/DoorSystem`, `Config/DoorConfig` | Tested in Play on layout v5: 63 initialized, 49 open, 14 locked/closed, collision matched state |
| Doors use automatic opening: ordinary routes start passable and configured story gates open when their objective completes; players receive no Open/Close prompt | `Systems/DoorSystem`, `Config/DoorConfig` | Implemented in source; fresh Studio Play check pending |
| Doors with `RequiresPower`: without power they are forced open by hand (3.2 s, noise radius 60, below the 80 that wakes THE COPY); with power they open normally | `Systems/DoorSystem/Rules`, `Config/DoorConfig` | Rules unit tested (28 checks); manual forced-open behavior still needs Play testing |
| Locked doors refuse and say so; `DoorSystem.setLocked(id, false)` unlocks them. The configured Access Control objective opens the direct Cargo gate. | `Config/DoorConfig.UnlockedByObjective` | Initial locked state tested; objective-triggered unlock sequence still needs Play testing |
| A door never closes on a player: refused while someone stands in the doorway, and re-opens if someone steps in while it closes | `Systems/DoorSystem` | Implemented; **Not tested** |
| THE COPY: closed doors block its sight but not its path planning (PathfindingModifier, PassThrough) | `Systems/DoorSystem` | Implemented; **Not tested** — needs a Studio check that the planner really routes through closed doors |
| Door noise: open 8, close 14, forced 60 studs, through `NoiseService` | `Config/DoorConfig` | Implemented; **Not tested** |

Known limits: the configured door sound IDs still need a playback/permission check;
THE COPY does not open doors itself (it passes through them); a door cannot be locked
again by the player; doors are not yet reset by a session restart (there is no restart).
`selene` could not fetch the Roblox API dump; repository-wide `luau-lsp` analysis has
existing diagnostics. StyLua, the Rojo build, and the standalone unit tests passed.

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
| First-person camera with step bob; Tactical Flashlight Tool follows the character's hand | `Controllers/CameraController`, `Systems/FlashlightSystem`, `Config/CameraConfig` | Tool equip and beam axis tested in Studio Play; visual world illumination still needs owner review |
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
| 2 | Expanded station | **Layout v8 implemented and regenerated in Studio**: 150 rooms across eight departments; main spine widened to 16 studs; visual and route review pending |
| 3 | Visual transformation | **Started**: per-zone materials, door signs and six themed room-signature prop families. Final authored meshes, fog/post-processing, and Studio visual approval remain |
| 4 | Core gameplay | Slice plus first-person camera (0.4.0). Not done: working doors |
| 5 | Puzzles and story | Power puzzle, 8-objective mission, 6 documents. Not done: frequency, archive code and containment puzzles; the remaining lore discoveries |
| 6 | THE COPY | Six states plus five escalation stages (0.4.0). Not done: stalking state, field of view, new silhouette, animation |
| 7 | Cinematic horror | One scripted sighting and stage-driven disturbances. Not done: the other scare types, camera impulses |
| 8 | Final presentation | Not done: menu, lobby, settings, pause, credits, volume groups |
| 9 | Testing | Static only; Studio testing is the owner's |

The new wings are **architecture without gameplay**: they can be walked and are lit and
labelled, but nothing in them is interactive yet, and the mission still runs through the
original rooms.

## Expanded station — layout v5 (historical checkpoint)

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
| Power Restoration puzzle: four randomized breaker stations can be engaged in any order; the main lever requires all four | `Systems/PowerSystem`, `Config/PowerConfig` | Implemented in source; unit/static validation pending; Studio interaction check pending |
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
- **The Tool grip's pitch response still needs a visual pass.** Runtime vectors confirm its
  forward axis, but the Studio capture did not render the 3D scene.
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
| Roblox Studio MCP                            | **Tested** — `THE LAST SIGNAL` connected in Edit and Play on 2026-12-08 |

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

- Roblox Studio was unavailable during earlier passes; a connected Studio became available
  on 2026-12-08 and supports focused Play verification through MCP.
- `Session` and `Lobby` server modes and reconnecting need a published place.
- The map lives in the Studio place file, not in this repository.

## HUD objective and lighting update — 2026-12-08

| Item | Status |
| ---- | ------ |
| Darker zone lighting while retaining the existing flashlight settings; quality shadows are enabled at runtime | Implemented; entrance profile tested in Play |
| Objective HUD uses readable objective and hint text, shows the next two steps and mission progress | Tested in Play in Lobby; zero-index fallback also tested |
| Missing localization keys fall back to readable catalog text; locale translators can use the experience localization table | Implemented; **Not tested in Studio** |
| Reduced bloom/haze, darker profiles, and higher text contrast | `Config/AtmosphereConfig`, `Config/ZoneLightingConfig`, `Controllers/HudController` | Tested in entrance; other zones/mobile remain untested. Screenshot still shows blockout geometry |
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

## Retired camera flashlight prototype

| Feature | Files | Status |
| --- | --- | --- |
| The earlier local camera viewmodel was removed so the saved Tactical Flashlight Tool is the only model | `Controllers/CameraController`, `Systems/FlashlightSystem`, Studio `StarterPack.Tactical Flashlight` | Superseded; current Tool status and runtime checks are recorded at the top of this file |

The Tool keeps the owner's existing mesh; no additional mesh asset was uploaded.
