# Active ragdolls

Andrew, 30 Nov 2026: refine the enemies' animation with active ragdolls, going further than the throat death.

**The idea:** the physical body is always there while a man is alive. The animation (the procedural pose and the mocap clips) only says where each bone should be, and the physics drives each bone toward it.
- A hit is a push on a bone, plus a moment of lost strength in it and its neighbours. Every reaction is different and none is scripted.
- Death is the strength fading, with no switch from the animation to a ragdoll.

**Phases, one at a time on Andrew's word:**
- **A.** A test scene with one soldier (done).
- **B.** In the game for the near enemies: hit reactions, and death fading out of the living body.
- **C.** Staggers and falls: pin strength drops, catch-steps, the existing get-up.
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
