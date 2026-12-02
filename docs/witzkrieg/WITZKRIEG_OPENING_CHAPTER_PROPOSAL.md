# WITZKRIEG --- Opening Chapter Proposal

**Version:** 0.2 \| **Status:** Proposed design \| **Scope:** Opening chapter only

## 1. Purpose and authority

Establish a handcrafted opening for the proposed atmospheric RPG direction. This document complements the RPG Transition Proposal and Narrative and World Lore. It is not implementation approval. Witzkrieg remains a working title. Preserve existing playable modes and assets.

## 2. Creative direction

The player awakens in a muddy trench with no knowledge of their identity or circumstances. Rain, overcast skies, dense mist, distant battles and artillery establish an oppressive atmosphere. The opening is primarily exploration, not an arena or a lore exposition sequence. The First Face and the origin of the curse remain undisclosed.

### Approved pacing clarification (1 December 2026)

The existing Drowned Trenches rapidly places the player in an intense, fast-paced FPS battle. Preserve that experience for appropriate active war zones later in the RPG. The opening is a separate handcrafted dormant war zone, not a modified or globally toned-down Drowned Trenches level.

The player initially experiences the war through distant sound and unsettling environmental details. Rain, overcast skies, wet mud and thick mist dominate. Allow several minutes of uninterrupted exploration as a pacing target, not a forced wait. No immediate enemies, nearby battle spectacle, combat waves or automatic escalation. The wounded soldier and isolated T-junction encounter are deliberate milestones. Return to quiet exploration afterwards; the wider battlefield reveal does not require participation in a major battle. Build intensity gradually over the wider game, with quiet and intense regions both retained.

## 3. Chapter sequence

### A. Awakening

Begin in darkness with rain and distant battlefield audio. Gradually reveal the player lying in mud, then allow them to stand and explore. No starting weapon, minimal HUD, no immediate enemy. Tall trench walls, wet timber, puddles and limited visibility. Preserve the existing trench material library. Give the player time to absorb the environment.

### B. Exploring the trench

Use a handcrafted route with small optional recesses and environmental details. Discarded helmets, abandoned equipment and subtle carnival imagery suggest something is wrong. Avoid repeated jump scares, exposition and mandatory combat waves. Keep the early route readable without intrusive markers.

### C. The wounded soldier

A warm lantern identifies a small dugout. Inside is a wounded, lucid soldier with a human face. He recognises that the player is different and advises leaving the front to find a shelter. He offers his revolver. Proposed additional items: a small ammunition supply, shelter key and hand-drawn map. His identity and eventual fate remain unresolved.

Provisional dialogue:

> Christ... another one. You can hear me, can't you? You're not like them. Get away from the front. There's an old pumping station beyond the trenches. Beneath it, there's a shelter. Take the key. And take the revolver. I've no use for it now. Don't stay here when the music starts.

Dialogue is subject to creative approval. Do not establish new canon through incidental dialogue.

### D. First encounter

Beyond the dugout, the player approaches a misty T-junction. A lone corrupted infantryman walks across the opening. This is the first combat encounter and introduces the existing Webley revolver gameplay. Keep the encounter small and deliberately paced. Reuse the existing Witzsoldat and combat systems. After the encounter, introduce corpse interaction.

### E. First loot

The first body introduces a compact search interface and selective item pickup. Proposed guaranteed loot: ammunition and a Trench Service Medal. A folded military order is an optional narrative item, only if its text and purpose are approved. The medal should have a real destination in the base collection. Do not generate additional items or placeholder recipes. The player must not become blocked if they overlook optional loot.

### F. Battlefield reveal

A viewpoint reveals the wider mist-covered battlefield, distant fighting and silhouettes. An existing Eisenkasper may appear as an atmospheric distant presence. No mandatory heavy enemy encounter. Keep the reveal observational and distant; do not activate the existing intense battlefield loop here. Communicate that the world continues independently of the player.

### G. Leaving the front

