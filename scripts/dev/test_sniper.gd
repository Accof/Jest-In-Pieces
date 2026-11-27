extends Node
## The Observation Tree (SniperTree): a bot climbs in, takes the rifle and
## works the named targets with real flying rounds (leading, holding over for
## the drop, breath held). [-- render] saves /tmp/sniper_*.png (needs a GPU).
##   godot --headless --fixed-fps 60 --path . res://scenes/test_sniper.tscn
var failed := 0
var game: Node
var rewards := 0
var render := false


func _check(ok: bool, what: String) -> void:
	print(("   ok    " if ok else "   FAIL  ") + what)
	if not ok:
		failed += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		_take_reward()


func _ready() -> void:
	render = "render" in OS.get_cmdline_user_args()
	_run()


func _run() -> void:
	print("-- the observation tree")
	Engine.set_meta(&"test_save", true)
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await _frames(1)
	game.start_run()
	FpsPlayer.god_mode = true
	await _frames(3)
	var p: FpsPlayer = game.player
	for c in game.clowns:
		c.process_mode = Node.PROCESS_MODE_DISABLED
	var env_before: Environment = game._world_env.environment
	var doors := get_tree().get_nodes_in_group(&"event_doors").filter(func(d): return not d.is_exit)
	_check(not doors.is_empty(), "a door on the floor")
	if doors.is_empty():
		print("SNIPER: %d failed" % failed)
		get_tree().quit()
		return
	var d: EventDoor = doors[0]
	d.used = false
	d.set_kind("sniper_tree")
	p.global_position = d.global_position + d.global_basis.z * 0.9
	game.events.enter(d)
	await get_tree().create_timer(1.3).timeout
	var room := game.events.room as SniperTree
	_check(room != null, "the door leads to the observation tree")
	if room == null:
		print("SNIPER: %d failed" % failed)
		get_tree().quit()
		return
	_check(game._world_env.environment != env_before, "dawn over the field (not the bunker's dark)")
	_check(room.named.size() == 4 and room.named.has("officer") and room.named.officer is Zornhauptmann, "the officer (a Zornhauptmann), the Maxim's crew, their sniper (the runner comes later)")
	_check(p.global_position.y > room.global_position.y + SniperTree.PLAT - 0.2, "the player up in the tree")
	var rifle := room.rifle
	# Z at the rifle with a pistol in hand (it can't aim on its own): the scope comes up and stays, Z again lets it go
	p.select_weapon(0)
	await _frames(10)
	rifle.use(p)
	await _frames(5)
	_key(KEY_Z)
	await _frames(40)
	var z_on := rifle.zoom > 0.9
	_key(KEY_Z)
	await _frames(40)
	_check(z_on and rifle.zoom < 0.1, "Z scopes in at the rifle and Z again lets it go, a pistol in hand (zoom on %s)" % z_on)
	rifle.hold_scope = true
	rifle.hold_breath = false
	await _frames(30)
	_check(p.mount == rifle and rifle.zoom > 0.9, "at the rifle, through the glass")
	if render:
		rifle.hold_scope = false
		rifle.yaw = 0.0
		rifle.pitch = deg_to_rad(-0.8)
		await _frames(40)
		await _shot("wide")
		rifle.hold_scope = true
		_aim(room, rifle, p, room.named.gunner)
		await _frames(40)
		await _shot("scope_mg")
		_aim(room, rifle, p, room.named.officer)
		await _frames(10)
		await _shot("scope_officer")
		if "views" in OS.get_cmdline_user_args():
			get_tree().quit()
			return
	# --- the bot works them ---------------------------------------------------
	var hits := {}
	var shots := 0
	var t := 0.0
	var mg_kills_before_silent := 0
	var exposed_seen := {}
	var glints := 0
	var was_glint := false
	var last_shot := -9.0
	var opened_at := -1.0
	var aimed := [""]
	rifle.round_landed.connect(func(h: Dictionary) -> void:
		var what := "nothing"
		if not h.is_empty():
			var c: Object = h.collider
			what = ("%s of %s" % [c.name, _role_of(c.get_meta(&"clown"))]) if c is PhysicalBone3D and c.has_meta(&"clown") else "%s y %.2f z %.1f" % [c.name, room.to_local(h.position).y, room.to_local(h.position).z]
		print("      round at %s -> %s" % [aimed[0], what]))
	var w0 := Time.get_ticks_msec()
	var next_tick := 10.0
	while t < 200.0:
		await get_tree().physics_frame
		_take_reward()
		t += 1.0 / 60.0
		if t >= next_tick:
			next_tick += 10.0
			print("      t %.0f s (wall %.0f s), shots %d, named down %d" % [t, (Time.get_ticks_msec() - w0) / 1000.0, shots, room.named_dead.size()])
		if room._glint.visible and not was_glint:
			glints += 1
		was_glint = room._glint.visible
		for r: String in room.named.keys():
			var c: Clown = room.named[r]
			if is_instance_valid(c) and not c.dead:
				var f := c.get_node("Brain") as SniperFigure
				if (f.exposed or (r in ["gunner", "loader"])) and _sees(room, rifle, p, c):
					exposed_seen[r] = true
		if not room._gun_silent():
			for c: Clown in room._chargers:
				if is_instance_valid(c) and c.dead and c.death.get("weapon", "") == "Maxim" and not c.has_meta(&"counted"):
					c.set_meta(&"counted", true)
					mg_kills_before_silent += 1
		if room._opened and opened_at < 0.0:
			opened_at = t
		if room.named_dead.size() >= 5 or t > 200.0:
			break
		if t < 24.0 or t - last_shot < 2.6 or rifle._bolt > 0.0:
			continue                             # the first wave goes over before the bot fires: the gun at work
		# the target: their sniper at the glass first, then the gun's crew, the officer when he shows, the runner in the open
		var target: Clown = null
		for r: String in ["sniper", "gunner", "loader", "officer", "runner"]:
			var c: Clown = room.named.get(r)
			if c == null or not is_instance_valid(c) or c.dead:
				continue
			var f := c.get_node("Brain") as SniperFigure
			if r == "sniper" and not f.aiming:
				continue
			if r in ["officer", "runner"] and not f.exposed:
				continue
			if not _sees(room, rifle, p, c):
				continue
			target = c
			break
		if target == null:
			continue
		# lay on him, hold the breath, settle, lay again (he may have moved), fire, breathe
		_aim(room, rifle, p, target)
		rifle.hold_breath = true
		await _frames(42)
		if not is_instance_valid(target) or target.dead:
			rifle.hold_breath = false
			continue
		_aim(room, rifle, p, target)
		aimed[0] = "%s (%.0f m, head y %.2f, moving %.1f)" % [(target.get_node("Brain") as SniperFigure).role, p.camera.global_position.distance_to(target.global_position), room.to_local(target.bone_body(&"Neck").global_position).y, target.velocity.length()]
		await _frames(2)
		rifle.trigger()
		rifle.hold_breath = false
		shots += 1
		t += 44.0 / 60.0
		last_shot = t
	var patient_unseen := room.ranging < 0
	var named_got := room.named_dead.size()
	var opened := room._opened
	# then give the tree away on purpose: rounds into the field, fast
	print("      patient phase over at t %.0f s (wall %.0f s)" % [t, (Time.get_ticks_msec() - w0) / 1000.0])
	for k in 8:
		rifle.yaw = randf_range(-0.2, 0.2)
		rifle.pitch = deg_to_rad(-3.0)
		await _frames(2)
		rifle.trigger()
		while rifle._bolt > 0.0:
			await get_tree().physics_frame
			_take_reward()
		await _frames(8)
	for k in 60 * 25:
		await get_tree().physics_frame
		_take_reward()
		if room.shells >= 2:
			break
	var ranged := room.ranging >= 0
	print("   %d shots in %.0f s; named down: %s; extras %d; exposure peak -> ranging %d, shells %d; their sniper's glints %d, rounds %d; waves %d, Maxim kills on ours while manned %d, ours into their trench %d" % [
		shots, t, room.named_dead.keys(), room.extras, room.ranging, room.shells, glints, room.sniper_shots, room.waves, mg_kills_before_silent, room.through])
	print("   seen exposed: %s" % str(exposed_seen.keys()))
	_check(exposed_seen.has("officer") and exposed_seen.has("gunner") and exposed_seen.has("sniper"), "the officer, the gunner and their sniper show themselves to the tree")
	_check(named_got >= 4, "the named targets come down to flying rounds, a shot at a time (%d of 5)" % named_got)
	_check(patient_unseen, "shooting patiently, the tree is never given away")
	_check(opened or named_got < 5, "with all five down the hatch opens")
	_check(glints > 0 or room.named_dead.has("sniper") and room.sniper_shots == 0, "their sniper glints before he fires (%d)" % glints)
	_check(room.waves >= 1 and mg_kills_before_silent >= 1, "ours go over and their Maxim cuts them down while it is manned")
	_check(ranged and room.shells >= 1, "shooting fast gives the tree away: their guns range on it")
	_check(room._opened and not room.exit_door.locked, "the hatch is open")
	if render:
		await _shot("end")
	game.events.leave()
	await get_tree().create_timer(1.5).timeout
	_check(game._world_env.environment == env_before, "back down: the bunker's own light")
	print("SNIPER: %d failed" % failed)
	get_tree().quit()


