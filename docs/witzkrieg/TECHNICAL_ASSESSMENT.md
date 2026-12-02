# Witzkrieg — Milestone 0 technical assessment

*2 December 2026, against baseline `7a3964f` (tag `witzkrieg-baseline`). This was written from
the code, not from the proposals' assumptions. Every file and function named was read. Nothing
was changed.*

## 1. Summary

The project is better placed for this transition than its "roguelite" label suggests:

- **The world, enemies, atmosphere and combat are already independent of the roguelite.** Mazes, the art pipelines, enemies, gore, the director, the war, weather and ambience all work off a seed and a player, not off run progression.
- **The roguelite lives almost entirely in one file:** `scripts/game/game.gd` (1,203 lines) and its satellites `records.gd`, `base.gd` and `event_manager.gd`.
- **The "pocket room" mechanism already exists.** Event rooms and the base are built in code, in their own space, entered through a fade. So do authored, hand-built sets: the Observation Tree builds a 200 × 370 m slice of the Front in code.
- **Interaction is duck-typed.** Anything with `use(player)` and `prompt()` is an [E] target. Pickups, corpse searches, beds and doors need no new input architecture.

The biggest gaps are:

- **No inventory or weapon ownership:** every weapon is always selectable, and spare ammunition is unlimited (`FpsPlayer.ammo`, "Spare ammunition is unlimited for now").
- **No friendly NPC or dialogue presentation.**
- **No rain:** fog, haze and ground mist exist; rain does not.
- **No versioned persistence:** one flat JSON dictionary.
- **No stable per-object identities for world state.**
- **Rebuild-on-entry world:** a Front build takes about 7 s headless.

**Recommendation:** run the RPG experiment as a **subclass of the game script, behind its own
entry scene**, with a handful of default-inert hooks in `game.gd`. Don't fork the code or
rewrite it. The smallest reversible prototype (Milestone 1) is set out in `MILESTONE_1_PLAN.md`.

## 2. What exists (verified)

