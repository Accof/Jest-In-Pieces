class_name SniperTree
extends EventRoom
## THE OBSERVATION TREE (27 Nov 2026). Andrew: "I'd also like a sniper
## mission" - behind a bunker door, an observation tree, targets then get out.
##
## The British and the Germans really did build hollow steel trees in No Man's
## Land as observation and sniper posts. You climb into one at dawn: a slit
## over the field, their line 175 m off, the support line behind it at 235 m,
## the low mist lying in the hollows. Below you the war goes on: their
## riflemen up and down on the fire step, waves of ours going at their wire,
## their Maxim cutting them down.
##
## NAMED TARGETS: their officer walking the line (and up on the OP with his
## glasses), the Maxim's crew (gunner and loader), a signal runner across the
## open, and their sniper behind a steel loophole plate. Every kill of one
## changes the fight below (the gun silent: the next wave gets further).
##
## EXPOSURE: every shot gives the tree away a little. Their sniper glints
## (you have a second and a half) and fires; push it and their guns range on
## the tree - 70 m, 45, 25, 10 - then the tree. The hatch opens when the
## targets are down or when they have your range: finish, and get out.
##
## The rifle is the high wire's with a stronger glass, breathing sway (Shift
## holds the breath) and rounds that fly (740 m/s, zeroed at 175 m).

const PLAT := 3.5                     ## the platform in the tree
const FIRE_Z := -175.0                ## their fire trench (local z; the tree at 0 looks down -z)
const SUPPORT_Z := -235.0
const WIRE_Z := -158.0
const COMM_X := 22.0                  ## the communication trench, support to fire
const OP_X := -6.0                    ## their observation post on the parapet
const MG_X := -40.0                   ## their Maxim
const PLATE_X := 31.0                 ## their sniper's loophole plate
const BLOWN := [Vector2(-31.0, -23.0), Vector2(9.0, 16.0)]   ## where the parapet is blown: a man crossing is seen
const X_SPAN := Vector2(-100.0, 100.0)
const Z_SPAN := Vector2(40.0, -330.0)
const WAVE_FIRST := 9.0
const WAVE_EVERY := Vector2(36.0, 48.0)
const RUNNER_EVERY := Vector2(32.0, 46.0)
const RANGING := [70.0, 45.0, 25.0, 10.0]    ## where each ranging shell lands from the tree (m)
const RANGE_STEP := 7.0               ## s between ranging shells
const NAMED := ["officer", "gunner", "loader", "runner", "sniper"]

var rifle: SniperRifle
var exposure := 0.0                   ## how plainly they know where the tree is
var ranging := -1                     ## -1 not yet; else the next RANGING step (4: the tree)
var spotted := false                  ## ever ranged on
var named := {}                       ## role -> Clown
var named_dead := {}                  ## role -> true
var extras := 0                       ## other kills
var waves := 0
var through := 0                      ## ours who got into their trench (the gun silent)
var sniper_shots := 0                 ## tests: their sniper's rounds at the tree
var shells := 0                       ## tests
var _rng := RandomNumberGenerator.new()
var _craters: Array = []              ## [Vector2 centre, radius, depth, wet]
var _wave_t := WAVE_FIRST
var _runner_t := 14.0
var _range_t := 0.0
var _sniper_t := 6.0
var _sniper_aim := 0.0
var _glint: MeshInstance3D
var _glint_light: OmniLight3D
var _mg_t := 0.0
var _mg_burst := 0
var _mg_target: Clown = null
var _mg_muzzle := Vector3.ZERO
var _chargers: Array[Clown] = []
var _bodies := 0
var _hud: CanvasLayer
var _list: Label
var _bar: ProgressBar
var _flash: Label
var _flash_t := 0.0
var _game: Node
var _saved := {}                      ## the level's environment and sun, given back on leaving
var _opened := false
var _plate_hole := Vector3.ZERO
var _sniper_at := Vector3.ZERO
var _last_shot := -99.0


# --- the ground ----------------------------------------------------------------
func fire_z(x: float) -> float:
	return FIRE_Z + 2.2 * sin(x * 0.09)


func comm_x(z: float) -> float:
	return COMM_X + 2.5 * sin(z * 0.21)


func _blown(x: float) -> bool:
	for b: Vector2 in BLOWN:
		if x > b.x and x < b.y:
			return true
	return false


## The height of the ground (local), trenches cut in, craters blown.
func height_at(x: float, z: float) -> float:
	var near_line := clampf(absf(z - fire_z(x)) / 14.0, 0.0, 1.0)
	var h := (0.35 * sin(x * 0.043 + 1.3) * sin(z * 0.031) + 0.22 * sin(x * 0.11 + z * 0.07)) * (0.35 + 0.65 * near_line)
	h += clampf((-z - 120.0) / 120.0, 0.0, 1.0) * 0.6          # their side a little higher
	for c: Array in _craters:
		var d := Vector2(x, z).distance_to(c[0])
		var r: float = c[1]
		if d < r * 1.5:
			if d < r:
				h -= float(c[2]) * (1.0 - (d / r) * (d / r))
			else:
				h += float(c[2]) * 0.3 * (1.0 - (d - r) / (r * 0.5))
	# their fire trench: the fire step on the near (+z) side, the parapet in front of it
	var d := z - fire_z(x)
	var blown := _blown(x)
	if absf(d) < 1.1:
		var depth := 1.15 if blown else 2.1
		h = minf(h, 0.0) - depth + (1.45 if (d > 0.45 and not blown) else 0.0)     # the step: head and shoulders over the bags
		return h
	if d > 1.1 and d < 4.2 and not blown:
		h += 0.3 * sin((d - 1.1) / 3.1 * PI)       # low: the line of sight from the tree barely falls over it
	elif d < -1.1 and d > -3.6:
		h += 0.4 * sin((-d - 1.1) / 2.5 * PI)
	# the support trench
	var s := z - SUPPORT_Z
	if absf(s) < 1.0:
		return minf(h, 0.0) - 1.9
	if s > 1.0 and s < 3.5:
		h += 0.45 * sin((s - 1.0) / 2.5 * PI)
	# the communication trench, support to fire
	if z < fire_z(x) - 1.0 and z > SUPPORT_Z + 0.8 and absf(x - comm_x(z)) < 0.85:
		return minf(h, 0.0) - 1.8
	return h


