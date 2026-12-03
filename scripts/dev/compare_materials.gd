extends Node3D
## Witzkrieg material milestone (2 Dec 2026): the controlled comparison.
## The same 2K timber wall (timber_wall_intact), in a trench of the game's
## proportions (2 m wide, both sides full height), under the game's own
## environment and sun, from the same cameras, at the same exposure and
## rendering settings, in five materials:
##   1_original     the Tripo material as Godot imports it
##   2_revised_v1   the first revised wetness shader (shaders/dev/witzkrieg_wet_timber_v1)
##   3_detail       the original maps + the wood detail, dry
##   4_layered      the layered wetness, no detail
##   5_both         the layered wetness + the wood detail (the proposal)
## and two lights: overcast daylight; the same with a lantern (the game's)
## hung on the wall beside the view, grazing the boards.
## Exposure fixed at the game's auto-exposed brightness for these walls (×3.5,
## measured); full resolution, no upscaler. Writes /tmp/mat_<light>_<view>_<variant>.png.
##   godot --path . res://scenes/compare_materials.tscn [-- probe] [-- only=5_both] [-- resume]
##       [-- view=b_first_person] [-- light=overcast] [-- ambient=0.5 gain=2.0]

const MODEL := "timber_wall_intact"
const WALL_H := 2.05
const VIEWS := {
	"a_extreme": [Vector3(0.75, 1.32, 0.52), Vector3(0.75, 1.22, 0.1)],
	"b_first_person": [Vector3(-0.4, 1.62, 1.65), Vector3(-0.4, 1.1, 0.1)],
	"c_oblique": [Vector3(2.9, 1.62, 1.0), Vector3(-2.6, 0.95, 0.15)],
}
var cam: Camera3D
var wall: MultiMeshInstance3D
var lantern: OmniLight3D
var pivot := Node3D.new()


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	# (the ambient trial) ambient=<share of the ambient from the sky>, gain=<its boost>
	var amb_tag := ""
	for a: String in args:
		if a.begins_with("ambient="):
			WitzkriegAtmosphere.ambient_sky = float(a.substr(8))
			amb_tag += "amb%s_" % a.substr(8)
		elif a.begins_with("gain="):
			WitzkriegAtmosphere.ambient_sky_gain = float(a.substr(5))
			amb_tag += "g%s_" % a.substr(5)
	var env := WorldEnvironment.new()
	env.environment = WitzkriegAtmosphere.make_environment()
	var ca := WitzkriegAtmosphere.make_camera_attributes()
	ca.auto_exposure_enabled = false
	ca.exposure_multiplier = 3.5
	env.camera_attributes = ca
	add_child(env)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	WitzkriegAtmosphere.setup_sun(sun)
	# the wall faces the game's light (it comes from -Z)
	pivot.rotation.y = PI
	add_child(pivot)
	get_viewport().scaling_3d_scale = 1.0
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	_trench()
	_wall()
	lantern = OmniLight3D.new()
	lantern.light_color = WitzkriegDressing.LANTERN_COLOUR
	lantern.light_energy = 1.5
	lantern.omni_range = 5.5
	lantern.omni_attenuation = 1.4
	lantern.light_specular = 0.9
	lantern.shadow_enabled = true
	lantern.position = Vector3(1.9, 1.62, 0.42)
	pivot.add_child(lantern)
	if "probe" in args:
		var probe := ReflectionProbe.new()
		probe.size = Vector3(14.0, 3.2, 2.4)
		probe.position = Vector3(0, 1.1, 1.0)
		probe.box_projection = true
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
		probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		pivot.add_child(probe)
	cam = Camera3D.new()
	cam.fov = 80.0
	cam.near = 0.05
	add_child(cam)
	cam.make_current()
	var variants := {
		"1_original": _original(),
		"2_revised_v1": _v1(),
		"3_detail": _v2(false, true),
		"4_layered": _v2(true, false),
		"5_both": _v2(true, true),
	}
	for a: String in args:
		if a.begins_with("only="):
			var keep := a.substr(5).split(",")
			for k: String in variants.keys():
				if not k in keep:
					variants.erase(k)
	var tag := ("probe_" if "probe" in args else "") + amb_tag
	for light: String in ["overcast", "lantern"]:
		if _filtered(args, "light=") and not ("light=" + light) in args:
			continue
		lantern.visible = light == "lantern"
		for v: String in VIEWS:
			if _filtered(args, "view=") and not ("view=" + v) in args:
				continue
			cam.look_at_from_position(pivot.to_global(VIEWS[v][0]), pivot.to_global(VIEWS[v][1]), Vector3.UP)
			for k: String in variants:
				var out := "/tmp/mat_%s%s_%s_%s.png" % [tag, light, v, k]
				if "resume" in args and FileAccess.file_exists(out):
					continue
				wall.material_override = variants[k]
				(wall.get_meta(&"second") as GeometryInstance3D).material_override = variants[k]
				for i in 10:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(out)
				print("shot ", light, " ", v, " ", k)
	get_tree().quit()


