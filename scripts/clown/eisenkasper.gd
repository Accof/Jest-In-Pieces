class_name Eisenkasper
extends Clown
## Der Eisenkasper, the Iron Jester (1 Dec 2026): a war automaton bolted together
## out of salvage - rusted plate, pipes, gears, a boiler on his back, a respirator
## face under a Stahlhelm with two red eyes, and a drum-fed machine gun built onto
## each forearm. Slow, heavy, relentless: he walks at you and fires both guns.
##
## Built on everything the other enemies use (no framework of its own):
## - Body: Andrew's Tripo model, rigged rigidly to the shared skeleton and cut into
##   the 15 gore segments by tools/build_eisenkasper.py (art/eisenkasper/).
## - Gore: ClownGore with `mechanical` set (oil, gears, sparks), the ragdoll
##   (heavier), MechFx (sparks, arcs, smoke), Blood's oil puddles.
## - AI: ClownBrain as a machine gunner (bursts, a reload), `relentless`: no cover,
##   no side-steps, no backing off; he walks at his target firing until he is close.
##   The brain's own senses: no more awareness than a soldier, fog and all.
##
## What is his own is how he moves (none of the soldiers' walk, none of the
## Klappersoldat's clockwork stutter):
## - The walk: each foot planted in the world and stepped, one at a time, at a slow
##   steady cadence set by how fast he is really going (no sliding feet). Heel first,
##   then the sole slapped flat; the pelvis rides over onto the standing leg (a
##   pronounced weight shift) with almost no bob; a small settling dip as each foot
##   lands. The torso rigid, the arms all but still, the head level and forward.
## - Starting: a weight shift onto one leg before the first step. Stopping: the
##   feet brought square and a settle, loose plates rattling on a moment after.
## - The waist is a bearing: the upper body swivels on the hips (at a limited rate,
##   with a grind) to face what he wants; past `hips_follow` the feet step round
##   under him, a step at a time, until the hips catch up.
## - The guns: raised slowly to the target (shoulders and elbows), both fired
##   together, recoil in the forearms, vibration through the frame and the plates;
##   lowered with weight, settling.
## - Hit: mechanical jolts and servo stutters, sparks, oil; never pain.
## - Death: the shutdown - eyes flicker, power fails, guns drop, the head lolls in
##   jerks, a knee gives, then he goes over heavily onto the ragdoll; a heavy metal
##   impact, oil, smoke, residual sparking and twitching, the eyes going out.

@export_group("Stats")
## Multiplies the health the game gives an ordinary enemy on this floor.
@export var health_mult := 5.0
## Walking pace (m/s). He never runs.
@export var walk_speed := 0.72
## Ragdoll mass multiplier (he is heavy).
@export var mass_mult := 2.2

@export_group("Guns")
## Damage to the player of a pair of rounds that lands (both guns fire together).
@export var gun_damage := 7.0
## Pairs of rounds a second while a burst lasts.
@export var fire_rate := 7.0
@export var burst_seconds := Vector2(1.2, 2.4)
@export var burst_pause := Vector2(1.6, 2.8)
## Pairs in the drums before the reload.
@export var drum_rounds := 60
@export var reload_seconds := 3.2
@export var gun_range := 26.0
## He stops walking at you this far off and stands firing.
@export var keep_distance := 7.0
## Seconds to bring the guns up, and to let them down again.
@export var raise_time := 0.55
@export var lower_time := 0.95

@export_group("Gait")
## Metres the body covers each step.
@export var step_length := 0.6
## Each foot this far out from the middle (m).
@export var stance_width := 0.17
## How high a foot comes up as it swings through (m).
@export var foot_lift := 0.07
## How far the pelvis rides over the standing foot (m).
@export var weight_shift := 0.055
## Seconds of weight shift before the first step.
@export var start_delay := 0.4
## How far the body drops into each footfall (m).
@export var settle_dip := 0.02
## Degrees a second the waist bearing turns at most.
@export var bearing_rate := 70.0
## Degrees the upper body may be turned off the hips.
@export var max_twist := 75.0
## Past this twist (degrees) the feet step round to bring the hips after it.
@export var hips_follow := 30.0

@export_group("Damage")
## A single hit this strong stalls him for a moment (the gait stutters, the guns dip).
@export var stutter_damage := 45.0
## Below this share of his health he sparks now and then on his own.
@export var sparking_below := 0.45

@export_group("Death")
## Seconds of the shutdown before he goes over (a knee gives part-way).
@export var shutdown_seconds := Vector2(1.5, 2.1)
@export var residual := Vector2(3.0, 5.0)
@export var smoke_seconds := 45.0
@export var puddle_radius := Vector2(0.55, 0.85)

@export_group("Eyes and sound")
## How bright the red eyes glow (emission), and the little light they throw.
@export var eye_glow := 2.2
@export var eye_light_energy := 0.25
@export var eye_halo_size := 0.11
## Footsteps carry this far (m): heard in the fog before he is seen.
@export var step_reach := 55.0
@export var step_db := 3.0
## The motor's hum: quiet, close only.
@export var hum_db := -16.0
@export var hum_reach := 16.0

# --- tests / the test scene -------------------------------------------------------
var test_speed := 0.0               ## without a brain: how fast it wants to walk (m/s)
var test_dir := Vector3.ZERO        ## without a brain: which way (world, flat)
var test_face := INF                ## without a brain: the yaw it wants the upper body at
var test_aim := Vector3.INF         ## without a brain: a point to raise the guns at (INF: lowered)
var footfalls := 0                  ## every foot set down
var planted_slip := 0.0                ## the most a planted foot moved, m (should stay ~0)
var steps_turning := 0              ## steps taken to bring the hips round
var max_twist_seen := 0.0           ## degrees
var shots := 0
var puddled := false
var shutdowns := 0
var state_name := "idle"            ## idle / shift / walk / stop (the gait's state)

var brain: ClownBrain
var _left_muzzle: Node3D
var _right_muzzle: Node3D
var _gun_axis := {}                 # side -> gun direction in the forearm's rest frame (skeleton space at rest)
var _lower_rest := {}               # side -> LowerArm rest global basis
var _muzzle_rest := {}              # side -> muzzle, skeleton rest space
var _shoulder_base := {}            # Left/RightShoulder, Head: base rotations
var _eyes: Array[MeshInstance3D] = []
var _eye_mat: StandardMaterial3D
var _halo_mat: StandardMaterial3D
var _eye_light: OmniLight3D
var _eye_level := 1.0
var _flicker_t := 0.0
var _dress_parts := {}              # segment -> holders (they go with the part if it is shot off)

