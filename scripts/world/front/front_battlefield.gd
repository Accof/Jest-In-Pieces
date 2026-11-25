class_name FrontBattlefield
extends Node3D
## (experimental/battle, 25 Nov 2026) The battlefield Andrew's Battlefield 1
## clip shows, laid over the Drowned Front's field: tall shattered trees on
## every skyline, fallen trunks, the ground strewn with clods and stones, a
## ruined farm and a windmill on the horizon, wrecked tanks sunk in the mud,
## observation balloons on their tethers, biplanes crossing now and then,
## and black smoke standing up from fires out on the field. Built by
## FrontArt after its own dressing; nothing here has collision (the routes,
## the cover and the fairness of M3-M13 stand), and all of it is batched
## into a handful of MultiMeshes. FRONT_BATTLEFIELD=0 builds none of it.

const TREES_FIELD := 26          ## shattered trees out on No Man's Land
const TREES_SKYLINE := 90        ## beyond their line and on the flanks
const LOGS := 26
const CLODS := 2600
const STONES := 900
const BALLOONS := 4
const PLANE_EVERY := Vector2(35.0, 80.0)
const SMOKE_FIRES := 4           ## burning on the field, black smoke over them
const TRACER_EVERY := Vector2(2.5, 7.0)   ## a burst of tracer across the field, high and wide of the player
const TRACER_CLEAR := 12.0       ## never closer to the player's head than this
const EMBERS := 40               ## smouldering bits in the trenches and on the field

var art: FrontArt
var maze: FrontMaze
var rng := RandomNumberGenerator.new()
var z_near := 0.0                ## their fire trench's front (the field's far edge)
var z_far := 0.0                 ## ours
var width := 0.0
# counters (tests)
var trees := 0
var logs := 0
var clods := 0
var ruins := 0
var tanks := 0
var balloons := 0
var planes_flown := 0
var fires := 0
var tracer_bursts := 0
var embers := 0
var _tracers: Array = []         ## [mesh, from, vel, life]
var _tracer_t := 4.0
var _tracer_mat: StandardMaterial3D

var _mm := {}                    ## key -> {mesh, mat, xfs}
var _balloons: Array[Node3D] = []
var _planes: Array[Dictionary] = []
var _plane_t := 12.0
var _t := 0.0


static func enabled() -> bool:
	return OS.get_environment("FRONT_BATTLEFIELD") != "0"


func setup(a: FrontArt, m: FrontMaze, seed_: int) -> void:
	art = a
	maze = m
	rng.seed = seed_
	width = m.w * m.cell
	z_near = (m.their_row0 + TrenchMaze.GRID_D - 1 - TrenchMaze.FIRE_ROW) * m.cell
	z_far = (m.our_row0 + TrenchMaze.FIRE_ROW) * m.cell
	_plane_t = rng.randf_range(8.0, 20.0)
	var bark := _bark()
	var earth := art._mat("mud_churned", 1.2)
	var stone := _stone()
	_trees(bark)
	_logs(bark)
	_clods(earth, stone)
	_farm(stone)
	_windmill(bark)
	_tanks()
	_flush()
	_balloons_up()
	_fires()
	_embers()


# --- materials -------------------------------------------------------------------------------
func _bark() -> Material:
	# the scanned rough wood, darkened to the burnt grey-black of shelled timber
	var m := art._mat("timber", 1.0)
	if m is ShaderMaterial:
		var d := (m as ShaderMaterial).duplicate() as ShaderMaterial
		return d
	return art._plain("bf_bark", Color(0.1, 0.095, 0.09), 0.92)


func _stone() -> Material:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/pbr_object.gdshader")
	sm.set_shader_parameter("albedo_tex", TrenchArt.pbr("rocks_ground_08", "diff"))
	sm.set_shader_parameter("normal_tex", TrenchArt.pbr("rocks_ground_08", "nor_gl"))
	sm.set_shader_parameter("ard_tex", TrenchArt.pbr("rocks_ground_08", "ard"))
	sm.set_shader_parameter("noise_tex", TrenchArt.tex("noise"))
	return sm


# --- helpers ---------------------------------------------------------------------------------
func _add(key: String, mesh: Mesh, mat: Material, xf: Transform3D) -> void:
	if not _mm.has(key):
		_mm[key] = {mesh = mesh, mat = mat, xfs = []}
	_mm[key].xfs.append(xf)


func _box(key: String, mat: Material, centre: Vector3, b: Basis, size: Vector3) -> void:
	if not _mm.has(key):
		var bm := BoxMesh.new()
		bm.size = Vector3.ONE
		_mm[key] = {mesh = bm, mat = mat, xfs = []}
	_mm[key].xfs.append(Transform3D(b.scaled_local(size), centre))


