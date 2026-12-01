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
- **Written to the json:** the eyes (the brightest red texels on the face) and the muzzles (the far end of each gun).

## How he moves (`eisenkasper.gd`)
The shared soldier walk and the motion-capture clips are not used.

- **The walk:**
  - Each foot is planted in the world and stepped, one at a time. A walking step lands where the hips will be by then, at the pace he is really going: if he slows, it lands short and there is no step back afterwards.
  - The cadence follows his real speed: `step_length` 0.6 m at `walk_speed` 0.72 m/s, about 0.85 s a step.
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
- **Heavily damaged** (below 45% health): sparks or an arc from a wound every 1.5–4 s.
- **The shutdown:** a scripted death, unless killed by a blast, a stake, while down or already a ragdoll.
  - A burst of sparks and an arc, the shutdown sound (the motor running down, relays clacking), the eyes flickering, scrap plate blown off.
  - The guns are dropped, not lowered: they fall with a hard bounce.
  - The head lets go in three jerks, lolling forward.
  - A knee gives: the pelvis sinks 32 cm over the other foot and the body leans the way it will fall (forward, or back if shot hard from the front).
  - At 1.5–2.1 s he goes over onto the ragdoll with every bone's speed. Mass ×2.2, stiff joints giving way.
  - A heavy metal impact (with the screen shaking within 10 m), more scrap, residual jerks and sparks for 3–5 s, the eyes guttering out, smoke from two wounds for 45 s, and an oil puddle once he settles.
- **Blast deaths:** the ragdoll at once, with the same after-effects.
- **The kill:** counted once, at the moment of death.

## Sound (`art/eisenkasper/sfx`, synthesised placeholders)
- **Footsteps** (`step_0..2`): a deep thump, the boot's iron ringing, grit, a plate's rattle.
  - Played on each footfall, at the foot.
  - They carry 55 m (`step_reach`), so he is heard in the fog before he is seen.
  - Within 7 m the player's view shakes a little.
- **Motor hum** (`hum`, looped): mains buzz and a worn bearing's wobble. Quiet, and only within 16 m of the camera (`hum_reach`), so several of them don't drone.
- **Others:** `servo` (arms up and down), `bearing` (waist swivel), `settle` (stopping), `reload_latch` / `reload_feed` / `reload_lock`, `shutdown`, `impact`. Plus the Klappersoldat's `grind`, `squeak`, `rattle`, `ping`, `crackle`, `spark` and `clatter` through `MechFx`.
- **Players:** each Eisenkasper has three pooled 3D players, one for steps and one for the hum.

## On the battlefield (`front_director.gd`, event `eisenkasper`)
- **Guaranteed two a floor** (`eisen_guaranteed` 2; Andrew, 1 Dec: "guarantee at least 2"):
  - The first comes 30–60 s into the floor, crossing No Man's Land, where he can be watched coming. If no hidden place on the field can be found after a few tries, he can be put anywhere.
  - The second comes 100–160 s in, anywhere.
  - Each waits for a lull in the fighting, but no more than 20 s past its time (`EISEN_WAIT_MAX`; the war keeps the director in its combat mode most of the time). It also keeps the director's 12 s gap after the last event, the live cap and the frame-time gate.
  - The times are rolled per floor from `eisen_due`.
- **A third, by chance:** the random event (weights 0.22 in uneasy quiet, 0.14 rising, never in combat, 0.18 in recovery; cooldown 110 s) can add one more, up to `eisen_per_floor` (3) a floor.
- **Where** (`eisen_where`, weighted: field 0.45, theirs 0.3, ours 0.25; the others in turn if one finds no place):
  - **field:** a crossing of No Man's Land. A start on top ground the player cannot see, 35–90 m off, then five legs of joined top cells, each further across toward the further line, clear of the wire.
  - **theirs / ours:** a beat along a trench of that side, from a hidden patrol point (35–140 m off) to its far end and back.
  - In both he walks on a PATROL duty. Seeing the player, he fights.
- **No side in the war** (`eisen_side`): the soldiers of both sides leave him alone, and he them. A first try had him on the dark side, and our Maxim cut him down on the field in twenty seconds, before the player ever saw him.
- The survival objective is unchanged.

