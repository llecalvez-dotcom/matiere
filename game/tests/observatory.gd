extends SceneTree

const SAVE="user://test-observatory.json"
const Astro=preload("res://astronomy.gd")

func _initialize():
	run.call_deferred()

func snapshot(key:String):
	if not OS.get_cmdline_user_args().has("--capture"): return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_temp_dir().path_join(""+key+".png"))

func click_at(pos:Vector2):
	for pressed in [true,false]:
		var mouse:=InputEventMouseButton.new()
		mouse.button_index=MOUSE_BUTTON_LEFT
		mouse.position=pos
		mouse.global_position=pos
		mouse.pressed=pressed
		root.push_input(mouse,true)

func run():
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	var game=load("res://main.tscn").instantiate()
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	assert(is_instance_valid(game.menu) and not game.hud.visible)
	await snapshot("arche08-menu")
	click_at(Vector2(1115,475))
	assert(game.intro and not game.dock.visible)
	game.enter_ship()
	game.state.solved=[0]
	game.close_dialog()
	game.space.rocks.launch(0,false)
	game.space.rocks.launch(1,false)
	game.space.rocks.launch(4,false)
	game.space.rocks.launch(9,false)
	game.space.rocks.launch(16,false)
	game.refresh()
	game.state.credited[0]="1" # Le télescope arrive avec le premier astre.
	game.refresh()
	click_at(game.dock.tool_center(1))
	assert(game.dialog=="observe" and game.space.observing)
	game.observatory.cycle(1)
	var scope=game.observatory
	# À l'ouverture, aucun élément d'interface ne couvre le ciel.
	assert(scope.bare and not scope.desk.visible and not game.signs.visible and not game.notice.visible)
	assert(not scope.selected.is_empty() and is_instance_valid(scope.stage))
	scope.select(scope.catalogue[0])
	assert(scope.selected.kind==0)
	# L'approche part de la taille réelle dans le ciel et grandit sans jamais reculer.
	assert(scope.stage.share_start<.2)
	var share:=0.
	for i in 60:
		scope._process(.05)
		if i<30: assert(scope.stage.share+.0001>=share)
		share=scope.stage.share
	assert(scope.stage.arrived() and absf(scope.stage.share-scope.stage.share_goal)<.02)
	assert(scope.space.observation_zoom<1.35)
	await snapshot("arche09-zoom")
	# La souris tourne autour de l'astre, la molette rapproche puis rend la main au ciel.
	var camera_before:Vector3=scope.stage.camera.position
	scope.sweep(Vector2(24.,5.))
	for i in 10: scope._process(.05)
	assert(not camera_before.is_equal_approx(scope.stage.camera.position))
	var framed:float=scope.stage.share_goal
	scope.zoom_by(1.5)
	assert(scope.stage.share_goal>framed)
	for i in 40: scope.zoom_by(1./1.22)
	assert(scope.stage.leaving)
	for i in 60: scope._process(.05)
	assert(not is_instance_valid(scope.stage) and scope.selected.is_empty())
	# Zoom libre : progressif, borné, et le champ de l'image le suit.
	scope.release()
	scope.zoom_goal=4.
	for i in 40: scope._process(.05)
	assert(not is_instance_valid(scope.stage) and is_equal_approx(game.space.observation_zoom,4.) and game.space.camera.fov<20.)
	for i in 30: scope.zoom_goal=clampf(scope.zoom_goal*1.5,1.,scope.FULL)
	assert(is_equal_approx(scope.zoom_goal,scope.FULL))
	# Les instruments apparaissent et disparaissent d'une touche.
	scope.toggle_desk()
	assert(scope.desk.visible and game.notice.visible)
	await snapshot("arche09-orbite")
	scope.toggle_desk()
	assert(not scope.desk.visible)
	assert(scope.back() and not scope.back())
	for i in 40: scope._process(.05)
	assert(is_equal_approx(game.space.observation_zoom,1.))
	await snapshot("arche08-observatoire")
	game.close_dialog()
	assert(not game.space.observing and game.dialog=="" and game.signs.visible and game.notice.visible)
	game.big_bang()
	await snapshot("arche08-loom")
	game.close_dialog()
	game.victory()
	assert(game.dialog=="win")
	for i in 6: await process_frame
	for i in game.finale.CHAPTERS.size(): game.finale.next()
	assert(game.finale.finished and is_instance_valid(game.finale.report))
	await snapshot("arche09-finale")
	game.close_dialog()
	game.space.rocks.clear_all()
	for i in 180:
		var entry:Dictionary=game.space.rocks.launch(i%18,false)
		assert(is_equal_approx(entry.scale/entry.render_depth,entry.diameter_m/entry.distance_m))
		for other in game.space.rocks.objects:
			if other==entry: continue
			assert(entry.origin_direction.angle_to(other.origin_direction)+.0001>=entry.origin_radius+other.origin_radius)
	assert(game.space.rocks.objects.size()==180)
	game.save()
	var saved=game.space.rocks.save_layout()
	var restored=load("res://economy.gd").new()
	restored.load_game(SAVE)
	game.space.rocks.clear_all()
	game.space.rocks.restore_layout(restored.visual_layout)
	assert(game.space.rocks.objects.size()==180)
	for i in saved.size():
		var entry:Dictionary=game.space.rocks.objects[i]
		var direction:Array=saved[i].direction
		assert(entry.origin_direction.is_equal_approx(Vector3(direction[0],direction[1],direction[2])))
		assert(is_equal_approx(entry.origin_distance,float(saved[i].distance)))
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	print("OK : menu, zoom optique, sélection, échelle et séparation angulaire de 180 corps")
	quit()
