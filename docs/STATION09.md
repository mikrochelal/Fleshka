# Station 09 · continuity build · 2026-12-21

## Open the playable station

Open [STATION09_FINAL.rbxl](../build/Station09/STATION09_FINAL.rbxl) with **File → Open from File** or Ctrl+O. Press F5 in Studio. The local run includes both the film and the original station. Press Shift+F5 to stop. The scenery changes are applied in Play mode. Editor mode still shows the original sets. A standalone Rojo build carries only code. [STATION09_DISPATCH_FINAL.rbxlx](../build/Station09/STATION09_DISPATCH_FINAL.rbxlx) is the separate lobby for local development.

1. Wait for the shared opening to finish. Control returns beside 09-102. That door is a landmark.
2. Follow the yellow line for about 37 studs. Take the first marked right, go up the stairs and turn right into A_Lobby. The first mission advances here.
3. Continue to UnlockAccessControl. The initial tape directions wait for lobby entry. Profile language sets the mission language. The first route is available in Russian and English.

The run SHA-256 is `517b4c61359e388cd7acafccc9d8a9504987b84d904edeccba18e3878ee2ccdf`. This is a local development copy. No publishing, transactions, uploads or edits to the owner's source place took place.

## Why the first room works

An earlier build used a black transition and moved the character to the old Start marker. WalkIn now finds the film and station through tagged parts and WorldService. Before the first shot it aligns the cabin and the landing with a side entrance under A_Elevator. ApproachStairs adds 30 treads and a walkable landing under TLS_Runtime. The rise is 18 studs and measured headroom is 7.13 studs. The lower corridor and stairs extend the logical entrance room. The 150 original rooms, 63 doors, 103 archways, mission locks and layout checksums stay in place.

ConfirmExit checks the live root, the actor's slot and room at 84.49 seconds. The client blends to the first-person view and releases the camera at 87 seconds. The normal handoff keeps the current character and location. Recovery can still use the original spawn if the set is incompatible, the scene is aborted or an actor is missing or displaced. Late joins and respawns require separate checks.

FilmMask suppresses unrelated game windows even when they arrive late, nameplates, prompts, large accessories and offstage objects. It keeps story captions and the opening titles. The radio header sits opposite the native menu. ClientBootstrap waits for the mask to finish before initializing gameplay. Native Roblox controls and the desktop pointer can remain visible. In Play mode the yard and its car are staged 380 studs higher, with their own snowfield, road, perimeter and lighting. The cabin's frozen dust is smaller and sparser. The corridor stays visible through the last line.

NightPass and StationFinish apply the corridor palette to every tagged room. Concrete upper walls, dark enamel, trim, sector colors, floor markings, conduits and caged fixtures carry the visual treatment across the station. Sector lighting reuses the existing color grading and bloom. These are shared finishes with sector variations. Individual room layouts and story props remain hand-authored. Exit labels have dark backing panels. Sector A uses shorter, softer light pools under normal power. The server reported 3,670 finish instances across 150 rooms. Streaming remains enabled with minimum radius 64 and target radius 512. Phone performance has not been measured.

## Other systems in this build

| Area | Status | Behavior and remaining checks |
| --- | --- | --- |
| Source audit | Tested | The audit inventory separates the active map from backups. The earlier 109,231-instance package included 97,683 archived instances. This run contains 11,602 instances including 6,297 under Station09 and 1,144 under TheDescent. Runtime objects are separate. |
| Party and loading | Partially tested | Dispatch has a 12-player lobby, groups up to four, ready state, difficulty, a seven-second countdown and host succession. TransferService checks the server-side ticket, roster and source. BarrierService waits for connected players, characters, profiles and clients. No timeout forces an incomplete party to start. StudioPartySize defaults to one. Verify multi-client loss, the 15-second grace period, retries, reserved servers and return. |
| Profile and accessibility | Partially tested | Studio uses memory. Published persistence uses a versioned profile with language, preferences, badge and personal records. Some legacy text and accessibility controls still need coverage. There is no global leaderboard. |
| Scenes and endings | Partially tested | The opening plays in Studio. Server time and attributes synchronize later scenes. Breach leads to a playable escape. Surviving players meet at H_FreightElevator for Seal. Deeper follows a full surviving team including revives. Echo follows losses. A wipe ends the run. The secret branch is disabled. Preview supported scenes with F7 during Studio play. Seen scenes use unanimous hold-to-skip where enabled. The standard intro runs in full. |
| Staging and journal | Implemented | Several later scenes use simple procedural sets or a viewport. Fire, blackout and decompression effects need art and gameplay passes. The journal stores scripted words and run events. It does not collect player chat. A tape exit records a side choice and triggers Recording so the campaign continues. |
| Pursuit and trials | Partially tested | Configurable hunt pressure, an asymmetric Copy rig, signal queue and room routes accompany 5–8 seeded trials alongside the 51 main objectives. Relay, hold, delivery, sequence, frequency and wiring variants need balance tests. Full vent navigation, bespoke animation coverage and advanced hallucinations remain open. |
| Survival and recovery | Partially tested | Shelter, breath, vent warning, countermeasures, sharing and an ally radio hold are prototypes. The first optional trial can grant a free team recovery. The run allows two total recoveries and at most one paid recovery per player. Purchases are off. Test duplicates, late receipts, credit recovery and eligibility around wipe or escape before enabling them. |
| Production wiring | Blocked | StationConfig leaves TODO_PLACE_LOBBY, TODO_PLACE_RUN and TODO_PRODUCT_REVIVE at zero. Published travel, store persistence and paid recovery require approved IDs and private test coverage. |

