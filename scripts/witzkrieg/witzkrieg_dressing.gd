class_name WitzkriegDressing
extends Node3D
## Witzkrieg's environmental art pass (Andrew, 2 Dec 2026; the approved
## reference is docs/witzkrieg/reference/witzkrieg_trench_reference.png): the
## representative benchmark section, about 35 m of our trench from the way in
## with its bends and a junction, dressed as a trench that was built, lived in
## and left. Everything here is placed on the level's own carved terrain:
##
##   walls       the supplied timber retaining wall at its own proportions:
##               one full-height piece along each straight run, cut at a post
##               where the run ends, with stretches of bare earth and broken,
##               leaning sections; a thin collision box per run
##   parapets    the supplied sandbag course along the top, one or two high,
##               with gaps; single bags loose on top and fallen in
##   wire        procedural decorative barbed wire on stakes behind the
##               parapet: a few reused coil / crushed / strand meshes
##   duckboards  slats of the wet plank scan: uneven, a few missing or
##               broken, sunk where the water stands
##   water       murky puddles with ragged edges in the low places
##   mud         mud decals at the foot of the timber
##   lanterns    a few hurricane lanterns on the walls: warm, flickering, shadowed
##   scenes      three deliberate compositions: an interrupted rest, a storage
##               recess under canvas, a damaged telephone post
##   beyond      a far fire under a column of smoke
##
## The cells (benchmark_cells) and their wall types (override_walls) are
## chosen before the terrain is carved (TrenchMaze.wall_override), so the cut
## is near-vertical behind the timber; the level's own linings, parapets,
## duckboards and props stay out of these cells (TrenchMaze.art_skip). All of
## it is decorative: no pick-ups, no wire damage.

const STEPS := 17                 ## the section: cells within this many steps of the way in
const WALL_MIX := {timber = 0.78, broken = 0.07, earth = 0.15}
## The section's own wall types (FrontMaze.FRONT_WALL_W / CUT_BACK): cut
## cleanly, set back behind the timber so the earth never comes through it.
const T_TIMBER := "rpg_timber"
const T_BROKEN := "rpg_broken"
const T_EARTH := "rpg_earth"
## The supplied timber walls, measured from their meshes (model units; front
## +Z, the posts standing proud of the boards):
##   posts    each post's left and right edge (model x). Repeated end to end,
##            a copy's fifth post is the next copy's first, `period` on;
##            `seam` is where a copy stops, just inside that next post
##   top      the top of the boards (the posts stand a little above it): the
##            boards are fitted to the wall's height
##   back, front   the boards' back and front faces (z): the back goes on the
##            wall line
##   depth    the z scale (world m per model unit across the wall)
## `timber_wall` has its middle two bays broken; `timber_wall_intact` (made
## from Andrew's reference, 2 Dec) is whole. Runs are intact, with the odd
## damaged one; broken walls use the damaged one.
const WALL_MODELS := {
	timber_wall = {posts = [[-0.5, -0.465], [-0.245, -0.19], [0.045, 0.105], [0.245, 0.295]],
		period = 0.96, seam = 0.466, top = 0.325, back = -0.05, front = 0.0, depth = 1.3},
	timber_wall_intact = {posts = [[-0.5, -0.455], [-0.235, -0.185], [0.04, 0.085], [0.265, 0.315]],
		period = 0.952, seam = 0.457, top = 0.336, back = -0.028, front = 0.012, depth = 4.0},
}
const DAMAGED_RUNS := 0.2         ## the share of timber runs in the damaged wall
const LANTERN_AT := [3, 8, 13, 17]  ## steps from the way in
const LANTERN_COLOUR := Color(1.0, 0.6, 0.28)

var maze: TrenchMaze
var art: TrenchArt
var cells := {}                   ## Vector2i -> steps from the way in
var lights: Array[OmniLight3D] = []
var puddles: Array = []           ## [centre: Vector3, radius]
var counts := {}                  ## for the tests and the docs: what was placed
var _rng := RandomNumberGenerator.new()
var _mm := {}                     ## key -> {mesh, mat, xfs: [], cols: []}
var _phase: Array[float] = []
var _full := {}                   ## "c,dir" of walls boarded to the top (where lanterns hang)
var _t := 0.0


# --- before the carve ----------------------------------------------------------------------
## The trench cells within `steps` of the way in, along the trench graph.
static func benchmark_cells(m: TrenchMaze, steps := STEPS) -> Dictionary:
	var out := {m.start_cell: 0}
	var queue: Array[Vector2i] = [m.start_cell]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		var s: int = out[c]
		if s >= steps:
			continue
		var id := m.idx(c)
		if not m._astar.has_point(id):
			continue
		for nid in m._astar.get_point_connections(id):
			var p := m._astar.get_point_position(nid)
			var n := Vector2i(int(p.x), int(p.y))
			if not out.has(n) and m.open_cells.has(n):
				out[n] = s + 1
				queue.append(n)
	return out


## Line the section's walls: mostly timber, in runs, with broken stretches and
## bare earth between. (The carve then cuts the earth near-vertical behind the
## timber.)
static func override_walls(m: TrenchMaze, section: Dictionary, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var order: Array = section.keys()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return section[a] < section[b] or (section[a] == section[b] and (a.x * 1000 + a.y) < (b.x * 1000 + b.y)))
	var current := T_TIMBER
	var left := 0
	for c: Vector2i in order:
		for dir in Maze.DIRS:
			var t := m.wall(c, dir)
			if t == "" or t == "ramp":
				continue
			if left <= 0:
				var r := rng.randf()
				current = T_TIMBER if r < WALL_MIX.timber else (T_BROKEN if r < WALL_MIX.timber + WALL_MIX.broken else T_EARTH)
				left = rng.randi_range(2, 5) if current == T_TIMBER else rng.randi_range(1, 2)
			left -= 1
			if int(section[c]) <= 1 and current == T_EARTH:
				current = T_TIMBER              # the way in itself: lined
			m.walls[m._wkey(c, dir)] = current


