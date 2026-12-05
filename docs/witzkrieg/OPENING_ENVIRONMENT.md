# Witzkrieg — the authored opening: reconstructing the reference

Milestone 4's first part: the location where the player wakes, built as a faithful reconstruction of
the approved reference (`reference/witzkrieg_trench_reference.png`, A16).

**Status (3 Dec 2026): the proposal was approved (A19), with the §19 decisions answered. Stages B and C (the reference camera, the tools and the architectural blockout) are built (§20). Stopped for approval of the blockout's proportions before any dressing.** Once the
proposal is approved, the architectural blockout (Stage C) gets its own visual approval before any
dressing.

Evidence images are in `reference/opening/`:

| File | What it shows |
|---|---|
| `reference_crop_959x540.png` | The reference with the screenshot's border cut away (16:9). |
| `reference_annotated.jpg` | Landmarks, wall profiles, the horizon band, the vanishing points and the masks. |
| `plan_and_elevations_working.jpg` | Plan and wall elevations from the working measurements. |
| `current_vs_reference.jpg` | Today's benchmark section beside the reference. |
| `supplied_models_2026-12-03.jpg` | The seven supplied models, two views each. |

---

## 1. The current environment against the reference

Today's Witzkrieg trench is the Drowned Front's procedural maze (`TrenchMaze`, 3 m cells,
`Maze.TRENCH_DEPTH` 2.9 m) dressed in the benchmark section (`WitzkriegDressing`). It is good
material work in the wrong architecture for this image.

| | Reference | Current section |
|---|---|---|
| Wall to wall | 4.3 m at the near crate bay, 3.3 m at the barrel, 2.8 m further on | about 2.8 m clear, the same everywhere |
| Wall height above the walkway | timber 1.75–2.2 m; parapet tops 2.0–2.4 m (to ~2.8 m right beside the camera) | timber to the full 2.9 m cut, plus 1–2 courses: about 3.3–3.7 m |
| Left and right walls | different: the left is lower timber under a heavy, stepped parapet; the right is taller timber under a thin course | the same kind on both sides |
| Plan | a crate bay, a step in, a gentle narrowing and a bend to the right at about 12–16 m | straight 3 m runs with right-angle turns |
| Floor | rises gently into the distance (§3.3) | flat, following the Front's noise |
| Sky | about 35–40 % of the frame, brightest behind the ruin | a thin pale strip; the walls fill most of the frame |
| Background | a ridge with a ruin, fire and smoke, shattered trees, an airship | hidden in fog; the far battle's fires are hidden (`hidden_battle`) |
| Viewpoint | eye 1.65 m (assumed), about 60° vertical FOV | the player camera: eye 1.65 m, **80° vertical (112° horizontal)** |

The image comparison is `reference/opening/current_vs_reference.jpg`. Its tone, measured on the
reference against three current views, with the interface and the weapon masked:

| | Reference | Current |
|---|---|---|
| Mean luminance | 0.28 | 0.34–0.37 |
| Upper half / lower half | 0.39 / 0.14 (ratio 2.7) | 0.36–0.41 / 0.31–0.32 (ratio 1.1–1.3) |
| Darkest 5 % (p5) | 0.05 | 0.16–0.18 (lifted by fog and ambient light) |
| Contrast (p95 − p5) | 0.64 | 0.53–0.54 |
| Mean saturation | 0.13 | 0.16–0.25 |
| Bright warm pixels | 0.9 % (the lanterns only) | 11–15 % (the timber itself reads orange) |

## 2. The most significant discrepancies, in order

1. **Proportions.** The current trench is about 1 m deeper and up to 1.5 m narrower. The walls
   tower over the camera, so it reads as a tunnel; the reference shows a lot of sky over walls that
   top out around head height plus half a metre.
2. **Plan shape.** The reference has a wide crate bay on the left, a step in at the barrel, a
   narrowing and a bend to the right. The current trench has none of these.
3. **Asymmetry.** The two walls in the reference have different heights and construction, and the
   parapets differ.
4. **Sky and background.** The skyline, ruin, fire, smoke and trees are missing, and the sky is a
   flat veil.
5. **Tonal structure.** In the reference the trench floor and lower walls are dark (lower half 0.14)
   and the sky is bright. The current image is evenly mid-grey, with fog lifting the shadows.
6. **Timber colour.** The reference's wood is dark and grey-brown, with wet highlights on edges.
   Ours reads warm orange over large areas.
7. **Atmospheric depth.** The reference is crisp to about 8–10 m and hazy beyond. The current
   veil starts within a few metres.
8. **Walkway.** The reference has a wide, glossy duckboard (about 0.8 m) reflecting the sky. Ours
   is narrower and duller.
9. **Props.** The reference has deliberate groups (the crate stack with its canvas and mug, a barrel
   and box, a shovel, hanging canvas, barrels). Ours has scattered small scenes.

## 3. Analysis of the reference

### 3.1 The image itself

- It is a **phone screenshot** (998×570) with a black border, rounded corners, an "Edit" button
  and a share icon.
- The picture area is **959×540 (16:9)**, from (31, 20) to (990, 560). All coordinates below are
  in that crop.
- **Masks for every comparison:**
  - "Edit" (29–119, 440–510);
  - the share icon (859–929, 440–510);
  - the pistol and hand (600–830, 355–540).
- The weapon in the reference is a modern-looking pistol, not the Webley. In the narrative the
  player starts unarmed (§17).
- **The image is AI-generated, and its perspective is not that of one consistent camera:**
  - The walkway's right edge runs almost vertically, so its vanishing point is at x ≈ 625.
  - The right wall's top and foot lines meet near (489, 251).
  - The left wall's timber top is almost level.
  - So **no single camera reproduces every line**. The reconstruction is fitted to the composition
    in a 50 % overlay (§9), giving priority to the near and middle ground. It does not solve for
    one exact geometry.

### 3.2 Composition

- **Foreground, left (about 0–4 m):**
  - a heavy, stepped sandbag mass rising to the top-left corner, with barbed wire on leaning stakes
    above it;
  - timber boarding below, about 1.85 m;
  - a thick post (top about 2.2 m) carrying the brightest lantern;
  - a two-crate stack about 0.9 m high under a heavy draped canvas, with an enamel mug on top.

  This is a **wider bay**: the board face is about 1.75 m left of the camera, against 0.9 m at the
  barrel.
- **Foreground, right (about 1–4 m):**
  - tall timber boarding (2.1–2.3 m) with only a thin parapet course, which builds up to about
    2.8 m at the frame edge;
  - a large torn canvas hanging over the boards;
  - barrels cut off by the frame's bottom-right corner, and a small crate;
  - a long-handled shovel leaning at about 4–5 m;
  - a grave cross standing behind the parapet.
- **Walkway:** about 0.8 m of duckboards, starting just right of the camera (its centre about
  0.5–0.65 m to the right), with puddles in the mud on its left.
- **Middle distance (about 5–10 m):**
  - the barrel (about 1.1 m) against the left wall, with a small box at the walkway's edge;
  - lanterns 2 and 3 leading the eye down the left side;
  - the left wall drops to timber about 1.7 m with parapet about 2.0 m;
  - a signboard on a post behind the left parapet.
- **The far end (about 12–16 m+):** the passage turns right; the left wall's far run faces the
  camera across the bend.
- **Background:**
  - a ridge just above eye level, with shattered trees;
  - a ruined building (church-like, with an arch and a tower) centre-right;
  - fire at its right with a dark smoke column drifting left;
  - an airship above.
- **Sky:** heavy dark mass top-left, a brighter break centre and centre-right behind the ruin, and
  rain streaks.
- **Light:** cool overcast from above and behind (the bright break is ahead), so the faces turned
  to the camera are in soft shade. The lanterns are small, saturated warm pools: on the post and
  sandbags, the crate and the mug, and in the walkway's puddles.

### 3.3 Camera, horizon and field of view

- **Horizon (eye level): y ≈ 225 ± 15.** These points are consistent with it:
  - lantern 1 sits at 1.56 m;
  - the far ridge sits just above the horizon, as ground higher than the eye must;
  - the barrel and the crates come out at plausible heights.

  45 px above the image centre means the camera is **pitched down about 5–6°**.
- **Eye height:** the player's standing eye, **1.65 m** (`FpsPlayer.STAND_EYE`). At 1.65 m the
  props measure about 10 % larger than typical real ones (barrel 1.13 m, shovel 1.37 m leaning),
  which suggests the generator imagined a slightly lower eye. Section 19 has the choice.
