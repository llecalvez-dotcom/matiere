extends "res://interface.gd"

const Research = preload("res://research.gd")
const INFO = {
	"Particule initiale":"La matière ordinaire est constituée d’atomes et d’ions. Dans cet atelier, une unité de matière sert à mesurer ton budget de fabrication.",
	"Collecteur initial":"On peut recueillir des grains de poussière dans l’espace. La sonde Stardust en a capturé dans un matériau très léger appelé aérogel.",
	"Condensation":"Dans un disque de gaz et de poussière, le refroidissement permet à certaines substances de passer de la vapeur à l’état solide.",
	"Extraction rocheuse":"Les astéroïdes rocheux contiennent notamment des silicates. Certains renferment aussi du fer et du nickel.",
	"Réseau de collecteurs":"Les débris en orbite peuvent provenir de collisions entre petits corps. Le réseau représente les installations qui les récupèrent.",
	"Débris":"Les collisions entre astéroïdes produisent des fragments de toutes tailles. Certains deviennent des météores lumineux en traversant l’atmosphère terrestre.",
	"Astéroïde":"Ces petits corps sont des vestiges de la formation des planètes. La sonde OSIRIS-REx a rapporté sur Terre des échantillons de Bennu.",
	"Big Bang":"L’Univers s’est dilaté à partir d’un état très chaud et dense. Dans le jeu, chaque renaissance conserve tes connaissances et accélère la production."
}
const C = preload("campaign.gd")
const Astro = preload("astronomy.gd")
const Atlas = preload("atlas_data.gd")
const AtlasArt = preload("atlas_art.gd")
const SAVE_PATH="user://arche-13.json"
var save_path := SAVE_PATH
var skip_menu:=false
var menu:Control
var observatory:Control
var watch_button:Button
var map_button:Button
var ledger_button:Button
var ledger:Control
var universe_map:Control
var last_launched := -1
var last_distance := 0.
var forge_page := 0
var bulk := false
var archive_page := 0
var forge_notes := []
var forge_footer:Label
var factory_rows:Array=[]
var factory_footer:Label
var state := preload("res://economy.gd").new()
var space := preload("res://space.gd").new()
var hud := Control.new()
var overlay := Control.new()
var notice := Control.new()
var toast_time := 0.0
var science_queue:Array=[]
var save_time := 0.0
var save_thread:Thread
var pending_save:=false
var refresh_time := 0.0
var dialog := ""
var puzzle := -1
var drafts := {}
var picked := []
var dragging := false
var hold := 0.0
var timed_label: Label
var status: Label
var tones := {}
var stock_label: Label
var progress: Label
var caption: Label
var hint: Panel
var credit: Label
var skip: Label
var intro := false
var playing := false
var elapsed := 0.
var moved := false
var clicked := -1
var origin := Vector2.ZERO
var held_for := 0.
var helper := 0.
var in_flight := 0.
var launch_buttons := []
var score := AudioStreamPlayer.new()
var looking := true

func _ready():
	Engine.max_fps = 60
	get_window().min_size = Vector2i(900,550)
	state.load_game(save_path)
	add_child(space)
	apply_graphics()
	space.rocks.restore_navigation(state.navigation_state)
	add_child(score)
	space.update_fabrication(state.construction,state.remaining,state.construction_total,0.)
	if state.visual_layout is Array:
		space.rocks.restore_layout(state.visual_layout)
	# Recover populations absent from older visual layouts without duplicating
	# any already placed representatives.
	for kind in state.bodies.size():
		var represented:="0"
		for entry in space.rocks.objects:
			if entry.kind==kind: represented=C.plus(represented,entry.quantity)
		if C.less(represented,state.bodies[kind]):
			for quantity in C.salvo_quantities(C.plus(state.bodies[kind],represented,-1),5):
				space.rocks.launch(kind,false,quantity)
	state.visual_layout=null
	for layer in [hud,notice,overlay]:
		put(self,layer,0,0,1440,880)
	build_hud()
	if not skip_menu:
		menu=preload("launch_menu.gd").new()
		put(self,menu,0,0,1440,880)
		menu.build(state.arrived,start_game,func(): get_tree().quit())
		space.hide()
		hud.hide()
	else: start_game()

func start_game():
	space.show()
	if is_instance_valid(menu):
		remove_child(menu)
		menu.queue_free()
		menu=null
	hud.show()
	if not state.arrived:
		begin_intro()
	else:
		enter_ship()
	save()

func build_hud():
	var shade := GradientTexture2D.new()
	shade.fill_from = Vector2(0,0)
	shade.fill_to = Vector2(0,1)
	shade.gradient = Gradient.new()
	shade.gradient.colors = PackedColorArray([Color("fafbfc00"),Color("fafbfcef")])
	var edge := TextureRect.new()
	edge.texture = shade
	edge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	put(hud,edge,0,765,1440,115)
	stock_label = label(hud,"",38,815,650,40,19,WHITE,true)
	progress = label(hud,"",708,815,692,40,19,WHITE,true,2)
	hint = panel(hud,230,731,980,48,Color("fafbfce9"),Color("dce3e6"),11)
	caption = label(hint,"",9,4,962,44,18,WHITE,false,1)
	credit = label(hud,"NGC 1232   ·   ESO   /   CC BY 4.0   ·   Mise en scène animée",29,817,780,42,16,WHITE)
	skip = label(hud,"Échap    Passer",1110,819,295,38,16,WHITE,false,2)
	watch_button=action(hud,"Observer   Z",520,25,193,49,toggle_observatory,false,18)
	map_button=action(hud,"Carte   M",727,25,193,49,show_universe_map,false,18)
	ledger_button=action(hud,"Registre   L",934,25,193,49,show_ledger,false,18)
	watch_button.hide()
	map_button.hide()
	ledger_button.hide()

func begin_intro():
	close_dialog()
	intro = true
	playing = false
	elapsed = 0.
	space.target = null
	space.cinema(0.)
	stock_label.hide()
	progress.hide()
	watch_button.hide()
	map_button.hide()
	ledger_button.hide()
	credit.show()
	skip.show()
	hint.show()
	caption.text = "ARCHE  01      /      Clique pour recevoir la dernière transmission"
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func begin_transmission():
	playing = true
	if not state.sound: return
	if not score.stream:
		var wave := AudioStreamWAV.new()
		wave.format = AudioStreamWAV.FORMAT_16_BITS
		wave.mix_rate = 16000
		var bytes := PackedByteArray()
		bytes.resize(36*wave.mix_rate)
		var rng := RandomNumberGenerator.new()
		var rumble := 0.
		var phase := 0.
		for i in wave.mix_rate*18:
			var t := float(i)/wave.mix_rate
			var swell := smoothstep(3.,10.,t)
			var transit := smoothstep(11.,16.2,t)
			phase += TAU*(54.+swell*6.+transit*159.)/wave.mix_rate
			rumble = lerpf(rumble,rng.randf_range(-1.,1.),.09+transit*.18)
			var alarm := sin(TAU*412.*t)*pow(.5+.5*cos(TAU*t*.79),12.)*swell*(1.-transit)
			var sample := .22*sin(phase)+.17*sin(phase*1.508)+.085*sin(phase*2.013)
			sample += .13*alarm+rumble*(.13+.44*swell+.72*transit)
			sample *= smoothstep(0.,2.,t)*(1.-smoothstep(16.1,16.9,t))
			bytes.encode_s16(i*2,int(clampf(sample,-1,1)*9400))
		wave.data = bytes
		score.stream = wave
	score.play()

