# Jest in Pieces — direction (27 Nov 2026)

Andrew, 27 Nov: "the game as a whole is a bit of a mess ... I'm torn between serious vibe or the
silly carnival theme ... do I keep the roguelite? ... I'm lost as to how to take this further."

## Decided (Andrew, 27 Nov)

- **A cursed war.** The game is serious, grim WW1 war horror. The carnival is not a joke: it is
  the curse on the war — horror, not slapstick.
- **A gradient.** The surface (our trench, No Man's Land, the battle) is authentic war; the
  carnival seeps in the deeper you go (their dugouts, then the depths), where it is strongest.
- **Event rooms:** keep the serious ones — the **officers' mess** (card game ambush) and the
  **MG nest**. **Cut** the Grand Staircase ("it's crap") and the Meat Locker ("boring"). The High
  Wire is "sort of fun but not that interesting": it stays in rotation only until a **sniper
  mission** (wanted) replaces it. The shooting gallery (plywood cutouts) is out of rotation with
  the silliness; its code is kept until Andrew says delete or rework.

## Proposed (not yet decided)

- **One run = one push through the enemy line:** our trench → No Man's Land → their trench → down
  through their bunkers, floor by floor, deeper and more cursed, until death or the bottom (a
  ringmaster?). The bunkers are the enemy's dugouts — near the top military (concrete, maps,
  telephones, bunks), deeper the carnival (harlequin paint, porcelain, music boxes, circus stores).
- **The base** as our own dugout behind the lines: smaller, serious, working — armoury,
  quartermaster, a map table to start the next push, a wall of tags/medals for the trophies.
  Tickets reframed (requisition / medals).
- **Rooms with a purpose** in their bunkers: officers' mess, MG nest defence, dressing station,
  signals, armoury, boiler, flooded gallery; the carnival ones deep down as horror.
- **One complete run polished end to end** before anything new.
- The bunker look (27 Nov proposal): scanned materials and grime, lighting with contrast and
  colour, zones of construction along the route, purposeful rooms and real props, the war above
  felt below.

## Done (27 Nov)

- Grand Staircase and Meat Locker removed (scripts, `test_stairs_walk`); the "Strike!" trophy
  (stair knock-downs) and its stat removed: 15 trophies.
- `EventManager.FEATURES` = mg_nest, card_game; `ODDITIES` = high_wire. A door with nothing left
  to deal is sealed (dark lamp, "Sealed").
- `test_events` (nest, gallery, card game, high wire), `test_base`, `test_game` pass.
- **The sniper mission: The Observation Tree** (`SniperTree`, `SniperFigure`; Andrew's choices:
  behind a bunker door, an observation tree, targets then get out). It replaces the high wire in
  rotation: `FEATURES` = mg_nest, card_game, sniper_tree; no oddities (doors past the set pieces
  are sealed until new serious rooms exist). See `docs/SNIPER_MISSION.md`.
