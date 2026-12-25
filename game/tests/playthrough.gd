extends SceneTree

const Research = preload("res://research.gd")
const Pilot = preload("res://tests/pilot.gd")
const SAVE = "user://test-cycle.json"
var game

func _initialize():
	run.call_deferred()

func snapshot(key):
	if OS.get_cmdline_user_args().has("--capture"):
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_temp_dir().path_join(""+key+".png"))

func click_at(pos: Vector2):
	for pressed in [true,false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.position = pos
		mouse.global_position = pos
		mouse.pressed = pressed
		root.push_input(mouse,true)

func run():
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	game = load("res://main.tscn").instantiate()
	game.skip_menu = true
	game.save_path = SAVE
	root.add_child(game)
	game.score.volume_db = -80
	var s = game.state
	await process_frame
	assert(game.intro and game.space.prologue.visible)
	await snapshot("premiere")
	click_at(Vector2(720,440))
	assert(game.playing and game.score.stream!=null)
	game.state.sound = false
	game.elapsed=6.7
	await snapshot("rupture")
	game.elapsed=11.6
	await snapshot("faille")
	game.elapsed=22.6
	await process_frame
	await process_frame
	assert(not game.intro and not game.space.prologue.visible and game.space.rocks.objects.is_empty())
	assert(game.dialog=="lab" and game.puzzle==0 and s.sent=="0")
	await snapshot("premier-atome")
	s.click()
	assert(s.stock==0 and s.progress_text=="0 %")
	game.validate_puzzle()
	assert(s.solved.is_empty())
	game.adjust(0,1)
	game.adjust(2,1)
	await snapshot("atome-assemble")
	game.validate_puzzle()
	assert(s.solved==[0] and s.speed()==1 and s.puzzle_wait==480.)
	game.close_dialog()
	await snapshot("neant")
	var origin := Vector2(720,440)
	var press := InputEventMouseButton.new()
	press.button_index=MOUSE_BUTTON_LEFT
	press.pressed=true
	press.position=origin
	root.push_input(press,true)
	var drag := InputEventMouseMotion.new()
	drag.relative=Vector2(-291,0)
	drag.position=origin+drag.relative
	root.push_input(drag,true)
	press.pressed=false
	press.position=drag.position
	root.push_input(press,true)
	assert(s.stock==0)
	Pilot.reach(game,0)
	origin=Pilot.aim(game,0)
	assert(origin.x>0.)
	await snapshot("matiere")
	click_at(origin)
	assert(s.stock==1 and s.progress_text=="0 %" and s.gain()==0)
	click_at(origin)
	assert(s.stock==2 and game.hold==0)
	press.position=origin
	press.pressed=true
	root.push_input(press,true)
	for j in 35: game.cockpit_input(.02)
	press.pressed=false
	root.push_input(press,true)
	assert(s.stock>5 and game.hold==0)
	for id in [0,6]:
		Pilot.reach(game,id)
		if id==0: assert(game.space.hit(origin)==id)
		else:
			click_at(Pilot.aim(game,6))
			assert(game.dialog=="research")
			game.close_dialog()
	assert(not game.space.machines[1].base.visible and not game.space.machines[3].base.visible)
	while s.stock<50: game.harvest_click()
	study("collector:0",7.5)
	game.refresh()
	Pilot.reach(game,1)
	click_at(Pilot.aim(game,1))
	assert(s.level==1)
	game.space.advance_station_animations(4.)
	s.advance(1000.)
	assert(s.stock>=1000 and s.puzzle_wait>0)
	s.puzzle_wait=0.
	await process_frame
	await process_frame
	assert(game.dialog=="")
	game.lot=1
	study("pole:industry",100.)
	study("foundry",20.)
	game.refresh()
	game.use_machine(5)
	game.space.advance_station_animations(4.)
	study("forge:0",s.C.COST[0]*.05)
	game.use_machine(5)
	game.close_dialog()
	game.space.advance_station_animations(4.)
	game.refresh()
	Pilot.reach(game,5)
	origin=Pilot.aim(game,5)
	click_at(origin)
	assert(game.dialog=="forge")
	await process_frame
	Pilot.press(root,game.launch_button)
	assert(s.construction==0 and s.launch()==-1 and s.sent=="0" and game.dialog=="")
	var assembly = game.space.assembly
	assert(assembly.kind==0 and assembly.phase=="assembling")
	s.advance(s.construction_total*.65)
	for j in 150: game.space.update_fabrication(s.construction,s.remaining,s.construction_total,0.016)
	assert(assembly.mesh.visible_instance_count==assembly.COUNT+assembly.FLUX_COUNT and not assembly.model.visible)
	assert(s.save_game(SAVE))
	var pending=load("res://economy.gd").new()
	pending.load_game(SAVE)
	assert(pending.construction==0 and is_equal_approx(pending.construction_total,s.construction_total) and is_equal_approx(pending.remaining,s.remaining))
	Pilot.reach(game,5)
	await snapshot("billes-debris")
	s.advance(s.remaining-.72)
	game.space.update_fabrication(s.construction,s.remaining,s.construction_total,.016)
	assert(assembly.phase=="materializing" and assembly.model.visible and assembly.mesh.visible_instance_count>0)
	var reveal:float=assembly.material_layers[0].get_shader_parameter("assembly_reveal")
	assert(reveal>0. and reveal<1.)
	await snapshot("materialisation-debris")
	s.advance(s.remaining+1.)
	game.space.update_fabrication(s.construction,s.remaining,s.construction_total,.016)
	assert(assembly.phase=="ready" and assembly.mesh.visible_instance_count==0 and assembly.model.visible)
	game.refresh()
	await snapshot("debris-complet")
	click_at(origin)
	assert(s.bodies[0]=="1" and s.sent=="1" and s.progress_text!="0 %" and s.weighted_sent=="1")
	var debris_entry:Dictionary=game.space.rocks.objects[-1]
	assert(game.space.launcher.mechanism.visible and not debris_entry.body.visible)
	debris_entry.age=1.02
	game.space.rocks._process(0.)
	game.space.launcher.update_mechanism(debris_entry.age)
	# Comme toute charge, le débris se voit dans le rail avant le tir, à la taille d'une charge.
	var rail=game.space.launcher
	assert(debris_entry.body.visible and debris_entry.body.scale.x<=game.space.rocks.LOAD_SIZE+.01)
	assert(debris_entry.body.position.distance_to(rail.MOUNT)<=rail.LENGTH+.01 and rail.barrel.position.y>=-.01)
	debris_entry.age=game.space.launcher.FIRE_TIME+.12
	game.space.rocks._process(0.)
	game.space.launcher.update_mechanism(debris_entry.age)
	assert(debris_entry.body.visible and debris_entry.trail.visible and game.space.launcher.flash.visible)
	assert(game.space.launcher.barrel.position.y<0. and game.space.launcher.spark_mesh.visible_instance_count>0)
	assert(debris_entry.body.position.distance_to(game.space.rocks.MUZZLE)<4.)
	debris_entry.age=debris_entry.duration+1.
	game.space.rocks._process(0.)
	game.space.launcher._process(0.)
	assert(not game.space.launcher.mechanism.visible and debris_entry.trail==null)
	game.in_flight=0.
	await process_frame
	await process_frame
	assert(game.dialog=="offer" and s.puzzle_wait>899.)
	await snapshot("offre-enigme")
	game.close_dialog()
	assert(game.next_puzzle(true)==2)
	await process_frame
	assert(game.dialog=="")
	for i in range(1,8):
		while s.level<Research.LEVELS[i]:
			s.advance(ceil(s.collector_total_price()/s.rate()/s.speed())+1)
			study("collector:"+str(s.level),s.collector_plan_price())
			game.upgrade()
			game.space.advance_station_animations(4.)
		game.open_puzzle(i)
		for j in Research.FIRST_SOLUTIONS[i].size():
			if i==4: game.adjust(Research.FIRST_SOLUTIONS[i][j],1)
			else:
				for n in Research.FIRST_SOLUTIONS[i][j]: game.adjust(j,1)
		if i==7: await snapshot("puzzle")
		game.validate_puzzle()
		assert(s.solved.has(i))
		game.close_dialog()
	assert(s.knowledge()==18 and s.click_amount()==7.+s.rate()*s.HAND*1.06 and is_equal_approx(s.bonus(),1.90))
	assert(game.space.click_icons[2].visible and game.space.auto_icons[4].visible)
	Pilot.reach(game,0)
	await snapshot("icone-matiere-evolution")
	Pilot.reach(game,1)
	await snapshot("icone-collecteur-evolution")
	assert(not s.category_unlocked(1))
	s.advance(12000)
	assert(not s.build(1))
	for i in 9:
		assert(s.build(0))
		s.advance(s.remaining+1.)
		assert(s.launch()==0)
	assert(s.category_unlocked(1))
	study("forge:1",s.C.COST[1]*.05)
	game.use_machine(5)
	game.close_dialog()
	game.space.advance_station_animations(4.)
	game.build_or_launch(1)
	assert(is_equal_approx(s.remaining,62.*s.WORK))
	s.advance(s.remaining*.70)
	Pilot.reach(game,5)
	for j in 120: game.space.update_fabrication(s.construction,s.remaining,s.construction_total,.016)
	await snapshot("billes-asteroide")
	s.advance(s.remaining+1.)
	game.space.update_fabrication(s.construction,s.remaining,s.construction_total,.016)
	assert(game.space.assembly.model.visible)
	game.refresh()
	await snapshot("asteroide-complet")
	game.build_or_launch(1)
	assert(s.bodies[1]=="1" and s.sent=="11" and s.weighted_sent=="20" and s.gain()==0)
	var asteroid_entry:Dictionary=game.space.rocks.objects[-1]
	assert(not asteroid_entry.body.visible and not asteroid_entry.payload.visible)
	asteroid_entry.age=game.space.launcher.FIRE_TIME+.22
	game.space.rocks._process(0.)
	assert(asteroid_entry.payload.visible and not asteroid_entry.body.visible and asteroid_entry.trail.visible)
	asteroid_entry.age=game.space.launcher.TRANSFER_TIME+.22
	game.space.rocks._process(0.)
	assert(not asteroid_entry.payload.visible and asteroid_entry.body.visible and asteroid_entry.portal.visible)
	# L’astre arrive agrandi, puis reprend sa taille réelle.
	asteroid_entry.age=game.space.launcher.TRANSFER_TIME+4.6
	game.space.rocks._process(0.)
	assert(is_equal_approx(asteroid_entry.body.scale.x/asteroid_entry.render_depth/asteroid_entry.size_factor,asteroid_entry.diameter_m/asteroid_entry.distance_m))
	s.advance(ceil(s.collector_total_price()/s.rate()/s.speed())+1)
	study("collector:"+str(s.level),s.collector_plan_price())
	game.upgrade()
	game.space.advance_station_animations(4.)
	assert(s.level==4)
	game.space.turn(-game.space.yaw,0)
	game.space.rocks.objects[1].age=3.0
	game.clear(game.notice)
	await snapshot("asteroide")
	assert(game.space.rocks.objects.size()==2)
	for entry in game.space.rocks.objects: entry.age=entry.duration+1.
	await process_frame
	await snapshot("echelle-univers")
	var visible_object = game.space.rocks.objects[-1]
	var relative:Vector3 = game.space.camera.global_basis.inverse()*(visible_object.body.global_position-game.space.camera.global_position)
	var focal := 440./tan(deg_to_rad(game.space.camera.fov*.5))
	var screen := Vector2(720.+relative.x*focal/-relative.z,440.-relative.y*focal/-relative.z)
	assert(game.space.rocks.inspect_at(screen,game.space.camera).kind==1)
	game.observe_body(screen)
	assert(game.notice.get_child_count()>0)
	assert(s.gain()==0)
	game.lot=0
	for i in 3:
		s.advance(100)
		assert(s.build(0,0))
		s.advance(s.remaining+1.)
		s.launch()
	assert(s.gain()>=5)
	while s.level<6:
		s.advance(ceil(s.collector_total_price()/s.rate())+1)
		study("collector:"+str(s.level),s.collector_plan_price())
		game.upgrade()
		game.space.advance_station_animations(4.)
	game.in_flight=0.
	await process_frame
	assert(s.big_bang_discovered)
	var before:String=s.sent
	var before_progress:String=s.progress_text
	game.big_bang()
	await snapshot("bang")
	game.reset_universe()
	# Tout repart de zéro ; seuls restent les bonus, l'Atlas et les expériences résolues.
	assert(s.bangs==1 and s.knowledge()==18 and s.stock==0 and s.multiplier()==3 and s.gain()==0)
	assert(before!="0" and before_progress!="0 %" and s.sent=="0" and s.progress_text=="0 %" and s.researched.is_empty() and s.level==0)
	assert(game.dialog=="genesis" and s.allocating() and s.affordable())
	game.genesis.finish()
	while s.affordable():
		for category in 5: if s.can_prestige(category): game.genesis.spend(category)
	assert(s.prestige_ranks.max()>=1)
	game.genesis.leave(false)
	await create_timer(1.2).timeout
	assert(game.dialog=="" and not s.allocating() and not s.buy_prestige(0))
	game.atlas()
	game.read_entry("Débris")
	await create_timer(.28).timeout
	await snapshot("atlas-livre")
	for key in s.C.NAMES+s.C.MODULE+Research.NAMES+["Particule initiale","Big Bang"]:
		var entry = preload("res://atlas_data.gd").entry(key)
		assert(entry.body.length()>35 and (entry.has("plate") or ResourceLoader.exists(entry.picture)))
	game.settings()
	game.close_dialog()
	s.sealed = 800
	game.offline()
	game.start_offline()
	await snapshot("retour")
	var pair := []
	for trial in 200:
		var challenge = s.challenge if trial==199 else Research.generate_atoms()
		var matches := 0
		for i in 5:
			for j in range(i+1,5):
				if Research.valid_atoms(challenge,[i,j]):
					pair = [i,j]
					matches += 1
		assert(matches==1)
	for id in pair: game.select_atom(id)
	game.submit_atoms()
	assert(s.sealed==0 and s.stock==800)
	var restored = load("res://economy.gd").new()
	restored.load_game(SAVE)
	assert(restored.knowledge()==18 and restored.stock==800 and restored.bangs==1 and restored.sent=="0" and restored.puzzle_wait>0 and restored.offered.has(1))
	restored.sealed = 400
	restored.challenge = Research.generate_atoms()
	restored.comfort.erase("a_lire") # Les premières créations sont vérifiées dans first_hour.gd.
	assert(restored.save_game(SAVE))
	game.queue_free()
	await process_frame
	game = load("res://main.tscn").instantiate()
	game.skip_menu = true
	game.save_path = SAVE
	root.add_child(game)
	assert(game.dialog=="offline" and not game.intro and game.space.machines.size()==7)
	game.state.challenge.deadline = 0
	await process_frame
	await process_frame
	assert(game.dialog=="" and game.state.sealed==0 and game.state.stock==800)
	DirAccess.remove_absolute(SAVE)
	await test_no_reset()
	test_early_pacing()
	await test_salvo()
	for i in game.state.BODIES.size():
		var astro = preload("res://astronomy.gd")
		var sample = game.space.rocks.create_model(i)
		var bounds:AABB = game.space.rocks.mesh_bounds(sample)
		# Un système garde de la place pour ses planètes, contrôlées dans celestial_models.
		assert(i==15 or is_equal_approx(maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z)),1.))
		game.space.assembly.begin(i,sample,game.space.rocks)
		game.space.assembly.step(.016,0.,10.)
		assert(game.space.assembly.model.visible)
		# Certaines familles se tassent brièvement avant de se stabiliser.
		game.space.assembly.step(game.space.assembly.SETTLE_SECONDS,0.,10.)
		game.space.assembly.step(.016,0.,10.)
		assert(is_equal_approx(game.space.assembly.model.scale.x,game.space.assembly.LAB_DIAMETER))
		game.space.assembly.clear()
		game.space.rocks.launch(i,false)
		var entry = game.space.rocks.objects[-1]
		assert(is_equal_approx(entry.scale/entry.render_depth,astro.diameter(i)/entry.distance_m))
	await process_frame
	await process_frame
	assert(game.space.rocks.objects.size()==18)
	await snapshot("populations")
	print("OK : prologue, rotation, 7 emplacements, 8 énigmes, 2 lancements, renaissance, défi et sauvegarde")
	quit()

