extends SceneTree
## La première heure et ce que rapporte l'univers : la touche Entrée suffit pour être
## guidé de l'atome au premier astre, puis échelons, naissances, cadeaux et lois.
const SAVE="user://test-first-hour.json"
const C=preload("res://campaign.gd")
const FirstSight=preload("res://first_sight.gd")
var game
var state
var faults:=0

func _initialize(): run.call_deferred()

func check(fine:bool,text:String):
	if not fine:
		faults+=1
		printerr("ÉCHEC : "+text)

func enter():
	var event:=InputEventKey.new()
	event.keycode=KEY_ENTER
	event.physical_keycode=KEY_ENTER
	event.pressed=true
	root.push_input(event,true)

func run():
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	state=game.state
	state.sound=false
	await guided()
	await first_sights()
	arrivals()
	rungs()
	births()
	half_only()
	cards()
	laws()
	gifts()
	print("Première heure conforme" if faults==0 else "%d défaut(s)" % faults)
	game.queue_free()
	await process_frame
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	quit(mini(faults,1))

# Un joueur qui ne connaît que trois gestes : Entrée, le clic, et l'écran ouvert devant lui.
func guided():
	game.enter_ship()
	check(game.dialog=="puzzle" or game.dialog!="","La première expérience s'ouvre")
	state.solved=[0]
	game.light_up()
	check(game.dialog=="" and not game.space.transit.is_empty(),"Après l'atome, aucune fenêtre : on va à la sphère")
	Engine.time_scale=12.
	var presses:=0
	var stuck:=0
	var limit:=Time.get_ticks_msec()+25000
	var seen:={}
	while state.credited[0]=="0" and Time.get_ticks_msec()<limit:
		await process_frame
		seen[game.first_step().left(18)]=true
		if not game.space.transit.is_empty(): continue
		match game.dialog:
			"":
				if state.construction>=0 and state.remaining>0.: continue
				if not state.studies.is_empty(): continue
				if state.stock<70.:
					game.use_machine(0)
					state.earn(2.)
					continue
				enter()
				presses+=1
				for i in 3: await process_frame
			"research":
				var ready_pages:Array=game.laboratory_options().filter(func(item): return state.stock>=state.laboratory_cost(item[2]))
				if not ready_pages.is_empty(): game.study_technology(ready_pages[0][0],ready_pages[0][2])
				else: stuck+=1
				game.close_dialog()
			"forge":
				game.build_or_launch(game.forge_choice)
				game.close_dialog()
			_: game.close_dialog()
	Engine.time_scale=1.
	check(state.credited[0]!="0","Entrée mène au premier astre (%d appuis, dernier conseil : « %s »)" % [presses,game.first_step()])
	check(presses<=40,"Sans appuyer sans fin (%d fois)" % presses)
	check(seen.size()>=5,"Les conseils ont guidé pas à pas : "+", ".join(seen.keys()))
	# Le premier vol : rien d'autre à l'écran, et l'annonce attend l'arrivée.
	check(game.hush>0.,"Le premier vol se regarde sans interface")
	check(not game.followed.is_empty() and game.space.through_glass(game.space.salvo[0].direction),"Le premier astre arrive derrière une vitre, et la vue le suit")
	check(game.landings.size()==1 and game.landings[0].first and game.tally.feed.is_empty(),"L'arrivée du premier astre est attendue")
	check(game.science_queue.is_empty() and game.notice.get_child_count()==0,"Aucune carte pendant le premier vol")
	game.land(game.landings[0])
	check(game.whisper[0].contains("Bennu"),"Une seule phrase accompagne l'arrivée")
	game.whisper=["",0.]
	game.hush=0.

