# Der Eisenkasper (the Iron Jester)

Added on 1 Dec 2026 from Andrew's brief and Tripo model. He is a war automaton bolted together from salvage: rusted plate, pipes, gears, a boiler on his back, a respirator face under a Stahlhelm with two red eyes, a harlequin tabard, and a drum-fed machine gun built onto each forearm. He is slow, heavy and relentless, and walks at you firing both guns.

He is built on the existing systems, so there is no new enemy framework:
- `Clown`: skeleton, ragdoll, hit zones and kills.
- `ClownGore` with `mechanical`: oil, gears and sparks instead of blood.
- `ClownBrain` as a machine gunner.
- `MechFx` and `Blood`'s oil puddles.
- The battlefield director.

The Klappersoldat is unchanged. The Eisenkasper calls one of its static helpers (`Klappersoldat._make_halo_mat()`, for the eye glow) and nothing else of it.

## Files
| File | What |
|---|---|
| `art/eisenkasper/source/eisenkasper_tripo.glb` | Andrew's Tripo model (`.gdignore`: not imported) |
| `tools/build_eisenkasper.py` | Blender build: rig, segments, caps, gibs, eyes, muzzles |
| `art/eisenkasper/eisenkasper.glb`, `_gibs.glb`, `.json` | The built body (keeps the model's own 4K colour, metal/roughness and normal maps) |
| `tools/gen_eisenkasper_sfx.py` → `art/eisenkasper/sfx/*.wav` | Synthesised placeholder sounds |
| `scripts/clown/eisenkasper.gd` | `class_name Eisenkasper extends Clown` |
| `scripts/clown/mech_parts.gd` | (overhaul) `MechParts`: parts shot off a machine, reusable |
| `scripts/fx/mech_debris.gd` | (overhaul) `MechDebris`: a piece on the ground, frozen once at rest |
| `art/eisenkasper/eisenkasper_parts.glb` | (overhaul) the debris: each part's plate, thickened |
| `shaders/clown_body.gdshader` | (overhaul) `part_mask`: a part's plate hidden, its recess shown |
| `scripts/clown/clown.gd` | `BODIES["eisenkasper"]`: model, rest box, ragdoll shapes, eyes, muzzles |
| `scripts/clown/clown_brain.gd` | `relentless` (off for everyone else) |
| `scripts/game/game.gd` | `spawn_eisenkasper(side)` |
| `scripts/world/front/front_director.gd` | The `eisenkasper` event |
| `scenes/eisenkasper_test.tscn` | The test scene, for looking at him |
| `scenes/test_eisenkasper.tscn` | Headless test on the real Drowned Front |

## The model and rig (`tools/build_eisenkasper.py`)
```
python3 tools/build_eisenkasper.py art/eisenkasper/source/eisenkasper_tripo.glb art/witzsoldat/witzsoldat.blend art/eisenkasper
```
- **Size:** scaled to 2.05 m, about 10 cm taller than a soldier.
- **Skeleton:** the WitzSoldat's skeleton (21 bones), with the joints moved to this model. Tripo made him in an A-pose: the upper arms hang out and down, and the forearm guns point out, forward and down. Pelvis, spine, chest, neck, head, shoulders, arms, legs and feet all move independently.
- **Rigid skinning:** every vertex follows one bone fully, so plate, pipe and gun barrel never bend like flesh. A vertex in the trunk goes to the Spine, Chest, Neck or Shoulder bone by where it sits.
- **Segments:** each vertex goes to the nearest limb (a capsule per bone, sized to the limb). The limb is then cut along its own bones, by planes square to each bone at the joint. Exceptions:
  - the boots are cut level across their tops;
  - the head is cut level under the respirator's chin;
  - anything out past the hips at gun height (the drums and the cables hanging from them) belongs to the arm.
- **Caps and gibs:** stump caps and gibs as on every body. They are dressed as iron and brass in the game, as on the Klappersoldat.
- **Helmet:** the Stahlhelm is riveted on, so it has no separate helmet.
- **Written to the json:** the eyes (the brightest red texels on the face), the muzzles (the far end of each gun) and (overhaul) the parts.
- **(Overhaul, 1 Dec) the hanging cables are gone.** Tripo's model had cables hanging free: loops under each drum, leads from the torso down past the hips, a strand off the shin. Skinned rigidly they spanned bones that move apart and stretched like rubber (Andrew: "stringy tethers ... stretch badly"). `remove_strands` finds and deletes them (866 vertices, 1,842 faces):
  - **thin:** the surface's thickness, a ray in along the normal, under 3 cm;
  - **tubular, not a sheet:** from the middle of that thickness, rays across in the surface's plane hit the far wall close by in most directions. A sheet's rays don't, so the tabard's tatters and the plates stay;
  - **free:** some of it 5 cm or more from any thick surface, so wires lying flat on the plate stay;
  - **dark:** iron and cable colour, not the tabard's red and cream cloth;
  - each cable's run is then followed a few rings either way along its thin vertices, so no stubs are left.
- **(Overhaul) islands fixed.** A patch of one segment cut off from the rest of it and set in another goes to the segment around it (889 faces). Before this, the inner half of each drum was skinned to the hips and its band stretched to the hip whenever the arm moved, and the elbow's stump caps were far too wide. Each vertex's bone now follows its faces' segment.
- **(Overhaul) the parts:** 12 pieces picked out of the fused mesh by where they are, each rigid on one bone. In the game they are shot off him:

  | Part | Bone | Under it |
  |---|---|---|
  | `helmet` | Head | an iron cranium (added in the game) |
  | `grille` (the respirator's bars) | Head | a recess |
  | `shoulder_l`, `shoulder_r` | the shoulders | a recess |
  | `chest_plate` (the harlequin front) | Chest | a recess |
  | `back_wheel` (the back plate with the wheel) | Chest | a recess |
  | `boiler_pipe` (the hooked pipe) | Chest | a stub that steams |
  | `knee_l`, `knee_r`, `shin_l` | the lower legs | a recess |
  | `thigh_l`, `thigh_r` | the upper legs | a recess |

  - **Coding:** each part's plate is coded into SegmentID's v beside the segment's u: plate k at 0.5 + (k + 1) × 0.003, its recess at 0.5 + (k + 17) × 0.003. A stump cap stays at 0.25.
  - **The recess:** a copy of the plate pushed in 2.5–3.5 cm toward the bone and joined to the plate's rim by walls. It is hidden until the plate goes. The shader then draws it as dark oily iron with rust in the seams and a few worn bright edges.
  - **The debris:** a copy of each plate, thickened 12 mm, its origin at its middle (`eisenkasper_parts.glb`).
  - **On a gib**, the plates and recesses are surfaces of their own (`Part_k`, `Under_k`), set to match the body when the gib comes off.
  - **The original model is untouched:** `art/eisenkasper/source/eisenkasper_tripo.glb`. The git tag `eisenkasper-before-overhaul` marks the commit before the overhaul.

## How he moves (`eisenkasper.gd`)
The shared soldier walk and the motion-capture clips are not used.

- **The walk:**
  - Each foot is planted in the world and stepped, one at a time. A walking step lands where the hips will be by then, at the pace he is really going: if he slows, it lands short and there is no step back afterwards.
  - The cadence follows his real speed: `step_length` 0.7 m at `walk_speed` 1.05 m/s, about 0.67 s a step (raised from 0.6 m at 0.72 m/s on 1 Dec: Andrew, "he moves a little too slowly").
  - Heel first (toe up as it lands), then the sole slaps flat in a tenth of a second. Toe-off behind.
  - The pelvis rides over onto the standing leg (`weight_shift` 5.5 cm) with almost no bob, and dips 2 cm into each footfall and recovers (a spring).
  - The torso is rigid with a slight forward set. The chest stays over the hips and the head stays level against the weight shift.
  - The arms barely move: a few millimetres of lag.
  - Two-leg IK onto the planted feet, knees forward.
- **His pace:** a beat or a stroll that the brain walks slowly is brought up to his own march through the brain's `speed_scale`.
- **Starting and stopping:**
  - Asked to walk, he first shifts his weight onto one leg (`start_delay` 0.4 s, without moving), then builds the pace over 0.6 s.
  - Stopping, the feet are brought square, a step at a time. Then he settles with a hydraulic dip, and the loose plates rattle on for half a second.
- **The waist bearing:**
  - The upper body (the root, where the brain points him) turns at no more than `bearing_rate` (70°/s), building up and easing off, and never more than `max_twist` (75°) off the hips.
  - The pelvis is turned back to the hips' own heading and the spine swivels by the difference, so the torso turns on the hips like a heavy bearing.
  - Past `hips_follow` (30°), the feet step round under him, the foot on the turning side first, up to 35° a step, until the hips catch up.
  - Once the upper body stops turning, the hips are brought square.
  - A grind sound plays on a fast swivel.
- **The guns:**
  - Raised on a spring, slowly (`raise_time` 0.55 s) and only to fire. Lowered more slowly (`lower_time` 0.95 s) and underdamped, so they settle.
  - The elbows come forward from hanging at his sides, and each forearm turns so its gun points at the target. He never shoulders a gun, and never aims across his own body.
  - (Fix, 1 Dec: "his guns don't seem to point straight") the aim uses each barrel's own axis, measured off the model by the build. It runs a line through the barrel's vertices behind the muzzle and refines it four times, and puts the muzzle on that axis (`barrels` and `muzzles` in the json). The old hand-to-muzzle line was 5.6° (right) and 8° (left) off it. Turning the forearm also moves the muzzle, so the aim is now set in three passes. Measured: within 0.3° of the target at 1.5 m, 0.0–0.1° at 3–9 m (`auto=aim`).
  - Both guns fire together.
  - Each pair of rounds kicks both forearms (a spring, back in about a tenth of a second). The chest shudders and the shoulder plates chatter for 0.18 s.
- **The head:** level and forward. It turns slowly toward what he is firing at, within ±29°.
- **Animation level of detail:** further than 40 m and out of sight, he is posed every third frame.

## AI and combat
- **Brain:** `ClownBrain.gunner()` with these settings:
  - `relentless`: no cover, no side-steps, no backing off. In a fight he walks straight at the target while firing, at 0.8 of his pace, and stands still from `keep_distance` (7 m). With something in the way (wire, a crater's lip), he walks round it, trying 35°, 63° and 86° to either side.
  - Bursts of 1.2–2.4 s at 7 pairs a second, with 1.6–2.8 s pauses.
  - A 60-pair drum and a 3.2 s reload: the arms dip, then the latch, the feed ratchet and the lock.
- **Damage:** `gun_damage` 7 a pair that lands. Accuracy is the gunner's.
- **Senses:** the brain's own (sight range 22 m), so fog and visibility rules apply as for any soldier.
- **Each pair:** both muzzles flash. The brain draws its round from the left gun, and the right gun's round is drawn beside it (`brain._tracer`) and lands as a miss would (`brain._miss_lands`). The shot is the recorded `mg_shot`, pitched down.
- **Health:** an ordinary enemy's × `health_mult` 5 (about 550 on floor 2). Hits land on the shared hit zones; the head still takes ×4.
- **Mechanical rules:**
  - Legs and arms never break and hang: they come off or they work.
  - No knee shot, no throat or bleed-out deaths, no staged human deaths.
  - Immune to the Carnival Curse.

## Damage and death
- **Hit:** sparks and a ping at the hit, sometimes an arc, and the eyes flicker now and then. Oil comes from the mechanical gore.
  - Instead of a flinch, a jolt runs through the chest.
  - A hit of 45 or more (`stutter_damage`) stalls the gait for 0.3–0.5 s, drops the guns, rattles the plates and grinds.
- **Heavily damaged** (below 45% health): sparks or an arc from a wound every 1.5–4 s. Below 30% (`hitch_below`) the walk also catches every few seconds: a short hitch and a grind, then on, still deliberate.
- **(Overhaul) parts shot off** (`MechParts`):
  - **What takes them off:** each hit counts against the parts within 22 cm of it (rest space). A part comes off once it has taken 26 + 260 per m² of its plate: 38 for the grille, 93 for the helmet.
  - **At most 2 a hit**, the most overdone first, so a killing shot doesn't strip him bare.
  - **Stages:** at or under 80/60/40/20% of his health, at least 1/3/5/7 parts are off (`deteriorate_at`, `deteriorate_parts`). The ones nearest the last hit go first. The helmet is kept back until under 25%.
  - **These are only for looks:** health and damage are unchanged.
  - **When one comes off:** its plate is hidden on the body and its recess shown. Gears, a strut and a cable are set in the recess. A piece of debris (`MechDebris`) is dropped where the plate was, at its exact pose, moving with the body plus a small push (capped at 3 m/s). There are sparks and a ping, sometimes an arc.
  - **The helmet** leaves an iron cranium with brass rivets and a gear. **The pipe** leaves a stub that steams for 9 s.
  - **Debris:** heavy (32 kg per m² of plate, 0.5–9 kg each), a box collider, colliding with the world only (layer 4). The player and the living walk through it, so it never blocks a trench or traps anyone.
  - **Debris sound:** it clangs when it hits (`part_clatter`, up to 3 times, louder and lower for heavy pieces, sparks on a hard hit).
  - **Debris at rest:** once still for 0.5 s (or after 12 s) it is frozen and costs no more physics. At most 24 move at once and 90 are kept; past those caps, the oldest are frozen or removed.
- **(Overhaul) the death: the double-knee shutdown**, a scripted death unless killed by a blast, a stake, while down or already a ragdoll. It also needs both legs on and room to kneel; otherwise he goes straight to the ragdoll.
  1. **Failure (0–0.4 s):** he stops mid-stride, a jolt runs through the frame, the guns drop with their weight, the eyes flicker, sparks, a harsh grinding (`failure`).
  2. **The knees (to about 0.75 s):** both go at once, with no bracing. The hips drop and come forward over the planted feet; the shins fold down onto the ground and both knees hit it together. Each knee's place is a shin's length ahead of its foot, on the ground there, so craters, duckboards and slopes are handled.
     - The crash: `knees` plus a clatter, mud, water or dust thrown up by the ground's own surface (the impacts system), sparks, the screen shaking within 12 m.
     - The hips bounce and settle, the torso rocks, the hanging arms swing.
     - Each of the knee, shin and thigh plates has a 30% chance to come off.
  3. **Kneeling malfunction (to 1.9 s; was 2.8, Andrew: "stays on his knees a tad too long"):** upright on his knees, arms hanging dead and straight down.
     - The head twitches in small servo jerks and slowly sinks.
     - The waist bearing hunts a little.
     - The eyes flicker, sparks and arcs come from his wounds, oil runs, now and then a grind.
     - The motors strain and falter (`struggle`). Now and then a loose plate falls.
  4. **Power failure (1.9 s):** the eyes go out for good, the hum and the motors stop dead (`power_off`: a relay's clunk, a whine cut short), then silence. The head drops and his weight starts forward.
  5. **Face first (from 2.2 s):** he tips forward about his knees, falling as a body does under gravity. Past 24° the ragdoll takes over from exactly that pose, with every bone's speed (the tip is applied to the root bone, not the model node, so there is no snap).
     - The ragdoll profile keeps the knees folded and the spine's shape for a moment, with nothing in the arms or neck: he goes down on his face, arms limp.
     - On impact: `fall` (the heaviest crash, a long rattle of iron), the ground thrown up under his chest, the screen shaking. The helmet, grille, chest plate and shoulders each have a 25% chance to come off.
  6. **After:** sparks and crackles, smoke from two wounds for 45 s, and an oil puddle once he settles. Nothing else moves; the earlier random limb jerks were removed.
  - **No room ahead:** a wall within 0.8 m in front makes him go over sooner, at 10°.
  - **No room to kneel:** a drop or a wall where his knees would go sends him straight to the ragdoll after 0.25 s.
  - **(Fix, 1 Dec: "if I maim his legs, he bugs out") a leg shot off.** The walk used to go on posing a body the physics had already taken: he slid along upright on one leg, or knelt on a leg that wasn't there. Now, a leg shot off while he is alive (or anything else that puts him on the ragdoll alive) means he goes over heavily and the fall finishes him, with the kill credited. A leg shot off as he dies, or while he kneels, sends him straight to the ragdoll. If the bone that was hit has gone with the limb, the ragdoll is started from the hips.
  - **Damage is kept:** what was shot off stays off on the ragdoll and on any gib.
- **Blast deaths:** the ragdoll at once, with the same after-effects; the eyes gutter out.
- **The kill:** counted once, at the moment of death. The sequence only draws: the AI stops at once, the director counts him dead, and the player is free.

## Sound (`art/eisenkasper/sfx`, synthesised placeholders)
- **Footsteps** (`step_0..2`): a deep thump, the boot's iron ringing, grit, a plate's rattle.
  - Played on each footfall, at the foot.
  - They carry 55 m (`step_reach`), so he is heard in the fog before he is seen.
  - Within 7 m the player's view shakes a little.
- **Motor hum** (`hum`, looped): mains buzz and a worn bearing's wobble. Quiet, and only within 16 m of the camera (`hum_reach`), so several of them don't drone.
- **Others:** `servo` (arms up and down), `bearing` (waist swivel), `settle` (stopping), `reload_latch` / `reload_feed` / `reload_lock`, `impact` (a blast death's landing). Plus the Klappersoldat's `grind`, `squeak`, `rattle`, `ping`, `crackle`, `spark` and `clatter` through `MechFx`.
- **(Overhaul) the death and the debris:** `failure` (the motors seizing: grinding, gears skipping), `knees` (both knees down: a deep crunch, two clangs a few hundredths apart, grit), `struggle` (2.2 s: a motor straining and faltering, relays, gears), `power_off` (a relay's clunk, a whine cut short, a fizz), `fall` (the whole of him down on his front), `part_clatter` (a plate of old iron on the ground). The old `shutdown` is no longer used.
- **(Overhaul) footfalls in mud or water** throw a little up through the impacts system, within 25 m of the player.
- **Players:** each Eisenkasper has three pooled 3D players, one for steps and one for the hum.

## On the battlefield (`front_director.gd`, event `eisenkasper`)
- **Where to find him:** on the **Drowned Front** floors (floor 3, 6, 9 of a run: every `trench_every` 3rd, or straight in with `scenes/play_front.tscn`) and (1 Dec, Andrew: "Add him to bunkers too") in the **bunkers**. The test scene is `scenes/eisenkasper_test.tscn`.
- **In the bunkers** (`game.gd`): 1 on floors 1–3, 2 on floors 4–6, 3 from floor 7 (`eisen_bunker_base`, `eisen_bunker_every`, `eisen_bunker_max`). Each is put far from the start like the rest, with the usual brain (a machine gunner, relentless). They count toward the floor's kills, and his health scales with the floor as everyone's does.
- **An opening wave of 4–5 every Front floor** (`eisen_at_start` (4, 5), rolled per floor; Andrew, 1 Dec: "Nevermind director timings. just spawn about 4 or 5 of them from the start"). This replaced the timed guarantee of two (3b5ecca); Andrew never came across those two in play.
  - They start 4 s into the floor (`eisen_start_delay`), one a second, whatever the director's mode, gap or live cap.
  - The first two cross No Man's Land; the rest are put by `eisen_opening_where` (field 0.5, theirs 0.25, ours 0.25).
  - The opening crossings walk **toward the player's line**, not away from it.
  - They are not in the director's pool or live count, so the other events go on as before, and they are never taken off for being far and unseen (other director events are, after 90 s over 150 m away).
- **More by chance:** the random event (weights 0.22 in uneasy quiet, 0.14 rising, never in combat, 0.18 in recovery; cooldown 110 s) can add one more up to `eisen_per_floor` (5), so a floor that opened with 4 can get a fifth.
- **Where** (`eisen_where`, weighted: field 0.45, theirs 0.3, ours 0.25; the others in turn if one finds no place):
  - **field:** a crossing of No Man's Land. A start on top ground the player cannot see, 35–90 m off, then five legs of joined top cells, each further across toward the further line, clear of the wire.
  - **theirs / ours:** a beat along a trench of that side, from a hidden patrol point (35–140 m off) to its far end and back.
  - In both he walks on a PATROL duty. Seeing the player, he fights.
- **No side in the war** (`eisen_side`): the soldiers of both sides leave him alone, and he them. A first try had him on the dark side, and our Maxim cut him down on the field in twenty seconds, before the player ever saw him.
- The survival objective is unchanged.

## Checks
- **`scenes/test_eisenkasper.tscn`** (Drowned Front, floor 2, then a bunker, headless): 42 checks, all pass. They cover:
  - **placement:** one across No Man's Land, one in their trenches and one in ours, each out of sight; the per-floor cap.
  - **40 s of walking:** 10.6–14.5 m each, 42–46 footfalls, never stuck (longest 0.6 s), planted-foot slip 0.000 m.
  - **the fight from 15 m:** 19 pairs fired, guns fully up, walked in to 6.9 m and never backed off, 2 bursts, a reload.
  - **killed (overhaul):** 7 of 12 plates shot off on the way; the kill counted at once and only once; the scripted death, not the ragdoll.
  - **the double-knee death:** both knees on the ground together at 0.72 s (within 1 cm of each other in height); upright on his knees (head over hips 0.98); the eyes out at 1.90 s, on his knees; the ragdoll at 2.87 s; a heavy landing; flat on the ground, fallen forward head first; what was shot off still off (9); an oil puddle.
  - **a bunker (1 Dec):** floor 1 has its Eisenkasper, counted toward the floor's kills; he walks its corridors (12 footfalls in 15 s, slip 0.000), is shot dead there and ends lying on the floor (chest 0.13 m up).
  - **the opening wave:** 4–5 rolled, all in within 12 s even in combat mode, none in the director's live count, at least two crossing No Man's Land toward the player.
- **`scenes/eisenkasper_test.tscn -- auto=all`** (headless):
  - **walk:** 3.1 m in 5 s including the start, slip 0.000.
  - **start/stop:** first movement 0.58 s after asking (the weight shift); stopped dead, squared up in 2 steps and back to idle.
  - **turns:** 90° (hips round on 3 steps), −135° (4 steps), 180°; twist never past 75°.
  - **guns:** up to 0.99 in 1 s; 10 pairs in a 1.5 s burst; down again.
  - **heavy hit:** stalled, then walked on.
  - **death (overhaul, `auto=die`):** kneels in 0.75 s, the hips from 0.94 to 0.49 m, the knees at 8 cm, the head at 1.2 m; stays so to 2.8 s; tips; on the ragdoll he ends with chest and head at 0.1–0.14 m, flat on his front.
  - **a leg shot off (fix, `auto=legoff`):** shot off as he walks, he goes over sideways onto the ragdoll and ends lying (chest 0.16–0.19 m up), three runs out of three; the walk no longer goes on.
  - **aim (fix, `auto=aim`, `auto=aimview`):** both barrels within 0.3° of five targets (ahead, to the side, low, close and high); seen from above and from the target, both guns are on it.
  - **parts (overhaul, `auto=parts`):** shot in stages, the parts come off in order of the hits (4 off at 59% health), front, side, back and three-quarter frames each stage.
  - **4 walking together:** about 1 ms a frame.
  - **trench:** walked its length and up the 24 cm step.
- **The earlier timed guarantee** (3b5ecca, replaced): on a 200 s headless Front floor, its two came at 97 s and 175 s. Andrew didn't come across either in play, hence the opening wave.
- **Renders** (windowed, in the test scene): the walk from the side and (overhaul) the front, raising and firing and lowering, the turn (the torso swivelling on still feet, then the steps), (overhaul) the double-knee death from the side and three-quarters, and the parts coming off from four sides.
- **Regressions (1 Dec fixes):** test_game, test_objective, test_events and test_locker pass. test_objective's final-kill camera hit a script error when an Eisenkasper was the last kill (`injuries.gd` expected the eyes as Vector3s; fixed). In test_director the crater-water mesh cap moved from 30 to a third of the craters, because the Front's layout changes with the bunker spawn's dice. The squad checks there no longer have the opening wave of iron men in the trenches (it has its own test).
- **Regressions (overhaul):** test_dismember, test_front, test_game, test_death, test_grenade and test_war pass. test_director failed one check once ("the followers kept within 14 m of the leader") and passed in full on a rerun. test_klapper fails only its "meat and bone inside" check, as before.
- **Regressions** (after the opening wave): test_director, test_front, test_threats, test_events and test_game pass. test_war failed one check once ("the other side's fire cuts them down", 1 man) and passed in full on a rerun. test_klapper fails only its "meat and bone inside" check, as it did before this work.

## The test scene (`scenes/eisenkasper_test.tscn`)
- **Layout:** an evenly lit grey floor to judge the model and the movement by, plus a stretch of trench (earth walls, duckboards, a raised step, the way out onto open ground) and (overhaul) a 10° ramp and a tilted lip of earth to die on. You are the player, in god mode. The label shows the parts off and the debris kept and moving.
- **Keys:**

  | Key | Does |
  |---|---|
  | F1 | Idle |
  | F2 | A lap of the floor |
  | F3 | Through the trench |
  | F4 | Turn (45/90/135/180°) |
  | F5 | Guns up at you / down |
  | F6 | A burst |
  | F7 | A heavy hit |
  | F8 | Kill |
  | F9 | Grenade |
  | F10 | Three more walking about |
  | F11 | Reset |
  | P | (overhaul) knock the next part off |
  | O | (overhaul) a hit worth 18% of his health, at a random bone: the stages |
  | K | (overhaul) kill all of them at once |
  | M | (overhaul) kill him on the ramp (uneven ground) |

  He has no brain in this scene; the scene drives him directly. Navigation is tested on the real Front.

## Settings (exports on `Eisenkasper`)
- **Stats:** `health_mult` 5, `walk_speed` 1.05, `mass_mult` 2.2.
- **Guns:** `gun_damage` 7, `fire_rate` 7, `burst_seconds`, `burst_pause`, `drum_rounds` 60, `reload_seconds` 3.2, `gun_range` 26, `keep_distance` 7, `raise_time` 0.55, `lower_time` 0.95.
- **Gait:** `step_length` 0.7, `stance_width` 0.17, `foot_lift` 0.07, `weight_shift` 0.055, `start_delay` 0.4, `settle_dip` 0.02, `bearing_rate` 70, `max_twist` 75, `hips_follow` 30.
- **Damage:** `stutter_damage` 45, `sparking_below` 0.45.
- **Death:** `residual` 3–5, `smoke_seconds` 45, `puddle_radius`. The death's timings are constants in `eisenkasper.gd`: `KNEEL_AT` 0.4, `KNEEL_FALL` 0.36, `POWER_OFF_AT` 1.9, `TIP_AT` 2.2.
- **Deterioration:** `deteriorate_at` [0.8, 0.6, 0.4, 0.2], `deteriorate_parts` [1, 3, 5, 7], `hitch_below` 0.3.
- **Parts** (`MechParts`): `hp_base` 26, `hp_per_m2` 260, `reach` 0.22, `debris_density` 32, `max_per_hit` 2. **Debris** (`MechDebris`): `MAX_KEPT` 90, `MAX_MOVING` 24, `SETTLE_SPEED`, `SETTLE_TIME` 0.5, `MAX_AGE` 12.
- **Eyes and sound:** `eye_glow` 2.2, `eye_light_energy` 0.25, `eye_halo_size` 0.11, `step_reach` 55, `step_db` 3, `hum_db` −16, `hum_reach` 16.
- **Bunkers** (on the game): `eisen_bunker_base` 1, `eisen_bunker_every` 3, `eisen_bunker_max` 3.
- **Director:** `eisen_at_start` (4, 5), `eisen_start_delay` 4, `eisen_opening_where`, `eisen_per_floor` 5, `eisen_where`, `eisen_side`, and the catalogue weights and cooldown.

## Known limits
- **(Overhaul) the parts are cut from a fused mesh by position.** Their edges are where the selection fell, not along real seams. The recesses are a pushed-in copy of the plate with dark-iron shading and a few gears, not modelled machinery. Close up, the walls of a recess can look jagged.
- **(Overhaul) the helmet's underside:** what lay under the helmet was hollow, so it is replaced by a generic iron cranium (a hemisphere with rivets and a gear).
- **(Overhaul) loose cables and steam:** cables in the recesses are rigid (they move with their bone; no sway). Steam is only from the torn pipe, using the existing smoke.
- **(Overhaul) the death on rough ground:** the knees find the ground under them, and a drop of over 45 cm sends him straight to the ragdoll. It has been tested on the flat and on the real Front's ground (headless). The ramp and lip in the test scene are there to look at by hand (M), and haven't been rendered yet.
- **(Overhaul) no reference GIF was attached** to the overhaul brief, so the death follows the written description.
- **Not played by hand.** The movement has been judged on still frames only.
- **Fog not seen:** not yet seen in the Front's fog. The attempt to film him crossing No Man's Land in the game didn't show him (the camera or the haze; on this machine the windowed Front renders only a few frames a minute).
- **Sounds:** synthesised placeholders.
- **Reload:** the drums are part of the forearms, so the reload is arms, rattle and sound, not a drum changing.
- **Loose parts:** loose plates and cables are part of the rigid segments. Their rattle is small rotations of the shoulder, hand and head bones, not separate parts.
- **Turning:** from a standstill, the hips can take three or four steps to come right round after a 180°.
- **Patrols:** on a patrol beat, the brain's glances turn his upper body as far as the bearing allows (75°) while the legs walk on. That reads as a machine scanning, but it is the brain's head-glances doing it.
- **Model:** only one, so no level of detail beyond the posing.
