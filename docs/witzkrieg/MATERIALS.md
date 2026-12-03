# Witzkrieg — timber fidelity and environmental wetness (material milestone)

Andrew's brief, 2 Dec 2026: "Timber Fidelity and Environmental Wetness Overhaul". The timber
looked blurry close up, and the wetness read as slightly damp weathered wood, not timber drenched
by persistent rain as in the approved reference (`reference/witzkrieg_trench_reference.png`).

**Status: approved by Andrew (3 Dec 2026, "a good improvement… approve that for now"). On by
default** (`WitzkriegMaterials.enabled`) in the benchmark section. In the atmosphere test, **F7**
switches back to the art pass's materials for comparison (the area is rebuilt), **F8** opens the
tuning panel. Extending it to the level's own timber outside the section (`pbr_object`) is not yet
done.

Checkpoint before the milestone: tag `witzkrieg-before-material-milestone`.

## 1. Why the timber is blurry (the investigation)

| What | Finding | Share of the blur |
|---|---|---|
| Texel density | **~260 px/m** at game scale. The Tripo wall is a ~2.6 m object stretched to a ~6 m, 2 m high wall. At 1 m the screen shows ~760 px/m (1280 wide, 80° FOV), so the texture is **magnified ~3×**: every texel covers ~3 pixels. | Main |
| Source texture quality | Tripo's 2K albedo holds **less than half the fine detail of a genuine 2K scan**. RMS lost by halving to 1K is 3.1, against 7.2 for the Poly Haven rough_wood scan. Spectral energy above 0.25 cycles/px is 4.8 %, against 12 %. The normal map is similar: 1.3 against 2.8, std 5.9 against 9.6. The JPEGs are near-maximum quality (luma quant table sum 369), so the softness is in the generated texture, not in compression. | Main |
| Rendering resolution | The game's default is 75 % with FSR 1 (`GraphicsSettings`). There is no TAA or MSAA. | Some |
| Import compression | The albedo is BC1 (`compress/high_quality` off). BC7 would keep the colour better. The normal map is BC5 (correct). | Small |
| Mipmaps, filtering | Mipmaps are generated. At close range the texture is magnified, so mip 0 is used and mip selection is not the issue. Anisotropic filtering is Godot's default 4×. | None close up |
| UV layout | 60 % of the atlas is used. Stretch has a median of 1.3:1 and a p90 of 2.9:1. | Small |
| Channel assignment | Roughness is glTF G (mean 0.82, nearly flat, ±0.06). Metal is B (≈0.02, non-metallic). The normal map is OpenGL at strength 1. All are read correctly. | None |
| The shaders | `witzkrieg_wet_pbr` keeps the PBR data. The art pass's wetness removed **14 %** of the fine detail: roughness ×0.8 everywhere, normal ×0.6 in its patches, colour desaturated to 0.75, and a bleached tint on ~30 % of walls. | Some |

**Conclusion:** a combination. Mostly the asset: soft generated texture detail, spread over
2.4× the surface it was made for. The rendering defaults add some, the import a little, and the
old wetness made it worse. No sharpening is used anywhere.

## 2. The system

Two reusable shader includes and one material registry. Every surface below uses the same two
includes.

### Wood detail: `shaders/include/wood_detail.gdshaderinc`

The trench's rough_wood scan (Poly Haven, CC0; already loaded for the level's own timber, so it
adds no texture memory) is laid in the object's own metres, along its grain:

- **Grain direction:** along the longest axis of the scaled mesh (boards, slats, runners). In the
  model-x ranges of a wall's posts (`wd_posts`, from `WitzkriegDressing.WALL_MODELS`) it runs up.
- **One planar sample** on the face's dominant axis: 3 texture reads, not a 9-read triplanar
  blend. Each face gets its own offset, so faces do not repeat each other.
- **Albedo:** the scan's luminance multiplies the material's colour (`wd_albedo_strength`). The
  ratio to the scan's mean is clamped at 0.35–2.2. The material's own colour, weathering and
  large shapes stay in charge.
- **Normal:** a model-space tilt added to the material's own normal-mapped normal. It's a blend,
  not a replacement (`wd_normal_strength`).
- **Roughness and AO:** the scan's roughness and cavities modulate the material's roughness, and
  its AO modulates AO.
- **Distance:** the fine detail fades between 7 m and 18 m, where the mips carry it and it would
  only shimmer.
