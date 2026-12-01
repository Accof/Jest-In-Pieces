extends "res://scripts/dev/test_throat.gd"
## (1 Dec 2026) Bleeding out from the belly and the back, and the shotgun face slump:
##   gut     a fatal round into the belly: both hands clamp on the hole, he folds,
##           goes down and fights on the floor while it pours out and pools
##   back    a round into his back: a hand round behind him, the same fight
##   chances left to themselves: a belly round often does it, a pistol in the chest
##           from the front never does, a shotgun in the chest sometimes
##   slump   a shotgun blast in the face: the head snaps back, he drops onto his
##           backside where he stood and slumps over backwards - not thrown
##   godot --headless --fixed-fps 60 --path . res://scenes/test_bleed.tscn


func _run() -> void:
	var args := Array(OS.get_cmdline_user_args())
	render = args.has("render")
	args.erase("render")
	if args.is_empty() or args.has("bleeds"):
		await _bleeds()
	if args.is_empty() or args.has("chances"):
		await _chances()
	if args.is_empty() or args.has("slump"):
		await _slump()
	print("BLEED: %d failed" % fails)
	get_tree().quit()


func _shoot(c: Clown, h: float, from_behind: bool, weapon := "Pistol", damage := 40.0, pellets := 1, shot := -1) -> Dictionary:
	var f := c.global_basis.z * (-1.0 if from_behind else 1.0)
	var to := c.global_position + Vector3.UP * h
	var q := PhysicsRayQueryParameters3D.create(to + f * 1.2, to - f * 1.0, 1 << 2)
	# (the body itself, not a hand or forearm held in front of it)
	var skip: Array[RID] = []
	for n: String in ["LeftHand", "RightHand", "LeftLowerArm", "RightLowerArm"]:
		var ab: PhysicalBone3D = c.ragdoll.bones.get(StringName(n))
		if ab:
			skip.append(ab.get_rid())
	if pellets == 1:
		q.exclude = skip
	var hit := c.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or not (hit.collider is PhysicalBone3D):
		return {}
	var sid := shot if shot >= 0 else randi()
	var info := {}
	for p in pellets:
		var j := Vector3(randf_range(-0.04, 0.04), randf_range(-0.04, 0.04), 0) if pellets > 1 else Vector3.ZERO
		info = {collider = hit.collider, position = (hit.position as Vector3) + j, direction = -f, damage = damage, impulse = 17.0 if pellets > 1 else 12.0,
			weapon = weapon, heavy = pellets > 1, shot_id = sid}
		c.hit(info)
	return info