# --- the dressing ---------------------------------------------------------------------------
func build(m: TrenchMaze, a: TrenchArt, section: Dictionary, wet: float) -> void:
	maze = m
	art = a
	cells = section
	_rng.seed = 19160701
	var order: Array = cells.keys()
	order.sort_custom(func(x: Vector2i, y: Vector2i) -> bool: return cells[x] < cells[y] or (cells[x] == cells[y] and (x.x * 1000 + x.y) < (y.x * 1000 + y.y)))
	_puddles(order)
	var frames: Array = []
	for c: Vector2i in order:
		for dir in Maze.DIRS:
			var t := maze.wall(c, dir)
			if t == "" or t == "ramp":
				continue
			var e := _frame(c, dir, t)
			if not e.is_empty():
				frames.append([e, t])
	_walls(frames)
	for f: Array in frames:
		var e: Dictionary = f[0]
		var t: String = f[1]
		if t == T_TIMBER or t == T_BROKEN:
			_mud(e)
		_parapet(e, t)
		_wire(e, e.c, e.dir)
	_duckboards()
	_lanterns(order)
	_scenes(order)
	_beyond()
	_commit(wet)
	art._flush()                          # the level's own props placed in the scenes


## One wall side's frame, as the level's revetments measure it.
func _frame(c: Vector2i, dir: Vector2i, t: String) -> Dictionary:
	var e := art._edge(c, dir)
	var inward: Vector2 = e.inward
	var a2: Vector2 = e.a + inward * 0.02
	var b2: Vector2 = e.b + inward * 0.02
	var mid2 := (a2 + b2) * 0.5
	var length: float = e.length
	var base := maze.ground_height(mid2.x + inward.x * 0.25, mid2.y + inward.y * 0.25) - 0.08
	var top := maze.ground_height(mid2.x - inward.x * 0.45, mid2.y - inward.y * 0.45) + 0.05
	if FrontMaze.CUT_BACK.has(t):
		# (2 Dec) the earth is cut back behind these walls: the ground proper
		# is only reached ~0.5 m behind the wall line (0.45 was half way down
		# the cut, 0.3-0.4 m short), so the boarding and the bags on it are
		# measured to the ground beyond the cut
		top = -INF
		for back: float in [0.6, 0.75, 0.9]:
			for along: float in [-0.35, 0.0, 0.35]:
				var q: Vector2 = mid2 - inward * back + Vector2(b2.x - a2.x, b2.y - a2.y).normalized() * along * length
				top = maxf(top, maze.ground_height(q.x, q.y))
		top += 0.02
	var h := top - base
	if h < 0.6:
		return {}
	var along := Vector3(b2.x - a2.x, 0, b2.y - a2.y).normalized()
	var inn := Vector3(inward.x, 0, inward.y)
	var lean := maxf(float(maze.wall_w().get(t, 0.12)) - 0.04, 0.0) / h
	var up := (Vector3.UP - inn * lean).normalized()
	var z := (inn - up * inn.dot(up)).normalized()
	return {c = c, dir = dir, length = length, foot = Vector3(mid2.x, base, mid2.y), h = h, top = top, along = along,
		inn = inn, up = up, basis = Basis(up.cross(z), up, z), mid2 = mid2, inward = inward}


# --- walls ------------------------------------------------------------------------------------
## Lay the timber along each straight run of the section's lined walls (the
## same type, facing the same way, cell after cell) as one continuous wall,
## at the model's own proportions: the full height of the trench in one piece,
## as many of its bays as fit the run, cut cleanly at a post where the run ends
## (2 Dec, Andrew's review: one course squashed to half height and stacked
## twice read as two walls with a seam between them).
func _walls(frames: Array) -> void:
	var runs := {}
	for f: Array in frames:
		var e: Dictionary = f[0]
		var t: String = f[1]
		if t != T_TIMBER and t != T_BROKEN:
			continue
		var c: Vector2i = e.c
		var d: Vector2i = e.dir
		var line := c.x if d.x != 0 else c.y
		var k := "%s|%s|%d" % [t, d, line]
		if not runs.has(k):
			runs[k] = []
		runs[k].append(e)
	var keys := runs.keys()
	keys.sort()
	for k: String in keys:
		var t := k.get_slice("|", 0)
		var es: Array = runs[k]
		es.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return _pos(x) < _pos(y))
		var run: Array = []
		for e: Dictionary in es:
			if not run.is_empty() and _pos(e) != _pos(run.back()) + 1:
				_run(run, t)
				run = []
			run.append(e)
		_run(run, t)


func _pos(e: Dictionary) -> int:
	var c: Vector2i = e.c
	return c.y if Vector2i(e.dir).x != 0 else c.x


