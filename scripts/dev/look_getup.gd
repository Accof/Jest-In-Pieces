extends "res://scripts/dev/test_stagger.gd"
## (1 Dec) Film a rifleman knocked down by a burst and getting up again, from the
## side, in a real level: /tmp/getup_<n>.png every `every` seconds.
##   godot --path . res://scenes/look_getup.tscn [-- --every 0.25 --count 24 --seed 212]

var every := 0.25
var count := 24
var from_behind := false
var cam_back := 2.4
var cam_side := 0.9
var cam_up := 1.2
var max_shots := 8
var gap := 3


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var sd := 212
	for i in args.size():
		if args[i] == "--every": every = float(args[i + 1])
		if args[i] == "--count": count = int(args[i + 1])
		if args[i] == "--seed": sd = int(args[i + 1])
		if args[i] == "--behind": from_behind = true
		if args[i] == "--shots": max_shots = int(args[i + 1])
		if args[i] == "--gap": gap = int(args[i + 1])
		if args[i] == "--cam": 
			var v := args[i + 1].split(",")
			cam_back = float(v[0]); cam_side = float(v[1]); cam_up = float(v[2])
	await _new_game(sd)
	var c := await _rifleman()
	game.player.process_mode = Node.PROCESS_MODE_DISABLED
	var cam := Camera3D.new()
	cam.fov = 55
	game.add_child(cam)
	var toward: Vector3 = (game.player.global_position - c.global_position)
	toward.y = 0.0
	toward = toward.normalized()
	var side := toward.cross(Vector3.UP)
	var lamp := OmniLight3D.new()
	lamp.omni_range = 9.0
	lamp.light_energy = 2.0
	game.add_child(lamp)
	var n := 0
	var shots := 0
	var t := 0.0
	var next := 0.0
	while n < count:
		if shots < max_shots and not c.downed and t > 0.3:
			if int(t * 60.0) % gap == 0:
				var bone: StringName = [&"Chest", &"Spine", &"Neck", &"Chest"][shots % 4]
				if from_behind:
					var pb: PhysicalBone3D = c.ragdoll.bones.get(bone)
					var from := pb.global_position - c.global_basis.z * 6.0
					c.hit({collider = pb, position = pb.global_position, direction = (pb.global_position - from).normalized(),
						damage = 20.0, impulse = 12.0, shot_id = randi(), weapon = "SMLE"})
				else:
					_shoot(c, bone)
				shots += 1
		var hips: Vector3 = c.ragdoll.bones[&"Hips"].global_position if c.ragdoll.active else c.global_position + Vector3.UP
		var gy: float = c.global_position.y
		cam.global_position = Vector3(hips.x, gy, hips.z) + toward * cam_back + side * cam_side + Vector3.UP * cam_up
		cam.look_at(Vector3(hips.x, gy + 0.75, hips.z))
		cam.make_current()
		lamp.global_position = cam.global_position + Vector3.UP * 0.8
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if t >= next:
			next += every
			await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("/tmp/getup_%02d.png" % n)
			print("frame %d t %.2f stage %s active %s gap %s" % [n, t, c.living.stage if c.living.active else ("getup" if c.downed else "up"), c.active_body.active, _hand_gap(c)])
			n += 1
	get_tree().quit()