func test_no_reset():
	var Economy = load("res://economy.gd")
	var s = Economy.new()
	s.solved=[0]
	while s.level<s.MODULES.size():
		if s.level==0: s.earn(50)
		else: s.advance(ceil(s.collector_build_price()/(s.rate()*s.speed()))+1)
		assert(s.upgrade())
	assert(s.bangs==0 and s.sent=="0" and s.gain()==0)
	for i in s.BODIES.size():
		var target:String = s.C.TARGETS[i]
		var rounds:=0
		while s.missing(i)!="0" and rounds<20:
			s.advance(ceil((float(s.missing(i))*s.COSTS[i])/s.rate()/s.speed())+1)
			assert(s.build(i,0))
			s.advance(s.remaining+1)
			assert(s.launch()==i)
			rounds+=1
		assert(s.credited[i]==target)
	assert(s.progress_text=="100 %" and s.finished() and s.bangs==0)
	assert(s.sent==s.total and s.weighted_sent==s.weighted_total)
	print("OK : victoire sans Big Bang, 35 technologies, 18 objectifs exacts")

# Approximate early play with a sustained average of 3 manual clicks per second.
# This advances only the real game's economy, and excludes puzzle reading and camera movement.
func wait_budget(s, desired:float) -> float:
	var manual_rate:float = 3.*s.multiplier()
	var seconds := maxf(0.,(desired-s.stock)/(s.rate()+manual_rate))
	s.advance(seconds+0.001)
	s.earn(manual_rate*(seconds+0.001))
	return seconds