func _run(es: Array, t: String) -> void:
	if es.is_empty():
		return
	var key := "timber_wall" if t == T_BROKEN or _rng.randf() < DAMAGED_RUNS else "timber_wall_intact"
	var info := WitzkriegKit.model(key)
	if info.mesh == null:
		key = "timber_wall"
		info = WitzkriegKit.model(key)
	if info.mesh == null:
		return
	var spec: Dictionary = WALL_MODELS[key]
	var posts: Array = spec.posts
	var period: float = spec.period
	var box: AABB = info.aabb
	var first: Dictionary = es[0]
	var last: Dictionary = es[es.size() - 1]
	var along: Vector3 = first.along
	var inn: Vector3 = first.inn
	# a few cm on past each end, into the corner
	var p0: Vector3 = first.foot - along * (float(first.length) * 0.5 + 0.04)
	var p1: Vector3 = last.foot + along * (float(last.length) * 0.5 + 0.04)
	var base := INF
	var top := -INF
	for e: Dictionary in es:
		base = minf(base, float(e.foot.y))
		top = maxf(top, float(e.top))
	var h := top - base
	if h < 0.6:
		return
	for e: Dictionary in es:
		e.top = top                       # the bags sit on the boarding
		if t == T_TIMBER:
			_full["%s%s" % [e.c, e.dir]] = true
	p0.y = base
	p1.y = base
	var length := Vector2(p1.x - p0.x, p1.z - p0.z).length()
	var lean := maxf(float(maze.wall_w().get(t, 0.12)) - 0.04, 0.0) / h
	var up := (Vector3.UP - inn * lean).normalized()
	var z := (inn - up * inn.dot(up)).normalized()
	var b := Basis(up.cross(z), up, z)
	var bx := Vector3(b.x.x, 0, b.x.z).normalized()
	var start := p0 if (p1 - p0).dot(bx) > 0.0 else p1
	var sz: float = spec.depth
	var cover := 1.0
	if t == T_BROKEN:
		cover = _rng.randf_range(0.42, 0.55)
	var ys := h * cover / (float(spec.top) - box.position.y)
	# which stretch of the (endlessly repeated) panel: from a post to a post,
	# as many bays as keep it nearest its own proportions along the run
	var i0 := _rng.randi_range(0, posts.size() - 1)
	var ws: float = posts[i0][0]
	var best_q := i0 + 1
	var best := INF
	var q := i0 + 1
	while true:
		var we: float = float(posts[q % posts.size()][1]) + floori(float(q) / posts.size()) * period
		var xs_q := length / (we - ws)
		var score := absf(log(xs_q / ys))
		if score < best:
			best = score
			best_q = q
		if xs_q < ys * 0.5:
			break
		q += 1
	var jn := floori(float(best_q) / posts.size())
	var w_end: float = float(posts[best_q % posts.size()][1]) + jn * period
	var xs := length / (w_end - ws)
	var rb := b.rotated(b.x, _rng.randf_range(-0.012, 0.012))
	var off := inn * (-float(spec.back) * sz) + Vector3(0, -box.position.y * ys, 0)
	if t == T_BROKEN:
		# the boarding has come away from its posts and leans into the trench
		rb = Basis(along, _rng.randf_range(0.12, 0.24)) * rb
		off += inn * 0.06
	for j in jn + 1:
		var lo := ws if j == 0 else -0.5
		var hi: float = spec.seam if j < jn else w_end - j * period
		var at := start + bx * ((j * period - ws) * xs) + off
		var wmat: Material = WitzkriegMaterials.timber(key) if WitzkriegMaterials.enabled else info.material
		var wcol := _weather_wet(_weather())
		# (3 Dec) the panel cut to its window in the mesh (WitzkriegKit.clipped),
		# not discarded in the shader: same look, far cheaper shadows
		_put("%s@%.4f,%.4f" % [key, lo, hi], WitzkriegKit.clipped(key, info.mesh, lo, hi), wmat,
			Transform3D(rb.scaled_local(Vector3(xs, ys, sz)), at), wcol)
		counts.panels = int(counts.get("panels", 0)) + 1
	counts.walls = int(counts.get("walls", 0)) + es.size()
	# collision: the boarding itself, from the wall line to the boards' face
	var face := (float(spec.front) - float(spec.back)) * sz
	art._collide((p0 + p1) * 0.5 + up * (h * 0.5) + inn * (face * 0.5), b, Vector3(length, h, face), "wood")
	if t == T_BROKEN:
		# boards in the mud, a bag or two fallen from above
		for e: Dictionary in es:
			var foot: Vector3 = e.foot
			for i in _rng.randi_range(1, 3):
				var p: Vector3 = foot + along * _rng.randf_range(-e.length * 0.35, e.length * 0.35) + inn * _rng.randf_range(0.25, 0.55) + Vector3.UP * 0.1
				_put("plank", _plank_mesh(), _plank_mat(), Transform3D(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(-0.2, 0.2)).scaled_local(Vector3(_rng.randf_range(0.9, 1.6), 1, 1)), p), _weather())
			_bag(foot + along * _rng.randf_range(-0.6, 0.6) + inn * _rng.randf_range(0.3, 0.6), _rng.randf() * TAU, true)


## Mud splashed up the foot of the timber and spread on the floor by it.
func _mud(e: Dictionary) -> void:
	var d := Decal.new()
	d.texture_albedo = WitzkriegKit.mud_decal()
	d.size = Vector3(e.length + 0.3, 0.9, 0.7)
	var y_ax: Vector3 = (e.inn + Vector3.UP).normalized()
	var x_ax: Vector3 = e.along
	var z_ax := x_ax.cross(y_ax).normalized()
	d.transform = Transform3D(Basis(x_ax, y_ax, z_ax), e.foot + e.inn * 0.15 + Vector3.UP * 0.22)
	d.albedo_mix = 0.85
	d.upper_fade = 0.2
	d.lower_fade = 0.4
	d.cull_mask = 1
	d.distance_fade_enabled = true
	d.distance_fade_begin = 30.0
	d.distance_fade_length = 10.0
	add_child(d)
	counts.decals = int(counts.get("decals", 0)) + 1


