class_name WitzkriegKit
extends RefCounted
## Witzkrieg's environment kit (the art pass, 2 Dec 2026): the supplied
## models, and the procedural pieces simple enough to make well in code
## (decorative barbed wire, hurricane lanterns, an enamel mug, cable, cloth,
## puddles). Every mesh and material here is made once and shared by every
## instance (static caches), so a level places them with MultiMeshes and
## the cost does not grow with the count of materials.
##
## Supplied models (art/witzkrieg/env/, Tripo, normalised to 1 m, Y up, origin
## bottom-centre; see docs/witzkrieg/ART_DIRECTION.md for the audit):
##   timber_wall     a run of boarded retaining wall on posts, a broken middle
##   timber_wall_intact  the same wall whole (made from Andrew's reference)
##   sandbag_course  two courses of five bags: a parapet section
##   sandbag_burlap, sandbag_canvas   single bags
##   ammo_crate      a strapped wooden ammunition box
##   stahlhelm       a painted steel helmet

const ENV := "res://art/witzkrieg/env/%s.glb"
## Real-world size of each model's longest side (m): Tripo normalises to 1.
const SIZE := {
	timber_wall = 2.6, timber_wall_intact = 2.6, sandbag_course = 2.5, sandbag_burlap = 0.62, sandbag_canvas = 0.58,
	ammo_crate = 0.72, stahlhelm = 0.31,
	# (A19, the opening) Andrew's models, at real size
	supply_crate = 1.0, shovel = 1.1, hurricane_lantern = 0.36, barrel = 1.0, ruined_church = 32.0,
}
## How each model's material sits in the trench's palette, and how water takes it.
const LOOK := {
	timber_wall = {saturation = 0.75, darken = 0.82, porosity = 0.6, sheen = 0.55, stain = 0.65, streaks = 0.7},
	timber_wall_intact = {saturation = 0.75, darken = 0.85, porosity = 0.6, sheen = 0.5, stain = 0.65, streaks = 0.7},
	sandbag_course = {saturation = 0.7, darken = 0.78, porosity = 0.75, sheen = 0.35, stain = 0.4, streaks = 0.3},
	sandbag_burlap = {saturation = 0.7, darken = 0.78, porosity = 0.75, sheen = 0.35, stain = 0.5, streaks = 0.2},
	sandbag_canvas = {saturation = 0.55, darken = 0.72, porosity = 0.7, sheen = 0.3, stain = 0.5, streaks = 0.2},
	ammo_crate = {saturation = 0.8, darken = 0.85, porosity = 0.55, sheen = 0.6, stain = 0.45, streaks = 0.5},
	stahlhelm = {saturation = 0.8, darken = 0.9, porosity = 0.15, sheen = 0.8, stain = 0.35, streaks = 0.0},
	supply_crate = {saturation = 0.72, darken = 0.8, porosity = 0.6, sheen = 0.5, stain = 0.55, streaks = 0.6},
	shovel = {saturation = 0.8, darken = 1.0, porosity = 0.3, sheen = 0.9, stain = 0.4, streaks = 0.3},
	hurricane_lantern = {saturation = 0.7, darken = 0.85, porosity = 0.1, sheen = 0.7, stain = 0.2, streaks = 0.0},
	barrel = {saturation = 0.72, darken = 0.8, porosity = 0.6, sheen = 0.55, stain = 0.5, streaks = 0.6},
	ruined_church = {saturation = 0.55, darken = 0.72, porosity = 0.5, sheen = 0.15, stain = 0.3, streaks = 0.4},
}

static var _models := {}           # name -> {mesh, material, aabb, tris}
static var _mats := {}             # name -> Material (procedural pieces)
static var _meshes := {}           # name -> Mesh (procedural pieces)


