extends SceneTree
## Rencontres dangereuses : délai, approche, esquive, tir, impact et réparation.
## godot --headless --path game --script res://tests/threats.gd
const SAVE="user://test-dangers.json"
const Keepout=preload("res://keepout.gd")
var failures:=0
var game
var state
var threats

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
	threats=game.threats
	state.sound=false
	state.arrived=true
	if not state.solved.has(0): state.solved.append(0)
	state.puzzle_wait=99999.
	if game.intro: game.enter_ship()
	game.close_dialog()
	game.set_process(false)
	game.space.player_position=game.space.POLE_HOME
	game.space.yaw=0.
	game.space.pitch=-4.
	game.space.update_camera()

func margin()->float:
	var least:=INF
	for body in threats.current.get("bodies",[]):
		if is_instance_valid(body.node): least=minf(least,Keepout.gap(body.node.position)-body.size*.5)
	return least

func aim_at(body:Dictionary)->Vector2:
	return game.space.camera.unproject_position(body.node.global_position)

func run():
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	await open_game()
	for i in 3000: threats.step(4.)
	check(not threats.busy() and not state.comfort.has("danger_in"),"Aucun danger avant le premier lancement")
	state.level=8
	state.known_collector=9
	state.researched["pole:industry"]=true
	for kind in 3: state.record_launch(kind,"12")
	game.refresh()
	await process_frame
	delai()
	esquive()
	tir()
	baies()
	gestes()
	await impact()
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	for tail in [".secours",".tmp"]:
		if FileAccess.file_exists(SAVE+tail): DirAccess.remove_absolute(SAVE+tail)
	if failures==0: print("Dangers validés : délai de 30 à 90 min, esquive, tir, impact, réparation et sauvegarde")
	quit(failures)

func delai():
	var least:=INF
	var most:=0.
	for i in 400:
		threats.schedule()
		var wait:float=state.comfort.danger_in
		least=minf(least,wait)
		most=maxf(most,wait)
	check(least>=1800. and most<=5400. and least<2100. and most>5100.,"Délai entre 30 et 90 minutes : %f à %f" % [least,most])
	# Le délai n'avance pas plus vite que le jeu, et rien ne part pendant un écran.
	state.comfort["danger_in"]=1.
	game.settings()
	for i in 20: threats.step(.5)
	check(not threats.busy(),"Aucun danger ne commence pendant un écran")
	game.close_dialog()
	game.space.set_observation(true)
	threats.step(.5)
	check(not threats.busy(),"Aucun danger ne commence au télescope")
	game.space.set_observation(false)
	threats.step(.5)
	check(threats.busy() and float(state.comfort.danger_in)>=1800.,"Le danger commence dans la cabine, et le suivant est déjà fixé")
	# Un écran ouvert suspend l'approche.
	var age:float=threats.current.age
	game.settings()
	for i in 200: threats.step(.5)
	check(is_equal_approx(threats.current.age,age),"Un écran ouvert suspend l'approche")
	game.close_dialog()
	threats.clear()

func esquive():
	for west in [true,false]:
		game.space.industry_open=true
		game.space.player_position=game.space.POLE_HOME if west else game.space.POLE_INDUSTRY
		game.space.update_camera()
		for heading in [0.,70.,160.,-110.,-50.]:
			game.space.yaw=heading
			game.space.update_camera()
			for kind in 3:
				threats.begin(kind)
				for i in 200: threats.step(.1)
				var stock:float=state.stock
				threats.pull(west)
				check(threats.aligning,"Le levier ouvre l'aiguille")
				threats.needle=asin(clampf((threats.zone+.3 if threats.zone<.5 else threats.zone-.3)*2.-1.,-1.,1.))
				threats.ignite()
				check(threats.current.phase=="alerte" and not threats.aligning and threats.cooling>0.,"Une poussée mal réglée laisse une autre chance")
				threats.pull(west)
				check(not threats.aligning,"Il faut un instant avant de réessayer")
				for i in 20: threats.step(.1)
				threats.pull(west)
				threats.needle=asin(threats.zone*2.-1.)
				threats.ignite()
				check(threats.current.phase=="esquive" and state.stock>stock,"L'esquive réussit et rapporte de la matière")
				var least:=INF
				var steps:=0
				while threats.busy() and steps<200:
					threats.step(.05)
					least=minf(least,margin())
					steps+=1
				check(steps<200 and least>.5,"Esquive sans contact : marge %.2f m, cap %d" % [least,heading])
	check(threats.breaches.is_empty() and state.hull()==1.,"Une esquive ne laisse aucune fissure")
	game.space.player_position=game.space.POLE_HOME
	game.space.yaw=0.
	game.space.update_camera()