# --- parapets, bags ---------------------------------------------------------------------------
func _parapet(e: Dictionary, t: String) -> void:
	if t == T_BROKEN or _rng.randf() < 0.1:
		if _rng.randf() < 0.6:
			_bag(_top_at(e, _rng.randf_range(-0.6, 0.6), 0.55), _rng.randf() * TAU, false)
		return
	var info := WitzkriegKit.model("sandbag_course")
	if info.mesh == null:
		return
	var box: AABB = info.aabb
	var length: float = e.length
	var b: Basis = Basis(e.along, Vector3.UP, e.along.cross(Vector3.UP))
	if b.z.dot(e.inn) < 0.0:
		b = Basis(-e.along, Vector3.UP, (-e.along).cross(Vector3.UP))
	var high := 2 if _rng.randf() < 0.45 else 1
	# where the bags sit: on a timber wall, flush on top of the boarding (over
	# the cut behind it, as in the reference); on earth, back beyond the top
	# of its slope, never hanging over it
	var ww := float(maze.wall_w().get(t, 0.4))
	var cut := float(FrontMaze.CUT_BACK.get(t, 0.0))
	var back := 0.2 if t == T_TIMBER else ww + cut + 0.12
	var seat_y: float = e.top - 0.04 if t == T_TIMBER else _top_at(e, 0.0, maxf(back, ww + cut) + 0.25).y
	for k in high:
		var xs := (length + 0.2 + _rng.randf_range(-0.1, 0.1)) / box.size.x
		var s := WitzkriegKit.unit("sandbag_course") * 0.64
		var at := _top_at(e, _rng.randf_range(-0.12, 0.12), back + k * 0.08)
		at.y = seat_y + k * box.size.y * s * 0.9 - 0.06
		var bb := b.rotated(Vector3.UP, _rng.randf_range(-0.03, 0.03) + (PI if _rng.randf() < 0.5 else 0.0))
		_put("sandbag_course", info.mesh, info.material, Transform3D(bb.scaled_local(Vector3(xs, s * _rng.randf_range(0.92, 1.05), s)), at), _weather())
	counts.parapets = int(counts.get("parapets", 0)) + high
	if _rng.randf() < 0.3:
		# a loose bag thrown on top of the course
		var on := _top_at(e, _rng.randf_range(-0.7, 0.7), 0.66)
		on.y += box.size.y * WitzkriegKit.unit("sandbag_course") * 0.64 * (high - 0.1 * high) - 0.06
		_bag(on, _rng.randf() * TAU, false)


## The ground behind a wall's top, `along` metres along it and `back` metres
## behind its edge.
func _top_at(e: Dictionary, along: float, back: float) -> Vector3:
	var m2: Vector2 = e.mid2 + Vector2(e.along.x, e.along.z) * along - e.inward * back
	return Vector3(m2.x, maze.ground_height(m2.x, m2.y), m2.y)


func _bag(at: Vector3, yaw: float, fallen: bool) -> void:
	var name_ := "sandbag_burlap" if _rng.randf() < 0.65 else "sandbag_canvas"
	var info := WitzkriegKit.model(name_)
	if info.mesh == null:
		return
	var s := WitzkriegKit.unit(name_) * _rng.randf_range(0.92, 1.06)
	var b := Basis(Vector3.UP, yaw)
	if fallen:
		b = b * Basis(Vector3.RIGHT, _rng.randf_range(-0.25, 0.25)) * Basis(Vector3.FORWARD, _rng.randf_range(-0.3, 0.3))
	var y := maze.ground_height(at.x, at.z) if fallen else at.y
	_put(name_, info.mesh, info.material, Transform3D(b.scaled(Vector3(s, s * _rng.randf_range(0.85, 1.0), s)), Vector3(at.x, y - 0.02, at.z)), _weather())
	counts.bags = int(counts.get("bags", 0)) + 1


# --- wire -------------------------------------------------------------------------------------
func _wire(e: Dictionary, c: Vector2i, dir: Vector2i) -> void:
	if _rng.randf() > 0.55:
		return
	var r := _rng.randf()
	var variant := "coil" if r < 0.6 else ("crushed" if r < 0.85 else "strands")
	var length: float = e.length
	var start := _top_at(e, -length * 0.5 - 0.2, 1.25)
	var end_ := _top_at(e, length * 0.5 + 0.2, 1.25)
	var along := (end_ - start)
	along.y = 0.0
	var span := along.length()
	along = along.normalized()
	var side := along.cross(Vector3.UP).normalized()
	var b := Basis(along, Vector3.UP, -side).rotated(along, _rng.randf_range(-0.06, 0.06))
	var y := minf(start.y, end_.y) - 0.04
	var xf := Transform3D(b.scaled_local(Vector3(span / 3.0, _rng.randf_range(0.85, 1.05), 1.0)), Vector3(start.x, y, start.z))
	_put("wire_" + variant, WitzkriegKit.wire(variant), WitzkriegKit.material("wire"), xf, Color(1, 1, 1, 0))
	# its stakes, a little crooked
	for p: Vector3 in [start, end_]:
		var sb := Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(-0.1, 0.1))
		_put("stake", WitzkriegKit.stake(), art._mat("timber", 0.8), Transform3D(sb, p + Vector3.UP * 0.22), Color(1, 1, 1, 0))
	counts.wire = int(counts.get("wire", 0)) + 1


# --- water and duckboards ---------------------------------------------------------------------
func _puddles(order: Array) -> void:
	# the low places on the section's floor, and a few others
	var lows := order.duplicate()
	lows.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var pa := maze.cell_center(a)
		var pb := maze.cell_center(b)
		return maze.ground_height(pa.x, pa.z) < maze.ground_height(pb.x, pb.z))
	# through the whole section (every few cells along it), and its lowest places
	var picks: Array = []
	for c: Vector2i in order:
		if int(cells[c]) in [1, 3, 5, 8, 11, 14, 16] and not picks.has(c) and picks.filter(func(x: Vector2i) -> bool: return int(cells[x]) == int(cells[c])).is_empty():
			picks.append(c)
	for c: Vector2i in lows.slice(0, 3):
		if not picks.has(c):
			picks.append(c)
	var mat := WitzkriegKit.material("puddle")
	for c: Vector2i in picks:
		var p := maze.cell_center(c) + Vector3(_rng.randf_range(-0.4, 0.4), 0, _rng.randf_range(-0.4, 0.4))
		var r := _rng.randf_range(0.55, 1.05)
		var y := maze.ground_height(p.x, p.z)
		var mi := MeshInstance3D.new()
		mi.mesh = WitzkriegKit.puddle(r, int(c.x * 131 + c.y * 17))
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(p.x, y + 0.045, p.z)
		mi.rotation.y = _rng.randf() * TAU
		add_child(mi)
		puddles.append([mi.position, r])
	counts.puddles = puddles.size()


