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
	var entry:Dictionary=ship.launch_body(1,false)
	var path:=ProjectSettings.globalize_path("res://../../launch-frames")
	DirAccess.make_dir_recursive_absolute(path)
	for frame in range(110):
		entry.age=float(frame)/20.
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(path.path_join("%04d.png"%frame))
	print("Lancement capturé")
	quit()
