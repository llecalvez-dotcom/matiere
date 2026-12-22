extends "res://interface.gd"

const Landmarks=preload("landmarks.gd")
const Research = preload("res://research.gd")
const Experiments = preload("res://experiments.gd")
const StellarLife = preload("res://stellar.gd")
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
const SAVE_PATH="user://arche-19.json"
var dock:Control
var tally:Control
var signs:Control
var missions:Control # Carnet de bord, dans le bandeau du haut.
var passages:Node3D # Astres qui frôlent l'Arche.
var intro_shade:TextureRect
var purse:Label
var notice_area:=Rect2()
var alerted:Dictionary={}
var watching_salvo:=false
var supernova_wait:=0.
var sky_news_wait:=0.
var last_touch:=-10000 # Dernier geste du joueur, en millisecondes.
var save_path := SAVE_PATH
var background_save:=false # Les mesures de fluidité écrivent leur copie comme en jeu.
var skip_menu:=false
var menu:Control
var observatory:Control
var ledger:Control
var universe_map:Control
var last_launched := -1
var last_distance := 0.
var forge_choice := -1 # Famille affichée à la Fonderie et aux Automates.
var forge_tiles:Array=[]
var forge_sheet:Dictionary={}
var factory_sheet:Dictionary={}
var bang_sheet:Dictionary={}
var launch_button:Button
var lot := 1 # Objets par fabrication ; 0 = le plus possible.
var archive_page := 0
var research_buttons:Array=[]
var research_sheet:=0
var research_category:="all"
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
var score := AudioStreamPlayer.new()
var looking := true

func _ready():
	Engine.max_fps = 60
	get_window().min_size = Vector2i(900,550)
	state.load_game(save_path)
	if state.recovered=="secours": science_queue.append(["Sauvegarde réparée","Ta dernière sauvegarde était illisible. L’Arche a repris la copie de secours, prise au lancement précédent."])
	elif state.recovered=="perdue": science_queue.append(["Sauvegarde illisible","Impossible de lire ta sauvegarde. Elle est conservée à côté de la nouvelle, avec le suffixe « .abimee »."])
	if state.researched.has("foundry") or state.researched.has("automates") or state.researched.has("archives"):
		state.researched["pole:industry"]=true
	add_child(space)
	apply_graphics()
	apply_comfort()
	space.rocks.restore_navigation(state.navigation_state)
	var cabin:Array=state.navigation_state.get("cabin_position",[-4.35,0.])
	space.industry_open=state.researched.has("pole:industry")
	space.player_position=space.limit_position(Vector3(cabin[0],0.,cabin[1]))
	space.update_camera()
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
		menu.portraits=portraits
		put(self,menu,0,0,1440,880)
		menu.build(state.arrived,start_game,func(): get_tree().quit())
		space.hide()
		hud.hide()
	else: start_game()

func start_game():
	space.show()
	if DisplayServer.get_name()!="headless":
		var warmup:=preload("warmup.gd").new()
		add_child(warmup)
		warmup.build(self)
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
	get_window().title="MATIÈRE"
	portraits = preload("portraits.gd").new()
	portraits.rocks = space.rocks
	add_child(portraits)
	var shade := GradientTexture2D.new()
	shade.fill_from = Vector2(0,0)
	shade.fill_to = Vector2(0,1)
	shade.gradient = Gradient.new()
	shade.gradient.colors = PackedColorArray([Color("05080a00"),Color("05080ad8")])
	intro_shade = TextureRect.new()
	intro_shade.texture = shade
	intro_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	put(hud,intro_shade,0,700,1440,180)
	signs = preload("signs.gd").new()
	tally = preload("tally.gd").new()
	dock = preload("dock.gd").new()
	for part in [signs,tally,dock]:
		part.portraits = portraits
		put(hud,part,0,0,1440,880)
		part.build(self)
	missions = tally.missions
	passages = preload("passages.gd").new()
	space.add_child(passages)
	passages.build(self)
	space.shell.show_collection(state.comfort.get("studied",{}),portraits,false)
	hint = panel(hud,410,30,620,46,Color(BG,.93),ENAMEL,15)
	caption = label(hint,"",10,1,600,44,16,WHITE,false,1)
	credit = label(hud,"NGC 1232   ·   ESO   /   CC BY 4.0   ·   Mise en scène animée",29,817,780,42,16,MUTED)
	skip = label(hud,"Échap    Passer",1110,819,295,38,16,WHITE,false,2)

func quick_access(id:int):
	if intro or dialog!="": return
	if id==0 and space.player_position.distance_to(space.POLE_HOME)<1.7 and absf(wrapf(space.yaw-space.station_heading(0),-180.,180.))<12.: harvest_click()
	else: space.travel_to(id)

# ---- Petites actions de la barre du bas ----

func goal_option()->Array:
	var key:String=state.comfort.get("goal","")
	if key=="": return []
	for item in laboratory_options():
		if item[0]==key: return item
	state.comfort.erase("goal")
	return []

func follow(key:String):
	if key=="": state.comfort.erase("goal")
	else: state.comfort["goal"]=key
	alerted.erase("goal")
	play(494)
	refresh()
	save()

func set_alert(key:String,enabled:bool):
	if enabled: state.comfort[key]=true
	else: state.comfort.erase(key)
	alerted.erase(key)
	play(494 if enabled else 392)
	save()

func purge_filter():
	var amount:float=state.purge()
	if amount<=0.: return
	play(587)
	space.pulse=1
	refresh()

func craft_from_bar(kind:int,size:int)->bool:
	if not state.pocket_build(kind,size): return false
	play(440)
	space.update_fabrication(kind,state.remaining,state.construction_total,0.)
	save()
	refresh()
	return true

func toggle_all_factories(enabled:bool):
	for i in state.factory_ranks.size():
		if state.factory_ranks[i]>0 and state.missing(i)!="0": state.factory_enabled[i]=enabled
	save()
	refresh()

func set_factory_share(value:float):
	state.factory_share=value
	state.factory_wallet=state.stock*value
	save()
	if dialog=="factory": factory_panel()

# Une seule annonce par événement attendu, au moment où il devient vrai.
func watch_alerts():
	var goal:=goal_option()
	var conditions:={
		"collector":state.comfort.get("collector",false) and state.level<C.MODULE.size() and state.known_collector>state.level and state.stock>=state.collector_build_price(),
		"goal":not goal.is_empty() and state.stock>=state.laboratory_cost(goal[2])}
	for key in conditions:
		if not conditions[key]: alerted.erase(key)
		elif not alerted.has(key):
			alerted[key]=true
			if key=="collector": announce("Collecteur finançable","Tu as assez de matière pour le niveau %d. Construis-le sur place." % (state.level+1))
			else: announce("Feuille finançable",goal[1]+"\nÉtudie-la au laboratoire.")
	if state.comfort.get("bang",false):
		var gain:int=state.gain()
		if alerted.has("bang") and gain>int(alerted["bang"]): announce("Un point de plus","Un Big Bang te rapporterait maintenant %d points." % gain)
		alerted["bang"]=gain

# ---- Retrouver une famille dans le ciel ----

func toggle_finder():
	if intro or dialog not in ["","observe"]: return
	if dialog=="observe": close_dialog()
	dock.toggle(dock.FINDER)

func find_family(kind:int):
	if kind<0 or kind>=C.NAMES.size(): return
	if dialog not in ["","observe"]: close_dialog()
	if state.bodies[kind]=="0":
		announce(PLURALS[kind],"Aucun dans cet univers pour l’instant.")
		return
	dock.close()
	if signs.family==kind and dialog=="":
		signs.step(1)
		return
	signs.search(kind)
	play(523)
	if dialog=="observe": observatory.set_family(kind)
	else: signs.step(1)
	refresh()

func stop_finding():
	signs.search(-1)
	if is_instance_valid(observatory): observatory.set_family(-1)
	refresh()

func observe_family():
	if dialog=="": toggle_observatory()

func interface_covers(point:Vector2)->bool:
	if dialog!="": return false
	if notice.get_child_count()>0 and notice_area.has_point(point): return true
	return dock.covers(point) or tally.covers(point) or signs.covers(point)

func begin_intro():
	close_dialog()
	intro = true
	playing = false
	elapsed = 0.
	space.target = null
	space.cinema(0.)
	for part in [dock,tally]: part.hide()
	intro_shade.show()
	credit.show()
	skip.show()
	hint.show()
	show_caption("ARCHE  01      /      Clique pour recevoir la dernière transmission",true)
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
	if t<3.85: show_caption("Un signal inconnu vient de l’extérieur de notre univers.",true)
	elif t<7.7: show_caption("Les galaxies s’éteignent une à une. Le front de destruction nous rattrape.",true)
	elif t<11.85: show_caption("Une faille vient de s’ouvrir. C’est notre seule issue.",true)
	elif t<15.: show_caption("Propulsion engagée. Traversée de la faille.",true)
	elif t>17.9: show_caption("Aucun signal. Aucune matière. Pour survivre, il faut créer un nouvel univers.",true)
	if t>=22.5: enter_ship()

func enter_ship():
	score.stop()
	intro = false
	playing = false
	state.arrived = true
	space.cinema(-1.)
	space.turn(-space.yaw,-7.-space.pitch)
	intro_shade.hide()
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
	state.navigation_state["motion_epoch"]=space.rocks.motion_epoch
	state.navigation_state["cabin_position"]=[space.player_position.x,space.player_position.z]

func save(force_sync:=false):
	if is_instance_valid(missions): missions.store()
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
	if force_sync or (save_path!=SAVE_PATH and not background_save):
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

