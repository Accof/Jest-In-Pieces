class_name Flesh
extends RefCounted
## Torn flesh for what comes off a body (1 Dec 2026, Andrew: the gibs looked
## cartoonish next to the rest of the gore).
##
## Before this a severed part ended in a flat disc of red with a flat cream
## circle for the bone, the same on the stump, and a blast threw one faceted
## gem shape in flat red over and over. Now:
## - `torn_end`: the end of a limb torn off. Ragged, lumpy meat bulging out of
##   the cut (torn muscle bundles standing out at different lengths), a
##   splintered bone standing out of it, hollow with marrow inside, and torn
##   flaps and strings of meat hanging over the edge. On a neck, the neck stands
##   torn out of the collar's hollow; on a waist, the belly is a torn hollow.
## - `chunk`: scraps of torn meat (lumpy, torn flat on one side, often with
##   yellow fat on another) and curved
##   shards of skull, in several shapes.
## Both use the real anatomy surfaces (ClownAnatomy: the muscle, bone and marrow
## textures, with their wet sheen and film of blood), so they match the insides
## shown in a blown-open chest or skull. The flat caps baked into the gib meshes
## ("Gore", "BoneCore" surfaces) give the shape of each cut: `cut_faces` reads
## them, and the torn end is grown over the same outline.

const RING_SIDES := 56
const TS: Array[float] = [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.69, 0.77, 0.84, 0.9, 0.94, 0.97, 1.0]
const MEAT_VARIANTS := 7
const SHARD_VARIANTS := 4

static var _fat: ShaderMaterial
static var _meat: ShaderMaterial
static var _hide: ShaderMaterial
static var _faces := {}         # mesh rid -> cut_faces()
static var _chunks := {}        # "meat3" / "shard1" -> ArrayMesh


## Torn muscle: the anatomy's muscle, under more blood.
static func meat() -> ShaderMaterial:
	if _meat == null:
		_meat = ClownAnatomy.material("muscle", Transform3D.IDENTITY)
		_meat.set_shader_parameter("show_all", true)
		_meat.set_shader_parameter("breaks", false)
		_meat.set_shader_parameter("blood_amount", 0.62)
		_meat.set_shader_parameter("tex_scale", 17.0)
	return _meat


static func bone() -> ShaderMaterial:
	return ClownAnatomy.exposed_materials()[0]


static func marrow() -> ShaderMaterial:
	return ClownAnatomy.exposed_materials()[1]


## Yellow subcutaneous fat: the cartilage surface, tinted and bloodied.
static func fat() -> ShaderMaterial:
	if _fat == null:
		_fat = ClownAnatomy.material("cartilage", Transform3D.IDENTITY)
		_fat.set_shader_parameter("show_all", true)
		_fat.set_shader_parameter("breaks", false)
		_fat.set_shader_parameter("tint", Color(0.82, 0.6, 0.36))
		_fat.set_shader_parameter("blood_amount", 0.62)
		_fat.set_shader_parameter("tex_scale", 26.0)
	return _fat


## Draws nothing: for the old flat caps where a torn end now stands.
static func hidden() -> ShaderMaterial:
	if _hide == null:
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled;\nvoid vertex() { VERTEX = vec3(0.0); }\nvoid fragment() { discard; }\n"
		_hide = ShaderMaterial.new()
		_hide.shader = sh
	return _hide


# --- the baked cuts ------------------------------------------------------------------

