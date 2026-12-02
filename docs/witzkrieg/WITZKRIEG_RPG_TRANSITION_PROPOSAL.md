# WITZKRIEG
## RPG transition and game direction proposal

**Status:** Proposed — subject to owner approval  
**Version:** 0.2  
**Date:** 1 December 2026  
**Working title:** Witzkrieg (formerly Jest in Pieces)  
**Suggested repository path:** `docs/witzkrieg/WITZKRIEG_RPG_TRANSITION_PROPOSAL.md`

> This document is a design reference, not blanket authorisation to implement its contents. The project owner approves scope and design decisions before each implementation milestone. Proposed names, story details, quantities and mechanics are not final canon unless explicitly approved.

## 1. Executive summary

Jest in Pieces has evolved from a procedural horror FPS roguelite into a project with a distinctive battlefield, memorable enemies and considerable potential for environmental storytelling. Its current sequential floor structure may no longer be the best vehicle for that world.

The proposal is to explore a transition towards a persistent, semi-open-world first-person horror action RPG under the working title **Witzkrieg**. The player explores a cursed alternative First World War, discovers optional underground locations, scavenges meaningful objects, restores a refuge and gradually uncovers the nature of an eternal conflict.

The transition should be incremental and reversible. Existing combat, enemies, environments and procedural bunker technology are valuable foundations, not disposable prototypes. Validate the new gameplay loop before committing to a full conversion.

## 2. Creative vision

**Every war ends. Except this one.**

An alternative WWI universe has been warped by malevolent carnival jesters. Opposing armies are trapped in an eternal conflict, unable to achieve victory or lasting peace. The battlefield is a stage, the soldiers its unwilling performers, and death is merely an intermission.

The player is an anomalous individual who can act independently of the curse. They begin with little knowledge of their identity or surroundings. Survival gradually gives way to exploration, discovery, restoration and an attempt to understand or escape the world.

### Design pillars

- **Atmosphere:** oppressive landscapes, distant activity, fog, silence, industrial machinery and restrained carnival horror.
- **Exploration:** curiosity and landmarks motivate movement, not mandatory enemy elimination.
- **Meaningful scavenging:** every obtainable item has an intentional function, collection purpose or narrative significance.
- **Persistent progress:** the player retains meaningful accomplishments and develops a refuge over time.
- **A living world:** the war continues independently of the player; encounters need not revolve around them.
- **Physical identity:** collected objects, restored facilities and distinctive enemies are visible in the world rather than existing solely as menu statistics.
- **Mystery:** explain the rules gradually through discoveries; avoid exposition-heavy opening sequences.

### Approved atmosphere and combat pacing (1 December 2026)

Witzkrieg is an atmospheric horror action RPG with periods of intense FPS combat, not a relentless FPS with RPG systems attached. Preserve the existing fast-paced Drowned Trenches experience for active battlefields. Do not make it the default experience or the opening chapter.

Use three conceptual intensity profiles, not necessarily separate technical modes:

| Profile | Experience |
|---|---|
| Dormant war zones | Isolation, rain and mist where appropriate, distant fighting, sparse encounters, exploration and discovery. The opening belongs here. |
| Contested territories | Intermittent encounters, quiet intervals, scavenging and environmental storytelling. |
| Active war zones | Existing Drowned Trenches-style sustained combat and battlefield spectacle, reserved for appropriate areas. |

Tension and combat intensity are distinct: quiet exploration can be frightening without enemies constantly appearing. Allow sustained quiet intervals and gradual escalation. Do not impose a fixed encounter timer or require every region to escalate into battle. Preserve the current intense battlefield as a separate experience; create a distinct handcrafted opening using shared assets and systems.

### Non-goals

Do not build a vast empty seamless world, a generic survival crafting simulator, a loot treadmill, an MMO-style quest hub or a complex statistical RPG simply because those systems are common in the genre. Hunger, thirst, durability, procedural item affixes, elaborate skill trees and extensive dialogue systems are out of initial scope.

## 3. Narrative framework

### Established premise

The world is cursed to fight an eternal war by evil carnival jesters. Its visual and technological identity is an alternative WWI. The ordinary corrupted soldiers are distinct from the entities responsible for the curse. The player is not obliged to fight for either army.

### Proposed protagonist

The player awakens in the mud with no clear memory of their identity. Their uniform lacks recognisable insignia and their identification tags are blank. They appear to be an ordinary soldier, but retain independent thought and free will. Other rare individuals may share this condition; **the Unmarked** is a proposed name for them.

