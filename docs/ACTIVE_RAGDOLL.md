# Active ragdolls

Andrew, 30 Nov 2026: refine the enemies' animation with active ragdolls, going further than the throat death.

**The idea:** the physical body is always there while a man is alive. The animation (the procedural pose and the mocap clips) only says where each bone should be, and the physics drives each bone toward it.
- A hit is a push on a bone, plus a moment of lost strength in it and its neighbours. Every reaction is different and none is scripted.
- Death is the strength fading, with no switch from the animation to a ragdoll.

**Phases, one at a time on Andrew's word:**
- **A.** A test scene with one soldier (done).
- **B.** In the game for the near enemies: hit reactions, and death taking over from the living body (done).
- **C.** Staggers and falls: balance drains, catch-steps, knockdowns and the get-up (done).
- **D.** The throat death and the downed states rebuilt on it, soft instead of rigid.
- **E.** Tuning and performance limits.

## Phase A (30 Nov): `ClownActive`, test_active, look_active

`scripts/clown/clown_active.gd`. Nothing in the game uses it yet.

- **What's physical:** the upper body (spine, chest, head, both arms) goes on the physics as a partial ragdoll on the existing `ClownRagdoll` bones. The hips and legs stay animated: the hips are the kinematic anchor, and animated legs mean no foot sliding.
  - The simulated bones collide only with the world; the posed rest of the body would jam them.
  - They have no damping or sleep, and the joint springs are off.
- **Targets:** the skeleton keeps the animation's pose (the simulator only changes what's drawn), so each bone's target is the skeleton pose times the physical body's offset.
- **The drive (velocity-based, which is stable with Jolt):** every physics frame, each bone's linear and angular velocity is blended toward a wanted velocity.
  - The wanted velocity is the animation's own motion this frame, plus a share of the remaining error: `pin_gain` 0.22 for position and `turn_gain` 0.35 for rotation, per frame.
  - The blend is by `follow` (0.55) times that bone's strength. The speed is capped at 7 m/s and 22 rad/s.
- **Two strengths per bone:**
  - muscle (rotation) and pin (place in the world), each 0..1, recovering at 1.2/s;
  - `PIN_SHARE` sets how much each bone leans on its pin rather than its joints: the trunk 1.0, the head 0.8, the arms 0.8–0.9.
- **`hurt(bone, impulse, at, amount)`:**
  - takes `amount` of the strength out of the bone, and shares of it out of its neighbours (`SPREAD`; a chest hit loosens the spine, head and both arms);
  - pushes the bone with the round's impulse × `reflex` (3.5), because a round has little momentum and what shows is the body jerking away;
  - turns it away about its joint (`reflex_turn` 0.9 rad/s per N·s), twisting it if the hit landed to one side. A chest or head hit also turns the bone below it.

