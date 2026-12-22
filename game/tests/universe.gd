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
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../../"+key+".png"))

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
	game.observatory.enter_close()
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
	game.refresh()
	click_at(game.dock.tool_center(2))
	assert(game.dialog=="map")
	await snapshot("arche10-carte")
	assert(game.universe_map.entries.size()==count)
	if OS.get_cmdline_user_args().has("--capture"):
		assert(game.universe_map.projected_positions.size()>1000)
		var point:Vector2=game.universe_map.projected_positions[100][0]
		game.universe_map.pick(point)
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
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	print("OK : automatisation, sauvegarde, 82 énigmes, évolution stellaire, carte et 12000 corps autour d’Arche")
	quit()
