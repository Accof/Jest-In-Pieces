class_name WitzkriegOpening
extends Node3D
## (Witzkrieg A19) The authored opening: the trench of the approved reference,
## built from OpeningLayout's measured numbers. No maze and no dice: the same
## place every time. Stage C is the architectural blockout: plain shapes for
## the walls, parapets, floor, walkway, prop volumes and the background, at the
## measured proportions, for comparison with the reference through the
## reference camera (OpeningDev). Real assets replace them in Stages D to G.
##
## Layers (children, toggled by the dev tools): Ground, Structure, Parapets,
## Duckboards, Props, Lights, Background, and Blockout (Stage C's plain shapes
## for the walls, parapets and walkway, hidden once the real ones are in).
## Stage D (3 Dec, A20): the structure from the approved assets, to the
## blockout's profiles: the timber wall model along each segment at its own
## proportions, cut at its posts (WitzkriegKit.clipped); the sandbag course
## model for the near left's bag wall, the parapets and the ends; the
## duckboards in the approved plank material; the trench mud; wire on stakes.
## Every random choice is seeded per element: the same place every time.

const L := preload("res://scripts/witzkrieg/opening/opening_layout.gd")
const STEP := 0.15                       ## the ground grid near the trench (m): fine enough for the lumps
const AREA := Rect2(-14.0, -12.0, 46.0, 42.0)   ## X, Z of that grid (5 Dec: larger, for the T-junction ~21 m off and its arms)
const WALL_T := 0.3                      ## the boarding's thickness behind its face
const LEAN := 0.12                       ## (Andrew, 3 Dec) the revetment leans back into the earth (rad, ~7 degrees)
const CUT_PAD := 0.35                    ## the floor runs this far under the walls (more than STEP, so the
const LAND_RISE := 2.45                  ## (5 Dec) the land's level behind the climbing walls (layout height)
                                         ## grid's slope up to the ground stays hidden behind the boarding)

var layers := {}
var collision_bodies := 0
var counts := {}
var _real := true
var _batches := {}                        ## key -> {mesh, mat, xfs, cols, layer, shadow}
var _mats := {}
var _flat := {}                          ## layer -> its geometry-only material
var _geom_only := false


## real: the structure from the assets (Stage D); false: the blockout only.
func build(real := true) -> void:
	process_priority = 100                    # after the player's camera has moved (the puddles' mirror follows it)
	for n in ["Ground", "Structure", "Parapets", "Duckboards", "Props", "Lights", "Background", "Blockout", "Collision"]:
		var nd := Node3D.new()
		nd.name = n
		add_child(nd)
		layers[n] = nd
	_real = real
	_puds = _puddle_list()
	_ground()
	_walls(L.LEFT, -1.0)
	_walls(L.RIGHT, 1.0)
	_ends()
	_duckboards()
	if real:
		_real_walls(L.LEFT, -1.0)
		_real_walls(L.RIGHT, 1.0)
		_plank_walls(L.LEFT, -1.0)
		_plank_walls(L.RIGHT, 1.0)
		_sandbags(L.LEFT, -1.0, "L")
		_sandbags(L.RIGHT, 1.0, "R")
		_joint_posts(L.LEFT, -1.0)
		_joint_posts(L.RIGHT, 1.0)
		_real_ends()
		_real_duckboards()
		_real_wire()
		_commit()
		set_wall_style(wall_style)
		_wet_materials()
		_occlusion()
		_puddles()
	layers.Blockout.visible = not real
	_props()
	_lights()
	if real:
		_real_props()
		_real_lights()
		_debris()
		_blockage()
	_beyond()
	_background()


## Where the player wakes, facing along the trench.
func wake_transform() -> Transform3D:
	var p := L.world(L.WAKE.x, L.floor_y(L.WAKE.y) + 0.1, L.WAKE.y)
	return Transform3D(Basis(), p)


# --- materials -----------------------------------------------------------------------------
func _mat(key: String) -> Material:
	if _mats.has(key):
		return _mats[key]
	var cols := {ground = Color(0.24, 0.21, 0.18), timber = Color(0.34, 0.27, 0.2), bags = Color(0.42, 0.38, 0.3),
		parapet = Color(0.44, 0.4, 0.32), duck = Color(0.3, 0.27, 0.22), prop = Color(0.55, 0.53, 0.5),
		canvas = Color(0.46, 0.42, 0.35), far = Color(0.3, 0.31, 0.32), lamp = Color(1.0, 0.7, 0.35)}
	var m := StandardMaterial3D.new()
	m.albedo_color = cols.get(key, Color(0.5, 0.5, 0.5))
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if key == "lamp":
		m.emission_enabled = true
		m.emission = Color(1.0, 0.65, 0.3)
		m.emission_energy_multiplier = 3.0
	_mats[key] = m
	return m


## The dev tools' geometry-only view: each layer one flat, unshaded colour.
func set_geometry_only(on: bool) -> void:
	_geom_only = on
	var cols := {Ground = Color(0.35, 0.25, 0.15), Structure = Color(0.85, 0.75, 0.3), Parapets = Color(0.9, 0.45, 0.85),
		Duckboards = Color(0.25, 0.8, 0.95), Props = Color(0.95, 0.95, 0.95), Lights = Color(1.0, 0.6, 0.1), Background = Color(0.45, 0.45, 0.75),
		Blockout = Color(0.85, 0.75, 0.3), Collision = Color(1, 0, 0)}
	for n: String in layers:
		if not _flat.has(n):
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = cols[n]
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			_flat[n] = m
		for g in (layers[n] as Node).find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).material_override = _flat[n] if on else null


# --- the floor and the ground ---------------------------------------------------------------
## The trench outline: the board faces pushed CUT_PAD outwards, closed at both ends.
func _outline() -> PackedVector2Array:
	var pts := PackedVector2Array()
	for p: Vector2 in _offset_line(L.LEFT, -1.0, CUT_PAD, true):
		pts.append(p)
	var r := _offset_line(L.RIGHT, 1.0, CUT_PAD, true)
	r.reverse()
	for p: Vector2 in r:
		pts.append(p)
	return pts


## A wall's face line moved d outwards (side -1 left, +1 right), mitred at the joints.
## (5 Dec) leaning: the floor's edge (lean = true) as far back as the boarding's
## top leans, or the earth's cut stood in front of a tall wall's upper boards
## (a flat strip of mud where the boards should be)
func _offset_line(wall: Array, side: float, d: float, lean := false) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in wall.size():
		var dd := d
		var n := _out_normal(wall, i, side)
		if lean:
			dd = maxf(d, lean_off(maxf(float(wall[i][2]), float(wall[i][3]))) + 0.12)
			# mitred: at a square corner the averaged normal stands only 0.71 of the
			# way out from each side (the T's corners showed the earth between)
			var j := i if i < wall.size() - 1 else i - 1
			var sd := (_pt(wall, j + 1) - _pt(wall, j)).normalized()
			var ns := Vector2(-sd.y, sd.x) if side < 0.0 else Vector2(sd.y, -sd.x)
			dd /= maxf(n.dot(ns), 0.6)
		out.append(_pt(wall, i) + n * dd)
	return out


func _pt(wall: Array, i: int) -> Vector2:
	return Vector2(float(wall[i][0]), float(wall[i][1]))


## The outward normal at a vertex (the average of its segments').
func _out_normal(wall: Array, i: int, side: float) -> Vector2:
	var n := Vector2.ZERO
	for j in [i - 1, i]:
		if j < 0 or j + 1 >= wall.size():
			continue
		var d := (_pt(wall, j + 1) - _pt(wall, j)).normalized()
		n += Vector2(-d.y, d.x) if side < 0.0 else Vector2(d.y, -d.x)
	return n.normalized()


## The ground's height (layout space): the floor inside the outline, the
## nearest wall's ground level outside it.
func _ground_h(p: Vector2, outline: PackedVector2Array) -> float:
	if Geometry2D.is_point_in_polygon(p, outline):
		# (Stage D) the walkway sits in a shallow hollow, the puddles in deeper ones
		# (Andrew, 4 Dec eve: the near puddle sat in an obvious hollow) a shallow
		# dip only, the water lying nearly level with the mud round it
		var fl := L.floor_y(p.y) - 0.06 * _walk_k(p) - 0.03 * _puddle_k(p)
		return fl + (_floor_lumps(p) if _real else 0.0) + _blockage_h(p)
	var best := 1e9
	var h := 2.0
	for wall: Array in [L.LEFT, L.RIGHT]:
		for i in wall.size() - 1:
			var a := _pt(wall, i)
			var b := _pt(wall, i + 1)
			var q := Geometry2D.get_closest_point_to_segment(p, a, b)
			var dd := p.distance_squared_to(q)
			if dd < best:
				best = dd
				var t := clampf((q - a).length() / maxf((b - a).length(), 1e-4), 0.0, 1.0)
				var za := L.floor_y(a.y) + float(wall[i][3])
				var zb := L.floor_y(b.y) + float(wall[i + 1][3])
				h = lerpf(za, zb, t)
	# (Andrew, 5 Dec: walls climbing toward the T) where the walls stand higher
	# than the opening's ground, the earth behind them is a bank that falls away
	# to the land's level a few metres back, not a plateau to the grid's edge
	if h > LAND_RISE:
		h = LAND_RISE + (h - LAND_RISE) * (1.0 - smoothstep(1.8, 5.5, sqrt(best)))
		# and down to the plain's level (2.0) at the grid's edge, where the plain takes over
		var edge := minf(minf(p.x - AREA.position.x, AREA.end.x - p.x), minf(p.y - AREA.position.y, AREA.end.y - p.y))
		h = lerpf(2.0, h, smoothstep(0.2, 3.0, edge))
	return h + (_spoil(p) if _real else 0.0)


# --- (Andrew, 3 Dec) lumpy mud ---------------------------------------------------------------
var _nz := {}


func _noise(key: String, freq: float) -> FastNoiseLite:
	if not _nz.has(key):
		var n := FastNoiseLite.new()
		n.seed = hash("witzkrieg-opening/" + key) & 0x7fffffff
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = freq
		n.fractal_type = FastNoiseLite.FRACTAL_FBM
		n.fractal_octaves = 3
		_nz[key] = n
	return _nz[key]


## The trench floor's clods and ruts: trodden lumps a few centimetres high,
## mud slumped against the foot of the walls; flat under the walk, in the
## puddles and under the props (they stand level).
func _floor_lumps(p: Vector2) -> float:
	var keep := (1.0 - _walk_k(p)) * (1.0 - _puddle_k(p)) * _prop_clear(p)
	var lumps := _noise("clods", 2.2).get_noise_2dv(p) * 0.035 + _noise("ruts", 5.5).get_noise_2dv(p) * 0.014
	var d := 1e9
	for wall: Array in [L.LEFT, L.RIGHT]:
		for i in wall.size() - 1:
			d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, _pt(wall, i), _pt(wall, i + 1))))
	var heap := 0.08 * (1.0 - smoothstep(0.0, 0.5, d)) * (0.7 + 0.6 * _noise("heap", 0.9).get_noise_2dv(p))
	# clods breaking the waterline round the puddles' rims
	var isl := 0.0
	for pd: Array in _puds:
		var dn := Vector2((p.x - float(pd[0])) / float(pd[2]), (p.y - float(pd[1])) / float(pd[3])).length()
		var band := smoothstep(0.35, 0.6, dn) * (1.0 - smoothstep(0.95, 1.15, dn))
		# (4 Dec eve) low: tall clods round the rim read as a bank, the water sunk in a hole
		isl = maxf(isl, band * smoothstep(0.15, 0.45, _noise("islands", 5.0).get_noise_2dv(p)) * 0.028)
	return (lumps + 0.012) * keep + heap * (1.0 - _walk_k(p)) + isl * (1.0 - _walk_k(p))


## 0 at a prop's foot, 1 clear of it.
func _prop_clear(p: Vector2) -> float:
	var d := 1e9
	for pr: Array in L.PROPS:
		d = minf(d, p.distance_to(Vector2(float(pr[1]), float(pr[2]))))
	return smoothstep(0.5, 0.95, d)


## The thrown-up earth behind the parapets: spoil, clods and shell-churned
## mounds, a berm against the back of the bags; level just behind the face
## (the bags sit there), fading out toward the plain at the grid's edge.
func _spoil(p: Vector2) -> float:
	var d := _dist_out(p)
	var near := smoothstep(0.55, 1.3, d)
	var edge := minf(minf(p.x - AREA.position.x, AREA.end.x - p.x), minf(p.y - AREA.position.y, AREA.end.y - p.y))
	var fade := smoothstep(0.5, 4.0, edge)
	var mounds := _noise("mounds", 0.45).get_noise_2dv(p) * 0.28
	var clods := _noise("spoil_clods", 2.6).get_noise_2dv(p) * 0.07
	var berm := 0.12 * exp(-pow((d - 1.0) / 0.45, 2.0))
	return ((maxf(mounds, -0.12) + clods + 0.06) * near + berm) * fade


## (Andrew, 4 Dec: the T-junction's short left arm leads to a blockage) the
## arm's far end caved in: a lumpy slope of earth rising to about 1.2 m
## against its end, spilling 2.5 m back toward the junction.
const BLOCK_END := -1.1                     ## the arm's blocked end (layout X)
const BLOCK_ARM := Vector2(21.3, 24.6)      ## the arm's span in Z


func _blockage_h(p: Vector2) -> float:
	if p.x > BLOCK_END + 3.0 or p.y < BLOCK_ARM.x - 0.5 or p.y > BLOCK_ARM.y + 0.5:
		return 0.0
	var t := clampf((p.x - BLOCK_END) / 2.7, 0.0, 1.0)
	var h := 1.2 * (1.0 - smoothstep(0.1, 1.0, t))
	h *= 0.8 + 0.4 * (_noise("block", 1.3).get_noise_2dv(p) * 0.5 + 0.5)
	h += _noise("block_clods", 5.0).get_noise_2dv(p) * 0.06 * (1.0 - t)
	return maxf(h, 0.0)


## The collapse dressed: the boarding torn out and lying in the spill, bags
## tumbled down it, a coil of wire dragged across the arm in front of it.
func _blockage() -> void:
	var r := _rng_for("blockage")
	var outline := _outline_cache()
	var info := WitzkriegKit.model("sandbag_burlap")
	if info.mesh:
		var bag_m := _bag_mat(info.material)
		var box: AABB = info.aabb
		var sc := Vector3(BAG_L / box.size.x, BAG_T / box.size.y, BAG_D / box.size.z)
		for i in 16:
			var p := Vector2(BLOCK_END + r.randf_range(0.2, 2.6), r.randf_range(BLOCK_ARM.x + 0.35, BLOCK_ARM.y - 0.35))
			var bas := Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randf_range(-0.6, 0.6)) * Basis(Vector3.FORWARD, r.randf_range(-0.4, 0.4))
			var y := _ground_h(p, outline) + BAG_T * 0.3
			_put("block_bag", info.mesh, bag_m, Transform3D(bas.scaled_local(sc * r.randf_range(0.9, 1.1)), L.world(p.x, y, p.y)),
				Color(1, 1, 1, 1), "Props")
	if _plank_m and not _plank_meshes.is_empty():
		for i in 11:
			var p := Vector2(BLOCK_END + r.randf_range(0.1, 2.4), r.randf_range(BLOCK_ARM.x + 0.2, BLOCK_ARM.y - 0.2))
			var ln := r.randf_range(0.9, 2.1)
			# torn boards: lying in the spill or jutting out of it at an angle
			var b := Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5 + r.randf_range(-0.2, 0.2))
			if r.randf() < 0.45:
				b = Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.FORWARD, r.randf_range(0.5, 1.1))
			var y := _ground_h(p, outline) + 0.03
			var v := r.randi_range(0, _plank_meshes.size() - 1)
			_put("plank%d" % v, _plank_meshes[v], _plank_m, Transform3D(b.scaled_local(Vector3(ln, r.randf_range(0.18, 0.26), r.randf_range(0.03, 0.05))), L.world(p.x, y, p.y)),
				_weathering(r, 0.0), "Props")
		# a post or two snapped and leaning
		for i in 2:
			var p := Vector2(BLOCK_END + r.randf_range(0.6, 1.8), BLOCK_ARM.x + 0.3 if i == 0 else BLOCK_ARM.y - 0.3)
			var b := Basis(Vector3.FORWARD, r.randf_range(-0.7, -0.35) if i == 0 else r.randf_range(0.35, 0.7)) * Basis(Vector3.UP, r.randf() * TAU)
			var h := r.randf_range(1.3, 1.8)
			_put("block_post%d" % i, _post_meshes[i % _post_meshes.size()], _post_m, Transform3D(b.scaled_local(Vector3(0.18, h, 0.16)),
				L.world(p.x, _ground_h(p, outline), p.y) + b.y * h * 0.4), _weathering(r, 0.0), "Props")
	# the wire: a coil dragged across the arm at the foot of the spill
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wire := PackedVector3Array()
	var x0 := BLOCK_END + 2.75
	var rad := 0.38
	var turns := int((BLOCK_ARM.y - BLOCK_ARM.x - 0.4) / 0.3)
	for i in turns * 14 + 1:
		var a := TAU * float(i) / 14.0
		var z := BLOCK_ARM.x + 0.2 + (BLOCK_ARM.y - BLOCK_ARM.x - 0.4) * float(i) / (turns * 14)
		var g := _ground_h(Vector2(x0, z), outline)
		var y := maxf(g + rad + cos(a) * rad * 0.9 - 0.08 * sin(z * 2.3), g + 0.02)
		wire.append(L.world(x0 + sin(a) * rad * (1.0 + r.randf_range(-0.08, 0.08)), y, z))
	_wire_strand(st, wire, r)
	var mi := MeshInstance3D.new()
	mi.name = "block_wire"
	mi.mesh = st.commit()
	mi.material_override = _wire_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	layers.Props.add_child(mi)
	_commit()


## 0..1: how far inside the walkway's strip (with a 0.1 m margin).
func _walk_k(p: Vector2) -> float:
	var best := 1e9
	for i in L.DUCK.size() - 1:
		var a := Vector2(float(L.DUCK[i][0]), float(L.DUCK[i][1]))
		var b := Vector2(float(L.DUCK[i + 1][0]), float(L.DUCK[i + 1][1]))
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return 1.0 - smoothstep(L.DUCK_W * 0.5, L.DUCK_W * 0.5 + 0.15, best)


## The mud shader's water field round the puddles (UV2.y; Andrew, 3 Dec: the
## edges too clean): over about 0.55 it is shallow water in the mud (at the
## rim, in patches), then a dark, soaked, glossy margin, out to ~1.4 radii;
## the shader breaks its edge with noise, so the margin is ragged with little
## pools standing off it.
func _wet_k(p: Vector2) -> float:
	var k := 0.0
	for pd: Array in _puds:
		var d := Vector2((p.x - float(pd[0])) / float(pd[2]), (p.y - float(pd[1])) / float(pd[3])).length()
		k = maxf(k, clampf(1.0 - (d - 0.55) / 0.6, 0.0, 1.0))      # (4 Dec eve) a narrower dark margin: it ringed the hollow
	return k


## (Andrew, 4 Dec eve: "add a few more around the trench near the duckboards")
## the reference's three, and these beside (and one under) the walkway, each
## kept only where it lies clear of the walls and the props. All on the flat
## part of the floor (z < 6.6) so they share the planar mirror's plane.
const MORE_PUDDLES := [[-0.45, -2.0, 0.3, 0.2], [1.2, -0.3, 0.26, 0.18], [1.92, 5.9, 0.27, 0.19], [0.15, -4.2, 0.36, 0.22]]
var _puds: Array = []


func _puddle_list() -> Array:
	var out: Array = L.PUDDLES.duplicate()
	if not _real:
		return out
	var outline := _outline()
	for pd: Array in MORE_PUDDLES:
		var c := Vector2(float(pd[0]), float(pd[1]))
		if not Geometry2D.is_point_in_polygon(c, outline):
			continue
		if _dist_out(c) < CUT_PAD + float(pd[2]) + 0.12 or _prop_clear(c) < 0.95:
			continue
		out.append(pd)
	return out


