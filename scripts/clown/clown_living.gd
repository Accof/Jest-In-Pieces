class_name ClownLiving
extends Node
## (1 Dec 2026, Andrew: "they don't really behave like active ragdolls ... no natural
## kicking or moving of the legs or arms. They just fall and get back up unnaturally.")
##
## A man on the floor who is still alive: the whole body on the physics, with muscles.
## Every joint's spring is aimed at a pose that keeps changing - what he is trying to
## do - and how hard it pulls is how much strength he has. Nothing is played back:
## the physics decides where he actually ends up.
##
##   falling   he braces: the arms go out the way he is going down, one leg tries to
##             step under him, the chin tucks (going back) or the head comes up
##             (going forward); the knees give
##   writhing  on the floor: he curls up, draws a knee up and kicks out, rolls onto a
##             side, arches, lifts his head, a hand goes to the wound; never the same
##             twice, never still
##   rising    he gets himself up: face down, hands under the shoulders and a push up
##             onto his hands and knees; on his back, he sits up on a hand behind him.
##             Only once he is half up does the kneel-and-stand animation take over,
##             from wherever the physics left him
##   throat    (Phase D) the hands at the throat, staggering on his feet as the legs go,
##             then fighting on the floor - kicking, arching, rolling - weaker with
##             every beat of the heart until there is nothing left
##
## The joints are the ragdoll's 6DOF springs (ClownRagdoll); while this runs it owns
## them (`ClownRagdoll.puppet`). A few gentle helping forces stand in for what a real
## body does with its whole weight and the floor: lifting the trunk as the arms push,
## and the hands reaching for where they are going.

static var enabled := true      ## (dev, tests) off: the old scripted floor behaviour
## (Phase E) At most this many knocked down at once get the living body (about 0.13 ms
## each); past that a man down gets the old scripted floor behaviour. Bleed-outs always do.
const MAX_LIVING := 8
static var count := 0

static func room() -> bool:
	return enabled and count < MAX_LIVING
var clown: Clown
var ragdoll: ClownRagdoll
var skeleton: Skeleton3D
var active := false
var mode := &""                 ## &"fall", &"throat"
var stage := &""                ## &"falling", &"writhe", &"rise", &"done"
var t := 0.0                    ## seconds in this stage
var age := 0.0                  ## seconds since it began
var life := 1.0                 ## 0..1: what strength he has left (the throat runs it down)
var writhe_for := 1.5           ## seconds on the floor before he tries to get up
var stay_down := false          ## do not get up (both legs gone, the throat): the caller decides
var hit_dir := Vector3.ZERO     ## the push that put him down (flat, world)
var wound := &""                ## the bone that was hit (a hand goes there)
var rises := 0                  ## (tests) how many times he got himself up
var rise_kind := &""            ## (tests) &"prone" (push-up) or &"sit"
var max_lift := 0.0             ## (tests) the chest's highest, rising, above the floor
var wound_kind := &"throat"     ## bleeding out from: &"throat", &"gut" (both hands on the belly), &"back"
var wound_hand := "Right"       ## (the back) the hand that goes round behind him
var intents := 0                ## (tests) how many things he tried on the floor

## Overall strength of the muscles (scales MUSCLE's stiffness).
@export var strength := 0.9
## How fast the aimed-at pose moves toward what he is trying for (1/s).
@export var will := 7.0
## Twitch and tremble on top, degrees at full agitation.
@export var tremble := 9.0

var _poses := {}                ## name -> {bone: Basis rel}
var _cur := {}                  ## bone -> Basis: the pose the springs pull to now
var _goal := {}                 ## bone -> Basis: where that is going
var _tone := {}                 ## bone -> 0..1
var _goal_tone := {}
var _phase := {}                ## bone -> [Vector3 axis, freq, phase]
var _agitation := 0.6
var _intent := &""
var _intent_t := 0.0
var _intent_len := 0.0
var _intent_side := 1.0
var _rise_t := 0.0
var _floor_y := 0.0
var _hand_pull := {}            ## side -> [world target, strength] (the hands reaching)
var _gravity := 9.8
var _floor_t := 0.0
## (Phase E) Each joint's last springs as set (a set() through the property path is the
## cost here: only what changed is written), and the property names, made once.
var _set_k := {}
var _set_c := {}
const _EQ := [&"joint_constraints/x/angular_equilibrium_point", &"joint_constraints/y/angular_equilibrium_point", &"joint_constraints/z/angular_equilibrium_point"]
const _K := [&"joint_constraints/x/angular_spring_stiffness", &"joint_constraints/y/angular_spring_stiffness", &"joint_constraints/z/angular_spring_stiffness"]
const _C := [&"joint_constraints/x/angular_spring_damping", &"joint_constraints/y/angular_spring_damping", &"joint_constraints/z/angular_spring_damping"]
## Far from the camera the muscles are re-aimed every 2nd (beyond 15 m) or 3rd (beyond
## 30 m) physics frame - the springs keep pulling in between.
var _beat := 0
var _slot := randi() % 6
var _acc := 0.0