- **Choosing the face:** the face's axis is chosen from the normal corrected for the instance's
  non-uniform scale (the walls are scaled 6 × 6 × 4). The raw model normal picked the wrong plane
  on the boards' rounded edges and stretched the grain across them (fixed 3 Dec).

### Layered wetness: `shaders/include/wet_layers.gdshaderinc`

Four distinct layers, each with its own mask:

| Layer | Where | What it does |
|---|---|---|
| Absorbed | Everywhere, more in large patches, low down (`wl_ground_band`) and in cracks | Darker (`wl_absorb_dark`) and a little richer (`wl_absorb_sat`). Roughness ×0.88 only: wet rough wood stays rough. |
| Film | Irregular patches (`wl_coverage`) lying in the grooves, cracks and small specks, broken by the raised fibres; thinner on vertical faces (they drain) | A second, smooth specular layer: Godot's **clearcoat**, `wl_clearcoat`, `wl_film_rough`. The base surface is unchanged beneath. Clearcoat lights with the geometric normal, not the normal map, so the water reads smooth over rough wood. Fresnel makes it strongest at grazing angles. |
| Pooled | Upward faces, rounded top edges and cracks near the ground, broken into beads | The water fills the texture: the base roughness falls to `wl_wet_rough`, the fine normal detail softens (up to 70 %), and the film is stronger. |
| Runoff | Thin gravity-aligned lanes down vertical faces, the same lane all the way down, with beads creeping down (time) | Darker stripes (×0.7), base roughness down, a little film. No bright lines. |
| Sheltered and dry | Downward faces and covered places (`open_sky` from the trench's sky texture); some patches above the ground band | Less of everything (`wl_sheltered`, `wl_dry_patches`). |

The noise uses one 2D projection that stays 2D on floors and on walls facing either way. Each
instance is offset by a seed from its position, so repeated models don't wear the same water.
`wl_wetness` 0 returns at once: inert.

### Materials: `scripts/witzkrieg/witzkrieg_materials.gd`

One shared material per kind of surface:

- `timber(model)`: a Tripo timber model on `shaders/witzkrieg_wet_timber.gdshader`. It uses its
  own maps by UV, plus the detail and the wetness.
- `duckboard(mesh_size)`: the same shader with `base_planar`. The wood scan itself is laid along
  the grain at 1.3 m, with the detail at 0.43 m. Their old texture, `planks_wet.png`, was a
  grainless procedural 512 px image.
- `ground(mat)`: the layered wetness added to the trench terrain (`mud_terrain`: walls, earth,
  floor). The old wetness is turned off so the two don't stack. The floor's own film below the
  crests, and the soaked rims of puddles, also get the film.

The presets (`TIMBER`, `DUCK`, `MUD`) say how water takes each surface. The duckboards hold more
water (coverage 0.6, pooling 0.9, no runoff). The mud absorbs less colour change but has more
runoff and pooling. When the switch is on, the timber's bleached grey instance tint is not used
(drenched wood is not bleached); the random draws are kept, so the layout is identical.

`mud_terrain` is shared with the Drowned Front. The layered wetness is inert there
(`wl_wetness` 0), so it is visually unchanged. Because the shader now writes `CLEARCOAT`, Godot
compiles its clearcoat light path for every user of the shader. At 0 it changes nothing visually,
and its cost is a few extra instructions per light per pixel. If even that is unwanted on the
Front, a Witzkrieg-only copy of the shader removes it.

## 3. Development controls (F8 in the atmosphere test)

`WitzkriegTuning` gives one slider per control. Each changes every material that has the
parameter, live; nothing is rebuilt. "×" controls are multipliers on each surface's own preset,
so the surfaces keep their differences; the others are absolute values. "Copy values" puts the
settings on the clipboard.

| Control | Uniform | Surfaces | Effect |
|---|---|---|---|
| Environmental wetness (×) | `wl_wetness` | all | The master: 0 dry, 1 as tuned |
| Timber saturation | `wl_absorb` | timber, duckboards | How far soaking darkens and enriches the wood |
| Mud saturation | `wl_absorb` | mud | The same for the earth |
| Surface water coverage (×) | `wl_coverage` | all | How much of each surface has a film |
| Wet roughness (×) | `wl_wet_rough` | all | The base roughness where water fills the surface (pools, runs) |
| Clearcoat / film intensity (×) | `wl_clearcoat` | all | The film's specular strength |
| Film roughness (×) | `wl_film_rough` | all | How sharp the film's reflections are |
| Runoff streaks (×) | `wl_runoff` | all | Runs down vertical faces |
| Pooling (×) | `wl_pooling` | all | Water on upward faces, rounded edges and low cracks |
| Detail texture scale (×) | `wd_tile` | timber, duckboards | Metres per repeat of the detail |
| Detail normal strength (×) | `wd_normal_strength` | timber, duckboards | How deep the grain and cracks read |
| Detail albedo strength (×) | `wd_albedo_strength` | timber, duckboards | How much of the scan's light and dark shows |

The other uniforms in `wet_layers` and `wood_detail` are documented in the includes.

## 4. Lighting and reflections (the investigation)

| What | Finding |
|---|---|
| Ambient | `AMBIENT_SOURCE_COLOR`, constant (0.64, 0.67, 0.66). It is non-directional, so walls in shade are lit evenly from everywhere: **the main reason the material views look flat.** An ambient from the sky (partly) would give tops and faces different light. This is an environment change, so it was **not made**; it is offered for review. |
| Sun | Energy 0.65, specular 0.1 (deliberately no glint), angular size 14°, high (~59°). In a 2 m wide, 2 m deep trench it shades the walls completely, so they are lit by ambient and SSIL only. |
| Sky radiance and reflections | Reflections come from the layered rain sky (radiance 128, quality mode). The water film reflects the sky. That is right on upward faces and edges. On vertical faces the real reflection would be the opposite wall, which Godot's sky reflection does not know. The game's sky-visibility AO (`sky_occlusion` 0.6) and the film's breaking-up keep this down. |
| Screen-space reflections | On: 48 steps, fade 0.1/2.5, depth tolerance 0.3. SSR uses the base surface's roughness, which stays ≥ ~0.32 under water, so it rarely applies to the timber. The film's reflections are the sky's. The standing water (low roughness) does get SSR. |
| Reflection probes | Tested in the comparison: a box-projected probe over the trench. **Negligible difference** to the film (its highlights come from faces seeing the sky strip), so none are used. That saves a capture per probe and its atlas. |
| Lanterns | Energy 1.5, range 5.5, specular 0.9, shadowed. **They work:** the film and the pooled edges give warm, broken highlights along the grain where a lantern grazes the boards (`material_comparison_lantern.jpg`). |
| Contact shadows | Godot 4 has none as such. SSAO (1.2/1.2) and the lights' shadows cover it. |
| Normal map response | Base plus detail read under grazing light (the lantern views). |
| Exposure and tonemapping | Filmic, exposure 0.95, auto exposure (scale 0.25, sensitivity 100–140). In the trench it brightens the walls ~3.6× over a fixed 1.0 (measured), and it brightens the reflected sky with them. The film was tuned with that in mind: its highlights are not allowed to go white. |
| Clearcoat | Uses the geometric normal and adds to light and sky reflection: the smooth water layer over the rough wood, as intended. |

Nothing was darkened. The environment is as it was.

### Follow-ups after approval (3 Dec): BC7, and a sky ambient trial

**BC7 for the wall albedos: tried, not kept.** Both walls' albedos were imported as BC7 and the same
views rendered. At 2× magnification the two are indistinguishable. The mean difference was
1.7/255, part of it the moving water runs, and the colour variation (chroma std) was 6.1 against
6.1. The wood is dark, low-chroma brown, which BC1 holds well. BC7 would cost +2.8 MB per wall for
nothing visible, so the imports are unchanged (BC1).

**Sky ambient: trial built, left at 0.** `WitzkriegAtmosphere.ambient_sky` (a share of the ambient
from the sky) and `ambient_sky_gain` (its boost; the constant share is kept exactly by dividing
its colour) are set in `apply_ambient()`, and are live on F8 ("Ambient from sky", "Sky ambient
gain"). The comparison (`reference/ambient_sky_trial_2026-12-03.jpg`, first person and oblique)
found:

| Share, gain | Mean | Floor ÷ wall | Wall contrast (fp / oblique) |
|---|---|---|---|
| 0 (approved) | 74 / 94 | 0.94 / 0.76 | 22.9 / 56.9 |
| 0.5, 2.0 | 81 / 100 | 0.92 / 0.78 | — |
| 1.0, 1.55 | 89 / 106 | 0.89 / 0.80 | 25.2 / 52.0 |

The sky share mainly **brightens**, which the game's auto exposure would largely cancel. It adds
**little and mixed shape**. Witzkrieg's sky is brightest at the hazy horizon (0.6) and dim
overhead (0.33), so its light lands on vertical walls rather than on upward faces. A real overcast
is the reverse, about 3:1 brighter at the zenith.

Two routes to shape that would work:
- **A brighter zenith in the sky:** changes how the sky looks.
- **Stronger depth occlusion of the ambient:** walls darker low in the trench and lighter near the
  top. The materials already have this from the trench's sky texture (`sky_occlusion`).

Both are offered for review, not made.

**Depth occlusion: trial built, left as approved.** `WitzkriegAtmosphere.depth_occlusion` (timber,
duckboards, props), `depth_occlusion_mud`, `depth_curve` (how the sky opens up a wall: 1 linear,
>1 darker low down) and `ambient_lift` (the ambient raised to keep the tops as bright; the mist's
ambient is divided by it, so the air does not brighten) are set by `apply_depth()`. They are live
on F8, and `render_witzkrieg_atmos -- trench trial tquick depth= mud= curve= lift=` renders them.

- **Measured in the section:** the trench floor sees 38–76 % of the sky (mean 0.56), so with the
  approved 0.6 a wall's foot gets ~0.74 of the ambient at its top. A real 2 m trench gets about a
  third.
- **The trial** (1.0, 1.0, 1.8, 1.2; `reference/depth_occlusion_trial_2026-12-03.jpg`, three views)
  changed the trench by **only a few percent, evenly**:
  - top-to-bottom ratio 1.58 → 1.60, 1.40 → 1.41 and 1.60 → 1.63;
  - mean −1 to +4 %.

  The parameters were verified applied. The walls are lit mostly by the sun (most walls in the
  section get some), the bounce light (SSIL) and the haze. On the dark wood the direct light is
  roughly ten times the ambient, so scaling the ambient with depth only moves the fully shaded
  parts.
- **A bug found and fixed:** the material milestone had set the mud's occlusion to 0.6 (from the
  art pass's 1.0) through the dressing's sky-parameter loop. The mud is now excluded from that
  loop and takes `depth_occlusion_mud`, restored to 1.0. The same measurement shows this is
  negligible on screen.

What does shape the trench, then, is the direct light and its shadows: the sun's softness
(angular size 14°), its energy, and the parapet's shadow on the walls. That would be the next
thing to look at, if wanted.

**The sun's shadows: trial built, visibly better, at Andrew's review.**
`WitzkriegAtmosphere.sun_angular`, `sun_shadow_opacity`, `sun_shadow_blur` and `sun_specular` are
set by `apply_sun()` and live on F8. The render script takes `sunang= sunop= sunblur= sunspec=`.

- **The cause of the flatness: the approved shadows are only 45 % opaque.** More than half the
  direct sun reaches every shaded side. With a 14° sun and a blur of 4, the parapets, sandbags and
  boards barely shadow the walls.
- **The trial:** sun 5°, shadows 80 %, blur 1.5, highlight 0.25, ambient lift 1.15 to hold the
  brightness (`reference/sun_shadow_trial_2026-12-03.jpg`).
  - The sandbags and parapet cast defined shadows down the walls, and shaded walls sit deeper.
  - Mean brightness is unchanged (89.8 against 90.1, 83.9 against 83.7, 90.3 against 91.8).
  - The top-to-bottom ratio is up in every view (1.58 → 1.63, 1.40 → 1.44, 1.60 → 1.68).
  - Most of the bright specks on the mud floor go too: they were the half-transparent sun's
    glints on the film in places that should be in shadow.
- **Status:** the approved values stay the default until Andrew decides.

## 5. The controlled comparison

`scripts/dev/compare_materials.gd` (`scenes/compare_materials.tscn`): the same 2K wall
(`timber_wall_intact`, two copies end to end as a run lays them), in a trench of the game's
proportions, with the game's environment and sun. It uses the same cameras, a fixed exposure
(×3.5, the game's auto-exposed brightness for these walls) and full resolution with no upscaler.

- **Variants:**
  1. Original: the Tripo material as Godot imports it.
  2. The first revised shader (`shaders/dev/witzkrieg_wet_timber_v1.gdshader`).
  3. Original plus detail (dry).
  4. Layered wetness without detail.
  5. Layered wetness with detail (the proposal).
- **Views:** extreme close (0.4 m), first person (1.6 m), oblique.
- **Lights:** overcast daylight; the same plus a lantern grazing the wall.
- **Options:** `-- probe` adds a reflection probe, `-- only=…` limits the variants, `-- view=…` the
  views, and `-- resume` skips shots already made.

Evidence:
- `reference/material_comparison_2026-12-02_overcast.jpg` and `…_lantern.jpg`;
- `…_closeup.jpg` (1:1 crops);
- the trench views `reference/material_trench_2026-12-02.jpg`, the art pass's materials against
  these, from the same cameras (`render_witzkrieg_atmos -- trench [new]`).

## 6. Is 4K needed?

Not as a first step. The detail layer already provides the fine grain, cracks, fibres and relief
a 4K texture would not: even a 4K Tripo texture would be soft at that scale, since its 2K holds
about 1.3K of real detail.

What 4K would improve:
- the model's own mid-scale features at 1–2 m: knots, split edges, the shapes of stains, the
  bolts;
- the colour variation, which the detail layer modulates but cannot invent.

The limitation is a combination of **source texture quality** (the generated texture is soft),
**UV allocation** (60 % of the atlas, and the model is stretched over 2.4× its designed size), and
then resolution.

- **Expected improvement:** density from 260 to ~520 px/m. Close up, still magnified about 1.5×,
  but the mid-scale features would be noticeably crisper.
- **Which asset first:** `timber_wall_intact`, the most used and the closest to the player.
- **Memory:** a 4K set with a BC7 albedo, BC5 normal and BC1/BC7 ORM is ~56 MB per model, against
  ~11 MB now (~14 MB with a BC7 albedo).
- **Also worth trying:** Tripo's export option `pack_uv` repacks the UVs. It could raise the atlas
  use from 60 % at no memory cost.

**Recommendation:** review this milestone's result first. If the mid-scale softness of the walls
still bothers you, supply one 4K `timber_wall_intact` for a direct comparison.

## 7. Performance

| Material | Texture reads per pixel | Notes |
|---|---|---|
| Art pass `witzkrieg_wet_pbr` | 3 + 2–4 noise | |
| First revision (v1) | 3 + 9 + 5 | blended triplanar |
| `witzkrieg_wet_timber` (Tripo walls) | 3 + 3 detail + 7 noise = 13 | one planar detail sample |
| `witzkrieg_wet_timber` (duckboards) | 3 + 3 + 6 | the base and detail from one scan |
| `mud_terrain` with the layered wetness | +4–7 noise | only when `wl_wetness` > 0 (a uniform branch) |

- **Clearcoat:** one extra specular lobe per light and one extra reflection lookup per pixel on
  these materials. No extra render passes.
- **Shared resources:** no new textures (the rough_wood scan is shared with the level's own
  timber). One material per model and one for all duckboards, so 3 timber materials and the one
  terrain material. MultiMesh instancing is unchanged.
- **No added geometry, and no reflection probes.**
- **Software renders only.** Every image here was rendered with software Vulkan (lavapipe), which
  runs the Forward+ features (SSR, SSAO, SSIL, volumetric fog, clearcoat) but is not a performance
  measurement. Its frame rates mean nothing for gameplay. Frame time must be measured on the Mac.
  The colour and brightness on Metal may also differ a little.

## 8. Remaining limitations

- **The tightest curve of a board's top edge** still shows a thin band of stretched grain at
  very close range: a single planar projection cannot follow it.
- **Mud floor glints:** some bright specks on the mud floor beside the duckboards can read as
  glitter. Tune with F8 "Clearcoat / film intensity" in game; a mud-only control can follow.
- **The trench views were rendered before the bevel fix.** The fix only changes the thin top-edge
  bands, so the comparison sheets (rendered after it) are the reference for close range. The
  trench signs' names differ between the two sets: the level's own signs pick their names
  unseeded. That has nothing to do with the materials; the section's dressing is identical,
  piece for piece (tested).
- **The film reflects the sky.** Vertical films should mostly reflect the opposite wall. Broken
  up and kept thin, this is acceptable, but a real fix needs per-pixel occlusion of reflections
  (SSR on the film, which Godot does not do) or probes that capture the trench (tested: little
  gain).
- **The ambient is flat.** A partly sky-sourced ambient is worth reviewing (an environment change,
  not made).
- **Extreme close up (< 0.5 m), the model's own mid-scale features are still soft.** That's the 4K
  question.
- **The level's own timber outside the benchmark section** (`pbr_object` linings) is not on the
  new system. That follows approval.