func _flush() -> void:
	for key: String in _mm:
		var e: Dictionary = _mm[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = e.mesh
		mm.instance_count = e.xfs.size()
		for i in e.xfs.size():
			mm.set_instance_transform(i, e.xfs[i])
		var mi := MultiMeshInstance3D.new()
		mi.name = "bf_" + key
		mi.multimesh = mm
		mi.material_override = e.mat
		# the small stuff casts no shadow (it is nothing in this haze and costs a draw per split)
		if key.begins_with("clod") or key.begins_with("stone") or key.begins_with("rubble") or key.begins_with("splinter"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	_mm.clear()


func _h(x: float, z: float) -> float:
	return art.height_at(x, z)


## Not in a trench and not on a ramp or a route cell (things stand on the field only).
func _clear_of_trench(p: Vector3, margin := 1.5) -> bool:
	if p.x < -2.0 or p.x > width + 2.0 or p.z < -2.0 or p.z > maze.d * maze.cell + 2.0:
		return true
	for dx in [-margin, 0.0, margin]:
		for dz in [-margin, 0.0, margin]:
			if maze.open_cells.has(maze.cell_of(p + Vector3(dx, 0, dz))):
				return false
	return true


## A unit cylinder tapering to `top` of its base radius (one mesh per taper).
func _taper(top: float, segs := 7) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.5 * top
	c.bottom_radius = 0.5
	c.height = 1.0
	c.radial_segments = segs
	c.rings = 1
	return c


## An irregular lump: a low sphere pushed about by noise (one of a few variants).
func _lump(seed_: int, flat := 0.6, rough := 0.35) -> ArrayMesh:
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 8
	sm.rings = 5
	var arr := sm.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nz := FastNoiseLite.new()
	nz.seed = seed_
	nz.frequency = 1.8
	for i in v.size():
		var q := v[i]
		var k := 1.0 + nz.get_noise_3dv(q * 2.0) * rough * 2.0
		q *= k
		q.y *= flat
		v[i] = q
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = null
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var st := SurfaceTool.new()
	st.create_from(am, 0)
	st.generate_normals()
	return st.commit()


# --- trees ----------------------------------------------------------------------------------
func _trees(bark: Material) -> void:
	var tapers := [_taper(0.55), _taper(0.4), _taper(0.25)]
	# out on the field: fewer, nearer, some quite tall
	for i in TREES_FIELD:
		for _try in 8:
			var p := Vector3(rng.randf_range(-10.0, width + 10.0), 0, rng.randf_range(z_near + 6.0, z_far - 6.0))
			if _clear_of_trench(p, 2.5):
				_tree(p, bark, tapers, rng.randf_range(4.0, 12.0))
				break
	# the skyline: beyond their line, and down both flanks
	for i in TREES_SKYLINE:
		var p := Vector3.ZERO
		var r := rng.randf()
		if r < 0.55:
			p = Vector3(rng.randf_range(-80.0, width + 80.0), 0, rng.randf_range(z_near - 160.0, z_near - 25.0))
		elif r < 0.8:
			p = Vector3(rng.randf_range(-90.0, -15.0), 0, rng.randf_range(z_near - 60.0, z_far + 40.0))
		else:
			p = Vector3(rng.randf_range(width + 15.0, width + 90.0), 0, rng.randf_range(z_near - 60.0, z_far + 40.0))
		if _clear_of_trench(p, 2.5):
			_tree(p, bark, tapers, rng.randf_range(6.0, 17.0))


## A tree the shells have had: a tall straight trunk, the crown gone, the
## top split into splinters, a few bare limbs reaching up, some snapped.
func _tree(p: Vector3, bark: Material, tapers: Array, h: float) -> void:
	trees += 1
	p.y = _h(p.x, p.z) - 0.3
	var lean := Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.0, 0.14))
	var r := clampf(h * rng.randf_range(0.018, 0.028), 0.12, 0.42)
	var k := rng.randi_range(0, 2)
	var top_r: float = r * [0.55, 0.4, 0.25][k]
	_add("trunk_%d" % k, tapers[k], bark, Transform3D(lean.scaled_local(Vector3(r * 2.0, h, r * 2.0)), p + lean * Vector3.UP * h * 0.5))
	var crown := p + lean * Vector3.UP * h
	# splinters standing up off the break
	for s in rng.randi_range(3, 6):
		var a := rng.randf() * TAU
		var dir := (lean * Vector3(cos(a) * rng.randf_range(0.1, 0.45), 1.0, sin(a) * rng.randf_range(0.1, 0.45))).normalized()
		var length := rng.randf_range(0.4, 1.6) * clampf(h / 10.0, 0.6, 1.3)
		var w := top_r * rng.randf_range(0.5, 0.9)
		_box("splinter", bark, crown + dir * length * 0.45 + lean * Vector3(cos(a), 0, sin(a)) * top_r * 0.4, Basis.looking_at(dir, Vector3.RIGHT if absf(dir.y) > 0.9 else Vector3.UP), Vector3(w, w * 0.6, length))
	# a few bare limbs, reaching up and out from the upper trunk
	for b in rng.randi_range(0, 4):
		var at := p + lean * Vector3.UP * h * rng.randf_range(0.45, 0.9)
		var a := rng.randf() * TAU
		var dir := (lean * Vector3(cos(a), rng.randf_range(0.5, 1.4), sin(a))).normalized()
		var length := rng.randf_range(0.8, 3.2) * clampf(h / 10.0, 0.5, 1.2)
		var br := r * rng.randf_range(0.18, 0.32)
		_add("limb", tapers[2], bark, Transform3D(Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis().scaled(Vector3(br * 2.0, length, br * 2.0)), at + dir * length * 0.5))
		# a twig or two off the limb
		if rng.randf() < 0.6:
			var tip := at + dir * length * rng.randf_range(0.5, 0.9)
			var d2 := (dir + Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(0.2, 0.8), rng.randf_range(-0.8, 0.8))).normalized()
			var l2 := length * rng.randf_range(0.3, 0.6)
			_add("limb", tapers[2], bark, Transform3D(Basis.looking_at(d2, Vector3.UP if absf(d2.y) < 0.95 else Vector3.RIGHT) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis().scaled(Vector3(br, l2, br)), tip + d2 * l2 * 0.5))


