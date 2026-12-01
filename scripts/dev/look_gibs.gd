extends "res://scripts/dev/look_anatomy.gd"
## (1 Dec) Torn-off parts up close: a forearm, a whole leg and the head off one
## standing body, the stumps left on it, the parts where they land, a blast's
## scraps on the floor, and a second body torn in half at the waist.
##   godot --rendering-method forward_plus res://scenes/look_gibs.tscn -- --body=witzsoldat --look=witzsoldat_dark --tag=a
## Writes /tmp/gibs_<tag>_<view>.png


func _snap(view: String, at: Vector3, from: Vector3) -> void:
	cam.global_position = from
	cam.look_at(at)
	for i in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/gibs_%s_%s.png" % [tag, view])


## Where the torn end on a gib is, in the world (the middle of its own mesh).
func _torn_at(g: Node3D) -> Vector3:
	for ch in g.get_children():
		if ch is MeshInstance3D and ch != g.get_child(0):
			return g.global_transform * (ch as MeshInstance3D).mesh.get_aabb().get_center()
	return g.global_position


func _run() -> void:
	var look := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--look="):
			look = arg.substr(7)
	c = Clown.new()
	c.body = body
	if look != "":
		c.look = look
	add_child(c)
	c.global_position = Vector3(0, 0, 0)
	for i in 10:
		await get_tree().physics_frame
	c.set_physics_process(false)
	if c.get("_helmet") != null:
		c.knock_off_helmet(Vector3(1, 0.5, 0), _bone(&"Head") + Vector3.UP * 0.15)
	c.gore.sever(&"LeftLowerArm", Vector3(1.2, 0.6, 1.5))
	c.gore.sever(&"RightUpperLeg", Vector3(-0.8, 0.5, 2.0))
	c.gore.sever(&"Neck", Vector3(0.3, 1.5, 1.2))
	c.gore._throw_chunks(_bone(&"Chest") + Vector3(0, 0, 0.2), Vector3(0.3, 0.2, 1).normalized(), 12, true)
	# and a few dropped right in front, to film close
	for i in 6:
		var g := GoreBit.make(Flesh.chunk(i % 3 == 0, i), 0.03, 0.12)
		add_child(g)
		g.global_position = Vector3(0.4 + 0.06 * i, 0.3, 0.9 + 0.03 * (i % 2))
	for i in 180:
		await get_tree().physics_frame
	var elbow := _bone(&"LeftUpperArm").lerp(_bone(&"LeftLowerArm"), 1.0)
	await _snap("1_arm_stump", elbow, elbow + Vector3(0.25, -0.12, 0.3))
	var hip := _bone(&"RightUpperLeg")
	await _snap("2_hip_stump", hip, hip + Vector3(-0.35, -0.05, 0.45))
	var neck := _bone(&"Chest") + Vector3.UP * 0.25
	await _snap("3_neck", neck, neck + Vector3(0.15, 0.35, 0.3))
	await _snap("4_body", _bone(&"Spine"), _bone(&"Spine") + Vector3(0.6, 0.3, 1.8))
	var k := 0
	for n in get_children():
		if n is Gib:
			var at := _torn_at(n)
			var out := (at - (n as Gib).global_position)
			out.y = 0
			out = out.normalized() if out.length() > 0.01 else Vector3(0, 0, 1)
			await _snap("5_gib%d" % k, at, at + out * 0.28 + Vector3.UP * 0.22)
			await _snap("6_gib%d_whole" % k, (n as Gib).global_position, (n as Gib).global_position + Vector3(0.4, 0.75, 0.6))
			k += 1
	var bits: Array = []
	for n in get_children():
		if n is GoreBit:
			bits.append(n)
	if not bits.is_empty():
		# the thickest cluster: the bit with most others near it
		var b0: Node3D = bits[0]
		var most := -1
		for b: Node3D in bits:
			var near := 0
			for o: Node3D in bits:
				if o.global_position.distance_to(b.global_position) < 0.5:
					near += 1
			if near > most:
				most = near
				b0 = b
		var mid := b0.global_position
		print("scraps ", bits.size(), " at ", mid, " cluster ", most)
		await _snap("7_scraps", mid, mid + Vector3(0.2, 0.7, 0.4))
		await _snap("8_scrap_close", Vector3(0.55, 0.0, 0.92), Vector3(0.6, 0.28, 1.25))
	# torn in half
	c.queue_free()
	for n in get_children():
		if n is Gib or n is GoreBit:
			n.queue_free()
	var c2 := Clown.new()
	c2.body = body
	if look != "":
		c2.look = look
	add_child(c2)
	c2.global_position = Vector3(0, 0, 0)
	for i in 10:
		await get_tree().physics_frame
	c2.health = -1.0
	c2._die({direction = Vector3(0, 0, -1), heavy = true, pinned = false}, &"Chest")
	c2.gore.cut_waist(Vector3(0.0, 1.0, 2.5))
	for i in 200:
		await get_tree().physics_frame
	for n in get_children():
		if n is Gib and n.find_children("*", "MeshInstance3D", false, false).size() >= 2:
			var at := _torn_at(n)
			await _snap("9_pelvis_top", at, at + Vector3(0.25, 0.4, 0.3))
			await _snap("10_lower_body", (n as Gib).global_position, (n as Gib).global_position + Vector3(0.9, 1.2, 1.2))
			break
	print("GIBS done")
	get_tree().quit()
