# Active ragdolls

Andrew, 30 Nov 2026: refine the enemies' animation with active ragdolls, going further than the throat death.

**The idea:** the physical body is always there while a man is alive. The animation (the procedural pose and the mocap clips) only says where each bone should be, and the physics drives each bone toward it.
- A hit is a push on a bone, plus a moment of lost strength in it and its neighbours. Every reaction is different and none is scripted.
- Death is the strength fading, with no switch from the animation to a ragdoll.

**Phases, one at a time on Andrew's word:**
- **A.** A test scene with one soldier (done).
- **B.** In the game for the near enemies: hit reactions, and death taking over from the living body (done).
- **C.** Staggers and falls: balance drains, catch-steps, knockdowns and the get-up (done).
- **D.** The throat death and the downed states rebuilt on it, soft instead of rigid (done, 1 Dec).
- **E.** Tuning and performance limits (done, 1 Dec).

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

## 1 Dec: physical falls, catch steps, the rifle in the hands, and Phase D

Andrew, after phase C: "they don't really behave like active ragdolls ... no natural kicking or moving of the legs or arms. They just fall and get back up unnaturally ... when the rifle soldiers get back up their rifle is just jutting out in front of them in mid air."

### The floating rifle (two causes)
1. **A soldier shot down by a leg kept his rifle** through the fall, the floor and the get-up. Nothing held it there, so it hung where his chest had been.
   - Now every fall (`_go_down`) drops it.
   - As he stands, it comes up off the floor into his hands (`_pick_up_rifle`, over 0.4 s), with his arms blending onto it.
   - The hold then runs every frame of the stand. A first fix stopped holding once it was picked up, and the arms went back to the get-up pose: the same floating rifle.
2. **With the upper body on the physics, the hands drawn are the physical ones**, but the rifle was placed by the animation. When the body swayed (a hit, a stumble, walking off a get-up) the rifle stayed and the hands went.
   - Now it rides in the physical right hand (`_rifle_in_hand`), turned so it still lies from the right hand through the left.
   - Measured: right hand 0.10 m from the grip, left 0.04–0.11 m off the fore-end's line. It had been 0.2–0.45 m.
   - Shots don't use the muzzle's direction (only the flash does), so aim is unchanged.
- **Also: a bone left more than 0.8 m behind is put straight back** (`ClownActive.SNAP_BACK`). A soldier moved after spawning had a physical hand caught on a wall 6 m away.

### Down but alive: `ClownLiving` (scripts/clown/clown_living.gd)
The whole body on the physics, with muscles. Each joint's 6DOF spring is aimed at a pose that keeps changing, which is what he is trying to do; the strength of the pull is how much he has left. While it runs it owns the springs (`ClownRagdoll.puppet`: the death curves leave them alone). It lets go when he gets up or dies (`ragdoll.stop` and `restart` call `puppet.stop`).

- **Poses:** built once per clown from the skeleton's own posing code (`_capture_pose` with `_turn` and `reach`), turned into the joints' terms (the child body's rotation in the parent body's frame).
  - The set: brace back, forward and to either side; curl, arch, lift the head; kick (drawn and out, each leg); on a side; prone set and push-up; sit up (either hand behind); throat (plain, hunched, arched); a step with either leg.
  - Mixing in a step or a kick touches only the legs (a roll, the trunk too), so the arms keep the main pose.
- **Driving:** the aimed-at pose moves toward the goal at `will` (7/s); the tone eases toward its goal.
  - On top is a tremble: two sines per joint, 9° at full agitation, 30% on the arms at the throat.
  - Stiffness is `MUSCLE[part][0] × tone × strength`, damping in proportion. Broken joints get none.
