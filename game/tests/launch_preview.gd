extends SceneTree
# Record the launch of an asteroid from the real ship, with a previously launched debris.
func _initialize():
	run.call_deferred()

func run():
	var ship=load("res://space.gd").new()
	root.add_child(ship)
	ship.cinema(-1.)
	ship.rocks.launch(0,false)
	ship.turn(-ship.yaw,0.)
	var quantity:="5" if OS.get_cmdline_user_args().has("--batch") else "1"
	var entry:Dictionary=ship.launch_body(0 if quantity=="5" else 1,false,quantity)
	var frames:Array=ship.launcher.shots.duplicate()
	var path:=ProjectSettings.globalize_path("res://../../salvo-frames" if quantity=="5" else "res://../../launch-frames")
	DirAccess.make_dir_recursive_absolute(path)
	for frame in range(150 if quantity=="5" else 110):
		for i in frames.size(): frames[i].age=float(frame)/20.-i*.39
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(path.path_join("%04d.png"%frame))
	print("Lancement capturé")
	quit()
