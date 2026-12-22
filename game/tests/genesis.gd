extends SceneTree
## Big Bang : film, remise à zéro complète et répartition obligatoire des points.
## godot --headless --path game --script res://tests/genesis.gd
const SAVE="user://test-bigbang.json"
var failures:=0
var game
var state

func _initialize(): run.call_deferred()

func check(condition:bool,text:String):
	if condition: return
	failures+=1
	print("ÉCHEC  ",text)

func open_game():
	game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	state=game.state

func key(code:int):
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	root.push_input(event)

func run():
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	await open_game()
	state.sound=false
	state.arrived=true
	state.solved=[0,3]
	state.puzzle_wait=99999.
	if game.intro: game.enter_ship()
	game.close_dialog()
	state.level=9
	state.known_collector=10
	state.big_bang_discovered=true
	state.stock=4e8
	state.comfort["studied"]={"2":3}
	state.comfort["breaches"]=[{"yaw":10.,"y":0.,"west":true,"mend":0,"kind":0,"slot":1}]
	game.threats.restore()
	for entry in ["pole:industry","foundry","automates","archives"]:
		state.researched[entry]=true
		state.built[entry]=true
	state.foundry_rank=3
	state.known_foundry=3
	for kind in 5:
		state.record_launch(kind,"30")
		game.space.rocks.launch(kind,false,"30")
	state.factory_ranks[0]=2
	state.cycle_value=state.threshold()+"0"
	var pages:int=state.atlas.size()
	game.refresh()
	# Avant : les points ne se dépensent nulle part.
	state.points=9
	state.prestige_earned=9
	check(not state.can_prestige(0) and not state.buy_prestige(0),"Aucune dépense hors d'un Big Bang")
	game.big_bang()
	check(game.dialog=="bang","L'écran du Big Bang s'ouvre")
	var gift:int=state.gain()
	check(gift>=5,"Le Big Bang rapporte des points")
	game.reset_universe()
	check(game.dialog=="genesis" and game.genesis!=null and not game.genesis.finished,"La cinématique se joue d'abord")
	check(state.stock==0. and state.level==0 and state.known_collector==0 and state.sent=="0" and state.weighted_sent=="0" and state.progress_text=="0 %","Matière, collecteur et progression à zéro")
	check(state.researched.is_empty() and state.built.is_empty() and state.foundry_rank==-1 and state.known_foundry==-1 and state.factory_ranks.max()==0,"Plans, machines et automates à zéro : %s" % [[state.researched,state.built,state.foundry_rank,state.known_foundry,state.factory_ranks]])
	check(state.bodies.all(func(value): return value=="0") and state.manual_sent.all(func(value): return value=="0") and state.credited.all(func(value): return value=="0"),"Quantités à zéro")
	check(game.space.rocks.objects.is_empty() and game.space.rocks.auto_flights.is_empty(),"Le ciel est vide")
	check(state.solved==[0,3] and state.atlas.size()>=pages and state.comfort.studied=={"2":3},"Expériences, Atlas et rencontres sont gardés")
	check(not state.comfort.has("breaches") and state.hull()==1.,"La coque est neuve")
	check(state.points==9+gift and state.bangs==1,"Les points sont crédités")
	# Rien d'autre n'est possible tant que les points attendent.
	for i in 400: game.genesis._process(.1)
	check(game.genesis.finished and game.genesis.get_node_or_null("Repartition")!=null,"Le film s'ouvre sur la répartition")
	for code in [KEY_ESCAPE,KEY_O,KEY_M,KEY_F,KEY_L,KEY_1,KEY_SPACE,KEY_ENTER]:
		key(code)
		await process_frame
	check(game.dialog=="genesis" and state.allocating() and not game.genesis.leaving,"Aucune touche ne contourne la répartition")
	var before:Vector3=game.space.player_position
	for i in 5: await process_frame
	check(game.space.player_position==before,"Le joueur ne marche pas pendant la répartition")
	game.genesis.spend(1)
	check(state.prestige_ranks[1]==1 and state.points==7+gift,"Un niveau placé")
	game.genesis.take_back(1)
	check(state.prestige_ranks[1]==0 and state.points==9+gift,"Un niveau repris")
	game.genesis.spend(2)
	game.save(true)
	# Fermer le jeu au milieu ne fait rien perdre et ne contourne rien.
	game.queue_free()
	await process_frame
	await open_game()
	for i in 4: await process_frame
	check(game.dialog=="genesis" and game.genesis.finished and state.prestige_ranks[2]==1 and state.allocating(),"La répartition reprend au redémarrage")
	state.sound=false
	while state.affordable():
		for i in 5: if state.can_prestige(i): game.genesis.spend(i)
	check(state.prestige_ranks.all(func(rank): return int(rank)==1),"Un premier Big Bang ouvre un niveau par bonus : %s" % [state.prestige_ranks])
	game.genesis.leave(false)
	await create_timer(1.3).timeout
	check(game.dialog=="" and game.genesis==null and not state.allocating() and game.space.visible,"Le joueur retrouve l'Arche")
	check(not state.can_prestige(0),"Les points restants attendent le prochain Big Bang")
	check(state.rate()>=0. and state.multiplier()==3.,"Production de base multipliée par 3")
	# Sans aucun astre ni son, le film se prépare aussi.
	state.cycle_value=state.threshold()+"0"
	state.comfort["soft_flashes"]=true
	game.reset_universe()
	check(game.dialog=="genesis" and state.bangs==2,"Un Big Bang sans astre reste possible")
	for i in 400: game.genesis._process(.1)
	check(game.genesis.finished,"Le film se termine")
	for tail in ["",".secours",".tmp"]:
		if FileAccess.file_exists(SAVE+tail): DirAccess.remove_absolute(SAVE+tail)
	if failures==0: print("Big Bang validé : film, remise à zéro, répartition obligatoire et reprise")
	quit(failures)
