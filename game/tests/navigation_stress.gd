extends SceneTree
# Measure the real game with a copy of an existing save. The source is never written.
const COPY="user://navigation-stress-copy.json"

func _initialize():
	run.call_deferred()

func run():
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or not FileAccess.file_exists(args[0]):
		quit(1)
		return
	var file:=FileAccess.open(COPY,FileAccess.WRITE)
	file.store_string(FileAccess.get_file_as_string(args[0]))
	file.close()
	var game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=COPY
	root.add_child(game)
	await process_frame
	if not args.has("--auto"): game.state.factory_enabled.fill(false)
	game.state.sound=false
	game.state.challenge.clear()
	game.state.sealed=0.
	if game.intro: game.enter_ship()
	game.close_dialog()
	if args.has("--physics"):
		for law in ["inertia","gravity","kepler","angular","radiation"]: game.state.researched[law]=true
		game.refresh()
	game.space.rocks.expand_populations(24000)
	await process_frame
	var initial:Vector3=game.space.rocks.navigation.position
	await create_timer(2.).timeout
	var started:=Time.get_ticks_msec()
	var first_frame:=Engine.get_frames_drawn()
	if args.has("--walk"):
		while Time.get_ticks_msec()-started<5000:
			var time:=float(Time.get_ticks_msec()-started)/1000.
			game.space.walk(Vector2(cos(time*1.1),sin(time*1.1)),1./60.)
			game.space.turn(.12,0.)
			await process_frame
	else: await create_timer(5.).timeout
	var elapsed:=float(Time.get_ticks_msec()-started)/1000.
	var fps:=float(Engine.get_frames_drawn()-first_frame)/elapsed
	assert(game.space.rocks.navigation.position.distance_to(initial)>1.)
	print("Rendu réel : ",game.space.rocks.objects.size()," positions, moyenne ",roundf(fps)," images/s sur ",elapsed," s, orbites ",game.space.rocks.orbits.size(),", sources ",game.space.rocks.gravity_tree.source_count,", interactions ",game.space.rocks.gravity_targets.size())
	if args.has("--systems"):
		var stars:Array=game.space.rocks.system_stars()
		var planets:=0
		var moons:=0
		for star in stars:
			for planet in game.space.rocks.orbit_children(star,true):
				planets+=1
				moons+=game.space.rocks.orbit_children(planet,true).size()
		print("Systèmes réels : ",stars.size()," étoiles, ",planets," planètes, ",moons," satellites")
		assert(not stars.is_empty() and planets>0 and moons>0)
	for i in game.state.credited.size():
		assert(game.state.credited[i]==preload("res://campaign.gd").plus(preload("res://campaign.gd").plus(game.state.manual_sent[i],game.state.automatic_sent[i]),game.state.legacy_sent[i]))
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../../arche12-real-save.png"))
	game.show_ledger()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../../arche14-registre.png"))
	game.close_dialog()
	game.show_universe_map()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../../arche14-carte.png"))
	game.close_dialog()
	if args.has("--systems"):
		game.toggle_observatory()
		game.observatory.cycle_system()
		assert(game.observatory.close_mode=="system")
		var preview=game.observatory.close_view
		var orbit_before:Vector3=preview.model_entries[0].node.position
		var view_started:=Time.get_ticks_msec()
		var view_frames:=Engine.get_frames_drawn()
		await create_timer(3.).timeout
		assert(preview.model_entries[0].node.position.distance_to(orbit_before)>.05)
		print("Vue orbitale : ",roundf(float(Engine.get_frames_drawn()-view_frames)*1000./float(Time.get_ticks_msec()-view_started))," images/s, déplacement visible")
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../../arche17-systeme-reel.png"))
		var selected_star:Dictionary=game.observatory.selected
		for planet in game.space.rocks.orbit_children(selected_star,true):
			if game.space.rocks.orbit_children(planet,true).is_empty(): continue
			game.observatory.select(planet)
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../../arche17-satellite-reel.png"))
			break
		game.close_dialog()
	game.save(true)
	game.queue_free()
	await process_frame
	if FileAccess.file_exists(COPY): DirAccess.remove_absolute(COPY)
	quit()