func transmission(t:float):
	space.cinema(t)
	hint.visible = t<15. or t>17.9
	if t<3.85: caption.text = "Un signal inconnu vient de l’extérieur de notre univers."
	elif t<7.7: caption.text = "Les galaxies s’éteignent une à une. Le front de destruction nous rattrape."
	elif t<11.85: caption.text = "Une faille vient de s’ouvrir. C’est notre seule issue."
	elif t<15.: caption.text = "Propulsion engagée. Traversée de la faille."
	elif t>17.9: caption.text = "Aucun signal. Aucune matière. Pour survivre, il faut créer un nouvel univers."
	if t>=22.5: enter_ship()

func enter_ship():
	score.stop()
	intro = false
	playing = false
	state.arrived = true
	space.cinema(-1.)
	space.turn(-space.yaw,-7.-space.pitch)
	stock_label.show()
	progress.show()
	credit.hide()
	skip.hide()
	helper = 12.
	looking = true
	refresh()
	if not state.challenge.is_empty() or state.sealed > 0: offline()
	elif not state.solved.has(0): open_puzzle(0)
	save()

func snapshot_layout():
	state.visual_layout=space.rocks.save_layout()
	state.navigation_state=space.rocks.navigation.encode()

func save(force_sync:=false):
	if is_instance_valid(menu): return
	if save_thread!=null:
		if not force_sync and save_thread.is_alive():
			pending_save=true
			return
		var ok:bool=save_thread.wait_to_finish()
		save_thread=null
		if not ok: announce("Sauvegarde impossible","Vérifie l’espace disponible sur le disque.")
	pending_save=false
	snapshot_layout()
	# Tests and explicitly flushing a close request use synchronous writes.
	if force_sync or save_path!=SAVE_PATH:
		if not state.save_game(save_path): announce("Sauvegarde impossible","Vérifie l’espace disponible sur le disque.")
		return
	var snapshot:Dictionary=state.snapshot_save()
	save_thread=Thread.new()
	var result:=save_thread.start(state.persist_snapshot.bind(snapshot,save_path))
	if result!=OK:
		save_thread=null
		if not state.persist_snapshot(snapshot,save_path): announce("Sauvegarde impossible","Vérifie l’espace disponible sur le disque.")

func poll_save():
	if save_thread==null or save_thread.is_alive(): return
	var ok:bool=save_thread.wait_to_finish()
	save_thread=null
	if not ok: announce("Sauvegarde impossible","Vérifie l’espace disponible sur le disque.")
	if pending_save: save()

func _exit_tree():
	if save_thread!=null:
		save_thread.wait_to_finish()
		save_thread=null

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_IN: Engine.max_fps=60
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT: Engine.max_fps=20
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		hold = 0
		dragging = false
		clicked = -1
		if is_node_ready(): save(what==NOTIFICATION_WM_CLOSE_REQUEST)

func number(value: float) -> String:
	if value>=1e9:
		var exp10 := floori(log(value)/log(10.))
		return ("%.2f" % (value/pow(10.,exp10))).replace(".",",")+" × 10"+C.exponent(exp10)
	if value >= 1e6: return ("%.2f M" % (value/1e6)).replace(".",",")
	var digits := str(floori(value))
	var pos := digits.length()-3
	while pos>0:
		digits = digits.insert(pos," ")
		pos -= 3
	return digits

func play(freq: int):
	if not state.sound: return
	if not tones.has(freq):
		var wave := AudioStreamWAV.new()
		wave.format = AudioStreamWAV.FORMAT_16_BITS
		wave.mix_rate = 22050
		var bytes := PackedByteArray()
		bytes.resize(11024)
		for i in 5512:
			var t := float(i)/22050
			var envelope := minf(1,t*150)*exp(-23*t)
			bytes.encode_s16(i*2,int(3500*sin(t*TAU*freq)*envelope))
		wave.data = bytes
		var player := AudioStreamPlayer.new()
		player.stream = wave
		player.max_polyphony = 3
		add_child(player)
		tones[freq] = player
	tones[freq].play()

func announce(title,body):
	clear(notice)
	toast_time = 6.0
	var card := panel(notice,27,584,332,184,Color("f7f9fbee"),Color("d6dde1"))
	label(card,title,16,10,300,28,15,MINT,true)
	paragraph(card,body,16,44,300,135,16,WHITE)

func notify_science(title:String,body:String):
	science_queue.append([title,body])
	show_science()

func show_science():
	if science_queue.is_empty() or notice.get_child_count()>0 or dialog!="": return
	var discovery:Array=science_queue.pop_front()
	announce(discovery[0],discovery[1])
	toast_time=9.

func discover(key):
	if not state.atlas.has(key):
		state.atlas.append(key)
		notify_science(key,note(key))

func note(key:String) -> String:
	if INFO.has(key): return INFO[key]
	var kind := C.NAMES.find(key)
	if kind>=0:
		return C.NOTES[kind]+("\nImage de NGC 1232 · ESO · CC BY 4.0" if kind in [16,17] else "")
	if C.MODULE.has(key):
		var lv := C.MODULE.find(key)+1
		return "Collecteur  ·  Niveau %d\nProduction de base  %s / s\nCapacité par lot  10%s" % [lv,number(C.RATE[lv]),C.exponent(lv-1)]
	return Research.NOTES[Research.NAMES.find(key)]

