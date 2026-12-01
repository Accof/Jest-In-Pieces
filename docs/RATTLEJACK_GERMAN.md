# The Rattlejack's German model (1 Dec 2026)

Andrew asked for the machine gunner Rattlejack to wear his new Tripo model. The game has a German theme, and a lone British soldier among them was strange. The Rattlejack should behave exactly as before; only the model changes.

This replaces the "Body" part of the Rattlejack doc (`claude/rattlejack.md`). Everything he does is unchanged: the bursts, the hip fire, the staged deaths, the Death Rattle, the wall guard, and the helmet that shoots off. He still carries his Lewis gun; see "Not done" below.

## The model
- **Source:** `art/rattlejack/source/rattlejack_german_tripo.glb`, Andrew's Tripo model. It is a stocky soldier in a long torn greatcoat down to the shins, a Stahlhelm, puttees and boots, a painted clown grin, and a bedroll and striped scarf on his back. It is one 20k-vertex mesh with three 4K maps: colour, metal/roughness and normal.
- **Build:** `tools/build_rattlejack_german.py`, run with Blender's Python. It is adapted from the dark WitzSoldat's build:
  ```
  python3 tools/build_rattlejack_german.py <tripo.glb> art/witzsoldat/witzsoldat.blend art/rattlejack
  ```
  It writes the same files the old build did (`rattlejack.glb`, `rattlejack_gibs.glb`, `rattlejack_helmet.glb` and `rattlejack.json`) plus `rattlejack.blend`, which is not kept in the repo.
  - **Scale:** the old Rattlejack's 1.91 m to the top of the helmet.
  - **Skeleton:** the WitzSoldat's, with the joints moved to this model. They were measured from its T-pose:
    - neck cut 1.645, under the chin;
    - shoulder at x 0.30, elbow 0.50, wrist 0.69 (the sleeve's cuff); the arms slope from 1.45 down to 1.375 and come forward a little;
    - armpit 1.32;
    - crotch 0.80, knee 0.48, ankle 0.11.
  - **The coat:** below the crotch it goes with the thighs, as on the dark WitzSoldat.
  - **The helmet:** cut off by its metal map, which is high over the whole shell and low on the face. A dark cropped scalp is left under it, and the helmet gets a dark liner.
  - **The sleeves:** they hang below the armpit out past the hip pouches, so anything further out than 0.36 m and above 1.15 m counts as arm (`arm_zone`). A first build left those vertices on the chest, and they stretched into spikes beside him.
- **Body spec:** `Clown.BODIES["rattlejack"]` uses `pbr` and `share_material` like the dark WitzSoldat. It keeps the model's own PBR maps, and the gibs and helmet take the body's material. The old cloth override (`surface`) and helmet roughness are gone: the maps carry the look.
- **Removed:** the old British model's textures in `art/rattlejack`. Its build, `tools/build_rattlejack.py`, is kept for the record.

## Checks
- **test_rattlejack model:** all pass.
  - The Rattlejack model on the shared 21-bone skeleton and 16 physical bones.
  - Helmet on, and it shoots off.
  - Lewis gun with its pan.
  - About 1.9 m tall, with the head at 1.64 m and the ankles at 0.11 m.
  - Health 100.
- **test_rattlejack deaths:** the same failures as on the old model, and fewer of them (6 against 8 on the same run of the old code):
  - the headshot's planted feet drift 0.07 m;
  - some hand-overs to the ragdoll jump 0.36–0.62 m.
- **test_game and test_dismember:** pass.
- **Renders** (`scenes/look_rattlejack.tscn`, and test_rattlejack `deaths render`):
  - front, side and back;
  - the face;
  - the helmet shot off;
  - a leg and an arm off;
  - aiming the Lewis gun from the hip;
  - the headshot death;
  - the Death Rattle.

## Not done
- He still has the **Lewis gun**, a British gun. A German MG 08/15 would suit the new model better, if wanted.
- The cropped scalp under the helmet shows pale and dusty in the game, not dark. The dark WitzSoldat's goes through the same code.
- Not played by hand.