## 0..1: inside one of the reference's puddles (ellipses [X, Z, rx, rz]).
func _puddle_k(p: Vector2) -> float:
	var k := 0.0
	for pd: Array in _puds:
		var d := Vector2((p.x - float(pd[0])) / float(pd[2]), (p.y - float(pd[1])) / float(pd[3])).length()
		k = maxf(k, 1.0 - smoothstep(0.6, 1.0, d))
	return k


func _ground() -> void:
	var outline := _outline()
	var nx := int(AREA.size.x / STEP) + 1
	var nz := int(AREA.size.y / STEP) + 1
	var hs := PackedFloat32Array()
	hs.resize(nx * nz)
	for j in nz:
		for i in nx:
			hs[j * nx + i] = _ground_h(Vector2(AREA.position.x + i * STEP, AREA.position.y + j * STEP), outline)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nz:
		for i in nx:
			var hl := hs[j * nx + maxi(i - 1, 0)]
			var hr := hs[j * nx + mini(i + 1, nx - 1)]
			var hd := hs[maxi(j - 1, 0) * nx + i]
			var hu := hs[mini(j + 1, nz - 1) * nx + i]
			# layout z grows ahead, world -z: the normal's z flips
			var q := Vector2(AREA.position.x + i * STEP, AREA.position.y + j * STEP)
			var inside := Geometry2D.is_point_in_polygon(q, outline)
			# the mud shader's inputs: r wet, g on the trench floor, b distance
			# from the trench (sd / 2), a damage; UV2 x sky visibility, y water
			var sd := 0.0 if inside else _dist_out(q)
			var sky := 1.0 if not inside else 0.78      # a little less sky down in the trench (A19: not overdone)
			st.set_color(Color(1.0, 1.0 if inside else 0.0, clampf(sd * 0.5, 0.0, 1.0), 0.0))
			st.set_uv2(Vector2(sky, _wet_k(q) if inside else 0.0))
			st.set_normal(Vector3(hl - hr, 2.0 * STEP, -(hd - hu)).normalized())
			st.add_vertex(L.world(q.x, hs[j * nx + i], q.y))
	for j in nz - 1:
		for i in nx - 1:
			# clockwise seen from above (Godot's front face): the physics floor
			# is one-sided, and a floor facing down lets the player fall through
			var a := j * nx + i
			st.add_index(a)
			st.add_index(a + nx)
			st.add_index(a + 1)
			st.add_index(a + 1)
			st.add_index(a + nx)
			st.add_index(a + nx + 1)
	var mesh := st.commit()
	_add(layers.Ground, mesh, mud_material() if _real else _mat("ground"), true)
	# the plain beyond the grid, at the ground's level, out to the background
	var g := 2.0
	for r: Rect2 in [Rect2(-400, -400, 400 + AREA.position.x, 430 + AREA.end.y), Rect2(AREA.end.x, -400, 400 - AREA.end.x, 430 + AREA.end.y),
			Rect2(AREA.position.x, -400, AREA.size.x, 400 + AREA.position.y)]:
		var pm := PlaneMesh.new()
		pm.size = r.size
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = _mat("far") if not _real else _plain_far()
		mi.position = L.world(r.get_center().x, g, r.get_center().y)
		layers.Ground.add_child(mi)


# --- the walls ----------------------------------------------------------------------------
## One wall: its boarding face (floor to timber top), the sandbag revetment
## where the ground is higher than the timber, the parapet from the ground to
## its top, and one collision box per segment.
func _walls(wall: Array, side: float) -> void:
	var timber := SurfaceTool.new()
	timber.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bags := SurfaceTool.new()
	bags.begin(Mesh.PRIMITIVE_TRIANGLES)
	var par := SurfaceTool.new()
	par.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in wall.size() - 1:
		var a := _pt(wall, i)
		var b := _pt(wall, i + 1)
		var na := _out_normal(wall, i, side)
		var nb := _out_normal(wall, i + 1, side)
		var fa := L.floor_y(a.y)
		var fb := L.floor_y(b.y)
		var ta := fa + float(wall[i][2])
		var tb := fb + float(wall[i + 1][2])
		var ga := fa + float(wall[i][3])
		var gb := fb + float(wall[i + 1][3])
		var pa := fa + float(wall[i][4])
		var pb := fb + float(wall[i + 1][4])
		var inward := -((na + nb) * 0.5).normalized()
		var n3 := Vector3(inward.x, 0, -inward.y)
		# the boarding's face and its top
		_quad(timber, _w(a, fa - 0.05), _w(b, fb - 0.05), _w(b, tb), _w(a, ta), n3)
		_quad(timber, _w(a, ta), _w(b, tb), _w(b + nb * WALL_T, tb), _w(a + na * WALL_T, ta), Vector3.UP)
		# the revetment: bags from the timber top to the ground, bulging a little inwards
		if ga > ta + 0.01 or gb > tb + 0.01:
			_quad(bags, _w(a - na * 0.08, ta), _w(b - nb * 0.08, tb), _w(b - nb * 0.04, gb), _w(a - na * 0.04, ga), n3)
			_quad(bags, _w(a - na * 0.04, ga), _w(b - nb * 0.04, gb), _w(b + nb * 0.6, gb), _w(a + na * 0.6, ga), Vector3.UP)
		# the parapet: on the ground just behind the face, sloping back
		var f0a := a + na * 0.02
		var f0b := b + nb * 0.02
		var k1a := a + na * 0.55
		var k1b := b + nb * 0.55
		var k2a := a + na * 1.2
		var k2b := b + nb * 1.2
		var base_a := maxf(ga, ta)
		var base_b := maxf(gb, tb)
		_quad(par, _w(f0a, base_a), _w(f0b, base_b), _w(k1b - nb * 0.35, pb), _w(k1a - na * 0.35, pa), n3)
		_quad(par, _w(k1a - na * 0.35, pa), _w(k1b - nb * 0.35, pb), _w(k1b, pb), _w(k1a, pa), Vector3.UP)
		_quad(par, _w(k1a, pa), _w(k1b, pb), _w(k2b, base_b), _w(k2a, base_a), -n3 + Vector3.UP)
		# collision: the face to 0.4 m behind it, floor to parapet top
		_wall_box(a, b, inward, minf(fa, fb) - 0.1, maxf(pa, pb))
	_add(layers.Blockout, timber.commit(), _mat("timber"), false)
	_add(layers.Blockout, bags.commit(), _mat("bags"), false)
	_add(layers.Blockout, par.commit(), _mat("parapet"), false)


func _w(p: Vector2, h: float) -> Vector3:
	return L.world(p.x, h, p.y)


func _quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3) -> void:
	st.set_normal(n.normalized())
	for p in [p0, p1, p2, p0, p2, p3]:
		st.add_vertex(p)


func _wall_box(a: Vector2, b: Vector2, inward: Vector2, y0: float, y1: float) -> void:
	var along := b - a
	var len := along.length()
	if len < 0.05:
		return
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(len + 0.1, y1 - y0, 0.4)
	cs.shape = box
	body.add_child(cs)
	var mid := (a + b) * 0.5 - inward * 0.2
	var x_ax := Vector3(along.x, 0, -along.y).normalized()
	var z_ax := Vector3(inward.x, 0, -inward.y).normalized()
	body.transform = Transform3D(Basis(x_ax, Vector3.UP, z_ax).orthonormalized(), L.world(mid.x, (y0 + y1) * 0.5, mid.y))
	layers.Collision.add_child(body)
	collision_bodies += 1


## The ends: a collapsed end behind the waking spot; the far end closed for now
## (Stage I opens it onto the region).
func _ends() -> void:
	for pair: Array in [[L.LEFT[0], L.RIGHT[0]], [L.LEFT[-1], L.RIGHT[-1]]]:
		var a := Vector2(float(pair[0][0]), float(pair[0][1]))
		var b := Vector2(float(pair[1][0]), float(pair[1][1]))
		var mid := (a + b) * 0.5
		var along := (b - a)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(along.length() + 0.6, 2.6, 1.2)
		mi.mesh = bm
		mi.material_override = _mat("bags")
		var x_ax := Vector3(along.x, 0, -along.y).normalized()
		mi.transform = Transform3D(Basis(x_ax, Vector3.UP, x_ax.cross(Vector3.UP)).orthonormalized(), L.world(mid.x, L.floor_y(mid.y) + 1.3, mid.y))
		layers.Blockout.add_child(mi)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = bm.size
		cs.shape = box
		body.add_child(cs)
		body.transform = mi.transform
		layers.Collision.add_child(body)
		collision_bodies += 1


# --- the walkway ---------------------------------------------------------------------------
## Slats every SLAT along the centreline on two runners (one MultiMesh each).
func _duckboards() -> void:
	var pts: Array[Vector2] = []
	for p: Array in L.DUCK:
		pts.append(Vector2(float(p[0]), float(p[1])))
	var total := 0.0
	for i in pts.size() - 1:
		total += pts[i].distance_to(pts[i + 1])
	var slat := BoxMesh.new()
	slat.size = Vector3(L.DUCK_W, 0.035, 0.11)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = slat
	var xfs: Array[Transform3D] = []
	var s := 0.1
	while s < total:
		var at := _along(pts, s)
		var p: Vector2 = at[0]
		var d: Vector2 = at[1]
		var x_ax := Vector3(-d.y, 0, -d.x).normalized()       # across the walkway (world)
		var z_ax := Vector3(d.x, 0, -d.y).normalized()
		xfs.append(Transform3D(Basis(x_ax, Vector3.UP, x_ax.cross(Vector3.UP)).orthonormalized(), L.world(p.x, L.floor_y(p.y) + 0.075, p.y)))
		s += L.SLAT
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _mat("duck")
	layers.Blockout.add_child(mmi)
	# the runners under them
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for off: float in [-L.DUCK_W * 0.38, L.DUCK_W * 0.38]:
		for i in pts.size() - 1:
			var d := (pts[i + 1] - pts[i]).normalized()
			var n := Vector2(d.y, -d.x)
			var a := pts[i] + n * off
			var b := pts[i + 1] + n * off
			_quad(st, _w(a, L.floor_y(a.y) + 0.0), _w(b, L.floor_y(b.y) + 0.0), _w(b, L.floor_y(b.y) + 0.058), _w(a, L.floor_y(a.y) + 0.058), Vector3(n.x, 0, -n.y))
	_add(layers.Blockout, st.commit(), _mat("duck"), false)


## The point and direction s metres along a polyline.
func _along(pts: Array[Vector2], s: float) -> Array:
	for i in pts.size() - 1:
		var l := pts[i].distance_to(pts[i + 1])
		if s <= l or i == pts.size() - 2:
			var d := (pts[i + 1] - pts[i]).normalized()
			return [pts[i] + d * minf(s, l), d]
		s -= l
	return [pts[-1], Vector2(0, 1)]


# --- the props (volumes at real size) -------------------------------------------------------
func _props() -> void:
	for p: Array in L.PROPS:
		var name_ := String(p[0])
		var x := float(p[1])
		var z := float(p[2])
		var w := float(p[3])
		var d := float(p[4])
		var top := float(p[5])
		var f := L.floor_y(z)
		var mi := MeshInstance3D.new()
		var y0 := 0.0
		if name_.begins_with("crate "):
			y0 = top - 0.42                     # one crate of the stack
		if name_.contains("barrel"):
			var cm := CylinderMesh.new()
			cm.top_radius = w * 0.45
			cm.bottom_radius = w * 0.45
			cm.height = top - y0
			mi.mesh = cm
		else:
			var bm := BoxMesh.new()
			bm.size = Vector3(w, top - y0, d)
			mi.mesh = bm
		mi.name = name_.replace(" ", "_").replace("(", "").replace(")", "")
		mi.material_override = _mat("prop")
		mi.position = L.world(x, f + (y0 + top) * 0.5, z)
		mi.rotation.y = -deg_to_rad(float(p[6]))
		_bl("Props").add_child(mi)
		_prop_body(mi)
	# lantern 1's post, the mug, the shovel, the two canvases
	var post: Array = L.LANTERN_POST
	_box(_bl("Props"), "lantern_post", Vector3(0.2, float(post[2]), 0.2), L.world(float(post[0]), float(post[2]) * 0.5, float(post[1])), _mat("timber"), true)
	_cyl(_bl("Props"), "mug", 0.045, 0.1, L.world(-0.75, 1.26 + 0.05, 1.72), _mat("prop"))
	var shovel := _box(_bl("Props"), "shovel", Vector3(0.05, 1.1, 0.03), Vector3.ZERO, _mat("prop"), false)
	shovel.transform = Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(-18.0)), L.world(2.48, 0.52, 4.35))
	_box(_bl("Props"), "draped_canvas", Vector3(0.6, 1.28, 0.04), L.world(-0.77, 0.64, 1.47), _mat("canvas"), false)
	_box(_bl("Props"), "draped_canvas_top", Vector3(0.6, 0.03, 0.42), L.world(-0.77, 1.275, 1.7), _mat("canvas"), false)
	_box(_bl("Props"), "hanging_canvas", Vector3(0.03, 1.6, 1.0), L.world(2.67, 1.45, 3.1), _mat("canvas"), false)


func _box(parent: Node, name_: String, size: Vector3, at: Vector3, mat: Material, solid: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name_
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)
	if solid:
		_prop_body(mi)
	return mi


func _cyl(parent: Node, name_: String, r: float, h: float, at: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name_
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	mi.mesh = cm
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)
	return mi


## A static body the shape of a prop's mesh's box (simple collision).
func _prop_body(mi: MeshInstance3D) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = mi.mesh.get_aabb().size
	cs.shape = box
	body.add_child(cs)
	body.transform = mi.transform
	mi.get_parent().add_child(body)
	collision_bodies += 1


# --- the lanterns ------------------------------------------------------------------------------
func _lights() -> void:
	for i in L.LANTERNS.size():
		var l: Array = L.LANTERNS[i]
		var z := float(l[1])
		var at := L.world(float(l[0]), L.floor_y(z) + float(l[2]), z)
		var s := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.09
		sm.height = 0.24
		s.mesh = sm
		s.material_override = _mat("lamp")
		s.position = at
		_bl("Lights").add_child(s)
		if _real:
			continue                              # the real lanterns light it (_real_lights)
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.62, 0.3)
		o.light_energy = 1.4 if i == 0 else 0.9
		o.omni_range = 3.5
		o.position = at
		layers.Lights.add_child(o)


# --- beyond the parapets: wire stakes, the cross, the signboard ---------------------------
func _beyond() -> void:
	var lean := [-8.0, 5.0, -3.0, 9.0, -6.0, 2.0, -10.0, 6.0]
	var k := 0
	for z: float in [-6.5, -4.0, -1.5, 0.8, 3.0, 5.5, 8.0]:
		var x := -2.5 if z < 4.4 else -2.0 + (z - 4.4) * 0.45
		var stake := _box(_bl("Background"), "stake", Vector3(0.08, 1.4, 0.08), Vector3.ZERO, _mat("timber"), false)
		stake.transform = Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(lean[k % lean.size()])), L.world(x, 1.85 + 0.65, z))
		k += 1
	for z: float in [6.0, 8.5, 11.0]:
		var stake := _box(_bl("Background"), "stake", Vector3(0.08, 1.2, 0.08), Vector3.ZERO, _mat("timber"), false)
		stake.transform = Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(lean[k % lean.size()])), L.world(4.2 + (z - 6.0) * 0.4, 2.05 + 0.55, z))
		k += 1
	var c: Array = L.CROSS
	var cz := float(c[1])
	var base := L.floor_y(cz) + 2.1
	_box(layers.Background, "cross_upright", Vector3(0.16, float(c[2]), 0.12), L.world(float(c[0]), base + float(c[2]) * 0.5, cz), _mat("timber"), false)
	_box(layers.Background, "cross_bar", Vector3(1.0, 0.16, 0.1), L.world(float(c[0]), base + float(c[2]) * 0.76, cz), _mat("timber"), false)
	var sg: Array = L.SIGN
	var sz := float(sg[1])
	var sb := L.floor_y(sz) + 1.8
	_box(layers.Background, "sign_post", Vector3(0.1, float(sg[2]), 0.1), L.world(float(sg[0]), sb + float(sg[2]) * 0.5, sz), _mat("timber"), false)
	_box(layers.Background, "sign_board", Vector3(0.7, 0.25, 0.04), L.world(float(sg[0]) + 0.2, sb + float(sg[2]) * 0.85, sz), _mat("timber"), false)


# --- the background --------------------------------------------------------------------------
## A rising ground out to the ridge (its crest from RIDGE), the ruin on it,
## shattered trees on the way. Distant, cheap, no collision.
func _background() -> void:
	var ridge: Array = L.RIDGE
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# (4 Dec pm, the distance) fine where it is seen, so the shell holes, the
	# old trench lines and the crest's broken edge show; coarse out to the sides
	var xs := []
	for x in range(-420, -160, 30):
		xs.append(float(x))
	for x in range(-160, 200, 6):
		xs.append(float(x))
	for x in range(200, 441, 30):
		xs.append(float(x))
	var zs := [AREA.end.y]
	for z in range(int(AREA.end.y) + 4, 262, 6):
		zs.append(float(z))
	zs.append_array([290.0, 320.0, 370.0, 420.0])
	var grid := []
	for z: float in zs:
		var row := []
		for x: float in xs:
			row.append(L.world(x, _bg_h(x, z, ridge), z))
		grid.append(row)
	for j in zs.size() - 1:
		for i in xs.size() - 1:
			var a: Vector3 = grid[j][i]
			var b: Vector3 = grid[j][i + 1]
			var c2: Vector3 = grid[j + 1][i + 1]
			var d: Vector3 = grid[j + 1][i]
			var n := (b - a).cross(d - a).normalized()
			if n.y < 0.0:
				n = -n
			if _real:
				# the mid hill darker: churned, burnt, wet
				var k := _mid_hill(float(xs[i]) + 3.0, float(zs[j]) + 3.0)
				st.set_color(Color.WHITE.lerp(Color(0.3, 0.29, 0.28), smoothstep(0.1, 0.6, k)))
			_quad(st, a, b, c2, d, n)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat("far") if not _real else _far_ground()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers.Background.add_child(mi)
	for t: Array in L.TREES:
		var x := float(t[0])
		var z := float(t[1])
		var h := float(t[2])
		var tree := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.28
		cm.height = h
		tree.mesh = cm
		tree.material_override = _mat("far")
		tree.position = L.world(x, _bg_h(x, z, ridge) + h * 0.5, z)
		tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bl("Background").add_child(tree)
	var r: Array = L.RUIN
	var rx := float(r[0])
	var rz := float(r[1])
	var rb := float(r[2])
	var rs := float(r[3])
	_box(_bl("Background"), "ruin_nave", Vector3(rs * 0.8, rs * 0.32, rs * 0.3), L.world(rx - rs * 0.08, rb + rs * 0.16, rz), _mat("far"), false)
	_box(_bl("Background"), "ruin_tower", Vector3(rs * 0.18, rs * 0.6, rs * 0.18), L.world(rx - rs * 0.32, rb + rs * 0.3, rz), _mat("far"), false)
	if _real:
		# (Stage E) Andrew's ruined church, side on, on the rise (decimated, 1K textures)
		# (Andrew, 4 Dec eve: it floated) on the ground's own height under it,
		# sunk a little into the levelled pad (_bg_h)
		# (4 Dec: the imposing hill) larger, crowning it: RUIN's scale over the model's 32 m
		var church := _model("ruined_church", Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3.ONE * rs / 32.0), L.world(rx - rs * 0.05, _bg_h(rx, rz, ridge) - 1.6, rz)))
		if church:
			church.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fire := _cyl(_bl("Background"), "fire_marker", 1.6, 3.0, L.world(rx + rs * 0.45, rb + 1.5, rz), _mat("lamp"))
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _real:
		_real_far(rx, rz, _bg_h(rx, rz, ridge), rs)
		_far_scatter()


## The background's height: the ground level near the trench, rising to the
## ridge's crest (interpolated along X) and falling away behind it.
## (Andrew, 5 Dec: "the church is on a hill far away like in the reference
## image, there must be something else in between ... another small hill with
## dead trees ... mostly dark") a low dark rise between the trench and the far
## hill, thick with shattered trees, the old trench lines on its face.
const MID_HILL := [8.0, 66.0, 46.0, 20.0, 6.0]   ## X, Z, half-width, half-depth, height (low: the far hill's ruin shows over it)