func _in_puddle(p: Vector3) -> float:
	var best := 0.0
	for pd: Array in puddles:
		var d: float = Vector2(p.x - pd[0].x, p.z - pd[0].z).length() / float(pd[1])
		best = maxf(best, 1.0 - d)
	return best


func _duckboards() -> void:
	var mesh := _plank_mesh()
	var mat := _plank_mat()
	for d: Dictionary in maze.duckboards:
		var a: Vector3 = d.a
		var b: Vector3 = d.b
		var mid := (a + b) * 0.5
		if not cells.has(Vector2i(floori(mid.x / maze.cell), floori(mid.z / maze.cell))):
			continue
		var length := Vector2(b.x - a.x, b.z - a.z).length()
		var along := (b - a).normalized()
		var flat := Vector3(along.x, 0, along.z).normalized()
		var side := flat.cross(Vector3.UP).normalized()
		var basis := Basis(side, along.cross(side).normalized(), -along).orthonormalized()
		var n := int(length / 0.19)
		for s in [-0.24, 0.24]:
			var rm := (a + b) * 0.5 + side * float(s) + Vector3.DOWN * 0.07
			_put("runner", mesh, mat, Transform3D(basis.scaled_local(Vector3(0.06 / 0.62, 0.07 / 0.035, length / 0.12)), rm), _weather_wet(_weather()))
		for i in n:
			var t := (i + 0.5) / n
			var p := a.lerp(b, t)
			var wet := _in_puddle(p)
			if _rng.randf() < 0.04 + 0.12 * wet:
				continue                          # a missing slat
			var bb := basis.rotated(Vector3.UP, _rng.randf_range(-0.04, 0.04))
			var drop := _rng.randf_range(0.0, 0.012)
			if _rng.randf() < 0.1:
				bb = bb.rotated(along, _rng.randf_range(-0.18, 0.18)).rotated(side, _rng.randf_range(-0.1, 0.1))
				drop += _rng.randf_range(0.01, 0.04)
			drop += wet * _rng.randf_range(0.05, 0.09)    # sunk where the water stands
			var w := _rng.randf_range(0.58, 0.68)
			var col := _weather_wet(_weather())
			if _rng.randf() < 0.25:
				col = Color(0.42, 0.33, 0.24, _rng.randf_range(0.4, 0.75))     # mud trodden into it
			_put("slat", mesh, mat, Transform3D(bb.scaled_local(Vector3(w / 0.62, 1.0, _rng.randf_range(0.85, 1.1))), p + Vector3.DOWN * (0.015 + drop) + side * _rng.randf_range(-0.03, 0.03)), col)
			counts.slats = int(counts.get("slats", 0)) + 1


## A slat / plank: 0.62 × 0.035 × 0.2 m (scaled per use), the wet plank scan.
func _plank_mesh() -> Mesh:
	if _mm.has("_plank_mesh"):
		return _mm["_plank_mesh"]
	var bm := BoxMesh.new()
	bm.size = Vector3(0.62, 0.035, 0.12)
	_mm["_plank_mesh"] = bm
	return bm


func _plank_mat() -> Material:
	if WitzkriegMaterials.enabled:
		return WitzkriegMaterials.duckboard((_plank_mesh() as BoxMesh).size)
	if _mm.has("_plank_mat"):
		return _mm["_plank_mat"]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/witzkrieg_wet_pbr.gdshader")
	m.set_shader_parameter("albedo_tex", load("res://art/trench/planks_wet.png"))
	m.set_shader_parameter("normal_tex", load("res://art/trench/planks_wet_n.png"))
	m.set_shader_parameter("mr_tex", load("res://art/trench/planks_wet_r.png"))
	m.set_shader_parameter("metal_scale", 0.0)
	m.set_shader_parameter("rough_scale", 1.0)
	m.set_shader_parameter("saturation", 0.7)
	m.set_shader_parameter("darken", 0.75)
	m.set_shader_parameter("wet_noise", TrenchArt.tex("noise"))
	m.set_shader_parameter("wet_porosity", 0.55)
	m.set_shader_parameter("wet_sheen", 0.7)
	m.set_shader_parameter("wet_mud_stain", 0.55)
	m.set_shader_parameter("wet_ground_band", 0.3)
	_mm["_plank_mat"] = m
	return m


