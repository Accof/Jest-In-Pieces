# experimental/battle — the Drowned Front as a Battlefield 1 battle

*Branch cut from `main` on 25 Nov 2026 at Andrew's request: "try your best to
make the trench warfare as authentic as possible and make it feel like a
proper battle … no man's land feels bland and flat, textures are not great …
bombs and artillery are not great. Find free sounds to use to replace the
placeholders … End goal is to have a gory bloody ww1 trench battle experience
in the trenches with chaos all around you. Exactly like as shown in the film."*
The reference is his 50 s screen recording of Battlefield 1's opening
(frames studied: grey blown-out overcast, near-black wet churned earth, 8-18 m
shattered trunks on every skyline, ruins, a windmill, wrecked tanks,
balloons, biplanes, black smoke columns over fires, shells throwing tall
columns of earth, men running both ways, embers in the trenches).

Everything here is additive and can be switched off by an environment variable
to compare against `main`'s look (all default ON on this branch):

| Switch | Off gives | What it is |
|---|---|---|
| `RECORDINGS=0` | the synthesised placeholders | real recordings for ~30 sounds (below) |
| `FRONT_CHURN=0` | M4's smooth field | churned earth: lumps and clods in the height field and the ground shader |
| `FRONT_BATTLEFIELD=0` | M4's dressing only | tall shattered trees, logs, clods and stones, ruined farm, windmill, wrecked tanks, balloons, biplanes, fires with black smoke, tracers, embers |
| `SHELL_PLUME=0` | the grenade-sized burst | a shell's column of black earth, flung clods, hanging black smoke |
| `BARRAGE=0` | quiet between the salvos | shells landing 28-85 m off every 3-8 s |

## 1. Sound (task 1)

