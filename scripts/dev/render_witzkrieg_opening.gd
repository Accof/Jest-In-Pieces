extends Node
## Dev: the authored opening through its reference camera, for comparison with
## the approved reference (A19). Uses OpeningDev's capture (the view, the 50 %
## overlay, a side by side) into .bench/opening/, plus a top-down view.
##   godot --path . --resolution 1920x1080 res://scenes/render_witzkrieg_opening.tscn [-- geom] [-- top] [-- player]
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
	dev.set_reference(true)
	if "geom" in args:
		dev.handle_key(KEY_F6)
	for i in 6:
		await get_tree().process_frame
	await dev.capture("geom" if "geom" in args else "blockout")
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