| System | Where | What it is |
|---|---|---|
| Game flow | `scripts/game/game.gd` | A state machine: MENU, PLAYING, UPGRADE, DEAD, BASE, SHOP, CONFIRM. `start_run` → `next_floor` (floor 1, 2… every third is outdoors) → `_offer_upgrades` at the exit → death → `go_base`. One `_world` node is rebuilt per floor; `_clear_floor` frees it all. |
| Save | `game.gd` `_load`/`_save` | One JSON dictionary at `user://clown_save.json`, merged over `NEW_SAVE` defaults. No version field. Tests use `user://clown_save_test.json` through `Engine` meta `test_save`. |
| Records and trophies | `scripts/game/records.gd` | Lifetime stats (19), 15 trophies with models, and new-trophy payouts in tickets. |
| Base | `scripts/base/base.gd` (`Base extends EventRoom`) | A concrete room built in code: cot (spawn), steel door (start a run), Quartermaster (perks for tickets), chalkboard, trophy wall (physical trophy models), Madame Bonzo (fortunes), armoury rack (start weapon), map table, fairground bulbs. `BaseUsable` is the [E] collider. |
| Event rooms | `scripts/events/` | `EventManager` puts set pieces behind steel doors (MG nest, card game, Observation Tree), builds them at `POCKET` (4000, 0, 0), fades the player in and out, pays out. `EventRoom` gives the helpers (solid, concrete_room…). |
| Interaction | `FpsPlayer._use` | A ray from the camera finds a collider with `use()`, shown by `prompt()`; also mounted guns. |
| Weapons | `FpsPlayer.WEAPONS` | Pistol, shotgun, SMG, crossbow, Maxim (once torn off), SMLE, revolver (the Webley-type top-break, key 7), trench shotgun, MP 18. All selectable by number keys; magazines tracked, reserves unlimited. |
| Bunker floors | `scripts/world/maze.gd` (`Maze`) + `level_art.gd` | Procedural concrete bunkers from a seed. Cell grid, A*, `floor_height`, `cells_far_from`. |
| Legacy trenches | `trench_maze.gd` (`TrenchMaze`), `trench_art.gd`, `trench_ambience.gd`, `trench_fog.gd`, `trench_battle.gd` | A daylight trench network from a seed. `_layout()` fills cell dictionaries (`kind`, `trenches`, `open_cells`, links); `_carve` and the art turn any layout into heightfield, revetments, duckboards, water and dugouts. **TrenchAmbience is distant-war-only by design ("Never anything that hurts: the war stays far off").** `scenes/legacy_drowned_trenches.tscn` plays it alone. |
| Drowned Front | `scripts/world/front/*` | `FrontMaze` (two networks across No Man's Land, built from two `TrenchMaze` layouts), `FrontArt`, `FrontAtmosphere` (the haze; also the one visibility model for the AI), `FrontFog`, `FrontBattlefield`, `FrontLights`, `FrontFlares`, `FrontVariant` (base/smoke/barrage/mg × day/dawn/night), `FrontThreats` (MG nests, artillery), `FrontWar` (two armies, waves), `FrontDirector`. The SURVIVAL objective: the H.Q. door at the far end is open from the start. |
| Battlefield Director | `front_director.gd` | Tension and per-sector alertness → mode (UNEASY_QUIET, RISING, COMBAT, RECOVERY) → a weighted event catalogue (silhouette, reinforce, parapet, investigate, mg_sector, shellfire, smoke, aftermath, dugout, klapper, eisenkasper), with budgets, cooldowns, view-cone spawning, despawning and logging. Switches: `enabled`, `auto_events`, per-event weights, `eisen_opening`. War: `FrontWar.enabled_for(maze)` (`knobs.war`, `NO_WAR`), `FrontWar.auto_attacks`. |
| Enemies | `scripts/clown/*` | Clown base (ragdoll, gore, active ragdoll, living ragdoll), `ClownBrain` (sight, hearing, cover, duties), `BattleDuty` (PATROL with a route, FRONTLINE…), WitzSoldat looks, Klappersoldat, Rattlejack, Zornhauptmann, Eisenkasper (with `MechParts` and `MechDebris`). Spawned through `game._spawn_clown`/`spawn_*`, which add to `game.clowns` and connect `died`. |
| Containers | `scripts/world/joker_locker.gd` | Shot open, not searched; pays tickets. |
| Separate entry scenes | `scenes/play_front.tscn`, `play_sniper.tscn`, `legacy_drowned_trenches.tscn` | Each instantiates `game.tscn` with `test_save`, configures it, and drops the player in. **This is the established pattern for an isolated entry point.** |

## 3. Reusable as is

- **Enemies, AI, combat, gore, ragdolls, deaths:** all of them, unchanged. A lone WitzSoldat walking a set route is `BattleDuty` PATROL with a route (the director does exactly this for its silhouette and Eisenkasper events).
- **Battlefield building:** `FrontMaze`/`FrontArt`/`FrontAtmosphere` for a misty battlefield; `TrenchMaze`'s carve and art for any trench whose layout is supplied.
- **Atmosphere:** `TrenchAmbience` (distant shells, distant MG and rifle fire, creaking timber, dripping water, footsteps by surface, a far-off carnival tune). It is close to the opening's "distant battlefield sounds" already. `FrontAtmosphere`'s environments (day, dawn, night) for the overcast haze.
- **Interaction:** the `use()`/`prompt()` convention (`BaseUsable`, `ExitDoor`, `EventDoor`).
- **Transitions:** the event manager's fade and the pocket-space building.
- **Physical displays:** the base's trophy wall already places a model per unlocked plaque. That is the pattern for a collection display.
- **The revolver** (key 7) is in the game; the opening's "his revolver" needs no new weapon.

## 4. What depends on roguelite progression

| Dependency | Where | Effect in an RPG mode |
|---|---|---|
| Floor progression | `next_floor`, `floor_number` (34 uses in `game.gd`): maze size, enemy count, gun and soldier shares, specials' shares, Eisenkasper counts, `trench_every`, enemy health scaling (`max_health × (1 + 0.1 × (floor − 1))`) | Needs a fixed "region level" instead of a climbing floor number |
| Exit → upgrades | `_process` (ELIMINATION exit), the H.Q. `ExitDoor.on_use` → `_offer_upgrades` → `_pick_upgrade` → `next_floor` | Must lead somewhere else (the refuge) |
| Death → base | `_on_player_died` banks tickets (Deep Pockets), best floor, history, trophies → DEAD screen → `go_base` (rebuilds the player and the base) | Must become a checkpoint return |
| Tickets and perks | `save.tickets`, `PERKS`, Quartermaster, Madame Bonzo, Joker lockers, the brutality report, trophy payouts | Unresolved as an RPG currency (U5); keep out of the experiment |
| Per-run state | `taken` upgrades, `events.used_features` (once a run), `fortune`, `start_weapon`, `_run_best_pierce` | Inert in the experiment |
| ELIMINATION finale | `remaining`, the final-kill camera, `Injuries.assess` report | Only on bunker floors; the experiment uses no ELIMINATION |
| Records | `Records.add` on kills, runs, floors | Must not write into the roguelite's save from the experiment |
| The base's door | `game.start_run()` | Must lead back out to the world |

## 5. How a persistent RPG mode can coexist

**Recommended: a subclass plus an entry scene, with inert hooks.**

- `scripts/witzkrieg/witzkrieg_game.gd extends "res://scripts/game/game.gd"` overrides the roguelite decisions:
  - `_on_player_died` returns the player to a checkpoint;
  - `_offer_upgrades` (the exit) takes the player to the refuge;
  - `go_base` goes to the refuge instead;
  - `start_run` begins the experiment.
- GDScript dispatches through the instance, so `game.gd`'s own calls and its signal connections (`player.died.connect(_on_player_died)`) reach the overrides.
- `scenes/witzkrieg_experiment.tscn` (the play_front pattern) instantiates it.
- `game.gd` gains only small hooks whose defaults reproduce today's behaviour exactly (see §8). The roguelite and every existing test use `game.tscn` unchanged.

Rejected alternatives:

- **A mode flag sprinkled through `game.gd`:** more `if` branches in a 1,200-line file the roguelite depends on.
- **A fresh game controller:** too much is wired through `game`. `clowns`, `noise_at`, the spawn functions and the director's `game` reference would all have to be duplicated.

**Saving:** a separate, versioned file (`user://witzkrieg_experiment.json`, `{version: 1, …}`). The roguelite's `clown_save.json` is never read or written by the experiment, so there is no migration risk.

## 6. Regions and optional bunkers

- **A region** is a world built from a fixed seed (and later an authored layout), loaded as the current `_world`, as floors are today. Leaving a region frees it; returning rebuilds it from the same seed. The geometry is therefore stable by construction.
- **Persistent identity** for things in a region:
  - grid cells are stable for a given seed: `Maze.cell_of`, `TrenchMaze` cells, `FrontMaze` top cells and event points;
  - an id such as `region:seed:cell:kind` can key saved state (a looted container, a dead unique enemy, a found bunker).
- **Region seeds must be constants,** not drawn from `game.rng`. Today's layouts depend on how much of the dice earlier floors used (adding bunker Eisenkaspers changed the Front's layout in `test_director`).
- **Optional bunkers:** `Maze.generate(w, d, seed)` already builds a self-contained bunker from a seed, with a route, rooms and doors. An authored entrance in a region (a steel door, `EventDoor`-style) can lead to a bunker built at the pocket position with a seed fixed for that entrance. Its dead enemies and looted containers are recorded by cell id. The original bunker floors are untouched.
- **Transitions** reuse the event manager's fade. Build cost is the constraint:
  - the Front is about 7 s headless (`FrontMaze.timing.total`, logged by `play_front`);
  - bunkers and the legacy trench have not been measured yet.
  - Regions must stay small, or be built once and kept, or both. Respawning **inside** a region should move the player, not rebuild the world.