## The flat stump faces baked into a gib mesh, one per cut:
## {centre, normal (out of the part), ring (points round the cut, in order)}.
static func cut_faces(mesh: Mesh) -> Array:
	var key := mesh.get_rid()
	if _faces.has(key):
		return _faces[key]
	var out: Array = []
	for si in mesh.get_surface_count():
		var m := mesh.surface_get_material(si)
		if m == null or m.resource_name != "Gore":
			continue
		var arr := mesh.surface_get_arrays(si)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nrms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		if idx.is_empty():
			for i in verts.size():
				idx.append(i)
		# weld by position, then join the triangles of each fan
		var pid := {}
		var pos: Array[Vector3] = []
		var nsum: Array[Vector3] = []
		var vid := PackedInt32Array()
		for i in verts.size():
			var k := Vector3i(roundi(verts[i].x * 5000.0), roundi(verts[i].y * 5000.0), roundi(verts[i].z * 5000.0))
			if not pid.has(k):
				pid[k] = pos.size()
				pos.append(verts[i])
				nsum.append(Vector3.ZERO)
			vid.append(pid[k])
			if not nrms.is_empty():
				nsum[pid[k]] += nrms[i]
		var parent := range(pos.size())
		var find := func(x: int) -> int:
			while parent[x] != x:
				parent[x] = parent[parent[x]]
				x = parent[x]
			return x
		for t in range(0, idx.size() - 2, 3):
			var a: int = find.call(vid[idx[t]])
			for j in [1, 2]:
				var b: int = find.call(vid[idx[t + j]])
				if a != b:
					parent[b] = a
		var groups := {}
		var uses := {}
		for t in range(0, idx.size() - 2, 3):
			var r: int = find.call(vid[idx[t]])
			if not groups.has(r):
				groups[r] = {}
			for j in 3:
				var v := vid[idx[t + j]]
				groups[r][v] = true
				uses[v] = uses.get(v, 0) + 1
		for r: int in groups:
			var members: Array = groups[r].keys()
			if members.size() < 5:
				continue
			var centre_v: int = members[0]
			for v: int in members:
				if uses[v] > uses[centre_v]:
					centre_v = v
			var n := Vector3.ZERO
			for v: int in members:
				n += nsum[v]
			if n.length() < 1e-6:
				continue
			n = n.normalized()
			var c := pos[centre_v]
			var ring: Array[Vector3] = []
			for v: int in members:
				if v != centre_v:
					ring.append(pos[v])
			var u := ring[0] - c
			u = (u - n * u.dot(n)).normalized()
			var w := n.cross(u)
			ring.sort_custom(func(p: Vector3, q: Vector3) -> bool:
				return atan2((p - c).dot(w), (p - c).dot(u)) < atan2((q - c).dot(w), (q - c).dot(u)))
			out.append({centre = c, normal = n, ring = ring})
	_faces[key] = out
	return out


## The cut of `faces` nearest `p` (a gib's own cut is the one at its origin).
static func nearest(faces: Array, p: Vector3) -> Dictionary:
	var best := {}
	var bd := INF
	for f: Dictionary in faces:
		var d := (f.centre as Vector3).distance_to(p)
		if d < bd:
			bd = d
			best = f
	return best


## Set the old flat caps of a gib's mesh instance: hidden where a torn end
## covers them (`open` true), or wet meat and bone where they stay buried in a
## joint (a limb still hanging together).
static func dress_caps(mi: MeshInstance3D, open: bool) -> void:
	for i in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(i)
		if m == null:
			continue
		if m.resource_name == "Gore":
			mi.set_surface_override_material(i, hidden() if open else meat())
		elif m.resource_name == "BoneCore":
			mi.set_surface_override_material(i, hidden() if open else bone())