### Measured (test_active, headless, all passing)
- **Tracking, aiming still:** on average 2.8 cm from the animation (chest 1.2 cm, head 2.4 cm, hands 2.9 / 4.6 cm), worst 5.2 cm.
- **Tracking, walking:** on average 2.4 cm, worst 14 cm. The fastest bone moved at 5.5 m/s; nothing ran away.
- **A rifle round to the head** (2 N·s): the head was knocked 42° and was back on the animation in 0.37 s.
- **A round to the right forearm** (1.5 N·s): 27° and 14 cm, back in 0.65 s.
- **A rifle round to the chest** (3 N·s): only about 5°, back in 0.38 s. From the bent aim the chest sits near its joint limits (the ragdoll's anatomical limits), so a chest hit is carried mostly by the head and arms. This is the weak spot to look at in phase B; a waist bend or a small step back would sell it better.
- **Cost:**
  - the controller takes 50–80 µs a frame per soldier in GDScript on this machine; 8 soldiers take 0.41 ms together;
  - frame time measured by the wall clock (headless, this machine, median): 8 soldiers aiming went from 1.7 ms to 2.8 ms a frame with their upper bodies on the physics. That's the same as 8 dead ragdolls (2.6 ms).
  - The physics-time performance monitor doesn't update per frame in headless runs; its numbers were meaningless.
- **Renders** (look_active, three soldiers taking a round each to the head, chest and right forearm, filmed at 0–1000 ms): the drawn body does follow the physics. The head snaps back over about 300 ms and settles by 1 s; the rifle dips with the chest hit.

### Known
- The rifle is held at the hand by the existing hold code and goes with the physical hand; not checked closely.
- Only the upper body. Legs stay animated until phase C (staggers).
- The gains are tuned on one aiming soldier; the walk is tracked but not tuned.

## Phase B (30 Nov): in the game, for the near enemies

- **Every clown has an active body:** `Clown.active_body`, a `ClownActive` built with the ragdoll.
- **Which men are active:** every 0.4 s each one checks.
  - **On:** when eligible, within `RANGE_ON` (14 m) of the player, and fewer than `MAX_ACTIVE` (6) are running.
  - **Off:** when it stops being eligible, or beyond `RANGE_OFF` (18 m) once it's back on its animation (within 9 cm), or after 3 s out there regardless.
  - **Eligible:** alive and on its feet. Not downed, crawling, in a last stand, pinned, bleeding out of the throat, mechanical (the Klapper), already a ragdoll, hidden or switched off.
  - With no player in the scene (test scenes), it's left as the scene sets it.
  - `ClownActive.enabled` switches the whole thing off; `ClownActive.running` counts active men.
- **A round (`Clown.hit`):**
  - the existing flinch still moves the animation (the body rocks about its middle, the knees give), and the physical upper body follows it;
  - then `hurt()` knocks the bone that was hit with a quarter of the round's ragdoll impulse (the reflex multiplies it), taking out 0.3–0.9 of its strength by the damage;
  - a round to a leg or the hips lurches the trunk instead (a smaller hurt on the spine).
- **Death and going down hand over without a snap:** `ClownRagdoll.start` no longer stops the simulator. The bones already on the physics (the active upper body, a flopping leg) carry on as they are, at the speed they had. The rest join them, and the death profile's springs start from the pose the body is really in. `ClownActive.release` hands the bones over with their settings restored.
- **More than one set of bones at once:** `ClownRagdoll.partial_on(key, bones)` and `partial_off(key)`, used by the active upper body (`active`) and a broken leg's flopping shin (`flop`).
  - Adding a set leaves the running ones alone.
  - Taking one away restarts the rest from the animation (it only happens when a man is switched off far away, or when he gets up).

### Measured (test_active_game, headless, all passing)
- **Budget:** a player among 10 soldiers: 6 active (the limit), none beyond 14 m. Walked 60 m away, all 6 went off and the count came back to 0.
- **A round to the head through `Clown.hit`, not lethal:** the head turned 46°; 2 s later it was 1° off the animation; he stayed alive and active.
- **A round to the chest through `Clown.hit`, not lethal:** the chest turned 11° and moved 9 cm (the flinch plus the physics). Phase A's chest-only drive gave about 5°.
- **A lethal round:** the full ragdoll took over (dead, ragdoll on, active off). The largest move of any of chest, spine, head and hands in one frame around the death was 0.079 m.
- **A broken leg, back on his feet:** the flopping shin and the active upper body were on the physics together (sets `flop` and `active`).
- test_active (phase A) still passes using each clown's own active body.

## Phase C (30 Nov): staggers and knockdowns

- **Balance** (`ClownActive.balance`, 0..1, only while the active body is on):
  - each hit takes `balance_cost` (0.075) per N·s of push, so a rifle round (a quarter of its 12 N·s ragdoll impulse) takes about 0.22;
  - it comes back at 0.55/s;
  - while low, the trunk's pin is weaker (down to 35%), so the body sways off where it should be.
- **Stumble** (`Clown.stumble`): below 0.55 he catch-steps the way the round pushed him, at 0.6 m/s plus 3.5 m/s per unit of balance below 0.55, slowing at 1.6 m/s².
  - The brain handles a stumble first in its thinking, before reacting, aiming or anything else. It moves the real body with its own step (collisions, floors) and walks the legs (walk_amount from the stumble's speed), so the feet step.
- **Knockdown** (`Clown.knock_down`): below 0 he goes down alive, on a body-shot fall profile (60% blown back, 40% stagger).
  - The rifle falls from his hands.
  - He lies there 1.2–2.2 s, then gets up with the existing get-up: he kneels on the left when no leg is broken, and stands to his idle pose, not a limp.
  - He takes the rifle back up as he rises (the one on the floor goes).
  - The active upper body comes back on once he's up.
- **Who can be knocked down:** not the dead, the downed, crawlers, the last stand, the pinned or the machines.

### Measured (test_stagger, a real level with the brain, all passing)
- **One rifle round:** no stumble; balance back to 1.0 within a second.
- **Three rounds, 8 frames apart:** one stumble. He was carried 0.24 m away from the shooter, with the legs walking (walk_amount up to 0.64), and stayed up.
- **A burst** (rounds 3 frames apart): knocked down after a few, alive. Back up after 3.1 s with his rifle, not limping, the active body on again.
- **Not settled:** whether the feet step cleanly in a stumble. The steadier foot moved 155% as far as the body, but the existing flinch also rocks the whole model on each hit, which moves both feet, so that number can't separate the two. It needs watching in play.