## QA and maintenance

- **Tested** in Studio solo. See [filtered Studio output](../build/Station09/studio-solo.log). Server output confirmed release without movement at (-32.25, -75, 41.61743), EnterStation and 29 client controllers. Samples of the opening, yard, cabin and landing showed no unrelated game panels. The corrected radio header appeared at the top right in the QA run. The compact objective appeared at the upper right with the route in Russian. The system chat returned after the scene.
- **Tested** in a [walk-through copy](../build/Station09/studio-walk.log) using regular Humanoid movement from the exit to (24.68, -57, 9.99). The server credited EnterStation in A_Lobby. The HUD switched to 2 / 51 and showed the tape tip. The solo and walking logs here were captured before the last contrast and notification adjustments. Only ApproachConfig, StationFinish and MessageController changed after those tests.
- **Tested** again with [the final six-leg walk](../build/Station09/studio-final-walk.log). The verification place and the release were compared by instance, hierarchy and property. Only the client bootstrap differed, with a temporary Studio-only movement driver. The walk ended at (24.63, -57, 9.99). The second objective, archive message and dark sign boards appeared. The completion toast cleared the objective panel. A transient toast can briefly cover a sign at this viewing angle. The released client contains no walking driver.
- **Tested** locally. Protected service mapping, Rojo builds and sourcemap, development tools mapping, StyLua, binary round-trip and compilation of 192 runtime sources succeeded. Two entry scripts are active. Regenerating the translation tables in a scratch copy produced no changes in nine files. All 16 standalone suites passed, including 7,786 map checks, 15,584 station checks, the four-slot approach checks and 15,968 translation checks.
- **Partially tested.** The Git Bash launch of scripts/check.sh hit Windows access error 0xC0000022. Checks were run separately in PowerShell. Selene used a local Roblox definition cache and reported zero errors and 25 warnings. The full Luau analyzer still reports 72 distinct type diagnostics. None of those diagnostics or warnings pointed to files changed in the station integration. Four extra harnesses (audio, animation, run_integration and run_localization) depend on Roblox services and failed under standalone Luau. No clean full-suite claim.
- **Not tested.** Complete all [remaining playtests](../TESTING_CHECKLIST.md), especially narrow screens, the 2–4-player handoff and a slow client. Check the original Studio decal with ID 0 in E_Morgue and legacy asset warnings for 203785492, 91053003428022 and 86471104777968. Studio also reported plugin load and PBR warnings. ListenerIdle failed to load and is disabled pending a permitted replacement. [Audio inventory](STATION09_AUDIO.csv) records provisional IDs and unassigned cues. Asset rights remain unverified.

## Preserve and resume

The original archive is in `backups/Signal09-20261218/01-originals.zip`. [Inventory](../build/Signal09_Audit/Audit/) includes Tree, Sources, Rooms, Passages, Marks, Audio, Masters, Outliers, Repository and Quarantine CSVs. The separate audit place is preserved. Staged snapshots in `backups/Station09-Handoff-20261219` run from before.zip through 20-signs.zip. The checked release, project sources, docs and filtered evidence are in 21-ready.zip. Restore a snapshot into a separate directory and compare before merging. Never replace a Studio map with the output of a code-only build.

Use [START_HERE](../graphify-out/obsidian/START_HERE.md) for the local index and [graph.html](../graphify-out/graph.html) for navigation. The regenerated graph has 1,234 nodes and 2,727 edges with no missing endpoints. Typed Luau extraction is partial. Verify details in source. Refresh in PowerShell from the project root.

```powershell
$env:PYTHONUTF8 = "1"
$env:GRAPHIFY_OUT = (Resolve-Path graphify-out).Path
graphify update src
graphify export obsidian --dir graphify-out/obsidian
```

[Roblox testing modes](https://create.roblox.com/docs/studio/testing-modes) · [Teleport between places](https://create.roblox.com/docs/projects/teleport)
