extends Node
## Dev: runs the F9 benchmark (WitzkriegBench) in the atmosphere test with
## short steps, to check it runs end to end and puts everything back. Its
## times mean nothing off the real machine.
##   godot --path . res://scenes/bench_witzkrieg.tscn
const WK := preload("res://scripts/witzkrieg/witzkrieg_game.gd")


func _ready() -> void:
	Engine.set_meta(&"test_save", true)
	FpsPlayer.god_mode = true
	var wk: Node = Node3D.new()
	wk.set_script(WK)
	add_child(wk)
	await get_tree().process_frame
	wk.enter_atmosphere_test()
	await get_tree().create_timer(0.5).timeout
	var env: Environment = wk._world_env.environment
	var before := [env.volumetric_fog_enabled, env.ssil_enabled, wk._sun.shadow_enabled, wk._sun.light_angular_distance,
		wk.weather.rain.visible, get_viewport().scaling_3d_scale, _overrides(wk)]
	var b := WitzkriegBench.new()
	b.game = wk
	b.warmup = 0.0
	b.measure = 0.01
	wk.add_child(b)
	await b.run()
	var now := _overrides(wk)
	var kept := {}
	var was := {}
	for id: int in before[6]:
		if now.has(id):
			kept[id] = now[id]
			was[id] = before[6][id]
	before[6] = was
	var after := [env.volumetric_fog_enabled, env.ssil_enabled, wk._sun.shadow_enabled, wk._sun.light_angular_distance,
		wk.weather.rain.visible, get_viewport().scaling_3d_scale, kept]
	print("BENCH restore ", "ok" if before == after else "FAILED %s -> %s" % [before, after])
	print("BENCH steps ", b._results.size())
	get_tree().quit(0 if before == after and b._results.size() == b.STEPS.size() else 1)


## Each geometry's material override (the nodes present now: the level spawns
## more as it runs, drips and ripples, which are not the benchmark's).
func _overrides(wk: Node) -> Dictionary:
	var d := {}
	var f := func(x: Node, self_: Callable) -> void:
		if x is GeometryInstance3D:
			d[x.get_instance_id()] = (x as GeometryInstance3D).material_override
		for c in x.get_children():
			self_.call(c, self_)
	f.call(wk._world, f)
	return d