# gait
enum Gait { IDLE, SHIFT, WALK, STOP }
var _gait := Gait.IDLE
var _gait_t := 0.0
var _ek_feet := {}                     # side -> {pos: Vector3 (ankle, world), yaw: float, land_t: float}
var _ek_step := {}                     # {side, from, to, from_yaw, to_yaw, hips_from, hips_to, t, dur}
var _last_side := "Right"
var _hips_yaw := 0.0
var _yaw := 0.0                     # the upper body's yaw (the root), as the bearing allows
var _yaw_vel := 0.0
var _shift := 0.0                   # pelvis across, along the hips' right (m)
var _shift_v := 0.0
var _dip := 0.0
var _dip_v := 0.0
var _scale := 0.0                   # the brain's speed scale (the weight shift, the ramp, a stall)
var _stall := 0.0
var _v := Vector3.ZERO              # the body's real speed, smoothed
var _ankle_h := 0.195
var _foot_rest := {}                # side -> Foot rest global basis (skeleton)
var _rattle := 0.0                  # loose plates still shaking (0..1)
var _was_moving := false
var _squaring := false
var _bearing_snd_t := 0.0
# arms
var _raise := 0.0
var _raise_v := 0.0
var _kick := 0.0
var _kick_v := 0.0
var _fire_t := 99.0
var _reload_left := 0.0
var _reload_snd := []
var _look := Vector2.ZERO           # head yaw / pitch (radians)
var _jolt := 0.0
var _jolt_seed := 0.0
# damage
var _wounds: Array = []             # {bone, local}
var _spark_next := 3.0
var _servo_t := 0.0
# death
var _sd_t := -1.0
var _sd_len := 1.8
var _sd_info := {}
var _sd_zone := &""
var _knee := "Left"
var _fall_dir := Vector3.ZERO
var _dead_t := -1.0
var _dead_for := 4.0
var _residual_next := 0.0
var _fatal_at := Vector3.ZERO
var _fatal_dir := Vector3.FORWARD
var _last_chest_speed := 0.0
var _landed := false
# sound
var _ek_sfx: Array[AudioStreamPlayer3D] = []
var _ek_sfx_next := 0
var _steps_player: AudioStreamPlayer3D
var _hum: AudioStreamPlayer3D
static var _streams := {}

const SFX := "res://art/eisenkasper/sfx/%s.wav"


func _init() -> void:
	body = "eisenkasper"
	mechanical = true
	drive_phase = false
	flinch_strength = 0.0
	head_open_kills = false
	curse_immune = true
	staged_death_chance = 0.0
	# a machine's legs and arms do not break and hang: they come off or they work
	leg_break_chance = 0.0
	leg_break_total = 1e9
	knee_damage = 1e9
	arm_break_chance = 0.0
	arm_break_total = 1e9


func _ready() -> void:
	max_health *= health_mult
	super._ready()
	always_pose = true
	has_gun = true
	for pb: PhysicalBone3D in ragdoll.bones.values():
		pb.mass *= mass_mult
	ragdoll.arm_fling = 0.0
	ragdoll.twitch_chance = 0.0
	ragdoll.variation = 0.04
	for b: String in ["LeftShoulder", "RightShoulder", "Head", "Neck"]:
		var bi := skeleton.find_bone(b)
		_shoulder_base[bi] = skeleton.get_bone_pose_rotation(bi)
	_ankle_h = skeleton.get_bone_global_rest(skeleton.find_bone("LeftFoot")).origin.y
	for side: String in ["Left", "Right"]:
		_foot_rest[side] = skeleton.get_bone_global_rest(skeleton.find_bone(side + "Foot")).basis
		var la := skeleton.get_bone_global_rest(skeleton.find_bone(side + "LowerArm"))
		_lower_rest[side] = la.basis
		var hand := skeleton.get_bone_global_rest(skeleton.find_bone(side + "Hand")).origin
		var m: Array = spec.muzzles[side]
		var mz := Vector3(m[0], m[1], m[2])
		_muzzle_rest[side] = mz
		_gun_axis[side] = (mz - hand).normalized()
	_dress()
	_make_sound()
	gore.part_severed.connect(_on_part_severed)
	ragdoll.settled.connect(_on_corpse_settled)
	ragdoll.landed.connect(_on_landed)
	_yaw = rotation.y
	_hips_yaw = rotation.y
	_plant_now()
	set_process(true)


## The skeleton's own idle pose is the model's: the arms hang where the guns rest.
func _idle_pose() -> void:
	pass


## Give a fresh brain the Eisenkasper's settings. Call after the game has set it
## up as for an ordinary soldier, before adding it to the clown.
func setup_brain(b: ClownBrain) -> void:
	b.gunner()
	b.relentless = true
	b.move_speed = walk_speed
	b.run_speed = walk_speed
	b.can_run = false
	b.use_cover = false
	b.weave_rate = 0.0
	b.gun_damage = gun_damage
	b.fire_rate = fire_rate
	b.burst_seconds = burst_seconds
	b.burst_pause = burst_pause
	b.pan_rounds = drum_rounds
	b.rounds = drum_rounds
	b.reload_seconds = reload_seconds
	b.gun_range = gun_range
	b.keep_distance = keep_distance
	b.aim_time = raise_time + 0.35          # the guns come up before the first pair
	b.sight_range = 22.0


# --- dressing: the eyes, the muzzles -------------------------------------------------------
func _holder(bone: String, segment: StringName) -> Node3D:
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	skeleton.add_child(att)
	var h := Node3D.new()
	att.add_child(h)
	h.transform = skeleton.get_bone_global_rest(skeleton.find_bone(bone)).affine_inverse()
	if not _dress_parts.has(segment):
		_dress_parts[segment] = []
	_dress_parts[segment].append(h)
	return h


