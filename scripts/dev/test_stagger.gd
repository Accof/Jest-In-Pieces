extends Node
## (Phase C, 30 Nov 2026) Staggers and knockdowns, in a real level with the brain:
##   one round       no stumble: he takes it and stays put
##   three, quickly  balance runs low: he catch-steps the way he was pushed - the body
##                   really moves and the legs walk it, not a slide
##   a burst         balance gone: knocked down, alive; gets up again with his rifle,
##                   and the active upper body comes back on
##   godot --headless --fixed-fps 60 --path . res://scenes/test_stagger.tscn

var game: Node
var fails := 0


func _check(ok: bool, what: String) -> void:
	print("   %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		fails += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	_run()


func _new_game(seed_: int) -> void:
	if game:
		game.queue_free()
		await _frames(2)
	Engine.set_meta(&"test_save", true)
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await _frames(1)
	seed(seed_)
	game.rng.seed = seed_
	game.start_run()
	await _frames(5)
	game.kill_cam.enabled = false
	FpsPlayer.god_mode = true


## One rifleman on the route, the player a cell behind him; nobody else.
func _rifleman() -> Clown:
	for c: Clown in game.clowns:
		if is_instance_valid(c):
			c.queue_free()
	game.clowns.clear()
	await _frames(1)
	var c: Clown = game._spawn_clown(true, false)
	if not c.has_rifle:
		c.queue_free()
		return await _rifleman()
	var m: Maze = game.maze
	c.global_position = m.cell_center(m.route[mini(6, m.route.size() - 1)])
	game.remaining = 1
	game.player.global_position = m.cell_center(m.route[mini(4, m.route.size() - 2)]) + Vector3.UP * 0.05
	c.health = 5000.0
	await _frames(40)
	return c


func _shoot(c: Clown, bone: StringName) -> void:
	var pb: PhysicalBone3D = c.ragdoll.bones.get(bone)
	var from: Vector3 = game.player.camera.global_position
	c.hit({collider = pb, position = pb.global_position, direction = (pb.global_position - from).normalized(),
		damage = 20.0, impulse = 12.0, shot_id = randi(), weapon = "SMLE"})


func _run() -> void:
	print("-- staggers and knockdowns (phase C)")
	await _new_game(212)
	# --- one round
	var c := await _rifleman()
	_check(c.active_body.active, "the rifleman near the player is active")
	var p0 := c.global_position
	_shoot(c, &"Chest")
	await _frames(60)
	var moved1 := Vector2(c.global_position.x - p0.x, c.global_position.z - p0.z).length()
	print("      one round: balance %.2f after, moved %.2f m, stumbles %d" % [c.active_body.balance, moved1, c.active_body.stumbles])
	_check(c.active_body.stumbles == 0 and not c.downed, "one round: no stumble")
	await _frames(120)
	# --- three rounds, quickly
	var away: Vector3 = c.global_position - (game.player as Node3D).global_position
	away.y = 0.0
	away = away.normalized()
	p0 = c.global_position
	var walked := 0.0
	var sk := c.skeleton
	var lf := sk.find_bone("LeftFoot")
	var rf := sk.find_bone("RightFoot")
	var last_l: Vector3 = sk.global_transform * sk.get_bone_global_pose(lf).origin
	var last_r: Vector3 = sk.global_transform * sk.get_bone_global_pose(rf).origin
	var last_body := c.global_position
	var body_travel := 0.0
	var foot_slide := 0.0
	var most := 0.0
	for f in 74:
		if f % 8 == 0 and f < 24:
			_shoot(c, [&"Chest", &"Spine", &"Chest"][f / 8])
		await get_tree().physics_frame
		most = maxf(most, (c.global_position - p0).dot(away))
		walked = maxf(walked, c.walk_amount)
		# a step leaves one foot planted while the body goes on; a slide moves both
		var l: Vector3 = sk.global_transform * sk.get_bone_global_pose(lf).origin
		var r: Vector3 = sk.global_transform * sk.get_bone_global_pose(rf).origin
		var db := Vector2(c.global_position.x - last_body.x, c.global_position.z - last_body.z).length()
		if db > 0.002 and c._steps_w >= 1.0:
			body_travel += db
			foot_slide += minf(Vector2(l.x - last_l.x, l.z - last_l.z).length(), Vector2(r.x - last_r.x, r.z - last_r.z).length())
		last_l = l
		last_r = r
		last_body = c.global_position
	var slide_share := foot_slide / maxf(body_travel, 0.001)
	print("      three rounds: stumbles %d, carried %.2f m away from the shooter, legs walking up to %.2f; the steadier foot moved %.0f%% as far as the body (100%% = sliding), down %s" % [c.active_body.stumbles, most, walked, slide_share * 100.0, c.downed])
	_check(c.active_body.stumbles > 0 and most > 0.2, "three quick rounds: he stumbles back (%.2f m)" % most)
	# (the foot measure is printed, not checked: the existing flinch rocks the whole
	# model on the hit too, which moves both feet whatever the stumble does)
	_check(c.catch_steps >= 1, "his feet step to catch him (%d steps)" % c.catch_steps)
	_check(slide_share < 0.6, "a planted foot stays planted - they step, not skate (%.0f%%)" % (slide_share * 100.0))
	_check(not c.downed and not c.dead, "and stays up")
	await _frames(150)
	# --- a burst
	var rifle_before: bool = c.has_rifle
	var gap_before := _hand_gap(c)
	for k in 8:
		_shoot(c, [&"Chest", &"Spine", &"Neck", &"Chest"][k % 4])
		await _frames(3)
		if c.downed:
			break
	await _frames(5)
	print("      a burst: knocked down %s (knockdowns %d), dead %s, ragdoll %s" % [c.downed, c.knockdowns, c.dead, c.ragdoll.active])
	_check(c.downed and c.knockdowns == 1 and not c.dead, "a burst knocks him down, alive")
	var t := 0.0
	while (c.downed or c.ragdoll.active) and t < 12.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	await _frames(60)
	print("      back up after %.1f s: rifle %s (had %s), limping %s, active %s" % [t, c.has_rifle, rifle_before, c.broken_leg != "", c.active_body.active])
	_check(not c.downed and not c.dead and t < 12.0, "and gets back up (%.1f s)" % t)
	_check(c.has_rifle == rifle_before, "with his rifle back in his hands")
	_check(c.broken_leg == "", "walking, not limping (no leg was broken)")
	_check(c.active_body.active, "and the active upper body is back on")
	# the hands (as drawn: the physics bodies) on the rifle, not the rifle in the air
	await _frames(60)
	var gap := _hand_gap(c)
	print("      hands to the rifle after the get-up: right %.2f m, left %.2f m (before the burst: %.2f / %.2f)" % [gap.x, gap.y, gap_before.x, gap_before.y])
	_check(gap.x < 0.12 and gap.y < 0.15, "his hands are on the rifle again (%.2f / %.2f m)" % [gap.x, gap.y])
	print("STAGGER: %d failed" % fails)
	get_tree().quit()


## How far each drawn hand (its physics body when the arm is on the physics) is
## from where it holds the rifle: right on the wrist of the stock, left on the fore-end.
func _hand_gap(c: Clown) -> Vector2:
	if c._rifle == null or not is_instance_valid(c._rifle):
		return Vector2(9, 9)
	var out := Vector2.ZERO
	var k := 0
	for side: String in ["Right", "Left"]:
		var pb: PhysicalBone3D = c.ragdoll.bones.get(StringName(side + "Hand"))
		var at: Vector3
		if c.active_body.active and pb:
			at = (pb.global_transform * pb.body_offset.affine_inverse()).origin
		else:
			var sk := c.skeleton
			at = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(side + "Hand")).origin
		var rx: Transform3D = c._rifle.global_transform
		if side == "Right":
			out[k] = at.distance_to(rx * c.hold_grip)
		else:
			# the left hand may slide along the fore-end: how far it is off the barrel's line
			var a0: Vector3 = rx * Vector3(0, c.hold_fore_y, 0.35)
			var a1: Vector3 = rx * Vector3(0, c.hold_fore_y, 0.8)
			out[k] = at.distance_to(Geometry3D.get_closest_point_to_segment(at, a0, a1))
		k += 1
	return out

