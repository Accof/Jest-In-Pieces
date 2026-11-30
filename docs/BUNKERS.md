# Bunkers: the rework

27 Nov 2026, on `experimental/battle`. The bunkers were the weakest part to look at.
Every wall was the same pockmarked concrete, the props were flat and tan, and the light
was one warm wash. The rework goes one phase at a time, each phase after Andrew says go.
It follows the cursed-war direction (DIRECTION.md): serious WW1 concrete, with the
carnival curse growing stronger deeper in.

## Phase 1: concrete (done)

- **Textures:** two Poly Haven sets (CC0), packed to 1024 in `art/level/`.
  - `bunker_wall_*` comes from cracked_concrete_02 and is used on walls and ceilings.
  - `bunker_floor_*` comes from concrete_floor_damaged_01.
  - Each set has `_albedo`, `_normal` (OpenGL) and `_orm` (R = ambient occlusion, G = roughness, B = height, stretched to full range).
- **`shaders/bunker_concrete.gdshader`:**
  - Every bunker surface is axis-aligned, so each face is projected along its own axis. The normal map is applied in world space.
  - Two samples at different scales, mixed by slow noise, so the tile never repeats visibly.
  - **Walls:**
    - rising damp, darkest at the foot, fading up to a ragged tide line with a faint salt bloom;
    - mud at the skirting;
    - water streaks down from the slab;
    - soot under the ceiling;
    - limewash on some stretches, flaking off where the damp has been at it and where the concrete stands proud.
  - **Floors:** mud walked in, thicker in the low parts.
  - **Ceilings:** a dark, sooted slab with wet patches seeping through.
  - All patterns are placed by world position, so neighbouring cells join without a seam.
- **`LevelArt._quad`** tells each vertex two things:
  - UV2.x: its height above the cell's floor (`_floor_y`);
  - COLOR (`_tone`, from `_cell_tone`):
    - r = wear, rising from 0.12 to 0.62 along the route, so the deeper parts are wetter and filthier;
    - g = limewash, decided per four-cell stretch of corridor and per room, so the paint starts and stops like real work did.
- **Materials:** `wall_conc`, `wall_low`, `floor_conc` and `ceil_conc` now use this shader. `wall_conc` and `wall_low` share one material. The old 512 px textures are no longer used by the bunker.
- **`render_level` takes `-- --seed=N`** and renders the same level every time, for before-and-after comparisons.

## Phase 2: light (done, 28 Nov)

Andrew's rule: the player must always be able to see where they are going.

- **Fewer bulbs, harder pools:**
  - a caged bulb every third route cell (9 m) instead of every other (6 m); side cells about half the time;
  - each bulb is a little brighter with a sharper fall-off (energy 3.6, range 7.5, attenuation 2.0), so it lights a pool with an edge;
  - no two filaments quite the same colour.
- **The dark stays navigable:** the bunker's cool ambient light goes from 0.2 to 1.3 (Game). Walls, floor and doorways always read between the pools.
  - 0.55 and 0.7 left whole stretches black; 3.0 flattened everything grey.
- **Depth:** along the route, the chance a bulb is dead rises from 4% to 26%, and the chance it is failing from 6% to 40%. On the route, only every other lamp may be dead, so there are never two dead lamps in a row.
- **Failing bulbs:**
  - a hard irregular buzz in the light;
  - near the player (10 m) one now and then gives out for 1.5–5 s with an electrical sputter (`bulb_sputter`, synthesised), then stutters back;
  - at most once every 8 s per bulb.
- **Dormitories:** two hanging storm lanterns instead of the electric bulbs.
- **Daylight at the trench doors:** a cold grey spot from outside down the steps (energy 1.2, 9 m, no shadow) and a faint cool fill just inside.
- **Shells overhead** (`LevelArt.shell_overhead`), every 35–80 s, only when the player is in the bunker (a hanging lamp within 14 m):
  - a muffled boom through the slab and a small camera shake;
  - every light dips to about 15% and recovers unsteadily over 1.4 s;
  - hanging lamps within 28 m swing on their flex as damped pendulums: the light, the flex, the cage and the bulb move together, and the shadows move with them;
  - grit falls from the ceiling round the player.
- **28 Nov, after play:** still a little too dark in places, and the electric torch was wrong for 1917.
  - The torch is gone. The player carries a small oil lamp hung on the webbing (`FpsPlayer.lamp`, F toggles): warm, about 6.5 m all round, flickering with the flame and guttering when running.
  - The ambient goes from 1.3 to 1.7.
  - `render_level` now stands the player at the camera, so the lamp lights the views as it does in play.
