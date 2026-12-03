# Witzkrieg — environmental art direction and the benchmark section

**Status: the representative benchmark section is built on `witzkrieg/m1` and is at the owner's
visual review (2 Dec 2026). Do not expand to the rest of the level until it is approved (A16).**

## 1. The approved reference

`reference/witzkrieg_trench_reference.png` (with `reference/README.md`) is the **primary approved
visual reference** for Witzkrieg's trenches. It is the benchmark for:

- brightness;
- palette;
- material response;
- composition;
- atmospheric depth.

What Andrew singled out in it: "its balance of daylight visibility, oppressive atmosphere, wet
materials, environmental props, timber structures, barbed wire and warm lantern lighting."

## 2. Direction

The trenches should read as **cold, wet, abandoned, oppressive, eerie, historically grounded,
claustrophobic, cinematic**. They should be rich without clutter, on an overcast rainy day that
never reads as night. The horror comes from isolation, uncertainty and the war's distant presence,
not from darkness.

In practice:

- **Light:** daylight first. Lanterns are warm accents, not the lighting. Nearby detail is readable
  without the oil lamp.
- **Structure:** a trench was built. Timber retaining walls on posts, sandbag parapets, wire beyond,
  duckboards down the middle. Then it was left:
  - boards come away;
  - bags fall in;
  - water stands in the low places.
- **Storytelling:** composed, not scattered. A few small scenes of people who were here, at chosen
  places. Nothing is collectible, and no new canon is introduced.
- **Atmosphere:** the immediate trench is clear. With distance it loses contrast and goes into mist.
  The skyline keeps a trace of shattered trees and one far fire under smoke.

## 3. The benchmark section

The section is about 35 m of our trench from the way in: 32 cells within 17 steps along the trench
graph, with its zig-zag bends and a junction.

- **Where it is built:** in the experiment's region and in the menu's Atmosphere test. The test is
  the same trenches with nobody in them.
- **Where the code is:**
  - `scripts/witzkrieg/witzkrieg_dressing.gd`: the composition;
  - `scripts/witzkrieg/witzkrieg_kit.gd`: the assets and procedural pieces;
  - `scripts/witzkrieg/witzkrieg_atmosphere.gd`: the weather.