func _dress() -> void:
	# The eyes: two dim red lamps behind the respirator's lenses, a soft halo
	# round each that carries in the dark, and a little light on the face.
	var head := _holder("Head", &"Head")
	_eye_mat = StandardMaterial3D.new()
	_eye_mat.albedo_color = Color(1.0, 0.12, 0.05)
	_eye_mat.emission_enabled = true
	_eye_mat.emission = Color(1.0, 0.1, 0.03)
	_eye_mat.emission_energy_multiplier = eye_glow
	_halo_mat = Klappersoldat._make_halo_mat()
	for e: Array in spec.get("eyes", []):
		var p := Vector3(e[0], e[1], e[2])
		var eye := Clockwork.part(head, Clockwork.ball(), _eye_mat, p + Vector3(0, 0, -0.004), Vector3.ONE * 0.018)
		_eyes.append(eye)
		var halo := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * eye_halo_size
		q.material = _halo_mat
		halo.mesh = q
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo.layers = 2
		halo.position = p + Vector3(0, 0, 0.04)
		head.add_child(halo)
	_eye_light = OmniLight3D.new()
	_eye_light.light_color = Color(1.0, 0.15, 0.06)
	_eye_light.omni_range = 0.9
	_eye_light.light_energy = eye_light_energy
	_eye_light.shadow_enabled = false
	var eyes: Array = spec.get("eyes", [[0, 1.85, 0.18]])
	_eye_light.position = Vector3(0, float(eyes[0][1]), float(eyes[0][2]) + 0.15)
	head.add_child(_eye_light)
	# the muzzles: at each gun's end, +Z along the barrel
	for side: String in ["Left", "Right"]:
		var h := _holder(side + "Hand", StringName(side + "Hand"))
		var mz := Node3D.new()
		mz.name = side + "Muzzle"
		h.add_child(mz)
		var ax: Vector3 = _gun_axis[side]
		var up := Vector3.UP if absf(ax.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
		var x := up.cross(ax).normalized()
		mz.transform = Transform3D(Basis(x, ax.cross(x), ax), _muzzle_rest[side])
		if side == "Left":
			_left_muzzle = mz
		else:
			_right_muzzle = mz


func _on_part_severed(segment: StringName, gib: Node3D) -> void:
	for h: Variant in _dress_parts.get(segment, []):
		if is_instance_valid(h) and is_instance_valid(gib):
			(h as Node3D).reparent(gib, true)
	_dress_parts.erase(segment)
	if segment == &"Head":
		_eye_level = 0.0
		_eyes_update(0.0)


func _flicker(seconds: float) -> void:
	_flicker_t = maxf(_flicker_t, seconds)


func _eyes_update(d: float) -> void:
	var lit := _eye_level
	if _flicker_t > 0.0:
		_flicker_t -= d
		lit *= 0.1 if fmod(Time.get_ticks_msec() / 55.0, 2.0) < 1.0 and randf() < 0.75 else 1.0
	if _eye_mat:
		_eye_mat.emission_energy_multiplier = eye_glow * lit
		_eye_mat.albedo_color = Color(1.0, 0.12, 0.05).lerp(Color(0.12, 0.05, 0.04), 1.0 - lit)
	if _halo_mat:
		_halo_mat.albedo_color = Color(1.0, 0.12, 0.04, 1.0) * Color(1.4 * lit, 1.4 * lit, 1.4 * lit, 0.8 * lit)
	if _eye_light and is_instance_valid(_eye_light):
		_eye_light.light_energy = eye_light_energy * lit


# --- sound --------------------------------------------------------------------------------
static func _stream(name_: String) -> AudioStream:
	if not _streams.has(name_):
		var path := SFX % name_
		_streams[name_] = load(path) if ResourceLoader.exists(path) else null
	return _streams[name_]


func _make_sound() -> void:
	for i in 3:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 3.0
		p.max_distance = 35.0
		p.bus = &"Master"
		add_child(p)
		_ek_sfx.append(p)
	_steps_player = AudioStreamPlayer3D.new()
	_steps_player.unit_size = 6.0
	_steps_player.max_distance = step_reach
	add_child(_steps_player)
	_hum = AudioStreamPlayer3D.new()
	_hum.unit_size = 1.2
	_hum.max_distance = hum_reach
	_hum.volume_db = hum_db
	_hum.stream = _stream("hum")              # imported to loop
	add_child(_hum)


func _play(name_: String, at: Vector3, db := 0.0, pitch := 1.0) -> void:
	var s := _stream(name_)
	if s == null or not is_inside_tree():
		return
	var p := _ek_sfx[_ek_sfx_next]
	_ek_sfx_next = (_ek_sfx_next + 1) % _ek_sfx.size()
	p.stream = s
	p.global_position = at
	p.volume_db = db
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.play()


func _hum_update() -> void:
	if _hum == null or _hum.stream == null:
		return
	var cam := get_viewport().get_camera_3d()
	var near := cam != null and cam.global_position.distance_to(global_position) < hum_reach
	var want := near and not dead
	if want and not _hum.playing:
		_hum.play(randf() * 1.5)
	elif not want and _hum.playing:
		_hum.stop()
	if _hum.playing:
		_hum.pitch_scale = lerpf(0.92, 1.08, clampf(_v.length() / walk_speed, 0.0, 1.0)) * (1.0 + 0.04 * _raise)
		_hum.global_position = _chest_pos()


# --- every frame ---------------------------------------------------------------------------
func _process(delta: float) -> void:
	if executing:
		return
	if dead:
		var dd := minf(delta, 1.0 / 30.0)
		if _sd_t >= 0.0:
			_shutdown_process(dd)
		_dead_process(dd)
		_hum_update()
		return
	if brain == null:
		brain = get_node_or_null("Brain") as ClownBrain
	# far off and out of sight, he is posed every third frame (held between)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam and pose_lod:
		var d2 := cam.global_position.distance_squared_to(global_position)
		if d2 > 1600.0 and not cam.is_position_in_frustum(global_position + Vector3.UP):
			if (Engine.get_process_frames() + _lod_slot) % 3 != 0:
				return
	var d := minf(delta, 1.0 / 30.0)
	_reload_left = maxf(_reload_left - d, 0.0)
	reload_t = _reload_left
	_reload_sounds()
	_gate(d)
	_bearing(d)
	for bi: int in _base_rot:
		skeleton.set_bone_pose_rotation(bi, _base_rot[bi])
	for bi: int in _shoulder_base:
		skeleton.set_bone_pose_rotation(bi, _shoulder_base[bi])
	_legs_update(d)
	_torso(d)
	_arms(d)
	_head(d)
	_secondary(d)
	_eyes_update(d)
	_hum_update()
	_damaged_sparks(d)


## How fast he means to go now (m/s) and which way (world, flat).
func _intent() -> Array:
	if brain:
		return [brain.intended_speed, brain.intended_dir]
	return [test_speed, test_dir.normalized() if test_dir.length() > 0.01 else Vector3.ZERO]


## Starting and stopping: the brain's speed scale. Standing, a wish to move first
## shifts the weight onto one leg (no movement), then the pace builds over half
## a second; a heavy hit stalls him a moment.
func _gate(d: float) -> void:
	var it: Array = _intent()
	var want: float = it[0]
	_gait_t += d
	_stall = maxf(_stall - d, 0.0)
	match _gait:
		Gait.IDLE:
			_scale = 0.0
			if want > 0.08:
				_gait = Gait.SHIFT
				_gait_t = 0.0
				MechFx.sound(self, "grind", _chest_pos(), -14.0, 0.6)
		Gait.SHIFT:
			_scale = 0.0
			if want <= 0.05:
				_gait = Gait.IDLE
			elif _gait_t >= start_delay:
				_gait = Gait.WALK
				_gait_t = 0.0
		Gait.WALK:
			_scale = minf(_gait_t / 0.6, 1.0)
			# a beat or a stroll the brain walks slowly: he keeps his own march
			if want > 0.05 and want < walk_speed:
				_scale *= minf(walk_speed / want, 3.0)
			if want <= 0.05:
				_gait = Gait.STOP
				_gait_t = 0.0
		Gait.STOP:
			_scale = 0.0
			if want > 0.08 and _gait_t > 0.3:
				_gait = Gait.SHIFT
				_gait_t = start_delay * 0.5
			elif _ek_step.is_empty() and _gait_t > 0.25:
				_gait = Gait.IDLE
				_rattle = 1.0
				_dip_v -= settle_dip * 9.0
				_play("settle", _chest_pos(), -6.0)
	if _stall > 0.0:
		_scale = 0.0
	state_name = ["idle", "shift", "walk", "stop"][_gait]
	if brain:
		brain.speed_scale = _scale
	elif _scale > 0.0 and test_speed > 0.0 and test_dir.length() > 0.01:
		# no brain (the test scene): move the body ourselves, as a brain would
		var step := test_dir.normalized() * test_speed * _scale * d
		global_position += step
		velocity = step / maxf(d, 0.001)
	elif not brain:
		velocity = Vector3.ZERO
	var flat := Vector3(velocity.x, 0, velocity.z)
	_v = _v.lerp(flat, clampf(d * 10.0, 0.0, 1.0))


## The waist bearing: the upper body (the root) turns toward what the brain
## (or the test) wants at no more than bearing_rate, building up and easing off,
## and never more than max_twist off the hips.
func _bearing(d: float) -> void:
	var goal := rotation.y          # the brain's last word (it turned the root itself)
	if brain == null:
		goal = test_face if test_face != INF else _yaw
	var diff := wrapf(goal - _yaw, -PI, PI)
	var cap := deg_to_rad(bearing_rate)
	var want := clampf(diff * 4.0, -cap, cap)
	_yaw_vel = move_toward(_yaw_vel, want, deg_to_rad(240.0) * d)
	_yaw = wrapf(_yaw + _yaw_vel * d, -PI, PI)
	var lim := deg_to_rad(max_twist)
	var tw := wrapf(_yaw - _hips_yaw, -PI, PI)
	if absf(tw) > lim:
		_yaw = wrapf(_hips_yaw + signf(tw) * lim, -PI, PI)
		_yaw_vel = 0.0
	rotation.y = _yaw
	turn_rate = _yaw_vel
	max_twist_seen = maxf(max_twist_seen, rad_to_deg(absf(wrapf(_yaw - _hips_yaw, -PI, PI))))
	# the bearing grinds on a real swivel
	_bearing_snd_t -= d
	if absf(_yaw_vel) > deg_to_rad(35.0) and _bearing_snd_t <= 0.0:
		_bearing_snd_t = 0.9
		_play("bearing", _chest_pos(), -9.0, randf_range(0.9, 1.05))


# --- the legs ------------------------------------------------------------------------------
static func _fwd(yaw: float) -> Vector3:
	return Vector3(sin(yaw), 0, cos(yaw))


static func _right(yaw: float) -> Vector3:
	# the body's +X (its left side): Left feet go this way
	return Vector3(cos(yaw), 0, -sin(yaw))


func _floor_y(at: Vector3) -> float:
	if not is_inside_tree():
		return global_position.y
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.7, at + Vector3.DOWN * 0.9, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return (hit.position as Vector3).y if not hit.is_empty() else global_position.y


## Where a foot would stand under hips at `yaw`, the body at `at` (world).
func _home(side: String, at: Vector3, yaw: float) -> Vector3:
	var s := 1.0 if side == "Left" else -1.0
	var p := at + _right(yaw) * s * stance_width
	p.y = _floor_y(p) + _ankle_h
	return p


func _plant_now() -> void:
	for side: String in ["Left", "Right"]:
		_ek_feet[side] = {pos = _home(side, global_position, _hips_yaw), yaw = _hips_yaw, land_t = 1.0}


func _legs_update(d: float, plan := true) -> void:
	if _ek_feet.is_empty():
		_plant_now()
	# put somewhere else (spawned, moved by a test): the feet go with him
	var mid: Vector3 = ((_ek_feet.Left.pos as Vector3) + (_ek_feet.Right.pos as Vector3)) * 0.5
	if Vector2(mid.x - global_position.x, mid.z - global_position.z).length() > 1.4:
		_ek_step = {}
		_hips_yaw = _yaw
		_plant_now()
	var moving := _gait == Gait.WALK
	var speed := _v.length()
	# the step under way
	if not _ek_step.is_empty():
		_ek_step.t += d
		var u: float = clampf(float(_ek_step.t) / float(_ek_step.dur), 0.0, 1.0)
		if _ek_step.get("walking", false) and u < 0.85:
			# a walking step lands where the hips will be by then, at the pace he
			# is really going (he slows, it lands short: no stepping back after)
			var left: float = (1.0 - u) * float(_ek_step.dur)
			var v_now := _v if speed > 0.03 else Vector3.ZERO
			var then := global_position + v_now * left + _fwd(_ek_step.hips_to) * minf(v_now.length() * float(_ek_step.dur) * 0.5, step_length * 0.55)
			_ek_step.to = (_ek_step.to as Vector3).lerp(_home(_ek_step.side, then, _ek_step.hips_to), clampf(d * 8.0, 0.0, 1.0))
		var f: Dictionary = _ek_feet[_ek_step.side]
		var e := u * u * (3.0 - 2.0 * u)
		var p: Vector3 = (_ek_step.from as Vector3).lerp(_ek_step.to, e)
		p.y += foot_lift * pow(sin(PI * clampf(u * 1.08, 0.0, 1.0)), 0.8)
		f.pos = p
		f.yaw = lerp_angle(_ek_step.from_yaw, _ek_step.to_yaw, e)
		f.land_t = -1.0
		f["u"] = u
		_hips_yaw = lerp_angle(_ek_step.hips_from, _ek_step.hips_to, e)
		if u >= 1.0:
			f.pos = _ek_step.to
			f.land_t = 0.0
			_footfall(_ek_step.side)
			_ek_step = {}
	# a new step?
	if _ek_step.is_empty() and plan:
		var it: Array = _intent()
		var dir: Vector3 = it[1]
		var travel_yaw := atan2(_v.x, _v.z) if speed > 0.1 else (atan2(dir.x, dir.z) if dir.length() > 0.1 and moving else _yaw)
		var twist := wrapf(_yaw - _hips_yaw, -PI, PI)
		if moving and (speed > 0.06 or _gait_t > 0.05):
			# walking: feet alternate, each set down half a step ahead of where the
			# hips will be when it lands
			var dur := clampf(step_length / maxf(maxf(speed, walk_speed * _scale), 0.3), 0.55, 1.3)
			var hips_to := _hips_yaw + clampf(wrapf(travel_yaw - _hips_yaw, -PI, PI), -0.6, 0.6)
			var side := "Left" if _last_side == "Right" else "Right"
			var v_plan := _v if speed > 0.1 else dir * walk_speed * 0.5
			var body_then := global_position + v_plan * dur
			var to := _home(side, body_then + _fwd(hips_to) * minf(v_plan.length() * dur * 0.5, step_length * 0.55), hips_to)
			_begin_step(side, to, hips_to, dur)
			_ek_step["walking"] = true
		elif absf(twist) > deg_to_rad(hips_follow) or _gait == Gait.STOP or _gait == Gait.IDLE:
			# once the upper body has stopped turning, the hips are brought square under it
			if absf(_yaw_vel) < 0.05 and absf(twist) > deg_to_rad(8.0) and _gait != Gait.SHIFT:
				twist = twist * 1.0
				_squaring = true
			# standing (or pulling up): the feet are brought round under the hips,
			# or square again, a foot at a time
			var hips_to := _hips_yaw
			var turning := absf(twist) > deg_to_rad(hips_follow) or (_squaring and absf(twist) > deg_to_rad(8.0))
			_squaring = false
			if turning:
				hips_to = _hips_yaw + clampf(twist, -0.62, 0.62)
			var worst := ""
			var worst_e := 0.0
			for side: String in ["Left", "Right"]:
				var home := _home(side, global_position, hips_to)
				var f: Dictionary = _ek_feet[side]
				var e := Vector2(home.x - f.pos.x, home.z - f.pos.z).length() + absf(wrapf(hips_to - float(f.yaw), -PI, PI)) * 0.25
				if e > worst_e:
					worst_e = e
					worst = side
			if worst != "" and (worst_e > 0.07 or turning):
				# turning, the foot on the side it turns to goes first
				if turning:
					worst = "Left" if twist > 0.0 else "Right"
					if worst == _last_side:
						worst = "Left" if worst == "Right" else "Right"
					steps_turning += 1
				_begin_step(worst, _home(worst, global_position, hips_to), hips_to, 0.62)
	# the planted feet must not move
	for side: String in ["Left", "Right"]:
		var f: Dictionary = _ek_feet[side]
		if f.land_t >= 0.0:
			f.land_t += d
			if f.has("held"):
				planted_slip = maxf(planted_slip, (f.pos as Vector3).distance_to(f.held))
			f["held"] = f.pos
	# the pelvis over the standing foot, a dip into each footfall
	var target := 0.0
	if not _ek_step.is_empty():
		target = (-1.0 if _ek_step.side == "Left" else 1.0) * weight_shift
	elif _gait == Gait.SHIFT:
		target = (-1.0 if _last_side == "Right" else 1.0) * weight_shift * smoothstep(0.0, start_delay, _gait_t)
	_shift_v += ((target - _shift) * 55.0 - _shift_v * 12.0) * d
	_shift += _shift_v * d
	_dip_v += (-_dip * 140.0 - _dip_v * 15.0) * d
	_dip += _dip_v * d
	# pose: the pelvis turned to the hips (the root faces the upper body's way)
	var hips_rel := wrapf(_hips_yaw - _yaw, -PI, PI)
	_turn("Hips", Vector3.UP, hips_rel)
	var stance_roll := clampf(_shift / maxf(weight_shift, 0.001), -1.0, 1.0)
	_turn("Hips", _fwd(hips_rel), deg_to_rad(2.2) * stance_roll)
	# the body rides across and down (the model, in the root's frame)
	var across := _right(hips_rel) * _shift
	_model.position = across + Vector3.DOWN * (_dip + 0.012 * absf(stance_roll) * float(not _ek_step.is_empty()))
	# the legs reach their feet; the knees forward; the feet flat (heel first)
	var to_skel := skeleton.global_transform.affine_inverse()
	var inv_b := skeleton.global_basis.orthonormalized().inverse()
	for side: String in ["Left", "Right"]:
		var f: Dictionary = _ek_feet[side]
		var target_p := to_skel * (f.pos as Vector3)
		var knee := skeleton.get_bone_global_pose(skeleton.find_bone(side + "LowerLeg")).origin
		var fw := inv_b * _fwd(f.yaw)
		_leg_reach(side, target_p, knee + fw * 0.6 + Vector3.UP * 0.1)
		var pitch := 0.0
		if f.land_t < 0.0:
			var u: float = f.get("u", 0.0)
			# toe off, then the toe up for the heel to land first
			pitch = deg_to_rad(9.0) * (1.0 - smoothstep(0.0, 0.3, u)) - deg_to_rad(13.0) * smoothstep(0.45, 0.92, u)
		else:
			# the sole slaps down flat in a tenth of a second
			pitch = -deg_to_rad(13.0) * (1.0 - smoothstep(0.0, 0.09, float(f.land_t)))
		var dyaw := wrapf(float(f.yaw) - _yaw, -PI, PI)
		var rest: Basis = _foot_rest[side]
		var want := Basis(Vector3.UP, dyaw) * (Basis(Vector3.RIGHT, pitch) * rest)
		var ft := skeleton.find_bone(side + "Foot")
		var parent := skeleton.get_bone_global_pose(skeleton.find_bone(side + "LowerLeg")).basis
		skeleton.set_bone_pose_rotation(ft, (parent.orthonormalized().inverse() * want).get_rotation_quaternion())
	_was_moving = moving


func _begin_step(side: String, to: Vector3, hips_to: float, dur: float) -> void:
	var f: Dictionary = _ek_feet[side]
	_ek_step = {side = side, from = f.pos, to = to, from_yaw = f.yaw, to_yaw = hips_to,
		hips_from = _hips_yaw, hips_to = hips_to, t = 0.0, dur = dur}
	f.erase("held")
	f.land_t = -1.0
	f["u"] = 0.0
	_last_side = side
	if randf() < 0.35:
		MechFx.sound(self, "squeak", _chest_pos() + Vector3.DOWN * 0.8, -16.0, randf_range(0.5, 0.65))


func _footfall(side: String) -> void:
	footfalls += 1
	var f: Dictionary = _ek_feet[side]
	var at: Vector3 = f.pos
	_dip_v -= settle_dip * 11.0
	if _steps_player:
		_steps_player.stream = _stream("step_%d" % (randi() % 3))
		_steps_player.global_position = at
		_steps_player.volume_db = step_db
		_steps_player.pitch_scale = randf_range(0.92, 1.04)
		if _steps_player.stream:
			_steps_player.play()
	if randf() < 0.3:
		MechFx.sound(self, "rattle", _chest_pos(), -18.0, randf_range(0.7, 0.9))
	# the ground shakes a little under the player when he is close
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam:
		var dist := cam.global_position.distance_to(at)
		if dist < 7.0:
			var p := cam.get_parent()
			while p and not (p is FpsPlayer):
				p = p.get_parent()
			if p is FpsPlayer:
				(p as FpsPlayer).shake(0.06 * (1.0 - dist / 7.0))


# --- the upper body ---------------------------------------------------------------------
func _torso(d: float) -> void:
	# rigid: a slight forward set walking, the waist the only joint that turns
	var hips_rel := wrapf(_hips_yaw - _yaw, -PI, PI)
	_turn("Spine", Vector3.UP, -hips_rel)
	var walk := clampf(_v.length() / maxf(walk_speed, 0.1), 0.0, 1.0)
	_turn("Spine", Vector3.RIGHT, deg_to_rad(3.0) * walk + deg_to_rad(1.5) * _raise)
	# the chest stays over the hips, not thrown across with the weight shift
	var roll := clampf(_shift / maxf(weight_shift, 0.001), -1.0, 1.0)
	_turn("Spine", Vector3.BACK, deg_to_rad(-1.6) * roll)
	if _jolt > 0.001:
		var j := _jolt
		_turn("Chest", Vector3(sin(_jolt_seed * 7.0), 0.3, cos(_jolt_seed * 5.0)).normalized(), deg_to_rad(5.0) * j * sin(_jolt_seed * 31.0 + Time.get_ticks_msec() * 0.06))
		_jolt = maxf(_jolt - d * 3.5, 0.0)


func _target_point() -> Vector3:
	if brain:
		if aim_point != Vector3.INF and (brain.foe != null):
			return aim_point
		return Vector3.INF
	return test_aim


func _arms(d: float) -> void:
	# the guns come up to fire and go down with their weight, a little overshoot
	var up := 0.0
	if brain:
		up = 1.0 if aim_amount > 0.5 else 0.0
	elif test_aim != Vector3.INF:
		up = 1.0
	if _reload_left > 0.0:
		up = minf(up, 0.35)
	if _stall > 0.0:
		up *= 0.6
	var t := raise_time if up > _raise else lower_time
	var k := 18.0 / (t * t)
	var c := (2.0 * sqrt(k)) * (1.0 if up > _raise else 0.72)       # lowered: underdamped, it settles
	_raise_v += ((up - _raise) * k - _raise_v * c) * d
	_raise = clampf(_raise + _raise_v * d, -0.08, 1.08)
	var servo := absf(_raise_v)
	_servo_t -= d
	if servo > 1.2 and _servo_t <= 0.0:
		_servo_t = 1.2
		_play("servo", _chest_pos() + Vector3.DOWN * 0.3, -8.0, 0.85 if _raise_v < 0.0 else 1.0)
	# recoil: kicked by each pair, back in a tenth of a second
	_kick_v += (-_kick * 420.0 - _kick_v * 30.0) * d
	_kick += _kick_v * d
	_fire_t += d
	var to_skel := skeleton.global_transform.affine_inverse()
	var target := _target_point()
	var r := clampf(_raise, 0.0, 1.05)
	for side: String in ["Left", "Right"]:
		if arm_out(side):
			continue
		var s := 1.0 if side == "Left" else -1.0
		var ua := skeleton.find_bone(side + "UpperArm")
		var la := skeleton.find_bone(side + "LowerArm")
		var sh := skeleton.get_bone_global_pose(ua).origin
		var len_u := sh.distance_to(skeleton.get_bone_global_pose(la).origin)
		# the elbow: hanging a little out from the side, or brought forward to fire
		var low := Vector3(0.26 * s, -0.95, 0.1).normalized()
		var high := Vector3(0.18 * s, -0.62, 0.72).normalized()
		var edir := low.slerp(high, r)
		var elbow := sh + edir * len_u - Vector3(0, 0, 0.03) * _kick
		aim_bone(ua, la, elbow)
		# the gun: forward and down at rest; at the target, raised
		var gdir_low := Vector3(0.1 * s, -0.5, 0.86).normalized()
		var gdir := gdir_low
		var lag := sin(Time.get_ticks_msec() * 0.004 + s) * 0.008 * clampf(_v.length(), 0.0, 1.0)
		gdir = (gdir + Vector3(0, lag, 0)).normalized()
		if r > 0.001:
			var aim := Vector3(0.04 * s, 0.0, 1.0).normalized()
			if target != Vector3.INF:
				var mz := _muzzle_now(side)
				var tgt := to_skel * target
				if mz.distance_to(tgt) > 0.5:
					aim = (tgt - mz).normalized()
				# a machine's reach: never across its own body, never straight up
				if aim.z < 0.25:
					aim = (aim + Vector3(0, 0, 0.25 - aim.z)).normalized()
			gdir = gdir_low.slerp(aim, clampf(r, 0.0, 1.0))
		# kicked up by the recoil
		var axis := gdir.cross(Vector3.UP)
		if axis.length() > 0.01:
			gdir = gdir.rotated(axis.normalized(), -deg_to_rad(5.0) * _kick)
		var cur := _gun_dir_now(side)
		if cur.length() > 0.001:
			_rotate_global(la, Quaternion(cur, gdir))
	# firing: the frame shudders and the plates on the shoulders chatter
	if _fire_t < 0.18:
		var a := 1.0 - _fire_t / 0.18
		for b: String in ["Chest", "LeftShoulder", "RightShoulder"]:
			var amp := 0.45 if b == "Chest" else 1.4
			_turn(b, Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized(), deg_to_rad(amp) * a)


## The gun's direction now (skeleton space).
func _gun_dir_now(side: String) -> Vector3:
	var la := skeleton.get_bone_global_pose(skeleton.find_bone(side + "LowerArm"))
	var rest: Basis = _lower_rest[side]
	return (la.basis.orthonormalized() * rest.orthonormalized().inverse()) * (_gun_axis[side] as Vector3)


## The muzzle's place now (skeleton space).
func _muzzle_now(side: String) -> Vector3:
	var hb := skeleton.find_bone(side + "Hand")
	var hp := skeleton.get_bone_global_pose(hb)
	var hr := skeleton.get_bone_global_rest(hb)
	return hp * (hr.affine_inverse() * (_muzzle_rest[side] as Vector3))


func _head(d: float) -> void:
	# level and forward, turning (slowly, a servo) only toward what he is firing at
	var want := Vector2.ZERO
	var target := _target_point()
	if target != Vector3.INF and _raise > 0.3:
		var hb := skeleton.get_bone_global_pose(skeleton.find_bone("Head")).origin
		var t := skeleton.global_transform.affine_inverse() * target - hb
		want.x = clampf(atan2(t.x, t.z), -0.5, 0.5)
		want.y = clampf(-atan2(t.y, Vector2(t.x, t.z).length()), -0.35, 0.3)
	_look = _look.move_toward(want, deg_to_rad(80.0) * d)
	_turn("Neck", Vector3.UP, _look.x * 0.4)
	_turn("Head", Vector3.UP, _look.x * 0.6)
	_turn("Head", Vector3.RIGHT, _look.y)
	# the weight shift does not tip the head: it stays level
	var roll := clampf(_shift / maxf(weight_shift, 0.001), -1.0, 1.0)
	_turn("Head", Vector3.BACK, deg_to_rad(2.4) * roll)


## Loose plates still shaking after he stops, the servos' stutter when hit.
func _secondary(d: float) -> void:
	if _rattle > 0.001:
		var a := _rattle * _rattle
		var t := Time.get_ticks_msec() * 0.001
		for b: Array in [["LeftShoulder", 1.6], ["RightShoulder", 1.6], ["Head", 0.5], ["LeftHand", 1.0], ["RightHand", 1.0]]:
			_turn(b[0], Vector3(sin(t * 53.0 + b[1]), cos(t * 47.0), sin(t * 41.0 + 1.0)).normalized(), deg_to_rad(b[1]) * a * sin(t * 70.0))
		_rattle = maxf(_rattle - d * 1.7, 0.0)


# --- firing ----------------------------------------------------------------------------
func muzzle_position() -> Vector3:
	if _left_muzzle and is_instance_valid(_left_muzzle) and not arm_out("Left"):
		return _left_muzzle.global_position
	if _right_muzzle and is_instance_valid(_right_muzzle) and not arm_out("Right"):
		return _right_muzzle.global_position
	return _chest_pos() + global_basis.z * 0.4


## Both guns at once: a flash at each muzzle, the second gun's round drawn (and
## landing) beside the brain's own, the kick in both forearms.
func fired() -> void:
	_shot_t = 0.0
	_fire_t = 0.0
	_kick_v += 9.0
	shots += 1
	var aim := aim_point if aim_point != Vector3.INF else muzzle_position() + global_basis.z * 20.0
	var muzzles: Array[Node3D] = []
	for side: String in ["Left", "Right"]:
		var m: Node3D = _left_muzzle if side == "Left" else _right_muzzle
		if m and is_instance_valid(m) and not arm_out(side):
			muzzles.append(m)
	for m: Node3D in muzzles:
		MuzzleFlash.burst(get_parent(), m.global_position, m.global_basis.z, 0.9)
	var at := muzzle_position()
	SfxSynth.play(get_parent(), "mg_shot", at, 2.0, randf_range(0.78, 0.86), 6.0, 90.0)
	if brain and muzzles.size() > 1:
		var from := muzzles[1].global_position
		var end := aim + Vector3(randf_range(-0.8, 0.8), randf_range(-0.4, 0.6), randf_range(-0.8, 0.8))
		var dir := (end - from).normalized()
		var reach := from.distance_to(aim) + 12.0
		brain._tracer(from, from + dir * (reach - 10.0))
		brain._miss_lands(from, dir, reach)


## The drums are spent: the arms come down, the feed ratchets the next belt in.
func start_reload() -> void:
	_reload_left = reload_seconds
	_reload_snd = [[0.3, "reload_latch"], [1.2, "reload_feed"], [reload_seconds - 0.5, "reload_lock"]]


func _reload_sounds() -> void:
	if _reload_snd.is_empty():
		return
	var t := reload_seconds - _reload_left
	while not _reload_snd.is_empty() and t >= float(_reload_snd[0][0]):
		var e: Array = _reload_snd.pop_front()
		_play(e[1], _chest_pos(), -4.0)
		if e[1] == "reload_lock":
			_rattle = maxf(_rattle, 0.5)


# --- damage -----------------------------------------------------------------------------
func _chest_pos() -> Vector3:
	if skeleton == null:
		return global_position + Vector3.UP * 1.4
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("Chest")).origin


