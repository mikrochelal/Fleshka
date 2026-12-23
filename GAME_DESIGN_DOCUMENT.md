# THE LAST SIGNAL — Game Design Document

## Film continuity · 2026-12-21

The player keeps the last shot's position. The lower corridor and stairs are part of A_Elevator for this run. EnterStation still requires entering A_Lobby. Yellow floor lines guide the first right turn. The film hides game overlays until control returns. The archive lead waits for the lobby. The original room graph and locks remain authoritative. See [Station 09 integration](docs/STATION09.md) for party, optional trials and ending rules.

Version 0.1 · living document · design intent, not implementation status
(for status see `PROGRESS.md`).

## 1. Overview

| Item      | Value                                                         |
| --------- | ------------------------------------------------------------- |
| Genre     | Psychological / atmospheric co-op horror, mystery, exploration |
| Players   | 1–4 per session                                               |
| Playtime  | 15–25 minutes                                                 |
| Platforms | Roblox PC + mobile                                            |
| Pillars   | Dread over jumpscares · fair monster · readable puzzles · co-op by radio |

## 2. Story

1998. STATION-09, an underground facility, studies an anomalous electromagnetic signal.
Staff report radios carrying voices of colleagues who are elsewhere, camera silhouettes in
empty corridors, messages from sealed rooms, and recordings of their own voices saying
things they never said. On 17 October 1998 contact is lost. The last transmission:
**"IT KNOWS WE ARE LISTENING."**

Years later a new signal appears. The players are the team sent to restore communications,
investigate, and retrieve the archive. The station is not empty.

The truth, never stated outright: the signal is not a message, it is the entity's means of
copying. Everything that listens to it is learned by it. Restoring the transmitter is what
it wanted. Origin stays unexplained.

## 3. Session flow

```text
Main Menu → Lobby (party, ready) → Loading → Story intro (text) → Cinematic intro
→ Gameplay: Entrance → Corridors → Laboratory → Communication Center
→ Final sequence (freight-elevator extraction) → Ending cinematic → Credits → Main Menu
```

Server phases (`Shared/GameState.luau`): `Lobby → Loading → Intro → Playing → Finale →
Ending → Lobby`.

### Lobby and sessions (technical decision)

One Roblox place runs in two modes:

- **Lobby server** (public): main menu, party creation/joining, ready checks. When a party
  starts, the server reserves a private server of the same place with
  `TeleportService:ReserveServer` and teleports the party there.
- **Session server** (reserved): detected via `game.PrivateServerId`; runs the story for
  that party only.
- **Studio / solo fallback**: teleporting does not work inside Studio, so in Studio the
  session starts in the same server. This keeps the whole game testable with Play.

Progress is session-based: nothing persists between sessions except client settings.

## 4. World — STATION-09

| Area                      | Purpose                         | Landmarks                                   | Gameplay                              |
| ------------------------- | ------------------------------- | ------------------------------------------- | ------------------------------------- |
| A. Entrance / Security    | Onboarding, first clues         | Freight elevator, checkpoint booth, lockers | Flashlight tutorial, first documents, breaker panel 1 |
| B. Research Corridors     | Tension, navigation             | Long main corridor, camera monitors, numbered doors | Power puzzle, first sightings, code clues |
| C. Experimental Laboratory | Lore core                       | Signal chamber, tape archive, evacuation mess | Frequency puzzle, recordings, code clues |
| D. Communication Center   | Climax                          | Radio mast base, central computer, keypad door | Security code, final transmission, escape |

Layout v8 keeps the eight existing color-coded departments and distributes 86 new rooms
through them (full room directory: `docs/ROOM_DIRECTORY.md`). Six visual themes describe
the new wings without creating extra department folders:

