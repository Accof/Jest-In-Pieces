# Witzkrieg — Milestone 1 plan: the RPG exploration experiment

**Status: approved 2 December 2026** (decision log A11–A13). The owner took every recommendation in §7 except G: the RPG keeps **its own lifetime records** in its own save. The work is on the branch `witzkrieg/m1`, cut from `main`.

Roadmap scope (RPG proposal §10): an isolated playable entry point using existing battlefield
assets; a continuous exploration objective and a reachable refuge; mandatory floor progression
disabled only within the experiment; a minimal checkpoint; the original mode demonstrably
still playable. No new regions at scale.

**Gate:** the owner plays the experiment and approves the basic world flow.

## 1. What the player gets

1. They start the experiment from its own scene (`scenes/witzkrieg_experiment.tscn`). It is not on the title screen unless approved (§7, question E). *(Changed at the gate, A14: the title screen has "Witzkrieg (experiment)".)*
2. They arrive at the rear of our trenches on the **Drowned Front, at a fixed seed**, under a **"contested" intensity profile**:
   - the armies are not manning the lines and there are no waves;
   - no MG nests and no artillery barrage;
   - the director runs only its quiet events (a distant silhouette, the aftermath of an earlier fight, men in a dugout, an Eisenkasper on patrol).
3. A short objective line on the HUD reads "Find shelter beyond their lines". There is no kill count and no timer.
4. They may fight, sneak or run. The H.Q. door at the far end of the enemy's network opens onto **the refuge**: the existing base, entered through the usual fade. Kills are not required.
5. In the refuge:
   - **the cot:** "[E] Rest" sets the checkpoint there and restores health;
   - **the steel door:** "[E] Back out to the front" returns them to the region;
   - the Quartermaster, Madame Bonzo and the armoury stay as dressing with their [E] actions off (question B);
   - the map table and the trophy wall stay as they are.
6. Dying:
   - a short fade, then back at the last checkpoint with full health;
   - (A12) kills and the rest are counted in the RPG's own lifetime records, shown on the refuge's chalkboard;
   - the checkpoint is the region's entry until the refuge has been rested at, then the refuge;
   - dying in the region does not rebuild it: the dead stay dead and the living stay where they are (question C);
   - no tickets, no death screen, no run history, nothing written to the roguelite's save.
7. Quitting and relaunching the scene: the experiment's own save remembers whether the refuge has been found and which checkpoint is current.

## 2. Out of scope

- Items, inventory, storage, looting, containers, currency.
- New items, environments, enemies, NPCs, dialogue, quests, lore.
- Rain, the wounded soldier, the unarmed start, the authored trench (all Milestone 4).
- Persistent enemy state across a region rebuild.
- Weapon ownership and ammunition reserves. Every weapon stays available, as now (question D).
- Any change to the roguelite, the Drowned Front's own defaults, or the title screen.

## 3. Changes

| File | Change | Size (est.) |
|---|---|---|
| `scripts/witzkrieg/witzkrieg_game.gd` (new) | `extends "res://scripts/game/game.gd"`. Overrides:<br>• `start_run`: build the region, no run bookkeeping<br>• `_offer_upgrades` (the H.Q. door): go to the refuge<br>• `go_base`: build the refuge<br>• `_on_player_died`: return to the checkpoint<br>• `_refresh_hud`: the objective line<br>Plus the checkpoint and the versioned save | ~250 lines |
| `scenes/witzkrieg_experiment.tscn` + `scripts/witzkrieg/experiment_entry.gd` (new) | The play_front pattern: instantiate the subclass, set god mode from args, start | ~40 lines |
| `scripts/game/game.gd` (hooks, default-inert) | `var intensity := {}`. Empty means today's behaviour. Read where `next_floor` creates `FrontWar`, `FrontThreats`, the director and the Eisenkasper opening. Plus `var region_seed := 0`: 0 means today's `rng.randi()` | ~15 lines |
| `scripts/world/front/front_director.gd` (hook, default-inert) | `var event_scale := {}`: per-event weight multipliers, applied where the catalogue weights are read. Empty means today's weights | ~5 lines |
| `scripts/base/base.gd` (hook, default-inert) | `var refuge := false`. When true, the door's action and prompt are the caller's, the roguelite usables are dressing only, and the cot has "[E] Rest". When false (the default), the base is exactly as now | ~30 lines |
| `scripts/dev/test_witzkrieg_m1.gd` + scene (new) | Headless acceptance test (§4) | ~200 lines |
| `docs/witzkrieg/*` | Status, decision log, a short experiment note | — |