func setup(c: Clown) -> void:
	clown = c
	ragdoll = c.ragdoll
	skeleton = c.skeleton
	set_physics_process(false)
	_gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
	for d: Dictionary in ragdoll._order:
		if d.p == &"":
			continue
		var ax := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
		_phase[d.n] = [ax, randf_range(0.6, 1.7), randf() * TAU, randf_range(1.9, 3.3), randf() * TAU]


# --- poses (built once per clown, the first time they are needed) -----------------------
## Each pose is the joint angles it takes, as the ragdoll's joints measure them:
## the child body's rotation in the parent body's frame (the bodies sit square to
## the skeleton's axes in its rest pose). Built from the skeleton's own posing code.
func _build_poses() -> void:
	if not _poses.is_empty():
		return
	var sk := skeleton
	var n := sk.get_bone_count()
	var saved := []
	for i in n:
		saved.append([sk.get_bone_pose_rotation(i), sk.get_bone_pose_position(i)])
	var defs := {
		&"stand": func() -> void: pass,
		&"brace_back": _p_brace_back, &"brace_fwd": _p_brace_fwd,
		&"brace_left": _p_brace_side.bind(1.0), &"brace_right": _p_brace_side.bind(-1.0),
		&"curl": _p_curl, &"arch": _p_arch, &"lift_head": _p_lift_head,
		&"kick_draw_L": _p_kick.bind("Left", true), &"kick_out_L": _p_kick.bind("Left", false),
		&"kick_draw_R": _p_kick.bind("Right", true), &"kick_out_R": _p_kick.bind("Right", false),
		&"side_L": _p_side.bind(1.0), &"side_R": _p_side.bind(-1.0),
		&"prone_set": _p_prone.bind(false), &"prone_up": _p_prone.bind(true),
		&"sit": _p_sit.bind(1.0), &"sit_m": _p_sit.bind(-1.0),
		&"throat": _p_throat.bind(0.0), &"throat_curl": _p_throat.bind(1.0), &"throat_arch": _p_throat.bind(-1.0),
		&"gut": _p_gut.bind(0.0), &"gut_curl": _p_gut.bind(1.0), &"gut_arch": _p_gut.bind(-1.0),
		&"back_R": _p_back.bind("Right", 0.0), &"back_R_curl": _p_back.bind("Right", 1.0), &"back_R_arch": _p_back.bind("Right", -1.0),
		&"back_L": _p_back.bind("Left", 0.0), &"back_L_curl": _p_back.bind("Left", 1.0), &"back_L_arch": _p_back.bind("Left", -1.0),
		&"step_L": _p_step.bind("Left"), &"step_R": _p_step.bind("Right"),
	}
	for key: StringName in defs:
		var local: Dictionary = clown._capture_pose(defs[key])
		_poses[key] = _rels(local)
	for i in n:
		sk.set_bone_pose_rotation(i, saved[i][0])
		sk.set_bone_pose_position(i, saved[i][1])


func _rels(local: Dictionary) -> Dictionary:
	var sk := skeleton
	var g := {}
	var out := {}
	for d: Dictionary in ragdoll._order:
		if d.p == &"":
			continue
		var ci := sk.find_bone(d.n)
		var pi := sk.find_bone(d.p)
		var cb: Basis = _global(ci, local, g) * sk.get_bone_global_rest(ci).basis.inverse()
		var pbas: Basis = _global(pi, local, g) * sk.get_bone_global_rest(pi).basis.inverse()
		out[d.n] = (pbas.inverse() * cb).orthonormalized()
	return out


func _global(i: int, local: Dictionary, memo: Dictionary) -> Basis:
	if memo.has(i):
		return memo[i]
	var b := Basis(local[i][0] as Quaternion)
	var p := skeleton.get_bone_parent(i)
	if p >= 0:
		b = _global(p, local, memo) * b
	memo[i] = b
	return b


## The chest's frame in the skeleton (square to the T-pose axes: x his left, y up, z ahead).
func _chest_frame() -> Transform3D:
	var sk := skeleton
	var ci := sk.find_bone("Chest")
	var g := sk.get_bone_global_pose(ci)
	return Transform3D(g.basis * sk.get_bone_global_rest(ci).basis.inverse(), g.origin)


## Both hands to points given in the chest's frame (s mirrors left and right).
func _hands(left: Vector3, right: Vector3, pole_l: Vector3, pole_r: Vector3) -> void:
	var cf := _chest_frame()
	clown.reach("Left", cf * left, cf * pole_l)
	clown.reach("Right", cf * right, cf * pole_r)


func _legs(hip: float, knee: float, side := "") -> void:
	for s: String in (["Left", "Right"] if side == "" else [side]):
		clown._turn(s + "UpperLeg", Vector3.RIGHT, deg_to_rad(-hip))
		clown._turn(s + "LowerLeg", Vector3.RIGHT, deg_to_rad(knee))


func _trunk(spine: float, chest: float, neck: float) -> void:
	clown._turn("Spine", Vector3.RIGHT, deg_to_rad(spine))
	clown._turn("Chest", Vector3.RIGHT, deg_to_rad(chest))
	clown._turn("Neck", Vector3.RIGHT, deg_to_rad(neck))