The exact origin of the player, whether they were born in this universe, whether they have lived through previous cycles and why they resist the curse remain deliberately unresolved. Do not establish a modern-world portal, chosen-one mythology or definitive backstory without approval.

### Proposed opening

1. Awaken unarmed in a muddy trench under an overcast sky, persistent rain and thick mist. Hear distant battles and artillery, not immediate combat.
2. Explore the quiet trench freely, with no mandatory waves or immediate enemies.
3. Find a wounded lucid soldier in a dugout. He directs the player away from the front towards a refuge and provides his revolver. Key, map and exact dialogue remain proposals.
4. Encounter a single corrupted soldier crossing a misty T-junction. Introduce combat and corpse looting without triggering a larger battle.
5. Continue exploring, gradually revealing the wider war without forcing a major battle. The pumping station and underground headquarters remain proposed locations.
6. Discover the refuge, gain access to basic storage and a checkpoint, and begin wider exploration.

See [Opening Chapter Proposal](WITZKRIEG_OPENING_CHAPTER_PROPOSAL.md) for authored pacing and [Narrative and World Lore](WITZKRIEG_NARRATIVE_AND_WORLD_LORE.md) for the First Face and curse origin.

The base is earned through discovery rather than presented as a pre-existing menu hub. The existing base scene should be assessed for adaptation before building a replacement.

### Other survivors and antagonists

Other lucid people should be uncommon. Proposed roles include the Quartermaster (trade), Tinkerer (workshop), Archivist (collections and history), Wanderer (information) and the ambiguous Madame Bonzo (supernatural curiosities). Reuse existing characters where possible. Recruitment, dialogue and schedules are later features, not requirements for the first prototype.

Potential principal antagonists include the Ringmaster, Puppeteer, Toymaker and Harlequin. Their identities, relationships and regions are not approved canon. Ordinary soldiers are victims or instruments of the curse, not necessarily its architects.

### World rules to validate

- The war perpetuates itself and enemy populations can replenish.
- Certain places are overlooked by the curse, allowing persistent refuges.
- Physical objects can survive the cycle and preserve evidence of forgotten lives.
- Time may behave inconsistently, allowing impossible dates and histories.
- The player's persistence and respawn rules must be compatible with the eventual narrative.

A possible late revelation is that the player has occupied the refuge before. Preserve this as an option, not a committed plot twist. The excavation and First Face are established in the companion lore proposal; the artefact’s deeper origin and endings remain open.

## 4. World structure

Prefer large interconnected regions with authored landmarks and selective procedural content over a single enormous seamless map. Regions should have distinct visual identities, traversal rhythms and reasons to revisit them.

| Region | Identity and purpose | Status |
|---|---|---|
| Opening trench | Separate handcrafted, rainy, misty and isolated introduction | Approved creative direction |
| Drowned Trenches | Existing intense active battlefield | Existing foundation; preserve |
| No Man's Land | Open, mist-covered landscape with ongoing battlefield activity | Existing foundation |
| Forgotten Village | Ruined houses, church, cellars, abandoned belongings | First expansion candidate |
| Forgotten Pumping Station | Entrance to persistent underground refuge | Opening candidate |
| Deadwood | Shattered forest, isolation and obscured landmarks | Future concept |
| Ironworks | Industrial ruins, mechanical history and salvage | Future concept |
| Abandoned Carnival | Distorted rides, mirrors and supernatural mysteries | Future concept |
| Last Railway | Freight yards, abandoned trains and cargo | Future concept |
| Drowned Lowlands | Flooded farmland, walkways and isolated ruins | Future concept |
| Field Hospital | Intimate horror, medical supplies and records | Future concept |
| Citadel | Distant landmark and possible late-game destination | Future concept |

The first prototype should use the existing trenches, No Man's Land, a modest refuge approach and one small explorable ruin or village section. Do not build all listed regions. Existing procedural bunkers become optional discoverable interiors, potentially with authored entrances, persistent identities and curated rewards. Their generation and persistence rules need investigation.

Preserve the Battlefield Director, established fog and materials, enemy identity, survival objectives and existing atmosphere. Avoid turning every location into an arena. Quiet areas and discoveries are as important as encounters.

## 5. Core gameplay loop

Prepare at refuge → explore → discover locations and encounters → collect useful objects → return to refuge → store, display, trade or restore → unlock further opportunities → explore again.

