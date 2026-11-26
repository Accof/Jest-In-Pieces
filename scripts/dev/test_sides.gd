extends Node
## (experimental/battle, Phase 1) The two sides: light WitzSoldats against
## dark ones, the player an enemy to both. Three of each at the two ends of a
## bunker floor's longest straight corridor, the player (god) out of the way.
##   godot --headless --fixed-fps 60 --path . res://scenes/test_sides.tscn
var failed := 0
var game: Node3D


func _check(ok: bool, what: String) -> void:
	print(("   ok    " if ok else "   FAIL  ") + what)
	if not ok:
		failed += 1


func _ready() -> void:
	_run()


func _soldier(m: Maze, lk: String, at: Vector3, sided := true) -> Clown:
	var c := Clown.new()
	c.body = "witzsoldat"
	c.look = lk
	if sided:
		c.side = Clown.side_of_look(lk)
	game._world.add_child(c)
	c.give_rifle()
	var b := ClownBrain.new()
	b.maze = m
	b.player = game.player
	b.others = game.clowns
	b.name = "Brain"
	b.rifleman()
	c.add_child(b)
	c.global_position = at
	game.clowns.append(c)
	return c


func _run() -> void:
	print("-- sides")
	Engine.set_meta(&"test_save", true)
	game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	add_child(game)
	await get_tree().process_frame
	FpsPlayer.god_mode = true
	game.start_run()
	await get_tree().physics_frame
	var m: Maze = game.maze
	for c: Clown in game.clowns:
		c.queue_free()
	game.clowns = [] as Array[Clown]
	await get_tree().physics_frame
	# the longest straight run on one level
	var best := [0, 0]
	for i in range(m.route.size() - 1):
		var k := i
		while k + 1 < m.route.size() and m.route[k + 1] - m.route[k] == m.route[i + 1] - m.route[i] and m.level[m.idx(m.route[k + 1])] == m.level[m.idx(m.route[i])]:
			k += 1
		if k - i > best[1] - best[0]:
			best = [i, k]
	var a: Vector3 = m.cell_center(m.route[best[0]])
	var b: Vector3 = m.cell_center(m.route[best[1]])
	var along := (b - a).normalized()
	print("corridor %d cells, %.1f m" % [best[1] - best[0] + 1, a.distance_to(b)])
	# the player: somewhere off the corridor, far from both ends
	var pl: FpsPlayer = game.player
	var far_cell: Vector2i = m.route[0]
	var far_d := 0.0
	for cell: Vector2i in m.route:
		var p := m.cell_center(cell)
		var d := minf(p.distance_to(a), p.distance_to(b))
		if d > far_d:
			far_d = d
			far_cell = cell
	pl.global_position = m.cell_center(far_cell) + Vector3.UP * 0.1
	pl.set_physics_process(false)
	var hp0: float = pl.health
	var lights: Array[Clown] = []
	var darks: Array[Clown] = []
	var side_w := Vector3(-along.z, 0, along.x) * 0.45
	for i in 3:
		lights.append(_soldier(m, "witzsoldat", a + along * (0.4 * i) + side_w * (i - 1)))
		darks.append(_soldier(m, "witzsoldat_dark", b - along * (0.4 * i) + side_w * (i - 1)))
	var alerted_at_player := [0]
	for c: Clown in lights + darks:
		(c.get_node("Brain") as ClownBrain).alerted.connect(func(_w: Vector3, _f: bool) -> void: alerted_at_player[0] += 1)
	Clown.friendly_hits = 0
	await get_tree().physics_frame
	for c: Clown in lights:
		c.look_at(Vector3(b.x, c.global_position.y, b.z), Vector3.UP, true)
	for c: Clown in darks:
		c.look_at(Vector3(a.x, c.global_position.y, a.z), Vector3.UP, true)
	var dead_by := {light = 0, dark = 0}          # killed by the other side's rounds
	var seen_dead := {}
	var first_death := -1.0
	for f in 60 * 45:
		await get_tree().physics_frame
		for c: Clown in lights + darks:
			if c.dead and not seen_dead.has(c):
				seen_dead[c] = true
				if c.last_shooter is Clown and (c.last_shooter as Clown).side != c.side:
					dead_by[String(c.side)] += 1
				if first_death < 0.0:
					first_death = f / 60.0
		if lights.all(func(c: Clown) -> bool: return c.dead) or darks.all(func(c: Clown) -> bool: return c.dead):
			break
	var shots := {light = 0, dark = 0}
	var hits := {light = 0, dark = 0}
	var at_player := 0
	for c: Clown in lights + darks:
		var br := c.get_node_or_null("Brain") as ClownBrain
		if br == null:
			continue
		shots[String(c.side)] += br.soldier_shots
		hits[String(c.side)] += br.soldier_hits
		at_player += br.rounds_fired - br.soldier_shots
	var ld := lights.filter(func(c: Clown) -> bool: return c.dead).size()
	var dd := darks.filter(func(c: Clown) -> bool: return c.dead).size()
	print("   shots light %d (hits %d), dark %d (hits %d); dead light %d/3 (by dark rounds %d), dark %d/3 (by light rounds %d); first death %.1fs; rounds at the player %d; friendly hits %d; 'player seen' signals %d" % [
		shots.light, hits.light, shots.dark, hits.dark, ld, dead_by.light, dd, dead_by.dark, first_death, at_player, Clown.friendly_hits, alerted_at_player[0]])
	_check(shots.light > 0 and shots.dark > 0, "both sides fire at each other")
	_check(dead_by.light + dead_by.dark >= 2, "men die by the other side's rounds")
	_check(ld + dd >= 3, "the fight goes somewhere (half of them dead or more in 45 s)")
	_check(Clown.friendly_hits == 0, "nobody hits his own side")
	_check(at_player == 0 and pl.health >= hp0, "left alone, the player far off is not shot at while they fight")
	_check(alerted_at_player[0] == 0, "the director hears no 'player seen' from men who only saw the other side")

	# --- the player makes himself the threat ---------------------------------
	var survivors: Array = (lights + darks).filter(func(c: Clown) -> bool: return not c.dead)
	if not survivors.is_empty():
		var s: Clown = survivors[0]
		var sb := s.get_node("Brain") as ClownBrain
		var chest := s.bone_body(&"Chest")
		s.hit({collider = chest, position = chest.global_position, direction = Vector3.FORWARD, damage = 5.0, impulse = 1.0, react = 5.0, heavy = false, can_dismember = false, shot_id = 77, blood = 1.0, dist = 20.0, weapon = "Pistol"})
		await get_tree().physics_frame
		_check(sb.foe == pl and sb.player_threat > 0.0, "a man the player shoots turns on the player")
	else:
		_check(false, "a man the player shoots turns on the player (nobody left to try)")

	# --- no side: the old rules ---------------------------------------------
	var lone := _soldier(m, "witzsoldat_dark", a, false)
	var enemy := _soldier(m, "witzsoldat", a + along * 3.0)
	await get_tree().physics_frame
	var lb := lone.get_node("Brain") as ClownBrain
	var only_player := true
	for f in 60:
		await get_tree().physics_frame
		if lb.foe != pl:
			only_player = false
	_check(only_player and lb.soldier_shots == 0, "a soldier with no side fights only the player (every floor but the war)")
	enemy.queue_free()
	print("SIDES: %d failed" % failed)
	get_tree().quit()