func _p_brace_back() -> void:
	# going down backwards: sit back into it, chin to the chest, arms out behind to catch it
	_legs(50.0, 75.0)
	_trunk(22.0, 10.0, 30.0)
	_hands(Vector3(0.45, -0.25, -0.3), Vector3(-0.45, -0.25, -0.3), Vector3(0.5, 0.25, 0.1), Vector3(-0.5, 0.25, 0.1))


func _p_brace_fwd() -> void:
	# going down on his face: hands out ahead to break it, head up
	_legs(25.0, 60.0)
	_trunk(18.0, 6.0, -28.0)
	_hands(Vector3(0.22, 0.05, 0.6), Vector3(-0.22, 0.05, 0.6), Vector3(0.45, 0.2, 0.15), Vector3(-0.45, 0.2, 0.15))


func _p_brace_side(s: float) -> void:
	# over onto one side (s 1: his left): that arm out to land on, the other across
	_legs(30.0, 55.0)
	clown._turn("Spine", Vector3.FORWARD, deg_to_rad(-14.0) * s)
	_trunk(10.0, 4.0, 10.0)
	var out := Vector3(0.72 * s, -0.3, 0.1)
	var across := Vector3(0.05 * s, -0.05, 0.32)
	_hands(out if s > 0.0 else across, across if s > 0.0 else out, Vector3(0.6, 0.3, -0.1), Vector3(-0.6, 0.3, -0.1))


func _p_curl() -> void:
	_legs(85.0, 110.0)
	_trunk(32.0, 16.0, 26.0)
	_hands(Vector3(0.1, -0.08, 0.24), Vector3(-0.1, -0.08, 0.24), Vector3(0.35, 0.0, -0.1), Vector3(-0.35, 0.0, -0.1))


func _p_arch() -> void:
	_legs(-10.0, 25.0)
	_trunk(-22.0, -14.0, -34.0)
	_hands(Vector3(0.55, -0.35, -0.1), Vector3(-0.55, -0.35, -0.1), Vector3(0.6, 0.1, 0.2), Vector3(-0.6, 0.1, 0.2))


func _p_lift_head() -> void:
	_legs(35.0, 70.0)
	_trunk(18.0, 10.0, 22.0)
	_hands(Vector3(0.3, -0.35, 0.05), Vector3(-0.3, -0.35, 0.05), Vector3(0.5, 0.1, -0.2), Vector3(-0.5, 0.1, -0.2))


func _p_kick(side: String, draw: bool) -> void:
	var other := "Right" if side == "Left" else "Left"
	if draw:
		_legs(95.0, 125.0, side)
	else:
		_legs(40.0, 8.0, side)
	_legs(20.0, 40.0, other)
	_trunk(14.0, 8.0, 14.0)
	_hands(Vector3(0.35, -0.3, 0.1), Vector3(-0.35, -0.3, 0.1), Vector3(0.5, 0.1, -0.2), Vector3(-0.5, 0.1, -0.2))


func _p_side(s: float) -> void:
	# rolled onto a side: the top knee drawn up across, the top arm across the body
	var top := "Right" if s > 0.0 else "Left"
	var low := "Left" if s > 0.0 else "Right"
	_legs(75.0, 95.0, top)
	_legs(25.0, 35.0, low)
	clown._turn("Spine", Vector3.UP, deg_to_rad(18.0) * s)
	_trunk(20.0, 10.0, 18.0)
	var t_hand := Vector3(0.1 * s, -0.1, 0.35)
	var l_hand := Vector3(0.5 * s, 0.25, 0.25)
	_hands(l_hand if s > 0.0 else t_hand, t_hand if s > 0.0 else l_hand, Vector3(0.5, 0.0, -0.2), Vector3(-0.5, 0.0, -0.2))


func _p_prone(up: bool) -> void:
	# face down: hands under the shoulders, knees drawn under the hips; then the arms
	# straighten and the hips come up onto the knees
	if up:
		_legs(88.0, 118.0)
		_trunk(14.0, 6.0, -32.0)
		_hands(Vector3(0.2, 0.18, 0.6), Vector3(-0.2, 0.18, 0.6), Vector3(0.45, 0.0, 0.2), Vector3(-0.45, 0.0, 0.2))
	else:
		_legs(60.0, 105.0)
		_trunk(8.0, 4.0, -24.0)
		_hands(Vector3(0.24, 0.12, 0.4), Vector3(-0.24, 0.12, 0.4), Vector3(0.5, -0.15, 0.05), Vector3(-0.5, -0.15, 0.05))


func _p_sit(s: float) -> void:
	# sat up: hips folded, one knee up with the foot planted, a hand behind on the floor
	var bent := "Left" if s > 0.0 else "Right"
	var flat := "Right" if s > 0.0 else "Left"
	_legs(80.0, 105.0, bent)
	_legs(70.0, 35.0, flat)
	_trunk(26.0, 10.0, 6.0)
	var behind := Vector3(-0.22 * s, -0.5, -0.28)
	var knee := Vector3(0.16 * s, -0.38, 0.38)
	_hands(knee if s > 0.0 else behind, behind if s > 0.0 else knee, Vector3(0.5, 0.0, 0.1), Vector3(-0.5, 0.0, 0.1))


