extends Node
## Dev: the authored opening through its reference camera, for comparison with
## the approved reference (A19). Uses OpeningDev's capture (the view, the 50 %
## overlay, a side by side) into .bench/opening/, plus a top-down view.
##   godot --path . --resolution 1920x1080 res://scenes/render_witzkrieg_opening.tscn [-- geom] [-- top] [-- player] [-- views] [-- walls] [-- unlit] [-- junction] [-- bags]
## Software renders: for the geometry, not for colour or speed.
const WK := preload("res://scripts/witzkrieg/witzkrieg_game.gd")


func _ready() -> void:
	Engine.set_meta(&"test_save", true)
	FpsPlayer.god_mode = true
	var args := OS.get_cmdline_user_args()
	var wk: Node = Node3D.new()
	wk.set_script(WK)
	add_child(wk)
	await get_tree().process_frame
	wk.enter_opening()
	for n in wk.find_children("*", "CanvasLayer", true, false):
		if not n is OpeningDev:
			(n as CanvasLayer).visible = false
	var dev: OpeningDev = wk._opening_tools
	print("OPENING built: %d collision bodies, layers %s" % [wk.opening.collision_bodies, str(wk.opening.layers.keys())])
	print("OPENING counts: %s" % str(wk.opening.counts))
	if "bags" in args:
		for mmi in wk.opening.layers.Parapets.find_children("bags_*", "MultiMeshInstance3D", true, false):
			var mm := (mmi as MultiMeshInstance3D).multimesh
			var ys: Array[float] = []
			for i in mm.instance_count:
				ys.append(snappedf(mm.get_instance_transform(i).origin.y, 0.01))
			print("BAGS %s n=%d y=%s first=%s" % [mmi.name, mm.instance_count, str(ys.slice(0, 12)), str(mm.get_instance_transform(0).origin)])
		get_tree().quit()
		return
	dev.set_reference(true)
	if "geom" in args:
		dev.handle_key(KEY_F6)
	for i in 15:                                   # the reflection probe captures over a few frames
		await get_tree().process_frame
	await dev.capture("geom" if "geom" in args else "blockout")
	if "walls" in args:
		# (4 Dec) the walls' trial: each style from the reference camera, at the
		# left wall by lantern 1, and at the right wall
		var close := {left = [0.55, 1.65, 1.2, -62.0, 6.0], right = [0.9, 1.65, 2.2, 68.0, 8.0]}
		if "noclose" in args:
			close = {}
		var styles: Array = ["planks"] if "planks_only" in args else ["tripo", "planks"]
		if not WitzkriegOpening.build_planks:
			styles = ["tripo"]                          # (4 Dec eve) the planks no longer built
		for style: String in styles:
			wk.opening.set_wall_style(style)
			dev.ref_cam.global_transform = OpeningLayout.camera_transform()
			for i in 6:
				await get_tree().process_frame
			await dev.capture("walls_%s" % style)
			for k: String in close:
				var v: Array = close[k]
				dev.ref_cam.global_transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(float(v[4])), -deg_to_rad(float(v[3])), 0.0), EULER_ORDER_YXZ),
					OpeningLayout.world(float(v[0]), OpeningLayout.floor_y(float(v[2])) + float(v[1]), float(v[2])))
				for i in 6:
					await get_tree().process_frame
				await dev.capture("walls_%s_%s" % [style, k])
		wk.opening.set_wall_style("tripo")
		dev.ref_cam.global_transform = OpeningLayout.camera_transform()
	if "unlit" in args:
		# (4 Dec pm) the lanterns out, on the planks: the reference camera and lantern 1's wall
		wk.opening.set_lanterns(false)
		for k: String in ["main", "left"]:
			dev.ref_cam.global_transform = OpeningLayout.camera_transform() if k == "main" else Transform3D(
				Basis.from_euler(Vector3(deg_to_rad(6.0), -deg_to_rad(-62.0), 0.0), EULER_ORDER_YXZ),
				OpeningLayout.world(0.55, OpeningLayout.floor_y(1.2) + 1.65, 1.2))
			for i in 6:
				await get_tree().process_frame
			await dev.capture("unlit_planks_%s" % k)
		wk.opening.set_lanterns(true)
		wk.opening.set_wall_style("tripo")
		dev.ref_cam.global_transform = OpeningLayout.camera_transform()
	if "junction" in args:
		# (4 Dec) the T-junction: from up the trench toward it, at it looking left to the
		# blockage and right along the way on, and from above
		var jv := {j_ahead = [3.4, 1.65, 13.0, 18.0, 2.0], j_left = [7.0, 1.65, 23.0, -95.0, -4.0],
			j_right = [7.0, 1.65, 23.1, 88.0, 0.0], j_above = [3.0, 12.0, 8.0, 15.0, -40.0]}
		if "noabove" in args:
			jv.erase("j_above")
		for k: String in jv:
			var v: Array = jv[k]
			dev.ref_cam.global_transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(float(v[4])), -deg_to_rad(float(v[3])), 0.0), EULER_ORDER_YXZ),
				OpeningLayout.world(float(v[0]), OpeningLayout.floor_y(float(v[2])) + float(v[1]), float(v[2])))
			for i in 12:                               # (5 Dec) the volumetric mist settles over a few frames
				await get_tree().process_frame
			await dev.capture(k)
			if k == "j_left" and "jdebug" in args:
				# (5 Dec) what the flat grey patch at the blocked end is: each layer hidden in turn
				for ln: String in ["Ground", "Props", "Parapets"]:
					(wk.opening.layers[ln] as Node3D).visible = false
					for i in 3:
						await get_tree().process_frame
					await dev.capture("j_left_no%s" % ln.to_lower())
					(wk.opening.layers[ln] as Node3D).visible = true
		dev.ref_cam.global_transform = OpeningLayout.camera_transform()
	if "views" in args:
		# extra viewpoints (layout X, height above the floor, Z, yaw right, pitch up)
		var views := [[0.6, 1.65, 2.6, 90.0, 12.0], [0.9, 1.65, 4.2, -75.0, 10.0], [6.5, 3.2, -0.5, -35.0, -14.0], [0.3, 1.65, -3.0, 0.0, 0.0]]
		for k in views.size():
			var v: Array = views[k]
			dev.ref_cam.global_transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(float(v[4])), -deg_to_rad(float(v[3])), 0.0), EULER_ORDER_YXZ),
				OpeningLayout.world(float(v[0]), OpeningLayout.floor_y(float(v[2])) + float(v[1]), float(v[2])))
			for i in 4:
				await get_tree().process_frame
			await dev.capture("view%d" % k)
		dev.ref_cam.global_transform = OpeningLayout.camera_transform()
	if "player" in args:
		if "geom" in args:
			dev.handle_key(KEY_F6)
		# the player's own view from the waking spot and from the reference place
		dev.set_reference(false)
		wk.player.global_position = OpeningLayout.world(OpeningLayout.CAM.x, 0.05, OpeningLayout.CAM.y)
		wk.player.rotation.y = 0.0
		wk.player.camera.rotation.x = deg_to_rad(OpeningLayout.PITCH)
		for i in 6:
			await get_tree().process_frame
		await dev.capture("player_view")
	if "top" in args:
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 30.0
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		cam.far = 200.0
		wk.opening.add_child(cam)
		cam.global_transform = Transform3D(Basis.from_euler(Vector3(-PI * 0.5, 0, 0)), OpeningLayout.world(1.5, 60.0, 3.0))
		for n in ["Background"]:
			(wk.opening.layers[n] as Node3D).visible = false
		var env: Environment = wk._world_env.environment
		env.fog_enabled = false
		env.volumetric_fog_enabled = false
		dev.handle_key(KEY_F6)                   # flat colours read best from above
		cam.make_current()
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(ProjectSettings.globalize_path("res://.bench/opening/top_down.png"))
		print("OPENING top down saved")
	get_tree().quit()
