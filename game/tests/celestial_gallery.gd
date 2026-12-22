extends SceneTree
## Planche de contrôle des modèles célestes, sans sauvegarde ni partie.
## godot --path game --script res://tests/celestial_gallery.gd -- <dossier absolu> [variantes] [premier rang]
const CELL:=Vector2i(300,300)

func _initialize(): run.call_deferred()

func settle(frames:=4):
	for i in frames: await process_frame
	await RenderingServer.frame_post_draw

func run():
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or not DirAccess.dir_exists_absolute(args[0]):
		print("Dossier de sortie absolu attendu")
		quit(1)
		return
	var variants:=int(args[1]) if args.size()>1 else 1
	var first:=int(args[2]) if args.size()>2 else 0
	root.size=Vector2i(900,600)
	var rocks:Node3D=load("res://rocks.gd").new()
	root.add_child(rocks)
	rocks.hide()
	for i in 40: await process_frame # La texture de bruit est générée en arrière-plan.
	var viewer_script=load("res://close_observation.gd")
	# Exploration 3D : une colonne par variante, une planche pour six familles.
	for sheet in 3:
		var image:=Image.create(CELL.x*(6 if variants==1 else variants),CELL.y*(1 if variants==1 else 6),false,Image.FORMAT_RGB8)
		for row in 6:
			for slot in variants:
				var viewer:SubViewportContainer=viewer_script.new()
				viewer.size=Vector2(CELL)
				root.add_child(viewer)
				viewer.build(rocks,sheet*6+row,0,first+slot)
				await settle(5)
				var shot:Image=viewer.view.get_texture().get_image()
				shot.convert(Image.FORMAT_RGB8)
				shot.resize(CELL.x,CELL.y)
				image.blit_rect(shot,Rect2i(Vector2i.ZERO,CELL),Vector2i(row if variants==1 else slot,0 if variants==1 else row)*CELL)
				viewer.queue_free()
		image.save_png(args[0].path_join("exploration-%d.png" % sheet))
	print("Planches des modèles célestes enregistrées")
	quit()
