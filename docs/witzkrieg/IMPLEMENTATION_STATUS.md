# Witzkrieg — implementation status

What has actually been built, milestone by milestone. A milestone is complete only when the
owner has passed its gate.

## Baseline (recorded at Milestone 0, 2 December 2026)

| | |
|---|---|
| Repository | `Accof/Jest-In-Pieces` |
| Branch | `experimental/battle` (and `main` is at the same commit); from Milestone 1, `witzkrieg/m1` off `main` |
| Baseline commit | `7a3964f` "Tidy: the editor's import settings for the Eisenkasper, Rattlejack and Maxim textures". Tagged locally `witzkrieg-baseline` |
| Working tree | Clean. Only git-ignored local files: `.godot/`, `.DS_Store`, two Blender `.blend1` backups |
| Engine | Godot 4.7.2, Forward+, Jolt physics |
| Game as it stands | The roguelite: title screen → base → floors (bunkers; every third floor the Drowned Front, a SURVIVAL crossing of a two-sided war) → upgrades → death → base |
| Recent test results | test_eisenkasper 42/42; test_game, test_objective, test_events, test_locker, test_war, test_death, test_grenade, test_dismember, test_director pass; test_klapper fails one long-standing check ("meat and bone inside"). (Corrected at Milestone 1: test_front fails 3 checks at this baseline; see below) |

## Milestones

| Milestone | Scope (RPG proposal §10) | Status |
|---|---|---|
| **0 — Proposal and repository assessment** | Commit the documents; assess the code; propose the smallest reversible Milestone 1 | **Complete** (`baa8d5c`, `76cb184`; reviewed and the plan approved 2 Dec 2026) |
| **1 — RPG exploration experiment** | Isolated entry point, continuous exploration objective, reachable refuge, minimal checkpoint, the roguelite unchanged; (A12) its own lifetime records | **Built, at the gate** on `witzkrieg/m1`: awaiting the owner's playtest |
| 2 — Minimal looting and persistence | A tiny approved item registry, one corpse source, one container source, inventory, storage, save/load | Not started |
| 3 — One meaningful reward loop | One restoration and one small collection display | Not started |
| 4 — Authored opening and optional interior | The handcrafted quiet opening, finding the shelter, one optional bunker or ruin | Proposal approved (A19). **Stages B–G built** (3 Dec 2026): the reference camera, the comparison tools and the blockout (§20, approved A20), then the real structure, the dressing with the supplied models, the lighting, rain, mist and far-war sound, and the background (`OPENING_ENVIRONMENT.md` §21). Reached from the experiment's menu, "Opening (development)". The experiment's camera is now 60° (A19). Stage H review, round one done (§22: no rain sounds, continuous parapets at most three bags high, leaning walls, spoil and clods, a wire belt, the reference's tone, mirror-brown puddles, defined cloud, less haze). Round two, first batch done (§23: lanterns a flame behind glass with a warm, tighter light; puddles real water with a reflection probe). Round three done (§24: less lantern light, finer drips, the puddles' partial sky reflection, ragged wet edges). Planar reflection in the puddles (§25; its cost: F9, "opening: puddle mirror off"). **Awaiting your next look** before Stage I (gameplay, the new-game start) |
| 5 — Evaluate direction | Adopt, keep both, revise or revert | Not started |

## Implemented Witzkrieg features

### Milestone 1 — the RPG exploration experiment (built on `witzkrieg/m1`; at the gate)

Everything in `MILESTONE_1_PLAN.md` §1 with decisions A–F and H as recommended and G as the
owner amended it (A12). Played from the title screen, "Witzkrieg (experiment)" (A14);
how it plays is in the root `README.md`, "Witzkrieg experiment".

| Piece | Where | What it does |
|---|---|---|
| Inert hooks | `scripts/game/game.gd` | `intensity` (war, threats, director, event_scale, eisen_opening, population) and `region_seed`. Empty / 0 = exactly the roguelite as before |
| | `scripts/world/front/front_director.gd` | `event_scale`: a per-event multiplier on the catalogue weights. Empty = unchanged |
| | `scripts/base/base.gd` | `refuge`, `refuge_door`, `refuge_rest`: the door goes back out, the cot rests, the Quartermaster/fortune/armoury lose their [E]. `refuge` false = unchanged |
| The experiment | `scripts/witzkrieg/witzkrieg_game.gd` | Extends the game script; overrides `start_run`, `_offer_upgrades` (the H.Q. door → the refuge), `go_base` (the refuge), `_on_player_died` (fade, back to the checkpoint, the world kept), `_load`/`_save` (its own file), `_refresh_hud` (the objective line) |
| Entry | Title screen "Witzkrieg (experiment)" (`game.gd` `play_witzkrieg`, A14) → `scenes/witzkrieg_experiment.tscn`, `scripts/witzkrieg/experiment_entry.gd` | Opens on the experiment's own menu: Continue (from the way in / the shelter), Start over (its save only, with a confirm), Graphics, Back to Jest In Pieces, Quit. Esc reaches it from the region or the shelter; the roguelite's New Game is never reachable here |
| Region | constants in `witzkrieg_game.gd` | The Front, seed `191606`, floor 3's numbers; contested: no war, no threats, director on with `reinforce`, `parapet`, `mg_sector`, `shellfire` at 0 and `smoke` at 0.5, no Eisenkasper opening wave, population x0.5 |
| Save | `user://witzkrieg_experiment.json` (tests: `_test.json`) | `version: 1`, `witzkrieg: {checkpoint, refuge_found}`, and the base save's keys, so `Records` keeps the RPG's own lifetime records (A12) |

