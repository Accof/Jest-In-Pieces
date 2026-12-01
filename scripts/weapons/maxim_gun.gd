class_name MaximGun
extends Node3D
## (1 Dec 2026) The Maxim: the Tripo model (art/weapons/maxim/maxim.glb, built from the
## untouched source by art/weapons/maxim/source/build_maxim.py) and everything about it
## that moves. Used on the mounts (MountedGun: the player's nest and the enemy's FrontMg)
## and in the hands (ViewModel, once ripped off).
##
## Metres, the muzzle down -Z, the origin on the bore just ahead of the receiver.
##   Crank    the lever on the left flank: flicks forward and back with every round
##            (it is what the recoil drives), and is hauled back twice by hand to load
##   the belt drawn here, not modelled: canvas, a brass round in every pocket, hanging
##            from the feed block on the right. Each round fired pulls it one pocket up
##            into the gun; it swings with the gun; near the end of a belt the empty
##            pockets and the tail come into view; a fresh belt comes up from below,
##            its brass tab goes through the feed block and is pulled through.
##   cases    the spent cases drop out under the receiver (real bodies, in the world)
## Markers (the model's empties): Muzzle, Feed, GripL, GripR, Trigger, CrankPivot,
## Eject, SightRear, SightFront, Jacket.

const PATH := "res://art/weapons/maxim/maxim.glb"
const PITCH := 0.0185              ## pocket to pocket along the belt
const CASE_LEN := 0.053            ## 7.92 x 57 / .303: the case, then the bullet ahead of it
const BULLET_LEN := 0.025
const CASE_R := 0.0061
const CRANK_FLICK := 26.0          ## degrees the crank throws up with each round
const CRANK_HAUL := 45.0           ## degrees hauled back by hand to load
const BEND := 0.05                 ## the belt leaves the feed block sideways and bends down over this radius
const EMPTY := 5                   ## empty pockets trailing out of the left side
const TAIL := 3                    ## empty pockets on the end of a belt before the tab

var model: Node3D
var crank: Node3D
var mark := {}                     ## marker -> Vector3 (this node's space)
var layers := 1                    ## render layers for every mesh (the view model draws on its own)
var rounds := 250                  ## on the belt now (the owner sets it)
var show_pockets := 12             ## how much belt hangs in view
var belt_off := 0.0                ## 0 on the gun .. 1 the old belt drawn out and gone (a reload)
var belt_new := -1.0               ## >= 0: a fresh belt coming: 0 out of sight below .. 1 fed through
var crank_haul := 0.0              ## 0..1 the crank hauled back by hand
var ammo_box := false              ## on a mount: the belt runs down into a box
var eject_cases := true
var cases_dropped := 0             ## (tests)
var feeds := 0                     ## (tests) rounds the belt has been pulled into the gun
var feeds_since_load := 0          ## how much empty belt has come out of the left (a fresh belt has none yet)

var _crank_rest := Basis()
var _crank_t := 9.0
var _feed_t := 9.0                 ## since the belt was last pulled up a pocket
var _belt: Node3D
var _pockets: Array[Node3D] = []
var _rounds_vis: Array[Node3D] = []
var _tab: Node3D
var _empties: Array[Node3D] = []
var _swing := Vector2.ZERO         ## the belt's hang off the vertical (x: sideways, y: fore and aft), radians
var _swing_v := Vector2.ZERO
var _last_xf := Transform3D()
var _last_v := Vector3.ZERO
var _brass: StandardMaterial3D
var _copper: StandardMaterial3D
var _canvas: StandardMaterial3D
var _built := false


func _ready() -> void:
	build()