- **Stages (a knockdown, or a knee shot out):**
  - **falling:** a brace chosen from the push against how he faces.
    - Back: sits into it, chin tucked, arms behind.
    - Forward: hands out, head up.
    - To a side: that arm out, the other across.
    - One leg tries to step under him; the knees give after 0.35 s. Weighted gravity until he's down, then plain gravity.
  - **writhe:** one effort after another, 0.35–0.85 s each.
    - On his back: curl, kick (drawn up, then driven out), roll (a turn of the trunk about its length), arch, lift the head, or a hand pulled to the wound (`_hand_pull`).
    - Face down: kicks, rolls, heaves (up off his face onto his hands) and clutching.
    - Shot again (`jolt`): the strength drops out, he does something else, and getting up is put off.
  - **rise:** by which way his chest faces.
    - **prone:** hands under the shoulders, then the push-up onto hands and knees.
    - **sit:** sits up on a hand behind, one knee up.
    - Gentle helping forces under the chest and hips stand in for the floor and his whole weight.
    - Once he's half up, `_begin_getup(facing)` takes over from the pose the physics left him in. He faces the way his body lies, not spun to the player.
  - Both legs gone (checked every frame: the second may break while he's down): no rise; once the fight is out of him, the last stand as before.
- **Phase D, the throat** (`mode = &"throat"`):
  - **On his feet:** hands at his own throat (aimed at his neck bone), hunching, rearing back and staggering a step at a time as the legs go.
  - **On the floor:** the fight, as hard as ever until the last of the bleed-out. Arching with a kick out, curling with a knee up, rolling side to side, and heaving up off his face.
  - The existing pull of the hands onto the wound and the old writhing jolts (at 70%) ride on top of the muscles. The arm springs are kept soft so the pull to the wound wins.

### Catch steps on his feet (`Clown._catch_steps`)
- The stumble's legs are no longer the walk played backwards. Each foot stays where it's planted (leg IK, `_leg_reach`, sole flat) while the body is carried.
- When a foot's place under him (a wide stance, ahead by his speed) is more than 15 cm from where it's planted, he throws it out there over 0.17–0.3 s, 10 cm high, and plants it.
- The body drops onto bent knees. When the stumble's over, a last step brings the feet back under him and the walk takes the legs back.
- The feet start from where they were last drawn: the clip pose changes the instant he's knocked off balance, and planting from the pre-clip pose jumped both feet 0.35 m.
- While his balance is low, the arms' strength drops too (pin to 50%, muscle to 60%), so they swing out with him, rifle and all.

### Measured
- **test_living** (a real level, a rifleman knocked down eight times: five from the front, three from behind, then a knee shot out). Every time he:
  - braced (hands 0.40–0.59 m off the grip as he went);
  - fought on the floor (hands and feet travelled 2.4–6.3 m relative to the hips, 2–4 efforts);
  - got himself up (chest to 0.59–0.60 m sitting, 0.49–0.50 m on hands and knees, before the animation took over);
  - stood again in 4.7–6.2 s with his hands on the rifle (right 0.09–0.11 m, left within 0.11 m of the fore-end).
  - Shot from the front, all five sat up; from behind, all three fell on their faces and pushed up.
  - Fastest bone 7.9 m/s; no hand or foot more than 1.39 m from the chest.
  - The knee: down, the same fight, up on the good leg in 5.9–7 s, limping, the shin flopping, rifle in his hands.
- **test_stagger:** three rounds, one stumble, carried 0.26 m on three catch steps. The planted foot moved 0% as far as the body while the steps had the legs. The burst, the knockdown and the get-up as before, hands 0.08 / 0.06 m.
- **test_throat:** three clean runs, all four kinds. This test failed on every run before today: the WitzSoldat and Rattlejack hands, and the writhing coming and going.
  - Hands to the wound 0.12–0.19 m.
  - Hips travelled 0.06–1.8 m and hands and feet 2.8–7.7 m between 2.5 and 5 s. With the old writhing it was 0.02–0.05 m of hips.
- **Renders** (look_getup with `--behind`, `--shots`, `--gap`, `--cam`; test_throat `render`): the back fall sits into it, kicks with knees up, sits up on a hand and kneels up. The face-down fall pushes up onto hands and knees. The rifle comes up off the floor into his hands.

### Known
- In look_getup the camera is often behind a corridor wall: the level's walls, not the scene.
- The rifle's pick-up is a straight blend from the floor to the hands over 0.4 s, not a hand reaching down for it.
- A knee shot out on a soldier with the active body off (beyond 14 m) still gets the living floor fight; only the stagger needs the active body.

## 1 Dec (later): bleeding out from the belly and the back, the shotgun face slump, Phase E

Andrew: "if they are shot in the back or abdomen, make it sometimes they also react and bleed out that way too (not always but enough to be noticeable). Even a shotgun blast to the chest can make it happen sometimes ... sometimes, a shotgun blast to the head or face doesn't always force the body back, it should just whip the head back and they should just fall back onto their pelvis and slump back in ragdoll."

### Bleeding out from the belly and the back
The throat death is now one kind of bleed-out (`Clown.bleed_kind`: `&"throat"`, `&"gut"`, `&"back"`).

- **Which (`Clown._bleed_kind`):** a fatal round into the Spine, Hips or Chest.
  - **From behind** (the round travelling the way he faces) is `back`, at `back_bleed_chance` 0.35 (0.6 of that for the chest).
  - **The belly from the front** is `gut`, at `gut_bleed_chance` 0.4.
  - **The chest from the front:** only a shotgun, at `chest_shotgun_bleed_chance` 0.25 (held like the gut: both hands on it).
  - **Never:** blasts, stakes, the Maxim, the pinned, the downed, crawlers, the last stand, the machines.
  - The Rattlejack checks it before his staged deaths; the Zornhauptmann gets it through the base death.
  - Measured over 30 tries each: belly 40–50%, back 33–47%, chest pistol 0%, chest shotgun 20–27%.
- **`_begin_bleed`:** the weapon drops; the wound sits where the round went in, on the bone it hit; 6.5–9 s (the throat's plus 1.5 s); the profile is the throat's (stagger, then down).
  - The living body runs the same throat stage with the wound's own poses: `gut` (both hands over the belly, plain, folded over it, or arched back) and `back_L`/`back_R`.
- **The hands:**
  - **Gut:** both are pulled onto the hole.
  - **Back:** the hand on the hole's side goes round to the small of the back by it.
    - That arm's muscles go slack and the pull leads. Aiming the arm there through its joints left the hand in front of him every time; with the muscles off, the pull put it on his back.
    - "Behind" and "his side" are worked out from the wound and that arm's shoulder, not the bodies' own axes: the Rattlejack's are the other way round.
- **The blood:** no arterial jet. Each heartbeat is a gush (`_gush`): a wet hit down over his hands, drops pattering round him, and the pool under him fed. Between beats the steady run continues.
- **The voice:** breathing hard, coughing, crying out through the mask (no gurgle).
- **test_bleed:** two runs each, all passing:
  - **gut** (WitzSoldat, clown): hands 0.16–0.21 m from the hole;
  - **back** (WitzSoldat high and low, Rattlejack): a hand 0.13–0.26 m behind the spine's middle, 0.01–0.16 m from the hole;
  - every case: down (hips 0.12–0.24 m), fighting (hands and feet 4–10 m in 3.5 s), 7–10 gushes and a pool, still at 8–10.5 s, the kill counted once.

### The shotgun face slump
- A heavy shotgun round into the head (zone Neck, not the throat), at `face_slump_chance` 0.45, dies on `ClownRagdoll.profile_face_slump`. That's the "sit" headshot with the knees going at once:
  - support gone by 0.8 s, sinking 0.55 m by 0.3 s;
  - legs off by 0.1 s, the spine slower;
  - leaning back to −0.38 m;
  - no drift.
- **The rest of that blast** (the same `shot_id`) doesn't throw the body. The fatal pellet whips the head (6 N·s flat plus 2.5 N·s up, at the Neck); the others give the head a small flick, and anything else 8% of their push.
- **Measured** (test_bleed, sandbox, five each):
  - **slumped:** the hips carried 0.13–0.18 m, onto his backside by 0.35 s, over onto his back 5 of 5, the head thrown back 26–31°, his backside coming down 0.00–0.03 m from where his feet stood;
  - **thrown (as before, for comparison):** the hips carried up to 0.72 m, the backside 0.10–0.37 m behind the feet.

### Phase E: cost and limits
**perf_living:** a real level with 10 or 20 riflemen round the player; the wall-clock frame (headless, this machine, median), with the active and living bodies on against off, standing and then all knocked down at once.

| | 10 men, standing | 10 men, down | 20 men, down |
|---|---|---|---|
| both off | 2.4–2.7 ms | 2.2–2.6 ms | 4.1 ms |
| on (before) | 3.2 ms (6 active, 69 µs each) | 4.8 ms (10 living, 266 µs each) | 5.8 ms (20 living, 141 µs each) |
| on (after) | 3.7 ms (6 active, 71 µs each) | 2.9 ms (10 living, 130 µs each) | 5.2 ms (8 living, 159 µs each) |

- **Changes to the living body:**
  - The joints' property names are made once (they were built from strings for every set, 135 a frame).
  - Stiffness and damping are only rewritten when they change by 3% (the aim moves every frame; the strength seldom does).
  - The floor under him is found five times a second, not every frame.
  - Beyond 15 m from the camera the muscles are re-aimed every 2nd frame, beyond 30 m every 3rd (the springs keep pulling in between).
- **At most `ClownLiving.MAX_LIVING` (8)** knocked-down men get the living body at once. The rest get the old scripted floor behaviour. Bleed-outs always get it.
- **Not changed:** the active upper body (six at most, about 70 µs each), and the knockdown and stumble thresholds.
- The standing numbers move about ±1 ms from run to run on this machine: treat the sub-millisecond differences as noise.

## 1 Dec (afternoon): the Rattlejack's scripted deaths for everyone, the slump redone, bleed-outs from any gun, grenade launches

Andrew: "the shotgun to the face isn't really landing the way i had hoped. I like how the rattle jack mixes his scripted fall with the active ragdoll. I'd like that to apply SOMETIMES to the other enemies. Also I think all the bleed out animations should be able to happen for any weapon (not just the shotgun) ... I'd rather they were thrown up in the air vertically and tumbling in air ragdoll at times when killed by grenade."

### Scripted deaths moved into the base clown
- The Rattlejack's staged-death machinery now lives in `Clown`, so every enemy has it (about 750 lines moved down from rattlejack.gd):
  - the balance (an inverted pendulum about the planted feet, its controller weakening);
  - corrective and stagger steps; two-bone leg IK; the head on a spring;
  - the grip letting go; wall guarding; the collapse;
  - the hand-over to the ragdoll from the same pose with every bone's speed.
- **What stays in the Rattlejack:** the Lewis gun, his own death choice, and the firing during the death rattle (the base `_rattle_fire` is an empty hook he overrides). The Zornhauptmann's overrides are unchanged.
- **Clash avoided with the Klappersoldat:** it now uses the base's `dying` and `force_death`, and its `_head` function is `_klapper_head`. The base's head-spring state is `_hd` / `_hd_v`. A base `_staged` flag marks a staged death, so the Klappersoldat's own `dying` never runs the base machinery.
- **Plain enemies** (`Clown._staged_kind`): at `staged_death_chance` 0.35 a fatal round (not heavy, a blast, a stake, the pinned, the downed, a broken leg, a dismembering hit, the machines) gives:
  - **headshot** (the head snaps back, he stands swaying and correcting, then the knees go);
  - **stagger** (a body shot drives him back two or three steps, then down).
  - The Rattlejack sets 0 and keeps choosing his own.
- **Measured** (test_staged, sandbox):
  - 9 of 29 WitzSoldaten and 10 of 30 clowns died staged;
  - forced headshot deaths handed over at 2.0–2.1 s, staggers at 0.95–0.98 s;
  - the pose jumped 0.000 m at the hand-over; the planted feet held within 0.045 m; each counted once.

### The face slump, redone as a staged death
- The ragdoll-only slump (one profile) didn't land.
- Now a shotgun in the face (`face_slump_chance` 0.45) is staged kind `slump`, for the Rattlejack too:
  - the head is thrown back hard (1.7× the headshot recoil) and the chest after it;
  - the helmet flies and the gun is out of his hands at 0.04 s;
  - the knees start folding at 0.06 s, down into a squat over his planted feet (0.58 m in 0.34–0.42 s).
- Then the ragdoll takes him back off his feet onto his backside and over (`_profile_slump_back`: no support, a little life in the legs and back, leaning back).
- Measured: handed over at 0.43 s from the same pose, feet within 0.036 m.

### Bleed-outs from any gun
- The Maxim is no longer excluded, and a round into the chest from the front bleeds out at `chest_bleed_chance` 0.25 from any gun (it was the shotgun only).
- Blasts and stakes still have their own deaths.
- The throat already happened with any gun.

### Grenade launches (`Clown._launch_body`)
- Killed by a blast close enough (strength over about 0.2, nothing in between), at `blast_launch_chance` 0.55 (0.9 since the evening, see below), the body goes up in one piece. Further out, or otherwise, the old flinging.
  - Every bone gets the same lift (4.8–6.6 m/s up, 0.6–2.2 m/s away), plus what one shared spin gives it about the body's middle: 4.5–8 rad/s about the axis across the throw, so mostly head over heels, a little sideways.
  - The ragdoll goes airborne (plain gravity, a little bounce, the landing watched), with the speed cap lifted for 2.2 s.
- Before, each bone was thrown its own random way, so the body flailed apart instead of flying as one.
- **Measured** (test_staged, a grenade 1 m in front, five each): the hips went from 0.90 m to 2.6–3.2 m up; the chest turned over 354–584° in the air; head to foot never more than 1.81 m (in one piece).

#### Higher and more often (1 Dec, evening)
Andrew: grenade kills still didn't really get launched. Measured with real stick grenades (24 soldiers, 0.8–2.9 m off): 6 of 18 kills went up, the chest rising 0.8–1.4 m. The frag profile's `fling` 0.55 multiplied into the chance halved it, and the lift was low.
- **Chance:** `blast_launch_chance` 0.9 × smoothstep(0.1, 0.4, strength) × lerp(0.75, 1, fling), so a grenade's lighter fling cuts it by a quarter at most, not half.
- **Lift:** 6.6–9.0 m/s up (2–4 m up in the open), 0.8–2.8 m/s away. Under a roof it goes only as high as the roof allows: a ray up from the body's middle caps the speed so it stops about 0.45 m under the ceiling.
- **The bodies not launched** get a little lift too (2.2 m/s × strength), so even they leave the ground a bit.
- **Measured** (same 24 grenades): 14 of 18 kills went up, the chest rising 1.9–3.3 m; the ones that didn't were at the edge of the kill range. test_staged (a fuel drum 1 m off): hips 0.9 → 3.8–4.6 m, turning over 385–545°, in one piece. test_grenade: the dead go up but end no more than 1 m across the floor.
- Tests updated: test_staged's height range (2.5–5 m), test_grenade's "thrown, not launched" (now: up, not across the room; bones under 22 m/s), and its "closest come apart" check is now a printed line (limbs off are rare since the dismemberment change).

### Also
- The hand that goes round to a hole in the back is the one whose shoulder is nearer the hole. The spine body's own x axis picked the wrong hand on the Rattlejack, whose bodies are turned round.
- A test forcing a death (`force_death`) gets that death: no bleed-out in its place. test_rattlejack switches bleed-outs off where it forces his deaths, since a chest round can bleed out now.
- **Renders** (test_staged `render staged launch`, sandbox camera):
  - the slump: the helmet flies, the head goes back, he squats straight down, then sits and goes over backwards;
  - the launch: straight up, upside down at the top, down in a heap.
- **Failing before today's changes, unchanged** (checked against the morning's code):
  - test_rattlejack: the headshot deaths' planted feet drift 0.04–0.07 m (the check wants less), and some hand-overs move a bone 0.4–0.8 m.
  - test_zornhauptmann: every slash's wind-up measures 0.00 m (thrusts pass). Forced slashes pass with the active body on and fail with it off, so it looks like how the test samples the swing, not the swing.
  - test_klapper: "still has meat and bone inside".

