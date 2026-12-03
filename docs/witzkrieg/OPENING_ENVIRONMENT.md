# Witzkrieg — the authored opening: reconstructing the reference

Milestone 4's first part: the location where the player wakes, built as a faithful reconstruction of
the approved reference (`reference/witzkrieg_trench_reference.png`, A16).

**Status: proposal approved 3 Dec 2026 (A19), with the decisions in §19 answered. Stages B and C in progress; the blockout stops for approval.** Once the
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
