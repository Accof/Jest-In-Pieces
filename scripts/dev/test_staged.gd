extends "res://scripts/dev/test_throat.gd"
## (1 Dec 2026) The Rattlejack's scripted deaths for everyone, and the grenade launch:
##   how often  plain enemies (WitzSoldat, clown) killed by a pistol in the head or
##              the body die a staged death about a third of the time
##   staged     forced headshot and stagger deaths on a WitzSoldat and a clown: he
##              stays up a moment (the head death longer), the feet stay planted, then
##              the ragdoll takes over from the very pose (no jump), counted once
##   launch     a grenade at his feet, forced to launch: the whole body goes up (the
##              hips well off the floor), turns over in the air, stays in one piece,
##              and comes down
##   godot --headless --fixed-fps 60 --path . res://scenes/test_staged.tscn


func _run() -> void:
	var args := Array(OS.get_cmdline_user_args())
	render = args.has("render")
	args.erase("render")
	if args.is_empty() or args.has("often"):
		await _often()
	if args.is_empty() or args.has("staged"):
		await _staged_each()
	if args.is_empty() or args.has("launch"):
		await _launch()
	print("STAGED: %d failed" % fails)
	get_tree().quit()


func _fire(c: Clown, h: float, weapon := "Pistol", damage := 60.0) -> Dictionary:
	if h < 0.0:
		h = _face_y(c)                          # (the face: wherever this one's head is)
	var f := c.global_basis.z
	var to := c.global_position + Vector3.UP * h
	var q := PhysicsRayQueryParameters3D.create(to + f * 1.2, to - f, 1 << 2)
	var skip: Array[RID] = []
	for n: String in ["LeftHand", "RightHand", "LeftLowerArm", "RightLowerArm"]:
		var ab: PhysicalBone3D = c.ragdoll.bones.get(StringName(n))
		if ab:
			skip.append(ab.get_rid())
	q.exclude = skip
	var hit := c.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or not (hit.collider is PhysicalBone3D):
		return {}
	var info := {collider = hit.collider, position = hit.position, direction = -f, damage = damage, impulse = 12.0, weapon = weapon, shot_id = randi()}
	c.hit(info)
	return info


func _often() -> void:
	print("-- how often plain enemies die a staged death")
	var room := await _sandbox()
	for kind: String in ["witzsoldat", "clown"]:
		var n := 0
		var tries := 0
		for i in 30:
			var c := _make(room, kind, Vector3(0, 0, -3))
			for k in 3:
				await get_tree().physics_frame
			c.health = 1.0
			c.enable_throat_death = false        # (the bleed-outs are not what is counted)
			var info := await _fire(c, -1.0 if i % 2 == 0 else 1.3)
			if not info.is_empty() and c.dead:
				tries += 1
				if c._staged:
					n += 1
			c.queue_free()
			await get_tree().physics_frame
		print("      %s: %d of %d staged" % [kind, n, tries])
		_check(tries >= 24 and n >= tries * 0.15 and n <= tries * 0.6, "%s: sometimes, not always (%d of %d)" % [kind, n, tries])


func _staged_each() -> void:
	print("-- forced staged deaths")
	var room := await _sandbox()
	for spec: Array in [["witzsoldat", "headshot", -1.0], ["witzsoldat", "stagger", 1.25], ["clown", "headshot", -1.0], ["clown", "stagger", 1.25], ["witzsoldat", "slump", -1.0]]:
		var c := _make(room, String(spec[0]), Vector3(0, 0, -3))
		for k in 12:
			await get_tree().physics_frame
		c.health = 1.0
		c.enable_throat_death = false
		c.force_death = String(spec[1])
		var deaths := [0]
		c.died.connect(func(_x: Clown) -> void: deaths[0] += 1)
		var info := await _fire(c, float(spec[2]), "Trench Shotgun" if spec[1] == "slump" else "Pistol")
		var name_ := "%s %s" % spec.slice(0, 2)
		if info.is_empty():
			_check(false, "%s: the shot landed" % name_)
			c.queue_free()
			continue
		var started: bool = c._staged and c.dying == spec[1]
		var t := 0.0
		var fr := 0
		while not c.handed_over and t < 4.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			fr += 1
			if render and fr % 4 == 0:
				await _shot("staged_%s_%s_%03d" % [spec[0], spec[1], fr])
		var t2 := 0.0
		while t2 < 1.5:
			await get_tree().physics_frame
			t2 += 1.0 / 60.0
			fr += 1
			if render and fr % 4 == 0:
				await _shot("staged_%s_%s_%03d" % [spec[0], spec[1], fr])
		print("      %s: staged %s, handed over at %.2f s, the pose jumped %.3f m at the hand-over, feet slipped %.3f m, steps %d, ragdoll %s, counted %d" % [name_, started, c.handover_at, c.handover_pose_error, c.foot_slip, c.steps_taken, c.ragdoll.active, deaths[0]])
		_check(started, "%s: the staged death starts" % name_)
		_check(c.handed_over and c.ragdoll.active, "%s: and the ragdoll takes over" % name_)
		var lo := 0.03 if spec[1] == "slump" else 0.2
		var hi := 0.8 if spec[1] == "slump" else 3.2
		_check(c.handover_at > lo and c.handover_at < hi, "%s: after %.2f s on his feet" % [name_, c.handover_at])
		_check(c.handover_pose_error < 0.12, "%s: from the very pose (jump %.3f m)" % [name_, c.handover_pose_error])
		_check(c.foot_slip < 0.06, "%s: the feet stay planted (%.3f m)" % [name_, c.foot_slip])
		_check(deaths[0] == 1, "%s: counted once, at once" % name_)
		c.queue_free()
		await get_tree().physics_frame