func tir():
	for kind in 3:
		game.space.yaw=0.
		game.space.target=null
		game.space.update_camera()
		threats.begin(kind)
		for i in 30: threats.step(.1)
		check(not threats.catch(Vector2(40,860)),"Un clic à côté ne tire pas")
		var shots:=0
		for body in threats.current.bodies.duplicate():
			while body.state=="vient" and shots<60:
				if threats.catch(aim_at(body)): shots+=1
				for i in 12: threats.step(.05)
		check(not threats.busy() and shots>=2 and shots<20,"Toutes les roches sont détruites : %d tirs" % shots)
	check(threats.breaches.is_empty() and int(state.comfort.dangers.tir)==3 and int(state.comfort.dangers.esquive)==30,"Le bilan des dangers est tenu")

# Où que regarde le joueur, chaque fissure se voit et se répare depuis l'arrêt proposé.
func baies():
	var space=game.space
	for key in ["foundry","automates","archives","collector"]:
		state.researched[key]=true
		state.built[key]=true
	state.big_bang_discovered=true
	game.refresh()
	for west in [true,false]:
		for heading in range(-180,180,24):
			space.player_position=space.POLE_HOME if west else space.POLE_INDUSTRY
			space.yaw=heading
			space.pitch=0.
			space.target=null
			space.update_camera()
			threats.begin(0)
			for body in threats.current.bodies.duplicate(): threats.strike(body)
			threats.clear()
			while not threats.breaches.is_empty():
				space.face_breach(threats.breaches[0].node.position)
				for i in 60: space._process(.05)
				var at:Vector2=space.camera.unproject_position(threats.breaches[0].node.global_position)
				check(space.hit(at)==space.BREACH and threats.breach_hit(space.camera.position,-space.camera.global_basis.z)==0,"Fissure hors d'atteinte : cap %d, vitre %d" % [heading,threats.breaches[0].record.yaw])
				for i in threats.MENDS: threats.mend(0)
	# Une fissure enregistrée avant cette règle, derrière une machine, rejoint une vitre libre.
	state.comfort["breaches"]=[{"yaw":-45.,"y":.12,"west":true,"mend":0.,"kind":0.,"slot":3.}]
	threats.restore()
	check(threats.clear_bay(state.comfort.breaches[0].yaw,true),"Une ancienne fissure cachée devient réparable")
	for i in threats.MENDS: threats.mend(0)
	check(threats.REWARDS.repare*threats.MAX_BREACHES<=threats.REWARDS.esquive,"Encaisser ne rapporte pas plus qu'esquiver")
	state.big_bang_discovered=false
	space.player_position=space.POLE_HOME
	game.refresh()

func press(code:int):
	var event:=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=true
	game._input(event)

func click(at:Vector2):
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=at
		event.pressed=down
		game._input(event)

func live(seconds:float):
	for i in int(seconds*30.):
		game.space._process(1./30.)
		game._process(1./30.)

