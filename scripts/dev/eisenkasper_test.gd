extends Node3D
## The Eisenkasper's test scene (1 Dec 2026): look at him before he goes on the
## battlefield. A plain, evenly lit floor to judge the model and the movement by,
## and beside it a stretch of trench (duckboards, a step up, a bend) to walk him
## through. You are the player (god mode): walk about, shoot him.
##
## Keys (shown on screen):
##   F1 idle             F2 walk a lap of the floor   F3 walk the trench
##   F4 turn: 45, 90, 135, 180 degrees in turn         F5 guns up at you / down
##   F6 fire a burst (guns up first)                  F7 a heavy hit (a stutter)
##   F8 kill him (the shutdown)                       F9 grenade at his feet
##   F10 three more walking about together            F11 reset
##
## Run headless or windowed with  -- auto=<walk|start_stop|turn|fire|hit|die|crowd|trench|all>
## to play a scripted sequence, print what was measured and (windowed) save frames
## to /tmp/ek_<tag>_<shot>.png (add tag=<name>).

var player: FpsPlayer
var e: Eisenkasper
var crowd: Array[Eisenkasper] = []
var cam: Camera3D
var _label: Label
var _mode := "idle"
var _route: Array[Vector3] = []
var _route_i := 0
var _turn_n := 0
var _burst := 0.0
var _fire_acc := 0.0
var auto := ""
var tag := "x"
var render := false
const LAP := [Vector3(-3, 0, -2), Vector3(3, 0, -2), Vector3(3, 0, -8), Vector3(-3, 0, -8)]
const SLOPE_AT := Vector3(-8.0, 0.55, -15.0)          ## (overhaul) on the ramp, facing down it
const TRENCH := [Vector3(9.0, 0, 2.5), Vector3(9.0, 0, -9.5), Vector3(12.0, 0, -11.5), Vector3(13.0, 0, -15.0)]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("auto="):
			auto = a.substr(5)
		elif a.begins_with("tag="):
			tag = a.substr(4)
	render = DisplayServer.get_name() != "headless"
	_build()
	FpsPlayer.god_mode = true
	player = FpsPlayer.new()
	add_child(player)
	player.position = Vector3(0, 0.05, 5.0)
	player.lamp.visible = false
	_spawn_main()
	_label = Label.new()
	_label.position = Vector2(12, 40)
	_label.add_theme_font_size_override("font_size", 13)
	var cl := CanvasLayer.new()
	cl.add_child(_label)
	add_child(cl)
	if auto != "":
		player.set_physics_process(false)
		player.set_process_unhandled_input(false)
		cam = Camera3D.new()
		cam.fov = 50
		add_child(cam)
		cam.make_current()
		_auto.call_deferred()


func _spawn_main() -> void:
	if is_instance_valid(e):
		e.queue_free()
	e = Eisenkasper.new()
	add_child(e)
	e.global_position = Vector3(0, 0, -3)
	e.rotation.y = 0.0