| Theme | Placed in | Landmarks | Planned gameplay |
| ----- | --------- | --------- | ---------------- |
| Industrial | Corridors, Power and Containment | Pumps, filters, cable vaults, pressure equipment | Utility routes and optional maintenance tasks |
| Residential | Entrance | Dormitories, mess hall, showers, laundry | Staff-life environmental storytelling |
| Medical | Medical | Imaging, treatment, decontamination and quarantine | Examination records and a close encounter |
| Research | Laboratory and Archives | Faraday cage, specimen archive, experiment rooms | Optional lore, recordings and puzzles |
| Ruined | Medical and Containment | Flooding, collapse, shelters and breaches | Hazards and secrets |
| Signal | Containment | Resonance core, central array, final airlock | Finale expansion |

All six themes are an optional connected blockout until mission objectives and story gates
are authored for those rooms. Department folders and color cues remain A–H.

Expanded room counts by department are A 22, B 15, C 21, D 6, E 27, F 9, G 9 and H 41.
The named landmarks below describe the original department anchors; the full v7 contents
and connections are in the generated room directory.

Archive clearance: optional documents can reveal the four-digit code, but reading a note is never required to advance the mission or open a door. Enter the code at the terminal in Document Archive; a wrong code creates noise but never removes progress. The final escape uses the Freight Elevator in the cargo wing.

Layout is a loop with one-way shortcuts that unlock as power returns, so the escape route
runs back through familiar, now-changed spaces. Each area has one dominant colour accent
(red emergency, cyan monitors, cold white lab light) for orientation.

## 5. Player systems

- **Movement:** walk 10 studs/s, sprint 17 studs/s. Sprint drains stamina (about 6 s full
  drain, 9 s regen, short regen delay; exhausted state forces walking until 25%).
- **Flashlight:** the existing Tactical Flashlight Tool starts in the Backpack. F draws or
  stows it; Tool activation switches its forward beam on or off. The server owns equipment,
  beam and battery state. Its SpotLight reaches 70 studs at a 45-degree angle, with a restrained
  forward surface fill. The local right arm and hand have their first-person transparency
  overridden only while it is drawn. The battery drains while on (about 5 minutes), battery
  pickups are found in the world, and the beam flickers below 15%. Other players and THE COPY
  can see its light.
- **Interaction:** proximity-based prompts (E / tap). Client requests, server validates
  distance, line of sight, phase and cooldown.
- **Documents:** collected to a shared team journal; some contain puzzle clues.
- **Radio:** scripted transmissions with subtitles; text quick-messages between teammates;
  the entity imitates transmissions.
- **Objectives:** server-driven list, one active objective shown in the HUD.
- **Failure:** a caught player is "taken" and returns at the last checkpoint after a delay.
  If every player is taken at once, the team restarts from the checkpoint. No permadeath.

All numbers are starting values and live in `ReplicatedStorage/Config`.

## 6. Puzzles

Solutions are generated by the server per session, so they cannot be memorised or read from
the client.

### 6.1 Power Restoration (Areas A–G)

Four breaker panels are placed around the station, plus a main lever. Players can engage
the breakers in any order; each engaged state synchronises for everyone. The main lever
stays unavailable until all four are engaged. Power then returns and story doors and
shortcuts unlock.

### 6.2 Frequency Calibration (Area C)

A receiver with coarse and fine dials (87.5–108.0 MHz). The target is assembled from three
clue fragments in the lab. Feedback: static thins and a carrier tone sharpens as the needle
approaches; a signal-strength meter rises. The frequency must be held for three seconds to
lock. The server owns the dial value and validates the lock.

### 6.3 Security Code (Areas B–D)

A four-digit code. Each digit is written on a collectible clue with a colour tag; the order
of colours is shown on a faded sign by the keypad. Wrong entry: error tone and red flash;
three wrong entries lock the keypad for 20 seconds and alert THE COPY. Correct: the
Communication Center opens.

## 7. THE COPY

Tall humanoid, never fully lit, never explained.

