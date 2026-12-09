# Task for the coding agent: integrate the "monsters, graphics, objectives, AI, X-ray" pack

Read `CLAUDE.md` first; all its rules apply. The owner unpacked new files into the repo.
Nothing here was run: no Luau runtime was available when they were written. Treat every
file as **Implemented / Not tested** until `scripts/check.sh` and a Studio Play test pass.

## 0. Place and check the files

1. Compare the paths in this pack with `default.project.json`; move files if the real
   Rojo mapping differs (pack assumes `src/ReplicatedStorage/{Config,Shared}`,
   `src/ServerScriptService/{Systems,Data}`, `src/StarterPlayerScripts/Controllers`,
   `src/ServerStorage/DevTools`, `tests/`). No existing file may be overwritten.
2. Make the four new tests (`tests/zone_lighting.luau`, `monster_rigs.luau`,
   `monster_director.luau`, `monster_debug.luau`) use the same require style and runner as
   the existing tests, and add them to `scripts/check.sh`.
3. Run `stylua src tests`, then `scripts/check.sh`; fix every finding.

## 1. Graphics (Controllers/ZoneLightingController + Config/ZoneLightingConfig)

- Check `Systems/AtmosphereSystem`: if it changes Lighting during play (not only at start),
  make the two cooperate so they do not fight over the same properties.
- Make sure the map has `TLS_Zone` volumes with `Area` = A..H for every area (MapGenerator).
- `EffectsController`: on the blackout event call `ZoneLightingController.pushOverride("Blackout")`
  and `clearOverride()` when power returns; on radio/transmission moments
  `pushOverride("SignalSurge", seconds)`.
- Settings menu graphics option: set the local player attribute `TLS_GraphicsQuality`
  to `Low` / `Medium` / `High`.

## 2. Monster models (MonsterModels, MonsterAnimator, MonsterRigSpec, DevTools/MonsterRigBuilder)

- In each `*AI/Body.luau`, use `MonsterModels.clone(name)` when it returns a model, else keep
  the placeholder. Read `EyeHeight` from the model attribute instead of the constant.
- In `AnimationController`, before procedural animation of a state, call
  `MonsterAnimator.setState(model, name, state)`; skip procedural when it returns true.
- The new rigs use Motor6D joints. If `AnimationController` animates by writing
  `BasePart.CFrame`, add a path that writes `Motor6D.Transform` for parts that have a
  Motor6D, otherwise joints will fight it. Keep the placeholder path unchanged.
- Add the empty animation ids to `ASSET_MANIFEST.md`.

## 3. Objectives (Data/ObjectiveStory)

- Show `ObjectiveStory[id].hint` under the current objective in the HUD (server sends it
  with the existing objective text; clients never require server Data).
- Add the hint strings to all localization tables.
- `OBJECTIVE_COVERAGE_MATRIX.md` says 47 objectives but lists 55 unique ids; reconcile the
  number with `Config/ObjectiveConfig` and fix the doc.

## 4. One mind (Systems/MonsterDirector)

Wire the director; it only suggests targets, every AI keeps its fairness rules.

- Each AI's `Start()`: `MonsterDirector.register("Copy" | "Listener" | "Crawler" | "Warden", adapter)`
  with `getPosition`, `isBusy` (true while Pursuing/catching) and `order(kind, target, reason)`:
  - `Investigate`: if not Pursuing, go Investigating toward `target` (like a heard noise).
  - `Ambush` (Crawler): appear at the vent `target` only through the normal appear rules
    (not in sight, minimum distance), then Lurking.
  - `Watch` (Copy): if Dormant and the tension budget allows, appear at vantage `target`
    in Observing.
  - `Herd` (Copy): appear at vantage `target` out of sight, then Investigating toward the
    group, with the usual audible warning before any pursuit.
- `NoiseService`: call `MonsterDirector.reportNoise(pos, strength, source, player)` per event.
- `ListenerAI` hearing: `reportHeard(pos, strength)`; any sight hit: `reportSighting(...)`.
- `SliceDirector`: `setObjective(worldPosition)` when the objective changes;
  `setCopyStage(stage)` next to every `CopyAI.setStage`.
- Confirm the vent tag (`MonsterDirectorConfig.VentTag`, default `TLS_Vent`).
- Ask the owner before changing `HorrorDirector`'s random wake-up; the GDD says monster
  behaviour must come from player actions, not dice.

## 5. X-ray (Systems/MonsterDebug + Controllers/MonsterDebugController, F7 in Studio)

- In every AI think loop: `MonsterDebug.publish(model, { name, state, stage, target,
  lastKnown, lastNoise, order = MonsterDirector.lastOrderFor(name), why })`.
- At every early return in THE COPY's spawn/appear logic call
  `MonsterDebug.absent("Copy", "<reason>")`. This is how we find why THE COPY stopped
  appearing in the last playtest.

## Done when

`scripts/check.sh` is green; `PROGRESS.md`, `TESTING_CHECKLIST.md`, `ASSET_MANIFEST.md`,
`GAME_DESIGN_DOCUMENT.md` updated; a 1-player Studio Play shows area looks changing, the
rigs (after `buildAll`), objective hints, `[TLS:Director]` lines and the F7 X-ray.