func _filtered(args: PackedStringArray, prefix: String) -> bool:
	for a in args:
		if a.begins_with(prefix):
			return true
	return false


## Mud floor, the earth behind the wall, and the far side of the trench 2 m
## off, full height (as in the game: it shades this wall from the high light).
func _trench() -> void:
	var mud := StandardMaterial3D.new()
	mud.albedo_color = Color(0.11, 0.085, 0.065)
	mud.roughness = 0.55
	var earth := StandardMaterial3D.new()
	earth.albedo_color = Color(0.13, 0.1, 0.075)
	earth.roughness = 0.9
	for b: Array in [[Vector3(16, 0.2, 12), Vector3(0, -0.1, 0), mud], [Vector3(16, 2.4, 1.0), Vector3(0, 1.1, -0.55), earth],
			[Vector3(16, 2.2, 1.0), Vector3(0, 1.1, 2.55), earth]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = b[0]
		mi.mesh = bm
		mi.position = b[1]
		mi.material_override = b[2]
		pivot.add_child(mi)


## Two copies end to end, as a run lays them (the second cut at the seam).
func _wall() -> void:
	var info := WitzkriegKit.model(MODEL)
	var spec: Dictionary = WitzkriegDressing.WALL_MODELS[MODEL]
	var box: AABB = info.aabb
	var ys := WALL_H / (float(spec.top) - box.position.y)
	var sz := float(spec.depth)
	# (3 Dec) the first copy cut at the seam in its mesh (WitzkriegKit.clipped),
	# as the game now does; one MultiMesh per cut, the second sharing the override
	wall = null
	for j in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = WitzkriegKit.clipped(MODEL, info.mesh, -0.5, float(spec.seam) if j == 0 else 0.5)
		mm.instance_count = 1
		var at := Vector3((j * float(spec.period) - 0.5) * ys, -box.position.y * ys, -float(spec.back) * sz)
		mm.set_instance_transform(0, Transform3D(Basis().scaled(Vector3(ys, ys, sz)), at))
		mm.set_instance_color(0, Color(1, 1, 1, 0))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		if wall == null:
			wall = mmi
			pivot.add_child(wall)
		else:
			wall.add_child(mmi)            # follows the first's material (below)
	wall.set_meta(&"second", wall.get_child(0))


func _original() -> Material:
	var ps := load(WitzkriegKit.ENV % MODEL) as PackedScene
	var root := ps.instantiate()
	var mi: MeshInstance3D = root.find_children("*", "MeshInstance3D", true, false).front()
	var m: Material = mi.get_active_material(0)
	root.free()
	return m


func _v1() -> Material:
	var src := _original() as BaseMaterial3D
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/dev/witzkrieg_wet_timber_v1.gdshader")
	m.set_shader_parameter("albedo_tex", src.albedo_texture)
	m.set_shader_parameter("mr_tex", src.roughness_texture)
	m.set_shader_parameter("normal_tex", src.normal_texture)
	m.set_shader_parameter("detail_albedo", WitzkriegMaterials.wood("diff"))
	m.set_shader_parameter("detail_normal", WitzkriegMaterials.wood("nor_gl"))
	m.set_shader_parameter("detail_ard", WitzkriegMaterials.wood("ard"))
	var posts := PackedVector2Array()
	for p: Array in WitzkriegDressing.WALL_MODELS[MODEL].posts:
		posts.append(Vector2(p[0], p[1]))
	posts.append(Vector2(0.45, 0.5))
	m.set_shader_parameter("posts", posts)
	m.set_shader_parameter("post_count", posts.size())
	m.set_shader_parameter("wet_noise", TrenchArt.tex("noise"))
	m.set_shader_parameter("wet_mud_stain", 0.65)
	m.set_shader_parameter("wetness", 1.0)
	m.set_shader_parameter("ground_y", 0.0)
	return m


## The proposal, with its wetness and its detail each on or off.
func _v2(wet: bool, detail: bool) -> Material:
	var m := WitzkriegMaterials.timber(MODEL).duplicate() as ShaderMaterial
	m.set_shader_parameter("ground_y", 0.0)
	if not wet:
		m.set_shader_parameter("wl_wetness", 0.0)
	if not detail:
		for k in ["wd_albedo_strength", "wd_normal_strength", "wd_rough_strength", "wd_ao_strength"]:
			m.set_shader_parameter(k, 0.0)
	return m