| State         | Behaviour                                                                 | Leaves when                           |
| ------------- | ------------------------------------------------------------------------- | ------------------------------------- |
| Dormant       | Not present in the world                                                  | Tension budget or scripted trigger    |
| Observing     | Stands at a distant vantage point, watches, does not approach             | Seen for too long / approached → Disappearing; noise → Investigating |
| Investigating | Walks to the last noise (sprint, failed puzzle, flashlight seen)          | Finds nothing → Searching; sees player → Pursuing |
| Searching     | Checks nearby points for a limited time                                   | Timeout → Disappearing; sees player → Pursuing |
| Pursuing      | Chases the seen player, slightly faster than walking, slower than sprint | Loses sight for several seconds → Searching |
| Disappearing  | Fades out when unobserved or at distance                                  | Always → Dormant                      |

Fairness rules (hard constraints for the implementation):

- Never spawns within line of sight or closer than a minimum distance to any player.
- Every pursuit is preceded by an audible warning and a reaction window.
- A catch requires sustained proximity, never an instant touch.
- Cooldown after every pursuit; a tension budget limits total pressure per session.
- Behaviour is driven by player actions (noise, light, puzzle errors), not by dice.

Structure: one state machine module, one module per state, server-side pathfinding with
`PathfindingService`, senses (sight cone + noise events) as a separate module.

### THE WARDEN — persistent territory hunter

After emergency power is restored, one Warden starts at a safe authored patrol point and
remains in the station. It follows patrol points instead of appearing beside players. At the
Aware stage it can pursue a player it sees anywhere in the station, follows the last known
position after sight is broken, searches nearby points, and returns to patrol without
despawning. Catching a player does not remove the Warden. The current source implements this
behavior, but it has not yet been checked in Play. THE COPY, THE LISTENER and THE CRAWLER
still need their own persistent lifecycle pass.

## 8. Scripted horror events

| # | Event                                   | Trigger                                 |
| - | --------------------------------------- | --------------------------------------- |
| 1 | Distant silhouette at corridor end      | First entry to the main corridor        |
| 2 | Radio plays a "recording" of a player   | After a document pickup in Area B       |
| 3 | Security monitor shows movement         | Looking at the monitor wall             |
| 4 | Facility lighting shuts down            | Shortly after power is restored         |
| 5 | A door opens by itself                  | Walking past a tagged door              |
| 6 | A message appears (terminal/wall)       | Returning to a previously visited room  |
| 7 | THE COPY appears briefly and vanishes   | Frequency lock                          |

Event 2 does not record real voice audio (not possible or permitted on Roblox). It replays
the player's own earlier radio quick-messages and name as distorted subtitles with static.

Each event runs once per session, is triggered by the server, and has a cooldown against
other events so they never stack.

## 9. Final sequence

Final transmission in the Communication Center → alarm, pursuit, escape through the freight elevator →
doors close, relief → a radio activates: **"Thank you for bringing it outside."** → fade to
black → short surface cinematic (a second signal answering) → credits → return to menu.

## 10. Visual, audio and UI direction

- Palette: dark grey, black, emergency red, muted cyan, cold white.
- Lighting: Future technology where the device allows, high contrast, subtle fog
  (`Atmosphere`), dust particles, restrained colour correction, film-grain/interference
  overlay for radio moments. Graphics setting scales effects for mobile.
- Audio: constant low room tone, positional sources, silence used deliberately.
- UI: built entirely in code (so it lives in Git), scale-based layouts, touch-size targets,
  safe-area aware. Screens: main menu (Play / Settings / Credits), lobby (player list,
  create/join party, ready, start), loading, HUD (stamina, battery, objective, prompt,
  subtitles), settings (master/music/SFX volume, camera sensitivity, subtitles, graphics),
  credits.

## 11. Technical architecture

### Runtime ownership update — 2026-12-07

- Facility zones use stable area IDs A–H. The runtime lighting controller also recognizes
  the older authored labels (`Entrance`, `Corridors`, `Laboratory`, `CommCenter`, `Medical`,
  `Archives`, `Power`, `Containment`) so existing Studio maps remain usable.
- `AtmosphereSystem` applies the session-wide base look. `ZoneLightingController` owns the
  local per-area lighting and quality tier; `AtmosphereController` handles local camera and
  particle effects without competing for the same Lighting properties.
