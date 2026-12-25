extends SceneTree
## Tâches de bord : chacune se réussit avec les vrais gestes, une tâche délaissée
## s'efface, et le joueur n'attend jamais plus de cinq minutes. Médaillons du plafond.
const SAVE="user://test-duties.json"
const C=preload("res://campaign.gd")
const Astro=preload("res://astronomy.gd")
var game
var duties
var faults:=0

func _initialize(): run.call_deferred()

func check(fine:bool,text:String):
	if not fine:
		faults+=1
		printerr("ÉCHEC : "+text)

func click_at(point:Vector2):
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
		event.position=point
		game._input(event)

func run():
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	game.enter_ship()
	game.close_dialog()
	game.set_process(false)
	var state=game.state
	var space=game.space
	duties=game.duties
	state.sound=false
	state.solved=[0]
	game.gaze.focused=true
	for i in 2000: duties.step(1.)
	check(duties.current.is_empty(),"Aucune tâche avant le premier lancement")
	state.level=12
	state.known_collector=12
	for key in ["pole:industry","collector","foundry","archives","automates"]: state.researched[key]=true
	for key in ["collector","foundry","archives","automates"]: state.built[key]=true
	for kind in 9:
		state.credited[kind]="40"
		state.bodies[kind]="40"
		state.atlas.append(C.NAMES[kind])
		space.rocks.launch(kind,false)
	state.stock=0.
	state.puzzle_wait=9e9
	game.refresh()
	space.advance_station_animations(9.)
	check(duties.possible().size()==5,"Les cinq tâches sont possibles : "+str(duties.possible()))

	# 1. Gouttes : en marchant sur place d'une goutte à l'autre, et en sautant.
	space.player_position=space.POLE_HOME
	space.update_camera()
	var before:float=state.stock
	duties.begin("gouttes")
	check(duties.current.drops.size()==8 and duties.current.drops.any(func(drop): return drop.at.y>.6),"Huit gouttes, dont des hautes")
	for drop in duties.current.drops: check(space.can_stand(Vector3(drop.at.x,0.,drop.at.z)),"Une goutte est accessible")
	var high:Dictionary=duties.current.drops.filter(func(drop): return drop.at.y>.6)[0]
	space.player_position=Vector3(high.at.x,0.,high.at.z)
	space.update_camera()
	for i in 40: duties.gather(.05)
	check(not high.taken,"Une goutte haute demande de sauter")
	var guard:=0
	while not duties.current.is_empty() and guard<60:
		guard+=1
		var drop:Dictionary=duties.current.drops[0]
		space.player_position=Vector3(drop.at.x,0.,drop.at.z)
		space.lift=.36 if drop.at.y>.5 else 0.
		space.update_camera()
		for i in 12: if not duties.current.is_empty(): duties.step(.05)
	space.lift=0.
	check(duties.current.is_empty() and state.stock>before,"Les gouttes sont toutes prises, avec une récompense")

	# 2. Éclats : de vrais clics vers le ciel.
	space.player_position=space.POLE_HOME
	space.yaw=0.
	space.pitch=0.
	space.update_camera()
	duties.begin("fragments")
	check(not duties.catch(Vector2(720,860)),"Un clic à côté ne compte pas")
	guard=0
	while not duties.current.is_empty() and guard<900:
		guard+=1
		duties.step(.1)
		for rock in duties.current.get("rocks",[]):
			var at:Vector2=space.camera.unproject_position(rock.node.global_position)
			if space.camera.is_position_behind(rock.node.global_position) or absf(at.x-720.)>560. or absf(at.y-440.)>200.: continue
			var count:int=duties.current.have
			click_at(at)
			check(duties.current.is_empty() or duties.current.have>count,"Le clic désintègre l'éclat visé")
			break
	check(duties.current.is_empty(),"Huit éclats désintégrés")
	var K:=preload("res://keepout.gd")
	duties.begin("fragments")
	for i in 400:
		duties.step(.1)
		for rock in duties.current.rocks: check(K.gap(rock.node.position)>rock.size*.5+1.,"Un éclat reste loin de la coque")

	# 3. Collecteur : l'anneau, au bon moment puis au mauvais.
	duties.begin("accord")
	space.travel_to(1)
	for i in 200: space.advance_transit(.05)
	guard=0
	while not duties.current.is_empty() and guard<6000:
		guard+=1
		duties.step(.02)
		if duties.current.is_empty(): break
		var off:float=absf(duties.current.ring.position.y-duties.current.target)
		var had:int=duties.current.have
		if guard%50==0 and off>.2:
			game.use_machine(1)
			check(duties.current.have==had,"Un clic à contretemps ne compte pas")
		elif off<.05: game.use_machine(1)
	check(duties.current.is_empty() and state.level==12,"Le Collecteur est réglé, sans rien construire")
	check(not state.collector_open() or state.collector_share()>0.,"Le réglage avance la jauge")

	# 4. Automates : la suite montrée, une erreur, puis la bonne réponse.
	duties.begin("memoire")
	space.travel_to(2)
	for i in 400: space.advance_transit(.05)
	space.yaw=space.station_heading(2)
	space.pitch=-8.
	space.target=null
	space.update_camera()
	guard=0
	var failed:=false
	while not duties.current.is_empty() and guard<4000:
		guard+=1
		duties.step(.05)
		if duties.current.is_empty() or duties.current.phase!="repete": continue
		var wanted:int=duties.current.suite[duties.current.at]
		var cell:int=wanted
		if not failed:
			cell=(wanted+7)%18
			failed=true
		var board:Node3D=space.works.board
		var spot:Vector3=board.global_transform*Vector3(((cell%6)+.5)/6.*1.11-.555,.325-(floorf(cell/6.)+.5)/3.*.65,0.)
		game.origin=space.camera.unproject_position(spot)
		check(duties.pane(game.origin)==cell,"La vitrine visée est la bonne")
		check(space.hit(game.origin)==2,"La vitrine se vise sur les Automates")
		game.use_machine(2)
		check(game.dialog=="","L'écran des Automates ne s'ouvre pas pendant la suite")
		if cell!=wanted: check(duties.current.phase=="montre","Une erreur rejoue la suite")
	check(duties.current.is_empty() and failed,"Les trois suites sont refaites")

	# 5. Atlas : trois comparaisons.
	duties.begin("tailles")
	game.use_machine(4)
	check(game.dialog=="duty","La page s'ouvre à l'Atlas")
	guard=0
	while not duties.current.is_empty() and guard<400:
		guard+=1
		if duties.current.clock<0.:
			var sizes:Array=duties.current.pick.map(func(kind): return Astro.diameter(kind))
			check(Astro.diameter(duties.current.answer) in [sizes.max(),sizes.min()],"La réponse est l'extrême demandé")
			duties.answer(duties.current.pick.find(duties.current.answer))
		duties.step(.2)
	check(duties.current.is_empty() and game.dialog=="","Trois bonnes réponses ferment la page")
	check(game.feats.counted("taches")==5.,"Les cinq tâches sont comptées dans le carnet")

	# Temps mort : un joueur qui ne touche à rien pendant trois heures.
	space.player_position=space.POLE_HOME
	space.update_camera()
	var empty:=0.
	var longest:=0.
	var kinds:={}
	for i in 21600:
		if not game.threats.busy(): game.passages.step(.5)
		duties.step(.5)
		if duties.current.is_empty() and game.passages.current.is_empty(): empty+=.5
		else: empty=0.
		if not duties.current.is_empty(): kinds[duties.current.type]=true
		longest=maxf(longest,empty)
	check(longest<240.,"Jamais plus de quatre minutes sans qu'il se passe quelque chose (%d s)" % int(longest))
	check(kinds.size()==5,"Toutes les tâches reviennent")
	duties.finish(false)
	game.passages.finish()

	# Bandeau : toujours ce qu'il y a de plus utile.
	game.missions.toast={}
	game.feats.ready.clear()
	state.known_collector=13
	state.level=12
	state.collector_paid=state.collector_price()*.25
	state.stock=state.rate()*state.POUR_TIME*1.01
	game.missions.refresh()
	check(game.missions.strip_name.text=="Verse ta matière" and game.missions.strip_note.text.contains("25 %"),"Le bandeau propose de verser : "+game.missions.strip_name.text)
	duties.begin("gouttes")
	check(game.missions.strip_name.text==duties.title(),"Le bandeau suit la tâche en cours")
	duties.finish(false)

	# Médaillons : places vides, titre, compte, visée et texte.
	state.comfort["studied"]={"4":2,"5":1,"7":1}
	space.shell.show_collection(state.comfort.studied,game.portraits,false)
	check(space.shell.badge_title.text.contains("3 / 18"),"Le titre compte les rencontres")
	space.yaw=0.
	space.pitch=20.
	space.update_camera()
	for kind in [4,6,7,17]:
		var seen:Node3D=space.shell.badges[kind].node
		space.look_at_sky(seen.global_position-space.camera.global_position)
		space.yaw=float(space.target)
		space.pitch=space.target_pitch
		space.target=null
		space.update_camera()
		var id:int=space.hit(space.camera.unproject_position(seen.global_position))
		check(seen.visible and id==space.BADGE+kind,"Le médaillon %d se vise (%d)" % [kind,id])
	check(game.encounter_text(7).contains("étudiée") and game.encounter_text(6).contains("elle") and game.encounter_text(17).contains("vide"),"Chaque médaillon s'explique")
	print("TÂCHES : attente la plus longue %d s · %d défaut(s)" % [int(longest),faults])
	game.queue_free()
	await process_frame
	for suffix in ["",".secours",".tmp"]: if FileAccess.file_exists(SAVE+suffix): DirAccess.remove_absolute(SAVE+suffix)
	quit(1 if faults>0 else 0)
