extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var ship = load("res://space.gd").new()
	root.add_child(ship)
	for i in [0.,6.,11.,-1.,-2.,-3.,-4.]:
		ship.cinema(i)
		if i<0: ship.turn(-ship.yaw+[-0.,0.,51.,130.,0.][int(-i)],-7.-ship.pitch)
		if i==-4.:
			ship.rocks.launch(1)
			ship.rocks.objects[0].age=2.19
		for j in 4: await process_frame
		if DisplayServer.get_name()=="headless": continue
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../../cab%d.png"%int(i)))
	print("CABINE OK")
	quit()