func _bleeds() -> void:
	print("-- gut and back")
	var room := await _sandbox()
	for spec: Array in [["witzsoldat", &"gut", 1.02, false], ["clown", &"gut", 1.02, false], ["witzsoldat", &"back", 1.2, true], ["witzsoldat", &"back", 0.98, true], ["rattlejack", &"back", 1.05, true]]:
		var kind: String = spec[0]
		Blood.clear()
		var c := _make(room, kind, Vector3(0, 0, -3))
		for i in 12:
			await get_tree().physics_frame
		c.force_bleed = spec[1]
		c.health = 1.0
		var deaths := [0]
		c.died.connect(func(_x: Clown) -> void: deaths[0] += 1)
		var info := await _shoot(c, float(spec[2]), bool(spec[3]))
		var name_ := "%s %s" % [kind, spec[1]]
		if not c.bleeding_out:
			_check(false, "%s: bleeds out (hit %s, kind %s, dead %s)" % [name_, info.get("collider", null), c.bleed_kind, c.dead])
			c.queue_free()
			continue
		var hips: PhysicalBone3D = c.ragdoll.bones[&"Hips"]
		var floor_y := c.global_position.y
		var t := 0.0
		var best := 9.0
		var back_most := 9.0
		var low := 9.0
		var limbs := 0.0
		var last := {}
		var ended := -1.0
		var fr := 0
		while t < 14.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			fr += 1
			if render and fr % 9 == 0 and t < 7.0:
				await _shot("bleed_%s_%s_%03d" % [kind, spec[1], fr])
			if not c.ragdoll.active:
				continue
			var wp := c.throat_wound_position()
			if t > 0.3 and t < 3.0 and wp != Vector3.INF:
				var d := 0.0
				if spec[1] == &"back":
					# how far round behind him the hand is (in the spine's frame: behind is -z)
					var hb: PhysicalBone3D = c.ragdoll.bones[StringName(String(c._thr.hand) + "Hand")]
					var sp: PhysicalBone3D = c.ragdoll.bones[&"Spine"]
					var outd: Vector3 = (wp - sp.global_position).normalized()
					var lp := Vector3(0, 0, -(hb.global_position - sp.global_position).dot(outd))
					back_most = minf(back_most, lp.z)
					d = hb.global_position.distance_to(wp)
				else:
					for side: String in ["Left", "Right"]:
						d += (c.ragdoll.bones[StringName(side + "Hand")] as PhysicalBone3D).global_position.distance_to(wp) * 0.5
				best = minf(best, d)
			low = minf(low, hips.global_position.y - floor_y)
			if t > 2.5 and t < 6.0:
				for e: StringName in [&"LeftHand", &"RightHand", &"LeftFoot", &"RightFoot"]:
					var ep: Vector3 = (c.ragdoll.bones[e] as PhysicalBone3D).global_position - hips.global_position
					if last.has(e):
						limbs += ep.distance_to(last[e])
					last[e] = ep
			if ended < 0.0 and not c.bleeding_out:
				ended = t
		print("      %s: hands on the wound %.2f m, hips down to %.2f m, hands and feet %.1f m, %d gushes, %d pools, ended %.1f s, counted %d" % [name_, best, low, limbs, c.throat_spurts, Blood.pools().size(), ended, deaths[0]])
		_check(c.bleed_kind == spec[1], "%s: the right kind of bleed-out (%s)" % [name_, c.bleed_kind])
		_check(deaths[0] == 1, "%s: counted at once, once" % name_)
		# (the back: a hand goes round to the small of his back on its side - no arm gets
		# to a hole between the shoulder blades)
		if spec[1] == &"back":
			_check(back_most < -0.02, "%s: a hand goes round to his back (%.2f m behind the spine's middle; %.2f m from the hole)" % [name_, -back_most, best])
		else:
			_check(best < 0.22, "%s: the hands go to the wound (%.2f m)" % [name_, best])
		_check(low < 0.45, "%s: down on the floor (%.2f m)" % [name_, low])
		_check(limbs > 1.5, "%s: fights there (%.1f m)" % [name_, limbs])
		_check(c.throat_spurts >= 4 and Blood.pools().size() >= 1, "%s: it pours out of him and pools (%d, %d)" % [name_, c.throat_spurts, Blood.pools().size()])
		_check(ended > 5.0 and ended < 14.0, "%s: then still (%.1f s)" % [name_, ended])
		c.queue_free()
		await get_tree().physics_frame


func _chances() -> void:
	print("-- how often")
	var room := await _sandbox()
	var counts := {}
	for spec: Array in [["belly, pistol", 1.02, false, "Pistol", 1], ["back, pistol", 1.1, true, "Pistol", 1], ["chest, pistol", 1.3, false, "Pistol", 1], ["chest, shotgun", 1.3, false, "Trench Shotgun", 9]]:
		var n := 0
		var tries := 30
		for i in tries:
			var c := _make(room, "witzsoldat", Vector3(0, 0, -3))
			for k in 3:
				await get_tree().physics_frame
			c.health = 1.0
			await _shoot(c, float(spec[1]), bool(spec[2]), String(spec[3]), 40.0, int(spec[4]))
			if c.bleeding_out:
				n += 1
			c.queue_free()
			await get_tree().physics_frame
		counts[spec[0]] = float(n) / tries
		print("      %s: %d of %d bleed out" % [spec[0], n, tries])
	_check(counts["belly, pistol"] > 0.15 and counts["belly, pistol"] < 0.7, "a belly round: often, not always (%.0f%%)" % (counts["belly, pistol"] * 100))
	_check(counts["back, pistol"] > 0.1 and counts["back, pistol"] < 0.7, "a round in the back: often, not always (%.0f%%)" % (counts["back, pistol"] * 100))
	_check(counts["chest, pistol"] > 0.05 and counts["chest, pistol"] < 0.55, "a pistol in the chest from the front: sometimes too (%.0f%%)" % (counts["chest, pistol"] * 100))
	_check(counts["chest, shotgun"] > 0.05 and counts["chest, shotgun"] < 0.55, "a shotgun in the chest: sometimes (%.0f%%)" % (counts["chest, shotgun"] * 100))


