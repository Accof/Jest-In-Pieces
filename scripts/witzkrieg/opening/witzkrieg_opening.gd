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
## Duckboards, Props, Lights, Background.

const L := preload("res://scripts/witzkrieg/opening/opening_layout.gd")
const STEP := 0.2                        ## the ground grid near the trench (m)
const AREA := Rect2(-14.0, -12.0, 34.0, 38.0)   ## X, Z of that grid
const WALL_T := 0.3                      ## the boarding's thickness behind its face
const CUT_PAD := 0.35                    ## the floor runs this far under the walls (more than STEP, so the
                                         ## grid's slope up to the ground stays hidden behind the boarding)

var layers := {}
var collision_bodies := 0
var _mats := {}
var _flat := {}                          ## layer -> its geometry-only material
var _geom_only := false


func build() -> void:
	for n in ["Ground", "Structure", "Parapets", "Duckboards", "Props", "Lights", "Background"]:
		var nd := Node3D.new()
		nd.name = n
		add_child(nd)
		layers[n] = nd
	_ground()
	_walls(L.LEFT, -1.0)
	_walls(L.RIGHT, 1.0)
	_ends()
	_duckboards()
	_props()
	_lights()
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
		Duckboards = Color(0.25, 0.8, 0.95), Props = Color(0.95, 0.95, 0.95), Lights = Color(1.0, 0.6, 0.1), Background = Color(0.45, 0.45, 0.75)}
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
	for p: Vector2 in _offset_line(L.LEFT, -1.0, CUT_PAD):
		pts.append(p)
	var r := _offset_line(L.RIGHT, 1.0, CUT_PAD)
	r.reverse()
	for p: Vector2 in r:
		pts.append(p)
	return pts


## A wall's face line moved d outwards (side -1 left, +1 right), mitred at the joints.
func _offset_line(wall: Array, side: float, d: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in wall.size():
		out.append(_pt(wall, i) + _out_normal(wall, i, side) * d)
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
		return L.floor_y(p.y)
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
	return h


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
			st.set_normal(Vector3(hl - hr, 2.0 * STEP, -(hd - hu)).normalized())
			st.add_vertex(L.world(AREA.position.x + i * STEP, hs[j * nx + i], AREA.position.y + j * STEP))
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
	_add(layers.Ground, mesh, _mat("ground"), true)
	# the plain beyond the grid, at the ground's level, out to the background
	var g := 2.0
	for r: Rect2 in [Rect2(-400, -400, 400 + AREA.position.x, 430 + AREA.end.y), Rect2(AREA.end.x, -400, 400 - AREA.end.x, 430 + AREA.end.y),
			Rect2(AREA.position.x, -400, AREA.size.x, 400 + AREA.position.y)]:
		var pm := PlaneMesh.new()
		pm.size = r.size
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = _mat("ground")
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
	_add(layers.Structure, timber.commit(), _mat("timber"), false)
	_add(layers.Structure, bags.commit(), _mat("bags"), false)
	_add(layers.Parapets, par.commit(), _mat("parapet"), false)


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
	layers.Structure.add_child(body)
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
		layers.Structure.add_child(mi)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = bm.size
		cs.shape = box
		body.add_child(cs)
		body.transform = mi.transform
		layers.Structure.add_child(body)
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
	layers.Duckboards.add_child(mmi)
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
	_add(layers.Duckboards, st.commit(), _mat("duck"), false)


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
		layers.Props.add_child(mi)
		_prop_body(mi)
	# lantern 1's post, the mug, the shovel, the two canvases
	var post: Array = L.LANTERN_POST
	_box(layers.Props, "lantern_post", Vector3(0.2, float(post[2]), 0.2), L.world(float(post[0]), float(post[2]) * 0.5, float(post[1])), _mat("timber"), true)
	_cyl(layers.Props, "mug", 0.045, 0.1, L.world(-0.75, 1.26 + 0.05, 1.72), _mat("prop"))
	var shovel := _box(layers.Props, "shovel", Vector3(0.05, 1.1, 0.03), Vector3.ZERO, _mat("prop"), false)
	shovel.transform = Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(-18.0)), L.world(2.48, 0.52, 4.35))
	_box(layers.Props, "draped_canvas", Vector3(0.6, 1.28, 0.04), L.world(-0.77, 0.64, 1.47), _mat("canvas"), false)
	_box(layers.Props, "draped_canvas_top", Vector3(0.6, 0.03, 0.42), L.world(-0.77, 1.275, 1.7), _mat("canvas"), false)
	_box(layers.Props, "hanging_canvas", Vector3(0.03, 1.6, 1.0), L.world(2.67, 1.45, 3.1), _mat("canvas"), false)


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
		layers.Lights.add_child(s)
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
		var stake := _box(layers.Background, "stake", Vector3(0.08, 1.4, 0.08), Vector3.ZERO, _mat("timber"), false)
		stake.transform = Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(lean[k % lean.size()])), L.world(x, 1.85 + 0.65, z))
		k += 1
	for z: float in [6.0, 8.5, 11.0]:
		var stake := _box(layers.Background, "stake", Vector3(0.08, 1.2, 0.08), Vector3.ZERO, _mat("timber"), false)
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
	var xs := []
	for x in range(-420, 441, 30):
		xs.append(float(x))
	var zs := [AREA.end.y, 40.0, 70.0, 100.0, 130.0, 160.0, 190.0, 220.0, 260.0, 320.0, 420.0]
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
			_quad(st, a, b, c2, d, n)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat("far")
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
		layers.Background.add_child(tree)
	var r: Array = L.RUIN
	var rx := float(r[0])
	var rz := float(r[1])
	var rb := float(r[2])
	var rs := float(r[3])
	_box(layers.Background, "ruin_nave", Vector3(rs * 0.8, rs * 0.32, rs * 0.3), L.world(rx - rs * 0.08, rb + rs * 0.16, rz), _mat("far"), false)
	_box(layers.Background, "ruin_tower", Vector3(rs * 0.18, rs * 0.6, rs * 0.18), L.world(rx - rs * 0.32, rb + rs * 0.3, rz), _mat("far"), false)
	var fire := _cyl(layers.Background, "fire_marker", 1.6, 3.0, L.world(rx + rs * 0.45, rb + 1.5, rz), _mat("lamp"))
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The background's height: the ground level near the trench, rising to the
## ridge's crest (interpolated along X) and falling away behind it.
func _bg_h(x: float, z: float, ridge: Array) -> float:
	var crest_z := 200.0
	var crest_h := 10.0
	for i in ridge.size() - 1:
		var a: Array = ridge[i]
		var b: Array = ridge[i + 1]
		if x >= float(a[0]) and x <= float(b[0]):
			var t := (x - float(a[0])) / (float(b[0]) - float(a[0]))
			crest_z = lerpf(float(a[1]), float(b[1]), t)
			crest_h = lerpf(float(a[2]), float(b[2]), t)
	var g := 2.0
	if z <= crest_z:
		var t := clampf((z - AREA.end.y) / (crest_z - AREA.end.y), 0.0, 1.0)
		return g + (crest_h) * t * t * (3.0 - 2.0 * t)
	return g + crest_h * maxf(0.0, 1.0 - (z - crest_z) / 150.0)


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