# --- lanterns ---------------------------------------------------------------------------------
func _lanterns(order: Array) -> void:
	var tin := WitzkriegKit.material("lantern_tin")
	var glass := WitzkriegKit.material("lantern_glass")
	var flame := WitzkriegKit.material("flame")
	var used := {}
	for want: int in LANTERN_AT:
		var best: Dictionary = {}
		for c: Vector2i in order:
			if absi(int(cells[c]) - want) > 1 or used.has(c):
				continue
			for dir in Maze.DIRS:
				if maze.wall(c, dir) == T_TIMBER and _full.has("%s%s" % [c, dir]):
					best = _frame(c, dir, T_TIMBER)
					break
			if not best.is_empty():
				used[c] = true
				break
		if best.is_empty():
			continue
		var hook: Vector3 = best.foot + best.up * 1.62 + best.inn * 0.24 + best.along * _rng.randf_range(-0.5, 0.5)
		var sway: Basis = Basis(Vector3.UP, _rng.randf() * TAU).rotated(best.along, _rng.randf_range(-0.05, 0.05))
		for part: Array in [["tin", tin], ["glass", glass]]:
			var mi := MeshInstance3D.new()
			mi.mesh = WitzkriegKit.lantern(part[0])
			mi.material_override = part[1]
			mi.transform = Transform3D(sway, hook)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
		# its nail, and the flame
		_put("stake", WitzkriegKit.stake(), art._mat("timber", 0.8), Transform3D(Basis(best.inn.cross(Vector3.UP).normalized(), PI * 0.5).scaled(Vector3(0.25, 0.12, 0.25)), hook - best.inn * 0.08 + Vector3.UP * 0.01), Color(1, 1, 1, 0))
		var f := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.022, 0.05)
		f.mesh = q
		f.material_override = flame
		f.position = hook + Vector3.UP * -0.165
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(f)
		var o := OmniLight3D.new()
		o.light_color = LANTERN_COLOUR
		o.light_energy = 1.5
		o.omni_range = 5.5
		o.omni_attenuation = 1.4
		o.light_specular = 0.9
		o.light_volumetric_fog_energy = 0.6
		o.shadow_enabled = true
		o.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		o.shadow_bias = 0.08
		o.shadow_blur = 1.5
		o.position = hook + Vector3.UP * -0.17 + best.inn * 0.03
		o.distance_fade_enabled = true
		o.distance_fade_begin = 35.0
		o.distance_fade_length = 10.0
		add_child(o)
		lights.append(o)
		_phase.append(_rng.randf() * 100.0)
	counts.lanterns = lights.size()


## A wick's flicker: slow breathing, quicker flutters, the odd gutter.
## (3 Dec, Andrew approved) Only the nearest lantern casts shadows: each one's
## dual-paraboloid shadow redraws the trench twice a frame, and four cost the
## M2 about 3.4 ms. The rest still light the boards. A lantern must be clearly
## nearer (NEAR_MARGIN) to take the shadow over, so it does not flick between
## two; the Shadows: Off graphics setting is respected.
const NEAR_MARGIN := 1.0
## Off: every lantern keeps its shadow (the look before, for comparisons).
static var nearest_shadow_only := true
var _shadowed := -1
var _t_near := 0.0


func _nearest_shadow() -> void:
	if lights.is_empty() or GraphicsSettings.shadows == 0 or not nearest_shadow_only:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := cam.global_position
	var best := 0
	for i in lights.size():
		if lights[i].global_position.distance_to(at) < lights[best].global_position.distance_to(at):
			best = i
	if _shadowed >= 0 and _shadowed < lights.size() and best != _shadowed \
			and lights[best].global_position.distance_to(at) + NEAR_MARGIN > lights[_shadowed].global_position.distance_to(at):
		best = _shadowed
	_shadowed = best
	for i in lights.size():
		var want := i == best
		if lights[i].shadow_enabled != want:
			lights[i].shadow_enabled = want


func _process(delta: float) -> void:
	_t += delta
	_t_near -= delta
	if _t_near <= 0.0:
		_t_near = 0.2
		_nearest_shadow()
	for i in lights.size():
		var p := _phase[i] + _t
		var f := 1.0 + 0.06 * sin(p * 2.1) + 0.05 * sin(p * 5.7 + 1.3) + 0.04 * sin(p * 13.1 + 0.7)
		f -= 0.12 * maxf(sin(p * 0.37) - 0.93, 0.0) / 0.07
		lights[i].light_energy = 1.5 * f


# --- the compositions -------------------------------------------------------------------------
## Three small scenes of people who were here: placed deliberately, at fixed
## places in the section, from the supplied models and the level's own props.
func _scenes(order: Array) -> void:
	var rest := _wall_at(order, 4, [T_TIMBER])
	if not rest.is_empty():
		_rest_area(rest)
	var store := _wall_at(order, 10, [T_TIMBER, T_BROKEN], ["reserve", "junction"])
	if not store.is_empty():
		_storage(store)
	var post := _wall_at(order, 14, [T_TIMBER])
	if not post.is_empty():
		_telephone_post(post)


func _wall_at(order: Array, step: int, kinds: Array, cell_kinds := []) -> Dictionary:
	for k in [0, 1, -1, 2, -2]:
		for c: Vector2i in order:
			if int(cells[c]) != step + k:
				continue
			if not cell_kinds.is_empty() and not (String(maze.kind.get(c, "")) in cell_kinds):
				continue
			for dir in Maze.DIRS:
				if maze.wall(c, dir) in kinds:
					return _frame(c, dir, maze.wall(c, dir))
	return {}


