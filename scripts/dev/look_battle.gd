extends Node3D
## Dev (experimental/battle, 25 Nov 2026): the Front by day from the player's
## eye, framed like Andrew's Battlefield 1 reference clip.
##   godot --path . res://scenes/look_battle.tscn -- [tag=x] [seed=N] [light=day|dawn|night] [views=trench,parapet,field,shell,wide,over,assault]
## (the war) over: from our fire step, a light wave going over a few seconds
## after the whistles; assault: the dark coming at the step (run with
## --fixed-fps 10: the wave is given the game-seconds to come on).
## Writes /tmp/battle_<tag>_<view>.png.

var tag := "now"
var light := "day"
var seed_ := 1916
var views := ["trench", "parapet", "field", "shell", "wide"]
var game: Node


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("light="):
			light = a.substr(6)
		elif a.begins_with("seed="):
			seed_ = int(a.substr(5))
		elif a.begins_with("tag="):
			tag = a.substr(4)
		elif a.begins_with("views="):
			views = Array(a.substr(6).split(","))
	_run()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	Engine.set_meta(&"test_save", true)
	FrontVariant.forced = FrontVariant.Kind.BASE
	FrontVariant.forced_light = FrontVariant.light_from_name(light)
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await _frames(1)
	seed(seed_)
	game.rng.seed = seed_
	game.start_run()
	FpsPlayer.god_mode = true
	game.floor_number = 2
	game.next_floor()
	await _frames(5)
	var m: FrontMaze = game.maze as FrontMaze
	if m == null:
		print("BATTLE: not a Front floor")
		get_tree().quit()
		return
	var p: FpsPlayer = game.player
	# keep the director's events running (that is the battle), but nobody shoots the camera
	var head := Vector3.INF
	for r: Dictionary in m.assault_ramps:
		if r.dir.y == -1:
			head = Vector3(r.head.x, 0, r.head.y)
			break
	if "trench" in views:
		var start: Vector3 = p.global_position
		# look along the trench: find the longest open run from the start cell
		var cell := m.cell_of(start)
		var best := Vector2i(1, 0)
		var best_n := 0
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := 0
			while m.open_cells.has(cell + d * (n + 1)) and n < 12:
				n += 1
			if n > best_n:
				best_n = n
				best = d
		var at := m.cell_center(cell + best * maxi(best_n, 1))
		at.y = m.floor_height(at) + 1.2
		_look(p, at)
		await _frames(18)
		_shot("trench")
	if head != Vector3.INF and "parapet" in views:
		var stand := Vector3(head.x, 0, head.z + 1.2)
		stand.y = m.floor_height(stand) + 0.1
		p.global_position = stand
		p.rotation.y = 0.0
		p.camera.rotation.x = deg_to_rad(3.0)
		await _frames(18)
		_shot("parapet")
	var mid := Vector3.INF
	if head != Vector3.INF:
		mid = Vector3(head.x + 3.0, 0, head.z - 22.0)
		mid.y = m.ground_height(mid.x, mid.z) + 0.1
	if mid != Vector3.INF and "field" in views:
		p.global_position = mid
		p.rotation.y = deg_to_rad(18.0)
		p.camera.rotation.x = deg_to_rad(2.0)
		await _frames(18)
		_shot("field")
	if mid != Vector3.INF and "shell" in views:
		p.global_position = mid
		p.rotation.y = 0.0
		p.camera.rotation.x = deg_to_rad(4.0)
		await _frames(10)
		var at := mid + Vector3(-4.0, 0, -24.0)
		at.y = m.ground_height(at.x, at.z)
		Explosion.detonate(m.get_parent(), at, "shell")
		# run with --fixed-fps 30: frames are moments (0.17, 0.5, 1.2, 3.0 s after it lands)
		var marks := {5: "a", 15: "b", 36: "c", 90: "d"}
		for f in 91:
			await get_tree().process_frame
			if marks.has(f):
				_shot("shell_" + marks[f])
	if mid != Vector3.INF and "wide" in views:
		p.global_position = mid + Vector3(0, 0, 10)
		p.global_position.y = m.ground_height(p.global_position.x, p.global_position.z) + 0.1
		p.rotation.y = deg_to_rad(-35.0)
		p.camera.rotation.x = deg_to_rad(6.0)
		await _frames(18)
		_shot("wide")
	if ("over" in views or "assault" in views) and game.front_war:
		var war: FrontWar = game.front_war
		FrontWar.auto_attacks = false
		# a light garrison man's post near the middle: stand beside him on the step
		var w := m.w * m.cell
		var post := Vector3.INF
		for c: Clown in war.garrison.light:
			var d := c.get_node_or_null("Duty") as BattleDuty
			if d and (post == Vector3.INF or absf(d.post.x - w * 0.5) < absf(post.x - w * 0.5)):
				post = d.post
		if post != Vector3.INF:
			# (the wave is put where the player cannot see it appear: send it
			# before the camera turns to the field, as a man would turn to watch)
			if "over" in views:
				p.rotation.y = PI
				await _frames(2)
				war.launch_attack(&"light")
			p.global_position = post + Vector3(1.2, 0.05, 0)
			p.rotation.y = 0.0                       # facing -z: No Man's Land
			p.camera.rotation.x = deg_to_rad(1.5)
			if "over" in views:
				for f in 60:                         # 6 s at --fixed-fps 10
					await get_tree().process_frame
				_shot("over")
			if "assault" in views:
				var r := war.launch_attack(&"dark")
				# (a look only: the render cannot wait out the 20 game-seconds
				# of their walk with 60 brains on the software renderer) the
				# wave put where it would be by then, 25-40 m out from our line
				if r.ok:
					for c: Clown in r.attack.men:
						var at := Vector3(c.global_position.x, 0, post.z - randf_range(25.0, 40.0))
						at.y = m.ground_height(at.x, at.z) + 0.05
						c.global_position = at
				var marks := {12: "assault_a", 40: "assault_b"}   # 1.2 s, 4 s
				for f in 41:
					await get_tree().process_frame
					if marks.has(f):
						_shot(marks[f])
	get_tree().quit()


func _look(p: FpsPlayer, at: Vector3) -> void:
	var eye: Vector3 = p.global_position + Vector3.UP * 1.6
	var d := at - eye
	p.rotation.y = atan2(-d.x, -d.z)
	p.camera.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())


func _shot(view: String) -> void:
	get_viewport().get_texture().get_image().save_png("/tmp/battle_%s_%s.png" % [tag, view])
	print("shot ", view)