func _mid_hill(x: float, z: float) -> float:
	var m: Array = MID_HILL
	var dx := (x - float(m[0])) / float(m[2])
	var dz := (z - float(m[1])) / float(m[3])
	return exp(-(dx * dx + dz * dz) * 1.4)


func _bg_h(x: float, z: float, ridge: Array) -> float:
	var h := _bg_base(x, z, ridge)
	if _real:
		h += _mid_hill(x, z) * float(MID_HILL[4]) * (1.0 + 0.15 * _noise("mid_hill", 0.05).get_noise_2d(x, z))
	if _real:
		h += _ground_scars(x, z, _crest(x, ridge).x)
		# (Andrew, 4 Dec eve: the church floated) its ground levelled to the
		# height at its middle, blending out to the slope
		var ruin: Array = L.RUIN
		var dr := Vector2(x, z).distance_to(Vector2(float(ruin[0]), float(ruin[1])))
		if dr < 34.0:
			h = lerpf(h, _bg_base(float(ruin[0]), float(ruin[1]), ridge), 1.0 - smoothstep(18.0, 34.0, dr))
	return h


## The ridge's crest at X: (its Z, its height).
func _crest(x: float, ridge: Array) -> Vector2:
	var crest_z := 200.0
	var crest_h := 10.0
	for i in ridge.size() - 1:
		var a: Array = ridge[i]
		var b: Array = ridge[i + 1]
		if x >= float(a[0]) and x <= float(b[0]):
			var t := (x - float(a[0])) / (float(b[0]) - float(a[0]))
			crest_z = lerpf(float(a[1]), float(b[1]), t)
			crest_h = lerpf(float(a[2]), float(b[2]), t)
	return Vector2(crest_z, crest_h)


## The smooth rise to the crest and the fall behind it (no scars).
func _bg_base(x: float, z: float, ridge: Array) -> float:
	var c := _crest(x, ridge)
	var g := 2.0
	if z <= c.x:
		var t := clampf((z - AREA.end.y) / (c.x - AREA.end.y), 0.0, 1.0)
		return g + c.y * t * t * (3.0 - 2.0 * t)
	return g + c.y * maxf(0.0, 1.0 - (z - c.x) / 150.0)


## (Andrew, 4 Dec pm: the distance read as a flat grey band) the ground beyond:
## churned into humps and shell holes, the crest's edge broken, and old
## trench lines cut zig-zag across the slope, fading in from the near ground.
func _ground_scars(x: float, z: float, crest_z: float) -> float:
	var k := clampf((z - AREA.end.y - 4.0) / 14.0, 0.0, 1.0)
	if k <= 0.0:
		return 0.0
	var d := 0.0
	d += _noise("far_humps", 0.035).get_noise_2d(x, z) * 2.2
	# shell holes: the noise's cells sharpened into pits
	var c := _noise("far_holes", 0.09).get_noise_2d(x, z)
	d -= smoothstep(0.25, 0.6, c) * 1.6
	# the crest: torn and uneven
	d += _noise("far_crest", 0.06).get_noise_2d(x * 1.7, 0.0) * 3.0 * exp(-pow((z - crest_z) / 25.0, 2.0))
	# the trench lines (FAR_TRENCHES): a cut 1.4 m deep along each, and a bank
	# of thrown-up spoil along its near lip (the side facing us), so each tier
	# reads as a dark line up the hill
	for line: Array in FAR_TRENCHES:
		var best := 1e9
		var near_side := false
		for i in line.size() - 1:
			var a := Vector2(float(line[i][0]), float(line[i][1]))
			var b := Vector2(float(line[i + 1][0]), float(line[i + 1][1]))
			var q := Geometry2D.get_closest_point_to_segment(Vector2(x, z), a, b)
			var dd := Vector2(x, z).distance_to(q)
			if dd < best:
				best = dd
				near_side = z < q.y
		d -= (1.0 - smoothstep(0.8, 3.0, best)) * 1.4
		if near_side:
			d += exp(-pow((best - 3.2) / 1.2, 2.0)) * 1.1
	# the ruin stands on its own ground (RUIN's base): left as it was round it
	var ruin: Array = L.RUIN
	k *= smoothstep(22.0, 40.0, Vector2(x, z).distance_to(Vector2(float(ruin[0]), float(ruin[1]))))
	return d * k


## Old trench lines on the slope ahead [X, Z] (zig-zag, as the reference's
## distance has them), their pickets along the near lip.
## (4 Dec: the imposing hill) tiers up its face toward the ruin, as the
## reference's: each with a bank of spoil and bags along its near lip
const FAR_TRENCHES := [
	[[-90, 48], [-70, 44], [-52, 52], [-34, 46], [-16, 54], [2, 49], [18, 57], [34, 52], [52, 60], [72, 55], [96, 62]],
	[[-110, 84], [-84, 90], [-60, 82], [-38, 91], [-14, 85], [10, 93], [32, 87], [58, 95], [84, 89], [120, 97]],
	[[-80, 110], [-54, 116], [-30, 108], [-6, 115], [14, 109], [70, 114], [96, 108], [130, 116]],
]
var _far_m: StandardMaterial3D


func _far_ground() -> StandardMaterial3D:
	if _far_m == null:
		_far_m = StandardMaterial3D.new()
		_far_m.albedo_texture = TrenchArt.pbr("brown_mud_wall", "diff")
		_far_m.normal_enabled = true
		_far_m.normal_texture = TrenchArt.pbr("brown_mud_wall", "nor_gl")
		_far_m.uv1_triplanar = true
		_far_m.uv1_world_triplanar = true
		_far_m.uv1_scale = Vector3.ONE / 5.0
		_far_m.albedo_color = Color(0.9, 0.88, 0.85)
		_far_m.roughness = 0.85
		_far_m.vertex_color_use_as_albedo = true
	return _far_m


## The pickets along the old trench lines, and more shattered trees across the
## slope and thick on the crest (the reference's distance is full of them).
func _far_scatter() -> void:
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.12, 0.11, 0.1)
	bark.roughness = 0.95
	var post := BoxMesh.new()
	post.size = Vector3.ONE
	var xfs: Array[Transform3D] = []
	var r := _rng_for("far_pickets")
	for line: Array in FAR_TRENCHES:
		for i in line.size() - 1:
			var a := Vector2(float(line[i][0]), float(line[i][1]))
			var b := Vector2(float(line[i + 1][0]), float(line[i + 1][1]))
			var n := int(a.distance_to(b) / 2.6)
			for k in n:
				if r.randf() < 0.25:
					continue                                    # gaps where it was cut or shelled
				var q := a.lerp(b, (k + r.randf()) / n) + Vector2(0, -3.2 + r.randf_range(-0.6, 0.6))
				var ht := r.randf_range(0.9, 1.6)
				var bas := Basis(Vector3(r.randf_range(-1, 1), 0, r.randf_range(-1, 1)).normalized() if r.randf() < 0.5 else Vector3.FORWARD, r.randf_range(0.0, 0.35))
				xfs.append(Transform3D(bas.scaled_local(Vector3(0.1, ht, 0.1)), L.world(q.x, _bg_h(q.x, q.y, L.RIDGE) + ht * 0.4, q.y)))
	_multi_far("FarPickets", post, bark, xfs)
	# a row of bags (dark, low) along each line's near lip, on its bank
	var bag := BoxMesh.new()
	bag.size = Vector3.ONE
	var bagm := StandardMaterial3D.new()
	bagm.albedo_color = Color(0.3, 0.27, 0.24)              # a little darker than the hill: tiers, not floating dashes
	bagm.roughness = 0.9
	var bxf: Array[Transform3D] = []
	var rb := _rng_for("far_bags")
	for line: Array in FAR_TRENCHES:
		for i in line.size() - 1:
			var a := Vector2(float(line[i][0]), float(line[i][1]))
			var b := Vector2(float(line[i + 1][0]), float(line[i + 1][1]))
			var dir := (b - a).normalized()
			var n := int(a.distance_to(b) / 0.9)
			for k in n:
				if rb.randf() < 0.12:
					continue
				var q := a.lerp(b, (k + 0.5) / n) + Vector2(0, -2.6)
				var bb := Basis(Vector3.UP, -atan2(dir.y, dir.x) + rb.randf_range(-0.15, 0.15))
				bxf.append(Transform3D(bb.scaled_local(Vector3(0.95, rb.randf_range(0.35, 0.6), 0.55)),
					L.world(q.x, _bg_h(q.x, q.y, L.RIDGE) + 0.25, q.y)))
	_multi_far("FarBags", bag, bagm, bxf)
	# trees: trunks and limbs, unit cylinders scaled
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.2
	trunk.bottom_radius = 0.5
	trunk.height = 1.0
	trunk.radial_segments = 6
	trunk.rings = 1
	var limb := CylinderMesh.new()
	limb.top_radius = 0.3
	limb.bottom_radius = 0.5
	limb.height = 1.0
	limb.radial_segments = 4
	limb.rings = 1
	var txf: Array[Transform3D] = []
	var lxf: Array[Transform3D] = []
	var rt := _rng_for("far_trees")
	var ruin: Array = L.RUIN
	var placed := 0
	while placed < 110:
		var x := rt.randf_range(-130.0, 170.0)
		# thicker toward the crest
		var z := lerpf(34.0, 230.0, pow(rt.randf(), 0.6))
		if rt.randf() < 0.18:
			# (5 Dec) a stand on the mid hill: a few, big
			var m: Array = MID_HILL
			x = float(m[0]) + rt.randf_range(-1.0, 1.0) * float(m[2]) * 0.8
			z = float(m[1]) + rt.randf_range(-1.0, 1.0) * float(m[3]) * 0.8
		if Vector2(x, z).distance_to(Vector2(float(ruin[0]), float(ruin[1]))) < 24.0:
			continue
		if absf(x - 2.0) < 10.0 and z < 60.0:
			continue                                            # keep the near view down the trench clear
		placed += 1
		var h := rt.randf_range(3.5, 10.0) * (1.0 + 0.15 * _mid_hill(x, z))
		var w := (0.25 + h * 0.025) * (1.0 + 0.8 * _mid_hill(x, z))
		var base := L.world(x, _bg_h(x, z, L.RIDGE) - 0.3, z)
		var tilt := Basis(Vector3(rt.randf_range(-1, 1), 0, rt.randf_range(-1, 1)).normalized(), rt.randf_range(0.0, 0.12))
		txf.append(Transform3D(tilt.scaled_local(Vector3(w, h, w)), base + tilt.y * h * 0.5))
		for k in rt.randi_range(1, 4):            # (5 Dec) every one with a broken limb or more: bare poles read as masts
			var lh := h * rt.randf_range(0.18, 0.4)
			var y := h * rt.randf_range(0.4, 0.85)
			var lb := tilt * Basis(Vector3.UP, rt.randf() * TAU) * Basis(Vector3.FORWARD, rt.randf_range(0.5, 1.1))
			lxf.append(Transform3D(lb.scaled_local(Vector3(w * 0.35, lh, w * 0.35)), base + tilt.y * y + lb.y * lh * 0.5))
	_multi_far("FarTrees", trunk, bark, txf)
	_multi_far("FarLimbs", limb, bark, lxf)
	counts.far_trees = placed
	counts.far_pickets = xfs.size()


func _multi_far(name_: String, mesh: Mesh, mat: Material, xfs: Array[Transform3D]) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = name_
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers.Background.add_child(mmi)


func _add(parent: Node, mesh: Mesh, mat: Material, collide: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	parent.add_child(mi)
	if collide:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = mesh.create_trimesh_shape()
		body.add_child(cs)
		parent.add_child(body)
		collision_bodies += 1
	return mi


# --- Stage D: the structure from the approved assets -----------------------------------------
var _mud: ShaderMaterial
var _farm: StandardMaterial3D


## Distance from a point outside the trench to its nearest wall face.
func _dist_out(p: Vector2) -> float:
	var best := 1e9
	for wall: Array in [L.LEFT, L.RIGHT]:
		for i in wall.size() - 1:
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, _pt(wall, i), _pt(wall, i + 1))))
	return best


## The trench mud: the Front's terrain shader (TrenchArt.ground_material's
## scans) soaked as the experiment soaks it, with the layered wetness (A17).
func mud_material() -> ShaderMaterial:
	if _mud:
		return _mud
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
	# soaked, as WitzkriegAtmosphere._wet soaks the region's ground
	mat.set_shader_parameter("dry_ground", 0.0)
	mat.set_shader_parameter("puddles", 1.0)
	mat.set_shader_parameter("puddle_rough", 0.2)
	mat.set_shader_parameter("puddle_col", Color(0.12, 0.095, 0.07))     # the shallow water at the puddles' rims: muddy, not tar
	mat.set_shader_parameter("floor_water_rough", 0.18)
	mat.set_shader_parameter("water_rough_min", 0.16)
	mat.set_shader_parameter("water_specular", 0.07)
	mat.set_shader_parameter("churn_gloss", 0.24)
	mat.set_shader_parameter("wet_ground_y", 0.0)
	mat.set_shader_parameter("wet_noise", TrenchArt.tex("noise"))
	# (Andrew, 3 Dec) lumpier: the scan's relief deeper and harder in the light
	mat.set_shader_parameter("floor_depth", 0.07)
	mat.set_shader_parameter("floor_normal_strength", 1.7)
	mat.set_shader_parameter("wall_normal_strength", 1.0)
	# (Andrew, 5 Dec: monotone) patches of clay, soaked dark and cold grey through the mud
	mat.set_shader_parameter("mottle", 0.85)
	if WitzkriegMaterials.enabled:
		WitzkriegMaterials.ground(mat)
	else:
		mat.set_shader_parameter("wetness", 1.0)
	_mud = mat
	return mat


func _plain_far() -> StandardMaterial3D:
	if _farm == null:
		_farm = StandardMaterial3D.new()
		_farm.albedo_color = Color(0.22, 0.2, 0.17)
		_farm.roughness = 0.95
	return _farm