## An interrupted rest: an ammunition box for a table against the boarding, a
## mug left on it, a blanket thrown over its end, a helmet on the duckboards,
## a sandbag pulled up for a seat.
func _rest_area(e: Dictionary) -> void:
	var crate := WitzkriegKit.model("ammo_crate")
	var foot: Vector3 = e.foot
	var at: Vector3 = foot + e.inn * 0.42 + e.along * 0.25
	at.y = maze.ground_height(at.x, at.z) - 0.02
	var s := WitzkriegKit.unit("ammo_crate")
	var yaw: Basis = Basis.looking_at(-e.inn, Vector3.UP).rotated(Vector3.UP, 0.12)
	if crate.mesh:
		_put("ammo_crate", crate.mesh, crate.material, Transform3D(yaw.scaled(Vector3.ONE * s), at), _weather())
	var top: float = at.y + crate.aabb.size.y * s
	var mug := MeshInstance3D.new()
	mug.mesh = WitzkriegKit.mug()
	mug.material_override = WitzkriegKit.material("enamel")
	mug.position = at + Vector3(0, top - at.y, 0) + e.along * 0.12 + e.inn * 0.05
	mug.rotation.y = 0.8
	add_child(mug)
	var cloth := MeshInstance3D.new()
	cloth.mesh = WitzkriegKit.cloth(0.75, 0.42, 0.08, 7)
	cloth.material_override = WitzkriegKit.material("canvas")
	cloth.transform = Transform3D(Basis.looking_at(-e.along, Vector3.UP), at + Vector3(0, top - at.y + 0.01, 0) - e.along * 0.2)
	add_child(cloth)
	var helmet := WitzkriegKit.model("stahlhelm")
	if helmet.mesh:
		var hp: Vector3 = at + e.inn * 0.55 - e.along * 0.55
		hp.y = maze.ground_height(hp.x, hp.z) + 0.03
		var hs := WitzkriegKit.unit("stahlhelm")
		_put("stahlhelm", helmet.mesh, helmet.material, Transform3D(Basis(Vector3.UP, 2.1) * Basis(Vector3.FORWARD, 0.25).scaled(Vector3.ONE * hs), hp), _weather())
	_bag(at + e.along * 0.75 + e.inn * 0.15, 0.4, true)
	counts.scenes = int(counts.get("scenes", 0)) + 1


## A storage recess: boxes stacked against the wall under a canvas hung from
## the parapet, a shovel left leaning, bags piled at the side.
func _storage(e: Dictionary) -> void:
	var crate := WitzkriegKit.model("ammo_crate")
	var s := WitzkriegKit.unit("ammo_crate")
	var foot: Vector3 = e.foot
	var face: Basis = Basis.looking_at(-e.inn, Vector3.UP)
	var stacked: Array = [[-0.38, 0.0, 0.06], [0.38, 0.0, -0.05], [0.0, 1.0, 0.18]]
	for st: Array in stacked:
		var at: Vector3 = foot + e.along * float(st[0]) + e.inn * 0.4
		at.y = maze.ground_height(at.x, at.z) - 0.02 + float(st[1]) * crate.aabb.size.y * s * 0.98
		if crate.mesh:
			_put("ammo_crate", crate.mesh, crate.material, Transform3D(face.rotated(Vector3.UP, float(st[2])).scaled(Vector3.ONE * s), at), _weather())
	# the canvas: hung from the top of the wall over the boxes
	var cloth := MeshInstance3D.new()
	cloth.mesh = WitzkriegKit.cloth(1.9, 1.25, 0.32, 11)
	cloth.material_override = WitzkriegKit.material("canvas")
	cloth.transform = Transform3D(Basis.looking_at(-e.inn, Vector3.UP), foot + e.up * (e.h - 0.05) + e.inn * 0.12)
	add_child(cloth)
	for i in 3:
		_bag(foot + e.along * (0.95 + i * 0.12) + e.inn * (0.3 + i * 0.1), _rng.randf() * TAU, true)
	art._thing("shovel", Transform3D(Basis.looking_at(-e.inn, Vector3.UP), foot - e.along * 0.9 + e.inn * 0.02))
	counts.scenes = int(counts.get("scenes", 0)) + 1


## A telephone post, abandoned: the field telephone on a box, the reel on the
## floor, its line sagging along the wall on nails and the end of it lying
## in the mud where it was cut.
func _telephone_post(e: Dictionary) -> void:
	var crate := WitzkriegKit.model("ammo_crate")
	var s := WitzkriegKit.unit("ammo_crate") * 0.85
	var foot: Vector3 = e.foot
	var at: Vector3 = foot + e.inn * 0.36
	at.y = maze.ground_height(at.x, at.z) - 0.02
	var face: Basis = Basis.looking_at(-e.inn, Vector3.UP).rotated(Vector3.UP, -0.1)
	if crate.mesh:
		_put("ammo_crate", crate.mesh, crate.material, Transform3D(face.scaled(Vector3.ONE * s), at), _weather())
	var top: float = at.y + crate.aabb.size.y * s
	art._thing("telephone", Transform3D(face, Vector3(at.x, top, at.z)))
	art._thing("reel", Transform3D(face, foot + e.inn * 0.4 + e.along * 0.75))
	art._thing("tins", Transform3D(face, foot + e.inn * 0.3 - e.along * 0.7))
	# the line: from the telephone up the wall and along it on nails
	var pts := PackedVector3Array()
	pts.append(Vector3(at.x, top + 0.12, at.z))
	for k in 4:
		pts.append(foot + e.up * 1.75 + e.inn * 0.1 + e.along * (-0.2 - k * 0.65))
	var line := MeshInstance3D.new()
	line.mesh = WitzkriegKit.cable(pts)
	line.material_override = WitzkriegKit.material("cable")
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(line)
	var cut: PackedVector3Array = PackedVector3Array([pts[pts.size() - 1], foot + e.inn * 0.35 + e.along * -2.0 + Vector3.UP * 0.3, foot + e.inn * 0.55 + e.along * -2.3 + Vector3.UP * 0.02])
	var end_ := MeshInstance3D.new()
	end_.mesh = WitzkriegKit.cable(cut)
	end_.material_override = WitzkriegKit.material("cable")
	add_child(end_)
	counts.scenes = int(counts.get("scenes", 0)) + 1


