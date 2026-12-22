extends SceneTree
## Ciel réel avec un corps par famille, à la place où le jeu les montre.
## godot --path game --script res://tests/sky_gallery.gd -- <dossier absolu>
func _initialize(): run.call_deferred()

func run():
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or not DirAccess.dir_exists_absolute(args[0]):
		print("Dossier de sortie absolu attendu")
		quit(1)
		return
	root.size=Vector2i(300,300)
	var rocks:Node3D=load("res://rocks.gd").new()
	var camera:=Camera3D.new()
	root.add_child(rocks)
	root.add_child(camera)
	camera.make_current()
	camera.fov=30.
	for i in 40: await process_frame
	var sheet:=Image.create(1800,900,false,Image.FORMAT_RGB8)
	for kind in 18:
		var body:Node3D=rocks.create_model(kind,false,false,2)
		root.add_child(body)
		body.position=Vector3(0.,0.,-4.)
		body.quaternion=Quaternion.from_euler(Vector3(.30,.39,.11))
		body.scale=Vector3.ONE*(4. if kind==13 else 1.5)
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		var side:=mini(image.get_width(),image.get_height())
		image=image.get_region(Rect2i((image.get_width()-side)/2,(image.get_height()-side)/2,side,side))
		image.resize(300,300)
		sheet.blit_rect(image,Rect2i(0,0,300,300),Vector2i(kind%6,kind/6)*300)
		body.queue_free()
	sheet.save_png(args[0].path_join("ciel.png"))
	print("Planche du ciel enregistrée")
	quit()
