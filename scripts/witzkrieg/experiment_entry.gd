extends Node
## Witzkrieg Milestone 1: the RPG exploration experiment. The title screen's
## "Witzkrieg (experiment)" loads this scene (Andrew, 2 Dec), which opens on
## the experiment's own menu (Continue / Start over / Graphics / Back to Jest
## In Pieces / Quit). From a terminal, optionally:
##
##   godot --path . res://scenes/witzkrieg_experiment.tscn -- [go] [god] [fresh]
##
## `go` straight in, past the menu; `god` god mode; `fresh` forgets the
## experiment's own save (checkpoint, refuge, its lifetime records) first.
## The roguelite's save is never read or written here. See
## docs/witzkrieg/MILESTONE_1_PLAN.md.

const GAME := preload("res://scripts/witzkrieg/witzkrieg_game.gd")

var game: Node


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "god" in args:
		FpsPlayer.god_mode = true
	if "fresh" in args:
		var path: String = GAME.TEST_SAVE if Engine.has_meta(&"test_save") else GAME.SAVE
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game = Node3D.new()
	game.set_script(GAME)
	game.name = "Game"
	add_child(game)
	if "go" in args:
		await get_tree().process_frame
		await get_tree().process_frame
		game.start_run()
