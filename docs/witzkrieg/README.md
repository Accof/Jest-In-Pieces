# Witzkrieg — documentation index

**Witzkrieg** is the working title for a proposed direction for Jest in Pieces: an incremental,
reversible move from the procedural roguelite FPS toward a persistent, semi-open-world
**atmospheric horror action RPG with periods of intense FPS combat**. The roguelite stays playable
throughout. Nothing here is renamed in the code or the project.

Read this index first, then the decision log, before proposing or making any Witzkrieg change.

## Status labels used in these documents

| Label | Meaning |
|---|---|
| **Approved** | The owner has explicitly decided it. Build to it. |
| **Established** | Stated as agreed direction in a supplied document. Treat it as approved creative direction. Details beyond the stated principle are still proposals. |
| **Proposed** | An idea in a supplied document or an assessment. Not approved for implementation. |
| **Unresolved** | An open question that the owner must decide. |
| **Implemented** | Exists in the code, on a named commit. |

The owner's latest explicit decision always wins. If a request conflicts with these documents,
point out the conflict and ask; do not quietly change the direction.

## Documents

| Document | What it is | Status |
|---|---|---|
| [WITZKRIEG_RPG_TRANSITION_PROPOSAL.md](WITZKRIEG_RPG_TRANSITION_PROPOSAL.md) | The direction: vision, pillars, world structure, loop, item governance, refuge, roadmap (Milestones 0–5) | Supplied by the owner, v0.2. Proposed, except where it says approved |
| [WITZKRIEG_OPENING_CHAPTER_PROPOSAL.md](WITZKRIEG_OPENING_CHAPTER_PROPOSAL.md) | The handcrafted opening chapter: awakening, wounded soldier, first encounter, refuge | Supplied, v0.2. Proposed design; pacing clarification approved |
| [WITZKRIEG_NARRATIVE_AND_WORLD_LORE.md](WITZKRIEG_NARRATIVE_AND_WORLD_LORE.md) | The origin of the curse: the excavation, the First Face, world rules | Supplied, v0.1. Section 2 established; the rest proposed |
| [DECISION_LOG.md](DECISION_LOG.md) | Every decision, approved, proposed or unresolved, with its source | Living record |
| [IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md) | Milestone tracking and what has actually been built | Living record |
| [TECHNICAL_ASSESSMENT.md](TECHNICAL_ASSESSMENT.md) | Milestone 0: the existing code assessed against the proposal (reuse, roguelite dependencies, coexistence, regions, persistence, refuge, director, opening, risks) | Milestone 0 output, 2 Dec 2026 |
| [MILESTONE_1_PLAN.md](MILESTONE_1_PLAN.md) | The smallest reversible RPG experiment, with its tests, rollback and the decisions it needs | Approved 2 Dec 2026 (A11) |
| [ART_DIRECTION.md](ART_DIRECTION.md) | The approved reference, the benchmark section and the art pass | Living record |
| [MATERIALS.md](MATERIALS.md) | Timber fidelity and environmental wetness: the blur investigation, the detail and layered wetness system, its controls, the comparisons, the 4K assessment | Approved 3 Dec 2026, on by default (A17) |
| [ATMOSPHERE.md](ATMOSPHERE.md) | The quiet exploration atmosphere: overcast day, mist, rain, sound | Built (A15) |
| [PERFORMANCE.md](PERFORMANCE.md) | Frame time on the M2: the F9 benchmark, its runs and the savings | Built (A18) |
| [OPENING_ENVIRONMENT.md](OPENING_ENVIRONMENT.md) | The authored opening: a faithful reconstruction of the approved reference. Reference analysis, dimensions, camera, scene architecture, the supplied models, stages | Approved (A19). Stages B–C built; **the blockout awaits approval** |

The three supplied documents are kept **verbatim** as delivered (1 December 2026). Change them only
with the owner's explicit creative approval. Record approvals in the decision log rather than
rewriting the proposals.

## Hard rules (from the owner and the supplied documents)

- **No implementation without approval.** Each milestone is planned, approved, built, then reviewed at its gate.
- **Preserve the roguelite.** It remains playable and unchanged by default. The RPG experiment is isolated behind its own entry point or mode.
- **Preserve the Drowned Trenches / Drowned Front intensity.** Never tone it down globally. The quiet opening is a separate, handcrafted place.
- **Item governance is a hard constraint.** Design the use first, then the item. Keep an approved item registry. No speculative items, variants, rarity tiers or recipes. At most 12 new item definitions to begin with, and fewer if possible (RPG proposal §6).
- **No lore expansion** beyond the documents without approval, and no new environments, items, enemies, NPCs, recipes or quests until approved.
- **No project-wide rename** and no speculative architectural rewrite.
- **Commit documentation separately from gameplay changes.**

## Related technical documentation (existing, still authoritative for the systems it describes)

- `README.md` (project root): how to run the game, controls, every system as built.
- `docs/DROWNED_FRONT_*`: the Front's architecture, decisions and tracker; the Battlefield Director.
- `docs/WAR_PLAN.md`, `docs/EXPERIMENTAL_BATTLE.md`: the two-sided war on the Front.
- `docs/BUNKERS.md`: the procedural bunker floors.
- `docs/DIRECTION.md`: the earlier direction note (27 Nov: "a cursed war"). Witzkrieg builds on it and does not replace it.
- `docs/EISENKASPER.md`, `docs/MAXIM.md`, `docs/SNIPER_MISSION.md` and the rest: individual features.
