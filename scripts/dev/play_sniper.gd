extends Node
## The Observation Tree, straight in: a run is started, the first steel door
## on floor 1 is made the sniper mission and you are put through it. You play
## it yourself (test_sniper.tscn is the bot). Leaving by the hatch puts you
## back on the bunker floor.
##
##   godot --path . res://scenes/play_sniper.tscn -- [god]
##
## In the editor: open scenes/play_sniper.tscn and press F6 (Run Current
## Scene); for god mode put `-- god` in Project Settings > Editor > Run >
## Main Run Args. The real save is untouched (test_save).

var game: Node


func _ready() -> void:
	if "god" in OS.get_cmdline_user_args():
		FpsPlayer.god_mode = true
	Engine.set_meta(&"test_save", true)
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	await get_tree().process_frame
	await get_tree().process_frame
	game.start_run()
	for i in 3:
		await get_tree().physics_frame
	var doors := get_tree().get_nodes_in_group(&"event_doors").filter(func(d): return not d.is_exit)
	if doors.is_empty():
		push_error("play_sniper: no steel door on this floor")
		return
	var d: EventDoor = doors[0]
	d.used = false
	d.set_kind("sniper_tree")
	game.player.global_position = d.global_position + d.global_basis.z * 0.9
	game.events.enter(d)
	print("The Observation Tree: [E] at the rifle to take it, RMB the scope, Shift hold breath, LMB fire, [E] at the hatch to leave.")
