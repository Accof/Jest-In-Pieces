class_name ClownActive
extends Node
## (Phase A, 30 Nov 2026) An active ragdoll for a living man's upper body.
##
## The animation (procedural pose and mocap clips) no longer moves the spine,
## chest, head and arms directly: it only says where they should be. Those bones
## are on the physics, and every physics frame each one is driven toward where
## the animation has it, by velocity: a share of the way it needs to go this
## frame. A bullet is a push on the bone it hits; the bone's muscle (and its
## neighbours') drops for a moment, so the push carries it, then the muscle comes
## back and pulls it into the animation again. Every hit is different and nothing
## is scripted. The hips and legs stay animated (no foot sliding); the hips are
## the kinematic anchor the upper body hangs from.
##
## Two strengths per bone, 0..1:
##   muscle  how hard it turns toward the animation's rotation
##   pin     how hard it is pulled toward the animation's position in the world
## Healthy is both near 1; `hurt` takes them down and they recover at `recover`/s.
##
## The skeleton keeps the animation's pose (the simulator only overrides what is
## drawn), so the targets are read straight from it.

const UPPER := [&"Spine", &"Chest", &"Neck",
	&"LeftUpperArm", &"LeftLowerArm", &"LeftHand", &"RightUpperArm", &"RightLowerArm", &"RightHand"]
## Which bones a hit on one bone also weakens, and by how much of it.
const SPREAD := {
	&"Neck": {&"Chest": 0.5, &"Spine": 0.25},
	&"Chest": {&"Spine": 0.95, &"Neck": 0.6, &"LeftUpperArm": 0.7, &"RightUpperArm": 0.7,
		&"LeftLowerArm": 0.6, &"RightLowerArm": 0.6, &"LeftHand": 0.6, &"RightHand": 0.6},
	&"Spine": {&"Chest": 0.9, &"Neck": 0.3},
	&"LeftUpperArm": {&"LeftLowerArm": 0.8, &"LeftHand": 0.8, &"Chest": 0.2},
	&"RightUpperArm": {&"RightLowerArm": 0.8, &"RightHand": 0.8, &"Chest": 0.2},
	&"LeftLowerArm": {&"LeftHand": 0.9, &"LeftUpperArm": 0.4},
	&"RightLowerArm": {&"RightHand": 0.9, &"RightUpperArm": 0.4},
}

## How much each bone leans on its pin (its place in the world) rather than its
## joints: the trunk is placed, the arms mostly hang off it and turn into place -
## pinned hard, the hands on the rifle would hold the ribs still against a hit.
const PIN_SHARE := {&"Spine": 1.0, &"Chest": 1.0, &"Neck": 0.8,
	&"LeftUpperArm": 0.8, &"RightUpperArm": 0.8, &"LeftLowerArm": 0.85, &"RightLowerArm": 0.85, &"LeftHand": 0.9, &"RightHand": 0.9}
## How much of the remaining way a bone is sent toward the animation each frame
## at full strength (0..1). Rotation and position separately.
@export var turn_gain := 0.35
@export var pin_gain := 0.22
## How much of its own velocity a bone keeps toward the drive each frame (1 =
## replaced outright by the drive at full strength; lower lets pushes linger).
@export var follow := 0.55
## Per second, how fast lost strength comes back.
@export var recover := 1.2
## No bone driven faster than this (m/s, rad/s): a big error closes, it does not snap.
@export var max_speed := 7.0
@export var max_spin := 22.0
## Strength never drops below this from hits alone (a man stays upright).
@export var floor_strength := 0.05
## (Phase C) Balance, 0..1: what keeps him on his feet. Each hit takes some
## (by how hard it pushed), it comes back at `balance_back`/s. Low, the trunk is held
## less firmly where it should be (it sways off), and he catch-steps the way he was
## pushed (Clown.stumble); gone, he is knocked down (Clown.knock_down) and gets up.
var balance := 1.0
@export var balance_cost := 0.075        ## balance lost per N s of push (after the reflex)
@export var balance_back := 0.55
@export var stumble_below := 0.55
@export var stumble_speed := 3.5         ## m/s of catch-step per unit of balance below that (plus a base step)
var stumbles := 0                        ## (tests)
## A round has little momentum of its own; what shows is the body's reflex - it
## jerks away from the hit. The push on the bone is the round's times this,
@export var reflex := 3.5
## and the bone is turned away about its joint too (rad/s per N s of round).
@export var reflex_turn := 0.9

