class_name WitzkriegMaterials
extends RefCounted
## Witzkrieg's rain-drenched materials (the material milestone, 2 Dec 2026):
## one shared material per kind of surface, the shared detail textures, and
## the tuning that reaches all of them at once.
##
##   timber(model)   a supplied (Tripo) timber model on witzkrieg_wet_timber:
##                   its own maps, the wood detail, the layered wetness
##   duckboard()     slats and runners on the same shader, the wood scan as
##                   their base (their old texture was a grainless 512 px image)
##   ground(mat)     the layered wetness added to the trench's terrain
##                   (mud_terrain: walls, earth, floor), its old wetness off
##
## `enabled` is the switch: on, these materials; off, the level exactly as
## it was (the art pass's materials; F7 in the atmosphere test). On by
## default since Andrew approved the look (3 Dec 2026, decision A17).
##
## The tuning (`set_param`) changes a parameter on every material that has
## it, live: see TUNING for what each does. Defaults are tuned against the
## approved reference image.

static var enabled := true

const WOOD := "res://art/trench/pbr/rough_wood/rough_wood_%s_2k.png"

## The dev controls: name -> [label, min, max, the uniform, which kinds,
## mode]. Kinds: "timber", "duck", "mud" (or "all"). Mode "x": a multiplier
## on each kind's own preset (1 = as tuned; the kinds keep their differences);
## "abs": the value itself.
const TUNING := {
	"wetness": ["Environmental wetness (x)", 0.0, 1.5, "wl_wetness", "all", "x"],
	"timber_saturation": ["Timber saturation", 0.0, 1.0, "wl_absorb", "timber,duck", "abs"],
	"mud_saturation": ["Mud saturation", 0.0, 1.0, "wl_absorb", "mud", "abs"],
	"coverage": ["Surface water coverage (x)", 0.0, 2.5, "wl_coverage", "all", "x"],
	"wet_rough": ["Wet roughness (x)", 0.1, 3.0, "wl_wet_rough", "all", "x"],
	"clearcoat": ["Clearcoat / film intensity (x)", 0.0, 2.5, "wl_clearcoat", "all", "x"],
	"film_rough": ["Film roughness (x)", 0.1, 4.0, "wl_film_rough", "all", "x"],
	"runoff": ["Runoff streaks (x)", 0.0, 2.0, "wl_runoff", "all", "x"],
	"pooling": ["Pooling: edges, tops, cracks (x)", 0.0, 2.0, "wl_pooling", "all", "x"],
	"detail_scale": ["Detail texture scale (x)", 0.25, 3.0, "wd_tile", "timber,duck", "x"],
	"detail_normal": ["Detail normal strength (x)", 0.0, 3.0, "wd_normal_strength", "timber,duck", "x"],
	"detail_albedo": ["Detail albedo strength (x)", 0.0, 1.5, "wd_albedo_strength", "timber,duck", "x"],
}

## Per kind: how the water takes each surface.
const TIMBER := {
	wl_wetness = 1.0, wl_absorb = 0.85, wl_absorb_dark = 0.5, wl_absorb_sat = 0.25, wl_coverage = 0.4,
	wl_clearcoat = 0.4, wl_film_rough = 0.22, wl_wet_rough = 0.4, wl_pooling = 0.55, wl_runoff = 0.7,
	wl_sheltered = 0.65, wl_dry_patches = 0.3, wl_ground_band = 0.9,
	wd_tile = 1.0, wd_albedo_strength = 0.8, wd_normal_strength = 1.2, wd_rough_strength = 0.6, wd_ao_strength = 0.5,
}
const DUCK := {
	wl_wetness = 1.0, wl_absorb = 0.9, wl_absorb_dark = 0.45, wl_absorb_sat = 0.25, wl_coverage = 0.6,
	wl_clearcoat = 0.85, wl_film_rough = 0.1, wl_wet_rough = 0.28, wl_pooling = 0.9, wl_runoff = 0.0,
	wl_sheltered = 0.5, wl_dry_patches = 0.0, wl_ground_band = 0.6,
	wd_tile = 0.43, wd_albedo_strength = 0.45, wd_normal_strength = 0.8, wd_rough_strength = 0.4, wd_ao_strength = 0.3,
}
const MUD := {
	wl_wetness = 1.0, wl_absorb = 0.8, wl_absorb_dark = 0.62, wl_absorb_sat = 0.15, wl_coverage = 0.35,
	wl_clearcoat = 0.7, wl_film_rough = 0.12, wl_wet_rough = 0.3, wl_pooling = 0.75, wl_runoff = 0.75,
	wl_sheltered = 0.5, wl_dry_patches = 0.35, wl_ground_band = 1.0,
}

static var _mats := {}            # key -> ShaderMaterial (timber:<model>, duck)
static var _kinds := {}           # ShaderMaterial -> "timber" | "duck" | "mud"
static var _values := {}          # tuning name -> value (once changed)


## The scan, shared by every material here (and by the level's own timber).
static func wood(map: String) -> Texture2D:
	return load(WOOD % map)


