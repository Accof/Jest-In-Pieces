class_name MechParts
extends Node
## Parts of a machine's body that are shot off it (1 Dec 2026, the Eisenkasper's
## overhaul): a helmet, plates, a grille, a pipe. Reusable for any mechanical
## body whose model was built with parts (tools/build_eisenkasper.py):
##  - the body mesh carries each part's plate and the recess under it, coded in
##    SegmentID's v; the body shader hides the plate and shows the recess once
##    the part's bit is set in `part_mask` (shaders/clown_body.gdshader);
##  - <name>_parts.glb holds a thickened copy of each plate (Part_<name>,
##    its origin at its middle), dropped as debris (MechDebris);
##  - the json lists them: name, id, bone, segment, centre, size, area, normal.
## A part comes off once, never comes back, and stays off on the ragdoll and on
## a gib (the gib's Part_k / Under_k surfaces are set to match).
##
## Damage: each hit counts against the parts near it (rest space); a part goes
## when it has taken its share (`hp`). The owner can also take parts off by
## itself (its deterioration stages, a heavy fall).

signal detached(name: StringName, world_pos: Vector3)

## Damage a part takes before it comes off: base + per square metre of plate.
var hp_base := 26.0
var hp_per_m2 := 260.0
## How far from a part's middle (rest, m) a hit still counts against it.
var reach := 0.22
var debris_density := 32.0
var max_per_hit := 2                 ## parts one hit can take off           ## kg per square metre of plate (thick old iron)

var clown: Clown
var parts: Array[Dictionary] = []
var part_mask := 0
var _src: Node                       # the debris meshes (not in the tree)
var _debris_mat: Material
var _holders := {}                   # bone -> Node3D in rest space
static var _hidden_mat: ShaderMaterial
static var _recess_mat: StandardMaterial3D


func setup(c: Clown, list: Array, debris_path: String) -> void:
	clown = c
	name = "MechParts"
	for p: Dictionary in list:
		var cen: Array = p.centre
		var sz: Array = p.size
		var nr: Array = p.normal
		parts.append({
			name = StringName(p.name), id = int(p.id), bone = StringName(p.bone), segment = StringName(p.segment),
			centre = Vector3(cen[0], cen[1], cen[2]), size = Vector3(sz[0], sz[1], sz[2]),
			normal = Vector3(nr[0], nr[1], nr[2]).normalized(), area = float(p.area), recess = bool(p.recess),
			hp = hp_base + hp_per_m2 * float(p.area), dmg = 0.0, gone = false,
		})
	if debris_path != "" and ResourceLoader.exists(debris_path):
		_src = (load(debris_path) as PackedScene).instantiate()
	_debris_mat = c.body_material()


func _exit_tree() -> void:
	if _src and is_instance_valid(_src):
		_src.free()
		_src = null


func find(part_name: StringName) -> int:
	for i in parts.size():
		if parts[i].name == part_name:
			return i
	return -1


func is_gone(part_name: StringName) -> bool:
	var i := find(part_name)
	return i >= 0 and parts[i].gone


func gone_count() -> int:
	var n := 0
	for p in parts:
		if p.gone:
			n += 1
	return n


## A part still on whose segment is still on.
func _attached(p: Dictionary) -> bool:
	if p.gone or clown.gore == null:
		return false
	var si := ClownGore.SEGMENTS.find(p.segment)
	return si < 0 or (clown.gore.hidden_mask >> si) & 1 == 0


## A hit at `world_pos` on `bone`: counted against the parts near it. Returns
## the parts it took off.
func hit(bone: StringName, world_pos: Vector3, dir: Vector3, damage: float) -> Array:
	var off := []
	if clown.gore == null:
		return off
	var rp := clown.gore.rest_point(bone, world_pos)
	for i in parts.size():
		var p: Dictionary = parts[i]
		if not _attached(p):
			continue
		var d: float = maxf(rp.distance_to(p.centre) - (p.size as Vector3).length() * 0.3, 0.0)
		if d > reach:
			continue
		p.dmg = float(p.dmg) + damage * (1.0 - d / reach)
	# at most `max_per_hit` come off from one hit, the most overdone first (a
	# killing shot does not strip him bare)
	var due := []
	for i in parts.size():
		var p: Dictionary = parts[i]
		if _attached(p) and float(p.dmg) >= float(p.hp):
			due.append(i)
	due.sort_custom(func(a: int, b: int) -> bool: return float(parts[a].dmg) / float(parts[a].hp) > float(parts[b].dmg) / float(parts[b].hp))
	for i: int in due.slice(0, max_per_hit):
		if detach(i, dir * clampf(damage / 45.0, 0.2, 0.8)):
			off.append(parts[i].name)
	return off