The sounds came from free packs on OpenGameArt.org, downloaded with Andrew's
go-ahead into his Downloads folder (the container's network reaches only
GitHub and npm; the Mac's built-in browser fetched them). Every source,
author, link and licence is in `docs/SOUND_CREDITS.md` — five works are CC BY
3.0 and need a line in the game's credits; the rest are CC0. Period guns from
the Free Firearm Sound Library: the **Mosin-Nagant** for the SMLE and the
enemy rifles (close and far), the **Winchester Model 12** (the actual WW1
trench gun) for both shotguns, a **Colt 1911** for the pistol, a **S&W 642**
for the revolver, a **Carl Gustav M45** (9 mm open bolt, the MP18's
descendant) for the MP 18, and the Maxim built **round by round** from slow
full-auto bursts with a short room tail each.

- `tools/sfx_import.py` cuts recordings into game takes (onset detection,
  natural tails, trim, fade, normalise, low-pass / distant tail, layering,
  split-on-silence, seamless loops); `tools/build_sfx.sh` is the whole
  mapping, reproducible from the packs; `tools/synth_plane_drone.py` makes the
  one sound no free recording could be found for.
- `SfxSynth.stream()` now prefers `res://audio/sfx/<name>_N.ogg` takes and
  plays them through an `AudioStreamRandomizer` (a different take and a
  slightly different pitch and level each time); names in `LOOPS` loop; new
  names fall back through `ALIAS` to the old placeholders.
- New names: `pistol_shot` (the pistol was sharing the revolver's),
  `shell_boom` / `shell_boom_far` (shells were sharing the grenade's),
  `grenade_boom_far` recorded, `bone_crack` / `bone_crack_big` (the ragdoll's
  bones were sharing the near-miss bullet crack), `flesh_hit` (a wet thud when
  a round goes into a body, once per shotgun charge), `crows`, `wind_gust`,
  `crowd_far`, `fire_loop`, `flare_launch`, `plane_drone`.
- Enemy riflemen more than 40 m off are heard as `rifle_far` (the far roll),
  not the close crack.
- Ambience on the Front (`TrenchAmbience.battle` 2.2, `front`): the far war
  twice as busy; crows; gusts; and now and then men going over down the line —
  whistles, a swelling roar (`crowd_far`), a thickening of distant rifles and
  machine guns. Fires crackle (`fire_loop` at braziers, wreck fires and the new
  field fires).

## 2. The ground (task 4)

- **Height field** (`FrontMaze._carve`, `CHURN`): ridged-then-rounded lumps
  (~0.34 m over 3 m) and clods (5 cm over 0.6 m) on the open field, faded in
  from the trench edges (parapets, steps, ramps keep their shapes) and out of
  every shell hole and its rim (`test_front`: all 74 holes still walkable,
  steepest wall 42°). Physical — the collision is the same heights. Seeded off
  the map seed without drawing from its random stream, so every later choice
  (nests, lamps, routes) is what it was.
- **Shader** (`mud_terrain.gdshader`, `churned`): the scanned brown mud and
  rocks across the field instead of the even procedural ground, more stones in
  the open, clod-scale relief in the light, and wet clod tops in patches glossy
  enough (roughness 0.32) to catch the bright sky — the glints that make BF1's
  ground read as soaked.
- **Litter** (`FrontBattlefield`): 2,600 clods and 900 stones on the field,
  26 fallen logs (some with their root plates torn up).

## 3. The skyline and the sky (task 5)

`scripts/world/front/front_battlefield.gd`, built by `FrontArt` after its own
dressing, no collision (the routes, cover and fairness of M3-M13 stand),
batched into a handful of MultiMeshes: 116 shattered trees (6-17 m on the
skyline beyond their line and down both flanks, 4-12 m out on the field), each
with a splintered top and bare limbs; a ruined farm (two houses: ragged walls,
blown-out windows, a gable, charred beams, rubble heaps); a windmill with a
sail gone; two Mark IV tanks in rust, tilted and sunk (one mid-field, one past
their line); four observation balloons bobbing on their tethers; biplanes
crossing every 35-80 s with an engine drone. M4's paling and halving of the
far smoke columns is mostly undone on this branch (70% of the billows, full darkness, a little more transparent - the clip still shows grey sky between its columns).

## 4. Shells (task 6)

- `Explosion` profile `shell` gets `plume`: a column of black earth (34
  puffs, the core 10-34 m/s up a narrow cone so it is a column bottom to top, falling back), a skirt thrown out low, a
  short hard flash inside, 36 clods flung on arcs that land and lie round the
  hole, and nine black smoke puffs that hang and drift for 7-11 s.
- `FrontArtillery` keeps its salvos exactly as they were (whistle, fair zone,
  CLEAR 7.5 m, one near the player at most) and adds the **barrage**: a real
  shell every 3-8 s, 28-85 m from the player (never into a trench he could be
  in), whistling in for 1.2 s. It can't hurt him at that range; it shakes the
  view and kills whoever is out there.
- Four fires on the field (two near enough to flicker light) with black smoke
  columns standing over them.

## 5. Life (task 7)

Tracer bursts across the field every 2.5-7 s (theirs and, now and then,
ours), every third round lit, never within 12 m of the player's head;
smouldering embers on 40 spots in the trenches and on the field.

## 6. The grade (task 3)

`FrontAtmosphere`: saturation 0.66 → 0.42, contrast 1.10 → 1.16 (the clip is
all but monochrome). The sky, haze and light were already close.

## Not done on this pass (next, on his word)

- **A friendly line** going over beside him and dying on the wire (the biggest
  single thing the clip has that the game does not; needs friendly soldiers —
  NEXT_LEVEL_PLAN E4).
- Debris raining down on the player near a shell; dirt on the lens; a
  tinnitus whine after a close one (the sound buses and the low-pass are
  NEXT_LEVEL_PLAN A1/A4).
- Reverb zones (a shot in a dugout should ring).
- The CC BY lines in a credits screen when the game has one.
- Night/dawn variants of the new fires and tracers were not judged separately.

## Verifying it

`scenes/look_battle.tscn -- tag=x [views=trench,parapet,field,shell,wide]`
renders the player's views of the Front (`--fixed-fps 30` for the shell's
moments). Suites run (25 Nov): front 0 failed, director 0, blast 0, impacts 0, rifle 0,
blood 0, death 0; trench_level 2 ("a man up top fires down into the trench" / "and not the men far
off": one top rifleman holding his aim with the cooldown expired - an AI timing case; the suite is on
M13's known-flaky list and nothing on this branch touches the AI).

## Sound fix: "every sound sounds like it's a million miles away" (25 Nov)

Three causes, all fixed:

1. **Levels.** The import peak-normalised each take. A real gunshot's spike is
   13–18 dB above its body, so every recorded shot played ~10 dB quieter than
   the placeholder it replaced (rifle body -14 dBFS vs the synth's -5.5).
   `tools/sfx_import.py --loud DB` now sets each take's loudest 50 ms to the
   level the mix was tuned for, with a look-ahead limiter (1.5 ms, 12 ms
   release) holding peaks at -1 dBFS. Close guns now sit at -6 to -9 dBFS.
2. **Engine distance filter.** Godot's `AudioStreamPlayer3D` defaults to a
   -24 dB cut above 5 kHz scaled by distance (~12 dB of crack gone at 10 m).
   `SfxSynth.air(p)` sets -6 dB above 9 kHz on every 3D player in the game;
   the `*_far` takes carry their own distance colouring.
3. **The close machine gun was built as a far sound** (low-pass + reverb).
   Now dry; `mg_far` is still the distant one.

The player's guns also get the old synthesised shot mixed 6–8 dB under the
recording (`--under`, `tools/synth_under/`, own work) for the punch of a gun
going off beside your head.

## 26 Nov: puddles too shiny; gunshots sometimes late

- **Puddles.** The trench floor's pools were roughness 0.035 (a mirror;
  puddles 0.13, pools 0.1) with SSR on, so they mirrored the sky and every
  fire, flare and muzzle flash at full strength and the glow blew them out.
  `mud_terrain.gdshader`: no water below `water_rough_min` 0.38, water
  reflectance `water_specular` 0.13 (ground 0.3), down to 45% of that where
  the trench hides the sky (`skyv`). A dull sheen on muddy water.
- **Late shots.** Godot's `AudioStreamPlayer3D` doesn't start on `play()`:
  it starts on the next physics tick (`audio_stream_player_3d.cpp`), so the
  heavy frame a kill makes (ragdoll, gore, decals) delayed the bang. The
  player's own gun and handling sounds (fps_player, view_model) now go
  through `SfxSynth.play_local()`, a plain `AudioStreamPlayer` that starts
  in the call. (The takes themselves were checked: every one reaches its
  full bang within 10 ms; `--attack` in the import trims each to start 2 ms
  before it anyway.)

## 26 Nov (later): shots skipping; gore sounds; ragdolls

- **"Some shots still skip"** (revolver, shotgun). Recorded the real mix
  in-game (`scenes/rec_shots.tscn`, a recorder on the master bus, real time)
  and in an empty scene: through Godot's `AudioStreamRandomizer` about half
  the shots played a 20 ms blip and then near silence (-36 dB against a
  -6 dB bang); the same take played directly was whole every time.
  SfxSynth no longer uses the randomizer: it picks the take itself (never the
  same twice running, its own RNG) and adds the pitch/level wobble in
  `play()`/`play_local()`. Measured after: 16/16 isolated shots and 10/10
  in-game shots whole (-4 to -8 dB). `SfxSynth.streams(name)` lists every
  take (test_trench_level's sound checks use it).
- The build numbered appended takes `_9`, `_10` (it counted `.import`
  files), so only 2 of the 4 revolver/shotgun takes ever loaded. Fixed.
- **Gore sound**: `flesh_hit` only on headshots (the `Neck` zone, as the
  blood's head tier), 4 dB quieter.
- **Ragdolls**: unchanged by this branch. Against main, the only ragdoll /
  clown changes are sound calls (bone-crack name in marionette.gd, the hit
  thud in clown.gd, the far rifle in battle_duty.gd) and the explosion's
  earth/clods/sound; no forces, joints or death code.
