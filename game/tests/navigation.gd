extends SceneTree
const SAVE="user://test-navigation-v12.json"
const C=preload("res://campaign.gd")

func _initialize():
	run.call_deferred()

func snapshot(name:String):
	if not OS.get_cmdline_user_args().has("--capture"): return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../../"+name+".png"))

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
	game.state.factory_enabled[0]=false
	game.space.update_factories(game.state.factory_ranks,game.state.factory_enabled)
	var rocks=game.space.rocks
	var near:Dictionary=rocks.launch(0,false)
	for i in 1499: rocks.launch(0,false)
	var distant:Dictionary=rocks.launch(16,false)
	game.state.record_launch(0,"1500")
	game.state.record_launch(16,"1")
	rocks.update_faint()
	var anchor:Vector3=near.anchor
	var initial_position:Vector3=rocks.navigation.position
	var initial_direction:Vector3=distant.direction
	var initial_distance:float=near.distance_m
	await snapshot("arche12-navigation-avant")
	for i in 120: rocks._process(.05)
	assert(rocks.navigation.position.distance_to(initial_position)>3.)
	assert(not is_equal_approx(near.distance_m,initial_distance))
	# À distance, la route réelle ; au plus près, l'objet contourne la coque.
	assert(is_equal_approx(near.distance_m,load("res://keepout.gd").berth(anchor.distance_to(rocks.navigation.position),near.diameter_m)))
	assert(not initial_direction.is_equal_approx(distant.direction))
	assert(near.anchor==anchor)
	await snapshot("arche12-navigation-apres")
	# A manual shot may run concurrently, but factory traffic never uses its queue.
	game.state.record_launch(0,"12")
	rocks.register_factory_batch(0,"12")
	assert(rocks.auto_flights.size()==12 and game.space.launcher.shots.is_empty())
	var ports:Dictionary={}
	for entry in rocks.auto_flights:
		ports[entry.release_port]=true
		assert(entry.payload==null and entry.trail==null and entry.portal==null)
	assert(ports.size()==12)
	game.space.launch_body(0,false,"1")
	game.state.record_launch(0,"1")
	assert(game.space.launcher.shots.size()==1)
	for i in 20:
		rocks._process(.05)
		game.space.launcher._process(.05)
	var first:Dictionary=rocks.auto_flights[0]
	var before:float=first.body.position.length()
	for i in 40:
		rocks._process(.05)
		game.space.launcher._process(.05)
	assert(first.body.position.length()>before)
	assert(game.space.launcher.shots.size()==1)
	await snapshot("arche12-auto-avant")
	game.space.turn(180.-game.space.yaw,0.)
	await snapshot("arche12-auto-arriere")
	# Let all traffic finish, including the manual shot.
	for i in 160:
		rocks._process(.05)
		game.space.launcher._process(.05)
	assert(rocks.auto_flights.is_empty() and game.space.launcher.shots.is_empty())
	var represented:="0"
	for entry in rocks.objects:
		if entry.kind==0: represented=C.plus(represented,entry.quantity)
	assert(represented=="1513")
	var layout:Array=rocks.save_layout()
	var nav:Dictionary=rocks.navigation.encode()
	rocks.clear_all()
	rocks.restore_navigation(nav)
	rocks.restore_layout(layout)
	assert(rocks.navigation.travelled>0. and rocks.objects.size()==layout.size())
	assert(rocks.objects[0].anchor.is_equal_approx(anchor))
	assert(is_equal_approx(rocks.objects[0].distance_m,load("res://keepout.gd").berth(anchor.distance_to(rocks.navigation.position),rocks.objects[0].diameter_m)))
	# An astronomical-scale automated object also uses an aperture.
	rocks.register_factory_batch(16,"1")
	assert(rocks.auto_flights.size()==1 and game.space.launcher.shots.is_empty())
	game.close_dialog()
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	print("OK : mouvement, parallaxe, 12 sorties automatiques, canon manuel indépendant, sauvegarde")
	quit()