- `MonsterDirector` keeps a decaying, server-side clue board for noise and sightings. It
  proposes targets only; each monster AI retains its own warning, sight, spawn and pursuit
  fairness rules. Crawler ambushes require authored `TLS_Vent` points in Workspace.
- Objective story hints are replicated as per-player presentation attributes. Client HUD
  code does not require the server-only objective/story data.

```text
ReplicatedStorage
  Shared/    Loader, Logger, Signal, RateLimiter, GameState (phases + attribute names),
             Net (every remote)
  Config/    GameConfig, PlayerConfig, FlashlightConfig, InteractionConfig, ObjectiveConfig,
             PowerConfig, CopyConfig, AudioConfig, AtmosphereConfig
ServerScriptService/TheLastSignal
  Bootstrap  (only Script)
  Services/  NetService, SessionService, PlayerService, ObjectiveService, WorldService,
             NoiseService
  Systems/   SpawnSystem, MovementSystem, FlashlightSystem, InteractionSystem, WorldProps/,
             FacilityLights, AtmosphereSystem, PowerSystem, DocumentSystem, RadioSystem,
             HorrorDirector, CopyAI/, SliceDirector, OverheadGuard, DebugInteractables
  Data/      Documents, Transmissions, PropList (server-only content)
StarterPlayerScripts/TheLastSignal
  ClientBootstrap (only LocalScript)
  Controllers/  SessionController, InputController, HudController, MessageController,
                DocumentController, EffectsController, AudioController
  UI/           Theme
```

How the pieces talk to each other:

```text
client input ──SprintIntent / FlashlightToggle──▶ NetService ─▶ Movement / Flashlight
ProximityPrompt ──────────────────────────────▶ InteractionSystem ─▶ handler by Kind
                                                  (Document, BreakerPanel, MainLever, Radio,
                                                   Battery, CommConsole, ElevatorPanel)
PowerSystem.restored ─▶ RadioSystem (wakes) ─▶ RadioSystem.finished ─▶ HorrorDirector
        │                                                                    │
        └────────────▶ SliceDirector.reach(...) ─▶ ObjectiveService ◀────────┘
noise (sprint, puzzle, console) ─▶ NoiseService ─▶ CopyAI
server ──attributes──▶ clients: phase, objective index, power (ReplicatedStorage);
                                stamina, battery, flashlight, dread (Player)
server ──events──▶ clients: Notify, Subtitle, ShowDocument, Effect, Sound (presentation)
```

- **Lifecycle:** bootstraps call `Loader.loadFolder`; modules expose `Init` then `Start`.
- **Networking:** remotes are declared in one shared module and created by the server.
  Every handler validates types, phase, player state and distance, and is rate limited.
  Clients send intent ("I want to flip breaker 3"), the server decides and replicates state.
- **State replication:** server-owned state is sent through remotes and instance attributes.
- **World contract:** the map is built in Studio and is not in Git. Code binds to it through
  CollectionService tags and attributes, never through fixed paths. Planned tags:

| Tag                | Put on                    | Attributes                         |
| ------------------ | ------------------------- | ---------------------------------- |
| `TLS_Interactable` | Part, Model or Attachment | `Kind`, `Id` (required strings); `ActionText`, `ObjectText` (optional); `RequireLineOfSight` (optional override; server distance checks remain mandatory) |
| `TLS_Document`     | Document pickup           | `DocumentId`                       |
| `TLS_Door`         | Door model (PrimaryPart = panel) | `DoorId`, `RequiresPower`, `Locked`; set at runtime: `DoorOpen` |
| `TLS_BreakerPanel` | Power puzzle panel        | `PanelId`                          |
| `TLS_Light`        | Facility light            | `Circuit`                          |
| `TLS_Zone`         | Invisible area volume     | `Area`, `ZoneId`                   |
| `TLS_CopyVantage`  | Observation point         | `Area`                             |
| `TLS_Spawn`        | Spawn/checkpoint          | `Checkpoint`                       |
| `TLS_Overhead`     | Ceilings and roof parts   | — (may be hidden in Studio; shown automatically while the game runs) |

  The list is finalised when each system is implemented; a validator will report missing or
  misconfigured tags in the Output window at startup.

