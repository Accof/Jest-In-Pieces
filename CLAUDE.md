# CLAUDE.md — instructions for development sessions

Jest in Pieces: a gory WW1 clown horror FPS in Godot 4.7.2 (Forward+, Jolt). Everything is
GDScript and builds itself in code. `README.md` is the authoritative description of every system
as built, with controls and how to run each scene. Feature notes are in `docs/`.

## Witzkrieg: the proposed future direction (read first for any direction or RPG work)

The project is exploring an incremental, reversible move toward a persistent, semi-open-world
atmospheric horror action RPG, working title **Witzkrieg**. Before proposing or changing
anything that touches that direction:

1. Read `docs/witzkrieg/README.md` (the index and the hard rules).
2. Read `docs/witzkrieg/DECISION_LOG.md`. Only what is listed under **Approved** (or
   **Established**, for creative premises) may be treated as decided. Everything else in the
   proposals is a proposal.
3. Check `docs/witzkrieg/IMPLEMENTATION_STATUS.md` for the current milestone and its gate.

Non-negotiables while this is in progress:

- **The roguelite stays playable and unchanged by default.** Any RPG work goes behind its own entry point or mode.
- **The Drowned Trenches / Drowned Front keep their intensity.** The quiet opening is a separate, handcrafted place, not a toned-down battlefield.
- **No implementation without the owner's approval** of the milestone's plan. Stop at each milestone gate.
- **Item governance:** no item exists without an approved purpose and consumer, and it is recorded in the approved registry. Never generate items, variants, rarity tiers or recipes speculatively.
- **No lore expansion**, no new regions, enemies, NPCs or quests, no project-wide rename and no speculative rewrites without approval.
- Commit documentation separately from gameplay changes. Record each approved decision in the decision log.

## Working conventions (standing)

- **Report honestly:** what was checked, what was not, what failed. Passing headless tests do not establish visual quality: render and look.
- **No regressions:** run the tests for anything a change touches. Known long-standing failures: test_klapper's "meat and bone inside". Note any flaky checks rather than hiding them.
- **Keep the docs current:** the feature's `docs/*.md` and, where one exists, the matching claude.ai project doc (`claude/<name>.md`).
- **Git:** the repository lives on the owner's Mac (`~/ClownShooter`). Commit there. Pushing is the owner's (the session's shell on the Mac cannot push). Never commit the Mac's `project.godot`. `_to_delete/` is git-ignored scratch for the owner to clear.
- Commit messages end with the session's attribution lines.

## Running

```
godot --path . --import                                              # after new assets or class names
godot --headless --fixed-fps 60 --path . res://scenes/test_<name>.tscn   # a headless test (prints "<NAME>: n failed")
godot --path . res://scenes/play_front.tscn -- [seed=N] [god]        # the Drowned Front straight in
godot --path . res://scenes/eisenkasper_test.tscn -- [auto=all]      # a feature's test scene
```

The tests use their own save (`user://clown_save_test.json`) and never touch the player's.
