class_name WitzkriegBench
extends CanvasLayer
## Dev (3 Dec 2026, Andrew: "frame rate is pretty bad, like 13 fps"): a
## one-key frame-time benchmark in the Witzkrieg experiment (F9). It holds the
## camera where you stand, turns vsync off, and times the frame with each of
## the expensive features switched off on its own, then everything off, then
## a half render scale. The frame is wall-clock time; the renderer's own GPU
## timer reads 0 on Metal (shown n/a), its CPU timer works. The first run on
## the M2 (3 Dec) was GPU-bound: the half render scale saved most.
##
## The report is shown on screen and written to res://.bench/ (the project
## folder, when run from the editor) and user://, and printed. Nothing it
## changes is kept: every setting is put back after each step and at the end.
##
## (4 Dec) Shift+F9: the quick run, before the fanless Air warms and slows
## (a full run's later steps read slower than its baseline): the baseline,
## the switch in question, the baseline again (the drift shows between the
## two baselines), the switch again. In the opening: the puddle mirror.

var warmup := 1.5          ## seconds after each change (pipelines compile, the fog settles)
var measure := 3.0         ## seconds measured per step
const STEPS := [
	["baseline", []],
	["volumetric fog off", ["volfog"]],
	["ground mist volume off", ["mist"]],
	["SSIL off", ["ssil"]],
	["SSR off", ["ssr"]],
	["SSAO off", ["ssao"]],
	["glow off", ["glow"]],
	["depth haze off", ["depthfog"]],
	["rain and splashes off", ["rain"]],
	["sun shadows off", ["sunshadow"]],
	["sun soft-shadow size 5 (the trial)", ["pcss5"]],
	["sun soft-shadow size 14 (before 3 Dec)", ["pcss"]],
	["other lights' shadows off", ["lightshadow"]],
	["timber/duckboards: art-pass materials", ["artpass"]],
	["timber shaders: no clear coat", ["v_nocc"]],
	["timber shaders: no wet layers", ["v_nowet"]],
	["timber shaders: no wood detail", ["v_nodetail"]],
	["timber/duckboard materials flat", ["milestone"]],
	["mud wetness layers off", ["mudwet"]],
	["every material flat", ["flat"]],
	["section dressing hidden", ["dressing"]],
	["opening: puddle mirror off", ["mirror"]],
	["opening: the other walls (F7)", ["walls"]],
	["all of the above off", ["volfog", "mist", "ssil", "ssr", "ssao", "glow", "depthfog", "rain", "sunshadow", "lightshadow", "flat"]],
	["render scale 0.5", ["scale50"]],
]

## The quick run (Shift+F9): a baseline either side of each switch.
const QUICK := [
	["baseline", []],
	["opening: puddle mirror off", ["mirror"]],
	["baseline again", []],
	["opening: puddle mirror off again", ["mirror"]],
	["baseline, third", []],
]
var steps: Array = STEPS

var game: Node
var running := false
var _label: Label
var _base := {}
var _overrides := {}          # GeometryInstance3D -> its material_override before a flat step
var _flat: StandardMaterial3D
var _results: Array = []
var _report := ""


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bg := PanelContainer.new()
	bg.position = Vector2(24, 64)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.78)
	sb.set_content_margin_all(12)
	bg.add_theme_stylebox_override("panel", sb)
	add_child(bg)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 15)
	_label.add_theme_font_override("font", SystemFont.new())
	(_label.get_theme_font("font") as SystemFont).font_names = PackedStringArray(["Menlo", "Monaco", "DejaVu Sans Mono", "monospace"])
	bg.add_child(_label)
	visible = false


## F9: run it, or close the report.
func toggle(quick := false) -> void:
	if running:
		return
	if visible:
		visible = false
		return
	steps = QUICK if quick else STEPS
	run()