# --- the place --------------------------------------------------------------------------
func _build() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.06, 0.065, 0.07)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.5, 0.52)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-50.0), deg_to_rad(30.0), 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)
	var neutral := _mat(Color(0.45, 0.45, 0.44), 0.9)
	var earth := _mat(Color(0.27, 0.22, 0.17), 1.0)
	var wood := _mat(Color(0.33, 0.25, 0.17), 0.85)
	_slab(Vector3(4, -0.25, -4), Vector3(34, 0.5, 30), neutral)
	# the trench: earth walls 2 m high either side of a 1.8 m way, duckboards,
	# a raised stretch (a step up and down), then out onto open ground
	for z in [1.0, -1.0, -3.0, -5.0, -7.0]:
		_slab(Vector3(7.8, 1.0, z), Vector3(0.6, 2.0, 2.05), earth)
		_slab(Vector3(10.2, 1.0, z), Vector3(0.6, 2.0, 2.05), earth)
	for k in 4:
		_slab(Vector3(9.0, 0.03, 1.5 - k * 0.9), Vector3(1.4, 0.06, 0.8), wood)
	_slab(Vector3(9.0, 0.12, -4.5), Vector3(1.6, 0.24, 3.0), wood)          # the step up
	for k in 2:
		_slab(Vector3(9.0, 0.03, -6.6 - k * 0.9), Vector3(1.4, 0.06, 0.8), wood)
	# (overhaul) uneven ground to die on: a ramp falling toward +Z, a lip of earth
	var ramp := _slab(Vector3(-8.0, 0.3, -15.0), Vector3(5.0, 0.6, 6.0), earth)
	ramp.rotation.x = deg_to_rad(-10.0)
	var lip := _slab(Vector3(-4.6, 0.12, -13.5), Vector3(1.5, 0.5, 2.5), earth)
	lip.rotation.z = deg_to_rad(18.0)
	for p: Vector3 in [Vector3(-3, 4.5, 0), Vector3(3, 4.5, -6), Vector3(10, 4.0, -6), Vector3(-8, 4.5, -14)]:
		var l := OmniLight3D.new()
		l.position = p
		l.omni_range = 11.0
		l.light_energy = 1.0
		add_child(l)


