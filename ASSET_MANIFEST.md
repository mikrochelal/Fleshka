# Asset Manifest

## Station 09 · 2026-12-21

[Audio inventory](docs/STATION09_AUDIO.csv) records the source IDs and status. Studio reported ListenerIdle missing. Its active ID is empty and the original reference below is historical. New unassigned entries are TODO_ASSET_AUDIO_LISTENER_IDLE, TODO_ASSET_AUDIO_LOBBY, TODO_ASSET_AUDIO_WIND, TODO_ASSET_AUDIO_MONSTER_VENT, TODO_ASSET_AUDIO_MONSTER_RAGE, TODO_ASSET_VOICE_FINAL_SIGNAL, TODO_ASSET_VOICE_ECHO, TODO_ASSET_VOICE_UNKNOWN and TODO_ASSET_VOICE_COPY. Keep them silent until approved. The yard, stair, station trim and scene stand-ins use procedural geometry and existing materials. No new external asset IDs. See [unresolved references](docs/STATION09.md).

Every external or placeholder asset used by the game. No asset ID may be used in code unless
it is listed here with its source and licence.

Status values: **Final** · **Placeholder** (must be replaced before release) · **Needed**
(not yet present in any form).

## Currently used

`AudioConfig.luau` contains 48 user-supplied Roblox audio IDs copied from the owner's
uploaded pack. They are **provisional**: this pass did not re-run the Studio asset
permission/playback verifier, so successful playback and experience ownership are not
confirmed. The older `AUDIO_VERIFICATION_REPORT.md` predates these IDs and describes an
earlier, invalid placeholder set.

The draft map generator (`docs/MAP_GENERATOR.md`) creates only plain parts with built-in
Roblox materials and `PointLight`s. Everything it creates is a placeholder:

Layout v6 adds 86 modular set-piece Models for districts I–N. These are procedural
assemblies made from anchored Roblox Parts (six theme families: industrial, residential,
medical, research, ruined and signal) with room-number plates. They have no external asset
IDs. They are functional blockout art and require a visual pass before release; they do not
yet constitute 86 individually authored final models.

| Generated content                                   | Status      | Replace with                              |
| --------------------------------------------------- | ----------- | ----------------------------------------- |
| Floors, walls, ceilings, rock shell and roof (blockout) | Placeholder | Final architecture / textured geometry |
| Door frames (jambs, header, threshold) and half-transparent walk-through door panels | Placeholder | Door models driven by `Systems/DoorSystem` (the panel is made solid at runtime) |
| Ceiling light fixtures (neon boxes)                 | Placeholder | Final fixtures and lighting design        |
| `Placeholder_*` boxes (desk, lockers, generator, monitor wall, lab benches, receiver, tape shelves, keypad, central computer, radio station, server racks, mast base, main lever) | Placeholder | Final props / puzzle models |
| `BreakerPanel_1..3` boxes                           | Placeholder | Breaker panel models for the power puzzle |

Created by the game at runtime (version 0.3.0), also from plain parts and all placeholders:

| Content                                              | Status      | Replace with                         |
| ---------------------------------------------------- | ----------- | ------------------------------------ |
| THE COPY body (`Systems/CopyAI/Body.luau`): six dark boxes forming a tall figure, moved without animation | Placeholder | Rigged, animated character model |
| Documents: a paper box on a plinth                   | Placeholder | Paper / clipboard models             |
| Radio receiver: a box on a table                     | Placeholder | Radio model                          |
| Battery packs: a box on a crate                      | Placeholder | Battery model                        |
| Elevator control panel: a wall box                   | Placeholder | Panel model                          |
| Floating text labels on breakers, lever and radio    | Placeholder | In-world displays / indicator lamps  |
| Tactical flashlight: existing `StarterPack.Tactical Flashlight` MeshPart with hand grip and 12 welded detail parts; one server-controlled lens SpotLight, no PointLight halo or camera/head copy | Placeholder | Final owner-approved mesh and hand animation |
| Switchgear and analysis console: the map's placeholder boxes made interactive | Placeholder | Cabinet and console models |