## Un objet jamais créé ouvre une fenêtre, qui ne se ferme qu'après avoir été lue.
func first_sights():
	check(game.unread()==[0] and game.introduced().is_empty(),"Le premier débris attend sa fenêtre")
	game.cards_wait=0.
	game.space.transit.clear()
	game.process_first_sights()
	check(game.dialog=="premiere","La fenêtre s'ouvre au centre de l'écran")
	var sheet=game.overlay.find_children("*","",true,false).filter(func(node): return node is FirstSight)[0]
	check(sheet.next.disabled and sheet.wait>=4.,"Le bouton attend la lecture (%.1f s)" % sheet.wait)
	enter()
	var escape:=InputEventKey.new()
	escape.keycode=KEY_ESCAPE
	escape.pressed=true
	game._input(escape)
	check(game.dialog=="premiere","Ni Entrée ni Échap ne la ferment trop tôt")
	sheet._process(20.)
	check(not sheet.next.disabled,"Puis le bouton s'allume")
	enter()
	check(game.dialog=="" and game.introduced()==[0] and game.unread().is_empty(),"Une fois lue, elle ne revient pas")
	check(not game.meet(0),"Même après un autre lancement ou un Big Bang")
	for key in range(18)+[FirstSight.SECOND]:
		var said:Dictionary=FirstSight.words(key,state)
		check(ResourceLoader.exists(said.picture) and said.story.length()>40,"Image et texte de %s" % said.title)
		game.present(key)
		sheet=game.overlay.find_children("*","",true,false).filter(func(node): return node is FirstSight)[-1]
		check(sheet.bottom<=478. and sheet.bottom>200.,"Le texte de %s tient au-dessus du bouton (%d)" % [said.title,sheet.bottom])
		game.close_dialog()
		await process_frame
	# Quitter sans avoir lu ne fait rien perdre ; une ancienne partie ne revoit rien.
	check(game.meet(3) and game.unread()==[3],"Une création non lue est retenue")
	state.comfort=JSON.parse_string(JSON.stringify(state.comfort))
	check(game.unread()==[3] and game.introduced()==[0] and not game.meet(3),"Même après une sauvegarde")
	state.comfort.erase("a_lire")
	state.comfort.erase("presentes")
	check(game.introduced()==[0],"Une ancienne partie connaît déjà ce qu'elle a lancé")

# De la bouche à sa place, un astre grandit puis recule sans jamais sauter de taille.
func arrivals():
	var space=game.space
	for order in [[0,true],[0,false],[4,false],[10,false],[17,false]]:
		space.launcher.stop_fire()
		for i in 1500: space.rocks.navigation.advance(.05,[]) # Un voyage a déjà eu lieu.
		var entry:Dictionary=space.launch_body(order[0],false,"1",order[1])
		var hidden:=0
		var last:=0.
		var worst:=1.
		var top:=0.
		for i in 400:
			space.rocks._process(.04)
			if not is_instance_valid(entry.get("body")): break
			if not entry.body.visible or entry.age<space.rocks.FLIGHT_END+.6: continue
			var size:float=entry.body.basis.get_scale().x/maxf(.01,entry.body.position.distance_to(space.rocks.viewer_offset))
			if last>0.: worst=maxf(worst,maxf(size/last,last/size))
			last=size
			top=maxf(top,size)
			if entry.age<space.rocks.FLIGHT_END+4. and not space.through_glass(entry.direction): hidden+=1
		check(worst<1.25,"Famille %d : la taille ne saute pas à l'arrivée (× %.2f d'une image à l'autre)" % [order[0],worst])
		check(hidden==0,"Famille %d : l'astre reste derrière une vitre pendant sa présentation (%d images cachées)" % [order[0],hidden])
		check(top>.06,"Famille %d : l'astre se voit bien à l'arrivée (%.3f)" % [order[0],top])
	space.launcher.stop_fire()

func rungs():
	for i in 18: state.bodies[i]="0"
	check(state.craft(0)==1. and state.rung_sum()==0,"Sans astre, pas d'échelon")
	var bare:float=state.rate()
	var clicks:float=state.click_value() if state.has_method("click_value") else 1.
	state.bodies[0]="1"
	check(state.rungs(0)==1 and state.to_next_rung(0)=="9","Un débris : premier échelon, le suivant à dix")
	state.bodies[0]="1000"
	check(state.rungs(0)==4 and absf(state.craft(0)-1.04)<1e-6,"Mille débris : quatre échelons, +4 % de collecte")
	check(state.rate()>=bare,"Les débris aident la collecte")
	var plan:float=state.laboratory_cost(1e6)
	state.bodies[4]="100"
	check(state.laboratory_cost(1e6)<plan,"Les planètes rendent les plans moins chers")
	state.bodies[7]="100000"
	check(absf(state.craft(2)-1.06)<1e-6,"Les étoiles renforcent les clics")
	var slow:float=state.manual_duration(1,"10")
	state.bodies[11]="1000000000"
	check(state.manual_duration(1,"10")<slow,"Les astres compacts accélèrent la fabrication")
	var before:float=state.craft(0)
	state.bodies[16]="10000000000"
	check(state.craft(0)>before,"Les galaxies renforcent tous les échelons")
	check(state.rung_sum(true)==range(18).reduce(func(sum,i): return sum+C.TARGETS[i].length(),0),"Le total des échelons suit les objectifs")
	for i in 18: state.bodies[i]=C.TARGETS[i]
	check(state.rung_sum()==state.rung_sum(true) and state.to_next_rung(17)=="0","Un univers complet a tous ses échelons")
	for i in 18: state.bodies[i]="0"