## In a trench (for the mud's floor and the wetness).
func _in_trench(x: float, z: float) -> bool:
	return absf(z - fire_z(x)) < 1.1 or absf(z - SUPPORT_Z) < 1.0 or (z < fire_z(x) - 1.0 and z > SUPPORT_Z + 0.8 and absf(x - comm_x(z)) < 0.85)


## Could the tree see a man standing here? (the walker's `exposed`, the bot)
func exposed_at(p: Vector3) -> bool:
	if not _in_trench(p.x, p.z):
		return true
	return _blown(p.x) and absf(p.z - fire_z(p.x)) < 1.1


# --- building -----------------------------------------------------------------------
func build() -> void:
	title = "The Observation Tree"
	_rng.seed = randi()
	var mgr := get_tree().get_first_node_in_group(&"event_manager")
	_game = mgr.game if mgr else null
	for i in 70:
		var c := Vector2(_rng.randf_range(-80.0, 80.0), _rng.randf_range(-12.0, -150.0))
		if c.length() < 9.0:
			continue
		_craters.append([c, _rng.randf_range(1.6, 4.2), _rng.randf_range(0.5, 1.4), _rng.randf() < 0.45])
	for i in 18:                      # behind their line: their own shell holes
		_craters.append([Vector2(_rng.randf_range(-80.0, 80.0), _rng.randf_range(-190.0, -300.0)), _rng.randf_range(1.5, 3.5), _rng.randf_range(0.4, 1.0), false])
	_ground()
	_tree_hide()
	_sandbags()
	_wire()
	_dead_trees()
	_smoke()
	_bodies_in_field()
	_their_men()
	_build_hud()


func _ground() -> void:
	# rows: fine across the trenches, coarse elsewhere; columns: fine across the communication trench
	var zs: Array[float] = []
	var z := Z_SPAN.x
	while z > Z_SPAN.y:
		zs.append(z)
		var near_fire := z < FIRE_Z + 9.0 and z > FIRE_Z - 9.0
		var near_sup := z < SUPPORT_Z + 5.0 and z > SUPPORT_Z - 4.0
		z -= 0.3 if (near_fire or near_sup) else (0.75 if z > -40.0 else 1.5)
	var xs: Array[float] = []
	var x := X_SPAN.x
	while x < X_SPAN.y:
		xs.append(x)
		x += 0.3 if absf(x - COMM_X) < 5.0 else 1.25
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := xs.size()
	for zi in zs.size():
		for xi in nx:
			var px: float = xs[xi]
			var pz: float = zs[zi]
			var h := height_at(px, pz)
			var trench := _in_trench(px, pz)
			var damage := 0.0
			var wet := 0.55
			var pud := 0.0
			for c: Array in _craters:
				var d := Vector2(px, pz).distance_to(c[0])
				if d < float(c[1]) * 1.5:
					damage = maxf(damage, 1.0 - absf(d - float(c[1])) / float(c[1]))
					if d < float(c[1]) * 0.55 and c[3]:
						pud = 1.0
						wet = 0.9
			if trench:
				wet = 0.85
			var edge := 1.0
			var dd := absf(pz - fire_z(px)) - 1.1
			edge = clampf(minf(dd, absf(pz - SUPPORT_Z) - 1.0) / 2.0, 0.0, 1.0)
			st.set_color(Color(wet, 1.0 if trench else 0.0, edge, clampf(damage, 0.0, 1.0)))
			st.set_uv2(Vector2(0.55 if trench else 1.0, pud))
			st.set_uv(Vector2(px, pz) * 0.25)
			st.add_vertex(Vector3(px, h, pz))
	for zi in zs.size() - 1:
		for xi in nx - 1:
			var a := zi * nx + xi
			var b := a + 1
			var c := a + nx
			var d := c + 1
			st.add_index(a)
			st.add_index(c)
			st.add_index(b)
			st.add_index(b)
			st.add_index(c)
			st.add_index(d)
	st.generate_normals()
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _ground_mat()
	add_child(mi)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	body.add_child(cs)
	body.set_meta(&"surface", "mud")
	add_child(body)


func _ground_mat() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/mud_terrain.gdshader")
	for pair: Array in [["wall", "brown_mud_wall"], ["rocks", "rocks_ground_08"]]:
		mat.set_shader_parameter(pair[0] + "_a", TrenchArt.pbr(pair[1], "diff"))
		mat.set_shader_parameter(pair[0] + "_n", TrenchArt.pbr(pair[1], "nor_gl"))
		mat.set_shader_parameter(pair[0] + "_ard", TrenchArt.pbr(pair[1], "ard"))
	mat.set_shader_parameter("firm_a", TrenchArt.tex("ground_firm"))
	mat.set_shader_parameter("firm_n", TrenchArt.tex("ground_firm_n"))
	mat.set_shader_parameter("firm_r", TrenchArt.tex("ground_firm_r"))
	mat.set_shader_parameter("noise_tex", TrenchArt.tex("noise"))
	mat.set_shader_parameter("floor_a", load("res://art/trench/polyhaven/brown_mud_03_diff_2k.png"))
	mat.set_shader_parameter("floor_n", load("res://art/trench/polyhaven/brown_mud_03_nor_gl_2k.png"))
	mat.set_shader_parameter("floor_ard", load("res://art/trench/polyhaven/brown_mud_03_ard_2k.png"))
	# drier and rougher than the Front's: with the dawn sun low over their line,
	# straight at the glass, the Front's wet sheen turned the field to a silver
	# sheet (the first render)
	mat.set_shader_parameter("dry_ground", 0.5)
	mat.set_shader_parameter("churned", 0.6)
	mat.set_shader_parameter("churn_gloss", 0.75)
	mat.set_shader_parameter("puddles", 0.35)
	mat.set_shader_parameter("earth_darkness", 0.36)
	mat.set_shader_parameter("wall_tint", Color(0.62, 0.55, 0.49))
	mat.set_shader_parameter("firm_tint", Color(0.86, 0.76, 0.67))
	mat.set_shader_parameter("floor_tint", Color(0.78, 0.68, 0.58))
	mat.set_shader_parameter("brightness", 0.95)
	mat.set_shader_parameter("puddle_col", Color(0.07, 0.07, 0.06))
	mat.set_shader_parameter("puddle_rough", 0.5)
	mat.set_shader_parameter("water_specular", 0.08)
	return mat


