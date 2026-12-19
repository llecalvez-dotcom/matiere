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
	game.state.sound = false
	var s = game.state
	await process_frame
	await snapshot("atelier")
	click_at(Vector2(507,704))
	assert(s.stock==1 and s.best==0.0000001)
	click_at(game.space.CENTER)
	assert(s.stock==2 and game.hold==0)
	click_at(Vector2(590,835))
	assert(game.dialog=="lab")
	await snapshot("labo")
	game.open_puzzle(0)
	game.validate_puzzle()
	assert(s.solved.is_empty())
	game.adjust(0,1)
	game.adjust(2,1)
	game.validate_puzzle()
	assert(s.solved==[0])
	game.close_dialog()
	while s.stock<50: game.harvest_click()
	game.upgrade()
	assert(s.level==1)
	s.advance(34)
	game.build_or_launch(0)
	assert(s.launch()==-1)
	s.advance(3)
	game.build_or_launch(0)
	assert(s.bodies[0]==1)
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
	assert(s.bodies[1]==1)
	game.upgrade()
	assert(s.level==4)
	game.navigate(3)
	await snapshot("univers")
	game.navigate(0)
	game.big_bang()
	await snapshot("bang")
	game.reset_universe()
	assert(s.bangs==1 and s.knowledge()==18 and s.stock==0 and s.multiplier()==3)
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
	assert(restored.knowledge()==18 and restored.stock==800 and restored.bangs==1)
	restored.sealed = 400
	restored.challenge = Research.generate_atoms()
	assert(restored.save_game(SAVE))
	game.queue_free()
	await process_frame
	game = load("res://main.tscn").instantiate()
	game.save_path = SAVE
	root.add_child(game)
	assert(game.dialog=="offline" and game.stage.get_child_count()>0)
	game.state.challenge.deadline = 0
	await process_frame
	await process_frame
	assert(game.dialog=="" and game.state.sealed==0 and game.state.stock==800)
	DirAccess.remove_absolute(SAVE)
	print("OK : 8 énigmes, 2 lancements, renaissance, défi et sauvegarde")
	quit()