func _mat(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func _slab(pos: Vector3, size: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.position = pos
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	body.add_child(mi)
	add_child(body)
	return body


# --- driving him (no brain here: the test fields) -----------------------------------------
func _process(delta: float) -> void:
	_drive(e, delta)
	for c in crowd:
		_drive(c, delta)
	if is_instance_valid(e):
		_label.text = "Eisenkasper  [%s]  gait %s  footfalls %d  slip %.3f m  twist %.0f deg (max %.0f)  raise %.2f  health %.0f\nF1 idle  F2 lap  F3 trench  F4 turn  F5 guns  F6 burst  F7 heavy hit  F8 kill  F9 grenade  F10 crowd  F11 reset\nP knock a part off  O damage stage (60%% of his health in turn)  K kill all  M kill him on the slope   parts off %d/%d  debris %d (moving %d)" % [
			_mode, e.state_name, e.footfalls, e.planted_slip, rad_to_deg(wrapf(e._yaw - e._hips_yaw, -PI, PI)), e.max_twist_seen, e._raise, e.health,
			e.mech.gone_count() if e.mech else 0, e.mech.parts.size() if e.mech else 0, MechDebris.live_count(), MechDebris.moving_count()]


func _drive(c: Eisenkasper, delta: float) -> void:
	if not is_instance_valid(c) or c.dead:
		return
	var route: Array = c.get_meta(&"route", [])
	if not route.is_empty():
		var i: int = c.get_meta(&"route_i", 0)
		var to: Vector3 = route[i]
		var flat := Vector3(to.x - c.global_position.x, 0, to.z - c.global_position.z)
		if flat.length() < 0.35:
			c.set_meta(&"route_i", (i + 1) % route.size())
		c.test_dir = flat.normalized()
		c.test_speed = c.walk_speed
		c.test_face = atan2(flat.x, flat.z)
		# the floor under him (the step up in the trench)
		c.global_position.y = move_toward(c.global_position.y, c._floor_y(c.global_position), delta * 2.0)
	if c == e and _burst > 0.0 and c._raise > 0.85:
		_burst -= delta
		_fire_acc += delta
		while _fire_acc > 1.0 / c.fire_rate:
			_fire_acc -= 1.0 / c.fire_rate
			c.fired()
		if _burst <= 0.0:
			c.test_aim = Vector3.INF


func _walk(c: Eisenkasper, route: Array) -> void:
	c.set_meta(&"route", route)
	c.set_meta(&"route_i", 0)


func _idle(c: Eisenkasper) -> void:
	c.set_meta(&"route", [])
	c.test_speed = 0.0
	c.test_dir = Vector3.ZERO


func _unhandled_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey and ev.pressed and not ev.echo):
		return
	match (ev as InputEventKey).keycode:
		KEY_F1:
			_mode = "idle"
			_idle(e)
		KEY_F2:
			_mode = "lap"
			_walk(e, LAP)
		KEY_F3:
			_mode = "trench"
			e.global_position = TRENCH[0]
			_walk(e, TRENCH)
		KEY_F4:
			_mode = "turn"
			_idle(e)
			var angles := [45.0, 90.0, 135.0, 180.0]
			e.test_face = wrapf(e._yaw + deg_to_rad(angles[_turn_n % 4]) * (1.0 if _turn_n % 2 == 0 else -1.0), -PI, PI)
			_turn_n += 1
		KEY_F5:
			_mode = "guns"
			e.test_aim = player.camera.global_position if e.test_aim == Vector3.INF else Vector3.INF
		KEY_F6:
			_mode = "burst"
			e.test_aim = player.camera.global_position
			_burst = 1.8
		KEY_F7:
			_hit(e, 50.0, &"Chest")
		KEY_F8:
			_mode = "kill"
			_hit(e, 9999.0, &"Chest")
		KEY_F9:
			Explosion.detonate(self, e.global_position + Vector3(0.6, 0.1, 0.5), "frag")
		KEY_F10:
			_mode = "crowd"
			_crowd()
		KEY_P:
			_mode = "part"
			for i in e.mech.parts.size():
				if e.mech.detach(i, -player.camera.global_basis.z):
					break
		KEY_O:
			_mode = "damage stage"
			_damage_stage(e)
		KEY_K:
			_mode = "kill all"
			for c: Eisenkasper in [e] + crowd:
				if is_instance_valid(c) and not c.dead:
					_hit(c, 9999.0, &"Chest")
		KEY_M:
			_mode = "kill on the slope"
			e.global_position = SLOPE_AT
			e.global_position.y = e._floor_y(SLOPE_AT)
			e._plant_now()
			await _frames(20)
			_hit(e, 9999.0, &"Chest")
		KEY_F11:
			for c in crowd:
				if is_instance_valid(c):
					c.queue_free()
			crowd.clear()
			_spawn_main()


func _hit(c: Eisenkasper, dmg: float, bone: StringName) -> void:
	var pb: PhysicalBone3D = c.ragdoll.bones.get(bone)
	var from := player.camera.global_position
	var dir := (pb.global_position - from).normalized()
	c.hit({collider = pb, position = pb.global_position - dir * 0.1, direction = dir, damage = dmg, impulse = 10.0,
		heavy = false, can_dismember = false, shot_id = randi(), weapon = "Rifle"})


## A hit worth a fifth of his health at a random bone (not the killing one):
## the parts come off as his health falls.
func _damage_stage(c: Eisenkasper) -> void:
	var bones := [&"Chest", &"Spine", &"LeftUpperLeg", &"RightUpperLeg", &"LeftLowerLeg", &"RightLowerLeg", &"LeftUpperArm", &"RightUpperArm", &"Hips"]
	var dmg := minf(c.max_health * 0.18, c.health - 1.0)
	if dmg > 0.0:
		_hit(c, dmg, bones.pick_random())


func _crowd() -> void:
	for i in 3:
		var c := Eisenkasper.new()
		add_child(c)
		c.global_position = Vector3(-6.0 + i * 2.5, 0, -10.0 + i)
		var r: Array = []
		for k in 4:
			var a := TAU * k / 4.0 + i
			r.append(Vector3(-2.0 + i * 1.5 + cos(a) * 2.5, 0, -7.0 + sin(a) * 2.5))
		_walk(c, r)
		crowd.append(c)


# --- scripted sequences (auto=...) --------------------------------------------------------
func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(name_: String, at: Vector3, from: Vector3) -> void:
	if not render:
		return
	cam.global_position = from
	cam.look_at(at)
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/ek_%s_%s.png" % [tag, name_])


func _follow(seconds: float, name_: String, every: float, side := Vector3(3.2, 1.2, 1.5)) -> void:
	var t := 0.0
	var k := 0
	var next := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 1.0 / 30.0)       # his own clock (capped as his _process is)
		if render and t >= next and is_instance_valid(e):
			next += every
			var at := e.global_position + Vector3.UP * 1.0
			if e.dead:
				at = e.global_position + e.global_basis.z * 0.6 + Vector3.UP * 0.7
			await _shot("%s_%02d" % [name_, k], at, at + side)
			k += 1