The player should be able to leave encounters, bypass optional interiors and return to previously discovered locations. Progression should be driven by meaningful discoveries and objectives rather than automatic floor completion.

Death should no longer automatically erase all progress in the RPG experiment. Initially use a simple checkpoint return with retained committed progress. Whether carried loot is lost, recoverable or retained is an explicit later design decision; do not implement punitive extraction rules by default.

## 6. Loot and item design governance

The project owner has explicitly identified uncontrolled AI-generated item proliferation as a previous failure. This is a hard design constraint.

**Design the use or reward first; design the item second.** No item may be implemented merely because it sounds interesting, fits a rarity tier or might become useful later.

### Item categories

| Category | Required purpose |
|---|---|
| Supplies | Immediate, implemented player need, such as recovery or existing ammunition replenishment |
| Materials | A named, approved restoration or upgrade with an implemented consumer |
| Collectibles | A defined collection, physical display, and meaningful completion reward or documented discovery |
| Curiosities | A specific interaction, secret, ability or narrative consequence |
| Historical artefacts | A concrete piece of world history, clue or location discovery |

Weapon parts may exist as abstract game resources only when an approved in-game equipment progression system actually consumes them. Do not create detailed real-world assembly systems or a catalogue of unused parts.

### Mandatory item approval record

Every item proposal must include:

- Stable ID, display name, category and description.
- Specific player-facing purpose and implemented consumer or collection.
- Acquisition source and eligibility; why that source makes sense.
- Rarity rationale and whether acquisition is random, guaranteed or unique.
- Stackability, duplicate handling, storage and persistence rules.
- Physical asset or icon requirement.
- Narrative significance, if applicable.
- Acceptance test demonstrating the purpose works end to end.
- Owner approval status.

Maintain an explicit approved item registry. No automatic generation of additional items, variants, rarity tiers or recipes. No placeholder item definitions in production loot pools. No expansion without a documented reason and approval.

### Initial scope

Start with a maximum of 12 approved new item definitions, excluding existing equipment and ammunition types. This is a proposed ceiling, not a target to fill. The first functional slice may need only three to five new items. Do not commit to a 40-item catalogue until the small slice is proven enjoyable.

### Rarity and collections

Rarity is intrinsic to the object, not a random colour applied to interchangeable variants. Common objects should be recognisable and useful; rare objects should be memorable. Important unique discoveries should have authored or otherwise bounded acquisition routes rather than requiring endless farming. Do not finalise drop percentages before playtesting.

Medals, ribbons and helmets should have distinct identities, fictional histories and collection slots. Use fictional insignia appropriate to the world. Duplicates must have an explicit policy (trade, leave behind or other approved use). Physical displays should reflect deposited collections. Completion rewards can reveal locations, archives or secrets instead of arbitrary statistical bonuses.

### Illustrative candidates — NOT approved item definitions

| Candidate | Intended source | Purpose prerequisite |
|---|---|---|
| Trench Service Medal | Infantry personal effects | Defined medal collection and display |
| Endless Service Medal | Unusual officer or authored discovery | Evidence of impossible service duration; collection milestone |
| Order of Iron | Mechanical enemy wreckage | Mechanical decorations collection |
| Golden Jester | Unique authored location | Significant discovery or collection conclusion |
| Regimental helmet | Appropriate fallen soldier | Identifiable helmet collection slot |
| Industrial dynamo | Abandoned machinery | Actual refuge generator restoration |
| Watch That Never Stops | Authored officer quarters | Specific approved supernatural interaction |
| Last Waltz music box | Hidden discovery | Approved carnival-related clue or interaction |

Do not add these until their prerequisites are approved. Avoid multiple interchangeable scrap types. Existing ammunition and supplies should be reused where appropriate.

## 7. Corpse and environmental looting

Introduce an interaction with eligible fallen enemies and selected world containers. Loot should reflect enemy identity and location, not a universal random pool. Infantry may carry personal effects; officers may carry decorations or documents; mechanical enemies may yield approved salvage. Not every corpse needs valuable loot.

The initial interface should be compact and support individual pickup, capacity checks and optionally take-all. Use the existing interaction and input architecture where possible. Whether gameplay pauses during looting is a design decision; the proposed default is that the world continues.

