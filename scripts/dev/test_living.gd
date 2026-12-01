extends "res://scripts/dev/test_stagger.gd"
## (1 Dec 2026) Down but alive (ClownLiving), in a real level with the brain:
##   knocked down by a burst, six times over: he braces as he goes (the arms move off
##   the rifle's grip), fights on the floor (hands and feet really travel), gets himself
##   up (the chest comes up off the floor before the animation takes over), nothing flies
##   off, and he is back on his feet with his hands on his rifle
##   a knee shot out: down, the same fight, and up on the good leg, limping, rifle back
##   godot --headless --fixed-fps 60 --path . res://scenes/test_living.tscn


func _run() -> void:
	print("-- down but alive (ClownLiving)")
	await _new_game(212)
	var ups := 0
	var kinds := {}
	var worst_speed := 0.0
	var worst_stretch := 0.0
	var arm_moves := []
	var limb_paths := []
	var lifts := []
	var times := []
	var gaps := []
	for round_ in 8:
		var c := await _rifleman()
		behind = round_ >= 5                 # the last three from behind: on his face
		var r := await _knock_and_watch(c)
		if r.is_empty():
			_check(false, "round %d: knocked down" % round_)
			continue
		print("      round %d: %s fall, braced %.2f m, limbs travelled %.1f m writhing (%d things tried), rose %s (chest to %.2f m), up after %.1f s, fastest bone %.1f m/s (across %.1f), farthest limb end %.2f m, hands to rifle %.2f / %.2f m" % [round_, r.brace, r.arm, r.limbs, r.intents, r.kind, r.lift, r.time, r.speed, r.hspeed, r.stretch, r.gap.x, r.gap.y])
		arm_moves.append(r.arm)
		limb_paths.append(r.limbs)
		lifts.append(r.lift)
		times.append(r.time)
		gaps.append(r.gap)
		worst_speed = maxf(worst_speed, r.speed)
		worst_stretch = maxf(worst_stretch, r.stretch)
		if r.up:
			ups += 1
		kinds[r.kind] = kinds.get(r.kind, 0) + 1
	_check(ups == 8, "up again every time (%d of 8)" % ups)
	_check(kinds.get("prone", 0) >= 2, "shot from behind, on his face: he pushes himself up (%d of 3)" % kinds.get("prone", 0))
	_check(arm_moves.min() > 0.15, "he braces as he goes - the hands come off the grip (least %.2f m)" % arm_moves.min())
	_check(limb_paths.min() > 1.5, "on the floor he fights - hands and feet travel (least %.1f m)" % limb_paths.min())
	_check(lifts.min() > 0.4, "he gets himself up: the chest comes up off the floor before the animation (least %.2f m)" % lifts.min())
	_check(worst_speed < 9.5, "nothing flies off (fastest bone %.1f m/s)" % worst_speed)
	_check(worst_stretch < 1.5, "and no limb is torn out of place (farthest hand or foot from the chest %.2f m)" % worst_stretch)
	_check(times.max() < 9.0, "and not lying there for ever (longest %.1f s)" % times.max())
	var worst_gap := 0.0
	for g: Vector2 in gaps:
		worst_gap = maxf(worst_gap, maxf(g.x, g.y))
	_check(worst_gap < 0.16, "his hands are on his rifle again every time (worst %.2f m)" % worst_gap)
	print("      rose: %s" % kinds)
	# --- a knee shot out
	var c := await _rifleman()
	var pb: PhysicalBone3D = c.ragdoll.bones[&"LeftLowerLeg"]
	var from: Vector3 = game.player.camera.global_position
	c.hit({collider = pb, position = pb.global_position + Vector3.UP * 0.2, direction = (pb.global_position - from).normalized(),
		damage = 60.0, impulse = 12.0, shot_id = randi(), weapon = "SMLE"})
	await _frames(3)
	_check(c.downed and c.broken_leg == "Left", "a knee shot out puts him down (%s)" % c.broken_leg)
	_check(c.living.active, "alive down there (ClownLiving)")
	var held := false
	var t := 0.0
	while (c.downed or c.ragdoll.active) and t < 14.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if c._knocked_rifle != null and c._rifle == null:
			held = held
	await _frames(90)
	var gap := _hand_gap(c)
	print("      knee: up after %.1f s, limping %s, flopping shin %s, rifle %s, hands %.2f / %.2f m" % [t, c.broken_leg != "", not c.ragdoll.flopping.is_empty(), c.has_rifle, gap.x, gap.y])
	_check(not c.downed and not c.dead, "and he gets up on the good leg (%.1f s)" % t)
	_check(c.has_rifle and gap.x < 0.16 and gap.y < 0.16, "with his rifle in his hands (%.2f / %.2f m)" % [gap.x, gap.y])
	print("LIVING: %d failed" % fails)
	get_tree().quit()


