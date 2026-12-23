# Project Plan

## Station 09 integration · 2026-12-21

**Partially tested.** The solo handoff, room finish and first objective have Studio evidence. Next verify two to four players, streaming on phones, every finale and accessibility. Confirm asset permissions, place IDs and entitlement behavior in a private test before release. See the [integration record](docs/STATION09.md).

Roadmap for THE LAST SIGNAL. Each phase is delivered as its own pull request, passes
`scripts/check.sh`, and is then verified in Roblox Studio using `TESTING_CHECKLIST.md`.
Actual status is tracked in `PROGRESS.md`.

## Current large rework — December 2026

The older phase table below is a historical version 0.3.0 baseline. Recent work fixes door
access, task-prop placement, task feedback, cursor control and expands the station to 150
rooms. Current implementation and verification status are in `PROGRESS.md` and
`TESTING_CHECKLIST.md`.

### Map expansion status and next pass

Layout v8 defines 150 rooms inside the eight existing color-coded departments. It retains
the original room identities and authored connections, redistributes 86 appended rooms by
department, and connects the station through 166 passages. The separate 15-by-6 grid is
removed. The main spine is widened from 12 to 16 studs, with its eight attached rooms trimmed
at their shared edge. New room-signature props distinguish clinical, residential, industrial,
research, ruined and signal spaces; long corridors stay clear. Studio regeneration confirms
150 rooms, 86 room plates and 79 set-piece models. Bounds checks pass, but the viewport
capture is black, so visual approval, route playtesting and desktop/mobile profiling remain
open before considering a larger room count. This remains a procedural blockout, not finished
mesh art or new mission content.
`Workspace.StreamingEnabled` is a Studio-only setting and must be enabled and checked there,
not from Luau. A 150-room layout does not by itself prove streaming improves performance;
measure loaded instances and client frame time first.

The December 7 integration pass added A–H zone lighting with automatic graphics-tier
selection, objective story hints, and a shared monster clue director. The in-game Settings
panel has since been removed. These systems now need a focused Studio verification pass:
inspect lighting transitions, confirm the flashlight beam in a room, observe a monster
pursue and catch, and add authored `TLS_Vent` points before testing the Crawler's ambush.
Luau unit tests pass; Selene and repository-wide LSP analysis remain blocked/failing as
recorded in `PROGRESS.md`.

## Where the project is (version 0.3.0)

Instead of finishing the phases strictly in order, a **playable vertical slice** was built
across them, so the game can be played and judged early:

| Phase | Delivered in the slice | Still to do |
| ----- | ---------------------- | ----------- |
| 2 Core | Everything | Verification in Studio |
| 3 UI | HUD, subtitles, notifications, document viewer, title and completion cards | Main menu, lobby, party, settings, loading screen |
| 4 Gameplay | Sprint, stamina, flashlight, batteries, documents, objectives, Power Restoration | Frequency Calibration, Security Code, door system, journal |
| 5 Horror | THE COPY (six states), radio transmission, one scripted event, audio architecture | Six more scripted events, voice imitation, audio assets |
| 6 World | Draft map, runtime gameplay objects | Final architecture, lighting mood, props |
| 7 Story | Title card, slice ending | Intro cinematic, full final sequence, credits |
| 8 Polish | — | Everything |

**Layout v8** expands the station to 150 rooms in eight departments (see
`docs/ROOM_DIRECTORY.md`). The current production order is the nine-milestone list in
`PROGRESS.md`; the recommended next steps are:

1. Review the regenerated v8 room dressing in a working Studio viewport, play-test routes and verify streaming behavior; fix issues from the walk-through.
2. Verify powered doors, story gates, and the archive code door across objective stages.
3. Extend the mission through the new wings (power puzzle in zone G, archive code in F,
   containment access in H, escape by the freight elevator) with the lore discoveries.
4. Environment dressing per zone, then THE COPY upgrade and the scripted scares.

**Earlier recommendation:** verify the slice in Studio and fix what the first real
run shows; then the door system and the Security Code puzzle (the code door already exists
on the map), then audio assets.

## Phase 1 — Project foundation

- Repository inspection, tooling, pinned versions (`rokit.toml`).
- `default.project.json` that maps code only and never `Workspace`.
- Bootstraps and module loader; shared `GameState`, `Logger`, `GameConfig`.
- Documentation set and static validation script.

**Done when:** `scripts/check.sh` passes and the two startup lines appear in Studio Output.

## Phase 2 — Core systems

- `NetService`: remote definitions, argument validation, per-player rate limiting.
- `SessionService`: server mode (lobby / session / Studio fallback) and phase machine.
- `PlayerService`: join, leave, respawn, reconnect handling, per-player session data.
- Interaction framework (server-validated, tag-driven) and server event bus.
- World contract validator (reports missing tags).

**Done when:** a tagged test part can be interacted with by two players in a Studio local
server, invalid requests are rejected, and phase changes replicate.

## Phase 3 — UI

- UI kit (theme, components, transitions), main menu, settings (persisted per player).
- Lobby: player list, party create/join/leave, ready, start.
- Loading screen and HUD (stamina, battery, objective, prompt, subtitles).
- PC and mobile layouts.

**Done when:** every button performs its action, verified on PC and in the Studio device
emulator.

## Phase 4 — Gameplay

- Sprint and stamina, flashlight and battery, pickups.
- Documents and team journal, objectives.
- Puzzles: Power Restoration, Frequency Calibration, Security Code.

**Done when:** all three puzzles can be solved and failed, with state synchronised between
players and solutions validated on the server.

## Phase 5 — Horror systems

- THE COPY: state machine, senses, pathfinding, fairness rules.
- Seven scripted horror events with a director that prevents stacking.
- Radio system and audio events, subtitles.

**Done when:** each AI state and each event can be triggered and observed in a test session.

## Phase 6 — World building

- Draft map generator for STATION-09 — **delivered early** (see `docs/MAP_GENERATOR.md`); layout v2 is one connected structure:
  floors, walls, ceilings, framed doors, rock shell and roof, lights, zones and placeholders.
- Layout iteration after playtesting (edit `Layout.luau`, regenerate).
- Lighting, atmosphere and post-processing presets; particles.
- Props and environmental storytelling built in Studio, tagged per the world contract.

**Done when:** the full route from entrance to elevator is walkable with all tags valid.

## Phase 7 — Story

- Story introduction and cinematic intro.
- Story events, final sequence, ending cinematic, credits, return to menu.

**Done when:** a complete playthrough from menu to credits works for 1 and 2 players.

## Phase 8 — Polish

- Performance pass (mobile), memory and network review.
- Multiplayer tests with 4 players, reconnect and leave cases.
- Bug fixing, balance of stamina/battery/AI, final asset replacement.

**Done when:** every item in `TESTING_CHECKLIST.md` is Tested and no placeholder remains in
`ASSET_MANIFEST.md`.

## Open decisions for the project owner

1. Final audio: use Roblox Creator Store audio (free, permitted) or original recordings?
2. THE COPY model: built from parts in Studio or a custom mesh?
3. Is a published experience available for testing teleport to reserved servers (needed for
   the real lobby → session flow; Studio uses the fallback)?