static func _pbr_mat(name_: String, tile := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = TrenchArt.pbr(name_, "diff")
	m.normal_enabled = true
	m.normal_texture = TrenchArt.pbr(name_, "nor_gl")
	m.roughness_texture = TrenchArt.pbr(name_, "ard")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.ao_enabled = true
	m.ao_texture = TrenchArt.pbr(name_, "ard")
	m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE / tile
	return m


## The hide: a hollow steel trunk painted as bark, 7.5 m, the top shot ragged.
## A platform at PLAT, a slit at eye height across the front, the hatch down
## behind you.
func _tree_hide() -> void:
	var bark := _pbr_mat("rough_wood", 1.6)
	bark.albedo_color = Color(0.42, 0.38, 0.33)
	var iron := _pbr_mat("rusty_metal_04", 1.2)
	iron.albedo_color = Color(0.2, 0.17, 0.15)        # the inside of a steel trunk: dark
	iron.roughness = 0.9
	var r := 0.78
	var n := 16
	var slit := Vector2(PLAT + 1.38, PLAT + 1.76)
	for i in n:
		var a := TAU * (i + 0.5) / n
		var out := Vector3(sin(a), 0, cos(a))          # a = PI: straight down -z
		var front := out.dot(Vector3(0, 0, -1)) > cos(deg_to_rad(44.0))
		var spans: Array = [Vector2(0.0, 7.5 - _rng.randf_range(0.0, 1.2) * float(i % 3 == 0))]
		if front:
			spans = [Vector2(0.0, slit.x), Vector2(slit.y, 7.0 - _rng.randf_range(0.0, 0.9))]
		for sp: Vector2 in spans:
			var hgt := sp.y - sp.x
			var plate := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(TAU * r / n + 0.03, hgt, 0.05)
			plate.mesh = bm
			plate.material_override = bark
			plate.position = out * r + Vector3.UP * (sp.x + hgt * 0.5)
			plate.rotation.y = a
			add_child(plate)
			var inner := MeshInstance3D.new()
			var im := BoxMesh.new()
			im.size = Vector3(TAU * (r - 0.04) / n + 0.02, hgt, 0.01)
			inner.mesh = im
			inner.material_override = iron
			inner.position = out * (r - 0.035) + Vector3.UP * (sp.x + hgt * 0.5)
			inner.rotation.y = a
			add_child(inner)
			var sb := StaticBody3D.new()
			sb.collision_layer = 1
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = bm.size
			cs.shape = box
			sb.add_child(cs)
			sb.position = plate.position
			sb.rotation.y = a
			sb.set_meta(&"surface", "metal")
			add_child(sb)
	# the platform, the ladder down, a lantern turned low
	solid(Vector3(0, PLAT - 0.04, 0), Vector3(1.4, 0.08, 1.4), "iron")
	for k in 9:
		solid(Vector3(0.0, 0.35 + k * 0.36, 0.6), Vector3(0.42, 0.035, 0.035), "iron", false)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.6, 0.35)
	lamp.light_energy = 0.35
	lamp.omni_range = 1.6
	lamp.position = Vector3(0.45, PLAT + 1.0, 0.45)
	add_child(lamp)
	# the rifle on the slit's sill
	rifle = SniperRifle.new()
	add_child(rifle)
	rifle.position = Vector3(0, PLAT + 1.36, -0.42)
	rifle.floor_y = to_global(Vector3(0, PLAT, 0)).y
	rifle.traverse = deg_to_rad(40.0)
	rifle.elevation = Vector2(deg_to_rad(-12.0), deg_to_rad(6.0))
	rifle.fov_scope = 5.5
	rifle.ballistic = true
	rifle.zero_at = 175.0
	rifle.breathing = true
	rifle.fired.connect(_on_fired)
	rifle.round_landed.connect(_on_round)
	make_exit(Vector3(0, PLAT, 0.62), Vector3(0, 0, -1))
	entry = Transform3D(Basis.IDENTITY, Vector3(0, PLAT + 0.05, 0.2))
	# a dead tree's look from outside: two snapped boughs
	for b: Array in [[Vector3(-0.6, 5.6, 0.2), Vector3(-2.4, 6.6, 0.8)], [Vector3(0.5, 6.4, 0.4), Vector3(1.9, 7.4, -0.3)]]:
		beam(b[0], b[1], Vector2(0.16, 0.16), "", false)
		var bough := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.05
		cm.bottom_radius = 0.11
		cm.height = (b[1] - b[0]).length()
		bough.mesh = cm
		bough.material_override = bark
		add_child(bough)
		bough.look_at_from_position(to_global((b[0] + b[1]) * 0.5), to_global(b[1]), Vector3.UP)
		bough.rotate_object_local(Vector3.RIGHT, PI * 0.5)