func refresh():
	if intro or is_instance_valid(menu): return
	watch_button.visible=dialog==""
	map_button.visible=dialog==""
	ledger_button.visible=dialog==""
	if dialog=="ledger" and is_instance_valid(ledger): ledger.update()
	if dialog=="map" and is_instance_valid(universe_map): universe_map.update()
	if dialog=="observe" and is_instance_valid(observatory): observatory.update()
	stock_label.text = "%s matière     ·     +%s / min" % [number(state.stock),number(state.per_minute())]
	progress.text = "%s %s     ·     %s" % [C.compact(state.sent),"objet lancé" if state.sent=="1" else "objets lancés",state.progress_text]
	if dialog=="map" and is_instance_valid(universe_map): universe_map.update_status(stock_label.text,progress.text)
	var collect := "MAX"
	var maxed := state.level>=C.PRICE.size()
	var locked := not state.solved.has(0)
	if not maxed:
		collect = "ATOME REQUIS" if locked else number(ceil(C.PRICE[state.level]))
	var forge_caption := "FABRIQUER"
	if state.construction>=0:
		forge_caption = "ENVOYER" if state.remaining<=0. else "%d %%" % floori(100.*clampf(1.-state.remaining/maxf(.001,state.construction_total),0.,1.))
	var running:=0
	for enabled in state.factory_enabled:
		if enabled: running+=1
	var texts := ["+"+number(state.click_amount())+" / CLIC",collect,"%d ACTIFS" % running,
		"PRÊT" if state.can_reset() else "OPTIONNEL","%d PAGES" % archive_entries().size(),
		"NIVEAU 1" if state.level==0 else forge_caption]
	var ready := [true,not maxed and not locked and state.stock>=C.PRICE[state.level],state.level>0,state.can_reset(),true,state.level>0]
	space.update_research_icons(state.research_rank(true),state.research_rank(false))
	space.update_factories(state.factory_ranks,state.factory_enabled)
	for i in space.STATION_IDS:
		var machine = space.machines[i]
		machine.active = ready[i]
		if machine.caption.text!=texts[i]: machine.caption.text = texts[i]
	if dialog=="forge": refresh_forge()
	if dialog=="factory": refresh_factories()
	var text := ""
	if dialog=="" and not dragging:
		if last_launched>=0 and in_flight>0.:
			text = "%s   ·   Ø %s   ·   À %s (vaisseau : 24 m)" % [C.NAMES[last_launched],Astro.length_text(Astro.diameter(last_launched)),Astro.length_text(last_distance)]
			if not space.launcher.current.is_empty():
				var shot_time:float = space.launcher.current.age
				if shot_time<.83: text = "Canon   ·   Déploiement"
				elif shot_time<space.launcher.FIRE_TIME: text = "Canon   ·   En charge"
				elif shot_time<space.launcher.TRANSFER_TIME:
					text = "Éjection du débris" if last_launched==0 else "Éjection   ·   Matière condensée"
				elif last_launched!=0 and shot_time<space.launcher.TRANSFER_TIME+.65:
					text = "Déploiement à l’échelle réelle"
				if space.launcher.total_quantity!="1":
					text = "Salve   ·   %s / %s objets éjectés" % [C.compact(space.launcher.fired_quantity),C.compact(space.launcher.total_quantity)]
		elif state.construction>=0 and absf(wrapf(space.yaw-space.ANGLES[5],-180.,180.))<32.:
			text = "%s   ·   %d %% assemblé" % [C.NAMES[state.construction],floori(100.*clampf(1.-state.remaining/maxf(.001,state.construction_total),0.,1.))]
			if state.remaining<=0.: text = C.NAMES[state.construction]+"   ·   Cliquez sur la machine pour envoyer"
		if text=="":
			match space.focus:
				0: text = "Matière    ·    Maintiens le clic pour produire" if state.solved.has(0) else "Créer ton premier atome"
				1:
					if state.level==C.MODULE.size(): text = "Collecteur    ·    Niveau maximal"
					elif not state.solved.has(0): text = "Crée ton premier atome"
					else: text = "Acheter    ·    "+state.MODULES[state.level]+"    /    "+number(ceil(state.PRICES[state.level]))+" matière"
				2: text = "Automates    ·    Installer et gérer la production continue"
				3: text = "Big Bang    ·    Examiner le prochain cycle"
				4: text = "Archives    ·    Relire les découvertes"
				5: text = "Fonderie    ·    Fabriquer et lancer" if state.level>0 else "Fonderie verrouillée    ·    Active le collecteur"
				_:
					if state.level==0 and state.stock>=50: text = "Collecteur disponible    ·    À droite de la machine Matière"
					elif state.level==0 and state.stock<50 and helper>0: text = "Maintiens le clic sur Matière pour collecter 50 unités"
					elif not state.solved.has(0) and helper>0: text = "Crée ton premier atome"
					elif state.level==C.MODULE.size() and helper>0: text = "Fonderie    ·    Complète les objectifs de lancement"
		if text=="" and looking and state.produced==0 and state.solved.has(0) and space.focus<0:
			text = "Glisse vers la gauche ou appuie sur → pour voir la machine Matière"
		elif text=="" and state.level==0 and state.stock>=50 and space.focus!=1:
			text = "Collecteur disponible    ·    À droite de la machine Matière"
		elif text=="" and state.level==0 and absf(space.yaw-51.)<18 and state.stock<50:
			text = "Maintiens le clic sur Matière pour collecter 50 unités"
		elif text=="" and state.level==1 and state.bodies[0]=="0" and helper>0 and space.focus!=5:
			text = "La Fonderie est active, à gauche de la baie. B pour revenir à la baie."
		elif not state.solved.has(0) and helper>0:
			text = "Crée ton premier atome"
	hint.visible = text!="" and (in_flight>0. or state.construction>=0 or helper>0 or space.focus>=0 or state.produced==0) and (notice.get_child_count()==0 or in_flight>0.)
	caption.text = text

func use_machine(id:int):
	if id<0 or dialog!="" or intro: return
	looking = false
	match id:
		0: harvest_click()
		1: upgrade()
		2:
			if state.level>0: factory_panel()
			else: announce("Automates verrouillés","Active le premier collecteur pour installer une machine.")
		3: big_bang()
		4: atlas()
		5:
			if state.construction>=0:
				if state.remaining<=0.: build_or_launch(state.construction)
				else: space.face_station(5)
			elif state.level>0: forge()
			else: announce("Fonderie verrouillée","Récolte 50 unités sur Matière, puis clique sur le Collecteur pour activer la fonderie.")

func flip_forge(step:int):
	forge_page = posmod(forge_page+step,6)
	forge()

func toggle_bulk():
	bulk = not bulk
	forge()

func forge():
	var card = modal("forge","Fonderie")
	action(card,"‹",40,108,52,44,flip_forge.bind(-1),false,26)
	label(card,"%d / 6" % (forge_page+1),103,108,82,44,18,WHITE,true,1)
	action(card,"›",196,108,52,44,flip_forge.bind(1),false,26)
	action(card,"Lot maximal" if bulk else "À l’unité",607,108,222,44,toggle_bulk)
	action(card,"Automatisation",300,108,268,44,factory_panel,false,17)
	forge_notes.clear()
	for j in 3:
		var i := 3*forge_page+j
		var line := panel(card,39,176+122*j,790,111,Color("eff2f4"),CLEAR)
		label(line,C.NAMES[i],20,8,479,37,21,WHITE,true)
		var count := label(line,C.compact(state.credited[i])+" / "+C.compact(C.TARGETS[i])+"    ·    Valeur ×"+C.compact(C.launch_value(i)),20,47,474,23,16,MINT)
		count.mouse_filter = MOUSE_FILTER_STOP
		count.tooltip_text = state.credited[i]+" / "+C.TARGETS[i]+"\nDiamètre : "+Astro.length_text(Astro.diameter(i))+"\nDistance créée : "+Astro.length_text(Astro.distance(i))
		forge_notes.append(label(line,"",20,74,488,28,15,MUTED))
		launch_buttons.append(action(line,"",530,27,228,57,build_or_launch.bind(i),true))
	forge_footer = label(card,"",40,554,798,58,17,MUTED)
	refresh()

func refresh_forge():
	for j in launch_buttons.size():
		var i := 3*forge_page+j
		var btn:Button = launch_buttons[j]
		var qty := state.available(i) if bulk else "1"
		if state.construction==i: qty = state.batch
		if qty=="0": qty="1"
		forge_notes[j].text = "%s × %s matière · %s s · Ø %s" % [C.compact(qty),number(float(qty)*C.COST[i]),number(ceil(state.construction_duration(i,qty))),Astro.length_text(Astro.diameter(i))]
		if i>0 and C.less(state.credited[i-1],C.PREVIOUS_REQUIRED[i]):
			forge_notes[j].text = "D’abord lancer %s × %s" % [C.PREVIOUS_REQUIRED[i],C.NAMES[i-1]]
		if state.construction==i:
			btn.text = "Lancer" if state.remaining<=0 else "%.1f s" % state.remaining
			btn.disabled = state.remaining>0
		else:
			var done := state.missing(i)=="0"
			btn.text = "Terminé" if done else ("Fabriquer" if state.category_unlocked(i) else ("Niveau "+str(C.UNLOCK[i]) if state.level<C.UNLOCK[i] else "Prérequis"))
			btn.disabled = done or state.construction>=0 or state.available(i)=="0"
	forge_footer.text = "Campagne    %s / %s objets    ·    %s" % [C.compact(state.sent),C.compact(state.total),state.progress_text]
	if state.construction>=0 and floori(state.construction/3.)!=forge_page:
		forge_footer.text = "Commande en cours    ·    "+C.NAMES[state.construction]+"    ·    Page "+str(1+floori(state.construction/3.))

