extends SceneTree
## Ouvre chaque page de l'Atlas dans le vrai livre.
## godot --path game --script res://tests/atlas_preview.gd [-- <dossier absolu des images>]
const SAVE = "user://atlas-qa.json"
func _initialize():
	run.call_deferred()

func run():
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	var game = load("res://main.tscn").instantiate()
	game.skip_menu = true
	game.save_path=SAVE
	root.add_child(game)
	game.state.solved=range(preload("res://research.gd").NAMES.size())
	game.state.sound=false
	game.state.atlas=game.C.NAMES+game.C.MODULE+["Particule initiale","Big Bang"]
	var stellar=preload("res://stellar.gd")
	for kind in range(7,11):
		for phase in range(1,4): game.state.atlas.append(stellar.discovery(kind,phase))
	game.state.atlas+=stellar.LEGACY.keys()
	var folder:=OS.get_cmdline_user_args()
	game.enter_ship()
	var entries:Array=game.archive_entries()
	assert(entries.size()==18+35+82+2+12+3)
	for i in range(0,entries.size(),2):
		game.archive_page=i
		game.atlas()
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		if not folder.is_empty() and i in [0,24,58,90,120,148,150]:
			await create_timer(.25).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(folder[0].path_join("atlas-page-%d.png" % i))
		assert(game.dialog=="atlas")
	game.close_dialog()
	DirAccess.remove_absolute(SAVE)
	print("OK : %d pages, toutes les illustrations et les photos" % entries.size())
	quit()