## The open rim of a mesh (a pelvis torn from its trunk has no baked cap): the
## longest loop of edges used by one triangle only, as a cut face.
static func open_rim(mesh: Mesh) -> Dictionary:
	var pid := {}
	var pos: Array[Vector3] = []
	var edges := {}
	for si in mesh.get_surface_count():
		var m := mesh.surface_get_material(si)
		if m and m.resource_name in ["Gore", "BoneCore"]:
			continue
		var arr := mesh.surface_get_arrays(si)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var vid := PackedInt32Array()
		for v in verts:
			var k := Vector3i(roundi(v.x * 5000.0), roundi(v.y * 5000.0), roundi(v.z * 5000.0))
			if not pid.has(k):
				pid[k] = pos.size()
				pos.append(v)
			vid.append(pid[k])
		for t in range(0, idx.size() - 2, 3):
			for j in 3:
				var a := vid[idx[t + j]]
				var b := vid[idx[t + (j + 1) % 3]]
				if a == b:
					continue
				var e := Vector2i(mini(a, b), maxi(a, b))
				edges[e] = edges.get(e, 0) + 1
	var nb := {}
	for e: Vector2i in edges:
		if edges[e] == 1:
			if not nb.has(e.x):
				nb[e.x] = []
			if not nb.has(e.y):
				nb[e.y] = []
			nb[e.x].append(e.y)
			nb[e.y].append(e.x)
	var seen := {}
	var best: Array = []
	for start: int in nb:
		if seen.has(start):
			continue
		var loop: Array = []
		var stack := [start]
		while not stack.is_empty():
			var v: int = stack.pop_back()
			if seen.has(v):
				continue
			seen[v] = true
			loop.append(v)
			for o: int in nb[v]:
				if not seen.has(o):
					stack.append(o)
		if loop.size() > best.size():
			best = loop
	if best.size() < 6:
		return {}
	var c := Vector3.ZERO
	for v: int in best:
		c += pos[v]
	c /= best.size()
	var mid := mesh.get_aabb().get_center()
	var n := (c - mid).normalized()
	# the cut sits at the deepest point of the ragged edge, so skin stands round it
	var low := INF
	for v: int in best:
		low = minf(low, (pos[v] - c).dot(n))
	c += n * (low - 0.002)
	var u := (pos[best[0]] - c)
	u = (u - n * u.dot(n)).normalized()
	var w := n.cross(u)
	var ring: Array[Vector3] = []
	for k in 16:
		var a := TAU * k / 16.0
		var d := u * cos(a) + w * sin(a)
		var reach := 0.01
		for v: int in best:
			var q: Vector3 = pos[v] - c
			q -= n * q.dot(n)
			if q.length() > 0.001 and q.normalized().dot(d) > 0.95:
				reach = maxf(reach, q.dot(d))
		ring.append(c + d * reach)
	return {centre = c, normal = n, ring = ring}


# --- mesh building -------------------------------------------------------------------

class Surf:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var i := PackedInt32Array()

	func add(p: Vector3, nrm: Vector3) -> int:
		v.append(p)
		n.append(nrm.normalized())
		return v.size() - 1

	## A triangle facing along its vertices' normals (Godot's front faces wind clockwise).
	func tri(a: int, b: int, c: int) -> void:
		var face := (v[b] - v[a]).cross(v[c] - v[a])
		if face.dot(n[a] + n[b] + n[c]) > 0.0:
			i.append_array([a, c, b])
		else:
			i.append_array([a, b, c])

	func quad(a: int, b: int, c: int, d: int) -> void:
		tri(a, b, c)
		tri(a, c, d)

	func commit(mesh: ArrayMesh, mat: Material) -> void:
		if i.is_empty():
			return
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_INDEX] = i
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)


## A ribbon both sides (torn flap, sinew): along `pts`, `widths` across, flat
## across `sides`. Each side is offset half a millimetre from the other.
static func _ribbon(s: Surf, pts: Array[Vector3], widths: Array[float], sides: Array[Vector3]) -> void:
	for face: float in [1.0, -1.0]:
		var rows: Array = []
		for k in pts.size():
			var along := (pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]).normalized()
			var nrm := sides[k].cross(along).normalized() * face
			var mid: Vector3 = pts[k] + nrm * 0.0005
			rows.append([s.add(mid - sides[k] * widths[k] * 0.5, nrm), s.add(mid + sides[k] * widths[k] * 0.5, nrm)])
		for k in pts.size() - 1:
			s.quad(rows[k][0], rows[k][1], rows[k + 1][1], rows[k + 1][0])