func test_early_pacing():
	var s = load("res://economy.gd").new()
	s.solved=[0]
	var seconds := wait_budget(s,s.PRICES[0])
	assert(s.upgrade())
	seconds+=wait_budget(s,s.COSTS[0])
	assert(s.build(0))
	seconds+=s.remaining
	s.advance(s.remaining)
	assert(s.launch()==0)
	var first_debris := seconds
	seconds+=wait_budget(s,s.PRICES[1])
	assert(s.upgrade())
	seconds+=wait_budget(s,s.COSTS[0]*9)
	assert(s.build(0,0))
	seconds+=s.remaining
	s.advance(s.remaining)
	assert(s.launch()==0 and s.sent=="10")
	seconds+=wait_budget(s,s.PRICES[2])
	assert(s.upgrade() and s.category_unlocked(1))
	seconds+=wait_budget(s,s.COSTS[1])
	assert(s.build(1))
	seconds+=s.remaining
	s.advance(s.remaining)
	assert(s.launch()==1)
	assert(s.sent=="11" and s.weighted_sent=="20")
	assert(first_debris>=25. and first_debris<=80. and seconds>120. and seconds<800.)
	var first_asteroid:=seconds
	# Continue to the level-five comet and the level-six satellite at the same pace.
	for family in [2,3]:
		while s.C.less(s.credited[family-1],s.C.PREVIOUS_REQUIRED[family]):
			seconds+=wait_budget(s,s.COSTS[family-1])
			assert(s.build(family-1))
			seconds+=s.remaining
			s.advance(s.remaining)
			assert(s.launch()==family-1)
		while s.level<s.C.UNLOCK[family]:
			seconds+=wait_budget(s,s.collector_build_price())
			assert(s.upgrade())
		seconds+=wait_budget(s,s.COSTS[family])
		assert(s.build(family))
		seconds+=s.remaining
		s.advance(s.remaining)
		assert(s.launch()==family)
		print("Premier %s : %.1f min" % [s.BODIES[family],seconds/60.])
	print("Rythme ×1, 3 clics/s : débris %.1f min ; astéroïde %.1f min" % [first_debris/60.,first_asteroid/60.])

