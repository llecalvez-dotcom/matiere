extends SceneTree

const SAVE="user://test-planetary-systems-17.json"
const Astro=preload("res://astronomy.gd")
const Physics=preload("res://orbital_dynamics.gd")
const C=preload("res://campaign.gd")

func _initialize(): run.call_deferred()

func snapshot(name:String):
	if not OS.get_cmdline_user_args().has("--capture"): return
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
	game.close_dialog()
	game.state.solved=[0]
	game.state.sound=false
	for law in ["inertia","gravity","kepler","angular"]: game.state.researched[law]=true
	game.refresh()
	var rocks=game.space.rocks
	var moon:Dictionary=rocks.launch(3,false)
	var rocky:Dictionary=rocks.launch(4,false)
	var neptune:Dictionary=rocks.launch(5,false)
	var giant:Dictionary=rocks.launch(6,false)
	var sun:Dictionary=rocks.launch(9,false)
	for kind in [3,4,5,6,9]: game.state.record_launch(kind,"1")
	var original_count:int=rocks.objects.size()
	# Deliberately prepare physically bound initial conditions for the test.
	# Gameplay never moves a planet to a parent automatically.
	for pair in [[rocky,Astro.AU*.5],[neptune,Astro.AU*1.3],[giant,Astro.AU*3.]]:
		var body:Dictionary=pair[0]
		var radius:float=pair[1]
		var position:Vector3=rocks.physical_position(sun)+Vector3(radius,0,0)
		body.origin_distance=position.length()
		body.origin_direction=position.normalized()
		body.motion_start=rocks.navigation.time
		body.gravity_offset=Vector3.ZERO
		body.gravity_velocity=Vector3.ZERO
		body.velocity=sun.velocity+Vector3(0,0,sqrt(Physics.G*rocks.representative_mass(sun)/radius))
		rocks.attempt_orbit(body)
	var moon_position:Vector3=rocks.physical_position(rocky)+Vector3(0,0,1.2e8)
	moon.origin_distance=moon_position.length()
	moon.origin_direction=moon_position.normalized()
	moon.motion_start=rocks.navigation.time
	moon.velocity=rocky.velocity+Vector3(sqrt(Physics.G*rocks.representative_mass(rocky)/1.2e8),0,0)
	rocks.attempt_orbit(moon)
	assert(rocks.objects.size()==original_count)
	assert(rocks.system_stars().size()==1)
	var planets:Array=rocks.orbit_children(sun,false)
	assert(planets.size()==3)
	assert(rocks.orbit_children(rocky,false).size()==1 and moon.orbit_parent==rocky)
	var previous_orbit:=0.
	var previous_body:Dictionary={}
	for planet in planets:
		assert(planet.orbit and planet.orbit_parent==sun)
		var radius:float=planet.orbit_initial.length()/(1.-planet.orbit_eccentricity)
		assert(radius>previous_orbit and is_equal_approx(rocks.orbit_period(planet),Physics.period(radius,planet.orbit_mu)))
		if not previous_body.is_empty():
			var mutual_hill:float=(radius+previous_orbit)*.5*pow((rocks.representative_mass(planet)+rocks.representative_mass(previous_body))/(3.*rocks.representative_mass(sun)),1./3.)
			assert(radius*(1.-planet.orbit_eccentricity)-previous_orbit*(1.+previous_body.orbit_eccentricity)>=4.*mutual_hill)
		previous_orbit=radius
		previous_body=planet
		assert(is_equal_approx(float(planet.orbit_time_scale),float(planets[0].orbit_time_scale)))
	var hill:=Physics.hill_radius(rocky.orbit_initial.length(),rocks.representative_mass(rocky),rocks.representative_mass(sun))
	assert(moon.orbit_initial.length()/(1.-moon.orbit_eccentricity)*(1.+moon.orbit_eccentricity)<hill*.35)
	var before:Vector3=rocks.physical_position(rocky)-rocks.physical_position(sun)
	rocks.navigation.time+=.8
	var after:Vector3=rocks.physical_position(rocky)-rocks.physical_position(sun)
	assert(before.distance_to(after)>before.length()*.1)
	game.toggle_observatory()
	game.observatory.select(sun)
	var scope=game.observatory
	for i in 50: scope._process(.05)
	assert(scope.stage.companions.size()==3)
	await snapshot("arche17-systeme")
	await process_frame
	# Un clic sur une planète, à côté de son étoile, mène à elle et à son satellite.
	var point:=Vector2.INF
	for mark in scope.stage.marks():
		if mark[2].render_id==rocky.render_id: point=mark[0]
	for turn in 40:
		if point!=Vector2.INF and scope.stage.body_at(point).get("render_id",-1)==rocky.render_id: break
		scope.turn_by(Vector2(9.,0.))
		for i in 6: scope._process(.05)
		for mark in scope.stage.marks():
			if mark[2].render_id==rocky.render_id: point=mark[0]
	scope.aim_at(point)
	assert(scope.selected.render_id==rocky.render_id)
	assert(scope.stage.companions.size()==1 and scope.stage.companions[0].entry.render_id==moon.render_id)
	game.observatory.select_parent()
	assert(scope.selected.render_id==sun.render_id and scope.stage.companions.size()==3)
	# Sans instruments, le curseur est au centre : cliquer fait le tour du système,
	# planètes et lunes comprises, puis ramène à l'étoile.
	assert(scope.bare)
	var visited:Array=[]
	for turn in 8:
		for i in 60: scope._process(.05)
		scope.aim_at(Vector2(720.,440.))
		visited.append(scope.selected.render_id)
		if scope.selected.render_id==sun.render_id: break
	assert(visited.size()==5 and visited.has(moon.render_id) and visited[-1]==sun.render_id)
	for planet in planets: assert(visited.count(planet.render_id)==1)
	# De près, un clic recule d'abord au cadrage.
	for i in 60: scope._process(.05)
	scope.zoom_by(1.8)
	scope.aim_at(Vector2(720.,440.))
	assert(scope.selected.render_id==sun.render_id and is_equal_approx(scope.stage.share_goal,scope.stage.share_framed))
	game.close_dialog()
	assert(rocks.visible)
	game.save(true)
	var save=load("res://economy.gd").new()
	save.load_game(SAVE)
	var managed_records:=0
	for record in save.visual_layout:
		if not record.orbital.is_empty(): managed_records+=1
	assert(managed_records==4)
	game.queue_free()
	await process_frame
	var restored=load("res://main.tscn").instantiate()
	restored.skip_menu=true
	restored.save_path=SAVE
	root.add_child(restored)
	await process_frame
	assert(restored.space.rocks.system_stars().size()==1)
	var restored_sun:Dictionary=restored.space.rocks.system_stars()[0]
	assert(restored.space.rocks.orbit_children(restored_sun,false).size()==3)
	assert(restored.state.sent=="5")
	restored.queue_free()
	await process_frame
	DirAccess.remove_absolute(SAVE)
	print("Système planétaire validé : 3 planètes, 1 lune, Hill, périodes, accélération, zoom et reprise des orbites.")
	quit()
