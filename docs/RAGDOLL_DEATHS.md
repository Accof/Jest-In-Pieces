# How bodies go down

The death reactions live in `ClownRagdoll` (an active ragdoll). Each death profile is a set of curves over time:

- muscle tone per joint group;
- `support`: a string that holds the pelvis up while the legs die;
- `sink`: how far the pelvis drops;
- `lean`/`side`: where the chest is pulled;
- `drift`: where the pelvis is walked along the floor.

## 30 Nov 2026: no more sliding and floating

Andrew: WitzSoldaten "slide or float out of a pose" when killed, and always seem to fall forward.

`test_fall_direction` now also measures how far the feet slide on the floor and how long the hips take to come down.

**Measured before**, rifleman shot in the head while aiming:
- feet slid 0.51 m on average, worst 1.26 m;
- the hips took 0.92 s to come down.

The strings held the pelvis up and walked it along while the legs died, so the body skated on planted feet and hung in the air.

**Changes:**
- **`hold_time` 0.6:** the support, sink and legs curves run in 60% of the time. The first 0.08 s, the jolt of the hit, is kept.
- **`drift_scale` 0.25:** the walk of the pelvis along the floor is a quarter of what it was.
- **`hold_sideways` 0.3:** the strings still hold the pelvis up, but pull it sideways at less than a third of the strength.
- **`topple` 1.1 m/s:** at death the chest and neck are tipped the way the death goes. That's 65% the profile's own lean and side, and 35% the shot's direction, so a man shot from the front goes away from the shooter. He falls over his feet instead of skating.
- **Riflemen pitch forward less:**
  - killed on the move, the forward tumble chance goes from 0.4 to 0.25;
  - a gut shot folds him forward 0.2 of the time instead of 0.35.

**After** (24 men per case, from the front):

| case | back / fwd / side | feet slide (avg, worst) | hips down |
|---|---|---|---|
| rifle aim, head | 19 / 4 / 1 (was 18 / 5 / 1) | 0.38 m, 0.59 m (was 0.51, 1.26) | 0.87 s (was 0.92) |
| rifle aim, chest | 23 / 1 / 0 | 0.51 m, 0.97 m (was 0.29, 0.60) | 0.80 s (was 0.84) |
| rifle crouch, head | 24 / 0 / 0 (was 19 / 5) | 0.11 m, 0.16 m (was 0.32, 1.01) | 0.35 s (was 0.50) |
| rifle walking, head | 23 / 1 / 0 (was 19 / 5) | 0.21 m, 0.34 m (was 0.30, 1.36) | 0.51 s (was 0.69) |
| club, head | 22 / 2 / 0 (was 18 / 6) | 0.28 m, 0.41 m (was 0.40, 1.03) | 0.68 s (was 0.87) |

The chest-shot case slides more than before. Toppling backwards from a full stand kicks the feet out forward, which a real fall does too, but it's worth watching.

In this test, riflemen already went back more often than not. Seeing them fall forward in play likely comes from shots from the side or behind, men killed running in a wave (the tumble), and gut shots. Those last two were cut, and the topple now follows the shot.

`look_rifle_death` takes `--side --head --held` to film the old ragdoll beside the new.

## 1 Dec 2026: the shotgun face slump, and bleeding out from the belly and the back
- A shotgun in the face sometimes (`Clown.face_slump_chance` 0.45) whips the head back and drops him onto his backside where he stood, slumping over backwards (`ClownRagdoll.profile_face_slump`). The rest of that blast doesn't throw the body.
- A fatal round in the belly or the back, or a shotgun in the chest, sometimes becomes a bleed-out like the throat's: hands on the wound, staggering, fighting on the floor, gushing and pooling.
- Details and measurements: docs/ACTIVE_RAGDOLL.md.

