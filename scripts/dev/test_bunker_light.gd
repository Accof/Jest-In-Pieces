extends Node
## Bunkers phase 2 (light), checked on real bunker floors of a game:
##   - bulbs every other cell along the route, never two dead in a row there
##   - more dead and failing bulbs deeper in (over floors' routes, first third vs last)
##   - dormitories lit by lanterns, daylight at the trench doors
##   - a failing bulb near the player goes out and comes back
##   - a shell overhead: the lights dip and recover, the hanging lamps swing
##     (light, flex, cage and bulb together) and come to rest, grit falls,
##     and none of it happens when the player is not in the bunker

var game: Node
var fails := 0


func _ready() -> void:
	_run()


func _check(ok: bool, what: String) -> void:
	print(("   ok    " if ok else "   FAIL  ") + what)
	if not ok:
		fails += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	Engine.set_meta(&"test_save", true)
	FpsPlayer.god_mode = true
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await get_tree().physics_frame
	game.rng.seed = 7
	game.start_run()
	await _frames(5)
	# --- placement over several bunker floors
	var early_dead := 0
	var early_n := 0
	var late_dead := 0
	var late_n := 0
	var lanterns_ok := true
	var two_dead_in_a_row := 0
	var floors := 0
	var daylights := 0
	for f in 4:
		var art := _art()
		if art == null or not art.bunker_style:
			await _next_floor()
			continue
		floors += 1
		daylights += art.daylights
		var m: Maze = game.maze
		var dead_route := {}
		for c: Vector2i in m.route:
			var ri: int = art._route_index[c]
			if ri % 2 != 0:
				continue
			var centre := m.cell_center(c)
			var alive := false
			var dead := false
			for e: Array in art._lights:
				var l: OmniLight3D = e[0]
				var p := l.position
				if Vector2(p.x - centre.x, p.z - centre.z).length() < 0.8 and p.y > centre.y + 1.0:
					alive = true
			for xf: Transform3D in art._multi.get("bulb_dead", []):
				if Vector2(xf.origin.x - centre.x, xf.origin.z - centre.z).length() < 0.8 and xf.origin.y > centre.y + 1.0:
					dead = true
			dead_route[ri] = dead and not alive
			var depth := float(ri) / maxi(m.route.size() - 1, 1)
			if depth < 0.34:
				early_n += 1
				early_dead += 1 if dead else 0
			elif depth > 0.66:
				late_n += 1
				late_dead += 1 if dead else 0
		for ri: int in dead_route:
			if dead_route[ri] and dead_route.get(ri + 2, false):
				two_dead_in_a_row += 1
		await _next_floor()
	print("      %d bunker floors: dead bulbs on the route early %d of %d, late %d of %d; daylights %d" % [floors, early_dead, early_n, late_dead, late_n, daylights])
	_check(floors >= 2, "several bunker floors looked at")
	_check(two_dead_in_a_row == 0, "never two dead lamps in a row along the route (%d)" % two_dead_in_a_row)
	_check(float(late_dead) / maxi(late_n, 1) >= float(early_dead) / maxi(early_n, 1), "more dead deeper in")
	_check(daylights > 0, "daylight falls in at the trench doors (%d)" % daylights)

	# --- walking the route, no shadow ever comes or goes: every lamp keeps its shadow of
	# the bunker; only the nearest also cast the clowns'
	var wa := _art()
	while wa == null or not wa.bunker_style:
		await _next_floor()
		wa = _art()
	var wpl: FpsPlayer = get_tree().get_first_node_in_group(&"player")
	var wm: Maze = game.maze
	var toggled := 0
	var casters := 0
	var max_full := 0
	var prev := {}
	for k in wm.route.size():
		var target := wm.cell_center(wm.route[k])
		var t_end: float = wa._t + 0.6
		while wa._t < t_end:
			wpl.global_position = wpl.global_position.lerp(target, 0.1)
			await get_tree().process_frame
			var full := 0
			for e: Array in wa._lights:
				var l: OmniLight3D = e[0]
				if not l.has_meta(&"casts"):
					continue
				var st := [l.shadow_enabled, l.shadow_opacity]
				if prev.has(l) and prev[l] != st:
					toggled += 1
				prev[l] = st
				if l.shadow_caster_mask == LevelArt.ALL_LAYERS:
					full += 1
			max_full = maxi(max_full, full)
	for l: OmniLight3D in prev:
		if l.shadow_enabled and is_equal_approx(l.shadow_opacity, 1.0):
			casters += 1
	_check(toggled == 0 and casters == prev.size() and casters > 0, "walking the route, no shadow comes or goes: all %d lamps keep theirs (%d changes)" % [casters, toggled])
	_check(max_full <= LevelArt.SHADOW_NEAR, "only the nearest %d also cast moving things' shadows (most at once %d)" % [LevelArt.SHADOW_NEAR, max_full])

	# --- on this floor: a failing bulb, and a shell overhead
	var art := _art()
	while art == null or not art.bunker_style:
		await _next_floor()
		art = _art()
	art._shell_t = 99999.0           # only the shells this test makes
	var pl: FpsPlayer = get_tree().get_first_node_in_group(&"player")
	var bad: Array = []
	for e: Array in art._lights:
		if e[4]:
			bad = e
			break
	if bad.is_empty():
		var e: Array = art._lights[0]
		e[4] = true
		e[3] = float(e[3]) * 3.0
		bad = e
	var bl: OmniLight3D = bad[0]
	pl.global_position = bl.global_position + Vector3(1.0, -2.0, 0.0)
	var went_out := false
	var t_give_up: float = art._t + 240.0
	while art._t < t_give_up:
		await get_tree().process_frame
		if art._t < float(bad[5]) and bl.light_energy < 0.05:
			went_out = true
			break
	_check(went_out, "a failing bulb near the player goes out for a while")
	var until: float = bad[5]
	while art._t < until + 0.6:
		await get_tree().process_frame
	var back := 0.0
	for k in 60:
		await get_tree().process_frame
		back = maxf(back, bl.light_energy)
	_check(back > float(bad[1]) * 0.5, "and comes back (%.2f of %.2f)" % [back, bad[1]])

	# a shell overhead, with the player under a hanging lamp
	var sw: Dictionary = art._swingers[0]
	var at: Vector3 = art.to_global(sw.pivot)
	pl.global_position = at + Vector3(0.5, -2.4, 0.3)
	await _frames(3)
	var rest: Vector3 = (sw.light as OmniLight3D).position
	var e0 := _energy_near(art, at)
	var shells0: int = art.shells_overhead
	art.shell_overhead()
	_check(art.shells_overhead == shells0 + 1, "a shell overhead with the player in the bunker")
	await get_tree().process_frame
	await get_tree().process_frame
	var e_dip := _energy_near(art, at)
	var moved := 0.0
	var grit := 0
	for c in art.get_children():
		if c is CPUParticles3D and c.emitting:
			grit += 1
	for k in 60:
		await get_tree().process_frame
		moved = maxf(moved, (sw.light as OmniLight3D).position.distance_to(rest))
	print("      lights near: %.2f before, %.2f in the dip; the lamp swung %.3f m; grit %d" % [e0, e_dip, moved, grit])
	_check(e_dip < e0 * 0.7, "the lights dip")
	_check(moved > 0.05, "the hanging lamp swings")
	_check(grit >= 1, "grit falls from the slab")
	var t_end: float = art._t + 14.0
	while art._t < t_end:
		await get_tree().process_frame
	_check((sw.light as OmniLight3D).position.distance_to(rest) < 0.005 and art._swinging == 0, "and comes to rest where it hung (%.4f m off, %d still swinging)" % [(sw.light as OmniLight3D).position.distance_to(rest), art._swinging])
	_check(_energy_near(art, at) > e0 * 0.6, "the lights come back")
	# nowhere near the bunker: nothing
	pl.global_position = at + Vector3(0, 500, 0)
	await _frames(3)
	art.shell_overhead()
	_check(art.shells_overhead == shells0 + 1, "no shell overhead when the player is not in the bunker")
	print("BUNKER LIGHT: %d failed" % fails)
	get_tree().quit()


func _art() -> LevelArt:
	if game.maze == null:
		return null
	return game.maze.get_node_or_null("Art") as LevelArt


func _energy_near(art: LevelArt, at: Vector3) -> float:
	var sum := 0.0
	for e: Array in art._lights:
		var l: OmniLight3D = e[0]
		if l.global_position.distance_to(at) < 12.0 and not e[4]:
			sum += l.light_energy
	return sum


func _next_floor() -> void:
	game.next_floor()
	await _frames(8)
