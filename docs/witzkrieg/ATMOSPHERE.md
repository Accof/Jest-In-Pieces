# Witzkrieg — the atmosphere pass (overcast, mist, rain)

**Status: built on `witzkrieg/m1`, at the owner's review (2 Dec 2026).**

Andrew's direction after playing Milestone 1 (the brief "Correct the initial atmospheric exploration
prototype", with two reference images):

> "Quiet exploration does not mean nighttime combat with fewer enemies. The intended experience
> is a lonely, atmospheric WWI trench during an overcast, rainy day."

## 1. Why the first build was dark

The experiment did not inherit a night look from any shared setting. It **was** a night crossing.

- The Front picks its light (`FrontVariant.Light`: DAY, DAWN, NIGHT) and its lean (BASE, SMOKE,
  BARRAGE, MG) from the layout seed (`FrontMaze.generate`: `pick_light`, `pick`).
- Milestone 1 fixed the region's seed at `191606`, which rolls **NIGHT** and **BARRAGE**.
- So the region got the moonlit crossing, with:
  - the Drowned Front's night environment: a near-black sky, exposure ×0.58, a dark haze, and no
    eye adaptation;
  - the moon as the sun;
  - the lanterns, braziers and flares built for night;
  - the barrage lean's extra shell holes.

What each part of the look comes from, and how the experiment handles it now:

