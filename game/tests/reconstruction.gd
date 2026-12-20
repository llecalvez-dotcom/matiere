extends SceneTree

const SAVE="/private/tmp/test-reconstruction-14.json"
const E=preload("res://economy.gd")
const P=preload("res://orbital_dynamics.gd")

func _initialize(): run.call_deferred()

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
	game.close_dialog()
	var state=game.state
	state.solved=[0]
	state.sound=false
	state.stock=100000000.
	game.refresh()
	assert(game.space.machines[6].base.visible and not game.space.machines[1].base.visible)
	game.space.turn(180.-game.space.yaw,0.)
	assert(game.space.hit(Vector2(720,440))==6)
	for pressed in [true,false]:
		var click=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.position=Vector2(720,440)
		click.pressed=pressed
		root.push_input(click,true)
	assert(game.dialog=="research")
	await snapshot("arche14-laboratoire")
	game.study_technology("collector:0",7.5)
	game.close_dialog()
	game.refresh()
	assert(state.known_collector==1 and game.space.machines[1].base.visible)
	game.space.turn(102.-game.space.yaw,0.)
	await snapshot("arche14-plan")
	game.use_machine(1)
	assert(game.space.station_animations.has(1))
	game.space.advance_station_animations(1.8)
	await snapshot("arche14-construction")
	game.space.advance_station_animations(2.)
	assert(state.level==1 and state.built.has("collector"))
	game.study_technology("foundry",20.)
	game.close_dialog()
	game.use_machine(5)
	assert(state.built.has("foundry"))
	game.study_technology("forge:0",13.75)
	game.close_dialog()
	game.use_machine(5)
	assert(state.foundry_rank==0 and game.dialog=="forge")
	game.close_dialog()
	assert(not state.buy_factory(0))
	state.record_launch(0,"10")
	assert(state.buy_factory(0))
	assert(state.manual_sent[0]=="10")
	var click:float=state.click_amount()
	var rate:float=state.rate()
	game.study_technology("click",50.)
	game.close_dialog()
	game.use_machine(1)
	assert(state.click_amount()>click and state.rate()>rate)
	game.study_technology("inertia",30.)
	game.close_dialog()
	game.refresh()
	assert(game.space.rocks.inertia_active)
	var entry:Dictionary=game.space.rocks.launch(0,false)
	var pos:Vector3=game.space.rocks.free_position(entry)
	game.space.rocks.navigation.time+=10.
	assert(pos.distance_to(game.space.rocks.free_position(entry))>.1)
	assert(P.escape_speed(1e12,1000.)>P.circular_speed(1e12,1000.))
	assert(P.specific_energy(1e12,1000.,P.circular_speed(1e12,1000.))<0.)
	assert(P.specific_energy(1e12,1000.,P.escape_speed(1e12,1000.)*1.1)>0.)
	assert(P.gravitational_acceleration(1e12,Vector3(10.,0.,0.)).x<0.)
	var orbit_center:=Vector3(10.,0.,0.)
	var orbit_initial:=Vector3(1000.,0.,0.)
	var orbit_start:=P.elliptical_position(orbit_center,orbit_initial,Vector3.UP,10000.,0.,.2)
	var orbit_later:=P.elliptical_position(orbit_center,orbit_initial,Vector3.UP,10000.,1000.,.2)
	assert(orbit_start.is_equal_approx(orbit_center+orbit_initial) and orbit_later.distance_to(orbit_start)>1.)
	var asteroid:Dictionary=game.space.rocks.launch(1,false,"1",0.,{"sky":true,"distance":1200.,"direction":[0.,0.,-1.]})
	var grain:Dictionary=game.space.rocks.launch(0,false,"1",0.,{"sky":true,"distance":800.,"direction":[0.,0.,-1.]})
	state.researched["gravity"]=true
	game.refresh()
	assert(grain.get("orbit",false))
	assert(asteroid.landmark=="(1) Cérès")
	assert(game.space.rocks.named_salvo(6,"1000")[0]=="1" and game.space.rocks.named_salvo(6,"1000")[1]=="1")
	state.bangs=1
	state.prestige_earned=5
	state.points=5
	state.big_bang_discovered=true
	game.big_bang()
	assert(game.dialog=="bang" and state.buy_prestige(0))
	game.close_dialog()
	game.show_ledger()
	assert(game.dialog=="ledger")
	game.close_dialog()
	game.show_universe_map()
	assert(game.dialog=="map")
	game.close_dialog()
	game.save(true)
	var copy=E.new()
	copy.load_game(SAVE)
	assert(copy.manual_sent[0]=="10" and copy.built.has("foundry") and copy.prestige_ranks[0]==1)
	var orbit_records:=0
	for record in copy.visual_layout:
		if not record.orbital.is_empty(): orbit_records+=1
	assert(orbit_records>0)
	var quota=E.new()
	quota.level=1

	quota.credited[0]=preload("res://campaign.gd").plus(quota.C.TARGETS[0],"1",-1)
	quota.record_launch(0,"1")
	assert(quota.missing(0)=="0" and quota.milestones.has(0) and quota.milestone_events.has(0) and quota.stock>0.)
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(SAVE)
	print("Reconstruction: laboratoire, plans, automatisation, inertie, prestige et sauvegarde validés.")
	quit()