## The part nearest a rest-space point that is still on (-1: none).
func nearest(rest_pos: Vector3, exclude: Array = []) -> int:
	var best := -1
	var bd := INF
	for i in parts.size():
		var p: Dictionary = parts[i]
		if not _attached(p) or exclude.has(p.name):
			continue
		var d := rest_pos.distance_to(p.centre)
		if d < bd:
			bd = d
			best = i
	return best


## The bone's transform now: rest space to world.
func _bone_xform(bone: StringName) -> Transform3D:
	var sk := clown.skeleton
	var bi := sk.find_bone(bone)
	return sk.global_transform * sk.get_bone_global_pose(bi) * sk.get_bone_global_rest(bi).affine_inverse()


func world_centre(i: int) -> Vector3:
	var p: Dictionary = parts[i]
	return _bone_xform(p.bone) * (p.centre as Vector3)


## Take part `i` off: hidden on the body, its recess shown and dressed, a piece
## of debris in its place falling with the body's own movement plus `push`.
func detach(i: int, push := Vector3.ZERO, quiet := false) -> bool:
	if i < 0 or i >= parts.size():
		return false
	var p: Dictionary = parts[i]
	if not _attached(p):
		return false
	p.gone = true
	part_mask |= 1 << int(p.id)
	push_mask()
	var xf := _bone_xform(p.bone)
	var at: Vector3 = xf * (p.centre as Vector3)
	var out: Vector3 = (xf.basis * (p.normal as Vector3)).normalized()
	_drop_debris(p, xf, at, out, push)
	_dress_recess(p)
	if not quiet:
		MechFx.sparks(clown, at, (out + Vector3.UP * 0.3).normalized(), 0.9)
		MechFx.sound(clown, "ping", at, -4.0, randf_range(0.55, 0.7))
		if randf() < 0.5:
			MechFx.arc(clown, at, randf_range(0.1, 0.2))
	detached.emit(p.name, at)
	return true


func push_mask() -> void:
	if clown.gore == null:
		return
	for sm: ShaderMaterial in clown.gore._materials:
		sm.set_shader_parameter("part_mask", part_mask)


func _bone_velocity(bone: StringName) -> Vector3:
	if clown.ragdoll and clown.ragdoll.active:
		var pb: PhysicalBone3D = clown.ragdoll.bones.get(bone)
		if pb and is_instance_valid(pb):
			return PhysicsServer3D.body_get_state(pb.get_rid(), PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY)
	return clown.velocity


func _drop_debris(p: Dictionary, xf: Transform3D, at: Vector3, out: Vector3, push: Vector3) -> void:
	if _src == null or not clown.is_inside_tree():
		return
	var node := _src.find_child("Part_" + String(p.name), true, false)
	var mi: MeshInstance3D = node if node is MeshInstance3D else (node.find_children("*", "MeshInstance3D", true, false)[0] if node and node.get_child_count() > 0 else null)
	if mi == null or mi.mesh == null:
		return
	var m := clampf(float(p.area) * debris_density, 0.5, 9.0)
	var g := MechDebris.make(mi.mesh, _debris_mat, p.size, m)
	g.clatter_stream = Eisenkasper._stream("part_clatter")
	clown.get_parent().add_child(g)
	g.global_transform = Transform3D(xf.basis.orthonormalized(), at)
	# it drops with the body, pushed a little off it (heavy: no flying)
	var v := _bone_velocity(p.bone) + out * randf_range(0.3, 0.9) + push + Vector3.UP * randf_range(0.1, 0.6)
	if v.length() > 3.0:
		v = v.normalized() * 3.0
	g.linear_velocity = v
	g.angular_velocity = Vector3(randf_range(-4, 4), randf_range(-4, 4), randf_range(-4, 4)) / sqrt(m)


func _holder(bone: StringName) -> Node3D:
	if _holders.has(bone) and is_instance_valid(_holders[bone]):
		return _holders[bone]
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	clown.skeleton.add_child(att)
	var h := Node3D.new()
	att.add_child(h)
	h.transform = clown.skeleton.get_bone_global_rest(clown.skeleton.find_bone(bone)).affine_inverse()
	_holders[bone] = h
	return h


