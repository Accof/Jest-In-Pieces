extends Node
## (war diagnosis) The player out in No Man's Land on the crossing route: who
## comes near him, the attacks, who fights whom. Every 10 s for `secs`.
##   godot --headless --fixed-fps 60 --path . res://scenes/probe_nml.tscn -- [seed=N] [secs=240] [at=0.5]
func _ready() -> void:
	_run()


func _run() -> void:
	var seed_ := 1916
	var secs := 240
	var at := 0.5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seed="): seed_ = int(a.substr(5))
		elif a.begins_with("secs="): secs = int(a.substr(5))
		elif a.begins_with("at="): at = float(a.substr(3))
	Engine.set_meta(&"test_save", true)
	FpsPlayer.god_mode = true
	var game: Node = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await get_tree().process_frame
	game.trench_every = 3
	game.survival_trenches = true
	game.start_run()
	game.rng.seed = seed_
	game.floor_number = 2
	game.next_floor()
	await get_tree().physics_frame
	var m := game.maze as FrontMaze
	var war := game.front_war as FrontWar
	var pl: FpsPlayer = game.player
	print("war: %s" % (war != null))
	# on the crossing route, `at` of the way across No Man's Land
	var z_theirs := float(m.their_row0 + TrenchMaze.GRID_D) * m.cell
	var z_ours := float(m.our_row0) * m.cell
	var best := Vector3.INF
	for c: Vector2i in m.route:
		var p := m.cell_center(c)
		if m.top_cells.has(c) and (best == Vector3.INF or absf(p.z - lerpf(z_ours, z_theirs, at)) < absf(best.z - lerpf(z_ours, z_theirs, at))):
			best = p
	if best == Vector3.INF:
		best = Vector3(m.w * m.cell * 0.5, 0, lerpf(z_ours, z_theirs, at))
	best.y = m.ground_height(best.x, best.z) + 0.1
	pl.global_position = best
	pl.set_physics_process(false)
	print("player at %s (field z %.0f..%.0f)" % [best.snapped(Vector3.ONE), z_theirs, z_ours])
	var hits0: float = pl.health
	var shot_at := 0
	for f in 60 * secs:
		await get_tree().physics_frame
		if f % 600 == 0:
			var n30 := {light = 0, dark = 0}
			var n50 := {light = 0, dark = 0}
			var on_me := 0
			var fighting := 0
			var in_field := {light = 0, dark = 0}
			for c: Clown in game.clowns:
				if not is_instance_valid(c) or c.dead or c.side == &"":
					continue
				var d := c.global_position.distance_to(pl.global_position)
				if d < 30.0: n30[String(c.side)] += 1
				if d < 50.0: n50[String(c.side)] += 1
				if c.global_position.z > z_theirs + 2.0 and c.global_position.z < z_ours - 2.0:
					in_field[String(c.side)] += 1
				var b := c.get_node_or_null("Brain") as ClownBrain
				if b and b.mind == ClownBrain.Mind.HUNT:
					if b.foe == pl:
						on_me += 1
						if "why" in OS.get_cmdline_user_args():
							var dd := c.get_node_or_null("Duty") as BattleDuty
							print("      on me: %s %s duty %s busy %s d %.1f threat %.1f wave %s" % [c.side, c.look, BattleDuty.NAMES[dd.kind] if dd else "-", b.busy_with_war(), d, b.player_threat, war.attacks.any(func(a: Dictionary) -> bool: return a.men.has(c))])
					elif b.foe is Clown: fighting += 1
			print("%3ds  near me <30m L%d D%d  <50m L%d D%d | in the field L%d D%d | hunting me %d, fighting men %d | %s" % [f / 60, n30.light, n30.dark, n50.light, n50.dark, in_field.light, in_field.dark, on_me, fighting, war.summary()])
	get_tree().quit()