## Their parapet's sandbags, two rows, gaps where it is blown; the OP, the
## Maxim's horseshoe, the loophole plate.
func _sandbags() -> void:
	var hessian := _pbr_mat("hessian_230", 0.6)
	var bag := CapsuleMesh.new()
	bag.radius = 0.17
	bag.height = 0.62
	bag.radial_segments = 8
	bag.rings = 2
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bag
	var xfs: Array[Transform3D] = []
	var x := X_SPAN.x + 6.0
	while x < X_SPAN.y - 6.0:
		if not _blown(x) and absf(x - MG_X) > 1.6 and absf(x - PLATE_X) > 0.6 and absf(x - OP_X) > 0.75:
			for row in 2:
				var z := fire_z(x) + 1.45 + row * 0.05
				var y := height_at(x, fire_z(x) + 1.6) + 0.12 + row * 0.27
				var b := Basis(Vector3.FORWARD, PI * 0.5).rotated(Vector3.UP, _rng.randf_range(-0.12, 0.12))
				xfs.append(Transform3D(b, Vector3(x + row * 0.28, y, z)))
		x += 0.58
	# the Maxim's horseshoe
	for k in 11:
		var a := lerpf(-1.9, 1.9, k / 10.0)
		var p := Vector3(MG_X + sin(a) * 1.3, 0, fire_z(MG_X) + 2.2 + cos(a) * 1.0)
		for row in 2:
			p.y = height_at(p.x, p.z) + 0.15 + row * 0.27
			xfs.append(Transform3D(Basis(Vector3.UP, a + PI * 0.5).rotated(Vector3.FORWARD, 0.0) * Basis(Vector3.FORWARD, PI * 0.5), p))
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = hessian
	add_child(mmi)
	# the bags stop rounds: a low wall of collision along them
	x = X_SPAN.x + 6.0
	while x < X_SPAN.y - 6.0:
		var x1 := minf(x + 4.0, X_SPAN.y - 6.0)
		var mid := (x + x1) * 0.5
		if not _blown(mid) and absf(mid - OP_X) > 2.0 and absf(mid - PLATE_X) > 2.0:
			var sb := StaticBody3D.new()
			sb.collision_layer = 1
			sb.set_meta(&"surface", "sandbag")
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(x1 - x, 0.5, 0.45)
			cs.shape = box
			sb.add_child(cs)
			sb.position = Vector3(mid, height_at(mid, fire_z(mid) + 1.6) + 0.3, fire_z(mid) + 1.47)
			add_child(sb)
		x = x1
	# their sniper's plate: steel, the loophole where his eye is when he aims
	# (built from his stance: up on the step at d 0.8, his head 1.55 up)
	_sniper_at = Vector3(PLATE_X, 0, fire_z(PLATE_X) + 0.8)
	_sniper_at.y = height_at(_sniper_at.x, _sniper_at.z)
	var pz := _sniper_at.z + 0.38
	var py := height_at(PLATE_X, pz + 0.3) - 0.1
	var hole := Vector2(0.24, 0.15)
	var hy := _sniper_at.y + 1.66             # his head when he aims (measured: the aiming lean)
	var hx := PLATE_X - 0.12
	for part: Array in [
			[Vector3(PLATE_X, (py + hy - hole.y * 0.5) * 0.5, pz), Vector3(0.9, hy - hole.y * 0.5 - py, 0.04)],
			[Vector3(PLATE_X, (hy + hole.y * 0.5 + hy + 0.4) * 0.5, pz), Vector3(0.9, 0.4 - hole.y * 0.5, 0.04)],
			[Vector3((PLATE_X - 0.45 + hx - hole.x * 0.5) * 0.5, hy, pz), Vector3(hx - hole.x * 0.5 - (PLATE_X - 0.45), hole.y, 0.04)],
			[Vector3((hx + hole.x * 0.5 + PLATE_X + 0.45) * 0.5, hy, pz), Vector3(PLATE_X + 0.45 - hx - hole.x * 0.5, hole.y, 0.04)]]:
		solid(part[0], part[1], "iron")
	_plate_hole = Vector3(hx, hy, pz)
	# the glint: a hard little sun in the hole when he aims
	_glint = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.5)
	_glint.mesh = q
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	var gg := Gradient.new()
	gg.set_color(0, Color(1, 1, 1, 1))
	gg.set_color(1, Color(1, 1, 1, 0))
	gt.gradient = gg
	gm.albedo_texture = gt
	gm.albedo_color = Color(1.0, 0.95, 0.8, 1.0)
	gm.emission_enabled = true
	gm.emission = Color(1.0, 0.95, 0.8)
	gm.emission_energy_multiplier = 6.0
	_glint.material_override = gm
	_glint.position = _plate_hole + Vector3(0, 0, 0.05)
	_glint.visible = false
	add_child(_glint)
	_glint_light = OmniLight3D.new()
	_glint_light.light_color = Color(1.0, 0.95, 0.8)
	_glint_light.light_energy = 0.0
	_glint_light.omni_range = 3.0
	_glint_light.position = _plate_hole + Vector3(0, 0, 0.3)
	add_child(_glint_light)
	# the OP: a sandbagged box on the parapet with a slit
	var oz := fire_z(OP_X) + 1.0
	var oy := height_at(OP_X, oz)
	solid(Vector3(OP_X - 1.0, oy + 0.7, oz), Vector3(0.4, 1.4, 1.6), "sandbags")
	solid(Vector3(OP_X + 1.0, oy + 0.7, oz), Vector3(0.4, 1.4, 1.6), "sandbags")