func _logs(bark: Material) -> void:
	var log_mesh := _taper(0.8, 8)
	for i in LOGS:
		for _try in 8:
			var p := Vector3(rng.randf_range(-6.0, width + 6.0), 0, rng.randf_range(z_near + 4.0, z_far - 4.0))
			if not _clear_of_trench(p, 3.0):
				continue
			logs += 1
			var length := rng.randf_range(2.5, 8.0)
			var r := rng.randf_range(0.12, 0.3)
			var yaw := rng.randf() * TAU
			var d := Vector3(cos(yaw), 0, sin(yaw))
			var a := p - d * length * 0.5
			var b := p + d * length * 0.5
			a.y = _h(a.x, a.z) + r * 0.4
			b.y = _h(b.x, b.z) + r * 0.4
			var axis := (b - a).normalized()
			var basis := Basis.looking_at(axis, Vector3.UP) * Basis(Vector3.RIGHT, -PI * 0.5)
			_add("log", log_mesh, bark, Transform3D(basis * Basis().scaled(Vector3(r * 2.0, length, r * 2.0)), (a + b) * 0.5))
			# the root plate, torn up with its earth
			if rng.randf() < 0.35:
				var plate := basis * Basis().scaled(Vector3(r * 5.0, 0.25, r * 5.0))
				_add("rootplate", _lump(77, 0.5, 0.5), art._mat("mud_churned", 1.2), Transform3D(plate, a + Vector3.UP * r * 1.5))
			break


# --- the ground's litter ---------------------------------------------------------------------
func _clods(earth: Material, stone: Material) -> void:
	var lumps := [_lump(11), _lump(23, 0.5, 0.45), _lump(37, 0.7, 0.3)]
	var rocks := [_lump(51, 0.55, 0.5), _lump(63, 0.45, 0.4)]
	var placed := 0
	var tries := 0
	while placed < CLODS and tries < CLODS * 3:
		tries += 1
		var p := Vector3(rng.randf_range(-12.0, width + 12.0), 0, rng.randf_range(z_near - 4.0, z_far + 2.0))
		# thickest on our side of the field (where the player looks from), and round the shell holes
		if rng.randf() < 0.35 and p.z < (z_near + z_far) * 0.5:
			continue
		if not _clear_of_trench(p, 1.0):
			continue
		placed += 1
		var s := pow(rng.randf(), 2.2) * 0.42 + 0.06
		p.y = _h(p.x, p.z) + s * 0.12
		var b := Basis(Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 1), rng.randf_range(-1, 1)).normalized(), rng.randf() * TAU)
		var k := rng.randi_range(0, 2)
		_add("clod_%d" % k, lumps[k], earth, Transform3D(b.scaled_local(Vector3(s, s, s) * Vector3(rng.randf_range(0.8, 1.3), 1.0, rng.randf_range(0.8, 1.3))), p))
	clods = placed
	for i in STONES:
		var p := Vector3(rng.randf_range(-12.0, width + 12.0), 0, rng.randf_range(z_near - 4.0, z_far + 2.0))
		if not _clear_of_trench(p, 1.0):
			continue
		var s := pow(rng.randf(), 2.5) * 0.3 + 0.05
		p.y = _h(p.x, p.z) + s * 0.1
		var k := rng.randi_range(0, 1)
		_add("stone_%d" % k, rocks[k], stone, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3.ONE * s), p))