func hit(info: Dictionary) -> void:
	var pb := info.collider as PhysicalBone3D
	if pb == null:
		return
	var pos: Vector3 = info.position
	var dir: Vector3 = (info.direction as Vector3).normalized()
	var raw: float = info.damage
	MechFx.sparks(self, pos, (-dir + Vector3(randf_range(-0.4, 0.4), randf_range(0.0, 0.5), randf_range(-0.4, 0.4))).normalized(), clampf(raw / 40.0, 0.4, 1.6))
	MechFx.sound(self, "ping", pos, -2.0, randf_range(0.7, 0.85))
	if randf() < 0.35:
		MechFx.arc(self, pos, randf_range(0.08, 0.16))
	_wounds.append({bone = StringName(pb.bone_name), local = pb.global_transform.affine_inverse() * pos})
	if _wounds.size() > 8:
		_wounds.pop_front()
	if not dead and randf() < 0.25:
		_flicker(randf_range(0.08, 0.22))
	super.hit(info)


## No pain: a jolt through the frame, the servos stuttering; a heavy hit stalls
## the gait and dips the guns for a moment, with a grind.
func _flinch_from(world_pos: Vector3, _dir: Vector3, damage: float) -> void:
	_jolt = clampf(maxf(_jolt, damage / 40.0), 0.0, 1.0)
	_jolt_seed = randf() * 100.0
	if damage >= stutter_damage:
		_stall = randf_range(0.3, 0.5)
		_raise_v -= 3.0
		_rattle = maxf(_rattle, 0.7)
		MechFx.sound(self, "grind", world_pos, -2.0, 0.7)
		_flicker(0.25)


