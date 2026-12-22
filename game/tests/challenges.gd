extends SceneTree
## Carnet de défis : paliers, validation, insignes, avantages, sauvegarde.
## godot --headless --path game --script res://tests/challenges.gd
const SAVE:="user://test-challenges.json"
const Economy=preload("res://economy.gd")
var game
var state
var feats
var failures:=0

func _initialize():
	run.call_deferred()

func check(fine:bool,text:String):
	if fine: return
	failures+=1
	printerr("ÉCHEC : ",text)

func open_game():
	game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	state=game.state
	feats=game.feats
	if game.intro: game.enter_ship()
	game.close_dialog()
	state.sound=false
	state.puzzle_wait=1e9

func run():
	for suffix in ["",".secours",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix): DirAccess.remove_absolute(SAVE+suffix)
	await open_game()
	state.solved=[0]
	state.level=1
	state.credited[0]="1"
	state.bodies[0]="1"
	# Au départ : rien à valider, tout est lisible.
	feats.check(true)
	check(feats.ready.is_empty() and feats.insignia()==0,"Aucun défi réussi au départ : %s" % [feats.ready.keys()])
	var wide:=0.
	for id in feats.LIST:
		var item:Array=feats.LIST[id]
		check(item[4].size()>=1 and feats.words(id)!="" and not feats.words(id).contains("%s"),"Défi lisible : "+id)
		for i in range(1,item[4].size()): check(item[4][i]>item[4][i-1],"Paliers croissants : "+id)
		wide=maxf(wide,game.dock.regular.get_string_size(feats.words(id),HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)
	check(wide<=466.,"Un objectif dépasse sa ligne")
	for i in feats.CHAPTERS.size():
		var size:int=feats.LIST.values().filter(func(item): return item[0]==i).size()
		check(size>=1 and size<=6,"Chapitre %d : %d défis" % [i,size])
	# De quoi tout acheter en validant tout.
	var offered:=0
	for id in feats.LIST: offered+=feats.GRAND_PRIZE if id=="victoire" else range(1,feats.LIST[id][4].size()+1).reduce(func(a,b): return a+b,0)
	var asked:=0
	for id in feats.PERKS: asked+=feats.PERKS[id][3].reduce(func(a,b): return a+b,0)
	check(asked<=offered and asked>offered*.7,"%d insignes offerts pour %d demandés" % [offered,asked])
	# Compter, réussir, valider une seule fois.
	feats.count("tirs",9.)
	feats.check(true)
	check(not feats.ready.has("tirs") and feats.claim("tirs")==0,"Un défi inachevé ne se valide pas")
	feats.count("tirs",45.)
	feats.check(true)
	check(feats.ready.has("tirs") and feats.fresh.size()==1,"Le défi réussi est annoncé")
	check(feats.claim("tirs")==1 and feats.insignia()==1 and feats.tier("tirs")==1,"Premier palier validé")
	check(feats.ready.has("tirs") and feats.claim("tirs")==2 and feats.claim("tirs")==0,"Le palier suivant, déjà atteint, se valide aussi")
	check(feats.insignia()==3,"Trois insignes")
	# Actions réelles.
	for i in 3: game.harvest_click()
	check(feats.value("main")==3.,"Les récoltes comptent")
	game.space.sit(0.,false)
	for i in 65: feats.step(1.)
	game.space.stand_up()
	check(feats.value("pause")==1.,"La minute assise compte")
	state.level=5
	feats.step(1.)
	state.level=0
	feats.step(1.)
	check(feats.value("palier")==5.,"Le meilleur niveau reste acquis")
	# L'écran et ses boutons.
	game.open_log()
	check(game.dialog=="log","Le carnet s'ouvre")
	game.claim_everything()
	check(feats.ready.is_empty() and game.dialog=="log","Tout valider vide la liste")
	for i in 6:
		game.log_chapter=i
		game.open_log("defis")
	# Avantages.
	feats.book()["won"]=feats.book()["spent"]
	check(not feats.can_buy("main"),"Sans insigne, pas d'avantage")
	feats.book()["won"]=1000
	var click:float=state.click_amount()
	game.buy_perk("main")
	check(is_equal_approx(state.click_amount(),click*1.2),"Récolte +20 %")
	var work:float=state.construction_duration(0)
	game.buy_perk("atelier")
	check(is_equal_approx(state.construction_duration(0)*1.08,work),"Fabrication plus rapide")
	state.built["foundry"]=true
	state.foundry_rank=0
	state.level=8
	state.stock=1e12
	check(not state.pocket_can(0,10),"Pas de lot de 10 depuis la barre")
	game.buy_perk("poche")
	check(state.pocket_can(0,10),"Lot de 10 depuis la barre")
	state.comfort["breaches"]=[{},{}]
	var hull:float=state.hull()
	game.buy_perk("blindage")
	check(state.hull()>hull,"Le blindage réduit la perte")
	state.comfort.erase("breaches")
	for id in feats.PERKS:
		while feats.can_buy(id): game.buy_perk(id)
		check(feats.rank(id)==feats.PERKS[id][3].size() and feats.price(id)==0,"Rang maximal : "+id)
		for ranks in 6: check(feats.effect(id,ranks)!="","Effet décrit : "+id)
	game.close_dialog()
	# Sauvegarde et Big Bang.
	var balance:int=feats.insignia()
	game.save(true)
	game.queue_free()
	for i in 3: await process_frame
	await open_game()
	check(feats.insignia()==balance and feats.rank("atelier")==5 and feats.tier("tirs")==2,"Le carnet est sauvegardé")
	state.bodies[0]="1"+"0".repeat(12)
	state.cycle_value="1"+"0".repeat(12)
	state.sealed=0. # Matière hors ligne, selon le temps écoulé entre deux chargements.
	check(state.reset_cycle() and feats.insignia()==balance and state.perk("atelier")==5,"Le carnet survit au Big Bang")
	for suffix in ["",".secours",".tmp"]: DirAccess.remove_absolute(SAVE+suffix)
	game.queue_free()
	print("Carnet de défis : tout est conforme" if failures==0 else "%d échec(s)" % failures)
	quit(1 if failures>0 else 0)