Generate a corpse's contents once and retain its state for its lifetime. Reopening it must not reroll or duplicate contents. Separate visual ragdoll/debris lifetime from logical loot ownership. Eisenkasper's detachable components may eventually support collection, but cosmetic fragments are not automatically inventory items. Prevent double awards through corpse and debris interactions.

Do not implement a complex grid inventory or weight simulation before demonstrating that basic inventory and storage are enjoyable. Choose a simple initial capacity model and document it.

## 8. Refuge and progression

The refuge is a permanent place of safety and a visible record of the player's journey. It should gradually become functional and personal, contrasting with the hostile world outside.

| Facility | Proposed functional reward | Priority |
|---|---|---|
| Bed/checkpoint | Rest and persistent return point | Initial |
| Storage | Deposit and retrieve collected objects | Initial |
| Collection display | Physical representation of discovered medals or helmets | Initial slice |
| Generator | Visible restoration of lighting and power | First restoration candidate |
| Workshop | Approved equipment or facility improvements | Later |
| Armoury | Persistent equipment storage and display | Later |
| Radio | Discover transmissions and locations | Later |
| Archive | Interpret artefacts and unlock discoveries | Later |
| Medical station | Defined recovery function | Later |
| NPC quarters | Support a small number of recruited survivors | Later |

The current game does not yet have a sufficiently defined set of upgradeable objects to justify a large crafting economy. Treat that as a design dependency, not a gap to fill with speculative loot.

Potential exploration equipment includes a lantern, backpack, gas mask for fictional contaminated zones, radio and supernatural relic detector. Each requires an approved gameplay need and a corresponding environment or interaction. Do not implement equipment just to consume materials. Avoid arbitrary upgrade trees and percentage bonuses as default progression.

The first restoration should be a single complete loop: discover a missing object, return it to the refuge, restore a facility, see the physical change and gain a real benefit. A generator restoring lights is a strong candidate, provided the existing base supports it. A crafting menu is not required for this first loop.

## 9. Preservation and technical direction

The current project is a Godot FPS with existing enemies, combat, ragdolls, mechanical damage, procedural bunkers, trenches and base functionality. Exact current code, engine version, scene paths and persistence architecture must be verified in the repository before implementation.

| Existing capability | Proposed reuse |
|---|---|
| Procedural bunker floors | Optional underground locations; preserve original mode |
| Existing base and NPCs | Adapt into persistent refuge |
| Tickets and rewards | Review as possible economy; do not assume final currency |
| Armoury and upgrades | Assess for persistent progression |
| Carnival Curse | Potential future supernatural progression |
| Trophy displays | Foundation for physical collections |
| Battlefield Director | Assess configurable regional intensity and authored encounter control; preserve existing active battlefield behaviour |
| Enemy models, AI and animations | Preserve existing behaviour and ongoing improvements |
| Survival objectives | Reuse for selected regional objectives |

Before code changes, record the current branch, commit, working-tree state and relevant tests. Preserve a recoverable baseline without overwriting existing tags or unrelated work. The RPG experiment should be isolated behind a separate entry point or mode until approved. Do not delete the roguelite, rename all internal identifiers or perform a global architectural rewrite. Witzkrieg is a working title; public branding and trademark clearance are unresolved.

Use data-driven item definitions and stable IDs consistent with the project's conventions. Separate immutable item definitions from runtime quantities and ownership. Establish a versioned save format and explicit state ownership for inventory, storage, collection progress, facility state and visited locations. Avoid premature abstractions. Determine migration and compatibility requirements from the actual project.

## 10. Incremental delivery roadmap

### Milestone 0 — Proposal and repository assessment

Commit this proposal as documentation only. Inspect the current project and produce a concise implementation assessment covering existing systems, reusable scenes, persistence, dependencies, risks and suggested first changes. Assess whether the Battlefield Director supports regional intensity, quiet authored sections and isolated encounters without changing legacy defaults. No gameplay implementation without approval. Record unanswered design questions separately.

### Milestone 1 — RPG exploration experiment

Create an isolated playable entry point using existing battlefield assets. Establish a continuous exploration objective and a reachable refuge. Disable mandatory floor progression only within the experiment. Add a minimal checkpoint and demonstrate that the original mode remains playable. Do not build new regions at scale.

**Gate:** owner plays the experiment and approves the basic world flow.

### Milestone 2 — Minimal looting and persistence

Approve a tiny item registry. Implement one corpse source, one environmental source, basic inventory, refuge storage and save/load. Reuse existing supplies where possible. No general crafting system.