func _damaged_sparks(d: float) -> void:
	if health > max_health * sparking_below or _wounds.is_empty():
		return
	_spark_next -= d
	if _spark_next > 0.0:
		return
	_spark_next = randf_range(1.5, 4.0)
	var at := _wound_point()
	if randf() < 0.5:
		MechFx.arc(self, at, randf_range(0.1, 0.22))
		MechFx.sound(self, "crackle", at, -10.0)
	else:
		MechFx.sparks(self, at, Vector3(randf_range(-1, 1), 1.0, randf_range(-1, 1)), 0.5)
		MechFx.sound(self, "spark", at, -12.0)
	_jolt = maxf(_jolt, 0.35)


func _wound_point() -> Vector3:
	for k in 4:
		if _wounds.is_empty():
			break
		var w: Dictionary = _wounds.pick_random()
		var pb: Variant = ragdoll.bones.get(w.bone)
		if is_instance_valid(pb):
			return (pb as PhysicalBone3D).global_transform * (w.local as Vector3)
	return _chest_pos()


# --- death ------------------------------------------------------------------------------
## Dead. Not a sack of bones: the shutdown. The power fails (the eyes flicker, the
## guns drop with their weight, the head lolls forward in jerks as the servos let
## go), a knee gives and he sinks, then over he goes, heavily, onto the ragdoll.
## A blast, the stake or a body already down go straight to the ragdoll.
func _die(info: Dictionary, zone: StringName) -> void:
	var scripted: bool = not (info.get("blast", false) or info.get("stake", false) or info.has("profile") \
		or pinned or not pins.is_empty() or info.get("pinned", false) \
		or crawling or downed or last_stand or ragdoll.active or _halved)
	_fatal_at = info.get("position", _chest_pos())
	_fatal_dir = (info.get("direction", Vector3.FORWARD) as Vector3).normalized()
	if scripted:
		dead = true
		_record_death(info, zone)
		shutdowns += 1
		_sd_t = 0.0
		_sd_len = randf_range(shutdown_seconds.x, shutdown_seconds.y)
		_sd_info = info.duplicate()
		_sd_zone = zone
		_knee = ["Left", "Right"].pick_random()
		# over forward unless the shot came from in front and hard
		var fwd := Vector3(global_basis.z.x, 0, global_basis.z.z).normalized()
		var from_front := _fatal_dir.dot(fwd) < -0.3
		_fall_dir = -fwd if (from_front and randf() < 0.35) else fwd
		if brain:
			brain.speed_scale = 0.0
		gore.start_bleeding()
	else:
		super._die(info, zone)
	_dead_t = 0.0
	_dead_for = randf_range(residual.x, residual.y)
	_residual_next = 0.4
	MechFx.sparks(self, _fatal_at, -_fatal_dir + Vector3.UP * 0.3, 2.0)
	MechFx.arc(self, _fatal_at, 0.35)
	_play("shutdown", _chest_pos(), 0.0)
	_flicker(0.9)
	_scrap(_fatal_at, -_fatal_dir, randi_range(1, 3))
	_start_smoke()
	set_process(true)
	get_tree().create_timer(10.0 + _sd_len).timeout.connect(func() -> void:
		if is_instance_valid(self) and not puddled:
			_lay_puddle())


