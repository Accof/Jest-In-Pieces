# Witzkrieg: frame time on the M2

Andrew, 3 Dec 2026: "frame rate is pretty bad, like 13 fps".

## How it is measured

F9 in the Witzkrieg experiment (atmosphere test or the region) runs `WitzkriegBench`
(`scripts/witzkrieg/witzkrieg_bench.gd`). It:

- holds the camera where you stand and turns vsync off;
- times the frame (wall-clock median over 3 s, after 1.5 s to settle) with each expensive
  feature switched off on its own, then everything off, then half render scale;
- puts every setting back.

The report shows on screen and is written to `.bench/` (git-ignored) and `user://bench/`.
The renderer's GPU timer reads 0 on Metal, so the frame time is what counts. Its CPU timer
works. `scenes/bench_witzkrieg.tscn` checks that it runs end to end and restores everything
(software render, times meaningless).

## First run, M2 MacBook Air, 3 Dec 2026

The run was in the atmosphere test, in the benchmark section. The window was 2416x1337 at
3D scale **1.00, bilinear**. That came from Andrew's saved graphics settings, not the
project's default of 0.75 with FSR 1 (D-10).

| Step | Frame (ms) | fps | Saves (ms) |
|---|---|---|---|
| baseline | 81.0 | 12 | |
| render scale 0.5 | 33.3 | 30 | 47.7 |
| all features off (fog, mist, SSIL, SSR, SSAO, glow, haze, rain, shadows, materials flat) | 18.3 | 55 | 62.7 |
| every material flat | 55.7 | 18 | 25.3 |
| timber/duckboard materials flat | 59.2 | 17 | 21.8 |
| section dressing hidden | 62.3 | 16 | 18.7 |
| sun shadows off | 63.4 | 16 | 17.6 |
| sun soft-shadow size 0 (no PCSS) | 66.1 | 15 | 14.9 |
| SSIL off | 73.8 | 14 | 7.2 |
| other lights' shadows off (the section's 4 lanterns) | 74.4 | 13 | 6.6 |
| SSR off | 76.2 | 13 | 4.8 |
| glow off | 78.4 | 13 | 2.6 |
| SSAO off | 79.0 | 13 | 2.0 |
| volumetric fog off | 79.4 | 13 | 1.6 |
| depth haze, rain, ground mist, mud wetness off | 80–82 | 12 | ~0 (within noise, about ±2 ms) |

Reading:

- **GPU-bound, by pixels.** The renderer's CPU time is 0.5–2.6 ms. Half the render scale
  cuts the frame by 60 %. The run rendered 3.2 M pixels a frame, about 2.9 times the D-10
  setup's 1.1 M (1904x1029 at 0.75), which ran 56–60 fps.
- **The sun's soft shadows (PCSS) are the costliest single feature:** an angular size of 14°
  costs about 15 ms. Most of what "sun shadows off" saves is that.
- **The timber and duckboard shaders cost about 22 ms** against a plain material at this
  resolution. How much of that the milestone added over the art-pass materials was not in this
  run. The benchmark now has a step for it ("art-pass materials"), and also "sun soft-shadow
  size 5 (the trial)" and "lantern shadow: the nearest only".
- Rain, the ground mist, the depth haze, the volumetric fog and the mud's wetness layers are
  close to free.

## Second run: 75 %, FSR 1 (3 Dec, 13:01)

Andrew set the render scale back to 75 % with FSR 1. Window 2154x1169, so the 3D image is
1615x877 (1.4 M pixels).

| Step | Frame (ms) | fps | Saves (ms) |
|---|---|---|---|
| baseline | 43.5 | 23 | |
| all features off | 13.5 | 74 | 30.0 |
| every material flat | 28.2 | 35 | 15.2 |
| render scale 0.5 | 28.3 | 35 | 15.2 |
| timber/duckboard materials flat | 31.0 | 32 | 12.4 |
| section dressing hidden | 33.0 | 30 | 10.5 |
| sun shadows off | 36.4 | 27 | 7.0 |
| other lights' shadows off | 38.7 | 26 | 4.8 |
| sun soft-shadow size 0 | 39.0 | 26 | 4.5 |
| timber/duckboards: art-pass materials | 40.1 | 25 | 3.4 |
| SSR off | 40.9 | 24 | 2.6 |
| SSIL off | 40.9 | 24 | 2.5 |
| lantern shadow: the nearest only | 41.2 | 24 | 2.3 |
| volumetric fog off | 41.6 | 24 | 1.9 |
| sun soft-shadow size 5 (the trial) | 42.1 | 24 | 1.4 |
| SSAO off | 42.1 | 24 | 1.4 |
| depth haze off | 42.3 | 24 | 1.2 |
| glow off, rain off, mist off, mud wetness off | 42.6–43.2 | 23 | under 1 |

Reading:

- The milestone's materials add **3.4 ms** over the art-pass ones. The timber/duckboard
  shaders as a whole, old or new, cost **12.4 ms** against a plain material.
- That is a lot for walls and boards. The suspect is the per-instance post clip: a `discard`
  in both the art-pass and the milestone shaders. A shader with `discard` cannot use the
  cheap shared depth-only shader for the depth and shadow passes. Here there are nine
  shadow passes (the sun, and four lanterns drawn twice each).
- So the benchmark now also strips one part of the timber shader at a time: the post clip,
  the clear coat, the wet layers, the wood detail.

## Third run, and the first fix (3 Dec, 13:10)

