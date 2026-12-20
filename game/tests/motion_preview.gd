extends SceneTree
# Capture the real cabin view with the manual launcher idle.
const SAVE="user://test-motion-preview.json"

func _initialize():
	run.call_deferred()

func run():
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	var game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	game.enter_ship()
	game.state.solved=[0]
	game.close_dialog()
	game.state.level=3
	game.state.factory_ranks[0]=1
	game.space.update_factories(game.state.factory_ranks,game.state.factory_enabled)
	var rocks=game.space.rocks
	for i in 2400: rocks.launch(0,false)
	game.state.record_launch(0,"2400")
	var output:=ProjectSettings.globalize_path("res://../../arche12-motion")
	DirAccess.make_dir_recursive_absolute(output)
	for frame in 44:
		if frame in [2,16,30]:
			game.state.record_launch(0,"12")
			rocks.register_factory_batch(0,"12")
		for substep in 3:
			rocks._process(.05)
			game.space._process(.05)
		assert(game.space.launcher.shots.is_empty() and not game.space.launcher.mechanism.visible)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(output+"/%03d.png" % frame)
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	print("OK : 44 images de déplacement et de production automatique, canon inactif")
	quit()