func _slump() -> void:
	print("-- the shotgun face slump")
	var room := await _sandbox()
	var rows := {}
	for forced: bool in [true, false]:
		var travel := []
		var lows := []
		var backs := 0
		var whips := []
		var knees := []
		var behinds := []
		for i in 5:
			var c := _make(room, "witzsoldat", Vector3(0, 0, -3))
			for k in 12:
				await get_tree().physics_frame
			c.force_slump = forced
			c.face_slump_chance = 1.0 if forced else 0.0
			c.health = 1.0
			var sk := c.skeleton
			var head_y := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head")).origin).y - c.global_position.y
			var hips: PhysicalBone3D = c.ragdoll.bones[&"Hips"]
			var neck: PhysicalBone3D = c.ragdoll.bones[&"Neck"]
			var chest: PhysicalBone3D = c.ragdoll.bones[&"Chest"]
			var h0 := hips.global_position
			var fy := _face_height(c, head_y)
			var got := await _shoot(c, fy, false, "Trench Shotgun", 18.0, 9)
			if i == 0:
				print("        (face shot at %.2f: %s, dead %s)" % [fy, got.get("collider", null), c.dead])
			var feet0 := ((c.ragdoll.bones[&"LeftFoot"] as PhysicalBone3D).global_position + (c.ragdoll.bones[&"RightFoot"] as PhysicalBone3D).global_position) * 0.5
			var knee := 0.0
			var behind := 0.0
			var low_at := -1.0
			var whip := 0.0
			var t := 0.0
			var far := 0.0
			while t < 2.5:
				await get_tree().physics_frame
				t += 1.0 / 60.0
				if render and i == 0 and int(t * 60.0) % 5 == 0:
					await _shot("slump_%s_%03d" % ["on" if forced else "off", int(t * 60.0)])
				var hp := hips.global_position
				far = maxf(far, Vector2(hp.x - h0.x, hp.z - h0.z).length())
				if low_at < 0.0 and hp.y - c.global_position.y < 0.4:
					low_at = t
				if t < 0.8:
					for sd: String in ["Left", "Right"]:
						var th: PhysicalBone3D = c.ragdoll.bones[StringName(sd + "UpperLeg")]
						var sh: PhysicalBone3D = c.ragdoll.bones[StringName(sd + "LowerLeg")]
						knee = maxf(knee, rad_to_deg(th.global_basis.y.normalized().angle_to(sh.global_basis.y.normalized())))
				if absf(t - 0.6) < 0.01:
					# how far behind his feet his backside came down (along the shot)
					var back_dir := -c.global_basis.z
					behind = (hp - feet0).dot(Vector3(back_dir.x, 0, back_dir.z).normalized())
				if t < 0.3:
					# the head thrown back on the neck: the neck's up against the chest's
					whip = maxf(whip, rad_to_deg(neck.global_basis.y.normalized().angle_to(chest.global_basis.y.normalized())))
			travel.append(far)
			knees.append(knee)
			behinds.append(behind)
			lows.append(low_at if low_at > 0.0 else 9.0)
			whips.append(whip)
			if chest.global_basis.z.normalized().y > 0.25:
				backs += 1                  # lying on his back, chest up
			if forced:
				_check(c.face_slumped and c.death_kind == "slump", "the face slump is the death chosen (staged: %s)" % c.death_kind)
				_check(c.handed_over and c.handover_at < 0.6, "scripted into the squat, the ragdoll from there (at %.2f s)" % c.handover_at)
			c.queue_free()
			await get_tree().physics_frame
		rows[forced] = [travel, lows, backs, whips, knees, behinds]
		print("      %s: hips carried %s m, on his backside by %s s, on his back %d of 5, head thrown back %s deg, knees bent to %s deg, backside %s m behind the feet at 0.6 s" % ["slump" if forced else "thrown (as before)", travel.map(func(x: float) -> String: return "%.2f" % x), lows.map(func(x: float) -> String: return "%.2f" % x), backs, whips.map(func(x: float) -> String: return "%.0f" % x), knees.map(func(x: float) -> String: return "%.0f" % x), behinds.map(func(x: float) -> String: return "%.2f" % x)])
	var st: Array = rows[true][0]
	var tt: Array = rows[false][0]
	_check(st.max() < 0.6, "slumped where he stood, not thrown (hips carried at most %.2f m)" % st.max())
	var sk_: float = 0.0
	var tk_: float = 0.0
	for k: float in rows[true][4]: sk_ += k / 5.0
	for k: float in rows[false][4]: tk_ += k / 5.0
	var sb := 0.0
	var tb := 0.0
	for k: float in rows[true][5]: sb += k / 5.0
	for k: float in rows[false][5]: tb += k / 5.0
	print("      (knees, mean: slump %.0f deg, thrown back %.0f deg)" % [sk_, tk_])
	print("      (backside behind the feet at 0.6 s: slump %.2f m, thrown back %.2f m - rolling back off the squat puts it behind the heels)" % [sb, tb])
	_check((rows[true][1] as Array).max() < 1.2, "down onto his backside within a second or so (%.2f s)" % (rows[true][1] as Array).max())
	_check(rows[true][2] >= 4, "and over onto his back (%d of 5)" % rows[true][2])
	_check((rows[true][3] as Array).min() > 20.0, "the head snaps back (least %.0f deg)" % (rows[true][3] as Array).min())


## A height where a round from the front lands in the face (the head, not the throat).
func _face_height(c: Clown, head_y: float) -> float:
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