func _p_throat(bend: float) -> void:
	# both hands clamped on the throat; hunched over it (1) or arched back from it (-1)
	_trunk(14.0 * bend + 4.0, 8.0 * bend, 16.0 * bend + 6.0)
	_legs(18.0 + 30.0 * maxf(bend, 0.0), 35.0 + 30.0 * maxf(bend, 0.0))
	# at his own throat: just above the base of the neck, in front of it
	var sk := skeleton
	var cf := _chest_frame()
	var nk := sk.get_bone_global_pose(sk.find_bone("Neck")).origin + cf.basis * Vector3(0, 0.05, 0.1)
	clown.reach("Left", nk + cf.basis * Vector3(0.035, 0.0, 0.01), cf * Vector3(0.3, -0.25, 0.25))
	clown.reach("Right", nk + cf.basis * Vector3(-0.03, -0.015, 0.02), cf * Vector3(-0.3, -0.25, 0.25))


func _p_gut(bend: float) -> void:
	# both hands pressed over the belly, folded over it (1) or thrown back from it (-1)
	_trunk(20.0 * bend + 14.0, 10.0 * bend + 4.0, 12.0 * bend + 8.0)
	_legs(28.0 + 40.0 * maxf(bend, 0.0), 45.0 + 45.0 * maxf(bend, 0.0))
	_hands(Vector3(0.07, -0.2, 0.17), Vector3(-0.06, -0.22, 0.17), Vector3(0.35, 0.0, 0.1), Vector3(-0.35, 0.0, 0.1))


func _p_back(side: String, bend: float) -> void:
	# a hand round behind him to the hole in his back, arched away from it; the other
	# hand out (to the floor, to the wall, to anything)
	var s := 1.0 if side == "Left" else -1.0
	_trunk(-12.0 + 22.0 * maxf(bend, 0.0) - 10.0 * maxf(-bend, 0.0), -6.0 + 8.0 * maxf(bend, 0.0), -14.0 + 24.0 * maxf(bend, 0.0))
	_legs(22.0 + 40.0 * maxf(bend, 0.0), 40.0 + 50.0 * maxf(bend, 0.0))
	# round the flank to the small of the back, the elbow out and back
	var behind := Vector3(0.12 * s, -0.2, -0.13)
	var other := Vector3(-0.42 * s, -0.4, 0.2)
	var pole_b := Vector3(0.5 * s, -0.05, -0.3)
	var pole_o := Vector3(-0.5 * s, 0.1, 0.1)
	if side == "Left":
		_hands(behind, other, pole_b, pole_o)
	else:
		_hands(other, behind, pole_o, pole_b)


## The wound's own poses (the throat's, the belly's, the back's), plain, hunched or arched.
func _wp(suffix := "") -> StringName:
	var base := String(wound_kind)
	if wound_kind == &"back":
		base = "back_" + ("L" if wound_hand == "Left" else "R")
	return StringName(base + suffix)


func _p_step(side: String) -> void:
	# a stagger on his feet: one leg out to catch himself
	_legs(32.0, 22.0, side)
	_legs(-8.0, 18.0, "Right" if side == "Left" else "Left")


# --- running it --------------------------------------------------------------------------
## Take the downed body over. The ragdoll is already running (it has just started).
func begin(mode_: StringName, dir: Vector3, hit_bone: StringName = &"") -> void:
	_build_poses()
	mode = mode_
	hit_dir = Vector3(dir.x, 0, dir.z).normalized() if Vector3(dir.x, 0, dir.z).length() > 0.01 else Vector3.ZERO
	wound = hit_bone
	age = 0.0
	life = 1.0
	rises = 0
	intents = 0
	max_lift = 0.0
	_hand_pull.clear()
	_set_k.clear()
	_set_c.clear()
	_floor_t = 0.0
	active = true
	count += 1
	ragdoll.puppet = self
	for d: Dictionary in ragdoll._order:
		if d.p == &"":
			continue
		var pb: PhysicalBone3D = ragdoll.bones.get(d.n)
		if pb == null:
			continue
		# start the springs from where each joint is right now: no snap
		_cur[d.n] = _joint_now(d.n, d.p)
		_tone[d.n] = 0.5
		for ax: String in ["x", "y", "z"]:
			pb.set("joint_constraints/%s/angular_spring_enabled" % ax, true)
	if mode == &"throat":
		_enter(&"falling")
		_set_goal(_wp(), 0.55, -1.0, 0.45)
	else:
		_enter(&"falling")
		_choose_brace()
	set_physics_process(true)