func run() -> void:
	running = true
	visible = true
	var vp := get_viewport()
	var rid := vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var vsync := DisplayServer.window_get_vsync_mode()
	var max_fps := Engine.max_fps
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var player: Node = game.player
	var pmode: int = player.process_mode if is_instance_valid(player) else 0
	if is_instance_valid(player):
		player.process_mode = Node.PROCESS_MODE_DISABLED     # the camera holds still
	_snapshot()
	_results.clear()
	for i in steps.size():
		var step: Array = steps[i]
		_label.text = "BENCHMARK  %d / %d   %s\nstand still: about %d s left" % [i + 1, steps.size(), step[0],
			int((steps.size() - i) * (warmup + measure))]
		_apply(step[1])
		await _wait(warmup)
		_results.append(await _measure(rid, step[0]))
	_apply([])
	_restore_flat()
	_restore_shader()
	if is_instance_valid(player):
		player.process_mode = pmode
	DisplayServer.window_set_vsync_mode(vsync)
	Engine.max_fps = max_fps
	RenderingServer.viewport_set_measure_render_time(rid, false)
	_report = _format()
	_label.text = _report + "\n\nF9: close"
	_write()
	print(_report)
	running = false


func _wait(secs: float) -> void:
	var end := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame


func _measure(rid: RID, name_: String) -> Dictionary:
	var frames := PackedFloat32Array()
	var gpu := PackedFloat32Array()
	var cpu := PackedFloat32Array()
	var script := PackedFloat32Array()
	var t := 0.0
	var draws := 0
	var prims := 0
	var last := Time.get_ticks_usec()
	while t < measure:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var d := (now - last) / 1000000.0          # wall-clock: the frame as you feel it
		last = now
		t += d
		frames.append(d * 1000.0)
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu())
		script.append((Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0)
		draws = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		prims = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	return {name = name_, frame = _median(frames), gpu = _median(gpu), cpu = _median(cpu),
		script = _median(script), draws = draws, prims = prims, n = frames.size()}


static func _median(a: PackedFloat32Array) -> float:
	if a.is_empty():
		return 0.0
	var s := a.duplicate()
	s.sort()
	return s[s.size() / 2]


# --- the switches ----------------------------------------------------------------------
func _env() -> Environment:
	return game._world_env.environment if game._world_env else null


func _lights() -> Array:
	var out: Array = []
	_walk(game._world, func(n: Node) -> void:
		if n is Light3D and n != game._sun:
			out.append(n))
	return out


func _mist() -> Node3D:
	if _opening():
		return game.opening.mist
	var art: Node = game.maze.get_node_or_null("Art") if is_instance_valid(game.maze) else null
	return art.get("mist") if art else null


## The opening, when the bench runs there (its own weather and mist).
func _opening() -> bool:
	return "opening" in game and is_instance_valid(game.opening) and game.opening.is_inside_tree()


func _weather() -> Node:
	if _opening() and is_instance_valid(game.opening.weather):
		return game.opening.weather
	return game.weather


func _snapshot() -> void:
	var env := _env()
	var sun: DirectionalLight3D = game._sun
	var w: Node = _weather()
	_base = {
		volfog = env.volumetric_fog_enabled, ssil = env.ssil_enabled, ssr = env.ssr_enabled,
		ssao = env.ssao_enabled, glow = env.glow_enabled, depthfog = env.fog_enabled,
		sunshadow = sun.shadow_enabled, pcss = sun.light_angular_distance,
		scale = get_viewport().scaling_3d_scale,
		lights = _lights().map(func(l: Light3D) -> bool: return l.shadow_enabled),
		rain = [w.rain.visible, w.splashes.visible] if is_instance_valid(w) and w.rain else [],
		mist = _mist().visible if _mist() else true,
		dressing = game.dressing.visible if is_instance_valid(game.dressing) else true,
		mudwet = _mud_wet(),
	}


func _mud_wet() -> Dictionary:
	var out := {}
	for m: Variant in WitzkriegMaterials.materials():
		if is_instance_valid(m) and WitzkriegMaterials._kinds.get(m) == "mud":
			out[m] = (m as ShaderMaterial).get_shader_parameter("wl_wetness")
	return out


## Back to the snapshot, then the step's switches off.
func _apply(off: Array) -> void:
	var env := _env()
	var sun: DirectionalLight3D = game._sun
	var w: Node = _weather()
	env.volumetric_fog_enabled = _base.volfog and not "volfog" in off
	env.ssil_enabled = _base.ssil and not "ssil" in off
	env.ssr_enabled = _base.ssr and not "ssr" in off
	env.ssao_enabled = _base.ssao and not "ssao" in off
	env.glow_enabled = _base.glow and not "glow" in off
	env.fog_enabled = _base.depthfog and not "depthfog" in off
	sun.shadow_enabled = _base.sunshadow and not "sunshadow" in off
	sun.light_angular_distance = 14.0 if "pcss" in off else (5.0 if "pcss5" in off else _base.pcss)
	get_viewport().scaling_3d_scale = 0.5 if "scale50" in off else _base.scale
	var ls := _lights()
	var near: Light3D = null
	if "nearlight" in off:
		var cam := get_viewport().get_camera_3d()
		for l: Light3D in ls:
			if l.is_visible_in_tree() and (near == null or l.global_position.distance_to(cam.global_position) < near.global_position.distance_to(cam.global_position)):
				near = l
	for i in mini(ls.size(), _base.lights.size()):
		(ls[i] as Light3D).shadow_enabled = _base.lights[i] and not "lightshadow" in off and (near == null or ls[i] == near)
	if is_instance_valid(w) and w.rain and _base.rain.size() == 2:
		w.rain.visible = _base.rain[0] and not "rain" in off
		w.splashes.visible = _base.rain[1] and not "rain" in off
		w.rain.emitting = not "rain" in off
	var mist := _mist()
	if mist:
		mist.visible = _base.mist and not "mist" in off
	if is_instance_valid(game.dressing):
		game.dressing.visible = _base.dressing and not "dressing" in off
	if _opening():
		game.opening.mirror_on = not "mirror" in off
		if not _base.has("walls"):
			_base.walls = WitzkriegOpening.wall_style
		var other: String = "tripo" if _base.walls == "planks" else "planks"
		game.opening.set_wall_style(other if "walls" in off else _base.walls)
	for m: Variant in _base.mudwet:
		if is_instance_valid(m):
			(m as ShaderMaterial).set_shader_parameter("wl_wetness", 0.0 if "mudwet" in off else _base.mudwet[m])
	_restore_flat()
	_restore_shader()
	for k: String in off:
		if k.begins_with("v_"):
			_variant(k)
	if "flat" in off or "milestone" in off:
		_make_flat("flat" in off)
	elif "artpass" in off:
		_make_artpass()


## The materials the section had before the milestone (what F7 shows), on the
## same instances, so the two can be timed at the same spot.
func _make_artpass() -> void:
	var swap := {}
	for model: String in ["timber_wall", "timber_wall_intact"]:
		var m: Variant = WitzkriegMaterials._mats.get("timber:" + model)
		if m and WitzkriegKit.model(model).material:
			swap[m] = WitzkriegKit.model(model).material
	var duck: Variant = WitzkriegMaterials._mats.get("duck")
	if duck and is_instance_valid(game.dressing):
		WitzkriegMaterials.enabled = false
		swap[duck] = game.dressing._plank_mat()
		WitzkriegMaterials.enabled = true
		game.dressing._mm.erase("_plank_mat")
	_walk(game._world, func(n: Node) -> void:
		if n is GeometryInstance3D and swap.has((n as GeometryInstance3D).material_override):
			_overrides[n] = (n as GeometryInstance3D).material_override
			(n as GeometryInstance3D).material_override = swap[(n as GeometryInstance3D).material_override])


func _make_flat(everything: bool) -> void:
	if _flat == null:
		_flat = StandardMaterial3D.new()
		_flat.albedo_color = Color(0.45, 0.44, 0.42)
		_flat.roughness = 0.9
	var ms := WitzkriegMaterials.materials()
	_walk(game._world, func(n: Node) -> void:
		if not (n is GeometryInstance3D) or n is GPUParticles3D or n is CPUParticles3D:
			return
		var g := n as GeometryInstance3D
		var mo := g.material_override
		if everything:
			if mo is ShaderMaterial and (mo as ShaderMaterial).shader and String((mo as ShaderMaterial).shader.resource_path).find("blood") >= 0:
				return
		elif not (mo in ms and WitzkriegMaterials._kinds.get(mo) != "mud"):
			return
		_overrides[g] = mo
		g.material_override = _flat)


## The milestone's timber shader with one part taken out (its code edited), on
## the same materials, to see what each part costs. Never kept.
const VARIANTS := {
	v_nocc = [["CLEARCOAT = cc;", ""], ["CLEARCOAT_ROUGHNESS = ccr;", ""]],
	v_nowet = [["wet_layers(wpos, normalize(wnrm), max(wpos.y - g0, 0.0), open_sky, cavity, seed, TIME, alb, rough, flat_k, cc, ccr);",
		"flat_k = 0.0; cc = 0.0; ccr = 0.5;"]],
	v_nodetail = [["wood_detail(mpos, mnrm, mscale, dist, dk, tilt, rd, cavity, dao, fade);",
		"dk = 1.0; tilt = vec3(0.0); rd = 0.0; cavity = 0.5; dao = 1.0; fade = 0.0;"]],
}
var _shaders := {}            # variant key -> Shader
var _swapped := {}            # ShaderMaterial -> its own Shader


func _variant(key: String) -> void:
	for m: Variant in WitzkriegMaterials.materials():
		if not is_instance_valid(m) or WitzkriegMaterials._kinds.get(m) == "mud":
			continue
		var sm := m as ShaderMaterial
		var src: Shader = sm.shader
		if not _shaders.has(key):
			var code := src.code
			for r: Array in VARIANTS[key]:
				if code.find(r[0]) < 0:
					push_warning("bench: %s did not find %s" % [key, r[0]])
				code = code.replace(r[0], r[1])
			var sh := Shader.new()
			sh.code = code
			_shaders[key] = sh
		_swap_shader(sm, _shaders[key])
		_swapped[sm] = src


func _swap_shader(sm: ShaderMaterial, to: Shader) -> void:
	var params := {}
	for u: Dictionary in sm.shader.get_shader_uniform_list():
		params[u.name] = sm.get_shader_parameter(u.name)
	sm.shader = to
	for n: String in params:
		sm.set_shader_parameter(n, params[n])


func _restore_shader() -> void:
	for sm: Variant in _swapped:
		if is_instance_valid(sm):
			_swap_shader(sm, _swapped[sm])
	_swapped.clear()


func _restore_flat() -> void:
	for g: Variant in _overrides:
		if is_instance_valid(g):
			(g as GeometryInstance3D).material_override = _overrides[g]
	_overrides.clear()


func _walk(n: Node, f: Callable) -> void:
	if n == null:
		return
	f.call(n)
	for c in n.get_children():
		_walk(c, f)


# --- the report ------------------------------------------------------------------------
func _format() -> String:
	var vp := get_viewport()
	var win := DisplayServer.window_get_size()
	var lines := PackedStringArray()
	lines.append("WITZKRIEG BENCHMARK  %s" % Time.get_datetime_string_from_system(false, true))
	lines.append("%s | %s | window %dx%d | 3D scale %.2f (%s) | Godot %s" % [OS.get_processor_name(),
		RenderingServer.get_video_adapter_name(), win.x, win.y, _base.scale,
		["bilinear", "FSR 1", "FSR 2", "MetalFX spatial", "MetalFX temporal"][clampi(vp.scaling_3d_mode, 0, 4)],
		Engine.get_version_info().string])
	var p: Variant = game.player
	if is_instance_valid(p):
		lines.append("camera at %s, %s" % [str((p as Node3D).global_position.snapped(Vector3.ONE * 0.1)),
			"atmosphere test" if game.get("atmosphere_test") else "the experiment"])
	lines.append("medians over %.0f s each, vsync off; 'saves' is the frame time against the baseline (ms)" % measure)
	lines.append("")
	lines.append("%-38s %7s %6s %7s %8s %8s %7s" % ["step", "frame", "fps", "saves", "GPU ms", "CPU ms", "draws"])
	var f0: float = _results[0].frame if not _results.is_empty() else 0.0
	for r: Dictionary in _results:
		lines.append("%-38s %7.1f %6.0f %7s %8s %8.1f %7d" % [r.name, r.frame, 1000.0 / maxf(r.frame, 0.01),
			"" if r == _results[0] else "%+.1f" % (f0 - r.frame), "n/a" if r.gpu <= 0.0 else "%.1f" % r.gpu, r.cpu, r.draws])
	return "\n".join(lines)


func _write() -> void:
	var stamp := Time.get_datetime_string_from_system(false, false).replace(":", "-").replace("T", "_")
	for dir: String in ["res://.bench", "user://bench"]:
		var abs := ProjectSettings.globalize_path(dir)
		DirAccess.make_dir_recursive_absolute(abs)
		var f := FileAccess.open(abs.path_join("witzkrieg_%s.txt" % stamp), FileAccess.WRITE)
		if f:
			f.store_string(_report + "\n")
			f.close()
			print("BENCH written: ", abs.path_join("witzkrieg_%s.txt" % stamp))