func _wire() -> void:
	var wire_mat := LevelArt._mat("wire")
	var post_mat := _pbr_mat("rough_wood", 1.0)
	post_mat.albedo_color = Color(0.35, 0.3, 0.26)
	var posts := MultiMesh.new()
	posts.transform_format = MultiMesh.TRANSFORM_3D
	var pm := BoxMesh.new()
	pm.size = Vector3(0.08, 1.3, 0.08)
	posts.mesh = pm
	var pxf: Array[Transform3D] = []
	for row in 2:
		var z := WIRE_Z - row * 2.6
		var x := X_SPAN.x + 4.0
		var prev := Vector3.INF
		while x < X_SPAN.y - 4.0:
			if _rng.randf() < 0.12:
				x += _rng.randf_range(3.0, 6.0)          # a gap cut by the shells
				prev = Vector3.INF
				continue
			var p := Vector3(x, height_at(x, z) + 0.55, z + _rng.randf_range(-0.4, 0.4))
			pxf.append(Transform3D(Basis(Vector3.FORWARD, _rng.randf_range(-0.2, 0.2)), p))
			if prev != Vector3.INF:
				for k in 3:
					var a := prev + Vector3.UP * (-0.45 + k * 0.4)
					var b := p + Vector3.UP * (-0.45 + k * 0.4 + _rng.randf_range(-0.1, 0.1))
					var s := MeshInstance3D.new()
					var cm := CylinderMesh.new()
					cm.top_radius = 0.008
					cm.bottom_radius = 0.008
					cm.height = a.distance_to(b)
					cm.radial_segments = 4
					s.mesh = cm
					s.material_override = wire_mat
					add_child(s)
					s.look_at_from_position(to_global((a + b) * 0.5), to_global(b), Vector3.UP)
					s.rotate_object_local(Vector3.RIGHT, PI * 0.5)
			prev = p
			x += _rng.randf_range(2.6, 3.4)
	posts.instance_count = pxf.size()
	for i in pxf.size():
		posts.set_instance_transform(i, pxf[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = posts
	mmi.material_override = post_mat
	add_child(mmi)


## Shell-stripped trunks in the field and a broken line of them on the skyline.
func _dead_trees() -> void:
	var bark := _pbr_mat("rough_wood", 1.4)
	bark.albedo_color = Color(0.3, 0.27, 0.24)
	var spots: Array[Vector2] = []
	for i in 16:
		spots.append(Vector2(_rng.randf_range(-85.0, 85.0), _rng.randf_range(-20.0, -150.0)))
	for i in 36:
		spots.append(Vector2(_rng.randf_range(-100.0, 100.0), _rng.randf_range(-260.0, -325.0)))
	for p: Vector2 in spots:
		if p.length() < 12.0 or absf(p.x) < 6.0 and p.y > -30.0:
			continue                              # not in front of the slit
		var h := _rng.randf_range(3.0, 9.0) if p.y > -200.0 else _rng.randf_range(6.0, 14.0)
		var t := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = _rng.randf_range(0.04, 0.12)
		cm.bottom_radius = _rng.randf_range(0.22, 0.42)
		cm.height = h
		cm.radial_segments = 7
		t.mesh = cm
		t.material_override = bark
		t.position = Vector3(p.x, height_at(p.x, p.y) + h * 0.5 - 0.2, p.y)
		t.rotation = Vector3(_rng.randf_range(-0.12, 0.12), 0, _rng.randf_range(-0.12, 0.12))
		add_child(t)
		for k in _rng.randi_range(0, 3):
			var bl := _rng.randf_range(0.8, 2.6)
			var bm := MeshInstance3D.new()
			var bc := CylinderMesh.new()
			bc.top_radius = 0.02
			bc.bottom_radius = 0.08
			bc.height = bl
			bc.radial_segments = 5
			bm.mesh = bc
			bm.material_override = bark
			t.add_child(bm)
			bm.position = Vector3(0, _rng.randf_range(0.0, h * 0.45), 0)
			bm.rotation = Vector3(0, _rng.randf_range(0.0, TAU), _rng.randf_range(0.6, 1.2))
			bm.translate_object_local(Vector3.UP * bl * 0.5)


## Smoke going up from behind their line.
func _smoke() -> void:
	for i in 4:
		var p := CPUParticles3D.new()
		p.amount = 26
		p.lifetime = 16.0
		p.preprocess = 16.0
		p.mesh = QuadMesh.new()
		(p.mesh as QuadMesh).size = Vector2(9.0, 9.0)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.albedo_texture = LevelArt._tex("fx_billow")
		m.albedo_color = Color(0.2, 0.2, 0.21, 0.55)
		m.vertex_color_use_as_albedo = true
		p.material_override = m
		p.direction = Vector3(0.15, 1, 0)
		p.spread = 8.0
		p.initial_velocity_min = 1.2
		p.initial_velocity_max = 2.0
		p.gravity = Vector3(0.25, 0.08, 0)
		p.scale_amount_min = 1.0
		p.scale_amount_max = 2.6
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.0))
		g.add_point(0.15, Color(1, 1, 1, 0.9))
		g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0.0))
		p.color_ramp = g
		var x := _rng.randf_range(-80.0, 80.0)
		var z := _rng.randf_range(-265.0, -310.0)
		p.position = Vector3(x, height_at(x, z), z)
		add_child(p)


## The field is full of the dead of earlier days.
func _bodies_in_field() -> void:
	for i in 11:
		var p := Vector3(_rng.randf_range(-45.0, 45.0), 0, _rng.randf_range(-40.0, -155.0))
		p.y = height_at(p.x, p.z) + 0.6
		var c := Clown.new()
		c.body = "witzsoldat"
		c.look = "witzsoldat" if _rng.randf() < 0.7 else "witzsoldat_dark"
		add_child(c)
		c.position = p
		c.rotation.y = _rng.randf_range(0.0, TAU)
		c.make_corpse()


# --- their men -------------------------------------------------------------------
func _man(at: Vector3, role: String, body := "witzsoldat", look := "witzsoldat_dark", enemy := true) -> Clown:
	var c: Clown
	if body == "zornhauptmann":
		var z := Zornhauptmann.new()
		add_child(z)
		z.give_officer_kit()
		c = z
	else:
		c = Clown.new()
		c.body = body
		c.look = look
		add_child(c)
		if role != "charger" or _rng.randf() < 0.9:
			c.give_rifle()
	c.position = at
	var f := SniperFigure.new()
	f.name = "Brain"
	f.room = self
	f.role = role
	f.floor_at = height_at
	c.add_child(f)
	if enemy:
		c.died.connect(_on_enemy_died)
		enemies.append(c)
	return c


func _their_men() -> void:
	# riflemen on the fire step, here and there along the line
	for x: float in [-58.0, -47.0, -16.0, -2.0, 6.0, 24.0, 40.0, 55.0]:
		var z := fire_z(x)
		var c := _man(Vector3(x, height_at(x, z - 0.4), z - 0.4), "step")
		var f := c.get_node("Brain") as SniperFigure
		f.low = Vector3(x, height_at(x, z - 0.4), z - 0.4)
		f.high = Vector3(x, height_at(x, z + 0.75), z + 0.75)
		f.face = Vector3(0, 0, 1)
	# the officer: along the fire trench (through both blown stretches), up on the OP, back
	var route: Array = []
	for pt: Array in [[-50.0, 3.0, 0.0, false], [-27.0, 0.0, 0.0, false], [-12.0, 2.0, 0.0, false], [OP_X, 7.0, 0.0, true],
			[12.5, 0.0, 0.0, false], [34.0, 4.0, 0.0, false], [12.5, 0.0, 0.0, false], [OP_X, 6.0, 0.0, true], [-27.0, 0.0, 0.0, false]]:
		var x: float = pt[0]
		var z := fire_z(x) + (0.75 if pt[3] else -0.3)
		route.append({at = Vector3(x, height_at(x, z), z), wait = pt[1], stance = pt[2], look = pt[3]})
	var off := _man(route[0].at, "walker", "zornhauptmann")
	var of := off.get_node("Brain") as SniperFigure
	of.route = route
	of.speed = 1.3
	of.face = Vector3(0, 0, 1)
	named["officer"] = off
	# the Maxim's crew
	var gp := Vector3(MG_X, 0, fire_z(MG_X) + 1.3)
	gp.y = height_at(gp.x, gp.z)
	var gun := _maxim(Vector3(MG_X, height_at(MG_X, fire_z(MG_X) + 2.2) + 0.45, fire_z(MG_X) + 2.0))
	var g := _man(gp, "gunner")
	(g.get_node("Brain") as SniperFigure).high = gp
	named["gunner"] = g
	var lp := gp + Vector3(0.9, 0, -0.2)
	lp.y = height_at(lp.x, lp.z)
	var l := _man(lp, "loader")
	(l.get_node("Brain") as SniperFigure).high = lp
	named["loader"] = l
	_mg_muzzle = gun + Vector3(0, 0.05, 0.9)
	# their sniper behind the plate
	var sn := _man(_sniper_at, "sniper")
	var sf := sn.get_node("Brain") as SniperFigure
	sf.high = _sniper_at
	sf.low = _sniper_at + Vector3(0, 0, -0.15)
	sf.face = Vector3(0, 0, 1)
	named["sniper"] = sn


