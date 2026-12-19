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
	assert(s.solved==[0])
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
	s.advance(34)
	game.puzzle_wait=0.
	await process_frame
	await process_frame
	assert(game.dialog=="offer")
	await snapshot("offre-enigme")
	game.close_dialog()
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
	s.advance(3)
	game.refresh()
	click_at(Vector2(951,344))
	assert(s.bodies[0]=="1" and s.sent=="1" and s.progress_text!="0 %")
	for i in range(1,8):
		while s.level<Research.LEVELS[i]:
			s.advance(100)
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
	s.advance(120)
	game.build_or_launch(1)
	s.advance(11)
	game.build_or_launch(1)
	assert(s.bodies[1]=="1")
	game.upgrade()
	assert(s.level==4)
	game.space.turn(-game.space.yaw,0)
	game.space.rocks.objects[1].age=2.18
	game.clear(game.notice)
	await snapshot("asteroide")
	assert(game.space.rocks.objects.size()==2)
	assert(s.gain()==0)
	game.bulk=true
	for i in 3:
		s.advance(100)
		s.build(0)
		s.advance(3)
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
	assert(restored.knowledge()==18 and restored.stock==800 and restored.bangs==1 and restored.sent==before)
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
	assert(s.sent==s.total)
	print("OK : victoire sans Big Bang, 35 technologies, 18 objectifs exacts")
