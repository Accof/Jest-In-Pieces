class_name Rattlejack
extends Clown
## The Rattlejack: a German machine gunner (since 1 Dec 2026; he was British) in
## a Stahlhelm and a long greatcoat, a painted clown grin, with a Lewis gun.
## An ordinary infantry enemy (no tougher than a WitzSoldat) that fires in bursts.
##
## What sets him apart is how he dies. Most bodies go straight to ragdoll;
## the Rattlejack is killed at once (the kill counts, the AI stops) but his
## body plays out a short, procedural death first, then hands over to the
## ragdoll part-way through the fall, pose for pose and with every bone's
## speed, so physics finishes it:
##
##   headshot  - head snaps back (the helmet may fly), settles and hangs;
##               then he stands there with nothing driving him, the whole
##               body swaying and correcting (hips, knees, ankles, a small
##               step now and then), each correction weaker, until the
##               knees go and he falls the way he was leaning.
##   stagger   - a body shot drives him back two or three unsteady steps
##               (never through a wall), knees buckling, then down.
##   rattle    - (the Death Rattle) the dying grip clamps the trigger: the
##               Lewis gun keeps firing while he jerks and falls, the hands
##               still on it through the ragdoll, rounds going wherever the
##               muzzle points, into anything, other clowns included.
##
## The balance is a little inverted pendulum: the hips' offset from the
## middle of the feet, pulled away by gravity, pushed back by a controller
## whose strength drains as he dies, nudged by small random shoves. The
## pose (pelvis shift and drop, hip tilt, spine counter-bend, head on a
## spring) all follows from it, and two-bone IK keeps the feet planted.

@export_group("Stats")
## Multiplies max_health (set by the game before he enters the tree).
@export var health_mult := 1.0

var _pan: Node3D
var _pan_home := Vector3.ZERO
var _reload_len := 3.5


func _init() -> void:
	body = "rattlejack"
	staged_death_chance = 0.0          # (his own _die picks his deaths)


func _ready() -> void:
	max_health *= health_mult
	super._ready()
	# the bones the base pose leaves alone, at rest (the Zornhauptmann puts his
	# shoulders back from these every frame)
	for b: String in ["Head", "LeftShoulder", "RightShoulder", "Hips"]:
		var bi := skeleton.find_bone(b)
		if bi >= 0:
			_rest[bi] = skeleton.get_bone_pose_rotation(bi)


## Give a fresh brain the machine gunner's settings.
func setup_brain(b: ClownBrain) -> void:
	b.gunner()


# --- the Lewis gun -----------------------------------------------------------------------
## The rifle's carry, aim and recoil, with a Lewis gun in place of the rifle:
## a fat finned barrel shroud, a flat pan magazine on top, a wooden butt and
## pistol grip. No bolt to work between rounds.
func give_rifle() -> void:
	super.give_rifle()
	bolt_seconds = 0.0
	hip_fire = true
	hold_grip = Vector3(0.0, -0.075, 0.31)      # the pistol grip
	hold_fore = Vector2(0.6, 0.6)               # the left hand under the shroud
	hold_fore_y = -0.03
	for ch in _rifle.get_children():
		ch.free()
	_bolt = null
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.22, 0.12, 0.06)
	wood.roughness = 0.65
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.07, 0.07, 0.075)
	steel.metallic = 0.8
	steel.roughness = 0.4
	var dull := StandardMaterial3D.new()
	dull.albedo_color = Color(0.12, 0.12, 0.11)
	dull.metallic = 0.6
	dull.roughness = 0.55
	# butt at the origin, barrel along +Z (as the rifle)
	_rifle_part(_rifle, Vector3(0.045, 0.11, 0.26), Vector3(0, -0.035, 0.12), wood)       # butt
	_rifle_part(_rifle, Vector3(0.05, 0.05, 0.1), Vector3(0, 0.0, 0.27), wood)           # wrist
	_rifle_part(_rifle, Vector3(0.035, 0.09, 0.045), Vector3(0, -0.07, 0.31), wood)      # pistol grip
	_rifle_part(_rifle, Vector3(0.065, 0.075, 0.2), Vector3(0, 0.02, 0.42), steel)       # receiver
	_cyl(_rifle, 0.045, 0.5, Vector3(0, 0.025, 0.77), Vector3.BACK, dull)                # the finned shroud
	for k in 7:
		_cyl(_rifle, 0.05, 0.012, Vector3(0, 0.025, 0.56 + k * 0.06), Vector3.BACK, dull)    # fins
	_cyl(_rifle, 0.018, 0.09, Vector3(0, 0.025, 1.06), Vector3.BACK, steel)              # muzzle
	_rifle_part(_rifle, Vector3(0.012, 0.03, 0.03), Vector3(0.0, 0.07, 0.98), steel)    # foresight
	_pan = Node3D.new()
	_pan.position = Vector3(0, 0.085, 0.44)
	_rifle.add_child(_pan)
	_cyl(_pan, 0.125, 0.035, Vector3.ZERO, Vector3.UP, dull)                            # the pan
	_cyl(_pan, 0.035, 0.05, Vector3(0, 0.01, 0), Vector3.UP, steel)                     # its hub
	_pan_home = _pan.position
	_muzzle = Node3D.new()
	_muzzle.position = Vector3(0, 0.025, 1.11)
	_rifle.add_child(_muzzle)