func _auto() -> void:
	await _frames(30)
	var seqs := ["walk", "start_stop", "turn", "fire", "hit", "die", "crowd", "trench"] if auto == "all" else [auto]
	for s: String in seqs:
		print("-- ", s)
		await call("_auto_" + s)
		_spawn_main()
		await _frames(20)
	print("EK done")
	get_tree().quit()


func _auto_walk() -> void:
	_walk(e, [Vector3(0, 0, 6), Vector3(0, 0, -12)])
	e.planted_slip = 0.0
	var p0 := e.global_position
	var wside := Vector3(3.0, 0.9, 0.0)
	if OS.has_environment("EKSIDE"):
		var c := OS.get_environment("EKSIDE").split(",")
		wside = Vector3(float(c[0]), float(c[1]), float(c[2]))
	await _follow(5.0, "walk", 0.2, wside)
	var dist := e.global_position.distance_to(p0)
	print("   walked %.2f m in 5 s, %d footfalls, foot slip %.3f m, state %s" % [dist, e.footfalls, e.planted_slip, e.state_name])


func _auto_start_stop() -> void:
	await _frames(20)
	_walk(e, [Vector3(0, 0, 8)])
	var t0 := 0.0
	var moved_at := -1.0
	var p0 := e.global_position
	for i in 120:
		await get_tree().process_frame
		t0 += get_process_delta_time()
		if moved_at < 0.0 and e.global_position.distance_to(p0) > 0.01:
			moved_at = t0
	print("   first movement %.2f s after asking (the weight shift first)" % moved_at)
	_idle(e)
	var p1 := e.global_position
	var steps0 := e.footfalls
	for i in 12:
		await _frames(8)
		if OS.has_environment("EKDBG"):
			print("    t%d %s step %s v %.2f L %s R %s" % [i, e.state_name, str(e._ek_step.get("side", "-")), e._v.length(), str(e._ek_feet.Left.pos), str(e._ek_feet.Right.pos)])
	await _follow(0.2, "stop", 0.1, Vector3(2.8, 0.9, 1.5))
	print("   stopped within %.2f m, %d more footfalls squaring up, state %s" % [e.global_position.distance_to(p1), e.footfalls - steps0, e.state_name])


func _auto_turn() -> void:
	for a: float in [90.0, -135.0, 180.0]:
		var start_hips := e._hips_yaw
		var steps0 := e.steps_turning
		e.test_face = wrapf(e._yaw + deg_to_rad(a), -PI, PI)
		await _follow(3.0, "turn%d" % int(a), 0.25, Vector3(2.5, 1.6, 2.5))
		print("   turned %.0f: upper body now %.0f off its goal, hips came %.0f round on %d steps, twist max %.0f deg, slip %.3f" % [
			a, rad_to_deg(absf(wrapf(e.test_face - e._yaw, -PI, PI))), rad_to_deg(absf(wrapf(e._hips_yaw - start_hips, -PI, PI))), e.steps_turning - steps0, e.max_twist_seen, e.planted_slip])


func _auto_fire() -> void:
	e.test_aim = Vector3(0, 1.4, 6.0)
	await _follow(1.0, "raise", 0.12, Vector3(2.5, 0.6, 2.8))
	print("   raise %.2f after 1 s" % e._raise)
	_burst = 1.5
	await _follow(1.6, "fire", 0.05, Vector3(-1.6, 0.5, 2.4))
	print("   %d pairs fired" % e.shots)
	e.test_aim = Vector3.INF
	await _follow(1.5, "lower", 0.12, Vector3(2.5, 0.6, 2.8))
	print("   raise %.2f after lowering" % e._raise)


