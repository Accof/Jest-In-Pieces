class_name SniperFigure
extends Node
## A man in the Observation Tree's view (SniperTree), moved by his part, not
## by a soldier's brain: at 175 m what matters is when and how long he shows
## himself. Named "Brain" so the Clown code that asks for its brain finds it.
##
##   "step"     a rifleman on their fire step: down out of sight, up with his
##              head and shoulders over the parapet to fire at our line, down
##   "walker"   along `route` (points with a wait and a stance at each): the
##              officer walking the line, up on the OP to look over with his
##              glasses
##   "runner"   the signal runner: out of the support trench, across the open
##              to the fire trench, in; later back
##   "gunner"   at their Maxim (SniperTree works the gun); the loader beside
##   "sniper"   theirs, behind a steel loophole plate; up to the hole to aim
##              (SniperTree decides when), down again
##   "charger"  one of ours going over: runs his lane at their wire, goes
##              down at it
## Shot at and missed, he keeps his head down a while; hit and not killed, he
## goes down for good (out of sight) or runs.

var clown: Clown
var room: Node3D                      ## SniperTree
var role := "step"
var floor_at: Callable                ## local (x, z) -> local height
var speed := 1.6
## step: where he is out of sight and where he stands to fire (local)
var low := Vector3.ZERO
var high := Vector3.ZERO
var face := Vector3(0, 0, 1)          ## the way he looks out (local)
## walker / runner / charger: [{at: Vector3, wait: float, stance: float (crouch 0..1), look: bool}]
var route: Array = []
var loop := true
var exposed := false                  ## up where the tree can see him (tests, the bot)
var aiming := false                   ## sniper: at the loophole
var arrived := false                  ## runner / charger: got where he was going
var hidden_for := 0.0                 ## shot at: keeps his head down this long
var maze = null                       ## no maze out here: a man knocked down gets up where he fell (Clown reads it)

var _i := 0
var _t := 0.0
var _fired := false
var _phase := 0
var _vel := Vector3.ZERO


func _ready() -> void:
	clown = get_parent()
	clown.always_pose = true
	clown.set_process(true)
	clown.hurt.connect(_on_hurt)
	_t = randf_range(0.5, 4.0)


# what the Clown and the game call on a brain
func alert(_where: Vector3, _startled := true, _firsthand := true, _about := true) -> void:
	hidden_for = maxf(hidden_for, 3.0)


func hear(_where: Vector3, _extra := 0) -> void:
	pass


func near_miss(_from: Vector3, _closest: float, _passed := Vector3.INF, _by_player := false) -> void:
	# a round cracking past: heads down
	hidden_for = maxf(hidden_for, randf_range(3.0, 6.0))


func limp() -> void:
	speed *= 0.4


func _on_hurt(_c: Clown) -> void:
	hidden_for = maxf(hidden_for, randf_range(8.0, 14.0))
	if role == "walker" or role == "runner":
		speed = maxf(speed, 3.2)          # he runs for it


func _physics_process(delta: float) -> void:
	if clown == null or clown.dead:
		set_physics_process(false)
		return
	hidden_for = maxf(hidden_for - delta, 0.0)
	match role:
		"step":
			_step(delta)
		"walker", "runner", "charger":
			_walk(delta)
		"gunner":
			_hold(delta, high, 0.35)
		"loader":
			_hold(delta, high, 0.6)
		"sniper":
			_hold(delta, high if aiming else low, 0.08 if aiming else 0.6)
			exposed = aiming


## Up to fire, down again.
func _step(delta: float) -> void:
	_t -= delta
	if _phase == 0:                       # down
		_move_to(low, delta, 0.6)
		exposed = false
		if _t <= 0.0 and hidden_for <= 0.0:
			_phase = 1
			_t = randf_range(2.5, 5.5)
			_fired = false
	else:                                 # up, firing over
		_move_to(high, delta, 0.0)
		clown.aim_amount = move_toward(clown.aim_amount, 1.0, delta * 3.0)
		clown.aim_point = clown.global_position + room.global_basis * (face * 40.0) + Vector3.UP * 1.3
		exposed = clown.global_position.distance_to(room.to_global(high)) < 0.25
		if exposed and not _fired and _t < 1.4:
			_fired = true
			if room and room.has_method("figure_fires"):
				room.figure_fires(self)
		if _t <= 0.0 or hidden_for > 0.0:
			_phase = 0
			_t = randf_range(4.0, 11.0)
			clown.aim_amount = 0.0