### Audio

`Config/AudioConfig.luau` names every sound the game can play. User-supplied IDs are
assigned to 48 cues, while the generic `Door` alias is empty. Treat the assigned IDs as
unverified until `scripts/verify_audio_assets.luau` and in-game playback succeed. Empty IDs
are skipped silently. No custom animation asset IDs are assigned yet.

| Cue | Used for | Status |
| --- | -------- | ------ |
| `Ambient.Ventilation`, `Ambient.ElectricalHum` | Loops during play | Provisional user-upload IDs; verify in Studio |
| `Interact`, `DocumentOpen`, `BatteryPickup`, `FlashlightClick`, `FlashlightDraw`, `FlashlightStow` | Interface, flashlight handling and pickups | Provisional user-upload IDs; Draw/Stow reuse the uploaded Pickup/Interact recordings at reduced volumes; verify in Studio |
| `BreakerEngage`, `BreakerTrip`, `PowerOn`, `LightFlicker` | Power puzzle and lights | Provisional user-upload IDs; verify in Studio |
| `RadioStatic`, `RadioVoice` | Radio transmission | Provisional user-upload IDs; verify in Studio; subtitles remain the fallback |
| `DoorOpen`, `DoorClose` | Door system | Provisional user-upload IDs; verify in Studio |
| `DistantMetal` | Ambient one-shots | Provisional user-upload ID; verify in Studio |
| `CopyPresence`, `CopyAlert`, `Caught` | THE COPY | Provisional user-upload IDs; verify in Studio |
| `Machinery` | Power and relay start-up | Provisional user-upload ID; verify in Studio |
| `FinalSignal` | The ending signal | Provisional user-upload ID; verify in Studio |

### Monster animation clips

`Config/MonsterAnimationConfig.luau` currently has 29 empty clip IDs. The procedural
`AnimationController` is the fallback until each animation is uploaded and its owned asset
ID is verified.

| Monster | Empty clip IDs |
| ------- | -------------- |
| THE COPY | Idle, Observe, Walk, Search, Run, Vanish, Grab |
| THE LISTENER | Idle, Listen, Walk, Search, Run, Vanish, Grab |
| THE CRAWLER | Idle, Observe, Walk, Search, Run, Emerge, Vanish, Grab |
| THE WARDEN | Idle, Alert, Walk, Search, Run, Vanish, Grab |

## Needed (identified from the design, nothing chosen yet)

| Asset                                   | Type        | Used by                   | Status | Notes |
| --------------------------------------- | ----------- | ------------------------- | ------ | ----- |
| Facility room tone / ambience loops     | Audio       | All areas                 | Needed |       |
| Radio static, carrier tone, squelch     | Audio       | Radio, frequency puzzle   | Needed |       |
| Radio voice lines (incl. final line)    | Audio       | Story, ending             | Needed | Subtitles are the fallback until recorded |
| Footsteps, doors, breakers, keypad      | Audio       | Gameplay feedback         | Needed |       |
| THE COPY presence and pursuit cues      | Audio       | Enemy AI                  | Needed |       |
| THE WARDEN visual concept               | Model       | Enemy AI                  | Placeholder | 37-part Studio concept; six-segment rig template is cloned by WardenAI; final Blender mesh pending |
| Menu and ending music                   | Audio       | UI, ending                | Needed |       |
| THE COPY character model                | Models      | Enemy AI                  | Placeholder | Static off-map concept preview; not connected to AI |
| THE LISTENER character model             | Models      | Enemy AI                  | Placeholder | Static off-map concept preview; not connected to AI |
| THE CRAWLER character model              | Models      | Enemy AI                  | Placeholder | Static off-map concept preview; not connected to AI |
| Custom player sprint animation           | Animation   | Character movement       | Needed      | Studio generation returned no asset ID; Roblox default locomotion remains available |
| Facility props (desks, racks, monitors) | Models      | World                     | Placeholder | 115 station assemblies use built-in parts; final Blender meshes pending |
| UI icons (stamina, battery, settings)   | Images      | HUD, menus                | Needed | Drawn with UI primitives until final icons exist |