## Let go: the ragdoll's own muscles (a death curve, or it is getting up) take over.
func stop() -> void:
	if not active:
		return
	active = false
	count = maxi(count - 1, 0)
	set_physics_process(false)
	for side: String in ["Left", "Right"]:
		var hb: PhysicalBone3D = ragdoll.bones.get(StringName(side + "Hand"))
		if hb and is_instance_valid(hb):
			PhysicsServer3D.body_set_constant_force(hb.get_rid(), Vector3.ZERO)
	if ragdoll.puppet == self:
		ragdoll.puppet = null
	for n: StringName in ragdoll._info:
		ragdoll._info[n].tone = -1.0           # the ragdoll sets its own springs again


func _exit_tree() -> void:
	if active:
		active = false
		count = maxi(count - 1, 0)


## Shot again where he lies: the strength goes out of him for a moment and he jerks.
func jolt(bone: StringName) -> void:
	_agitation = 1.0
	for n: StringName in _tone:
		_tone[n] = float(_tone[n]) * 0.4
	if stage == &"writhe" and mode != &"throat":
		_intent_t = _intent_len        # and does something else
		wound = bone
		t = minf(t, writhe_for * 0.5)  # it puts off getting up


func _joint_now(n: StringName, p: StringName) -> Basis:
	var a: PhysicalBone3D = ragdoll.bones[p]
	var b: PhysicalBone3D = ragdoll.bones[n]
	return (a.global_basis.orthonormalized().inverse() * b.global_basis.orthonormalized()).orthonormalized()


func _enter(s: StringName) -> void:
	stage = s
	t = 0.0
	_intent = &""
	_intent_t = 0.0


## What the body is trying for, and how hard (0..1 per area, scaled by `life`).
func _set_goal(pose: StringName, tone: float, legs := -1.0, arms := -1.0, mix: StringName = &"", w := 0.0) -> void:
	var p: Dictionary = _poses[pose]
	var q: Dictionary = _poses[mix] if mix != &"" else {}
	# a step, a kick: what the legs do (and a roll, the trunk with them) - the arms are
	# the main pose's (the hands stay at the throat)
	var mix_trunk := String(mix).begins_with("side")
	for n: StringName in p:
		var b: Basis = p[n]
		var nm := String(n)
		var is_leg := nm.ends_with("Leg") or nm.ends_with("Foot")
		if not q.is_empty() and w > 0.0 and (is_leg or (mix_trunk and (n == &"Spine" or n == &"Chest"))):
			b = Basis(Quaternion(b).slerp(Quaternion(q[n] as Basis), w))
		_goal[n] = b
		var part := String(n).trim_prefix("Left").trim_prefix("Right")
		var tn := tone
		if legs >= 0.0 and part in ["UpperLeg", "LowerLeg", "Foot"]:
			tn = legs
		elif arms >= 0.0 and part in ["UpperArm", "LowerArm", "Hand"]:
			tn = arms
		_goal_tone[n] = tn


func _choose_brace() -> void:
	var hb: Basis = ragdoll.bones[&"Hips"].global_basis
	var fwd := Vector3(hb.z.x, 0, hb.z.z).normalized()
	var left := Vector3(hb.x.x, 0, hb.x.z).normalized()
	var f := hit_dir.dot(fwd)
	var l := hit_dir.dot(left)
	var pose := &"brace_back"
	if f > 0.45:
		pose = &"brace_fwd"
	elif absf(l) > 0.6 or (f > -0.6 and randf() < 0.3):
		pose = &"brace_left" if (l > 0.0 if absf(l) > 0.2 else randf() < 0.5) else &"brace_right"
	# and a leg tries to step under him the way he is going
	var step := &"step_L" if randf() < 0.5 else &"step_R"
	_set_goal(pose, 0.55, 0.35, 0.6, step, 0.45)
	_brace = pose


var _brace := &""


func _physics_process(delta: float) -> void:
	if not active or not ragdoll.active:
		return
	var t0 := Time.get_ticks_usec()
	_physics_step(delta)
	last_usec = Time.get_ticks_usec() - t0


var last_usec := 0              ## (tests) this frame's cost


func _physics_step(delta: float) -> void:
	t += delta
	age += delta
	var hips: PhysicalBone3D = ragdoll.bones.get(&"Hips")
	var chest: PhysicalBone3D = ragdoll.bones.get(&"Chest")
	if hips == null or chest == null:
		stop()
		return
	_floor_t -= delta
	if _floor_t <= 0.0:
		_floor_t = 0.2                     # (five times a second is plenty for the floor)
		_floor_y = _floor_under(hips.global_position)
	if mode == &"throat":
		_throat_stage(delta, hips, chest)
	else:
		match stage:
			&"falling": _falling(hips, chest)
			&"writhe": _writhe(delta, hips, chest)
			&"rise": _rise(delta, hips, chest)
	var every := 1
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam:
		var d2 := cam.global_position.distance_squared_to(hips.global_position)
		every = 1 if d2 < 225.0 else (2 if d2 < 900.0 else 3)
	_beat += 1
	_acc += delta
	if (_beat + _slot) % every == 0:
		_drive(_acc)
		_acc = 0.0
	_reach_hands()