func births():
	state.level=35
	state.known_collector=35
	state.foundry_rank=17
	state.known_foundry=17
	for i in 18: state.credited[i]="1000000000000"
	state.comfort.erase("births")
	state.birth_events.clear()
	state.expect_birth(10,"9")
	state.expect_birth(3,"9")
	check(state.comfort.births.size()==1,"Seules les étoiles qui meurent laissent un astre")
	state.advance_births(60.)
	check(state.birth_events.is_empty(),"Il faut attendre la fin de l'étoile")
	state.level=mini(state.level,14) # Leurs restes comptent même avant de savoir en fabriquer.
	state.advance_births(500.)
	var total:=0
	for event in state.birth_events: total+=int(event.quantity)
	check(total==9 and state.birth_events.all(func(event): return event.kind in [12,13]),"Neuf étoiles massives laissent neuf astres compacts (%d)" % total)
	game.process_births()
	check(state.birth_events.is_empty() and game.signs.salvos.any(func(item): return item.has("title")),"La première naissance est annoncée dans le ciel")

## La carte d'une famille nouvelle annonce la page que l'Atlas retrouve.
func half_only():
	state.credited[12]=game.C.divide_small(game.C.TARGETS[12],2).quotient
	state.comfort.erase("births")
	state.expect_birth(10,"900")
	state.advance_births(500.)
	check(state.birth_events.all(func(event): return event.kind==13),"Les naissances s'arrêtent à la moitié de l'objectif")
	state.birth_events.clear()

func cards():
	state.built["archives"]=true
	for kind in 18:
		var had:String=state.credited[kind]
		state.credited[kind]="1"
		var card:Array=game.first_card(kind)
		check(card.size()==2 and card[1].length()>40,"Carte de la famille %d" % kind)
		if kind==7: check(card[1].contains("L’encre revient"),"La page revenue est annoncée")
		state.credited[kind]=had
	state.built.erase("archives")

func laws():
	state.comfort["law_offer"]=[0,2,4]
	state.comfort["allocate"]=true
	state.points=0
	check(state.choosing_law() and not state.finish_allocation(),"Le nouvel univers attend le choix de sa nature")
	state.bodies[0]="1000"
	var plain:float=state.craft(0)
	state.comfort["law"]=0
	check(absf((state.craft(0)-1.)-2.*(plain-1.))<1e-6,"Un univers poussiéreux double les échelons de collecte")
	state.bodies[4]="100"
	for law in [1,2,3,4]:
		state.comfort["law"]=law
		check(state.craft(0)>=plain+.099,"L'univers %s nourrit aussi la collecte" % state.LAWS[law])
	check(absf(state.rung_worth(4)-1.)<1e-6 and absf(state.rung_worth(16)-2.)<1e-6,"La Fonderie annonce l'effet doublé")
	state.comfort["law"]=0
	check(state.finish_allocation() and not state.comfort.has("law_offer"),"Le choix fait, on peut partir")
	state.comfort.erase("law")

func gifts():
	state.boons.clear()
	state.grant("clics",30.)
	state.advance_boons(5.)
	check(state.boon("clics")==30.,"Les clics multipliés attendent la première récolte")
	check(game.missions.now().text=="Récolte maintenant","Le bandeau invite à récolter")
	state.click()
	state.advance_boons(5.)
	check(state.boon("clics")==25.,"Puis le temps s'écoule")
	state.advance_boons(60.)
	check(state.boon("clics")==0.,"Et le cadeau se termine")
	var calm:float=state.rate()
	state.grant("production",10.)
	check(absf(state.rate()/calm-2.)<1e-6,"Une rencontre peut doubler la production")
	state.grant("production",5.)
	check(absf(state.boon("production")-15.)<1e-6,"Deux cadeaux s'ajoutent")
	state.advance_boons(16.)
	check(absf(state.rate()/calm-1.)<1e-6,"Le cadeau s'éteint")
	# Les voix se taisent quand on le demande.
	state.sound=true
	state.comfort["no_ambience"]=true
	check(not game.choir.wanted(),"« Voix de l'univers » se coupe dans les réglages")
	state.comfort.erase("no_ambience")
	check(game.choir.wanted(),"Et se rallume")
	state.sound=false
	for i in 18: check(game.choir.pitch_of(i)>40. and game.choir.pitch_of(i)<2200.,"La famille %d a une note audible" % i)
