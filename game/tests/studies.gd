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

func rooms()->Array:
	for child in game.overlay.find_children("*","Control",true,false):
		if child.has_method("phase"): return child.bays
	return []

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
	check(rooms()[0].key=="collector:6" and rooms()[0].vitrine.progress>=0.,"La feuille est visible dans une chambre")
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
	await process_frame
	await process_frame
	game.research_list.scroll_vertical=150
	game.laboratory()
	await process_frame
	await process_frame
	check(game.research_list.scroll_vertical==150,"La liste des feuilles garde sa place : %d" % game.research_list.scroll_vertical)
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
	check(rooms()[0].visit.visible and rooms()[0].note.text!="","La chambre dit où construire")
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
	# Même la plus étroite montre en entier le nom de chaque loi.
	for key in laws+["pole:industry","auto:14:4"]:
		var plate:Label=rooms()[0].name
		plate.text=game.study_title(key)
		check(plate.get_line_count()<=plate.get_visible_line_count(),"Titre coupé : "+plate.text)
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
