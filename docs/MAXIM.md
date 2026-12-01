# The Maxim

Added 1 Dec 2026. Andrew asked for the Maxim machine gun, from his Tripo model, to replace the
machine guns on the nests and the gun the player carries after ripping one off. He wanted
accurate animations and sounds, the belt on the gun running down as it fires, a belt change
when it runs out, and key 5 to wield it at any time for testing.

## The model

- **Source:** `art/weapons/maxim/source/maxim_tripo.glb`, Andrew's Tripo model. It is one
  fused mesh, normalised to 1 m.
- **Build:** `art/weapons/maxim/source/build_maxim.py`, run with Blender as a Python module
  (`python3 build_maxim.py maxim_tripo.glb ../maxim.glb`). It writes
  `art/weapons/maxim/maxim.glb`. The steps:
  1. Weld the mesh (19,864 vertices down to 14,380).
  2. Cut out the moulded belt and the loose bullets (1,338 faces). The game draws its own
     belt.
  3. Patch the side plate the cut leaves open. The patch is two-sided, with UVs fitted to a
     plain spot of the plate.
  4. Split off the crank (712 faces) with its origin on the pivot.
  5. Turn the model to −Z, scale it ×1.1, and put the origin on the bore at the receiver
     front.
  6. Add empties for these markers: Muzzle, Feed, SightRear, SightFront, CrankPivot, Eject,
     Jacket, GripL, GripR and Trigger.

## `MaximGun` (`scripts/weapons/maxim_gun.gd`)

One node is used both in the hands and on the tripod. It loads the model, finds the crank and
the markers, and builds a procedural belt.

- **The belt:**
  - Canvas pockets, each holding a brass case and a copper bullet.
  - It leaves the feed block sideways, bends over 5 cm, then hangs and swings from the feed.
  - Rounds show for the pockets still loaded, plus a short empty tail (`TAIL` 3). The belt
    on the gun shortens as it fires.
  - Every shot jerks it up one pocket (the feed pull) and sets it swinging.
  - Empty pockets come out of the other side of the feed block, up to five. A fresh belt has
    none.
- **The crank:** it flicks forward 26° and back on every shot. During a belt change it is
  hauled through 45° by hand, twice.
- **Brass:** each shot drops a RigidBody case from the Eject marker, with an occasional tink.
- **The mount:** `ammo_box` adds the ammo box under the gun.

## On the nests (`mounted_gun.gd`, `front_mg.gd`)

- The player's nest (`MountedGun`) and the enemy nests on the front (`FrontMg`) are now
  Maxims. The old box-built gun (`MountedGun.build_gun`) is still in the file but nothing
  uses it.
- Every round calls `cycle()`, which kicks the gun, flicks the crank, jerks the belt and
  drops brass. The player's nest now plays the recorded `mg_shot` sounds; before this it was
  silent.
- **Enemy nest belt change:** on `FrontMg`, the belt runs down with its rounds. The RELOAD
  state pulls the old belt out, brings a new one up to the feed, and hauls the crank twice.
- **Ripping the gun off:** the player gets a full belt of 250 and at least two spare belts
  (from the box).

## In the hands (`fps_player.gd`, `view_model.gd`)

- **Key 5:** for testing, it always works. It fills an empty belt, gives at least three
  spare belts, and selects the Maxim.
- **Belts:** `FpsPlayer.maxim_belts` holds the spares. The HUD shows `Maxim n/250 +N belts`.
- **Running out:** with spares, firing an empty belt (or pressing R on a part-used belt)
  changes it. With none, the gun is dropped for the pistol, as before.
- **Firing:** each shot plays `mg_shot`, with a small camera punch, yaw jitter and shake.
  The gun kicks back and the crank, belt and brass all move.
- **The belt change:** `MAXIM_RELOAD` takes 4.0 s, and the new belt counts at `MAXIM_SEAT`
  3.38 s. The rigged left hand runs through these steps:

  | Time (s) | What happens | Sound |
  |---|---|---|
  | 0–0.3 | The gun rolls its feed side up. The left hand goes to the feed block. | `metal_rattle` |
  | 0.3–0.8 | The old belt is pulled out and drops away. | |
  | 0.8–1.3 | The hand goes down to the box. | |
  | 1.3–1.9 | The new belt's brass tab is brought up. | `rounds_in` |
  | 1.9–2.4 | The tab is pushed in and drawn through the feed block. | `mag_in` |
  | 2.4–2.7 | The gun rolls back, and the hand goes to the crank. | |
  | 2.7–3.02 | First haul of the crank. | `bolt_back`, `metal_snap` |
  | 3.04–3.38 | Second haul. The round is chambered and the belt counts. | `bolt_back`, `metal_snap` |
  | 3.4–4.0 | The hand goes back to the water jacket. | |

- **Grip:** `ARM_GRIPS[MAXIM]` puts the right hand on the spade grip and the left on the
  jacket, with `ARM_SIZE` 0.8.
- **Muzzle flash:** it comes from the model's Muzzle marker.

## Checks

- **`scenes/test_maxim.tscn`:** 22 checks, all pass headless. They cover:
  - key 5, the belt count on the gun and the crank flick;
  - brass, a short belt when low, and the belt change from spares, which seats at 3.38 s
    with one spare used;
  - with no spares, the gun is dropped for the pistol;
  - the nest is a Maxim with its box and cycles its belt.
- **Renders:** `scenes/look_maxim.tscn` (`-- --tag=x`, and `--mount` for the nest) saves
  rest, fire, low and the reload frames to `/tmp/look_maxim_<tag>_*`.
- **Regressions:** test_game, test_events and test_war pass.

## Not verified / known limits

- How it all feels in motion; only still frames were checked.
- The hanging belt is only partly in view from the hip; it shows best during the change.
- The empties coming out of the other side are simple canvas strips.
- The enemy nests' belt change was checked in code and by the war test, but not filmed.
