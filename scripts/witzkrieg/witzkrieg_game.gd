extends "res://scripts/game/game.gd"
## Witzkrieg Milestone 1: the RPG exploration experiment (docs/witzkrieg/
## MILESTONE_1_PLAN.md, approved 2 Dec 2026). The roguelite's game, with its
## roguelite decisions replaced and nothing else:
##   - one region: the Drowned Front at a fixed seed (REGION_SEED), always the
##     same place, under a "contested" intensity (INTENSITY: the armies not
##     manning the lines, no MG nests or artillery, the director's quiet
##     events only, half the men)
##   - an exploration objective, no kills required: "find shelter beyond
##     their lines"; the enemy's H.Q. door opens onto the refuge
##   - the refuge: the base (Base.refuge): the cot is the checkpoint, the
##     steel door goes back out; the roguelite's stations are dressing
##   - death: back to the checkpoint with full health; the region is left as
##     it is (not rebuilt); no tickets, no death screen, no run history
##   - its own save (SAVE / TEST_SAVE), versioned, never the roguelite's: the
##     checkpoint, whether the refuge has been found, and (A12, Andrew) the
##     RPG's own lifetime records (Records, the same stats as the chalkboard)
## Played from the title screen ("Witzkrieg (experiment)", which loads
## scenes/witzkrieg_experiment.tscn). The roguelite (game.tscn) does not use
## this script.

const SAVE := "user://witzkrieg_experiment.json"
const TEST_SAVE := "user://witzkrieg_experiment_test.json"
const SAVE_VERSION := 1
## The region's layout seed: the same Front every time (a constant, not the
## run's dice, so nothing else can shift it). (2 Dec, the atmosphere pass)
## 191606 rolled the Front's NIGHT light and BARRAGE lean, which is why the
## first build looked like a moonlit crossing; 191616 is a DAY, BASE Front
## (no lanterns, flares or barrage dressing), and the light is Witzkrieg's own
## anyway (WitzkriegAtmosphere).
const REGION_SEED := 191616
## The region's floor: the Front comes on every third floor; 3 is the
## first, so enemy health and numbers are a first crossing's.
const REGION_FLOOR := 3
## The contested profile (Milestone 1, decision A): quiet events only, no
## Eisenkasper opening wave (an Eisenkasper on patrol is still a quiet event).
const INTENSITY := {
	war = false,
	threats = false,
	director = true,
	event_scale = {reinforce = 0.0, parapet = 0.0, mg_sector = 0.0, shellfire = 0.0, smoke = 0.5},
	eisen_opening = 0,
	population = 0.5,
}
const OBJECTIVE_FIND := "Find shelter beyond their lines"
const OBJECTIVE_EXPLORE := "Explore"

## The atmosphere test (Andrew, 2 Dec: "prove that the environment alone is
## compelling"): the same trenches in the same weather, nobody in them, no
## director, no shelter to find; walk round and look.
const TEST_INTENSITY := {war = false, threats = false, director = false, eisen_opening = 0, population = 0.0}

## Where you come back to: "region" (the way in) or "refuge" (the cot).
var checkpoint := "region"
var refuge_found := false
var in_refuge := false
var respawns := 0
## In the atmosphere test (not the experiment proper).
var atmosphere_test := false
## (A19) In the authored opening (development, Stages B-C: the blockout).
var opening_dev := false
var opening: WitzkriegOpening
var _opening_tools: OpeningDev
## Witzkrieg's own weather on the region's floor (WitzkriegAtmosphere).
var weather: WitzkriegAtmosphere
var _wk_env: Environment
var _tuning: WitzkriegTuning
## (3 Dec) F9: the frame-time benchmark (WitzkriegBench).
var _bench: WitzkriegBench
## (the art pass) The benchmark section's cells (WitzkriegDressing) and its dressing.
var section := {}
var dressing: WitzkriegDressing
var _t_diag := 0.0
var _respawning := false


# --- saving: its own file, versioned --------------------------------------------------
func _wk_path() -> String:
	return TEST_SAVE if Engine.has_meta(&"test_save") else SAVE


