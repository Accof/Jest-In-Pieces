class_name FrontWar
extends Node3D
## The war on the Drowned Front (experimental/battle, Phase 2, 26 Nov 2026).
##
## Andrew: "I land up in a trench occupied by enemies. On the other side of no
## man's land are more trenches and enemies. It doesn't make sense ... We need
## an ongoing real battle, whereby I am enemy to all, but 2 sides are also
## enemies to one another." Two armies, both against the player:
##   LIGHT  our network (where the player starts): light WitzSoldats, every
##          role by kit and job (riflemen, clubmen, a Maxim crew) - no light
##          officer, gunner or clockwork man until Andrew makes white ones;
##   DARK   their network: dark WitzSoldats and every special.
##
## What this node does (the men themselves fight by their own brains and
## duties - ClownBrain's foe, BattleDuty's FRONTLINE):
##  - mans both fire trenches: GARRISON riflemen a side on fire steps, spaced
##    along the line, each on a FRONTLINE duty facing the other side; they
##    shoot real rounds at whoever of the other side shows over the parapet;
##  - keeps them manned: a dead man's place is taken again after a while by a
##    man put on a fire step the player cannot see, up to a pool per side;
##  - gives the light a Maxim of its own on our parapet (LIGHT_NESTS);
##  - points every gun with a side at real men of the other side it can see
##    (FrontMg.engage), when it is not busy with the player.
## NO_WAR in the environment (or the maze knob war=false) turns it all off:
## the Front as it was.

const GARRISON := 7                  ## riflemen a side on the fire steps
const POOL := 36                     ## men a side the war may put in over a floor
const REFILL_AFTER := Vector2(14.0, 32.0)    ## s before a dead man's place is taken again
const SPACING := 3.5                 ## m between garrison posts along the line
const LIGHT_NESTS := 1
const GUN_LOOK_EVERY := 1.6          ## s between a gun's looks for a man to work over
const TICK := 0.5

var maze: FrontMaze
var player: FpsPlayer
var game: Node
var director: FrontDirector
var threats: FrontThreats
var light_nests: Array[FrontMg] = []
var _rng := RandomNumberGenerator.new()

## tests / the overlay
var garrison := {light = [], dark = []}      ## the men on the fire steps (Clown)
var put_in := {light = 0, dark = 0}          ## men the war has put in
var dead := {light = 0, dark = 0}            ## of the war's men
var killed_by_other := {light = 0, dark = 0} ## any man of that side killed by the other side's round
var refills := 0
var _refill_due: Array = []                  ## [side, time]
var _clock := 0.0
var _tick := 0.0
var _gun_t := {}
var _counted := {}


static func enabled_for(m: FrontMaze) -> bool:
	return not OS.has_environment("NO_WAR") and bool(m.knobs.get("war", true))


## Whose ground `pos` is: ours (the light) behind the middle of No Man's
## Land, theirs (the dark) beyond it.
static func side_at(m: FrontMaze, pos: Vector3) -> StringName:
	var z_theirs := float(m.their_row0 + TrenchMaze.GRID_D) * m.cell
	var z_ours := float(m.our_row0) * m.cell
	return &"light" if pos.z > (z_theirs + z_ours) * 0.5 else &"dark"


func setup(m: FrontMaze, p: FpsPlayer, g: Node, d: FrontDirector, t: FrontThreats, seed_: int) -> void:
	maze = m
	player = p
	game = g
	director = d
	threats = t
	_rng.seed = seed_
	# the light's own gun on our parapet
	for site: Dictionary in threats.nest_sites(false, _rng):
		if light_nests.size() >= LIGHT_NESTS:
			break
		if site.at.distance_to(player.global_position) < 20.0:
			continue
		var mg := FrontMg.new()
		mg.name = "LightMG%d" % light_nests.size()
		add_child(mg)
		mg.setup(m, p, site.at, site.facing, _rng.randi())
		mg.side = &"light"
		var gunner := _soldier(&"light")
		if gunner:
			gunner.global_position = site.stand
			gunner.rotation.y = atan2(site.facing.x, site.facing.z)
			mg.set_gunner(gunner)
		light_nests.append(mg)
	for sd: StringName in [&"light", &"dark"]:
		for b: Dictionary in _bays(sd, GARRISON, false):
			_man_bay(sd, b)


func _soldier(sd: StringName) -> Clown:
	if director == null or not director.spawn_soldier_side.is_valid():
		return null
	var c: Clown = director.spawn_soldier_side.call(sd)
	if c:
		put_in[String(sd)] += 1
	return c


## Fire bays of `sd`'s fire trench, spaced along the line. `hidden`: only
## ones the player cannot see now (a man put in later must not appear in
## front of him); not within 15 m of him, and none beside a man already there.
func _bays(sd: StringName, n: int, hidden: bool) -> Array:
	var sector := FrontDirector.Sector.OURS if sd == &"light" else FrontDirector.Sector.THEIRS
	var out: Array = []
	var taken: Array = []
	for c: Clown in garrison[String(sd)]:
		if is_instance_valid(c) and not c.dead:
			taken.append(c.global_position)
	for b: Dictionary in director.pick_points("bay", sector, 15.0, 400.0, hidden):
		if out.size() >= n:
			break
		var at := step_post(b)
		var ok := true
		for q: Vector3 in taken:
			if absf(q.x - at.x) < SPACING and absf(q.z - at.z) < 4.0:
				ok = false
				break
		if ok:
			out.append(b)
			taken.append(at)
	return out


