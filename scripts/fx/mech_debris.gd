class_name MechDebris
extends RigidBody3D
## A piece shot off a machine (the Eisenkasper's helmet, a plate, a pipe):
## heavy, it falls and tumbles, clangs where it hits, and stays on the field.
## Once it has come to rest it is frozen (no more physics, still seen). There
## are only so many moving at once and so many kept: the oldest go first.
## Collides with the world only (layer 4, as the gore bits): the player and the
## living walk through it, so it never blocks a trench or traps anyone.

const MAX_KEPT := 90                 ## pieces kept on the field at once (the oldest freed)
const MAX_MOVING := 24               ## pieces simulated at once (the oldest frozen where it is)
const SETTLE_SPEED := 0.12           ## m/s and rad/s: at rest below this...
const SETTLE_TIME := 0.5             ## ...for this long
const MAX_AGE := 12.0                ## frozen by now whatever

static var _kept: Array = []
static var _moving: Array = []

var clatter_sound := "clatter"       ## a MechFx sound (art/klapper/sfx), or a stream below
var clatter_stream: AudioStream
var clangs_left := 3
var _still := 0.0
var _age := 0.0
var _last_clang := -1.0


## A piece of `mesh` (its origin at its middle) with `material`, `size` its box.
static func make(mesh: Mesh, material: Material, size: Vector3, body_mass: float) -> MechDebris:
	var g := MechDebris.new()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if material:
		mi.material_override = material
	mi.layers = 2
	g.add_child(mi)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(maxf(size.x, 0.035), maxf(size.y, 0.035), maxf(size.z, 0.035)) * 0.9
	cs.shape = box
	g.add_child(cs)
	g.mass = body_mass
	g.collision_layer = 1 << 3
	g.collision_mask = 1
	g.angular_damp = 0.8
	g.linear_damp = 0.05
	g.continuous_cd = true
	var pm := PhysicsMaterial.new()
	pm.friction = 0.9
	pm.bounce = 0.12
	g.physics_material_override = pm
	g.contact_monitor = true
	g.max_contacts_reported = 2
	g.body_entered.connect(g._on_hit)
	_kept = _kept.filter(func(x: Variant) -> bool: return is_instance_valid(x))
	while _kept.size() >= MAX_KEPT:
		var old: MechDebris = _kept.pop_front()
		old.queue_free()
	_kept.append(g)
	_moving = _moving.filter(func(x: Variant) -> bool: return is_instance_valid(x) and not (x as MechDebris).freeze)
	while _moving.size() >= MAX_MOVING:
		var old: MechDebris = _moving.pop_front()
		old.settle()
	_moving.append(g)
	return g


static func live_count() -> int:
	_kept = _kept.filter(func(x: Variant) -> bool: return is_instance_valid(x))
	return _kept.size()


static func moving_count() -> int:
	_moving = _moving.filter(func(x: Variant) -> bool: return is_instance_valid(x) and not (x as MechDebris).freeze)
	return _moving.size()


func _physics_process(delta: float) -> void:
	_age += delta
	if linear_velocity.length() < SETTLE_SPEED and angular_velocity.length() < SETTLE_SPEED * 3.0:
		_still += delta
	else:
		_still = 0.0
	if (_still > SETTLE_TIME and _age > 0.4) or _age > MAX_AGE:
		settle()


## At rest: no more physics, a static piece of the field.
func settle() -> void:
	if freeze:
		return
	contact_monitor = false
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	set_physics_process(false)
	_moving.erase(self)


func _on_hit(_body: Node) -> void:
	var sp := linear_velocity.length()
	if clangs_left <= 0 or sp < 0.9 or _age - _last_clang < 0.18:
		return
	clangs_left -= 1
	_last_clang = _age
	var vol := clampf(-16.0 + sp * 3.0, -16.0, 0.0) + clampf((mass - 2.0) * 1.2, -4.0, 4.0)
	var pitch := clampf(1.25 - mass * 0.06, 0.6, 1.2) * randf_range(0.92, 1.08)
	if clatter_stream:
		var p := AudioStreamPlayer3D.new()
		p.stream = clatter_stream
		p.unit_size = 3.0
		p.max_distance = 40.0
		p.volume_db = vol
		p.pitch_scale = pitch
		get_parent().add_child(p)
		p.global_position = global_position
		p.finished.connect(p.queue_free)
		p.play()
	else:
		MechFx.sound(self, clatter_sound, global_position, vol, pitch)
	if sp > 3.0:
		MechFx.sparks(self, global_position, Vector3.UP, 0.35)