func _load() -> void:
	save = NEW_SAVE.duplicate(true)
	save["version"] = SAVE_VERSION
	save["witzkrieg"] = {checkpoint = "region", refuge_found = false}
	var path := _wk_path()
	if FileAccess.file_exists(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary and int((parsed as Dictionary).get("version", 0)) == SAVE_VERSION:
			for k: String in parsed:
				save[k] = parsed[k]
	for k: String in NEW_SAVE:
		var want: Variant = NEW_SAVE[k]
		if not save.has(k) or (want is Dictionary and not (save[k] is Dictionary)) or (want is Array and not (save[k] is Array)):
			save[k] = want.duplicate(true) if (want is Dictionary or want is Array) else want
	var wk: Dictionary = save.get("witzkrieg", {})
	checkpoint = String(wk.get("checkpoint", "region"))
	refuge_found = bool(wk.get("refuge_found", false))


func _save() -> void:
	save["version"] = SAVE_VERSION
	save["witzkrieg"] = {checkpoint = checkpoint, refuge_found = refuge_found}
	var f := FileAccess.open(_wk_path(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(save))


# --- the flow ----------------------------------------------------------------------
## Begin (or resume) the experiment: at the refuge if that is the checkpoint,
## otherwise at the region's way in. No run bookkeeping.
func start_run() -> void:
	kills = 0
	run_tickets = 0
	taken.clear()
	_clear_floor()
	_make_player()
	events.player = player
	events.new_run()
	if checkpoint == "refuge" and refuge_found:
		go_base()
	else:
		enter_region()


## Build the region (the same place every time) and put the player at its
## way in, or at the H.Q. door when coming back out of the refuge.
func enter_region(from_refuge := false) -> void:
	in_refuge = false
	atmosphere_test = false
	opening_dev = false
	trench_every = REGION_FLOOR
	survival_trenches = true
	intensity = INTENSITY.duplicate(true)
	region_seed = REGION_SEED
	floor_number = REGION_FLOOR - 1
	if not is_instance_valid(player):
		_make_player()
	next_floor()
	if from_refuge and is_instance_valid(_exit):
		var t := _exit.global_transform
		player.global_position = t.origin + t.basis.z * 1.6 + Vector3.UP * 0.1
		player.global_position.y = maze.floor_height(player.global_position) + 0.1
		player.rotation.y = atan2(t.basis.z.x, t.basis.z.z)
	_flash("THE DROWNED FRONT")
	_refresh_hud()


## The atmosphere test: the region's trenches and weather, empty.
func enter_atmosphere_test() -> void:
	in_refuge = false
	opening_dev = false
	trench_every = REGION_FLOOR
	survival_trenches = true
	intensity = TEST_INTENSITY.duplicate(true)
	region_seed = REGION_SEED
	floor_number = REGION_FLOOR - 1
	kills = 0
	_clear_floor()
	_make_player()
	events.player = player
	atmosphere_test = true
	next_floor()
	_flash("ATMOSPHERE TEST")
	_refresh_hud()


## (A19) The authored opening, in development: the trench of the approved
## reference (WitzkriegOpening), with its comparison tools (OpeningDev). Stage C
## is the architectural blockout. Nobody here; the experiment's new game is
## unchanged until its Stage I.
func enter_opening() -> void:
	Engine.time_scale = 1.0
	in_refuge = false
	atmosphere_test = false
	kills = 0
	_clear_floor()
	_make_player()
	events.player = player
	_world = Node3D.new()
	_world.add_to_group(&"world_root")
	_world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_world)
	WitzkriegMaterials.reset()                    # this level's materials, registered afresh
	opening = WitzkriegOpening.new()
	opening.name = "Opening"
	_world.add_child(opening)
	opening.build()
	# (Stage F) the experiment's air, its haze held back further: the reference
	# is crisp to ~8-10 m, softened to the bend, the ridge pale in the distance
	var env := WitzkriegAtmosphere.make_environment()
	env.fog_depth_begin = 7.0
	env.fog_depth_end = 55.0
	# the reference's sky: heavier cloud, with the bright break low behind the
	# ruin (the ruin lies ahead, a little right). Overall no darker (A19).
	var sky_mat := env.sky.sky_material as ShaderMaterial
	sky_mat.set_shader_parameter("glow_dir", Vector3(0.24, 0.16, -0.96).normalized())
	sky_mat.set_shader_parameter("glow", 0.2)
	sky_mat.set_shader_parameter("cloud_dark", Color(0.13, 0.14, 0.15))
	_world_env.environment = env
	_world_env.camera_attributes = WitzkriegAtmosphere.make_camera_attributes()
	WitzkriegAtmosphere.setup_sun(_sun)
	GraphicsSettings.apply(get_viewport(), _world_env.environment, _world)
	player.global_transform = opening.wake_transform()
	opening.atmosphere(player)
	player.velocity = Vector3.ZERO
	if player.lamp:
		player.lamp.visible = false
	_rpg_presentation()
	_opening_tools = OpeningDev.new()
	_opening_tools.opening = opening
	_opening_tools.player = player
	opening.add_child(_opening_tools)
	opening_dev = true
	_set_state(State.PLAYING)
	_flash("THE OPENING  (in development)")
	_refresh_hud()


## (the art pass) The section's walls are chosen before the carve, and the
## level's own linings, parapets, duckboards and props stay out of it.
func _configure_maze() -> void:
	section = {}
	if not (maze is FrontMaze):
		return
	var m := maze as TrenchMaze
	m.wall_override = func(mz: TrenchMaze) -> void:
		section = WitzkriegDressing.benchmark_cells(mz)
		WitzkriegDressing.override_walls(mz, section, REGION_SEED)
	m.art_skip = func(c: Vector2i) -> bool: return section.has(c)


## Witzkrieg's own look on the region's floor (overcast day, mist, rain), not
## the Drowned Front's; the refuge keeps the base's.
func _apply_floor_look(outdoor: bool) -> void:
	if not (outdoor and maze is FrontMaze) or _world_env == null:
		super._apply_floor_look(outdoor)
		return
	if _wk_env == null:
		_wk_env = WitzkriegAtmosphere.make_environment()
	_world_env.environment = _wk_env
	_world_env.camera_attributes = WitzkriegAtmosphere.make_camera_attributes()
	WitzkriegAtmosphere.setup_sun(_sun)
	var art := maze.get_node_or_null("Art") as TrenchArt
	# (the material milestone) this level's materials, registered afresh
	WitzkriegMaterials.reset()
	if art:
		weather = WitzkriegAtmosphere.new()
		weather.name = "Weather"
		_world.add_child(weather)
		weather.setup(maze as TrenchMaze, art, player)
		if not section.is_empty():
			dressing = WitzkriegDressing.new()
			dressing.name = "Dressing"
			_world.add_child(dressing)
			dressing.build(maze as TrenchMaze, art, section, 1.0)
	if is_instance_valid(player) and player.lamp:
		player.lamp.visible = false          # daylight: the oil lamp is there on F
	_rpg_presentation()


## (the art pass) The RPG's player: the Tripo revolver in the knitted-glove
## arms rather than the blocky placeholder pistol; none of the roguelite's
## HUD (the Curse, the grenade count; the health bar only where there is
## danger).
func _rpg_presentation() -> void:
	if not is_instance_valid(player):
		return
	for i in FpsPlayer.WEAPONS.size():
		if String(FpsPlayer.WEAPONS[i].name) == "Revolver":
			player.select_weapon(i)
			break
	if player.curse:
		player.curse.enabled = false
		player.curse._refresh()
	if player.get("_g_hud"):
		player._g_hud.visible = false
	if _health_bar:
		_health_bar.visible = not atmosphere_test


## The development readout in the atmosphere test: frame rate and draw calls.
func _process(delta: float) -> void:
	super._process(delta)
	# the roguelite's HUD stays hidden (the player rebuilds parts of it)
	if is_instance_valid(player) and state == State.PLAYING:
		if player.curse and player.curse.enabled:
			player.curse.enabled = false          # no Curse in the RPG: its HUD goes with it
			player.curse._refresh()
		if player.get("_g_hud") and player._g_hud.visible:
			player._g_hud.visible = false
		if _health_bar and atmosphere_test and _health_bar.visible:
			_health_bar.visible = false
	if not atmosphere_test or _hud == null:
		return
	_t_diag -= delta
	if _t_diag > 0.0:
		return
	_t_diag = 0.5
	_hud.text = "ATMOSPHERE TEST     Esc: menu     F: oil lamp     F7: %s materials     F8: tuning     F9: benchmark          %d fps   %d draws   %.1fk tris" % [
		"new" if WitzkriegMaterials.enabled else "art pass", Engine.get_frames_per_second(),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0]


## The H.Q. door (the roguelite offers upgrades here): into the refuge.
func _offer_upgrades() -> void:
	if state != State.PLAYING:
		return
	if atmosphere_test:
		_flash("THE ATMOSPHERE TEST - NO SHELTER HERE")
		return
	go_base()


## The refuge (the roguelite's base, built as a refuge). The player keeps
## going: a fresh body, as on every arrival at the base.
func go_base() -> void:
	Engine.time_scale = 1.0
	_clear_floor()
	_apply_floor_look(false)
	_make_player()
	_world = Node3D.new()
	_world.add_to_group(&"world_root")
	_world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_world)
	base = Base.new()
	base.game = self
	base.refuge = true
	base.refuge_door = func(_p: Node) -> void: enter_region(true)
	base.refuge_rest = _rest
	_world.add_child(base)
	base.build()
	base.player = player
	player.global_transform = base.global_transform * base.entry
	player.velocity = Vector3.ZERO
	in_refuge = true
	var first := not refuge_found
	refuge_found = true
	_save()
	base.refresh()
	_set_state(State.BASE)
	if first:
		event_banner("SHELTER\nA dry room under the earth.\nRest on the cot to make it yours.")