# --- beyond -----------------------------------------------------------------------------------
## Far off ahead, beyond the lines: something burning, under a slow column of
## smoke. The war is there; it is not here.
func _beyond() -> void:
	var start := maze.cell_center(maze.start_cell)
	var at := Vector3(start.x + 70.0, 0.0, start.z - 260.0)
	var glow := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(9.0, 7.0)
	glow.mesh = q
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.albedo_texture = load("res://art/level/fx_fire.png")
	gm.albedo_color = Color(1.0, 0.55, 0.22, 0.9)
	gm.emission_enabled = true
	gm.emission = Color(1.0, 0.45, 0.15)
	gm.emission_energy_multiplier = 3.0
	glow.material_override = gm
	glow.position = at + Vector3.UP * 3.0
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glow)
	var smoke := CPUParticles3D.new()
	smoke.amount = 26
	smoke.lifetime = 40.0
	smoke.preprocess = 40.0
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 3.0
	smoke.direction = Vector3(0.15, 1.0, 0.05)
	smoke.spread = 8.0
	smoke.initial_velocity_min = 1.6
	smoke.initial_velocity_max = 2.4
	smoke.gravity = Vector3(0.25, 0.0, 0.0)
	smoke.scale_amount_min = 1.0
	smoke.scale_amount_max = 2.2
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.4))
	curve.add_point(Vector2(1.0, 2.2))
	smoke.scale_amount_curve = curve
	var sq := QuadMesh.new()
	sq.size = Vector2(10.0, 10.0)
	smoke.mesh = sq
	var sm := StandardMaterial3D.new()
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = load("res://art/level/fx_smoke.png")
	sm.albedo_color = Color(0.26, 0.24, 0.22, 0.55)
	sm.vertex_color_use_as_albedo = true
	sm.disable_receive_shadows = true
	smoke.material_override = sm
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0.0))
	grad.add_point(0.1, Color(1, 1, 1, 1.0))
	grad.set_color(1, Color(1, 1, 1, 0.0))
	smoke.color_ramp = grad
	smoke.position = at + Vector3.UP * 4.0
	add_child(smoke)
	counts.beyond = 1


# --- batching ---------------------------------------------------------------------------------
## Instanced: one MultiMesh per piece and 20 m tile (the Front's tiling), with
## an instance colour (rgb a weathering tint, a how much).
func _put(key: String, mesh: Mesh, mat: Material, xf: Transform3D, col: Color, custom := Color(0, 0, 0, 0)) -> void:
	var k := "%s~%d,%d" % [key, floori(xf.origin.x / 20.0), floori(xf.origin.z / 20.0)]
	if not _mm.has(k):
		_mm[k] = {mesh = mesh, mat = mat, xfs = [], cols = [], customs = [], piece = key}
	_mm[k].xfs.append(xf)
	_mm[k].cols.append(col)
	_mm[k].customs.append(custom)


## (the material milestone) Drenched wood is never bleached: the bleached,
## greyed tint becomes none, the mud stain lighter. It maps _weather()'s
## result (the same random draws, so the layout does not change).
func _weather_wet(c: Color) -> Color:
	if not WitzkriegMaterials.enabled or c.a <= 0.0:
		return c
	if c.r > 0.8:
		return Color(1, 1, 1, 0)
	return Color(c.r, c.g, c.b, c.a * 0.6)


func _weather() -> Color:
	var r := _rng.randf()
	if r < 0.3:
		return Color(0.82, 0.8, 0.76, _rng.randf_range(0.3, 0.6))      # bleached, greyed
	if r < 0.55:
		return Color(0.7, 0.62, 0.5, _rng.randf_range(0.3, 0.6))       # mud-stained
	return Color(1, 1, 1, 0)


func _commit(wet: float) -> void:
	var shadows_off := ["wire_coil", "wire_crushed", "wire_strands", "stake"]
	for k: String in _mm:
		if k.begins_with("_"):
			continue
		var e: Dictionary = _mm[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var clipped := false
		for cu: Color in e.customs:
			clipped = clipped or cu.b > 0.5
		mm.use_custom_data = clipped
		mm.mesh = e.mesh
		mm.instance_count = e.xfs.size()
		for i in e.xfs.size():
			mm.set_instance_transform(i, e.xfs[i])
			mm.set_instance_color(i, e.cols[i])
			if clipped:
				mm.set_instance_custom_data(i, e.customs[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = k
		mmi.multimesh = mm
		mmi.material_override = e.mat
		if String(e.piece) in shadows_off:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if String(e.piece).begins_with("wire") or String(e.piece) == "stake":
			mmi.visibility_range_end = 55.0
			mmi.visibility_range_end_margin = 8.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(mmi)
		counts.instances = int(counts.get("instances", 0)) + e.xfs.size()
		counts.batches = int(counts.get("batches", 0)) + 1
	# the wetness and the trench's sky (for "near the ground") on the shared materials
	var sky_src: ShaderMaterial = null
	for m: Variant in art._mats.values():
		if m is ShaderMaterial and (m as ShaderMaterial).get_shader_parameter("sky_on") == true:
			sky_src = m
			break
	var mats := [_plank_mat()]
	for n: String in WitzkriegKit.SIZE:
		var mm: Variant = WitzkriegKit.model(n).material
		if mm:
			mats.append(mm)
	if WitzkriegMaterials.enabled:
		for m: Variant in WitzkriegMaterials.materials():
			if not m in mats:
				mats.append(m)
	for m: Variant in mats:
		var sm := m as ShaderMaterial
		if WitzkriegMaterials.materials().has(sm):
			sm.set_shader_parameter("wl_wetness", wet * WitzkriegMaterials.value("wetness"))
		else:
			sm.set_shader_parameter("wetness", wet)
		# (the mud's own sky visibility is baked per vertex: it takes no sky
		# texture, only its occlusion; see WitzkriegAtmosphere.apply_depth)
		if sky_src and not (sm.shader and sm.shader.resource_path.ends_with("mud_terrain.gdshader")):
			for p in ["sky_tex", "sky_origin", "sky_size", "sky_floor"]:
				sm.set_shader_parameter(p, sky_src.get_shader_parameter(p))
			sm.set_shader_parameter("sky_on", true)
	WitzkriegAtmosphere.apply_depth(mats)