## A seeded generator for one element (the same draws every build).
func _rng_for(tag: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash("witzkrieg-opening/" + tag)
	return r


## Batched as MultiMeshes per mesh and material (instance colour: rgb tint, a amount).
func _put(key: String, mesh: Mesh, mat: Material, xf: Transform3D, col: Color, layer := "Structure", shadow := true) -> void:
	if not _batches.has(key):
		_batches[key] = {mesh = mesh, mat = mat, xfs = [], cols = [], layer = layer, shadow = shadow}
	_batches[key].xfs.append(xf)
	_batches[key].cols.append(col)


func _commit() -> void:
	var keys := _batches.keys()
	keys.sort()
	for k: String in keys:
		var e: Dictionary = _batches[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = e.mesh
		mm.instance_count = e.xfs.size()
		for i in e.xfs.size():
			mm.set_instance_transform(i, e.xfs[i])
			mm.set_instance_color(i, e.cols[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = k.replace("@", "_").replace(",", "_").replace(".", "")
		mmi.multimesh = mm
		mmi.material_override = e.mat
		if not e.shadow:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_layer_node(e.layer).add_child(mmi)
		counts[e.layer] = int(counts.get(e.layer, 0)) + e.xfs.size()
	_batches.clear()


## A layer, or a named part of one ("Structure/Planks"), made on first use.
func _layer_node(path: String) -> Node3D:
	var parts := path.split("/")
	var n: Node3D = layers[parts[0]]
	for k in range(1, parts.size()):
		var c := n.get_node_or_null(NodePath(parts[k])) as Node3D
		if c == null:
			c = Node3D.new()
			c.name = parts[k]
			n.add_child(c)
		n = c
	return n


## The weathering tint, mostly none, some mud-stained (never bleached: A17).
func _tint(r: RandomNumberGenerator) -> Color:
	if r.randf() < 0.3:
		return Color(0.7, 0.62, 0.5, r.randf_range(0.18, 0.36))
	return Color(1, 1, 1, 0)


## (Andrew, 5 Dec: "monotone", not much variation, but staying in the colour
## scheme) one panel or bag differs from the next: soaked dark, raw tan where
## the weather has not greyed it, silvered grey, a green-grey of mould; bags
## also bleached pale on the top course. A multiplier and its strength, as the
## instance colour is (alb = mix(alb, alb * rgb, a)). Drawn from the piece's
## place, not the wall's dice, so nothing else moves.
const VARY := {
	panel = [[0.26, Color(1, 1, 1), 0.0, 0.0], [0.22, Color(0.6, 0.53, 0.46), 0.5, 0.75],
		[0.18, Color(1.22, 1.03, 0.8), 0.45, 0.7], [0.2, Color(1.14, 1.13, 1.14), 0.5, 0.75],
		[0.14, Color(0.84, 0.93, 0.74), 0.4, 0.65]],
	bag = [[0.3, Color(1, 1, 1), 0.0, 0.0], [0.22, Color(0.58, 0.52, 0.45), 0.5, 0.75],
		[0.2, Color(1.25, 1.12, 0.92), 0.4, 0.65], [0.16, Color(0.72, 0.58, 0.42), 0.45, 0.7],
		[0.12, Color(0.86, 0.92, 0.8), 0.4, 0.6]],
}


func _vary(base: Color, kind: String, at: Vector3) -> Color:
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector3i(roundi(at.x * 37.0), roundi(at.y * 53.0), roundi(at.z * 41.0))) ^ hash(kind)
	var table: Array = VARY.panel if kind == "panel" else VARY.bag
	var u := r.randf()
	# the top course of bags dries and bleaches: pale more often
	if kind == "bag2" and r.randf() < 0.25:
		u = 0.56
	var pick: Array = table[-1]
	for e: Array in table:
		u -= float(e[0])
		if u < 0.0:
			pick = e
			break
	var k := r.randf_range(float(pick[2]), float(pick[3]))
	# the piece's own tint (the odd warm one, mud caking) and this one, multiplied:
	# the shader's (1 - a) + rgb * a for each, folded into one colour at full strength
	var own := Color(1, 1, 1).lerp(base, base.a)
	var mine := Color(1, 1, 1).lerp(pick[1], k)
	return Color(own.r * mine.r, own.g * mine.g, own.b * mine.b, 1.0)


## The timber along one wall: each segment whose boarding stands above the
## revetment, at the model's own proportions, the full height of its timber,
## cut at a post at each end (the art pass's way, WitzkriegDressing._run).
## The boards' front face is on the layout's face line; the posts stand proud.
func _real_walls(wall: Array, side: float) -> void:
	var key := "timber_wall_intact"
	var info := WitzkriegKit.model(key)
	if info.mesh == null:
		return
	var spec: Dictionary = WitzkriegDressing.WALL_MODELS[key]
	var posts: Array = spec.posts
	var period: float = spec.period
	var box: AABB = info.aabb
	var sz: float = spec.depth
	var mat: Material = WitzkriegMaterials.timber_graded(key, "opening", WALL_GRADE) if WitzkriegMaterials.enabled else info.material
	for i in wall.size() - 1:
		var a := _pt(wall, i)
		var b := _pt(wall, i + 1)
		var ta := float(wall[i][2])
		var tb := float(wall[i + 1][2])
		var ga := float(wall[i][3])
		var gb := float(wall[i + 1][3])
		# (Andrew, 3 Dec) no walls of bags: boarding everywhere, up to the ground,
		# the bags only on top (three high at most)
		ta = maxf(ta, ga - 0.05)
		tb = maxf(tb, gb - 0.05)
		var r := _rng_for("%s%d" % ["L" if side < 0.0 else "R", i])
		var d := b - a
		var length := d.length()
		if length < 0.3:
			continue
		var inw := -((_out_normal(wall, i, side) + _out_normal(wall, i + 1, side)) * 0.5).normalized()
		# (5 Dec: the flat strip of earth at the T's corners, found) the panels run
		# square to inw; next to a square corner the averaged normal is skewed by
		# up to 45 degrees, so a run drifted off its face line, back behind the
		# earth's cut, and the cut showed where the boards should be. Square to the
		# run itself wherever the two differ by more than a few degrees.
		var dseg := (b - a).normalized()
		var sn := Vector2(dseg.y, -dseg.x) if side < 0.0 else Vector2(-dseg.y, dseg.x)
		if inw.dot(sn) < 0.995:
			inw = sn
		var inn := Vector3(inw.x, 0, -inw.y)
		var base := minf(L.floor_y(a.y), L.floor_y(b.y)) - 0.08
		var top := maxf(L.floor_y(a.y) + ta, L.floor_y(b.y) + tb)
		var h := top - base
		var up := Vector3.UP
		var z := inn
		var bas := Basis(up.cross(z), up, z)
		var bx := Vector3(bas.x.x, 0, bas.x.z).normalized()
		var pa := L.world(a.x, base, a.y)
		var pb := L.world(b.x, base, b.y)
		var along := (pb - pa).normalized()
		# overlapping at the bends: leaning, the bays would part there; (5 Dec) far
		# more at the T-junction's square corners, where the earth showed between
		pa -= along * (0.12 + 0.5 * smoothstep(0.5, 1.4, _turn(wall, i)))
		pb += along * (0.12 + 0.5 * smoothstep(0.5, 1.4, _turn(wall, i + 1)))
		var start := pa if (pb - pa).dot(bx) > 0.0 else pb
		var run := Vector2(pb.x - pa.x, pb.z - pa.z).length()
		# (5 Dec: the tall walls at the T) past ~2.75 m the boarding is two panels
		# stacked, so its boards keep the opening's size instead of swelling
		var tiers := 1 if h < 2.75 else 2
		var th := h / float(tiers)
		var ys := th / (float(spec.top) - box.position.y)
		var i0 := r.randi_range(0, posts.size() - 1)
		var ws: float = posts[i0][0]
		var best_q := i0 + 1
		var best := INF
		var q := i0 + 1
		while true:
			var we: float = float(posts[q % posts.size()][1]) + floori(float(q) / posts.size()) * period
			var xs_q := run / (we - ws)
			var score := absf(log(xs_q / ys))
			if score < best:
				best = score
				best_q = q
			if xs_q < ys * 0.5:
				break
			q += 1
		var jn := floori(float(best_q) / posts.size())
		var w_end: float = float(posts[best_q % posts.size()][1]) + jn * period
		var xs := run / (w_end - ws)
		var off := inn * (-float(spec.front) * sz) + Vector3(0, -box.position.y * ys, 0)
		for j in jn + 1:
			var lo := ws if j == 0 else -0.5
			var hi: float = spec.seam if j < jn else w_end - j * period
			var at := start + bx * ((j * period - ws) * xs) + off + Vector3(0, r.randf_range(-0.02, 0.015), 0)
			# leaning back (top away from the trench), each bay a little out of
			# true: the lean, a twist along the wall, a sag
			var lean := LEAN + r.randf_range(-0.035, 0.035) / float(tiers)
			var rb := bas.rotated(bas.x, -lean)
			rb = rb.rotated(Vector3.UP, r.randf_range(-0.018, 0.018)).rotated(inn, r.randf_range(-0.012, 0.012))
			var col := _vary(_tint(r), "panel", at)
			for t in tiers:
				# the upper panel stands on the lower one, set back along the lean
				var lift := Vector3(0, t * th - (0.03 if t > 0 else 0.0), 0) - inn * tan(lean) * t * th
				_put("%s@%.4f,%.4f" % [key, lo, hi], WitzkriegKit.clipped(key, info.mesh, lo, hi), mat,
					Transform3D(rb.scaled_local(Vector3(xs, ys, sz)), at + lift), col if t == 0 else _vary(_tint(r), "panel", at + lift), "Structure/Tripo")
		counts.panels = int(counts.get("panels", 0)) + (jn + 1) * tiers


# --- (Andrew, 4 Dec) the trial: boarded walls of single planks --------------------------------
## The Drowned Trenches' way (TrenchArt._revetments), remade for the
## reference: long horizontal planks, 19-26 cm, between rough posts every
## 1.5-2 m, in the rough_wood scan at its true scale (the trenches' shared
## pbr_object shader, much cheaper than the Tripo panel's). Each plank its own:
## a little warped and twisted, set in or out, the odd one split short or
## sagging, the courses different in each bay; leaning back with the wall
## (LEAN). Built beside the Tripo panels; F7 (OpeningDev) or wall_style picks.
static var wall_style := "tripo"           ## "tripo" or "planks"
## (Andrew, 4 Dec eve: "after all that I still like the Tripo walls"; the
## planks read as concrete slabs, without the panels' character) the plank
## walls are no longer built; their code stays, off, for the record. Their
## materials and meshes still dress the bend posts, the stump and lantern 1's
## post, and the broken plank in the mud.
static var build_planks := false
## (Andrew, 4 Dec: "as close to the reference as possible in colour") the
## reference's walls are near-neutral grey, weathered silver (saturation about
## 0.03 on the right wall, 0 down the left), and lighter than ours were; both
## walls were red-brown. The Tripo panels' timber, regraded for the opening:
const WALL_GRADE := {saturation = 0.3, darken = 1.55}
var _plank_m: Material
var _post_m: Material


func set_wall_style(style: String) -> void:
	if not build_planks:
		style = "tripo"
	wall_style = style
	var t := layers.Structure.get_node_or_null(^"Tripo") as Node3D
	var p := layers.Structure.get_node_or_null(^"Planks") as Node3D
	if t:
		t.visible = style != "planks"
	if p:
		p.visible = style == "planks"


static func _scan_mat(spec: Dictionary) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/pbr_object.gdshader")
	sm.set_shader_parameter("albedo_tex", TrenchArt.pbr(spec.set, "diff"))
	sm.set_shader_parameter("normal_tex", TrenchArt.pbr(spec.set, "nor_gl"))
	sm.set_shader_parameter("ard_tex", TrenchArt.pbr(spec.set, "ard"))
	sm.set_shader_parameter("noise_tex", TrenchArt.tex("noise"))
	for k: String in spec:
		if k != "set":
			sm.set_shader_parameter(k, spec[k])
	return sm


func _plank_walls(wall: Array, side: float) -> void:
	if _plank_m == null:
		# the trenches' "board" and "timber", darker and browner; each plank
		# weathered on its own through its colour (instance_tint)
		var bspec: Dictionary = TrenchArt.PBR_FOR["board"].duplicate()
		# (Andrew, 4 Dec: a slimy gloss) rougher: wet-dark, not glazed; the mud
		# caked on in patches with its own texture, thickest low and on the edges
		# (4 Dec pm) the walls' own mud scan: the floor's carried footprints, which
		# read as contour lines on the boards
		var mud := {mud_albedo = TrenchArt.pbr("brown_mud_wall", "diff"),
			mud_normal = TrenchArt.pbr("brown_mud_wall", "nor_gl"), mud_ground_y = 0.05, mud_reach = 1.6, mud_tone = 0.68, vertex_basis = true}
		# (4 Dec, the colour) grey and lighter: the reference's silvered boards
		# (4 Dec pm: "more weathering streaks, more mud and dirt") streaks run
		# down the wall; the caked mud thicker and higher; more smeared dirt
		bspec.merge({wet = 0.45, darken = 0.84, tint = Color(0.95, 0.92, 0.88), saturation = 0.3, rough_min = 0.58, rough_scale = 1.15,
			grime = 0.5, wet_edges = 0.4, instance_tint = true, mud_amount = 0.85, streaks = 1.0}, true)
		bspec.merge(mud, true)
		_plank_m = _scan_mat(bspec)
		var tspec: Dictionary = TrenchArt.PBR_FOR["timber"].duplicate()
		tspec.merge({wet = 0.5, darken = 0.72, tint = Color(0.95, 0.92, 0.88), saturation = 0.3, rough_min = 0.6, rough_scale = 1.15,
			grime = 0.5, wet_edges = 0.4, instance_tint = true, mud_amount = 0.9, streaks = 0.8}, true)
		tspec.merge(mud, true)
		_post_m = _scan_mat(tspec)
		# the earth behind, seen through the gaps
		_earth_m = _scan_mat({set = "brown_mud_wall", tile = 2.5, darken = 0.42, wet = 0.8, grime = 0.0, rough_min = 0.35, vertex_basis = true})
		_plank_meshes = []
		for v in PLANK_VARIANTS:
			_plank_meshes.append(_rough_plank(v))
		_post_meshes = []
		for v in 6:
			_post_meshes.append(_rough_post(v))
		if not build_planks:
			# only the posts and the broken bits in the mud use these now: wood
			# that sits with the Tripo panels (their regraded grey-brown), less mud
			for m: ShaderMaterial in [_plank_m, _post_m]:
				m.set_shader_parameter("saturation", 0.6)
				m.set_shader_parameter("tint", Color(1.0, 0.9, 0.78))
				m.set_shader_parameter("darken", 0.6)
				m.set_shader_parameter("mud_amount", 0.4)
				m.set_shader_parameter("mud_tone", 0.55)
				m.set_shader_parameter("streaks", 0.5)
	if not build_planks:
		return
	var slab := BoxMesh.new()
	slab.size = Vector3.ONE
	for i in wall.size() - 1:
		var a := _pt(wall, i)
		var b := _pt(wall, i + 1)
		var ta := maxf(float(wall[i][2]), float(wall[i][3]) - 0.05)
		var tb := maxf(float(wall[i + 1][2]), float(wall[i + 1][3]) - 0.05)
		var length := a.distance_to(b)
		if length < 0.3:
			continue
		var r := _rng_for("planks%s%d_%d" % ["L" if side < 0.0 else "R", i, int(a.y * 10.0)])
		var inw := -((_out_normal(wall, i, side) + _out_normal(wall, i + 1, side)) * 0.5).normalized()
		var inn := Vector3(inw.x, 0, -inw.y)
		var pa := L.world(a.x, 0.0, a.y)
		var pb := L.world(b.x, 0.0, b.y)
		var along := (pb - pa).normalized()
		pa -= along * 0.1
		pb += along * 0.1
		var run := Vector2(pb.x - pa.x, pb.z - pa.z).length()
		var n := maxi(1, roundi(run / r.randf_range(1.6, 1.9)))
		var bay := run / n
		# the posts: rough, split-topped baulks, proud of the boards
		for k in n + 1:
			var t := float(k) / n
			var at := pa.lerp(pb, t)
			var fl := L.floor_y(-at.z)
			var top := fl + lerpf(ta, tb, clampf((t * run - 0.1) / length, 0.0, 1.0))
			var ph := top - fl + 0.1 + r.randf_range(0.0, 0.25)
			var pw := r.randf_range(0.12, 0.18)
			var pd := r.randf_range(0.1, 0.15)
			var lb := _lean_basis(along, inn, r, 0.05).rotated(Vector3.UP, r.randf_range(-0.15, 0.15))
			var up := lb.y
			var foot := Vector3(at.x, fl - 0.1, at.z) + inn * (pd * 0.5 + 0.005)
			var pv := r.randi_range(0, _post_meshes.size() - 1)
			_put("plank_post%d" % pv, _post_meshes[pv], _post_m, Transform3D(lb.scaled_local(Vector3(pw, ph, pd)), foot + up * ph * 0.5),
				_weathering(r, 0.0), "Structure/Planks")
		# each bay: the earth behind, then the boards course by course
		for k in n:
			var t0 := float(k) / n
			var t1 := float(k + 1) / n
			var c0 := pa.lerp(pb, t0)
			var c1 := pa.lerp(pb, t1)
			var mid := (c0 + c1) * 0.5
			var fl := L.floor_y(-mid.z)
			var top := fl + lerpf(ta, tb, clampf(((t0 + t1) * 0.5 * run - 0.1) / length, 0.0, 1.0))
			var base := fl - 0.1
			var lb := _lean_basis(along, inn, r, 0.03)
			var up := lb.y
			var hgt := top - base
			_put("plank_earth", slab, _earth_m, Transform3D(lb.scaled_local(Vector3(bay + 0.1, hgt, 0.05)),
				Vector3(mid.x, base, mid.z) + up * hgt * 0.5 - inn * 0.085), Color(1, 1, 1, 0), "Structure/Planks", false)
			var y := 0.0
			var last_gap := false
			while y < hgt - 0.03:
				var ph := minf(r.randf_range(0.18, 0.27), hgt - y)
				var high := y > 0.35 and y + ph < hgt - 0.05
				# a board gone, or a gap where they have shrunk and dropped
				if high and not last_gap and r.randf() < 0.05:
					y += ph
					last_gap = true
					counts.plank_gaps = int(counts.get("plank_gaps", 0)) + 1
					continue
				last_gap = false
				var bl := bay + 0.12                       # into the posts at both ends
				var shift := 0.0
				if high and r.randf() < 0.1:
					bl *= r.randf_range(0.5, 0.8)         # broken off short at one end
					shift = (bay + 0.12 - bl) * 0.5 * (1.0 if r.randf() < 0.5 else -1.0)
				var tw := lb.rotated(lb.z, r.randf_range(-0.02, 0.02))
				# (4 Dec, the distance) each board's face tipped up to the sky, its
				# foot proud of the board below: a lit face over a line of shadow,
				# board after board, the rhythm that still reads at 20 m
				tw = tw.rotated(lb.x.normalized(), -signf(lb.z.dot(inn)) * r.randf_range(0.04, 0.1))
				tw = tw.rotated(lb.y, r.randf_range(-0.01, 0.01))
				var depth := r.randf_range(0.03, 0.055)
				var at := Vector3(mid.x, base, mid.z) + up * (y + ph * 0.5) + along * shift \
					- inn * (depth * 0.5 + r.randf_range(-0.012, 0.018))
				if high and r.randf() < 0.05:
					# off its nails at one end: hanging down at an angle
					var drop := r.randf_range(0.05, 0.13) * (1.0 if r.randf() < 0.5 else -1.0)
					tw = tw.rotated(lb.z, drop)
					at += up * (-absf(drop) * bl * 0.25) + inn * 0.02
				elif high and r.randf() < 0.06:
					at -= up * r.randf_range(0.01, 0.03)      # sagging
				var v := r.randi_range(0, PLANK_VARIANTS - 1)
				_put("plank%d" % v, _plank_meshes[v], _plank_m, Transform3D(tw.scaled_local(Vector3(bl, ph - r.randf_range(0.004, 0.02), depth)), at),
					_weathering(r, y), "Structure/Planks")
				counts.planks = int(counts.get("planks", 0)) + 1
				y += ph
				# now and then they have shrunk apart: a dark gap, wide in places
				# (Andrew, 4 Dec: the reference's wider gaps)
				var g := r.randf()
				if g < 0.07:
					y += r.randf_range(0.06, 0.12)
				elif g < 0.2:
					y += r.randf_range(0.015, 0.05)
			_clods(r, Vector3(mid.x, base, mid.z), along, inn, up, bay, hgt)
			# a repair: a short batten nailed across a few boards
			if r.randf() < 0.18 and hgt > 1.0:
				var bh := r.randf_range(0.45, 0.8)
				var by := r.randf_range(0.25, hgt - bh - 0.1)
				var bb := lb.rotated(lb.z, r.randf_range(-0.12, 0.12))
				var at2 := Vector3(mid.x, base, mid.z) + up * (by + bh * 0.5) + along * r.randf_range(-bay * 0.3, bay * 0.3) + inn * 0.02
				var v2 := r.randi_range(0, PLANK_VARIANTS - 1)
				_put("plank%d" % v2, _plank_meshes[v2], _plank_m, Transform3D(bb * Basis(Vector3(0, 0, 1), PI * 0.5) * Basis().scaled(Vector3(bh, r.randf_range(0.09, 0.13), 0.03)), at2),
					_weathering(r, by), "Structure/Planks")


## (Andrew, 4 Dec pm: "more mud lumps on them in general") mud thrown and
## slumped onto the boarding: clods stuck to the face, thickest at the foot,
## thinning up the wall, some lodged on the boards' upper edges; lumpy, the
## floor's own mud scan, wet.
func _clods(r: RandomNumberGenerator, foot: Vector3, along: Vector3, inn: Vector3, up: Vector3, bay: float, hgt: float) -> void:
	if _clod_m == null:
		_clod_m = _scan_mat({set = "brown_mud_wall", tile = 0.8, darken = 0.55, wet = 0.85, grime = 0.0, rough_min = 0.3, saturation = 0.9, vertex_basis = true})
		_clod_meshes = []
		for v in 6:
			_clod_meshes.append(_clod_mesh(v))
	var n := r.randi_range(12, 20)
	for c in n:
		# most low: a squared fall-off from the foot, the odd one high
		var y := pow(r.randf(), 2.2) * minf(hgt - 0.1, 1.9)
		var x := r.randf_range(-0.5, 0.5) * bay
		var w := lerpf(0.2, 0.06, clampf(y / 1.2, 0.0, 1.0)) * r.randf_range(0.6, 1.4)
		var h := w * r.randf_range(0.45, 0.8)
		var t := r.randf_range(0.03, 0.06) + (0.04 if y < 0.25 else 0.0)
		# its face: on the boards' front, proud of it, wet and darker than the dried crust;
		# sliding down (taller than wide) now and then
		if r.randf() < 0.2:
			h = w * r.randf_range(1.1, 1.8)
		var bx := up.cross(inn).normalized()           # facing the trench (+z), flat side (-z) on the boards
		var b := Basis(bx, inn.cross(bx).normalized(), inn)
		b = b.rotated(inn, r.randf_range(-0.5, 0.5))
		var at := foot + up * (y + 0.1) + along * x + inn * (0.012 + t * 0.25)
		var v := r.randi_range(0, _clod_meshes.size() - 1)
		_put("plank_clod%d" % v, _clod_meshes[v], _clod_m, Transform3D(b.scaled_local(Vector3(w, h, t)), at), Color(1, 1, 1, 0), "Structure/Planks", false)
		counts.plank_clods = int(counts.get("plank_clods", 0)) + 1


## A clod: a lumpy, flattened blob (unit-sized), seeded per variant.
func _clod_mesh(v: int) -> ArrayMesh:
	var r := _rng_for("clod_mesh%d" % v)
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 10
	sm.rings = 6
	var arr := sm.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ph := [r.randf() * TAU, r.randf() * TAU, r.randf() * TAU]
	for i in verts.size():
		var q := verts[i]
		var d := q.normalized() if q.length() > 0.001 else Vector3.UP
		var k := 1.0 + 0.22 * sin(d.x * 5.0 + ph[0]) * sin(d.y * 4.0 + ph[1]) + 0.12 * sin(d.z * 7.0 + d.x * 3.0 + ph[2])
		q *= k
		if q.z < 0.0:
			q.z *= 0.25                                # flat against the boards behind
		verts[i] = q
	arr[Mesh.ARRAY_VERTEX] = verts
	return _rebuild(arr)


const PLANK_VARIANTS := 12
var _clod_m: Material
var _clod_meshes: Array = []
var _earth_m: Material
var _plank_meshes: Array = []
var _post_meshes: Array = []


## A plank's own weathering (instance colour: rgb multiplies the wood, alpha
## bleaches it silver-grey): most a little different, some bleached dry, some
## dark and soaked, the low ones rotting black with mud.
func _weathering(r: RandomNumberGenerator, y: float) -> Color:
	# (4 Dec, the distance) wider apart, board to board, so they stay boards
	# from afar; most silvered a little, as the reference's are
	var k := r.randf_range(0.72, 1.22)
	var c := Color(k, k * r.randf_range(0.96, 1.02), k * r.randf_range(0.92, 1.0), r.randf_range(0.2, 0.5))
	var roll := r.randf()
	if roll < 0.2:
		c = Color(1.12, 1.1, 1.08, r.randf_range(0.65, 0.95))          # bleached, dry, silvered
	elif roll < 0.32:
		c = Color(0.58, 0.55, 0.52, r.randf_range(0.0, 0.15))          # soaked dark
	if y < 0.35 and r.randf() < 0.6:
		c = Color(c.r * 0.6, c.g * 0.58, c.b * 0.52, c.a * 0.3)        # rotting at the foot
	return c


## A plank that has seen a war: its top and bottom edges uneven and chewed,
## corners knocked off, ends split or broken ragged, the odd bite out of it,
## a little bowed and of uneven thickness. Unit-sized like a box (scaled per
## board), seeded per variant. (4 Dec, the distance) its section a rectangle
## with the corners worn round, about 1.5 cm at a board's size: the top edge
## turns up to the sky and catches it, the bottom turns under into shadow, so
## each board keeps its own light line from afar (flat boxes, smoothed at the
## corners, ran together into one sheet).
func _rough_plank(v: int) -> ArrayMesh:
	var r := _rng_for("plank_mesh%d" % v)
	var ry := 0.075                                 # the rounding, as parts of the unit
	var rz := 0.38
	var prof: Array[Vector2] = []                   # (y, z) around the section
	var centres := [Vector2(0.5 - ry, 0.5 - rz), Vector2(-0.5 + ry, 0.5 - rz), Vector2(-0.5 + ry, -0.5 + rz), Vector2(0.5 - ry, -0.5 + rz)]
	for c in 4:
		for k in 4:
			var ang := (float(c) + k / 3.0) * PI * 0.5
			prof.append(centres[c] + Vector2(cos(ang) * ry, sin(ang) * rz))
	var nx := 24
	var np := prof.size()
	var verts := PackedVector3Array()
	for i in nx:
		var x := -0.5 + float(i) / (nx - 1)
		for p: Vector2 in prof:
			verts.append(Vector3(x, p.x, p.y))
	var base := verts.duplicate()
	var ph := [r.randf() * TAU, r.randf() * TAU, r.randf() * TAU, r.randf() * TAU]
	var bite_x := r.randf_range(-0.35, 0.35)
	var bite := r.randf_range(0.2, 0.32) if r.randf() < 0.35 else 0.0
	var bite_top := r.randf() < 0.6
	var chip := [r.randf_range(0.0, 0.07), r.randf_range(0.0, 0.07), r.randf_range(0.0, 0.07), r.randf_range(0.0, 0.07)]
	var ragged := [r.randf() < 0.3, r.randf() < 0.3]
	for i in verts.size():
		var q := verts[i]
		var x := q.x
		# the top and bottom edges: uneven and chewed (as a part of the board's height)
		var top := 0.035 * sin(x * 9.0 + ph[0]) + 0.03 * sin(x * 31.0 + ph[1]) + 0.03 * absf(sin(x * 71.0 + ph[2]))
		var bot := 0.035 * sin(x * 7.0 + ph[2]) + 0.03 * sin(x * 37.0 + ph[3])
		top = maxf(top, 0.0) + 0.01
		bot = maxf(bot, 0.0) + 0.01
		if bite > 0.0:
			var g := exp(-pow((x - bite_x) / 0.05, 2.0)) * bite
			if bite_top:
				top += g
			else:
				bot += g
		# knocked-off corners at the ends
		var e := 0.5 - absf(x)
		var ci := (0 if x < 0.0 else 2)
		top += maxf(0.0, float(chip[ci]) - e) * 4.0
		bot += maxf(0.0, float(chip[ci + 1]) - e) * 4.0
		var yy := q.y + 0.5                             # 0 bottom .. 1 top
		q.y = q.y - top * yy + bot * (1.0 - yy)
		# a ragged, split end
		if absf(x) > 0.42:
			var end := 1 if x > 0.0 else 0
			if ragged[end]:
				var jag := (0.02 + 0.04 * absf(sin(q.y * 23.0 + ph[end]))) * (absf(x) - 0.42) / 0.08
				q.x -= signf(x) * jag
		# bowed a little, uneven thickness, the face not quite flat
		q.z = q.z * (1.0 + 0.12 * sin(x * 5.0 + ph[1])) + 0.12 * sin(x * PI) * (1.0 if v % 2 == 0 else -1.0) * 0.5 \
			+ 0.08 * sin(x * 13.0 + q.y * 3.0 + ph[3])
		verts[i] = q
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# the sides smooth all round the section; the ends flat
	st.set_smooth_group(0)
	for i in nx - 1:
		for j in np:
			var a := i * np + j
			var b := i * np + (j + 1) % np
			var c := (i + 1) * np + j
			var d := (i + 1) * np + (j + 1) % np
			var mid := (base[a] + base[d]) * 0.5
			var out := Vector3(0.0, mid.y, mid.z)
			_plank_tri(st, verts, base, a, b, d, out)
			_plank_tri(st, verts, base, a, d, c, out)
	st.set_smooth_group(-1)
	for e in 2:
		var ring := 0 if e == 0 else (nx - 1) * np
		var out := Vector3(-1.0 if e == 0 else 1.0, 0.0, 0.0)
		var centre := Vector3.ZERO
		for j in np:
			centre += verts[ring + j]
		centre /= np
		for j in np:
			_plank_tri_p(st, centre, verts[ring + j], verts[ring + (j + 1) % np], out)
	st.generate_normals()
	return st.commit()


## One triangle of a plank, wound so its face looks out (judged on the
## undeformed shape, `base`).
func _plank_tri(st: SurfaceTool, verts: PackedVector3Array, base: PackedVector3Array, a: int, b: int, c: int, out: Vector3) -> void:
	var n := (base[b] - base[a]).cross(base[c] - base[a])
	if n.dot(out) > 0.0:                              # Godot's front faces wind clockwise
		var t := b
		b = c
		c = t
	st.add_vertex(verts[a])
	st.add_vertex(verts[b])
	st.add_vertex(verts[c])


func _plank_tri_p(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
	if (b - a).cross(c - a).dot(out) > 0.0:
		var t := b
		b = c
		c = t
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


## A post: a rough baulk, its faces uneven, its corners worn, its top split
## or broken off at an angle. Unit-sized, seeded per variant.
func _rough_post(v: int) -> ArrayMesh:
	var r := _rng_for("post_mesh%d" % v)
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	bm.subdivide_width = 2
	bm.subdivide_height = 10
	bm.subdivide_depth = 2
	var arr := bm.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ph := [r.randf() * TAU, r.randf() * TAU, r.randf() * TAU]
	var slope := Vector2(r.randf_range(-0.12, 0.12), r.randf_range(-0.12, 0.12))
	var split := r.randf() < 0.5
	for i in verts.size():
		var q := verts[i]
		var y := q.y
		# worn corners: pull the corners in toward a rounded section
		var c := absf(q.x) + absf(q.z)
		var k := 1.0 - 0.18 * smoothstep(0.6, 1.0, c)
		q.x *= k * (1.0 + 0.06 * sin(y * 11.0 + ph[0]))
		q.z *= k * (1.0 + 0.06 * sin(y * 9.0 + ph[1]))
		# a slight bend along it
		q.x += 0.04 * sin(y * 2.5 + ph[2])
		# the top broken off at an angle, split down the middle on some
		if y > 0.45:
			q.y += q.x * slope.x + q.z * slope.y
			if split and absf(q.x) < 0.2:
				q.y -= 0.05
		verts[i] = q
	arr[Mesh.ARRAY_VERTEX] = verts
	return _rebuild(arr)


## Arrays to a mesh, its normals worked out again from the moved vertices.
func _rebuild(arr: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	var am := ArrayMesh.new()
	arr[Mesh.ARRAY_NORMAL] = null
	arr[Mesh.ARRAY_TANGENT] = null
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	st.create_from(am, 0)
	st.generate_normals()
	return st.commit()


## Along the wall, up leaning back by LEAN (with a little play), facing the trench.
func _lean_basis(along: Vector3, inn: Vector3, r: RandomNumberGenerator, play: float) -> Basis:
	var up := (Vector3.UP * cos(LEAN) - inn * sin(LEAN)).normalized()
	var b := Basis(along, up, along.cross(up)).orthonormalized()
	if b.z.dot(inn) < 0.0:
		b = Basis(-b.x, b.y, -b.z)
	return b.rotated(along, -r.randf_range(-play, play))


## A post at each bend of a wall, leaning with the boarding: it covers the
## wedge the leaning bays open between them where the wall turns.
func _joint_posts(wall: Array, side: float) -> void:
	var post := WitzkriegKit.stake()
	for i in range(1, wall.size() - 1):
		var p := _pt(wall, i)
		var n := _out_normal(wall, i, side)
		var fl := L.floor_y(p.y)
		# (5 Dec) as tall as the taller bay beside it: the boarding steps up at the posts
		var h := 0.0
		for k in [i - 1, i, i + 1]:
			h = maxf(h, maxf(float(wall[k][2]), float(wall[k][3]) - 0.05))
		h += 0.12
		var r := _rng_for("joint%s%d" % ["L" if side < 0.0 else "R", i])
		var n3 := Vector3(n.x, 0, -n.y)
		var ax := n3.cross(Vector3.UP).normalized()
		var b := Basis(ax, -(LEAN + r.randf_range(-0.02, 0.02))) * Basis(Vector3.UP, r.randf_range(-0.2, 0.2))
		var base := L.world(p.x, fl - 0.1, p.y) - n3 * 0.04
		var up := b * Vector3.UP
		if _post_m and not _post_meshes.is_empty():
			# (4 Dec pm, the dressing) rough, weathered baulks like the planks'
			# posts, not stretched boxes (they read as flat slabs near the camera)
			var v := r.randi_range(0, _post_meshes.size() - 1)
			_put("joint_post_r%d" % v, _post_meshes[v], _post_m, Transform3D(b.scaled_local(Vector3(0.2, h + 0.1, 0.17)), base + up * (h + 0.1) * 0.5),
				_weathering(r, 0.0), "Structure")
		else:
			_put("joint_post", post, _stake_mat(), Transform3D(b.scaled_local(Vector3(0.2 / 0.045, h + 0.1, 0.17 / 0.045)), base + up * (h + 0.1) * 0.5),
				Color(0.55, 0.45, 0.36, r.randf_range(0.2, 0.45)), "Structure")


## (Andrew, 3 Dec) The parapet: single sandbags laid along the top of the
## boarding in continuous, staggered courses, like the reference's (never
## stacks): two or three high (never more), each bag a little askew, the
## courses stepping back, the top line uneven. Batched in 3 m chunks so the
## far ones drop to the bag's lower detail.
const BAG_L := 0.72                        ## a filled bag: length, thickness, depth (m)
const BAG_T := 0.17
const BAG_D := 0.34
const BAG_STEP := 0.66                     ## centre to centre along a course (they squeeze together)


func _sandbags(wall: Array, side: float, tag: String) -> void:
	var info := WitzkriegKit.model("sandbag_burlap")
	var bag_m := _bag_mat(info.material)
	if info.mesh == null:
		return
	var box: AABB = info.aabb
	var r := _rng_for("bags_" + tag)
	var cum: Array[float] = [0.0]
	for i in wall.size() - 1:
		cum.append(cum[i] + _pt(wall, i).distance_to(_pt(wall, i + 1)))
	var total: float = cum[-1]
	var sc := Vector3(BAG_L / box.size.x, BAG_T / box.size.y, BAG_D / box.size.z)
	var lo_n := _noise("bag_courses_" + tag, 0.22)
	for c in 3:
		var s := (BAG_STEP * 0.5 if c % 2 == 1 else 0.0) + r.randf_range(0.0, 0.12) - 0.25
		while s < total + 0.2:
			var q := _wall_at(wall, side, cum, clampf(s, 0.0, total))
			var here := s
			s += BAG_STEP * r.randf_range(0.93, 1.06)
			# how many courses here: what the parapet's measured height asks for,
			# two or three, and lower in stretches
			var want := roundi((float(q.par) - float(q.seat)) / (BAG_T * 0.86))
			var n := clampi(want, 2, 3)
			if lo_n.get_noise_1d(here) < -0.3:
				n = 2
			if c >= n or (c == n - 1 and c > 0 and r.randf() < 0.05):
				continue
			var p: Vector2 = q.p
			var out: Vector2 = q.n
			var along: Vector2 = q.d
			# the front course overhangs the boarding's top a little (as the
			# reference's do), the ones above it stepping back
			var back := lean_off(float(q.seat) - float(q.fl) + 0.08) - 0.06 + c * 0.065 + r.randf_range(-0.02, 0.03) + BAG_D * 0.45
			var at := p + out * back
			var x3 := Vector3(along.x, 0, -along.y).normalized()
			var bas := Basis(x3, Vector3.UP, x3.cross(Vector3.UP)).orthonormalized()
			if r.randf() < 0.5:
				bas = bas.rotated(Vector3.UP, PI)
			bas = bas.rotated(Vector3.UP, r.randf_range(-0.1, 0.1))
			bas = bas.rotated(x3, r.randf_range(-0.07, 0.07)).rotated(x3.cross(Vector3.UP), r.randf_range(-0.06, 0.06))
			var y := float(q.seat) - 0.05 + c * BAG_T * 0.86 + r.randf_range(-0.012, 0.015)
			var k := sc * Vector3(r.randf_range(0.9, 1.08), r.randf_range(0.88, 1.1), r.randf_range(0.92, 1.06))
			var col := _tint(r)
			if r.randf() < 0.25:
				col = Color(0.45, 0.38, 0.3, r.randf_range(0.25, 0.5))      # caked with mud
			col = _vary(col, "bag%d" % c, Vector3(at.x, y, at.y))
			_put("bags_%s_%d" % [tag, int(here / 3.0)], info.mesh, bag_m,
				Transform3D(bas.scaled_local(k), L.world(at.x, y, at.y)), col, "Parapets")
			counts.bags = int(counts.get("bags", 0)) + 1


## A wall's line at arc length s: the point, outward normal and direction,
## the floor there, the seat for the bags (the timber top or the ground,
## whichever is higher) and the measured parapet top (absolute heights).
func _wall_at(wall: Array, side: float, cum: Array[float], s: float) -> Dictionary:
	var i := 0
	while i < wall.size() - 2 and s > cum[i + 1]:
		i += 1
	var a := _pt(wall, i)
	var b := _pt(wall, i + 1)
	var t := clampf((s - cum[i]) / maxf(cum[i + 1] - cum[i], 1e-4), 0.0, 1.0)
	var p := a.lerp(b, t)
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x) if side < 0.0 else Vector2(d.y, -d.x)
	var fl := L.floor_y(p.y)
	var tim := lerpf(float(wall[i][2]), float(wall[i + 1][2]), t)
	var gr := lerpf(float(wall[i][3]), float(wall[i + 1][3]), t)
	var par := lerpf(float(wall[i][4]), float(wall[i + 1][4]), t)
	# (5 Dec) beyond the opening the boarding steps bay by bay (each run at its
	# higher end's height): the bags step with it
	if a.y >= 9.0 and b.y >= 9.0:
		tim = maxf(float(wall[i][2]), float(wall[i + 1][2]))
		gr = maxf(float(wall[i][3]), float(wall[i + 1][3]))
		par = maxf(float(wall[i][4]), float(wall[i + 1][4]))
	return {p = p, n = n, d = d, fl = fl, seat = fl + maxf(tim, gr), par = fl + par}


## How far the leaning boarding's face stands back at height h above the floor.
static func lean_off(h: float) -> float:
	return tan(LEAN) * maxf(h, 0.0)


## The two ends: boarded across like the sides, bags on top (Andrew, 3 Dec:
## no walls of bags). Outward is behind for the near end, ahead for the far.
func _real_ends() -> void:
	var near := [L.LEFT[0], L.RIGHT[0]]
	var far := [L.LEFT[-1], L.RIGHT[-1]]
	for e: Array in [[near, 1.0, "end_near"], [far, -1.0, "end_far"]]:
		var pair: Array = e[0]
		var w := []
		for q: Array in pair:
			var g := float(q[3])
			w.append([float(q[0]), float(q[1]), g - 0.05, g, g + 0.42])
		_real_walls(w, float(e[1]))
		_plank_walls(w, float(e[1]))
		_sandbags(w, float(e[1]), String(e[2]))


## The duckboards: the approved plank material, a slat every SLAT on two
## runners, slightly irregular, the odd one missing or mud-trodden.
var _duck_m: ShaderMaterial


## (4 Dec pm) Less of the depth's darkening down on the trench floor and the
## slats: the floor read a third darker than the reference's (luma 0.10 near,
## 0.12 mid against 0.14 and 0.15), and the slats' film reflects the strip of
## sky above the trench. Set after the build and again once the air is in
## (WitzkriegAtmosphere.apply_depth sets every material's occlusion).
func _occlusion() -> void:
	if _duck_m:
		_duck_m.set_shader_parameter("sky_occlusion", WitzkriegAtmosphere.depth_occlusion * 0.4)
	if _mud:
		_mud.set_shader_parameter("sky_occlusion", WitzkriegAtmosphere.depth_occlusion_mud * 0.6)


func _real_duckboards() -> void:
	var plank := BoxMesh.new()
	plank.size = Vector3(0.62, 0.035, 0.12)
	# (Andrew, 4 Dec pm: the wow factor) the reference's slats glint with the
	# sky all the way down the trench; ours were damp, not soaked
	_duck_m = WitzkriegMaterials.duckboard_graded(plank.size, "opening", {wl_coverage = 0.9, wl_clearcoat = 1.0,
		wl_film_rough = 0.11, wl_wet_rough = 0.2, wl_pooling = 1.0, wl_dry_patches = 0.0, tint = Color(0.74, 0.67, 0.6)}) \
		if WitzkriegMaterials.enabled else null
	var mat: Material = _duck_m if _duck_m else _mat("duck")
	var pts: Array[Vector2] = []
	for p: Array in L.DUCK:
		pts.append(Vector2(float(p[0]), float(p[1])))
	var total := 0.0
	for i in pts.size() - 1:
		total += pts[i].distance_to(pts[i + 1])
	var r := _rng_for("duck")
	var s := 0.1
	while s < total:
		var at: Array = _along(pts, s)
		var p: Vector2 = at[0]
		var d: Vector2 = at[1]
		var x_ax := Vector3(-d.y, 0, -d.x).normalized()
		var bas := Basis(x_ax, Vector3.UP, x_ax.cross(Vector3.UP)).orthonormalized()
		s += L.SLAT
		if r.randf() < 0.04 + 0.1 * _puddle_k(p):
			continue                              # a missing slat
		bas = bas.rotated(Vector3.UP, r.randf_range(-0.035, 0.035))
		var drop := r.randf_range(0.0, 0.012) + _puddle_k(p) * 0.05
		if r.randf() < 0.08:
			bas = bas.rotated(bas.x, r.randf_range(-0.12, 0.12))
			drop += r.randf_range(0.005, 0.025)
		var col := _tint(r)
		if r.randf() < 0.25:
			col = Color(0.42, 0.33, 0.24, r.randf_range(0.35, 0.7))
		var w := L.DUCK_W * r.randf_range(0.95, 1.02)
		_put("slat", plank, mat, Transform3D(bas.scaled_local(Vector3(w / 0.62, 1.0, r.randf_range(0.85, 1.05))), L.world(p.x, L.floor_y(p.y) + 0.06 - drop, p.y)), col, "Duckboards")
		counts.slats = int(counts.get("slats", 0)) + 1
	for off: float in [-L.DUCK_W * 0.36, L.DUCK_W * 0.36]:
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var dd := (b - a).normalized()
			var nrm := Vector2(dd.y, -dd.x)
			var m := (a + b) * 0.5 + nrm * off
			var len := a.distance_to(b)
			var along := Vector3(dd.x, 0, -dd.y)
			var side3 := along.cross(Vector3.UP).normalized()
			var bas := Basis(side3, Vector3.UP, -along).orthonormalized()
			var y := (L.floor_y(a.y) + L.floor_y(b.y)) * 0.5 + 0.005
			_put("runner", plank, mat, Transform3D(bas.scaled_local(Vector3(0.06 / 0.62, 0.065 / 0.035, len / 0.12)), L.world(m.x, y, m.y)), _tint(r), "Duckboards")


## (Andrew, 3 Dec) The wire, as the reference has it: a belt of it just
## behind each parapet, standing well above the bags against the sky. Tall
## crooked pickets, an open concertina coil sagging between them and three
## strands from picket to picket, all thick
## enough to read at a distance, barbed. Decorative: no collision.
const WIRE_R := 0.0045                      ## the wire's radius: thicker than life, so it reads on screen
const WIRE_BACK := 0.95                     ## the belt's line behind the wall face (m)


func _real_wire() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var smat := _stake_mat()
	# (4 Dec: the T-junction) on along the cross-trench too
	for run: Array in [[L.LEFT, -1.0, "L", -6.5, 28.0, WIRE_BACK], [L.RIGHT, 1.0, "R", -1.0, 26.0, WIRE_BACK + 0.35]]:
		var line := _offset_line(run[0], float(run[1]), float(run[5]))
		var pts: Array[Vector2] = []
		for q: Vector2 in line:
			if q.y >= float(run[3]) - 2.0 and q.y <= float(run[4]) + 2.0:
				pts.append(q)
		if pts.size() < 2:
			continue
		var r := _rng_for("wire_" + String(run[2]))
		var total := 0.0
		for i in pts.size() - 1:
			total += pts[i].distance_to(pts[i + 1])
		# the pickets
		var pickets: Array[Vector3] = []          # their tops
		var picket_s: Array[float] = []
		var s := r.randf_range(0.2, 0.8)
		while s < total:
			var at: Array = _along(pts, s)
			var p: Vector2 = at[0]
			if p.y >= float(run[3]) and p.y <= float(run[4]):
				var g := _ground_at(p)
				var h := r.randf_range(1.35, 1.85)
				var tilt := Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randf_range(0.04, 0.2))
				var base := L.world(p.x, g - 0.25, p.y)
				var kink := r.randf_range(0.45, 0.65)
				var lower := tilt * Vector3(0, (h + 0.25) * kink, 0)
				var upper := (tilt * Basis(Vector3.FORWARD, r.randf_range(-0.12, 0.12))) * Vector3(0, (h + 0.25) * (1.0 - kink), 0)
				for seg: Array in [[base, lower], [base + lower, upper]]:
					var from: Vector3 = seg[0]
					var v: Vector3 = seg[1]
					var y_ax := v.normalized()
					var x_ax := y_ax.cross(Vector3.FORWARD if absf(y_ax.z) < 0.9 else Vector3.RIGHT).normalized()
					var w := r.randf_range(0.055, 0.075)
					_put("picket", WitzkriegKit.stake(), smat, Transform3D(Basis(x_ax, y_ax, x_ax.cross(y_ax)).scaled_local(Vector3(w / 0.045, v.length(), w / 0.045)), from + v * 0.5),
						Color(0.6, 0.5, 0.4, r.randf_range(0.1, 0.4)), "Parapets")
				pickets.append(base + lower + upper)
				picket_s.append(s)
			s += r.randf_range(2.0, 2.8)
		# the coil: one, open, along the pickets' line
		for c in 1:
			var rad := 0.42
			var lift := rad
			var pitch := 0.32
			var wire := PackedVector3Array()
			var u := 0.0
			var per := 14
			var s0 := maxf(0.0, picket_s[0] - 0.6) if picket_s.size() > 0 else 0.0
			var s1 := minf(total, picket_s[-1] + 0.6) if picket_s.size() > 0 else total
			var turns := int((s1 - s0) / pitch)
			for i in turns * per + 1:
				var a := TAU * float(i) / per
				var sl := s0 + (s1 - s0) * float(i) / (turns * per)
				var at: Array = _along(pts, sl)
				var p: Vector2 = at[0]
				var d: Vector2 = at[1]
				var out := Vector2(-d.y, d.x)
				var g := _ground_at(p)
				# sagging between the pickets (the upper coil most), uneven turns
				var sag := 0.0
				if picket_s.size() > 1:
					var near := INF
					for ps: float in picket_s:
						near = minf(near, absf(sl - ps))
					sag = (0.06 if c == 0 else 0.16) * smoothstep(0.0, 1.2, near)
				var rr := rad * (1.0 + 0.1 * sin(sl * 3.7 + c) + r.randf_range(-0.05, 0.05))
				var centre := Vector3(p.x, g + lift - sag, p.y)
				var off2 := out * (sin(a) * rr + (0.0 if c == 0 else 0.06))
				var y := centre.y + cos(a) * rr * (0.92 if c == 0 else 1.0)
				y = maxf(y, g + 0.02)
				var q := Vector2(p.x, p.y) + off2 + d * (sin(a * 0.5) * 0.02)
				wire.append(L.world(q.x, y, q.y))
			_wire_strand(st, wire, r)
		# three strands from picket to picket, sagging; the odd one snapped
		for k in pickets.size() - 1:
			for h: float in [0.45, 0.9, 1.3]:
				if r.randf() < 0.1:
					continue
				var a3 := pickets[k]
				var b3 := pickets[k + 1]
				var ya := lerpf(_ground_at(Vector2(a3.x, -a3.z)), a3.y, h / 1.6)
				var yb := lerpf(_ground_at(Vector2(b3.x, -b3.z)), b3.y, h / 1.6)
				var strand := PackedVector3Array()
				for i in 13:
					var t := i / 12.0
					var pp := a3.lerp(b3, t)
					strand.append(Vector3(pp.x, lerpf(ya, yb, t) - 0.12 * sin(t * PI) + r.randf_range(-0.01, 0.01), pp.z))
				_wire_strand(st, strand, r)
	var mi := MeshInstance3D.new()
	mi.name = "barbed_wire"
	mi.mesh = st.commit()
	mi.material_override = _wire_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers.Parapets.add_child(mi)
	counts.wire_tris = mi.mesh.get_faces().size() / 3
	_commit()


## One strand of wire, barbed: a twisted four-point knot every 13-17 cm.
func _wire_strand(st: SurfaceTool, pts: PackedVector3Array, r: RandomNumberGenerator) -> void:
	WitzkriegKit._tube(st, pts, WIRE_R, 4)
	var acc := 0.0
	var next := r.randf_range(0.13, 0.17)
	for i in range(1, pts.size()):
		var seg := pts[i].distance_to(pts[i - 1])
		acc += seg
		if acc < next:
			continue
		acc = 0.0
		next = r.randf_range(0.13, 0.17)
		var p := pts[i]
		var t := (pts[i] - pts[i - 1]).normalized()
		var b := Basis(t, r.randf() * TAU)
		for k in 2:
			var d := (b * Vector3(0, cos(k * PI * 0.5 + 0.3), sin(k * PI * 0.5 + 0.3))).normalized() * 0.028
			WitzkriegKit._tube(st, PackedVector3Array([p - d + t * 0.008, p + d - t * 0.008]), WIRE_R * 0.7, 3)


var _wire_m: StandardMaterial3D


func _wire_mat() -> StandardMaterial3D:
	if _wire_m == null:
		_wire_m = StandardMaterial3D.new()
		_wire_m.albedo_texture = load("res://art/trench/pbr/rusty_metal_04/rusty_metal_04_diff_2k.png")
		_wire_m.albedo_color = Color(0.36, 0.3, 0.27)
		_wire_m.uv1_scale = Vector3(6.0, 1.0, 1.0)
		_wire_m.metallic = 0.45
		_wire_m.roughness = 0.62
	return _wire_m


func _ground_at(p: Vector2) -> float:
	return _ground_h(p, _outline_cache())


var _outline_c := PackedVector2Array()


func _outline_cache() -> PackedVector2Array:
	if _outline_c.is_empty():
		_outline_c = _outline()
	return _outline_c


var _stake_m: StandardMaterial3D


func _stake_mat() -> StandardMaterial3D:
	if _stake_m == null:
		_stake_m = StandardMaterial3D.new()
		_stake_m.albedo_texture = WitzkriegMaterials.wood("diff")
		_stake_m.normal_enabled = true
		_stake_m.normal_texture = WitzkriegMaterials.wood("nor_gl")
		_stake_m.albedo_color = Color(0.36, 0.32, 0.28)      # weathered dark, as the reference's posts
		_stake_m.roughness = 0.85
		_stake_m.uv1_triplanar = true
		_stake_m.uv1_scale = Vector3(1.5, 1.5, 1.5)
	return _stake_m


## (Andrew, 4 Dec pm: the dressing round; the reference's floor is littered)
## Sodden dead leaves and litter over the trench floor, thickest along the
## wall feet, none on the walkway or in the puddles; and broken bits of
## plank lying in the mud. Batched; no collision.
func _debris() -> void:
	var outline := _outline()
	var r := _rng_for("debris")
	var leaf := PlaneMesh.new()
	leaf.size = Vector2.ONE
	var lm := StandardMaterial3D.new()
	lm.albedo_texture = _leaf_tex()
	lm.vertex_color_use_as_albedo = true
	lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	lm.alpha_scissor_threshold = 0.5
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	lm.vertex_color_is_srgb = true
	lm.roughness = 0.72                                    # sodden, not glazed: flat on the floor they mirrored the sky white
	lm.metallic_specular = 0.25
	var cols := [Color(0.34, 0.26, 0.17), Color(0.26, 0.2, 0.13), Color(0.4, 0.33, 0.2), Color(0.22, 0.19, 0.15), Color(0.3, 0.28, 0.2)]
	var tries := 0
	var n := 0
	while n < 2200 and tries < 80000:
		tries += 1
		var p := Vector2(r.randf_range(AREA.position.x, AREA.end.x), r.randf_range(-6.5, 14.5))
		if not Geometry2D.is_point_in_polygon(p, outline):
			continue
		var dw := _dist_out(p)
		if dw < CUT_PAD + 0.04:
			continue                                         # behind the boards
		if _walk_k(p) > 0.05 or _puddle_k(p) > 0.02:
			continue
		# thickest along the wall feet, thinning out toward the walk
		if r.randf() > lerpf(1.0, 0.35, clampf((dw - CUT_PAD) / 0.9, 0.0, 1.0)):
			continue
		var sz := r.randf_range(0.035, 0.085)
		var y := _ground_h(p, outline) + 0.012
		var b := Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, r.randf_range(-0.25, 0.25))
		var c: Color = cols[r.randi_range(0, cols.size() - 1)] * r.randf_range(0.7, 1.15)
		c.a = 1.0
		_put("debris_leaf", leaf, lm, Transform3D(b.scaled_local(Vector3(sz, 1.0, sz * 1.5)), L.world(p.x, y, p.y)), c, "Ground", false)
		n += 1
	counts.leaves = n
	# broken plank, lying in the mud, sunk a little
	if _plank_m and not _plank_meshes.is_empty():
		var k := 0
		tries = 0
		while k < 34 and tries < 3000:
			tries += 1
			var p := Vector2(r.randf_range(AREA.position.x, AREA.end.x), r.randf_range(-5.0, 13.5))
			if not Geometry2D.is_point_in_polygon(p, outline) or _dist_out(p) < CUT_PAD + 0.12:
				continue
			if _walk_k(p) > 0.0 or _puddle_k(p) > 0.0 or _prop_clear(p) < 0.9:
				continue
			var ln := r.randf_range(0.2, 0.85)
			var w := r.randf_range(0.06, 0.15)
			var t := r.randf_range(0.018, 0.03)
			var b := Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5 + r.randf_range(-0.12, 0.12)) * Basis(Vector3.UP, r.randf_range(-0.1, 0.1))
			var y := _ground_h(p, outline) + t * 0.15
			var v := r.randi_range(0, _plank_meshes.size() - 1)
			_put("plank%d" % v, _plank_meshes[v], _plank_m, Transform3D(b.scaled_local(Vector3(ln, w, t)), L.world(p.x, y, p.y)), _weathering(r, 0.0), "Ground", false)
			k += 1
		counts.debris_planks = k
	_commit()


## A dead leaf: a pointed oval with a darker midrib, its edge a little ragged.
static func _leaf_tex() -> ImageTexture:
	var n := 64
	var img := Image.create(n, n, true, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var u := (x + 0.5) / n * 2.0 - 1.0                 # across
			var v := (y + 0.5) / n * 2.0 - 1.0                 # along
			var half := 0.62 * sqrt(maxf(0.0, 1.0 - v * v)) * (1.0 - 0.25 * v)
			half *= 1.0 + 0.08 * sin(v * 23.0)
			var inside := absf(u) < half
			var shade := 1.0 - 0.35 * exp(-pow(u / 0.05, 2.0)) - 0.12 * absf(u) / maxf(half, 0.01)
			img.set_pixel(x, y, Color(shade, shade, shade, 1.0 if inside else 0.0))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## The angle (radians) a wall turns through at its point K (0 at its ends).
func _turn(wall: Array, k: int) -> float:
	if k <= 0 or k >= wall.size() - 1:
		return 0.0
	var a := Vector2(float(wall[k - 1][0]), float(wall[k - 1][1]))
	var b := Vector2(float(wall[k][0]), float(wall[k][1]))
	var c := Vector2(float(wall[k + 1][0]), float(wall[k + 1][1]))
	return absf((b - a).angle_to(c - b))


## (Andrew, 4 Dec pm: the dressing round) a box-post made a rough baulk in
## the planks' weathered post material (one mesh: its own copy, its weathering
## not per instance).
var _post_single: ShaderMaterial


func _roughen(mi: MeshInstance3D, size: Vector3, v: int) -> void:
	if _post_m == null or _post_meshes.is_empty():
		return
	if _post_single == null:
		_post_single = (_post_m as ShaderMaterial).duplicate() as ShaderMaterial
		_post_single.set_shader_parameter("instance_tint", false)
	mi.mesh = _post_meshes[v % _post_meshes.size()]
	mi.scale = size
	mi.material_override = _post_single


## (Andrew, 4 Dec pm: the dressing round) the parapet's bags as the
## reference's: dark grey-brown burlap caked in mud, the weave standing out,
## soaked (the model's own material is dry and pinkish beige; the opening's
## copy only).
var _bag_m: ShaderMaterial


func _bag_mat(src: Material) -> Material:
	if src == null or not src is ShaderMaterial:
		return src
	if _bag_m == null:
		_bag_m = (src as ShaderMaterial).duplicate() as ShaderMaterial
		_bag_m.set_shader_parameter("tint", Color(0.84, 0.78, 0.7))
		_bag_m.set_shader_parameter("saturation", 0.55)
		_bag_m.set_shader_parameter("darken", 0.62)
		var ns: Variant = _bag_m.get_shader_parameter("normal_strength")
		_bag_m.set_shader_parameter("normal_strength", (float(ns) if ns != null else 1.0) * 1.8)
		_bag_m.set_shader_parameter("wet_mud_stain", 0.8)
		_bag_m.set_shader_parameter("wet_streaks", 0.5)
		_bag_m.set_shader_parameter("wet_sheen", 0.65)
	return _bag_m


## The milestone's wetness on the opening's materials (as the dressing does).
func _wet_materials() -> void:
	var mats: Array = []
	if _bag_m:
		mats.append(_bag_m)
	for m: Variant in WitzkriegMaterials.materials():
		if is_instance_valid(m) and not m in mats:
			mats.append(m)
	for n in ["sandbag_course"]:
		var mm: Variant = WitzkriegKit.model(n).material
		if mm and not mm in mats:
			mats.append(mm)
	for m: Variant in mats:
		var sm := m as ShaderMaterial
		if WitzkriegMaterials.materials().has(sm):
			sm.set_shader_parameter("wl_wetness", WitzkriegMaterials.value("wetness"))
		else:
			sm.set_shader_parameter("wetness", 1.0)
	WitzkriegAtmosphere.apply_depth(mats)


# --- Stage E: the reference's props, from Andrew's models --------------------------------------
## The blockout's own layer for a part once the real one replaces it.
func _bl(n: String) -> Node:
	return layers.Blockout if _real else layers[n]


var _canvas_m: StandardMaterial3D


## A supplied model at real size (WitzkriegKit.SIZE), its wet material (LOOK),
## placed at xf (its base centre), into Props unless told otherwise.
func _model(name_: String, xf: Transform3D, layer := "Props", mat: Material = null) -> MeshInstance3D:
	var info := WitzkriegKit.model(name_)
	if info.mesh == null:
		push_warning("opening: no model %s" % name_)
		return null
	var u := WitzkriegKit.unit(name_)
	var box: AABB = info.aabb
	var mi := MeshInstance3D.new()
	mi.name = name_
	mi.mesh = info.mesh
	mi.material_override = mat if mat else info.material
	var c := box.get_center()
	# the model's base centre on xf's origin
	mi.transform = xf * Transform3D(Basis().scaled(Vector3.ONE * u), -Vector3(c.x, box.position.y, c.z) * u)
	(layers[layer] as Node).add_child(mi)
	counts.models = int(counts.get("models", 0)) + 1
	return mi


## Heavy, damp canvas: the hessian scan, triplanar at ~0.45 m a repeat so its
## weave is the right size whatever the cloth's UVs, greyed and darkened.
func _canvas_mat() -> StandardMaterial3D:
	if _canvas_m == null:
		var m := StandardMaterial3D.new()
		m.albedo_texture = TrenchArt.pbr("hessian_230", "diff")
		m.normal_enabled = true
		m.normal_texture = TrenchArt.pbr("hessian_230", "nor_gl")
		m.normal_scale = 0.35
		m.albedo_color = Color(0.66, 0.62, 0.55)          # weathered, greyed
		m.roughness = 0.86
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3(3.4, 3.4, 3.4)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.vertex_color_use_as_albedo = true            # the drape's baked fold shading (white elsewhere)
		# (Andrew, 4 Dec pm: the dressing round) the reference's cloths are
		# mottled and filthy, not clean sacking: blotches of mud and damp
		# multiplied over the weave, darker overall
		var nt := NoiseTexture2D.new()
		var fn := FastNoiseLite.new()
		fn.seed = 7
		fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		fn.frequency = 0.008
		fn.fractal_octaves = 4
		nt.noise = fn
		nt.width = 512
		nt.height = 512
		nt.seamless = true
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.6, 0.55, 0.48))
		ramp.add_point(0.45, Color(0.76, 0.71, 0.64))
		ramp.add_point(0.6, Color(0.93, 0.9, 0.85))
		ramp.set_color(ramp.get_point_count() - 1, Color(1.0, 0.98, 0.95))
		nt.color_ramp = ramp
		m.detail_enabled = true
		m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		m.detail_albedo = nt
		m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_1
		m.albedo_color = Color(0.7, 0.66, 0.6)
		_canvas_m = m
	return _canvas_m