func factory_panel():
	var card=modal("factory","Fabrication automatique")
	action(card,"‹",40,108,52,44,flip_factory.bind(-1),false,26)
	label(card,"%d / 6" % (forge_page+1),103,108,82,44,18,WHITE,true,1)
	action(card,"›",196,108,52,44,flip_factory.bind(1),false,26)
	action(card,"Fonderie manuelle",600,108,229,44,forge)
	action(card,"Budget auto   %d %%" % roundi(state.factory_share*100.),283,108,288,44,cycle_factory_share)
	factory_rows.clear()
	for j in 3:
		var i:=forge_page*3+j
		var line:=panel(card,39,176+122*j,790,111,Color("eff2f4"),CLEAR)
		label(line,C.NAMES[i],20,6,467,37,21,WHITE,true)
		var status_line:=label(line,"",20,42,455,31,16,MINT)
		var order_line:=label(line,"",20,76,455,28,15,MUTED)
		var buy:=action(line,"",498,14,273,39,buy_factory.bind(i),true,15)
		var toggle:=action(line,"",498,61,273,39,toggle_factory.bind(i),false,15)
		factory_rows.append([status_line,order_line,buy,toggle])
	factory_footer=label(card,"",40,554,798,58,16,MUTED)
	refresh_factories()

func cycle_factory_share():
	var choices:=[.4,.7,1.]
	var index:=0
	for i in choices.size():
		if is_equal_approx(state.factory_share,choices[i]): index=i
	state.factory_share=choices[(index+1)%choices.size()]
	state.factory_wallet=state.stock*state.factory_share
	save()
	factory_panel()

func flip_factory(step:int):
	forge_page=posmod(forge_page+step,6)
	factory_panel()

func refresh_factories():
	for j in factory_rows.size():
		var i:=forge_page*3+j
		var rank:int=state.factory_ranks[i]
		var enabled:bool=state.factory_enabled[i]
		var order:Dictionary=state.factory_orders[i]
		var row:Array=factory_rows[j]
		row[0].text="Machine absente" if rank==0 else "Niveau %d / 5   ·   %s" % [rank,"Active" if enabled else "En pause"]
		row[1].text="Quota atteint" if state.missing(i)=="0" else ("En attente de matière" if enabled else "Production inactive")
		if not state.category_unlocked(i):
			row[1].text="Niveau %d requis" % C.UNLOCK[i] if state.level<C.UNLOCK[i] else "Lancer d’abord %s × %s" % [C.PREVIOUS_REQUIRED[i],C.NAMES[i-1]]
		if not order.is_empty(): row[1].text="%s en fabrication   ·   %.1f s" % [C.compact(order.quantity),order.remaining]
		row[2].text="Niveau maximal" if rank>=5 else ("%s  ·  %s matière" % ["Installer" if rank==0 else "Améliorer",number(state.factory_price(i))])
		row[2].disabled=rank>=5 or not state.category_unlocked(i) or state.stock<state.factory_price(i) or state.missing(i)=="0"
		row[3].text="Mettre en pause" if enabled else "Démarrer"
		row[3].disabled=rank==0 or state.missing(i)=="0"
	var active:=0
	for enabled in state.factory_enabled:
		if enabled: active+=1
	factory_footer.text="%d active(s)   ·   Budget disponible %s matière   ·   Lancement automatique" % [active,number(minf(state.stock,state.factory_wallet))]

func buy_factory(i:int):
	if state.buy_factory(i):
		play(540)
		save()
	refresh_factories()

func toggle_factory(i:int):
	state.toggle_factory(i)
	save()
	refresh_factories()

func process_factory_launches():
	if state.factory_events.is_empty(): return
	for event in state.factory_events:
		var kind:int=event.kind
		var quantity:String=event.quantity
		space.rocks.register_factory_batch(kind,quantity)
		var name_of_body:String=C.NAMES[kind]
		if not state.atlas.has(name_of_body):
			state.atlas.append(name_of_body)
			notify_science("Découverte · "+name_of_body,note(name_of_body))
	state.factory_events.clear()
	# Automatic batches are committed together by the periodic save. A large
	# sky layout must not be serialized for every consecutive machine cycle.
	if state.finished() and dialog!="win" and state.challenge.is_empty(): victory()

func process_stellar_events():
	if space.rocks.stellar_events.is_empty(): return
	var stellar=preload("stellar.gd")
	for event in space.rocks.stellar_events:
		var key:String=stellar.discovery(event.kind,event.phase)
		if not state.atlas.has(key):
			state.atlas.append(key)
			var reward:float=state.rate()*20.
			state.earn(reward)
			notify_science(key,stellar.explanation(event.kind,event.phase)+"\n+"+number(reward)+" matière")
	space.rocks.stellar_events.clear()
	save()

func harvest_click():
	if not state.solved.has(0):
		return
	state.click()
	space.pulse = 1
	play(330+30*(state.clicks.size()%5))
	discover("Particule initiale")
	refresh()

func toggle_speed():
	state.fast = not state.fast
	refresh()
	save()

func upgrade():
	if state.level==C.MODULE.size():
		announce("Collecteur au maximum","Termine les envois restants dans la Fonderie.")
		return
	if not state.solved.has(0):
		open_puzzle(0)
		return
	if state.upgrade():
		play(660)
		discover(state.MODULES[state.level-1])
		helper = 8.
		refresh()
		save()
	else:
		announce(state.MODULES[state.level],"Il te manque "+number(ceil(state.PRICES[state.level]-state.stock))+" unités de matière.")

func build_or_launch(i):
	if state.construction==i:
		var launched_quantity:String=state.batch
		if state.launch()==i:
			close_dialog()
			space.face_station(-1)
			space.update_fabrication(-1,0.,0.,0.)
			var entry=space.launch_body(i,state.sound,launched_quantity)
			last_launched=i
			last_distance=entry.distance_m
			in_flight = maxf(in_flight,space.rocks.launch_duration(i)-space.launcher.shots[-1].age)
			var name_of_body:String = state.BODIES[i]
			if not state.atlas.has(name_of_body):
				state.atlas.append(name_of_body)
				notify_science("Premier lancement · "+name_of_body,note(name_of_body))
			if state.finished(): victory()
	elif state.build(i,bulk):
		play(440)
		close_dialog()
		space.face_station(5)
		space.update_fabrication(i,state.remaining,state.construction_total,0.)
	save()
	refresh()