# --- landmarks -------------------------------------------------------------------------------
## A farm the war went through: three walls of a house with the windows
## blown out, a gable end, a barn wall, heaps of rubble round them.
func _farm(stone: Material) -> void:
	var plaster := art._plain("bf_plaster", Color(0.34, 0.33, 0.31), 0.95)
	for f in 2:
		ruins += 1
		var c := Vector3(rng.randf_range(width * 0.15, width * 0.85) + (-55.0 if f == 0 else 45.0), 0, z_near - rng.randf_range(35.0, 90.0) * (1.0 + f * 0.6))
		c.y = _h(c.x, c.z)
		var yaw := Basis(Vector3.UP, rng.randf_range(-0.6, 0.6))
		var house := Vector2(rng.randf_range(9.0, 14.0), rng.randf_range(7.0, 10.0))
		var wall_h := rng.randf_range(5.0, 7.5)
		# four walls; one mostly gone; each broken to a ragged top with window holes
		for side in 4:
			var along := Vector3.RIGHT if side % 2 == 0 else Vector3.BACK
			var length := house.x if side % 2 == 0 else house.y
			var off := Vector3(0, 0, house.y * 0.5 * (1 if side == 0 else -1)) if side % 2 == 0 else Vector3(house.x * 0.5 * (1 if side == 1 else -1), 0, 0)
			var keep := 0.15 if side == 3 else 1.0
			var n := int(length / 0.9)
			for k in n:
				var t := (k + 0.5) / n
				var col_h := wall_h * clampf(1.0 - absf(t - rng.randf_range(0.2, 0.8)) * rng.randf_range(0.6, 1.6), 0.15, 1.0) * keep
				if side == 3 and rng.randf() < 0.6:
					continue
				var window := (k % 4 == 2) and col_h > 3.2
				var x0 := along * (t - 0.5) * length + off
				if window:
					_box("ruin_wall", plaster, c + yaw * (x0 + Vector3.UP * 0.6), yaw, Vector3(0.95, 1.2, 0.5) if side % 2 == 0 else Vector3(0.5, 1.2, 0.95))
					_box("ruin_wall", plaster, c + yaw * (x0 + Vector3.UP * (2.6 + (col_h - 2.6) * 0.5)), yaw, (Vector3(0.95, col_h - 2.6, 0.5) if side % 2 == 0 else Vector3(0.5, col_h - 2.6, 0.95)))
				else:
					_box("ruin_wall", plaster, c + yaw * (x0 + Vector3.UP * col_h * 0.5), yaw, Vector3(0.95, col_h, 0.5) if side % 2 == 0 else Vector3(0.5, col_h, 0.95))
		# the gable on one end, if that wall stood
		for k in 5:
			var w := house.y * (1.0 - k / 5.0)
			_box("ruin_wall", plaster, c + yaw * Vector3(house.x * 0.5, wall_h + k * 0.7 + 0.35, 0), yaw, Vector3(0.5, 0.7, w * rng.randf_range(0.6, 1.0)))
		_rubble(c, yaw, house.length() * 0.7, stone, 60)
		# a scorched beam or two leaning out
		for k in 3:
			var b := yaw * Basis(Vector3.FORWARD, rng.randf_range(0.5, 1.1)) * Basis(Vector3.UP, rng.randf() * TAU)
			_box("ruin_beam", art._plain("bf_charred", Color(0.06, 0.055, 0.05), 0.9), c + yaw * Vector3(rng.randf_range(-3, 3), 2.0, rng.randf_range(-2, 2)), b, Vector3(0.25, 5.0, 0.25))


func _rubble(c: Vector3, yaw: Basis, r: float, stone: Material, n: int) -> void:
	var lump := _lump(91, 0.5, 0.5)
	for i in n:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * r
		var p := c + Vector3(cos(a), 0, sin(a)) * d
		p.y = _h(p.x, p.z)
		var s := rng.randf_range(0.5, 2.4) * (1.0 - d / r * 0.6)
		_add("rubble", lump, stone, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3(s * 1.4, s * 0.6, s)), p + Vector3.UP * s * 0.1))


