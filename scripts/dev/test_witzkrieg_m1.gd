extends Node
## Witzkrieg Milestone 1 acceptance (docs/witzkrieg/MILESTONE_1_PLAN.md §4), headless:
##   roguelite   game.tscn unchanged: floor 1 a bunker, ELIMINATION, its enemies;
##               no intensity, no fixed seed; the base not a refuge (its door
##               starts a run); death -> the DEAD screen; a Front floor with
##               the war, the threats, the director's full weights
##   save        the roguelite's (test) save is byte-identical before and after
##               the experiment runs
##   region      the same layout from the fixed seed, twice; the contested
##               profile in force (no war, no MG nests or artillery, the loud
##               events at 0, no Eisenkasper opening wave, fewer men)
##   refuge      the H.Q. door with every enemy alive: into the refuge, no
##               upgrades, the floor unchanged; the cot sets the checkpoint and
##               heals; the door goes back out by the H.Q.
##   death       with the refuge as the checkpoint: waking on the cot; with the
##               region as the checkpoint: back at the way in, full health,
##               the same world (a body killed before still lies there)
##   records     a kill counts in the experiment's own records (A12), saved in
##               its own versioned file; the roguelite's kills are untouched
##   objective   "Find shelter" until the refuge is found, then "Explore"
##   weather     (2 Dec) the region in Witzkrieg's own overcast, misty, rainy
##               day; the atmosphere test empty; the Drowned Front's own look,
##               materials and sound untouched
## Prints WITZKRIEG M1: <n> failed.

const WK := preload("res://scripts/witzkrieg/witzkrieg_game.gd")

var failed := 0


func _check(ok: bool, what: String) -> void:
	print(("   ok    " if ok else "   FAIL  ") + what)
	if not ok:
		failed += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	_run()


func _kill_one(game: Node) -> Clown:
	for c: Clown in game.clowns:
		if is_instance_valid(c) and not c.dead:
			var pb: PhysicalBone3D = c.ragdoll.bones.get(&"Chest")
			if pb == null:
				continue
			c.hit({collider = pb, position = pb.global_position, direction = Vector3.FORWARD, damage = 9999.0, impulse = 6.0,
				heavy = false, can_dismember = false, shot_id = 4242, weapon = "Rifle", by_player = true})
			return c
	return null


func _usable(root: Node, prompt_has: String) -> Node:
	for n in root.find_children("*", "StaticBody3D", true, false):
		if n.has_method("prompt") and String(n.prompt()).contains(prompt_has) and (n as StaticBody3D).collision_layer != 0:
			return n
	return null