## 7. Inventory, looting, storage and persistence (for Milestone 2; not built now)

- **Definitions:** a small data file (for example `data/witzkrieg/items.json` or a GDScript `const` table) of approved items only. Stable string ids are kept separate from runtime quantities, in the format the RPG proposal's §6 record requires.
- **Runtime state:** an `Inventory` (a list of `{id, qty}` with a simple capacity; U3 decides the model) on the player, and `Storage` in the refuge. Both are serialised to the versioned save.
- **Corpse looting:**
  - an [E] `use()` target attached to a dead enemy's chest physical bone (the existing duck-typed interaction);
  - contents rolled **once** at death from an identity-specific table (a WitzSoldat's personal effects, an officer's papers, an Eisenkasper's salvage) and kept on the corpse;
  - the logical loot is separate from the visual body, so ragdoll freezing, debris caps or the director's despawn cannot duplicate or delete it, because the loot lives in state, not in the mesh.
- **`MechParts`/`MechDebris`:** cosmetic debris stays cosmetic. Any Eisenkasper salvage is a loot-table entry, not the debris itself.
- **Containers:** `JokerLocker` shows the shape of a world container (a scripted prop with its own state), but it is shot open, not searched. A searchable crate is a new small prop using `BaseUsable`.
- **Ammunition:** reserves are unlimited today. If supplies are to matter (RPG §6 "Supplies"), FpsPlayer needs an optional reserve model, **off by default**. That is a Milestone 2 decision.

## 8. The base as a permanent refuge

`Base` is the strongest candidate:

- It is already a place you wake up in, built in code, with a cot, a door, a map table and a wall of physical trophies.
- Its lights are a few `OmniLight3D`s and bulb strings (`_lights()`), so a "dormant generator → lights restored" restoration is technically simple.

For the refuge:

- **Reuse:** the room, the cot (as the bed/checkpoint), the door (back out to the world), the map table, the lights, the trophy-wall mechanism (for a later collection display).
- **Inert in the experiment:** the Quartermaster, Madame Bonzo, the armoury rack and the ticket prompts. They can stay as dressing with their [E] actions off, or be left out. The owner decides.
- **Adaptation:** a `refuge` flag on `Base`, defaulting to the roguelite base, picks which `BaseUsable`s are built and what the door does. That is a default-inert hook.

The proposal's pumping station is a **narrative** wrapper for the same room. It needs no rebuild until Milestone 4.

## 9. The Battlefield Director for quiet and intense areas

The director and the war already have the controls the three intensity profiles need. They are set
today in `game.next_floor`:

| Control | Today | Dormant (opening) | Contested | Active (as now) |
|---|---|---|---|---|
| `FrontWar` (both lines manned, waves) | on (`knobs.war`) | off | off | on |
| `FrontThreats` (MG nests, artillery) | on | off | off, or the artillery only, far | on |
| `FrontDirector.enabled` / `auto_events` | on | off (authored encounters only) | on | on |
| Director catalogue | every event | none | quiet events only: silhouette, aftermath, dugout, Eisenkasper patrols; no reinforce, parapet, mg_sector or shellfire | every event |
| Eisenkasper opening wave | 4–5 | 0 | 0–1 | 4–5 |
| Ambience | Front battlefield | `TrenchAmbience` distant-war-only | either | Front battlefield |

**How:** an `intensity` dictionary on the game, read at those few points in `next_floor`, where an
**empty dictionary means exactly today's behaviour**. Every existing floor, test and the roguelite
keep their defaults. The director needs no change of its own for "contested": its catalogue
weights can be scaled per event at setup, as its region pacing already does with
`THEIRS_LOUD_SCALE`. Authored encounters (the T-junction soldier) are spawned directly with a
`BattleDuty` PATROL route, with the director off. This is how test scenes already place men.

## 10. A handcrafted opening reusing the trench systems (Milestone 4; not built now)

- **The trench:**
  - `TrenchMaze._layout()` is the only procedural step. Everything after it works from the cell dictionaries: walls, revetments, carve, duckboards, water, dugouts, bridges, sky bake, art and ambience;
  - a subclass (for example `AuthoredTrench extends TrenchMaze`) can override `_layout()` to fill those dictionaries from an authored cell plan (a dugout with a lantern, a T-junction, recesses);
  - the result keeps the whole existing material library and its look;
  - this is the most reusable path, and it does not touch `TrenchMaze`'s own layouts or the Drowned Trenches.
- **The look:** `FrontAtmosphere.make_environment` (overcast haze; dawn or day) plus the ground mist. `TrenchAmbience` for distant war. **Rain does not exist and would be new work:** a particle sheet near the camera, puddle ripples, a rain loop.
- **Gaps for the opening (Milestone 4 decisions, not now):**
  - **the wounded soldier:** no friendly NPC or dialogue presentation exists, and no human-faced soldier model;
  - **starting unarmed and picking up the revolver:** weapon ownership does not exist; every weapon is always available;
  - **the waking-up sequence:** fade from black, then stand. A small camera script; the base already places the player at the cot.

## 11. Risks

| Risk | Why | Mitigation |
|---|---|---|
| `game.gd` is a 1,200-line monolith carrying roguelite assumptions | The experiment's behaviour lives in overrides of a file that changes often | A subclass overriding a few named methods. Hooks are default-inert and each one is covered by a test that today's behaviour is unchanged |
| Build time on region entry | The Front takes about 7 s headless; respawns or region hops that rebuild will feel slow | Respawn inside a region without rebuilding; small regions; measure bunker and legacy-trench builds in Milestone 1 |
| Layout stability | Layouts drawn from `game.rng` shift when any earlier dice change | Fixed constant seeds per region and per bunker entrance |
| Unbounded world state in long sessions | Floors used to be short; corpses, debris and decals accumulate in a persistent region | Existing caps (`MechDebris` 90/24, `GoreBit` 70, Blood's pools) plus a corpse policy for Milestone 2 |
| Quiet areas feeling empty | The director, war and threats are tuned for a crossing; switching them off may leave a void | The owner playtests the "contested" profile at the Milestone 1 gate before anything is built on it |
| Item creep | A past failure the owner named | Registry-first (A7); no item code before an approved record |
| Weapons and ammo | All weapons always available, unlimited reserves | Out of scope for Milestone 1; an optional, off-by-default reserve and ownership model is a later decision |
| Save format | Unversioned flat JSON | A separate, versioned experiment file; the roguelite save is never touched |
| Regressions in the roguelite | Shared code paths | Run test_game, test_objective, test_front, test_director, test_war and test_events after every hook; a test that the roguelite flow is unchanged |

## 12. The smallest reversible RPG prototype

One region, one refuge, one checkpoint, no items:

- **Entry:** a separate entry scene starts the Drowned Front at a fixed seed with a "contested" intensity profile.
- **The objective:** "Find shelter beyond their lines". The existing H.Q. door leads to the existing base, re-dressed as the refuge.
- **Progression:** no kills required, no upgrades, no next floor.
- **Death:** a return to the last checkpoint (the region's entry, then the refuge cot once rested at) without rebuilding the region.
- **The refuge's door** leads back out to the region.
- **Saving:** a separate versioned save records the checkpoint and whether the refuge has been found.
- **The roguelite** is untouched.

Detailed in `MILESTONE_1_PLAN.md`.
