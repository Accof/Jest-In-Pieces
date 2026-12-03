extends Node
## Witzkrieg atmosphere gate evidence: the atmosphere test trench through the
## player's own eyes (HUD, arms, rain, mist), along our trenches and round
## their corners. Writes /tmp/wk_atmos_*.png (needs a real renderer).
##   godot --path . res://scenes/render_witzkrieg_atmos.tscn [-- region]
const WK := preload("res://scripts/witzkrieg/witzkrieg_game.gd")
var wk: Node


func _shot(name_: String, settle := 18) -> void:
	var t0 := Time.get_ticks_msec()
	for i in settle:
		await get_tree().process_frame
		if i % 10 == 0:
			print("  frame %d  %d ms" % [i, Time.get_ticks_msec() - t0])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/wk_atmos_%s.png" % name_)
	print("shot ", name_, " at ", Time.get_ticks_msec())


func _stand(c: Vector2i, toward: Vector2i, pitch := 0.0) -> void:
	var p: Node3D = wk.player
	var at: Vector3 = wk.maze.cell_center(c)
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	var ahead: Vector3 = wk.maze.cell_center(toward)
	p.rotation.y = atan2(at.x - ahead.x, at.z - ahead.z)
	p.camera.rotation.x = pitch


func _ready() -> void:
	Engine.set_meta(&"test_save", true)
	if FileAccess.file_exists(WK.TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(WK.TEST_SAVE))
	FpsPlayer.god_mode = true
	# (the material milestone) "new": the milestone's materials switched on
	WitzkriegMaterials.enabled = "new" in OS.get_cmdline_user_args() or "trial" in OS.get_cmdline_user_args()
	# (the depth trial) depth=, mud=, curve=, lift= set WitzkriegAtmosphere's
	# depth occlusion before the build; "trial" names the shots so
	for a: String in OS.get_cmdline_user_args():
		for k: Array in [["depth=", "depth_occlusion"], ["mud=", "depth_occlusion_mud"], ["curve=", "depth_curve"], ["lift=", "ambient_lift"],
				["sunang=", "sun_angular"], ["sunop=", "sun_shadow_opacity"], ["sunblur=", "sun_shadow_blur"], ["sunspec=", "sun_specular"]]:
			if a.begins_with(k[0]):
				WitzkriegAtmosphere.set_setting(k[1], float(a.substr(String(k[0]).length())))
	# (3 Dec) "alllanterns": every lantern shadowed, as before the benchmark's savings
	WitzkriegDressing.nearest_shadow_only = not "alllanterns" in OS.get_cmdline_user_args()
	wk = Node3D.new()
	wk.set_script(WK)
	add_child(wk)
	await get_tree().process_frame
	if "region" in OS.get_cmdline_user_args():
		wk.start_run()
	else:
		wk.enter_atmosphere_test()
	await get_tree().create_timer(1.0).timeout
	var route: Array = wk.maze.route
	print("route ", route.size(), " clowns ", wk.clowns.size(), " light ", wk.maze.light, " variant ", wk.maze.variant)
	if "trench" in OS.get_cmdline_user_args():
		await _trench_views(route)
		get_tree().quit()
		return
	# 1: the way in, looking along the trench
	_stand(route[0], route[2])
	await _shot("1_way_in", 30)
	# 2..5: further along, each looking on to the next bend
	if "norain" in OS.get_cmdline_user_args():
		# (for pixel comparisons) no falling rain, whose drops differ every run
		wk.weather.rain.visible = false
		wk.weather.splashes.visible = false
		for d in wk.weather.drips:
			d.visible = false
	if "walls" in OS.get_cmdline_user_args():
		await _walls_close()
		get_tree().quit()
		return
	var quick := "quick" in OS.get_cmdline_user_args()
	var picks := [6] if quick else [3, 6, 9, 13]
	var k := 2
	for i: int in picks:
		if i + 2 < route.size():
			_stand(route[i], route[i + 2])
			await _shot("%d_along_%d" % [k, i])
			k += 1
	# 6: looking down at the floor's water by the way in
	_stand(route[1], route[2], -0.75)
	await _shot("6_floor_water")
	if quick:
		get_tree().quit()
		return
	# 7: looking up out of the trench at the sky
	_stand(route[2], route[3], 0.55)
	await _shot("7_sky")
	get_tree().quit()


## (the material milestone) The representative trench views, the same
## cameras for the art pass's materials and the milestone's ("-- trench" and
## "-- trench new"): the way in, along the section, a lantern on the timber,
## the duckboards and the water at the feet, and the far end of the section.
func _trench_views(route: Array) -> void:
	var args := OS.get_cmdline_user_args()
	var tag := "trial" if "trial" in args else ("new" if WitzkriegMaterials.enabled else "old")
	var quick := "tquick" in args     # the three views that show the walls' depth
	if not quick:
		_stand(route[0], route[2])
		await _shot("t1_way_in_" + tag, 30)
	_stand(route[6], route[8])
	await _shot("t2_along_" + tag, 30 if quick else 18)
	var d: Node = wk.dressing
	if d and not d.lights.is_empty():
		var l: OmniLight3D = d.lights[0]
		var c: Vector2i = wk.maze.cell_of(l.global_position)
		var p: Node3D = wk.player
		var away := Vector3(l.global_position.x, 0, l.global_position.z) - Vector3(wk.maze.cell_center(c).x, 0, wk.maze.cell_center(c).z)
		var along := away.normalized().cross(Vector3.UP)
		p.global_position = Vector3(l.global_position.x, wk.maze.cell_center(c).y, l.global_position.z) - away.normalized() * 0.9 + along * 1.7 + Vector3.UP * 0.1
		var look := (l.global_position - Vector3.UP * 0.5) - (p.global_position + Vector3.UP * 1.6)
		p.rotation.y = atan2(-look.x, -look.z)
		p.camera.rotation.x = -0.12
		await _shot("t3_lantern_" + tag)
	if not quick:
		_stand(route[1], route[2], -0.62)
		await _shot("t4_feet_" + tag)
	_stand(route[11], route[13])
	await _shot("t5_further_" + tag)


## (the art pass) Close views of the section's timber walls, the way to see
## whether the earth comes through them: square on at arm's length, and
## along a wall at a grazing angle.
func _walls_close() -> void:
	var m: TrenchMaze = wk.maze
	var shots := 0
	for step: int in [3, 14]:
		for c: Vector2i in wk.section:
			if int(wk.section[c]) != step or shots >= 8:
				continue
			for d in Maze.DIRS:
				if m.wall(c, d) != WitzkriegDressing.T_TIMBER:
					continue
				var ctr := m.cell_center(c)
				var p: Node3D = wk.player
				var dir3 := Vector3(d.x, 0, d.y)
				# square on, 0.9 m from the wall, looking at it
				p.global_position = ctr - dir3 * 0.15 + Vector3.UP * 0.1
				p.rotation.y = atan2(-dir3.x, -dir3.z)
				p.camera.rotation.x = 0.05
				await _shot("wall_%d_square" % step)
				# along it, grazing
				var side := dir3.cross(Vector3.UP)
				# (clear of the next wall's collision at the corner, or the body
				# is pushed out of it onto the parapet)
				p.global_position = ctr + dir3 * 0.3 - side * 0.5 + Vector3.UP * 0.1
				var look := side + dir3 * 0.35
				p.rotation.y = atan2(-look.x, -look.z)
				await _shot("wall_%d_grazing" % step)
				print("  grazing: the player at %s (cell centre %s)" % [p.global_position, ctr])
				shots += 2
				break
			break