func close_dialog():
	if is_instance_valid(ledger):
		ledger.hide()
		ledger=null
	space.show()
	if is_instance_valid(universe_map):
		universe_map.hide()
		universe_map=null
	if is_instance_valid(observatory):
		observatory.hide()
		observatory=null
		space.set_observation(false)
	clear(overlay)
	dialog = ""
	launch_buttons.clear()
	clicked = -1
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	timed_label = null
	hold = 0
	dragging = false
	refresh()

func modal(key,title,closable:=true):
	close_dialog()
	clear(notice)
	dialog = key
	var shade := panel(overlay,0,0,1440,880,Color("1529368c"),CLEAR,0)
	shade.mouse_filter = MOUSE_FILTER_STOP
	var card := panel(overlay,285,112,870,650,Color("f8fcf8f2"),Color("ffffff"),22)
	label(card,title,38,19,748,59,31,WHITE,true)
	if state.challenge.is_empty() and closable:
		action(card,"×",784,25,48,44,close_dialog,false,26)
	panel(card,38,88,794,1,DIM,CLEAR,0)
	hint.hide()
	return card

func next_puzzle(_automatic:bool=true) -> int:
	for i in Research.NAMES.size():
		if state.solved.has(i) or state.level<Research.LEVELS[i] or state.offered.has(i): continue
		return i
	# Deferred experiments return through periodic invitations only.
	for i in state.offered:
		if not state.solved.has(i) and state.level>=Research.LEVELS[i]: return i
	return -1

func reward_text(i:int) -> String:
	if state.CLICK_REWARDS[i]>0: return "+%d matière par clic (permanent)" % state.CLICK_REWARDS[i]
	return "+%d %% de collecte automatique (permanent)" % state.AUTO_REWARDS[i]

func offer_puzzle(i:int):
	state.offered.erase(i)
	state.offered.append(i)
	state.puzzle_wait = state.INVITATION_INTERVAL
	save()
	if i==0:
		open_puzzle(i)
		return
	var card = modal("offer","Nouvelle expérience")
	icon(card,"atom",391,154,MINT,3.)
	label(card,Research.NAMES[i],40,293,790,56,28,WHITE,true,1)
	label(card,reward_text(i),40,374,790,42,21,MINT,true,1)
	action(card,"Plus tard",124,540,270,55,close_dialog)
	action(card,"Accepter",475,540,270,55,open_puzzle.bind(i),true)

func open_puzzle(i):
	puzzle = i
	var first:bool=i==0 and not state.solved.has(0)
	var card = modal("lab","Créer le premier atome" if first else Research.NAMES[i],not first)
	paragraph(card,Research.TASKS[i],39,109,792,108,20,WHITE)
	if not drafts.has(i):
		var values := []
		if not Research.ORDER_PUZZLES.has(i):
			values.resize(Research.FIELDS[i].size())
			values.fill(0)
		drafts[i] = values
	var data: Array = drafts[i]
	var width: float = 792.0/Research.FIELDS[i].size()
	for j in Research.FIELDS[i].size():
		var x: float = 39+width*j
		var field: String = Research.FIELDS[i][j]
		if Research.ORDER_PUZZLES.has(i) or i==6:
			var chosen: bool = data.has(j) if Research.ORDER_PUZZLES.has(i) else data[j]!=0
			var btn := action(card,field,x+5,241,width-10,74,adjust.bind(j,1),chosen,15 if field.length()>15 else 19)
			if Research.ORDER_PUZZLES.has(i): btn.disabled = chosen
			else: label(card,["À placer","Bac A","Bac B"][data[j]],x,331,width,40,19,MINT,true,1)
		else:
			label(card,field,x,223,width,39,18,MUTED,true,1)
			label(card,str(data[j]),x,267,width,83,37,WHITE,true,1)
			action(card,"−",x+width/2-89,286,48,46,adjust.bind(j,-1),false,22).disabled = data[j]==0
			action(card,"+",x+width/2+41,286,48,46,adjust.bind(j,1),false,22).disabled = data[j]>=Research.LIMITS[i][j]
	status = paragraph(card,"",40,416,786,126,18,MINT)
	if i==0:
		var atom_view := Control.new()
		put(card,atom_view,340,355,190,156)
		atom_view.draw.connect(func():
			var center := Vector2(95,65)
			if data[2]>0:
				for ring in 3:
					atom_view.draw_arc(center,37.+ring*5.,0.,TAU,90,Color(.42,.68,.71,.18),1.,true)
			for j in data[0]+data[1]:
				var pos := center+Vector2.from_angle(j*2.39)*minf(24.,10.*j)
				atom_view.draw_circle(pos,9.,MINT if j<data[0] else Color("aeb9bd"),true,-1,true)
			for j in data[2]:
				atom_view.draw_circle(center+Vector2.from_angle(j*TAU/maxi(1,data[2])-.58)*42.,4.,MINT,true,-1,true)
		)
		status.position.y=491
	if Research.ORDER_PUZZLES.has(i):
		var names := PackedStringArray()
		for value in data: names.append(Research.FIELDS[i][value])
		status.text = "   →   ".join(names)
		action(card,"Effacer",354,340,160,43,reset_chain)
	elif i==6:
		var weights := [0,0,0]
		for j in 3: weights[data[j]] += [2,3,5][j]
		status.text = "Bac A    %d / 5                Bac B    %d / 5" % [weights[1],weights[2]]
	elif i==17:
		status.text="Budget    %d / 27          Débit    %d / s" % [data[0]*4+data[1]*7+data[2]*9,data[0]*7+data[1]*13+data[2]*16]
	elif i==7:
		status.text = "Budget    %d / 17            Débit    %d / s" % [data[0]*3+data[1]*5+data[2]*6+data[3]*8,data[0]*4+data[1]*7+data[2]*10+data[3]*13]
	else:
		status.text = reward_text(i) if not state.solved.has(i) else "Expérience déjà réussie"
	if not first: action(card,"Plus tard",39,560,135,53,close_dialog)
	action(card,"Indice",192,560,140,53,show_hint)
	action(card,"Créer l’atome" if i==0 else "Valider",611,560,220,53,validate_puzzle,true)

func adjust(index,delta):
	var answer: Array = drafts[puzzle]
	if Research.ORDER_PUZZLES.has(puzzle): answer.append(index)
	elif puzzle==6: answer[index] = (answer[index]+1)%3
	else: answer[index] += delta
	open_puzzle(puzzle)

func reset_chain():
	drafts[puzzle] = []
	open_puzzle(puzzle)

func show_hint():
	status.text = Research.HINTS[puzzle]
	status.add_theme_color_override("font_color",MINT)

func validate_puzzle():
	if not Research.valid(puzzle,drafts[puzzle]):
		status.text = "Essaie encore.   "+Research.HINTS[puzzle]
		status.add_theme_color_override("font_color",GOLD)
		play(148)
		return
	var prize := 0
	if not state.solved.has(puzzle):
		state.solved.append(puzzle)
		prize = state.KNOWLEDGE[puzzle]
		save()
	play(780)
	var card = modal("lab","Premier atome créé" if puzzle==0 else "Expérience réussie")
	icon(card,"atom",387,150,MINT,3.3)
	label(card,Research.NAMES[puzzle],45,268,780,49,26,WHITE,true,1)
	var body := paragraph(card,Research.NOTES[puzzle],92,340,686,132,20)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label(card,reward_text(puzzle) if prize>0 else "Expérience déjà réussie",40,479,790,41,20,MINT,true,1)
	space.update_research_icons(state.research_rank(true),state.research_rank(false))
	action(card,"Continuer",325,554,220,55,close_dialog,true)
	state.puzzle_wait = state.FIRST_INVITATION if puzzle==0 else maxf(state.puzzle_wait,state.INVITATION_INTERVAL)
	save()

