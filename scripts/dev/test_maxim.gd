extends Node
## Headless checks of the Maxim (1 Dec): key 5 hands it over at any time, the belt on the
## gun runs down with the rounds, an empty belt is changed from the spares (and the
## change seats at the right moment), with no spares it is thrown away for the pistol,
## brass falls out of it, the crank flicks on every shot, and the nest gun is a Maxim
## that cycles too.
var _fails := 0

func _ready() -> void:
	_run()


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	var room: Node3D = load("res://scenes/gore_sandbox.tscn").instantiate()
	add_child(room)
	await get_tree().physics_frame
	var p: FpsPlayer = room.player
	var mag: int = FpsPlayer.WEAPONS[FpsPlayer.MAXIM].mag

	# --- key 5, from nothing
	p.maxim_belts = 0
	p.ammo[FpsPlayer.MAXIM] = 0
	var key := InputEventKey.new()
	key.keycode = KEY_5
	key.pressed = true
	p._unhandled_input(key)
	await _frames(60)
	_check(p.weapon == FpsPlayer.MAXIM, "key 5 selects the Maxim")
	_check(p.ammo[FpsPlayer.MAXIM] == mag, "key 5 gives a full belt (%d)" % p.ammo[FpsPlayer.MAXIM])
	_check(p.maxim_belts >= 3, "key 5 gives spare belts (%d)" % p.maxim_belts)
	var mx: MaximGun = p.view._mx
	_check(mx != null and mx.model != null, "the view model has the Maxim built")
	_check(mx != null and mx.crank != null, "the crank is its own part")

	# --- firing: rounds come off the belt, brass falls, the crank moves
	var feeds0 := mx.feeds
	var crank0 := mx.crank.basis
	var crank_moved := false
	for i in 40:
		p.fire()
		await get_tree().physics_frame
		if not mx.crank.basis.is_equal_approx(crank0):
			crank_moved = true
	var fired := mag - int(p.ammo[FpsPlayer.MAXIM])
	_check(fired >= 5, "holding the trigger fires (%d rounds)" % fired)
	_check(mx.feeds - feeds0 == fired, "every round is pulled off the belt (%d / %d)" % [mx.feeds - feeds0, fired])
	_check(mx.rounds == p.ammo[FpsPlayer.MAXIM], "the belt on the gun shows the rounds left (%d)" % mx.rounds)
	_check(crank_moved, "the crank flicks as it fires")
	await _frames(20)
	_check(mx.cases_dropped > 0, "brass falls out of it (%d)" % mx.cases_dropped)

	# --- a short belt shows only what is left
	p.ammo[FpsPlayer.MAXIM] = 3
	p._update_label()
	await _frames(3)
	var shown := 0
	for c in mx._belt.get_children():
		if c.visible and c != mx._tab and not (c in mx._empties):
			shown += 1
	_check(shown <= 3 + MaximGun.TAIL + 1, "a nearly empty belt is short on the gun (%d pockets)" % shown)

	# --- the belt runs out: the next pull changes it
	p.ammo[FpsPlayer.MAXIM] = 0
	p.maxim_belts = 2
	await _frames(15)
	p.fire()
	await _frames(2)
	_check(p.view.reloading(), "an empty belt starts a belt change")
	var seated_at := -1.0
	var t0 := Time.get_ticks_msec()
	for i in 300:
		await get_tree().physics_frame
		if seated_at < 0.0 and p.ammo[FpsPlayer.MAXIM] > 0:
			seated_at = p.view._reload_t
	_check(p.ammo[FpsPlayer.MAXIM] == mag, "the new belt is full (%d)" % p.ammo[FpsPlayer.MAXIM])
	_check(p.maxim_belts == 1, "a spare belt was used (%d left)" % p.maxim_belts)
	_check(seated_at > 3.0 and seated_at < 3.6, "the belt seats after the crank is hauled (%.2f s into the change)" % seated_at)
	_check(not p.view.reloading(), "the change finishes")
	_check(mx.belt_new < 0.0 and mx.belt_off == 0.0 and mx.crank_haul == 0.0, "the belt and crank are back at rest")
	_check(mx.feeds_since_load == 0, "a fresh belt has no empties out of the left yet")
	var _unused := t0

	# --- no spares left: the empty gun is thrown away
	p.ammo[FpsPlayer.MAXIM] = 0
	p.maxim_belts = 0
	await _frames(15)
	p.fire()
	await _frames(40)
	_check(p.weapon == FpsPlayer.PISTOL, "with no belts left the Maxim goes for the pistol")

	# --- the nest gun
	var mg := MountedGun.new()
	room.add_child(mg)
	mg.global_position = Vector3(0, 0, -4)
	await _frames(2)
	_check(mg.maxim != null and mg.maxim.model != null, "the nest gun is a Maxim")
	_check(mg.maxim != null and mg.maxim.ammo_box, "the nest has its ammo box")
	var f0 := mg.maxim.feeds
	mg.cycle()
	_check(mg.maxim.feeds == f0 + 1, "the nest gun pulls its belt when it fires")

	print("test_maxim: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit()