func _falling(hips: PhysicalBone3D, chest: PhysicalBone3D) -> void:
	# the knees go as he goes: the step leg gives last
	_agitation = 0.35
	var low := chest.global_position.y - _floor_y < 0.45 and hips.global_position.y - _floor_y < 0.35
	if t > 0.35:
		for n: StringName in _goal_tone:
			if String(n).ends_with("Leg"):
				_goal_tone[n] = 0.22
	if (low and chest.linear_velocity.length() < 1.6) or t > 1.6:
		for pb: PhysicalBone3D in ragdoll.bones.values():
			pb.gravity_scale = 1.0        # down: his own weight again (the fall is weighted)
		_enter(&"writhe")


## On the floor: one thing after another, each a pose he pulls toward for a moment.
func _writhe(delta: float, hips: PhysicalBone3D, chest: PhysicalBone3D) -> void:
	_intent_t += delta
	if _intent == &"" or _intent_t >= _intent_len:
		_next_intent(chest)
	# the kick: drawn up, then driven out
	if _intent == &"kick" and _intent_t > _intent_len * 0.45:
		var side := "L" if _intent_side > 0.0 else "R"
		_set_goal(StringName("kick_out_" + side), 0.55 * life, 0.85 * life)
	if t > writhe_for and not stay_down and chest.linear_velocity.length() < 1.5:
		_begin_rise(hips, chest)


func _next_intent(chest: PhysicalBone3D) -> void:
	intents += 1
	_intent_t = 0.0
	_intent_len = randf_range(0.35, 0.85)
	_agitation = randf_range(0.5, 1.0) * life
	_intent_side = 1.0 if randf() < 0.5 else -1.0
	var opts := [&"curl", &"kick", &"kick", &"roll", &"arch", &"lift_head", &"clutch"]
	if chest.global_basis.z.normalized().y < -0.3:
		# on his face: he heaves the chest up, drags a knee up under him, rolls half over
		opts = [&"kick", &"kick", &"roll", &"roll", &"heave", &"heave", &"clutch"]
	_intent = opts.pick_random()
	var tn := randf_range(0.35, 0.6) * life
	match _intent:
		&"curl": _set_goal(&"curl", tn)
		&"kick":
			_set_goal(StringName("kick_draw_" + ("L" if _intent_side > 0.0 else "R")), tn, 0.7 * life)
			_intent_len = randf_range(0.6, 0.9)
		&"roll":
			_set_goal(&"side_L" if _intent_side > 0.0 else &"side_R", tn)
			# over onto that side: a turn of the whole trunk about its length
			var axis := chest.global_basis.y.normalized()
			for b: StringName in [&"Chest", &"Spine", &"Hips"]:
				var pb: PhysicalBone3D = ragdoll.bones.get(b)
				if pb:
					PhysicsServer3D.body_apply_torque_impulse(pb.get_rid(), axis * _intent_side * pb.mass * randf_range(0.5, 0.9) * life)
		&"arch": _set_goal(&"arch", tn)
		&"heave":
			_set_goal(&"prone_set", tn + 0.15, 0.5 * life, 0.7 * life, &"arch", 0.35)
			for b: StringName in [&"Chest", &"Neck"]:
				var pb: PhysicalBone3D = ragdoll.bones.get(b)
				if pb:
					PhysicsServer3D.body_apply_central_impulse(pb.get_rid(), Vector3.UP * pb.mass * randf_range(1.0, 1.6) * life)
		&"lift_head": _set_goal(&"lift_head", tn)
		&"clutch":
			_set_goal(&"curl", tn * 0.8, -1.0, 0.25 * life)
			var bone: PhysicalBone3D = ragdoll.bones.get(wound if wound != &"" else &"Spine")
			if bone == null:
				bone = ragdoll.bones.get(&"Spine")
			var side := "Left" if _intent_side > 0.0 else "Right"
			_hand_pull = {side: [bone, 0.8 * life]}
			_intent_len = randf_range(0.7, 1.2)
	if _intent != &"clutch":
		_hand_pull.clear()


func _begin_rise(hips: PhysicalBone3D, chest: PhysicalBone3D) -> void:
	_hand_pull.clear()
	_enter(&"rise")
	_rise_t = 0.0
	# face down or on his back: which way his chest faces
	var front := chest.global_basis.z.normalized()
	rise_kind = &"prone" if front.y < 0.0 else &"sit"
	if rise_kind == &"prone":
		_set_goal(&"prone_set", 0.7, 0.6, 0.75)
	else:
		_set_goal(&"sit" if randf() < 0.5 else &"sit_m", 0.7, 0.6, 0.7)