## Where to stand on a bay's fire step: up on the step itself. (The Front's
## step runs from the bay's front edge forward under the parapet, 0.2-0.4 m;
## the director's spot 0.45 m back is on the slope down to the floor, eye
## below the lip - fine for its cosmetic fire, not for real rounds.) The
## highest of a few spots from the edge forward, still a man's height under
## the lip.
func step_post(b: Dictionary) -> Vector3:
	var c: Vector2i = b.cell
	var f := float(maze.facing.get(c, 1))
	var edge := (c.y + 1) * maze.cell if f > 0.0 else c.y * maze.cell
	var x: float = b.pos.x
	var lip := maze.floor_height(Vector3(x, 0, edge + f * 0.9))
	var best := Vector3(x, -INF, edge - f * 0.45)
	for i in 8:
		var z := edge - f * 0.1 + f * 0.06 * i
		var y := maze.floor_height(Vector3(x, 0, z))
		if y > best.y and y < lip - 0.5 and y > maze.floor_height(Vector3(x, 0, edge - f * 1.0)) + 0.4:
			best = Vector3(x, y, z)
	if best.y == -INF:
		return director._fire_step(b)
	return best


func _man_bay(sd: StringName, b: Dictionary) -> Clown:
	if put_in[String(sd)] >= POOL:
		return null
	var at := step_post(b)
	var face := Vector3(0, 0, float(maze.facing.get(b.cell, 1 if sd == &"dark" else -1)))
	var c := _soldier(sd)
	if c == null:
		return null
	if not c.has_rifle:
		c.give_rifle()
	var brain := c.get_node("Brain") as ClownBrain
	var d := BattleDuty.new(BattleDuty.Kind.FRONTLINE)
	d.post = at
	d.face = face
	d.face_b = face.rotated(Vector3.UP, 2.4)
	d.name = "Duty"
	c.add_child(d)
	d.attach(brain)
	c.global_position = at
	c.rotation.y = atan2(face.x, face.z)
	brain._wander_to = Vector3.INF
	garrison[String(sd)].append(c)
	c.died.connect(_on_garrison_died.bind(sd))
	return c


func _on_garrison_died(_c: Clown, sd: StringName) -> void:
	dead[String(sd)] += 1
	_refill_due.append([sd, _clock + _rng.randf_range(REFILL_AFTER.x, REFILL_AFTER.y)])


func _physics_process(delta: float) -> void:
	if maze == null or not is_instance_valid(player):
		return
	_clock += delta
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = TICK
	# who killed whom (any man of a side, the war's or not)
	for sd: String in ["light", "dark"]:
		for n in get_tree().get_nodes_in_group(Clown.side_group(StringName(sd))):
			var c := n as Clown
			if c == null or not c.dead or _counted.has(c):
				continue
			_counted[c] = true
			var by: Variant = c.last_shooter
			if by != null and is_instance_valid(by) and by is Clown and (by as Clown).side != c.side:
				killed_by_other[sd] += 1
	# the gaps on the fire steps filled again
	for i in range(_refill_due.size() - 1, -1, -1):
		var e: Array = _refill_due[i]
		if _clock < float(e[1]):
			continue
		var bays := _bays(e[0], 1, true)
		if bays.is_empty():
			e[1] = _clock + 5.0
			continue
		_refill_due.remove_at(i)
		if _man_bay(e[0], bays[0]) != null:
			refills += 1
	_guns(delta)


## The guns with a side, not busy with the player: on a man of the other side
## they can see.
func _guns(_delta: float) -> void:
	var guns: Array = light_nests.duplicate()
	if threats:
		guns.append_array(threats.nests)
	for mg: FrontMg in guns:
		if not is_instance_valid(mg) or mg.side == &"" or not mg.alive() or mg.state != FrontMg.State.IDLE:
			continue
		var t: float = _gun_t.get(mg, 0.0)
		if _clock < t:
			continue
		_gun_t[mg] = _clock + GUN_LOOK_EVERY * _rng.randf_range(0.7, 1.3)
		var target := _gun_target(mg)
		if target != Vector3.INF:
			mg.engage(target, _rng.randi_range(1, 2), true)


func _gun_target(mg: FrontMg) -> Vector3:
	var from := mg.muzzle()
	var best := Vector3.INF
	var best_d := INF
	var looked := 0
	var men: Array = get_tree().get_nodes_in_group(Clown.side_group(Clown.other_side(mg.side)))
	men.shuffle()
	for n in men:
		var c := n as Clown
		if c == null or c.dead or not c.is_inside_tree():
			continue
		var head := c.global_position + Vector3.UP * (1.5 - 0.5 * c.crouch_amount)
		var d := from.distance_to(head)
		if d > FrontMg.RANGE or d < 8.0 or not mg._in_arc(head):
			continue
		looked += 1
		if looked > 6:
			break
		var q := PhysicsRayQueryParameters3D.create(from, head, FpsPlayer.LAYER_WORLD)
		q.exclude = [mg.gun.get_rid()]
		if get_world_3d().direct_space_state.intersect_ray(q).is_empty() and d < best_d:
			best = head
			best_d = d
	return best


## A line for the overlay / the log.
func summary() -> String:
	return "war: light %d in (%d dead), dark %d in (%d dead); killed by the other side: light %d, dark %d; refills %d" % [
		put_in.light, dead.light, put_in.dark, dead.dark, killed_by_other.light, killed_by_other.dark, refills]