## The cot: the checkpoint is here now, and you are rested.
func _rest(_p: Node) -> void:
	checkpoint = "refuge"
	if is_instance_valid(player):
		player.health = player.stats.max_health
		player.health_changed.emit(player.health, player.stats.max_health)
	_save()
	_flash("RESTED - YOU WILL WAKE HERE")
	_refresh_hud()


## Dead: back to the checkpoint. In the region the world is left as it is
## (the dead stay dead, the living where they are); the refuge checkpoint
## means waking on the cot. No tickets, no death screen, no run history.
func _on_player_died() -> void:
	if _respawning:
		return
	_respawning = true
	respawns += 1
	_save()
	await _fade(1.0, 1.0)
	_respawning = false
	if not is_inside_tree():
		return
	if checkpoint == "refuge" and refuge_found and not atmosphere_test:
		go_base()
	else:
		_revive_at_region_start()
	_fade(0.0, 0.8)


## The short fade to black on dying, and back.
var _black: ColorRect
func _fade(to: float, secs: float) -> void:
	if _black == null:
		var layer := CanvasLayer.new()
		layer.layer = 90
		layer.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(layer)
		_black = ColorRect.new()
		_black.color = Color.BLACK
		_black.modulate.a = 0.0
		_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_black.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.add_child(_black)
	var tw := create_tween()
	tw.tween_property(_black, "modulate:a", to, secs)
	await tw.finished