## The torn end of a limb over the cut `centre`/`normal` (pointing out of the
## flesh) whose outline is `ring`. `bone_out` adds the splintered bone; `seed`
## makes each one different. In the same space as `ring`.
## `column`: a neck: a column of torn meat stands up out of the middle of a
## wide cut (the collar), round the spine, with the collar's hollow round it.
## `bowl`: a waist: the belly torn open, a hollow of torn meat and gut, the
## spine at the back (`back`: which way the back is, in the same space).
static func torn_end(centre: Vector3, normal: Vector3, ring: Array, seed: int, bone_out: bool = true, column: bool = false,
		bowl: bool = false, back := Vector3.ZERO) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var nz := FastNoiseLite.new()
	nz.seed = seed
	nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nz.fractal_octaves = 3
	nz.frequency = 1.0
	var n := normal.normalized()
	var u: Vector3 = ring[0] - centre
	u = (u - n * u.dot(n)).normalized()
	var w := n.cross(u)
	# the cut's outline, radius by angle
	var prof: Array = []
	var rm := 0.0
	for p: Vector3 in ring:
		var q := p - centre
		q -= n * q.dot(n)
		prof.append([atan2(q.dot(w), q.dot(u)), q.length(), (p - centre).dot(n)])
		rm += q.length()
	rm /= ring.size()
	# the size of torn detail (bundles, flaps, bone): a limb's, even on a wide cut
	var rs := minf(rm, 0.055)
	prof.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	# radius (field 1) or height off the cut's plane (field 2) by angle
	var prof_at := func(a: float, field: int) -> float:
		var m := prof.size()
		for k in m:
			var a0: float = prof[k][0]
			var a1: float = prof[(k + 1) % m][0] + (TAU if k == m - 1 else 0.0)
			var aa := a if a >= a0 else a + TAU
			if aa >= a0 and aa <= a1:
				return lerpf(prof[k][field], prof[(k + 1) % m][field], (aa - a0) / maxf(a1 - a0, 1e-5))
		return rm if field == 1 else 0.0
	var radius_at := func(a: float) -> float:
		return prof_at.call(a, 1)
	var meat_s := Surf.new()
	var fat_s := Surf.new()
	var bone_s := Surf.new()
	var marrow_s := Surf.new()
	# --- the meat: rings out from the middle to a ragged rim just under the cut
	var grid: Array = []          # [t][k] -> point
	for ti in TS.size():
		var t: float = TS[ti]
		var row: Array[Vector3] = []
		for k in RING_SIDES:
			var a := TAU * k / RING_SIDES
			var d := u * cos(a) + w * sin(a)
			var cd := Vector3(cos(a), sin(a), 0.0)
			var rag := 1.0 + 0.08 * nz.get_noise_3d(cd.x * 2.5, cd.y * 2.5, 11.0) * smoothstep(0.75, 1.0, t)
			var r: float = radius_at.call(a) * 1.02 * t * rag
			var q := cd * t * 2.2
			var dome := rs * 0.12 * (1.0 - t * t)
			var lump := rs * 0.14 * nz.get_noise_3d(q.x, q.y, 3.0) * (1.0 - pow(t, 3.0))
			# torn muscle bundles standing out at different lengths
			var sq := q * (rm / rs)
			var bundle := nz.get_noise_3d(sq.x * 2.4, sq.y * 2.4, 61.0)
			var shred := rs * 0.4 * pow(maxf(bundle + 0.05, 0.0), 1.4) * (1.0 - pow(t, 2.5))
			var tear := nz.get_noise_3d(sq.x * 1.3, sq.y * 1.3, 27.0)
			var crack := -rs * 0.25 * maxf(tear - 0.15, 0.0) * (1.0 - pow(t, 4.0))
			var h := dome + lump + shred + crack
			if column:
				# the neck in the middle of the collar, torn off ragged a few cm up;
				# the collar's hollow round it
				var neck_r := clampf(0.06 / maxf(rm, 0.01), 0.15, 0.8)
				var top_rag := 0.6 + 0.8 * maxf(nz.get_noise_3d(cd.x * 5.0 * t, cd.y * 5.0 * t, 5.0) + 0.3, 0.0)
				h += 0.045 * top_rag * (1.0 - smoothstep(neck_r * 0.85, neck_r * 1.1, t))
				h -= 0.035 * smoothstep(neck_r * 1.2, neck_r * 1.9, t) * (1.0 - smoothstep(0.88, 1.0, t))
			if bowl:
				# the belly's hollow, heaped with torn gut
				var gut := nz.get_noise_3d(sq.x * 1.6, sq.y * 1.6, 77.0)
				h += -0.07 * (1.0 - smoothstep(0.45, 0.93, t)) + rs * 0.5 * maxf(gut, 0.0) * (1.0 - smoothstep(0.6, 0.95, t))
			h = lerpf(h, -0.004, smoothstep(0.9, 1.0, t))
			# the cut's own edge is not flat (a collar): the rim follows it down
			h += float(prof_at.call(a, 2)) * smoothstep(0.55, 1.0, t)
			row.append(centre + d * r + n * h)
		grid.append(row)
	var nrm_at := func(ti: int, k: int) -> Vector3:
		if ti == 0:
			return n
		var along: Vector3 = grid[mini(ti + 1, TS.size() - 1)][k] - grid[ti - 1][k]
		var round_: Vector3 = grid[ti][(k + 1) % RING_SIDES] - grid[ti][(k - 1 + RING_SIDES) % RING_SIDES]
		var nn := round_.cross(along).normalized()
		return nn if nn.dot(n) > 0.0 else -nn
	# (a ring of fat under the skin read as a pattern of yellow squares: left out)
	var ids := {}                 # ti:k -> vertex id
	var vid := func(ti: int, k: int) -> int:
		var key := Vector2i(ti, k % RING_SIDES)
		if not ids.has(key):
			ids[key] = meat_s.add(grid[ti][k % RING_SIDES], nrm_at.call(ti, k % RING_SIDES))
		return ids[key]
	for ti in TS.size() - 1:
		for k in RING_SIDES:
			if ti == 0:
				meat_s.tri(vid.call(0, 0), vid.call(1, k), vid.call(1, k + 1))
			else:
				meat_s.quad(vid.call(ti, k), vid.call(ti, k + 1), vid.call(ti + 1, k + 1), vid.call(ti + 1, k))
	# --- torn flaps hanging over the edge (now and then a fatty one), and strings of meat
	var flaps := rng.randi_range(2, 4)
	for f in flaps:
		var a := rng.randf() * TAU
		var d := u * cos(a) + w * sin(a)
		var side := n.cross(d).normalized()
		var r: float = radius_at.call(a)
		var base := centre + d * (r - rs * 0.12) + n * rs * 0.03
		var len_k := rng.randf_range(0.7, 1.3)
		var droop := rng.randf_range(0.6, 1.2)
		var pts: Array[Vector3] = [base,
			base + d * rs * 0.16 * len_k + n * rs * 0.05,
			base + d * rs * 0.28 * len_k - n * rs * 0.08 * droop,
			base + d * rs * 0.32 * len_k - n * rs * 0.24 * droop,
			base + d * rs * 0.3 * len_k - n * rs * 0.38 * droop]
		var wide := rng.randf_range(0.25, 0.45) * rs
		var widths: Array[float] = [wide, wide * 0.9, wide * 0.7, wide * 0.45, wide * 0.12]
		var sides: Array[Vector3] = []
		for k in pts.size():
			sides.append(side.rotated(d, rng.randf_range(-0.3, 0.3)))
		_ribbon(fat_s if rng.randf() < 0.25 else meat_s, pts, widths, sides)
	for f in rng.randi_range(1, 3):
		var a := rng.randf() * TAU
		var d := u * cos(a) + w * sin(a)
		var side := n.cross(d).normalized()
		var base := centre + d * rm * rng.randf_range(0.3, 0.7) + n * rs * 0.1
		var reach := rs * rng.randf_range(0.6, 1.3)
		var pts: Array[Vector3] = []
		var widths: Array[float] = []
		var sides: Array[Vector3] = []
		for k in 6:
			var t := k / 5.0
			var wob := side * rs * 0.08 * sin(t * 9.0 + f * 2.0)
			pts.append(base + d * reach * t * 0.8 + wob + n * (rs * 0.15 * sin(t * PI) - reach * t * t * 0.7))
			widths.append(lerpf(0.005, 0.0015, t))
			sides.append(side)
		_ribbon(meat_s, pts, widths, sides)
	# --- the bone: a splintered shaft, hollow, the marrow inside
	if bone_out:
		var oa := rng.randf() * TAU
		var axis := (n + (u * cos(oa) + w * sin(oa)) * rng.randf_range(0.05, 0.2)).normalized()
		var bu := (u - axis * u.dot(axis)).normalized()
		var bw := axis.cross(bu)
		var bc := centre + (u * cos(oa + 1.0) + w * sin(oa + 1.0)) * rs * rng.randf_range(0.0, 0.15)
		if back != Vector3.ZERO:
			var bk := (back - n * back.dot(n)).normalized()
			bc = centre + bk * rm * 0.55
		var br := clampf(rs * 0.22, 0.007, 0.016) * (1.3 if column else 1.0)
		var top := clampf(rs * rng.randf_range(0.3, 0.6), 0.012, 0.032) + rs * 0.12 + (0.035 if column else 0.0)
		var sides_n := 14
		var tops: Array[float] = []
		var rad: Array[float] = []
		for k in sides_n:
			tops.append(top * rng.randf_range(0.72, 1.0))
			rad.append(br * rng.randf_range(0.9, 1.1))
		# a long splinter or two
		for sp in (0 if column else rng.randi_range(1, 2)):
			var k := rng.randi() % sides_n
			tops[k] = top * rng.randf_range(1.2, 1.4)
			tops[(k + 1) % sides_n] = maxf(tops[(k + 1) % sides_n], top * 1.08)
			tops[(k - 1 + sides_n) % sides_n] = maxf(tops[(k - 1 + sides_n) % sides_n], top * 1.05)
		var rows := [-0.012, top * 0.3, top * 0.62]
		var outer: Array = []
		for ri in rows.size() + 1:
			var row: Array[int] = []
			for k in sides_n:
				var a := TAU * k / sides_n
				var d := bu * cos(a) + bw * sin(a)
				var hgt: float = tops[k] if ri == rows.size() else rows[ri]
				var rr: float = rad[k] * (1.0 if ri < rows.size() else 0.92)
				row.append(bone_s.add(bc + d * rr + axis * hgt, d))
			outer.append(row)
		for ri in outer.size() - 1:
			for k in sides_n:
				bone_s.quad(outer[ri][k], outer[ri][(k + 1) % sides_n], outer[ri + 1][(k + 1) % sides_n], outer[ri + 1][k])
		# the broken edge across the wall, the inside wall, the marrow down in it
		var rim_in: Array[int] = []
		var wall_low: Array[int] = []
		var top_ring: Array[int] = []
		for k in sides_n:
			var a := TAU * k / sides_n
			var d := bu * cos(a) + bw * sin(a)
			var p_out: Vector3 = bc + d * rad[k] * 0.92 + axis * tops[k]
			top_ring.append(bone_s.add(p_out, axis))
			rim_in.append(bone_s.add(bc + d * rad[k] * 0.55 + axis * (tops[k] - 0.002), axis))
		for k in sides_n:
			bone_s.quad(top_ring[k], top_ring[(k + 1) % sides_n], rim_in[(k + 1) % sides_n], rim_in[k])
		var deep := minf(tops.min(), top) - 0.012
		var in_top: Array[int] = []
		for k in sides_n:
			var a := TAU * k / sides_n
			var d := bu * cos(a) + bw * sin(a)
			in_top.append(bone_s.add(bc + d * rad[k] * 0.55 + axis * (tops[k] - 0.002), -d))
			wall_low.append(bone_s.add(bc + d * rad[k] * 0.55 + axis * deep, -d))
		for k in sides_n:
			bone_s.quad(in_top[k], in_top[(k + 1) % sides_n], wall_low[(k + 1) % sides_n], wall_low[k])
		var mc := marrow_s.add(bc + axis * (deep + 0.002), axis)
		var mr: Array[int] = []
		for k in sides_n:
			var a := TAU * k / sides_n
			var d := bu * cos(a) + bw * sin(a)
			mr.append(marrow_s.add(bc + d * rad[k] * 0.56 + axis * deep, axis))
		for k in sides_n:
			marrow_s.tri(mc, mr[k], mr[(k + 1) % sides_n])
	var mesh := ArrayMesh.new()
	meat_s.commit(mesh, meat())
	fat_s.commit(mesh, fat())
	bone_s.commit(mesh, bone())
	marrow_s.commit(mesh, marrow())
	return mesh