static func recess_material() -> StandardMaterial3D:
	if _recess_mat == null:
		_recess_mat = StandardMaterial3D.new()
		_recess_mat.albedo_color = Color(0.06, 0.055, 0.05)
		_recess_mat.metallic = 0.75
		_recess_mat.roughness = 0.55
	return _recess_mat


static func hidden_material() -> ShaderMaterial:
	if _hidden_mat == null:
		var sh := Shader.new()
		sh.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled;\nvoid vertex() { VERTEX = vec3(0.0); }\nvoid fragment() { discard; }\n"
		_hidden_mat = ShaderMaterial.new()
		_hidden_mat.shader = sh
	return _hidden_mat


## What was under it: gears, a strut, a cable, set in the recess (rest space on
## its bone, so it goes with him and with the ragdoll). Under the helmet, an
## iron cranium. A pipe leaves a stub that steams for a while.
func _dress_recess(p: Dictionary) -> void:
	var h := _holder(p.bone)
	var c: Vector3 = p.centre
	var n: Vector3 = p.normal
	var sz: Vector3 = p.size
	var span: float = clampf(minf(sz.x, minf(sz.y, sz.z)) * 0.5 + maxf(sz.x, maxf(sz.y, sz.z)) * 0.25, 0.05, 0.16)
	if p.name == &"helmet":
		var dome := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.12
		sm.height = 0.2
		sm.is_hemisphere = true
		sm.radial_segments = 20
		sm.rings = 6
		dome.mesh = sm
		dome.material_override = Clockwork.mat("iron")
		dome.position = Vector3(c.x, 1.83, 0.04)
		dome.scale = Vector3(1.0, 0.85, 1.12)
		dome.layers = 2
		h.add_child(dome)
		for k in 6:
			var a := TAU * k / 6.0
			Clockwork.part(h, Clockwork.ball(), Clockwork.mat("brass"), dome.position + Vector3(cos(a) * 0.105, 0.03, sin(a) * 0.115), Vector3.ONE * 0.016)
		Clockwork.gear_at(h, dome.position + Vector3(0.0, 0.085, -0.02), 0.07, Vector3.UP, 10, "brass")
		Clockwork.span(h, Clockwork.mat("iron"), dome.position + Vector3(-0.1, 0.02, 0.0), dome.position + Vector3(0.1, 0.06, 0.0), 0.012)
		return
	if not p.recess:
		# a pipe torn away: a stub that steams
		Clockwork.part(h, Clockwork.rod(), Clockwork.mat("iron"), c - n * 0.03, Vector3(0.028, 0.06, 0.028))
		MechFx.smoke(h, c - n * 0.02, 9.0)
		return
	var inner := c - n * 0.028
	var t1 := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var t2 := n.cross(t1).normalized()
	Clockwork.gear_at(h, inner + t1 * span * 0.25, span * 0.55, n, 12, "iron")
	Clockwork.gear_at(h, inner - t1 * span * 0.3 + t2 * span * 0.2 - n * 0.004, span * 0.38, n, 9, "brass")
	Clockwork.span(h, Clockwork.mat("iron"), inner - t2 * span * 0.6, inner + t2 * span * 0.6 + t1 * span * 0.2, 0.011)
	if p.area > 0.06:
		Clockwork.cable(h, Clockwork.mat("wire_black"),
			inner + t1 * span * 0.5 + t2 * span * 0.3, inner - t1 * span * 0.5 + t2 * span * 0.1, 0.03, 0.006)


## A gib came off: its plates and recesses as the body had them.
func dress_gib(gib: Node3D) -> void:
	if gib == null:
		return
	for mi: MeshInstance3D in gib.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m == null:
				continue
			var nm := m.resource_name
			if nm.begins_with("Part_"):
				var k := int(nm.substr(5))
				mi.set_surface_override_material(s, hidden_material() if _gone_id(k) else _debris_mat)
			elif nm.begins_with("Under_"):
				var k2 := int(nm.substr(6))
				mi.set_surface_override_material(s, recess_material() if _gone_id(k2) else hidden_material())


func _gone_id(id: int) -> bool:
	return (part_mask >> id) & 1 == 1
