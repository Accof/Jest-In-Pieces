# The War — two sides and the player (experimental/battle)

Andrew, 26 Nov 2026: *"I land up in a trench occupied by enemies. On the other
side of no man's land are more trenches and enemies. It doesn't make sense that
they exist like that. You'd expect two opposing sides to face each other. We
need an ongoing real battle, whereby I am enemy to all, but 2 sides are also
enemies to one another. The light WitzSoldat stands out against the others as
looking odd. I'm considering pitting them against the darker."*

## Decisions (26 Nov, his answers)

- **Sides:** light WitzSoldats hold one network, dark WitzSoldats the other.
  The uniform says whose side a man is on.
- **The player starts** where he does now, at the rear of one side's lines
  (the light, "our" network), and crosses No Man's Land and the dark lines
  to the H.Q.
- **Threat:** the soldiers are busy with each other. A man fights the other
  side unless the player is close (12 m), has shot at or near him in the last
  10 s, or is the only enemy he can see. Then the player is the priority.
- **Branch:** `experimental/battle`.
- **The armies (26 Nov, "option 1 for now, I'll add more white variants
  later"):** the light army is ordinary troops - light WitzSoldats only, every
  role by kit and job (riflemen, clubmen, a Maxim crew); the dark army is
  dark WitzSoldats plus every special (officer, Rattlejack, Klappersoldat,
  trench clowns). A light variant of a special can join the light side later:
  set its `side` to `&"light"` where it is spawned.

## Phases (one at a time, each on his word)

1. **Sides and targeting** — every soldier gets a `side`; the brain's one
   "the player" becomes "my foe", the player or a man of the other side;
   real rounds at real men (`hit()`, so wounds, gore, ragdolls are the same as
   the player's); the director hears only about the player. Proved in a test
   arena. **Built 26 Nov** (below).
2. **A real exchange of fire** — riflemen on each fire step shoot at real men
   on the opposite parapet; machine guns sweep No Man's Land; the men in No
   Man's Land belong to a side; men die on both sides all the time.
   **Built 26 Nov** (below).
3. **Attacks** — one side goes over the top in waves; the other side's
   rifles and MG cut them down; survivors reach the wire and the trench;
   counter-attacks; the front sways. **Built 26 Nov** (below).
4. **Each side's artillery** on the other side's lines (it kills there), and
   the director's pacing tied to the real fight (lulls, build-ups, attacks).
5. **The player's place in it, and tuning** — performance (far men cheaper,
   a cap on real bodies), balance, the start.

## Phase 1 as built (26 Nov)

- `Clown.side` (`&"light"`, `&"dark"` or `&""`), groups `side_light` /
  `side_dark`, `Clown.side_of_look()`, `last_shooter` (set from the hit info's
  `shooter`), `hitbox_rids()`, `bone_body()`, `friendly_hits` (tests).
- `ClownBrain.foe`: everything that fights (noticing, hunting, cover, aim, the
  shot, the swing) is about `foe`. `player` stays the real player for the
  simulation tiers and the director. **With no side, `foe` is always the
  player**: every other floor is unchanged.
- `_choose_foe()` every 0.35–0.55 s: the player if he is the threat (close or
  `player_threat`) and in sight; else the man of the other side he was
  fighting, while he can see him; else the nearest of the other side in
  sight (the nearest three checked); having lost sight of his man he hunts
  him blind rather than turning on the player; the player only if nobody of
  theirs is about.
- `shoot_soldier()`: a real ray against the hitboxes (the world in the way
  stops it; a friend in the way takes nothing, the round is lost),
  `SOLDIER_ROUND` 62 damage, `shooter` in the hit info. A miss is a near miss
  on the target (he ducks, is suppressed).
- `alerted` (the director's "player seen") only when the foe is the player.
- `near_miss(..., by_player)`: the player's rounds make him the threat.
- `scenes/test_sides.tscn`: 8 checks.

## Phase 2 as built (26 Nov)

- **Who's who** (`game.gd`): on the Front with the war on, a man spawned in
  our network is a light WitzSoldat (rifle or club); in theirs, as before
  but WitzSoldats dark and every special `side = dark`; the officer is put
  in their network; their Maxim gunners dark. `FrontWar.side_at()`: our side
  of the middle of No Man's Land is light. The director's spawns take the
  side of where they are put (`spawn_soldier_side`, `_soldier_for`).
- **`FrontWar`** (`scripts/world/front/front_war.gd`): `GARRISON` 7
  riflemen a side on FRONTLINE duty on their fire steps, 3.5 m apart; a dead
  man's place taken again after 14-32 s at a fire step the player cannot
  see (`POOL` 36 a side a floor); the light's own Maxim on our parapet
  (`LIGHT_NESTS` 1, `FrontThreats.nest_sites(false, rng)`); every gun with a
  side, when idle, `engage()`s a man of the other side it has a line to.
  `step_post()`: the real top of the Front's fire step (the director's spot
  is 0.45 m back on the slope - eye under the lip).
- **The fire step** (`BattleDuty` FRONTLINE): a man with a side picks the
  nearest of the other side with a clear line from his eye (1.76 m: the
  WitzSoldat's eyes) in his 60° cone within 140 m and fires real rounds
  (`ClownBrain.shoot_soldier`): chance 0.55 less 0.0045/m (least 0.1), times
  0.25-1 by the mist (it does not stop the shot - he knows where their line
  is - it makes a hit rarer; a flare lifts it). A miss near the man makes
  him duck. No one in view: the old cosmetic shot out at the field.
- **The lines hold** (`ClownBrain`): a man on a duty takes up a fight with
  the other side only inside `DUTY_ENGAGE` 30 m; hit or near-missed from
  further off by the other side (a rifle, a gun, a shell) he keeps his head
  down and does not leave the trench (`hit_by_player` marks the player's
  own rounds).
- **The guns** (`FrontMg.side`): their rays find men; a man of the other
  side (alive or dead) takes the round (55); its own side is not hurt.
- `NO_WAR=1` (or the maze knob `war=false`): the Front as it was.
- `scenes/test_war.tscn [-- seconds=N]`: 14 checks. 120 s at seed 1916:
  light 84 / dark 112 rounds at men, 8 hits, 7 men killed by the other
  side's fire, 7 refills, 136 gun bursts on men, none strayed, no friendly
  hits.

### Known (Phase 2)
- The light die faster (7 to 1 in that run): the dark's fire steps sit
  higher in the ground (their eyes see more) and they have two Maxims to the
  light's one. The dark are meant to be the harder side; balance is Phase 5.
- The Front's mist hides ~everything at 100 m (visibility ~0.00), so the
  exchange is slow attrition by design; the attacks (Phase 3) are where the
  killing is.

## Phase 3 as built (26 Nov)

- **`FrontWar.launch_attack(side)`**: `WAVE` 8 men of the side out in No
  Man's Land 0-4 m beyond their own front wire, spread across the field, on
  top cells, not within 28 m of the player where he can see; three whistles
  along their line (`whistle_far`). Each goes for the fire bay of the other
  side nearest him in x.
- **Automatic**: the first attack 50-80 s in, then every 100-160 s, the sides
  taking turns (who goes first: seeded). `ATTACKS=0` in the environment, or
  `FrontWar.auto_attacks = false`: none. An attack is over when all its men
  are dead or after 150 s. `POOL` is now 70 a side.
- **`BattleDuty` ASSAULT**: by rushes - 3-6 s running (the maze's way: the
  gaps in the wire, a ramp down), 1.2-2.6 s down on a knee (longer under
  heavy fire) with a real round at whoever of theirs shows in his cone
  (toward his objective), up again. At the objective he holds it (a GUARD
  where he stands). Within 30 m of them his brain fights them up close.
  Fire from far off makes him duck; it does not turn him.
- The defenders need nothing new: their fire-step riflemen see men in the
  open and their chance rises as the range closes and the mist thins; the
  guns work over the wave.
- `test_war` (17 + 4 a side): seed 1916 - the dark attack crossed 51 m
  (median; best 66), 7 of 8 down (6 by the light's fire), 4 fought men up
  close, the light lost 14 men in it; the light's counter-attack crossed 53
  m, all 8 down by the dark's fire, 7 fought up close.
- `look_battle -- views=over,assault` (with `--fixed-fps 10`): from our fire
  step, a light wave going over; the dark coming at the step.

- **Kills are the player's own** (`Game._on_clown_died`): a man killed by
  the other side (`Clown.war_hit`: the last hit carried a `shooter`, a
  soldier's or a gun's round) leaves the enemy count but is no kill, no
  Carnival Curse progress, no record, no tickets, no lifesteal, no slow-mo
  (`Game.war_deaths` counts them). Found in the first war render: "Kills: 1"
  with the camera never having fired.

### Known (Phase 3)
- No man climbs out: the wave appears just beyond its wire (out of the
  player's sight, in the mist). A climbing-out animation is a later job.
- So far every wave dies at the enemy's lip (none got into the trench in the
  test). Real for 1916, but a breakthrough now and then is Phase 5's
  balance (wave size, covering fire, smoke).

## 26 Nov (evening): "I didn't see any soldiers attempting to fight on no man's land"

Probed (`scenes/probe_nml.tscn`: the player standing mid-field on the
crossing route, who is near him every 10 s): nothing in the field for the
first 75 s; the waves - 8 over the whole 64 m front, one man per 8 m in the
mist - walked at *him*: "fighting men" 0 the whole run, "hunting me" up to
6; the next attack 2.5 minutes later. The causes and the fixes:

- **The player was every crossing man's only enemy in reach.** A man going
  over the top (`ClownBrain.busy_with_war()`) now ignores the player unless
  he is within 6 m (`BUSY_PLAYER_CLOSE`) or has shot at him; lets him go
  again once he is 12 m off; and no alert can turn him on the player
  (`alert()` guard) - shells going off by him, getting up again, a shout
  all used to hunt `foe`, by default the player.
- **The war's events no longer raise alerts at all**: a near miss from the
  other side is heads down (whoever fired it is found by sight); a comrade
  shot by the other side is not news about the player (`about_player`).
- **Attacks sooner, bigger, nearer**: first at 20-35 s, then every 40-75 s,
  `WAVE` 10, over a 36 m front (`FRONTAGE`) centred 12-20 m beside the
  player when he is out in the field or at a fire trench (the fight goes
  past him, inside what the mist lets him see; he chooses to join it),
  anywhere otherwise; half the time both sides go over at once
  (`BOTH_CHANCE` 0.5) and meet in the field.
- **Shell kills are the war's** (`Clown.caught_in_blast` with "Shell"): not
  the player's kills (they were, on the old Front too).
- `test_war` "the player out in No Man's Land": both sides over beside him,
  75 s: most men within 35 m at once 18, most fighting each other near him
  at once 12-14, 19 killed by each other within 40 m, attackers hunting him
  unprovoked from beyond 12 m: 0 (twice). Attacks now break in: 2-4 of a
  dark wave into the light trench, 3 of a light one in one run.