- **28 Nov, second pass after play:** still too dark to enjoy, and the flickering everywhere was awful. Pulled well back:
  - **Brighter:**
    - a bulb every other route cell again, side cells 60%;
    - softer pools (3.4, 9 m, attenuation 1.4);
    - ambient 2.4;
    - the player's lamp at 1.3 and 8 m;
    - dormitory lanterns at 2.6.
  - **Steady:**
    - electric bulbs hold still;
    - flames (lanterns, oil lamps, the player's lamp) only breathe a few percent, slowly;
    - the "odd stutter" on every light is gone;
    - trench lanterns and fires on the front are calmer too (lanterns ±3%, fires ±12%, slower).
  - **Failing and dead bulbs are rare:** dead 2–10%, failing 2–12% along the route. A failing bulb only dips now and then, and gives out at most once every 25 s (chance 0.008 per check). A shell's dip goes to 45% and comes back smoothly.
  - In the renders, the views that were 35–60% black are now 9–24%.
- **30 Nov: shadows popped in** as you walked up, because the shadow budget switched a light's shadow straight on or off as it came into or left the nearest few. Now:
  - a light entering the budget switches its shadow on at zero opacity and fades it up over about 0.6 s; one leaving fades out first, then switches off;
  - shadows are fainter with distance (full to 11 m, gone by 19 m), so changes in the order far off barely show;
  - the budget goes from 4 lights to 5;
  - `test_bunker_light` walks the whole route and fails on any shadow jumping more than 0.2 in a frame (it fails without the fade).
- **30 Nov: surfaces shimmered as you moved,** worst in corners and on walls: dotted bands that crawl, visible as dots on the pillars in Andrew's screenshot. These were screen-space and soft-shadow noise, which the renderer leaves to temporal anti-aliasing to smooth, and there is none at 75% FSR 1. Fixed together:
  - the bulbs' and the player's lamp's soft-shadow size goes to 0 (that's what drew the dotted penumbra bands);
  - the shadow filter goes to High quality (`GraphicsSettings.apply`);
  - SSAO in the bunkers is gentler (intensity 2.5 → 1.1, radius 1.2 → 0.7, detail 0.3), because the stronger ambient had made its crawl show;
  - SSIL is off in the bunkers (meta `no_ssil`; the AO setting still turns SSAO on and off);
  - the concrete's minimum roughness is 0.42 and its normal strength 0.8, so the bumps don't sparkle.
  - In the same-level renders, speckled pixels drop by about half in the corridor, entrance and stairs views; the dotted pillar bands are gone. The room view stays about the same (2.0% → 2.4%).
- **30 Nov, again:**
  - **The same wall looked different from different distances.** The paint, damp and mud masks read the concrete's height from the texture at whatever mip the distance picked, so their edges moved as you walked up. Those masks now read the height at one fixed coarse mip (6), and the flaking edge is a little wider. The limewash also lets the concrete's texture show through instead of being flat grey.
  - **Shadows still appeared as you walked up, even faded in.** The shadow budget is gone: every lamp casts its shadow of the bunker all the time, fading only as the lamp itself does (28–36 m). Only the 5 nearest also cast the shadows of what moves (the clowns, visual layer 2), through `shadow_caster_mask`. `test_bunker_light` walks the route and checks that no shadow ever comes or goes.
  - **Cost:** measured draw calls on the same three spots of a bunker floor went from 504/958/851 to 797/1962/1488, about double. The shadow casters don't seem to be cached between frames. If the frame rate suffers, Shadows: Low or Off in the graphics settings still applies.
- **Cost:** about the old number of lights. The daylight spots cast no shadows. The shadow and fog budgets are unchanged.
- **`test_bunker_light`** checks all of the above on three bunker floors. A view of the swing isn't automated: the headless renderer doesn't keep multimesh transforms.
- **Known:** a failing bulb's glass keeps glowing while its light is out, because the bulb meshes are instanced together. This is a small mismatch up close.

## Next phases (not started)

3. **Structure:**
   - Not every stretch the same: timber-shored dugout sections against poured concrete.
   - Shell-damaged stretches with cracked slab, rebar and rubble.
   - Flooded low cells with standing water.
   - Doorways with gas curtains.
4. **Rooms with a job:**
   - signals (field telephones, cable);
   - an aid post (stretchers, blood);
   - stores;
   - the sleeping quarters made real.
   - Props textured, not flat tan.
5. **The curse gradient:**
   - Near the trench the bunkers are plain war.
   - Deeper in, carnival paint shows through the limewash, bunting appears in the wrong places, and the bulbs turn coloured.