func announce(title,body,kind:=-1):
	clear(notice)
	toast_time = 6.0
	var width:=318.
	var left:=74. if kind>=0 else 18.
	var text_h:=minf(210.,text_height(str(body),width-36.,15))
	var tall:=kind>=0 or str(title).length()>28 # Titre sur deux lignes.
	var top:=58. if tall else 46.
	if missions.opened: missions.toggle()
	var y:float=missions.bottom()
	var card:=screen(notice,1040,y,width,top+text_h+18.,5,17)
	if kind>=0: medallion(card,kind,14,9,48)
	var heading:=paragraph(card,title,left,(9. if tall else 13.),width-left-40.,48. if tall else 28.,17 if str(title).length()<26 else 15,MINT)
	heading.add_theme_font_override("font",heavy)
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	paragraph(card,body,18,top+6.,width-36.,text_h+4.,15,WHITE)
	var leave:=icon_action(card,"close",width-36.,10,26,func(): toast_time=0.; clear(notice),"Fermer")
	leave.get_child(0).scale=Vector2.ONE*.62
	leave.get_child(0).position=Vector2(4.4,4.4)
	notice_area=Rect2(1035,y-5.,width+10.,card.size.y+10.)

func notify_science(title:String,body:String):
	science_queue.append([title,body])
	show_science()

func show_science():
	if science_queue.is_empty() or notice.get_child_count()>0 or dialog!="": return
	var discovery:Array=science_queue.pop_front()
	var key:String=str(discovery[0]).get_slice(" · ",1) if str(discovery[0]).begins_with("Premier") or str(discovery[0]).begins_with("Découverte") else str(discovery[0])
	var kind:=C.NAMES.find(key)
	if kind<0: kind=Landmarks.NAMES.find(key)
	if kind<0 and StellarLife.LEGACY.has(key): kind=StellarLife.LEGACY[key].kind
	announce(discovery[0],discovery[1],kind)
	toast_time=11.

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

func laboratory_options()->Array:
	var options:Array=[]
	if state.level>=1 and not state.researched.has("pole:industry"): options.append(["pole:industry","Pôle industriel · ouverture du corridor",100.])
	if state.known_collector<C.MODULE.size() and state.known_collector==state.level:
		options.append(["collector:"+str(state.level),"Plan du collecteur · Niv. %d" % (state.level+1),state.collector_total_price()*.15])
	if state.researched.has("pole:industry") and state.level>=1 and not state.researched.has("foundry"): options.append(["foundry","Plan de la fonderie",20.])
	if state.researched.has("pole:industry") and state.credited[0]!="0" and not state.researched.has("archives"): options.append(["archives","Plan des archives",25.])
	if state.researched.has("pole:industry") and state.level>=2 and not C.less(state.credited[0],"10") and not state.researched.has("automates"): options.append(["automates","Plan des automates",150.])
	if state.built.has("foundry") and state.known_foundry==state.foundry_rank and state.known_foundry+1<C.NAMES.size() and state.level>=C.UNLOCK[state.known_foundry+1] and physics_for_forge(state.known_foundry+1):
		var next:int=state.known_foundry+1
		options.append(["forge:"+str(next),"Fonderie · "+C.NAMES[next],C.COST[next]*.05])
	if state.level>=1 and not state.researched.has("inertia"): options.append(["inertia","Loi d’inertie",30.])
	if state.credited[1]!="0" and state.researched.has("inertia") and not state.researched.has("gravity"): options.append(["gravity","Gravitation universelle",300.])
	if state.credited[1]!="0" and state.researched.has("inertia") and not state.researched.has("angular"): options.append(["angular","Conservation du moment cinétique",180.])
	if state.credited[2]!="0" and state.researched.has("gravity") and not state.researched.has("kepler"): options.append(["kepler","Lois de Kepler",1000.])
	if state.level>=10 and not state.researched.has("fusion"): options.append(["fusion","Fusion nucléaire stellaire",C.COST[7]*.02])
	if state.credited[7]!="0" and not state.researched.has("radiation"): options.append(["radiation","Rayonnement et pression de radiation",C.COST[7]*.03])
	if state.level>=18 and not state.researched.has("relativity"): options.append(["relativity","Relativité générale",C.COST[13]*.02])
	if state.level>=2+state.click_rank*3 and state.click_rank<10 and state.known_click_rank==state.click_rank: options.append(["click","Plan amplificateur · Niv. %d" % (state.click_rank+1),state.click_upgrade_price(state.click_rank)*.5])
	if state.built.has("automates"):
		for i in state.factory_ranks.size():
			var rank:int=state.factory_ranks[i]
			var key:="auto:%d:%d" % [i,rank]
			if rank<5 and i<=state.foundry_rank and state.automation_eligible(i) and state.missing(i)!="0" and not state.researched.has(key):
				options.append([key,"Plan automate %s · Niv. %d" % [C.NAMES[i],rank+1],state.factory_price(i)*.1])
	return options

func open_lab(category:String="all"):
	if research_category!=category: research_sheet=0
	research_category=category
	laboratory()

func laboratory():
	var card=modal("research","Laboratoire",true,1130.,680.,"lab","Étudie une feuille pour débloquer une machine, une amélioration ou une loi")
	var options:Array=[]
	var counts:={"all":0,"machines":0,"physics":0}
	for item in laboratory_options():
		var family:="physics" if item[0] in ["inertia","gravity","angular","kepler","fusion","radiation","relativity"] else "machines"
		counts["all"]+=1
		counts[family]+=1
		if research_category in ["all",family]: options.append(item)
	segments(card,[["all","Tout   %d" % counts["all"]],["machines","Machines   %d" % counts["machines"]],["physics","Lois physiques   %d" % counts["physics"]]],research_category,30,102,440,44,open_lab,15)
	research_buttons.clear()
	if options.is_empty():
		icon(card,"lab",537,270,DIM,2.)
		paragraph(card,"Aucune feuille à étudier ici pour l’instant.\nConstruis, fabrique et lance de nouveaux objets : d’autres recherches arriveront sur le bureau.",315,350,500,120,18).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		refresh()
		return
	research_sheet=clampi(research_sheet,0,options.size()-1)
	var scroll:=ScrollContainer.new()
	put(card,scroll,30,160,440,494)
	scroll.mouse_filter=MOUSE_FILTER_STOP
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var list:=Control.new()
	list.custom_minimum_size=Vector2(426,options.size()*68)
	scroll.add_child(list)
	for i in options.size():
		var option:Array=options[i]
		var row:=tile(list,0,i*68,426,61,pick_sheet.bind(i),i==research_sheet,13)
		row.mouse_filter=MOUSE_FILTER_PASS
		icon(row,sheet_icon(option[0]),14,16,MINT if i==research_sheet else MUTED,1.)
		var title:=label(row,option[1],56,7,352,26,16,WHITE,true)
		title.clip_text=true
		research_buttons.append([null,option[2],label(row,"",56,33,352,20,14,MUTED)])
	scroll.set_deferred("scroll_vertical",maxi(0,(research_sheet-5)*68))
	# La feuille reste en papier : c'est elle que l'on étudie.
	var item:Array=options[research_sheet]
	panel(card,498,108,602,548,Color("b9b3a2"),CLEAR,10)
	var page:=panel(card,494,102,602,548,Color("fbf7eb"),Color("d9d3c1"),10)
	var ink:=Color("27383c")
	label(page,"ARCHE   /   DOSSIER DE RECHERCHE",28,20,540,22,13,Color("6c8184"),true)
	var heading:=paragraph(page,item[1],28,46,546,64,25 if str(item[1]).length()<34 else 21,ink)
	heading.add_theme_font_override("font",heavy)
	heading.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	panel(page,28,116,546,1,Color("c9c6b6"),CLEAR,0)
	var drawing=preload("lab_schematic.gd").new()
	drawing.configure(item[0])
	put(page,drawing,28,132,330,222)
	paragraph(page,research_description(item[0]),378,132,196,222,16,Color("44595c"))
	var cost:float=state.laboratory_cost(item[2])
	var cost_text: String=("%.1f" % cost).replace(".",",").rstrip("0").rstrip(",") if cost<100. else number(cost)
	label(page,"Coût",28,374,120,26,15,Color("6c8184"),true)
	label(page,cost_text+" matière",150,374,424,26,19,ink,true,2)
	var bar:=gauge(page,28,408,546,10.)
	var remaining_label:=label(page,"",28,424,546,24,15,Color("6c8184"))
	var confirm=action(page,"Étudier cette feuille",28,466,366,56,study_technology.bind(item[0],item[2]),true,19)
	dress(confirm,Color("1f7f83"),Color("2a9a9e"),CLEAR,Color("ffffff"),13)
	confirm.add_theme_stylebox_override("disabled",box(Color("dcd9cb"),Color("c9c6b6"),13))
	confirm.add_theme_color_override("font_disabled_color",Color("7d8a89"))
	var chosen:bool=state.comfort.get("goal","")==item[0]
	var keep:=action(page,"Suivie" if chosen else "Suivre",406,466,168,56,func(): follow("" if chosen else item[0]); laboratory(),false,17)
	dress(keep,Color("ece6d6") if not chosen else Color("d9e9e6"),Color("f5f0e2"),Color("c9c6b6"),ink,13)
	icon(keep,"pin",14,14,Color("a57a2c"),1.)
	research_buttons.append([confirm,item[2],remaining_label,bar])
	refresh()

func pick_sheet(index:int):
	research_sheet=index
	laboratory()

func sheet_icon(key:String)->String:
	if key.begins_with("collector") or key=="click": return "collector"
	if key.begins_with("forge") or key=="foundry": return "foundry"
	if key.begins_with("auto"): return "automates"
	return {"archives":"atlas","pole:industry":"walk","gravity":"orbit","kepler":"orbit","inertia":"launch","angular":"orbit","fusion":"atom","radiation":"bang","relativity":"eye"}.get(key,"layers")

func refresh_laboratory():
	for row in research_buttons:
		var cost:float=state.laboratory_cost(row[1])
		var enough:bool=state.stock>=cost
		if row[0]==null:
			row[2].text="Finançable dès maintenant" if enough else "%s matière" % number(ceil(cost))
			row[2].add_theme_color_override("font_color",MINT if enough else MUTED)
		else:
			row[0].disabled=not enough
			row[3].set_value(state.stock/maxf(1.,cost),Color("2a9a9e") if enough else Color("c08a36"))
			row[2].text="Tu peux l’étudier maintenant" if enough else "Encore %s matière   ·   %s" % [number(ceil(cost-state.stock)),dock.delay(dock.wait_for(cost))]