**Gate:** the player can discover, take, deposit, retrieve and reload approved items without loss or duplication.

### Milestone 3 — One meaningful reward loop

Implement one approved restoration and one small collection display, using only items with defined purposes. Show a visible change in the refuge and an actual reward. Establish duplicate handling.

**Gate:** the owner finds the discovery-and-return loop satisfying in a manual playtest.

### Milestone 4 — First authored opening and optional interior

Develop the distinct handcrafted quiet opening, shelter discovery and one optional bunker or ruin. Do not overwrite Drowned Trenches or inherit its intense encounter defaults. Introduce minimal narrative clues. Confirm that exploration and optional discoveries are enjoyable without mandatory elimination.

**Gate:** a 30–45 minute playtest demonstrates a coherent experience and meaningful reasons to explore.

### Milestone 5 — Evaluate direction

Review the prototype against the design pillars. Decide whether to adopt the RPG as the primary mode, retain both modes, revise the loop or revert. Only then approve broader regions, NPC recruitment, equipment upgrades, economy and additional collections.

## 11. Acceptance and regression strategy

Each milestone requires a small reviewable commit or series of commits, relevant automated tests and manual visual/gameplay evidence. Record known limitations honestly. Do not claim visual quality or playability solely from passing unit tests.

Initial test scenarios:

- Existing roguelite remains accessible and behaves as before.
- RPG mode can reach the refuge without clearing every enemy.
- Corpse contents remain stable across repeated interactions.
- Taking an item transfers ownership exactly once.
- Capacity failure does not destroy or duplicate items.
- Storage deposit/retrieval preserves quantities.
- Save/load restores approved inventory, collection and facility state.
- Unique items cannot be repeatedly awarded through reloads or duplicate interactions.
- Restoring a facility consumes its approved requirement once and persists its effect.
- Physical displays match deposited collection state.
- Enemy death, ragdoll and debris cleanup do not invalidate or duplicate loot.
- Existing enemies, combat, battlefield atmosphere and performance remain acceptable.
- Opening contains sustained quiet exploration, distant rather than immediate battle audio, and an isolated first encounter without automatic reinforcements.
- Existing Drowned Trenches retains its intense combat experience.

Manual evaluation should ask: Did the player want to explore without being instructed? Did they understand why an item mattered? Was returning to the refuge rewarding? Did the world feel alive? Did menus interrupt the atmosphere? Was the player encouraged to farm rather than discover?

## 12. Open decisions

| Decision | Proposed direction | Status |
|---|---|---|
| Game title | Witzkrieg | Working title; approval and clearance pending |
| World topology | Interconnected regions | Prototype first |
| Protagonist identity | Unidentified independent soldier | Exact origin unresolved |
| Other survivors | Rare lucid individuals | Names and roles provisional |
| Base acquisition | Forgotten headquarters beneath pumping station | Proposed |
| Death penalty | Checkpoint return, persistent committed progress | Carried loot rules unresolved |
| Inventory capacity | Simple initial model | Exact model unresolved |
| Enemy and container respawn | Persistent state with controlled replenishment | Rules unresolved |
| Currency | Review existing tickets | Unresolved |
| First restoration | Generator and lighting | Candidate; inspect base first |
| First collection | Small medal or helmet set | Exact items and reward require approval |
| Equipment progression | Functional exploration unlocks | No approved upgrade tree yet |
| Legacy roguelite | Preserve separately during experiment | Long-term status unresolved |
| Curse origin and ending | Excavation and First Face established; deeper origins and ending open | See lore proposal |
| Combat pacing | Quiet opening, variable regional intensity, preserve intense Drowned Trenches | Approved |

## 13. Instructions for Claude and future contributors

Read this proposal before proposing RPG-related changes. Treat the owner's latest explicit decisions as authoritative. If a requested feature conflicts with this document, identify the conflict and request clarification rather than silently changing the direction.

For every milestone, state scope, affected systems, dependencies, proposed item additions, tests and rollback approach before implementing. Do not autonomously expand the catalogue, generate entire regions, add speculative systems or rewrite working functionality. Stop at the milestone review gate. Update the proposal or a linked decision log only when decisions are approved. Keep the distinction between proposed concepts, approved design and implemented behaviour clear.

**Immediate next action:** commit this document, perform Milestone 0 repository assessment and propose the smallest reversible Milestone 1 implementation. Do not begin a wholesale RPG conversion.