func build() -> void:
	if _built:
		return
	_built = true
	if ResourceLoader.exists(PATH):
		model = (load(PATH) as PackedScene).instantiate() as Node3D
		model.name = "Model"
		add_child(model)
		crank = model.find_child("Crank", true, false) as Node3D
		if crank:
			_crank_rest = crank.basis
		for n in ["Muzzle", "Feed", "GripL", "GripR", "Trigger", "CrankPivot", "Eject", "SightRear", "SightFront", "Jacket"]:
			var e := model.find_child(n, true, false) as Node3D
			mark[n] = model.transform * e.position if e else Vector3.ZERO
	else:
		# (no model: the markers where the build puts them, so nothing else breaks)
		mark = {Muzzle = Vector3(0, 0, -0.572), Feed = Vector3(0.061, -0.023, 0.128), GripL = Vector3(-0.069, -0.027, 0.509),
			GripR = Vector3(0.064, -0.027, 0.507), Trigger = Vector3(0, -0.016, 0.486), CrankPivot = Vector3(-0.068, -0.018, 0.404),
			Eject = Vector3(0, -0.141, 0.154), SightRear = Vector3(0, 0.123, 0.228), SightFront = Vector3(0, 0.103, -0.488), Jacket = Vector3(0, -0.083, -0.242)}
	_brass = _mat(Color(0.62, 0.45, 0.2), 0.32, 0.9)
	_copper = _mat(Color(0.55, 0.33, 0.2), 0.3, 0.85)
	_canvas = _mat(Color(0.36, 0.31, 0.21), 0.95, 0.0)
	_build_belt()
	if ammo_box:
		_build_box()
	set_layers(layers)
	_last_xf = global_transform if is_inside_tree() else Transform3D()


func set_layers(l: int) -> void:
	layers = l
	for mi in find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).layers = l
		if l != 1:
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func muzzle_global() -> Vector3:
	return to_global(mark.get("Muzzle", Vector3(0, 0, -0.57)))


## A round fired: the crank throws, the belt is pulled up a pocket, a case drops out.
## (The owner takes the round off `rounds`.)
func fire() -> void:
	_crank_t = 0.0
	_feed_t = 0.0
	feeds += 1
	feeds_since_load += 1
	_swing_v += Vector2(randf_range(-0.6, 0.6), randf_range(0.4, 1.2))        # the belt jerks as it is snatched
	if eject_cases and is_inside_tree():
		_drop_case()


# --- the belt --------------------------------------------------------------------------
func _build_belt() -> void:
	_belt = Node3D.new()
	_belt.name = "Belt"
	add_child(_belt)
	_belt.position = mark.Feed
	var n := show_pockets + TAIL + 2
	for i in n:
		var p := Node3D.new()
		_belt.add_child(p)
		_pockets.append(p)
		# the canvas: a strip across the round, wrapped round the case
		_box(p, Vector3(0.0025, PITCH * 0.98, 0.046), Vector3(0.0, 0, 0.004), _canvas)
		_box(p, Vector3(0.0025, PITCH * 0.98, 0.046), Vector3(-CASE_R * 2.0, 0, 0.004), _canvas)
		var r := Node3D.new()
		p.add_child(r)
		_cyl(r, CASE_R, CASE_LEN, Vector3(-CASE_R, 0, 0.004), _brass)
		_cyl(r, CASE_R * 1.08, 0.004, Vector3(-CASE_R, 0, 0.004 + CASE_LEN * 0.5), _brass)           # the rim
		var b := _cyl(r, CASE_R * 0.66, BULLET_LEN, Vector3(-CASE_R, 0, 0.004 - CASE_LEN * 0.5 - BULLET_LEN * 0.45), _copper)
		(b.mesh as CylinderMesh).top_radius = CASE_R * 0.2                                         # the spitzer point
		_rounds_vis.append(r)
	# the empty belt coming out of the left side of the feed block
	for i in EMPTY:
		var e := Node3D.new()
		_belt.add_child(e)
		_box(e, Vector3(0.0025, PITCH * 0.98, 0.046), Vector3(0.0, 0, 0.004), _canvas)
		_box(e, Vector3(0.0025, PITCH * 0.98, 0.046), Vector3(-CASE_R * 2.0, 0, 0.004), _canvas)
		_empties.append(e)
	# the brass tab on the end of a belt (what goes through the feed block first)
	_tab = Node3D.new()
	_belt.add_child(_tab)
	_box(_tab, Vector3(0.003, 0.05, 0.03), Vector3(-CASE_R, -0.025, 0.004), _brass)


