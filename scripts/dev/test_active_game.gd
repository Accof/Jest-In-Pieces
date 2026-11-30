extends Node3D
## (Phase B, 30 Nov 2026) The active upper body as the game uses it.
##   budget     with a player standing among 10 soldiers, only the nearest few (at
##              most MAX_ACTIVE, within RANGE_ON) go active; walk away and they go off
##   a round    Clown.hit from the front, not lethal: the bone is knocked, he stays up
##              and comes back onto his aim
##   death      a lethal round: the full ragdoll takes the upper body over as it is,
##              moving - no bone jumps in the frames around the switch
##   two sets   a man with a broken leg back on his feet: the flopping shin and the
##              active upper body on the physics at once
##   godot --headless --fixed-fps 60 --path . res://scenes/test_active_game.tscn

var fails := 0
var player: Node3D


func _check(ok: bool, what: String) -> void:
	print("   %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		fails += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	var floor_ := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(300, 0.2, 300)
	cs.shape = bs
	floor_.add_child(cs)
	floor_.position.y = -0.1
	floor_.collision_layer = 1
	add_child(floor_)
	player = Node3D.new()
	player.add_to_group(&"player")
	add_child(player)
	await _run()


func _soldier(at: Vector3) -> Clown:
	var c := Clown.new()
	c.body = "witzsoldat"
	add_child(c)
	c.global_position = at
	c.give_rifle()
	c.always_pose = true
	c.set_process(true)
	return c


func _aim(c: Clown) -> void:
	c.aim_amount = 1.0
	c.aim_point = c.global_position + c.global_basis.z * 8.0 + Vector3.UP * 1.3


func _hit(c: Clown, bone: StringName, damage: float, impulse := 12.0) -> void:
	var pb: PhysicalBone3D = c.ragdoll.bones[bone]
	c.hit({collider = pb, position = pb.global_position + c.global_basis.z * 0.1, direction = -c.global_basis.z,
		damage = damage, impulse = impulse, heavy = false, can_dismember = false, shot_id = 11})


func _run() -> void:
	print("-- active ragdoll in the game, phase B")
	seed(31)
	ClownActive.running = 0
	# --- budget
	var men: Array[Clown] = []
	for i in 10:
		men.append(_soldier(Vector3(-11.0 + i * 2.4, 0, 3.0)))
	player.global_position = Vector3(-8, 0, -2)
	await _frames(20)
	for c in men:
		_aim(c)
	await _frames(60)
	var on := 0
	var far_on := 0
	for c in men:
		if c.active_body.active:
			on += 1
			if c.global_position.distance_to(player.global_position) > ClownActive.RANGE_ON:
				far_on += 1
	print("      %d of 10 soldiers active (the most at once %d), %d of them beyond %.0f m" % [on, ClownActive.MAX_ACTIVE, far_on, ClownActive.RANGE_ON])
	_check(on > 0 and on <= ClownActive.MAX_ACTIVE and far_on == 0, "only the nearest few go active")
	player.global_position = Vector3(0, 0, -60)
	await _frames(90)
	var still := 0
	for c in men:
		if c.active_body.active:
			still += 1
	_check(still == 0 and ClownActive.running == 0, "walk away and they go back to the plain animation (%d left, count %d)" % [still, ClownActive.running])
	for c in men:
		c.queue_free()
	await _frames(5)
	# --- a round, not lethal
	player.global_position = Vector3(0, 0, 6)
	var c := _soldier(Vector3.ZERO)
	await _frames(20)
	_aim(c)
	await _frames(60)
	_check(c.active_body.active, "a soldier near the player is active")
	var neck: PhysicalBone3D = c.ragdoll.bones[&"Neck"]
	c.health = 1000.0
	var q0 := neck.global_basis.get_rotation_quaternion()
	_hit(c, &"Neck", 20.0)
	var peak := 0.0
	for f in 30:
		await get_tree().physics_frame
		peak = maxf(peak, rad_to_deg(neck.global_basis.get_rotation_quaternion().angle_to(q0)))
	await _frames(90)
	var back := rad_to_deg(neck.global_basis.get_rotation_quaternion().angle_to(c.active_body.target_of(&"Neck").basis.get_rotation_quaternion()))
	print("      a round to the head (not lethal): the head turned %.0f deg; 2 s later %.0f deg off the animation; alive %s, active %s" % [peak, back, not c.dead, c.active_body.active])
	_check(peak > 12.0 and not c.dead, "the head is knocked and he stays up")
	_check(back < 12.0 and c.active_body.active, "and comes back onto the animation")
	# --- a round to the chest, not lethal: the trunk should show it (phase A's weak spot)
	var chest: PhysicalBone3D = c.ragdoll.bones[&"Chest"]
	var cq := chest.global_basis.get_rotation_quaternion()
	var cpos := chest.global_position
	_hit(c, &"Chest", 20.0)
	var cpeak := 0.0
	var cmove := 0.0
	for f in 40:
		await get_tree().physics_frame
		cpeak = maxf(cpeak, rad_to_deg(chest.global_basis.get_rotation_quaternion().angle_to(cq)))
		cmove = maxf(cmove, chest.global_position.distance_to(cpos))
	print("      a round to the chest (not lethal): the chest turned %.0f deg and moved %.2f m" % [cpeak, cmove])
	_check(cpeak > 8.0 or cmove > 0.06, "a chest round shows on the trunk")
	await _frames(90)
	# --- a lethal round: the hand-over
	var watch := [&"Chest", &"Neck", &"LeftHand", &"RightHand", &"Spine"]
	var last := {}
	var jump := 0.0
	var died_at := -1
	c.health = 10.0
	for f in 40:
		if f == 10:
			_hit(c, &"Chest", 200.0)
			died_at = f
		await get_tree().physics_frame
		for b: StringName in watch:
			var p: Vector3 = (c.ragdoll.bones[b] as PhysicalBone3D).global_position
			if last.has(b) and f >= 6 and f <= 20:
				jump = maxf(jump, p.distance_to(last[b]))
			last[b] = p
	print("      killed: dead %s, ragdoll %s, active %s; largest move of a bone in one frame around the death %.3f m" % [c.dead, c.ragdoll.active, c.active_body.active, jump])
	_check(c.dead and c.ragdoll.active and not c.active_body.active, "death hands the upper body to the full ragdoll")
	_check(jump < 0.12, "without a jump (%.3f m in a frame)" % jump)
	c.queue_free()
	await _frames(5)
	# --- a broken leg: the flopping shin and the active upper body together
	var l := _soldier(Vector3(3, 0, 0))
	await _frames(20)
	l.health = 1000.0
	var knee: PhysicalBone3D = l.ragdoll.bones[&"LeftLowerLeg"]
	l._break_leg("Left", knee.global_position, Vector3.RIGHT)
	var t := 0.0
	while (l.downed or l.ragdoll.active) and t < 15.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	await _frames(60)
	print("      broken leg, back up after %.1f s: flopping %s, active %s, sets %s" % [t, l.ragdoll.flopping, l.active_body.active, l.ragdoll._partial.keys()])
	var shin_sim := (l.ragdoll.bones[&"LeftLowerLeg"] as PhysicalBone3D).is_simulating_physics()
	var chest_sim := (l.ragdoll.bones[&"Chest"] as PhysicalBone3D).is_simulating_physics()
	_check(l.active_body.active and l.ragdoll.flopping.size() == 2 and shin_sim and chest_sim, "the flopping shin and the active upper body run together")
	print("ACTIVE GAME: %d failed" % fails)
	get_tree().quit()