- **Door access:** at session start, ordinary doors are open and passable. Only the explicit
  mission gates in `DoorConfig.LockedAtStart` or a map door marked `StoryLocked` start closed.
  Objective completion releases those gates according to `UnlockedByObjective`; lack of
  power alone does not close ordinary routes. All panels use neutral steel, while the frame
  indicators communicate access state.

- **Map bootstrap:** because the map cannot be authored from this repository, a development
  tool (`ServerStorage.TLS_DevTools.MapGenerator`, see `docs/MAP_GENERATOR.md`) generates a
  tagged draft blockout of all four areas under `Workspace.Station09`. It is run by hand
  from the Studio Command Bar, changes nothing if the map already exists, never deletes
  (rebuilding moves the old map to `ServerStorage.TLS_MapBackups`) and never touches content
  it did not create. The floor plan is data in `Layout.luau`; final decoration, lighting
  mood and hand-made props are added in Studio on top of the draft.

### Floor plan (layout v8: 150 rooms)

One connected structure carved out of rock: an east-west spine corridor with rooms wall to
wall on both sides, a junction hall at its east end, a north wing (laboratory) and a south
wing (communication center). Ordinary doors and optional side rooms are available for
exploration outside their matching objective. A curated set of mission gates remains locked
until its story event: the opening security sequence, the Airlock/lab threshold, restricted
archive access, the Pipe Tunnel route into Cargo, and the final containment/extraction gates.
The Access Control terminal opens the direct Cargo gate when its objective is active. Door
panels share neutral steel; small frame indicators communicate access state.
The original room and connection checksum is pinned to the approved layout. Layout v8
distributes 86 additional rooms among the existing A–H departments and widens
`B_MainCorridor` from 12 to 16 studs. The eight rooms attached along its sides are each
trimmed by two studs at the shared edge; their outer boundaries and doorway centers stay in
place. The previous disconnected 15-by-6 grid is removed. New corridor wings and transfer
rooms connect into the existing map; large room-signature props match their use, while long
passages stay clear. All 150 rooms are reachable through 166 passages. This expansion is a
procedural blockout and does not yet include room-specific objectives or narrative gates.
The full room list is in `docs/MAP_GENERATOR.md` and `docs/ROOM_DIRECTORY.md`.

| Area             | Rooms |
| ---------------- | ----- |
| A. Entrance      | Elevator, Lobby, SecurityBooth, Checkpoint, Lockers |
| B. Corridors     | MainCorridor, Office101, Storage102, MonitorRoom, Records104, PowerRoom, Maintenance, BreakRoom, Infirmary, Junction, NorthCorridor, SouthCorridor, ServiceTunnel |
| C. Laboratory    | Airlock, MainLab, SignalChamber, Archive, Observation, ColdStorage |
| D. Comm Center   | OperatorOffice, Antechamber, CommCenter, ServerRoom, RadioMast, RadioControl |
| E. Medical       | MedCorridor, MedReception, Examination, QuarantineCorridor, PatientRoom, IsolationChamber |
| F. Archives      | ArchiveCorridor, DocumentArchive, TapeStorage, PersonnelRecords, RestrictedArchive |
| G. Power         | ServiceCorridor, GeneratorHall, ElectricalControl, Ventilation, PipeTunnel |
| H. Containment   | CargoCorridor, FreightElevator, Checkpoint, ObservationChamber, SignalSource |

## 12. The game as built (version 0.4.0)

What is actually implemented, as opposed to the full design above.

**Flow:** elevator → lobby → four breakers in any order → main lever in the Power Room → switchgear in Electrical Control (communications
relay) → radio in the Monitor Room → silhouette in the main corridor → trace console in
Signal Analysis → central computer in the communication center recalls the elevator →
back to the elevator under pursuit → the signal follows.

