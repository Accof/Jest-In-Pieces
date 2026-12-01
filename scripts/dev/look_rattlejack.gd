extends "res://scripts/dev/look_anatomy.gd"
## (1 Dec) The Rattlejack's German model: standing with his Lewis gun, from the
## front, the side and behind; his face close; the helmet shot off; a leg off.
##   godot --rendering-method forward_plus res://scenes/look_rattlejack.tscn -- --light=trench --tag=a
## Writes /tmp/rj_<tag>_<view>.png


func _snap(view: String, at: Vector3, from: Vector3) -> void:
	cam.global_position = from
	cam.look_at(at)
	for i in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/rj_%s_%s.png" % [tag, view])


func _run() -> void:
	var r := Rattlejack.new()
	add_child(r)
	r.global_position = Vector3.ZERO
	c = r
	for i in 40:
		await get_tree().physics_frame
	var mid := Vector3(0, 1.0, 0)
	await _snap("1_front", mid, Vector3(0.3, 1.25, 3.0))
	await _snap("2_side", mid, Vector3(3.0, 1.25, 0.2))
	await _snap("3_back", mid, Vector3(-0.4, 1.3, -3.0))
	var head := _bone(&"Head") + Vector3.UP * 0.05
	await _snap("4_face", head, head + Vector3(0.12, 0.02, 0.75))
	r.knock_off_helmet(Vector3(1, 0.6, 0), head + Vector3.UP * 0.1)
	for i in 40:
		await get_tree().physics_frame
	await _snap("5_no_helmet", head, head + Vector3(0.35, 0.15, 0.6))
	r.gore.sever(&"LeftLowerLeg", Vector3(0.5, 0.3, 1.0))
	r.gore.sever(&"RightLowerArm", Vector3(-0.5, 0.3, 1.0))
	for i in 90:
		await get_tree().physics_frame
	await _snap("6_limbs_off", mid, Vector3(0.6, 1.2, 2.2))
	print("RJ done")
	get_tree().quit()