| Inspected | Where it comes from | What the experiment does now |
|---|---|---|
| WorldEnvironment | `game.gd` `_apply_floor_look` → `FrontAtmosphere.make_environment(light)` | Its own (`WitzkriegAtmosphere.make_environment`); the subclass overrides `_apply_floor_look` |
| Directional light | `FrontAtmosphere.setup_sun(sun, light)` (the moon at night) | `WitzkriegAtmosphere.setup_sun` |
| Sky | `overcast_sky.gdshader`, the Front's night tint and energy | The same shader, its own overcast palette |
| Ambient light | Fixed colour, ×0.42 at night | Its own fixed colour |
| Camera attributes / exposure | `FrontAtmosphere.make_camera_attributes(light)`: no adaptation at night | Its own narrow auto-exposure |
| Fog | Depth haze, dark at night; **volumetric off** on the Front (`FrontAtmosphere.VOLUMETRIC`, Andrew's 23 Nov call), so the level's ground-mist volume never rendered | Volumetric on, and its own depth haze; the level's ground-mist volume retuned |
| Weather | None on the Front (no rain) | `WitzkriegAtmosphere` |
| Night set dressing | `FrontArt` builds `FrontLights` (lanterns, braziers) and the flares when the light is not DAY | The new seed is a DAY, BASE Front, so none of it is built |
| Battlefield dressing | `FrontBattlefield`: fires, embers, tracers, planes; the far black smoke columns | Hidden in the experiment (the trees, ruins and wrecks stay) |
| Runtime overrides | None found: nothing else writes the environment at runtime on the Front (checked: `GraphicsSettings.apply` only toggles SSAO/SSIL; `sniper_tree` only in its own event) | — |
| Director | Drives the ambience's `muffle`/`foreground` only; no lighting or fog | Unchanged; in the atmosphere test the director is off |

## 2. What was built

### `scripts/witzkrieg/witzkrieg_atmosphere.gd` (new: `WitzkriegAtmosphere`)

Witzkrieg's own weather. Every tunable is a constant at the top of the file.

- **Light:**
  - a flat grey overcast sky with no sun disc and no warm glow;
  - a soft directional light from high behind the cloud: energy 0.65, a 14° angular size (0 since 3 Dec, for frame time: `PERFORMANCE.md`), shadow
    opacity 0.45, so the shadows are faint and soft;
  - a fixed grey-green ambient;
  - filmic tonemapping at exposure 0.95, with narrow auto-exposure;
  - saturation 0.7 plus the Front's colour grade, so the image is desaturated without crushed blacks.
- **Mist:**
  - Volumetric fog at 0.03 per metre, grey-green, lit by the overcast. This is the loss of contrast
    with distance.
  - A depth haze from 2 m, near-total by 28 m, which takes away the far sections. The sky takes its
    colour at the horizon.
  - The level's own ground-mist `FogVolume`: low drifting patches settling into the trenches, with
    the Front's rolling banks now and then. On the Front it is off.
- **Rain** (`GPUParticles3D`, 9,000 drops round the player):
  - thin streaks falling slightly slanted;
  - a heightfield collider that follows the camera, so the rain stops at roofs;
  - small splashes where the drops land (a sub-emitter);
  - drips from the nearest timber (the level's drip spots).
- **Wetness:**
  - The level's own scanned materials are made wetter, not replaced: `pbr_object` timber, bags and
    iron get `wet` 0.8 and `wet_edges` 0.6, with roughness ×0.82.
  - The ground is soaked everywhere (`dry_ground` 0). The standing water keeps a dull sheen
    (roughness about 0.18). It is not glassier: in pass 6 glassy puddles mirrored the bright
    overcast as flat white cut-outs.
  - Every puddle, trench-floor pool and shell hole gets rain rings.
- **Sound:**
  - Rain is synthesized, because the project has no rain recordings:
    - a steady bed;
    - a patter on the nearest timber;
    - drops on the nearest water.
  - The level's ambience: wind and gusts, creaking timber and drips.
  - The far war plays at −9 dB through its own low-passed bus (`WitzkriegFar`, 850 Hz), at the
    ordinary pace rather than the Front's battle pace, with no distant charges.

### Inert hooks (defaults leave the Drowned Front exactly as it was)

- **`shaders/mud_terrain.gdshader`, `shaders/water_mud.gdshader`:** `uniform float rain = 0.0` (rain
  rings). The code only runs when `rain > 0`.
- **`scripts/world/trench_ambience.gd`:** `far_db := 0.0` and `far_bus := &""` (the far war's
  loudness and bus).
- **`scripts/game/game.gd`:** the trench officer is not added when `intensity.population` is 0. It is
  never 0 in the roguelite.

### The experiment

- **`REGION_SEED`** changed from 191606 to **191616**, a DAY, BASE Front.
- **`_apply_floor_look`** is overridden: Witzkrieg's own look on the region's floor. The refuge keeps
  the base's.
- **The player's oil lamp starts off** on the region's floor; F still lights it.
- **New: the atmosphere test.** In the experiment's menu, "Atmosphere test (no enemies)":
  - the same trenches and weather, with nobody in them;
  - no director and no threats;
  - the H.Q. door goes nowhere;
  - Esc returns to the menu.

## 3. Verification

- **Renders** come from the player's own eyes (`scenes/render_witzkrieg_atmos.tscn`, 7 views: along
  the trenches and round corners, the floor water, the sky). They were rendered in this environment's
  software Vulkan (lavapipe) at 800×450 and 960×540, and the look was tuned over five passes against
  the reference images.
- **The Drowned Front, before and after:** the same seed, view and fixed frame rate, rendered on the
  untouched baseline and on this build. The mean difference is **0.19/255**, with 0.12% of pixels
  differing, which is the Front's random embers and smoke.
- **Regressions:**
  - test_war, test_director and test_objective: 0 failed;
  - test_game, test_events and test_base: no script errors;
  - test_front: the same 3 failures the untouched baseline has (see `IMPLEMENTATION_STATUS.md`).
- **Tests:** `test_witzkrieg_m1` (0 failed) checks:
  - the experiment's environment, rain, wetness and sound;
  - the empty test trench;
  - that the roguelite's Front keeps its own environment, no volumetric air, no rain on its water,
    and its far war's loudness and pace.

## 4. Limits

- **Sound.** I could not listen to it here; the audio driver is a dummy. The rain is synthesized from
  noise and resonant clicks, so judge it by ear. A recorded rain loop would very likely be better. If
  you add one as `audio/sfx/rain_*.ogg`, the synthesized one can be swapped out.
- **Performance on the Mac is unmeasured.** Volumetric fog, 9,000 GPU drops and a 512² heightfield
  collider cost frame time. The Front was tuned to 60 fps on an M2 without volumetrics. If it drops:
  - lower `RAIN_DROPS`;
  - set the collider resolution to 256;
  - shorten `AIR_LENGTH`.
- **The renders are software-rendered.** Your Mac's Metal driver will differ slightly in brightness
  and fog. Every value is a constant in `witzkrieg_atmosphere.gd`.
- **White paper scraps.** The level's own fluttering paper scraps (TrenchArt) show as bright white
  bits on the duckboards. They are the same as in the Drowned Front, and I did not change them.