func archive_entries()->Array:
	var names:=state.atlas.duplicate()
	for i in state.solved:
		if not names.has(Research.NAMES[int(i)]): names.append(Research.NAMES[int(i)])
	return names

func atlas():
	close_dialog()
	clear(notice)
	dialog="atlas"
	hint.hide()
	panel(overlay,0,0,1440,880,Color("263a40ae"),CLEAR,0).mouse_filter=MOUSE_FILTER_STOP
	var entries:=archive_entries()
	var last_spread:=maxi(0,2*floori((entries.size()-1)/2.))
	archive_page=clampi(archive_page,0,last_spread)
	var book:=panel(overlay,132,52,1176,756,Color("38555a"),Color("273b40"),15)
	# Cover and raised, layered paper edges.
	for j in 4:
		panel(book,16+j*2,30+j*3,1144-j*4,690,Color("bcb7a5").lerp(Color("f0eadc"),j/4.),Color("c7c1af"),11)
	var left:=panel(book,25,29,559,690,Color("fbf8ef"),Color("d9d4c6"),7)
	var right:=panel(book,592,29,559,690,Color("fbf8ef"),Color("d9d4c6"),7)
	panel(book,582,31,11,684,Color("dad4c3"),CLEAR,2)
	panel(book,586,32,3,683,Color("9e9a8b"),CLEAR,1)
	label(book,"ATLAS   /   ARCHE",35,2,430,26,15,Color("d8e6e5"),true)
	action(book,"×",1109,1,39,26,close_dialog,false,19)
	for j in 2:
		var page:Panel=left if j==0 else right
		var index:=archive_page+j
		if index<entries.size(): create_archive_page(page,entries[index],index+1,entries.size())
		else:
			label(page,"À découvrir",30,270,499,52,28,MUTED,true,1)
			paragraph(page,"Les prochaines découvertes apparaîtront ici au fil de ta reconstruction.",70,340,419,100,21,MUTED).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		page.modulate.a=.72
		page.pivot_offset=Vector2(page.size.x if j==0 else 0.,page.size.y*.5)
		page.scale.x=.94
		var turn:=create_tween().set_parallel(true)
		turn.tween_property(page,"modulate:a",1.,.23)
		turn.tween_property(page,"scale:x",1.,.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	action(book,"‹ Précédent",35,719,172,33,flip_archive.bind(-1),false,16).disabled=archive_page==0
	label(book,"%d – %d / %d pages" % [mini(archive_page+1,entries.size()),mini(archive_page+2,entries.size()),entries.size()],385,717,405,36,16,Color("eff5f4"),true,1)
	action(book,"Suivant ›",969,719,172,33,flip_archive.bind(1),false,16).disabled=archive_page+2>=entries.size()
	refresh()

func create_archive_page(page:Control,key:String,index:int,total_pages:int):
	var entry:=Atlas.entry(key)
	var ink:=Color("293b3e")
	var muted:=Color("5f7777")
	label(page,entry.type,28,21,500,24,14,muted,true)
	label(page,entry.title,28,52,503,55,26 if entry.title.length()<26 else 22,ink,true)
	panel(page,28,109,503,1,Color("c6cec5"),CLEAR,0)
	var illustration:=AtlasArt.new()
	illustration.configure(entry,space.rocks)
	put(page,illustration,28,124,503,260)
	label(page,entry.caption,28,389,503,39,15,muted,false,1)
	paragraph(page,entry.body,32,435,495,180,19,ink)
	label(page,entry.source,32,624,495,24,13,muted)
	label(page,"%02d" % index,435,651,95,24,14,muted,true,2)
	panel(page,32,650,395,1,Color("d7d4ca"),CLEAR,0)

func flip_archive(step:int):
	archive_page=maxi(0,archive_page+step*2)
	atlas()

func read_entry(key):
	var entries:=archive_entries()
	var index:=entries.find(key)
	if index<0: return
	archive_page=2*floori(index/2.)
	atlas()

func big_bang():
	var card = modal("bang","Big Bang")
	panel(card,39,103,790,174,Color("122531"),Color("72949b"),14)
	var container:=SubViewportContainer.new()
	put(card,container,46,109,776,162)
	var view:=SubViewport.new()
	view.size=Vector2i(776,162)
	view.transparent_bg=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.own_world_3d=true
	container.add_child(view)
	var camera:=Camera3D.new()
	view.add_child(camera)
	camera.position=Vector3(.18,.13,2.1)
	camera.look_at(Vector3.ZERO)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=.94
	camera.current=true
	var environment:=Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("142b38")
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("cedad6")
	environment.ambient_light_energy=.8
	camera.environment=environment
	var loom:=preload("temporal_loom.gd").new()
	view.add_child(loom)
	loom.scale.x=1.38
	label(card,"Univers %02d    →    Univers %02d" % [state.bangs+1,state.bangs+2],39,273,790,47,27,WHITE,true,1)
	status = paragraph(card,"",64,326,743,120,18,WHITE)
	paragraph(card,"Le Big Bang est facultatif. Il remet les machines et le stock à zéro. Les lancements comptabilisés, les découvertes et les bonus restent acquis.",64,452,748,81,17)
	action(card,"Raffinage +5 %   ·   1 pt",63,550,283,54,refine).disabled = state.points<1
	var btn := action(card,"Déclencher   ·   5 pts",475,550,331,54,reset_universe,true)
	btn.name = "Reset"
	card.name = "Bang"
	update_bang()

func update_bang():
	var text := "Objets lancés    %s    ·    Valeur    %s\nGain    +%d pts    ·    Solde    %d pts\n" % [C.compact(state.cycle_count),C.compact(state.cycle_value),state.gain(),state.points]
	text += "Multiplicateur permanent    ×%d  →  ×%d\n" % [state.multiplier(),state.multiplier()*3]
	if state.bangs>=8: text += "Fin des huit cycles de démonstration."
	elif state.finished(): text += "Campagne terminée."
	elif state.sealed>0: text += "Règle le stock hors ligne dans les réglages."
	elif state.construction!=-1: text += "Lance d’abord le corps en fabrication."
	elif not state.can_reset(): text += "Atteins une valeur de lancement de %s." % C.compact(state.threshold())
	else: text += "Tu peux continuer à lancer avant de décider."
	status.text = text
	overlay.get_node("Bang/Reset").disabled = not state.can_reset()

const FINALE_BODIES=[0,1,3,4,9,12,16,17]
var finale_step:=0
var finale_elapsed:=0.

func victory():
	finale_step=0
	show_finale()

func show_finale():
	var card=modal("win","Mission accomplie",false)
	finale_elapsed=0.
	if finale_step>=FINALE_BODIES.size():
		label(card,"100 %",40,148,790,140,80,MINT,true,1)
		paragraph(card,"%s objets ont été envoyés. Arche a reconstruit toutes les populations de son univers en %d Big Bang." % [C.compact(state.sent),state.bangs],110,322,650,135,25,WHITE)
		action(card,"Observer l’univers",310,540,250,57,func(): close_dialog(); toggle_observatory(),true)
		return
	var kind:int=FINALE_BODIES[finale_step]
	var entry:=Atlas.entry(C.NAMES[kind])
	var illustration:=AtlasArt.new()
	illustration.configure(entry,space.rocks)
	put(card,illustration,39,106,792,255)
	label(card,entry.title,39,369,792,51,30,WHITE,true,1)
	var body:=paragraph(card,entry.body,70,429,730,111,19,WHITE)
	body.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label(card,"%d / %d" % [finale_step+1,FINALE_BODIES.size()],40,559,165,44,16,MUTED)
	action(card,"Suivant  ›",590,550,238,57,advance_finale,true)
	action(card,"Passer",305,550,237,57,func(): finale_step=FINALE_BODIES.size(); show_finale())
	var fade:=create_tween()
	card.modulate.a=.1
	fade.tween_property(card,"modulate:a",1.,.8)

func advance_finale():
	finale_step+=1
	show_finale()

func refine():
	if state.points<=0: return
	state.points -= 1
	state.refining += 1
	save()
	big_bang()

func reset_universe():
	if not state.reset_cycle(): return
	play(110)
	space.explode()
	close_dialog()
	discover("Big Bang")
	save()

func settings():
	if not state.challenge.is_empty(): return
	var card = modal("settings","Réglages")
	label(card,"MATIÈRE    /    Arche 0.13",40,113,780,41,19,MINT,true)
	paragraph(card,"Glisse pour tourner ou utilise les flèches. Tab passe à la machine suivante. Clique sur un appareil pour t’en servir. Maintiens le clic sur Matière pour récolter. Échap ferme les écrans.",40,176,784,123,19,WHITE)
	action(card,"Son   ·   "+("activé" if state.sound else "coupé"),40,317,369,57,toggle_sound)
	action(card,"Plein écran / Fenêtre",439,317,386,57,toggle_screen)
	action(card,"Vitesse de test   ×"+str(state.speed()),40,393,369,57,settings_speed)
	action(card,"Stock hors ligne   ·   "+number(state.sealed),439,393,386,57,offline).disabled = state.sealed==0
	action(card,"Graphismes   ·   "+("Détaillés" if state.graphics_detail else "Fluides"),40,470,369,57,toggle_graphics)
	paragraph(card,"×1 : rythme normal. ×30 : essais rapides. Les graphismes fluides limitent les modèles détaillés.",439,470,386,83,16)
	action(card,"Revoir la traversée",40,566,369,51,begin_intro)
	action(card,"Reprendre",439,566,386,51,close_dialog,true)

func apply_graphics():
	space.rocks.detail_limit=700 if state.graphics_detail else 400
	get_viewport().msaa_3d=Viewport.MSAA_2X if state.graphics_detail else Viewport.MSAA_DISABLED

func toggle_graphics():
	state.graphics_detail=not state.graphics_detail
	apply_graphics()
	save()
	settings()

func toggle_sound():
	state.sound = not state.sound
	settings()
	play(523)

func settings_speed():
	toggle_speed()
	settings()

func toggle_screen():
	var win := get_window()
	win.mode = Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

func offline():
	var card = modal("offline","Stock hors ligne")
	label(card,"+"+number(state.sealed)+" matière",40,109,790,52,29,MINT,true)
	if state.challenge.is_empty():
		paragraph(card,"Le stock contient 5 % de ta production normale pendant ton absence, sur quatre heures maximum. Identifie deux isotopes neutres pour le récupérer.\n\nUne seule tentative de 30 secondes. Une erreur ou la fin du temps efface ce stock.",40,201,780,230,21,WHITE)
		action(card,"Abandonner le stock",40,539,291,54,resolve_offline.bind(false))
		action(card,"Commencer    ·    30 s",481,539,350,54,start_offline,true).disabled = not state.solved.has(0)
		if not state.solved.has(0): label(card,"Résous E01 puis reviens dans les réglages.",40,458,779,45,19,GOLD)
		return
	timed_label = label(card,"",555,100,268,60,28,GOLD,true,2)
	paragraph(card,"Sélectionne 2 atomes neutres de même élément dont les neutrons totalisent %d. Chaque carte indique les protons, neutrons et électrons." % state.challenge.target,40,183,790,113,21,WHITE)
	for i in 5:
		var atom = state.challenge.atoms[i]
		action(card,"%d p+\n%d n\n%d e−" % atom,39+i*161,322,147,141,select_atom.bind(i),picked.has(i),20)
	action(card,"Valider la paire",268,537,335,57,submit_atoms,true).disabled = picked.size()!=2

func start_offline():
	state.challenge = Research.generate_atoms()
	picked.clear()
	save()
	offline()

func select_atom(i):
	if picked.has(i): picked.erase(i)
	elif picked.size()<2: picked.append(i)
	offline()

func submit_atoms():
	resolve_offline(Time.get_unix_time_from_system()<state.challenge.deadline and Research.valid_atoms(state.challenge,picked))

func resolve_offline(success: bool):
	if success: state.earn(state.sealed)
	state.sealed = 0
	state.challenge.clear()
	close_dialog()
	announce("Stock récupéré" if success else "Stock dissipé","Ta production en ligne continue.")
	save()

func toggle_observatory():
	if intro or is_instance_valid(menu): return
	if dialog=="observe":
		close_dialog()
		return
	if dialog!="": return
	close_dialog()
	dialog="observe"
	space.set_observation(true)
	observatory=preload("observatory.gd").new()
	put(overlay,observatory,0,0,1440,880)
	observatory.build(space,close_dialog)
	hint.hide()
	watch_button.hide()
	map_button.hide()
	ledger_button.hide()

func show_universe_map():
	if intro or is_instance_valid(menu): return
	if dialog=="map":
		close_dialog()
		return
	if dialog not in ["","observe"]: return
	close_dialog()
	dialog="map"
	space.hide()
	universe_map=preload("universe_map.gd").new()
	put(overlay,universe_map,0,0,1440,880)
	universe_map.build(space.rocks,state,close_dialog,focus_from_map)
	universe_map.update_status(stock_label.text,progress.text)
	hint.hide()
	watch_button.hide()
	map_button.hide()
	ledger_button.hide()

func show_ledger():
	if intro or is_instance_valid(menu): return
	if dialog=="ledger":
		close_dialog()
		return
	if dialog not in ["","map","observe","forge","factory"]: return
	close_dialog()
	dialog="ledger"
	space.hide()
	ledger=preload("launch_ledger.gd").new()
	put(overlay,ledger,0,0,1440,880)
	ledger.build(state,close_dialog)
	hint.hide()
	watch_button.hide()
	map_button.hide()
	ledger_button.hide()

func focus_from_map(entry:Dictionary):
	close_dialog()
	toggle_observatory()
	if is_instance_valid(observatory): observatory.select(entry)

func observation_input(event,key:bool):
	if key:
		match event.keycode:
			KEY_ESCAPE,KEY_B,KEY_Z: close_dialog()
			KEY_TAB: observatory.cycle(-1 if event.shift_pressed else 1)
			KEY_EQUAL,KEY_KP_ADD: observatory.zoom_by(1.5)
			KEY_MINUS,KEY_KP_SUBTRACT: observatory.zoom_by(1./1.5)
			KEY_HOME: observatory.overview()
			KEY_E: observatory.toggle_close()
		return
	if event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			observatory.zoom_by(pow(1.25,event.factor if event.button_index==MOUSE_BUTTON_WHEEL_UP else -event.factor))
		elif event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			if event.pressed and event.position.y>96. and event.position.y<630.:
				dragging=true
				moved=false
				origin=event.position
			elif not event.pressed and dragging:
				dragging=false
				if not moved and event.button_index==MOUSE_BUTTON_LEFT and not is_instance_valid(observatory.close_view):
					observatory.select(space.rocks.inspect_at(event.position,space.camera))
	elif event is InputEventMouseMotion and dragging:
		if moved or origin.distance_to(event.position)>4.:
			moved=true
			if is_instance_valid(observatory.close_view):
				observatory.close_view.orbit(event.relative)
			else:
				observatory.selected={}
				space.turn(-event.relative.x*.175/space.observation_zoom,event.relative.y*.12/space.observation_zoom)
	elif event is InputEventMagnifyGesture:
		observatory.zoom_by(event.factor)
	elif event is InputEventPanGesture:
		if is_instance_valid(observatory.close_view):
			observatory.close_view.orbit(event.delta*14.)
		else:
			observatory.selected={}
			space.turn(event.delta.x*2.7/space.observation_zoom,event.delta.y*1.35/space.observation_zoom)

func _input(event):
	var key:bool = event is InputEventKey and event.pressed and not event.echo
	if is_instance_valid(menu):
		if key and event.keycode in [KEY_ENTER,KEY_SPACE]:
			start_game()
			get_viewport().set_input_as_handled()
		return
	if key and event.keycode==KEY_L and dialog in ["","ledger","map","observe","forge","factory"] and not intro:
		show_ledger()
		get_viewport().set_input_as_handled()
		return
	if key and event.keycode==KEY_M and dialog in ["","map","observe"] and not intro:
		show_universe_map()
		get_viewport().set_input_as_handled()
		return
	if dialog=="observe":
		observation_input(event,key)
		return
	if dialog=="" and key and event.keycode==KEY_Z:
		toggle_observatory()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not dragging:
		for button in [watch_button,map_button,ledger_button]:
			if button.visible and button.get_global_rect().has_point(event.position): return
	if intro:
		if key and event.keycode==KEY_ESCAPE: enter_ship()
		elif not playing and ((event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT) or (key and event.keycode in [KEY_ENTER,KEY_SPACE])):
			begin_transmission()
		get_viewport().set_input_as_handled()
		return
	if key and event.keycode==KEY_ESCAPE and state.challenge.is_empty():
		if dialog=="lab" and not state.solved.has(0):
			get_viewport().set_input_as_handled()
			return
		if dialog!="": close_dialog()
		else: settings()
		get_viewport().set_input_as_handled()
		return
	if dialog!="": return
	if key and event.keycode in [KEY_TAB,KEY_B]:
		looking = false
		if event.keycode==KEY_B: space.face_station(-1)
		else:
			var best := 361.
			var goal_id := 0
			for i in space.STATION_IDS:
				var difference:float = fposmod((space.ANGLES[i]-space.yaw)*(-1 if event.shift_pressed else 1),360.)
				if difference>2. and difference<best:
					best = difference
					goal_id = i
			space.face_station(goal_id)
	if event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			if event.pressed:
				origin = event.position
				moved = false
				held_for = 0.
				dragging = true
				clicked = space.hit(origin) if event.button_index==MOUSE_BUTTON_LEFT else -1
			elif dragging:
				var id := clicked
				dragging = false
				clicked = -1
				if not moved and hold==0 and id==space.hit(event.position):
					if id>=0: use_machine(id)
					elif event.button_index==MOUSE_BUTTON_LEFT: observe_body(event.position)
					get_viewport().set_input_as_handled()
				hold = 0
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_LEFT,MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_RIGHT]:
			looking = false
			space.turn((-6 if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_LEFT] else 6)*event.factor,0)
	if event is InputEventMouseMotion and dragging:
		if moved or origin.distance_to(event.position)>6:
			moved = true
			hold = 0
			looking = false
			clicked = -1
			space.turn(-event.relative.x*.175,event.relative.y*.12)
	if event is InputEventPanGesture:
		looking = false
		space.turn(event.delta.x*2.7,event.delta.y*1.35)

