#!/bin/bash
# Build res://audio/sfx/*.ogg from the downloaded CC0 / CC BY packs
# (experimental/battle, 25 Nov 2026). Levels: --loud sets each take's loudest 50 ms
# to the level the placeholders were mixed at (see sfx_import.normalise); the
# player's guns get the old synthesised shot mixed under (tools/synth_under/,
# own work) for the punch of a gun fired beside you. Sources and licences: docs/SOUND_CREDITS.md.
# SRC is the folder the packs were unpacked into (audio files only):
#   SRC=/tmp/snd/x tools/build_sfx.sh
set -e
cd "$(dirname "$0")/.."
S="${SRC:-/tmp/snd/x}"
L="$S/Prepared SFX Library/Prepared SFX Library"
N="$S/qubodup-NavalBattleSoundSet-cc0_0/qubodup-NavalBattleSoundSet-cc0"
I="python3 tools/sfx_import.py"
mkdir -p audio/sfx && rm -f audio/sfx/*.ogg      # (the .import files stay: Godot re-imports what changed)

echo "== guns (Free Firearm Sound Library, CC0)"
# the player's SMLE and the enemy riflemen: Mosin-Nagant, close and dry
$I cut "$L/Mosin Nagant/M_21P.wav" --name rifle_shot --max 4 --tail 1.6 --end_db -64 --loud -6 --under tools/synth_under/rifle_shot.wav@-7 --attack
# a rifle across the field: the same rifle recorded far off, its 4 s roll
$I cut "$L/Mosin Nagant/M_26P.wav" --name rifle_far --max 3 --tail 3.5 --lp 3500 --loud -11 --attack
$I cut "$L/Arisaka/E_18P.wav" --name rifle_far --max 2 --tail 3.5 --lp 3000 --append --loud -11 --attack
# revolver: S&W 642 (.38)
$I cut "$L/Smith & Wesson 642/V_27P.wav" --name revolver_shot --max 2 --tail 1.4 --end_db -62 --loud -6 --under tools/synth_under/revolver_shot.wav@-7 --attack
$I cut "$L/Smith & Wesson 642/V_22P.wav" --name revolver_shot --max 2 --tail 1.4 --append --gap 1.0 --loud -6 --under tools/synth_under/revolver_shot.wav@-7 --attack
# pistol: Colt 1911 (period-correct)
$I cut "$L/1911/A_42P.wav" --name pistol_shot --max 2 --tail 1.4 --end_db -62 --loud -7 --under tools/synth_under/revolver_shot.wav@-8 --attack
# MP18: Carl Gustav M45 (9 mm open bolt, the MP18's descendant), single shots
$I cut "$L/Carl Gustav M45/G_20P.wav" --name mp18_shot --max 3 --tail 1.0 --end_db -60 --loud -8 --under tools/synth_under/mp18_shot.wav@-7 --attack
# trench shotgun: Winchester Model 12, the actual WW1 trench gun
$I cut "$L/Model 12/K_22P.wav" --name shotgun_shot --max 2 --tail 1.8 --gap 1.0 --loud -5 --under tools/synth_under/shotgun_shot.wav@-6 --attack
$I cut "$L/Model 12/K_17P.wav" --name shotgun_shot --max 2 --tail 1.8 --gap 1.0 --append --loud -5 --under tools/synth_under/shotgun_shot.wav@-6 --attack
# the Maxim, per round: rounds cut from slow full-auto bursts, each with a short room tail
$I cut "$L/AK-47/C_27P.wav" --name mg_shot --max 8 --gap 0.08 --thresh -16 --tail 0.25 --fade 0.02 --loud -8 --attack
# a machine gun across the field: whole bursts, far away
$I cut "$L/AK-47/C_27P.wav" --name mg_far --max 2 --gap 1.5 --tail 2.6 --far --lp 1600 --far_tail 2.5 --overlap --loud -11 --attack
$I cut "$L/AK-47/C_29P.wav" --name mg_far --max 2 --gap 1.5 --tail 2.6 --far --lp 1500 --far_tail 2.5 --overlap --append --loud -11 --attack
$I cut "$L/AK-47/C_34P.wav" --name mg_far --max 4 --gap 1.5 --tail 3.0 --far --lp 1300 --far_tail 2.5 --append --loud -11 --attack

echo "== explosions"
# grenades: the dklon boom packs (CC BY 3.0) and Michel Baradari's rumble (CC BY 3.0)
$I whole "$S/boom_pack/boom1.wav" "$S/boom_pack/boom4.wav" "$S/explosions_2/explosion_4.wav" "$S/single/rumble.flac" --name grenade_boom --tail 2.5 --loud -4 --attack
# shells: layered - a crack, a heavy body, earth coming down (Chunky Explosion, water-surface
# explosions and metal explosion: CC0)
for k in 1 4 6 8; do
  $I layer "$S/boom_pack/boom1.wav@0@-6@" "$S/single/Chunky Explosion.mp3@0.01@0@" "$N/WaterSurfaceExplosion0$k.wav@0.12@-5@4500" --name shell_boom --tail 5.0 --loud -4
done
$I layer "$N/ExplosionMetal.wav@0@-3@" "$S/single/Chunky Explosion.mp3@0.02@0@" "$N/WaterSurfaceExplosion02.wav@0.15@-6@4000" --name shell_boom --tail 5.0 --loud -4
# the same, heard from across the field (Explosion plays <sound>_far beyond FAR_AT)
$I whole "$S/boom_pack/boom1.wav" "$S/boom_pack/boom4.wav" "$S/explosions_2/explosion_4.wav" --name grenade_boom_far --tail 3.5 --far --lp 1800 --far_tail 2.0 --loud -9
for k in 1 4 6; do
  $I layer "$S/single/Chunky Explosion.mp3@0@0@" "$N/WaterSurfaceExplosion0$k.wav@0.1@-6@3000" --name shell_boom_far --tail 5.0 --far --lp 1500 --far_tail 2.5 --loud -8
done
# the guns behind the lines and shells landing far off (CC0)
$I whole "$S/single/NenadSimic - Muffled Distant Explosion.wav" "$S/single/explosion_somewhere_far.mp3" --name artillery --tail 5.0 --lp 700 --loud -9
$I whole "$S/single/Chunky Explosion.mp3" "$S/single/cannon_fire_0.ogg" "$N/GunShotGverb.wav" --name artillery --tail 5.0 --far --lp 500 --far_tail 3.0 --append --loud -9
$I whole "$S/single/Chunky Explosion.mp3" "$N/WaterSurfaceExplosion03.wav" "$S/single/cannon_fire_0.ogg" --name artillery_near --tail 4.5 --far --lp 1400 --far_tail 2.5 --loud -8

echo "== impacts, steps (25 CC0 mud sfx)"
$I whole $(for k in 01 03 05 07 09 11; do echo "$S/25-CC0-mud-sfx/mud_$k.ogg"; done) --name imp_mud --tail 0.6 --fade 0.05 --loud -11 --attack
$I whole $(for k in 13 15 17 19 21 23; do echo "$S/25-CC0-mud-sfx/mud_$k.ogg"; done) --name fs_mud --tail 0.5 --fade 0.05 --gain -4 --loud -14

echo "== voices"
# men hit and dying (CC0, thebardofblasphemy); Michel Baradari's pain/death (CC BY 3.0)
$I split "$S/single/death pain grunts.wav" --name scream --max 12 --thresh -28 --gap 0.3 --minlen 0.5 --tail 2.5 --loud -10
$I whole "$S/michelbaradari-human/player/die1.wav" "$S/michelbaradari-human/player/die2.wav" "$S/michelbaradari-human/player/deathh.wav" --name scream --tail 2.5 --append --loud -10
# men shouting across the field (CC0, StarNinjas)
$I loop "$S/single/crowd_shouting_0.ogg" --name crowd_far --len 24 --lp 2200 --gain -6 --loud -14

echo "== gore (CC0: Zane Little Music's bone breaks, Independent.nu's wet impacts)"
$I whole "$S/deep_breaks/Deep Break 1.wav" "$S/deep_breaks/Deep Break 3.wav" "$S/deep_breaks/Deep Break 5.wav" "$S/deep_breaks/Deep Break 7.wav" --name bone_crack_big --tail 1.2 --loud -8 --attack
$I whole "$S/wet_breaks/Wet Break 1.wav" "$S/wet_breaks/Wet Break 2.wav" "$S/wet_breaks/Wet Break 4.wav" "$S/wet_breaks/Wet Break 6.wav" "$S/wet_breaks/Wet Break 8.wav" --name bone_crack --tail 0.9 --loud -9 --attack
$I whole $(for k in 1 2 3 4 5 6 7 8; do echo "$S/independent_nu_ljudbank-wet_squish_slurp_impacts/impsplat/impactsplat0$k.mp3.flac"; done) --name flesh_hit --tail 0.7 --fade 0.08 --loud -9 --attack

echo "== ambience"
$I loop "$S/single/windy_ambiance_0.ogg" --name wind --len 40 --start 20 --lp 3000 --gain -4 --loud -11
$I whole "$S/wind/wind/Wind.ogg" "$S/wind/wind/Wind2.ogg" --name wind_gust --tail 7.0 --fade 1.5 --gain -4 --loud -14
$I whole "$S/single/Crows.ogg" --name crows --tail 9.5 --fade 1.5 --gain -8 --loud -17
$I whole "$S/single/crow_caw.wav" --name crows --tail 1.0 --gain -8 --append --loud -17
$I loop "$S/single/fire-1.wav" --name fire_loop --len 2.6 --gain -3 --loud -12
# the officer's whistle down the line: two blasts, far (dklon whistles, CC BY 3.0)
$I layer "$S/whistles/whistle_1.wav@0@0@" "$S/whistles/whistle_1.wav@0.42@0@" --name whistle_far --tail 2.5 --far --lp 3500 --far_tail 1.5 --loud -12
$I layer "$S/whistles/whistle_3.wav@0@0@" "$S/whistles/whistle_3.wav@0.35@0@" "$S/whistles/whistle_3.wav@0.7@-2@" --name whistle_far --tail 2.5 --far --lp 3200 --far_tail 1.5 --loud -12
# a flare going up (CC0, qubodup)
$I whole "$S/single/ignition.flac" --name flare_launch --tail 2.0 --loud -12

echo "== synthesised"
python3 tools/synth_plane_drone.py

ls audio/sfx | sed 's/_[0-9]*\.ogg$//; s/\.ogg$//' | sort | uniq -c
du -sh audio/sfx
