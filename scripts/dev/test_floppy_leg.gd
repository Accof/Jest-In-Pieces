extends Node3D
## (30 Nov) A broken leg on a living man flops on the physics: a soldier's leg is
## broken, he goes down, gets up, and limps along and stops; the broken shin and foot
## hang on the physics. Checks they swing (the knee's bend changes through a good
## range), stay on the leg (the knee-to-ankle length holds; the foot stays near the
## knee) and do not sink into the floor, and that dying hands them back to the full ragdoll.
## Standing, he takes no weight on the broken leg: hips over the good one, the broken
## foot clear of the floor, the body leaning over the good leg.
##   godot --headless --fixed-fps 60 --path . res://scenes/test_floppy_leg.tscn

var fails := 0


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
	bs.size = Vector3(200, 0.2, 200)
	cs.shape = bs
	floor_.add_child(cs)
	floor_.position.y = -0.1
	floor_.collision_layer = 1
	add_child(floor_)
	await _run()


func _run() -> void:
	print("-- a broken leg that flops")
	seed(30)
	var c := Clown.new()
	c.body = "witzsoldat"
	add_child(c)
	c.global_position = Vector3.ZERO
	c.give_rifle()
	c.always_pose = true
	c.set_process(true)
	await _frames(20)
	var knee_pb: PhysicalBone3D = c.ragdoll.bones[&"LeftLowerLeg"]
	c._break_leg("Left", knee_pb.global_position, Vector3.RIGHT)
	var t := 0.0
	while (c.downed or c.ragdoll.active) and t < 15.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	_check(not c.downed and not c.dead, "he gets up on the good leg (%.1f s)" % t)
	_check(c.ragdoll.flopping.size() == 2, "and the broken shin and foot hang on the physics (%s)" % [c.ragdoll.flopping])
	var sk := c.skeleton
	# standing: no weight on the broken leg
	c.walk_amount = 0.0
	await _frames(60)
	var hips_p: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Hips")).origin
	var chest_p: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Chest")).origin
	var good_foot: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("RightFoot")).origin
	var bad_foot: Vector3 = (c.ragdoll.bones[&"LeftFoot"] as PhysicalBone3D).global_position
	var to_good := Vector2(good_foot.x - hips_p.x, good_foot.z - hips_p.z).length()
	var to_bad := Vector2(bad_foot.x - hips_p.x, bad_foot.z - hips_p.z).length()
	# sideways only: across the body, toward the good (right) side
	var right_way := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("RightUpperLeg")).origin) - (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("LeftUpperLeg")).origin)
	right_way.y = 0.0
	var lean_good := (chest_p - hips_p).dot(right_way.normalized())
	print("      standing: hips %.2f m from the good foot, %.2f from the broken; broken foot %.2f m up; chest leans %.3f m to the good side" % [to_good, to_bad, bad_foot.y, lean_good])
	_check(to_good < to_bad, "standing, his hips are over the good leg")
	_check(bad_foot.y > 0.08, "and the broken foot hangs clear of the floor (%.2f m)" % bad_foot.y)
	_check(lean_good > 0.0, "and he leans over the good leg")
	var thigh_i := sk.find_bone("LeftUpperLeg")
	var shin_pb: PhysicalBone3D = c.ragdoll.bones[&"LeftLowerLeg"]
	var foot_pb: PhysicalBone3D = c.ragdoll.bones[&"LeftFoot"]
	var lo := 9.0
	var hi := -9.0
	var worst_len := 0.0
	var jump := 0.0
	var prev_bend := -1.0
	var spin := 0.0
	var low := 9.0
	var len0 := -1.0
	for f in 60 * 6:
		await get_tree().physics_frame
		var moving := (f / 90) % 2 == 0
		c.walk_amount = move_toward(c.walk_amount, 1.0 if moving else 0.0, 5.0 / 60.0)   # as the brain eases it
		c.drive_phase = moving
		c.velocity = Vector3(1.1, 0, 0) * c.walk_amount
		c.global_position += c.velocity / 60.0
		var thigh_dir := (sk.global_transform * sk.get_bone_global_pose(thigh_i)).basis.y.normalized()
		var shin_dir := (shin_pb.global_transform * shin_pb.body_offset.affine_inverse()).basis.y.normalized()
		var bend := thigh_dir.angle_to(shin_dir)         # 0 straight on, PI folded right back
		if prev_bend >= 0.0:
			jump = maxf(jump, absf(bend - prev_bend))
			if absf(bend - prev_bend) > deg_to_rad(8.0):
				print("        frame %d (%s, phase %.2f): bend %.0f -> %.0f, foot y %.2f" % [f, "moving" if moving else "still", fposmod(c.walk_phase, TAU), rad_to_deg(prev_bend), rad_to_deg(bend), foot_pb.global_position.y])
		prev_bend = bend
		spin = maxf(spin, shin_pb.angular_velocity.length())
		lo = minf(lo, bend)
		hi = maxf(hi, bend)
		var l := shin_pb.global_position.distance_to(foot_pb.global_position)
		if len0 < 0.0:
			len0 = l
		worst_len = maxf(worst_len, absf(l - len0))
		low = minf(low, foot_pb.global_position.y)
	print("      knee bent between %.0f and %.0f deg; biggest change in a frame %.1f deg; shin spin up to %.1f rad/s" % [rad_to_deg(lo), rad_to_deg(hi), rad_to_deg(jump), spin])
	print("      knee swung through %.0f deg; shin-to-foot length off by at most %.3f m; foot lowest %.3f m" % [rad_to_deg(hi - lo), worst_len, low])
	_check(rad_to_deg(hi - lo) > 20.0, "the broken shin swings as he limps and stops (%.0f deg)" % rad_to_deg(hi - lo))
	_check(rad_to_deg(hi) < 100.0 and rad_to_deg(jump) < 10.0, "inside the knee's broken range, without flicking (to %.0f deg, %.1f a frame)" % [rad_to_deg(hi), rad_to_deg(jump)])
	_check(worst_len < 0.06, "and stays on the leg")
	_check(low > -0.05, "and does not sink into the floor")
	var chest: PhysicalBone3D = c.ragdoll.bones[&"Chest"]
	c.hit({collider = chest, position = chest.global_position, direction = Vector3.BACK, damage = 300.0, impulse = 4.0, heavy = false, can_dismember = false, shot_id = 7})
	await _frames(5)
	_check(c.dead and c.ragdoll.active and c.ragdoll.flopping.is_empty(), "killed, the whole body goes on the ragdoll")
	print("FLOPPY LEG: %d failed" % fails)
	get_tree().quit()