func _auto_hit() -> void:
	_walk(e, [Vector3(0, 0, 6)])
	await _frames(60)
	_hit(e, 50.0, &"Chest")
	await _follow(1.0, "hit", 0.08, Vector3(2.8, 1.0, 1.5))
	print("   after a heavy hit: health %.0f, state %s, stalled then walked on: %s" % [e.health, e.state_name, str(e._v.length() > 0.1)])


func _auto_die() -> void:
	await _frames(30)
	if OS.has_environment("EKWALK"):
		_walk(e, [Vector3(0, 0, 8)])
		await _frames(150)
	_hit(e, 9999.0, &"Chest")
	if OS.has_environment("EKDBG"):
		var sk := e.skeleton
		for i in 24:
			await _frames(15)
			var hy := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Hips")).origin)
			var kl := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("LeftLowerLeg")).origin)
			var kr := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("RightLowerLeg")).origin)
			var hd := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head")).origin)
			var cpb: PhysicalBone3D = e.ragdoll.bones.get(&"Chest")
			var hpb: PhysicalBone3D = e.ragdoll.bones.get(&"Neck")
			if e.ragdoll.active and cpb == null:
				print("keys ", e.ragdoll.bones.keys(), " valid ", is_instance_valid(e.ragdoll))
				return
			if e.ragdoll.active:
				hy = cpb.global_position
				hd = hpb.global_position
			print("    t %.2f stage %d k %.2f tip %.0f rag %s hips %s knees %.2f %.2f head %s eye %.2f" % [e._sd_t, e._sd_stage, e._kneel_k, rad_to_deg(e._tip), e.ragdoll.active, hy.snapped(Vector3.ONE * 0.01), kl.y, kr.y, hd.snapped(Vector3.ONE * 0.01), e._eye_level])
		return
	var side := Vector3(3.0, 1.2, 2.5)
	if OS.has_environment("EKSIDE"):
		var c := OS.get_environment("EKSIDE").split(",")
		side = Vector3(float(c[0]), float(c[1]), float(c[2]))
	await _follow(5.5, "die", float(OS.get_environment("EKEVERY")) if OS.has_environment("EKEVERY") else 0.15, side)
	print("   dead %s, shutdown went over at the end: ragdoll %s, landed %s" % [e.dead, e.ragdoll.active, e._landed])


## (overhaul) Shot to pieces in stages, looked at from the front, the side, the
## back and three-quarters at each stage: the plates gone, what is under them.
func _auto_parts() -> void:
	await _frames(20)
	for stage in (int(OS.get_environment("EKSTAGES")) if OS.has_environment("EKSTAGES") else 5):
		if stage > 0:
			_damage_stage(e)
			await _frames(40)
		var c := e.global_position + Vector3.UP * 1.25
		for v: Array in [["front", Vector3(0, 0.2, 2.6)], ["side", Vector3(2.6, 0.2, 0)], ["back", Vector3(0, 0.3, -2.6)], ["q", Vector3(1.9, 0.5, 1.9)]]:
			await _shot("parts%d_%s" % [stage, v[0]], c, c + (v[1] as Vector3))
		print("   stage %d: health %.0f, parts off %d (%s), debris %d" % [stage, e.health, e.mech.gone_count(),
			", ".join(e.mech.parts.filter(func(p: Dictionary) -> bool: return p.gone).map(func(p: Dictionary) -> String: return String(p.name))), MechDebris.live_count()])


## (fix, 1 Dec) A leg shot off him, walking: what then.
func _auto_legoff() -> void:
	_walk(e, [Vector3(0, 0, 8)])
	await _frames(90)
	var pb: PhysicalBone3D = e.ragdoll.bones[&"LeftLowerLeg"]
	e.hit({collider = pb, position = pb.global_position, direction = Vector3(1, 0, 0), damage = 300.0, impulse = 14.0,
		heavy = true, can_dismember = true, shot_id = 77, weapon = "Shotgun"})
	if not e.gore.hidden_mask:
		e.gore.sever(&"LeftLowerLeg", Vector3(6, 2, 0))
	var sk := e.skeleton
	for i in 16:
		await _frames(15)
		var hp: Vector3 = (e.ragdoll.bones[&"Chest"] as PhysicalBone3D).global_position
		print("    %.2f dead %s rag %s sd %.2f stage %d hips %s pos %s health %.0f mask %d" % [i * 0.25, e.dead, e.ragdoll.active, e._sd_t, e._sd_stage, hp.snapped(Vector3.ONE * 0.01), e.global_position.snapped(Vector3.ONE * 0.01), e.health, e.gore.hidden_mask])
	await _follow(1.0, "legoff", 0.2, Vector3(3.0, 1.0, 1.0))


