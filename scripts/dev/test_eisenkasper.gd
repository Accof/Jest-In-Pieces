extends Node
## (1 Dec 2026) Der Eisenkasper on the real battlefield (the Drowned Front, floor 2),
## with his brain, headless:
##   place    the director puts one across No Man's Land and one in each side's
##            trenches, out of the player's sight, as a beat (PATROL) duty
##   walk     they walk their routes for 40 s: never stuck, feet planted (no slip),
##            footfalls, the waist within its limits
##   fight    one sees the player 15 m off: guns up, both guns firing in bursts,
##            walking at him, a reload; he does not back off or take cover
##   kill     shot to death: one kill, the shutdown, the ragdoll, the landing, oil
##   budget   the director's caps: no more than eisen_per_floor a floor
## Prints EISENKASPER: <n> failed.
var failed := 0
var game: Node


func _check(ok: bool, what: String) -> void:
	print(("   ok    " if ok else "   FAIL  ") + what)
	if not ok:
		failed += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	_run()


func _run() -> void:
	Engine.set_meta(&"test_save", true)
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await _frames(1)
	seed(1917)
	game.rng.seed = 1917
	game.start_run()
	FpsPlayer.god_mode = true
	FrontWar.auto_attacks = false
	game.floor_number = 2
	game.next_floor()
	await _frames(3)
	var dir: FrontDirector = game.director
	var pl: FpsPlayer = game.player
	_check(dir != null, "the Front has its director")
	if dir == null:
		print("EISENKASPER: %d failed" % failed)
		get_tree().quit()
		return
	dir.auto_events = false
	pl.set_physics_process(false)

	print("-- place")
	var placed: Array[Eisenkasper] = []
	var kinds := []
	dir.eisen_per_floor = 3
	for where: String in ["field", "theirs", "ours"]:
		dir.eisen_where = {where: 1.0}
		var r: Dictionary = dir.run_event("eisenkasper")
		if r.ok:
			placed.append(r.soldiers[0])
			kinds.append(r.point.kind)
			var e: Eisenkasper = r.soldiers[0]
			print("      %s: at %s, %.0f m from the player, side %s, route %d legs" % [r.point.kind, e.global_position.snapped(Vector3.ONE * 0.1), e.global_position.distance_to(pl.global_position), e.side, (r.point.route as Array).size()])
		else:
			print("      %s: %s" % [where, r.why])
	_check(placed.size() >= 2, "placed in %d of 3 kinds of ground (%s)" % [placed.size(), ", ".join(kinds)])
	_check(kinds.has("field"), "one sent across No Man's Land")
	var hidden := true
	for e in placed:
		if dir.visible_to_player(e.global_position):
			hidden = false
	_check(hidden, "each put where the player cannot see him")
	dir.eisen_per_floor = placed.size()
	var budget: Dictionary = dir.run_event("eisenkasper")
	_check(not budget.ok, "no more than eisen_per_floor (%s)" % budget.get("why", ""))

	print("-- walk")
	var start := {}
	var travelled := {}
	var last := {}
	var still := {}
	var stuck := {}
	for e in placed:
		start[e] = e.global_position
		last[e] = e.global_position
		travelled[e] = 0.0
		still[e] = 0.0
		stuck[e] = 0.0
	for i in 40 * 60:
		await get_tree().physics_frame
		for e in placed:
			if not is_instance_valid(e) or e.dead:
				continue
			var p: Vector3 = e.global_position
			var step: float = Vector2(p.x - last[e].x, p.z - last[e].z).length()
			travelled[e] = float(travelled[e]) + step
			last[e] = p
			var wants: bool = e.brain != null and e.brain.intended_speed > 0.1 and e.state_name == "walk"
			still[e] = float(still[e]) + 1.0 / 60.0 if (wants and step < 0.0005) else 0.0
			stuck[e] = maxf(float(stuck[e]), float(still[e]))
	for e in placed:
		print("      %s: walked %.1f m in 40 s, %d footfalls, longest stuck %.1f s, planted foot slip %.3f m, twist at most %.0f deg, turning steps %d" % [
			e.get_meta(&"director_event", "?"), travelled[e], e.footfalls, stuck[e], e.planted_slip, e.max_twist_seen, e.steps_turning])
	var walked_all := true
	var never_stuck := true
	var grounded := true
	for e in placed:
		walked_all = walked_all and float(travelled[e]) > 5.0 and e.footfalls > 8
		never_stuck = never_stuck and float(stuck[e]) < 6.0
		grounded = grounded and e.planted_slip < 0.02
	_check(walked_all, "each walked his route (5+ m, 8+ footfalls)")
	_check(never_stuck, "none stuck (wanting to walk but not moving) for 6 s")
	_check(grounded, "planted feet stay put (slip under 2 cm)")

	print("-- fight")
	var g: Eisenkasper = null
	for e in placed:
		if is_instance_valid(e) and not e.dead:
			g = e
			break
	_check(g != null, "still going after 40 s on the battlefield (no side in the war: the soldiers leave him be)")
	if g == null:
		print("EISENKASPER: %d failed" % failed)
		get_tree().quit()
		return
	# the player 15 m in front of him, in the open on the field
	var fwd := Vector3(g.global_basis.z.x, 0, g.global_basis.z.z).normalized()
	var at := g.global_position + fwd * 15.0
	var m: FrontMaze = game.maze
	at = m.keep_walkable(at)
	at.y = m.floor_height(at)
	pl.global_position = at
	pl.set_physics_process(true)
	var b := g.brain
	b.alert(pl.global_position)
	var shots0 := g.shots
	var d0 := g.global_position.distance_to(pl.global_position)
	var raised := 0.0
	var backed := false
	var reloads := 0
	var was_reload := false
	var dmin := d0
	for i in 20 * 60:
		await get_tree().physics_frame
		if g.dead:
			break
		raised = maxf(raised, g._raise)
		var dd := g.global_position.distance_to(pl.global_position)
		if dd > dmin + 0.5:
			backed = true
		dmin = minf(dmin, dd)
		if g.reload_t > 0.0 and not was_reload:
			reloads += 1
		was_reload = g.reload_t > 0.0
		if i == 10 * 60:
			b.pan_rounds = 20                 # (a short drum, to see a reload in time)
			b.rounds = mini(b.rounds, 6)
	print("      from %.1f m: %d pairs fired, guns up %.2f, closest %.1f m, reloads %d, bursts %d" % [d0, g.shots - shots0, raised, dmin, reloads, b.bursts])
	_check(g.shots - shots0 >= 10, "he fires both guns at the player (%d pairs)" % (g.shots - shots0))
	_check(raised > 0.9, "the guns come up to fire")
	_check(dmin < d0 - 2.0 and not backed, "he walks at the player and never backs off (%.1f -> %.1f m)" % [d0, dmin])
	_check(b.bursts >= 2, "in bursts (%d)" % b.bursts)
	_check(reloads >= 1, "the drums run dry and are reloaded")

	print("-- kill")
	var kills0: int = game.kills
	var chest: PhysicalBone3D = g.ragdoll.bones[&"Chest"]
	var hits := 0
	while not g.dead and hits < 60:
		var from := pl.camera.global_position
		var dirv := (chest.global_position - from).normalized()
		g.hit({collider = chest, position = chest.global_position - dirv * 0.1, direction = dirv, damage = 60.0, impulse = 12.0,
			heavy = false, can_dismember = false, shot_id = 9000 + hits, weapon = "Rifle", by_player = true})
		hits += 1
		await _frames(2)
	_check(g.dead, "shot dead (%d rounds of 60)" % hits)
	var lost: int = g.mech.gone_count()
	_check(lost >= 3, "plates shot off him on the way (%d of %d)" % [lost, g.mech.parts.size()])
	_check(g.shutdowns == 1 and not g.ragdoll.active, "the shutdown first, not the ragdoll")
	_check(int(game.kills) - kills0 == 1, "the kill counts at once (%d)" % (int(game.kills) - kills0))
	# the double-knee shutdown: down on both knees together, upright there a
	# while, the eyes out, then over onto his face
	var sk := g.skeleton
	var knees_at := -1.0
	var both := 99.0
	var upright_min := 99.0
	var eyes_out_at := -1.0
	var rag_at := -1.0
	var tt := 0.0
	var ground: float = g.global_position.y
	for i in 6 * 60:
		await get_tree().process_frame
		tt += 1.0 / 60.0
		if not g.ragdoll.active:
			var kl := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("LeftLowerLeg")).origin).y - ground
			var kr := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("RightLowerLeg")).origin).y - ground
			if knees_at < 0.0 and kl < 0.16 and kr < 0.16:
				knees_at = tt
			if knees_at < 0.0:
				both = minf(both, absf(kl - kr))
			if knees_at > 0.0 and tt < knees_at + 1.2:
				var hd := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head")).origin
				var hp := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Hips")).origin
				upright_min = minf(upright_min, (hd - hp).normalized().y)
		if eyes_out_at < 0.0 and not g._powered:
			eyes_out_at = tt
		if rag_at < 0.0 and g.ragdoll.active:
			rag_at = tt
	print("      knees down %.2f s, knees apart %.2f m, upright %.2f, eyes out %.2f s, ragdoll %.2f s" % [knees_at, both, upright_min, eyes_out_at, rag_at])
	_check(knees_at > 0.4 and knees_at < 1.3, "both knees on the ground at %.2f s" % knees_at)
	_check(both < 0.06, "the knees together (%.2f m apart in height at most)" % both)
	_check(upright_min > 0.85, "upright on his knees (%.2f)" % upright_min)
	_check(eyes_out_at > knees_at + 0.9 and rag_at > eyes_out_at, "eyes out on his knees, before he goes over (%.2f, %.2f)" % [eyes_out_at, rag_at])
	await _frames(3 * 60)
	_check(g._landed, "a heavy landing")
	var cpb: PhysicalBone3D = g.ragdoll.bones[&"Chest"]
	var nb: PhysicalBone3D = g.ragdoll.bones[&"Neck"]
	var face := (nb.global_position - cpb.global_position)
	print("      chest %s head %s" % [cpb.global_position.snapped(Vector3.ONE * 0.01), nb.global_position.snapped(Vector3.ONE * 0.01)])
	_check(cpb.global_position.y - ground < 0.35 and nb.global_position.y - ground < 0.35, "flat on the ground")
	_check(face.dot(g._fall_dir) > 0.25, "fallen forward, head first (%.2f)" % face.dot(g._fall_dir))
	_check(g.mech.gone_count() >= lost, "what was shot off stays off (%d)" % g.mech.gone_count())
	_check(int(game.kills) - kills0 == 1, "one kill (%d)" % (int(game.kills) - kills0))
	for i in 10 * 60:
		await get_tree().physics_frame
		if g.puddled:
			break
	_check(g.puddled, "an oil puddle under him")
	print("-- opening wave")
	# a fresh floor's count: the director opens it with 4-5, whatever its mode or live cap
	dir.events_run["eisenkasper"] = 0
	dir.eisen_opening = -1
	dir._eisen_opened = 0
	dir._eisen_fails = 0
	dir._eisen_retry = 0.0
	dir.mode = FrontDirector.Mode.COMBAT          # (no lull needed)
	dir.auto_events = true
	var live0: int = dir.live.size()
	var before: int = game.clowns.filter(func(c: Variant) -> bool: return c is Eisenkasper and is_instance_valid(c) and not c.dead).size()
	for i in 12 * 60:
		await get_tree().physics_frame
		if dir.eisen_opening > 0 and dir._eisen_opened >= dir.eisen_opening:
			break
	var now: int = game.clowns.filter(func(c: Variant) -> bool: return c is Eisenkasper and is_instance_valid(c) and not c.dead).size()
	_check(dir.eisen_opening >= 4 and dir.eisen_opening <= 5, "4-5 rolled for the floor (%d)" % dir.eisen_opening)
	_check(now - before == dir.eisen_opening, "all of them in, within 12 s (%d new)" % (now - before))
	_check(dir.live.size() <= live0, "not in the director's live count (%d -> %d)" % [live0, dir.live.size()])
	# the crossings head for the player's line
	var toward := 0
	var crossing := 0
	for c in game.clowns:
		if c is Eisenkasper and is_instance_valid(c) and not c.dead:
			var duty := c.get_node_or_null("Duty") as BattleDuty
			if duty != null and duty.route.size() >= 3 and dir.sector_of(duty.route[0]) == FrontDirector.Sector.FIELD:
				crossing += 1
				var pz: float = game.player.global_position.z
				if absf(duty.route[duty.route.size() - 1].z - pz) < absf(duty.route[0].z - pz):
					toward += 1
	_check(toward >= 1, "crossing No Man's Land toward the player (%d of %d crossings)" % [toward, crossing])
	await _bunker()
	print("EISENKASPER: %d failed" % failed)
	get_tree().quit()