func observe_body(point:Vector2):
	var object:=space.rocks.inspect_at(point,space.camera)
	if object.is_empty(): return
	var ratio:float=object.diameter_m/Astro.SHIP_M
	var relative_size := ("%.3f" % ratio).rstrip("0").rstrip(".").replace(".",",") if ratio<1000. else number(ratio)
	announce(C.NAMES[object.kind],"Diamètre : "+Astro.length_text(object.diameter_m)+"\nDistance : "+Astro.length_text(object.distance_m)+"\n"+relative_size+" × la longueur d’Arche (24 m).")
	toast_time=9.

func cockpit_input(dt):
	if dialog!="":
		space.focus = -1
		return
	var dx := int(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_A))
	var dy := int(Input.is_key_pressed(KEY_UP))-int(Input.is_key_pressed(KEY_DOWN))
	if dx!=0 or dy!=0:
		space.turn(dx*dt*94.,dy*dt*58.)
		looking = false
		clicked = -1
		hold = 0
	var id := space.hit(get_global_mouse_position())
	if id!=space.focus:
		space.focus = id
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if id!=-1 else Input.CURSOR_ARROW)
		refresh()
	if dragging and clicked==0 and not moved:
		held_for += dt
		if held_for>=.22:
			hold = 1.
			held_for -= .11
			use_machine(0)

