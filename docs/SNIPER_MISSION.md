# The Observation Tree — the sniper mission (27 Nov 2026)

Andrew: "I'd also like a sniper mission." Chosen: behind a bunker door (a set piece like the MG
nest), an observation tree as the hide, targets then get out. Scripts: `scripts/events/sniper_tree.gd`
(`SniperTree extends EventRoom`), `scripts/events/sniper_figure.gd` (`SniperFigure`, the men's parts).

## The set
- A 200 x 370 m slice of the Front at dawn: a heightmap ground (fine rows across the trenches,
  coarse elsewhere) in the Front's own mud shader (`mud_terrain.gdshader`, the scanned sets; the
  vertex colour and UV2 written as the shader reads them: wetness, trench floor, edge distance,
  damage; sky, puddles), trimesh collision.
- Their fire trench 175 m out (a gentle wobble), a fire step 1.45 m up so a man on it shows head
  and shoulders over two rows of hessian sandbags (instanced; collision along them); two blown
  stretches where a man walking the trench is seen; the support trench at 235 m; a communication
  trench between; 88 shell holes (some holding water); two belts of wire with gaps; 52 shell-stripped
  trees in the field and on the skyline; smoke going up behind their line; the dead of earlier days
  in the field (corpses).
- The hide: a hollow steel trunk painted as bark (`rough_wood` outside, `rusty_metal_04` inside),
  7.5 m, a platform at 3.5 m, a slit across the front at eye height, the hatch (exit door) behind.
- The light: the Front's dawn (`FrontAtmosphere.make_environment(1)`, its sun and camera), the
  depth fog pushed back (70-520 m) so the line can be seen; the level's own environment and sun are
  given back on leaving (`_dawn(false)` in `_exit_tree`).

## The rifle (`SniperRifle`, new options; the high wire keeps its defaults)
- `fov_scope` 5.5 (a head at 175 m is a target), traverse +-40, elevation -12..+6.
- `ballistic`: rounds fly at 740 m/s under gravity, the sight zeroed at 175 m (a round crosses the
  line of sight there); each frame's stretch of flight is a ray (`FpsPlayer.shoot_ray(..., reach)`).
  Leading a moving man and holding over/under for range are real.
- `breathing`: the reticle drifts through the glass; Shift holds the breath (still for 3.5 s, then
  it shakes until breathed back).

## The men (`SniperFigure`: parts, not brains)
- 8 riflemen on their step: down out of sight, up 2.5-5.5 s firing at our line, down 4-11 s;
  heads down when a round cracks near.
- **Named:** their officer (a Zornhauptmann) walking the fire trench through both blown stretches
  and up on the OP with his glasses (6-7 s); the Maxim's gunner and loader behind a sandbag
  horseshoe on the parapet; a signal runner out of the support trench and across 55 m of open
  ground to the fire trench (more runners follow the first); their sniper behind a steel loophole
  plate built round his aiming eye.
- Ours: a wave of 7 every 36-48 s (the first at 9 s) runs at their wire from behind the tree;
  their Maxim (13% a round) and their riflemen cut them down. With the gun's crew dead some get
  through to their trench.

## Exposure, their sniper, their guns
- Every shot gives the tree away: +0.7 (+0.3 more within 4 s of the last); it fades 0.05 a second.
- Their sniper, over 1.2: up to the hole, a flickering glint for 1.6 s, then the round (55 % at the
  slit, 30 damage); down 5-9 s.
- Over 4.5 the tree is spotted: ranging shells every 7 s at 70, 45, 25, 10 m, then the tree
  (85 damage); falling exposure walks them back. A patient sniper (a shot every 4 s or so) is never
  found.
- The hatch opens when all five are down or once they have the range (two shells): finish, get out.
- Prizes: 5 named GOLD (15 tickets, full health, an upgrade), 4 SILVER (10, 60, upgrade), 2-3 BRONZE
  (6, 30); +1 ticket per two other kills; +5 if never spotted.

## Test
`scenes/test_sniper.tscn [-- render]`: a bot (watches the first wave, then holds its breath, leads,
holds over, fires, breathes) - 13 checks. First passing run: 7 rounds, 4 named down (all in the
neck at 176-178 m, their sniper through his loophole), their sniper glinted and fired 3 times, the
Maxim killed 2 of ours while manned, the guns ranged on the tree, the hatch opened, the bunker's
light came back.

## Known
- The waves of ours are scripted runners (`SniperFigure` "charger"), not the war's soldiers.
- No climbing: you arrive on the platform; the hatch takes you back.
- The officer's and men's movement is scripted along routes (no reaction beyond heads-down and
  running when hurt).
