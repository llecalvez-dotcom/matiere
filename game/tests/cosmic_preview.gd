extends SceneTree
const SAVE="user://test-cosmic-preview.json"

func _initialize():
	run.call_deferred()

func snapshot(name:String):
	if not OS.get_cmdline_user_args().has("--capture"): return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_temp_dir().path_join(""+name+".png"))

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
	var hole:Dictionary=game.space.rocks.launch(13,false)
	var galaxy:Dictionary=game.space.rocks.launch(16,false)
	var cluster:Dictionary=game.space.rocks.launch(17,false)
	game.toggle_observatory()
	game.observatory.select(hole)
	var scope=game.observatory
	for i in 60: scope._process(.05)
	assert(scope.stage.hole!=null)
	await snapshot("arche11-black-hole")
	scope.turn_by(Vector2(0.,-50.))
	for i in 20: scope._process(.05)
	await snapshot("arche11-black-hole-high")
	scope.select(galaxy)
	assert(is_instance_valid(scope.stage.galaxy))
	for i in 60: scope._process(.05)
	await snapshot("arche11-galaxy")
	scope.turn_by(Vector2(0.,60.))
	for i in 20: scope._process(.05)
	await snapshot("arche11-galaxy-plan")
	scope.select(cluster)
	assert(is_instance_valid(scope.stage.galaxy))
	for i in 60: scope._process(.05)
	await snapshot("arche11-cluster")
	game.close_dialog()
	game.space.rocks.clear_all()
	var old_distance:=1200000.
	var old={"kind":13,"slot":0,"quantity":"1","sky":true,"distance":old_distance,"direction":[0.,0.,-1.]}
	game.space.rocks.restore_layout([old])
	var restored:Dictionary=game.space.rocks.objects[0]
	assert(is_equal_approx(restored.distance_m,old_distance*11./2.35))
	var layout:Array=game.space.rocks.save_layout()
	var migrated_distance:float=restored.distance_m
	game.space.rocks.clear_all()
	game.space.rocks.restore_layout(layout)
	assert(is_equal_approx(game.space.rocks.objects[0].distance_m,migrated_distance))
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	print("OK : trou noir, galaxie, amas, vues orbitales et retour")
	quit()