# --- scraps ----------------------------------------------------------------------------

## A scrap thrown by a blast, about 3 cm across: torn meat (often with yellow
## fat or a bit of skin on one side), or a curved shard of skull. One of a few
## shapes, picked by `pick`.
static func chunk(shard: bool, pick: int) -> ArrayMesh:
	var key := ("shard%d" % (pick % SHARD_VARIANTS)) if shard else ("meat%d" % (pick % MEAT_VARIANTS))
	if _chunks.has(key):
		return _chunks[key]
	var seed := 101 + pick * 17 + (500 if shard else 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var nz := FastNoiseLite.new()
	nz.seed = seed
	nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nz.fractal_octaves = 3
	nz.frequency = 1.0
	var sph := _icosphere(2)
	var size := Vector3(rng.randf_range(1.0, 1.9), rng.randf_range(0.45, 0.8), rng.randf_range(0.6, 1.0)) * 0.024
	if shard:
		size = Vector3(rng.randf_range(0.8, 1.3), 0.2, rng.randf_range(0.55, 0.85)) * 0.022
	var cut_n := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
	var side := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
	var bend := rng.randf_range(4.0, 7.0)
	var pts := PackedVector3Array()
	for p in sph.v:
		var r := 1.0 + 0.45 * nz.get_noise_3d(p.x * 1.3, p.y * 1.3, p.z * 1.3) + 0.18 * nz.get_noise_3d(p.x * 4.5, p.y * 4.5, p.z * 4.5) \
			+ 0.06 * nz.get_noise_3d(p.x * 11.0, p.y * 11.0, p.z * 11.0)
		if shard:
			# a ragged outline, a curved plate
			r = 1.0 + 0.45 * nz.get_noise_3d(p.x * 3.0, p.y * 0.5, p.z * 3.0) + 0.15 * nz.get_noise_3d(p.x * 9.0, p.y * 2.0, p.z * 9.0)
		var q := p * r * size
		if not shard:
			# torn off flat on one side
			var over := q.dot(cut_n) - 0.25 * size.length()
			if over > 0.0:
				q -= cut_n * over * 0.85
		if shard:
			q.y += (q.x * q.x + q.z * q.z) * bend
		pts.append(q)
	# normals from the faces
	var nrm := PackedVector3Array()
	nrm.resize(pts.size())
	for t in range(0, sph.i.size(), 3):
		var a := sph.i[t]
		var b := sph.i[t + 1]
		var c := sph.i[t + 2]
		var fn := (pts[b] - pts[a]).cross(pts[c] - pts[a])
		if fn.dot(sph.v[a] + sph.v[b] + sph.v[c]) < 0.0:
			fn = -fn
		nrm[a] += fn
		nrm[b] += fn
		nrm[c] += fn
	var a_s := Surf.new()          # meat, or the bone's outside
	var b_s := Surf.new()          # fat or skin, or the bloody inside of the skull
	var map_a := {}
	var map_b := {}
	var has_fat := rng.randf() < 0.65
	for t in range(0, sph.i.size(), 3):
		var tri := [sph.i[t], sph.i[t + 1], sph.i[t + 2]]
		var mid: Vector3 = (sph.v[tri[0]] + sph.v[tri[1]] + sph.v[tri[2]]) / 3.0
		var on_b := false
		if shard:
			on_b = mid.y < 0.0
		elif has_fat:
			on_b = mid.normalized().dot(side) + 0.25 * nz.get_noise_3d(mid.x * 3.0, mid.y * 3.0, mid.z * 3.0) > 0.45
		var s := b_s if on_b else a_s
		var m := map_b if on_b else map_a
		var ids: Array[int] = []
		for v: int in tri:
			if not m.has(v):
				m[v] = s.add(pts[v], nrm[v])
			ids.append(m[v])
		s.tri(ids[0], ids[1], ids[2])
	var mesh := ArrayMesh.new()
	if shard:
		a_s.commit(mesh, bone())
		b_s.commit(mesh, marrow())
	else:
		a_s.commit(mesh, meat())
		b_s.commit(mesh, fat())
	_chunks[key] = mesh
	return mesh


class Ico:
	var v := PackedVector3Array()
	var i := PackedInt32Array()


static func _icosphere(level: int) -> Ico:
	var o := Ico.new()
	var t := (1.0 + sqrt(5.0)) / 2.0
	for p in [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t),
			Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]:
		o.v.append((p as Vector3).normalized())
	o.i = PackedInt32Array([0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
		3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1])
	for l in level:
		var mids := {}
		var ni := PackedInt32Array()
		var mid := func(a: int, b: int) -> int:
			var k := Vector2i(mini(a, b), maxi(a, b))
			if not mids.has(k):
				mids[k] = o.v.size()
				o.v.append(((o.v[a] + o.v[b]) * 0.5).normalized())
			return mids[k]
		for f in range(0, o.i.size(), 3):
			var a := o.i[f]
			var b := o.i[f + 1]
			var c := o.i[f + 2]
			var ab: int = mid.call(a, b)
			var bc: int = mid.call(b, c)
			var ca: int = mid.call(c, a)
			ni.append_array([a, ab, ca, b, bc, ab, c, ca, bc, ab, bc, ca])
		o.i = ni
	return o