## Farther than this (m) from where the animation has it, a bone is put straight back.
const SNAP_BACK := 0.8
var snaps := 0                           ## (tests)
var clown: Clown
var ragdoll: ClownRagdoll
var skeleton: Skeleton3D
var active := false
var muscle := {}                 ## bone -> 0..1
var pin := {}                    ## bone -> 0..1
var _bone_idx := {}
var _prev_target := {}           ## bone -> Transform3D (to follow the animation's own motion)
## (tests) the last frame's cost and errors
var last_usec := 0
var error := {}                  ## bone -> metres from where the animation has it


func setup(c: Clown) -> void:
	clown = c
	ragdoll = c.ragdoll
	skeleton = c.skeleton
	for n: StringName in UPPER:
		_bone_idx[n] = skeleton.find_bone(n)
	set_physics_process(false)
	_check_t = randf() * CHECK_EVERY


# --- which men are active (Phase B) ---------------------------------------------------
## The upper body goes on the physics only for the living men near the player, and
## only so many at once: it costs about what a dead ragdoll does. The rest are the
## plain animation; they come on as they come near (or are switched off as they go
## away, once they are back on their animation, so it never shows).
const RANGE_ON := 14.0
const RANGE_OFF := 18.0
const MAX_ACTIVE := 6
const CHECK_EVERY := 0.4
static var running := 0
static var enabled := true             ## (dev, tests) the whole thing on or off
var _check_t := 0.0
var _far_t := 0.0


func _process(delta: float) -> void:
	_check_t -= delta
	if _check_t > 0.0:
		return
	_check_t = CHECK_EVERY
	var pl := get_tree().get_first_node_in_group(&"player") as Node3D
	if pl == null:
		return                          # no player (a test scene): left as it is set
	var ok := enabled and eligible()
	var d := pl.global_position.distance_to(clown.global_position)
	if active:
		if not ok:
			stop()
		elif d > RANGE_OFF:
			# off once it is back on its animation (a hand on a rifle never quite is: a
			# few cm, at 18 m, does not show); or after a while out there regardless
			_far_t += CHECK_EVERY
			if settled() or _far_t > 3.0:
				stop()
		else:
			_far_t = 0.0
	elif ok and d < RANGE_ON and running < MAX_ACTIVE:
		start()


## Alive, on its feet and in one piece enough: not downed, crawling, sat in a last
## stand, pinned to a wall, bleeding out of the throat, or one of the machines.
func eligible() -> bool:
	if clown == null or clown.dead or clown.downed or clown.crawling or clown.last_stand or clown.pinned:
		return false
	if clown.bleeding_out or clown.mechanical or ragdoll.active or not clown.is_inside_tree():
		return false
	if not clown.visible or clown.process_mode == Node.PROCESS_MODE_DISABLED:
		return false
	return ragdoll.bones.has(&"Chest") and ragdoll.bones.has(&"Spine")


## Put the upper body on the physics, starting exactly where the animation has it.
func start() -> void:
	if active or ragdoll.active:
		return
	_prev_target.clear()
	error.clear()
	balance = 1.0
	var names: Array = []
	for n: StringName in UPPER:
		var pb: PhysicalBone3D = ragdoll.bones.get(n)
		if pb == null:
			continue
		names.append(n)
		pb.collision_mask = ClownRagdoll.LAYER_WORLD          # walls and floors; the posed rest of him would jam it
		pb.gravity_scale = 1.0
		pb.linear_damp = 0.0
		pb.angular_damp = 0.0
		pb.can_sleep = false
		for ax: String in ["x", "y", "z"]:
			pb.set("joint_constraints/%s/angular_spring_enabled" % ax, false)
		muscle[n] = 1.0
		pin[n] = 1.0
	ragdoll.partial_on(&"active", names)
	ragdoll.driver = self
	active = true
	running += 1
	_prev_target.clear()
	set_physics_process(true)