func research_description(key:String)->String:
	match key:
		"inertia": return "Étudier la conservation du mouvement d’un corps libre dans le vide."
		"gravity": return "Mesurer l’attraction entre des masses et prévoir les trajectoires liées ou libres."
		"angular": return "Étudier la rotation et la conservation du moment cinétique."
		"kepler": return "Calculer la période, le périastre et l’excentricité des orbites."
		"fusion": return "Déterminer les conditions de fusion au cœur des étoiles."
		"radiation": return "Étudier le transfert de quantité de mouvement par la lumière."
		"relativity": return "Étudier la courbure de l’espace-temps près des corps compacts."
		_: return "Valide ce plan pour rendre sa construction accessible à l’emplacement correspondant dans l’Arche."

func laboratory_samples():
	var card=modal("samples","Microscope",true,960.,560.,"eye","Le corps le plus avancé que tu as envoyé")
	var kind:=-1
	for i in range(0,state.credited.size()):
		if state.credited[i]!="0": kind=i
	if kind<0:
		paragraph(card,"La platine est vide. Envoie ton premier objet pour analyser un échantillon.",180,240,600,80,20).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		return
	medallion(card,kind,34,116,390)
	label(card,C.NAMES[kind],460,122,460,44,28,WHITE,true)
	label(card,"Ø %s   ·   %s envoyés" % [Astro.length_text(Astro.diameter(kind)),C.compact(state.credited[kind])],460,166,460,26,16,MINT)
	paragraph(card,Atlas.entry(C.NAMES[kind]).body,460,210,464,220,18,Color("d5dcda"))
	if state.built.has("archives"):
		action(card,"Lire la fiche dans l’Atlas",460,452,300,54,read_entry.bind(C.NAMES[kind]),true)

func physics_for_forge(kind:int)->bool:
	if kind==7: return state.researched.has("fusion") or state.known_foundry>=7
	if kind==13: return state.researched.has("relativity") or state.known_foundry>=13
	return true

func study_technology(key:String,cost:float):
	if key=="click":
		if state.click_rank>=10 or state.known_click_rank!=state.click_rank: return
		if not state.study("click:"+str(state.click_rank),cost): return
		state.known_click_rank+=1
	elif state.study(key,cost):
		if key.begins_with("collector:"): state.known_collector=state.level+1
		elif key.begins_with("forge:"): state.known_foundry=int(key.get_slice(":",1))
		elif key=="inertia":
			state.atlas.append("Loi d’inertie")
			space.rocks.motion_epoch=space.rocks.navigation.time
			notify_science("Loi d’inertie","Les corps peuvent désormais poursuivre une trajectoire libre.")
		elif key=="angular":
			state.atlas.append("Conservation du moment cinétique")
			notify_science("Conservation du moment cinétique","Les corps tournent sur eux-mêmes et conservent leur rotation en l’absence de couple extérieur.")
		elif key=="kepler":
			state.atlas.append("Lois de Kepler")
			notify_science("Lois de Kepler","Les trajectoires liées peuvent former des ellipses, dont la vitesse augmente près du corps central.")
		elif key in ["fusion","radiation","relativity"]:
			var names:Dictionary={"fusion":"Fusion nucléaire stellaire","radiation":"Pression de radiation","relativity":"Relativité générale"}
			state.atlas.append(names[key])
			notify_science(names[key],Atlas.entry(names[key]).body)
		elif key=="gravity":
			state.atlas.append("Gravitation universelle")
			notify_science("Gravitation universelle","Les corps massifs attirent les corps proches. Une orbite requiert une vitesse compatible avec la gravité.")
	else: return
	play(660)
	if key=="pole:industry":
		close_dialog()
		announce("Pôle industriel ouvert","Le corridor est accessible. Découvre les nouvelles machines au laboratoire.")
	elif key.begins_with("collector:") or key=="click":
		close_dialog()
		announce("Plan découvert","Tourne-toi vers le Collecteur pour construire cette amélioration.")
	elif key.begins_with("forge:") or key in ["foundry","archives","automates"] or key.begins_with("auto:"):
		close_dialog()
		var target:="Fonderie" if key.begins_with("forge:") or key=="foundry" else ("Archives" if key=="archives" else "Automates")
		announce("Plan découvert","La machine "+target+" peut être construite à son emplacement.")
	else: laboratory()
	save()

func install_click_amplifier():
	var cost:float=state.click_upgrade_price(state.click_rank)*.5
	if state.stock<cost:
		announce("Amplificateur", "Construire pour %s matière." % number(cost))
		return
	state.stock-=cost
	state.factory_wallet=minf(state.factory_wallet,state.stock)
	state.click_rank+=1
	space.animate_station(1)
	refresh()
	save()

func build_station(key:String,id:int,cost:float)->bool:
	if state.built.has(key): return true
	if state.build_technology(key,cost):
		space.animate_station(id)
		play(660)
		save()
	else: announce("Plan de construction","Construire pour %s matière." % number(cost))
	return false

func refresh():
	if intro or is_instance_valid(menu): return
	for part in [dock,tally]: part.visible=dialog==""
	if dialog=="ledger" and is_instance_valid(ledger): ledger.update()
	if dialog=="map" and is_instance_valid(universe_map): universe_map.update()
	if dialog=="observe" and is_instance_valid(observatory): observatory.update()
	if is_instance_valid(purse): purse.text=number(state.stock)
	if dialog=="map" and is_instance_valid(universe_map): universe_map.update_status(number(state.stock)+" matière",state.progress_text)
	var collect := "MAX"
	var maxed := state.level>=C.PRICE.size()
	var locked := not state.solved.has(0)
	if not maxed:
		collect = "ATOME REQUIS" if locked else number(ceil(state.collector_build_price()))
	if state.known_click_rank>state.click_rank: collect="AMPLIFICATEUR"
	var forge_caption := "FABRIQUER"
	if state.construction>=0:
		forge_caption = "ENVOYER" if state.remaining<=0. else "%d %%" % floori(100.*clampf(1.-state.remaining/maxf(.001,state.construction_total),0.,1.))
	var running:=0
	for enabled in state.factory_enabled:
		if enabled: running+=1
	var texts := ["+"+number(state.click_amount())+" / CLIC",collect,"%d ACTIFS" % running,
		"PRÊT" if state.can_reset() else "OPTIONNEL","%d PAGES" % archive_entries().size(),
		"NIVEAU 1" if state.level==0 else forge_caption]
	texts.append("RECHERCHE")
	var ready := [true,not maxed and not locked and state.stock>=state.collector_build_price(),state.level>0,state.can_reset(),true,state.level>0,true]
	space.update_research_icons(state.research_rank(true)+state.click_rank,state.research_rank(false)+state.click_rank)
	space.update_unlocks(state)
	if dialog=="":
		tally.refresh()
		dock.refresh()
	watch_alerts()
	space.rocks.set_gravity_population(state.bodies)
	space.rocks.enable_physics(state.researched.has("inertia"),state.researched.has("gravity"),state.researched.has("kepler"),state.researched.has("angular"),state.researched.has("radiation"))
	space.update_factories(state.factory_ranks,state.factory_enabled)
	space.works.update(state,archive_entries().size())
	for i in space.STATION_IDS:
		var machine = space.machines[i]
		machine.active = ready[i]
		if machine.caption.text!=texts[i]: machine.caption.text = texts[i]
	if dialog=="research":
		refresh_laboratory()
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
			if state.remaining<=0.: text = C.NAMES[state.construction]+"   ·   Clique sur la machine pour lancer"
		if text=="":
			match space.focus:
				0: text = "Matière    ·    Maintiens le clic pour produire" if state.solved.has(0) else "Créer ton premier atome"
				1:
					if state.level==C.MODULE.size(): text = "Collecteur    ·    Niveau maximal"
					elif not state.solved.has(0): text = "Crée ton premier atome"
					else: text = "Acheter    ·    "+state.MODULES[state.level]+"    /    "+number(ceil(state.collector_build_price()))+" matière"
				2: text = "Automates    ·    Installer et gérer la production continue"
				3: text = "Big Bang    ·    Examiner le prochain cycle"
				4: text = "Archives    ·    Relire les découvertes"
				5: text = "Fonderie    ·    Fabriquer et lancer" if state.level>0 else "Fonderie verrouillée    ·    Active le collecteur"
				6: text = "Bureau    ·    Consulter les plans"
				60: text = "Feuilles de physique    ·    Étudier les lois"
				61: text = "Microscope    ·    Examiner un échantillon"
				62: text = "Lampe de bureau    ·    Interrupteur"
				space.BENCH: text = "S’asseoir face à l’univers"
				_:
					if state.level==0 and state.stock>=50: text = "Construis le collecteur à droite de Matière" if state.known_collector>0 else "Découvre le collecteur au laboratoire, à l’arrière de l’Arche"
					elif state.level==0 and state.stock<50 and helper>0: text = "Maintiens le clic sur Matière pour collecter 50 unités"
					elif not state.solved.has(0) and helper>0: text = "Crée ton premier atome"
					elif state.finished():
						if helper>0 and space.rocks.spotlight<0: text = "Ton univers est complet    ·    O pour l’observer, F pour chercher un astre"
					elif state.level==C.MODULE.size() and helper>0: text = "Fonderie    ·    Complète les objectifs de lancement"
		if text=="" and space.seated: text = "Espace pour te lever    ·    F pour chercher un astre"
		if text=="" and looking and state.produced==0 and state.solved.has(0) and space.focus<0:
			text = "ZQSD : marcher  ·  Maj : courir  ·  Espace : sauter  ·  Glisse : regarder"
		elif text=="" and state.level==0 and state.stock>=50 and space.focus!=1:
			text = "Construis le collecteur à droite de Matière" if state.known_collector>0 else "Découvre le collecteur au laboratoire, à l’arrière de l’Arche"
		elif text=="" and state.level==0 and absf(space.yaw-51.)<18 and state.stock<50:
			text = "Maintiens le clic sur Matière pour collecter 50 unités"
		elif text=="" and state.level==1 and state.bodies[0]=="0" and helper>0 and space.focus!=5:
			text = "Découvre la Fonderie au laboratoire. B pour revenir à la baie."
		elif not state.solved.has(0) and helper>0:
			text = "Crée ton premier atome"
	hint.visible = text!="" and (in_flight>0. or state.construction>=0 or helper>0 or space.focus>=0 or state.produced==0 or space.seated)
	if caption.text!=text: show_caption(text)