All of this goes on a branch, `witzkrieg/m1`, off the Milestone 0 commit, committed separately
from documentation.

## 4. Acceptance tests (`test_witzkrieg_m1`, headless)

The first four check that the roguelite is unchanged:

1. A fresh `game.tscn` run starts on floor 1 as a bunker with its enemies; the exit offers upgrades; death leads to the DEAD state and the base; the base door starts a run. (Existing test_game and test_objective also run.)
2. The roguelite's test save is byte-identical before and after the experiment runs.
3. With `intensity` empty, a Front floor still has `FrontWar`, `FrontThreats`, the director with full weights, and the 4–5 Eisenkasper opening.
4. `Base` with `refuge` false has every usable and prompt as before (existing test_base also runs).

The rest check the experiment:

5. The region builds at the fixed seed twice with the same layout: route length, start and H.Q. cells, crater count.
6. The contested profile is in force: no `FrontWar` node, no MG nests or artillery, the director's loud events at weight 0, no Eisenkasper opening wave.
7. With the player taken to the H.Q. door and [E] used with every enemy alive, they are in the refuge. No upgrade state, no next floor, `floor_number` unchanged.
8. In the refuge, [E] on the cot sets the checkpoint and restores health; [E] on the door returns them to the region near the H.Q.
9. Death in the region returns them to the checkpoint with full health within 3 s. The region is not rebuilt (the same `_world` instance; a corpse placed before death is still there).
10. Nothing is written to the roguelite's save; no tickets or run history anywhere. The experiment save holds `{version: 1, checkpoint, refuge_found}` plus its own lifetime records (A12), and reloads them. A kill in the experiment raises the RPG's kill count and leaves the roguelite's alone.
11. The objective line shows before the refuge is found and changes after.

Regressions after every hook: test_game, test_objective, test_base, test_events, test_front, test_director, test_war, test_eisenkasper.

**Manual evidence for the gate:**

- renders of the region under the contested profile;
- the refuge's arrival and the cot;
- a death and return;
- the frame time on the region, from the existing frame probe.

## 5. Rollback

- Delete `scripts/witzkrieg/`, `scenes/witzkrieg_experiment.tscn` and the test, or don't merge the branch.
- The hooks in `game.gd`, `front_director.gd` and `base.gd` are inert with their defaults and can stay or be reverted with one commit.
- The roguelite save is never touched.

## 6. Risks specific to this milestone

- **The contested profile may feel empty.** That is what the gate is for. The profile is a dictionary, so its numbers change without code.
- **Respawn without rebuild:**
  - the player node and the world must survive death;
  - the roguelite frees the world on death via `go_base`, which the subclass replaces;
  - enemies that were hunting the player keep their last-known position, so a short "lost contact" reset may be needed.
- **Front build time (about 7 s headless)** on entering and on leaving the refuge. Acceptable for an experiment. To be measured on the Mac and reported.

## 7. Decisions needed before building (U13)

| | Question | Recommendation |
|---|---|---|
| A | The region for Milestone 1: the Front at a fixed seed under the **contested** profile; or the Front **as it is** (active, the full war); or the legacy daytime trench | The contested Front: it shows the quiet-versus-intense distinction on existing assets without touching the Drowned Front's defaults |
| B | The refuge: the existing base with its roguelite stations as inert dressing; or with them removed | Inert dressing (fewer changes; nothing is lost) |
| C | Dying: back to the checkpoint with the region **left as it is**; or the region rebuilt fresh | Left as it is (faster; nothing to persist yet) |
| D | Weapons in the experiment: all weapons and unlimited reserves as now; or the revolver only | As now. Ownership and ammunition belong to Milestones 2 and 4 |
| E | Entry: a dev scene only; or also a title-screen item "Witzkrieg (experiment)" | Dev scene only until the gate. *Owner chose the title-screen item at the gate (A14)* |
| F | Branch: `witzkrieg/m1` off the current branch | Yes |
| G | Kills in the experiment: counted nowhere; or into the roguelite's lifetime records | Counted nowhere. **Owner's decision: the RPG keeps its own lifetime records, in its own save (A12)** |
| H | Where the refuge is reached: the enemy's H.Q. (the existing door, "beyond their lines"); or a new door at our own rear ("away from the front", closer to the opening's story) | The enemy's H.Q. for Milestone 1 (no new geometry); revisit in Milestone 4 |
