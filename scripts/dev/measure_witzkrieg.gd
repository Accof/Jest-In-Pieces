extends Node
## Witzkrieg performance measurements (the art pass): the atmosphere test at
## fixed views, the renderer's own counters (draw calls, primitives, objects,
## video memory) and the level's node, instance and collision counts. Needs a
## real renderer. Prints one MEASURE line per view and a LEVEL line.
##   godot --path . res://scenes/measure_witzkrieg.tscn
const WK := preload("res://scripts/witzkrieg/witzkrieg_game.gd")
var wk: Node


func _stand(c: Vector2i, toward: Vector2i, pitch := 0.0) -> void:
	var p: Node3D = wk.player
	var at: Vector3 = wk.maze.cell_center(c)
	p.global_position = at + Vector3.UP * 0.1
	var ahead: Vector3 = wk.maze.cell_center(toward)
	p.rotation.y = atan2(at.x - ahead.x, at.z - ahead.z)
	p.camera.rotation.x = pitch


func _ready() -> void:
	Engine.set_meta(&"test_save", true)
	FpsPlayer.god_mode = true
	wk = Node3D.new()
	wk.set_script(WK)
	add_child(wk)
	await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	wk.enter_atmosphere_test()
	var build_ms := Time.get_ticks_msec() - t0
	var r: Array = wk.maze.route
	var views := [["way_in", r[0], r[2], 0.0], ["along_6", r[6], r[8], 0.0], ["along_13", r[13], r[15], 0.0]]
	for v: Array in views:
		_stand(v[1], v[2], v[3])
		var ft := 0.0
		for i in 8:
			var a := Time.get_ticks_usec()
			await get_tree().process_frame
			if i >= 4:
				ft += (Time.get_ticks_usec() - a) / 4000.0
		await RenderingServer.frame_post_draw
		print("MEASURE %s draws=%d prims=%d objects=%d vram_mb=%.1f tex_mb=%.1f buf_mb=%.1f frame_ms_software=%.0f" % [v[0],
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0, ft])
	var nodes: int = wk._world.get_child_count()
	var all: Array = wk._world.find_children("*", "", true, false)
	var mmi := 0
	var inst := 0
	var shapes := 0
	var bags_mmi := 0
	var bags := 0
	for n in all:
		if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh:
			mmi += 1
			inst += (n as MultiMeshInstance3D).multimesh.instance_count
			if String(n.name).begins_with("bags"):
				bags_mmi += 1
				bags += (n as MultiMeshInstance3D).multimesh.instance_count
		if n is CollisionShape3D:
			shapes += 1
	print("LEVEL build_ms=%d nodes=%d multimeshes=%d instances=%d collision_shapes=%d procedural_bag_multimeshes=%d procedural_bags=%d static_mem_mb=%.0f" % [build_ms,
		all.size(), mmi, inst, shapes, bags_mmi, bags, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	get_tree().quit()
