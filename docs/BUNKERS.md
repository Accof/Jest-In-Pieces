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

## Next phases (not started)

2. **Light:** the biggest change still to make.
   - Fewer, harsher sources with real dark between them.
   - Bulbs that buzz, flicker and die.
   - Cold daylight falling in at the trench entrances.
   - Dust in the beams.
   - Shell hits overhead that shake the lamps and drop grit.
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