func _launch() -> void:
	print("-- the grenade launch")
	var room := await _sandbox()
	var ups := []
	var turns := []
	var spans := []
	for i in 5:
		var c := _make(room, "witzsoldat", Vector3(0, 0, -3))
		for k in 12:
			await get_tree().physics_frame
		c.force_launch = true
		c.halve_chance = 0.0
		var hips: PhysicalBone3D = c.ragdoll.bones[&"Hips"]
		var chest: PhysicalBone3D = c.ragdoll.bones[&"Chest"]
		var floor_y := c.global_position.y
		var h0 := hips.global_position.y - floor_y
		c.caught_in_blast(c.global_position + c.global_basis.z * 1.0 + Vector3.UP * 0.1, 6.0, 1.0)
		var up0 := chest.global_basis.y.normalized()
		var top := 0.0
		var turned := 0.0
		var span := 0.0
		var last_up := up0
		var t := 0.0
		var fr := 0
		while t < 3.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			fr += 1
			if render and i == 0 and fr % 3 == 0:
				await _shot("launch_%03d" % fr)
			if not c.ragdoll.active:
				continue
			top = maxf(top, hips.global_position.y - floor_y)
			var u := chest.global_basis.y.normalized()
			turned += rad_to_deg(last_up.angle_to(u))
			last_up = u
			var head: PhysicalBone3D = c.ragdoll.bones[&"Neck"]
			var foot: PhysicalBone3D = c.ragdoll.bones[&"LeftFoot"]
			span = maxf(span, head.global_position.distance_to(foot.global_position))
		print("      %d: launched %s, hips from %.2f m up to %.2f m, the chest turned %.0f deg, head to foot at most %.2f m, dead %s" % [i, c.launched, h0, top, turned, span, c.dead])
		_check(c.dead and c.launched, "%d: killed and launched" % i)
		ups.append(top)
		turns.append(turned)
		spans.append(span)
		c.queue_free()
		await get_tree().physics_frame
	# (1 Dec: higher, 2-4 m up in the open; a roof caps it)
	_check(ups.min() > 2.5 and ups.max() < 5.0, "the body goes up - hips %.2f-%.2f m off the floor" % [ups.min(), ups.max()])
	_check(turns.min() > 150.0, "turning over in the air (least %.0f deg)" % turns.min())
	_check(spans.max() < 2.3, "in one piece - head to foot never more than %.2f m" % spans.max())


## A height where a round from the front lands in the face (the head, not the throat).
func _face_y(c: Clown) -> float:
	var sk := c.skeleton
	var head_y := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head")).origin).y - c.global_position.y
	var y := head_y - 0.1
	while y < head_y + 0.4:
		var f := c.global_basis.z
		var to := c.global_position + Vector3.UP * y
		var q := PhysicsRayQueryParameters3D.create(to + f * 1.2, to - f, 1 << 2)
		var hit := c.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and hit.collider is PhysicalBone3D:
			var zone := Clown._zone(StringName((hit.collider as PhysicalBone3D).bone_name))
			if zone == &"Neck" and not c.is_throat_hit({position = hit.position}, zone):
				return y + 0.04
		y += 0.01
	return head_y + 0.15