## A windmill far off over their side: a tapering tower, its cap, the sails
## (one of them broken off).
func _windmill(wood: Material) -> void:
	var p := Vector3(width * rng.randf_range(0.2, 0.8), 0, z_near - rng.randf_range(170.0, 240.0))
	p.y = _h(p.x, p.z) if absf(p.z) < 400.0 else 0.0
	var plaster := art._plain("bf_plaster_far", Color(0.3, 0.29, 0.28), 0.95)
	var tower := _taper(0.7, 10)
	_add("mill_tower", tower, plaster, Transform3D(Basis().scaled(Vector3(6.5, 14.0, 6.5)), p + Vector3.UP * 7.0))
	var cap := SphereMesh.new()
	cap.radius = 2.6
	cap.height = 3.6
	cap.radial_segments = 10
	cap.rings = 5
	_add("mill_cap", cap, wood, Transform3D(Basis(), p + Vector3.UP * 14.5))
	var hub := p + Vector3.UP * 14.2 + Vector3(0, 0, 3.0)
	var spin := rng.randf() * TAU
	for k in 4:
		if k == 2:
			continue                                   # that one is gone
		var a := spin + k * PI * 0.5
		var dir := Vector3(cos(a), sin(a), 0)
		var length := 9.0 if k != 3 else 5.0
		_box("mill_sail", wood, hub + dir * length * 0.5, Basis(Vector3.BACK, a), Vector3(length, 1.7, 0.15))


## A tank of 1916 that got no further: the rhomboid hull, its sponsons,
## tilted, its nose in a shell hole, rusting.
func _tanks() -> void:
	var rust := ShaderMaterial.new()
	rust.shader = load("res://shaders/pbr_object.gdshader")
	rust.set_shader_parameter("albedo_tex", TrenchArt.pbr("rusty_metal_04", "diff"))
	rust.set_shader_parameter("normal_tex", TrenchArt.pbr("rusty_metal_04", "nor_gl"))
	rust.set_shader_parameter("ard_tex", TrenchArt.pbr("rusty_metal_04", "ard"))
	rust.set_shader_parameter("noise_tex", TrenchArt.tex("noise"))
	var hull := _rhomboid()
	for k in 2:
		var p := Vector3.ZERO
		for _try in 12:
			p = Vector3(rng.randf_range(width * 0.2, width * 0.8), 0, lerpf(z_near, z_far, rng.randf_range(0.3, 0.6)) if k == 0 else z_near - rng.randf_range(30.0, 70.0))
			if _clear_of_trench(p, 5.0):
				break
		tanks += 1
		p.y = _h(p.x, p.z) - 0.6
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.15)) * Basis(Vector3.FORWARD, rng.randf_range(-0.12, 0.12))
		_add("tank_hull", hull, rust, Transform3D(b, p))
		for side in [-1.0, 1.0]:
			_box("tank_sponson", rust, p + b * Vector3(side * 2.05, 1.15, 0.2), b, Vector3(0.7, 1.2, 2.4))
			var gun := CylinderMesh.new()
			gun.top_radius = 0.06
			gun.bottom_radius = 0.08
			gun.height = 1.4
			gun.radial_segments = 6
			_add("tank_gun", gun, rust, Transform3D(b * Basis(Vector3.FORWARD, side * PI * 0.5) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)), p + b * Vector3(side * 2.9, 1.25, 0.6)))
		_box("tank_cab", rust, p + b * Vector3(0, 2.35, 1.6), b, Vector3(1.5, 0.6, 1.2))


## The hull of a Mark IV: the rhomboid side, extruded across the tank.
func _rhomboid() -> ArrayMesh:
	# the side profile in (z along the tank, y up), metres
	var prof := PackedVector2Array([Vector2(-4.0, 0.2), Vector2(-3.2, -0.2), Vector2(3.0, -0.2), Vector2(4.2, 1.4), Vector2(3.6, 2.4), Vector2(-3.4, 2.4), Vector2(-4.2, 1.4)])
	var half := 1.7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := prof.size()
	# the two sides (fan)
	for side in [-1.0, 1.0]:
		for i in range(1, n - 1):
			var a := prof[0]
			var b := prof[i]
			var c := prof[i + 1]
			var pts := [Vector3(side * half, a.y, a.x), Vector3(side * half, b.y, b.x), Vector3(side * half, c.y, c.x)]
			if side < 0:
				pts.reverse()
			for q in pts:
				st.add_vertex(q)
	# the band round the outside
	for i in n:
		var a := prof[i]
		var b := prof[(i + 1) % n]
		var q0 := Vector3(-half, a.y, a.x)
		var q1 := Vector3(half, a.y, a.x)
		var q2 := Vector3(half, b.y, b.x)
		var q3 := Vector3(-half, b.y, b.x)
		for q in [q0, q2, q1, q0, q3, q2]:
			st.add_vertex(q)
	st.generate_normals()
	return st.commit()