func _process(dt):
	poll_save()
	if is_instance_valid(menu): return
	if intro:
		if playing:
			elapsed += dt
			transmission(elapsed)
		return
	if dialog=="win" and finale_step<FINALE_BODIES.size():
		finale_elapsed+=dt
		if finale_elapsed>13.: advance_finale()
	if state.solved.has(0) and dialog!="lab" and dialog!="offer" and dialog!="offline":
		state.puzzle_wait=maxf(0.,state.puzzle_wait-dt)
	if dialog=="" and not dragging and in_flight<=0 and state.puzzle_wait<=0 and state.credited[0]!="0":
		var next := next_puzzle(true)
		if next>=0: offer_puzzle(next)
	helper -= dt
	in_flight -= dt
	cockpit_input(dt)
	state.advance(dt)
	process_factory_launches()
	process_stellar_events()
	space.update_fabrication(state.construction,state.remaining,state.construction_total,dt)
	if not state.challenge.is_empty():
		var seconds: float = state.challenge.deadline-Time.get_unix_time_from_system()
		if seconds<=0: resolve_offline(false)
		elif timed_label: timed_label.text = "%.1f s" % seconds
	toast_time -= dt
	if toast_time<=0 and notice.get_child_count(): clear(notice)
	show_science()
	save_time += dt
	var save_interval:=15. if space.rocks.objects.size()>=10000 else 5.
	if save_time >= save_interval:
		save_time = 0
		save()
	refresh_time += dt
	if refresh_time>=0.15:
		refresh_time = 0
		refresh()
		if dialog=="bang": update_bang()
