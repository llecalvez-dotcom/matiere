extends SceneTree
# Exercise every illustration and page in the real book.
const SAVE = "user://atlas-qa.json"
func _initialize():
	run.call_deferred()

func run():
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	var game = load("res://main.tscn").instantiate()
	game.skip_menu = true
	game.save_path=SAVE
	root.add_child(game)
	game.state.solved=[0,1,2,3,4,5,6,7]
	game.state.sound=false
	game.state.atlas=game.C.NAMES+game.C.MODULE+["Particule initiale","Big Bang"]
	game.enter_ship()
	var entries:Array=game.archive_entries()
	assert(entries.size()==63)
	for i in range(0,entries.size(),2):
		game.archive_page=i
		game.atlas()
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		if i in [0,4,16,24,44,58]:
			await create_timer(.25).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../../atlas-page-"+str(i)+".png"))
		assert(game.dialog=="atlas")
	game.close_dialog()
	DirAccess.remove_absolute(SAVE)
	print("OK : 63 pages, toutes les illustrations et les photos")
	quit()