# --- in the sky ------------------------------------------------------------------------------
func _balloons_up() -> void:
	var mat := art._plain("bf_balloon", Color(0.36, 0.36, 0.34), 0.75)
	var body := CapsuleMesh.new()
	body.radius = 4.0
	body.height = 17.0
	body.radial_segments = 12
	body.rings = 4
	var fin := BoxMesh.new()
	fin.size = Vector3(0.2, 3.6, 3.0)
	for i in BALLOONS:
		balloons += 1
		var behind := i % 2 == 0
		var at := Vector3(rng.randf_range(-60.0, width + 60.0), rng.randf_range(70.0, 130.0), (z_near - rng.randf_range(160.0, 320.0)) if behind else (z_far + rng.randf_range(150.0, 260.0)))
		var root := Node3D.new()
		root.name = "Balloon%d" % i
		root.position = at
		add_child(root)
		var b := MeshInstance3D.new()
		b.mesh = body
		b.material_override = mat
		b.rotation = Vector3(PI * 0.5, 0, 0)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(b)
		for k in 3:
			var f := MeshInstance3D.new()
			f.mesh = fin
			f.material_override = mat
			f.position = Vector3(0, 0, 7.5)
			f.rotation = Vector3(0, 0, k * TAU / 3.0)
			f.translate_object_local(Vector3(0, 3.2, 0))
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(f)
		root.rotation.y = rng.randf_range(-0.4, 0.4) + (PI if not behind else 0.0)
		root.set_meta(&"phase", rng.randf() * TAU)
		root.set_meta(&"base", at)
		_balloons.append(root)
		# the tether, down toward the ground behind the lines
		var im := ImmediateMesh.new()
		im.surface_begin(Mesh.PRIMITIVE_LINES)
		im.surface_add_vertex(at - Vector3.UP * 4.0)
		im.surface_add_vertex(Vector3(at.x + rng.randf_range(-20, 20), 0.0, at.z + rng.randf_range(-20, 20)))
		im.surface_end()
		var line := MeshInstance3D.new()
		line.mesh = im
		line.material_override = art._plain("bf_tether", Color(0.2, 0.2, 0.2), 0.9)
		add_child(line)


func _plane_mesh() -> Node3D:
	var root := Node3D.new()
	var dark := art._plain("bf_plane", Color(0.16, 0.16, 0.15), 0.8)
	var pieces := [[Vector3(0, 0, 0), Vector3(0.9, 0.9, 6.2)], [Vector3(0, 0.55, -0.8), Vector3(9.5, 0.12, 1.5)], [Vector3(0, -0.45, -0.7), Vector3(9.0, 0.12, 1.4)],
			[Vector3(0, 0.1, 2.9), Vector3(3.0, 0.1, 0.9)], [Vector3(0, 0.6, 2.9), Vector3(0.1, 1.1, 0.9)]]
	for pc: Array in pieces:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = pc[1]
		m.mesh = bm
		m.material_override = dark
		m.position = pc[0]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(m)
	return root


func _fly_plane() -> void:
	planes_flown += 1
	var plane := _plane_mesh()
	add_child(plane)
	var y := rng.randf_range(55.0, 110.0)
	var across := rng.randf() < 0.6
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var mid_z := (z_near + z_far) * 0.5
	if across:
		var z := mid_z + rng.randf_range(-80.0, 80.0)
		a = Vector3(-450.0, y, z)
		b = Vector3(width + 450.0, y + rng.randf_range(-15, 15), z + rng.randf_range(-120, 120))
	else:
		var x := width * 0.5 + rng.randf_range(-60.0, 60.0)
		a = Vector3(x, y, z_near - 450.0)
		b = Vector3(x + rng.randf_range(-150, 150), y, z_far + 450.0)
	if rng.randf() < 0.5:
		var t := a
		a = b
		b = t
	plane.position = a
	plane.look_at(b, Vector3.UP)
	plane.rotate_object_local(Vector3.UP, PI)
	var speed := rng.randf_range(32.0, 45.0)
	var dur := a.distance_to(b) / speed
	var e := {node = plane, a = a, b = b, t = 0.0, dur = dur, bank = rng.randf_range(-0.15, 0.15)}
	# the engine: a looping drone that rides with it
	var st := SfxSynth.stream("plane_drone")
	if st:
		var p := AudioStreamPlayer3D.new()
		SfxSynth.air(p)
		p.stream = st
		p.unit_size = 40.0
		p.max_distance = 600.0
		p.volume_db = 2.0
		p.pitch_scale = rng.randf_range(0.9, 1.1)
		plane.add_child(p)
		p.play()
	_planes.append(e)


