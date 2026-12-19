extends SceneTree
# Record a deterministic sequence from the actual ship for visual review.
const FRAME_RATE := 20.
const DURATION := 8.
func _initialize():
	run.call_deferred()

func run():
	var ship = load("res://space.gd").new()
	root.add_child(ship)
	ship.cinema(-1.)
	ship.turn(-51.-ship.yaw,0.)
	ship.camera.fov=51.5
	var output:=ProjectSettings.globalize_path("res://../../assembly-frames")
	DirAccess.make_dir_recursive_absolute(output)
	for frame in range(int((DURATION+1.)*FRAME_RATE)):
		var elapsed:=float(frame)/FRAME_RATE
		ship.update_fabrication(0,maxf(0.,DURATION-elapsed),DURATION,1./FRAME_RATE)
		await process_frame
		await RenderingServer.frame_post_draw
		var rendered:=root.get_texture().get_image()
		rendered.save_png(output.path_join("%04d.png" % frame))
	print("Animation capturée")
	quit()