| Element | How |
|---|---|
| Walls | The section's own wall types are chosen **before the terrain is carved** (`TrenchMaze.wall_override`): `rpg_timber` 78 %, `rpg_earth` 15 %, `rpg_broken` 7 %. Their earth is cut **0.26 m back** (`FrontMaze.CUT_BACK`), more than one heightfield sample: a 0.2 m grid cannot cut a vertical wall, and the Front's own timber walls are 0.32 m wide, which brings slump and bulge noise. Either way the earth came through the boards (Andrew's review, 2 Dec). The timber walls **always face the trench**: their front, +Z, has the posts standing proud. The back face of their boards (measured from each mesh, `WitzkriegDressing.WALL_MODELS`) sits on the wall line. Most runs use the intact wall (`timber_wall_intact`); broken walls and about one run in five use the supplied one with its broken middle (`timber_wall`). It is laid **at its own proportions, one piece the full height of the wall**, along each straight run of lined wall (the same type, facing the same way, cell after cell): its boards fitted to the ground beyond the cut, measured there rather than half way down it, and its posts standing a little above them. A run shows as many of the model's bays as keep it nearest its own proportions, repeated end to end, and is cut cleanly at a post where the run ends (at the posts' measured positions, cut in the mesh by `WitzkriegKit.clipped`; until 3 Dec it was a per-instance `discard` in the shader, which cost 5.6 ms on the M2, see `PERFORMANCE.md`). Until 2 Dec it was squashed to half the wall's height and stacked two courses high per wall, which read as two walls with a seam between them (Andrew's review). Broken walls lean into the trench, with planks and a bag in the mud. One collision box per run, from the wall line to the boards' face. |
| Parapets | The supplied sandbag course along each wall top, one or two high, with gaps. On timber the course sits **flush on top of the boarding**, as in the reference, covering the cut behind it. On earth it sits back beyond the top of the slope, never over it. Loose single bags lie on top or have fallen in. |
| Wire | Procedural decorative barbed wire (§5) on crooked stakes behind the parapet, on about half the walls. Three shared meshes. |
| Duckboards | The level's own duckboard runs, rebuilt from the wet plank scan: uneven, with a few slats missing or broken, mud trodden into some, sunk where water stands. |
| Water | Puddles with ragged edges spread through the section (§6). |
| Mud | A mud decal at the foot of every timber wall. |
| Lanterns | Four procedural hurricane lanterns on the timber, about 8–10 m apart: warm amber light that flickers and casts shadows. |
| Scenes | (1) An interrupted rest: an ammunition box as a table, a mug, a blanket, a helmet and a sandbag seat. (2) A storage recess: stacked boxes under a canvas hung from the parapet, a shovel and bags. (3) An abandoned telephone post: the telephone on a box, the cable reel, the line sagging along the wall on nails with its cut end in the mud, and tins. |
| Beyond | One far fire with a slow column of smoke, about 270 m off beyond the lines. The level's ruined skyline and dead trees stay. The Front's battle fires, tracers and planes stay hidden. |
| Player | The Tripo revolver in the knitted-glove first-person arms, instead of the blocky placeholder pistol. No Curse, no grenade count, and no health bar in the test. A development readout shows fps, draw calls and triangles. |

The level's own linings, parapets, duckboards and props stay out of the section
(`TrenchMaze.art_skip`). Outside it, the level is unchanged.

## 4. Reusable material systems

### Wetness: `shaders/include/wetness.gdshaderinc`

One include gives any material a rain-soaked surface. It is reusable for villages, forests,
industrial areas and bunkers. Call `wet_surface()` at the end of `fragment()`.

- **Saturation:** water fills the pores, so the surface goes darker **and** more saturated, scaled by
  `wet_porosity` (earth 0.75, timber 0.55–0.6, canvas 0.7, iron 0.15).
- **Sheen:** irregular wet highlights. Roughness falls in noise patches (`wet_sheen`,
  `wet_sheen_rough`), never uniformly, and the micro-normal smooths where water lies.
- **Ground:** soaked towards the ground (`wet_ground_band` metres up), damp above.
- **Streaks:** water running down vertical faces (`wet_streaks`): thin, dark, glossy and slowly
  creeping.
- **Mud:** mud stained up from the ground (`wet_mud_stain`, `wet_mud_col`).

`wetness` 0, the default, returns at once. The Drowned Front's terrain and timber shaders include it
and are unchanged.

Used by:

- `mud_terrain` (trench walls and ground);
- `pbr_object` (the level's scanned timber, bags and iron);
- `witzkrieg_wet_pbr` (supplied models).

### Supplied models: `shaders/witzkrieg_wet_pbr.gdshader`

- The model's own glTF textures (base colour, metal-rough, OpenGL normal), toned to the palette.
- The wetness include.
- The trench's ground-height map for "near the ground".
- A per-instance weathering tint (MultiMesh instance colour).
- One material per model, shared by every instance.

### Timber material review (Andrew, 2 Dec): the first revision

**Superseded by the material milestone: see `MATERIALS.md`.** The first revision is kept as
`shaders/dev/witzkrieg_wet_timber_v1.gdshader` for the comparisons.


Andrew found the wet timber glossy, washed out and blurry at close range ("varnished"). The audit:

| Check | Finding |
|---|---|
| Albedo, normal, roughness resolution | 2048² each, as supplied |
| Normal map | imported as a normal map (BC5, OpenGL, strength 1.0) and sampled correctly; Tripo's map is shallow |
| Roughness map | read from glTF G (mean 0.82); works, but nearly flat (± 0.06): little grain in it |
| Metal | glTF B ≈ 0.02: non-metallic |
| Texel density | **~260 px/m** at game scale: a ~2.6 m model stretched over a ~6 m, 2 m high wall. Sharp wood at arm's length wants ~1,000. **The main cause of the blur.** |
| Compression | albedo BC1 (`high_quality` off); BC7 would hold the colour better |
| UV stretch | median 1.3:1, p90 2.9:1: moderate, not the problem |
| Upscaling | the game's default renders at 75 % and upscales with FSR 1 |
| The current wetness | roughness × 0.8 everywhere plus sheen patches at 0.15–0.3; normal × 0.6 in them; streak runs at 0.15–0.3 drawn as thin grey lines; the material also desaturated to 0.75 and ~30 % of walls given a bleached grey tint. Measured: **14 % less fine detail** than the original material |

The proposed material keeps the model's maps in charge and adds two things:
- **Detail:** the trench's rough_wood scan (Poly Haven, already in the project) tiled 1 m in the
  wood's own metres, grain along the boards and up the posts (the posts' x ranges are uniforms).
  Its light and dark multiply the model's colour; its normal tilts the model's normal; its
  roughness and cavities modulate the model's roughness.
- **Wetness in masks:** soaking darkens (×0.55) and enriches, most in the cracks and low down;
  elsewhere roughness falls only 0.06; a water film (runs, cracks near the ground, upward faces,
  small scattered patches) is the only place roughness drops to ~0.3 and the normal softens.
  Runs are mainly darker stripes.

Measured in the comparison: fine detail +20 % over the original material (current −14 %), mean
brightness −6 % (the soak, not a darker scene).

Comparison: `scripts/dev/compare_timber.gd` (`scenes/compare_timber.tscn`): the same wall, the
game's environment and sun, exposure fixed at the brightness the game's auto exposure gives the
walls (×3.5, measured), full resolution, four cameras. Evidence:
`reference/timber_material_comparison_2026-12-02.jpg`. **Not applied in game until approved.**

### Standing water: `shaders/witzkrieg_puddle.gdshader`

- Murky brown, darker and opaque where the depth buffer says the water is deeper. Clear at the
  shallow edge so the mud shows through, with a ragged noise edge fading into the mud.
- Rain rings, from `shaders/include/rain_rings.gdshaderinc`.
- Real water's reflectance (F0 2 %), so it takes the sky and a lantern's glint without becoming a
  mirror.

### The sky: `shaders/witzkrieg_sky.gdshader`

A layered overcast. Three drifting cloud layers: a pale high sheet, heavy masses with darker
undersides, and fast low scud. It is hazier toward the horizon, with a faint brightening behind the
cloud. This is a stand-in for an HDRI panorama (§8).

## 5. Procedural decorative wire

`WitzkriegKit.wire(variant)` makes three variants, each built once and reused:

- `coil`: a 3 m concertina with uneven turns, sagging;
- `crushed`: trodden half flat and out of true;
- `strands`: two sagging strands, one snapped and hanging.

The wire is a 2.6 mm tube with 4 sides. Barbs are small twisted four-point knots every 11–14 cm.

- **Material:** one shared material, the rusty metal scan, dark, roughness 0.62.
- **Instancing:** MultiMesh instances.
- **Visibility:** shadows off; visible to 55 m with a fade.
- **Gameplay:** none (decorative only).

## 6. Asset integration standards (from the audit)

The six supplied models (Tripo) were audited:

| Model | Supplied | Kept (decimated) | Real size | Use |
|---|---|---|---|---|
| `timber_wall` | 38,062 tris, 3 × 2K textures | 6,994 | 1.0 × 0.36 × 0.18 units (boards to 0.325), 5 posts, the middle two bays broken; scaled ~6.2× so its boards are the wall's height | Retaining walls, one piece per straight run |
| `timber_wall_intact` | 38,396 tris, 3 × 2K textures (made 2 Dec from Andrew's reference image of an intact wall) | 6,974 | 1.0 × 0.36 × 0.08 units (boards to 0.336, z −0.028..0.012), 5 posts at nearly the same places, whole; depth ×4 (boards ~16 cm, posts ~10 cm proud) | Most timber runs |
| `sandbag_course` | 38,684 | 5,999 | 2.5 m × 0.66 m (two courses), used at 0.64 | Parapets |
| `sandbag_burlap` | 19,240 | 2,696 | 0.62 m | Loose and fallen bags |
| `sandbag_canvas` | 18,828 | 2,392 | 0.58 m | Loose and fallen bags |
| `ammo_crate` | 18,880 | 3,999 | 0.72 m | The scenes |
| `stahlhelm` | 18,896 | 3,500 | 0.31 m | The rest scene |

What the audit found:

- **Common to all six:** Tripo normalises the longest side to 1 m, with Y up and the origin at
  bottom-centre. Each has one PBR material with three 2K JPEG textures (base colour, metal-rough,
  OpenGL normal) and clean UVs. Godot extracts the textures and VRAM-compresses them.
- **Geometry was 5–8× more than the shapes need:**
  - Decimation (meshoptimizer, target error 5 %, UV seams kept) took them to the counts above,
    while the normal maps keep the detail.
  - The originals are in `art/witzkrieg/env/source/`, which has a `.gdignore`, and
    `art/witzkrieg/env/source/decimate_glb.py` is the script (`pip install meshoptimizer pygltflib numpy`).
  - Godot still builds distance LODs on import.
- **Collision:**
  - none per prop;
  - one thin box per lined wall, as the level's linings have;
  - small props and bags have no collision.
- **Shadows:** wire and stakes cast none; everything else casts.

Adding a wall model: measure its posts, board top and board faces from the mesh and add them to
`WitzkriegDressing.WALL_MODELS`; `_run` lays any model so described.

**Making models with Tripo (the connector, 2 Dec):** Claude has Tripo Studio's MCP connector
(`https://msapi.tripo3d.ai/mcp`, OAuth). It shares the account's credits, but not its lists: models
made through it don't appear in Studio's Assets, and models or images made on the website don't
appear to it. Tripo's file servers are blocked from the cloud workspace and the Mac's sandbox, so
a model made through the connector is downloaded with the desktop app's built-in browser into
Downloads; an image can't be uploaded through it at all. For image-to-model, generate on the
website and download the GLB into Downloads. Text-to-model got the detail but not the layout (the
first test wall came out 1.3:1 with uneven posts), so image-to-model is the way for structural
pieces.

Standards for future assets:

- Scale to real size: `WitzkriegKit.SIZE` is the longest side in metres.
- Decimate to the shape's needs.
- Share one material per model.
- Place with MultiMesh in 20 m tiles.
- Use no individual collision or shadow casting for small decoration.

## 7. Performance

All numbers were measured with `scenes/measure_witzkrieg.tscn`, at the same three views of the
Atmosphere test, before and after this pass. They were taken in software Vulkan (lavapipe), so the
frame times are not meaningful. The draw-call, primitive and memory counts are hardware-independent.

| View (Atmosphere test) | Draw calls (before → after) | Primitives | Objects |
|---|---|---|---|
| The way in | 881 → 972 (+10 %) | 3.30 M → 3.72 M (+13 %) | 990 → 1,057 |
| Along, cell 6 (lantern, bend) | 226 → 258 (+14 %) | 1.13 M → 1.56 M (+37 %) | 320 → 327 |
| Along, cell 13 | 996 → 1,036 (+4 %) | 3.32 M → 3.54 M (+7 %) | 1,096 → 1,111 |

| Level | Before | After |
|---|---|---|
| Floor build time | 12.2 s | 18.6 s, then about 17 s once the small props' textures were capped at 1K (model loading 2.7 s → 1.1 s) |
| Nodes in the level | 2,211 | 2,472 |
| MultiMeshes / instances | 595 / 19,743 | 662 / 20,168 |
| Collision shapes | 835 | 902 (one per lined wall in the section) |
| Video memory (reported) | 1,295–1,465 MB | 1,548 MB (+80 MB of the supplied models' textures). Measured with them imported **lossless**, as the headless import left them. Andrew's editor re-imported them VRAM-compressed (S3TC/BPTC, normal maps flagged), committed 2 Dec. That is about a quarter of the memory, so the real increase is far smaller. |
| Static memory | 252 MB | 257 MB |

Most of the primitives are the Front's own level (its terrain, about 8,600 procedural bags and
the far scenery), drawn several times a frame for the shadow splits. The pass adds about
0.2–0.4 M where the section is in view.

Not measured: frame time on the Mac (Metal), where this matters. The development readout in the
Atmosphere test (fps, draw calls, triangles, top right) is there for that.

If frames drop on the Mac, in order:
1. lower `RAIN_DROPS`;
2. halve the rain collider's resolution;
3. turn lantern shadows off on all but the nearest;
4. shorten the volumetric fog's length.

The existing procedural sandbags are one shared, low-poly mesh (about 100 triangles) and one
material, batched in 20 m tiles. They have no per-bag collision; walls get one thin box each. So
they are not a source of excess meshes, materials or collision. Their cost is their count (about
8,600 on a Front floor), drawn up to six times a frame with the sun's shadow splits. Replacing them
with the supplied bags would not make that cheaper. The decimated bag course is 6,000 triangles per
2.5 m, against about 25 procedural bags (2,500 triangles) for the same run. So the supplied bags are
used only where they are seen close: in the benchmark section.

## 8. Rendering features (Forward+)

| Feature | Used | Why |
|---|---|---|
| Volumetric fog | Yes, 0.03 per metre, 64 m, grey-green, lit by the ambient light; lanterns add 0.6 | The mist is the brief's core. It is the single biggest contribution. |
| Depth fog | Yes, from 2 m, 90 % by 28 m | Takes the far passages away beyond the volume's reach. The skyline keeps a trace. |
| Fog volumes | The level's ground mist, retuned low | Low-lying drifting mist. |
| SSR | Yes, 48 steps | Wet ground and boards reflect. The puddles are transparent, so they take sky and specular light instead. |
| SSAO | Yes, intensity 1.2 | Contact shading where boards meet earth. |
| SSIL | Yes, 0.4 | A little bounce; cheap at this radius. |
| Soft shadows | Yes: an overcast "sun" with a 14° angular size at 0.45 opacity; lanterns use dual-paraboloid shadows with blur | Soft contact shadows without harsh sunlight. |
| Decals | Mud at the wall feet (53, fading out at 30–40 m) | Mud accumulation around the timber. |
| GI (SDFGI/VoxelGI) | No | Ambient plus SSIL is enough under overcast. SDFGI costs too much for this. |
| TAA | Left to the existing graphics settings | Thin wire shimmers without some temporal AA. Worth trying FSR 2 / TAA on the Mac. |
| Tonemap / grade | Filmic, exposure 0.95, saturation 0.7, the Front's subtle grade | Earthy and desaturated, with no crushed blacks. |
| Glow | 0.15 intensity, threshold 1.2 | Restrained halo on the lanterns only. |

There is no sharpening, no vignette and no extra filters.

## 9. Missing assets, prioritised

These are for Andrew to supply. They are ordered by how much they would close the gap to the
reference.

1. **An overcast sky HDRI** (for example Poly Haven "kloofendal_overcast_puresky" or another overcast
   puresky, 4K EXR or HDR). This is the brief's preferred sky, and Poly Haven is not reachable from
   this environment. `witzkrieg_sky.gdshader` is the stand-in.
2. **A hurricane/oil lantern** model, for the lanterns. The procedural one is serviceable but plain.
3. **A wooden barrel**: the reference has several, and there is none in the project.
4. **A field telephone** and **a cable reel** that match the Tripo quality. The level's procedural
   ones are box-built.
5. **A military backpack**, a **bucket**, an **enamel mug** (the procedural one is a stand-in) and
   **folded/thrown blankets**, for the scenes.
6. ~~**A timber retaining wall without the broken middle.**~~ Done 2 Dec (`timber_wall_intact`).
7. **A shattered tree trunk** (close-up quality) and **a ruined church/building silhouette** for the
   skyline.
8. **A wooden grave cross**: in the reference. Whether to use it is a story decision.
9. **A real rain loop and rain-on-wood / rain-on-water recordings**. The rain is still synthesized.

## 10. Remaining discrepancies against the reference

`reference/art_pass_2026-12-02_before_after.jpg` puts the reference above seven player-eye views:
before the pass on the left, after it on the right, from the same cameras.

- **Renderer:** software Vulkan (lavapipe) at 960×540.
- **Tuning:** six render passes.
- **Brightness:** Metal on the Mac will differ a little.
- **Runtime:** not checked on the Mac.

What now matches the reference:

- an overcast day, with nearby detail clear without a lamp;
- timber-lined walls under sandbag parapets;
- wet duckboards running into mist;
- the far passages gone;
- warm lantern light pooled on wet timber;
- wire on stakes along the parapet;
- small left-behind scenes;
- a layered grey sky;
- no roguelite HUD, and the gloved arms holding the revolver.

What does not yet match, and why:

1. ~~**The timber walls repeat their damage.**~~ Fixed 2 Dec: most runs now use the intact wall
   made from Andrew's reference; the damaged one is kept for broken walls and about one run in five.
2. **The parapets are lumpier.** The bags are large and soft next to the reference's neat rows, and
   at the dead end by the way in the double courses stack into a column.
3. **There are fewer props.** The reference has barrels, a shovel and canvas in the main view. There
   are no barrels in the project, and the scenes use what exists (§9).
4. **The sky is lighter.** The reference's cloud is heavier and darker, with a bright horizon. The
   procedural sky is a stand-in for an HDRI (§9, item 1).
5. **Puddles are subtler.** The reference's puddles are larger and mirror the lanterns. Godot's
   screen-space reflections do not apply to transparent surfaces, so these murky puddles show
   specular glints and the sky, not the trench. Larger opaque puddles in the terrain's own floor
   water (which does get SSR) would be the next step.
6. **The skyline is thinner.** The reference has a ruined church on fire, a zeppelin and a grave
   cross. The pass adds one far fire under smoke to the level's own posts and dead trees; the rest
   are story calls and assets.
7. **The wire is thin at distance.** At 960×540 it breaks into dots past ~15 m. Temporal AA or FSR 2
   on the Mac should hold it together; otherwise thicken it a little.
8. **The colour is greyer.** The reference has more contrast and warmer timber. A grading pass is
   better done on the Mac's own display than in software renders.
