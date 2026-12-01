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
	_check(g.shutdowns == 1 and not g.ragdoll.active, "the shutdown first, on his feet")
	await _frames(int(2.5 * 60))
	_check(g.ragdoll.active, "then over onto the ragdoll")
	await _frames(4 * 60)
	_check(g._landed, "a heavy landing")
	_check(int(game.kills) - kills0 == 1, "one kill (%d)" % (int(game.kills) - kills0))
	for i in 10 * 60:
		await get_tree().physics_frame
		if g.puddled:
			break
	_check(g.puddled, "an oil puddle under him")
	print("-- guarantee")
	# a fresh floor's count: the director brings two in by itself, the first across the field
	dir.events_run["eisenkasper"] = 0
	dir.eisen_per_floor = 3
	dir.eisen_where = {field = 0.45, theirs = 0.3, ours = 0.25}
	# (overdue by more than EISEN_WAIT_MAX: they come even if the director thinks
	# there is a fight on - the player has just been in one)
	dir.eisen_due_at = [dir.clock - 61.0, dir.clock - 60.5]
	var since: float = dir.clock
	dir.live = []                                  # (the earlier ones: not counted against the live cap here)
	dir.mode = FrontDirector.Mode.UNEASY_QUIET
	dir.auto_events = true
	var before: int = game.clowns.filter(func(c: Variant) -> bool: return c is Eisenkasper and is_instance_valid(c) and not c.dead).size()
	var kinds2: Array = []
	for i in 25 * 60:
		await get_tree().physics_frame
		if int(dir.events_run.get("eisenkasper", 0)) >= 2:
			break
		if i % 60 == 0 and OS.has_environment("EKDBG"):
			print("    clock %.1f due %s mode %d since %.1f live %d frame %.1f retry %.1f fails %d run %d" % [dir.clock, str(dir.eisen_due_at), dir.mode, dir._since_event, dir.live.size(), dir._frame_ms, dir._eisen_retry, dir._eisen_fails, int(dir.events_run.get("eisenkasper", 0))])
	for ev: Dictionary in dir.active:
		if ev.name == "eisenkasper" and ev.point != null and float(ev.born) >= since:
			kinds2.append(ev.point.kind)
	var now: int = game.clowns.filter(func(c: Variant) -> bool: return c is Eisenkasper and is_instance_valid(c) and not c.dead).size()
	_check(int(dir.events_run.get("eisenkasper", 0)) >= 2 and now - before >= 2, "the director brings in two by itself (%d new)" % (now - before))
	_check(kinds2.has("field"), "one of them across No Man's Land (%s)" % ", ".join(kinds2))
	print("EISENKASPER: %d failed" % failed)
	get_tree().quit()