func _rise(delta: float, hips: PhysicalBone3D, chest: PhysicalBone3D) -> void:
	_rise_t += delta
	_agitation = 0.15
	var total := 0.0
	for pb: PhysicalBone3D in ragdoll.bones.values():
		total += pb.mass
	var ch := chest.global_position.y - _floor_y
	var hh := hips.global_position.y - _floor_y
	max_lift = maxf(max_lift, ch)
	if rise_kind == &"prone":
		# set the hands, then push: the chest comes up off the floor and the hips onto the knees
		if _rise_t > 0.45 and _rise_t - delta <= 0.45:
			_set_goal(&"prone_up", 0.85, 0.8, 0.9)
		var s := smoothstep(0.35, 1.25, _rise_t)
		_lift(chest, _floor_y + lerpf(0.22, 0.6, s), total * 0.5 * s)
		_lift(hips, _floor_y + lerpf(0.18, 0.5, s), total * 0.45 * s)
		if (ch > 0.5 and hh > 0.4 and _rise_t > 0.9) or _rise_t > 1.9:
			_hand_over()
	else:
		# sit up: the trunk comes up over the hips on the hand behind him
		var s := smoothstep(0.1, 1.0, _rise_t)
		_lift(chest, _floor_y + lerpf(0.25, 0.72, s), total * 0.55 * s, hips.global_position, 0.12)
		if (ch > 0.6 and chest.global_basis.y.normalized().y > 0.6 and _rise_t > 0.7) or _rise_t > 1.8:
			_hand_over()


## A helping hand under a body: up toward `height`, and (if given) over `over`.
func _lift(pb: PhysicalBone3D, height: float, carry: float, over := Vector3.INF, lean := 0.0) -> void:
	var v := pb.linear_velocity
	var f := Vector3.UP * ((height - pb.global_position.y) * 60.0 - v.y * 10.0 + _gravity) * carry
	if over != Vector3.INF:
		var to := over - pb.global_position
		to.y = 0.0
		var fwd := Vector3(pb.global_basis.z.x, 0, pb.global_basis.z.z).normalized()
		to += fwd * lean
		f += (to * 40.0 - Vector3(v.x, 0, v.z) * 8.0) * carry
	else:
		f += -Vector3(v.x, 0, v.z) * 6.0 * carry
	PhysicsServer3D.body_apply_central_force(pb.get_rid(), f)


func _hand_over() -> void:
	if stay_down:
		_enter(&"writhe")               # (a leg went as he rose: he is not getting up now)
		return
	rises += 1
	_enter(&"done")
	var facing := _facing()
	stop()
	clown._begin_getup(facing)


## Which way he will kneel up facing: where his chest faces, or (lying forward) where his head is.
func _facing() -> Vector3:
	var chest: PhysicalBone3D = ragdoll.bones.get(&"Chest")
	if chest == null:
		return Vector3.ZERO
	var b := chest.global_basis.orthonormalized()
	var f := Vector3(b.z.x, 0, b.z.z) + Vector3(b.y.x, 0, b.y.z)
	return f.normalized() if f.length() > 0.05 else Vector3.ZERO


# --- the throat (Phase D) -----------------------------------------------------------------
func _throat_stage(delta: float, hips: PhysicalBone3D, chest: PhysicalBone3D) -> void:
	life = clampf(1.0 - clown.throat_life_used(), 0.0, 1.0)
	_intent_t += delta
	var down := hips.global_position.y - _floor_y < 0.45
	if stage == &"falling":
		# on his feet still: staggering, hunching over it and rearing back from it
		_agitation = 0.55
		if _intent_t >= _intent_len:
			_intent_t = 0.0
			_intent_len = randf_range(0.3, 0.55)
			intents += 1
			var step := &"step_L" if randf() < 0.5 else &"step_R"
			var bend: StringName = [_wp(), _wp("_curl"), _wp("_arch")].pick_random()
			var legs := lerpf(0.75, 0.3, clampf(age / 2.2, 0.0, 1.0))
			_set_goal(bend, 0.6, legs, 0.45, step, randf_range(0.3, 0.7))
		if down and age > 0.8:
			for pb: PhysicalBone3D in ragdoll.bones.values():
				pb.gravity_scale = 1.0
			_enter(&"writhe")
	else:
		# on the floor: the fight - kicking, rolling, arching off the floor, heaving up
		# off his face - as hard as ever until the very last of it is going
		var fight := clampf(life * 1.6, 0.0, 1.0)
		_agitation = (0.5 + 0.5 * fight) * (0.7 + 0.3 * sin(age * 2.3))
		if _intent_t >= _intent_len and fight > 0.05:
			_intent_t = 0.0
			_intent_len = randf_range(0.25, 0.55) / maxf(fight, 0.5)
			intents += 1
			_intent_side = 1.0 if randf() < 0.5 else -1.0
			var tn := 0.3 + 0.45 * fight
			var legs := 0.35 + 0.55 * fight
			var arms := 0.3 + 0.3 * fight
			var sd := "L" if _intent_side > 0.0 else "R"
			var face_down := chest.global_basis.z.normalized().y < -0.3
			var pick := randf()
			if face_down and pick < 0.35:
				# heaving up off his face, a knee dragged up under him
				_set_goal(_wp("_arch"), tn + 0.1, legs, arms, StringName("kick_draw_" + sd), 0.8)
				for b: StringName in [&"Chest", &"Neck"]:
					var pb: PhysicalBone3D = ragdoll.bones.get(b)
					if pb:
						PhysicsServer3D.body_apply_central_impulse(pb.get_rid(), Vector3.UP * pb.mass * randf_range(1.0, 1.7) * fight)
			elif pick < 0.3:
				_set_goal(_wp("_arch"), tn, legs, arms, StringName("kick_out_" + sd), 0.8)
			elif pick < 0.55:
				_set_goal(_wp("_curl"), tn, legs, arms, StringName("kick_draw_" + sd), 0.9)
			elif pick < 0.8:
				_set_goal(_wp(), tn, legs, arms, &"side_L" if _intent_side > 0.0 else &"side_R", 0.7)
				var axis := chest.global_basis.y.normalized()
				for b: StringName in [&"Chest", &"Spine", &"Hips"]:
					var pb: PhysicalBone3D = ragdoll.bones.get(b)
					if pb:
						PhysicsServer3D.body_apply_torque_impulse(pb.get_rid(), axis * _intent_side * pb.mass * randf_range(0.6, 1.1) * fight)
			else:
				_set_goal(_wp(), tn, legs, arms, StringName("kick_out_" + sd), 1.0)
		if life <= 0.0:
			# gone: the last of it leaves him
			for n: StringName in _goal_tone:
				_goal_tone[n] = 0.0


