extends SceneTree
## Joue le film de fin avec sa musique, sur une partie fictive terminée.
## La sauvegarde du joueur n'est ni lue ni modifiée.
## godot --path game --script res://tests/finale_preview.gd
const SAVE="user://test-apercu-final.json"
const C=preload("res://campaign.gd")
var game

func _initialize(): run.call_deferred()

func run():
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	var state=game.state
	state.solved=range(82)
	state.bangs=5
	state.produced=7.2e33
	state.atlas=C.NAMES+C.MODULE
	for i in 18: state.record_launch(i,C.TARGETS[i])
	state.milestone_events.clear()
	state.update_progress()
	game.enter_ship()
	game.close_dialog()

func _finalize():
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
