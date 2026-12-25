extends SceneTree

const SAVE="user://test-universe-v10.json"
const C=preload("res://campaign.gd")
const R=preload("res://research.gd")
const Stellar=preload("res://stellar.gd")
const Pilot=preload("res://tests/pilot.gd")

func _initialize():
	run.call_deferred()

func click_at(pos:Vector2):
	for pressed in [true,false]:
		var mouse:=InputEventMouseButton.new()
		mouse.button_index=MOUSE_BUTTON_LEFT
		mouse.position=pos
		mouse.global_position=pos
		mouse.pressed=pressed
		root.push_input(mouse,true)

func snapshot(key:String):
	if not OS.get_cmdline_user_args().has("--capture"): return
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_temp_dir().path_join(""+key+".png"))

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
	game.state.foundry_rank=1
	game.state.built={"foundry":true,"automates":true}
	game.state.researched={"foundry":true,"automates":true,"auto:0:0":true,"auto:1:0":true}
	game.state.stock=1e7
	game.state.record_launch(0,"10")
	game.state.record_launch(1,"5")
	game.space.rocks.launch(0,false,"10")
	game.forge()
	game.close_dialog()
	game.forge_choice=0
	game.factory_panel()
	assert(game.dialog=="factory")
	await process_frame
	Pilot.press(root,game.factory_sheet.buy)
	assert(game.state.factory_ranks[0]==1)
	if not game.state.factory_enabled[0]: Pilot.press(root,game.factory_sheet.toggle)
	assert(game.state.factory_enabled[0])
	game.set_factory_share(.7)
	assert(is_equal_approx(game.state.factory_share,.7))
	assert(game.state.buy_factory(1))
	game.state.advance(.1)
	assert(not game.state.factory_orders[0].is_empty() and not game.state.factory_orders[1].is_empty())
	var first_order:Dictionary=game.state.factory_orders[0].duplicate()
	game.state.toggle_factory(0)
	game.state.advance(1.)
	assert(is_equal_approx(game.state.factory_orders[0].remaining,first_order.remaining))
	game.state.toggle_factory(0)
	game.state.advance(120.)
	game.process_factory_launches()
	assert(C.less("10",game.state.bodies[0]) and game.state.bodies[1]!="0")
	await snapshot("arche10-usines")
	game.save()
	var saved=load("res://economy.gd").new()
	saved.load_game(SAVE)
	assert(saved.factory_ranks[0]==1 and saved.factory_ranks[1]==1 and saved.factory_enabled[0])
	assert(not saved.factory_orders[0].is_empty())
	# Last quota is shared between a manual build and the automatic lane.
	var edge=load("res://economy.gd").new()
	edge.solved=[0]
	edge.level=1
	edge.stock=1e5
	edge.credited[0]=C.plus(C.TARGETS[0],"2",-1)
	edge.manual_sent[0]="10"
	assert(edge.buy_factory(0))
	edge.advance(1.)
	assert(edge.factory_orders[0].quantity=="1")
	assert(edge.build(0))
	edge.advance(100.)
	assert(edge.launch()==0 and edge.missing(0)=="0")
	for i in R.NAMES.size():
		assert(R.valid(i,R.solution(i)))
		assert(not preload("res://atlas_data.gd").entry(R.NAMES[i]).body.is_empty())
	game.open_puzzle(17)
	for i in R.FIRST_SOLUTIONS[17].size():
		for n in R.FIRST_SOLUTIONS[17][i]: game.adjust(i,1)
	game.validate_puzzle()
	assert(game.state.solved.has(17))
	game.close_dialog()
	game.state.factory_enabled.fill(false)
	var star:Dictionary=game.space.rocks.launch(10,false)
	star.stellar_age=Stellar.lifetime(10)*.95
	game.space.rocks.update_stars(1.2)
	assert(star.phase==2)
	game.process_stellar_events()
	assert(game.state.atlas.has(Stellar.discovery(10,2)))
	game.space.rocks.update_stars(100.)
	assert(star.phase==3)
	game.process_stellar_events()
	game.toggle_observatory()
	game.observatory.select(star)
	for i in 50: game.observatory._process(.05)
	assert(game.observatory.stage.phase==3)
	await snapshot("arche10-residu")
	game.close_dialog()
	game.space.rocks.clear_all()
	game.space.rocks.restore_layout([{"kind":0,"slot":0,"quantity":"12000","distance":12.,"direction":[.2,.03,-1.]}])
	game.space.rocks.expand_populations(12000)
	assert(game.space.rocks.objects.size()==12000 and game.space.rocks.population_queue.is_empty())
	var population:="0"
	for entry in game.space.rocks.objects: population=C.plus(population,entry.quantity)
	assert(population=="12000")
	game.space.rocks.clear_all()
	var start:=Time.get_ticks_msec()
	var hemispheres:=[0,0,0,0,0,0,0,0]
	var count:=12000
	# Old layouts used a narrow rectangle. Migrate a 12,000-entry save.
	var old_layout:Array=[]
	for i in count:
		old_layout.append({"kind":0,"slot":i,"quantity":"1","distance":12.+i*.03,"direction":[.2,.03,-1.]})
	game.space.rocks.restore_layout(old_layout)
	for i in count:
		var entry:Dictionary=game.space.rocks.objects[i]
		var d:Vector3=entry.direction
		var sector:=int(d.x>0.)+2*int(d.y>0.)+4*int(d.z>0.)
		hemispheres[sector]+=1
	for quantity in hemispheres: assert(quantity>1000)
	game.space.rocks.update_faint()
	assert(game.space.rocks.objects.size()==count)
	print("12000 positions : ",hemispheres," en ",Time.get_ticks_msec()-start," ms")
	game.space.launcher.stop_fire()
	game.state.bodies.fill("0")
	game.state.credited.fill("0")
	game.state.sent="0"
	game.state.weighted_sent="0"
	game.state.cycle_count="0"
	game.state.cycle_value="0"
	game.state.record_launch(0,str(count))
	game.science_queue.clear()
	game.clear(game.notice)
	game.state.credited[1]="1" # La carte arrive avec le premier astéroïde.
	game.refresh()
	click_at(game.dock.tool_center(2))
	assert(game.dialog=="map")
	await snapshot("arche10-carte")
	assert(game.universe_map.entries.size()==count)
	# La carte se prépare par tranches, puis tous les astres y sont.
	for i in 400:
		if game.universe_map.job.is_empty(): break
		game.universe_map.advance_job(20000)
	assert(game.universe_map.order.size()==count)
	if OS.get_cmdline_user_args().has("--capture"):
		game.universe_map.pick(game.universe_map.to_screen(game.universe_map.faces.values()[0].place))
		assert(not game.universe_map.selected.is_empty())
		Pilot.press(root,game.universe_map.observe_button)
		assert(game.dialog=="observe")
	else:
		game.focus_from_map(game.space.rocks.objects[8500])
		assert(game.dialog=="observe")
	assert(game.space.camera.cull_mask==1)
	game.space.turn(180.,40.)
	await snapshot("arche10-ciel")
	game.close_dialog()
	await snapshot("arche10-arche")
	game.save()
	var layout:Array=game.space.rocks.save_layout()
	assert(layout.size()==count and layout[0].sky)
	# Les listes tenues à jour au fil du jeu disent la même chose que le ciel entier.
	var rocks=game.space.rocks
	var victim:Dictionary=rocks.objects[count/2]
	rocks.forget_object(victim)
	if victim.get("faint",false): rocks.drop_point(victim)
	else: rocks.detailed_sky.erase(victim)
	assert(rocks.layout_records.size()==count-1 and rocks.objects.size()==count-1 and rocks.bearings.size()==rocks.faint_entries.size())
	for i in rocks.objects.size(): assert(is_same(rocks.layout_records[i],rocks.objects[i].layout_record))
	assert(not rocks.families[victim.kind].has(victim))
	rocks.refresh_navigation_metadata()
	var touched:=0
	for k in 60:
		var toward:Vector3=(rocks.render_position(rocks.objects[k*97])-game.space.camera.position).normalized()
		game.space.yaw=rad_to_deg(atan2(toward.x,-toward.z))
		game.space.pitch=clampf(rad_to_deg(asin(toward.y)),-64.,58.)
		game.space.update_camera()
		var at:=Vector2(720+k%7,440-k%5)
		var quick:Dictionary=rocks.inspect_at(at,game.space.camera)
		var whole:Dictionary=rocks.inspect_at(at,game.space.camera,-1,rocks.objects.duplicate())
		assert(quick.get("render_id",-1)==whole.get("render_id",-1),"Un clic désigne un autre astre")
		touched+=int(not whole.is_empty())
	assert(touched>30)
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	print("OK : automatisation, sauvegarde, 82 énigmes, évolution stellaire, carte et 12000 corps autour d’Arche")
	quit()