func test_salvo():
	var C=preload("res://campaign.gd")
	var total:="1000000000000000000000000000025"
	var sum:="0"
	for quantity in C.salvo_quantities(total): sum=C.plus(sum,quantity)
	assert(sum==total)
	var plan:=C.salvo_quantities("5")
	assert(plan==["1","1","1","1","1"] and C.salvo_quantities("90").size()==90)
	var economy=load("res://economy.gd").new()
	economy.solved=[0]
	economy.level=2
	assert(economy.construction_duration(0,"5")>economy.construction_duration(0,"1"))
	game.space.launcher.stop_fire()
	game.space.rocks.clear_all()
	game.space.launch_body(0,false,"5")
	assert(game.space.launcher.shots.size()==5 and game.space.rocks.objects.size()==5)
	var salvo=game.space.launcher
	for i in salvo.shots.size():
		var entry:Dictionary=salvo.shots[i]
		assert(entry.quantity=="1")
		entry.age=salvo.FIRE_TIME+.05+salvo.SHOT_INTERVAL*(4-i)
	game.space.rocks._process(0.)
	salvo._process(0.)
	assert(salvo.fired_quantity=="5")
	game.space.turn(-game.space.yaw,0)
	await snapshot("salve-5")
	for entry in game.space.rocks.objects: entry.age=entry.duration+5.
	game.space.rocks._process(0.)
	salvo._process(0.)
	assert(salvo.shots.is_empty() and not salvo.mechanism.visible)
	game.space.rocks.clear_all()
	print("OK : cinq objets tirés séparément et quantités astronomiques exactes")

# Lance une étude et la mène à son terme.
func study(key:String,cost:float):
	game.study_technology(key,cost)
	game.state.advance_studies(1e9)
	game.process_studies(0.)