## Their Maxim on its sledge behind the horseshoe; returns the gun's position.
func _maxim(at: Vector3) -> Vector3:
	var iron := _pbr_mat("rusty_metal_04", 0.6)
	iron.albedo_color = Color(0.35, 0.36, 0.34)
	for part: Array in [[Vector3(0, 0, 0), Vector3(0.18, 0.2, 0.75)], [Vector3(0, 0.02, 0.55), Vector3(0.06, 0.06, 0.6)], [Vector3(0, 0.15, 0.2), Vector3(0.55, 0.45, 0.02)]]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = part[1]
		m.mesh = b
		m.material_override = iron
		m.position = at + part[0]
		add_child(m)
	return at


# --- running it ------------------------------------------------------------------
func begin() -> void:
	super.begin()
	_dawn(true)
	_flash_text("The Observation Tree. Their officer, the Maxim's crew, the runner, their sniper.\nEvery shot gives the tree away.")


## The dawn over the field (and the level's own light given back on leaving).
func _dawn(on: bool) -> void:
	if _game == null or not ("_world_env" in _game) or _game._world_env == null:
		return
	var we: WorldEnvironment = _game._world_env
	var sun: DirectionalLight3D = _game._sun
	if on:
		_saved = {env = we.environment, cam = we.camera_attributes, sun_c = sun.light_color, sun_e = sun.light_energy,
			sun_r = sun.global_rotation, sun_s = sun.shadow_enabled, sun_d = sun.directional_shadow_max_distance}
		var env := FrontAtmosphere.make_environment(1)
		env.fog_depth_begin = 70.0               # the mist lies low: across the field the line is to be seen
		env.fog_depth_end = 520.0
		env.fog_density = minf(env.fog_density, 0.6)
		we.environment = env
		we.camera_attributes = FrontAtmosphere.make_camera_attributes(1)
		FrontAtmosphere.setup_sun(sun, 1)
		sun.directional_shadow_max_distance = 260.0
	elif not _saved.is_empty():
		we.environment = _saved.env
		we.camera_attributes = _saved.cam
		sun.light_color = _saved.sun_c
		sun.light_energy = _saved.sun_e
		sun.global_rotation = _saved.sun_r
		sun.shadow_enabled = _saved.sun_s
		sun.directional_shadow_max_distance = _saved.sun_d
		_saved = {}


func _exit_tree() -> void:
	_dawn(false)


func _physics_process(delta: float) -> void:
	if player == null:
		return
	_t += delta
	exposure = maxf(exposure - delta * 0.05, 0.0)
	_waves(delta)
	_runner(delta)
	_mg(delta)
	_their_sniper(delta)
	_artillery(delta)
	_update_hud(delta)


## The rifle fired: the tree gives itself away a little (more for shots close together).
func _on_fired(_hit: Dictionary) -> void:
	exposure += 0.7 + (0.3 if _t - _last_shot < 4.0 else 0.0)
	_last_shot = _t
	# their heads go down along the line
	for e: Clown in enemies:
		if is_instance_valid(e) and not e.dead and e.global_position.distance_to(_aim_point()) < 25.0:
			var f := e.get_node_or_null("Brain") as SniperFigure
			if f:
				f.near_miss(Vector3.ZERO, 0.0)
func _aim_point() -> Vector3:
	var cam := player.camera
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position - cam.global_basis.z * 400.0, 1)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return h.position if not h.is_empty() else cam.global_position - cam.global_basis.z * 175.0


func _on_round(_hit: Dictionary) -> void:
	pass


## Ours going over: a wave at their wire every so often; their Maxim and
## their riflemen cut them down. With the gun's crew dead, some get through
## to their trench.
func _waves(delta: float) -> void:
	_wave_t -= delta
	if _wave_t > 0.0:
		return
	_wave_t = _rng.randf_range(WAVE_EVERY.x, WAVE_EVERY.y)
	waves += 1
	var cx := _rng.randf_range(-35.0, 35.0)
	for i in 7:
		var x := cx + _rng.randf_range(-16.0, 16.0)
		var start := Vector3(x, 0, _rng.randf_range(22.0, 30.0))
		start.y = height_at(start.x, start.z)
		var c := _man(start, "charger", "witzsoldat", "witzsoldat", false)
		var f := c.get_node("Brain") as SniperFigure
		f.speed = _rng.randf_range(3.4, 4.3)
		f.loop = false
		var gun_dead := _gun_silent()
		var end_z := fire_z(x) + 0.0 if gun_dead and _rng.randf() < 0.55 else WIRE_Z + _rng.randf_range(0.5, 2.5)
		var mid := Vector3(x + _rng.randf_range(-3.0, 3.0), 0, lerpf(start.z, end_z, 0.5))
		var end := Vector3(x + _rng.randf_range(-2.0, 2.0), 0, end_z)
		f.route = [{at = mid, wait = _rng.randf_range(0.0, 1.5), stance = 0.0}, {at = end, wait = 2.0, stance = 0.6}]
		c.add_to_group(&"sniper_chargers")
		_chargers.append(c)
	# whistles from behind the tree
	SfxSynth.play(self, "whistle_far", to_global(Vector3(cx, 4.0, 40.0)), 4.0, 1.0, 30.0, 300.0)
	# the dead of old waves are taken off when there get to be too many
	if _chargers.size() > 42:
		var old: Clown = _chargers.pop_front()
		if is_instance_valid(old):
			old.queue_free()