static func timber(model: String) -> ShaderMaterial:
	var key := "timber:" + model
	if _mats.has(key):
		return _mats[key]
	var info := WitzkriegKit.model(model)
	var src: BaseMaterial3D = null
	var ps := load(WitzkriegKit.ENV % model) as PackedScene
	if ps:
		var root := ps.instantiate()
		var mis := root.find_children("*", "MeshInstance3D", true, false)
		if root is MeshInstance3D:
			mis.push_front(root)
		if not mis.is_empty():
			src = (mis.front() as MeshInstance3D).get_active_material(0) as BaseMaterial3D
		root.free()
	var m := _shader_material()
	if src:
		m.set_shader_parameter("albedo_tex", src.albedo_texture)
		m.set_shader_parameter("mr_tex", src.roughness_texture if src.roughness_texture else src.metallic_texture)
		m.set_shader_parameter("normal_tex", src.normal_texture)
	m.set_shader_parameter("wd_mesh_size", info.aabb.size if info.mesh else Vector3.ONE)
	var spec: Dictionary = WitzkriegDressing.WALL_MODELS.get(model, {})
	if not spec.is_empty():
		var posts := PackedVector2Array()
		for p: Array in spec.posts:
			posts.append(Vector2(p[0], p[1]))
		# the fifth post, at the end (the next copy's first)
		posts.append(Vector2(float(spec.period) + float(spec.posts[0][0]), 0.5))
		m.set_shader_parameter("wd_posts", posts)
		m.set_shader_parameter("wd_post_count", posts.size())
	_preset(m, TIMBER)
	_register(key, m, "timber")
	return m


## The timber regraded for one scene, its own copy (the opening: the
## reference's grey, silvered boards, not the panel's red-brown).
static func timber_graded(model: String, tag: String, params: Dictionary) -> ShaderMaterial:
	var key := "timber:%s:%s" % [model, tag]
	if _mats.has(key):
		return _mats[key]
	var m := timber(model).duplicate() as ShaderMaterial
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	_register(key, m, "timber")
	return m


static func duckboard(mesh_size: Vector3) -> ShaderMaterial:
	var key := "duck"
	if _mats.has(key):
		return _mats[key]
	var m := _shader_material()
	m.set_shader_parameter("base_planar", true)
	m.set_shader_parameter("base_tile", 1.3)
	m.set_shader_parameter("base_rough", 0.82)
	m.set_shader_parameter("tint", Color(0.62, 0.52, 0.42))
	m.set_shader_parameter("normal_strength", 1.0)
	m.set_shader_parameter("metal_scale", 0.0)
	m.set_shader_parameter("wd_mesh_size", mesh_size)
	_preset(m, DUCK)
	_register(key, m, "duck")
	return m


## The duckboards regraded for one scene, their own copy (the opening: wetter,
## a near-mirror film that catches the sky, as the reference's slats do).
static func duckboard_graded(mesh_size: Vector3, tag: String, params: Dictionary) -> ShaderMaterial:
	var key := "duck:" + tag
	if _mats.has(key):
		return _mats[key]
	var m := duckboard(mesh_size).duplicate() as ShaderMaterial
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	_register(key, m, "duck")
	return m


## The layered wetness onto the trench's terrain material (mud_terrain): its
## older single-layer wetness is turned off so the two do not stack.
static func ground(mat: ShaderMaterial) -> void:
	if mat == null:
		return
	mat.set_shader_parameter("wetness", 0.0)
	mat.set_shader_parameter("wl_noise", TrenchArt.tex("noise"))
	for k: String in MUD:
		mat.set_shader_parameter(k, MUD[k])
	_kinds[mat] = "mud"
	_reapply(mat, "mud")


static func _shader_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/witzkrieg_wet_timber.gdshader")
	m.set_shader_parameter("wd_albedo", wood("diff"))
	m.set_shader_parameter("wd_normal", wood("nor_gl"))
	m.set_shader_parameter("wd_ard", wood("ard"))
	m.set_shader_parameter("wl_noise", TrenchArt.tex("noise"))
	return m


static func _preset(m: ShaderMaterial, p: Dictionary) -> void:
	for k: String in p:
		m.set_shader_parameter(k, p[k])


static func _register(key: String, m: ShaderMaterial, kind: String) -> void:
	_mats[key] = m
	_kinds[m] = kind
	_reapply(m, kind)


## Every live material of the milestone (for the dressing's sky parameters).
static func materials() -> Array:
	return _kinds.keys()


# --- the dev controls ------------------------------------------------------------------
## The control's current setting (its default: 1 for a multiplier, the timber
## or mud preset for an absolute value).
static func value(name_: String) -> float:
	if _values.has(name_):
		return _values[name_]
	return default_value(name_)


static func default_value(name_: String) -> float:
	var t: Array = TUNING[name_]
	if t[5] == "x":
		return 1.0
	var preset: Dictionary = MUD if t[4] == "mud" else TIMBER
	return float(preset.get(t[3], 0.0))


static func set_param(name_: String, v: float) -> void:
	_values[name_] = v
	for m: Variant in _kinds.keys():
		if is_instance_valid(m):
			_apply_one(m, _kinds[m], name_, v)


static func _reapply(m: ShaderMaterial, kind: String) -> void:
	for n: String in _values:
		_apply_one(m, kind, n, _values[n])


static func _preset_of(kind: String) -> Dictionary:
	return MUD if kind == "mud" else (DUCK if kind == "duck" else TIMBER)


static func _apply_one(m: ShaderMaterial, kind: String, name_: String, v: float) -> void:
	var t: Array = TUNING[name_]
	var kinds: String = t[4]
	if not (kinds == "all" or kind in kinds.split(",")):
		return
	var u: String = t[3]
	if t[5] == "x":
		var base := float(_preset_of(kind).get(u, 0.0))
		var r := base * v
		if not u in ["wd_tile", "wd_normal_strength"]:
			r = clampf(r, 0.0, 1.0)
		m.set_shader_parameter(u, r)
	else:
		m.set_shader_parameter(u, v)


## Forget the materials (a new level builds its own); the tuning is kept.
static func reset() -> void:
	_mats.clear()
	_kinds.clear()