## Can the rifle's eye see the man's head?
func _sees(room: SniperTree, rifle: SniperRifle, p: FpsPlayer, c: Clown) -> bool:
	var head := c.bone_body(&"Neck")
	if head == null:
		return false
	var q := PhysicsRayQueryParameters3D.create(p.camera.global_position, head.global_position, 1)
	q.exclude = [rifle.get_rid()]
	return room.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Lay the rifle: on the head, led for his movement over the flight, held
## over (or under) for the drop at that range.
func _aim(room: SniperTree, rifle: SniperRifle, p: FpsPlayer, c: Clown) -> void:
	var head := c.bone_body(&"Neck").global_position + Vector3.UP * 0.05
	var cam := p.camera.global_position
	var dist := cam.distance_to(head)
	var tof := dist / SniperRifle.MUZZLE_V
	var lead := c.velocity * tof
	var g := SniperRifle.GRAVITY
	var v := SniperRifle.MUZZLE_V
	var off := g * dist / (2.0 * v * v) * (rifle.zero_at - dist)      # where the round is against the line at that range
	var aim := head + lead - Vector3.UP * off
	var dir := (aim - cam).normalized()
	var base := rifle.global_basis.get_euler().y
	rifle.yaw = clampf(wrapf(atan2(-dir.x, -dir.z) - base, -PI, PI), -rifle.traverse, rifle.traverse)
	rifle.pitch = clampf(asin(dir.y), rifle.elevation.x, rifle.elevation.y)


func _shot(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/sniper_%s.png" % name_)
	print("   saved /tmp/sniper_%s.png" % name_)


func _role_of(c: Variant) -> String:
	if not is_instance_valid(c):
		return "?"
	var b: Node = (c as Node).get_node_or_null("Brain")
	return str(b.role) if b is SniperFigure else (c as Node).name


## The tree pays out an upgrade when the targets are down; the choice pauses the game, so take the first.
func _take_reward() -> void:
	if game.state == game.State.UPGRADE:
		rewards += 1
		game._pick_upgrade(0)


func _key(k: Key) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.physical_keycode = k
		ev.pressed = down
		Input.parse_input_event(ev)
		await get_tree().physics_frame