# La bulle d'aide épouse son texte, sous le bandeau de recherche s'il est ouvert.
func show_caption(text:String,subtitles:=false):
	caption.text=text
	var width:=minf(900. if subtitles else 660.,heavy.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+44.)
	hint.size=Vector2(width,46)
	hint.position=Vector2(720.-width*.5,756. if subtitles else (104. if signs.family>=0 else 30.))
	caption.size=Vector2(width-20.,44)

func use_machine(id:int):
	if id<0 or dialog!="" or intro: return
	if id in [2,4,5] and not state.researched.has("pole:industry"): return
	looking = false
	if id==space.BENCH:
		var spot:Array=space.bench_under(origin)
		if not spot.is_empty(): space.sit(spot[0],spot[1])
		refresh()
		return
	match id:
		0: harvest_click()
		1:
			if state.known_click_rank>state.click_rank: install_click_amplifier()
			elif state.known_collector>state.level: upgrade()
			else: open_lab("machines")
		2:
			if build_station("automates",2,150.): factory_panel()
			else: announce("Automates verrouillés","Active le premier collecteur pour installer une machine.")
		3:
			if state.big_bang_discovered: big_bang()
		4:
			if build_station("archives",4,25.): atlas()
		6: open_lab("machines")
		60: open_lab("physics")
		61: laboratory_samples()
		62: space.toggle_lab_lamp()
		5:
			if not build_station("foundry",5,20.): return
			if state.known_foundry>state.foundry_rank:
				var rank:int=state.foundry_rank+1
				if state.stock<C.COST[rank]*.05: return
				state.stock-=C.COST[rank]*.05
				state.factory_wallet=minf(state.factory_wallet,state.stock)
				state.foundry_rank=rank
				space.animate_station(5)
				save()
			if state.construction>=0:
				if state.remaining<=0.: build_or_launch(state.construction)
				else: space.face_station(5)
			elif state.level>0: forge()
			else: announce("Fonderie verrouillée","Récolte 50 unités sur Matière, puis clique sur le Collecteur pour activer la fonderie.")

func default_family()->int:
	if state.construction>=0: return state.construction
	var best:=0
	for i in C.NAMES.size():
		if i<=state.foundry_rank and state.category_unlocked(i) and state.missing(i)!="0": best=i
	return best

# Les 18 familles d'un coup d'œil, communes à la Fonderie et aux Automates.
func family_board(card:Control,choice:int,callback:Callable)->Array:
	var tiles:Array=[]
	for i in C.NAMES.size():
		var btn:=tile(card,28+(i%6)*124,100+floori(i/6.)*172,117,165,callback.bind(i),i==choice,15)
		var round:=medallion(btn,i,21,10,75)
		var title:=paragraph(btn,C.NAMES[i],4,87,109,43,14,WHITE)
		title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		tiles.append({"button":btn,"round":round,"title":title,"note":label(btn,"",3,132,111,22,13,MUTED,true,1)})
	return tiles

func choose_family(i:int):
	forge_choice=i
	if dialog=="factory": factory_panel()
	else: forge()

func choose_lot(size:int):
	lot=size
	if dialog!="forge": return
	build_lots()
	refresh_forge()

func build_lots():
	var holder:Control=forge_sheet.lots
	clear(holder)
	segments(holder,state.LOTS.map(func(size): return [size,"Max" if size==0 else "× %d" % size]),lot,0,0,372,44,choose_lot,16)

func forge():
	if forge_choice<0: forge_choice=default_family()
	var i:=forge_choice
	var card = modal("forge","Fonderie",true,1200.,712.,"foundry","Choisis un astre, une quantité, puis fabrique")
	forge_tiles=family_board(card,i,choose_family)
	forge_sheet={}
	var x:=800.
	var window:=panel(card,x,100,372,196,Color("050910"),DIM,16)
	window.clip_children=CanvasItem.CLIP_CHILDREN_AND_DRAW
	var viewer:SubViewportContainer=preload("close_observation.gd").new()
	viewer.size=Vector2(372,196)
	window.add_child(viewer)
	var slot:int=space.rocks.launch_counts.get(i,0)
	viewer.build(space.rocks,i,0,slot)
	viewer.zoom(.92)
	label(card,C.NAMES[i],x,304,372,34,24,WHITE,true)
	var historic:=Landmarks.title(i,slot)
	label(card,"Le prochain sera "+historic if historic!="" else "Voici le prochain : chaque exemplaire est unique",x,337,372,22,14,MINT)
	var facts:=[["Diamètre",Astro.length_text(Astro.diameter(i))],["Valeur de lancement","× "+C.compact(C.launch_value(i))]]
	for k in 2:
		label(card,facts[k][0],x+k*186,366,180,18,13,MUTED)
		label(card,facts[k][1],x+k*186,383,180,24,16,WHITE,true)
	forge_sheet.count=label(card,"",x,414,372,22,14,MUTED)
	forge_sheet.count.mouse_filter=MOUSE_FILTER_STOP
	forge_sheet.count.tooltip_text=state.credited[i]+" / "+C.TARGETS[i]
	forge_sheet.quota=gauge(card,x,440,372,7.,0.,BRASS)
	forge_sheet.lots=put(card,Control.new(),x,460,372,44)
	build_lots()
	forge_sheet.price=label(card,"",x,510,372,24,15,WHITE,false,1)
	launch_button=action(card,"",x,540,372,60,build_or_launch.bind(i),true,21)
	forge_sheet.work=gauge(card,x,606,372,5.)
	panel(card,28,628,1144,1,DIM,CLEAR,0)
	forge_sheet.campaign=label(card,"",30,642,760,46,15,MUTED)
	var automates:=action(card,"Aller aux Automates",980,644,192,42,go_to_automates,false,15)
	automates.disabled=not state.built.has("automates")
	refresh()

func refresh_forge():
	for k in forge_tiles.size():
		var cell:Dictionary=forge_tiles[k]
		var known:bool=k<=state.foundry_rank and state.category_unlocked(k)
		var building:bool=state.construction==k
		set_medallion(cell.round,known or state.credited[k]!="0",maxf(.003,1.-state.remaining/maxf(.001,state.construction_total)) if building else 0.)
		cell.title.add_theme_color_override("font_color",WHITE if known else Color("7d8c90"))
		var note:=amount(state.credited[k])+(" envoyés" if state.credited[k].length()<6 else "")
		var tint:=MUTED
		if building:
			note="À lancer" if state.remaining<=0. else dock.delay(state.remaining)
			tint=BRASS if state.remaining<=0. else MINT
		elif state.missing(k)=="0":
			note="Terminé"
			tint=BRASS
		elif not known:
			note="Niveau %d" % C.UNLOCK[k] if state.level<C.UNLOCK[k] else ("Plan requis" if k>state.foundry_rank and state.category_unlocked(k) else "Prérequis")
			tint=Color("7d8c90")
		elif state.credited[k]=="0":
			note="Nouveau"
			tint=MINT
		if cell.note.text!=note:
			cell.note.text=note
			cell.note.add_theme_color_override("font_color",tint)
	var i:=forge_choice
	var btn:Button=launch_button
	var ready_lot:=state.lot_size(i,lot)
	var qty:=ready_lot
	if state.construction==i: qty=state.batch
	elif qty=="0": qty=state.lot_request(i,maxi(1,lot))
	if qty=="0": qty="1"
	forge_sheet.count.text="%s envoyés sur %s" % [C.compact(state.credited[i]),C.compact(C.TARGETS[i])]
	forge_sheet.quota.set_value(magnitude(state.credited[i],C.TARGETS[i]))
	forge_sheet.price.text="%s   ·   %s matière   ·   %s" % [counted(qty,i),number(float(qty)*C.COST[i]),dock.delay(state.construction_duration(i,qty))]
	var done:=state.missing(i)=="0"
	forge_sheet.work.set_value(1.-state.remaining/maxf(.001,state.construction_total) if state.construction==i else 0.)
	if state.construction==i:
		btn.text="Lancer" if state.remaining<=0 else "%.1f s" % state.remaining
		btn.disabled=state.remaining>0
	else:
		btn.text="Terminé" if done else (("Fabriquer" if qty=="1" else "Fabriquer "+C.compact(qty)) if state.category_unlocked(i) else ("Niveau "+str(C.UNLOCK[i]) if state.level<C.UNLOCK[i] else "Prérequis"))
		btn.disabled=done or state.construction>=0 or ready_lot=="0" or i>state.foundry_rank
		if i>state.foundry_rank and not done: btn.text="Plan requis"
		elif not done and ready_lot=="0" and state.category_unlocked(i) and state.construction<0:
			btn.text="Manque "+number(maxf(1.,ceil(float(qty)*C.COST[i]-state.stock)))
	if not done and state.construction!=i:
		if i>0 and C.less(state.credited[i-1],C.PREVIOUS_REQUIRED[i]): forge_sheet.price.text="Lance d’abord %s" % counted(C.PREVIOUS_REQUIRED[i],i-1)
		elif state.level<C.UNLOCK[i]: forge_sheet.price.text="Collecteur de niveau %d nécessaire" % C.UNLOCK[i]
		elif i>state.foundry_rank: forge_sheet.price.text="Étudie son plan au laboratoire"
		elif state.construction>=0: forge_sheet.price.text="La fonderie termine d’abord : "+counted(state.batch,state.construction)
	forge_sheet.campaign.text="Campagne   ·   %s objets sur %s   ·   %s" % [C.compact(state.sent),C.compact(state.total),state.progress_text]