## (fix) How true the guns point: the angle between each barrel and the line
## from its muzzle to the target, at several targets.
func _auto_aim() -> void:
	for tgt: Vector3 in [Vector3(0, 1.5, 6.0), Vector3(3, 1.5, 4.0), Vector3(-3, 0.6, 3.0), Vector3(0, 1.7, 1.5), Vector3(0, 3.0, 8.0)]:
		e.test_aim = tgt
		e.test_face = atan2(tgt.x - e.global_position.x, tgt.z - e.global_position.z)
		await _frames(150)
		var line := ""
		for side: String in ["Left", "Right"]:
			var mz := e.skeleton.global_transform * e._muzzle_now(side)
			var gd: Vector3 = (e.skeleton.global_basis.orthonormalized() * e._gun_dir_now(side)).normalized()
			var want := (tgt - mz).normalized()
			line += "  %s %.1f deg (miss %.2f m)" % [side, rad_to_deg(gd.angle_to(want)), (mz + gd * mz.distance_to(tgt)).distance_to(tgt)]
		print("   target %s:%s" % [tgt, line])


## (fix) Seen from what he aims at, and from above: both barrels on it.
func _auto_aimview() -> void:
	for tgt: Vector3 in [Vector3(0, 1.5, 4.0), Vector3(2.5, 1.2, 2.0)]:
		e.test_aim = tgt
		e.test_face = atan2(tgt.x - e.global_position.x, tgt.z - e.global_position.z)
		await _frames(150)
		await _shot("aim_from_%d" % int(tgt.x), e.global_position + Vector3.UP * 1.0, tgt)
		await _shot("aim_above_%d" % int(tgt.x), e.global_position + Vector3.UP * 0.9 + (tgt - e.global_position) * 0.25, e.global_position + Vector3(0.0, 4.5, -2.0))


func _auto_crowd() -> void:
	_crowd()
	_walk(e, LAP)
	var t0 := Time.get_ticks_usec()
	var frames := 0
	for i in 240:
		await get_tree().process_frame
		frames += 1
	var ms := (Time.get_ticks_usec() - t0) / 1000.0 / frames
	var slip := e.planted_slip
	for c in crowd:
		slip = maxf(slip, c.planted_slip)
	await _shot("crowd", Vector3(-1, 1, -7), Vector3(-1, 4.5, 3))
	print("   4 walking together: %.2f ms a frame (wall clock), worst foot slip %.3f m" % [ms, slip])
	for c in crowd:
		c.queue_free()
	crowd.clear()


func _auto_trench() -> void:
	e.global_position = TRENCH[0]
	_walk(e, TRENCH)
	var start := e.global_position
	var top := 0.0
	var t := 0.0
	var k := 0
	while t < 24.0 and int(e.get_meta(&"route_i", 0)) < 2:
		await get_tree().process_frame
		t += get_process_delta_time()
		top = maxf(top, e.global_position.y)
		if render and fmod(t, 1.5) < get_process_delta_time():
			var at := e.global_position + Vector3.UP
			await _shot("trench_%02d" % k, at, at + Vector3(-0.2, 3.2, 2.8))
			k += 1
	print("   through the trench: out at the far end %s after %.1f s (%.1f m), up the step to %.2f m, slip %.3f" % [str(int(e.get_meta(&"route_i", 0)) >= 2), t, e.global_position.distance_to(start), top, e.planted_slip])