# --- the supplied models -------------------------------------------------------------
## The model's mesh, its shared wet material and its bounds (in the model's own
## units: the longest side 1).
static func model(name_: String) -> Dictionary:
	if _models.has(name_):
		return _models[name_]
	var info := {mesh = null, material = null, aabb = AABB(), tris = 0}
	var ps := load(ENV % name_) as PackedScene
	if ps:
		var root := ps.instantiate()
		var mi: MeshInstance3D = root if root is MeshInstance3D else root.find_children("*", "MeshInstance3D", true, false).front() as MeshInstance3D
		if mi and mi.mesh:
			info.mesh = mi.mesh
			info.aabb = mi.mesh.get_aabb()
			for s in mi.mesh.get_surface_count():
				info.tris += mi.mesh.surface_get_array_len(s) / 3 if mi.mesh.surface_get_format(s) & Mesh.ARRAY_FORMAT_INDEX == 0 else (mi.mesh as ArrayMesh).surface_get_array_index_len(s) / 3
			var src: Material = mi.get_active_material(0)
			info.material = _wet_material(name_, src as BaseMaterial3D)
		root.free()
	_models[name_] = info
	return info


## (3 Dec, the frame-time benchmark) A wall panel cut to the window between two
## posts, model-space x from lo to hi: the triangles clipped at those planes
## (every vertex attribute interpolated), once per window and cached. It
## replaces the shaders' per-instance `discard`, which made the walls run
## their full shader in every depth and shadow pass (5.6 ms on the M2 at 75 %).
## Looks the same: the cut is at the same place, in the geometry.
static var _clips := {}


static func clipped(name_: String, mesh: Mesh, lo: float, hi: float) -> Mesh:
	var key := "%s|%.5f|%.5f" % [name_, lo, hi]
	if _clips.has(key):
		return _clips[key]
	var bb := mesh.get_aabb()
	var planes: Array = []                      # [at, side]: keep (x - at) * side >= 0
	if lo > bb.position.x + 1e-5:
		planes.append([lo, 1.0])
	if hi < bb.end.x - 1e-5:
		planes.append([hi, -1.0])
	if planes.is_empty():
		_clips[key] = mesh
		return mesh
	var out := ArrayMesh.new()
	for si in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(si)
		# the mesh's own vertices are kept (indexed); a triangle across a cut
		# gets its clipped corners appended, every attribute interpolated
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var tg: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT] if arr[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2] if arr[Mesh.ARRAY_TEX_UV2] != null else PackedVector2Array()
		var cl: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if idx.is_empty():
			idx.resize(v.size())
			for i in v.size():
				idx[i] = i
		var oi := PackedInt32Array()
		for t in idx.size() / 3:
			var p: Array = [idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]]
			var inside := true
			var outside := false
			for pl: Array in planes:
				var n_in := 0
				for vi: int in p:
					if (v[vi].x - float(pl[0])) * float(pl[1]) >= 0.0:
						n_in += 1
				inside = inside and n_in == 3
				outside = outside or n_in == 0
			if outside:
				continue
			if not inside:
				for pl: Array in planes:
					var at := float(pl[0])
					var side := float(pl[1])
					var res: Array = []
					var n := p.size()
					for i in n:
						var a: int = p[i]
						var b: int = p[(i + 1) % n]
						var da := (v[a].x - at) * side
						var db := (v[b].x - at) * side
						if da >= 0.0:
							res.append(a)
						if (da >= 0.0) != (db >= 0.0):
							var k := da / (da - db)
							v.append(v[a].lerp(v[b], k))
							if not nr.is_empty():
								nr.append(nr[a].lerp(nr[b], k).normalized())
							if not tg.is_empty():
								var t3 := Vector3(tg[a * 4], tg[a * 4 + 1], tg[a * 4 + 2]).lerp(Vector3(tg[b * 4], tg[b * 4 + 1], tg[b * 4 + 2]), k).normalized()
								tg.append_array(PackedFloat32Array([t3.x, t3.y, t3.z, tg[a * 4 + 3]]))
							if not uv.is_empty():
								uv.append(uv[a].lerp(uv[b], k))
							if not uv2.is_empty():
								uv2.append(uv2[a].lerp(uv2[b], k))
							if not cl.is_empty():
								cl.append(cl[a].lerp(cl[b], k))
							res.append(v.size() - 1)
					p = res
					if p.size() < 3:
						break
			for k in range(1, p.size() - 1):          # a fan of triangles
				oi.append_array(PackedInt32Array([p[0], p[k], p[k + 1]]))
		if oi.is_empty():
			continue
		var na := []
		na.resize(Mesh.ARRAY_MAX)
		na[Mesh.ARRAY_VERTEX] = v
		na[Mesh.ARRAY_INDEX] = oi
		if not nr.is_empty():
			na[Mesh.ARRAY_NORMAL] = nr
		if not tg.is_empty():
			na[Mesh.ARRAY_TANGENT] = tg
		if not uv.is_empty():
			na[Mesh.ARRAY_TEX_UV] = uv
		if not uv2.is_empty():
			na[Mesh.ARRAY_TEX_UV2] = uv2
		if not cl.is_empty():
			na[Mesh.ARRAY_COLOR] = cl
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, na)
		out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(si))
	_clips[key] = out
	return out


