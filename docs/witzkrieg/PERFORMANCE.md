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

Nothing has been changed yet. Every option changes the look, so it waits for Andrew.
