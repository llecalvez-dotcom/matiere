extends SceneTree

const Research = preload("res://research.gd")
const SAVE = "user://test-cycle.json"
var game

func _initialize():
	run.call_deferred()

func snapshot(key):
	if OS.get_cmdline_user_args().has("--capture"):
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../../"+key+".png"))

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
	assert(s.stock==0 and game.space.hit(origin)==0)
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
	for id in 6:
		game.space.turn(game.space.ANGLES[id]-game.space.yaw,0)
		assert(game.space.hit(origin)==id and game.space.camera.global_position==Vector3.ZERO)
		if id!=0:
			click_at(origin)
			if id==4: assert(game.dialog=="atlas")
			elif id==3: assert(game.dialog=="bang")
			game.close_dialog()
	game.space.turn(154.-game.space.yaw,0)
	click_at(origin)
	assert(game.dialog=="")
	while s.stock<50: game.harvest_click()
	game.space.turn(102.-game.space.yaw,0)
	click_at(origin)
	assert(s.level==1)
	s.advance(1000.)
	assert(s.stock>=1000 and s.puzzle_wait>0)
	s.puzzle_wait=0.
	await process_frame
	await process_frame
	assert(game.dialog=="")
	game.bulk=false
	game.space.turn(-51.-game.space.yaw,0)
	click_at(origin)
	assert(game.dialog=="forge")
	click_at(Vector2(951,344))
	assert(s.construction==0 and s.launch()==-1 and s.sent=="0")
	game.close_dialog()
	click_at(origin)
	assert(game.dialog=="forge")
	await snapshot("forge")
	assert(s.remaining>0.)
	s.advance(s.remaining+1.)
	game.refresh()
	click_at(Vector2(951,344))
	assert(s.bodies[0]=="1" and s.sent=="1" and s.progress_text!="0 %" and s.weighted_sent=="1")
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
			s.advance(ceil(s.PRICES[s.level]/s.rate()/s.speed())+1)
			game.upgrade()
		game.open_puzzle(i)
		for j in Research.SOLUTIONS[i].size():
			if i==4: game.adjust(Research.SOLUTIONS[i][j],1)
			else:
				for n in Research.SOLUTIONS[i][j]: game.adjust(j,1)
		if i==7: await snapshot("puzzle")
		game.validate_puzzle()
		assert(s.solved.has(i))
		game.close_dialog()
	assert(s.knowledge()==18)
	assert(not s.category_unlocked(1))
	s.advance(12000)
	assert(not s.build(1))
	for i in 9:
		assert(s.build(0))
		s.advance(s.remaining+1.)
		assert(s.launch()==0)
	assert(s.category_unlocked(1))
	game.build_or_launch(1)
	assert(is_equal_approx(s.remaining,45.))
	s.advance(s.remaining+1.)
	game.build_or_launch(1)
	assert(s.bodies[1]=="1" and s.sent=="11" and s.weighted_sent=="20" and s.gain()==0)
	s.advance(ceil(s.PRICES[s.level]/s.rate()/s.speed())+1)
	game.upgrade()
	assert(s.level==4)
	game.space.turn(-game.space.yaw,0)
	game.space.rocks.objects[1].age=3.0
	game.clear(game.notice)
	await snapshot("asteroide")
	assert(game.space.rocks.objects.size()==2)
	assert(s.gain()==0)
	game.bulk=true
	for i in 3:
		s.advance(100)
		assert(s.build(0,true))
		s.advance(s.remaining+1.)
		s.launch()
	assert(s.gain()>=5)
	var before:String=s.sent
	var before_progress:String=s.progress_text
	game.big_bang()
	await snapshot("bang")
	game.reset_universe()
	assert(s.bangs==1 and s.knowledge()==18 and s.stock==0 and s.multiplier()==3 and s.sent==before and s.progress_text==before_progress and s.gain()==0)
	game.atlas()
	game.read_entry("Débris")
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
	assert(restored.knowledge()==18 and restored.stock==800 and restored.bangs==1 and restored.sent==before and restored.puzzle_wait>0 and restored.offered.has(1))
	restored.sealed = 400
	restored.challenge = Research.generate_atoms()
	assert(restored.save_game(SAVE))
	game.queue_free()
	await process_frame
	game = load("res://main.tscn").instantiate()
	game.save_path = SAVE
	root.add_child(game)
	assert(game.dialog=="offline" and not game.intro and game.space.machines.size()==6)
	game.state.challenge.deadline = 0
	await process_frame
	await process_frame
	assert(game.dialog=="" and game.state.sealed==0 and game.state.stock==800)
	DirAccess.remove_absolute(SAVE)
	await test_no_reset()
	test_early_pacing()
	for i in game.state.BODIES.size(): game.space.rocks.launch(i,false)
	await process_frame
	await process_frame
	assert(game.space.rocks.objects.size()==18)
	await snapshot("populations")
	print("OK : prologue, rotation, 6 machines, 8 énigmes, 2 lancements, renaissance, défi et sauvegarde")
	quit()

func test_no_reset():
	var Economy = load("res://economy.gd")
	var s = Economy.new()
	s.solved=[0]
	while s.level<s.MODULES.size():
		if s.level==0: s.earn(50)
		else: s.advance(ceil(s.PRICES[s.level]/(s.rate()*s.speed()))+1)
		assert(s.upgrade())
	assert(s.bangs==0 and s.sent=="0" and s.gain()==0)
	for i in s.BODIES.size():
		var target:String = s.C.TARGETS[i]
		var rounds:=0
		while s.missing(i)!="0" and rounds<20:
			s.advance(ceil((float(s.missing(i))*s.COSTS[i])/s.rate()/s.speed())+1)
			assert(s.build(i,true))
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
	assert(s.build(0,true))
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
	assert(first_debris>180. and seconds>1800.)
	print("Rythme ×1, 3 clics/s : débris %.1f min ; astéroïde %.1f min" % [first_debris/60.,seconds/60.])