**The environmental art pass (2 Dec 2026, A16; `ART_DIRECTION.md`):** the representative benchmark
section, about 35 m of our trench from the way in, against the approved reference
(`reference/witzkrieg_trench_reference.png`). It is in the region and the Atmosphere test, and is at
the owner's visual review. No expansion until approved.

What was built:
- **Walls and parapets:** the supplied timber retaining walls (the earth is carved near-vertical
  behind them) and the supplied sandbag parapets.
- **Wire:** procedural decorative barbed wire on stakes.
- **Floor:** rebuilt wet duckboards, murky puddles and mud decals.
- **Lanterns:** four flickering, shadowed hurricane lanterns.
- **Scenes:** three composed scenes: a rest, a storage recess and a telephone post.
- **Beyond:** a far fire under smoke.
- **Materials:** the reusable wetness shader include, on the terrain, the timber and the supplied
  models.
- **Sky:** a layered overcast sky.
- **Rain:** finer.
- **Player:** the Tripo revolver in the gloved arms, with the roguelite HUD hidden.
- **Assets:** the six supplied models were audited, decimated 5–8× (originals kept in
  `art/witzkrieg/env/source/`), and the small ones' textures capped at 1K.
- **Hooks (all inert at their defaults):**
  - `game._configure_maze`;
  - `TrenchMaze.wall_override` and `art_skip`;
  - the art builders skip the section's cells;
  - `wetness` in `mud_terrain` and `pbr_object`.

Before/after measurements, the rendered comparison and the missing assets are in
`ART_DIRECTION.md`. The git checkpoint before the pass is the tag `witzkrieg-before-art-pass`.

**The atmosphere pass (2 Dec 2026, A15; `ATMOSPHERE.md`):** after the owner's playtest. The first
build was a moonlit Front: the fixed seed 191606 rolled the Front's NIGHT light. Now:
- the region uses seed 191616 (a DAY, BASE Front) and Witzkrieg's own weather (`WitzkriegAtmosphere`):
  overcast daylight, volumetric grey-green mist with a depth haze, rain with splashes, rings and
  drips, wetter materials, rain and wind sound, and the far war muffled;
- a no-enemy **atmosphere test** is on the experiment's menu;
- inert hooks: `rain` on the two water shaders, `far_db`/`far_bus` on `TrenchAmbience`, and no trench
  officer at population 0.

**Evidence at the gate (2 Dec 2026):**