## Along the route, a wait and a stance at each point.
func _walk(delta: float) -> void:
	if route.is_empty():
		return
	var pt: Dictionary = route[_i]
	var to: Vector3 = pt.at - clown.position
	to.y = 0.0
	if _phase == 0:
		if to.length() < 0.25:
			_phase = 1
			_t = float(pt.get("wait", 0.0))
		else:
			var sp := speed if hidden_for <= 0.0 or role == "charger" else speed * 1.6
			var stance := float(pt.get("stance", 0.0))
			_step_toward(pt.at, sp, delta, stance)
	if _phase == 1:
		_settle(delta, float(pt.get("stance", 0.0)))
		if pt.get("look", false):
			clown.aim_amount = move_toward(clown.aim_amount, 0.7, delta * 2.0)
			clown.aim_point = clown.global_position + room.global_basis * (face * 40.0) + Vector3.UP * 1.5
		_t -= delta
		if _t <= 0.0:
			clown.aim_amount = 0.0
			if _i + 1 >= route.size():
				arrived = true
				if not loop:
					if room and room.has_method("figure_arrived"):
						room.figure_arrived(self)
					set_physics_process(false)
					return
				_i = 0
			else:
				_i += 1
			_phase = 0
	# up on a look-out (the OP: his glasses over the parapet) he shows himself
	var at_look: bool = _phase == 1 and bool(route[_i].get("look", false))
	exposed = at_look or (room.exposed_at(clown.position) if room and room.has_method("exposed_at") else false)


func _hold(delta: float, at: Vector3, stance: float) -> void:
	_move_to(at, delta, stance)


func _move_to(at: Vector3, delta: float, stance: float) -> void:
	var to := at - clown.position
	to.y = 0.0
	if to.length() > 0.05:
		_step_toward(at, minf(speed, 1.2), delta, stance)
	else:
		_settle(delta, stance)
		clown.position.y = move_toward(clown.position.y, at.y, delta * 2.5)
		var f: Vector3 = face
		clown.rotation.y = lerp_angle(clown.rotation.y, atan2(f.x, f.z), clampf(delta * 5.0, 0.0, 1.0))


func _step_toward(at: Vector3, sp: float, delta: float, stance: float) -> void:
	var to := at - clown.position
	to.y = 0.0
	var step := to.normalized() * minf(sp * delta, to.length())
	var p := clown.position + step
	var fy: float = floor_at.call(p.x, p.z) if floor_at.is_valid() else at.y
	# up a step or down into the trench: never a cliff in one frame
	p.y = move_toward(clown.position.y, fy, delta * 4.0)
	_vel = (p - clown.position) / maxf(delta, 0.001)
	clown.position = p
	clown.velocity = room.global_basis * _vel if room else _vel
	clown.rotation.y = lerp_angle(clown.rotation.y, atan2(to.x, to.z), clampf(delta * 8.0, 0.0, 1.0))
	clown.walk_amount = move_toward(clown.walk_amount, clampf(sp / 1.6, 0.0, 1.0), delta * 5.0)
	clown.run_amount = move_toward(clown.run_amount, 1.0 if sp > 2.6 else 0.0, delta * 4.0)
	clown.crouch_amount = move_toward(clown.crouch_amount, stance, delta * 2.5)


func _settle(delta: float, stance: float) -> void:
	clown.velocity = Vector3.ZERO
	clown.walk_amount = move_toward(clown.walk_amount, 0.0, delta * 5.0)
	clown.run_amount = move_toward(clown.run_amount, 0.0, delta * 5.0)
	clown.crouch_amount = move_toward(clown.crouch_amount, stance, delta * 2.5)