func _obj(path: String, xf: Transform3D, mat: Material, layer := "Props") -> MeshInstance3D:
	var mesh := load(path) as Mesh
	if mesh == null:
		push_warning("opening: no mesh %s" % path)
		return null
	var mi := MeshInstance3D.new()
	mi.name = path.get_file().get_basename()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = xf
	(layers[layer] as Node).add_child(mi)
	return mi


## Where each of the reference's props stands (OpeningLayout.PROPS, real size):
## three supply crates stacked under the draped canvas with the mug on top,
## the barrel and the small box beyond, the shovel against the right wall, the
## torn canvas hung beside it, a small crate and two barrels at its foot, the
## stump post, lantern 1's post. Collision stays the blockout's volumes.
func _real_props() -> void:
	var stack := Vector2(-0.94, 1.70)
	var fs := L.floor_y(stack.y)
	var tweak := [[0.0, 0.0, 0.0], [0.025, -0.01, 2.5], [-0.02, 0.015, -3.0]]
	for k in 3:
		var t: Array = tweak[k]
		_model("supply_crate", Transform3D(Basis(Vector3.UP, deg_to_rad(float(t[2]))), L.world(stack.x + float(t[0]), fs + 0.418 * k, stack.y + float(t[1]))))
	_obj("res://art/witzkrieg/env/canvas_drape.obj", Transform3D(Basis(), L.world(stack.x, fs, stack.y)), _canvas_mat())
	var mug := MeshInstance3D.new()
	mug.name = "mug"
	mug.mesh = WitzkriegKit.mug()
	var enamel := StandardMaterial3D.new()
	enamel.albedo_color = Color(0.36, 0.37, 0.36)          # the reference's: grey enamel, dulled
	enamel.metallic = 0.3
	enamel.roughness = 0.38
	mug.material_override = enamel
	mug.transform = Transform3D(Basis(Vector3.UP, 0.9), L.world(stack.x + 0.3, fs + 1.272, stack.y - 0.02))
	layers.Props.add_child(mug)
	for p: Array in L.PROPS:
		var name_ := String(p[0])
		var x := float(p[1])
		var z := float(p[2])
		var f := L.floor_y(z)
		match name_:
			"barrel":
				_model("barrel", Transform3D(Basis(Vector3.UP, 0.7), L.world(x, f - 0.02, z)))
			"barrel R1":
				_model("barrel", Transform3D(Basis(Vector3.UP, 2.1), L.world(x, f - 0.02, z)))
			"barrel R2":
				_model("barrel", Transform3D(Basis(Vector3.UP, -1.2) * Basis(Vector3.RIGHT, 0.03), L.world(x, f - 0.03, z)))
			"small box":
				_model("supply_crate", Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.12), L.world(x, f - 0.02, z)))
			"small crate R":
				_model("ammo_crate", Transform3D(Basis(Vector3.UP, PI * 0.5 - 0.08), L.world(x, f - 0.03, z)))
			"stump post":
				var post := _box(layers.Props, "stump_post", Vector3(0.22, float(p[5]), 0.22), L.world(x, f + float(p[5]) * 0.5, z), _stake_mat(), false)
				post.rotation.y = 0.3
				_roughen(post, Vector3(0.22, float(p[5]), 0.22), 1)
	var lp: Array = L.LANTERN_POST
	var post2 := _box(layers.Props, "lantern_post_wood", Vector3(0.2, float(lp[2]), 0.2), L.world(float(lp[0]), L.floor_y(float(lp[1])) + float(lp[2]) * 0.5, float(lp[1])), _stake_mat(), false)
	# (Andrew, 3 Dec: too much light round the lanterns) a hand from lantern 1's
	# flame, its own post took a blown-out hot spot: on layer 3 with the
	# lanterns, outside their lights' mask
	post2.layers = 4
	post2.rotation.y = -0.15
	_roughen(post2, Vector3(0.2, float(lp[2]), 0.2), 4)
	# the shovel, leaning on the right wall, blade down in the mud, D-grip on the boards
	# (its top against the leaning boarding, which stands further back up there)
	_model("shovel", Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(-22.0)) * Basis(Vector3.UP, 0.25), L.world(2.4, L.floor_y(4.35) - 0.02, 4.35)))
	# the torn canvas hung from three nails at the top of the right wall's boarding
	var hz := 3.1
	# lying back against the leaning boarding with it (hung from the top, which stands back)
	var lean_b := Basis(Vector3(0, 0, 1), -LEAN) * Basis(Vector3.UP, -PI * 0.5)
	_obj("res://art/witzkrieg/env/canvas_hanging.obj", Transform3D(lean_b, L.world(2.70 + lean_off(2.24), L.floor_y(hz) + 2.24, hz)), _canvas_mat())