func go_to_automates():
	close_dialog()
	space.travel_to(2)

func factory_panel():
	if forge_choice<0: forge_choice=default_family()
	var i:=forge_choice
	var card=modal("factory","Automates",true,1200.,712.,"automates","Chaque automate fabrique et lance sa famille en continu")
	forge_tiles=family_board(card,i,choose_family)
	factory_sheet={}
	var x:=800.
	panel(card,x,100,372,516,Color("0c1316"),DIM,16)
	factory_sheet.round=medallion(card,i,x+106,116,160)
	label(card,C.NAMES[i],x+16,286,340,36,24,WHITE,true,1)
	factory_sheet.rank=pips(card,x+116,330,140,5,state.factory_ranks[i],12.)
	factory_sheet.status=label(card,"",x+16,350,340,26,16,MINT,true,1)
	factory_sheet.order=paragraph(card,"",x+24,380,324,44,15,MUTED)
	factory_sheet.order.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	factory_sheet.effect=paragraph(card,"",x+24,428,324,44,14,MUTED)
	factory_sheet.effect.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	factory_sheet.buy=action(card,"",x+16,478,340,58,buy_factory.bind(i),true,17)
	factory_sheet.toggle=action(card,"",x+16,546,340,52,toggle_factory.bind(i),false,17)
	panel(card,28,628,1144,1,DIM,CLEAR,0)
	label(card,"Part de matière confiée aux automates",30,644,310,42,15,MUTED)
	segments(card,[[.4,"40 %"],[.7,"70 %"],[1.,"100 %"]],state.factory_share,346,644,270,42,set_factory_share,15)
	factory_sheet.footer=label(card,"",636,644,330,42,15,WHITE)
	action(card,"Tout relancer",984,644,188,42,toggle_all_factories.bind(true),false,15)
	refresh()

func refresh_factories():
	for k in forge_tiles.size():
		var cell:Dictionary=forge_tiles[k]
		var installed:int=state.factory_ranks[k]
		var on:bool=state.factory_enabled[k]
		var order:Dictionary=state.factory_orders[k]
		set_medallion(cell.round,installed>0,maxf(.003,1.-float(order.remaining)/maxf(.001,float(order.total))) if on and not order.is_empty() else 0.,MINT,MINT if on else BRASS)
		var note:="Niveau %d%s" % [installed,"" if on else "  ·  pause"] if installed>0 else ("À installer" if factory_obstacle(k)=="" else "Verrouillé")
		if cell.note.text!=note:
			cell.note.text=note
			cell.note.add_theme_color_override("font_color",MINT if on else (BRASS if installed>0 or note=="À installer" else Color("7d8c90")))
			cell.title.add_theme_color_override("font_color",WHITE if installed>0 or note=="À installer" else Color("7d8c90"))
	var i:=forge_choice
	var rank:int=state.factory_ranks[i]
	var enabled:bool=state.factory_enabled[i]
	var current:Dictionary=state.factory_orders[i]
	set_medallion(factory_sheet.round,rank>0,maxf(.003,1.-float(current.remaining)/maxf(.001,float(current.total))) if not current.is_empty() else 0.,MINT,MINT if enabled else BRASS)
	factory_sheet.rank.set_filled(rank)
	factory_sheet.status.text="Pas encore installé" if rank==0 else "Niveau %d sur 5   ·   %s" % [rank,"en marche" if enabled else "en pause"]
	factory_sheet.status.add_theme_color_override("font_color",MINT if enabled else MUTED)
	factory_sheet.order.text="Objectif atteint pour cette famille" if state.missing(i)=="0" else ("Attend de la matière" if enabled else "Aucune production en cours")
	if not current.is_empty(): factory_sheet.order.text="%s en fabrication, encore %s" % [counted(current.quantity,i),dock.delay(current.remaining)]
	var obstacle:=factory_obstacle(i)
	factory_sheet.effect.text=obstacle if obstacle!="" and rank<5 else ("Vitesse × %s au niveau suivant" % ("%.2f" % ((1.+.65*rank)/(1.+.65*maxi(0,rank-1)))).replace(".",",") if rank>0 and rank<5 else "")
	factory_sheet.effect.add_theme_color_override("font_color",GOLD if obstacle!="" else MUTED)
	factory_sheet.buy.text="Niveau maximal" if rank>=5 else "%s   ·   %s" % ["Installer" if rank==0 else "Améliorer",number(state.factory_price(i))]
	factory_sheet.buy.disabled=obstacle!="" or rank>=5 or state.stock<state.factory_price(i)
	factory_sheet.toggle.text="Mettre en pause" if enabled else "Démarrer"
	factory_sheet.toggle.disabled=rank==0 or state.missing(i)=="0"
	var active:=0
	for on in state.factory_enabled:
		if on: active+=1
	factory_sheet.footer.text="%d en marche   ·   %s disponible" % [active,number(minf(state.stock,state.factory_wallet))]

# Ce qui empêche encore d'installer ou d'améliorer cet automate.
func factory_obstacle(i:int)->String:
	var rank:int=state.factory_ranks[i]
	if state.missing(i)=="0": return "Cette famille est complète"
	if state.level<C.UNLOCK[i]: return "Collecteur de niveau %d nécessaire" % C.UNLOCK[i]
	if not state.category_unlocked(i): return "Lance d’abord %s" % counted(C.PREVIOUS_REQUIRED[i],i-1)
	if i>state.foundry_rank: return "Construis d’abord son plan à la Fonderie"
	if not state.automation_eligible(i): return "Lance d’abord %d objets à la main" % state.AUTO_REQUIRED[i]
	if rank<5 and not state.researched.has("auto:%d:%d" % [i,rank]): return "Plan à étudier au laboratoire"
	return ""

func buy_factory(i:int):
	if state.built.has("automates") and i<=state.foundry_rank and state.researched.has("auto:%d:%d" % [i,state.factory_ranks[i]]) and state.buy_factory(i):
		play(540)
		space.animate_station(2)
		save()
	refresh_factories()

func toggle_factory(i:int):
	state.toggle_factory(i)
	save()
	if dialog=="factory": refresh_factories()
	else: refresh()

func process_factory_launches():
	if state.factory_events.is_empty(): return
	for event in state.factory_events:
		var kind:int=event.kind
		var quantity:String=event.quantity
		space.rocks.register_factory_batch(kind,quantity)
		tally.report(kind,quantity,true)
		var name_of_body:String=C.NAMES[kind]
		if not state.atlas.has(name_of_body):
			state.atlas.append(name_of_body)
			notify_science("Découverte · "+name_of_body,note(name_of_body))
	state.factory_events.clear()
	# Automatic batches are committed together by the periodic save. A large
	# sky layout must not be serialized for every consecutive machine cycle.

# Chaque arrivée se voit : éclat discret pour un automate ; pour un envoi du
# joueur, la caméra se tourne vers les nouveaux astres.
func process_arrivals():
	for entry in space.rocks.arrivals:
		if entry.automatic: signs.glint(entry)
		elif watching_salvo and space.salvo.has(entry):
			watching_salvo=false
			var middle:=Vector3.ZERO
			for body in space.salvo.slice(0,space.IN_SIGHT): middle+=body.direction
			if dialog=="" and not dragging: space.look_at_sky(middle)
	space.rocks.arrivals.clear()
	for entry in space.rocks.delivered: signs.glint(entry)
	space.rocks.delivered.clear()

func idle_look()->bool:
	return dialog=="" and not dragging and hold<=0. and Time.get_ticks_msec()-last_touch>2500

func reveal(key:String,body:String)->bool:
	if state.atlas.has(key): return false
	state.atlas.append(key)
	var reward:float=state.rate()*20.
	state.earn(reward)
	notify_science(key,body+"\n+"+number(reward)+" matière")
	return true

# Les fins de vie des étoiles se voient dans le ciel ; la première de chaque
# sorte tourne le regard vers elle si le joueur ne fait rien d'autre.
func process_stellar_events():
	if space.rocks.stellar_events.is_empty(): return
	var stellar=StellarLife
	for event in space.rocks.stellar_events:
		var fresh:bool=reveal(stellar.discovery(event.kind,event.phase),stellar.explanation(event.kind,event.phase))
		var entry:Dictionary=event.entry
		var shown:bool=space.rocks.stellar_show.has_show(entry)
		# Au plus une annonce toutes les 40 s, sauf pour une première.
		var tell:bool=fresh or (sky_news_wait<=0. and shown)
		if event.kind==7 or entry.get("merged",false): continue
		if event.kind==10 and event.phase==2:
			var count:=int(state.comfort.get("supernovae",0))+1
			state.comfort["supernovae"]=count
			if count==3: reveal("Poussière d’étoiles",stellar.LEGACY["Poussière d’étoiles"].body)
			var note:="Une étoile massive vient d’exploser"
			if supernova_wait<=0.:
				# Récolte d'éléments lourds : modeste, et au plus une fois par minute.
				supernova_wait=60.
				var gift:float=state.rate()*5.
				state.earn(gift)
				note="Éléments lourds récupérés   ·   +%s" % number(gift)
			if tell:
				signs.herald(entry,"Supernova",note)
				play(130)
		elif event.phase==2 and tell: signs.herald(entry,"Nébuleuse planétaire","Une étoile rejette son enveloppe")
		elif event.phase==1 and fresh: signs.herald(entry,"Supergéante" if event.kind==10 else "Géante rouge","Elle a épuisé l’hydrogène de son cœur")
		elif event.phase==3 and event.kind==10:
			var key:String=stellar.legacy(event.kind,entry.slot)
			reveal(key,stellar.LEGACY[key].body)
		if tell and event.phase==2: sky_news_wait=40.
		if fresh and event.phase<3 and idle_look(): space.look_at_sky(entry.direction)
	space.rocks.stellar_events.clear()
	save()