## Where pocket `i` hangs (the belt's space: the feed block at the origin), `drop` pockets
## further down (a fraction while one is being pulled up).
func _pocket_at(i: float, side := 1.0) -> Vector3:
	# out of the feed block sideways (+X: the loaded belt on the right; -X, side -1: the
	# empties out of the left), over a bend, then hanging and swinging
	var s := maxf(i, 0.0) * PITCH
	var arc := BEND * PI * 0.5
	var down := Vector3(sin(_swing.x) * side, -cos(_swing.x) * cos(_swing.y), sin(_swing.y))
	if s <= arc:
		var a := s / BEND
		return Vector3(BEND * sin(a) * side, -BEND * (1.0 - cos(a)), 0.0)
	return Vector3(BEND * side, -BEND, 0.0) + down * (s - arc)


func _update_belt(delta: float) -> void:
	# the swing: a pendulum on the feed, pushed by the gun's own movement
	var xf := global_transform
	if delta > 0.0:
		var v := (xf.origin - _last_xf.origin) / delta
		var acc := (v - _last_v) / delta
		_last_v = v
		var local_acc := xf.basis.inverse() * acc
		_swing_v += Vector2(-local_acc.x, local_acc.z) * 0.004
	_last_xf = xf
	_swing_v += (-_swing * 38.0 - _swing_v * 2.2) * delta
	_swing += _swing_v * delta
	_swing = _swing.clamp(Vector2(-0.7, -0.6), Vector2(0.7, 0.6))
	# pulled up a pocket after each round (the indices move on when the round goes: the
	# belt is drawn from one pocket lower up into place)
	var up := 1.0 - smoothstep(0.0, 0.05, _feed_t)
	var loaded := rounds
	var visible_n := mini(_pockets.size(), loaded + TAIL)
	var gone := smoothstep(0.0, 1.0, belt_off)
	var coming := belt_new >= 0.0
	for i in _pockets.size():
		var p := _pockets[i]
		var at := _pocket_at(float(i) + up)
		if coming:
			# the fresh belt: up from below into the feed, then pulled through
			var k := clampf(belt_new, 0.0, 1.0)
			at = _pocket_at(float(i)) + Vector3(0.05, -0.32, 0.0) * (1.0 - smoothstep(0.0, 0.7, k))
			p.visible = true
			_rounds_vis[i].visible = true
		else:
			# the old belt pulled out to the right and down, and away
			at += Vector3(0.18, -0.25, 0.05) * gone
			p.visible = i < visible_n and belt_off < 0.98
			_rounds_vis[i].visible = i < loaded
		p.position = at
		# hung along the belt: the pocket's up is back up the belt, its x kept across it
		var dn := (_pocket_at(float(i) + up + 1.0) - _pocket_at(float(i) + up)).normalized()
		var yv := -dn
		var xv := (Vector3.RIGHT - yv * Vector3.RIGHT.dot(yv)).normalized()
		p.basis = Basis(xv, yv, xv.cross(yv))
	# the empties, out of the left: a pocket further out with every round through
	var across: float = absf(float(mark.Feed.x)) * 2.0
	for i in _empties.size():
		var e := _empties[i]
		var at2 := _pocket_at(float(i) + 1.0 - up, -1.0) + Vector3(-across, 0, 0)
		e.position = at2
		var dn2 := (_pocket_at(float(i) + 2.0 - up, -1.0) - _pocket_at(float(i) + 1.0 - up, -1.0)).normalized()
		var yv2 := -dn2
		var xv2 := (Vector3.RIGHT - yv2 * Vector3.RIGHT.dot(yv2)).normalized()
		e.basis = Basis(xv2, yv2, xv2.cross(yv2))
		e.visible = not coming and belt_off < 0.3 and i < feeds_since_load
	# the tab: below the last pocket on an old belt, leading a new one into the feed
	if coming:
		_tab.visible = belt_new < 0.95
		_tab.position = _pockets[0].position + Vector3(0, 0.03 + 0.04 * smoothstep(0.6, 0.9, belt_new), 0)
	else:
		_tab.visible = visible_n < _pockets.size() and belt_off < 0.98
		_tab.position = _pocket_at(float(visible_n) + up) + Vector3(0.18, -0.25, 0.05) * gone