var _lantern_m: ShaderMaterial


func _lantern_mat() -> ShaderMaterial:
	if _lantern_m:
		return _lantern_m
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/witzkrieg_lantern.gdshader")
	var ps := load(WitzkriegKit.ENV % "hurricane_lantern") as PackedScene
	if ps:
		var root := ps.instantiate()
		var mi: MeshInstance3D = root.find_children("*", "MeshInstance3D", true, false).front() as MeshInstance3D
		var src := mi.get_active_material(0) as BaseMaterial3D if mi else null
		if src:
			m.set_shader_parameter("albedo_tex", src.albedo_texture)
			m.set_shader_parameter("mr_tex", src.roughness_texture if src.roughness_texture else src.metallic_texture)
			m.set_shader_parameter("normal_tex", src.normal_texture)
		root.free()
	_lantern_m = m
	return m


## The three lanterns: Andrew's hurricane lantern hung at each measured place,
## its globe lit, an OmniLight in it. Only the nearest casts shadows (A18,
## WitzkriegDressing's rule, here in _process).
var lanterns: Array[OmniLight3D] = []


func _real_lights() -> void:
	for i in L.LANTERNS.size():
		var l: Array = L.LANTERNS[i]
		var z := float(l[1])
		var centre := L.world(float(l[0]), L.floor_y(z) + float(l[2]), z)
		var lm := _model("hurricane_lantern", Transform3D(Basis(Vector3.UP, 0.4 * i), centre - Vector3(0, 0.17, 0)), "Lights", _lantern_mat())
		if lm:
			lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF     # its own light sits inside it
			lm.layers = 4                         # layer 3 only: the lanterns' own lights skip it (the frame would blaze)
		# its iron hook: from the post or the wall's face to the bail
		var anchor := _hook_anchor(i, centre)
		var arm := anchor - (centre + Vector3(0, 0.2, 0))
		var hook := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.018, 0.018, arm.length())
		hook.mesh = bm
		hook.material_override = WitzkriegKit.material("wire")
		hook.transform = Transform3D(Basis.looking_at(arm.normalized(), Vector3.UP), centre + Vector3(0, 0.2, 0) + arm * 0.5)
		layers.Lights.add_child(hook)
		# (Andrew, 3 Dec: too glowy) a deep orange paraffin flame, its light
		# pooling on the boards within a metre or so and falling away fast;
		# only a trace of halo in the air
		var o := OmniLight3D.new()
		# (Andrew, 4 Dec pm: the warm glow on the boards "needs to be way more
		# subtle") a paler, weaker flame-light, a little over a third of what it
		# was, reaching less far: a faint warmth near the lantern, not a pool of
		# orange on the boards. F10 in the opening's development mode puts them out.
		o.light_color = Color(1.0, 0.62, 0.36)
		o.light_energy = 0.24 if i == 0 else 0.34       # (lantern 1 hangs a hand from its post: less, or the post blazes)
		o.omni_range = 2.4
		o.omni_attenuation = 1.8
		o.light_cull_mask = 0xFFFFF & ~4
		o.light_specular = 0.9
		o.light_volumetric_fog_energy = 0.12
		o.shadow_enabled = i == 0
		o.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		o.shadow_bias = 0.06
		o.shadow_blur = 1.5
		o.position = centre - Vector3(0, 0.035, 0)       # at the flame (the model's wick, 0.37 up its 0.36 m)
		o.set_meta(&"energy", o.light_energy)
		o.visible = lanterns_lit
		layers.Lights.add_child(o)
		lanterns.append(o)
		# (Andrew, 4 Dec eve: the reference's wet duckboards carry a path of
		# lantern light) a second light at the flame, all but no diffuse light,
		# strong specular, reaching the walk and the wet floor only (layer 6):
		# the water film streaks it toward the eye without warming the boards
		var g := OmniLight3D.new()
		g.name = "LanternGlint%d" % i
		g.light_color = Color(1.0, 0.7, 0.45)
		g.light_energy = 0.06
		g.light_specular = 14.0
		g.omni_range = 6.0
		g.omni_attenuation = 1.2
		g.light_cull_mask = GLINT
		g.light_volumetric_fog_energy = 0.0
		g.shadow_enabled = false
		g.position = o.position
		g.set_meta(&"energy", g.light_energy)
		g.visible = lanterns_lit
		layers.Lights.add_child(g)
		glints.append(g)
	counts.lanterns = lanterns.size()
	for n in layers.Duckboards.get_children():
		if n is GeometryInstance3D:
			(n as GeometryInstance3D).layers |= GLINT
	for n in layers.Ground.get_children():
		if n is MeshInstance3D and (n as MeshInstance3D).material_override == _mud:
			(n as GeometryInstance3D).layers |= GLINT
	set_lanterns(lanterns_lit)