func harvest_click():
	if not state.solved.has(0):
		return
	state.click()
	space.pulse = 1
	space.works.pulse_click()
	play(330+30*(state.clicks.size()%5))
	discover("Particule initiale")
	missions.tell("recolte")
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
		state.built["collector"]=true
		space.animate_station(1)
		play(660)
		discover(state.MODULES[state.level-1])
		helper = 8.
		refresh()
		save()
	else:
		announce(state.MODULES[state.level],"Il te manque "+number(ceil(state.collector_build_price()-state.stock))+" unités de matière.")

func build_or_launch(i):
	if state.construction==i:
		var launched_quantity:String=state.batch
		var previous_count:String=state.credited[i]
		if state.launch()==i:
			close_dialog()
			space.face_launch()
			space.update_fabrication(-1,0.,0.,0.)
			var entry=space.launch_body(i,state.sound,launched_quantity)
			tally.report(i,launched_quantity,false)
			signs.celebrate(space.salvo,i,launched_quantity)
			watching_salvo=true
			last_launched=i
			last_distance=entry.distance_m
			in_flight = maxf(in_flight,space.rocks.launch_duration(i)-space.launcher.shots[-1].age)
			var name_of_body:String = state.BODIES[i]
			if not state.atlas.has(name_of_body):
				state.atlas.append(name_of_body)
				notify_science("Premier lancement · "+name_of_body,note(name_of_body))
			if previous_count=="0":
				var historic:String=Landmarks.NAMES[i]
				notify_science(historic,Landmarks.history(historic))
			if i==6 and C.less(previous_count,"2") and not C.less(state.credited[i],"2"):
				notify_science(Landmarks.SECOND_GIANT,Landmarks.history(Landmarks.SECOND_GIANT))
	elif state.build(i,lot):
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
		observatory.exit_close()
		observatory.hide()
		observatory=null
		space.set_observation(false)
	clear(overlay)
	dialog = ""
	clicked = -1
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	timed_label = null
	hold = 0
	dragging = false
	refresh()

func modal(key,title,closable:=true,width:=870.,height:=650.,glyph:="",subtitle:=""):
	close_dialog()
	clear(notice)
	dock.close()
	dialog = key
	var shade := panel(overlay,0,0,1440,880,Color("04080ab8"),CLEAR,0)
	shade.mouse_filter = MOUSE_FILTER_STOP
	var card := screen(overlay,720.-width*.5,440.-height*.5,width,height,9,24,1.)
	var left:=36.
	if glyph!="":
		var disc:=panel(card,28,20,50,50,TILE_UP,CLEAR,25)
		icon(disc,glyph,9,9,MINT,1.15)
		left=94.
	if subtitle=="": label(card,title,left,18,width-150,56,29,WHITE,true)
	else:
		label(card,title,left,14,480,36,27,WHITE,true)
		label(card,subtitle,left,49,width-420,24,15,MUTED)
	if state.challenge.is_empty() and closable: icon_action(card,"close",width-70,22,44,close_dialog,"Fermer   ·   Échap")
	purse=null
	if key in ["forge","factory","research","bang"]:
		purse=label(card,"",width-420,22,330,28,20,MINT,true,2)
		label(card,"matière disponible",width-420,49,330,20,13,MUTED,false,2)
	panel(card,24,87,width-48,1,DIM,CLEAR,0)
	hint.hide()
	for part in [dock,tally]: part.hide()
	return card

func next_puzzle(_automatic:bool=true) -> int:
	for i in Research.SEQUENCE:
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
	var card = modal("offer","Nouvelle expérience",true,680.,430.,"atom","Facultative : elle reviendra si tu la reportes")
	icon(card,"atom",298,112,MINT,3.)
	label(card,Research.NAMES[i],30,210,620,46,26,WHITE,true,1)
	label(card,reward_text(i),30,262,620,36,18,MINT,true,1)
	action(card,"Plus tard",36,344,292,56,close_dialog)
	action(card,"Accepter",352,344,292,56,open_puzzle.bind(i),true)

# Expériences E09 à E72 : une paillasse interactive, réglée par experiments.gd.
func open_experiment(i:int):
	puzzle=i
	var item:=Research.experiment(i)
	var card=modal("lab",item.title,true,1020.,780.,"atom",reward_text(i))
	paragraph(card,item.task,40,102,940,58,19,WHITE)
	if not drafts.has(i): drafts[i]=Experiments.blank(item)
	var bench=preload("experiment_view.gd").new()
	bench.configure(item,drafts[i],self)
	put(card,bench,40,168,940,490)
	bench.mouse_filter=MOUSE_FILTER_STOP
	status=label(card,"",40,662,940,30,17,MINT,false,1)
	bench.changed.connect(func():
		status.text=""
		play(520)
	)
	action(card,"Plus tard",40,704,140,52,close_dialog)
	action(card,"Indice",192,704,130,52,show_hint)
	action(card,"Effacer",334,704,130,52,bench.clear_answer)
	action(card,"Valider",760,704,220,52,validate_puzzle,true)

func open_puzzle(i):
	if i>=Research.FIRST_SET:
		open_experiment(i)
		return
	puzzle = i
	var first:bool=i==0 and not state.solved.has(0)
	var card = modal("lab","Créer le premier atome" if first else Research.NAMES[i],not first,870.,650.,"atom","L’hydrogène, point de départ de toute la matière" if first else "Expérience   ·   "+reward_text(i))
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
		status.text = Experiments.advice(Research.experiment(puzzle),drafts[puzzle]) if puzzle>=Research.FIRST_SET else "Essaie encore.   "+Research.HINTS[puzzle]
		status.add_theme_color_override("font_color",GOLD)
		play(148)
		return
	var prize := 0
	if not state.solved.has(puzzle):
		state.solved.append(puzzle)
		prize = state.KNOWLEDGE[puzzle]
		save()
	play(780)
	var card = modal("lab","Premier atome créé" if puzzle==0 else "Expérience réussie",true,870.,650.,"check","Le savoir gagné est permanent")
	if puzzle>=Research.FIRST_SET: medallion(card,Research.experiment(puzzle).art,373,122,124)
	else: icon(card,"atom",387,150,MINT,3.3)
	label(card,Research.NAMES[puzzle],45,268,780,49,26,WHITE,true,1)
	var body := paragraph(card,Research.NOTES[puzzle],92,340,686,132,20)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label(card,reward_text(puzzle) if prize>0 else "Expérience déjà réussie",40,479,790,41,20,MINT,true,1)
	space.update_research_icons(state.research_rank(true)+state.click_rank,state.research_rank(false)+state.click_rank)
	space.update_unlocks(state)
	space.rocks.enable_physics(state.researched.has("inertia"),state.researched.has("gravity"),state.researched.has("kepler"),state.researched.has("angular"),state.researched.has("radiation"))
	action(card,"Continuer",325,554,220,55,close_dialog,true)
	state.puzzle_wait = state.FIRST_INVITATION if puzzle==0 else maxf(state.puzzle_wait,state.INVITATION_INTERVAL)
	save()

func archive_entries()->Array:
	var names:=state.atlas.duplicate()
	for i in state.credited.size():
		if state.credited[i]!="0": names.append(Landmarks.NAMES[i])
	if not C.less(state.credited[6],"2"): names.append(Landmarks.SECOND_GIANT)
	for i in state.solved:
		if not names.has(Research.NAMES[int(i)]): names.append(Research.NAMES[int(i)])
	return names