func _process(delta: float) -> void:
	_crank_t += delta
	_feed_t += delta
	if crank:
		# each round: thrown forward and up, and snapped back by the fusee spring
		var f := 0.0
		if _crank_t < 0.09:
			f = smoothstep(0.0, 0.025, _crank_t) * (1.0 - smoothstep(0.03, 0.09, _crank_t))
		var a := deg_to_rad(CRANK_FLICK) * f + deg_to_rad(CRANK_HAUL) * crank_haul
		crank.basis = _crank_rest * Basis(Vector3.RIGHT, a)
	_update_belt(delta)


# --- the spent cases -------------------------------------------------------------------
func _drop_case() -> void:
	var world := get_tree().get_first_node_in_group(&"world_root")
	var parent: Node = world if world else get_tree().current_scene
	if parent == null:
		return
	cases_dropped += 1
	var c := RigidBody3D.new()
	c.collision_layer = 0
	c.collision_mask = 1
	c.mass = 0.012
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = CASE_R
	sh.height = CASE_LEN
	cs.shape = sh
	c.add_child(cs)
	var mi := _cyl(c, CASE_R, CASE_LEN, Vector3.ZERO, _brass)
	mi.rotation = Vector3.ZERO
	parent.add_child(c)
	var at := to_global(mark.get("Eject", Vector3(0, -0.14, 0.15)))
	c.global_transform = Transform3D(global_basis * Basis(Vector3.RIGHT, PI * 0.5), at)
	c.linear_velocity = global_basis * Vector3(randf_range(-0.2, 0.2), randf_range(-1.6, -0.9), randf_range(-0.2, 0.3)) + _last_v
	c.angular_velocity = Vector3(randf_range(-12, 12), randf_range(-6, 6), randf_range(-12, 12))
	get_tree().create_timer(8.0).timeout.connect(c.queue_free)
	if randf() < 0.3:
		get_tree().create_timer(randf_range(0.25, 0.45)).timeout.connect(func() -> void:
			if is_instance_valid(c):
				SfxSynth.play(c, "brass_tink", c.global_position, -14.0, randf_range(0.9, 1.15), 2.0, 14.0))


# --- the box the belt runs into (on a mount) ----------------------------------------
func _build_box() -> void:
	var box_m := _mat(Color(0.22, 0.24, 0.16), 0.75, 0.15)
	var f: Vector3 = mark.Feed
	var y := f.y - show_pockets * PITCH - 0.05
	_box(self, Vector3(0.13, 0.11, 0.27), Vector3(f.x + 0.03, y - 0.05, f.z + 0.02), box_m)
	_box(self, Vector3(0.012, 0.012, 0.1), Vector3(f.x + 0.03, y + 0.012, f.z + 0.02), _mat(Color(0.1, 0.1, 0.1), 0.5, 0.6))


# --- small helpers -------------------------------------------------------------------------
static func _mat(c: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


## A cylinder lying along Z (a round in the belt points down the barrel).
func _cyl(parent: Node3D, r: float, h: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 10
	c.rings = 1
	mi.mesh = c
	mi.material_override = mat
	mi.position = pos
	mi.rotation = Vector3(-PI * 0.5, 0, 0)       # the cylinder's +Y (its top, the point) down -Z
	parent.add_child(mi)
	return mi