var behind := false


func _knock_and_watch(c: Clown) -> Dictionary:
	behind = behind
	var sk0 := c.skeleton
	var lh: PhysicalBone3D = c.ragdoll.bones[&"LeftHand"]
	var lp: Vector3 = (lh.global_transform * lh.body_offset.affine_inverse()).origin
	var la: Vector3 = sk0.global_transform * sk0.get_bone_global_pose(sk0.find_bone("LeftHand")).origin
	print("        before: active %s, left hand body %.2f m from the skeleton's" % [c.active_body.active, lp.distance_to(la)])
	for k in 10:
		var bone: StringName = [&"Chest", &"Spine", &"Neck", &"Chest"][k % 4]
		if behind:
			var pb: PhysicalBone3D = c.ragdoll.bones.get(bone)
			var from := pb.global_position - c.global_basis.z * 6.0
			c.hit({collider = pb, position = pb.global_position, direction = (pb.global_position - from).normalized(),
				damage = 20.0, impulse = 12.0, shot_id = randi(), weapon = "SMLE"})
		else:
			_shoot(c, bone)
		await _frames(3)
		if c.downed:
			break
	if not c.downed:
		return {}
	var out := {brace = String(c.living._brace), arm = 0.0, limbs = 0.0, intents = 0, kind = "", lift = 0.0, time = 0.0, speed = 0.0, up = false, gap = Vector2(9, 9), stretch = 0.0, hspeed = 0.0}
	var hips_pb: PhysicalBone3D = c.ragdoll.bones[&"Hips"]
	var chest_pb: PhysicalBone3D = c.ragdoll.bones[&"Chest"]
	var ends := [&"LeftHand", &"RightHand", &"LeftFoot", &"RightFoot"]
	var start_rel := {}
	for e: StringName in [&"LeftHand", &"RightHand"]:
		start_rel[e] = chest_pb.global_transform.affine_inverse() * (c.ragdoll.bones[e] as PhysicalBone3D).global_position
	var last := {}
	var t := 0.0
	while (c.downed or c.ragdoll.active) and t < 12.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if c.ragdoll.active:
			for pb: PhysicalBone3D in c.ragdoll.bones.values():
				out.speed = maxf(out.speed, pb.linear_velocity.length())
			for e: StringName in [&"LeftHand", &"RightHand", &"LeftFoot", &"RightFoot"]:
				var dd: float = (c.ragdoll.bones[e] as PhysicalBone3D).global_position.distance_to(chest_pb.global_position)
				if dd > 1.6 and out.stretch <= 1.6:
					print("        STRETCH %s %.2f m at t %.2f stage %s, chest at %s" % [e, dd, t, c.living.stage, chest_pb.global_position])
				out.stretch = maxf(out.stretch, dd)
				var hv: Vector3 = (c.ragdoll.bones[e] as PhysicalBone3D).linear_velocity
				out.hspeed = maxf(out.hspeed, Vector2(hv.x, hv.z).length())
			if c.living.stage == &"falling":
				for e: StringName in [&"LeftHand", &"RightHand"]:
					var rel: Vector3 = chest_pb.global_transform.affine_inverse() * (c.ragdoll.bones[e] as PhysicalBone3D).global_position
					out.arm = maxf(out.arm, rel.distance_to(start_rel[e]))
			if c.living.stage == &"writhe":
				for e: StringName in ends:
					var p: Vector3 = (c.ragdoll.bones[e] as PhysicalBone3D).global_position - hips_pb.global_position
					if last.has(e):
						out.limbs += p.distance_to(last[e])
					last[e] = p
			out.intents = c.living.intents
			out.lift = maxf(out.lift, c.living.max_lift)
			if c.living.rise_kind != &"":
				out.kind = String(c.living.rise_kind)
	out.time = t
	await _frames(90)
	out.up = not c.downed and not c.dead
	for f in 90:
		if c.bolt_phase() < 0.0:
			break                           # (the right hand is off on the bolt while he works it)
		await get_tree().physics_frame
	out.gap = _hand_gap(c)
	var dbg := []
	var y0 := c.rotation.y
	for f in 60:
		await get_tree().physics_frame
		if f % 6 == 0:
			var g := _hand_gap(c)
			var sk := c.skeleton
			var rh: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("RightHand")).origin
			var pbh: PhysicalBone3D = c.ragdoll.bones[&"RightHand"]
			var phys: Vector3 = (pbh.global_transform * pbh.body_offset.affine_inverse()).origin
			dbg.append("%.2f/%.2f act%s walk%.1f skel-phys %.2f err %.2f" % [g.x, g.y, c.active_body.active, c.walk_amount, rh.distance_to(phys), float(c.active_body.error.get(&"RightHand", -1.0))])
	print("        after: ", " | ".join(dbg))
	return out
