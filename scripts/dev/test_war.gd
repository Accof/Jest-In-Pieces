extends Node
## (experimental/battle, Phase 2) The war on the Front: the light hold our
## network, the dark theirs; both fire trenches manned; real rounds across No
## Man's Land; men die on both sides by the other side's fire; the lines
## hold; the gaps are filled; the guns work over real men.
##   godot --headless --fixed-fps 60 --path . res://scenes/test_war.tscn [-- seconds=90]
var failed := 0
var game: Node


func _check(ok: bool, what: String) -> void:
	print(("   ok    " if ok else "   FAIL  ") + what)
	if not ok:
		failed += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	_run()


func _run() -> void:
	var secs := 90
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seconds="):
			secs = int(a.substr(8))
	print("-- war")
	Engine.set_meta(&"test_save", true)
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await _frames(1)
	seed(1916)
	game.rng.seed = 1916
	game.start_run()
	FpsPlayer.god_mode = true
	game.floor_number = 2
	game.next_floor()
	await _frames(3)
	var m := game.maze as FrontMaze
	var war := game.front_war as FrontWar
	_check(m != null and war != null, "the Front has its war")
	if war == null:
		print("WAR: %d failed" % failed)
		get_tree().quit()
		return
	var pl: FpsPlayer = game.player
	pl.set_physics_process(false)
	Clown.friendly_hits = 0
	# who is where
	var wrong := 0
	var specials_light := 0
	var n := {light = 0, dark = 0, none = 0}
	for c: Clown in game.clowns:
		if c.side == &"":
			n.none += 1
			continue
		n[String(c.side)] += 1
		if c.side != FrontWar.side_at(m, c.global_position):
			wrong += 1
		if c.side == &"light" and (c.body != "witzsoldat" or c.look != "witzsoldat"):
			specials_light += 1
	print("   men: light %d, dark %d, no side %d; light garrison %d, dark garrison %d; light guns %d" % [n.light, n.dark, n.none, war.garrison.light.size(), war.garrison.dark.size(), war.light_nests.size()])
	_check(n.light > 0 and n.dark > 0 and n.none == 0, "every man on the Front has a side, both sides there")
	_check(wrong == 0, "the light are on our ground, the dark on theirs")
	_check(specials_light == 0, "the light are all light WitzSoldats (the specials are theirs)")
	_check(war.garrison.light.size() >= FrontWar.GARRISON - 1 and war.garrison.dark.size() >= FrontWar.GARRISON - 1, "both fire trenches manned (%d a side)" % FrontWar.GARRISON)
	_check(war.light_nests.size() == FrontWar.LIGHT_NESTS, "the light have their own Maxim")
	# the fight
	var z_theirs := float(m.their_row0 + TrenchMaze.GRID_D) * m.cell
	var z_ours := float(m.our_row0) * m.cell
	var strayed := 0
	var t0 := Time.get_ticks_msec()
	for f in 60 * secs:
		await get_tree().physics_frame
		if f % 60 == 0:
			for sd: String in ["light", "dark"]:
				for c: Clown in war.garrison[sd]:
					if not is_instance_valid(c) or c.dead:
						continue
					# a fire-step man out in No Man's Land has left the line
					if c.global_position.z > z_theirs + 3.0 and c.global_position.z < z_ours - 3.0:
						strayed += 1
		if f % (60 * 30) == 0 and f > 0:
			print("   %ds: %s" % [f / 60, war.summary()])
	var wall := (Time.get_ticks_msec() - t0) / 1000.0
	var shots := {light = 0, dark = 0}
	var hits := {light = 0, dark = 0}
	for c: Clown in game.clowns:
		if not is_instance_valid(c) or c.side == &"":
			continue
		var d := c.get_node_or_null("Duty") as BattleDuty
		if d:
			shots[String(c.side)] += d.war_shots
			hits[String(c.side)] += d.war_hits
	var mg_men := 0
	var mg_engaged := 0
	for mg: FrontMg in war.light_nests + (game.threats as FrontThreats).nests:
		mg_men += mg.hits_on_men
		mg_engaged += mg.engaged
	print("   %s" % war.summary())
	print("   fire-step rounds at men: light %d (hits %d), dark %d (hits %d); guns: %d bursts on men, %d rounds into men; strayed %d; friendly hits %d; %.0f s of war in %.0f s" % [
		shots.light, hits.light, shots.dark, hits.dark, mg_engaged, mg_men, strayed, Clown.friendly_hits, secs, wall])
	_check(shots.light > 0 and shots.dark > 0, "both lines fire real rounds at the other")
	_check(hits.light + hits.dark > 0, "and some find a man")
	_check(war.killed_by_other.light + war.killed_by_other.dark >= 2, "men die on both sides' account by the other's fire (%d)" % (war.killed_by_other.light + war.killed_by_other.dark))
	_check(mg_engaged > 0, "the guns work over men of the other side")
	_check(Clown.friendly_hits == 0, "nobody's round hurts his own side")
	_check(strayed == 0, "the lines hold: no fire-step man goes out into No Man's Land")
	_check(war.dead.light + war.dead.dark == 0 or war.refills > 0 or secs < 60, "a dead man's place on the step is taken again")
	print("WAR: %d failed" % failed)
	get_tree().quit()