## Off the physics again: back to the plain animation (it is near it - see `settled`).
func stop() -> void:
	if not active:
		return
	release()
	ragdoll.partial_off(&"active")


## Stop driving, and hand the bones over as they are, moving: the full ragdoll is
## taking them (death, going down) and carries on from here.
func release() -> void:
	if not active:
		return
	active = false
	running = maxi(running - 1, 0)
	for n: StringName in UPPER:
		var pb: PhysicalBone3D = ragdoll.bones.get(n)
		if pb:
			pb.collision_mask = ClownRagdoll.LAYER_WORLD | ClownRagdoll.LAYER_RAGDOLL
			pb.linear_damp = ragdoll.limp_linear_damp
			pb.angular_damp = ragdoll.limp_angular_damp
			pb.can_sleep = true
	ragdoll._partial.erase(&"active")
	set_physics_process(false)


func _exit_tree() -> void:
	if active:
		active = false
		running = maxi(running - 1, 0)


## Back on the animation, near enough that switching it off would not show.
func settled() -> bool:
	for n: StringName in error:
		if float(error[n]) > 0.09:
			return false
	for n: StringName in muscle:
		if float(muscle[n]) < 0.9:
			return false
	return true


## A round (or a blow) lands: push the bone, and take the strength out of it and
## its neighbours for a moment. `amount` 0..1 is how much strength goes.
func hurt(bone: StringName, impulse: Vector3, at: Vector3, amount := 0.8) -> void:
	if not active:
		return
	var pb: PhysicalBone3D = ragdoll.bones.get(bone)
	if pb == null:
		return
	_weaken(bone, amount)
	if SPREAD.has(bone):
		var sp: Dictionary = SPREAD[bone]
		for other: StringName in sp:
			_weaken(other, amount * float(sp[other]))
	var rid := pb.get_rid()
	PhysicsServer3D.body_apply_impulse(rid, impulse * reflex, at - pb.global_position)
	# off balance: a big push, or rounds coming faster than he can steady himself
	balance -= impulse.length() * balance_cost
	var flat := Vector3(impulse.x, 0, impulse.z)
	if balance < 0.0:
		balance = 0.4
		clown.knock_down(flat.normalized() if flat.length() > 0.01 else Vector3.ZERO)
		return
	if balance < stumble_below and flat.length() > 0.01:
		stumbles += 1
		clown.stumble(flat.normalized() * (0.6 + (stumble_below - balance) * stumble_speed))
	# turned away from it: knocked back about the joint below, and twisted if it
	# landed to one side of the middle
	var dir := impulse.normalized()
	var spin := Vector3.UP.cross(dir).normalized() * -1.0
	var off := at - pb.global_position
	var twist := Vector3.UP * signf(off.cross(dir).y) * minf(Vector2(off.x, off.z).length() * 6.0, 1.0)
	var kick := (spin + twist * 0.6) * impulse.length() * reflex_turn
	var w: Vector3 = PhysicsServer3D.body_get_state(rid, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY)
	PhysicsServer3D.body_set_state(rid, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, w + kick)
	# the trunk bends at the waist, not only at the ribs: the bone below takes the turn too
	if bone == &"Chest" or bone == &"Neck":
		var below: PhysicalBone3D = ragdoll.bones.get(&"Spine" if bone == &"Chest" else &"Chest")
		if below:
			var bw: Vector3 = PhysicsServer3D.body_get_state(below.get_rid(), PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY)
			PhysicsServer3D.body_set_state(below.get_rid(), PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, bw + kick * 0.7)


func _weaken(bone: StringName, amount: float) -> void:
	if muscle.has(bone):
		muscle[bone] = maxf(float(muscle[bone]) * (1.0 - amount), floor_strength)
		pin[bone] = maxf(float(pin[bone]) * (1.0 - amount * 0.9), floor_strength)