## (Andrew, 4 Dec pm: "almost tempted to remove the flames entirely") the
## trial: the lanterns lit (faintly) or out, their flames and light gone.
static var lanterns_lit := true
const GLINT := 32                          ## layer 6: lit by the lanterns' glint lights (the walk, the wet floor)
var glints: Array[OmniLight3D] = []


func set_lanterns(lit: bool) -> void:
	lanterns_lit = lit
	for o in lanterns:
		o.visible = lit
	for g in glints:
		g.visible = lit
	if _lantern_m:
		_lantern_m.set_shader_parameter("lit", 1.0 if lit else 0.0)


## Where a lantern's hook is fixed: lantern 1 on its post, the others on the
## nearest wall face (the left wall).
func _hook_anchor(i: int, centre: Vector3) -> Vector3:
	if i == 0:
		var lp: Array = L.LANTERN_POST
		return L.world(float(lp[0]) + 0.1, centre.y + 0.2, float(lp[1]))
	var p := Vector2(centre.x, -centre.z)
	var best := Vector2.ZERO
	var bn := Vector2.ZERO
	var bd := 1e9
	for j in L.LEFT.size() - 1:
		var a := _pt(L.LEFT, j)
		var b := _pt(L.LEFT, j + 1)
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		if q.distance_to(p) < bd:
			bd = q.distance_to(p)
			best = q
			var d := (b - a).normalized()
			bn = Vector2(-d.y, d.x)
	# the face leans back: at the hook's height it stands that much further out
	best += bn * lean_off(centre.y + 0.2 - L.floor_y(best.y))
	return L.world(best.x, centre.y + 0.2, best.y)


var _t_near := 0.0
var _shadowed := 0


## Only the nearest lantern casts shadows (A18), handed over when another is a
## metre nearer.
func _process(delta: float) -> void:
	_mirror_update()
	if lanterns.is_empty():
		return
	# the flames' slight flicker (the globe's shader flickers with them)
	var t := Time.get_ticks_msec() * 0.001
	for i in lanterns.size():
		var o := lanterns[i]
		var f := 0.93 + 0.05 * sin(t * 11.3 + i * 2.1) + 0.03 * sin(t * 23.7 + i * 1.3)
		o.light_energy = float(o.get_meta(&"energy")) * f
		if i < glints.size():
			glints[i].light_energy = float(glints[i].get_meta(&"energy")) * f
	_t_near -= delta
	if _t_near > 0.0:
		return
	_t_near = 0.2
	var cam := get_viewport().get_camera_3d()
	if cam == null or GraphicsSettings.shadows == 0:
		return
	var at := cam.global_position
	var best := 0
	for i in lanterns.size():
		if lanterns[i].global_position.distance_to(at) < lanterns[best].global_position.distance_to(at):
			best = i
	if best != _shadowed and lanterns[best].global_position.distance_to(at) + 1.0 > lanterns[_shadowed].global_position.distance_to(at):
		best = _shadowed
	_shadowed = best
	for i in lanterns.size():
		if lanterns[i].shadow_enabled != (i == best):
			lanterns[i].shadow_enabled = i == best


# --- (Andrew, 3 Dec) the look, matched to the reference --------------------------------------
## Measured against the reference (tools in OPENING_ENVIRONMENT.md §22): its
## shadows go near black and its lows sit far lower than the experiment's
## haze allows, its greys are neutral (not the experiment's grey-green air),
## the near trench is clear and the haze only takes the distance, and the
## cloud is heavy and defined. Only the opening: the experiment's region
## keeps its own air.
const LOOK := {
	# (5 Dec) at most half the far distance lost (was 0.6): the ruin on its far hill shows, as
	# in the reference, over the dark mid hill
	haze_begin = 12.0, haze_end = 110.0, haze_max = 0.5, haze_curve = 1.3,
	# (Andrew, 5 Dec: still monotone; the haze a white screen) the even air thinner
	# (0.012) so the trench mist's wisps carry the depth; a little more colour
	# left in (0.4) for the boards', bags' and mud's own differences to show
	air_density = 0.009, ambient = 0.74, contrast = 1.18, saturation = 0.48, exposure = 0.95,
	# (5 Dec, the earth) the air a little colder (was 0.53, 0.545, 0.56): the
	# reference's far air and sky are blue-grey against its brown near trench
	air_tint = Color(0.51, 0.54, 0.575), mist_density = 0.035,
	# (Andrew, 4 Dec pm: the wow factor) a heavier storm: ours was flat and
	# bright (mean 0.71, 95th percentile 0.77 against the reference's 0.62 and
	# 0.85); darker masses and bellies, brighter breaks between, more contrast
	zenith = Color(0.12, 0.13, 0.14), horizon = Color(0.36, 0.37, 0.38),
	# (Andrew, 4 Dec eve: the clouds slightly darker in the reference) a
	# darker sky lights the trench less (its light is the sky's): the ambient
	# raised to keep the frame's tone (0.24 against the reference's 0.28)
	cloud_light = Color(0.78, 0.79, 0.8), cloud_dark = Color(0.06, 0.065, 0.07),
	crisp = 0.6, cloud_contrast = 1.65, glow = 0.16, cover = 0.08, mass_dark = 0.76, cloud_gain = 2.2, sky_haze = 0.1,
}


## (Andrew, 5 Dec: "monotone", "ashy", grey has taken over; a tad more warmth
## and browns, grittier, dirtier) measured: the reference's lows and mids lean
## red-brown (R above G above B, by ~0.015 each) and its lights cold, so the
## near trench reads earthy against a cool sky; ours leaned olive in the lows
## (G above R) and neutral in the lights, all one grey. The fix is a grade laid
## over the experiment's (FrontAtmosphere.make_grade, which stays under it as
## before): the lows' and mids' colour turned from olive toward umber and a
## little stronger, a warm umber laid in the lows and mids, the lights cooled,
## a deeper toe and a little more top. In display values, as Godot's colour
## correction works (measured 5 Dec: input = the display value, the LUT read at
## raw coordinates, no half-texel remap; texel i holds input (i + 0.5) / n).
const EARTH := {
	warm = 0.012, warm_b = 1.3, warm_lo = 0.02, warm_hi = 0.42,   # umber in the lows and mids (warm_b: its yellow)
	cool = 0.026, cool_lo = 0.38, cool_hi = 0.75,   # cold in the lights (the sky, the far air)
	# degrees: olive turned toward red-brown, lows and mids (-12 went maroon on the bags)
	hue = -4.0,
	chroma = 1.1, chroma_hi = 0.85,                  # colour in the lows and mids / in the lights
	toe = 0.02, shoulder = 0.05,                    # deeper darks, a little more top
}
const EARTH_N := 48
static var _earth: ImageTexture3D


## The opening's colour-correction LUT: EARTH over the experiment's grade.
static func earth_lut() -> ImageTexture3D:
	if _earth:
		return _earth
	var under := FrontAtmosphere.make_grade()
	var src: Array[Image] = FrontAtmosphere.grade_images
	var m := under.get_width()
	var n := EARTH_N
	var images: Array[Image] = []
	for b in n:
		var img := Image.create(n, n, false, Image.FORMAT_RGBAH)
		for g in n:
			for r in n:
				var c := (Vector3(r, g, b) + Vector3.ONE * 0.5) / float(n)
				var o := _earth_grade(_lut_read(src, m, c))
				img.set_pixel(r, g, Color(o.x, o.y, o.z))
		images.append(img)
	_earth = ImageTexture3D.new()
	_earth.create(Image.FORMAT_RGBAH, n, n, n, false, images)
	return _earth


## A LUT read as Godot reads it: raw coordinates, clamped, trilinear.
static func _lut_read(src: Array[Image], m: int, c: Vector3) -> Vector3:
	var p := (c * float(m) - Vector3.ONE * 0.5).clamp(Vector3.ZERO, Vector3.ONE * float(m - 1))
	var i0 := Vector3i(floori(p.x), floori(p.y), floori(p.z))
	var i1 := (i0 + Vector3i.ONE).min(Vector3i.ONE * (m - 1))
	var f := p - Vector3(i0)
	var out := Vector3.ZERO
	for k in 8:
		var ix := i1.x if k & 1 else i0.x
		var iy := i1.y if k & 2 else i0.y
		var iz := i1.z if k & 4 else i0.z
		var w := (f.x if k & 1 else 1.0 - f.x) * (f.y if k & 2 else 1.0 - f.y) * (f.z if k & 4 else 1.0 - f.z)
		var s := src[iz].get_pixel(ix, iy)
		out += Vector3(s.r, s.g, s.b) * w
	return out


static func _earth_grade(c: Vector3) -> Vector3:
	var e := EARTH
	c = c.clamp(Vector3.ZERO, Vector3.ONE)
	var y := c.dot(Vector3(0.2126, 0.7152, 0.0722))
	var cb := c.z - y
	var cr := c.x - y
	var g := lerpf(e.chroma, e.chroma_hi, smoothstep(0.35, 0.7, y))
	var th := deg_to_rad(e.hue) * (1.0 - smoothstep(0.35, 0.6, y))
	var cb2 := (cb * cos(th) - cr * sin(th)) * g
	var cr2 := (cb * sin(th) + cr * cos(th)) * g
	var w: float = smoothstep(0.0, e.warm_lo, y) * (1.0 - smoothstep(e.warm_lo + 0.1, e.warm_hi, y)) * e.warm
	var k: float = smoothstep(e.cool_lo, e.cool_hi, y) * e.cool
	cr2 += w - k * 0.7
	cb2 += -w * e.warm_b + k
	var y2 := y
	if y < 0.4:
		y2 -= e.toe * sin(PI * y / 0.4)
	else:
		y2 += e.shoulder * sin(PI * (y - 0.4) / 0.6)
	var r := y2 + cr2
	var bl := y2 + cb2
	var gr := (y2 - 0.2126 * r - 0.0722 * bl) / 0.7152
	return Vector3(r, gr, bl).clamp(Vector3.ZERO, Vector3.ONE)


static func grade(env: Environment) -> void:
	env.adjustment_color_correction = earth_lut()
	env.fog_depth_begin = LOOK.haze_begin
	env.fog_depth_end = LOOK.haze_end
	env.fog_density = LOOK.haze_max
	env.fog_depth_curve = LOOK.haze_curve
	env.fog_light_color = LOOK.air_tint
	env.volumetric_fog_density = LOOK.air_density
	env.volumetric_fog_albedo = LOOK.air_tint
	env.ambient_light_energy *= LOOK.ambient
	env.adjustment_contrast = LOOK.contrast
	env.adjustment_saturation = LOOK.saturation
	# (4 Dec, the F9 numbers) no screen-space reflections: the puddles carry
	# their own mirror, and they were only a sheen on the wet surfaces for
	# 2.4 ms on the M2 (the reflection probe keeps the boards and mud glossy)
	env.ssr_enabled = false
	# (4 Dec, the F9 numbers again) no screen-space indirect light either: 3.1 ms
	# on the M2, for mostly the lanterns' warm bounce onto the boards (which
	# Andrew found a little too much). GraphicsSettings leaves it off (no_ssil).
	env.ssil_enabled = false
	env.set_meta(&"no_ssil", true)
	env.tonemap_exposure = LOOK.exposure
	# (4 Dec pm) the haze and the air were laid over the sky as well, which
	# veiled the storm (the depth haze already leaves the sky at 0.3)
	env.fog_sky_affect = LOOK.sky_haze
	env.volumetric_fog_sky_affect = LOOK.sky_haze
	var sky_mat := env.sky.sky_material as ShaderMaterial
	for k: String in ["zenith", "horizon", "cloud_light", "cloud_dark", "crisp", "cloud_contrast", "glow", "cover", "mass_dark", "cloud_gain"]:
		sky_mat.set_shader_parameter(k, LOOK[k])
	# the bright break low behind the ruin (it lies ahead, a little right)
	sky_mat.set_shader_parameter("glow_dir", Vector3(0.24, 0.16, -0.96).normalized())


# --- Stages F and G: the weather, the sound, the far war ----------------------------------------
var weather: WitzkriegAtmosphere
var ambience: OpeningAmbience
var mist: FogVolume
## (5 Dec) the mist in the trench toward and at the T (shaders/witzkrieg_trench_mist):
## its box (layout X, Z centre and size) and the shader's settings
const TRENCH_MIST := {
	centre = Vector2(13.5, 19.5), box = Vector2(36.0, 19.0),     # (5 Dec, F9) Z 10-29: none nearer than Z 10 anyway
	# (the first try's wisps, 0.16/m, were finer than the volumetric fog's cells
	# and averaged out into an even veil: these are metres across)
	shader = {density = 0.3, lie = 0.5, upper_k = 0.32, top = 3.0, gather = Vector2(-10.0, -19.0), wisp_scale = 0.05, sheets = 0.5},
}
var trench_mist: FogVolume


