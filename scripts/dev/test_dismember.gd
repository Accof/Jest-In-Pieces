extends Node
## (1 Dec) Dismemberment: rare, and torn rather than cut.
## - How often a shot that does enough to an arm takes it off (shotgun close,
##   shotgun further, a single heavy round), and a blast's limb count by range.
## - A forearm off: the forearm and hand stay one jointed piece; the flat caps are
##   hidden; a torn end (meat, bone, marrow) on the forearm and on the stump.
## - Torn in half: the lower body hangs together and the pelvis is torn open.
## - The parts come to rest near where they fell (nothing flung across the map).
## - Scraps: several shapes. A clockwork body keeps its own steel stumps.
var _fails := 0


func _ready() -> void:
	_run()


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _gibs(room: Node) -> Array:
	return room.get_children().filter(func(n: Node) -> bool: return n is Gib)


func _has_torn_end(n: Node) -> bool:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", false, false):
		if mi == n.get_child(0) or mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_material(i) == Flesh.meat():
				return true
	return false


func _run() -> void:
	var room: Node3D = load("res://scenes/gore_sandbox.tscn").instantiate()
	add_child(room)
	await get_tree().physics_frame
	for b in get_tree().get_nodes_in_group(&"barrels"):
		b.queue_free()
	await _frames(5)
	var c: Clown = room.clowns[1]

	# --- how often
	var rates := {}
	for case: Array in [["shotgun close", {weapon = "Shotgun", dist = 2.0}], ["shotgun 6 m", {weapon = "Shotgun", dist = 6.0}], ["Maxim round", {weapon = "Maxim", dist = 10.0}]]:
		var off := 0
		for i in 4000:
			c._shot_blasted.clear()
			if c._off_roll(&"LeftLowerArm", c.arm_off_chance, case[1]):
				off += 1
		rates[case[0]] = off / 4000.0
	print("arm off per qualifying hit: ", rates)
	_check(rates["shotgun close"] > 0.18 and rates["shotgun close"] < 0.3, "a close shotgun blast takes an arm off now and then (%.0f%%)" % (rates["shotgun close"] * 100.0))
	_check(rates["shotgun 6 m"] > 0.12 and rates["shotgun 6 m"] < 0.2, "further off, less often (%.0f%%)" % (rates["shotgun 6 m"] * 100.0))
	_check(rates["Maxim round"] < 0.06, "a single heavy round hardly ever (%.0f%%)" % (rates["Maxim round"] * 100.0))
	c._shot_blasted.clear()
	_check(c.leg_off_chance <= 0.12 and c.halve_chance <= 0.1, "legs off %.0f%%, torn in half %.0f%% of close blasts" % [c.leg_off_chance * 100.0, c.halve_chance * 100.0])

	# --- a forearm off
	var g0 := _gibs(room).size()
	c.gore.sever(&"LeftLowerArm", Vector3(1.0, 0.5, 1.5))
	await _frames(2)
	var gibs := _gibs(room)
	_check(gibs.size() - g0 == 2, "a forearm comes off with its hand (%d parts)" % (gibs.size() - g0))
	var fore: Gib = gibs[g0]
	var hand: Gib = gibs[g0 + 1]
	_check(hand.find_children("*", "Generic6DOFJoint3D", false, false).size() == 1, "the hand hangs on the forearm by a joint")
	_check(_has_torn_end(fore), "a torn end on the forearm")
	_check(not _has_torn_end(hand), "none at the wrist, where it still hangs together")
	var mi := fore.get_child(0) as MeshInstance3D
	var caps_hidden := true
	for i in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(i)
		if m and m.resource_name in ["Gore", "BoneCore"] and mi.get_surface_override_material(i) != Flesh.hidden():
			caps_hidden = false
	_check(caps_hidden, "the forearm's flat caps are hidden")
	var stump_end := false
	for att in c.skeleton.get_children():
		if att is BoneAttachment3D and (att as BoneAttachment3D).bone_name == &"LeftUpperArm":
			for m: MeshInstance3D in att.find_children("*", "MeshInstance3D", true, false):
				if m.mesh and m.mesh.get_surface_count() > 0 and m.mesh.surface_get_material(0) == Flesh.meat():
					stump_end = true
	_check(stump_end, "a torn end on the stump, on the upper arm")
	var id := ClownGore.SEGMENTS.find(&"LeftLowerArm")
	_check((c.gore.cap_mask >> id) & 1 == 1, "the stump's flat cap is hidden under it")
	var surfs := []
	var end_mi: MeshInstance3D = fore.get_child(fore.get_child_count() - 1)
	for i in end_mi.mesh.get_surface_count():
		surfs.append(end_mi.mesh.surface_get_material(i))
	_check(Flesh.meat() in surfs and Flesh.bone() in surfs and Flesh.marrow() in surfs, "the torn end has meat, bone and marrow")
	await _frames(240)
	var arm_ok := fore.linear_velocity.length() < 0.5 and fore.global_position.distance_to(c.global_position) < 4.0 \
		and fore.global_position.distance_to(hand.global_position) < 0.4
	_check(arm_ok, "the arm comes to rest in one piece nearby (%.1f m off, hand %.2f m from it)" % [fore.global_position.distance_to(c.global_position), fore.global_position.distance_to(hand.global_position)])

	# --- torn in half
	var c2: Clown = room.clowns[2]
	g0 = _gibs(room).size()
	c2.health = -1.0
	c2._die({direction = Vector3(0, 0, -1), heavy = true, pinned = false}, &"Chest")
	c2.gore.cut_waist(Vector3(0.0, 1.5, 4.0))
	await _frames(2)
	gibs = _gibs(room).slice(g0)
	var joints := 0
	var pelvis_end := false
	for g: Gib in gibs:
		joints += g.find_children("*", "Generic6DOFJoint3D", false, false).size()
		pelvis_end = pelvis_end or _has_torn_end(g)
	_check(gibs.size() == 7 and joints == 6, "the lower body is one jointed piece (%d parts, %d joints)" % [gibs.size(), joints])
	_check(pelvis_end, "the pelvis is torn open at the top")
	await _frames(300)
	var spread := 0.0
	var fastest := 0.0
	for g: Gib in gibs:
		spread = maxf(spread, g.global_position.distance_to(gibs[0].global_position))
		fastest = maxf(fastest, g.linear_velocity.length())
	_check(spread < 1.3 and fastest < 0.5, "it lands and lies together (spread %.2f m, fastest %.2f m/s)" % [spread, fastest])

	# --- scraps
	var shapes := {}
	for i in 14:
		shapes[Flesh.chunk(false, i)] = true
		shapes[Flesh.chunk(true, i)] = true
	_check(shapes.size() == Flesh.MEAT_VARIANTS + Flesh.SHARD_VARIANTS, "%d shapes of scrap" % shapes.size())
	var b0 := room.get_children().filter(func(n: Node) -> bool: return n is GoreBit).size()
	c.gore._throw_chunks(c.global_position + Vector3.UP, Vector3.FORWARD, 6, true)
	var bits := room.get_children().filter(func(n: Node) -> bool: return n is GoreBit).slice(b0)
	var from_flesh := bits.all(func(b: GoreBit) -> bool: return shapes.has((b.get_child(0) as MeshInstance3D).mesh))
	_check(bits.size() == 6 and from_flesh, "a blast throws the new scraps")

	# --- clockwork keeps its steel
	var k := Klappersoldat.new()
	room.add_child(k)
	k.global_position = Vector3(3, 0, 3)
	await _frames(10)
	g0 = _gibs(room).size()
	k.gore.sever(&"RightLowerArm", Vector3(1, 0.5, 0))
	await _frames(2)
	gibs = _gibs(room).slice(g0)
	_check(not gibs.is_empty() and not _has_torn_end(gibs[0]) and gibs[0].find_children("*", "Generic6DOFJoint3D", false, false).is_empty(),
		"a clockwork arm comes off as before (no flesh)")

	print("test_dismember: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit()