## Where the animation has a bone's physical body (the body sits off the bone by its offset).
func target_of(n: StringName) -> Transform3D:
	var pb: PhysicalBone3D = ragdoll.bones[n]
	return skeleton.global_transform * skeleton.get_bone_global_pose(_bone_idx[n]) * pb.body_offset


func _physics_process(delta: float) -> void:
	if not active:
		return
	var t0 := Time.get_ticks_usec()
	var ps := PhysicsServer3D
	balance = move_toward(balance, 1.0, balance_back * delta)
	for n: StringName in UPPER:
		var pb: PhysicalBone3D = ragdoll.bones.get(n)
		if pb == null:
			continue
		# strength comes back
		muscle[n] = move_toward(float(muscle[n]), 1.0, recover * delta)
		pin[n] = move_toward(float(pin[n]), 1.0, recover * delta)
		var m: float = muscle[n]
		var p: float = pin[n] * float(PIN_SHARE.get(n, 1.0))
		if n == &"Spine" or n == &"Chest":
			p *= lerpf(0.35, 1.0, balance)           # unsteady: the trunk sways off where it should be
		elif n != &"Neck":
			p *= lerpf(0.5, 1.0, balance)            # and the arms swing out with him, the rifle in them
			m *= lerpf(0.6, 1.0, balance)
		var target := target_of(n)
		var rid := pb.get_rid()
		var now: Transform3D = ps.body_get_state(rid, ps.BODY_STATE_TRANSFORM)
		var v: Vector3 = ps.body_get_state(rid, ps.BODY_STATE_LINEAR_VELOCITY)
		var w: Vector3 = ps.body_get_state(rid, ps.BODY_STATE_ANGULAR_VELOCITY)
		error[n] = now.origin.distance_to(target.origin)
		if float(error[n]) > SNAP_BACK:
			# left behind (he was moved, or it snagged on a wall): no hit or sway does
			# that - put it back where it belongs rather than drag it through the world
			ps.body_set_state(rid, ps.BODY_STATE_TRANSFORM, target)
			ps.body_set_state(rid, ps.BODY_STATE_LINEAR_VELOCITY, Vector3.ZERO)
			ps.body_set_state(rid, ps.BODY_STATE_ANGULAR_VELOCITY, Vector3.ZERO)
			_prev_target[n] = target
			snaps += 1
			continue
		# the animation's own motion this frame, so a moving target is followed, not chased
		var anim_v := Vector3.ZERO
		var anim_w := Vector3.ZERO
		if _prev_target.has(n):
			var pt: Transform3D = _prev_target[n]
			anim_v = (target.origin - pt.origin) / delta
			var dq := (target.basis.get_rotation_quaternion() * pt.basis.get_rotation_quaternion().inverse()).normalized()
			anim_w = _axis_angle(dq) / delta
		_prev_target[n] = target
		# position: a share of the way there this frame, on top of the animation's motion
		var want_v := anim_v + (target.origin - now.origin) * (pin_gain * p / delta)
		want_v = want_v.limit_length(max_speed)
		var nv := v.lerp(want_v, follow * p)
		# rotation the same way
		var dq2 := (target.basis.get_rotation_quaternion() * now.basis.get_rotation_quaternion().inverse()).normalized()
		var want_w := anim_w + _axis_angle(dq2) * (turn_gain * m / delta)
		want_w = want_w.limit_length(max_spin)
		var nw := w.lerp(want_w, follow * m)
		ps.body_set_state(rid, ps.BODY_STATE_LINEAR_VELOCITY, nv)
		ps.body_set_state(rid, ps.BODY_STATE_ANGULAR_VELOCITY, nw)
	last_usec = Time.get_ticks_usec() - t0


## A rotation as one vector: its axis, as long as its angle (the short way round).
static func _axis_angle(q: Quaternion) -> Vector3:
	if q.w < 0.0:
		q = -q
	var s := sqrt(maxf(1.0 - q.w * q.w, 0.0))
	if s < 1e-5:
		return Vector3.ZERO
	var ang := 2.0 * acos(clampf(q.w, -1.0, 1.0))
	return Vector3(q.x, q.y, q.z) / s * ang
