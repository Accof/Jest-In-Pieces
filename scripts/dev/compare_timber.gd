extends Node3D
## Witzkrieg material review (2 Dec 2026): the same timber wall, under the
## game's own lighting (WitzkriegAtmosphere's environment and sun), from the
## same cameras, in three materials:
##   a_original   the Tripo material exactly as Godot imports it
##   b_current    WitzkriegKit's wet material (witzkrieg_wet_pbr), as in game
##   c_revised    witzkrieg_wet_timber (the model's maps + rough_wood detail +
##                masked wetness)
## Exposure is fixed (no auto exposure, at the brightness the game's auto
## exposure gives the walls) so the three are lit identically;
## rendering at full resolution (no FSR) so the materials, not the upscaler,
## are compared. Writes /tmp/cmp_<camera>_<material>.png.
##   godot --path . res://scenes/compare_timber.tscn [-- quick]

const MODEL := "timber_wall_intact"
const WALL_H := 2.05             ## the boards' height (m), as in a run
const CAMS := {
	"1_close": [Vector3(0.35, 1.45, 0.95), Vector3(0.35, 1.25, 0.1)],
	"2_grazing": [Vector3(2.7, 1.55, 0.75), Vector3(-2.4, 0.95, 0.15)],
	"3_mid": [Vector3(-0.2, 1.55, 1.85), Vector3(-0.2, 1.0, 0.1)],
	"4_arm": [Vector3(-1.0, 0.9, 0.55), Vector3(-1.0, 0.75, 0.1)],
}
var cam: Camera3D
var wall: MultiMeshInstance3D
## The trench turned to face the game's light (LIGHT_DIR comes from -Z), as
## the walls in Andrew's views do; the lighting itself is the game's.
var pivot := Node3D.new()


func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = WitzkriegAtmosphere.make_environment()
	var ca := WitzkriegAtmosphere.make_camera_attributes()
	ca.auto_exposure_enabled = false
	# the game's auto exposure, fixed: measured, the current material reads
	# 3.6× brighter (linear) in the game's own walls render than at 1.0
	ca.exposure_multiplier = 3.5
	env.camera_attributes = ca
	add_child(env)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	WitzkriegAtmosphere.setup_sun(sun)
	pivot.rotation.y = PI
	add_child(pivot)
	get_viewport().scaling_3d_scale = 1.0
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	_trench()
	var info := WitzkriegKit.model(MODEL)
	var spec: Dictionary = WitzkriegDressing.WALL_MODELS[MODEL]
	var box: AABB = info.aabb
	var ys := WALL_H / (float(spec.top) - box.position.y)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = info.mesh
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(Basis().scaled(Vector3(ys, ys, float(spec.depth))),
		Vector3(0, -box.position.y * ys, -float(spec.back) * float(spec.depth))))
	mm.set_instance_color(0, Color(1, 1, 1, 0))
	wall = MultiMeshInstance3D.new()
	wall.multimesh = mm
	pivot.add_child(wall)
	cam = Camera3D.new()
	cam.fov = 80.0
	cam.near = 0.05
	add_child(cam)
	cam.make_current()
	var mats := {"a_original": _original(), "b_current": _current(), "c_revised": _revised()}
	var cams := CAMS.keys()
	if "quick" in OS.get_cmdline_user_args():
		cams = ["1_close"]
	if "revised" in OS.get_cmdline_user_args():
		# tuning the revised material alone, at the close cameras
		mats = {"c_revised": mats.c_revised}
		cams = ["1_close", "4_arm"]
	for k: String in cams:
		cam.look_at_from_position(pivot.to_global(CAMS[k][0]), pivot.to_global(CAMS[k][1]), Vector3.UP)
		for m: String in mats:
			wall.material_override = mats[m]
			for i in 10:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("/tmp/cmp_%s_%s.png" % [k, m])
			print("shot ", k, " ", m)
	get_tree().quit()


## A floor of mud, the earth behind the wall, and a low bank behind the
## camera (a full-height far side shades the wall from the game's high light
## entirely; the wall is shown lit, as the walls in Andrew's views are).
func _trench() -> void:
	var mud := StandardMaterial3D.new()
	mud.albedo_color = Color(0.16, 0.12, 0.09)
	mud.roughness = 0.75
	var earth := StandardMaterial3D.new()
	earth.albedo_color = Color(0.2, 0.15, 0.11)
	earth.roughness = 0.95
	for b: Array in [[Vector3(14, 0.2, 12), Vector3(0, -0.1, 0), mud], [Vector3(12, 2.4, 1.0), Vector3(0, 1.1, -0.55), earth],
			[Vector3(12, 0.6, 1.0), Vector3(0, 0.3, 2.75), earth]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = b[0]
		mi.mesh = bm
		mi.position = b[1]
		mi.material_override = b[2]
		pivot.add_child(mi)


func _original() -> Material:
	var ps := load(WitzkriegKit.ENV % MODEL) as PackedScene
	var root := ps.instantiate()
	var mi: MeshInstance3D = root.find_children("*", "MeshInstance3D", true, false).front()
	var m: Material = mi.get_active_material(0)
	root.free()
	return m


func _current() -> Material:
	var m := (WitzkriegKit.model(MODEL).material as ShaderMaterial).duplicate() as ShaderMaterial
	m.set_shader_parameter("wetness", 1.0)
	m.set_shader_parameter("ground_y", 0.0)
	return m


func _revised() -> Material:
	var src := _original() as BaseMaterial3D
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/witzkrieg_wet_timber.gdshader")
	m.set_shader_parameter("albedo_tex", src.albedo_texture)
	m.set_shader_parameter("mr_tex", src.roughness_texture)
	m.set_shader_parameter("normal_tex", src.normal_texture)
	m.set_shader_parameter("detail_albedo", load("res://art/trench/pbr/rough_wood/rough_wood_diff_2k.png"))
	m.set_shader_parameter("detail_normal", load("res://art/trench/pbr/rough_wood/rough_wood_nor_gl_2k.png"))
	m.set_shader_parameter("detail_ard", load("res://art/trench/pbr/rough_wood/rough_wood_ard_2k.png"))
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