- **Field of view:**
  - Heights and widths come from the image alone: an object's foot and top give its height
    relative to the eye, and its width across the trench, without knowing the FOV.
  - Only distance along the trench depends on the FOV.
  - **The nearest duckboard slats fix it.** Taking the slat pitch as about 0.16 m (a WW1
    duckboard's slat plus gap), the first rows match a vertical FOV of about **55–60°**:
    - at the game's 80° the pitch would be 0.11 m;
    - at 45° it would be 0.22 m.
- **The floor rises.** Further along, the slats are spaced much more widely than a flat floor allows
  (a flat-floor fit would put the horizon at y ≈ 70–95, far above the ridge). So the walkway
  climbs into the distance, perhaps 0.3–0.6 m over the visible length. The overlay fit will
  measure it.

### 3.4 Landmarks (reference crop coordinates)

| Landmark | Position (px) | Working estimate |
|---|---|---|
| Left timber top | (230,195) → (400,205) → (560,226) | 1.84 m at the near post, 1.87 m at the barrel, 1.73 m far |
| Left parapet top | (0,40) → (200,105) → (380,150) → (520,200) | ~2.6–2.7 m beside the camera, 2.40 m at the post, 2.30 m at the barrel, 2.04 m far |
| Right timber top | (959,115) → (819,156) → (680,196) | 2.21 m at post A, 2.09 m at post B, 2.05 m at post C |
| Right parapet top | (959,75) → (860,115) → (709,165) → (660,200) | ~2.8 m at the frame edge, 2.38 m at post A, 2.10 m at post C |
| Left wall foot | (400,377) → (480,330) | 0.86 m left of the camera at the barrel |
| Right wall foot | (819,430) → (734,395) → (680,345) | 2.5–2.8 m right of the camera |
| Duckboard edges | left (470,530) → (515,445) → (552,325); right (640,530) → (620,445) → (622,325) | ~0.8 m wide |
| Crate stack | (82,330)–(357,470) | 0.88 m high, its front 0.84 m left of the camera |
| Mug | (272,307)–(315,340) | on the crate top |
| Draped canvas | (150,320)–(330,520) | from the crate top to the mud |
| Lantern 1 | (247,240), on a post whose top is at (210,140) | 1.56 m; post top 2.18 m |
| Lanterns 2 and 3 | (495,255), (577,232) | on the left wall further on |
| Barrel | (405,273)–(475,380) | 1.13 m high, ~0.76 m across, against the left wall |
| Small box | (470,320)–(530,362) | at the walkway's left edge |
| Shovel | foot (729,400), grip (775,255) | leaning on the right wall, 1.37 m |
| Hanging canvas | (860,140)–(959,390) | on the right wall, near |
| Small crate and barrels, right | (779,435)–(849,480); (880,430)–(959,540) | near the right wall, close to the camera |
| Grave cross | (800,25)–(860,130) | behind the right parapet |
| Signboard on post | (350,145)–(395,172) | behind the left parapet |
| Bend | (590,262)–(640,282) | the passage turns right |
| Ridge, ruin, fire, airship | ridge y ≈ 180–190; ruin (585,118)–(655,150); fire (648,148)–(672,166); airship (600,60)–(645,78) | background |

## 4. Inferred dimensions and their assumptions

**Method:**

- For an object standing on the floor, its height is eye × (foot − top) / (foot − horizon), and
  its distance across the trench is (x − centre) × eye / (foot − horizon).
- Neither formula needs the FOV, so the heights and widths below are fairly robust. They are
  given for the working horizon (y = 225); the range across y = 210–240 is in brackets.
- Distances along the trench need the FOV. They are given for the working 60° (f ≈ 468 px), with
  the 80° value after a slash.
- The script and every point are in this document's history; they will be refitted in Stage C.

| Dimension | Working value | Basis |
|---|---|---|
| Eye height | 1.65 m | the player's standing eye |
| Wall to wall, crate bay | 4.3 m (4.1–4.7) | the left post line to the right foot |
| Wall to wall, at the barrel | 3.3 m (3.0–3.7) | the feet at y ≈ 377 |
| Wall to wall, beyond the step | 2.8 m | the left wall's far foot to post C |
| Duckboard width | 0.8 m (0.75–0.85) | its edges at y = 445 and 530 |
| Duckboard to the left wall at the barrel | ~1.1 m of mud (the barrel stands in it) | |
| Duckboard to the right wall | ~1.4–1.6 m of mud (shovel, crates) | |
| Retaining timber, left | 1.85 m, dropping to ~1.7 m beyond the step | plank tops |
| Retaining timber, right | 2.2 m near, 2.05 m further on | plank tops |
| Wall height with sandbags, left | 2.3–2.4 m (to ~2.7 m right beside the camera), ~2.0 m far | parapet tops |
| Wall height with sandbags, right | ~2.1–2.4 m (a single course), rising to ~2.8 m at the frame edge | parapet tops |
| Vertical supports | ~0.2–0.25 m thick, tops 0.1–0.35 m above the boarding (the lantern post 2.2 m) | post widths at known depth |
| Support spacing | ~1.6–2.0 m (uncertain: the image's posts are irregular) | right posts A–D |
| Plank thickness | ~0.22–0.28 m per board (about 8 boards on 2 m) | board count on the right wall |
| Camera to the crate front / lantern 1 / barrel | 3.2 / 2.9 / 5.1 m (2.2 / 2.0 / 3.5 m at 80°) | feet |
| Camera to the step in the left wall | ~4.6 m | |
| Camera to the bend | ~12–16 m (unreliable: the rising floor) | |
| Floor rise | ~0.3–0.6 m over the visible length | slat spacing |

## 5. Proposed wall height profiles

Heights are above the walkway. The drawings are `reference/opening/plan_and_elevations_working.jpg`.

**Left wall.** The changes are genuine height changes, measured at each wall's own foot, not
perspective.

| Distance (m) | Timber | Parapet top | Notes |
|---|---|---|---|
| −8 to 0 | 1.85 | 2.6–2.7 | behind the camera, where the player wakes: three to four courses, stepped |
| 0–4 (crate bay) | 1.85 | 2.4–2.7, stepping down | the board face 1.75 m out; the lantern post to 2.2 m; wire on 3 m stakes |
| 4–4.6 | step in by 0.9 m (a short return wall) | | |
| 4.6–7 | 1.85 → 1.75 | 2.3 → 2.05 | the barrel bay; lantern 2 at about 7 m |
| 7–12 | 1.7 | 2.0 | angles towards the centre; the signboard behind |
| 12+ | 1.7 | 2.0 | the far run faces the camera across the bend; lantern 3 |

**Right wall:**

| Distance (m) | Timber | Parapet top | Notes |
|---|---|---|---|
| −8 to 2 | 2.3 | 2.6–2.85 | a heavy course pile beside and behind the camera (it fills the right edge) |
| 2–4 | 2.2 | 2.4 → 2.2 | the hanging canvas; small crate and barrels at its foot |
| 4–7 | 2.1 → 2.05 | 2.15–2.1, a single, uneven course | the shovel; the grave cross behind |
| 7–13 | 2.0 | 2.1 | turns right with the bend |

**Irregularity:**

- Post tops vary by 0.1–0.35 m.
- Two of the right wall's bays lean 2–4° into the trench.
- The parapet courses are authored as irregular piles (bag count and slump per bag), not
  repeated rows, and they never exceed the measured tops.
- All values are fixed numbers in the layout, with no randomness at load.

## 6. Proposed width and passage geometry

See the plan drawing.

- The camera stands about 0.5 m left of the walkway centre.
- The board faces:
  - left −1.75 m (the crate bay) for Z 0–4, then −0.86 m to Z 6.2, then angling to about 0 m at
    Z 7.4;
  - right about +2.6–2.75 m, gently kinked, turning right after Z ≈ 10.
- The duckboard runs from behind the camera, slightly right of the axis, and curves right into
  the bend.
- The bend opens into the passage beyond, where Stage I's exit to the region goes (§17).
- Behind the camera the trench continues about 8 m to the waking spot and a collapsed, impassable
  end.
- In total, about 30 m of trench plus the turn. The player is free in all of it.

## 7. Proposed reference camera

| Setting | Value |
|---|---|
| Position | eye 1.65 m above the walkway, 0.5 m left of the walkway centre, about 3 m before the crate front (the exact numbers come from the Stage C fit) |
| Yaw | along the right wall's near run; the walkway's vanishing point lands at x ≈ 0.65 of the frame width |
| Pitch | −5.5° |
| FOV | **60° vertical** (about 92° horizontal at 16:9), refined in Stage C within 55–65° |
| Aspect | 16:9, captured through a fixed 1920×1080 SubViewport, whatever the window's size |
| Viewmodel | hidden |
| Stored as | constants in the opening's layout, so captures come from exactly the same place |

The player camera stays as it is: eye 1.65 m, 80° vertical. **Section 19 has the decision on FOV.**

## 8. Proposed scene architecture

A dedicated, deterministic scene, separate from the maze. The procedural maze and the Drowned
Front are untouched.

- **`scenes/witzkrieg_opening.tscn`** with **`WitzkriegOpening`**
  (`scripts/witzkrieg/opening/witzkrieg_opening.gd`) at its root. Its children:
  - `Ground`: an authored floor (the walkway's rise, mud margins, puddle hollows). It also covers
    the earth behind the walls and the ground beyond the parapets out to the ridge. It is one
    mesh from a small heightmap, using the existing `mud_terrain` shader and layered wetness.
  - `Structure`: the walls, from an authored list of segments. Each segment holds its start and
    end, model (intact or damaged), board top, lean and post heights. They are built with the
    existing `WitzkriegKit.clipped` and the wall materials, with one collision box per segment.
  - `Parapets`: authored courses per segment, with fixed bag transforms (built once from a seed
    per segment, then frozen) using the supplied sandbag models.
  - `Duckboards`: an authored polyline. Board jitter is fixed per board.
  - `Props`: hand-placed nodes with fixed transforms, editable in the Godot editor, each with a
    simple collision shape.
  - `Lights`: the lanterns, with the nearest-lantern shadow rule (A18).
  - `Background`: the ridge mesh, the ruin, the shattered trees, smoke, the fire's glow.
  - `DevTools` (§9).
- **Atmosphere.** `WitzkriegAtmosphere` currently needs a `TrenchMaze` and `TrenchArt` (for the
  mist volume, the drip and creak spots, the material scan and the water). It gets a small
  "authored" setup:
  - the same environment, rain, sounds and wetness;
  - the opening's own mist volume and spots.

  No maze is needed.
- **Determinism:** no generator and no load-time dice. The layout is data in one GDScript file
  (walls, courses, path, lights), plus the props' nodes in the scene. A new game looks the same
  every time.
- **How it's reached during the milestone:** a development entry in the experiment's menu, and
  an F-key in the experiment. The experiment's new game is unchanged until Stage I (§17).

## 9. Development tools (development only)

They are available in the opening only when the experiment's development flag is on, and are
never shown to a normal player.

| Key | Tool |
|---|---|
| F2 | Reference camera on or off (fixed transform and FOV, viewmodel hidden, the player frozen) |
| F3 | Reference overlay: off, 50 %, or adjustable with `[` and `]`; the UI and pistol masks applied |
| F4 | Capture: writes the game view, the overlay and a side-by-side, all 16:9, to `.bench/opening/` |
| F5 | Layers: final, structure and props, structure only, blockout only |
| F6 | Geometry only: flat unshaded colours per layer, for silhouette checks |
| F7 / F8 / F9 | Kept: material old/new, the tuning panel (plus atmosphere and lighting sliders), the benchmark |
| Landmark markers | toggled with the overlay: the §3.4 landmarks drawn over the view |

For my own iteration there will also be an offline script, `render_witzkrieg_opening.gd`. It
renders the same captures in the cloud; those are software renders, not a measure of
performance.

## 10. The supplied models

All seven share one export:

- Tripo, about 19.5k triangles, one mesh and one material;
- 2K JPEG albedo, normal and glTF metal-roughness (G roughness, B metal);
- no compression extensions;
- normalised so the longest side is 1 unit.

The images are in `reference/opening/supplied_models_2026-12-03.jpg`.

| Model | Purpose | Bounds (units) | Intended real size | Quality | In the reference? | Reuse later |
|---|---|---|---|---|---|---|
| `wooden_barrel` | storage barrel | 0.75 × 1.0 × 0.75 | ~1.05 m tall | good: clean staves, rusted hoops, an open rim (the reference's is lidded; it reads either way) | **Yes**: the middle-distance barrel and the barrels bottom right | anywhere |
| `wooden_rope_reel` | cable drum on a stand | 0.92 × 0.92 × 1.0 | ~0.6 m | good | no | the telephone post, signals dugout (replaces the procedural reel) |
| `vintage_telephone` | field telephone in a case | 1.0 × 0.58 × 0.63 | ~0.3 m | good, with a cable | no | the dugout, a signals post |
| `old_wooden_stretcher` | stretcher (blood-stained canvas) | 1.0 × 0.12 × 0.27 | ~2.3 m | good | no | an aid post, the wounded soldier's dugout |
| `old_canvas_backpack` | pack | 0.94 × 1.0 × 0.8 | ~0.45 m | good | no | rest spots, dugouts |
| `vintage_gas_mask` | gas mask | 0.7 × 0.62 × 1.0 | ~0.3 m | good | no | dugouts, near corpses (not an inventory item) |
| `ammunition_belt` | heaped belt | 1.0 × 0.34 × 0.87 | ~0.5 m | fair: reads as a heap rather than a belt at a distance | no | MG positions |

**Runtime:**

- Fine as they are for a handful of instances near the camera.
- For repeated use, decimate to about 7k triangles, as was done for the walls.
- Cap small props' textures at 1K, the art pass's convention; keep 2K for the barrel when close.

## 11. Existing assets to reuse

- **Timber walls**, intact and damaged, with their approved materials.
- **Sandbags**: the course, the burlap and canvas bags.
- **`ammo_crate`**, a lidded box: for the small box and small crate. Possibly for the big crate
  stack scaled up; to be judged in the blockout.
- **Procedural pieces**:
  - lantern, mug and cloth (`WitzkriegKit.lantern`, `mug`, `cloth`);
  - wire and stakes, puddles, mud decals;
  - the duckboard builder's slats and runners.
- **The atmosphere**: sky, rain, mist, sounds, materials (A17), cheap shadows (A18).
- **From the Front**: the shattered-tree generator (`FrontArt._dead_tree`) and the far battlefield's
  ruin boxes and fire, for the background.

## 12. Missing assets, in priority order

1. **A long-handled shovel** (GS spade with a D-grip, about 1.1–1.2 m). It is a named foreground
   object, and the only shovel now is crude procedural boxes. **Please generate it.**
2. **A large wooden supply crate**: lidded, with corner battens, about 1.0 × 0.55 × 0.45 m. Used
   twice in the left stack and once on the right. `ammo_crate` may do if it holds up scaled in the
   blockout. Otherwise, **please generate it.**
3. **Both canvases**: the heavy drape over the crates and the torn hanging sheet. These are better
   **authored in Blender** (a cloth simulation baked to a static mesh, through the Blender
   connection) than generated, because they must fit the exact crate and wall. Nothing is needed
   from you.
4. **A hurricane lantern**: glass globe, wire guard, bail handle, about 0.35 m. The procedural one
   is a simple lathe. Medium priority; a generated one would lift lantern 1, which is close to the
   camera.
5. **The ruin**: a ruined church, its tower and arch, as a distant silhouette. Low priority. A
   simple procedural or generated mesh shown as a distant silhouette is enough.
6. Shattered trees, the grave cross, the signboard, debris: procedural. Nothing needed.
7. **The airship**: only if you approve it (§16).

## 13. Asset preparation

- **Source files.** The originals go into `art/witzkrieg/env/source/` unchanged. Runtime copies go
  into `art/witzkrieg/env/`, with import settings copied from the approved models:
  - BC1 albedo;
  - normal maps flagged;
  - mipmaps and 4× anisotropic filtering.
- **Scale.** Each model is scaled to its real size (the table in §10) in `WitzkriegKit.SIZE`,
  checked against the player capsule (1.8 m) and the measured reference proportions.
- **Pivots and orientation.** Pivots at the base centre; the front faces +Z; checked in the editor.
- **Materials.** One `WitzkriegKit.LOOK` entry each, with wetness by material:
  - wood: porous, darkening;
  - metal (hoops, telephone fittings): low porosity, restrained sheen;
  - canvas and leather: dark when damp, rough, no clear coat (never plastic).
- **Collision.** Simple shapes only: a box or cylinder per prop. All static.
- **Unused models** (telephone, stretcher, backpack, gas mask, belt, reel) are imported and kept
  for later scenes, not placed in the opening.

## 14. Lighting

The changes come from the measured differences (§1):

- **Sky.**
  - Darker and heavier top-left, a bright break centre-right behind the ruin.
  - Move `witzkrieg_sky`'s glow there and darken its upper mass.
  - The sky should be the brightest part of the frame (reference top 0.39, against 0.14 below).
- **Direct light** from that bright break, slightly behind the walls the camera faces. They sit in
  soft shade with clear contact shadows; the A18 sun settings stay.
- **A deeper trench floor and lower walls:**
  - less ambient fill low down (the existing depth occlusion) and less fog veil near the camera;
  - target: the darkest 5 % near 0.05–0.08 (now 0.16), the lower half near 0.15–0.18 (now 0.31).

  **This conflicts with the earlier rule not to darken the environment** (A17's brief). The
  reference itself is this dark low down, and it is not a night scene: the sky and the
  middle-distance haze stay bright. So the darkening is local (ambient and occlusion in the
  trench), never global exposure. It is recorded as a decision for you (§19).
- **Lanterns:**
  - warmer and smaller: about 2,000 K, a range of 3–4 m;
  - a visible glow on the post and the bags;
  - warm specks in the puddles and the duckboard;
  - no bloom haze;
  - lantern 1 the strongest, 2 and 3 fainter.
- **Exposure:** a narrow auto-exposure range. Fixed in the reference camera, so captures compare
  like with like.

## 15. Atmosphere

- **Depth.**
  - Crisp to about 8–10 m, softened from there to the bend, the ridge's silhouettes in pale haze.
  - Move the haze's start and end outwards (`HAZE_BEGIN` 2 → about 6–8 m, `HAZE_END` 28 → about
    45–60 m).
  - Thin the volumetric air near the camera.
  - The ground mist stays in the trench's low parts.
- **Rain** stays as it is: fine, translucent streaks. Check it in the overlay against the
  reference's faint diagonal streaks.
- **Smoke:** a slow column drifting left from behind the ruin, using the existing puff shader.
  Distant and unlit except at its base.
- **Distant fire:** an emissive flicker plus a small unshadowed light at the ruin. Occasional far
  flashes, with the existing far-war sound, no nearer than the ridge.

## 16. Background scenery

- **A ridge mesh** beyond the parapets, in the reference's direction: its crest just above eye
  level from the trench, about 150–300 m out.
- **Shattered trees:** about 8–10, placed deliberately at the reference's silhouette positions,
  seeded for their shapes.
- **The ruin** (§12.5) on the rise, centre-right, with the fire at its right.
- **Fences and posts** along the far parapets.
- **Everything distant is cheap:** a few meshes, no collision, no shadows, fading into the haze.
  No detailed far battlefield.
- **The airship needs your decision.** It could be a small, unlit silhouette drifting slowly,
  established as nothing more than "an airship over the lines". WW1 observation airships are
  historically plausible. Without your approval it is left out.

## 17. Fitting the opening chapter

From `WITZKRIEG_OPENING_CHAPTER_PROPOSAL.md`:

- **A. Awakening.** The player wakes in the trench behind the reference viewpoint, facing along
  it. The reference view is a few steps away.
- **B. Exploring.** The whole reconstructed trench is free to walk in.
- **C. Dugout.** A dark dugout entrance beyond the bend is reserved for later.
- **D. T-junction.** Comes later as well.

The wounded soldier, the revolver, the T-junction encounter and the looting are **not** built in
this milestone. They need their own approval, and the soldier needs a human-faced model (U16).

**Unarmed start.** The player has no unarmed state today: the experiment gives the revolver and
every weapon (A11-D). The reference shows a pistol. That is a decision for you (§19).

**Stage I transition.** The passage beyond the bend leads, with a fade, into the existing region
(the Drowned Front at its fixed seed) at its way in. The opening becomes where a new game starts.
Until Stage I is approved the experiment's new game is unchanged, and the opening is a development
entry only.

## 18. Staged plan

| Stage | Work | Output | Gate |
|---|---|---|---|
| A | Audit (this document) | the proposal, images | **your approval of the proposal** |
| B | Reference camera, overlay and capture tools; refit horizon, FOV and floor rise against the overlay | the camera's settings, annotated captures | |
| C | Blockout: grey boxes and planes for walls, parapets, floor, walkway, prop volumes, background silhouettes | the reference-camera blockout, side by side, 50 % overlay, plan, two elevations, dimension table | **your approval of the proportions** |
| D | Structure: timber runs, sandbags, duckboards, earth, wire, to the approved profiles | captures, overlay | |
| E | Dressing: the reference's props (barrel, crates, canvases, mug, lanterns, shovel), restrained debris | captures, overlay | |
| F | Materials, lighting, atmosphere (§14–15) | captures, tone measurements against §1 | |
| G | Background (§16) | captures | |
| H | Final verification: reference and engine side by side, overlay, extra viewpoints, remaining differences | the comparison set | **your visual acceptance** |
| I | Gameplay: navigation, collision, walkway, props, transition to the region, performance (the F9 benchmark on your Mac; budget: no worse than the section's 35 fps at 75 %) | test, benchmark | **your approval to make it the new-game start** |

A git checkpoint (tag `witzkrieg-opening-start`) is created before Stage B. Each stage is committed
when verified.

## 19. Limitations and decisions for you

1. **Field of view (the biggest).** The reference matches about 60° vertical (92° horizontal). The
   player camera is 80° vertical (112° horizontal). Options:
   - **(a)** Match at the reference camera (60°). In play at 80° the reference composition is the
     central part of a wider view, with more wall at the edges and the near props smaller.
     **Recommended:** it keeps the trench's real proportions true.
   - **(b)** Change the game's FOV, as a setting or default (for example 65–70° vertical). That
     affects the whole game; a separate decision.
   - **(c)** Distort the geometry so that it matches at 80°. **Not recommended**: depths stretch,
     and the brief rules it out.
2. **Eye height or prop size.** At 1.65 m the props measure about 10 % large.
   - **Recommended:** real-sized props, with the trench fitted to the overlay. The small
     differences go into the props' spacing.
   - The alternative is to scale the props up by about 10 %.
3. **Trench darkness.** Matching the reference's dark lower frame (p5 0.05) means less ambient light
   and fog low in the trench, which goes against A17's "do not darken". I propose doing it locally,
   as above, and checking it on your Mac.
4. **The unarmed start.** It needs a minimal unarmed state for the opening, a small player change.
   Or keep the revolver until the wounded-soldier beat is built.
5. **The airship.** Include it as a silhouette, or leave it out.
6. **Assets from you:** the shovel (essential); the large crate (if `ammo_crate` fails in the
   blockout); optionally the lantern and the ruin.
7. **Accuracy limit.** The reference's perspective is inconsistent (§3.1), so some lines cannot all
   match at once. The fit favours the near and middle ground, and the remaining differences will be
   listed with evidence at Stage H.
8. **Software renders.** My captures are rendered in software in the cloud and differ slightly in
   tone from Metal. Your Mac is the judge, and the overlay tool works there.
9. **Performance.** About 30 m of trench, around ten close props at 2K, three lanterns and a
   background. The budget is the section's current 28 ms (35 fps) on the M2 at 75 %, checked with
   F9.

---

## 20. Stages B and C: as built (3 Dec 2026)

**Decisions (A19).** The answers to §19:

- **FOV: try the change.** The experiment's camera is now the reference's **60° vertical**:
  - `WitzkriegAtmosphere.fov` sets it; it is live on F8.
  - The roguelite keeps 80°; it comes back when the experiment closes.
  - The view model is scaled across the view (`FpsPlayer.apply_fov`, `_fov_rig`), so the hands
    and gun cover the same part of the screen as at 80°.
  - Aiming narrows the view in the same proportion as before.
- **Props:** real-sized.
- **Darkness:** a little, locally, later (Stage F). "Don't overdo it."
- **The revolver** for now.
- **No airship.**

Andrew supplied the shovel, a supply chest (the crates), a hurricane lantern and a ruined stone
church (§20.5).

### 20.1 What was built

| File | What it is |
|---|---|
| `scripts/witzkrieg/opening/opening_layout.gd` (`OpeningLayout`) | Every number: the camera, the floor's rise, both walls' vertices `[X, Z, timber top, ground, parapet top]`, the walkway, the props, the lanterns, the cross, the sign, the background. Generated from the fitting script that projected them onto the reference. No dice. |
| `scripts/witzkrieg/opening/witzkrieg_opening.gd` (`WitzkriegOpening`) | Builds the blockout from the layout (below). |
| `scripts/witzkrieg/opening/opening_dev.gd` (`OpeningDev`) | The comparison tools (§20.3). |
| `WitzkriegGame.enter_opening()` | "Opening (development)" in the experiment's menu. The experiment's new game is unchanged. |
| `scripts/dev/render_witzkrieg_opening.gd` | Captures through the reference camera, for my checks. |

`WitzkriegOpening` builds seven layers:

- **Ground:** a 0.2 m height grid, the floor inside the trench and the ground level outside, with
  its collision.
- **Structure:** board faces, revetment, end walls, one collision box per segment.
- **Parapets.**
- **Duckboards:** slats every 0.16 m on runners.
- **Props:** volumes at real size, with simple collision.
- **Lights:** three lanterns.
- **Background:** the ridge, the ruin, the trees, stakes, the cross, the signboard.

It has 31 collision bodies, and the player walks the trench and is stopped by the props.

### 20.2 The reference camera (fitted)

| Setting | Value |
|---|---|
| Position | layout (0, 0), the eye 1.65 m above the walkway |
| Yaw | 0 (along the right wall's near run) |
| Pitch | −5.5° |
| FOV | 60° vertical, keep height (about 92° across at 16:9) |
| Captures | the window's centre 16:9, at 1920×1080 |
| Where the player wakes | (0.35, −5.0), facing along the trench |

### 20.3 The tools (in the opening, development only)

| Key | What it does |
|---|---|
| F2 | The reference camera: its fixed place, the player frozen, the view model hidden. |
| F3 | The reference overlaid on the view, with its landmark lines. `[` and `]` change the opacity. |
| F4 | Capture to `.bench/opening/`: the view, a 50 % overlay with the reference's interface and pistol masked, and a side by side. |
| F5 | Layers: all / structure / props and lights / background. |
| F6 | Geometry only: flat colours per layer. |

F8 (tuning, now with the FOV slider) and F9 (the benchmark) also work here.

### 20.4 The blockout against the reference

The images are in `reference/opening/blockout/`:

| File | What it shows |
|---|---|
| `reference_camera_blockout.jpg` | The blockout through the reference camera. |
| `side_by_side.jpg` | The blockout beside the reference. |
| `overlay50_shaded.jpg`, `overlay50_geometry.jpg` | 50 % overlays. |
| `landmarks_on_blockout.jpg` | The reference's §3.4 landmarks in red over the geometry-only blockout. |
| `plan_and_elevations.jpg` | The dimensioned plan and both wall elevations, as built. |
| `top_down.jpg` | The engine's own top-down view. |
| `player_view_60deg.jpg` | The player's own view at 60° from the reference place, with the revolver. |

**Fitting changed some of §4's first estimates:**

- **The crate stack is near the camera.** The mug (about 0.1 m tall) puts the crate tops about
  1.5 m away, not 3 m. At that distance the reference's crates are the real chest: 1.0 m wide,
  three high (1.26 m). So the left wall near the camera is at −1.4 m, not −1.75 m.
- **The trench curves right gradually from about 5 m.** It is not a sharp bend at 12–16 m. Solving
  the walkway and the wall feet back to the floor shows the walkway drifting towards the right
  wall, and the left wall's far run coming round to face the camera, where lantern 3 hangs.
- **The near left wall is a sandbag revetment** over about 1 m of timber, up to the ground (1.85 m).
  The boarding starts at the lantern post.
- **The floor rises 0.3 m** between Z 5 and 16. The slats alone asked for 0.8 m in 5 m, but the
  far props' sizes and the bend's position fit a nearly flat floor much better: the generated
  image draws its far slats too wide.
- **The cross** is a 2.4 m wooden cross on the ground about 5 m to the right and 7 m ahead, behind
  the right parapet.

**Dimensions as built** (heights above the walkway's datum at that point):

| | Value |
|---|---|
| Wall to wall | 4.1 m at the crate stack (Z 1.7), 3.6 m at the barrel (Z 5.1), 2.9–3.0 m at Z 7.1 |
| Walkway | 0.8 m wide, slats every 0.16 m; its centre 0.4 m right of the camera, curving right to the end |
| Left wall | revetment to 1.85 m over 1.0 m of timber, behind the camera to Z 2.2 (parapet 2.15–2.22); timber 1.82–1.85 with parapet 2.25–2.30 to Z 4.4; 0.54 m step in at Z 3.2–4.4; timber 1.80 → 1.70 with parapet 2.20 → 2.0 beyond |
| Right wall | timber 2.30 with parapet 2.85 behind and beside the camera; 2.21/2.38 at Z 3.6; 2.05/2.10 from Z 6.3; 2.0/2.1 round the curve |
| Lanterns | 1.57 m (on a 2.10 m post at Z 2.45), 1.20 m at Z 6.9, 1.37 m at Z 9.8 |
| Props (real size) | crates 1.0 × 0.4, three high; barrel 1.02 m; small box 0.42 m; small crate 0.30 m; two barrels near the camera on the right; shovel 1.1 m leaning |
| Length | about 8 m behind the reference camera (where the player wakes, then a collapsed end) and about 13 m ahead to the closed far end, which Stage I opens |

**How close it is** (landmarks, at the reference's 959×540):

- Within roughly 10–25 px: the barrel, the small box, all three lanterns, the crate stack's
  right edge and top, both parapets' rise and fall, the walkway's edges, the cross and the ruin.
- **Known differences:**
  - The shovel is shorter: real-sized, by choice. The reference's comes out at 1.37 m.
  - The near-left parapet sits about 15 px lower at the frame's left edge.
  - The crate stack's top is about 20 px higher than the reference's.
  - The background's trees and ridge are placeholders until Stage G.
  - The reference's perspective is inconsistent (§3.1), so no geometry matches every line.

### 20.5 The supplied models, round two (3 Dec)

| Model | Triangles | Bounds (units) | Real size | Use |
|---|---|---|---|---|
| `old_shovel` | 19.3k | 0.24 × 1.0 × 0.08 | ~1.1 m, D-grip | **the reference's shovel** |
| `wooden_treasure_chest` | 17.8k | 1.0 × 0.40 × 0.42 | 1.0 × 0.4 × 0.42 m: a supply crate with battens and rope handles | **the crate stack (×3)**, the small box |
| `vintage_lantern` | 19.7k | 0.54 × 1.0 × 0.42 | ~0.35 m hurricane lantern | **all three lanterns** (its globe needs a glass/emission treatment) |
| `ruined_stone_church` | 54.3k | 0.43 × 0.61 × 1.0 | ~32 m long ruin | **the background ruin** (decimate; seen only far off) |

All have 3 × 2K textures and one material. They will be imported in Stages D and E.

### 20.6 Checks

- **`test_witzkrieg_m1`** (0 failed) now also checks:
  - the experiment's field of view (60°, the view model scaled 0.688 across) and the roguelite's
    80° restored on leaving;
  - the menu entry;
  - the opening built from its layout, with the player standing where he wakes and no maze;
  - the reference camera's place and FOV, and F2 giving the player back;
  - that two builds of the opening are identical.
- **`test_rifle`:** 0 failed (aiming still narrows to 58° at the roguelite's 80°).

### 20.7 Next, after approval

- **Stage D:** the structure, from the approved real timber, sandbags and duckboards, to these
  profiles.
- **Stage E:** the dressing, with the supplied models.

The blockout's numbers stay the reference; real assets fit to them, not the other way round.

## 21. Stages D–G: as built (3 Dec 2026)

![The opening against the reference](reference/opening/stages_dg/opening_vs_reference.jpg)

*Left: the reference. Right: the opening from the reference camera. The player's own view, with
the revolver, is in `reference/opening/stages_dg/player_view_vs_reference.jpg`.*

### 21.1 Stage D: the structure

Built from the approved real assets to the blockout's measured profiles (§20.4). The blockout
stays in the scene, hidden (F5 shows it), and its collision volumes are the ones the player
walks on.

- **Revetment:** `timber_wall_intact`, its boards' face on the measured wall line, cut at the
  posts in the mesh (`WitzkriegKit.clipped`). Where the ground stands above the boarding, the
  wall becomes sandbags instead.
- **Parapets:** `sandbag_course` (0.64 scale, about 0.42 m a course), stacked so the top lands
  on the measured parapet height. Bag walls close both ends.
- **Duckboards:** planks laid along the measured walk, seeded jitter, a few slats missing,
  mud on them.
- **Wire:** coils and pickets behind both parapets.
- **Ground:** the mud terrain with a slight hollow under the walk and the three puddle hollows.
  All materials wet.

### 21.2 Stage E: the dressing (real sizes, A19)

| Reference | Built from |
|---|---|
| The crate stack | 3 × your `supply_crate` (1.0 × 0.4 × 0.42 m), slightly out of true |
| The canvas over it | a cloth simulation settled over the crates (`source/cloth_sim.py`), folds added (`source/drape_folds.py`); static, no cloth physics |
| The mug | grey enamel mug on the top crate |
| The barrels, small box, small crate | `barrel`, `supply_crate` (turned), `ammo_crate` |
| The shovel | your `old_shovel` at 1.1 m, leaning on the right wall |
| The torn canvas on the right | a hanging sheet on three nails (`canvas_hanging.obj`) |
| The three lanterns | your `vintage_lantern` at 0.36 m on iron hooks; a glowing-globe shader (`witzkrieg_lantern.gdshader`) |
| The ruin | your `ruined_stone_church`, about 32 m long, decimated to 9k triangles |

The supplied models are decimated (`source/decimate_glb.py`); the originals are kept in
`art/witzkrieg/env/source/`, which Godot ignores.

### 21.3 Stage F: materials, light and air

- **Puddles:** still brown water in the three hollows, glossy, catching the sky.
- **Lanterns:** warm (1.0, 0.6, 0.28), with a halo in the damp air. Only the nearest casts
  shadows (unchanged from the performance work).
- **Darkness low in the trench (A19, "don't overdo it"):** the floor sees a little less sky
  (0.78 of the open ground's). No global darkening.
- **Haze:** held back to 7–55 m, so the near trench stays crisp and the ridge goes pale.
- **Sky:** the experiment's own sky with heavier cloud and its bright break low behind the
  ruin. Not darker overall.
- **Rain:** the experiment's rain, drips and rain sounds now run without a maze
  (`WitzkriegAtmosphere.setup_authored`): drips from the walls' top edges, rain on the nearest
  boards and on the puddles.
- **Ground mist:** the experiment's mist shader, settled in the trench.
- **Sound:** `OpeningAmbience`. Wind, a low rumble and the war somewhere else: distant guns
  (with the odd dim flash on the horizon), machine guns and rifles, on the far bus. Seeded,
  quiet, and no shells land anywhere near.

### 21.4 Stage G: the background

- The fire beside the ruin, with its smoke column carried off to the right and a warm glow.
- Shattered trees on the rise, near black against the haze.
- The cross and the signpost stay simple shapes (seen as silhouettes only).
- No airship (A19).

### 21.5 Against the reference (Stage H: for your review)

**Matches:** the layout and all landmarks (§20.4, unchanged), the lantern rhythm down the left
wall, the puddle left of the walk, the shovel and hanging canvas on the right, the ruin with
the fire and smoke at its right, the trees and cross on the skyline, the rain.

**Differences that remain:**

- **Overall mood:** the reference is moodier, with a darker, more dramatic sky and stronger
  contrast. Ours is paler and softer. This was held back on purpose (A19: "we've gone dark
  enough"). It can go further on your word: darker cloud, less haze, or both.
- **The drape** reads as a draped sheet with folds; the reference's is more crumpled and
  bunched.
- **The fire** is smaller and dimmer than the reference's bright blaze.
- **The barbed wire** along the left parapet is thinner and less prominent than the
  reference's tall coils.
- **The duckboards** are evenly made; the reference's are broken, sunk and water-logged
  between the slats.
- **The props' scale** is real (A19), so the shovel and crates read smaller than the
  reference's.

### 21.6 Checks

- **`test_witzkrieg_m1`:** 0 failed (headless). It now also checks:
  - the real models are in place, three lanterns are lit, and the blockout is hidden;
  - the rain, drips, rain sounds, ground mist and far war run without a maze.
- **Performance:** not yet measured on the Mac. The opening adds 3 omni lights (one
  shadowed), two particle effects in the background, the rain and a fog volume. Press F9 in
  the opening to run the benchmark.

### 21.7 Next

- **Stage H (now): your visual review.** Play "Opening (development)" from the experiment's
  menu (F2: the reference camera; F3: the overlay; F9: the benchmark).
- **Stage I, after approval:** gameplay and the new-game start.

## 22. Andrew's review, round one (3 Dec 2026)

![The opening against the reference, after the review](reference/opening/review1/opening_vs_reference.jpg)

| Andrew asked | Done |
|---|---|
| Remove the rain and drip noise | The opening plays no rain sounds at all (no hiss, no patter on the boards, no drops on the water). The rain and drips are still seen. Wind, rumble and the distant guns stay. |
| No sandbag towers; continuous like the reference; at most 3 bags high | The parapet is now single bags (`sandbag_burlap`, 0.72 × 0.17 × 0.34 m filled) laid in continuous, staggered courses along every wall top: 2 or 3 high, never more, each bag askew, the courses stepping back, the front course overhanging the boards a little. The near-left wall of bags and the bag walls at the ends are gone: boarding everywhere, bags only on top. |
| Walls a tad sloped and imperfect | The revetment leans back about 7° (`LEAN`), each bay a little out of true (lean ±2°, a twist and a sag). Leaning posts cover the bends. The props against the walls follow the lean: the hanging canvas lies back with it; the shovel and the lantern hooks reach the face. |
| The mud behind the walls too flush | Thrown-up spoil behind the parapets: mounds, clods and a berm against the back of the bags; level just behind the face, fading toward the plain. |
| Barbed wire not obvious enough | A belt behind each parapet: tall crooked pickets (1.35–1.85 m), an open concertina coil and three sagging strands between pickets, all barbed, the wire drawn about 9 mm thick so it reads against the sky. |
| Colour washed out; make it like the reference | Measured against the reference in regions (sky, walls, floor, ridge) and overall: see the table below. The haze and the grey-green air were lifting the blacks; the opening now has its own grade (`WitzkriegOpening.LOOK`): neutral air, a third of the air density, haze only past 12 m, less ambient, more contrast, less saturation. |
| Puddles not reflective enough, wrong colour | New puddle shader (`witzkrieg_opening_puddle.gdshader`): opaque (so screen-space reflections take it), a mirror of the sky and posts tinted silt-brown, ragged edge, rain rings. |
| Mud too smooth | The floor has clods and ruts a few centimetres high and mud slumped against the wall feet (level under the walk, in the puddles and under the props); the scan's relief is deeper and harder in the light. The ground grid is finer (0.15 m). |
| More defined clouds | The sky shader has two new controls, used only by the opening: crisper cloud edges and more contrast between the masses and the gaps. |
| Less haze | Haze from 12 m to 110 m at most 60 %, the volumetric air at 0.012 (was 0.03), the ground mist halved. |

**Tone against the reference** (959 × 540, the "Edit", share and pistol corners masked; L is luma):

| | Reference | Before (§21) | Now |
|---|---|---|---|
| Overall L mean | 0.279 | 0.391 | 0.29 |
| Shadows / median / highlights (5th, 50th, 95th %ile) | 0.05 / 0.20 / 0.69 | 0.18 / 0.31 / 0.72 | 0.05 / 0.18 / 0.70 |
| Overall saturation | 0.13 | 0.12 (grey-green) | 0.15 |
| Overall colour (r, g, b) | 0.28, 0.28, 0.28 | 0.39, 0.39, 0.37 | 0.29, 0.29, 0.28 |
| Left wall L | 0.19 | 0.30 | 0.18 |
| Right wall L | 0.12 | 0.25 | 0.12 |
| Floor L | 0.14–0.15 | 0.23–0.26 | 0.10–0.13 |
| Ridge L | 0.20 | 0.35 | 0.21 |
| Sky L (cloud contrast, std) | 0.56 (0.15) | 0.66 (0.09) | 0.61 (0.12) |

Still different: the sky is a little brighter and less dramatic than the reference's; the crate canvas is
smoother; the props are real-sized; the near-left is boarding with bags on top, not the
reference's wall of bags (Andrew's three-bag limit). Seen side-on (not from the reference
place), one bend of the left wall still shows a narrow strip of earth between two bays.

**Checks:** `test_witzkrieg_m1` 0 failed (headless); it now checks that the opening plays no
rain or drip sounds. Extra viewpoints are rendered with `render_witzkrieg_opening.tscn -- views`
(images in `reference/opening/review1/`).

## 23. Review round two: the lanterns and the puddles (3 Dec 2026)

Andrew: the lanterns were too glowy against the reference, and the puddles did not look or
reflect like real water. Approved plan (first batch): a flame behind clear glass and a warmer,
tighter light; real-water puddles and a reflection probe.

![Lantern and puddle against the reference](reference/opening/review2/lantern_and_puddle_vs_reference.jpg)

**The lanterns**

- **Found:** the globe was meant to glow over the glass only, but its mask read the texture
  linearly (the glass texels fell under the threshold), so the whole lantern glowed faintly and
  evenly, a pale bulb with a big halo in the air and the frame blazing from its own light.
- **Now** (`witzkrieg_lantern.gdshader`): a small yellow flame at the wick, seen through the
  glass (the view ray's closest pass to it, so it is a flame from any side, the guard's wires
  dark across it); the glass lit amber around it, fading toward its edges; the clear, sooted
  glass otherwise showing reflections. Never smaller than about a pixel and a half, so the far
  lanterns are points of warm light. A slight flicker, in the shader and the light together.
- **The light:** deep orange (1.0, 0.42, 0.14: deep enough to stay warm through the
  opening's desaturating grade), at the flame, falling off faster (range 3.2 m, attenuation
  1.6) so it pools on the boards near it; a trace of halo (0.3, was 1.6). The lantern's own
  mesh is outside its light's mask (layer 3), so its frame no longer blazes. Lantern 1 is
  dimmer than the others (0.85 against 1.2): it hangs a hand's breadth from its post, which
  otherwise washed out pale.

**The puddles**

- **Found:** the water was a metallic tan, so it tinted everything it reflected brown and read
  as brown plastic; it reflected only the blurred sky.
- **Now** (`witzkrieg_opening_puddle.gdshader`): real water: dielectric, mirror-smooth, murky
  brown underneath (it shows where the reflection is dark), reflecting most when looked across;
  ripples almost gone so the reflection stays sharp; small rain rings.
- **A reflection probe** (`TrenchReflections`) over the stretch with the puddles: the trench
  captured once from just above the floor and box-projected, so the water, wet boards and mud
  mirror the posts, walls, lanterns and sky even off screen. The rain is kept out of it (its
  particles are on layer 2). It gives reflections only: its ambient (captured low, dark) put
  out the ambient light on everything in its box (the crate canvas went black), so it is off.
- What the near puddle mirrors is what stands beyond it along the reflected ray: here mostly
  the far left wall and the parapet's edge, with sky above it.

**Checks:** `test_witzkrieg_m1` 0 failed (headless). The tone stays matched (mean 0.284 against
the reference's 0.279; 5th/50th/95th 0.03/0.18/0.71 against 0.05/0.20/0.69).

**Still to do (the second batch):** the puddles' edges (a dark wet ring, clods breaking the
waterline, thin water in the ruts and between slats).

## 24. Review round three: light, drips, reflections, puddle edges (3–4 Dec 2026)

Andrew: still slightly too much light on the surfaces round the lanterns; the drips look cheap
and cartoony; the puddles need the reference's partial sky reflection (the parapet or a solid
structure in it, the sky beyond brighter); the puddle edges are too clean.

![Lantern and puddle against the reference](reference/opening/review3/lantern_and_puddle_vs_reference.jpg)

- **Lantern light:** about a quarter less (0.62 / 0.88, was 0.85 / 1.2), reach 3.0 m. Lantern
  1's own post sat a hand from the flame and took a blown-out hot spot; it is now outside the
  lanterns' light mask, like the lanterns themselves (layer 3).
- **Drips:** a third as many, much finer (4.5 × 40 mm, were 12 × 70), shaded water catching the
  light at 30 % opacity instead of bright unshaded streaks. The rain itself is unchanged.
- **Partial sky reflection:** traced through the layout first (`refl` check): from the reference
  place the near puddle's far-left part mirrors the left wall and its parapet, its right part
  the sky over it, as in the reference; so the geometry was right and the water simply
  reflected too little (real water at this angle mirrors ~10 %). The puddle now drives its
  mirror directly: 72 % looking across it, 40 % looking down into it, the reflection tinted
  warm by the silt, murky brown silt where it mirrors only shadow. The parapet and wall are
  dark in it (screen-space reflections), the sky beyond is bright (the probe).
- **Edges:**
  - the mud round each puddle carries a ragged wet field (the mud shader's water input, UV2.y):
    shallow water in patches at the rim, then a dark, soaked, glossy margin out to ~1.4 radii;
    the shallow water there is muddy brown rather than black;
  - clods break the waterline in a band inside the rim;
  - the water's outline is more irregular;
  - water lies in the walk's hollow under the duckboards near the puddles, in patches, glinting
    between the slats.

**Checks:** `test_witzkrieg_m1` 0 failed (headless). Tone: mean 0.295 (reference 0.279),
5th/50th/95th 0.04/0.18/0.74 (reference 0.05/0.20/0.69).

**Still different:** the bright part of the near puddle is an even, pale sky (the probe sees
haze there), without the reference's cloud and post silhouettes in it; the line between the
dark and bright parts is smooth. The exact fix would be a planar reflection (a second, mirrored
camera at reduced resolution for the water), at a frame-time cost to measure on the Mac.

## 25. The puddles' planar reflection (4 Dec 2026)

Andrew approved trying the exact fix from §24: a mirrored camera for the water.

![The puddles' planar reflection against the reference](reference/opening/review4/puddle_reflection_vs_reference.jpg)

- **How:** a second camera (`MirrorCamera` in the `PuddleReflection` SubViewport) follows the
  player's camera mirrored in the water's plane (the near puddle's surface;
  `WitzkriegOpening.mirror_transform`) and renders the trench at 40 % of the screen's size.
  The puddles and the water under the duckboards sample that image where they stand on screen
  (flipped left to right, bent a little by the rain rings), at about two thirds of its
  brightness, tinted warm by the silt; murky brown silt shows under it.
- **What it shows:** the leaning left wall and its parapet dark in the water, the sky beyond
  them pale, pickets and wire in it, the slats' undersides in the water under the duckboards.
- **Kept cheap:** it renders only while a puddle (or the walk's water) is in view and within
  25 m; its own air has no volumetric fog, screen-space effects, glow or omni shadows; it
  leaves out the water itself (layer 5), the rain, drips and the view model (layer 2). When
  it is on, the puddles skip the probe and screen-space reflections (no double reflection).
- **Cost (measured 4 Dec, the M2, 2080×1055 at 75 % FSR 1, from the waking place):** the
  opening's baseline is 35.3 ms (28 fps); with the mirror off 31.3 ms (32 fps), so the
  mirror costs **3.9 ms** (and 139 draw calls: 344 against 205). Even without it the opening
  is ~3 ms over the trench section's budget (28.2 ms, 35 fps, PERFORMANCE.md). Its other
  large items: every material flat +9.0 ms, timber/duckboard materials flat +3.5, SSIL +2.5,
  SSR +2.4, sun shadows +2.4 (79 draws), SSAO +1.9. (A step that changes nothing in the
  opening, "section dressing hidden", reads +1.0: the noise is about ±1 ms.)
- **Made cheaper (4 Dec, after those numbers):** the mirror at a quarter of the screen's size
  (was 40 %) and drawing nothing past 45 m (the ridge, ruin, trees and smoke; the sky still
  shows); the opening's screen-space reflections off (the puddles carry their own mirror;
  they were a sheen on the wet surfaces for 2.4 ms; the probe keeps the boards and mud
  glossy). The ground stays in the mirror though it is never seen from below: on its own
  layer it would lose the blood and impact decals, which project onto layer 1 only. To be
  measured again with F9.
- **The second run (4 Dec, 01:48) could not be read for the mirror:** from its 15th step on,
  the frame times climb to 39–48 ms (even "every material flat" read 3 ms *slower* than the
  baseline): the fanless Air had warmed through two runs in a row and slowed. Its first steps
  hold: the baseline was 33.6 ms (30 fps) against 35.3, in a larger window (2244×1195 against
  2080×1055, 22 % more pixels), and SSR off now changes nothing (it is off). The mirror's new
  cost needs a cool, quick run: **Shift+F9** now runs only a baseline, the mirror off, the
  baseline again, the mirror off again and a third baseline (about 23 s; the baselines show
  any drift).
- **The third run (4 Dec, 08:26, cool; 2244×1273):** baseline 36.4 ms (27 fps); the mirror
  (now a quarter-size, to 45 m) 3.1 ms; SSIL 3.1; timber/duckboard materials 3.1; sun shadows
  2.1; every material flat 8.5; all off 18.0. The trench section's budget, measured at a like
  size (2282×1189), is 28.2 ms: the opening was ~8 ms over. Most of the mirror's cost is the
  second draw of the scene and its own sun-shadow pass, not its pixels.
- **Then (Andrew: yes):** the mirror renders every other frame (each image serves two frames;
  a frame behind when the view moves, hard to see in a puddle), and the opening has no
  screen-space indirect light (SSIL, kept off through GraphicsSettings with `no_ssil`). Off,
  it mostly took the lanterns' warm bounce onto the boards: compare
  `reference/opening/review4/lanterns_before_after_ssil.jpg` (reference, with, without).
  Expected ~31–32 ms; to be measured. Next candidate, Andrew to decide: lighter timber and
  duckboard shaders in the opening (up to 3.1 ms).
- **Measuring:** the F9 benchmark has a step, "opening: puddle mirror off",
  which gives it on the Mac (run it in the opening, looking at the puddles). (F9 did nothing in
  the opening at first: it waited for the region's environment, which the opening never makes;
  fixed in 88635da, and the test now runs the bench there.)
- **Checks:** `test_witzkrieg_m1` 0 failed (headless), with a new check that the mirror
  renders while the puddles are in view, from the camera mirrored in the water.
- **Limits:** one plane for all the water (the farther puddles sit up to ~2 cm higher: not
  visible); anything below the water's plane is not clipped from the mirror (only the ground's
  underside, which is culled).

## 26. The walls' trial: Tripo panels or single planks (4 Dec 2026)

Andrew asked whether the Drowned Trenches' boarded walls (built in code, the Poly Haven
rough_wood scan) would be better than the Tripo panel. Both are now built in the opening; the
Tripo panels stay the default until he decides.

![Reference, Tripo panels, single planks](reference/opening/walls_trial/walls_tripo_vs_planks.jpg)

*Left to right: the reference, the Tripo panels, the single planks. Rows: the reference camera,
the left wall by lantern 1, the right wall.*

- **The planks** (`WitzkriegOpening._plank_walls`): the trenches' way remade for the reference.
  Long horizontal planks 19–26 cm high between rough posts every 1.5–2 m, the rough_wood scan
  at its true scale on the trenches' shared `pbr_object` shader. Each plank a little warped and
  twisted, set in or out, the odd one split short or sagging; the courses differ bay to bay;
  leaning back with the wall (`LEAN`). Darker, browner and wetter than the trenches had them
  (`board`/`timber` with wet 0.85, darken 0.5/0.45, a warm tint).
- **Switching:** F7 in the opening (OpeningDev) swaps them; `WitzkriegOpening.wall_style`
  ("tripo" or "planks"). Both sets are built (`Structure/Tripo`, `Structure/Planks`); the
  hidden one is not drawn. The sandbags, joint posts, props and collision are shared.
- **Cost:** the F9 bench has a step "opening: the other walls (F7)", to be measured on the Mac.
- **First look (Claude's):** from the reference camera, the planks give the reference's
  structure (long boards between posts, especially on the right wall). Close to, they read
  flatter and more even than the reference's wet, dark, characterful boards; through the
  opening's desaturating grade the scan comes out grey rather than brown. The Tripo panel has
  more character close up, but it is a repeated, softer, redder panel. Neither is right yet.
- **Checks:** `test_witzkrieg_m1` 0 failed (headless), checking both sets are built and F7
  swaps them. Renders: `render_witzkrieg_opening.tscn -- walls` (`planks_only` for the planks).

### 26.1 The planks, round two: weathered and imperfect (4 Dec)

Andrew, having switched with F7: he prefers the planks' grain and colour, but they lacked
variety and ruggedness: "fresh off the mill", the walls too perfect. Wanted: random horizontal
gaps, damage, rougher edges, more character. The F9 run that morning: the planks are 2.5 ms
cheaper than the Tripo panels (27.7 against 30.2 ms), the mirror now 1.4 ms.

![The planks before and after, against the reference](reference/opening/walls_trial/planks_v1_vs_v2.jpg)

- **Shapes:** each plank is one of 12 seeded rough meshes (`_rough_plank`): top and bottom
  edges uneven and chewed, corners knocked off, some ends split ragged, the odd bite out of an
  edge, bowed and of uneven thickness. Posts are 6 rough baulks (`_rough_post`): worn corners,
  bent a little, tops broken at an angle or split.
- **Imperfect walls:** dark gaps where boards have shrunk apart (12 %), the odd board gone
  (3.5 %), boards broken off short (10 %), hanging off their nails at an angle (5 %), sagging
  (6 %), set in and out by up to 3 cm, tilted; repair battens nailed across a few boards in
  about one bay in five; posts leaning and twisting more, of varied height. The earth shows
  through the gaps (a dark brown_mud_wall backing behind each bay).
- **Weathering per plank** (`pbr_object`'s new `instance_tint`, off by default so the Drowned
  Front is unchanged): most a little lighter or darker, about one in seven bleached dry and
  silvered, one in eight soaked dark, the low ones rotting black with mud; more grime.
- **Checks:** `test_witzkrieg_m1` 0 failed (headless). 281 planks, 11 gaps in this build.

### 26.2 The planks, round three: no gloss, caked mud, wider gaps (4 Dec)

Andrew: a weird slimy gloss over the planks; the reference shows textured mud on them and
wider horizontal gaps in places.

![The planks before and after, against the reference](reference/opening/walls_trial/planks_v2_vs_v3.jpg)

- **The gloss:** the planks were made "wetter" (wet 0.85, never rougher than 0.3) to darken the
  scan, which glazed them. Now wet 0.6, never smoother than 0.58 (posts 0.6), roughness ×1.15,
  wet edges 0.4: wet-dark, matte (`planks_v3_gloss_closeup.jpg`: before, after).
- **Caked mud with its own texture** (`pbr_object`'s new `mud_amount`, off by default): the
  floor's brown_mud_03 scan and its normal map, world triplanar, in patches; thickest low down
  (within 1.1 m of the floor) and along the boards' edges; matte. Planks 0.55, posts 0.65.
- **Wider gaps:** 7 % of the joints open 6–12 cm, 13 % 1.5–5 cm; the odd board gone 5 %
  (was 3.5 %).
- **Checks:** `test_witzkrieg_m1` 0 failed (headless).

### 26.3 Both walls: the reference's colour; the planks' lines from afar (4 Dec)

Andrew: the boards melt into one from a distance; perhaps the Tripo walls looked better; "as
close to the reference as possible in colour, shape and variety". Agreed plan: regrade both
walls, give the planks the edges they lacked, then compare them again (F7).

![Reference, Tripo and planks, before and after](reference/opening/walls_trial/walls_v4_colour_edges.jpg)

- **Measured first** (right wall, reference camera; `band` = mean step between row means,
  the boards' horizontal rhythm): the reference's walls are near-neutral grey (saturation 0.03
  on the right wall, 0 down the left), ours red-brown and darker; the planks had the weakest
  rhythm (0.0018 against the reference's 0.0025 and Tripo's 0.0031). Flat boxes, their corners
  smoothed by the normals, averaged into one sheet.
- **Colour, both walls:** the Tripo panels' timber gets an opening-only registered copy,
  `WitzkriegMaterials.timber_graded(model, "opening", WALL_GRADE)` (saturation 0.3, darken
  1.55; new `saturation` uniform in `witzkrieg_wet_timber`, default 1, the rest of the game
  unchanged). Planks: tint (0.95, 0.92, 0.88), saturation 0.3, darken 0.84, wet 0.45; posts
  darken 0.72, wet 0.5.
- **The planks' edges:** each board a rounded section (about 1.5 cm at a board's size, smooth
  round the section, flat ends; built with SurfaceTool), so its top edge catches the sky and
  its bottom turns under into shadow; every board tipped up 0.04–0.1 rad so its foot stands
  proud of the board below; edge waviness a little less.
- **Variety:** board-to-board brightness 0.72–1.22 (was 0.82–1.12); most boards silvered a
  little (bleach 0.2–0.5), 20 % bleached dry, 12 % soaked dark.

| Right wall | Reference | Tripo before | Tripo now | Planks before | Planks now |
|---|---|---|---|---|---|
| Saturation | 0.03 | 0.07 | 0.04 | 0.06 | 0.03 |
| Luma | 0.181 | 0.143 | 0.157 | 0.125 | 0.158 |
| Board rhythm (band) | 0.0025 | 0.0031 | 0.0039 | 0.0018 | 0.0033 |

Whole frame: mean luma 0.278 (planks) / 0.30 (Tripo) against the reference's 0.279.
Close-ups: `walls_v4_closeups.jpg`.

- **Still different:** the walls stay a little darker than the reference's (luma 0.158 against
  0.181; further gain from the albedo is small through the grade). The far left wall reads warm
  from the lanterns. Outside the walls, the sandbags and the leaning boards by the near left
  are still red-brown where the reference's are grey-brown.
- **Checks:** `test_witzkrieg_m1` 0 failed (headless).
### 26.4 The planks: shading fixed, streaks, mud and clods; the lanterns faint (4 Dec)

Andrew: much better, still lacking the wow factor. More weathering streaks on the planks, more
mud lumps and dirt (he saw little); the lanterns' warm glow on the boards "way more subtle"
(almost tempted to remove the flames).

![Before and after: right wall, by lantern 1, lanterns faint and out](reference/opening/walls_trial/planks_v5_streaks_mud_lanterns.jpg)

- **A bug found on the way:** `pbr_object` built its world rotation from `MODEL_MATRIX` in
  `fragment()`, which for a MultiMesh is the MultiMeshInstance's own transform, without the
  instance's. Every batched plank was lit, and its world-mapped mud laid, as if unrotated: the
  wall boards were shaded with the wrong normals (the normal debug view confirmed it) and the
  caked mud smeared sideways across them. New uniform `vertex_basis` takes the rotation from
  `vertex()`; on for the opening's planks, posts, earth and clods. **Off by default: the Drowned
  Front's batched revetments have the same fault**, left as they were (Andrew's call).
- **Streaks** (`streaks`, off by default): columns a few centimetres wide along the wall, each
  with its own chance, start and run, soft-sided, fading as they run down, broken up by grit;
  mostly dark, the odd pale bleached one. Planks 1.0, posts 0.8.
- **Mud and dirt:** the caked mud now in the walls' own scan (`brown_mud_wall`; the floor's
  scan carried footprints that read as contour lines on the boards), amount 0.85 / 0.9, up to
  1.6 m, tone 0.68 (new `mud_tone`, default 0.62 as before); smeared dirt 0.5 (was 0.3).
- **Clods:** 12–20 per bay (~500), lumpy flattened blobs stuck to the boards, wet and darker
  than the dried crust, 6–20 cm, thickest at the foot, the odd one sliding down.
- **Lanterns:** light (1.0, 0.62, 0.36) at 0.24 / 0.34 (was deep orange at 0.62 / 0.88), range
  2.4 m (3.0), attenuation 1.8, a third of the halo in the air. **F10** (development mode) puts
  them out, flames and light, and lights them again; render option `unlit`.
- **Measured** (lantern 1's area, reference camera; warmth = mean red minus blue): reference
  0.088, before 0.043, now 0.027, out 0.012. The reference is warmer there than ours now; the
  subtler light is Andrew's call.
- **Checks:** `test_witzkrieg_m1` 0 failed (headless), with a new check (clods; lanterns faint,
  F10 out and back).

## 27. Review round five: the sky, the distance, the wet (4 Dec 2026)

Andrew asked what next against the reference; agreed: the sky, the distance and the wet glints
first (then a dressing round: bags, debris, near-left boards, drape).

![Reference, before, now](reference/opening/review5/sky_distance_wet.jpg)

- **Sky:** measured flat (std 0.088 against the reference's 0.132) though its colours were
  already dark; the cause was the noise: five octaves vary little, so low in the sky (all the
  reference camera sees) the cloud masses ran together into one grey. New sky uniforms, defaults
  as before: `cloud_gain` (the noise's contrast before the masses are cut), `cover`, `mass_dark`.
  Opening: gain 2.2, cover 0.05, mass_dark 0.68, crisp 0.6, zenith (0.14, 0.15, 0.16), horizon
  (0.45, 0.46, 0.47), cloud_light 0.8, cloud_dark 0.07, contrast 1.65, glow 0.3; the volumetric
  air over the sky 0.3 (`sky_haze`). A pure-Python simulation of the shader set the values
  (renders take 15 minutes).
- **Distance:** the background grid 6 m where seen (was 30); `_ground_scars`: humps, shell
  holes, a torn crest, three zig-zag trench lines (`FAR_TRENCHES`) cut 1.4 m deep, faded in from
  the near ground, left alone round the ruin; ~180 pickets along their lips; 110 more shattered
  trees, thick toward the crest (MultiMeshes `FarPickets`, `FarTrees`, `FarLimbs`); the ground
  in the wall mud scan, world triplanar, instead of flat grey.
- **Wet:** duckboards an opening-only copy (`WitzkriegMaterials.duckboard_graded`): water film
  coverage 0.9, clearcoat 1.0, film roughness 0.05, pooling 1.0, no dry patches, lighter wood
  (0.74, 0.67, 0.6). `_occlusion()`: the slats take 40 % of the depth darkening, the trench floor
  60 %; set after the build and again in `atmosphere()` (apply_depth resets it).

| Region (luma) | Reference | Before | Now |
|---|---|---|---|
| Sky mean / std / 95th | 0.619 / 0.132 / 0.85 | 0.708 / 0.088 / 0.77 | 0.680 / 0.103 / 0.80 |
| Far hill mean | 0.250 | 0.252 | 0.253 |
| Duckboards far mean / 95th | 0.280 / 0.46 | 0.259 / 0.46 | 0.279 / 0.50 |
| Duckboards near mean / 95th | 0.205 / 0.44 | 0.168 / 0.33 | 0.209 / 0.39 |
| Floor near / mid | 0.140 / 0.150 | 0.110 / 0.131 | 0.117 / 0.139 |
| Whole frame | 0.279 | 0.296 | 0.282 |

- **Still different:** the sky is still about 10 % brighter and its masses patchier than the
  reference's rolling banks; the distance has no long trench running away into the haze and its
  trees are thinner and fewer than the reference's crest; the smoke column is blocky.
- **Checks:** `test_witzkrieg_m1` 0 failed (headless).

### 27.1 The dressing round (4 Dec)

![Reference, before, now](reference/opening/review5/dressing.jpg)

- **Bags:** the parapet's `sandbag_burlap` material was never wetted in the opening (only
  `sandbag_course` was): dry, pinkish beige. Now an opening-only copy (`_bag_mat`): tint
  (0.84, 0.78, 0.7), saturation 0.55, darken 0.62, normal ×1.8, mud stain 0.8, streaks 0.5,
  sheen 0.65, soaked.
- **Floor litter** (`_debris`): ~2,200 dead leaves (a generated pointed leaf with a midrib,
  alpha-scissored, matte; at roughness 0.38 they mirrored the sky as white flecks), thickest at
  the wall feet, none on the walk or in the puddles; 34 broken bits of plank sunk in the mud.
  `dressing_floor.jpg`: before and after.
- **Posts:** joint posts, the stump post and lantern 1's post now rough baulks in the planks'
  post material (`_roughen`); the stretched boxes read as flat slabs near the camera.
- **Cloth:** the drape and hanging canvas mottled (a seamless `NoiseTexture2D` multiplied over
  the hessian), darker.
- **Measured:** whole frame 0.282 (reference 0.279); floor near 0.124 / mid 0.142 (reference
  0.140 / 0.150).
- **Later, as the trench grows (Andrew, 4 Dec):** the trench should meet a **T-junction off in
  the haze**, as the reference's does, where the curve starts in the game. Finish this area
  first; the lessons apply as we expand.
- **Checks:** `test_witzkrieg_m1` 0 failed (headless).

## 28. Review round six: puddles, lantern paths, sky, church, smoke (4 Dec 2026)

Andrew: the puddle sits in an obvious hollow; a few more around the trench near the
duckboards; the sky's reflection duller; the reference's wet duckboards carry a path of lantern
light; the clouds slightly darker; the church's smoke blocky and the church floating.

![Reference, before, now](reference/opening/review6/puddles_glints_sky_church.jpg)

- **Puddles** (`puddle_closeup.jpg`): the hollow 3 cm (was 5), the water at floor −8 mm (was
  −22), the rim clods 2.8 cm (were 7.5; they read as a bank round a hole), the dark wet margin
  out to 1.15 radii (was 1.4). `MORE_PUDDLES`: four more beside and under the walk (seven in all; the one at Z 5.9 moved clear of the right wall after the renders, so it is not in them), each kept
  only clear of the walls and props, all where the floor is flat (they share the planar
  mirror's plane); `_puds` replaces `L.PUDDLES` in every use. Reflection gain 0.38 (was 0.6),
  reflectance neutral (0.56, 0.55, 0.53): the reference's reflected sky reads a cool mid grey
  (~0.46; ours was ~0.59 and warm).
- **Lantern paths:** a second light at each flame (`LanternGlint`, `glints`): energy 0.06,
  specular 14, range 6 m, cull mask layer 6 (`GLINT`), which the duckboards and the floor's mud
  carry. Almost no diffuse light, so the boards stay unwarmed; the duckboards' water film
  (roughness 0.11) draws it into a path toward the eye. Flickers with its lantern; F10 too.
- **Sky:** zenith (0.12, 0.13, 0.14), horizon (0.36, 0.37, 0.38), cover 0.08, mass_dark 0.76,
  glow 0.16, the air over it 0.1. The sky is the trench's light: darkening it dropped the frame
  to 0.24, so the ambient went from 0.55 to 0.74. Sky 0.537 (reference 0.562); frame 0.270
  (0.279).
- **Church** (`church_smoke.jpg`): placed on `_bg_h` at its middle, sunk 1.2 m, the ground
  levelled round it (blending out 18–34 m); `_bg_h` split into `_crest`, `_bg_base` and the
  scars. It had stood at RUIN's 35 m, about 6 m above the ground.
- **Smoke:** 320 puffs (was 90), 20 m quads, slower (0.9–1.4 m/s), drifting gently right,
  alpha 0.6 low to 0.24 high: a soft plume instead of a chain of separate blobs.
- **Still different:** the sky is flatter than the reference's (std 0.09 against 0.15) and the
  frame's contrast lower (0.18 against 0.21) since the ambient went up; the far fire is faint.
- **Checks:** `test_witzkrieg_m1` 0 failed (headless).

### 28.1 F9 after rounds three to six (Andrew, 4 Dec 21:14)

`.bench/witzkrieg_2026-12-04_21-14-31.txt` (M2, 2126×1175, 75 % FSR1), against 10:07 that morning
(2254×1153):

- **Baseline 30.9 ms (32 fps)**, was 30.2: everything added since (leaves, plank debris, seven
  puddles, the glint lights, the far ground and trees, the denser smoke) costs well under 1 ms;
  the window was ~4 % smaller, and the steps' noise is about ±0.5 ms (SSIL and SSR, already off in
  the opening, read −0.5 / −0.4). Draws 343 (were 292).
- **The other walls (F7): +1.5 ms dearer** (403 draws), where at 10:07 they were 2.5 ms cheaper.
  The draw counts say the baseline ran on the Tripo walls (the planks carry the clods' extra
  batches), so the planks have gained about 4 ms since the morning: their caked mud (two textures
  sampled three ways), the streaks and the clods, all added after that bench.
- Unchanged: SSAO +3.0 ms, sun shadows +1.9, the puddle mirror +1.6, every material flat +8.5.
- If the planks are kept: the mud can be skipped where none lies (a branch on its mask: most of
  each wall above a metre) and sampled from the wall's one facing plane rather than three;
  expected to win back most of the 4 ms. Not done yet.

### 26.5 The walls' trial settled: the Tripo panels (4 Dec, evening)

Andrew: "after all that I still like the Tripo walls"; the planks read as concrete slabs and
lack the panels' character.

![Reference and now](reference/opening/review6/tripo_kept.jpg)

- `WitzkriegOpening.build_planks` (static, false): the plank walls and their clods are not
  built (the code stays, off); `set_wall_style` keeps "tripo"; F7 does nothing; the bench's F7
  step removed; `render_witzkrieg_opening -- walls` renders the Tripo walls only.
- The planks' materials and meshes still dress the bend posts, the stump, lantern 1's post and
  the broken plank in the mud; warmer and less muddy (saturation 0.6, tint (1, 0.9, 0.78),
  darken 0.6, mud 0.4, tone 0.55, streaks 0.5) so they sit with the regraded panels.
- From the 21:14 bench the Tripo walls were the cheaper (by 1.5 ms); with the planks no longer
  built their batches are gone too.
- Frame 0.267 (reference 0.279). `test_witzkrieg_m1` 0 failed (headless).

### 28.2 The lanterns settled: faint (4 Dec, 22:00)

Andrew: keep them faint. The lanterns stay lit at the round-four strength (pale warm light,
energy 0.24 / 0.34, range 2.4 m) with their glint lights drawing the path down the wet walk;
`lanterns_lit` stays true by default. F10 remains a development-mode toggle only.

## 29. The T-junction and the hill (4 Dec 2026, late)

Andrew: build the T-junction now (the way out of the opening, which Stage I needs), leaning
right, with a short trench going left to a blockage; and something imposing just beyond the
haze, high up, like the reference's hill.

![Reference, before, now](reference/opening/junction/reference_view.jpg)

- **Layout** (`tools/witzkrieg/opening_fit/layout.py`, regenerated into `OpeningLayout`): where
  the curve began (Z ≈ 10.6) the trench meets a cross-trench ~2.7 m wide. The two-wall model
  holds a T: the left wall runs west along the left arm's near side, round its blocked end
  (X −4.5) and back east along the cross-trench's far wall (Z ≈ 13.5–14) to the right arm's
  end; the right wall runs east along the right arm's near side. The right arm bends away
  north-east and ends out of sight at X ≈ 18–21, Z ≈ 16.6–17.5: the far end wall there is a
  placeholder for Stage I's way on. Duckboards turn right and follow the right arm; none in
  the left arm. `AREA` 38 m wide (was 34). SIGN moved to Z 8.3 (clear of the arm's wire). The
  wire belts run on to Z 18 / 17.
- **The blockage** (`_blockage_h`, `_blockage`): the left arm's last ~2.7 m caved in, a lumpy
  spill of earth up to ~1.2 m against its end (part of the ground mesh, walkable), 16 tumbled
  bags, 11 torn boards lying or jutting, two snapped posts, a coil of wire across the arm at
  the spill's foot. `blockage_closeup.jpg`.
- **The hill:** RIDGE brought in from ~200 m to ~130 m and raised in the middle to ~28 m (its
  crown about 10° above the eye; a first try at 40 m put the ruin at the top of the frame).
  The ruin (RUIN 42 m scale, the church model scaled 42/32) on the crown at (42, 134). The three
  trench lines up its face (`FAR_TRENCHES`, the upper two moved onto the slope) now have a
  bank of spoil and a row of low bags (`FarBags`) along their near lips, so they read as tiers;
  the shattered trees climb its face, tallest on the crown.
- **Views:** `render_witzkrieg_opening -- junction` (up the trench to the T, left to the
  blockage, right along the way on, from above): `junction_views.jpg`.
- **Measured:** frame 0.264 (reference 0.279).
- **Known flaws:** at the junction's right corner the cut between two Tripo panels shows a flat
  strip of the earth behind (the same flaw as the left wall's bend, sharper here); a row of the
  hill's bags reads as dashes above the far wall from the reference camera.
- **Checks:** `test_witzkrieg_m1` 0 failed (headless).

### 29.1 The T far off in the haze, a dark mid hill, the ruin far away (5 Dec)

Andrew: the church is on a hill far away, as in the reference; something else lies between,
a smaller dark hill with dead trees; the T-junction must be seen from the reference's place,
hazy.

![Reference, last round, now](reference/opening/junction/reference_view_v2.jpg)

- **The trench runs on** (layout.py): from Z 9 bending gently right to a cross-trench ~21 m off
  (near wall Z ≈ 21.4, far wall Z ≈ 24.5); the left arm runs ~6.6 m west to its blockage
  (X −1.1); the right arm runs off east to X 28 into the haze. Duckboards follow. Projected
  through the reference camera (draw.py) the cross-trench lies across the frame's middle-right
  as the reference's does. `AREA` 46 × 42 m; wire on to Z 28 / 26; the blockage moved with the
  arm (`BLOCK_END` −1.1, `BLOCK_ARM` Z 21.3–24.6).
- **Haze over the junction:** `JunctionHaze`, an ellipsoid fog volume (44 × 9 × 22 m, density
  0.05) over the T and its arms: the cross-trench reads half-lost while the near trench stays
  clear.
- **The far hill restored and the ruin far away:** RIDGE back to its first shape, its middle a
  little nearer (crest Z ~178–190); RUIN at (55, 186) at its own scale (was 215). Far haze at
  most 0.5 (was 0.6) so the ruin shows over the mid hill.
- **The mid hill** (`MID_HILL`: X 8, Z 66, 46 × 20 m, 6 m high): a low rise between, its ground
  darkened (vertex colour on the background, to 0.3), a stand of shattered trees on it (~18 %
  of the 110), every tree now with one to four broken limbs (bare poles read as masts).
- **Corners:** panels overlap up to 0.62 m at square corners (`_turn`); the flat strip of earth
  at the junction's right corner still shows from the right arm (to find).
- Frame 0.261 (reference 0.279). `test_witzkrieg_m1` 0 failed (headless).

- **F9, 5 Dec 10:18** (Andrew, the usual spot): baseline **32.2 ms** (31 fps), against 30.9 ms
  on 4 Dec 21:14 — +1.3 ms for the longer trench, the junction and the far scenery. This run was
  on the first junction pass (commit c0138e9); the rework above reached the Mac only after it, so
  the figure needs re-taking. Costliest switches unchanged: SSAO +2.5, sun shadows +2.5, flat
  timber +3.1, puddle mirror +2.2. Volumetric fog now saves 1.6 ms (0.9 before), most likely the
  junction haze volume.
- **F9 again, 5 Dec 10:39, on 887bb83:** baseline **29.0 ms** (34 fps), but in a smaller window
  (2012 × 1037, ~17 % fewer pixels than the 10:18 and 4 Dec runs), so not directly comparable;
  scaled for pixels it sits roughly where the 10:18 run did (~32–34 ms). The junction haze is
  cheap: volumetric fog off saves 0.7 ms. Draw calls up (529 at baseline, 281 before: the
  trees, limbs and mid hill), CPU still 1.6 ms. Steps that "cost" up to 1.4 ms when switched
  off show the noise is about ±1 ms. Next F9 at the usual window size for a clean comparison.

### 29.2 The earth grade: warmer browns near, colder air far (5 Dec)

Andrew: very close, but the colour feels monotone, with little earthiness; a tad more warmth and
browns; grey has taken over; it should feel grittier and dirtier, not ashy.

![Reference, before, now](reference/opening/junction/earth_grade.jpg)

- **Measured** (mean R−G and G−B by brightness band, reference crop against our capture): the
  reference's lows and mids lean red-brown (R−G +0.015…0.018, G−B +0.009…0.012) and its lights
  cold (both negative); ours leaned olive in the lows (G−B above R−G) and nearly neutral in the
  lights. The overall saturation was already the reference's (0.14 vs 0.13): the problem was
  the hue and the lack of warm-near / cold-far separation, not the amount of colour.
- **`WitzkriegOpening.EARTH` / `earth_lut()`**: a 48³ colour-correction LUT for the opening only,
  laid over the experiment's grade (`FrontAtmosphere.make_grade`, read as Godot reads it): the
  lows' and mids' colour turned 4° from olive toward umber and raised ×1.15, a warm umber laid in
  them (0.012), the lights cooled (0.026), a deeper toe (0.02) and a little more top (0.05). The
  region keeps its own grade. Built at level load (~0.7 s in the container's software renderer).
- **Godot's LUT read, measured 5 Dec** (`.bench/luttest`): input is the display value; the 3D
  texture is read at raw coordinates with no half-texel remap, so an `i/(n−1)` identity LUT is not
  an identity (0.11 → 0.086). The LUT is built with texel i holding input `(i + 0.5)/n`; the
  render matches the offline preview to 0.002 on average. (The experiment's own 24³ grade is
  built the old way; it stays as it is, and the opening's grade composes over it exactly.)
- **Tried and dropped:** hue −12° with more warmth turned the bags and boards maroon.
- **The air** a little colder (`air_tint` 0.51, 0.54, 0.575, was 0.53, 0.545, 0.56).
- **Now:** lows/mids R−G +0.023…0.026, G−B +0.017…0.027 (about 1.5× the reference's warmth, as
  asked); lights R−G −0.011…−0.022, G−B −0.012…−0.029. Frame luma 0.258 (reference 0.279), std
  0.197 (was 0.175; reference 0.214).
- `FrontAtmosphere.grade_images` keeps the experiment grade's images (a GPU texture reads back
  empty headless). `test_witzkrieg_m1` checks the grade: 0 failed (headless).

### 29.3 Into the labyrinth: the walls climb to the T; a mist, not a screen; more variation (5 Dec)

Andrew: the grade is slightly better but the colour still reads monotone, with little variation
while staying in the scheme. Coming up to the T it still feels very open: as the player nears
it they should feel they are entering a labyrinth, oppressed by the structures round them. The
walls should climb gradually toward the T and be higher at it, as the drowned trenches were in
the atmosphere test. Keep the wider trench and lower walls in the opening, and have higher, more
claustrophobic stretches as well. Like the reference, the wall should be lower in places and then
rise again. The haze over the T and down the trenches reads as a translucent white screen, not
mist.

![Reference and now](reference/opening/junction/labyrinth_main.jpg)
![Toward the T, the left arm, the right arm, from above](reference/opening/junction/labyrinth_views.jpg)

- **The walls climb** (`layout.py`): unchanged to Z 9 (the reference's opening). From there the
  boarding rises: left 1.70 → 1.85 m by Z 12, 2.25–2.65 m by Z 17–19, 2.9 m at the T's corner;
  right 2.0 → 2.15 → 2.4 → 2.7 → 3.0 m. The T and its arms are 3.0–3.35 m of boarding with three
  courses of bags on top. The cross-trench is ~2.9 m wide. Lower, slumped stretches come between
  taller ones: left Z 14.3–16.3 at 1.70 m (seen from the reference camera), the left arm's near
  side at 2.5 m, the cross-trench's far wall at X 9.8–11.5 (2.6 m), and the right arm at
  X 12.6–14.9 (2.55 m).
- **`_subdiv`** (`layout.py`) cuts every run beyond Z 9 into bays of ≤ 1.8 m. The boarding is one
  panel set per run, at the run's higher end, so a climbing wall steps up bay by bay. The bags
  (`_wall_at`) and the joint posts step with it.
- **Stacked panels:** boarding over ~2.75 m is two Tripo panels, one on the other and set back
  along the lean, so the boards stay the opening's size instead of swelling to 30 cm.
- **The land behind** a wall taller than the opening's falls back to `LAND_RISE` (2.45) within
  5.5 m, and to the plain's level (2.0) at the grid's edge. This avoids a plateau or a cliff.
- **The flat strip of earth at the corners, found:** each run's panels lie square to the normal
  averaged over its two ends. Next to a square corner that normal is skewed by up to 45°, so the
  run drifted off its face line, back behind the earth's cut, and the cut showed in place of
  boards (the T's right corner since 4 Dec, and the blocked end). Each run is now square to itself
  where the two differ by more than ~6°. The floor's edge (`_outline`) also stands as far back as
  the boarding's top leans, mitred at corners.
- **The mist** (`shaders/witzkrieg_trench_mist.gdshader`, `TRENCH_MIST`): the even ellipsoid of
  air over the junction (`JunctionHaze`) is gone. Mist lies in the trench instead, as a low blanket
  on the floor (to ~0.5 m, its top rising and falling over ~0.9 m) with thinner wisps and sheets
  up the walls. It is darker where it is thickest, and it gathers from the bend (Z 10) to the T
  (Z 19 on). The first try's wisps (1 m) were finer than the volumetric fog's cells and averaged
  into a veil again; they are now ~3.5 m and ~1.6 m across. The even volumetric air is thinner
  (0.012 → 0.009).
- **Variation within the scheme:**
  - Each panel and bag has its own weathering (`VARY`, `_vary`): soaked dark, raw tan, silvered
    grey, or green-grey mould. Top-course bags are pale more often. The choice is drawn from the
    piece's place, so the wall's own dice are untouched.
  - The mud (`mud_terrain` `mottle`, 0.85 here, 0 elsewhere) has patches of ochre clay, soaked
    dark ground and a cold grey wash.
  - A little more colour is left in (saturation 0.4 → 0.48, the earth grade's chroma 1.15 → 1.1).
- **Measured:** frame luma 0.238 (reference 0.262 on the same crop); lows and mids R−G +0.020…0.028,
  G−B +0.019…0.029; lights cold.
- `test_witzkrieg_m1`: checks the climb (3.35 m at the T, the opening's walls unchanged, lower
  stretches, the land falling back, mist in the trench, no JunctionHaze). 0 failed (headless).
- **F9, 5 Dec 15:39, on 3e38016** (Andrew, the usual spot, with some tuning settings changed and
  not reset): baseline 31.0 ms (32 fps), window 2046 × 1021. Not a clean comparison: SSR off
  saved 4.5 ms though the opening leaves SSR off, and the trial soft-shadow sizes 5 and 14 came
  out *faster* than the baseline (both were 4–7 ms slower before), so the tuning had SSR on and
  the sun's shadow blur raised. The figure that points at this round's work: volumetric fog off
  saved 6.0 ms (0.7 before the trench mist). The mist's box covered the land and the near
  trench, where its density is zero, and ran all seven texture reads there anyway. It now
  skips them outside the mist (floor −0.4 m to its top, from Z 10 on), and the box is trimmed
  to Z 10–29 and the mist's height (6cf21ff); same look. Clean re-run to do.