Transition from trenches into quieter ruined countryside. Proposed landmarks include abandoned structures and damaged telegraph poles. The player follows the soldier's directions toward the old pumping station. Optional paths can foreshadow later exploration without requiring new regions to be built immediately.

### H. Discovering the refuge

Proposed location: an abandoned pumping station with an underground headquarters. The player enters using the key or another approved access mechanism. Rain and battle audio recede. The shelter offers a bed, storage and an initial collection display. A dormant generator, workshop and locked rooms may foreshadow later restoration, but must not imply implemented functionality that does not exist. Reuse the existing base where feasible. The chapter ends with a sense of relief and ownership, not an automatic floor transition.

## 4. Natural onboarding

  Beat                Mechanic
  ------------------- ------------------------------------
  Awakening           Movement and exploration
  Dugout              NPC interaction and pickup
  First encounter     Existing combat
  First corpse        Looting
  Leaving the front   Connected world exploration
  Refuge              Storage, collection and checkpoint

Use contextual prompts sparingly. Do not introduce crafting, skill trees or complex inventory systems before they have approved purposes.

## 5. Atmosphere and pacing

Target approximately 20--30 minutes as an initial artistic estimate, not a fixed requirement. Alternate isolation, curiosity, brief danger, discovery and relief. Rain and fog must support readability and performance. Prioritise environmental audio over music during awakening. Warm dugout and refuge lighting contrast with cold exterior lighting. Avoid excessive scripted camera control and preserve player agency.

## 6. Technical approach

Inspect the existing Godot project before planning implementation. Reuse trench assets, materials, Webley, Witzsoldat, Eisenkasper, weather, audio and base systems where suitable. Keep the opening handcrafted and separate from mandatory procedural floor progression and the existing Drowned Trenches scene. Assess how authored encounters can opt out of automatic Battlefield Director escalation without changing legacy defaults. Existing procedural bunkers remain candidates for optional interiors. Maintain a reversible development path and preserve the legacy roguelite. Do not rename the project or modify unrelated systems.

Dependencies: approved exploration prototype, NPC interaction, item pickup, corpse looting, minimal persistent inventory, storage and checkpoint behaviour. Use the RPG Transition Proposal to determine milestone order; this document does not override it.

## 7. Acceptance criteria

-   Player awakens unarmed in a rainy, misty trench with convincing environmental audio.
-   Initial exploration has room to breathe, no immediate enemies and no mandatory enemy waves.
-   Distant fighting remains atmospheric rather than becoming an immediate active battle.
-   The first isolated encounter is followed by renewed exploration, not automatic escalation.
-   Existing Drowned Trenches retains its original intense experience.
-   Wounded soldier interaction communicates the shelter objective and provides the revolver.
-   The T-junction encounter and first corpse search work using existing systems where practical.
-   Loot has an approved purpose and persists correctly when stored.
-   The player can reach the refuge without mandatory floor completion.
-   Checkpoint and reload behaviour do not duplicate pickups or break progression.
-   Optional collectibles do not block chapter completion.
-   Existing modes and systems remain functional.
-   Visual and audio pacing are manually reviewed before expansion.

## 8. Decision register

Established creative direction: distinct quiet handcrafted opening, gradual escalation across the RPG, preservation of intense Drowned Trenches; awakening in muddy trench; rain, mist and distant fighting; exploration; wounded soldier directs player away from front and provides revolver; first enemy crosses a T-junction; first corpse looting; eventual refuge.

Proposed, pending approval: chapter title The Forgotten Soldier; duration; pumping station; exact dialogue; key and map; specific loot and military orders; battlefield reveal placement; refuge layout and checkpoint rules.

Unresolved: protagonist identity, wounded soldier's fate, exact geography, death penalty, final item catalogue, NPC recruitment and full base progression.

## 9. Implementation governance

Do not treat this proposal as permission to implement the chapter wholesale. First reconcile dependencies with the approved RPG roadmap. Present a small implementation plan for review. No autonomous lore expansion, item proliferation or unrelated refactors. Commit documentation separately from gameplay changes. Record deviations and obtain approval for substantial creative decisions.