## Rules

1. Prefer original assets or assets the project owner uploaded.
2. Roblox Creator Store assets are allowed when their licence permits use; record the asset
   ID, creator and URL here.
3. A placeholder is never presented as final.

### Studio power-equipment art preview

The saved Studio place (version 122) now contains assembled part models for four breaker panels, a separate main pull lever, and the main generator. They sit under the existing interactable anchors; breaker tags and `PanelId` attributes were retained. This is a **Placeholder** art pass, not final production geometry. No external assets or asset IDs were used. The original anchor blocks are hidden with their original visibility and collision values saved in attributes so the preview can be rolled back.

### Studio task-prop art prototypes — 2026-12-06

The saved Roblox place (version 130) contains 115 purpose-built assemblies under its Placeholder_* anchors (111 newly added and four previously existing previews preserved), plus three separately anchored breaker-panel models. Runtime-only objective objects also receive named assemblies from Systems/WorldProps/TaskArt. Main-generator base and housing parts have collision enabled. The current art uses built-in Roblox geometry; no external asset IDs were introduced. These are prototypes for the visual direction, not final Blender meshes.

The prototypes establish distinct task silhouettes, but runtime placement has not been aligned
to every intended desk, shelf and wall surface. That mounting pass is tracked in
`docs/AAA_HORROR_REWORK_ROADMAP.md` Stage 2; no final or external model assets have been
added for this pass.

The runtime `TransformerBreaker_TransformerRoom` uses a procedural wall-mounted cabinet,
high-voltage label, status lamp and animated switch handle. It is created only for the Play
session as a clearly provisional task model; it uses built-in Roblox geometry and no external
asset ID.

### THE_WARDEN visual concept — 2026-12-06/07

The Studio place contains an isolated 7.3-stud, 37-part armoured character prototype at `Workspace.TLS_ArtReview.TLS_Review_Warden_Model`. Its generated procedural source is preserved in `ServerStorage.TLS_ArtReviewSource`. Preview parts are anchored with collision, query and touch disabled. `ServerStorage.TLS_ArtAssets.WardenRigTemplate` contains six animated art groups, and WardenAI clones this template at runtime. It is still a Roblox-part placeholder rather than a final Blender mesh. WardenAI now keeps this model in the world while it patrols and pursues; that behavior is implemented in source and is not runtime-tested. Copy, Listener and Crawler are separate static review previews and are not connected to their AIs. No external model asset or asset ID was added. The visual viewport capture was unavailable, so owner review and all Play behavior remain pending. The Team Create place was saved as Roblox version 153 on 2026-12-07 after the Warden AI source update.

### Tactical flashlight Tool — 2026-12-08

The saved `StarterPack.Tactical Flashlight` uses the existing MeshPart `rbxassetid://77929264701203` from the open Studio place. Twelve welded metal, glass and rubber details add a bezel, lens, tail cap, grip rings, clip, switch and status strip. The previous automatic-equip behavior and beam settings were superseded by the manual-equip update below. The Studio Tool geometry and grip remain unchanged; no new mesh asset was uploaded or published.

The Tool now starts in the Backpack and F draws/stows it; Tool activation only switches the beam. The server creates one forward SpotLight (Range 70, Angle 45, Brightness 8), a low-power forward SurfaceLight fill and a dim status LED on the existing casing detail. The existing right-grip Weld eases during draw/stow, and the local right arm/hand transparency is overridden while the Tool is drawn in first person. Grip motion uses the existing Tool/MeshPart geometry. `FlashlightDraw` and `FlashlightStow` reuse the owner's uploaded Pickup and Interact recordings at reduced volumes; all flashlight cues remain provisional until asset permission and playback are verified. No new asset IDs, mesh, or animation upload was introduced.