## The opening's air: the experiment's rain, drips and rain sounds from the
## opening's own spots, the ground mist settling in the trench, and the far
## war's sound. Called once the player exists.
func atmosphere(p: Node3D) -> void:
	var drip: Array[Vector3] = []
	var creak: Array[Vector3] = []
	for pair: Array in [[L.LEFT, -1.0], [L.RIGHT, 1.0]]:
		var wall: Array = pair[0]
		for i in wall.size() - 1:
			var a := _pt(wall, i)
			var b := _pt(wall, i + 1)
			var inw := -_out_normal(wall, i, float(pair[1]))
			var n := maxi(1, int(a.distance_to(b) / 2.0))
			for k in n:
				var q := a.lerp(b, (k + 0.5) / n) + inw * 0.12
				var t := L.floor_y(q.y) + lerpf(float(wall[i][2]), float(wall[i + 1][2]), (k + 0.5) / n)
				drip.append(L.world(q.x, t - 0.05, q.y))
				creak.append(L.world(q.x, t * 0.5, q.y))
	var water: Array[Vector3] = []
	for pd: Array in _puds:
		water.append(L.world(float(pd[0]), L.floor_y(float(pd[1])), float(pd[1])))
	weather = WitzkriegAtmosphere.new()
	weather.name = "Weather"
	add_child(weather)
	weather.setup_authored({drip = drip, creak = creak, water = water}, p)
	# (Andrew, 3 Dec: the drips looked cheap and cartoony) fewer, much finer,
	# shaded water catching the light, not bright unshaded streaks
	var dq := QuadMesh.new()
	dq.size = Vector2(0.0045, 0.04)
	var dm := StandardMaterial3D.new()
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	dm.albedo_texture = WitzkriegAtmosphere._streak_tex()
	dm.albedo_color = Color(0.5, 0.52, 0.54, 0.3)
	dm.roughness = 0.08
	dm.metallic_specular = 1.0
	dq.material = dm
	for d: GPUParticles3D in weather.drips:
		d.amount = 2
		d.lifetime = 0.6
		d.draw_pass_1 = dq
	# the rain and drips stay out of the reflection probe's one capture
	for n in weather.find_children("*", "GPUParticles3D", true, false):
		(n as VisualInstance3D).layers = 2
	ambience = OpeningAmbience.new()
	ambience.name = "Ambience"
	add_child(ambience)
	ambience.setup(p)
	# the ground mist: low and drifting, thickest down in the trench
	mist = FogVolume.new()
	mist.name = "GroundMist"
	mist.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	mist.size = Vector3(90.0, 8.0, 110.0)
	mist.position = L.world(2.0, 2.0, 20.0)
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/ground_mist.gdshader")
	fm.set_shader_parameter("noise_tex", TrenchArt.tex("noise"))
	fm.set_shader_parameter("ground_y", 2.0)
	fm.set_shader_parameter("nml_z", -1.0e5)
	fm.set_shader_parameter("tint", LOOK.air_tint)
	fm.set_shader_parameter("bank_tint", (LOOK.air_tint as Color).lightened(0.12))
	for k: String in WitzkriegAtmosphere.GROUND_MIST:
		fm.set_shader_parameter(k, WitzkriegAtmosphere.GROUND_MIST[k])
	fm.set_shader_parameter("density", LOOK.mist_density)
	mist.material = fm
	add_child(mist)
	# (Andrew, 5 Dec: the T-junction seen from the reference's place, but hazy;
	# then: the haze "just looks like a translucent white screen", not a mist)
	# the even ellipsoid of air over the junction is gone; mist lies in the
	# trench instead, thick at the floor, in wisps and sheets, darker where it is
	# thickest, gathering from the bend toward the T and filling it
	var tm := FogVolume.new()
	tm.name = "TrenchMist"
	tm.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	tm.size = Vector3(TRENCH_MIST.box.x, 3.6, TRENCH_MIST.box.y)     # floor - 0.5 to its top (3.0) and a little over
	tm.position = L.world(TRENCH_MIST.centre.x, L.floor_y(20.0) + 1.3, TRENCH_MIST.centre.y)
	var tmm := ShaderMaterial.new()
	tmm.shader = load("res://shaders/witzkrieg_trench_mist.gdshader")
	tmm.set_shader_parameter("noise_tex", TrenchArt.tex("noise"))
	tmm.set_shader_parameter("floor_y", L.floor_y(20.0))
	tmm.set_shader_parameter("tint", (LOOK.air_tint as Color).darkened(0.04))
	tmm.set_shader_parameter("deep_tint", (LOOK.air_tint as Color).darkened(0.3))
	for k: String in TRENCH_MIST.shader:
		tmm.set_shader_parameter(k, TRENCH_MIST.shader[k])
	tm.material = tmm
	add_child(tm)
	trench_mist = tm
	_occlusion()


## The far war in the background: smoke drifting left from behind the ruin,
## the fire at its right with a little warm light, and shattered trees on the
## rise (Stage G; the reference's airship is left out, A19).
func _real_far(rx: float, rz: float, rb: float, rs: float) -> void:
	var smoke := StandardMaterial3D.new()
	smoke.albedo_texture = load("res://art/level/fx_billow.png")
	smoke.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smoke.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke.vertex_color_use_as_albedo = true
	smoke.disable_receive_shadows = true
	var fire_at := L.world(rx + rs * 0.42, rb + 1.0, rz)
	var col := TrenchArt.make_column(smoke, fire_at + Vector3(0, 2.0, 0), 1.25, 0.07, 0.3)
	col.direction = Vector3(0.15, 1.0, 0.0)             # the wind takes it off to the right, as in the reference
	# (Andrew, 4 Dec eve: the smoke was blocky) many more, smaller, fainter
	# puffs that overlap into a soft plume: dark and dense low over the fire,
	# greying, spreading and thinning as the wind takes it right
	col.amount = 320
	col.lifetime = 45.0
	col.preprocess = 45.0
	(col.mesh as QuadMesh).size = Vector2.ONE * 20.0
	col.emission_sphere_radius = 5.0
	col.spread = 22.0
	col.initial_velocity_min = 0.9
	col.initial_velocity_max = 1.4
	col.gravity = Vector3(0.1, 0.03, 0.02)
	col.scale_amount_min = 0.7
	col.scale_amount_max = 1.5
	var sc := Curve.new()
	sc.max_value = 6.0
	sc.add_point(Vector2(0, 0.6))
	sc.add_point(Vector2(0.35, 2.0))
	sc.add_point(Vector2(1, 4.0))
	col.scale_amount_curve = sc
	var sg := Gradient.new()
	sg.set_color(0, Color(0.06, 0.055, 0.05, 0.0))
	sg.add_point(0.04, Color(0.06, 0.055, 0.05, 0.6))
	sg.add_point(0.35, Color(0.11, 0.11, 0.11, 0.45))
	sg.add_point(0.7, Color(0.18, 0.18, 0.18, 0.24))
	sg.set_color(sg.get_point_count() - 1, Color(0.26, 0.26, 0.26, 0.0))
	col.color_ramp = sg
	layers.Background.add_child(col)
	var flame := StandardMaterial3D.new()
	flame.albedo_texture = load("res://art/level/fx_fire.png")
	flame.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flame.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.vertex_color_use_as_albedo = true
	flame.disable_fog = true                            # the haze would wash it to pink; dimmed by hand
	flame.albedo_color = Color(0.75, 0.5, 0.32)
	var f := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 9.0
	q.material = flame
	f.mesh = q
	f.amount = 26
	f.lifetime = 1.1
	f.preprocess = 2.0
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 3.0
	f.direction = Vector3.UP
	f.spread = 15.0
	f.initial_velocity_min = 2.0
	f.initial_velocity_max = 4.0
	f.gravity = Vector3(0, 2.0, 0)
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.6, 0.25, 0.0))
	g.add_point(0.15, Color(1.0, 0.55, 0.2, 0.85))
	g.add_point(0.6, Color(0.9, 0.3, 0.08, 0.5))
	g.set_color(g.get_point_count() - 1, Color(0.3, 0.1, 0.05, 0.0))
	f.color_ramp = g
	f.position = fire_at + Vector3(0, 2.0, 0)
	layers.Background.add_child(f)
	var halo := MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(46.0, 30.0)
	halo.mesh = hq
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hm.disable_fog = true
	hm.albedo_texture = _soft_disc()
	hm.albedo_color = Color(0.55, 0.26, 0.1, 0.55)
	halo.material_override = hm
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.position = fire_at + Vector3(0, 4.0, 0)
	layers.Background.add_child(halo)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.5, 0.2)
	glow.light_energy = 6.0
	glow.omni_range = 40.0
	glow.shadow_enabled = false
	glow.light_volumetric_fog_energy = 2.0
	glow.position = fire_at + Vector3(0, 6.0, 0)
	layers.Background.add_child(glow)
	_trees()


## Shattered trees: a broken trunk with a jagged top and a few snapped limbs,
## near black against the haze. Placed where the reference has them (TREES),
## their shapes seeded.
func _trees() -> void:
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.12, 0.11, 0.1)
	bark.roughness = 0.95
	for t: Array in L.TREES:
		var x := float(t[0])
		var z := float(t[1])
		var h := float(t[2])
		var r := _rng_for("tree%d_%d" % [int(x), int(z)])
		var base := L.world(x, _bg_h(x, z, L.RIDGE) - 0.3, z)
		var root := Node3D.new()
		root.position = base
		root.rotation = Vector3(r.randf_range(-0.06, 0.06), r.randf() * TAU, r.randf_range(-0.08, 0.08))
		layers.Background.add_child(root)
		var trunk := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.07
		cm.bottom_radius = 0.3 + h * 0.015
		cm.height = h
		cm.radial_segments = 7
		trunk.mesh = cm
		trunk.material_override = bark
		trunk.position = Vector3(0, h * 0.5, 0)
		trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(trunk)
		for k in r.randi_range(1, 3):
			var lh := h * r.randf_range(0.18, 0.35)
			var limb := MeshInstance3D.new()
			var lm := CylinderMesh.new()
			lm.top_radius = 0.03
			lm.bottom_radius = 0.09
			lm.height = lh
			lm.radial_segments = 5
			limb.mesh = lm
			limb.material_override = bark
			var y := h * r.randf_range(0.45, 0.85)
			limb.transform = Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis(Vector3.FORWARD, r.randf_range(0.5, 1.0)), Vector3(0, y, 0)) * Transform3D(Basis(), Vector3(0, lh * 0.5, 0))
			limb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(limb)



## A soft round falloff (the fire's glow on the smoke and air).
static func _soft_disc() -> ImageTexture:
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5 - n * 0.5, y + 0.5 - n * 0.5).length() / (n * 0.5)
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 2.2)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)


## (Stage F) The puddles: still brown water lying in the hollows (PUDDLES),
## just under the floor, mirroring the sky and the posts through the silt
## (Andrew, 3 Dec: as reflective, and as brown, as the reference's).
func _puddles() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/witzkrieg_opening_puddle.gdshader")
	m.set_shader_parameter("noise_tex", TrenchArt.tex("noise"))
	# (Andrew, 4 Dec eve: the sky in the water too bright) the reference's
	# reflected sky reads a cool mid grey (about 0.46 against our 0.59, and
	# warmer): less of it, and neutral
	m.set_shader_parameter("reflection_gain", 0.38)
	m.set_shader_parameter("reflectance", Color(0.56, 0.55, 0.53))
	for pd: Array in _puds:
		var x := float(pd[0])
		var z := float(pd[1])
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var seg := 28
		var r := _rng_for("puddle%d" % int(z * 10))
		var rim: Array[Vector3] = []
		for k in seg:
			var a := TAU * k / seg
			var w := 1.0 + 0.12 * sin(a * 3.0 + r.randf() * 6.0) + 0.1 * sin(a * 7.0 + 1.3) + r.randf_range(-0.05, 0.05)
			rim.append(Vector3(cos(a) * float(pd[2]) * w, 0, -sin(a) * float(pd[3]) * w))
		for k in seg:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0, 0))
			st.add_vertex(Vector3.ZERO)
			st.set_uv(Vector2(1, 0))
			st.add_vertex(rim[(k + 1) % seg])
			st.set_uv(Vector2(1, 0))
			st.add_vertex(rim[k])
		var mi := MeshInstance3D.new()
		mi.name = "puddle"
		mi.mesh = st.commit()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = L.world(x, L.floor_y(z) - 0.008, z)
		mi.layers = MIRROR_SKIP
		layers.Ground.add_child(mi)
	var wm := _duck_water(m)
	_probe()
	_mirror([m, wm])


## Water lying in the walk's hollow under the duckboards near the puddles,
## showing as glints between the slats (the reference's), in patches.
func _duck_water(puddle_mat: ShaderMaterial) -> ShaderMaterial:
	var m := puddle_mat.duplicate() as ShaderMaterial
	m.set_shader_parameter("patches", 1.0)
	var pts: Array[Vector2] = []
	for q: Array in L.DUCK:
		pts.append(Vector2(float(q[0]), float(q[1])))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := L.DUCK_W * 0.5 + 0.08
	var s := 0.0
	var total := 0.0
	for i in pts.size() - 1:
		total += pts[i].distance_to(pts[i + 1])
	var prev: Array = []
	while s <= total:
		var at: Array = _along(pts, s)
		var p: Vector2 = at[0]
		var d: Vector2 = at[1]
		var nrm := Vector2(-d.y, d.x)
		var row := []
		if p.y >= 1.2 and p.y <= 7.6:
			var y := L.floor_y(p.y) - 0.042
			for k in 3:
				var off := (k - 1.0) * half
				var q := p + nrm * off
				row.append([L.world(q.x, y, q.y), absf(k - 1.0)])
		if not prev.is_empty() and not row.is_empty():
			for k in 2:
				var a0: Array = prev[k]
				var a1: Array = prev[k + 1]
				var b0: Array = row[k]
				var b1: Array = row[k + 1]
				for v: Array in [a0, b0, a1, a1, b0, b1]:
					st.set_normal(Vector3.UP)
					st.set_uv(Vector2(float(v[1]), 0.0))
					st.add_vertex(v[0])
		prev = row
		s += 0.25
	var mi := MeshInstance3D.new()
	mi.name = "walk_water"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = MIRROR_SKIP
	layers.Ground.add_child(mi)
	return m


## (Andrew, 3 Dec: the puddles should reflect like the reference's) A
## reflection probe over the stretch with the puddles: the trench captured
## once, box-projected onto its walls, so the water (and the wet boards and
## mud) mirror the posts, boards and sky even off screen. The screen-space
## reflections refine it where they can. The rain is kept out of it (layer 2).
var probe: ReflectionProbe


func _probe() -> void:
	probe = ReflectionProbe.new()
	probe.name = "TrenchReflections"
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.box_projection = true
	probe.interior = false                       # the sky shows in it
	probe.size = Vector3(5.2, 4.5, 11.0)
	probe.position = L.world(0.75, L.floor_y(3.8) + 2.0, 3.8)
	probe.origin_offset = Vector3(0, -1.55, 0)     # captured from just above the floor, where the water is
	probe.max_distance = 300.0
	probe.cull_mask = 1 | 4                    # the scene and the lanterns, not the rain (2)
	probe.intensity = 1.0
	# reflections only: its ambient (captured near the floor, dark) would put out
	# the ambient light on everything in its box; this keeps the environment's
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	probe.blend_distance = 0.6
	layers.Ground.add_child(probe)


# --- (Andrew, 4 Dec) the planar reflection --------------------------------------------------
## A second camera, the player's mirrored in the water's plane, renders the
## trench at a fraction of the screen's size into a texture the puddles show
## (their shader samples it where they stand on screen). So the water holds
## the parapet, posts, lanterns and the sky beyond them as the reference's
## does. It renders only while a puddle is in view and near; the lightest
## settings (no volumetric air, screen-space effects, glow or omni shadows),
## a quarter of the screen's size, nothing past 45 m, every other frame.
## (The ground stays in it, though it is never seen from below: on its own
## layer it would lose the blood and impact decals, which project onto layer
## 1 only.)
## The water itself, the rain and drips are left out of it.
const MIRROR_SCALE := 0.25                ## of the screen's size (4 Dec: 0.4 cost 3.9 ms on the M2 with the rest)
const MIRROR_FAR := 45.0                  ## the mirror draws nothing farther (the ridge, ruin, trees, smoke): the sky still shows
const MIRROR_SKIP := 16                   ## layer 5: the water (and what else the mirror leaves out)
static var mirror_on := true              ## the bench switches it (F9)
var mirror_vp: SubViewport
var mirror_cam: Camera3D
var mirror_y := 0.0
var mirror_active := false
var _mirror_frame := 0


func _mirror(mats: Array) -> void:
	mirror_y = L.floor_y(float(L.PUDDLES[0][1])) - 0.008
	mirror_vp = SubViewport.new()
	mirror_vp.name = "PuddleReflection"
	mirror_vp.size = Vector2i(768, 432)
	mirror_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	mirror_vp.positional_shadow_atlas_size = 0
	mirror_vp.msaa_3d = Viewport.MSAA_DISABLED
	mirror_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	mirror_vp.audio_listener_enable_3d = false
	add_child(mirror_vp)
	mirror_cam = Camera3D.new()
	mirror_cam.name = "MirrorCamera"
	mirror_cam.cull_mask = 0xFFFFF & ~(2 | MIRROR_SKIP)
	mirror_vp.add_child(mirror_cam)
	mirror_cam.current = true
	var tex := mirror_vp.get_texture()
	for m: ShaderMaterial in mats:
		m.set_shader_parameter("reflection", tex)
		m.set_shader_parameter("planar", 1.0)


## The mirror's own air: the scene's environment without the costly passes,
## its tone left linear (the puddles' pass tones it with everything else).
func _mirror_env() -> void:
	var src := get_world_3d().environment
	if src == null:
		return
	var e := src.duplicate() as Environment
	e.volumetric_fog_enabled = false
	e.ssr_enabled = false
	e.ssao_enabled = false
	e.ssil_enabled = false
	e.sdfgi_enabled = false
	e.glow_enabled = false
	e.adjustment_enabled = false
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.tonemap_exposure = 1.0
	mirror_cam.environment = e


func _mirror_update() -> void:
	if mirror_cam == null:
		return
	var cam := get_viewport().get_camera_3d()
	var on := mirror_on and cam != null and _puddles_seen(cam)
	if on != mirror_active:
		mirror_active = on
		_mirror_frame = 0
		if not on:
			mirror_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if not on:
		return
	# (4 Dec, the F9 numbers: 3.1 ms) every other frame: each image serves two
	# frames, a frame behind when the view moves (hard to see in a puddle)
	_mirror_frame += 1
	if _mirror_frame % 2 == 0:
		return
	mirror_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	if mirror_cam.environment == null:
		_mirror_env()
	var vs := get_viewport().get_visible_rect().size
	var want := Vector2i(maxi(64, int(vs.x * MIRROR_SCALE)), maxi(36, int(vs.y * MIRROR_SCALE)))
	if mirror_vp.size != want:
		mirror_vp.size = want
	mirror_cam.global_transform = mirror_transform(cam.global_transform, mirror_y)
	mirror_cam.fov = cam.fov
	mirror_cam.keep_aspect = cam.keep_aspect
	mirror_cam.near = cam.near
	mirror_cam.far = minf(cam.far, MIRROR_FAR)


## A camera's transform mirrored in the horizontal plane at height y (kept
## right-handed: its image comes out flipped left to right, which the
## puddles' shader undoes).
static func mirror_transform(t: Transform3D, y: float) -> Transform3D:
	var m := Basis(Vector3(1, 0, 0), Vector3(0, -1, 0), Vector3(0, 0, 1)) * t.basis
	return Transform3D(Basis(-m.x, m.y, m.z), Vector3(t.origin.x, 2.0 * y - t.origin.y, t.origin.z))


## Any puddle (or the walk's water) in view and within 25 m.
func _puddles_seen(cam: Camera3D) -> bool:
	var at := cam.global_position
	for pd: Array in _puds:
		var c := L.world(float(pd[0]), L.floor_y(float(pd[1])), float(pd[1]))
		if c.distance_to(at) > 25.0:
			continue
		for o: Vector3 in [Vector3.ZERO, Vector3(float(pd[2]), 0, 0), Vector3(-float(pd[2]), 0, 0), Vector3(0, 0, float(pd[3])), Vector3(0, 0, -float(pd[3]))]:
			if cam.is_position_in_frustum(c + o):
				return true
	for z: float in [1.5, 3.0, 4.5, 6.0, 7.5]:
		var at2: Array = _duck_at(z)
		if at2[0].distance_to(at) < 25.0 and cam.is_position_in_frustum(at2[0]):
			return true
	return false


func _duck_at(z: float) -> Array:
	var x := float(L.DUCK[0][0])
	for i in L.DUCK.size() - 1:
		var a: Array = L.DUCK[i]
		var b: Array = L.DUCK[i + 1]
		if z >= float(a[1]) and z <= float(b[1]):
			x = lerpf(float(a[0]), float(b[0]), (z - float(a[1])) / (float(b[1]) - float(a[1])))
	return [L.world(x, L.floor_y(z), z)]

