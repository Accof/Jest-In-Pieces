extends Node
## Records what the player hears while firing one shot after another, in real
## time (a recorder on the master bus; the game runs at its own pace). Prints
## the time of every discharge, so /tmp/shots.wav can be checked for a bang at
## each.   godot --headless --path . res://scenes/rec_shots.tscn
var frame := 0


func _physics_process(_d: float) -> void:
	frame += 1


func _ready() -> void:
	_run()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	var rec := AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, rec)
	rec.set_recording_active(true)
	var t0 := Time.get_ticks_usec()
	var room: Node3D = load("res://scenes/gore_sandbox.tscn").instantiate()
	add_child(room)
	await get_tree().physics_frame
	for n in room.get_children():
		if n is ExplosiveBarrel:
			n.queue_free()
	var p: FpsPlayer = room.player
	var clowns: Array = room.clowns
	var clean := "clean" in OS.get_cmdline_user_args()
	for i in clowns.size():
		(clowns[i] as Node3D).global_position = Vector3(-2.0 + i * 1.0, 0, -4.0 - (i % 2))
		if clean:
			(clowns[i] as Node).queue_free()
	if clean:
		clowns = []
	p.global_position = Vector3(0, 0.05, 1.5)
	p.rotation.y = 0.0
	await _frames(40)
	for wpn: int in [FpsPlayer.REVOLVER, FpsPlayer.TRENCH]:
		p.select_weapon(wpn)
		await _frames(60)
		p.ammo[wpn] = FpsPlayer.WEAPONS[wpn].mag
		print("WEAPON %s at frame %d t %.3f" % [FpsPlayer.WEAPONS[wpn].name, frame, (Time.get_ticks_usec() - t0) / 1e6])
		var click_every := 9          # a fast finger: ~6.7 clicks a second
		var shots := 0
		var t := 0
		while shots < 5 and t < 600:
			if t % click_every == 0:
				# a click on whoever is left standing
				for c: Clown in clowns:
					if is_instance_valid(c) and not c.dead:
						p.camera.look_at(c.ragdoll.bones[&"Chest"].global_position if randf() < 0.6 else c.ragdoll.bones[&"Neck"].global_position)
						break
				if clowns.is_empty():
					p.camera.rotation = Vector3(0.3, 0, 0)
				p.fire()
				print("CLICK t %.3f" % ((Time.get_ticks_usec() - t0) / 1e6))
			var a0: int = p.ammo[wpn]
			await get_tree().physics_frame
			t += 1
			if p.ammo[wpn] < a0:
				shots += 1
				print("SHOT %d frame %d t %.3f" % [shots, frame, (Time.get_ticks_usec() - t0) / 1e6])
				var st := []
				for ch in p.get_children():
					if ch is AudioStreamPlayer:
						st.append("%s%s@%.2f" % ["P" if ch.playing else "-", str(ch.volume_db), ch.get_playback_position()])
				print("   players: ", st)
		await _frames(90)
	print("END frame %d t %.3f" % [frame, (Time.get_ticks_usec() - t0) / 1e6])
	rec.set_recording_active(false)
	rec.get_recording().save_to_wav("/tmp/shots.wav")
	get_tree().quit()
