extends SceneTree
## Laboratoire : une étude prend du temps, se voit dans une chambre et ne ferme
## jamais l'écran. godot --headless --path game --script res://tests/studies.gd
const SAVE:="user://test-studies.json"
const Economy=preload("res://economy.gd")
var game
var state
var failures:=0

func _initialize():
	run.call_deferred()

func check(fine:bool,text:String):
	if fine: return
	failures+=1
	printerr("ÉCHEC : ",text)

func rooms()->Array: return game.space.papers.bays
func press(code:int):
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	game._input(event)
func sheet(key:String)->Dictionary: return game.space.papers.sheets.get(key,{})
func settle(frames:=40): for i in frames: await process_frame
func mouse(at:Vector2,button:=0,down:=false):
	var event:InputEventMouse=InputEventMouseMotion.new() if button==0 else InputEventMouseButton.new()
	if button>0:
		event.button_index=button
		event.pressed=down
	event.position=at-game.desk.position
	game.desk._gui_input(event)
func seen(key:String)->Vector2: # Milieu d'une feuille à l'écran.
	return game.space.camera.unproject_position(sheet(key).node.global_position)-Vector2(game.desk.Frame.side,0.)

func run():
	for suffix in ["",".secours",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix): DirAccess.remove_absolute(SAVE+suffix)
	game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	state=game.state
	if game.intro: game.enter_ship()
	game.close_dialog()
	state.sound=false
	state.solved=[0]
	state.puzzle_wait=1e9
	state.level=6
	state.known_collector=6
	state.stock=1e12
	game.refresh()
	# Lancer une étude : payée, à durée connue, et le laboratoire reste ouvert.
	game.laboratory()
	check(rooms().size()==2,"Deux chambres d'étude")
	var options:Array=game.laboratory_options()
	var keys:=options.map(func(item): return item[0])
	check(keys.has("collector:6") and keys.has("inertia") and keys.has("pole:industry"),"Feuilles attendues : %s" % [keys])
	for item in options: check(state.study_time(item[0])>=5. and state.study_time(item[0])<=120.,"Durée raisonnable : "+item[0])
	var before:float=state.stock
	var cost:float=state.laboratory_cost(options[keys.find("collector:6")][2])
	game.study_technology("collector:6",options[keys.find("collector:6")][2])
	check(game.dialog=="research","Étudier ne ferme pas le laboratoire")
	check(absf(before-cost-state.stock)<=before*1e-9 and state.known_collector==6,"Le coût part au début, le plan arrive à la fin")
	check(not game.laboratory_options().any(func(item): return item[0]=="collector:6"),"Une feuille en étude quitte le bureau")
	check(rooms()[0].key=="collector:6" and sheet("collector:6").place=="bay","La feuille est dans un cadre d'étude")
	game.study_technology("collector:6",10.)
	check(state.studies.size()==1,"La même feuille ne s'étudie pas deux fois")
	game.study_technology("inertia",30.)
	check(state.studies.size()==2,"Deux études en même temps")
	before=state.stock
	game.study_technology("pole:industry",100.)
	check(state.studies.size()==2 and state.stock==before,"Chambres pleines : rien n'est dépensé")
	# Une étude qui se termine redessine le bureau sans déplacer la liste.
	var laws:Array=["inertia","gravity","angular","kepler","fusion","radiation","relativity"]
	state.level=18
	state.known_collector=18
	for i in 9: state.credited[i]="99"
	for key in ["pole:industry","inertia","gravity"]: state.researched[key]=true
	state.built["automates"]=true
	state.foundry_rank=8
	state.known_foundry=8
	game.laboratory()
	await settle()
	var papers=game.space.papers
	var lying:Array=papers.on_desk()
	check(lying.size()==game.laboratory_options().size() and lying.size()>8,"Une feuille par étude possible (%d)" % lying.size())
	check(game.space.leaning() and game.space.desk_blend>0.,"On se penche sur le bureau")
	papers.scatter()
	await settle(200)
	check(lying.all(func(item): return papers.AREA.grow(.02).has_point(item.at)),"Éparpillées, toutes les feuilles restent sur le bureau")
	check(papers.queue.is_empty() and papers.pressing.is_empty(),"Toutes les feuilles sont imprimées")
	# À la souris : survoler, déplacer, prendre en main, reposer.
	var front:Dictionary=lying.reduce(func(a,b): return a if a.rank>b.rank else b)
	mouse(seen(front.key))
	check(papers.hovered==front.key,"La feuille visée se soulève")
	var place:Vector2=front.at
	mouse(seen(front.key),MOUSE_BUTTON_LEFT,true)
	mouse(seen(front.key)+Vector2(-160,-20))
	check(papers.carried==front.key,"On déplace une feuille")
	mouse(seen(front.key)+Vector2(-160,-20),MOUSE_BUTTON_LEFT,false)
	check(papers.carried=="" and papers.hand=="" and front.at.distance_to(place)>.08,"Elle reste où on la pose (%s, %s, « %s »)" % [place,front.at,papers.hand])
	await settle(60)
	place=front.at
	game.laboratory()
	check(front.at==place,"Une mise à jour ne dérange pas les feuilles")
	mouse(seen(front.key),MOUSE_BUTTON_LEFT,true)
	mouse(seen(front.key),MOUSE_BUTTON_LEFT,false)
	check(papers.hand==front.key and game.desk.confirm!=null,"Un clic prend la feuille en main")
	await settle(80)
	check(front.node.global_position.distance_to(game.space.camera.global_position)<.6,"La feuille est devant les yeux")
	mouse(Vector2(60,700),MOUSE_BUTTON_LEFT,true)
	mouse(Vector2(60,700),MOUSE_BUTTON_LEFT,false)
	check(papers.hand=="" and game.dialog=="research","Un clic à côté la repose")
	game.desk.take(front.key)
	press(KEY_ESCAPE)
	check(papers.hand=="" and game.dialog=="research","Échap repose d'abord la feuille")
	press(KEY_ESCAPE)
	check(game.dialog=="" and not game.space.leaning(),"Échap redresse ensuite")
	await settle(120)
	check(game.space.desk_blend==0. and game.dock.visible,"On retrouve l'Arche et la barre du bas")
	game.laboratory()
	await settle(120)
	check(game.space.desk_blend==1. and front.at==place,"Au retour, les feuilles sont où on les a laissées")
	papers.gather()
	await settle(120)
	check(lying.all(func(item): return item.at.distance_to(papers.PILE)<.02),"Rangées, elles forment un tas")
	var first:String=papers.order[0]
	check(game.desk.top()==first,"La première feuille est sur le dessus")
	mouse(Vector2(720,600),MOUSE_BUTTON_WHEEL_DOWN,true)
	mouse(Vector2(720,600),MOUSE_BUTTON_WHEEL_DOWN,true)
	check(papers.hand==papers.order[1],"La molette fait défiler le tas")
	game.desk.put_back()
	# Lâchée sur un cadre libre, une feuille part à l'étude.
	for item in state.studies.duplicate(): game.withdraw_study(item.key)
	papers.scatter()
	await settle(150)
	front=papers.on_desk().filter(func(item): return game.sheet_option(item.key).size()==3)[-1]
	mouse(seen(front.key),MOUSE_BUTTON_LEFT,true)
	mouse(seen(front.key)+Vector2(20,0))
	var bay:Vector2=game.space.camera.unproject_position(papers.to_global(papers.bay_place(0)))-Vector2(game.desk.Frame.side,0.)
	mouse(bay)
	mouse(bay,MOUSE_BUTTON_LEFT,false)
	check(state.studying(front.key) and front.place=="bay","Lâchée sur un cadre, elle s'étudie")
	game.withdraw_study(front.key)
	check(front.place=="desk","Retirée, elle revient sur le bureau")
	for law in ["inertia","pole:industry"]: state.researched.erase(law)
	state.level=6
	state.known_collector=6
	state.stock=1e12
	game.study_technology("collector:6",10.)
	game.study_technology("inertia",30.)
	check(state.studies.size()==2,"Deux études reprennent")
	before=state.stock
	state.level=6
	state.known_collector=6
	state.researched.clear()
	state.built.clear()
	state.foundry_rank=-1
	state.known_foundry=-1
	for i in 9: state.credited[i]="0"
	# Chaque feuille dit ce qu'elle apporte : le corridor et les lois ne se construisent pas.
	for key in laws+["pole:industry"]: check(not game.research_description(key).contains("construire"),"Description de "+key)
	# Retirer une feuille rend son coût.
	game.withdraw_study("inertia")
	check(state.studies.size()==1 and state.stock>before and not state.researched.has("inertia"),"Une feuille retirée est remboursée")
	game.study_technology("inertia",30.)
	# Avancer : la première se termine, l'autre garde sa chambre.
	var places:Array=game.study_places.map(func(place): return place.key)
	state.studies[0].remaining=.01
	state.advance(.05)
	game.process_studies(0.)
	check(state.known_collector==7 and game.dialog=="research","Le plan est acquis sans quitter le laboratoire")
	check(game.study_places[0].done and game.study_places[1].key==places[1] and not game.study_places[1].done,"Chaque étude garde sa chambre")
	check(rooms()[0].words.text=="TERMINÉE" and sheet("collector:6").stamp.visible,"Le cadre annonce la fin de l'étude")
	game.desk.take("collector:6")
	check(game.desk.hand.find_children("*","Button",true,false).any(func(btn): return btn.text=="Y aller"),"La feuille étudiée propose d'aller construire")
	game.desk.put_back()
	# Hors du laboratoire, l'étude continue et s'annonce.
	game.close_dialog()
	game.science_queue.clear()
	state.advance(state.study_time("inertia")+.1)
	game.process_studies(0.)
	check(state.researched.has("inertia") and state.atlas.has("Loi d’inertie"),"La loi rejoint l'Atlas")
	check(state.researched.size()==2,"Deux études acquises")
	# La sauvegarde garde l'étude et la fait avancer pendant l'absence.
	state.study_events.clear()
	check(state.begin_study("pole:industry",100.),"Nouvelle étude")
	check(state.save_game(SAVE),"Sauvegarde")
	var copy=Economy.new()
	copy.load_game(SAVE)
	check(copy.studies.size()==1 and copy.studying("pole:industry"),"L'étude est sauvegardée")
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	data.last_save-=3600
	var file:=FileAccess.open(SAVE,FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	copy=Economy.new()
	copy.load_game(SAVE)
	check(copy.studies.size()==1 and copy.studies[0].remaining<=.5,"Une étude se termine pendant l'absence")
	copy.advance(1.)
	check(copy.researched.has("pole:industry") and copy.studies.is_empty(),"Elle est acquise au retour")
	# Une troisième chambre, et le Big Bang qui vide tout.
	state.comfort["feats"]={"perks":{"paillasse":1,"methode":2}}
	check(state.study_bays()==3 and state.study_time("inertia")<15.,"Les avantages agissent sur le laboratoire")
	game.laboratory()
	check(rooms().size()==3,"Trois chambres à l'écran")
	# Chaque feuille a son dessin, un titre et un texte qui tiennent sur le papier.
	var every:Array=laws+["pole:industry","foundry","archives","automates","click:9","note"]
	for i in 35: every.append("collector:%d" % i)
	for i in 18: every.append_array(["forge:%d" % i,"auto:%d:4" % i])
	for key in every:
		var memo=load("res://memo.gd").new()
		root.add_child(memo)
		if key!="note": memo.compose(game.sheet_spec(key,100.,60.))
		else: memo.compose({"title":"Plus rien à étudier pour l’instant","body":"De nouveaux envois amèneront d’autres feuilles sur ce bureau.","tag":"NOTE","plate":"end_0b"})
		check(memo.heading.get_size().y<=104. and memo.heading.get_line_count()<=2,"Titre trop long : "+memo.spec.title)
		check(memo.reading.get_size().y<=112. and memo.spec.body.length()>20,"Texte à revoir : "+memo.spec.title)
		check(load("res://plates.gd").new_has(memo.spec.plate),"Dessin manquant : "+memo.spec.title)
		memo.free()
	game.close_dialog()
	# Du premier niveau au dernier, tout plan et toute loi finissent par être proposés.
	state.studies.clear()
	state.researched.clear()
	state.level=0
	state.known_collector=0
	for list in [state.credited,state.manual_sent]: list.fill("999999")
	for turn in 200:
		var sheets:Array=game.laboratory_options()
		for sheet in sheets: state.learn(sheet[0])
		state.level=mini(35,maxi(1,state.known_collector))
		state.foundry_rank=state.known_foundry
		state.click_rank=state.known_click_rank
		for key in ["foundry","archives","automates"]:
			if state.researched.has(key): state.built[key]=true
		for i in 18:
			while state.researched.has("auto:%d:%d" % [i,state.factory_ranks[i]]): state.factory_ranks[i]+=1
		if sheets.is_empty() and turn>0: break
	check(state.level==35 and state.known_foundry==17 and state.click_rank==10,"Tous les plans : %d, %d, %d" % [state.level,state.known_foundry,state.click_rank])
	check(laws.all(func(key): return state.researched.has(key)) and state.factory_ranks.min()==5,"Toutes les lois et tous les automates : %s" % [state.factory_ranks])
	state.bodies[0]="1"+"0".repeat(12)
	state.cycle_value="1"+"0".repeat(12)
	check(state.reset_cycle() and state.studies.is_empty() and state.study_bays()==3,"Le Big Bang vide les chambres, pas les avantages")
	for suffix in ["",".secours",".tmp"]: DirAccess.remove_absolute(SAVE+suffix)
	game.queue_free()
	print("Études : tout est conforme" if failures==0 else "%d échec(s)" % failures)
	quit(1 if failures>0 else 0)