func _run() -> void:
	Engine.set_meta(&"test_save", true)
	FpsPlayer.god_mode = false
	if FileAccess.file_exists(WK.TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(WK.TEST_SAVE))

	print("-- roguelite")
	var rg: Node = load("res://scenes/game.tscn").instantiate()
	add_child(rg)
	await _frames(2)
	rg.start_run()
	await _frames(3)
	_check(rg.floor_number == 1 and not (rg.maze is TrenchMaze) and rg.objective == 0 and rg.clowns.size() > 0,
		"floor 1 a bunker, ELIMINATION, %d enemies" % rg.clowns.size())
	_check((rg.intensity as Dictionary).is_empty() and int(rg.region_seed) == 0, "no intensity, no fixed seed")
	rg.floor_number = 2
	rg.next_floor()
	await _frames(3)
	_check(rg.maze is FrontMaze and rg.front_war != null and rg.threats != null and rg.director != null,
		"a Front floor: the war, the threats, the director (%s %s %s)" % [rg.front_war != null, rg.threats != null, rg.director != null])
	var eo := int(rg.director.eisen_opening) if rg.director else -2
	_check(rg.director and (rg.director.event_scale as Dictionary).is_empty() and rg.director.enabled
		and (eo == -1 or (eo >= rg.director.eisen_at_start.x and eo <= rg.director.eisen_at_start.y))
		and rg.director._weight("reinforce") > 0.0,
		"the director: every weight as it was, its Eisenkasper opening rolled as usual (%d)" % eo)
	# (the atmosphere pass) the Drowned Front keeps its own look, materials and sound
	var renv: Environment = rg._world_env.environment
	var rart := rg.maze.get_node("Art") as FrontArt
	var ramb := rart.get_node_or_null("Ambience") as TrenchAmbience
	var rg_rain: Variant = rart.ground_material().get_shader_parameter("rain")
	_check(renv == rg._front_env and not renv.volumetric_fog_enabled and rg.get_node_or_null("Weather") == null and rg._world.find_child("Weather", true, false) == null,
		"the Front: its own environment (FrontAtmosphere), no volumetric air, no Witzkrieg weather")
	_check((rg_rain == null or float(rg_rain) == 0.0) and ramb and ramb.far_db == 0.0 and ramb.far_bus == &"" and ramb.battle == FrontArt.BATTLE_AMBIENCE,
		"the Front: no rain on its water, its far war as loud and as busy as ever")
	# (the art pass) the Front: no section, no wall override, no wetness
	var rwet: Variant = rart.ground_material().get_shader_parameter("wetness")
	_check(not (rg.maze as TrenchMaze).wall_override.is_valid() and not (rg.maze as TrenchMaze).art_skip.is_valid() and (rwet == null or float(rwet) == 0.0)
		and rg._world.find_child("Dressing", true, false) == null,
		"the Front: none of the art pass (no section, no override, no wetness, no dressing)")
	var rwl: Variant = rart.ground_material().get_shader_parameter("wl_wetness")
	_check(rwl == null or float(rwl) == 0.0, "the Front: none of the material milestone (no layered wetness)")
	rg.player.take_damage(99999.0)
	await _frames(3)
	_check(rg.state == rg.State.DEAD, "death: the DEAD screen")
	rg.go_base()
	await _frames(3)
	_check(rg.base != null and not rg.base.refuge and _usable(rg.base, "start a run") != null, "the base: not a refuge; its door starts a run")
	_check(_usable(rg.base, "Quartermaster") != null, "the base: the Quartermaster's [E]")
	rg._save()
	rg.queue_free()
	await _frames(3)
	var rog_bytes := FileAccess.get_file_as_bytes("user://clown_save_test.json")

	print("-- region")
	var wk: Node = Node3D.new()
	wk.set_script(WK)
	add_child(wk)
	await _frames(2)
	wk.start_run()
	await _frames(3)
	var maze: FrontMaze = wk.maze as FrontMaze
	_check(maze != null and wk.floor_number == WK.REGION_FLOOR, "the region: the Front, floor %d" % wk.floor_number)
	var sig1 := [maze.route.size(), maze.start_cell, maze.crater_list.size()]
	_check(wk.front_war == null and wk.threats == null, "contested: no war, no MG nests or artillery")
	_check(wk.director != null and float(wk.director.event_scale.get("reinforce", 1.0)) == 0.0 and float(wk.director.event_scale.get("shellfire", 1.0)) == 0.0
		and wk.director._weight("reinforce") == 0.0 and int(wk.director.eisen_opening) == 0, "contested: the loud events at 0, no Eisenkasper opening wave")
	# (the atmosphere pass, 2 Dec) Witzkrieg's own weather on the region
	var wenv: Environment = wk._world_env.environment
	_check(maze.light == FrontVariant.Light.DAY and maze.variant == FrontVariant.Kind.BASE, "the region: a DAY, BASE Front (no night, no barrage dressing)")
	_check(wenv == wk._wk_env and wenv.volumetric_fog_enabled and wenv.fog_mode == Environment.FOG_MODE_DEPTH and wenv != wk._front_env,
		"the region: Witzkrieg's own environment (overcast day, volumetric mist, depth haze)")
	var wx: WitzkriegAtmosphere = wk.weather
	_check(wx != null and is_instance_valid(wx.rain) and wx.rain.amount == WitzkriegAtmosphere.RAIN_DROPS and wx.collider != null and wx.drips.size() > 0,
		"the rain: %d drops round the player, splashes where it lands, drips" % (wx.rain.amount if wx and wx.rain else 0))
	var wart := maze.get_node("Art") as FrontArt
	_check(wx and wx.wet_materials > 0 and wx.rain_materials >= 2 and float(wart.ground_material().get_shader_parameter("rain")) == 1.0,
		"wet: %d scanned materials wetter, rain on %d water materials" % [wx.wet_materials if wx else 0, wx.rain_materials if wx else 0])
	var wamb := wart.get_node("Ambience") as TrenchAmbience
	_check(wx and wx.bed and wx.bed.stream and wx.water and wamb.far_db < 0.0 and wamb.far_bus == WitzkriegAtmosphere.FAR_BUS and AudioServer.get_bus_index(WitzkriegAtmosphere.FAR_BUS) >= 0,
		"the sound: rain, and the far war quieter and muffled")
	_check(wx and wx.hidden_battle > 0 and not wk.player.lamp.visible, "the far battle's fires and smoke hidden (%d); no lamp needed" % (wx.hidden_battle if wx else 0))
	# (the art pass) the benchmark section, dressed
	var dr: WitzkriegDressing = wk.dressing
	_check(dr != null and wk.section.size() >= 20 and int(dr.counts.get("walls", 0)) > 40 and int(dr.counts.get("parapets", 0)) > 30
		and int(dr.counts.get("wire", 0)) > 10 and int(dr.counts.get("lanterns", 0)) >= 3 and int(dr.counts.get("scenes", 0)) == 3 and int(dr.counts.get("puddles", 0)) >= 5,
		"the section dressed: %s" % (str(dr.counts) if dr else "none"))
	var timber := 0
	for c: Vector2i in wk.section:
		for d in Maze.DIRS:
			if maze.wall(c, d) == WitzkriegDressing.T_TIMBER:
				timber += 1
	# soaked: the art pass's wetness, or (the material milestone) its layered one
	var gwet := wart.ground_material()
	var soaked := float(gwet.get_shader_parameter("wl_wetness") if WitzkriegMaterials.enabled else gwet.get_shader_parameter("wetness")) == 1.0
	_check(timber > 20 and soaked, "timber-lined (%d walls) and soaked" % timber)
	# (3 Dec, the frame-time benchmark) the cheap shadows: no soft-shadow search
	# on the sun, one lantern shadow (the nearest), no discard on the walls
	await get_tree().create_timer(0.5).timeout
	var shadowed := 0
	for l: OmniLight3D in dr.lights:
		if l.shadow_enabled:
			shadowed += 1
	var clipped := false
	for n in (dr as Node).get_children():
		if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh.use_custom_data:
			clipped = true
	_check(wk._sun.light_angular_distance == 0.0 and shadowed == 1 and not clipped and not _wall_shader(wk).is_empty()
		and not FileAccess.get_file_as_string(_wall_shader(wk)).contains("discard;"),
		"cheap shadows: sun size %.0f, %d of %d lanterns shadowed, walls cut in the mesh" % [wk._sun.light_angular_distance, shadowed, dr.lights.size()])
	_check(String(FpsPlayer.WEAPONS[wk.player.weapon].name) == "Revolver" and not wk.player.curse.enabled, "the RPG's player: the revolver in the gloved arms, no Curse")
	# (A19) the experiment's field of view: the reference's 60 degrees, the view model kept its screen size
	var rig: Node3D = wk.player._fov_rig
	_check(is_equal_approx(wk.player.camera.fov, 60.0) and is_equal_approx(FpsPlayer.base_fov, 60.0) and rig != null
		and absf(rig.scale.x - tan(deg_to_rad(30.0)) / tan(deg_to_rad(40.0))) < 0.001 and wk.player.view.get_parent() == rig,
		"field of view %.0f (the roguelite's 80), the view model scaled %.3f across" % [wk.player.camera.fov, rig.scale.x if rig else 0.0])
	var men: int = wk.clowns.size()
	_check(men > 0 and men <= 14, "contested: fewer men (%d)" % men)
	_check(String(wk._hud.text).contains("Find shelter"), "objective: %s" % String(wk._hud.text).get_slice("     ", 0))
	# the same place again
	wk.enter_region()
	await _frames(3)
	var maze2: FrontMaze = wk.maze as FrontMaze
	var sig2 := [maze2.route.size(), maze2.start_cell, maze2.crater_list.size()]
	_check(sig1 == sig2, "the same layout from the fixed seed, twice (%s)" % str(sig2))
	# (the material milestone, approved 3 Dec) on by default: the drenched
	# timber, duckboards and mud, tunable live; off (F7): the art pass's
	# materials, the same layout
	var counts_on: Dictionary = (wk.dressing as WitzkriegDressing).counts.duplicate()
	var gm: ShaderMaterial = (wk.maze.get_node("Art") as FrontArt).ground_material()
	var tm := WitzkriegMaterials.timber("timber_wall_intact")
	_check(WitzkriegMaterials.enabled and _wall_shader(wk).ends_with("witzkrieg_wet_timber.gdshader")
		and float(gm.get_shader_parameter("wl_wetness")) == 1.0 and float(gm.get_shader_parameter("wetness")) == 0.0
		and WitzkriegMaterials.materials().size() >= 3 and WitzkriegMaterials.materials().has(gm),
		"materials on by default: drenched timber, duckboards and mud (%d materials), the old wetness off" % WitzkriegMaterials.materials().size())
	_check(is_equal_approx(float(gm.get_shader_parameter("sky_occlusion")), WitzkriegAtmosphere.depth_occlusion_mud)
		and is_equal_approx(float(tm.get_shader_parameter("sky_occlusion")), WitzkriegAtmosphere.depth_occlusion)
		and is_equal_approx(float(tm.get_shader_parameter("sky_curve")), WitzkriegAtmosphere.depth_curve)
		and tm.get_shader_parameter("sky_on") == true,
		"depth occlusion: the mud %.2f, the timber %.2f along curve %.2f, under the trench's sky" % [WitzkriegAtmosphere.depth_occlusion_mud, WitzkriegAtmosphere.depth_occlusion, WitzkriegAtmosphere.depth_curve])
	WitzkriegMaterials.set_param("clearcoat", 0.5)
	_check(is_equal_approx(float(tm.get_shader_parameter("wl_clearcoat")), float(WitzkriegMaterials.TIMBER.wl_clearcoat) * 0.5)
		and is_equal_approx(float(gm.get_shader_parameter("wl_clearcoat")), float(WitzkriegMaterials.MUD.wl_clearcoat) * 0.5),
		"tuning: one control reaches the timber and the mud, each from its own preset")
	WitzkriegMaterials._values.clear()
	WitzkriegMaterials.enabled = false
	wk.enter_region()
	await _frames(3)
	_check(_wall_shader(wk).ends_with("witzkrieg_wet_pbr.gdshader") and (wk.dressing as WitzkriegDressing).counts == counts_on,
		"materials off (F7): the art pass's materials, the same section piece for piece")
	WitzkriegMaterials.enabled = true
	wk.enter_region()
	await _frames(3)

	print("-- refuge")
	var killed := _kill_one(wk)
	await _frames(5)
	_check(killed != null and killed.dead, "one of them killed")
	var alive: int = wk.clowns.filter(func(c: Variant) -> bool: return is_instance_valid(c) and not c.dead).size()
	var hq: Node = wk._exit.find_child("ExitDoor", true, false) if wk._exit else null
	_check(hq != null, "the H.Q. door")
	if hq == null:
		_finish()
		return
	hq.use(wk.player)
	await _frames(3)
	_check(wk.in_refuge and wk.state == wk.State.BASE and wk.base != null and wk.base.refuge, "through the H.Q. door with %d still alive: the refuge" % alive)
	_check(wk.floor_number == WK.REGION_FLOOR and wk.taken.is_empty(), "no upgrades, the floor unchanged")
	_check(wk.refuge_found and String(wk._hud.text).contains("SHELTER"), "the refuge found")
	_check(_usable(wk.base, "Quartermaster") == null and _usable(wk.base, "Start runs") == null, "the roguelite's stations: dressing, no [E]")
	wk.player.health = 20.0
	var cot := _usable(wk.base, "Rest")
	_check(cot != null, "the cot: [E] Rest")
	if cot:
		cot.use(wk.player)
	_check(wk.checkpoint == "refuge" and is_equal_approx(wk.player.health, wk.player.stats.max_health), "rested: the checkpoint here, full health")
	var door := _usable(wk.base, "Back out")
	_check(door != null, "the door: [E] Back out to the front")
	if door:
		door.use(wk.player)
		await _frames(3)
	_check(not wk.in_refuge and wk.maze is FrontMaze and wk.player.global_position.distance_to(wk._exit.global_position) < 3.5,
		"back out by the H.Q. (%.1f m from it)" % wk.player.global_position.distance_to(wk._exit.global_position))
	_check(String(wk._hud.text).contains("Explore"), "objective now: Explore")

	print("-- death")
	wk.player.take_damage(99999.0)
	await get_tree().create_timer(2.6).timeout
	_check(wk.in_refuge and is_instance_valid(wk.player) and not wk.player.dead, "the refuge the checkpoint: waking on the cot")
	wk.checkpoint = "region"
	wk.enter_region(true)
	await _frames(3)
	var world_before: Node = wk._world
	var body := _kill_one(wk)
	await _frames(5)
	wk.player.take_damage(99999.0)
	_check(wk.player.dead, "dead in the region")
	await get_tree().create_timer(2.6).timeout
	var spawn: Vector3 = wk.maze.cell_center(wk.maze.start_cell)
	_check(not wk.player.dead and is_equal_approx(wk.player.health, wk.player.stats.max_health), "back on his feet, full health")
	_check(wk.player.global_position.distance_to(spawn) < 1.5, "at the way in (%.1f m)" % wk.player.global_position.distance_to(spawn))
	_check(wk._world == world_before and is_instance_valid(body) and body.dead, "the same world: the body killed before still lies there")

	print("-- records and save")
	var wk_kills := Records.stat(wk.save, "kills")
	_check(wk_kills >= 2, "the experiment's own lifetime records: %d kills" % wk_kills)
	wk._save()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(WK.TEST_SAVE))
	_check(parsed is Dictionary and int(parsed.get("version", 0)) == WK.SAVE_VERSION and String(parsed.witzkrieg.checkpoint) == "region" and bool(parsed.witzkrieg.refuge_found),
		"its own save: version %d, the checkpoint, the refuge found" % (int(parsed.get("version", 0)) if parsed is Dictionary else -1))
	_check(Records.stat(parsed as Dictionary, "kills") == wk_kills, "its records in its own save")
	wk.queue_free()
	await _frames(3)
	_check(FileAccess.get_file_as_bytes("user://clown_save_test.json") == rog_bytes, "the roguelite's save untouched by the experiment (byte for byte)")
	# reload: a fresh experiment resumes where it left off
	var wk2: Node = Node3D.new()
	wk2.set_script(WK)
	add_child(wk2)
	await _frames(2)
	_check(wk2.refuge_found and wk2.checkpoint == "region" and Records.stat(wk2.save, "kills") == wk_kills, "reloaded: the refuge found, the checkpoint, the records")

	print("-- menus (Andrew, 2 Dec: played from the title screen)")
	_check(wk2.state == wk2.State.MENU, "the experiment opens on its own menu")
	var labels := _labels(wk2)
	_check(labels.any(func(t: String) -> bool: return t.begins_with("Continue")) and "Start over" in labels and "Back to Jest In Pieces" in labels
		and not ("New Game" in labels) and not labels.any(func(t: String) -> bool: return t.contains("Witzkrieg")) and labels.any(func(t: String) -> bool: return t.begins_with("Atmosphere test")),
		"its menu: %s" % ", ".join(labels))
	print("-- the atmosphere test")
	wk2.enter_atmosphere_test()
	await _frames(4)
	_check(wk2.atmosphere_test and wk2.maze is FrontMaze and wk2.clowns.is_empty() and (wk2.director == null or not wk2.director.enabled) and wk2.threats == null,
		"nobody in it: %d men, no director, no threats" % wk2.clowns.size())
	_check(wk2.weather != null and wk2._world_env.environment == wk2._wk_env and String(wk2._hud.text).begins_with("ATMOSPHERE TEST"), "the same weather; %s" % String(wk2._hud.text).get_slice("     ", 0))
	var hq2: Node = wk2._exit.find_child("ExitDoor", true, false)
	if hq2:
		hq2.use(wk2.player)
		await _frames(2)
	_check(not wk2.in_refuge and wk2.state == wk2.State.PLAYING, "its H.Q. door goes nowhere (no shelter to find)")
	_key(KEY_ESCAPE)
	await _after_key(2)
	_check(wk2.state == wk2.State.MENU and not wk2.atmosphere_test, "Esc: back to the menu")
	_key(KEY_ENTER)
	await _after_key(3)
	_check(wk2.state == wk2.State.PLAYING and wk2.maze is FrontMaze, "Enter: into the region")
	_key(KEY_ESCAPE)
	await _after_key(2)
	_check(wk2.state == wk2.State.MENU and not is_instance_valid(wk2._world), "Esc in the region: its menu")
	wk2.new_game()
	_check(wk2.state == wk2.State.CONFIRM, "the roguelite's New Game is the experiment's Start over (a confirm)")
	wk2.start_over(true)
	await _frames(3)
	_check(not wk2.refuge_found and wk2.checkpoint == "region" and Records.stat(wk2.save, "kills") == 0 and wk2.state == wk2.State.PLAYING,
		"Start over: the experiment forgotten, back at the way in")
	_check(FileAccess.get_file_as_bytes("user://clown_save_test.json") == rog_bytes, "the roguelite's save still untouched (byte for byte)")
	wk2.queue_free()
	await _frames(3)
	var rg2: Node = load("res://scenes/game.tscn").instantiate()
	add_child(rg2)
	await _frames(2)
	var rlabels := _labels(rg2)
	_check("Witzkrieg (experiment)" in rlabels and rg2.has_method("play_witzkrieg") and ResourceLoader.exists(rg2.WITZKRIEG_SCENE),
		"the title screen: %s" % ", ".join(rlabels))
	rg2.queue_free()
	await _frames(2)
	var entry: Node = load("res://scenes/witzkrieg_experiment.tscn").instantiate()
	add_child(entry)
	await _frames(4)
	_check(entry.game != null and entry.game.state == entry.game.State.MENU and entry.game.get_script() == WK, "the experiment's scene: its own menu, waiting")
	entry.queue_free()
	await _frames(2)
	_check(is_equal_approx(FpsPlayer.base_fov, 80.0), "leaving the experiment gives the roguelite back its field of view (%.0f)" % FpsPlayer.base_fov)
	# (A19) the authored opening, in development (Stages B-G: built from the real assets)
	var wk3: Node = Node3D.new()
	wk3.set_script(WK)
	add_child(wk3)
	await _frames(2)
	_check("Opening  (development)" in _labels(wk3), "the experiment's menu has the opening (development)")
	wk3.enter_opening()
	for i in 60:
		await get_tree().physics_frame
	var op: WitzkriegOpening = wk3.opening
	var wake: Vector3 = op.wake_transform().origin
	_check(op != null and op.layers.size() == 9 and op.collision_bodies >= 20 and wk3.player.is_on_floor()
		and wk3.player.global_position.distance_to(wake) < 0.3 and wk3.state == wk3.State.PLAYING and not is_instance_valid(wk3.maze),
		"the opening: built from its layout (%d layers, %d collision bodies), the player standing where he wakes, no maze" % [op.layers.size(), op.collision_bodies])
	var props: Array = op.layers.Props.find_children("*", "MeshInstance3D", true, false)
	var names := {}
	for m: MeshInstance3D in props:
		names[String(m.name).get_slice("@", 0)] = true
	_check(not op.layers.Blockout.visible and op.lanterns.size() == 3 and names.has("mug") and names.has("canvas_drape")
		and op.layers.Lights.find_children("*", "OmniLight3D", true, false).size() >= 3,
		"the opening's dressing: the real models in place (%d prop meshes), three lanterns lit, the blockout hidden" % props.size())
	_check(is_instance_valid(op.weather) and op.weather.rain != null and is_instance_valid(op.ambience) and is_instance_valid(op.mist)
		and op.weather.bed == null and op.weather.wood.is_empty() and op.weather.water == null and op.weather.drips.size() > 0,
		"the opening's air: the rain, drips, ground mist and the far war, without a maze; no rain or drip sounds")
	# (4 Dec eve) the walls' trial settled: the Tripo panels, the planks not built
	var tripo_n := op.layers.Structure.get_node_or_null(^"Tripo") as Node3D
	var planks_n := op.layers.Structure.get_node_or_null(^"Planks") as Node3D
	wk3._opening_tools.handle_key(KEY_F7)
	var kept: bool = tripo_n != null and tripo_n.visible and tripo_n.get_child_count() > 0 \
		and (planks_n == null or planks_n.get_child_count() == 0) and WitzkriegOpening.wall_style == "tripo"
	_check(kept and int(op.counts.get("planks", 0)) == 0 and not WitzkriegOpening.build_planks,
		"the walls: the Tripo panels; the plank walls not built (F7 leaves them)")
	# (4 Dec pm) mud clods on the planks; the lanterns lit faintly, F10 puts them out and back
	var lit0: bool = op.lanterns.all(func(o: OmniLight3D) -> bool: return o.visible) and op.lanterns[0].get_meta(&"energy") < 0.5
	wk3._opening_tools.handle_key(KEY_F10)
	var out: bool = op.lanterns.all(func(o: OmniLight3D) -> bool: return not o.visible) and float(op._lantern_m.get_shader_parameter("lit")) == 0.0
	wk3._opening_tools.handle_key(KEY_F10)
	_check(lit0 and out and op.lanterns[0].visible and WitzkriegOpening.lanterns_lit,
		"the lanterns faint, F10 puts them out and lights them again")
	# (4 Dec eve) all four extra puddles kept clear of the walls and props; a glint light per lantern on layer 6
	_check(op._puds.size() == 7 and op.glints.size() == 3 and op.glints[0].light_cull_mask == WitzkriegOpening.GLINT,
		"seven puddles (%d), a lantern glint light each, lighting layer 6 only" % op._puds.size())
	# (Andrew, 5 Dec: ashy, grey taken over) the opening's earth grade: a dark grey turns brown
	# (R > G > B), a light grey cold (B > R), and the region keeps the experiment's grade
	var lo := WitzkriegOpening._earth_grade(Vector3.ONE * 0.2)
	var hi := WitzkriegOpening._earth_grade(Vector3.ONE * 0.7)
	_check(wk3._world_env.environment.adjustment_color_correction == WitzkriegOpening.earth_lut()
		and lo.x > lo.y and lo.y > lo.z and hi.z > hi.x
		and wenv.adjustment_color_correction == FrontAtmosphere.make_grade(),
		"the earth grade: the lows brown (%.3f %.3f %.3f), the lights cold, the region's own grade untouched" % [lo.x, lo.y, lo.z])
	# (Andrew, 5 Dec: a labyrinth at the T) the walls the opening's height by the
	# reference camera, climbing to over 3 m at the T, with lower stretches; the
	# land behind falls back; mist in the trench, no even veil over the junction
	var tall := 0.0
	var dips := 0
	for wall: Array in [OpeningLayout.LEFT, OpeningLayout.RIGHT]:
		for i in wall.size():
			if float(wall[i][1]) > 21.0:
				tall = maxf(tall, float(wall[i][3]))
				if float(wall[i][3]) < 2.7:
					dips += 1
	var behind := op._ground_h(Vector2(14.0, 29.5), op._outline())
	_check(is_equal_approx(float(OpeningLayout.LEFT[0][3]), 1.85) and tall >= 3.3 and dips >= 4
		and behind < 2.6 and op.trench_mist != null and op.get_node_or_null(^"JunctionHaze") == null,
		"the walls climb to %.2f m at the T, with lower stretches; the land behind at %.2f; mist in the trench" % [tall, behind])
	# the puddles' planar reflection: on while a puddle is in view (the reference
	# camera looks straight at them), its camera the player's mirrored in the water
	var tools: OpeningDev = wk3._opening_tools
	tools.set_reference(true)
	await _frames(2)
	var mt: Transform3D = WitzkriegOpening.mirror_transform(tools.ref_cam.global_transform, op.mirror_y)
	var mirrored: bool = op.mirror_cam != null and op.mirror_active and op.mirror_cam.global_transform.is_equal_approx(mt) \
		and is_equal_approx(mt.origin.y, 2.0 * op.mirror_y - tools.ref_cam.global_position.y) and mt.basis.y.y < 0.0
	_check(mirrored, "the puddles' planar reflection: rendering while they are in view, from the camera mirrored in the water")
	await _frames(1)
	var cam_ok: bool = tools.ref_cam.is_current() and tools.ref_cam.global_transform.is_equal_approx(OpeningLayout.camera_transform()) and is_equal_approx(tools.ref_cam.fov, float(OpeningLayout.FOV_V)) and not wk3.player.view.visible
	tools.set_reference(false)
	await _frames(1)
	_check(cam_ok and wk3.player.camera.is_current() and wk3.player.view.visible, "the reference camera: its fixed place and 60 degrees, the view model away; F2 again gives the player back")
	# F9: the benchmark runs in the opening too (short steps here), the mirror among its switches
	var bench := WitzkriegBench.new()
	bench.game = wk3
	bench.warmup = 0.02
	bench.measure = 0.02
	wk3._bench = bench
	wk3.add_child(bench)
	var f9 := InputEventKey.new()
	f9.keycode = KEY_F9
	f9.pressed = true
	wk3._unhandled_input(f9)
	var started: bool = bench.running
	for i in 2000:
		if not bench.running:
			break
		await get_tree().process_frame
	_check(started and not bench.running and bench._results.size() == WitzkriegBench.STEPS.size() and WitzkriegOpening.mirror_on,
		"F9 in the opening: the benchmark runs through its %d steps (the puddle mirror among them) and puts everything back" % WitzkriegBench.STEPS.size())
	bench.visible = false
	f9.shift_pressed = true
	wk3._unhandled_input(f9)
	for i in 1000:
		if not bench.running:
			break
		await get_tree().process_frame
	_check(not bench.running and bench._results.size() == WitzkriegBench.QUICK.size() and WitzkriegOpening.mirror_on,
		"Shift+F9: the quick run (baselines either side of the mirror switch), everything put back")
	bench.visible = false
	# the same place every time: a second build matches the first
	var op2 := WitzkriegOpening.new()
	add_child(op2)
	op2.build()
	var same := true
	for n: String in op.layers:
		var a: Array = (op.layers[n] as Node).find_children("*", "MeshInstance3D", true, false)
		var b: Array = (op2.layers[n] as Node).find_children("*", "MeshInstance3D", true, false)
		same = same and a.size() == b.size()
		for i in mini(a.size(), b.size()):
			same = same and (a[i] as MeshInstance3D).mesh.get_aabb().is_equal_approx((b[i] as MeshInstance3D).mesh.get_aabb()) and (a[i] as MeshInstance3D).position.is_equal_approx((b[i] as MeshInstance3D).position)
	_check(same, "the opening is deterministic: built twice, the same")
	op2.queue_free()
	wk3.queue_free()
	await _frames(2)
	_finish()


func _labels(g: Node) -> Array[String]:
	var out: Array[String] = []
	for b: Button in g.main_menu.buttons:
		if is_instance_valid(b):
			out.append(b.text.strip_edges())
	return out


## After a key: the input is handled on the next idle frame, which can come
## after several physics frames when frames are slow; then n more frames.
func _after_key(n: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await _frames(n)


## The material on the section's intact timber walls.
func _wall_shader(wk: Node) -> String:
	for n in (wk.dressing as Node).get_children():
		if n is MultiMeshInstance3D and String(n.name).begins_with("timber_wall_intact") and n.material_override is ShaderMaterial:
			return (n.material_override as ShaderMaterial).shader.resource_path
	return ""


func _key(k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	Input.parse_input_event(e)


func _finish() -> void:
	print("WITZKRIEG M1: %d failed" % failed)
	get_tree().quit()