func _revive_at_region_start() -> void:
	if not is_instance_valid(player) or maze == null:
		return
	player.dead = false
	player.health = player.stats.max_health
	player.camera.position.y = FpsPlayer.STAND_EYE
	player.camera.rotation.z = 0.0
	player.velocity = Vector3.ZERO
	var spawn := maze.cell_center(maze.start_cell)
	player.global_position = spawn + Vector3.UP * 0.1
	if maze.route.size() > 2:
		var ahead := maze.cell_center(maze.route[2])
		player.rotation.y = atan2(spawn.x - ahead.x, spawn.z - ahead.z)
	player.health_changed.emit(player.health, player.stats.max_health)
	_flash("YOU COME ROUND")
	_refresh_hud()


# --- its own title menu ------------------------------------------------------------
## (Andrew, 2 Dec: played from the title screen, no terminal) The experiment's
## menu: never the roguelite's, whose New Game would wipe the roguelite's save.
## Esc reaches it from the refuge (as from the base) and from the region.
const MAIN_SCENE := "res://scenes/game.tscn"


func _show_menu() -> void:
	Engine.time_scale = 1.0
	_clear_floor()
	if is_instance_valid(player):
		player.queue_free()
	in_refuge = false
	_set_state(State.MENU)
	var where := "the shelter" if checkpoint == "refuge" and refuge_found else "the way in"
	atmosphere_test = false
	opening_dev = false
	main_menu.open([["Continue  (from %s)" % where, start_run], ["Atmosphere test  (no enemies)", enter_atmosphere_test], ["Opening  (development)", enter_opening], ["Start over", start_over], ["Graphics", _show_graphics],
		["Back to Jest In Pieces", back_to_roguelite], ["Quit", get_tree().quit]],
		"WITZKRIEG  -  an experiment   ·   %s   ·   %d kills (all time)" % ["shelter found" if refuge_found else "find shelter beyond their lines", Records.stat(save, "kills")],
		"WASD move   ·   Shift sprint   ·   Mouse aim   ·   Click fire   ·   R reload   ·   E use   ·   F light   ·   G god mode   ·   Esc this menu")