# --- the muscles ------------------------------------------------------------------------------
func _drive(delta: float) -> void:
	var k := 1.0 - exp(-will * delta)
	var tk := 1.0 - exp(-4.0 * delta)
	for d: Dictionary in ragdoll._order:
		var n: StringName = d.n
		if d.p == &"" or not _goal.has(n):
			continue
		var pb: PhysicalBone3D = ragdoll.bones.get(n)
		if pb == null or not is_instance_valid(pb) or not ragdoll.bones.has(d.p):
			continue
		_cur[n] = Basis(Quaternion(_cur.get(n, _goal[n]) as Basis).slerp(Quaternion(_goal[n] as Basis), k))
		_tone[n] = lerpf(float(_tone.get(n, 0.5)), float(_goal_tone.get(n, 0.5)), tk)
		var tone: float = _tone[n]
		if mode == &"throat" and wound_kind == &"back" and String(n).begins_with(wound_hand) and (String(n).ends_with("Arm") or String(n).ends_with("Hand")):
			tone = 0.0                         # (the hand reaching round behind him: the pull on it puts it there - an arm aimed there by its joints swung in front)
		if ragdoll.loose.has(n):
			tone = 0.0                         # a broken joint: nothing in it
		# alive: never quite still
		var ph: Array = _phase[n]
		var shake := tremble
		if mode == &"throat" and (String(n).ends_with("Arm") or String(n).ends_with("Hand")):
			shake *= 0.3                      # (the hands are clamped on the wound)
		var a := deg_to_rad(shake) * _agitation * (sin(age * float(ph[1]) * TAU * 0.5 + float(ph[2])) * 0.7 + sin(age * float(ph[3]) * TAU * 0.5 + float(ph[4])) * 0.3)
		var rel: Basis = Basis(ph[0] as Vector3, a) * (_cur[n] as Basis)
		var frame: Basis = ragdoll._info[n].frame
		var eq := -(frame.inverse() * rel * frame).get_euler(EULER_ORDER_ZYX)
		var part := StringName(String(n).trim_prefix("Left").trim_prefix("Right"))
		var m: Array = ClownRagdoll.MUSCLE[part]
		var stiff: float = maxf(float(m[0]) * tone * strength, 0.4)
		var damp: float = float(m[1]) * tone * strength * 0.8 + float(m[2]) * ragdoll.dead_joint_friction
		if ragdoll.loose.has(n):
			damp = 0.25
		for i in 3:
			pb.set(_EQ[i], eq[i])
		if absf(stiff - float(_set_k.get(n, -1.0))) > maxf(stiff, 1.0) * 0.03 or absf(damp - float(_set_c.get(n, -1.0))) > maxf(damp, 0.1) * 0.03:
			_set_k[n] = stiff
			_set_c[n] = damp
			for i in 3:
				pb.set(_K[i], stiff)
				pb.set(_C[i], damp)


## A hand reaching for something (a wound): a pull on it, not a teleport.
func _reach_hands() -> void:
	for side: String in ["Left", "Right"]:
		var hb: PhysicalBone3D = ragdoll.bones.get(StringName(side + "Hand"))
		if hb == null or not is_instance_valid(hb):
			continue
		if not _hand_pull.has(side):
			if mode != &"throat":
				PhysicsServer3D.body_set_constant_force(hb.get_rid(), Vector3.ZERO)
			continue
		var spec: Array = _hand_pull[side]
		var target_pb: PhysicalBone3D = spec[0]
		if target_pb == null or not is_instance_valid(target_pb):
			continue
		var to := target_pb.global_position - hb.global_position
		var f := (to * 220.0 - hb.linear_velocity * 12.0) * hb.mass * float(spec[1])
		PhysicsServer3D.body_set_constant_force(hb.get_rid(), f.limit_length(90.0 * hb.mass))


func _floor_under(p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.3, p + Vector3.DOWN * 2.5, ClownRagdoll.LAYER_WORLD)
	var hit := skeleton.get_world_3d().direct_space_state.intersect_ray(q)
	return (hit.position as Vector3).y if not hit.is_empty() else p.y - 0.15