## Checks
- **`scenes/test_eisenkasper.tscn`** (Drowned Front, floor 2, headless): 24 checks, all pass. They cover:
  - **placement:** one across No Man's Land, one in their trenches and one in ours, each out of sight; the per-floor cap.
  - **40 s of walking:** 10.6–14.5 m each, 42–46 footfalls, never stuck (longest 0.6 s), planted-foot slip 0.000 m.
  - **the fight from 15 m:** 19 pairs fired, guns fully up, walked in to 6.9 m and never backed off, 2 bursts, a reload.
  - **killed:** one kill counted, the shutdown on his feet then the ragdoll, a heavy landing, an oil puddle.
  - **the guarantee:** the director brings two in by itself, the first across No Man's Land.
- **`scenes/eisenkasper_test.tscn -- auto=all`** (headless):
  - **walk:** 3.1 m in 5 s including the start, slip 0.000.
  - **start/stop:** first movement 0.58 s after asking (the weight shift); stopped dead, squared up in 2 steps and back to idle.
  - **turns:** 90° (hips round on 3 steps), −135° (4 steps), 180°; twist never past 75°.
  - **guns:** up to 0.99 in 1 s; 10 pairs in a 1.5 s burst; down again.
  - **heavy hit:** stalled, then walked on.
  - **death:** shutdown, ragdoll, landing.
  - **4 walking together:** about 1 ms a frame.
  - **trench:** walked its length and up the 24 cm step.
- **A Front floor played for 200 s** (headless, war on, player idle; with the 60 s wait first tried): the first arrived at 97 s, crossing No Man's Land 70 m off; the second at 175 s, in their trenches. The war kept the director in combat mode throughout, so both came on the overdue rule. The wait is now 20 s, so they come sooner.
- **Renders** (windowed, in the test scene): the walk from the side, raising and firing and lowering, the turn (the torso swivelling on still feet, then the steps), the shutdown.
- **Regressions:** test_war, test_game, test_events and test_director pass. test_klapper fails only its "meat and bone inside" check, as it did before this work.

## The test scene (`scenes/eisenkasper_test.tscn`)
- **Layout:** an evenly lit grey floor to judge the model and the movement by, plus a stretch of trench (earth walls, duckboards, a raised step, the way out onto open ground). You are the player, in god mode.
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

  He has no brain in this scene; the scene drives him directly. Navigation is tested on the real Front.

## Settings (exports on `Eisenkasper`)
- **Stats:** `health_mult` 5, `walk_speed` 0.72, `mass_mult` 2.2.
- **Guns:** `gun_damage` 7, `fire_rate` 7, `burst_seconds`, `burst_pause`, `drum_rounds` 60, `reload_seconds` 3.2, `gun_range` 26, `keep_distance` 7, `raise_time` 0.55, `lower_time` 0.95.
- **Gait:** `step_length` 0.6, `stance_width` 0.17, `foot_lift` 0.07, `weight_shift` 0.055, `start_delay` 0.4, `settle_dip` 0.02, `bearing_rate` 70, `max_twist` 75, `hips_follow` 30.
- **Damage:** `stutter_damage` 45, `sparking_below` 0.45.
- **Death:** `shutdown_seconds` 1.5–2.1, `residual` 3–5, `smoke_seconds` 45, `puddle_radius`.
- **Eyes and sound:** `eye_glow` 2.2, `eye_light_energy` 0.25, `eye_halo_size` 0.11, `step_reach` 55, `step_db` 3, `hum_db` −16, `hum_reach` 16.
- **Director:** `eisen_guaranteed` 2, `eisen_due`, `eisen_per_floor` 3, `eisen_where`, `eisen_side`, and the catalogue weights and cooldown.

## Known limits
- **Not played by hand.** The movement has been judged on still frames only.
- **Fog not seen:** not yet seen in the Front's fog. The attempt to film him crossing No Man's Land in the game didn't show him (the camera or the haze; on this machine the windowed Front renders only a few frames a minute).
- **Sounds:** synthesised placeholders.
- **Reload:** the drums are part of the forearms, so the reload is arms, rattle and sound, not a drum changing.
- **Loose parts:** loose plates and cables are part of the rigid segments. Their rattle is small rotations of the shoulder, hand and head bones, not separate parts.
- **Turning:** from a standstill, the hips can take three or four steps to come right round after a 180°.
- **Patrols:** on a patrol beat, the brain's glances turn his upper body as far as the bearing allows (75°) while the legs walk on. That reads as a machine scanning, but it is the brain's head-glances doing it.
- **Model:** only one, so no level of detail beyond the posing.