## (1 Dec, Andrew: "Add him to bunkers too") A bunker floor: he is there, he
## walks its corridors, he fights, and he dies in them (walls close about).
func _bunker() -> void:
	print("-- bunker")
	game.floor_number = 0
	game.next_floor()
	await _frames(3)
	var pl: FpsPlayer = game.player
	var eks: Array = game.clowns.filter(func(c: Variant) -> bool: return c is Eisenkasper)
	_check(eks.size() == game.eisen_bunker_base and not (game.maze is TrenchMaze), "floor 1, a bunker: %d Eisenkasper (%d)" % [game.eisen_bunker_base, eks.size()])
	if eks.is_empty():
		return
	var g: Eisenkasper = eks[0]
	_check(int(game.remaining) == game.clowns.size(), "he counts toward the floor's kills (%d of %d)" % [game.remaining, game.clowns.size()])
	# brought within sight of the player down a corridor: he comes on and fires
	var p0 := g.global_position
	var steps0 := g.footfalls
	for i in 15 * 60:
		await get_tree().physics_frame
	print("      in 15 s: %.1f m from where he started, %d footfalls, slip %.3f" % [g.global_position.distance_to(p0), g.footfalls - steps0, g.planted_slip])
	_check(g.footfalls - steps0 >= 4 or g.shots > 0, "he moves about the bunker (%d footfalls)" % (g.footfalls - steps0))
	_check(g.planted_slip < 0.02, "feet planted in the corridors (slip %.3f m)" % g.planted_slip)
	# shot dead there
	var chest: PhysicalBone3D = g.ragdoll.bones[&"Chest"]
	var hits := 0
	while not g.dead and hits < 60:
		var dirv := (chest.global_position - pl.camera.global_position).normalized()
		g.hit({collider = chest, position = chest.global_position - dirv * 0.1, direction = dirv, damage = 60.0, impulse = 12.0,
			heavy = false, can_dismember = false, shot_id = 9500 + hits, weapon = "Rifle", by_player = true})
		hits += 1
		await _frames(2)
	_check(g.dead, "shot dead in the bunker")
	await _frames(8 * 60)
	_check(g.ragdoll.active and (g._landed or g.ragdoll.is_settled), "down on the floor in the end (ragdoll %s, landed %s)" % [g.ragdoll.active, g._landed])
	var cpb: PhysicalBone3D = g.ragdoll.bones[&"Chest"]
	_check(cpb.global_position.y - game.maze.floor_height(cpb.global_position) < 0.5, "lying, not hung up (chest %.2f m up)" % (cpb.global_position.y - game.maze.floor_height(cpb.global_position)))