static func _wet_material(name_: String, src: BaseMaterial3D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/witzkrieg_wet_pbr.gdshader")
	if src:
		m.set_shader_parameter("albedo_tex", src.albedo_texture)
		m.set_shader_parameter("mr_tex", src.roughness_texture if src.roughness_texture else src.metallic_texture)
		m.set_shader_parameter("normal_tex", src.normal_texture)
		m.set_shader_parameter("normal_strength", src.normal_scale if src.normal_enabled else 1.0)
	var look: Dictionary = LOOK.get(name_, {})
	m.set_shader_parameter("saturation", look.get("saturation", 0.8))
	m.set_shader_parameter("darken", look.get("darken", 0.85))
	m.set_shader_parameter("wet_noise", TrenchArt.tex("noise"))
	m.set_shader_parameter("wet_porosity", look.get("porosity", 0.6))
	m.set_shader_parameter("wet_sheen", look.get("sheen", 0.5))
	m.set_shader_parameter("wet_mud_stain", look.get("stain", 0.4))
	m.set_shader_parameter("wet_streaks", look.get("streaks", 0.3))
	m.set_shader_parameter("wetness", 0.0)
	return m


## Real metres per model unit for `name_` (its longest side becomes SIZE).
static func unit(name_: String) -> float:
	return float(SIZE.get(name_, 1.0))


# --- shared materials for the procedural pieces -----------------------------------------
static func material(key: String) -> Material:
	if _mats.has(key):
		return _mats[key]
	var m: Material
	match key:
		"wire":
			# old barbed wire: thin, dark, rusted; no metallic gleam
			var s := StandardMaterial3D.new()
			s.albedo_texture = load("res://art/trench/pbr/rusty_metal_04/rusty_metal_04_diff_2k.png")
			s.albedo_color = Color(0.42, 0.36, 0.32)
			s.uv1_scale = Vector3(8.0, 1.0, 1.0)
			s.metallic = 0.35
			s.roughness = 0.62
			s.disable_receive_shadows = false
			m = s
		"lantern_tin":
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(0.17, 0.15, 0.13)
			s.metallic = 0.6
			s.roughness = 0.5
			m = s
		"lantern_glass":
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(1.0, 0.78, 0.5, 0.42)
			s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			s.emission_enabled = true
			s.emission = Color(1.0, 0.6, 0.28)
			s.emission_energy_multiplier = 1.6
			s.roughness = 0.08
			s.cull_mode = BaseMaterial3D.CULL_DISABLED
			m = s
		"flame":
			var s := StandardMaterial3D.new()
			s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			s.albedo_color = Color(1.0, 0.72, 0.35)
			s.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
			s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			s.albedo_texture = _flame_tex()
			s.emission_enabled = true
			s.emission = Color(1.0, 0.62, 0.25)
			s.emission_energy_multiplier = 4.0
			m = s
		"enamel":
			# a chipped white enamel mug, gone grey, dark rim
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(0.55, 0.55, 0.52)
			s.roughness = 0.25
			s.metallic = 0.0
			m = s
		"cable":
			var s := StandardMaterial3D.new()
			s.albedo_color = Color(0.06, 0.055, 0.05)
			s.roughness = 0.4
			m = s
		"canvas":
			var s := StandardMaterial3D.new()
			s.albedo_texture = load("res://art/level/canvas.png")
			s.normal_enabled = true
			s.normal_texture = load("res://art/level/canvas_n.png")
			s.albedo_color = Color(0.42, 0.38, 0.3)
			s.roughness = 0.75
			s.uv1_scale = Vector3(2.0, 2.0, 1.0)
			s.cull_mode = BaseMaterial3D.CULL_DISABLED
			m = s
		"puddle":
			var sm := ShaderMaterial.new()
			sm.shader = load("res://shaders/witzkrieg_puddle.gdshader")
			sm.set_shader_parameter("noise_tex", TrenchArt.tex("noise"))
			m = sm
		_:
			m = StandardMaterial3D.new()
	_mats[key] = m
	return m


# --- procedural meshes --------------------------------------------------------------------
## A tube along a polyline: `sides` round, radius r (shared by all points).
static func _tube(st: SurfaceTool, pts: PackedVector3Array, r: float, sides: int, u0 := 0.0) -> void:
	if pts.size() < 2:
		return
	var rings: Array = []
	var length := u0
	for i in pts.size():
		var t: Vector3
		if i == 0:
			t = pts[1] - pts[0]
		elif i == pts.size() - 1:
			t = pts[i] - pts[i - 1]
		else:
			t = pts[i + 1] - pts[i - 1]
		t = t.normalized()
		var side := t.cross(Vector3.UP)
		if side.length() < 0.1:
			side = t.cross(Vector3.RIGHT)
		side = side.normalized()
		var up := side.cross(t).normalized()
		if i > 0:
			length += pts[i].distance_to(pts[i - 1])
		var ring: Array = []
		for k in sides:
			var a := TAU * k / sides
			ring.append([pts[i] + (side * cos(a) + up * sin(a)) * r, (side * cos(a) + up * sin(a)), Vector2(length, float(k) / sides)])
		rings.append(ring)
	for i in rings.size() - 1:
		for k in sides:
			var k2 := (k + 1) % sides
			var a: Array = rings[i][k]
			var b: Array = rings[i][k2]
			var c: Array = rings[i + 1][k]
			var d: Array = rings[i + 1][k2]
			for v: Array in [a, c, b, b, c, d]:
				st.set_normal(v[1])
				st.set_uv(v[2])
				st.add_vertex(v[0])


## Decorative barbed wire, a few reusable variations (no gameplay): thin,
## dark, rusted, irregular, barbed.
##   coil      a concertina coil along +X, LENGTH long, sagging under its own
##             weight, uneven turns
##   crushed   a coil trodden half flat and pulled out of true
##   strands   two sagging strands between stakes, one snapped and hanging
static func wire(variant: String) -> Mesh:
	var key := "wire_" + variant
	if _meshes.has(key):
		return _meshes[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(variant) + 1917
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var strands: Array[PackedVector3Array] = []
	const LENGTH := 3.0
	match variant:
		"coil", "crushed":
			var squash := 0.55 if variant == "crushed" else 1.0
			var turns := 17 if variant == "coil" else 13
			var per := 16
			var pts := PackedVector3Array()
			var r0 := 0.34
			for i in turns * per + 1:
				var u := float(i) / (turns * per)
				var a := TAU * float(i) / per
				var rr := r0 * (1.0 + 0.12 * sin(u * 23.0 + rng.randf() * 0.4) + rng.randf_range(-0.04, 0.04))
				var x := u * LENGTH + sin(a) * 0.05 + rng.randf_range(-0.012, 0.012)
				var y := rr + cos(a) * rr * squash
				# heavier at the bottom; the whole coil sags between its ends
				y -= 0.08 * sin(u * PI)
				var z := sin(a) * rr * (1.0 if variant == "coil" else 0.8 + 0.3 * u)
				if variant == "crushed":
					y = maxf(y, 0.02)
					x += 0.12 * sin(u * 9.0)
				pts.append(Vector3(x, y, z))
			strands.append(pts)
		_:
			for s in 2:
				var pts := PackedVector3Array()
				var h := 0.35 + s * 0.38
				var cut := 1.7 if s == 1 else 99.0
				for i in 41:
					var x := LENGTH * i / 40.0
					if x > cut:
						break
					pts.append(Vector3(x, h - 0.07 * sin(x / LENGTH * PI) + rng.randf_range(-0.006, 0.006), rng.randf_range(-0.01, 0.01)))
				strands.append(pts)
			# the snapped end, hanging
			var hang := PackedVector3Array()
			var from := Vector3(1.7, 0.73 - 0.06, 0.0)
			for i in 12:
				var t := i / 11.0
				hang.append(from + Vector3(0.12 * t + 0.05 * sin(t * 6.0), -0.62 * t * t - 0.05 * t, 0.06 * sin(t * 4.0)))
			strands.append(hang)
	for pts: PackedVector3Array in strands:
		_tube(st, pts, 0.0026, 4)
		# barbs: a little twisted four-point knot every 11-14 cm
		var acc := 0.0
		var next := rng.randf_range(0.11, 0.14)
		for i in range(1, pts.size()):
			acc += pts[i].distance_to(pts[i - 1])
			if acc < next:
				continue
			acc = 0.0
			next = rng.randf_range(0.11, 0.14)
			var p := pts[i]
			var t := (pts[i] - pts[i - 1]).normalized()
			var b := Basis(t, rng.randf() * TAU)
			for k in 2:
				var d := (b * Vector3(0, cos(k * PI * 0.5 + 0.3), sin(k * PI * 0.5 + 0.3))).normalized() * 0.019
				var kink := t * 0.006
				_tube(st, PackedVector3Array([p - d + kink, p, p + d - kink]), 0.0016, 3)
	st.generate_tangents()
	var m := st.commit()
	_meshes[key] = m
	return m


## A wooden picket for wire (a split stake, slightly crooked), 1 m.
static func stake() -> Mesh:
	if _meshes.has("stake"):
		return _meshes["stake"]
	var b := BoxMesh.new()
	b.size = Vector3(0.045, 1.0, 0.045)
	_meshes["stake"] = b
	return b


## A hurricane lantern (procedural: the shape is simple enough), in two
## meshes: the tin (fount, guards, cap, side tubes, bail) and the globe.
## Origin at the bail's hook; it hangs down from there (~0.33 m).
static func lantern(part: String) -> Mesh:
	var key := "lantern_" + part
	if _meshes.has(key):
		return _meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if part == "glass":
		_lathe(st, [[0.026, -0.215], [0.044, -0.2], [0.056, -0.17], [0.058, -0.145], [0.05, -0.115], [0.034, -0.098], [0.022, -0.09]], 16)
	else:
		# fount (the oil tank), the burner collar, the cap and chimney top
		_lathe(st, [[0.0, -0.33], [0.068, -0.33], [0.072, -0.31], [0.07, -0.28], [0.055, -0.262], [0.034, -0.252], [0.0, -0.25]], 16)
		_lathe(st, [[0.03, -0.25], [0.032, -0.215], [0.0, -0.212]], 12)
		_lathe(st, [[0.0, -0.096], [0.04, -0.094], [0.05, -0.08], [0.04, -0.066], [0.022, -0.06], [0.018, -0.03], [0.0, -0.028]], 14)
		# the two side tubes up to the top, and the guard wires round the globe
		for s in [-1.0, 1.0]:
			_tube(st, PackedVector3Array([Vector3(0.066 * s, -0.29, 0), Vector3(0.07 * s, -0.2, 0), Vector3(0.062 * s, -0.11, 0), Vector3(0.04 * s, -0.075, 0)]), 0.006, 6)
		for k in 4:
			var a := TAU * (k + 0.5) / 4.0
			var d := Vector3(cos(a), 0, sin(a))
			_tube(st, PackedVector3Array([d * 0.034 + Vector3.UP * -0.25, d * 0.064 + Vector3.UP * -0.17, d * 0.056 + Vector3.UP * -0.11, d * 0.04 + Vector3.UP * -0.095]), 0.0018, 4)
		# the bail
		var bail := PackedVector3Array()
		for i in 13:
			var a := PI * i / 12.0
			bail.append(Vector3(cos(a) * 0.07, -0.08 + sin(a) * 0.075, 0.0))
		_tube(st, bail, 0.0022, 4)
	var m := st.commit()
	_meshes[key] = m
	return m


static func _lathe(st: SurfaceTool, prof: Array, seg: int) -> void:
	for i in prof.size() - 1:
		var a: Array = prof[i]
		var b: Array = prof[i + 1]
		for k in seg:
			var t0 := TAU * k / seg
			var t1 := TAU * (k + 1) / seg
			var p00 := Vector3(cos(t0) * float(a[0]), float(a[1]), sin(t0) * float(a[0]))
			var p01 := Vector3(cos(t1) * float(a[0]), float(a[1]), sin(t1) * float(a[0]))
			var p10 := Vector3(cos(t0) * float(b[0]), float(b[1]), sin(t0) * float(b[0]))
			var p11 := Vector3(cos(t1) * float(b[0]), float(b[1]), sin(t1) * float(b[0]))
			var nrm := (p10 - p00).cross(p01 - p00).normalized()
			if nrm.length() < 0.5:
				nrm = Vector3(cos(t0), 0.0, sin(t0))
			for v: Vector3 in [p00, p10, p01, p01, p10, p11]:
				st.set_normal(-nrm)
				st.set_uv(Vector2(float(k) / seg, float(i) / prof.size()))
				st.add_vertex(v)


## A chipped enamel mug, 9 cm.
static func mug() -> Mesh:
	if _meshes.has("mug"):
		return _meshes["mug"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_lathe(st, [[0.0, 0.0], [0.038, 0.0], [0.042, 0.006], [0.042, 0.085], [0.044, 0.09], [0.039, 0.09], [0.037, 0.012], [0.0, 0.012]], 18)
	var h := PackedVector3Array()
	for i in 9:
		var a := -PI * 0.5 + PI * i / 8.0
		h.append(Vector3(0.042 + cos(a) * 0.024, 0.045 + sin(a) * 0.026, 0.0))
	_tube(st, h, 0.004, 5)
	var m := st.commit()
	_meshes["mug"] = m
	return m


## A sagging cable between points (a telephone line along a wall).
static func cable(pts: PackedVector3Array) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fine := PackedVector3Array()
	for i in pts.size() - 1:
		for k in 8:
			var t := k / 8.0
			var p := pts[i].lerp(pts[i + 1], t)
			p.y -= 0.12 * sin(t * PI) * pts[i].distance_to(pts[i + 1]) / 2.0
			fine.append(p)
	fine.append(pts[pts.size() - 1])
	_tube(st, fine, 0.006, 5)
	st.generate_normals()
	return st.commit()


## A sheet of canvas hung from its top edge, sagging and creased: `w` wide,
## `h` hanging, `droop` how far its middle bellies out.
static func cloth(w: float, h: float, droop: float, seed_: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 14
	var ny := 10
	var grid: Array = []
	for j in ny + 1:
		var row: Array = []
		for i in nx + 1:
			var u := float(i) / nx
			var v := float(j) / ny
			var x := (u - 0.5) * w
			var y := -v * h * (1.0 - 0.06 * sin(u * PI))
			var z := droop * sin(u * PI) * (0.3 + 0.7 * v) + 0.025 * sin(u * 17.0 + rng.randf()) * v + rng.randf_range(-0.006, 0.006) * v
			row.append(Vector3(x, y, z))
		grid.append(row)
	for j in ny:
		for i in nx:
			var a: Vector3 = grid[j][i]
			var b: Vector3 = grid[j][i + 1]
			var c: Vector3 = grid[j + 1][i]
			var d: Vector3 = grid[j + 1][i + 1]
			var uvs := [Vector2(float(i) / nx, float(j) / ny), Vector2(float(i + 1) / nx, float(j) / ny), Vector2(float(i) / nx, float(j + 1) / ny), Vector2(float(i + 1) / nx, float(j + 1) / ny)]
			for idx: int in [0, 2, 1, 1, 2, 3]:
				st.set_uv(uvs[idx])
				st.add_vertex([a, b, c, d][idx])
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


## An irregular puddle: a flat disc with a ragged edge (`r` its mean radius),
## UV.x 0 at the middle to 1 at the edge (the shader fades it into the mud).
static func puddle(r: float, seed_: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 28
	var radii: Array[float] = []
	var ph := [rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU]
	for k in n:
		var a := TAU * k / n
		radii.append(r * (1.0 + 0.22 * sin(a * 2.0 + ph[0]) + 0.12 * sin(a * 3.0 + ph[1]) + 0.07 * sin(a * 7.0 + ph[2])) * Vector2(1.0, rng.randf_range(0.9, 1.0)).y)
	for ring in 3:
		var f0 := ring / 3.0
		var f1 := (ring + 1) / 3.0
		for k in n:
			var k2 := (k + 1) % n
			var a0 := TAU * k / n
			var a1 := TAU * k2 / n
			var p00 := Vector3(cos(a0), 0, sin(a0)) * radii[k] * f0
			var p01 := Vector3(cos(a1), 0, sin(a1)) * radii[k2] * f0
			var p10 := Vector3(cos(a0), 0, sin(a0)) * radii[k] * f1
			var p11 := Vector3(cos(a1), 0, sin(a1)) * radii[k2] * f1
			for v: Array in [[p00, f0], [p10, f1], [p01, f0], [p01, f0], [p10, f1], [p11, f1]]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(float(v[1]), 0.0))
				st.add_vertex(v[0])
	st.generate_tangents()
	return st.commit()


# --- textures ----------------------------------------------------------------------------
static var _flame: Texture2D
static var _mud_decal: Texture2D


static func _flame_tex() -> Texture2D:
	if _flame:
		return _flame
	var img := Image.create(16, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 16:
			var u := (x - 7.5) / 7.5
			var v := y / 31.0
			var wdt := 0.15 + 0.75 * sin(v * PI) * (1.0 - v * 0.4)
			var a := clampf(1.0 - absf(u) / maxf(wdt, 0.01), 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_flame = ImageTexture.create_from_image(img)
	return _flame


## Mud splashed up a wall's foot and spread on the floor by it: the trench's own
## mud, alpha ragged and fading upward (for a Decal).
static func mud_decal() -> Texture2D:
	if _mud_decal:
		return _mud_decal
	var src := (load("res://art/trench/polyhaven/brown_mud_03_diff_2k.png") as Texture2D).get_image()
	src.decompress()
	src.resize(256, 256, Image.INTERPOLATE_BILINEAR)
	var noise := FastNoiseLite.new()
	noise.seed = 1916
	noise.frequency = 0.03
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256:
		for x in 256:
			var c := src.get_pixel(x, y)
			var v := y / 255.0              # 0 the top of the decal, 1 its bottom (the foot of the wall)
			var nn := noise.get_noise_2d(x, y) * 0.5 + 0.5
			var edge := minf(minf(x, 255 - x) / 40.0, 1.0)
			var a := clampf(smoothstep(0.15, 0.85, v + (nn - 0.5) * 0.7) * edge, 0.0, 1.0)
			img.set_pixel(x, y, Color(c.r * 0.55, c.g * 0.5, c.b * 0.45, a))
	img.generate_mipmaps()
	_mud_decal = ImageTexture.create_from_image(img)
	return _mud_decal
