extends SceneTree

const SAVE="/private/tmp/test-reconstruction-14.json"
const E=preload("res://economy.gd")
const P=preload("res://orbital_dynamics.gd")
const Pilot=preload("res://tests/pilot.gd")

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
	Pilot.reach(game,6)
	assert(Pilot.aim(game,60).x>0.)
	var desk:Node3D=game.space.machines[6].base
	assert(game.space.lab_hit(desk.to_global(Vector3(-.43,-.13,-.04))-game.space.camera.position)==60)
	assert(game.space.lab_hit(desk.to_global(Vector3(.43,-.40,.22))-game.space.camera.position)==61)
	assert(game.space.lab_hit(desk.to_global(Vector3(-.65,-.65,.29))-game.space.camera.position)==62)
	game.use_machine(62)
	assert(not game.space.lab_lamp_on)
	game.use_machine(62)
	assert(game.space.lab_lamp_on)
	game.use_machine(60)
	assert(game.dialog=="research" and game.research_category=="physics")
	game.close_dialog()
	game.use_machine(61)
	assert(game.dialog=="samples")
	game.close_dialog()
	await snapshot("arche16-cabine")
	var before_walk:Vector3=game.space.camera.position
	var movement_key:=InputEventKey.new()
	movement_key.physical_keycode=KEY_W
	movement_key.keycode=KEY_Z
	movement_key.pressed=true
	Input.parse_input_event(movement_key)
	Input.flush_buffered_events()
	await process_frame
	game.cockpit_input(.2)
	var release_key:InputEventKey=movement_key.duplicate()
	release_key.pressed=false
	Input.parse_input_event(release_key)
	Input.flush_buffered_events()
	assert(game.space.camera.position.distance_to(before_walk)>.2)
	game.space.walk(Vector2(0.,1.),1.3)
	assert(game.space.camera.position.distance_to(before_walk)>1.5)
	assert(game.space.player_position.distance_to(game.space.POLE_HOME)<=game.space.WALK_RADIUS+.01)
	game.space.face_station(6)
	game.space.turn(float(game.space.target)-game.space.yaw,0.)
	var ray:Vector3=desk.to_global(Vector3(-.43,-.13,-.04))-game.space.camera.position
	assert(game.space.lab_hit(ray)==60)
	await snapshot("arche16-laboratoire")
	game.space.set_observation(true)
	assert(game.space.camera.position==Vector3.ZERO)
	game.space.set_observation(false)
	assert(game.space.camera.position.distance_to(before_walk)>1.5)
	game.space.walk(Vector2(0.,-1.),10.)
	assert(game.space.player_position.distance_to(game.space.POLE_HOME)<=game.space.WALK_RADIUS+.01)
	Pilot.reach(game,6)
	Pilot.click(root,Pilot.aim(game,60))
	assert(game.dialog=="research")
	await snapshot("arche15-feuille")
	study(game,"collector:0",7.5)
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
	study(game,"pole:industry",100.)
	study(game,"foundry",20.)
	game.close_dialog()
	game.use_machine(5)
	assert(state.built.has("foundry"))
	study(game,"forge:0",13.75)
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
	study(game,"click:0",50.)
	game.close_dialog()
	game.use_machine(1)
	assert(state.click_amount()>click and state.rate()>rate)
	study(game,"inertia",30.)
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
	# Aucune orbite n'est forcée : on place le grain à une distance et à une vitesse
	# qui le lient réellement à l'astéroïde.
	var gap:float=asteroid.diameter_m*3.
	grain.motion_start=game.space.rocks.navigation.time
	asteroid.motion_start=game.space.rocks.navigation.time
	var place:Vector3=asteroid.origin_direction*asteroid.origin_distance+Vector3(gap,0.,0.)
	grain.origin_direction=place.normalized()
	grain.origin_distance=place.length()
	grain.anchor=place
	grain.velocity=asteroid.velocity+Vector3(0.,0.,P.circular_speed(game.space.rocks.representative_mass(asteroid),gap))
	state.researched["gravity"]=true
	game.refresh()
	assert(grain.get("orbit",false))
	for i in 30: game.space.rocks.advance_navigation(.05)
	assert(game.space.rocks.gravity_tree.source_count>=2 and game.space.rocks.gravity_updates>0)
	var changed:=false
	for body in game.space.rocks.gravity_targets:
		assert(body.gravity_offset.is_finite() and body.gravity_velocity.is_finite())
		if body.gravity_velocity.length()>0.: changed=true
	assert(changed)
	var galaxy:Dictionary=game.space.rocks.launch(16,false,"1",0.,{"sky":true,"distance":1e23,"direction":[0.,0.,-1.]})
	game.space.rocks.launch(17,false,"1",0.,{"sky":true,"distance":2e23,"direction":[.5,0.,-.8660254]})
	state.record_launch(16,"1")
	state.record_launch(17,"1")
	game.refresh()
	for i in 30: game.space.rocks.advance_navigation(.05)
	assert(game.space.rocks.cosmic_tree.source_count>=2 and galaxy.get("gravity_tracked",false))
	assert(galaxy.gravity_offset.is_finite() and galaxy.gravity_offset.length_squared()>0. and is_finite(galaxy.distance_m))
	assert(asteroid.landmark=="(1) Cérès")
	assert(game.space.rocks.named_salvo(6,"1000")[0]=="1" and game.space.rocks.named_salvo(6,"1000")[1]=="1")
	state.bangs=1
	state.prestige_earned=5
	state.points=5
	state.big_bang_discovered=true
	game.big_bang()
	# Les points ne se dépensent que pendant la répartition qui suit un Big Bang.
	assert(game.dialog=="bang" and not state.buy_prestige(0))
	game.close_dialog()
	state.comfort["allocate"]=true
	assert(state.buy_prestige(0) and state.refund_prestige(0) and state.buy_prestige(0) and not state.finish_allocation())
	assert(state.buy_prestige(1) and state.finish_allocation())
	game.show_ledger()
	assert(game.dialog=="ledger")
	game.close_dialog()
	game.show_universe_map()
	assert(game.dialog=="map")
	game.close_dialog()
	game.space.walk(Vector2(.4,-.8),.6)
	var saved_position:Vector3=game.space.player_position
	game.save(true)
	var copy=E.new()
	copy.load_game(SAVE)
	assert(copy.manual_sent[0]=="10" and copy.built.has("foundry") and copy.prestige_ranks[0]==1)
	var orbit_records:=0
	for record in copy.visual_layout:
		if not record.orbital.is_empty(): orbit_records+=1
	assert(orbit_records>0)
	var interaction_records:=0
	for record in copy.visual_layout:
		if not record.interaction.is_empty(): interaction_records+=1
	assert(interaction_records>0)
	var quota=E.new()
	quota.level=1

	quota.credited[0]=preload("res://campaign.gd").plus(quota.C.TARGETS[0],"1",-1)
	quota.record_launch(0,"1")
	assert(quota.missing(0)=="0" and quota.milestones.has(0) and quota.milestone_events.has(0) and quota.stock>0.)
	game.queue_free()
	await process_frame
	var restored=load("res://main.tscn").instantiate()
	restored.skip_menu=true
	restored.save_path=SAVE
	root.add_child(restored)
	await process_frame
	assert(restored.space.rocks.gravity_targets.size()>=interaction_records)
	assert(restored.space.player_position.is_equal_approx(saved_position))
	var restored_galaxy:Dictionary={}
	for body in restored.space.rocks.objects:
		if body.kind==16: restored_galaxy=body
	assert(not restored_galaxy.is_empty() and restored_galaxy.gravity_offset.is_finite())
	restored.queue_free()
	await process_frame
	DirAccess.remove_absolute(SAVE)
	print("Reconstruction: laboratoire, plans, automatisation, inertie, prestige et sauvegarde validés.")
	quit()

# Lance une étude et la mène à son terme.
func study(game,key:String,cost:float):
	game.study_technology(key,cost)
	game.state.advance_studies(1e9)
	game.process_studies(0.)
