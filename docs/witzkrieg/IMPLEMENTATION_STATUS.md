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
| Recent test results | test_eisenkasper 42/42; test_game, test_objective, test_events, test_locker, test_front, test_war, test_death, test_grenade, test_dismember, test_director pass; test_klapper fails one long-standing check ("meat and bone inside") |

## Milestones

| Milestone | Scope (RPG proposal §10) | Status |
|---|---|---|
| **0 — Proposal and repository assessment** | Commit the documents; assess the code; propose the smallest reversible Milestone 1 | **Complete** (`baa8d5c`, `76cb184`; reviewed and the plan approved 2 Dec 2026) |
| **1 — RPG exploration experiment** | Isolated entry point, continuous exploration objective, reachable refuge, minimal checkpoint, the roguelite unchanged; (A12) its own lifetime records | **Approved, in progress** on `witzkrieg/m1` |
| 2 — Minimal looting and persistence | A tiny approved item registry, one corpse source, one container source, inventory, storage, save/load | Not started |
| 3 — One meaningful reward loop | One restoration and one small collection display | Not started |
| 4 — Authored opening and optional interior | The handcrafted quiet opening, finding the shelter, one optional bunker or ruin | Not started |
| 5 — Evaluate direction | Adopt, keep both, revise or revert | Not started |

## Implemented Witzkrieg features

None. The game is unchanged by Witzkrieg work so far.

## Change history

| Date | Commit | Change |
|---|---|---|
| 2 Dec 2026 | `baa8d5c` | Milestone 0, part 1: the three proposals committed under `docs/witzkrieg/`; index, decision log, status; root `CLAUDE.md` created |
| 2 Dec 2026 | `76cb184` | Milestone 0, part 2: technical assessment and Milestone 1 plan (documentation only) |
| 2 Dec 2026 | (this commit, on `main`) | Milestone 1 approved (A11–A13): decisions recorded; `main` fast-forwarded to carry the documentation |