## Forget the experiment (its checkpoint, the refuge, its records) and begin
## again at the way in. Only the experiment's own save.
func start_over(confirmed := false) -> void:
	if not confirmed:
		_set_state(State.CONFIRM)
		_title("START OVER", 48)
		_title("This forgets the experiment: the shelter, the checkpoint and its records.", 22)
		_title("Jest In Pieces' own save is not touched.", 22)
		_button("Yes, start over", start_over.bind(true))
		_button("No  [Esc]", _show_menu)
		return
	var path := _wk_path()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_load()
	_save()
	start_run()


func back_to_roguelite() -> void:
	_save()
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_SCENE)


## The roguelite's "New Game" is never reachable here.
func new_game(_confirmed := false) -> void:
	start_over()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if state == State.MENU and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			start_run()
			get_viewport().set_input_as_handled()
			return
		if _bench and _bench.running:
			get_viewport().set_input_as_handled()       # hold still until it is done
			return
		if state == State.PLAYING and event.keycode == KEY_F9 and _wk_env != null and not in_refuge:
			if _bench == null:
				_bench = WitzkriegBench.new()
				_bench.game = self
				add_child(_bench)
			_bench.toggle()
			get_viewport().set_input_as_handled()
			return
		if state == State.PLAYING and event.keycode == KEY_ESCAPE:
			if _tuning and _tuning.visible:
				_tuning.toggle()
			_save()
			_show_menu()
			get_viewport().set_input_as_handled()
			return
		# (A19) the opening's comparison tools
		if state == State.PLAYING and opening_dev and is_instance_valid(_opening_tools) and _opening_tools.handle_key(event.keycode):
			get_viewport().set_input_as_handled()
			return
		# (the material milestone) in the atmosphere test: F7 the old or the new
		# materials (the area is rebuilt), F8 the material tuning panel
		if state == State.PLAYING and atmosphere_test and event.keycode == KEY_F7:
			WitzkriegMaterials.enabled = not WitzkriegMaterials.enabled
			enter_atmosphere_test()
			_flash("NEW MATERIALS" if WitzkriegMaterials.enabled else "ART PASS MATERIALS")
			get_viewport().set_input_as_handled()
			return
		if state == State.PLAYING and (atmosphere_test or opening_dev) and event.keycode == KEY_F8:
			if _tuning == null:
				_tuning = WitzkriegTuning.new()
				add_child(_tuning)
			_tuning.toggle()
			get_viewport().set_input_as_handled()
			return
	super._unhandled_input(event)


## Leaving the experiment keeps its records (kills since the last save), and
## gives the roguelite back its own field of view.
func _exit_tree() -> void:
	_save()
	FpsPlayer.base_fov = ROGUELITE_FOV


## (3 Dec 2026, A19) The experiment's field of view (WitzkriegAtmosphere.fov);
## the roguelite's own comes back on leaving.
const ROGUELITE_FOV := 80.0


func _enter_tree() -> void:
	FpsPlayer.base_fov = WitzkriegAtmosphere.fov


func _refresh_hud() -> void:
	super._refresh_hud()
	if not is_instance_valid(player) or _hud == null:
		return
	var w: Dictionary = FpsPlayer.WEAPONS[player.weapon]
	var goal := OBJECTIVE_EXPLORE if refuge_found else OBJECTIVE_FIND
	if atmosphere_test:
		_hud.text = "ATMOSPHERE TEST - nobody here     Esc: menu     F: oil lamp"
		return
	if opening_dev:
		_hud.text = "THE OPENING (development)     Esc: menu     F8: tuning     F9: benchmark"
		return
	if in_refuge:
		_hud.text = "SHELTER     [E] use     Kills (all time): %d%s" % [Records.stat(save, "kills"), "     GOD MODE" if FpsPlayer.god_mode else ""]
	else:
		_hud.text = "%s     Kills: %d     %s %d/%d%s" % [goal, kills, w.get("label", w.name), player.ammo[player.weapon], player.mag_of(player.weapon),
			"     GOD MODE" if FpsPlayer.god_mode else ""]