# Les vraies touches et les vrais clics, en mode « Regard » puis « Curseur ».
func gestes():
	var gaze=game.gaze
	gaze.enabled=true
	game.science_queue.clear()
	state.milestone_events.clear()
	for free in [false,true]:
		if free: state.comfort["free_mouse"]=true
		else: state.comfort.erase("free_mouse")
		for keys in [true,false]:
			threats.begin(1)
			game.space.player_position=game.space.POLE_HOME+Vector3(-1.,0.,1.)
			live(.2)
			gaze.adapt()
			check(gaze.steering!=free,"La souris suit le réglage")
			game.dock.open(1)
			gaze.adapt()
			press(KEY_R)
			gaze.adapt()
			check(game.dock.opened<0 and gaze.steering!=free,"R referme un tiroir resté ouvert")
			live(2.)
			check(game.space.at_lever() and game.space.hit(gaze.CENTER)==game.space.LEVER,"R mène au levier, juste sous le regard")
			if keys: press(KEY_R)
			else: click(gaze.CENTER)
			check(threats.aligning,"Le levier se tire (clavier %s, curseur %s)" % [keys,free])
			live(.1)
			threats.needle=asin(threats.zone*2.-1.)
			if keys: press(KEY_SPACE)
			else: click(Vector2(760,120)) # Sur le cadran lui-même.
			check(threats.current.get("phase","")=="esquive","L'aiguille s'arrête (clavier %s, curseur %s)" % [keys,free])
			threats.clear()
	state.comfort.erase("free_mouse")
	# Rien ne couvre une alerte, et une autre fenêtre la suspend.
	threats.begin(1)
	live(.2)
	state.milestone_events.append(0)
	live(.2)
	check(game.dialog=="" and game.alert.banner.visible,"Une famille complète attend la fin de l'alerte")
	state.milestone_events.clear()
	game.find_family(1)
	game.signs._process(.1)
	check(not game.signs.banner.visible,"Le bandeau de recherche laisse la place à l'alerte")
	game.stop_finding()
	gaze.focused=false
	var age:float=threats.current.age
	live(1.)
	check(is_equal_approx(age,threats.current.age),"Une fenêtre à l'arrière-plan suspend l'approche")
	threats.clear()
	state.comfort["danger_in"]=0.
	threats.step(1.)
	check(not threats.busy(),"Aucun danger ne commence sans le joueur")
	gaze.focused=true
	gaze.enabled=false
	gaze.steering=false
	game.space.player_position=game.space.POLE_HOME
	game.space.target=null
	game.space.yaw=0.
	game.space.update_camera()
	threats.schedule()
	game.clear(game.notice)

func impact():
	var full:float=state.rate()
	threats.begin(0)
	var seconds:=0.
	while threats.busy() and seconds<80.:
		threats.step(.05)
		seconds+=.05
	check(seconds>=threats.WARNING-1. and seconds<threats.WARNING+6.,"Le joueur a %d s pour réagir" % seconds)
	check(threats.breaches.size()==3 and is_equal_approx(state.rate(),full*.64),"Trois impacts : production à 64 %%, ici %f" % (state.rate()/full))
	state.comfort["danger_in"]=0.
	threats.step(1.)
	check(not threats.busy(),"Aucun nouveau danger tant que la coque est très abîmée")
	for item in threats.breaches: check(absf(Keepout.gap(item.node.position))<.5,"La fissure est dans la vitre")
	# Les fissures survivent à une fermeture du jeu.
	threats.mend(1)
	game.save(true)
	game.queue_free()
	await process_frame
	await open_game()
	check(threats.breaches.size()==3 and int(threats.breaches[1].record.mend)==1 and is_equal_approx(state.hull(),.64),"Les fissures sont enregistrées")
	var first:Node3D=threats.breaches[0].node
	game.space.face_breach(first.position)
	for i in 60: game.space._process(.05)
	var ray:Vector3=(first.position-game.space.camera.position).normalized()
	check(threats.breach_hit(game.space.camera.position,ray)==0,"La fissure se vise depuis l'arrêt proposé")
	check(game.space.hit(Vector2(game.space.camera.unproject_position(first.global_position)))==game.space.BREACH,"La fissure se clique")
	for k in 3:
		for i in threats.MENDS: if threats.breaches.size()>0: threats.mend(0)
	check(threats.breaches.is_empty() and state.hull()==1. and not state.comfort.has("breaches"),"La coque est réparée")
	# Le levier se clique dans chaque pôle.
	game.space.go_to_lever()
	for i in 60: game.space._process(.05)
	var knob:Vector3=game.space.lever_spot(true)+Vector3(0.,-.52,0.)
	check(game.space.hit(game.space.camera.unproject_position(knob))==game.space.LEVER,"Le levier se clique")
	# Un Big Bang rend une Arche neuve.
	threats.begin(1)
	while threats.busy(): threats.step(.1)
	check(not threats.breaches.is_empty(),"Un astéroïde laisse une fissure")
	threats.renew()
	check(threats.breaches.is_empty() and state.hull()==1.,"Un Big Bang efface les fissures")