## The shutdown, posed every frame until he goes over.
func _shutdown_process(d: float) -> void:
	_sd_t += d
	var t := _sd_t
	var u := clampf(t / _sd_len, 0.0, 1.0)
	for bi: int in _base_rot:
		skeleton.set_bone_pose_rotation(bi, _base_rot[bi])
	for bi: int in _shoulder_base:
		skeleton.set_bone_pose_rotation(bi, _shoulder_base[bi])
	# the feet stay where they are; the guns fall; no more aim
	_ek_step = {}
	test_aim = Vector3.INF
	aim_amount = 0.0
	var power := 1.0 - smoothstep(0.0, 0.45, t)
	_raise_v += ((0.0 - _raise) * 60.0 - _raise_v * 6.0) * d     # dropped, not lowered: a hard bounce
	_raise += _raise_v * d
	_raise = maxf(_raise, -0.25)
	# the knee goes: the pelvis sinks over the other foot, the body leans the way it will fall
	var sink := smoothstep(0.35, 0.95, u)
	var s := 1.0 if _knee == "Left" else -1.0
	_shift = lerpf(_shift, -s * weight_shift * 1.3, clampf(d * 4.0, 0.0, 1.0))
	_dip = sink * 0.32
	_dip_v = 0.0
	_legs_update(0.0, false)
	var local_fall := global_basis.inverse() * _fall_dir
	var lean_axis := Vector3.UP.cross(local_fall).normalized() if local_fall.length() > 0.01 else Vector3.RIGHT
	_turn("Spine", lean_axis, deg_to_rad(4.0 + 16.0 * sink))
	_turn("Chest", lean_axis, deg_to_rad(6.0 * sink))
	# the head: let go in three jerks, lolling forward
	var drop := floorf(clampf(t / 0.28, 0.0, 3.0)) / 3.0 * 0.55 + sin(t * 31.0) * 0.03 * power
	_turn("Neck", Vector3.RIGHT, drop * 0.5)
	_turn("Head", Vector3.RIGHT, drop)
	_arms(d)
	_jolt = maxf(_jolt, 0.4 * power)
	_torso(d)
	_snapshot(d)
	if t >= _sd_len:
		_go_over()