### Owner-uploaded audio IDs

All IDs below came from the owner-provided upload list. They are provisional until the Roblox asset verifier and in-game playback succeed. The earlier verification report covers a previous set of placeholder IDs.

| Cue | Asset ID |
| --- | -------- |
| Click | `rbxassetid://88954888472237` |
| Pickup | `rbxassetid://133728832256491` |
| Alert | `rbxassetid://131323311985064` |
| RadioStatic | `rbxassetid://113890431381662` |
| Hum | `rbxassetid://122383848326541` |
| Metal | `rbxassetid://79948163901186` |
| PowerUp | `rbxassetid://118850674658267` |
| Heartbeat | `rbxassetid://83355026329386` |
| CopyFootstepWalk | `rbxassetid://133776864202971` |
| CopyFootstepRun | `rbxassetid://126061790840382` |
| CopyBreathing | `rbxassetid://101064782873067` |
| CopyDisappear | `rbxassetid://116508568057329` |
| ListenerIdle | `rbxassetid://1270303894854888` |
| ListenerHeadTurn | `rbxassetid://96505788935739` |
| ListenerAlert | `rbxassetid://131647189502997` |
| ListenerFootstep | `rbxassetid://135734658202070` |
| ListenerDisappear | `rbxassetid://138911412405533` |
| CrawlerCrawl | `rbxassetid://84554809988664` |
| CrawlerFastCrawl | `rbxassetid://106280498726950` |
| CrawlerScrape | `rbxassetid://139573822600946` |
| CrawlerAmbush | `rbxassetid://136120543033469` |
| CrawlerEmerge | `rbxassetid://104005509670229` |
| CrawlerDisappear | `rbxassetid://126537548567936` |
| WardenFootstepHeavy | `rbxassetid://84632108804613` |
| WardenPatrol | `rbxassetid://100342407594367` |
| WardenAlert | `rbxassetid://125395812988091` |
| WardenArmorClank | `rbxassetid://97697091859262` |
| WardenDisappear | `rbxassetid://134868118948723` |
| Ventilation | `rbxassetid://71110982779627` |
| ElectricalHum | `rbxassetid://130936655214476` |
| Machinery | `rbxassetid://131339897239847` |
| RadioVoice | `rbxassetid://88907844622474` |
| LightFlicker | `rbxassetid://128744619044414` |
| DistantMetal | `rbxassetid://132447222219039` |
| PowerOn | `rbxassetid://83187810467036` |
| PowerOff | `rbxassetid://77055840526150` |
| BreakerEngage | `rbxassetid://137083442588466` |
| BreakerTrip | `rbxassetid://102238102451332` |
| DoorOpen | `rbxassetid://135641712646165` |
| DoorClose | `rbxassetid://103712209515654` |
| FlashlightClick | `rbxassetid://113750279389889` |
| BatteryPickup | `rbxassetid://126387757514096` |
| Interact | `rbxassetid://79422382819952` |
| DocumentOpen | `rbxassetid://88395600940822` |
| CopyPresence | `rbxassetid://113314940115947` |
| CopyAlert | `rbxassetid://75932592509250` |
| Caught | `rbxassetid://114831182647084` |
| FinalSignal | `rbxassetid://85107325365748` |

## Flashlight model status

| Asset | Source | Status |
| --- | --- | --- |
| `Tactical Flashlight` | Existing Studio Tool and user-provided MeshPart asset `rbxassetid://77929264701203`; detail Parts are standard Roblox geometry | Existing model retained; manual F equip, hand-grip easing, forward beam/fill and casing LED implemented in source; Play/visual review pending |
