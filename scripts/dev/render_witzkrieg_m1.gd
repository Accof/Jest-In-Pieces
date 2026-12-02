extends Node
## Witzkrieg Milestone 1 gate evidence: the experiment through the player's own
## eyes, HUD and all (needs a real renderer). Writes /tmp/wk_m1_*.png.
const WK := preload("res://scripts/witzkrieg/witzkrieg_game.gd")


func _shot(name_: String) -> void:
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/wk_m1_%s.png" % name_)
	print("shot ", name_, " at ", Time.get_ticks_msec())


func _ready() -> void:
	Engine.set_meta(&"test_save", true)
	if FileAccess.file_exists(WK.TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(WK.TEST_SAVE))
	FpsPlayer.god_mode = true
	var wk: Node = Node3D.new()
	wk.set_script(WK)
	add_child(wk)
	await get_tree().process_frame
	wk.start_run()
	await get_tree().create_timer(2.5).timeout
	await _shot("1_region_way_in")
	# at the enemy H.Q., facing its door
	var t: Transform3D = wk._exit.global_transform
	var p: Node3D = wk.player
	p.global_position = t.origin + t.basis.z * 3.0 + Vector3.UP * 0.1
	p.global_position.y = wk.maze.floor_height(p.global_position) + 0.1
	p.rotation.y = atan2(t.basis.z.x, t.basis.z.z)
	p.camera.rotation.x = 0.0
	await get_tree().create_timer(1.0).timeout
	await _shot("2_hq_door")
	wk._exit.find_child("ExitDoor", true, false).use(p)
	await get_tree().create_timer(2.0).timeout
	await _shot("3_refuge")
	# face the cot
	var cot := Vector3(-6.4, 0.4, 4.2)
	var bp: Vector3 = wk.base.global_transform * cot
	var pp: Vector3 = wk.player.global_position
	wk.player.global_position = bp + (pp - bp).normalized() * 2.0
	wk.player.global_position.y = pp.y
	var d: Vector3 = bp - wk.player.global_position
	wk.player.rotation.y = atan2(-d.x, -d.z)
	wk.player.camera.rotation.x = -0.45
	await get_tree().create_timer(1.0).timeout
	await _shot("4_cot")
	get_tree().quit()