func figure_arrived(f: SniperFigure) -> void:
	if f.role == "charger" and absf(f.clown.position.z - fire_z(f.clown.position.x)) < 3.0 and not f.clown.dead:
		through += 1
		_flash_text("Some of ours are in their trench.")
		f.clown.queue_free()
	elif f.role == "runner" and not f.clown.dead:
		# the runner made it: their guns know a little more
		exposure += 0.8


func _gun_silent() -> bool:
	return not _alive("gunner") and not _alive("loader")


func _alive(role: String) -> bool:
	var c: Clown = named.get(role)
	return c != null and is_instance_valid(c) and not c.dead


## Their Maxim on our men in the open.
func _mg(delta: float) -> void:
	if _gun_silent():
		return
	_mg_t -= delta
	if _mg_t > 0.0:
		return
	if _mg_burst <= 0:
		_mg_target = null
		var best := INF
		for c: Clown in _chargers:
			if is_instance_valid(c) and not c.dead:
				var d := c.position.distance_to(_mg_muzzle)
				if d < best and d < 150.0:
					best = d
					_mg_target = c
		if _mg_target == null:
			_mg_t = 0.6
			return
		_mg_burst = _rng.randi_range(7, 13)
	_mg_burst -= 1
	_mg_t = 0.095 if _alive("gunner") else 0.16         # the loader on it alone: slower
	if not is_instance_valid(_mg_target) or _mg_target.dead:
		_mg_burst = 0
		return
	var from := to_global(_mg_muzzle)
	var at := _mg_target.global_position + Vector3.UP * _rng.randf_range(0.6, 1.5)
	var end := at + Vector3(_rng.randf_range(-1.2, 1.2), _rng.randf_range(-0.6, 0.4), _rng.randf_range(-1.2, 1.2))
	if _rng.randf() < 0.13:
		end = at
		var pb := _mg_target.bone_body(&"Chest")
		if pb:
			_mg_target.hit({collider = pb, position = pb.global_position, direction = (at - from).normalized(), damage = 70.0, impulse = 12.0,
				react = 70.0, heavy = false, can_dismember = false, shot_id = 3000000 + _rng.randi() % 100000, blood = 1.0,
				dist = from.distance_to(at), weapon = "Maxim", shooter = named.get("gunner")})
	_tracer(from, end)
	if _mg_burst % 3 == 0:
		SfxSynth.play(self, "mg_far", from, 2.0, _rng.randf_range(0.96, 1.04), 25.0, 400.0)


func _tracer(a: Vector3, b: Vector3) -> void:
	var im := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.75, 0.4)
	im.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	im.surface_add_vertex(a)
	im.surface_add_vertex(b)
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	mi.top_level = true
	add_child(mi)
	get_tree().create_timer(0.05).timeout.connect(mi.queue_free)


## A rifleman up on their step fires at our line (now and then at one of ours in the open).
func figure_fires(f: SniperFigure) -> void:
	var from := f.clown.muzzle_position()
	SfxSynth.play(self, "rifle_far", from, 3.0, _rng.randf_range(0.95, 1.05), 25.0, 400.0)
	for c: Clown in _chargers:
		if is_instance_valid(c) and not c.dead and _rng.randf() < 0.1:
			var pb := c.bone_body(&"Chest")
			if pb:
				c.hit({collider = pb, position = pb.global_position, direction = (pb.global_position - from).normalized(), damage = 62.0,
					impulse = 10.0, react = 62.0, heavy = false, can_dismember = false, shot_id = 3500000 + _rng.randi() % 100000,
					blood = 1.0, dist = from.distance_to(pb.global_position), weapon = "EnemyRifle", shooter = f.clown})
				_tracer(from, pb.global_position)
			break


## The signal runner: out of the support trench and across the open to the
## fire trench; back again later. The first is the named one; others follow.
func _runner(delta: float) -> void:
	if named.has("runner") and _alive("runner"):
		return
	_runner_t -= delta
	if _runner_t > 0.0:
		return
	_runner_t = _rng.randf_range(RUNNER_EVERY.x, RUNNER_EVERY.y)
	var x0 := _rng.randf_range(-45.0, 45.0)
	var x1 := x0 + _rng.randf_range(-14.0, 14.0)
	var start := Vector3(x0, 0, SUPPORT_Z)
	start.y = height_at(start.x, start.z)
	var c := _man(start, "runner")
	var f := c.get_node("Brain") as SniperFigure
	f.speed = _rng.randf_range(4.2, 5.0)
	# there and back, over and over, until he is stopped: across the open to
	# the fire trench, a while in it, out and back to the support line, a
	# while there (a runner who got there and stayed could never be the
	# named one done)
	var up := Vector3(x0, 0, SUPPORT_Z + 3.0)
	var down := Vector3(x1, 0, fire_z(x1) - 1.6)
	var into := Vector3(x1, 0, fire_z(x1) - 0.2)
	var home := Vector3(x0, 0, SUPPORT_Z)
	f.route = [{at = up, wait = 0.3, stance = 0.2}, {at = down, wait = 0.0, stance = 0.15},
		{at = into, wait = _rng.randf_range(18.0, 28.0), stance = 0.0},
		{at = down, wait = 0.4, stance = 0.2}, {at = up, wait = 0.0, stance = 0.15},
		{at = home, wait = _rng.randf_range(18.0, 28.0), stance = 0.0}]
	if not named.has("runner"):
		named["runner"] = c