func _go_over() -> void:
	var info := _sd_info
	info["profile"] = _profile_heavy_fall()
	info["direction"] = _fall_dir
	info["fling"] = _fall_dir * 0.4
	_sd_t = -1.0
	_model.position = Vector3.ZERO
	_start_ragdoll(info, _sd_zone)
	if enable_pose_matched_ragdoll and not _snap_prev.is_empty():
		_match_velocities()


## Locked joints giving way: stiff, then all at once.
static func _profile_heavy_fall() -> Dictionary:
	return {
		support = [Vector2(0, 0.25), Vector2(0.3, 0)],
		legs = [Vector2(0, 0.7), Vector2(0.5, 0.35), Vector2(1.1, 0)],
		spine = [Vector2(0, 0.85), Vector2(0.9, 0.4), Vector2(1.6, 0)],
		neck = [Vector2(0, 0.05), Vector2(0.3, 0)],
		arms = [Vector2(0, 0.1), Vector2(0.4, 0)],
		lean = [Vector2(0, 0.1), Vector2(0.5, 0.55), Vector2(1.0, 0.8)],
		fold = 2.0, drift = 0.0, drift_time = 0.1,
	}


func _start_smoke() -> void:
	var used := 0
	for k in range(_wounds.size() - 1, -1, -1):
		if used >= 2:
			break
		var w: Dictionary = _wounds[k]
		var pb: PhysicalBone3D = ragdoll.bones.get(w.bone)
		if pb == null or not is_instance_valid(pb):
			continue
		if MechFx.smoke(pb, w.local, smoke_seconds):
			used += 1