# --- fires and smoke on the field ----------------------------------------------------------
func _fires() -> void:
	var col_mat := StandardMaterial3D.new()
	col_mat.albedo_texture = load("res://art/level/fx_billow.png")
	col_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	col_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	col_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	col_mat.vertex_color_use_as_albedo = true
	col_mat.disable_receive_shadows = true
	var fire_mat := StandardMaterial3D.new()
	fire_mat.albedo_texture = load("res://art/level/fx_fire.png")
	fire_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fire_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fire_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	fire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire_mat.vertex_color_use_as_albedo = true
	fire_mat.disable_fog = true
	fire_mat.albedo_color = Color(1.0, 0.85, 0.7)
	for i in SMOKE_FIRES:
		var p := Vector3.ZERO
		for _try in 12:
			var far := i >= 2
			p = Vector3(rng.randf_range(-30.0, width + 30.0), 0, rng.randf_range(z_near - 60.0, z_near + 10.0) if far else lerpf(z_near, z_far, rng.randf_range(0.2, 0.55)))
			if _clear_of_trench(p, 4.0):
				break
		fires += 1
		p.y = _h(p.x, p.z)
		add_child(TrenchArt.make_column(col_mat, p - Vector3.UP * 0.5, rng.randf_range(0.45, 0.85), rng.randf_range(0.035, 0.06), rng.randf()))
		add_child(_flames(fire_mat, p, rng.randf_range(0.9, 1.6)))
		# a light that flickers on the near ones (by day only a little)
		if i < 2:
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.55, 0.25)
			l.light_energy = 2.5
			l.omni_range = 9.0
			l.shadow_enabled = false
			l.position = p + Vector3.UP * 1.0
			l.set_meta(&"flicker", rng.randf() * TAU)
			add_child(l)
		var crackle := SfxSynth.stream("fire_loop")
		if crackle:
			var a := AudioStreamPlayer3D.new()
			SfxSynth.air(a)
			a.stream = crackle
			a.volume_db = -6.0
			a.unit_size = 3.0
			a.max_distance = 24.0
			a.position = p + Vector3.UP * 0.5
			add_child(a)
			a.play(rng.randf() * 2.0)


func _flames(mat: Material, at: Vector3, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 1.6 * size
	q.material = mat
	p.mesh = q
	p.amount = 22
	p.lifetime = 0.9
	p.preprocess = 2.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.7 * size
	p.direction = Vector3(0, 1, 0)
	p.spread = 15.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.2
	p.gravity = Vector3(0, 1.2, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.6))
	curve.add_point(Vector2(0.3, 1.0))
	curve.add_point(Vector2(1, 0.1))
	p.scale_amount_curve = curve
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.6, 0.25, 0.0))
	g.add_point(0.15, Color(1.0, 0.55, 0.2, 0.9))
	g.add_point(0.6, Color(0.9, 0.3, 0.08, 0.6))
	g.set_color(g.get_point_count() - 1, Color(0.3, 0.1, 0.05, 0.0))
	p.color_ramp = g
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.position = at + Vector3.UP * 0.2
	p.emitting = true
	return p


## Tracer: a burst of five to twelve rounds from somewhere on their line,
## every fourth one lit, streaking across the field at a height and well
## wide of wherever the player is (they are the war, not a threat).
func _tracer_burst() -> void:
	var pl := get_tree().get_first_node_in_group(&"player") as Node3D
	var pp := pl.global_position if pl else Vector3(width * 0.5, 0, z_far)
	if _tracer_mat == null:
		_tracer_mat = StandardMaterial3D.new()
		_tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_tracer_mat.albedo_color = Color(1.0, 0.72, 0.4)
		_tracer_mat.emission_enabled = true
		_tracer_mat.emission = Color(1.0, 0.6, 0.25)
		_tracer_mat.emission_energy_multiplier = 9.0
		_tracer_mat.disable_fog = true
	var ours := rng.randf() < 0.3                       # now and then ours, going the other way
	var from := Vector3(rng.randf_range(-20.0, width + 20.0), 0, (z_near - rng.randf_range(2.0, 30.0)) if not ours else (z_far + rng.randf_range(1.0, 10.0)))
	from.y = _h(from.x, from.z) + 1.0
	var to := Vector3(rng.randf_range(-30.0, width + 30.0), 0, z_far + 30.0 if not ours else z_near - 60.0)
	to.y = from.y + rng.randf_range(1.5, 7.0)
	# keep the whole line well wide of the player's head
	var dir := (to - from).normalized()
	var head := pp + Vector3.UP * 1.6
	var closest := from + dir * clampf((head - from).dot(dir), 0.0, from.distance_to(to))
	if closest.distance_to(head) < TRACER_CLEAR:
		var side := (head - closest)
		side.y = 0.0
		to -= side.normalized() * (TRACER_CLEAR + 4.0) * 2.0 if side.length() > 0.01 else Vector3(TRACER_CLEAR * 2.0, 0, 0)
		dir = (to - from).normalized()
	tracer_bursts += 1
	var n := rng.randi_range(5, 12)
	for i in n:
		if i % 3 != 0:
			continue
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.05, 0.05, 4.5)
		m.mesh = bm
		m.material_override = _tracer_mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		var jitter := Vector3(rng.randf_range(-0.02, 0.02), rng.randf_range(-0.01, 0.03), rng.randf_range(-0.02, 0.02))
		var d2 := (dir + jitter).normalized()
		m.position = from
		m.look_at(from + d2, Vector3.UP)
		_tracers.append([m, from, d2 * rng.randf_range(260.0, 320.0), 0.0, -i * 0.11, from.distance_to(to) / 280.0])


