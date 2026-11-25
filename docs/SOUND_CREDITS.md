# Sound credits

Every recording in `audio/sfx/` is cut from the free sound packs listed below
(experimental/battle, 25 Nov 2026). They were downloaded from OpenGameArt.org
with Andrew's go-ahead, unpacked keeping only the audio files, and turned into
game takes by `tools/build_sfx.sh` (which calls `tools/sfx_import.py`: onset
detection, single events cut with their natural tails, trimmed, faded,
normalised, sometimes low-passed or given a distant tail, 48 kHz mono Ogg
Vorbis). Re-run it with the packs unpacked into a folder:
`SRC=/path/to/packs tools/build_sfx.sh`.

**CC0** works need no credit; they are listed anyway so anyone can find the
source. **CC BY** works must be credited wherever the game's credits are shown
— the lines under "CC BY" below are that credit; keep them in the game's
credits screen when there is one.

## CC BY 3.0 — credit required

| Work | Author | Link | Used as |
|---|---|---|---|
| Boom Pack 1 | dklon | https://opengameart.org/content/boom-pack-1 | `grenade_boom`, `grenade_boom_far`, the crack in `shell_boom` |
| Boom Pack 2 | dklon | https://opengameart.org/content/boom-pack-2 | `grenade_boom`, `grenade_boom_far` |
| Whistles | dklon | https://opengameart.org/content/whistles | `whistle_far` (an officer's whistle down the line) |
| Rumble (explosion) | Michel Baradari | https://opengameart.org/content/rumbleexplosion | `grenade_boom` |
| 11 Male Human Pain/Death Sounds | Michel Baradari | https://opengameart.org/content/11-male-human-paindeath-sounds | `scream` (three takes) |

Licence: https://creativecommons.org/licenses/by/3.0/ — the recordings were
cut and processed (trimmed, faded, normalised, filtered, layered).

Suggested credits-screen text:

> Sound effects: "Boom Pack 1", "Boom Pack 2" and "Whistles" by dklon;
> "Rumble" and "11 Male Human Pain/Death Sounds" by Michel Baradari
> (all CC BY 3.0, via OpenGameArt.org); edited.

## CC0 — no credit required

| Work | Author | Link | Used as |
|---|---|---|---|
| The Free Firearm Sound Library | Ben Jaszczak et al. (Still North Media) | https://opengameart.org/content/the-free-firearm-sound-library | Mosin-Nagant → `rifle_shot`, `rifle_far`; Arisaka → `rifle_far`; S&W 642 → `revolver_shot`; Colt 1911 → `pistol_shot`; Carl Gustav M45 → `mp18_shot`; Winchester Model 12 → `shotgun_shot`; AK-47 bursts → `mg_shot` (per round), `mg_far` |
| Tiny Naval Battle Sounds Set | qubodup (Iwan Gabovitch) | https://opengameart.org/content/tiny-naval-battle-sounds-set | the earth in `shell_boom`, `shell_boom_far`, `artillery`, `artillery_near` |
| Chunky Explosion | Joth | https://opengameart.org/content/chunky-explosion | the body of `shell_boom`, `shell_boom_far`, `artillery`, `artillery_near` |
| Explosion Somewhere Far | pauliuw | https://opengameart.org/content/explosion-somewhere-far | `artillery` |
| Muffled Distant Explosion | NenadSimic | https://opengameart.org/content/muffled-distant-explosion | `artillery` |
| Cannon Fire | Thimras | https://opengameart.org/content/cannon-fire | `artillery`, `artillery_near` |
| 25 CC0 mud sfx | rubberduck | https://opengameart.org/content/25-cc0-mud-sfx | `imp_mud`, `fs_mud` |
| Grunts — male death and pain | thebardofblasphemy | https://opengameart.org/content/grunts-male-death-and-pain | `scream` |
| Crowd shouting/speaking ambience | StarNinjas | https://opengameart.org/content/crowd-shoutingspeaking-ambience | `crowd_far` (men going over, far off) |
| Fleshy bone break/snap SFX | Zane Little Music | https://opengameart.org/content/fleshy-bone-breaksnap-sfx | `bone_crack` |
| Deep bone crack/break SFX | Zane Little Music | https://opengameart.org/content/deep-bone-crackbreak-sfx | `bone_crack_big` |
| 8 wet squish, slurp impacts | Independent.nu | https://opengameart.org/content/8-wet-squish-slurp-impacts | `flesh_hit` |
| Windy ambient noise | Some Weirdo | https://opengameart.org/content/windy-ambient-noise | `wind` (loop) |
| Wind | IgnasD | https://opengameart.org/content/wind | `wind_gust` |
| Crows | IgnasD | https://opengameart.org/content/crows-singing | `crows` |
| Crow caw | zeroisnotnull | https://opengameart.org/content/crow-caw | `crows` |
| Fire crackling | AntumDeluge | https://opengameart.org/content/fire-crackling | `fire_loop` |
| Flare ignition | qubodup | https://opengameart.org/content/flare-ignition | `flare_launch` |

## Own work (CC0)

| Sound | How |
|---|---|
| `plane_drone` | synthesised by `tools/synth_plane_drone.py` (no free recording of a WW1 aero engine was reachable) |
| player gun layer | the old synthesised shots (`tools/synth_under/`, own work) mixed 6–8 dB under `rifle_shot`, `revolver_shot`, `pistol_shot`, `mp18_shot`, `shotgun_shot` |
| every other sound with no file in `audio/sfx/` | the original placeholders synthesised in `scripts/fx/sfx_synth.gd` |

## Downloaded, not used yet

Also fetched on 25 Nov, all CC0 unless marked, in Andrew's Downloads folder
for later: Gunshot Sounds (Tabasco; a second Mosin-Nagant, a CZ-52, an SKS, a
shotgun), 25 CC0 bang/firework SFX and 100 CC0 SFX ×2 (rubberduck), Dark
Ambiences (Ogrebane), loopable rain (Ylmir), gun reload sounds (BMacZero),
pain sounds (EmoPreben), the Light Machine Gun shot (KuraiWolf, CC BY 4.0) and
Michel Baradari's chaingun/pistol/rifle/shotgun shots (CC BY 3.0). If any of
those goes into `audio/sfx/`, add its row above.

`RECORDINGS=0` in the environment plays the old synthesised placeholders
instead (for comparing).
