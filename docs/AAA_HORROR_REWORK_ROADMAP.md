# THE LAST SIGNAL — horror rework roadmap

This roadmap tracks the current large rework requested by the project owner. Code and map
changes are delivered in small playable slices; Studio runtime behavior stays **Not tested**
until it is checked in Roblox Studio.

## Stage 0 — Access Control and the freight route

**Status:** Implemented in code; not tested in Play.

- Completing the active `UnlockAccessControl` objective unlocks and animates the neutral-steel door
  between Access Control and the Cargo Corridor.
- The Pipe Tunnel to Cargo Corridor door starts locked and unlocks after
  `EngageTransformerBreaker`, so the tunnel cannot skip the transformer objective.
- The Access Control terminal refuses early use and can reopen its door after the objective
  has already completed.

**Accept when:** the terminal opens the correct door; the Pipe Tunnel route stays blocked
until the transformer breaker task; both routes remain walkable once authorized; stopping
and starting a new session restores their initial locked states.

## Stage 1 — Strict mission progression

**Status:** Planned. The current mission still remembers some early milestones; the door
changes in Stage 0 close the specific freight shortcut only.

- Audit every objective callback, interaction kind, zone trigger, puzzle completion, radio
  event and co-op path against `ObjectiveConfig.List`.
- Reject player actions whose objective is not active, with a localized hint explaining
  what must happen first.
- Keep irreversible world progress. If a valid persistent action can occur before its task,
  either gate the action or reconcile its saved state when the objective becomes active.
- Lock each mission-critical route using exact door IDs and objective IDs; retain optional
  exploration only where it cannot skip story-critical tasks.
- Cover late join, respawn, simultaneous interactions and older maps without required props.

**Accept when:** walking into future rooms, using future terminals, or triggering future
events cannot mark objectives complete or skip their puzzle; completing each objective opens
only its intended next route; a late joiner sees the same mission state.

## Stage 2 — Task models mounted to the environment

**Status:** Planned. Studio contains task-art prototypes, but runtime placement still uses
room coordinates, floor offsets and simple plinths; exact support-surface alignment is not
complete.

- Make every task model communicate its purpose: breaker panels, generator controls,
  terminals, documents, valves, gauges, medical equipment and signal hardware each get a
  distinct silhouette and readable state.
- Place each model on its intended wall, desk, shelf or machine using tagged/attributed
  support anchors or an explicitly reused authored anchor.
- Calculate placement from the support part's surface and orientation; keep the interaction
  target on the usable face and preserve collision and player clearance.
- Keep runtime-created models inside `Workspace.TLS_Runtime`; do not overwrite map furniture
  or add Studio-owned objects into Rojo-managed folders.

**Accept when:** every mission prop is visibly attached to the right furniture or wall, can
be reached from the player side, has no floating/gap/intersection, and remains in the same
place after a fresh session.

## Stage 3 — Persistent monster patrol and pursuit

**Status:** Partially implemented in source; **Not tested in Play**. THE WARDEN now starts a
single safe patrol after power is restored, follows authored vantage points, can pursue
visible players anywhere once active, searches after losing sight, and returns to patrol
without despawning. THE COPY, LISTENER and CRAWLER still use their earlier appearance and
disappearance behavior.

1. Verify THE WARDEN's single safe start, authored patrol loop, chase and search behavior in
   Roblox Studio; fix any pathing or animation issues shown by the first run.
2. Keep the Warden in the world when it loses a target; the source now returns it to patrol
   instead of vanishing or teleporting near a player.
3. Give THE COPY, LISTENER and CRAWLER the same persistent lifecycle while preserving their
   distinct senses, movement, territory, animation and counterplay.
4. Add lockers/hiding spots with server-validated entry/exit, line-of-sight and sound rules;
   monsters search nearby hiding spots instead of seeing through walls or tracking a hidden
   player perfectly.
5. Keep chase speed and recovery windows fair for solo and co-op play; expose balance values
   through each monster's config module.

**Accept when:** a monster can be watched patrolling between rooms, starts a chase only when
its own senses detect a player, follows a valid route without teleporting, searches after
line-of-sight loss, respects a closed hiding spot, and produces useful `[TLS:<entity>]` logs.

## Stage 4 — Distinct monster models and animation

**Status:** Partially implemented. THE WARDEN has a rigged Roblox-part concept. THE COPY,
THE LISTENER and THE CRAWLER are review-only static concepts and are not connected to their
AI bodies.

- Establish a separate silhouette, material language and readable threat cue for each
  entity before importing final Blender meshes.
- Rig each model for its required locomotion and state animations, then connect it to the
  matching `Body` and `AnimationController` module.
- Preserve a safe placeholder path when a final mesh or animation asset is not available;
  record external asset IDs in `ASSET_MANIFEST.md` and never invent IDs.

**Accept when:** each AI displays only its own model, moves and turns without broken joints,
and switches correctly between idle, patrol, alert, chase, attack and recovery states.

## Stage 5 — Station graphics and lighting

**Status:** In progress as a blockout. The project already applies a runtime atmosphere
preset and has a brighter entrance; architecture and most props remain blockout geometry.

- Set a coherent industrial psychological-horror look: readable cold work lighting, warm
  safe/legacy pools, restrained emergency red, haze in long corridors and stronger contrast
  around story objects.
- Give rooms different light levels and fixture types while preserving a navigable baseline
  on low graphics settings and mobile.
- Add material variation, trim, cables, decals and controlled environmental clutter after
  task placement is fixed; keep corridors and doorways clear.
- Tune post-processing and fog from configuration; restore editor Lighting values after Play.

**Accept when:** the entrance reads clearly, deep rooms feel darker without becoming
unplayable, objectives remain legible without the flashlight, no effect hides prompts, and
the mobile emulator keeps a usable frame rate.

## Stage 6 — Integrated Studio review

**Status:** Not started for this rework.

- Review each stage in Edit mode, then run the listed Studio checks with the owner.
- Record actual results in `TESTING_CHECKLIST.md`; do not label a change Tested from static
  analysis alone.
- Save the Studio place only when Studio-owned content has changed. Source-only work stays
  in the repository until synced through Rojo.

**Owner review checkpoints:** first confirm the Access Control door and route order; then
the Warden patrol/chase; then task placement and the other monster silhouettes; finally the
lighting pass and mobile readability.