| # | Objective | Completed when | THE COPY becomes |
| - | --------- | -------------- | ---------------- |
| 1 | Investigate the elevator and enter STATION-09 | A player leaves the elevator room | |
| 2 | Find the emergency power controls | A player reaches the Power Room or a breaker | |
| 3 | Restore the facility power | The lever is thrown with all breakers engaged | Aware |
| 4 | Bring the communications relay online | The switchgear is used (needs power) | |
| 5 | Investigate the anomalous radio transmission | The transmission has played to the end | Hunting |
| 6 | Trace the source of the signal | The analysis console finishes the trace | Hostile |
| 7 | Reach the communication center | The central computer recalls the elevator | FinalPursuit |
| 8 | Escape through the freight elevator | A player activates the FreightPlatform after the final research objective | |

Each objective has a one-line hint on the HUD. The intended mission flow is sequential:
future interactions and story routes must not complete or bypass inactive objectives. Zone
visits may be noticed early, but only count when their objective becomes active. If an
optional prop is missing on an older map, its objective may be skipped so the mission cannot
get stuck. The current implementation still remembers some early milestones; removing that
behavior across all systems is tracked in `docs/AAA_HORROR_REWORK_ROADMAP.md` Stage 1.

**Power Restoration as built:** four breaker panels are positioned across eligible power
rooms and may be activated in any order. Each breaker stays engaged; no note or random order
is required. The main lever refuses until all four are engaged, then restores power and
unlocks the next story routes.

**Player values:** walk 12, sprint 20 studs/s; stamina lasts about 7 s, returns after
1.2 s, and locks at zero until 25%. Flashlight battery lasts about 5 minutes, flickers
under 15%, recovers slowly to 25% while off; battery packs refill it. The existing Tool
stays in the Backpack until F is pressed, attaches to the right hand, and stows on F or death.
Its forward SpotLight is tuned to Range 70, Angle 45, Brightness 8, with a low-power forward
surface fill and casing LED. First-person camera adds a small step bob.

**THE COPY as built** (`Config/CopyConfig`). One entity per server. It appears only at map
observation points at least 40 studs from every player and out of everyone's sight; needs
1 s of continuous sight before reacting; a pursuit starts with a warning and a 2 s pause,
ends when sight is lost, and never lasts more than 25 s; a catch needs 0.8 s within 4.5
studs and returns the player to the communication center.

| Stage | Set by | Visits on its own | Chases | Pursue speed | Sight | Loses you after | Rest | Comes to noise of |
| ----- | ------ | ----------------- | ------ | ------------ | ----- | --------------- | ---- | ----------------- |
| Dormant | start | never | no | — | x1 | — | 35 s | a rejected breaker |
| Aware | power restored | every ~60 s | no | — | x1 | — | 35 s | a rejected breaker |
| Hunting | transmission heard | ~45 s | yes | 15 | x1.1 | 5 s | 28 s | + the radio |
| Hostile | signal traced | ~32 s | yes | 16.5 | x1.25 | 6.5 s | 18 s | + sprinting |
| FinalPursuit | elevator recalled | ~16 s | yes | 17.5 | x1.35 | 8 s | 8 s | + sprinting |

Stages only move forward, one at a time. Speed is the smallest part of the change: what
grows is how often it is present, whether it chases at all, how far it sees, how long it
holds on and what it hears. It is never faster than a sprint and never sees through walls.
From Aware on, the lights of a room a player is in stutter now and then while it is away.

**Scripted event built (1 of 7):** the corridor silhouette, event 1 in section 8.

**Ending as built:** fade to black; the signal rises (subtitles and heavy interference —
there is no audio yet); silence; "Thank you for bringing it outside."; completion card.

**Not built:** menu, lobby, parties, settings, the frequency and security-code puzzles,
working doors, the journal, voice imitation, audio assets, environment props, the intro
cinematic and credits.

## 13. Assets

No asset IDs are invented. Until permitted assets are chosen, sounds and models are
placeholders listed in `ASSET_MANIFEST.md`.