- `test_witzkrieg_m1`: all checks pass (acceptance tests 1–11 of the plan, including the
  roguelite's save byte-identical across an experiment session and the RPG's kills counted in its
  own save only; and the menus: the title-screen item, the experiment's own menu, Enter, Esc,
  Start over leaving the roguelite's save untouched).
- Regressions with the hooks in place: test_objective 0 failed, test_director 0 failed, test_war
  0 failed; test_game, test_base and test_events run through without errors (they print no
  pass count); test_eisenkasper 0 failed in two of three runs (one run failed a single timing
  check, and the untouched baseline does the same: 1 of 2 runs failed a different single check).
- **test_front fails 3 checks, and the untouched baseline fails the same 3** (re-run on a copy
  of `7a3964f`/`161855b` without any Witzkrieg change): "crouched he moves at 1.6 m/s against
  2.6" (limit 1.56), "barrage: 141 shell holes (base 124)" (needs more than 149), "mg: 2 nests".
  Not caused by Milestone 1; they predate it (the baseline note above, from a 26 Nov run, said
  test_front passed: that was out of date). Left for the owner to decide on separately.
- Renders through the player's eyes: `scenes/render_witzkrieg_m1.tscn` → the way in, the H.Q.
  door, the refuge, the cot.

**Known limits (by design for Milestone 1):** weapons and reserves are as in the roguelite (D);
the region is the Front's existing layout, not the authored opening (Milestone 4); the refuge is
the base with its stations as dressing (B); the trophy wall is dressing too: it awards nothing in
the experiment (no trophies, no tickets), while the chalkboard shows the experiment's own records.

## Change history

| Date | Commit | Change |
|---|---|---|
| 2 Dec 2026 | `baa8d5c` | Milestone 0, part 1: the three proposals committed under `docs/witzkrieg/`; index, decision log, status; root `CLAUDE.md` created |
| 2 Dec 2026 | `76cb184` | Milestone 0, part 2: technical assessment and Milestone 1 plan (documentation only) |
| 2 Dec 2026 | (this commit, on `main`) | Milestone 1 approved (A11–A13): decisions recorded; `main` fast-forwarded to carry the documentation |
| 2 Dec 2026 | (gameplay commit, `witzkrieg/m1`) | Milestone 1 built: inert hooks, the experiment subclass, its entry scene, `test_witzkrieg_m1`, `render_witzkrieg_m1` |
| 2 Dec 2026 | (docs commit, `witzkrieg/m1`) | Milestone 1 documented: README section and checks, this status |
| 2 Dec 2026 | (`witzkrieg/m1`) | A14: "Witzkrieg (experiment)" on the title screen; the experiment's own menu |
| 2 Dec 2026 | (`witzkrieg/m1`) | A15: the atmosphere pass: overcast rainy day, mist, rain, wetness, sound; the atmosphere test |
| 2 Dec 2026 | (`witzkrieg/m1`) | A16: the approved reference stored; the environmental art pass on the benchmark section |
| 2 Dec 2026 | (`witzkrieg/m1`) | Andrew's review of the art pass: timber walls facing the wrong way and earth coming through them. Fixed with the section's own wall types, their earth cut back clear of the boards, the panels always facing the trench with the boards on the wall line, the boarding up to the true ground, and the bags flush on top |
| 2 Dec 2026 | (`witzkrieg/m1`) | Andrew's second review: the timber wall had been squashed to half the wall's height and stacked two high, with a seam between. Now one piece at the model's own proportions along each straight run, its boards to the top of the wall, cut cleanly at a post where the run ends. `test_witzkrieg_m1` now waits for the frame that handles a simulated key (its menu checks flaked when frames were slow) |
| 2 Dec 2026 | (`witzkrieg/m1`) | An intact timber wall (`timber_wall_intact`, made in Tripo Studio from Andrew's reference image, decimated 38k → 7k) for most runs; the damaged wall kept for broken walls and about one run in five. Wall models described by measurement (`WitzkriegDressing.WALL_MODELS`). The Tripo connector and its limits recorded in `ART_DIRECTION.md` §6 |
| 2 Dec 2026 | (`witzkrieg/m1`) | Andrew's timber material review: the material audited (texel density ~260 px/m the main cause of blur; the current wetness costs 14 % of the fine detail); a proposed `witzkrieg_wet_timber` shader (the model's maps + rough_wood detail + masked wetness) and a controlled comparison (`compare_timber`). Not applied in game: at Andrew's review |
| 3 Dec 2026 | (`witzkrieg/m1`) | A17, the material milestone: the blur investigated (texel density and soft generated texture detail first); shared wood detail (`wood_detail.gdshaderinc`) and layered wetness (`wet_layers.gdshaderinc`: absorbed, film as clearcoat, pooled, runoff, sheltered) on the Tripo timber, the duckboards and the trench mud (`WitzkriegMaterials`); development controls (F8) and an old/new switch (F7) in the atmosphere test; the five-way comparison and trench views. Switched off in game until approved. See `MATERIALS.md` |
| 3 Dec 2026 | (`witzkrieg/m1`) | A17 approved by Andrew: the milestone's materials on by default (`WitzkriegMaterials.enabled`); F7 still switches back to the art pass's materials for comparison. `test_witzkrieg_m1` checks on-by-default, off restoring the art pass with the same layout, and soaked by either wetness |
| 3 Dec 2026 | (`witzkrieg/m1`) | Follow-ups to A17: BC7 for the wall albedos tried and not kept (indistinguishable from BC1 at 2×, +2.8 MB each); a sky-sourced ambient trial (`WitzkriegAtmosphere.ambient_sky`, `ambient_sky_gain`, live on F8) left at 0: with this horizon-bright sky it mostly brightens and adds little, mixed shape. See `MATERIALS.md` |
| 3 Dec 2026 | (`witzkrieg/m1`) | Depth occlusion trial (`WitzkriegAtmosphere.depth_occlusion`, `_mud`, `depth_curve`, `ambient_lift`, live on F8): a few percent, evenly, because the walls are lit mostly by the sun, the bounce and the haze, not the ambient. Left as approved. Bug fixed: the milestone had set the mud's occlusion to 0.6 through the dressing's loop; restored to the art pass's 1.0 (negligible on screen) |
| 3 Dec 2026 | (`witzkrieg/m1`) | The sun's shadow trial (`WitzkriegAtmosphere.sun_angular`, `sun_shadow_opacity`, `sun_shadow_blur`, `sun_specular`, live on F8; the F8 panel scrolls): the approved shadows were only 45 % opaque. Sun 5°, shadows 80 %, blur 1.5, highlight 0.25, ambient 1.15 gives defined parapet and sandbag shadows at the same brightness, and removes most floor glints. At Andrew's review; defaults unchanged |