## Bits of plate and rivet blown off him.
func _scrap(at: Vector3, dir: Vector3, count: int) -> void:
	for i in count:
		var g := GoreBit.make(Clockwork.shard(randi() % 6), 0.02, 0.15)
		g.marks = false
		g.oil = true
		var mi := g.get_child(0) as MeshInstance3D
		mi.material_override = Clockwork.mat("iron")
		mi.scale = Vector3.ONE * randf_range(0.07, 0.12)
		get_parent().add_child(g)
		g.global_position = at + Vector3(randf_range(-0.05, 0.05), randf_range(-0.05, 0.05), randf_range(-0.05, 0.05))
		g.linear_velocity = dir.normalized() * randf_range(1.0, 2.5) + Vector3(randf_range(-1, 1), randf_range(0.5, 2.0), randf_range(-1, 1))
		g.angular_velocity = Vector3(randf_range(-15, 15), randf_range(-15, 15), randf_range(-15, 15))


func _on_landed(speed: float) -> void:
	if _landed:
		return
	_landed = true
	var at := _chest_pos()
	_play("impact", at, clampf(-4.0 + speed, -4.0, 4.0))
	MechFx.sound(self, "clatter", at, clampf(-10.0 + speed, -10.0, 0.0), 0.75)
	MechFx.sparks(self, at + Vector3.DOWN * 0.2, Vector3.UP, 0.8)
	_scrap(at, Vector3.UP, randi_range(1, 2))
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam:
		var dist := cam.global_position.distance_to(at)
		var p := cam.get_parent()
		while p and not (p is FpsPlayer):
			p = p.get_parent()
		if p is FpsPlayer and dist < 10.0:
			(p as FpsPlayer).shake(0.18 * (1.0 - dist / 10.0))


## After: oil spat out, a few seconds of twitching and sparking while the last
## of the power drains, the eyes guttering out; thin smoke from the wounds.
func _dead_process(delta: float) -> void:
	if _dead_t < 0.0:
		return
	_dead_t += delta
	var t := _dead_t
	if t < 0.5 and fmod(t, 0.09) < delta:
		Blood.spawn_hit(_chest_pos(), (_fatal_dir * 0.4 + Vector3(randf_range(-0.8, 0.8), randf_range(0.2, 1.0), randf_range(-0.8, 0.8))).normalized(), 0.6, true)
	_residual_next -= delta
	if _residual_next <= 0.0 and t < smoke_seconds:
		_residual_next = randf_range(0.35, 1.0) * (1.0 + 6.0 * t / smoke_seconds)
		var at := _wound_point()
		if randf() < 0.5:
			MechFx.arc(self, at, randf_range(0.1, 0.25))
			MechFx.sound(self, "crackle", at, -10.0)
		else:
			MechFx.sparks(self, at, Vector3(randf_range(-1, 1), 1.0, randf_range(-1, 1)), 0.3 + 0.4 * (1.0 - t / smoke_seconds))
		# small jerks of the limbs, the first few seconds on the floor
		if t < _dead_for and ragdoll.active and not ragdoll.is_settled:
			var bones := ragdoll.bones.values()
			var picked: Variant = bones.pick_random() if not bones.is_empty() else null
			if is_instance_valid(picked):
				var pb := picked as PhysicalBone3D
				ragdoll.apply_hit(StringName(pb.bone_name), Vector3(randf_range(-1, 1), randf_range(0.2, 1), randf_range(-1, 1)) * 4.0, pb.global_position)
	# the eyes go out, guttering
	_eye_level = clampf(1.0 - t / (_dead_for + _sd_len), 0.0, 1.0) * (0.25 if fmod(t, 0.31) < 0.07 else 1.0)
	_eyes_update(delta)
	if ragdoll.active and not _landed:
		var cb: PhysicalBone3D = ragdoll.bones.get(&"Chest")
		if cb and is_instance_valid(cb):
			var v: float = (PhysicsServer3D.body_get_state(cb.get_rid(), PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY) as Vector3).length()
			if _last_chest_speed > 1.0 and v < _last_chest_speed * 0.5:
				_on_landed(_last_chest_speed * 2.0)
			_last_chest_speed = v
	if t >= smoke_seconds:
		_eye_level = 0.0
		_eyes_update(0.0)
		_dead_t = -1.0
		set_process(false)


func _on_corpse_settled() -> void:
	if not _landed:
		_on_landed(2.0)               # came down slowly (against a wall, folded up): still a clang
	if not puddled:
		_lay_puddle()


func _lay_puddle() -> void:
	var cb: PhysicalBone3D = ragdoll.bones.get(&"Chest")
	var at := cb.global_position if cb and is_instance_valid(cb) else global_position + Vector3.UP * 0.3
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.1, at + Vector3.DOWN * 0.9, 1)
	var hit_ := get_world_3d().direct_space_state.intersect_ray(q)
	if hit_.is_empty() or hit_.normal.y < 0.6:
		return
	puddled = true
	Blood.spawn_oil_puddle(hit_.position, hit_.normal, randf_range(puddle_radius.x, puddle_radius.y))
