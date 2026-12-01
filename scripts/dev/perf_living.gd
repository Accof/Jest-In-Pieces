extends "res://scripts/dev/test_stagger.gd"
## (Phase E, 1 Dec 2026) What the active and living bodies cost, in a real level:
## N riflemen round the player - standing (active upper bodies on, the nearest six),
## then all knocked down at once (living bodies, the whole lot on the physics) - the
## wall-clock frame time, and each controller's own time, against the same with both
## switched off.
##   godot --headless --fixed-fps 60 --path . res://scenes/perf_living.tscn [-- n=10]


func _run() -> void:
	var n := 10
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("n="):
			n = int(a.substr(2))
	await _new_game(212)
	for on: bool in [false, true]:
		ClownActive.enabled = on
		ClownLiving.enabled = on
		var men := await _crowd(n)
		await _frames(60)
		var stand := await _measure(men, 120)
		for c: Clown in men:
			if is_instance_valid(c) and not c.downed and not c.dead:
				c.knock_down((c.global_position - (game.player as Node3D).global_position).normalized())
		await _frames(20)
		var down := await _measure(men, 120)
		var living := 0
		for c: Clown in men:
			if is_instance_valid(c) and c.living.active:
				living += 1
		print("  %s: %d men. standing %.2f ms/frame (median, worst %.2f), active %d, %.0f us each; knocked down %.2f ms/frame (worst %.2f), living %d, %.0f us each, ragdolls %d" % [
			"ON " if on else "OFF", n, stand.median, stand.worst, stand.active, stand.act_us, down.median, down.worst, living, down.liv_us, down.rag])
		for c in men:
			if is_instance_valid(c):
				(c as Node).queue_free()
		await _frames(5)
	ClownActive.enabled = true
	ClownLiving.enabled = true
	get_tree().quit()


func _crowd(n: int) -> Array:
	for c in game.clowns:
		if is_instance_valid(c):
			(c as Node).queue_free()
	game.clowns.clear()
	await _frames(1)
	var m: Maze = game.maze
	var men := []
	var made := 0
	while men.size() < n and made < n * 4:
		made += 1
		var c: Clown = game._spawn_clown(true, false)
		if not c.has_rifle:
			c.queue_free()
			continue
		var cell: Vector2i = m.route[mini(3 + men.size() % 6, m.route.size() - 1)]
		c.global_position = m.cell_center(cell) + Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.2, 1.2))
		c.health = 5000.0
		men.append(c)
	game.remaining = men.size()
	game.player.global_position = m.cell_center(m.route[1]) + Vector3.UP * 0.05
	FpsPlayer.god_mode = true
	return men


func _measure(men: Array, frames: int) -> Dictionary:
	var ts := []
	var act := 0
	var act_us := 0.0
	var liv_us := 0.0
	var liv_n := 0
	var rag := 0
	for f in frames:
		var t0 := Time.get_ticks_usec()
		await get_tree().physics_frame
		ts.append((Time.get_ticks_usec() - t0) / 1000.0)
		for c: Clown in men:
			if not is_instance_valid(c):
				continue
			if c.active_body.active:
				act_us += c.active_body.last_usec
				if f == 0:
					act += 1
			if c.living.active:
				liv_us += c.living.last_usec
				liv_n += 1
			if f == 0 and c.ragdoll.active:
				rag += 1
	ts.sort()
	return {median = ts[ts.size() / 2], worst = ts[int(ts.size() * 0.95)], active = act,
		act_us = act_us / maxf(act * frames, 1.0), liv_us = liv_us / maxf(liv_n, 1.0), rag = rag}
