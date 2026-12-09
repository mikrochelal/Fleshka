# Monster model spec (for the jointed rigs and for a 3D artist)

Status: part-built jointed rigs exist as data (`Shared/MonsterRigSpec.luau`) and are built in
Studio by `DevTools/MonsterRigBuilder`. They are **placeholders v2**: real joints (Motor6D),
animatable in the Animation Editor, but made of blocks. Preview: `MONSTER_RIGS_PREVIEW.png`.

An artist model can replace any rig later: put a Model with the same name in
`ServerStorage.TLS_MonsterModels`, with a PrimaryPart and the required part names below.
`Systems/MonsterModels` checks the names and falls back to the placeholder if any is missing.

## Common rules

- One `Model` per monster, `PrimaryPart` = `Root` (anchored, invisible), every other part
  unanchored, `CanCollide=false`, `Massless=true`, joined by `Motor6D` placed at the joint.
- `AnimationController` + `Animator` inside the model (no Humanoid).
- Model pivot on the floor under the root. Attribute `EyeHeight` (studs) for the sight cone.
- Mesh budget (proposed): under 10k triangles per monster, PBR `SurfaceAppearance` 1024 px.
- Must fit the map's doorways; check the door height in Studio before raising `scale`.

| Monster | Height (studs) | Required part names | Silhouette |
| ------- | -------------- | ------------------- | ---------- |
| Copy | 7.2 | Root, Torso, Head, ArmLeft, ArmRight, LegLeft, LegRight | Tall, thin, arms reach the knees, head cocked, glassy smeared face plate |
| Listener | 6.6 | Root, Torso, Head, ArmLeft, ArmRight, LegLeft, LegRight, EarLeft, EarRight | Blind, hunched, membrane ear-dishes, hands cupped by the head, stands on toes |
| Crawler | 2.3 | Root, Body, Head, LegFL, LegFR, LegML, LegMR, LegRL, LegRR, MandibleL, MandibleR | Low and long, six human arms bent the wrong way, mandibles; fits vents |
| Warden | 7.9 | Root, Torso, Head, ArmLeft, ArmRight, LegLeft, LegRight, Helm, Pauldrons, Plate1, Plate2, Plate3 | Armoured former guard, riveted helm with one red visor slit |

## Animations (one set per monster)

Idle, Walk, Run, Search, Vanish, Grab, plus one signature clip: Copy `Observe` (unnaturally
still, slow head tilt), Listener `Listen` (ears turn to sound), Crawler `Emerge` (unfolds out
of a vent), Warden `Alert` (helm snaps toward a noise). Ids go in
`Config/MonsterAnimationConfig.luau`; empty ids keep the procedural animation.
