# Asset Manifest

Every external or placeholder asset used by the game. No asset ID may be used in code unless
it is listed here with its source and licence.

Status values: **Final** · **Placeholder** (must be replaced before release) · **Needed**
(not yet present in any form).

## Currently used

No asset IDs are referenced anywhere in the project.

The draft map generator (`docs/MAP_GENERATOR.md`) creates only plain parts with built-in
Roblox materials and `PointLight`s. Everything it creates is a placeholder:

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
| Flashlight: a `SpotLight` on the character's head for other players, a camera-attached `SpotLight` for the local player; no visible torch | Placeholder | Held flashlight model and animation |
| Switchgear and analysis console: the map's placeholder boxes made interactive | Placeholder | Cabinet and console models |

### Audio

`Config/AudioConfig.luau` names every sound the game can play. **Every id is empty**: no
audio asset has been chosen or verified, so the game is currently silent apart from
Roblox's default character footsteps.

| Cue | Used for | Status |
| --- | -------- | ------ |
| `Ambient.Ventilation`, `Ambient.ElectricalHum` | Loops during play | Needed |
| `Interact`, `DocumentOpen`, `BatteryPickup`, `FlashlightClick` | Interface and pickups | Needed |
| `BreakerEngage`, `BreakerTrip`, `PowerOn`, `LightFlicker` | Power puzzle and lights | Needed |
| `RadioStatic`, `RadioVoice` | Radio transmission | Needed (voice lines need recording; subtitles are the fallback) |
| `DoorOpen`, `DoorClose` | Door system (`Systems/DoorSystem`, v0.5.0; cues are sent, ids still empty) | Needed |
| `DistantMetal` | Ambient one-shots (not triggered yet) | Needed |
| `CopyPresence`, `CopyAlert`, `Caught` | THE COPY | Needed |
| `Machinery` | Power and relay start-up | Needed |
| `FinalSignal` | The ending: a rising, distorted, voice-like signal (layered static and processed voice textures, not a human scream) | Needed — the most important missing sound |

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

### THE_WARDEN visual concept — 2026-12-06/07

The Studio place contains an isolated 7.3-stud, 37-part armoured character prototype at `Workspace.TLS_ArtReview.TLS_Review_Warden_Model`. Its generated procedural source is preserved in `ServerStorage.TLS_ArtReviewSource`. Preview parts are anchored with collision, query and touch disabled. `ServerStorage.TLS_ArtAssets.WardenRigTemplate` contains six animated art groups, and WardenAI clones this template at runtime. It is still a Roblox-part placeholder rather than a final Blender mesh. WardenAI now keeps this model in the world while it patrols and pursues; that behavior is implemented in source and is not runtime-tested. Copy, Listener and Crawler are separate static review previews and are not connected to their AIs. No external model asset or asset ID was added. The visual viewport capture was unavailable, so owner review and all Play behavior remain pending. The Team Create place was saved as Roblox version 153 on 2026-12-07 after the Warden AI source update.
