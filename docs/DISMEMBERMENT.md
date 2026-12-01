# Dismemberment: rare, and torn

Changed 1 Dec 2026. Andrew still wants limbs and heads to come off from explosions and from
severe shotgun wounds, but rarely. He also said the gibs looked cartoonish next to the rest
of the gore.

## How often

All the chances below are exports on `Clown`.

| What | Before | Now |
|---|---|---|
| Shotgun damage to an arm or hand of `dismember_damage` (55) or more in one shot | always off | `arm_off_chance` 16%: ×1.5 within `punch_range` (3 m), so about 24% up close; ×0.25 for a single round (the Maxim), about 4% |
| The same to the head | 50% (always if the skull was already open) | `head_off_chance` 10% (×3 if the skull is open), scaled by weapon and range as for arms |
| The same to a leg (it otherwise breaks) | `leg_off_chance` 25% | 12%, scaled by weapon and range as for arms |
| A blast, very close (s > 0.8) | 1–3 limbs off, every time | 35% chance of losing any; then 1 limb (2 in a quarter of those) |
| A blast, close (s 0.6–0.8) | 0–2 limbs | 14% chance of 1 limb |
| A blast, mid range (s 0.4–0.6) | 30% chance of 1 limb | none |
| A blast takes the head (s > 0.88) | 20% | 7% |
| Torn in half (`halve_chance`, s 0.5–0.86) | 40% | 8% |

- **One roll per shot:** each shot rolls once per body part (`_off_roll`), so the nine
  pellets of a shotgun blast don't each get their own chance.
- **Bodies that keep their limbs:** they are still torn open, broken and blown about as
  before.
- **Testing:** `Clown.force_dismember` overrides the rolls. 1 means always, −1 means never,
  0 means by chance.

## What comes off

`scripts/clown/flesh.gd` (`Flesh`) builds the torn flesh. It uses the real anatomy
surfaces (the muscle, bone and marrow textures from `ClownAnatomy`, with their wet sheen and
film of blood), so it matches a blown-open chest or skull.

### Torn ends (`Flesh.torn_end`)

These replace the flat red disc with a flat cream circle for the bone. They go on the
severed part and on the stump.

- **The cut's shape:** each torn end follows the outline of the flat cap baked into the
  gib mesh. `Flesh.cut_faces` reads the "Gore" surfaces of the gib mesh, and the old flat
  caps (Gore and BoneCore) are hidden under the new end.
  - On the body, `cap_mask` hides the stump's flat cap.
  - On the part, the caps are overridden with `Flesh.hidden()`.
- **Meat:** ragged and lumpy, bulging out of the cut, with torn muscle bundles standing out
  at different lengths and cracks between them. The rim follows the cut's own edge.
- **Bone:** splintered, standing 1.5–4 cm proud. It is hollow, with its broken wall and
  marrow inside, and has one or two long splinters.
- **Flaps and strings:** 2–4 torn flaps hang over the edge (now and then a fatty one), plus
  1–3 thin strings of meat.
- **Neck** (on the head and on the body): the neck stands torn out of the hollow of the
  collar, with the spine in it.
- **Waist** (torn in half): the top of the pelvis is a torn hollow heaped with gut, with the
  spine at the back. `Flesh.open_rim` finds the open edge, because the pelvis has no baked
  cap.
- **Size:** torn detail is sized for a limb, even on a wide cut. Every end is different:
  each gets a new seed.

### Severed limbs hang together

- An arm or leg torn off whole stays one floppy limb: its pieces are held by
  `Generic6DOFJoint3D` joints, limited to ±25° of twist and ±65° of bend. Before, the
  forearm and hand flew apart at the wrist, and the leg came apart at the knee and ankle.
- Torn in half, the lower body goes as one piece: the pelvis, both legs and both feet,
  thrown together with one spin.
- A cone-twist joint was tried first. It shook itself apart and flung parts tens of metres.

### Speed limit

A severed part never leaves faster than `MAX_GIB_SPEED` (11 m/s). Before, a lone hand,
being light, could be blasted out at 25–30 m/s and leave the room. In `test_blast` that
happened in 7 of 8 runs before the change and in 1 of 14 after it, so it can still happen.
I didn't find the cause.

### Scraps (`Flesh.chunk`)

These replace the one faceted gem shape that was used for every scrap.

- **Meat (7 shapes):** lumpy, about 2–4 cm, torn flat on one side, and often yellow fat on
  another.
- **Skull (4 shapes):** curved shards with ragged outlines, bone outside and bloody inside.

### Not changed

Clockwork bodies (the Klappersoldat) keep their steel stump faces and their parts are not
jointed. The old procedural insides (`ClownGore.procedural_innards`) keep the old caps.

## Checks

- **`scenes/test_dismember.tscn`:** 19 checks, all pass headless. They cover:
  - the rates per weapon and range;
  - a forearm with its hand jointed, torn ends on the part and the stump, and the flat caps
    hidden;
  - the torn end has meat, bone and marrow, and the arm comes to rest in one piece nearby;
  - the lower body jointed (7 parts, 6 joints), torn open at the pelvis, and lying together;
  - 11 scrap shapes, and the blast throws them;
  - a clockwork arm is unchanged.
- **Renders:** `scenes/look_gibs.tscn` (`-- --body=witzsoldat --look=witzsoldat_dark
  --light=bunker --tag=x`) films the stumps, the parts where they land, the scraps, and a body
  torn in half.
- **Test change:** `test_klapper` now forces the limb off for its clockwork-gib check.
  - Its "meat and bone inside" check fails both before and after this change.
  - `test_killcam` and `test_zornhauptmann` fail checks that also fail, and vary from run to
    run, on the old code.
