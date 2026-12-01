extends "res://scripts/dev/look_rifle.gd"
## (1 Dec 2026) The Maxim in the hands, in the sandbox room (--sandbox) or a level:
## at rest, firing, the belt run nearly dry, and through the belt change.
## /tmp/look_maxim_<tag>_*.png. Also --mount: the player on a mounted gun.


func _shot(n: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/look_maxim_%s_%s.png" % [tag, n])


func _run() -> void:
	var room: Node3D = load("res://scenes/gore_sandbox.tscn").instantiate()
	add_child(room)
	await get_tree().physics_frame
	var p: FpsPlayer = room.player
	p.global_position = Vector3(0, 0.05, 1.5)
	p.god_mode = true
	await _wait(0.4)
	if "--mount" in OS.get_cmdline_user_args():
		var mg := MountedGun.new()
		room.add_child(mg)
		mg.global_position = p.global_position + Vector3(0, 0, -0.9)
		mg.rotation.y = 0.0
		mg.player = p
		mg.active = true
		await _wait(0.2)
		p.global_position = mg.global_position + Vector3(0, 0.05, 0.75)
		p.rotation.y = 0.0
		p.camera.rotation.x = -0.12
		await _wait(0.3)
		await _shot("mount_rest")
		# a side view of it
		var cam := Camera3D.new()
		room.add_child(cam)
		cam.global_position = mg.global_position + Vector3(1.2, 0.7, 0.2)
		cam.look_at(mg.global_position + Vector3(0, 0.35, -0.2))
		cam.make_current()
		await _shot("mount_side")
		cam.global_position = mg.global_position + Vector3(-1.0, 0.6, -0.4)
		cam.look_at(mg.global_position + Vector3(0, 0.35, -0.2))
		await _shot("mount_side2")
		get_tree().quit()
		return
	var v := p.view
	p.rotation.y = 0.0
	p.camera.rotation.x = -0.05
	p.ammo[FpsPlayer.MAXIM] = 250
	p.maxim_belts = 2
	p.select_weapon(FpsPlayer.MAXIM)
	await _wait(0.8)
	await _shot("1_rest")
	# firing: hold the trigger a moment
	for i in 6:
		p.fire()
		await _wait(0.03)
		if i == 2:
			await _shot("2_fire")
		await _wait(0.09)
	await _wait(0.4)
	p.ammo[FpsPlayer.MAXIM] = 4
	p._update_label()
	await _wait(0.3)
	await _shot("3_low")
	p.reload()
	for k: Array in [[0.25, "4_feed"], [0.6, "5_out"], [1.1, "6_fetch"], [1.7, "7_up"], [2.05, "8_in"], [2.3, "9_through"], [2.85, "10_haul"], [3.25, "11_haul2"], [3.9, "12_home"]]:
		while v._reload_t >= 0.0 and v._reload_t < float(k[0]):
			await get_tree().process_frame             # (the reload's own clock, however slow the frames)
		await _shot(k[1])
	await _wait(0.4)
	print("rounds %d, belts %d" % [p.ammo[FpsPlayer.MAXIM], p.maxim_belts])
	get_tree().quit()