The same spot and settings. The baseline read 34.4 ms (29 fps) this time, against 43.5 ms in
the second run. Runs differ by several ms (the MacBook Air has no fan, and other apps are
running), so compare steps within one run, not across runs.

| Step | Frame (ms) | Saves (ms) |
|---|---|---|
| baseline | 34.4 | |
| timber shaders: **no post clip (discard)** | 28.8 | **5.6** |
| sun shadows off | 29.7 | 4.8 |
| sun soft-shadow size 0 | 31.0 | 3.5 |
| other lights' shadows off | 31.0 | 3.4 |
| timber/duckboards: art-pass materials | 32.1 | 2.3 |
| SSIL off / SSR off | 32.6 / 32.8 | 1.8 / 1.7 |
| lantern shadow: the nearest only | 32.9 | 1.6 |
| timber shaders: no wet layers | 32.9 | 1.6 |
| timber shaders: no clear coat | 33.7 | 0.8 |
| timber shaders: no wood detail | 33.8 | 0.6 |
| timber/duckboard materials flat | 24.6 | 9.8 |
| all off | 10.7 | 23.7 |

The post clip was more than half the timber's cost.

**Fixed, with no change to the look:** a wall panel is now cut at its posts **in the mesh**,
not discarded in the shader:

- `WitzkriegKit.clipped(model, mesh, lo, hi)` clips the triangles at the two planes and
  interpolates every vertex attribute. It is done once per window and cached (18 windows in
  the section, about 57 ms each on the slow server, less on the M2).
- `WitzkriegDressing._run` lays each copy with its cut mesh, one MultiMesh per cut.
- The `discard` and its per-instance custom data are gone from `witzkrieg_wet_timber` and
  `witzkrieg_wet_pbr`.

The walls now use the shared depth-only shader in their depth and shadow passes, and a cut
panel draws only its own triangles; before, it drew the whole model and threw most away.

Checked:

- Before and after renders of the walls: the same, square on and grazing
  (`reference/wall_cut_in_mesh_2026-12-03.jpg`). The only differences are the animated sky,
  the floor's ripples and the weapon's sway.
- The faster clipper against the first version: identical area, bounds and UVs on every cut.
- `test_witzkrieg_m1`: 0 failed, run headless. The cloud server now has 7 GB, and the
  software-rendered run is killed for memory with or without this change.

## The sun and the lanterns (approved by Andrew, 3 Dec: "go with the extra savings too")

- **The sun's size is 0** (was 14°; `WitzkriegAtmosphere.sun_angular`). Any size above 0 makes
  Godot search for the penumbra (PCSS): 3.5–4.5 ms. The blur (4) keeps the edges soft. The
  F8 slider still goes up to 20, and its label gives the cost.
- **Only the nearest lantern casts shadows** (`WitzkriegDressing._nearest_shadow`, checked
  five times a second). A lantern must be 1 m nearer to take the shadow over, so it does not
  flick between two. Graphics "Shadows: Off" is respected. The others still light the boards.
  Each lantern's dual-paraboloid shadow redraws the trench twice a frame: 1.6–2.3 ms for the
  three.

The look (`reference/sun_lantern_savings_2026-12-03.jpg`; before from today's code with the old
sun and every lantern shadowed):

- Mean brightness: 89.8→90.5, 84.5→83.8 and 92.3→92.1.
- Top-to-bottom ratio: 1.62→1.66, 1.47→1.53 and 1.64→1.70.
- **The wet floor's white flecks are gone.** Godot widens the sun's highlight with its size,
  so the 14° sun glittered on every wet patch. That was the "mud floor glints" in
  `MATERIALS.md` §8.

`test_witzkrieg_m1` now checks both changes and the walls' missing `discard` (0 failed). The
benchmark's steps now time the old 14° sun and the 5° trial against the new default.

## Fourth run: after all three savings (3 Dec, 14:58)

| Step | Frame (ms) | fps | Saves (ms) |
|---|---|---|---|
| baseline | 28.2 | 35 | |
| SSIL off | 26.3 | 38 | 1.9 |
| SSR off | 26.4 | 38 | 1.7 |
| art-pass materials | 26.2 | 38 | 1.9 |
| wet layers off | 27.0 | 37 | 1.2 |
| sun shadows off | 27.2 | 37 | 1.0 |
| volumetric fog off | 27.4 | 36 | 0.7 |
| glow off / SSAO off / clear coat off | 27.4–27.5 | 36 | 0.7–0.8 |
| sun size 5 (the trial) / 14 (before) | 31.2 / 31.8 | 32 / 31 | −3.0 / −3.6 (the cost saved) |
| every material flat | 25.0 | 40 | 3.2 |
| render scale 0.5 | 20.8 | 48 | 7.4 |
| all off | 16.2 | 62 | 12.0 |

- **35 fps, against 23 fps at the same settings in the second run** (28.2 ms against 43.5 ms).
- The later steps read slower than the baseline (for example "mud wetness off" −6.1 ms,
  "wood detail off" −1.1 ms). Turning a cheap feature off cannot cost time, so this is the
  fanless Air warming up over the two-minute run, not the features. Treat late steps with care.
- What is left is spread thin: no single feature costs more than about 2 ms.

**Volumetric fog on F8** (Andrew asked to try it off in game): a "Volumetric fog and ground
mist" switch in the F8 panel (`WitzkriegAtmosphere.volumetric`). It turns off the volumetric
air and the ground mist's FogVolume, which needs it; the depth haze stays. It survives the F7
rebuild, Reset turns it back on, and "Copy values" includes it. On is the approved look. It is
worth about 0.7–1.9 ms.
