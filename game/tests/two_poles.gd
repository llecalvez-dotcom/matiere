extends SceneTree
const SAVE="/private/tmp/arche18-two-poles.json"
func _initialize(): run.call_deferred()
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
	game.state.sound=false
	game.state.stock=10000.
	game.state.level=1
	game.refresh()
	assert(not game.space.industry_open and not game.space.can_stand(game.space.POLE_INDUSTRY))
	assert(not game.space.machines[5].base.visible)
	study(game,"pole:industry",100.)
	game.refresh()
	assert(game.space.industry_open and game.space.can_stand(game.space.POLE_INDUSTRY))
	study(game,"foundry",20.)
	game.refresh()
	assert(game.space.machines[5].base.visible and not game.state.built.has("foundry"))
	game.quick_access(5)
	for i in 180: game.space.advance_transit(.05)
	assert(game.space.player_position.distance_to(game.space.POLE_INDUSTRY)<2.)
	assert(game.dialog=="" and not game.state.built.has("foundry"))
	game.use_machine(5)
	assert(game.state.built.has("foundry"))
	var rocks=game.space.rocks
	for law in ["inertia","gravity","kepler"]: game.state.researched[law]=true
	game.refresh()
	var star:Dictionary=rocks.launch(9,false,"1",0.,{"sky":true,"distance":1e12,"direction":[0,0,-1.]})
	var planet:Dictionary=rocks.launch(4,false,"1",0.,{"sky":true,"distance":1e12,"direction":[0,1.,0]})
	assert(not planet.get("system_orbit",false) and not planet.get("orbit",false))
	var comet:Dictionary=rocks.launch(2,false)
	var initial:Vector3=rocks.free_position(comet)
	rocks.navigation.time+=1.
	assert(rocks.free_position(comet).distance_to(initial)>10.)
	if OS.get_cmdline_user_args().has("--capture"):
		game.close_dialog()
		game.space.advance_station_animations(4.)
		game.state.known_collector=1
		game.state.built["collector"]=true
		game.state.researched["automates"]=true
		game.state.researched["archives"]=true
		game.state.built["automates"]=true
		game.state.built["archives"]=true
		game.state.big_bang_discovered=true
		game.refresh()
		for pose in [[game.space.POLE_HOME,180.,"recherche"],[Vector3(-1.6,0,0),90.,"corridor"],[game.space.POLE_INDUSTRY,135.,"industrie"]]:
			game.space.player_position=pose[0]
			game.space.turn(float(pose[1])-game.space.yaw,0.)
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../../arche19-"+pose[2]+".png"))
	game.save(true)
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(SAVE)
	print("Pôles, accès rapide, déplacement, construction physique et absence de regroupement forcé validés.")
	quit()

# Lance une étude et la mène à son terme.
func study(game,key:String,cost:float):
	game.study_technology(key,cost)
	game.state.advance_studies(1e9)
	game.process_studies(0.)