## Their sniper: when the tree has given itself away, he comes up to the
## hole: a glint for a second and a half, then the round.
func _their_sniper(delta: float) -> void:
	var sn: Clown = named.get("sniper")
	if sn == null or not is_instance_valid(sn) or sn.dead:
		_glint.visible = false
		_glint_light.light_energy = 0.0
		return
	var f := sn.get_node("Brain") as SniperFigure
	_sniper_t -= delta
	if not f.aiming:
		_glint.visible = false
		_glint_light.light_energy = 0.0
		if _sniper_t <= 0.0 and exposure > 1.2 and f.hidden_for <= 0.0:
			f.aiming = true
			_sniper_aim = 1.6
		return
	_sniper_aim -= delta
	# the glint flickers with the morning sun on his glass
	_glint.visible = _sniper_aim > 0.0 and fmod(_t * 7.0, 1.0) > 0.25
	_glint_light.light_energy = 2.5 if _glint.visible else 0.0
	if _sniper_aim <= 0.0:
		sniper_shots += 1
		var from := to_global(_plate_hole)
		SfxSynth.play(self, "rifle_far", from, 6.0, 1.0, 30.0, 400.0)
		var at_slit := player.mount == rifle
		if at_slit and _rng.randf() < 0.55:
			player.take_damage(30.0, (player.camera.global_position - from).normalized())
			_flash_text("Their sniper has you.")
		else:
			SfxSynth.play(self, "crack", to_global(Vector3(0, PLAT + 1.6, -0.8)), -2.0, 1.4, 4.0, 20.0)
		f.aiming = false
		_sniper_t = _rng.randf_range(5.0, 9.0)


## Their guns: when the tree is given away (exposure), they range on it -
## 70 m, 45, 25, 10, then the tree. The hatch opens once they have your range.
func _artillery(delta: float) -> void:
	if ranging < 0:
		if exposure > 4.5:
			ranging = 0
			spotted = true
			_range_t = 2.0
			_flash_text("They've spotted the tree. Their guns are ranging.")
		return
	_range_t -= delta
	if _range_t > 0.0:
		return
	_range_t = RANGE_STEP
	if exposure < 1.5 and ranging > 0 and ranging < RANGING.size():
		ranging -= 1                          # they lose you a little
		return
	var dist: float = RANGING[ranging] if ranging < RANGING.size() else 0.0
	var a := _rng.randf_range(-0.5, 0.5)
	var at := Vector3(sin(a) * dist, 0, -cos(a) * dist + (0.0 if dist > 0.0 else 0.0))
	at.y = height_at(at.x, at.z)
	shells += 1
	SfxSynth.play(self, "whistle_far", to_global(at + Vector3.UP * 20.0), 2.0, 1.1, 20.0, 200.0)
	var g_at := to_global(at)
	get_tree().create_timer(1.1).timeout.connect(func() -> void:
		if is_inside_tree():
			Explosion.detonate(self, g_at, "shell"))
	if ranging >= RANGING.size():
		# the tree
		get_tree().create_timer(1.15).timeout.connect(func() -> void:
			if is_inside_tree() and player and not player.dead and player.in_event:
				player.take_damage(85.0, Vector3.UP)
				player.shake(1.0)
				_flash_text("The tree is hit."))
	else:
		ranging += 1
		if ranging == 2:
			_flash_text("Shells walking in. The hatch is open: get out.")
	_open_hatch()


func _open_hatch() -> void:
	if _opened:
		return
	if ranging >= 2 or NAMED.all(func(r: String) -> bool: return named_dead.has(r)):
		_opened = true
		complete(_result())


func enemy_died(c: Clown) -> void:
	var role := ""
	for r: String in named.keys():
		if named[r] == c:
			role = r
	if role != "" and not named_dead.has(role):
		named_dead[role] = true
		match role:
			"officer": _flash_text("Their officer is down.")
			"gunner": _flash_text("The gunner is down." + ("" if _alive("loader") else " The Maxim is silent."))
			"loader": _flash_text("The loader is down." + ("" if _alive("gunner") else " The Maxim is silent."))
			"runner": _flash_text("The runner is down. The message won't get through.")
			"sniper": _flash_text("Their sniper is down.")
		if NAMED.all(func(r: String) -> bool: return named_dead.has(r)):
			_flash_text("Targets down. Get out before their guns find the tree.")
			_open_hatch()
	else:
		extras += 1


func _result() -> Dictionary:
	var got := named_dead.size()
	var tier := ""
	var tickets := 0
	var heal := 0.0
	var upgrade := false
	if got >= 5:
		tier = "GOLD"; tickets = 15; heal = 999.0; upgrade = true
	elif got >= 4:
		tier = "SILVER"; tickets = 10; heal = 60.0; upgrade = true
	elif got >= 2:
		tier = "BRONZE"; tickets = 6; heal = 30.0
	tickets += extras / 2
	if not spotted:
		tickets += 5
	var line := "%s - %d of 5 targets%s%s" % [title, got, (" - " + tier) if tier != "" else "", "" if spotted else " - never spotted"]
	return {success = got >= 2, line = line, tickets = tickets, heal = heal, upgrade = upgrade, tier = tier}


# --- the HUD -----------------------------------------------------------------------
func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_list = Label.new()
	_list.position = Vector2(24, 78)            # under the game's own HUD line
	_list.add_theme_font_size_override("font_size", 17)
	_list.add_theme_color_override("font_color", Color(0.85, 0.82, 0.74))
	_list.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_hud.add_child(_list)
	_bar = ProgressBar.new()
	_bar.position = Vector2(24, 224)
	_bar.size = Vector2(220, 12)
	_bar.max_value = 4.0
	_bar.show_percentage = false
	_hud.add_child(_bar)
	_flash = Label.new()
	_flash.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_flash.offset_top = 470                    # under the slit, clear of the targets list
	_flash.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_flash.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_flash.add_theme_font_size_override("font_size", 22)
	_flash.add_theme_color_override("font_color", Color(0.95, 0.88, 0.7))
	_flash.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_hud.add_child(_flash)


func _update_hud(delta: float) -> void:
	var lines := ["TARGETS"]
	for pair: Array in [["officer", "Their officer"], ["gunner", "Maxim gunner"], ["loader", "Maxim loader"], ["runner", "Signal runner"], ["sniper", "Their sniper"]]:
		lines.append(("[X] " if named_dead.has(pair[0]) else "[ ] ") + pair[1])
	lines.append("")
	lines.append("SPOTTED" if ranging >= 0 else "Seen")
	_list.text = "\n".join(lines)
	_bar.value = minf(exposure, 4.0)
	_flash_t -= delta
	_flash.modulate.a = clampf(_flash_t, 0.0, 1.0)


func _flash_text(t: String) -> void:
	if _flash == null:
		return
	_flash.text = t
	_flash_t = 4.0
