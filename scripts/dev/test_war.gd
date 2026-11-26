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
	FrontWar.auto_attacks = false             # the attacks are their own section, below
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
	var overdue: int = war._refill_due.filter(func(e: Array) -> bool: return float(e[1]) + 10.0 < war._clock).size()
	_check(overdue == 0 and (war.dead.light + war.dead.dark == 0 or war.refills > 0 or not war._refill_due.is_empty()), "a dead man's place on the step is taken again (refills %d, waiting %d, overdue %d)" % [war.refills, war._refill_due.size(), overdue])
	_check(game.kills == 0 and game.war_deaths > 0, "the war's dead are not the player's kills (kills %d, the war's %d)" % [game.kills, game.war_deaths])
	if not "noattack" in OS.get_cmdline_user_args():
		for sd: StringName in [&"dark", &"light"]:
			await _attack(war, m, sd)
		await _field(war, m, pl)
	print("WAR: %d failed" % failed)
	get_tree().quit()


## Phase 3: one side over the top at the other.
func _attack(war: FrontWar, m: FrontMaze, sd: StringName) -> void:
	print("-- attack: %s" % sd)
	Clown.friendly_hits = 0
	var r := war.launch_attack(sd)
	_check(r.ok, "the %s go over the top (%s)" % [sd, r.get("why", "")])
	if not r.ok:
		return
	var a: Dictionary = r.attack
	var men: Array = a.men
	var belt := war._front_belt(sd)
	var band: Vector2 = m.belt_band(belt)
	var beyond := 0
	for c: Clown in men:
		var z := c.global_position.z
		if (sd == &"light" and z < band.x) or (sd == &"dark" and z > band.y):
			beyond += 1
	_check(men.size() == FrontWar.WAVE and beyond == men.size(), "a wave of %d out in No Man's Land beyond their own wire (%d/%d)" % [FrontWar.WAVE, beyond, men.size()])
	var shot_down := 0
	var counted := {}
	var hunted := 0
	var seen_hunt := {}
	for f in 60 * 100:
		await get_tree().physics_frame
		if f % 30 == 0:
			for c: Clown in men:
				if not is_instance_valid(c):
					continue
				if c.dead and not counted.has(c):
					counted[c] = true
					var by: Variant = c.last_shooter
					if by != null and is_instance_valid(by) and by is Clown and (by as Clown).side != sd:
						shot_down += 1
				var b := c.get_node_or_null("Brain") as ClownBrain
				if b and not c.dead and b.mind == ClownBrain.Mind.HUNT and b.foe is Clown and not seen_hunt.has(c):
					seen_hunt[c] = true
					hunted += 1
		if a.over:
			break
	var prog: Array = []
	for c: Clown in men:
		if is_instance_valid(c):
			var d := c.get_node_or_null("Duty") as BattleDuty
			if d:
				prog.append(d.progress)
	prog.sort()
	var best: float = prog.back() if not prog.is_empty() else 0.0
	var med: float = prog[prog.size() / 2] if not prog.is_empty() else 0.0
	print("   %s attack: %d men; progress best %.0f m, median %.0f m; %d down (%d by the other side's fire); %d into their trench; %d fought men up close; friendly hits %d" % [
		sd, men.size(), best, med, a.killed, shot_down, a.reached, hunted, Clown.friendly_hits])
	print("   %s" % war.summary())
	_check(best > 30.0 and med > 12.0, "they cross the field (best %.0f m, median %.0f m)" % [best, med])
	_check(shot_down >= 2, "the other side's fire cuts them down (%d)" % shot_down)
	_check(a.reached > 0 or a.killed == men.size() or hunted > 0, "it ends in their trench, in a fight with them, or with all of them dead")
	_check(Clown.friendly_hits == 0, "nobody's round hurts his own side")


## (26 Nov, Andrew: "I didn't see any soldiers attempting to fight on no man's
## land at all when I was out there") The player out in the middle of the
## field, both sides going over beside him: they fight each other near him,
## and the waves do not turn on him unless he is close or has shot at them.
func _field(war: FrontWar, m: FrontMaze, pl: FpsPlayer) -> void:
	print("-- the player out in No Man's Land")
	var z_theirs := float(m.their_row0 + TrenchMaze.GRID_D) * m.cell
	var z_ours := float(m.our_row0) * m.cell
	var at := Vector3(m.w * m.cell * 0.5, 0, (z_theirs + z_ours) * 0.5)
	for c: Vector2i in m.route:
		var q := m.cell_center(c)
		if m.top_cells.has(c) and absf(q.z - at.z) < absf(at.z - (z_theirs + z_ours) * 0.5) + 0.01 + 3.0:
			at = q
			break
	at.y = m.ground_height(at.x, at.z) + 0.1
	pl.global_position = at
	await get_tree().physics_frame
	var cx := war._frontage_centre()
	var a := war.launch_attack(&"light", FrontWar.WAVE, cx)
	var b := war.launch_attack(&"dark", FrontWar.WAVE, cx)
	_check(a.ok and b.ok, "both sides go over beside him")
	var wave: Array = (a.attack.men if a.ok else []) + (b.attack.men if b.ok else [])
	var most_fighting := 0
	var near_most := 0
	var far_on_me := 0
	var kills_near := 0
	var counted := {}
	for f in 60 * 75:
		await get_tree().physics_frame
		if f % 30 != 0:
			continue
		var fighting := 0
		var near := 0
		for c: Clown in wave:
			if not is_instance_valid(c):
				continue
			var d := c.global_position.distance_to(pl.global_position)
			if c.dead:
				if not counted.has(c) and d < 40.0 and c.war_hit:
					counted[c] = true
					kills_near += 1
				continue
			if d < 35.0:
				near += 1
			var br := c.get_node_or_null("Brain") as ClownBrain
			if br == null:
				continue
			if br.mind == ClownBrain.Mind.HUNT and br.foe is Clown and d < 40.0:
				fighting += 1
			if br.mind == ClownBrain.Mind.HUNT and br.foe == pl and d > 12.0 and br.player_threat <= 0.0 and not br.pinned:
				far_on_me += 1
				var du := c.get_node_or_null("Duty") as BattleDuty
				print("      far on him: %s d %.1f duty %s busy %s hiding %s cover %d unseen %.1f told %s" % [c.side, d, BattleDuty.NAMES[du.kind] if du else "-", br.busy_with_war(), br.hiding, br._cover_state, br._unseen, br.has_meta(&"director_told")])
		most_fighting = maxi(most_fighting, fighting)
		near_most = maxi(near_most, near)
	print("   most men near him at once %d; most fighting each other near him at once %d; men killed by the other side within 40 m %d; wave men hunting him unprovoked from beyond 12 m (samples) %d" % [near_most, most_fighting, kills_near, far_on_me])
	_check(near_most >= 6, "the battle is around him (%d men within 35 m at once)" % near_most)
	_check(most_fighting >= 3, "they fight each other near him (%d at once)" % most_fighting)
	_check(kills_near >= 3, "men die by each other's hands near him (%d)" % kills_near)
	_check(far_on_me == 0, "the waves do not turn on him from afar unprovoked")
