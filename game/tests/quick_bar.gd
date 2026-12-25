extends SceneTree
## Barre du bas : petites actions, limites à distance, recherche d'une famille,
## banquettes et visibilité immédiate d'un envoi.
## godot --headless --path game --script res://tests/quick_bar.gd
const SAVE="user://test-quick-bar.json"
const Economy=preload("res://economy.gd")
var game
var space
var state
var failures:=0

func _initialize(): run.call_deferred()

func check(condition:bool,text:String):
	if condition: return
	failures+=1
	push_error(text)
	print("ÉCHEC  ",text)

func press(code:Key):
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.physical_keycode=code
		event.pressed=down
		root.push_input(event,true)

func click_at(point:Vector2):
	for down in [true,false]:
		var mouse:=InputEventMouseButton.new()
		mouse.button_index=MOUSE_BUTTON_LEFT
		mouse.position=point
		mouse.global_position=point
		mouse.pressed=down
		root.push_input(mouse,true)

func slot_center(id:int)->Vector2:
	var button:Button=game.dock.slots[id].button
	return button.global_position+button.size*.5

func run():
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	game.enter_ship()
	state=game.state
	space=game.space
	state.solved=[0]
	state.sound=false
	game.close_dialog()
	game.refresh()
	await process_frame
	check(game.dock.shown.has(0) and not game.dock.shown.has(5),"La barre ne montre que les machines découvertes")
	# Machines connues mais pas encore construites : chaque tiroir s'ouvre sans agir.
	for id in ["pole:industry","foundry","automates","archives"]: state.researched[id]=true
	state.known_collector=1
	game.refresh()
	for id in game.dock.shown+[game.dock.FINDER]:
		game.dock.open(id)
		await process_frame
		check(game.dock.opened==id,"Le tiroir %d s'ouvre avant construction" % id)
	game.dock.close()
	# Icônes seules : le nom n'apparaît qu'au survol, et l'Atlas n'y est pas.
	var written:Array=game.dock.bar.find_children("*","Label",true,false).filter(func(item): return item.text!="" and item.is_visible_in_tree())
	check(written.is_empty() and not game.dock.shown.has(4),"La barre ne porte que des icônes")
	check(game.dock.bar.size.y<=50. and game.dock.bar.size.x<=560.,"La barre reste petite : %s" % game.dock.bar.size)
	check(game.dock.tools.is_empty(),"Les outils arrivent avec ce qu'ils montrent")
	state.credited[1]="1"
	game.refresh()
	check(game.dock.tools.has(2) and game.dock.tools.has(3),"La carte et le carnet arrivent avec le premier astéroïde")
	for spot in [slot_center(0),game.dock.tool_center(3),Vector2(720,400)]:
		var glide:=InputEventMouseMotion.new()
		glide.position=spot
		glide.global_position=spot
		root.push_input(glide,true)
		await process_frame
		check(game.dock.bubble.visible==(spot.y>800.),"Le nom suit le survol")
	state.credited[1]="0"
	game.refresh()
	check(not game.craft_from_bar(0,1),"Rien ne se fabrique avant la construction de la Fonderie")
	# Règles à distance.
	state.stock=1.e9
	check(not state.pocket_build(0,1),"Pas de fabrication à distance sans Fonderie")
	state.level=16
	state.known_collector=16
	state.foundry_rank=8
	for id in ["collector","foundry","automates","archives"]:
		state.built[id]=true
	state.researched["pole:industry"]=true
	for i in 8:
		state.credited[i]="200000"
		state.bodies[i]="40"
	state.stock=1.e30
	check(not state.pocket_can(4,1),"Une planète se fabrique sur place")
	check(not state.pocket_can(0,10) and not state.pocket_can(0,50),"Les gros lots se fabriquent sur place")
	game.refresh()
	await process_frame
	check(game.dock.shown.has(5),"La Fonderie apparaît dans la barre (écran ouvert : « %s »)" % game.dialog)
	# Un clic sur la barre n'agit pas sur la machine située derrière.
	var harvested:int=state.clicks.size()
	click_at(slot_center(5))
	await process_frame
	check(game.dock.opened==5,"Le clic ouvre le tiroir de la Fonderie")
	check(state.clicks.size()==harvested and game.dialog=="","Le clic sur la barre ne touche pas la cabine")
	var before:float=state.stock
	var sent:String=state.credited[1]
	check(game.craft_from_bar(1,3),"Petit lot de trois astéroïdes")
	check(state.construction==1 and state.batch=="3","La commande est en fabrication")
	check(state.stock<=before and state.pocket_order(),"La matière est dépensée et le lot peut partir de la barre")
	check(not game.craft_from_bar(0,1),"Une seule fabrication à la fois")
	state.remaining=0.
	var heading:=Vector3.ZERO
	game.dock.launch_small()
	check(state.credited[1]==str(int(sent)+3),"Trois objets comptés, exactement")
	check(space.salvo.size()==3,"Trois astres distincts partent")
	check(game.landings.size()==1 and game.tally.feed.is_empty(),"L'annonce attend l'arrivée des astres")
	state.factory_events=[{"kind":0,"quantity":"500"},{"kind":2,"quantity":"9"}]
	game.process_factory_launches()
	game.process_arrivals()
	check(game.landings.size()==1 and game.tally.feed.is_empty() and state.factory_events.is_empty() and game.signs.glints.is_empty(),"Les automates n'affichent rien")
	for entry in space.salvo:
		heading+=entry.direction
		check(entry.motion_start>space.rocks.navigation.time+5.,"L'astre reste en vue avant de dériver")
	for entry in space.salvo: check(entry.direction.angle_to(heading.normalized())<.95,"Les nouveaux astres arrivent groupés dans la vue")
	Engine.time_scale=8.
	var limit:=Time.get_ticks_msec()+8000
	while not space.rocks.flights.is_empty() and Time.get_ticks_msec()<limit: await process_frame
	Engine.time_scale=1.
	check(space.rocks.flights.is_empty(),"Les astres rejoignent leur place")
	check(game.landings.is_empty() and game.tally.feed.size()==1 and game.tally.feed[0].kind==1,"L'envoi est annoncé à l'arrivée")
	check(heading.normalized().dot(-space.camera.global_basis.z)>.55,"La vue s'est tournée vers les nouveaux astres")
	check(game.unread()==[1],"Le premier astéroïde attend sa fenêtre")
	for key in game.unread(): game.finish_reading(key)
	game.close_dialog()
	# Filtre : une fois par minute.
	state.purge_wait=0.
	check(state.purge()>0. and state.purge()==0.,"Le filtre se vide une fois par minute")
	# Suivi d'une feuille, conservé à la sauvegarde.
	var options:Array=game.laboratory_options()
	if not options.is_empty():
		game.follow(options[0][0])
		check(state.comfort.get("goal","")==options[0][0],"La feuille est suivie")
		game.save()
		var copy=Economy.new()
		copy.load_game(SAVE)
		check(copy.comfort.get("goal","")==options[0][0],"Le suivi survit à la sauvegarde")
		game.follow("")
		check(not state.comfort.has("goal"),"Le suivi s'arrête")
	game.dock.close()
	# Recherche d'une famille.
	game.find_family(12)
	check(game.signs.family==-1,"Une famille absente n'est pas cherchée")
	game.clear(game.notice)
	press(KEY_F)
	await process_frame
	check(game.dock.opened==game.dock.FINDER,"F ouvre la recherche")
	game.find_family(1)
	check(space.rocks.spotlight==1 and game.signs.family==1,"La famille s'illumine")
	check(not game.signs.current.is_empty() and game.signs.current.kind==1,"Un astre de la famille est désigné")
	var first:Dictionary=game.signs.current
	game.signs.step(1)
	check(game.signs.current.kind==1 and (game.signs.members.size()<2 or not is_same(game.signs.current,first)),"Suivant passe à un autre astre")
	press(KEY_ESCAPE)
	await process_frame
	check(space.rocks.spotlight==-1 and game.dialog=="","Échap arrête la recherche sans ouvrir les réglages")
	# Banquettes.
	game.set_process(false)
	space.player_position=space.POLE_HOME
	var angle:=INF
	for step in 72:
		var probe:Vector3=space.POLE_HOME+Vector3(cos(step*TAU/72.),0,sin(step*TAU/72.))*2.2
		angle=space.bench_angle(probe,.4)
		if angle!=INF:
			space.player_position=space.POLE_HOME+(probe-space.POLE_HOME)*.72
			break
	check(angle!=INF,"Une banquette existe")
	press(KEY_E)
	check(space.seated,"E assoit le joueur")
	for i in 120: space.advance_body(1./60.)
	space.update_camera()
	check(space.camera.position.y<space.player_position.y-.2,"La vue descend à hauteur d'assise")
	press(KEY_SPACE)
	check(not space.seated,"Espace relève le joueur")
	print("Barre du bas : %s" % ("OK" if failures==0 else "%d échec(s)" % failures))
	DirAccess.remove_absolute(SAVE)
	game.queue_free()
	await process_frame
	quit(1 if failures>0 else 0)