## Embers: smouldering bits glowing on the floors and the field, a spark
## lifting off now and then.
func _embers() -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.45, 0.12)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.4, 0.1)
	mat.emission_energy_multiplier = 3.0
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var cells: Array = maze.open_cells.keys()
	for i in EMBERS:
		var p := Vector3.ZERO
		if i < EMBERS / 2 and not cells.is_empty():
			var c: Vector2i = cells[rng.randi_range(0, cells.size() - 1)]
			p = maze.cell_center(c) + Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8))
			p.y = maze.floor_height(p) + 0.03
		else:
			p = Vector3(rng.randf_range(0.0, width), 0, rng.randf_range(z_near, z_far))
			p.y = _h(p.x, p.z) + 0.03
		embers += 1
		var e := CPUParticles3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 0.05
		q.material = mat
		e.mesh = q
		e.amount = 6
		e.lifetime = 2.5
		e.preprocess = 2.0
		e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		e.emission_box_extents = Vector3(0.25, 0.01, 0.25)
		e.direction = Vector3.UP
		e.spread = 25.0
		e.initial_velocity_min = 0.0
		e.initial_velocity_max = 0.35
		e.gravity = Vector3(0.1, 0.15, 0.0)
		e.scale_amount_min = 0.5
		e.scale_amount_max = 1.3
		var g := Gradient.new()
		g.set_color(0, Color(1.0, 0.5, 0.15, 0.0))
		g.add_point(0.1, Color(1.0, 0.55, 0.2, 1.0))
		g.add_point(0.7, Color(0.9, 0.25, 0.05, 0.7))
		g.set_color(g.get_point_count() - 1, Color(0.3, 0.05, 0.0, 0.0))
		e.color_ramp = g
		e.position = p
		add_child(e)


func _process(delta: float) -> void:
	_t += delta
	_tracer_t -= delta
	if _tracer_t <= 0.0:
		_tracer_t = rng.randf_range(TRACER_EVERY.x, TRACER_EVERY.y)
		_tracer_burst()
	for tr in _tracers.duplicate():
		tr[4] += delta
		var m: MeshInstance3D = tr[0]
		if tr[4] < 0.0:
			m.visible = false
			continue
		m.visible = true
		m.position = (tr[1] as Vector3) + (tr[2] as Vector3) * tr[4]
		if tr[4] > tr[5]:
			m.queue_free()
			_tracers.erase(tr)
	for b in _balloons:
		var base: Vector3 = b.get_meta(&"base")
		var ph: float = b.get_meta(&"phase")
		b.position = base + Vector3(sin(_t * 0.07 + ph) * 3.0, sin(_t * 0.11 + ph * 1.3) * 1.5, 0)
		b.rotation.z = sin(_t * 0.09 + ph) * 0.04
	_plane_t -= delta
	if _plane_t <= 0.0:
		_plane_t = rng.randf_range(PLANE_EVERY.x, PLANE_EVERY.y)
		_fly_plane()
	for e in _planes.duplicate():
		e.t += delta
		var k: float = e.t / e.dur
		var n: Node3D = e.node
		if k >= 1.0:
			n.queue_free()
			_planes.erase(e)
			continue
		n.position = (e.a as Vector3).lerp(e.b, k)
		n.rotation.z = e.bank * sin(k * PI)
	for c in get_children():
		if c is OmniLight3D and c.has_meta(&"flicker"):
			var ph: float = c.get_meta(&"flicker")
			(c as OmniLight3D).light_energy = 2.5 * (0.75 + 0.25 * sin(_t * 13.0 + ph) * sin(_t * 7.3 + ph * 2.0))