func atlas():
	close_dialog()
	clear(notice)
	dialog="atlas"
	hint.hide()
	for part in [dock,tally]: part.hide()
	panel(overlay,0,0,1440,880,Color("04080ab8"),CLEAR,0).mouse_filter=MOUSE_FILTER_STOP
	var entries:=archive_entries()
	var last_spread:=maxi(0,2*floori((entries.size()-1)/2.))
	archive_page=clampi(archive_page,0,last_spread)
	# Couverture sombre sertie d’émail, comme les pupitres.
	var book:=screen(overlay,132,44,1176,792,6,20,1.)
	icon(book,"atlas",48,13,BRASS,1.)
	label(book,"Atlas de l’Arche",86,10,430,36,19,WHITE,true)
	icon_action(book,"close",1088,10,38,close_dialog,"Fermer   ·   Échap")
	for j in 4:
		panel(book,16+j*2,56+j*2,1144-j*4,676,Color("bcb7a5").lerp(Color("f0eadc"),j/4.),Color("c7c1af"),9)
	var left:=panel(book,25,58,559,668,Color("fbf8ef"),Color("d9d4c6"),6)
	var right:=panel(book,592,58,559,668,Color("fbf8ef"),Color("d9d4c6"),6)
	panel(book,582,60,11,662,Color("dad4c3"),CLEAR,2)
	panel(book,586,61,3,661,Color("9e9a8b"),CLEAR,1)
	for j in 2:
		var page:Panel=left if j==0 else right
		var index:=archive_page+j
		if index<entries.size(): create_archive_page(page,entries[index],index+1,entries.size())
		else:
			label(page,"À découvrir",30,250,499,52,28,Color("5f7777"),true,1)
			paragraph(page,"Les prochaines découvertes apparaîtront ici au fil de ta reconstruction.",70,320,419,100,20,Color("5f7777")).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		page.modulate.a=.72
		page.pivot_offset=Vector2(page.size.x if j==0 else 0.,page.size.y*.5)
		page.scale.x=.94
		var turn:=create_tween().set_parallel(true)
		turn.tween_property(page,"modulate:a",1.,.23)
		turn.tween_property(page,"scale:x",1.,.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	action(book,"Pages précédentes",48,742,210,38,flip_archive.bind(-1),false,15).disabled=archive_page==0
	label(book,"%d – %d sur %d pages" % [mini(archive_page+1,entries.size()),mini(archive_page+2,entries.size()),entries.size()],385,742,405,38,16,WHITE,true,1)
	action(book,"Pages suivantes",918,742,210,38,flip_archive.bind(1),false,15).disabled=archive_page+2>=entries.size()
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
	label(page,"%02d" % index,435,634,95,24,14,muted,true,2)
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
	if not state.big_bang_discovered: return
	var card = modal("bang","Big Bang",true,1120.,690.,"bang","Facultatif. Il recommence l’univers et te rend plus fort")
	card.name="Bang"
	# Colonne de gauche : ce que ce cycle rapporterait.
	bang_sheet={}
	panel(card,28,106,480,196,TILE,CLEAR,16)
	bang_sheet.gain=label(card,"",50,118,436,70,46,BRASS,true)
	label(card,"à gagner si tu déclenches maintenant",52,184,430,22,15,MUTED)
	bang_sheet.gauge=gauge(card,52,222,432,10.,0.,BRASS)
	bang_sheet.value=label(card,"",52,240,432,24,15,WHITE)
	bang_sheet.power=label(card,"",52,266,432,24,15,MINT,true)
	for column in 2:
		var x:=28.+column*244.
		panel(card,x,316,236,206,TILE,CLEAR,16)
		label(card,["Tu gardes","Tu recommences"][column],x+18,328,200,26,17,[MINT,GOLD][column],true)
		paragraph(card,["Objets déjà comptés\nPlans et lois étudiés\nPages de l’Atlas\nPoints et bonus","Matière et collecteur\nMachines à reconstruire\nAutomates installés\nCiel visible"][column],x+18,362,204,150,16,WHITE)
	status=paragraph(card,"",30,536,476,44,15,MUTED)
	var btn=action(card,"Déclencher le Big Bang",28,590,480,68,reset_universe,true,21)
	dress(btn,LACQUER,Color("de5042"),CLEAR,Color("fff5ee"),16)
	btn.name="Reset"
	# Colonne de droite : les bonus permanents.
	label(card,"Bonus permanents",540,104,300,32,19,WHITE,true)
	label(card,"%d point%s à dépenser" % [state.points,"s" if state.points>1 else ""],800,104,290,32,17,BRASS if state.points>0 else MUTED,true,2)
	var effects:=["+5 % de production par niveau","+12 % par clic et par niveau","Fabrication 10 % plus rapide par niveau","Automates 10 % plus rapides par niveau","Recherches moins chères de 13 % par niveau"]
	var glyphs:=["collector","atom","foundry","automates","lab"]
	for i in state.PRESTIGE_NAMES.size():
		var rank:int=state.prestige_ranks[i]
		var y:=146.+i*103.
		panel(card,540,y,552,95,TILE,CLEAR,15)
		icon(card,glyphs[i],558,y+31,MINT,1.15)
		label(card,state.PRESTIGE_NAMES[i],606,y+10,180,28,18,WHITE,true)
		label(card,effects[i],606,y+37,330,22,14,MUTED)
		pips(card,602,y+66,110,5,rank,11.)
		var open_now:bool=state.can_prestige(i)
		var price:String="%d points" % state.prestige_price(i)
		if rank>=5: price="Maximum"
		var buy:=action(card,price,940,y+14,136,42,purchase_prestige.bind(i),open_now,16)
		buy.disabled=not open_now
		if rank<5 and not open_now:
			var need:="Encore %d point%s" % [state.prestige_price(i)-state.points,"s" if state.prestige_price(i)-state.points>1 else ""]
			if state.bangs<rank+1: need="Après %d Big Bang" % (rank+1)
			elif state.prestige_earned<(rank+1)*5: need="%d points gagnés requis" % ((rank+1)*5)
			label(card,need,850,y+60,226,22,13,GOLD,false,2)
	update_bang()
	refresh()

func purchase_prestige(i:int):
	if state.buy_prestige(i): save()
	big_bang()

func factor(value:float)->String:
	return ("%.1f" % value).replace(".",",") if value<100. else number(value)

func update_bang():
	if bang_sheet.is_empty(): return
	bang_sheet.gain.text="+%d points" % state.gain()
	bang_sheet.gauge.set_value(float(state.cycle_value)/maxf(1.,float(state.next_point())))
	bang_sheet.value.text="Valeur lancée : %s   ·   prochain point à %s" % [C.compact(state.cycle_value),C.compact(state.next_point())]
	bang_sheet.power.text="Production de base   × %s   →   × %s" % [number(state.multiplier()),number(state.multiplier()*3.)]
	var text := ""
	if state.bangs>=8: text = "Huit renaissances accomplies : c’est le maximum."
	elif state.finished(): text = "Ta campagne est terminée."
	elif state.sealed>0: text = "Récupère d’abord ton stock hors ligne, dans les réglages."
	elif state.construction!=-1: text = "Lance d’abord le corps en fabrication."
	elif not state.can_reset(): text = "Disponible à partir d’une valeur lancée de %s." % C.compact(state.threshold())
	else: text = "Rien ne presse : chaque lancement de plus augmente le gain."
	if state.maturity()>1. and not state.finished(): text="Univers mûr : production × %s. Un Big Bang remet cette maturité à zéro." % factor(state.maturity())
	status.text = text
	overlay.get_node("Bang/Reset").disabled = not state.can_reset()

const Finale=preload("res://finale.gd")
const Credits=preload("res://credits.gd")
var finale:Control
var fresh_universe:=false
var horizon_bodies:Array=[]
var sky_begins:=false # Le premier objet du cycle vient d'être lancé. # Le ciel se lève doucement juste après le film.

# Après le film, le ciel montre l'univers entier. Un univers achevé ne connaît
# plus de Big Bang : ce ciel est donc définitif.
func update_horizon():
	var horizon=space.rocks.horizon
	horizon.camera=space.camera
	var whole:bool=state.finished() and state.comfort.has("finale_seen") and state.bodies[16]!="0"
	if horizon_bodies!=state.bodies or horizon.complete!=whole or not horizon.active:
		horizon_bodies=state.bodies.duplicate()
		# Le ciel complet se lève du noir au retour du film.
		if whole and fresh_universe and horizon.active and not horizon.complete:
			horizon.sleep()
			state.comfort.erase("sky_turn")
		horizon.grow(state.bodies,C.TARGETS,whole)
	if not horizon.awakened(): horizon.sleep()
	elif not horizon.active and dialog!="win" and not intro:
		horizon.wake(state.comfort,space.rocks.navigation.heading(),not (whole and fresh_universe) and not sky_begins,state.bangs)
	sky_begins=state.sent=="0" or not horizon.awakened()
	horizon.zoom=space.observation_zoom if space.observing else 1.
	space.rocks.magnification=horizon.zoom
	horizon.searching=space.rocks.spotlight>=0

# Le dernier lancement se regarde jusqu'au bout avant que le film commence.
func victory():
	close_dialog()
	clear(notice)
	science_queue.clear()
	dock.close()
	stop_finding()
	dialog="win"
	for part in [dock,tally]: part.hide()
	hint.hide()
	finale=Finale.new()
	finale.portraits=portraits
	put(overlay,finale,0,0,1440,880)
	finale.build(self)
	space.hide()
	state.comfort["finale_seen"]=true
	fresh_universe=true
	space.rocks.horizon.prepare()
	save()

func refine():
	if state.points<=0: return
	state.points -= 1
	state.refining += 1
	save()
	big_bang()

func reset_universe():
	if not state.reset_cycle(): return
	play(110)
	stop_finding()
	passages.finish()
	space.explode()
	close_dialog()
	discover("Big Bang")
	save()

func settings():
	if not state.challenge.is_empty(): return
	var card = modal("settings","Réglages",true,1080.,620.,"settings","MATIÈRE   ·   Arche "+str(ProjectSettings.get_setting("application/config/version")).get_slice(".",0)+"."+str(ProjectSettings.get_setting("application/config/version")).get_slice(".",1))
	var rows:=[
		["Son",[[0,"Coupé"],[1,"Doux"],[2,"Normal"]],0 if not state.sound else 1 if state.comfort.has("quiet") else 2,set_volume],
		["Affichage",[[true,"Plein écran"],[false,"Fenêtre"]],get_window().mode==Window.MODE_FULLSCREEN,func(value): if value!=(get_window().mode==Window.MODE_FULLSCREEN): toggle_screen(); settings()],
		["Graphismes",[[false,"Fluides"],[true,"Détaillés"]],state.graphics_detail,func(value): if value!=state.graphics_detail: toggle_graphics()],
		["Éclairs",[[false,"Normaux"],[true,"Adoucis"]],state.comfort.has("soft_flashes"),func(value): choose("soft_flashes",value); apply_comfort(); settings()],
		["Vitesse de test",[[false,"Normale"],[true,"× 30"]],state.fast,func(value): if value!=state.fast: settings_speed()]]
	for i in rows.size():
		var y:=102.+i*56.
		panel(card,28,y,500,50,TILE,CLEAR,14)
		label(card,rows[i][0],48,y,180,50,17,WHITE,true)
		segments(card,rows[i][1],rows[i][2],258,y+6,256,38,rows[i][3],15)
	paragraph(card,"« Adoucis » atténue les flashs. « × 30 » sert seulement aux essais.",32,384,492,42,14)
	var sealed:=action(card,"Récupérer le stock hors ligne   ·   "+number(state.sealed) if state.sealed>0 else "Aucun stock hors ligne",28,432,500,46,offline,state.sealed>0,16)
	sealed.disabled=state.sealed==0
	var extras:=[["Revoir la traversée",begin_intro],["Crédits",show_credits]]
	if state.finished(): extras.insert(1,["Revoir la fin",victory])
	var wide:=(500.-(extras.size()-1)*8.)/extras.size()
	for i in extras.size(): action(card,extras[i][0],28.+i*(wide+8.),488,wide,46,extras[i][1],false,15)
	action(card,"Reprendre la mission",28,550,500,52,close_dialog,true,18)
	# Aide-mémoire du clavier.
	panel(card,552,108,500,494,TILE,CLEAR,16)
	label(card,"Commandes",574,118,300,32,18,WHITE,true)
	var keys:=[[["Z","Q","S","D"],"Marcher"],[["Maj"],"Courir en marchant"],[["Espace"],"Sauter, ou te lever d’un banc"],[["E"],"T’asseoir sur le banc le plus proche"],[["1","…","7"],"Petites actions d’une machine"],[["F"],"Chercher une famille d’astres"],[["O"],"Observatoire"],[["M"],"Carte de l’univers"],[["L"],"Registre des lancements"],[["Tab"],"Regarder la machine suivante"],[["Échap"],"Fermer, ou ouvrir les réglages"]]
	for i in keys.size():
		var y:=160.+i*39.
		var x:=574.
		for key in keys[i][0]:
			var w:=maxf(32.,18.+heavy.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)
			keycap(card,key,x,y,w,31.)
			x+=w+5.
		label(card,keys[i][1],742,y-1,296,31,15,Color("d3dbd9"))

func apply_graphics():
	space.rocks.detail_limit=700 if state.graphics_detail else 400
	get_viewport().msaa_3d=Viewport.MSAA_2X if state.graphics_detail else Viewport.MSAA_DISABLED

func toggle_graphics():
	state.graphics_detail=not state.graphics_detail
	apply_graphics()
	save()
	settings()

func set_volume(level:int):
	state.sound=level>0
	if level==1: state.comfort["quiet"]=true
	elif level==2: state.comfort.erase("quiet")
	apply_comfort()
	save()
	settings()
	play(523)

func choose(key:String,enabled:bool):
	if enabled: state.comfort[key]=true
	else: state.comfort.erase(key)
	save()

# Réglages de confort enregistrés avec la partie.
func apply_comfort():
	AudioServer.set_bus_volume_db(0,-14. if state.comfort.has("quiet") else 0.)
	space.rocks.stellar_show.softness=.28 if state.comfort.has("soft_flashes") else 1.

func show_credits():
	var sheet:=Credits.new()
	sheet.portraits=portraits
	add_child(sheet)
	sheet.build()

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
	var card = modal("offline","Stock hors ligne",true,870.,630.,"bell","Produit pendant ton absence")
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
	observatory.portraits=portraits
	observatory.game=self
	observatory.build(space,close_dialog)
	if signs.family>=0: observatory.set_family(signs.family)
	hint.hide()
	for part in [dock,tally]: part.hide()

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
	universe_map.portraits=portraits
	universe_map.focus_kind=signs.family
	universe_map.build(space.rocks,state,close_dialog,focus_from_map)
	refresh()
	hint.hide()
	for part in [dock,tally]: part.hide()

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
	ledger.portraits=portraits
	ledger.build(state,close_dialog,find_family)
	hint.hide()
	for part in [dock,tally]: part.hide()

func focus_from_map(entry:Dictionary):
	close_dialog()
	toggle_observatory()
	if is_instance_valid(observatory): observatory.select(entry)

func observation_input(event,key:bool):
	if key:
		match event.keycode:
			KEY_ESCAPE,KEY_B,KEY_O: close_dialog()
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
			if event.pressed and event.position.y>104. and event.position.y<600.:
				dragging=true
				moved=false
				origin=event.position
			elif not event.pressed and dragging:
				dragging=false
				if not moved and event.button_index==MOUSE_BUTTON_LEFT:
					if is_instance_valid(observatory.close_view): observatory.click_close(event.position)
					else: observatory.aim_at(event.position)
	elif event is InputEventMouseMotion and not dragging: observatory.hover(event.position)
	elif event is InputEventMouseMotion and dragging:
		if moved or origin.distance_to(event.position)>4.:
			moved=true
			if is_instance_valid(observatory.close_view):
				observatory.close_view.orbit(event.relative)
			else:
				observatory.release()
				space.turn(-event.relative.x*.175/space.observation_zoom,event.relative.y*.12/space.observation_zoom)
	elif event is InputEventMagnifyGesture:
		observatory.zoom_by(event.factor)
	elif event is InputEventPanGesture:
		if is_instance_valid(observatory.close_view):
			observatory.close_view.orbit(event.delta*14.)
		else:
			observatory.release()
			space.turn(event.delta.x*2.7/space.observation_zoom,event.delta.y*1.35/space.observation_zoom)

func _input(event):
	var key:bool = event is InputEventKey and event.pressed and not event.echo
	if key or event is InputEventMouseButton: last_touch=Time.get_ticks_msec()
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
	if key and event.keycode==KEY_F and dialog in ["","observe"] and not intro:
		toggle_finder()
		get_viewport().set_input_as_handled()
		return
	if dialog=="observe":
		observation_input(event,key)
		return
	if dialog=="" and key and event.keycode==KEY_O:
		toggle_observatory()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not dragging:
		if not intro and interface_covers(event.position): return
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
		elif dock.opened>=0: dock.close()
		elif signs.family>=0: stop_finding()
		else: settings()
		get_viewport().set_input_as_handled()
		return
	if dialog!="": return
	if key and event.physical_keycode>=KEY_1 and event.physical_keycode<=KEY_7:
		var rank:int=event.physical_keycode-KEY_1
		if rank<dock.shown.size(): dock.toggle(dock.shown[rank])
		get_viewport().set_input_as_handled()
		return
	if key and event.keycode==KEY_E:
		if space.seated: space.stand_up()
		else:
			var angle:float=space.bench_angle(space.player_position,1.3)
			if angle!=INF and absf(space.player_position.x)>2.: space.sit(angle,space.player_position.x>0.)
		refresh()
		get_viewport().set_input_as_handled()
		return
	if key and event.keycode==KEY_SPACE:
		space.jump()
		get_viewport().set_input_as_handled()
		return
	if key and event.keycode in [KEY_TAB,KEY_B]:
		looking = false
		if event.keycode==KEY_B: space.face_station(-1)
		else:
			var best := 361.
			var goal_id := 0
			for i in space.STATION_IDS:
				if not space.machines[i].base.visible: continue
				var difference:float = fposmod((space.station_heading(i)-space.yaw)*(-1 if event.shift_pressed else 1),360.)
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
				dock.close()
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
			watching_salvo=false
			space.turn(-event.relative.x*.175,event.relative.y*.12)
	if event is InputEventPanGesture:
		looking = false
		space.turn(event.delta.x*2.7,event.delta.y*1.35)

func observe_body(point:Vector2):
	if passages.catch(point): return
	if not space.through_glass(space.camera.project_ray_normal(point)): return
	var choice:Array=space.rocks.choose(point,space.camera)
	var object:Dictionary=choice[0]
	if object.is_empty(): return
	var ratio:float=object.diameter_m/Astro.SHIP_M
	var relative_size := ("%.3f" % ratio).rstrip("0").rstrip(".").replace(".",",") if ratio<1000. else number(ratio)
	announce(object.landmark if object.get("landmark","")!="" else C.NAMES[object.kind],"Diamètre : "+Astro.length_text(object.diameter_m)+"\nDistance : "+Astro.length_text(object.distance_m)+"\n"+relative_size+" × la longueur d’Arche (24 m).")
	toast_time=9.

func cockpit_input(dt):
	if dialog!="":
		space.focus = -1
		return
	var dx := int(Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_LEFT))
	var dy := int(Input.is_key_pressed(KEY_UP))-int(Input.is_key_pressed(KEY_DOWN))
	if dx!=0 or dy!=0:
		space.turn(dx*dt*94.,dy*dt*58.)
		watching_salvo=false
		looking = false
		clicked = -1
		hold = 0
	var walk_input:=Vector2(float(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A))),float(int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))))
	if not walk_input.is_zero_approx():
		space.walk(walk_input,dt,Input.is_key_pressed(KEY_SHIFT))
		looking=false
		clicked=-1
		hold=0
	var pointer:=get_global_mouse_position()
	var id:int = -1 if interface_covers(pointer) else space.hit(pointer)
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
	if state.finished() and not state.comfort.has("finale_seen") and dialog=="" and in_flight<=0. and state.milestone_events.is_empty() and state.challenge.is_empty(): victory()
	if state.solved.has(0) and dialog!="lab" and dialog!="offer" and dialog!="offline":
		state.puzzle_wait=maxf(0.,state.puzzle_wait-dt)
	if dialog=="" and not dragging and in_flight<=0 and state.puzzle_wait<=0 and state.credited[0]!="0":
		var next := next_puzzle(true)
		if next>=0: offer_puzzle(next)
	update_horizon()
	helper -= dt
	in_flight -= dt
	cockpit_input(dt)
	state.advance(dt)
	if not state.big_bang_discovered and state.level>=6 and state.can_reset() and dialog=="" and in_flight<=0:
		state.big_bang_discovered=true
		announce("Transmission de l’Arche","Regarde à l’arrière du vaisseau. Un bouton rouge vient d’être activé : le Big Bang.")
	if state.maturity()>1. and not state.finished() and not state.comfort.has("mature_told") and dialog=="" and in_flight<=0:
		state.comfort["mature_told"]=true
		announce("Ton univers mûrit","Sans nouveau Big Bang, il se densifie : ta production augmente à mesure que tu le peuples. Un Big Bang remettrait cette maturité à zéro.")
	if not state.milestone_events.is_empty() and dialog=="" and in_flight<=0:
		var kind:int=state.milestone_events.pop_front()
		var card=modal("milestone","Population reconstruite",true,780.,520.,"check","Cette famille est complète")
		medallion(card,kind,300,104,180,true,1.,BRASS)
		label(card,PLURALS[kind],40,294,700,44,30,WHITE,true,1)
		label(card,C.compact(C.TARGETS[kind])+" envoyés",40,338,700,30,19,MINT,true,1)
		paragraph(card,"Récompense : deux minutes de production et +5 % sur la collecte de base.",90,378,600,50,17).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		action(card,"Continuer",240,440,300,56,close_dialog,true)
		card.modulate.a=0.
		create_tween().tween_property(card,"modulate:a",1.,.6)
	process_factory_launches()
	process_arrivals()
	process_stellar_events()
	missions.step(dt)
	passages.step(dt)
	supernova_wait=maxf(0.,supernova_wait-dt)
	sky_news_wait=maxf(0.,sky_news_wait-dt)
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
