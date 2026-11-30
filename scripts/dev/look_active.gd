extends Node3D
## (Phase A) Film the active ragdoll's hit reactions: a soldier aiming takes a round
## to the head, to the chest, to the right forearm (one each, a soldier apiece), seen
## three-quarter from the front at 0, 80, 160, 300, 600 and 1000 ms.
##   godot --path . res://scenes/look_active.tscn   -> /tmp/active_<ms>.png

var men: Array[Clown] = []
var acts: Array[ClownActive] = []


func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.12, 0.12, 0.14)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.45, 0.5)
	e.ambient_light_energy = 0.9
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_energy = 1.3
	add_child(sun)
	var floor_ := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(30, 0.2, 30)
	cs.shape = bs
	floor_.add_child(cs)
	floor_.position.y = -0.1
	add_child(floor_)
	var fm := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	fm.mesh = pm
	add_child(fm)
	_run()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	seed(7)
	for i in 3:
		var c := Clown.new()
		c.body = "witzsoldat"
		c.look = "witzsoldat_dark"
		add_child(c)
		c.global_position = Vector3(-1.6 + 1.6 * i, 0, 0)
		c.give_rifle()
		c.always_pose = true
		c.set_process(true)
		men.append(c)
	await _frames(15)
	for c in men:
		c.aim_amount = 1.0
		c.aim_point = c.global_position + c.global_basis.z * 8.0 + Vector3.UP * 1.3
	await _frames(40)
	for c in men:
		var a := ClownActive.new()
		c.add_child(a)
		a.setup(c)
		a.start()
		acts.append(a)
	await _frames(45)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 40
	cam.position = Vector3(3.2, 1.5, 5.2)
	cam.look_at(Vector3(0, 1.1, 0))
	await _shot(0)
	var spec := [[&"Neck", 2.0], [&"Chest", 3.0], [&"RightLowerArm", 1.5]]
	for i in 3:
		var pb: PhysicalBone3D = men[i].ragdoll.bones[spec[i][0]]
		acts[i].hurt(spec[i][0], -men[i].global_basis.z * float(spec[i][1]), pb.global_position + Vector3.UP * 0.05 + men[i].global_basis.x * 0.06, 0.85)
	var at := 0
	for ms: int in [80, 160, 300, 600, 1000]:
		await _frames(int((ms - at) * 0.06))
		at = ms
		await _shot(ms)
	get_tree().quit()


func _shot(ms: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/active_%04d.png" % ms)
