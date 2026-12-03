# Witzkrieg — decision log

What has been decided, what is only proposed, and what is open. Every entry gives its source.
Only the owner (Andrew) approves. When a decision is made, move it to **Approved**, giving the date
and the owner's words where possible. Never move an entry by inference.

Sources: **RPG** = `WITZKRIEG_RPG_TRANSITION_PROPOSAL.md`, **OPEN** =
`WITZKRIEG_OPENING_CHAPTER_PROPOSAL.md`, **LORE** = `WITZKRIEG_NARRATIVE_AND_WORLD_LORE.md`,
**Brief** = the owner's handover message of 2 December 2026.

## Approved

| # | Decision | Date | Source |
|---|---|---|---|
| A1 | Witzkrieg is an **atmospheric horror action RPG with periods of intense FPS combat**, not a relentless FPS with RPG systems attached. | 1–2 Dec 2026 | RPG §2 "Approved atmosphere and combat pacing"; Brief |
| A2 | **Preserve the Drowned Trenches** as an intense battlefield experience, kept for the appropriate (active) areas of the world. Do not reduce its intensity globally or overwrite it. | 1–2 Dec 2026 | RPG §2, OPEN §2; Brief |
| A3 | **The opening chapter is a separate, handcrafted experience**, not a modified or toned-down Drowned Trenches. | 1–2 Dec 2026 | OPEN §2; Brief |
| A4 | The player first **awakens in a quiet, muddy trench**: rain, mist and distant battlefield sounds. Exploration, isolation and uncertainty come before combat. No immediate enemies, combat waves or automatic escalation. | 1–2 Dec 2026 | OPEN §2–3A; Brief |
| A5 | Gameplay is introduced **gradually**: the wounded soldier, then getting his revolver, then a single isolated enemy encounter. | 1–2 Dec 2026 | OPEN §3C–D; Brief |
| A6 | Intensity is described by **three conceptual profiles**: dormant war zones, contested territories and active war zones. They need not be separate technical modes. Tension and combat intensity are distinct. There is no fixed encounter timer, and regions are not required to escalate. | 1 Dec 2026 | RPG §2 table |
| A7 | **Item governance is a hard constraint:** design the use first and the item second. Keep an explicit approved item registry. No speculative items, variants, rarity tiers, recipes or placeholder loot. Every item needs the full approval record (RPG §6). | 1 Dec 2026 | RPG §6 (the owner named uncontrolled item proliferation as a past failure) |
| A8 | **Transition rules:** it is incremental and reversible, and the roguelite is preserved and stays playable. The RPG experiment is isolated behind a separate entry point or mode. No project-wide rename and no speculative architectural rewrite. Documentation is committed separately from gameplay. Each milestone stops at a gate for owner approval. | 1–2 Dec 2026 | RPG §9, §13; Brief |
| A9 | **For now:** no gameplay implementation; no new environments, items, enemies, NPCs, crafting recipes or quests; no independent lore expansion. | 2 Dec 2026 | Brief |
| A11 | **Milestone 1 approved** as planned in `MILESTONE_1_PLAN.md`, with the recommendations to decisions A–F and H: (A) the Drowned Front at a fixed seed under a "contested" intensity profile; (B) the refuge is the existing base, its roguelite stations kept as inert dressing; (C) dying returns the player to the checkpoint with the region left as it is; (D) all weapons and unlimited reserves, as now; (E) a dev entry scene only, not on the title screen; (F) the work goes on a new branch, cut from `main` once the documentation is on `main`; (H) the refuge is reached through the enemy's H.Q. door. Andrew: "I'll go with all your stated recommendations. EXCEPT I still want to have stats for rpg lifetime records." | 2 Dec 2026 | Owner |
| A12 | **(G, amended by the owner)** The RPG keeps **its own lifetime records** (the same stats as the roguelite's chalkboard), stored in the RPG's own save and never mixed with the roguelite's. | 2 Dec 2026 | Owner |
| A13 | The Witzkrieg documentation goes on `main` before the new branch is cut. It was first committed to `experimental/battle`; `main` was fast-forwarded to include it. | 2 Dec 2026 | Owner |
| A14 | **(E, changed by the owner at the gate)** The experiment is on the title screen: "Witzkrieg (experiment)" opens it, with its own menu (Continue, Start over, Graphics, Back to Jest In Pieces, Quit). Andrew: "you need to add a menu option to play this. I'm not using terminal commands." Supersedes the dev-scene-only part of A11. | 2 Dec 2026 | Owner |
| A16 | **The approved visual reference and the environmental art pass** (owner): `reference/witzkrieg_trench_reference.png` is the primary approved reference for Witzkrieg's trenches: brightness, palette, materials, composition and depth. The environment is cold, wet, abandoned, oppressive, eerie, historically grounded, claustrophobic, cinematic and rich without clutter, on an overcast rainy day that is never night. It has timber retaining walls, sandbags, decorative wire, saturated mud, wet timber and duckboards, natural standing water, warm lanterns as contrast rather than lighting, composed props suggesting earlier occupation, and the war's distant presence. The work is a representative 30–50 m benchmark section first, with **no expansion until it is approved**. The Drowned Front battlefield and the roguelite are preserved. Built in `ART_DIRECTION.md`. | 2 Dec 2026 | Owner |
| A17 | **Timber fidelity and environmental wetness** (owner, material milestone): fix the blurry timber from the existing 2K assets first (no 4K assumed), with shared detail textures along the grain and a layered wetness (absorbed, film, pooled, runoff, sheltered) evaluated against the approved reference; no darkening of the environment; a controlled five-way comparison and trench views before the materials are applied throughout; stop for visual approval. Built in `MATERIALS.md`. **Approved by the owner 3 Dec 2026** ("a good improvement… approve that for now"): on by default. | 2–3 Dec 2026 | Owner |
| A18 | **Frame-time savings** (owner, 3 Dec 2026, after ~13 fps on the M2): the walls cut at their posts in the mesh rather than by a shader `discard` (no change to the look); the sun's soft-shadow size 0 with blur (was 14°); shadows on the nearest lantern only. Andrew: "yeah go with the extra savings too". Measured with the F9 benchmark; built in `PERFORMANCE.md`. Also found: the saved graphics settings were at 100 % render scale; the project default (75 %, FSR 1) was restored by Andrew. | 3 Dec 2026 | Owner |
| A19 | **The authored opening approved to proceed** (owner, 3 Dec 2026, on `OPENING_ENVIRONMENT.md`): Stages B and C, stopping at the blockout. Decisions: (U17) **try the field of view change**: the experiment's camera at the reference's ~60° vertical, adjustable, the roguelite unchanged; (U18) **real-sized props**; (U19) local darkening low in the trench, agreed, "don't overdo it, I think we've gone dark enough so far"; (U20) **the revolver for now**, until the later stages are planned; (U21) **no airship**. Andrew supplied the shovel, a supply chest (the crates), a hurricane lantern and a ruined stone church. | 3 Dec 2026 | Owner |
| A20 | **The opening's architectural blockout approved** (owner, 3 Dec 2026: "looks good. continue"): the proportions, wall profiles, plan and reference camera of `OPENING_ENVIRONMENT.md` §20 are the reference for Stages D onwards. | 3 Dec 2026 | Owner |
| A15 | **The quiet exploration atmosphere** (owner, after playing Milestone 1): "Quiet exploration does not mean nighttime combat with fewer enemies. The intended experience is a lonely, atmospheric WWI trench during an overcast, rainy day." Overcast diffuse daylight, comfortably playable without a torch; mist is a fundamental requirement (clear foreground, contrast lost with distance, far sections gone); persistent rain, a convincingly wet environment; a soundscape of rain, wind, timber and a far-off war. The RPG's atmosphere is independently configurable; the Drowned Front's intense presentation is not changed. A small atmosphere test area with no combat comes first. Built in `ATMOSPHERE.md`. | 2 Dec 2026 | Owner |
| A10 | Documentation is kept in `docs/witzkrieg/`: the three proposals plus this log, the index and the status tracker. The root `CLAUDE.md` points future sessions to it. | 2 Dec 2026 | Brief |

## Established creative direction (stated as agreed in the supplied documents)

These are the documents' "established" premises. The principle is settled, but its specifics are
still proposals.

| # | Direction | Source |
|---|---|---|
| E1 | An **alternative WWI** universe, cursed by malevolent carnival jesters to fight an **eternal war**. | RPG §3, LORE §2 |
| E2 | The ordinary corrupted soldiers are victims or instruments of the curse. They are distinct from the entities responsible for it. The player is not obliged to fight for either army. | RPG §3, LORE §6 |
| E3 | The curse originates in a **wartime tunnelling excavation beneath No Man's Land**. Soldiers bring back an ancient cursed jester mask, **the First Face**. | LORE §2 |
| E4 | The player learns the story **through evidence and exploration**, not through an opening exposition. | LORE §2, §9 |
| E5 | The RPG direction emphasises exploration, meaningful loot, optional bunkers and a persistent refuge. | LORE §2, RPG §4–8 |
| E6 | Opening beats (OPEN §8): awakening in a muddy trench with rain, mist and distant fighting; exploration; the wounded soldier directs the player away from the front and gives the revolver; the first enemy crosses a T-junction; the first corpse looting; the eventual refuge. | OPEN §8 |

## Proposed (not approved for implementation)

| # | Proposal | Source |
|---|---|---|
| P16 | ~~Proposed~~ Approved 3 Dec (A19). **The authored opening, reconstructed from the reference** (owner's master brief, 3 Dec 2026): a dedicated deterministic scene (`WitzkriegOpening`), not the maze; the dimensions, wall profiles and reference camera measured from the reference; development overlay and capture tools; the staged plan A–I with gates at the proposal, the blockout (C), the final look (H) and making it the new-game start (I). | `OPENING_ENVIRONMENT.md` |
| P1 | The working title "Witzkrieg" as the public name. Branding and trademark clearance are pending. | RPG header, §9, §12 |
| P2 | The protagonist: an unidentified soldier with blank tags and free will. "The Unmarked" as a name for rare lucid people. | RPG §3, LORE §8 |
| P3 | The refuge: a forgotten headquarters beneath an old pumping station, reached by a key from the wounded soldier. | RPG §3, OPEN §3H, LORE §8 |
| P4 | Chapter title "The Forgotten Soldier"; a duration of about 20–30 minutes; the wounded soldier's dialogue; the key and map; the first loot (ammunition, a Trench Service Medal, an optional military order); placement of the battlefield reveal; refuge layout and checkpoint rules. | OPEN §8 |
| P5 | Regions: the Forgotten Village (first expansion candidate), the Forgotten Pumping Station; future concepts (Deadwood, Ironworks, Abandoned Carnival, Last Railway, Drowned Lowlands, Field Hospital, Citadel). | RPG §4 |
| P6 | The core loop: prepare at the refuge → explore → discover → collect → return → store, display or restore → unlock → explore again. | RPG §5 |
| P7 | Death returns the player to a checkpoint, with committed progress retained. | RPG §5 |
| P8 | Corpse and container looting through a compact interface, contents generated once and kept. | RPG §7 |
| P9 | Refuge facilities: initially a bed/checkpoint, storage and a collection display; the generator and lighting as the first restoration candidate; later the workshop, armoury, radio, archive, medical station and NPC quarters. | RPG §8 |
| P10 | Lucid NPC roles: Quartermaster, Tinkerer, Archivist, Wanderer, Madame Bonzo. Antagonists: Ringmaster, Puppeteer, Toymaker, Harlequin. | RPG §3 |
| P11 | Illustrative items in the documents (medals, helmets, dynamo, watch, music box, lore documents). These are **not** item definitions. | RPG §6, LORE §10 |
| P12 | The curse chronology (Discovery → Eternal performance); 1916 as the excavation year; the excavation as a late-game destination. | LORE §3, §5, §11 |
| P13 | The milestone roadmap 0–5 and its gates. | RPG §10 |
| P14 | The technical direction: a data-driven item registry with stable IDs; a versioned save format with explicit state ownership. | RPG §9 |
| P15 | ~~Milestone 1 plan~~ Approved 2 Dec 2026 (A11, A12). | Milestone 0 |

## Unresolved (the owner decides)

| # | Question | Source |
|---|---|---|
| U1 | The protagonist's exact origin and relationship to the excavation. | RPG §12, LORE §13 |
| U2 | The death penalty: what happens to carried loot (lost, recoverable or kept). | RPG §5, §12 |
| U3 | The inventory capacity model. | RPG §7, §12 |
| U4 | Enemy and container respawn rules ("controlled replenishment"). | RPG §12, LORE §7 |
| U5 | Currency: whether tickets survive. | RPG §12 |
| U6 | The first restoration (generator?) and the first collection (medals or helmets?), with their exact items and rewards. | RPG §12 |
| U7 | Equipment progression. There is no approved upgrade tree. | RPG §12 |
| U8 | The legacy roguelite's long-term status. | RPG §12 |
| U9 | Whether gameplay pauses while looting (proposed: the world continues). | RPG §7 |
| U10 | The curse's deeper origin, the First Face's whereabouts, the jesters, the endings. | LORE §13 |
| U11 | The wounded soldier's identity and fate. | OPEN §8 |
| U12 | The exact geography of the opening and the region topology. | OPEN §8, RPG §12 |
| U14 | Region seeds: fixed constants per region and per bunker entrance (recommended by the assessment, because today's layouts shift with earlier dice). | Milestone 0 assessment §6 |
| U15 | Rain: none exists. It is new atmosphere work for the opening (Milestone 4). | Milestone 0 assessment §10 |
| U16 | The wounded soldier needs a friendly NPC presentation and a human-faced soldier model; neither exists. | Milestone 0 assessment §10 |
| U17 | ~~**Field of view for the opening.** The reference measures about 60° vertical; the player camera is 80° vertical (112° horizontal). Match at a 60° reference camera (recommended), change the game's FOV, or distort the geometry (not recommended).~~ Decided: A19 (try the FOV change). | `OPENING_ENVIRONMENT.md` §19 |
| U18 | ~~Prop scale at the player's 1.65 m eye: the reference's props measure about 10 % large. Real-sized props (recommended) or scaled to match.~~ Decided: A19 (real-sized props). | `OPENING_ENVIRONMENT.md` §19 |
| U19 | ~~Darkness low in the trench: matching the reference (darkest 5 % at 0.05, lower half 0.14) means less ambient light and fog low down, against A17's "do not darken". Proposed: locally, never by global exposure.~~ Decided: A19 (locally, not overdone). | `OPENING_ENVIRONMENT.md` §14, §19 |
| U20 | ~~The unarmed start: a minimal unarmed state for the opening, or the revolver until the wounded-soldier beat exists.~~ Decided: A19 (the revolver for now). | `OPENING_ENVIRONMENT.md` §17 |
| U21 | ~~The airship in the reference: a distant silhouette (no narrative weight) or left out.~~ Decided: A19 (no airship). | `OPENING_ENVIRONMENT.md` §16 |