func _cyl(parent: Node3D, radius: float, length: float, pos: Vector3, axis: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = length
	cm.radial_segments = 14
	cm.material = mat
	mi.mesh = cm
	mi.position = pos
	if axis != Vector3.UP:
		mi.basis = Basis(Quaternion(Vector3.UP, axis.normalized()))
	mi.layers = 2
	parent.add_child(mi)


## A round: the flash, the report, the kick, a case out every other round.
## (The brain's _fire does the aiming and the damage.)
func fired() -> void:
	_shot_t = 0.0
	var at := muzzle_position()
	var dir := _muzzle.global_basis.z if _muzzle and is_instance_valid(_muzzle) else global_basis.z
	MuzzleFlash.burst(get_parent(), at, dir, 0.85)
	play_sfx("shot_%d" % (randi() % 3), at, 1.0, randf_range(1.15, 1.3))
	_rattle_n += 1
	if _rattle_n % 2 == 0 and _rifle and is_instance_valid(_rifle) and skeleton:
		_eject_case(skeleton.global_transform.affine_inverse() * _rifle.global_transform)


## The pan comes off and a fresh one goes on (the brain set reload_t).
func start_reload() -> void:
	_reload_len = maxf(reload_t, 0.1)
	play_sfx("bolt_open", muzzle_position(), -6.0, 0.8)
	get_tree().create_timer(_reload_len * 0.75).timeout.connect(func() -> void:
		if is_instance_valid(self) and not dead:
			play_sfx("bolt_close", muzzle_position(), -4.0, 0.85))


# --- every frame ---------------------------------------------------------------------
func _process(delta: float) -> void:
	if executing:
		return
	if bleeding_out:
		_throat_process(delta)
		return
	if dying != "":
		_shot_t += delta
		_dying_process(minf(delta, 1.0 / 30.0))
		return
	if _rattle_left > 0.0:
		_shot_t += delta
		_rattle_update(delta)
		return
	if dead:
		set_process(false)
		return
	if reload_t > 0.0:
		reload_t = maxf(reload_t - delta, 0.0)
		aim_amount = minf(aim_amount, 0.35)
	super._process(delta)
	if pinned:
		return                          # the shared pose has him heaving at the bolt
	if reload_t > 0.0 and _pan and has_rifle and not dead and main_arm() != "":
		_reload_pose()
	elif _pan:
		_pan.position = _pan_home
		_pan.visible = true


## Changing the pan: off with the left hand, a fresh one on.
func _reload_pose() -> void:
	var u := 1.0 - reload_t / _reload_len
	var off := smoothstep(0.05, 0.3, u) * (1.0 - smoothstep(0.65, 0.85, u))
	_pan.position = _pan_home + Vector3(0.12, 0.25, -0.05) * off
	_pan.visible = not (u > 0.38 and u < 0.55)          # the empty dropped, the full one not yet up
	var to_skel := skeleton.global_transform.affine_inverse()
	var at := to_skel * _pan.global_position
	var ls := skeleton.get_bone_global_pose(skeleton.find_bone("LeftUpperArm")).origin
	reach("Left", at + Vector3(0, 0.03, 0), ls + Vector3(0.3, -0.5, 0.1))


# --- dying ---------------------------------------------------------------------------
func _die(info: Dictionary, zone: StringName) -> void:
	if _throat_ok(info, zone):
		death_kind = "throat"
		handed_over = true
		handover_at = 0.0
		_begin_throat(info, zone)
		return
	# (1 Dec) the belly, the back, a shotgun in the chest: sometimes bled out instead
	var bk := _bleed_kind(info, zone)
	if bk != &"":
		death_kind = "bleed"
		handed_over = true
		handover_at = 0.0
		_begin_throat(info, zone, bk)
		return
	# (1 Dec) a shotgun in the face: the slump (scripted into the squat, then over)
	if _face_slump_ok(info, zone) and force_death == "":
		_slump_shot = int(info.get("shot_id", -2))
		face_slumped = true
		dead = true
		_record_death(info, zone)
		_begin("slump", info, zone)
		return
	var staged: bool = enable_hybrid_deaths and not (info.get("blast", false) or info.get("stake", false) or info.has("profile") \
		or pinned or not pins.is_empty() or info.get("pinned", false) \
		or crawling or downed or last_stand or ragdoll.active or _halved or info.get("heavy", false) \
		or (info.get("can_dismember", false) and float(info.damage) >= dismember_damage) or broken_leg != "")
	var kind := ""
	if staged:
		var can_rattle := has_rifle and _rifle != null and is_instance_valid(_rifle) and main_arm() != "" and reload_t <= 0.0
		if can_rattle and randf() < death_rattle_chance:
			kind = "rattle"
		elif zone == &"Neck":
			kind = "headshot" if enable_delayed_headshot_death else ""
		elif zone in [&"Chest", &"Spine", &"Hips", &"UpperArm", &"LowerArm", &"Hand"]:
			kind = "stagger" if enable_stagger_death else ""
	if force_death != "":
		kind = "" if force_death == "ragdoll" else force_death
		staged = kind != ""
	if not staged or kind == "":
		death_kind = "ragdoll"
		handed_over = true
		handover_at = 0.0
		super._die(info, zone)
		return
	dead = true
	_record_death(info, zone)
	_begin(kind, info, zone)


# --- the Death Rattle --------------------------------------------------------------------
func _rattle_update(d: float) -> void:
	_rattle_fire(d)
	if _rattle_left <= 0.0:
		_end_rattle()


func _rattle_fire(d: float) -> void:
	if _rattle_left <= 0.0:
		return
	_rattle_left -= d
	_rattle_acc += d
	var gap := 1.0 / 9.0
	while _rattle_acc >= gap and _rattle_left > 0.0:
		_rattle_acc -= gap
		_rattle_shot()
	if _rattle_left <= 0.0 and dying == "":
		_end_rattle()


## One round out of the muzzle, wherever it points: a real ray, the same
## damage as any other round, into whatever it meets.
func _rattle_shot() -> void:
	if _muzzle == null or not is_instance_valid(_muzzle):
		_rattle_left = 0.0
		return
	var from := _muzzle.global_position
	var dir := _muzzle.global_basis.z.normalized()
	var spread := deg_to_rad(1.6)
	dir = (dir + _muzzle.global_basis.x * randfn(0.0, spread) + _muzzle.global_basis.y * randfn(0.0, spread)).normalized()
	fired()
	rattle_rounds += 1
	_jerk = 1.0
	if not handed_over:
		_cv += Vector3(randf_range(-0.06, 0.06), 0, randf_range(-0.09, 0.0))          # each round shoves him
	else:
		var hand: PhysicalBone3D = ragdoll.bones.get(StringName((main_arm() if main_arm() != "" else "Right") + "Hand"))
		if hand and is_instance_valid(hand):
			hand.apply_central_impulse(-dir * 0.9 + Vector3(randf_range(-0.3, 0.3), randf_range(0.0, 0.4), randf_range(-0.3, 0.3)))
	var mask := 1 | (1 << 2)
	if death_rattle_player_damage:
		mask |= 1 << 1
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 60.0, mask)
	q.exclude = _own_rids()
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var end := from + dir * 40.0
	if not hit.is_empty():
		end = hit.position
		var c: Object = hit.collider
		if c is PhysicalBone3D and c.has_meta(&"clown"):
			var other := c.get_meta(&"clown") as Clown
			if other != self and death_rattle_friendly_fire:
				rattle_hits += 1
				other.hit({collider = c, position = hit.position, direction = dir, damage = death_rattle_damage,
					impulse = 7.0, shot_id = randi(), weapon = "Lewis Gun", dist = from.distance_to(hit.position), friendly = true})
		elif c and c.has_method("take_damage") and death_rattle_player_damage:
			c.take_damage(death_rattle_damage * 0.5, dir)
		elif c and c.has_method("shot"):
			c.shot(hit.position, dir, death_rattle_damage)
		else:
			# (M5) the world: what it is made of answers
			Impacts.bullet(hit, dir, {name = "Lewis Gun", damage = death_rattle_damage}, 1.2)
	_tracer(from, end)


func _tracer(from: Vector3, to: Vector3) -> void:
	var im := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.85, 0.5)
	im.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	im.surface_add_vertex(from)
	im.surface_add_vertex(to)
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(mi)
	get_tree().create_timer(0.05).timeout.connect(mi.queue_free)


## The finger slips off the trigger: the gun falls out of his hand.
func _end_rattle() -> void:
	_rattle_left = 0.0
	if _rifle and is_instance_valid(_rifle):
		_drop_rifle()
	_gun_hand = null
	set_process(false)


## The Carnival Curse takes him: no Death Rattle, no staged death, the gun
## out of his hands (it never fires again).
func _curse_prepare() -> void:
	dying = ""
	_rattle_left = 0.0
	_collapsing = false
	if _gun_hand:
		_gun_hand = null
