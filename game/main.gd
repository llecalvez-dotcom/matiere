extends "res://interface.gd"

const Landmarks=preload("landmarks.gd")
const Research = preload("res://research.gd")
const Experiments = preload("res://experiments.gd")
const StellarLife = preload("res://stellar.gd")
const StellarShow = preload("res://stellar_show.gd")
const INFO = {
	"Particule initiale":"La matière ordinaire est constituée d’atomes et d’ions. Dans cet atelier, une unité de matière sert à mesurer ton budget de fabrication.",
	"Collecteur initial":"On peut recueillir des grains de poussière dans l’espace. La sonde Stardust en a capturé dans un matériau très léger appelé aérogel.",
	"Condensation":"Dans un disque de gaz et de poussière, le refroidissement permet à certaines substances de passer de la vapeur à l’état solide.",
	"Extraction rocheuse":"Les astéroïdes rocheux contiennent notamment des silicates. Certains renferment aussi du fer et du nickel.",
	"Réseau de collecteurs":"Les débris en orbite peuvent provenir de collisions entre petits corps. Le réseau représente les installations qui les récupèrent.",
	"Débris":"Les collisions entre astéroïdes produisent des fragments de toutes tailles. Certains deviennent des météores lumineux en traversant l’atmosphère terrestre.",
	"Astéroïde":"Ces petits corps sont des vestiges de la formation des planètes. La sonde OSIRIS-REx a rapporté sur Terre des échantillons de Bennu.",
	"Big Bang":"L’Univers s’est dilaté à partir d’un état très chaud et dense. Dans le jeu, chaque renaissance repart de zéro, avec des bonus permanents et une production triplée."
}
const C = preload("campaign.gd")
const Astro = preload("astronomy.gd")
const Plates=preload("plates.gd")
const Atlas = preload("atlas_data.gd")
const Chronicle=preload("chronicle.gd") # Première partie du livre : l'histoire du monde.
const Folio=preload("folio.gd")
const SAVE_PATH="user://arche-19.json"
var dock:Control
var tally:Control
var signs:Control
var gaze:Control # Regard à la souris et point de visée.
var missions:Control # Carnet de bord, dans le bandeau du haut.
var passages:Node3D # Astres qui frôlent l'Arche.
var threats:Node3D # Rencontres dangereuses.
var duties:Node3D # Tâches de bord : toujours quelque chose à faire.
var alert:Control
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
var reader:Control # Le livre ouvert, vu de près.
var archive_chapter := 0
var research_sheet:=0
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
var last_rank:=-1
var last_rank_time:=-10000
var choir               # Voix de l'univers et cloches (choir.gd).
var hush:=0.            # Tant qu'il dure, rien ne s'affiche par-dessus le ciel.
var whisper:=["",0.]    # Phrase seule, dite après le premier tir : [texte, secondes].
var landings:Array=[]   # Envois en vol : ce qui sera annoncé à leur arrivée.
var cards_wait:=0.      # Les cartes laissent d'abord voir l'astre arriver.
var novas:Array=[]      # Étoiles qui s'effondrent : l'éclair, puis son nom.
var completing:Array=[] # Famille qui vient d'être complète : [famille, secondes].

func _ready():
	Engine.max_fps = 60
	preload("map_cosmos.gd").begin()
	get_window().min_size = Vector2i(900,550)
	state.load_game(save_path)
	restore_drafts()
	if state.recovered=="secours": science_queue.append(["Sauvegarde réparée","Ta dernière sauvegarde était illisible. L’Arche a repris la copie de secours, prise au lancement précédent."])
	elif state.recovered=="perdue": science_queue.append(["Sauvegarde illisible","Impossible de lire ta sauvegarde. Elle est conservée à côté de la nouvelle, avec le suffixe « .abimee »."])
	elif state.recovered=="récente": science_queue.append(["Sauvegarde plus récente","Ta partie vient d’une version plus récente du jeu. Mets-le à jour : l’original est conservé avec le suffixe « .recente »."])
	if state.lapsed: science_queue.append(["Stock hors ligne dissipé","Le délai pour identifier les isotopes s’est écoulé pendant ton absence."])
	if state.comfort.has("finale_running"):
		for key in ["finale_running","finale_seen"]: state.comfort.erase(key)
		state.comfort["finale_again"]=true
	if state.researched.has("foundry") or state.researched.has("automates") or state.researched.has("archives"):
		state.researched["pole:industry"]=true
	theme=tip_theme()
	add_child(space)
	fit_screen()
	get_viewport().size_changed.connect(fit_screen)
	apply_graphics()
	apply_comfort()
	# Jamais pendant un essai lancé par un script.
	if state.comfort.has("fullscreen") and DisplayServer.get_name()!="headless" and get_tree().get_script()==null: get_window().mode=Window.MODE_FULLSCREEN
	space.rocks.restore_navigation(state.navigation_state)
	var cabin:Array=state.navigation_state.get("cabin_position",[-4.35,0.])
	space.industry_open=state.researched.has("pole:industry")
	space.player_position=space.limit_position(Vector3(cabin[0],0.,cabin[1]))
	space.update_camera()
	add_child(score)
	# Impacts, tirs et alarme peuvent se cumuler : le limiteur évite la saturation.
	if AudioServer.get_bus_effect_count(0)==0: AudioServer.add_bus_effect(0,AudioEffectHardLimiter.new())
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
	claim_save()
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
	Frame.cover(intro_shade)
	feats = preload("challenges.gd").new(self)
	signs = preload("signs.gd").new()
	tally = preload("tally.gd").new()
	dock = preload("dock.gd").new()
	gaze = preload("gaze.gd").new()
	put(hud,gaze,0,0,1440,880)
	gaze.build(self)
	for part in [signs,tally,dock]:
		part.portraits = portraits
		put(hud,part,0,0,1440,880)
		part.build(self)
	missions = tally.missions
	passages = preload("passages.gd").new()
	space.add_child(passages)
	passages.build(self)
	duties = preload("duties.gd").new()
	space.add_child(duties)
	duties.build(self)
	choir = preload("choir.gd").new()
	add_child(choir)
	choir.build(self)
	space.launcher.fired.connect(func(weight:float,share:float):
		if not space.observing: space.jolt=maxf(space.jolt,lerpf(.04,.20,weight)*share*(.5 if state.comfort.has("soft_flashes") else 1.)))
	alert = preload("alert.gd").new()
	alert.portraits = portraits
	put(hud,alert,0,0,1440,880)
	alert.build(self)
	threats = preload("threats.gd").new()
	space.add_child(threats)
	threats.build(self)
	space.threats = threats
	space.shell.show_collection(state.comfort.get("studied",{}),portraits,false)
	hint = screen(hud,470,30,500,42,21)
	caption = label(hint,"",10,0,480,41,15,WHITE,false,1)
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
	feats.count("filtre")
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
			if key=="collector": announce("Collecteur à construire","Tu as assez de matière pour finir le niveau %d. Va le construire sur place." % (state.level+1))
			else: announce("Feuille prête à étudier",goal[1]+"\nÉtudie-la au laboratoire.")
	if state.comfort.get("bang",false):
		var gain:int=state.gain()
		if alerted.has("bang") and gain>int(alerted["bang"]): announce("Un point de plus","Un Big Bang te rapporterait maintenant %d points." % gain)
		alerted["bang"]=gain

# ---- Retrouver une famille dans le ciel ----

func toggle_finder():
	if intro or dialog not in ["","observe"]: return
	if dialog=="observe":
		observatory.toggle_desk() # Les 18 familles sont dans les instruments.
		return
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
	return alert.covers(point) or dock.covers(point) or tally.covers(point) or signs.covers(point)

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
	lever=0.
	pulled=false
	score.pitch_scale=1.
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
	if score_fade!=null: score_fade.kill()
	score.volume_db=0.
	score.play()

## Au bord de la faille, le temps retient son souffle : c'est le joueur qui engage
## l'Arche. Sans geste de sa part, elle part seule au bout de huit secondes.
const BRINK:=11.
var lever:=0.
var pulled:=false
func brink(dt:float)->float:
	if pulled or elapsed<BRINK: return dt
	lever+=dt
	space.alert_level=1. # Ses voyants clignotent.
	if score.playing: score.pitch_scale=move_toward(score.pitch_scale,.15,dt*1.6)
	if lever>8.: pull_lever()
	return dt*.06

func pull_lever():
	pulled=true
	lever=0.
	score.pitch_scale=1.
	space.alert_level=0.
	space.swing_lever(true)
	space.jolt=.10 if state.comfort.has("soft_flashes") else .20
	play(98)

func transmission(t:float):
	space.cinema(t)
	hint.visible = t<15. or t>17.9
	if lever>0.: show_caption("Tire le levier pour traverser    ·    Clique ou appuie sur Espace",true)
	elif t<3.85: show_caption("Un signal inconnu vient de l’extérieur de notre univers.",true)
	elif t<7.7: show_caption("Les galaxies s’éteignent une à une. Le front de destruction nous rattrape.",true)
	elif t<11.85 and not pulled: show_caption("Une faille vient de s’ouvrir. C’est notre seule issue.",true)
	elif t<15.: show_caption("Propulsion engagée. Traversée de la faille.",true)
	elif t>17.9: show_caption("Aucun signal. Aucune matière. Pour survivre, il faut créer un nouvel univers.",true)
	if t>=22.5: enter_ship()

var score_fade:Tween
func enter_ship():
	if score.playing: # Passer la traversée n'interrompt pas le grondement net.
		score_fade=create_tween()
		score_fade.tween_property(score,"volume_db",-50.,.7)
		score_fade.tween_callback(score.stop)
	intro = false
	playing = false
	state.arrived = true
	space.cinema(-1.)
	space.turn(-space.yaw,-7.-space.pitch)
	if beginning() and state.produced==0.:
		# Premier regard : la sphère de Matière, sombre, devant la baie vide.
		space.player_position=space.POLE_HOME+Vector3(.9,0.,1.2)
		space.turn(-14.,1.)
	intro_shade.hide()
	credit.hide()
	skip.hide()
	helper = 12.
	looking = true
	refresh()
	if not state.challenge.is_empty() or state.sealed > 0: offline()
	elif not state.solved.has(0):
		if skip_menu: open_puzzle(0)
		else: # Le temps de voir l'Arche vide avant la première fenêtre.
			get_tree().create_timer(2.4).timeout.connect(func(): if dialog=="" and not intro and not state.solved.has(0): open_puzzle(0))
	save()

func snapshot_layout():
	state.visual_layout=space.rocks.save_layout()
	state.navigation_state=space.rocks.navigation.encode()
	state.navigation_state["motion_epoch"]=space.rocks.motion_epoch
	state.navigation_state["cabin_position"]=[space.player_position.x,space.player_position.z]

# L'écriture est retentée sans cesse, mais le message ne couvre pas toutes les annonces.
var warned:=-INF
func save_failed(title:="Sauvegarde impossible",text:="Vérifie l’espace disponible sur le disque."):
	var now:=Time.get_ticks_msec()
	if now-warned<60000.: return
	warned=now
	announce(title,text)

# Deux fenêtres du jeu ouvertes s'effaceraient l'une l'autre : la dernière lancée signe
# un petit fichier, et seule celle qui l'a signé enregistre.
const CLAIM:=".session"
var claim:=""
var guard_save:=false
func claim_save():
	claim=""
	if save_path!=SAVE_PATH and not guard_save: return
	var mark:="%d-%d" % [OS.get_process_id(),get_instance_id()]
	var file:=FileAccess.open(save_path+CLAIM,FileAccess.WRITE)
	if file==null: return
	file.store_string(mark)
	file.close()
	if FileAccess.get_file_as_string(save_path+CLAIM)==mark: claim=mark

func outdated()->bool:
	if claim=="" or not FileAccess.file_exists(save_path+CLAIM): return false
	var holder:=FileAccess.get_file_as_string(save_path+CLAIM)
	return holder!="" and holder!=claim

func save(force_sync:=false):
	if is_instance_valid(missions): missions.store()
	if is_instance_valid(menu): return
	if outdated():
		save_failed("Partie ouverte ailleurs","Une autre fenêtre du jeu enregistre maintenant ta partie. Ferme celle-ci.")
		return
	if save_thread!=null:
		if not force_sync and save_thread.is_alive():
			pending_save=true
			return
		var ok:bool=save_thread.wait_to_finish()
		save_thread=null
		if not ok: save_failed()
	pending_save=false
	snapshot_layout()
	keep_drafts()
	# Tests and explicitly flushing a close request use synchronous writes.
	if force_sync or (save_path!=SAVE_PATH and not background_save):
		if not state.save_game(save_path): save_failed()
		return
	var snapshot:Dictionary=state.snapshot_save()
	save_thread=Thread.new()
	var result:=save_thread.start(state.persist_snapshot.bind(snapshot,save_path))
	if result!=OK:
		save_thread=null
		if not state.persist_snapshot(snapshot,save_path): save_failed()

# Les réponses commencées suivent la sauvegarde, tant que l'énigme n'est pas réussie.
func keep_drafts():
	var kept:={}
	for i in drafts:
		if state.solved.has(i) or drafts[i]==blank_draft(i): continue
		kept[str(i)]=drafts[i].duplicate()
	if kept.is_empty(): state.comfort.erase("drafts")
	else: state.comfort["drafts"]=kept

func restore_drafts():
	var kept=state.comfort.get("drafts",{})
	if not kept is Dictionary: return
	for key in kept:
		var i:=int(key)
		if i<0 or i>=Research.NAMES.size() or state.solved.has(i) or not kept[key] is Array: continue
		var answer:Array=kept[key]
		if not answer.all(func(v): return v is float or v is int): continue
		var decimal:bool=i>=Research.FIRST_SET and Research.experiment(i).kind=="reglage"
		if not decimal: answer=answer.map(func(v): return int(v)) # JSON rend des décimaux.
		var shape:=blank_draft(i)
		if shape.is_empty() or shape.size()==answer.size(): drafts[i]=answer

func blank_draft(i:int)->Array:
	if i>=Research.FIRST_SET: return Experiments.blank(Research.experiment(i))
	var values:=[]
	if not Research.ORDER_PUZZLES.has(i):
		values.resize(Research.FIELDS[i].size())
		values.fill(0)
	return values

func poll_save():
	if save_thread==null or save_thread.is_alive(): return
	var ok:bool=save_thread.wait_to_finish()
	save_thread=null
	if not ok: save_failed()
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
	if value>=999995000.: return C.scientific(value)
	if value >= 1e6: return ("%.2f M" % (value/1e6)).replace(".",",")
	var digits := str(floori(value))
	var pos := digits.length()-3
	while pos>0:
		digits = digits.insert(pos," ")
		pos -= 3
	return digits

func play(freq: int,volume:=0.):
	if not state.sound: return
	if not tones.has(freq):
		var wave := AudioStreamWAV.new()
		wave.format = AudioStreamWAV.FORMAT_16_BITS
		wave.mix_rate = 22050
		var bytes := PackedByteArray()
		bytes.resize(22050)
		for i in 11025:
			var t := float(i)/22050
			var envelope := minf(1.,t*110.)*exp(-12.*t)*(1.-smoothstep(.42,.5,t))
			bytes.encode_s16(i*2,int(2900.*(sin(t*TAU*freq)+.22*exp(-20.*t)*sin(t*TAU*freq*2.01))*envelope))
		wave.data = bytes
		var player := AudioStreamPlayer.new()
		player.stream = wave
		player.max_polyphony = 3
		add_child(player)
		tones[freq] = player
	tones[freq].volume_db=volume
	tones[freq].play()

func announce(title,body,kind:=-1):
	clear(notice)
	toast_time = 6.0
	var width:=306.
	var left:=74. if kind>=0 else 18.
	var text_h:=minf(210.,text_height(str(body),width-36.,15))
	var tall:=kind>=0 or str(title).length()>28 # Titre sur deux lignes.
	var top:=58. if tall else 46.
	var y:float=missions.bottom()
	var card:=screen(notice,1108,y,width,top+text_h+18.,28)
	if kind>=0: medallion(card,kind,14,9,48)
	var heading:=paragraph(card,title,left,(9. if tall else 13.),width-left-40.,48. if tall else 28.,17 if str(title).length()<26 else 15,SAGE)
	heading.add_theme_font_override("font",heavy)
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	paragraph(card,body,18,top+6.,width-36.,text_h+4.,15,WHITE)
	var leave:=icon_action(card,"close",width-36.,10,26,func(): toast_time=0.; clear(notice),"Fermer")
	leave.get_child(0).scale=Vector2.ONE*.62
	leave.get_child(0).position=Vector2(4.4,4.4)
	notice_area=Rect2(1103,y-5.,width+10.,card.size.y+10.)

## Avant le tout premier lancement, rien ne vient par-dessus le fil conducteur.
func beginning()->bool: return state.credited[0]=="0" and state.bangs==0

func notify_science(title:String,body:String):
	# Tout premier univers : les notes attendent le premier astéroïde, le bandeau suffit.
	if beginning() or state.credited[1]=="0" and state.bangs==0: return
	science_queue.append([title,body])
	show_science()

func show_science():
	if science_queue.is_empty() or notice.get_child_count()>0 or dialog!="" or hush>0. or cards_wait>0.: return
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

## Titre d'une feuille du laboratoire, avant, pendant et après son étude.
func study_title(key:String)->String:
	var parts:=key.split(":")
	match parts[0]:
		"collector": return "Collecteur · Niv. %d" % (int(parts[1])+1)
		"forge": return "Fonderie · "+C.NAMES[int(parts[1])]
		"click": return "Amplificateur · Niv. %d" % (int(parts[1])+1)
		"auto": return "Automate %s · Niv. %d" % [C.NAMES[int(parts[1])],int(parts[2])+1]
	return {"pole:industry":"Pôle industriel · ouverture du corridor","foundry":"Plan de la Fonderie","archives":"Plan de l’Atlas","automates":"Plan des Automates",
		"inertia":"Loi d’inertie","gravity":"Gravitation universelle","angular":"Conservation du moment cinétique","kepler":"Lois de Kepler",
		"fusion":"Fusion nucléaire stellaire","radiation":"Rayonnement et pression de radiation","relativity":"Relativité générale"}.get(key,key)

## Machine où construire ce plan ; -1 pour une loi physique.
func study_place(key:String)->int:
	var head:=key.get_slice(":",0)
	return {"collector":1,"click":1,"forge":5,"foundry":5,"archives":4,"automates":2,"auto":2,"pole":5}.get(head,-1)

func study_result(key:String)->String:
	if key=="pole:industry": return "Le corridor est ouvert."
	var place:=study_place(key)
	if place<0: return "Loi comprise.
Sa page est dans l’Atlas."
	return "Plan prêt : à construire "+{1:"au Collecteur",5:"à la Fonderie",4:"à l’Atlas",2:"aux Automates"}[place]+"."

func laboratory_options()->Array:
	var s:=state
	var keys:Array=[] # [clé, coût]
	var industry:bool=s.researched.has("pole:industry")
	if s.level>=1: keys.append(["pole:industry",100.])
	if s.known_collector<C.MODULE.size() and s.known_collector==s.level: keys.append(["collector:"+str(s.level),s.collector_plan_price()])
	if industry and s.level>=1: keys.append(["foundry",20.])
	if industry and s.credited[0]!="0": keys.append(["archives",25.])
	if industry and s.level>=2 and not C.less(s.credited[0],"10"): keys.append(["automates",150.])
	var next:int=s.known_foundry+1
	if s.built.has("foundry") and s.known_foundry==s.foundry_rank and next<C.NAMES.size() and s.level>=C.UNLOCK[next] and physics_for_forge(next): keys.append(["forge:"+str(next),C.COST[next]*.05])
	if s.level>=1: keys.append(["inertia",30.])
	if s.credited[1]!="0" and s.researched.has("inertia"): keys.append_array([["gravity",300.],["angular",180.]])
	if s.credited[2]!="0" and s.researched.has("gravity"): keys.append(["kepler",1000.])
	if s.level>=10: keys.append(["fusion",C.COST[7]*.02])
	if s.credited[7]!="0": keys.append(["radiation",C.COST[7]*.03])
	if s.level>=18: keys.append(["relativity",C.COST[13]*.02])
	if s.level>=2+s.click_rank*3 and s.click_rank<10 and s.known_click_rank==s.click_rank: keys.append(["click:"+str(s.click_rank),s.click_upgrade_price(s.click_rank)*.5])
	if s.built.has("automates"):
		for i in s.factory_ranks.size():
			if s.factory_ranks[i]<5 and i<=s.foundry_rank and s.automation_eligible(i) and s.missing(i)!="0": keys.append(["auto:%d:%d" % [i,s.factory_ranks[i]],s.factory_price(i)*.1])
	return keys.filter(func(item): return not s.researched.has(item[0]) and not s.studying(item[0])).map(func(item): return [item[0],study_title(item[0]),item[1]])

# Plus aucune feuille ne viendra, même plus tard.
func studied_all(laws_only:=false)->bool:
	var s:=state
	if not s.researched.has_all(LAW_PAGES.keys()): return false
	if laws_only: return true
	return s.known_collector>=C.MODULE.size() and s.known_foundry>=C.NAMES.size()-1 and s.known_click_rank>=10 and s.researched.has_all(["pole:industry","foundry","archives","automates"]) and range(C.NAMES.size()).all(func(i): return s.missing(i)=="0" or s.factory_ranks[i]>=5 or s.researched.has("auto:%d:4" % i))

var desk # Gestes et boutons du bureau (desk.gd), tant que le joueur y est penché.

## Se pencher sur le bureau : les feuilles à étudier y sont posées.
func laboratory():
	arrange_studies()
	if dialog!="research" or not is_instance_valid(desk):
		close_dialog()
		clear(notice)
		dock.close()
		dialog="research"
		hint.hide()
		for part in [dock,tally]: part.hide()
		sync_desk()
		desk=preload("desk.gd").new()
		put(overlay,desk,0,0,1440,880)
		Frame.cover(desk)
		desk.build(self)
		space.lean_over(true)
		if space.papers.fresh: space.papers.scatter()
	sync_desk()
	desk.refresh()
	refresh()

func sheet_option(key:String)->Array:
	for item in laboratory_options(): if item[0]==key: return item
	return []

const LAWS_OF_NATURE:=["inertia","gravity","angular","kepler","fusion","radiation","relativity"]
func sheet_spec(key:String,cost:float,seconds:float)->Dictionary:
	var parts:=key.split(":")
	var facts:={}
	if parts[0]=="forge": facts={"kind":int(parts[1])}
	elif parts[0]=="auto": facts={"kind":int(parts[1]),"rank":int(parts[2])+1}
	var due:float=ceil(state.laboratory_cost(cost)) if cost>=0. else 0.
	return {"key":key,"title":study_title(key),"body":research_description(key),"tag":"LOI DE LA NATURE" if LAWS_OF_NATURE.has(key) else "PLAN","plate":Plates.scene_for(key),"facts":facts,
		"cost":number(due)+" matière" if cost>=0. else "","time":dock.delay(seconds),"ready":cost>=0. and state.stock>=due,"goal":state.comfort.get("goal","")==key}

## Met les feuilles et les cadres du bureau à jour, que le joueur y soit penché ou non.
func sync_desk():
	arrange_studies()
	var options:Array=[]
	for item in laboratory_options(): options.append(sheet_spec(item[0],item[2],state.study_time(item[0])/state.speed()))
	if options.is_empty():
		var over:=studied_all()
		options.append({"key":"note","title":"Tu as tout étudié" if over else "Plus rien à étudier pour l’instant","tag":"NOTE","plate":"end_0" if over else "end_0b","cost":"","time":"","ready":false,"goal":false,
			"body":"Toutes les lois et tous les plans sont connus. L’Atlas les garde pour toi." if over else "De nouveaux envois amèneront d’autres feuilles sur ce bureau."})
	var places:Array=[]
	for place in study_places:
		var key:String=place.get("key","")
		if key=="":
			places.append({"key":"","done":false,"progress":0.,"note":"CADRE LIBRE"})
			continue
		var progress:=1.
		var note:="TERMINÉE"
		var length:=state.study_time(key)
		for item in state.studies:
			if item.key!=key or place.done: continue
			length=item.total
			progress=clampf(1.-float(item.remaining)/maxf(.001,float(item.total)),0.,.999)
			note="ENCORE "+dock.delay(float(item.remaining)/state.speed()).to_upper()
		places.append({"key":key,"done":place.done,"progress":progress,"note":note,"spec":sheet_spec(key,-1.,length)})
	space.papers.sync(options,places)

func pick_sheet(index:int):
	if not is_instance_valid(desk): return
	var keys:Array=space.papers.order
	if index>=0 and index<keys.size(): desk.take(keys[index])

func sheet_icon(key:String)->String:
	if key.begins_with("collector") or key.begins_with("click"): return "collector"
	if key.begins_with("forge") or key=="foundry": return "foundry"
	if key.begins_with("auto"): return "automates"
	return {"archives":"atlas","pole:industry":"walk","gravity":"orbit","kepler":"orbit","inertia":"launch","angular":"orbit","fusion":"atom","radiation":"bang","relativity":"eye"}.get(key,"layers")

func research_description(key:String)->String:
	match key:
		"inertia": return "Étudier la conservation du mouvement d’un corps libre dans le vide."
		"gravity": return "Mesurer l’attraction entre des masses et prévoir les trajectoires liées ou libres."
		"angular": return "Étudier la rotation et la conservation du moment cinétique."
		"archives": return "Construire un lutrin pour le livre emporté de l’Ancien Monde. Il contient toute l’histoire du monde, mais son encre a pâli dans la faille."
		"kepler": return "Calculer la période, le périastre et l’excentricité des orbites."
		"pole:industry": return "Ouvrir le corridor vers la Fonderie, les Automates et l’Atlas. Il s’ouvre dès la fin de l’étude."
		"fusion": return "Déterminer les conditions de fusion au cœur des étoiles. Mène au plan des naines rouges."
		"radiation": return "Étudier le transfert de quantité de mouvement par la lumière."
		"relativity": return "Étudier la courbure de l’espace-temps près des corps compacts. Mène au plan des trous noirs."
		"foundry": return "Installer la Fonderie : elle fabrique des objets à partir de ta matière, puis le canon les envoie dans l’espace."
		"automates": return "Installer les Automates : ils fabriquent et lancent des objets sans toi."
	var parts:=key.split(":")
	match parts[0]:
		"collector": return C.MODULE[int(parts[1])]+". Une fois monté au Collecteur, il produit davantage de matière chaque seconde."
		"click": return "Chaque clic sur Matière rapportera davantage. À installer au Collecteur."
		"forge": return "La Fonderie saura fabriquer cette famille : "+PLURALS[int(parts[1])].to_lower()+"."
		"auto": return ("Un automate fabriquera et lancera cette famille sans toi." if parts[2]=="0" else "Cet automate travaillera plus vite.")+" Rang %d sur 5." % (int(parts[2])+1)
	return "Une fois le plan compris, tu pourras le construire sur place, dans l’Arche."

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
	label(card,"Ø %s   ·   %s envoyés" % [Astro.length_text(Astro.diameter(kind)),C.compact(state.credited[kind])],460,166,460,26,16,SAGE)
	paragraph(card,Atlas.entry(C.NAMES[kind]).body,460,210,464,220,18,Color("d5dcda"))
	if state.built.has("archives"):
		action(card,"Lire la fiche dans l’Atlas",460,452,300,54,read_entry.bind(C.NAMES[kind]),true)

func physics_for_forge(kind:int)->bool:
	if kind==7: return state.researched.has("fusion") or state.known_foundry>=7
	if kind==13: return state.researched.has("relativity") or state.known_foundry>=13
	return true

# ---- Carnet de défis ----

var feats # challenges.gd
var log_page:="defis"
var log_chapter:=0

func open_log(page:String=""):
	if page!="": log_page=page
	elif dialog!="log" and not feats.ready.is_empty(): log_chapter=feats.LIST[feats.ready.keys()[0]][0]
	if page=="": log_page="defis"
	modal("log","Carnet de défis",true,1180.,772.,"ledger","%s   ·   rien n’est obligatoire" % missions.rank())
	var sheet:=preload("logbook.gd").new()
	put(overlay.get_child(-1),sheet,30,100,1120,660)
	sheet.build(self)

const TALLY:=[294,330,370,440,494,587,659,740,880,988]
## Une note par défi validé, de plus en plus haute et serrée.
func count_up(count:int):
	var at:=0.
	for i in mini(count,TALLY.size()):
		if i==0: play(TALLY[0] if count>1 else 784,-8. if count>1 else 0.)
		else: get_tree().create_timer(at).timeout.connect(play.bind(TALLY[i],lerpf(-8.,-2.,i/9.)))
		at+=lerpf(.14,.05,i/9.)

func claimed(gain:float,insignia:int,count:=1):
	if gain<=0. and insignia<=0: return
	count_up(count)
	space.works.pulse_click()
	save()
	open_log("defis")

func claim_page(index:int): claimed(missions.claim(index),0)
func claim_feat(id:String): claimed(0.,feats.claim(id))

func claim_everything():
	var gain:=0.
	var count:int=feats.ready.size()
	for i in missions.pages.size():
		var amount:float=missions.claim(i)
		gain+=amount
		count+=int(amount>0.)
	claimed(gain,feats.claim_all(),count)

func buy_perk(id:String):
	if not feats.buy(id): return
	play(880)
	arrange_studies()
	save()
	open_log("avantages")

# ---- Études en cours ----

var study_places:Array=[] # Une entrée par chambre : {} ou {"key", "done", "age"}.
var study_waiting:=false # Le bureau doit être redessiné.

## Lance l'étude d'une feuille. Le laboratoire reste ouvert.
func study_technology(key:String,cost:float):
	if key.begins_with("click:") and int(key.get_slice(":",1))!=state.click_rank: return
	if not state.begin_study(key,cost): return
	play(560)
	arrange_studies()
	if dialog=="research": laboratory()
	save()

func withdraw_study(key:String):
	if not state.cancel_study(key): return
	for i in study_places.size():
		if study_places[i].get("key","")==key: study_places[i]={}
	play(330)
	if dialog=="research": laboratory()
	save()

func visit_study(key:String):
	var place:=study_place(key)
	if place<0: return
	close_dialog()
	quick_access(place)

## Garde chaque étude dans sa chambre, même quand une autre se termine.
func arrange_studies():
	while study_places.size()<state.study_bays(): study_places.append({})
	for i in study_places.size():
		var place:Dictionary=study_places[i]
		if place.is_empty() or place.done: continue
		if not state.studying(place.key): study_places[i]={}
	for item in state.studies:
		if study_places.any(func(place): return place.get("key","")==item.key and not place.done): continue
		var free:=-1
		for i in study_places.size():
			if study_places[i].is_empty():
				free=i
				break
		if free<0:
			var oldest:=-1.
			for i in study_places.size():
				if study_places[i].done and study_places[i].age>oldest:
					oldest=study_places[i].age
					free=i
		if free>=0: study_places[free]={"key":item.key,"done":false,"age":0.}

const LAW_PAGES:={"inertia":["Loi d’inertie","Les corps peuvent désormais poursuivre une trajectoire libre."],
	"angular":["Conservation du moment cinétique","Les corps tournent sur eux-mêmes et conservent leur rotation en l’absence de couple extérieur."],
	"kepler":["Lois de Kepler","Les trajectoires liées peuvent former des ellipses, dont la vitesse augmente près du corps central."],
	"gravity":["Gravitation universelle","Les corps massifs attirent les corps proches. Une orbite requiert une vitesse compatible avec la gravité."],
	"fusion":["Fusion nucléaire stellaire",""],"radiation":["Pression de radiation",""],"relativity":["Relativité générale",""]}

## Annonce les études terminées, sans jamais fermer l'écran ouvert.
func process_studies(dt:float):
	for place in study_places:
		if place.get("done",false): place.age+=dt
	for i in study_places.size():
		if study_places[i].get("done",false) and study_places[i].age>40.: study_places[i]={}
	if state.study_events.is_empty(): return
	var watching:bool=dialog=="research"
	for key in state.study_events:
		feats.count("etudes")
		for place in study_places:
			if place.get("key","")==key:
				place.done=true
				place.age=0.
		if LAW_PAGES.has(key):
			var page:Array=LAW_PAGES[key]
			if not state.atlas.has(page[0]): state.atlas.append(page[0])
			if key=="inertia": space.rocks.motion_epoch=space.rocks.navigation.time
			notify_science(page[0],page[1] if page[1]!="" else Atlas.entry(page[0]).body)
		elif key=="pole:industry": notify_science("Pôle industriel ouvert","Le corridor est accessible. Découvre les nouvelles machines au laboratoire.")
	state.study_events.clear()
	arrange_studies()
	play(660)
	if watching: laboratory()
	save()

func install_click_amplifier():
	var cost:float=state.click_upgrade_price(state.click_rank)*.5
	if state.stock<cost:
		announce("Amplificateur","Il te manque %s matière pour l’installer." % number(ceil(cost-state.stock)))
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
	elif state.researched.has(key): announce("À construire","Il te manque %s matière." % number(ceil(cost-state.stock)))
	else: announce("Plan à étudier","Son plan t’attend au laboratoire.")
	return false

var desk_rest:=0
func refresh():
	if intro or is_instance_valid(menu): return
	for part in [dock,tally]: part.visible=dialog=="" and hush<=0.
	signs.visible=hush<=0.
	notice.visible=hush<=0.
	if dialog=="ledger" and is_instance_valid(ledger): ledger.update()
	if dialog=="map" and is_instance_valid(universe_map): universe_map.update()
	if dialog=="observe" and is_instance_valid(observatory): observatory.update()
	if is_instance_valid(purse): purse.text=number(state.stock)
	var collect := "MAX"
	var maxed := state.level>=C.PRICE.size()
	var locked := not state.solved.has(0)
	if not maxed:
		collect = "ATOME REQUIS" if locked else level_text().to_upper() if state.known_collector>state.level else "PLAN À ÉTUDIER"
	if state.known_click_rank>state.click_rank: collect="AMPLIFIER  ·  "+number(ceil(state.click_upgrade_price(state.click_rank)*.5))
	var forge_caption := "FABRIQUER"
	if state.construction>=0:
		forge_caption = "LANCER" if state.remaining<=0. else "%d %%" % floori(100.*clampf(1.-state.remaining/maxf(.001,state.construction_total),0.,1.))
	elif state.known_foundry>state.foundry_rank: forge_caption="AMÉLIORER  ·  "+number(ceil(C.COST[state.foundry_rank+1]*.05))
	var running:=0
	for enabled in state.factory_enabled:
		if enabled: running+=1
	var back:=Chronicle.returned(state).size()
	var pages:=archive_entries().size()+back
	dress_book(back)
	var texts := ["+"+(number(click_sum) if click_age<1.2 and click_sum>state.click_amount() else number(state.click_amount())+" / CLIC"),collect,"%d ACTIF%s" % [running,"S" if running>1 else ""],
		"PRÊT" if state.can_reset() else "OPTIONNEL","%d PAGE%s" % [pages,"S" if pages>1 else ""],
		"COLLECTEUR REQUIS" if state.level==0 else forge_caption]
	texts.append("RECHERCHE" if state.studies.is_empty() else "ÉTUDE EN COURS  ·  %d %%" % floori(100.*space.study_load))
	# Un plan connu mais pas encore bâti annonce son prix (voir use_machine).
	for plan in [["automates",2,150],["archives",4,25],["foundry",5,20]]:
		if state.researched.has(plan[0]) and not state.built.has(plan[0]): texts[plan[1]]="CONSTRUIRE  ·  %d" % plan[2]
	var ready := [true,not maxed and not locked and state.collector_ready(),state.level>0,state.can_reset(),true,state.level>0,true]
	space.update_research_icons(state.research_rank(true)+state.click_rank,state.research_rank(false)+state.click_rank)
	space.update_unlocks(state)
	space.show_studies(state.studies)
	if dialog=="":
		tally.refresh()
		dock.refresh()
	watch_alerts()
	space.rocks.set_gravity_population(state.bodies)
	space.rocks.enable_physics(state.researched.has("inertia"),state.researched.has("gravity"),state.researched.has("kepler"),state.researched.has("angular"),state.researched.has("radiation"))
	space.update_factories(state.factory_ranks,state.factory_enabled)
	space.works.update(state,pages)
	for i in space.STATION_IDS:
		var machine = space.machines[i]
		machine.active = ready[i]
		if machine.caption.text!=texts[i]: machine.caption.text = texts[i]
	desk_rest-=1
	if dialog=="research" or desk_rest<=0:
		desk_rest=5 # Loin du bureau, une fois par seconde suffit.
		sync_desk()
		if dialog=="research" and is_instance_valid(desk): desk.refresh()
	if dialog=="forge": refresh_forge()
	if dialog=="factory": refresh_factories()
	var text := ""
	if dialog=="" and not dragging:
		# Pendant un tir, le ciel parle seul.
		if state.construction>=0 and absf(wrapf(space.yaw-space.ANGLES[5],-180.,180.))<32.:
			text = "%s   ·   %d %% assemblé" % [C.NAMES[state.construction],floori(100.*clampf(1.-state.remaining/maxf(.001,state.construction_total),0.,1.))]
			if state.remaining<=0.: text = C.NAMES[state.construction]+"   ·   Clique sur la machine pour lancer"
		if whisper[1]>0.: text=whisper[0]
		elif hush>0.: text=""
		if hush<=0. and text=="": text=duties.caption(space.focus)
		if hush<=0. and text=="" and space.focus>=space.BADGE: text=encounter_text(space.focus-space.BADGE)
		if hush<=0. and text=="":
			match space.focus:
				0: text = "Matière    ·    Maintiens le clic pour produire" if state.solved.has(0) else "Créer ton premier atome"
				1:
					# Même ordre que le clic, dans use_machine.
					if state.known_click_rank>state.click_rank: text = "Installer l’amplificateur    ·    "+number(ceil(state.click_upgrade_price(state.click_rank)*.5))+" matière"
					elif state.level==C.MODULE.size(): text = "Collecteur    ·    Niveau maximal"
					elif not state.solved.has(0): text = "Crée ton premier atome"
					elif state.known_collector<=state.level: text = "Collecteur    ·    "+("Plan à l’étude" if state.studying("collector:"+str(state.level)) else "Étudier son prochain plan")
					else: text = collector_task()
				2: text = "Automates    ·    Installer et gérer la production continue" if state.built.has("automates") else "Construire les Automates    ·    150 matière"
				3: text = "Big Bang    ·    Examiner le prochain cycle"
				4: text = "Atlas    ·    Lire le livre de l’Ancien Monde" if state.built.has("archives") else "Construire l’Atlas    ·    25 matière"
				5: text = "Construire la Fonderie    ·    20 matière" if not state.built.has("foundry") else "Fonderie    ·    Fabriquer et lancer" if state.level>0 else "Fonderie verrouillée    ·    Active le collecteur"
				6: text = "Bureau    ·    Se pencher sur les feuilles"
				61: text = "Microscope    ·    Examiner un échantillon"
				62: text = "Lampe de bureau    ·    Interrupteur"
				space.BENCH: text = "S’asseoir face à l’univers"
				space.LEVER: text = "Poste de manœuvre    ·    "+("Tire le levier pour esquiver" if threats.busy() and threats.current.phase=="alerte" else "Propulseurs latéraux")
				space.BREACH: text = "Fissure    ·    Clique plusieurs fois pour injecter la résine"
				_:
					# À la toute première arrivée : regarder, marcher, puis l'étape à faire.
					if state.level==0 and state.known_collector==0 and state.produced>=50. and state.bangs==0 and helper>0.:
						if helper<=6.: text = "".join(walk_keys())+" : marcher  ·  Maj : courir  ·  Espace : sauter"
						else: text = "La souris dirige ton regard    ·    Alt affiche le curseur" if gaze.steering else "Glisse pour regarder autour de toi"
						gaze.told=0. # Dit une fois ici, pas une seconde fois plus tard.
					else: text=first_step()
					if text!="": pass
					elif state.finished():
						if helper>0 and space.rocks.spotlight<0: text = "Ton univers est complet    ·    O pour l’observer, F pour chercher un astre"
					elif state.level==C.MODULE.size() and helper>0: text = "Fonderie    ·    Complète les objectifs de lancement"
		if hush<=0. and text=="" and gaze.told>0.: text = "La souris dirige ton regard    ·    Alt affiche le curseur"
		if text=="" and space.seated: text = "Espace pour te lever    ·    F pour chercher un astre"
	hint.visible = text!="" and not alert.banner.visible and (space.focus<0 and text==first_step() or whisper[1]>0. or state.construction>=0 or helper>0 or space.focus>=0 or state.produced==0 or space.seated or gaze.told>0. or not duties.current.is_empty() and duties.current.age<9.)
	if caption.text!=text: show_caption(text)
	hint.position.y=caption_top() # Le bandeau de recherche peut s'ouvrir sous le même texte.

# Lettres des touches de marche, selon le clavier du joueur.
func walk_keys()->Array:
	if DisplayServer.get_name()=="headless": return ["Z","Q","S","D"]
	return [KEY_W,KEY_A,KEY_S,KEY_D].map(func(key): return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(key)))

func caption_top()->float:
	return 104. if signs.family>=0 else 30.

# Fil conducteur jusqu'au premier astre lancé : une seule chose à faire à la fois,
# affichée tant qu'elle n'est pas faite. Vide pendant une étude ou une fabrication.
## La machine de l'étape en cours est notée dans `step_place` : Entrée y conduit.
var step_place:=-1
func first_step()->String:
	step_place=-1
	if state.credited[0]!="0" or state.bangs>0 and helper<=0.: return ""
	step_place=0
	if not state.solved.has(0): return "Crée ton premier atome"
	if state.level==0:
		var price:=ceili(state.collector_build_price())
		if state.known_collector>0:
			if state.stock>=price:
				step_place=1
				return "Construis le collecteur, à gauche de Matière"
			return "Maintiens le clic sur Matière pour collecter %d unités" % price
		if state.studying("collector:0"): return ""
		if state.stock<50: return "Maintiens le clic sur Matière pour collecter 50 unités"
		step_place=6
		return "Découvre le collecteur au laboratoire, à l’arrière de l’Arche"
	step_place=6
	if not state.researched.has("pole:industry"):
		return "" if state.studying("pole:industry") else "Ouvre le pôle industriel au laboratoire    ·    100 matière"
	if not state.researched.has("foundry"):
		return "" if state.studying("foundry") else "Étudie le plan de la Fonderie au laboratoire"
	step_place=5
	var way:=", au bout du corridor" if space.player_position.x<0. else ""
	if not state.built.has("foundry"): return "Construis la Fonderie"+way
	if state.construction<0: return "Fabrique un débris à la Fonderie"+way
	return "" if state.remaining>0. else "Ton débris est prêt    ·    Lance-le depuis la Fonderie"

# La bulle d'aide épouse son texte, sous le bandeau de recherche s'il est ouvert.
func show_caption(text:String,subtitles:=false):
	caption.text=text
	var width:=minf(900. if subtitles else 660.,heavy.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+44.)
	hint.size=Vector2(width,46)
	hint.position=Vector2(720.-width*.5,770. if subtitles else caption_top())
	caption.size=Vector2(width-20.,44)

func use_machine(id:int):
	if id<0 or dialog!="" or intro: return
	if id in [2,4,5] and not state.researched.has("pole:industry"): return
	looking = false
	if duties.use(id): return
	if id>=space.BADGE:
		show_encounter(id-space.BADGE)
		return
	if id==space.LEVER:
		threats.pull(space.camera.position.x<0.)
		return
	if id==space.BREACH:
		var screen_ray:=Frame.ray(space.camera,origin)
		threats.mend(threats.breach_hit(space.camera.position,screen_ray))
		return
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
			else: laboratory()
		2:
			if build_station("automates",2,150.): factory_panel()
			else: announce("Automates verrouillés","Active le premier collecteur pour installer une machine.")
		3:
			if state.big_bang_discovered: big_bang()
		4:
			if build_station("archives",4,25.): atlas()
		6: laboratory()
		61: laboratory_samples()
		62: space.toggle_lab_lamp()
		5:
			if not build_station("foundry",5,20.): return
			install_forge_plan()
			if state.construction>=0:
				if state.remaining<=0.: build_or_launch(state.construction)
				else: space.face_station(5)
			elif state.level>0: forge()
			else: announce("Fonderie verrouillée","Récolte 50 unités sur Matière, puis clique sur le Collecteur pour activer la fonderie.")

## Collection de rencontres, au-dessus de la baie : ce que dit et fait un médaillon.
func encounter_text(kind:int)->String:
	var count:int=passages.studied(kind)
	if count>0: return "%s    ·    Rencontre étudiée%s    ·    Clique pour relire" % [C.NAMES[kind],"" if count==1 else " %d fois" % count]
	if state.atlas.has(C.NAMES[kind]): return "%s    ·    À étudier quand elle frôlera l’Arche" % C.NAMES[kind] if FEMININE.has(kind) else "%s    ·    À étudier quand il frôlera l’Arche" % C.NAMES[kind]
	return "Emplacement vide    ·    Une famille que tu n’as pas encore lancée"

const FEMININE:=[2,4,5,6,7,8,9,10,11,12,14,16]
func show_encounter(kind:int):
	var count:int=passages.studied(kind)
	if count==0: return announce("Collection de rencontres","De temps en temps, un de tes astres frôle l’Arche. Clique dessus pour l’étudier : son portrait se pose ici.")
	var facts:Array=passages.FACTS[kind]+[passages.MORE[kind]]
	announce(C.NAMES[kind],"\n".join(facts.slice(0,mini(count,facts.size()))),kind)
	toast_time=12.

## Ce que coûte la pose du plan étudié, ou 0 s'il n'y en a pas. Sans assez de
## matière, la Fonderie s'ouvre quand même : le reste se fabrique et se lance.
func forge_plan_cost()->float:
	return C.COST[state.foundry_rank+1]*.05 if state.known_foundry>state.foundry_rank else 0.

func install_forge_plan()->bool:
	var cost:=forge_plan_cost()
	if cost<=0. or state.stock<cost: return false
	state.stock-=cost
	state.factory_wallet=minf(state.factory_wallet,state.stock)
	state.foundry_rank+=1
	forge_choice=state.foundry_rank
	space.animate_station(5)
	save()
	return true

func default_family()->int:
	if state.construction>=0: return state.construction
	var best:=0
	for i in C.NAMES.size():
		if i<=state.foundry_rank and state.category_unlocked(i) and state.missing(i)!="0": best=i
	return best

## Familles nommées par les écrans : celles que l'Arche connaît, et la suivante. Le reste
## se découvre en avançant.
func shown_families()->int:
	var last:int=maxi(state.known_foundry,state.foundry_rank)+1
	for i in C.NAMES.size(): if state.credited[i]!="0" or state.atlas.has(C.NAMES[i]): last=maxi(last,i+1)
	return clampi(maxi(last,forge_choice)+1,1,C.NAMES.size())

# Les familles d'un coup d'œil, communes à la Fonderie et aux Automates.
func family_board(card:Control,choice:int,callback:Callable)->Array:
	var tiles:Array=[]
	# Peu de familles : de grands portraits. Toutes : six par ligne.
	var count:=shown_families()
	var columns:=3 if count<=6 else 4 if count<=12 else 6
	var wide:=744./columns
	var tall:=498./(2 if count<=6 else 3)
	var size:=minf(tall-88.,wide-46.)
	for i in count:
		var btn:=tile(card,28+(i%columns)*wide,96+floori(float(i)/columns)*tall,wide-6.,tall-6.,callback.bind(i),i==choice,24)
		if i!=choice: dress(btn,CLEAR,TILE_UP,CLEAR,WHITE,24)
		var round:=medallion(btn,i,(wide-6.-size)*.5,12,size)
		var title:=paragraph(btn,C.NAMES[i],4,size+12.,wide-14.,46 if columns==6 else 30,14 if columns==6 else 16,WHITE)
		title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		tiles.append({"button":btn,"round":round,"title":title,"note":label(btn,"",3,tall-31.,wide-12.,20,14,MUTED,false,1)})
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
	segments(holder,state.LOTS.map(func(size): return [size,"Max" if size==0 else "× %d" % size]),lot,0,0,352,44,choose_lot,16)

func forge():
	if forge_choice<0: forge_choice=default_family()
	var i:=forge_choice
	var card = modal("forge","Fonderie",true,1200.,628.,"foundry")
	forge_tiles=family_board(card,i,choose_family)
	forge_sheet={}
	var x:=812.
	var window:=panel(card,x,96,352,216,Color("070908"),CLEAR,26)
	window.clip_children=CanvasItem.CLIP_CHILDREN_AND_DRAW
	var viewer:SubViewportContainer=preload("close_observation.gd").new()
	viewer.size=Vector2(352,216)
	window.add_child(viewer)
	var slot:int=space.rocks.launch_counts.get(i,0)
	viewer.build(space.rocks,i,0,slot)
	viewer.zoom(.92)
	# Un exemplaire historique est annoncé par son nom, sur l'image.
	var historic:=Landmarks.title(i,slot)
	if historic!="": label(card,historic,x,284,352,20,14,MUTED,false,1)
	label(card,C.NAMES[i],x,322,352,34,24,WHITE,true)
	forge_sheet.count=label(card,"",x,355,352,22,14,MUTED)
	forge_sheet.count.mouse_filter=MOUSE_FILTER_STOP
	forge_sheet.quota=gauge(card,x,386,352,4.)
	forge_sheet.lots=put(card,Control.new(),x,408,352,44)
	build_lots()
	forge_sheet.price=label(card,"",x,462,352,24,15,WHITE,false,1)
	launch_button=action(card,"",x,498,352,60,build_or_launch.bind(i),true,20)
	forge_sheet.work=gauge(card,x+20.,570,312,4.)
	refresh()

func refresh_forge():
	for k in forge_tiles.size():
		var cell:Dictionary=forge_tiles[k]
		var known:bool=k<=state.foundry_rank and state.category_unlocked(k)
		var building:bool=state.construction==k
		set_medallion(cell.round,known or state.credited[k]!="0",maxf(.003,1.-state.remaining/maxf(.001,state.construction_total)) if building else 0.)
		cell.title.add_theme_color_override("font_color",WHITE if known or k==forge_choice else FADED)
		# Une note seulement quand il y a quelque chose à faire ou à savoir.
		var note:=""
		var tint:=SAGE
		if building: note="À lancer" if state.remaining<=0. else dock.delay(state.remaining)
		elif state.missing(k)=="0":
			note="Terminé"
			tint=MUTED
		elif k==state.foundry_rank+1 and k<=state.known_foundry: note="À installer"
		elif known and state.credited[k]=="0": note="Nouveau"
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
	var rung:int=state.rungs(i)
	forge_sheet.count.text="Échelon %d sur %d   ·   +%s %% %s" % [rung,state.rungs_of(i),percent(rung*state.rung_worth(i)),state.CRAFT_EFFECTS[state.CRAFTS[i]]] if rung>0 else "Chaque échelon : +%s %% %s" % [percent(state.rung_worth(i)),state.CRAFT_EFFECTS[state.CRAFTS[i]]]
	forge_sheet.count.tooltip_text="%s envoyés sur %s   ·   prochain échelon : encore %s" % [C.compact(state.credited[i]),C.compact(C.TARGETS[i]),C.compact(state.to_next_rung(i))]
	forge_sheet.quota.set_value(magnitude(state.credited[i],C.TARGETS[i]))
	forge_sheet.price.text="%s   ·   %s matière   ·   %s" % [counted(qty,i),number(float(qty)*C.COST[i]),dock.delay(state.manual_duration(i,qty))]
	var done:=state.missing(i)=="0"
	var held:=not done and state.lot_request(i,1)=="0" # Les derniers sont déjà payés par un automate.
	var plan:=forge_plan_cost() if i==state.foundry_rank+1 and not done else 0.
	forge_sheet.work.visible=state.construction==i
	forge_sheet.work.set_value(1.-state.remaining/maxf(.001,state.construction_total) if state.construction==i else 0.)
	if state.construction==i:
		btn.text="Lancer" if state.remaining<=0 else ("%.1f s" % state.remaining).replace(".",",")
		btn.disabled=state.remaining>0
	else:
		btn.text="Terminé" if done else (("Fabriquer" if qty=="1" else "Fabriquer "+C.compact(qty)) if state.category_unlocked(i) else ("Niveau "+str(C.UNLOCK[i]) if state.level<C.UNLOCK[i] else "Prérequis"))
		btn.disabled=done or state.construction>=0 or ready_lot=="0" or i>state.foundry_rank
		if plan>0.:
			btn.text="Installer son plan" if state.stock>=plan else "Manque "+number(maxf(1.,ceil(plan-state.stock)))
			btn.disabled=state.stock<plan
		elif i>state.foundry_rank and not done: btn.text="Plan requis"
		elif held: btn.text="Confié aux Automates"
		elif not done and ready_lot=="0" and state.category_unlocked(i) and state.construction<0:
			btn.text="Manque "+number(maxf(1.,ceil(float(qty)*C.COST[i]-state.stock)))
	if not done and state.construction!=i:
		if plan>0.: forge_sheet.price.text="Plan   ·   %s matière" % number(ceil(plan))
		elif i>0 and C.less(state.credited[i-1],C.PREVIOUS_REQUIRED[i]): forge_sheet.price.text="Lance d’abord %s" % counted(C.PREVIOUS_REQUIRED[i],i-1)
		elif state.level<C.UNLOCK[i]: forge_sheet.price.text="Collecteur de niveau %d nécessaire" % C.UNLOCK[i]
		elif i>state.foundry_rank: forge_sheet.price.text="Étudie son plan au laboratoire"
		elif held: forge_sheet.price.text="L’automate fabrique déjà les derniers" if state.factory_enabled[i] else "L’automate en pause garde les derniers : relance-le"
		elif state.construction>=0: forge_sheet.price.text="La fonderie termine d’abord : "+counted(state.batch,state.construction)

func factory_panel():
	if forge_choice<0: forge_choice=default_family()
	var i:=forge_choice
	var card=modal("factory","Automates",true,1200.,676.,"automates")
	forge_tiles=family_board(card,i,choose_family)
	factory_sheet={}
	var x:=812.
	factory_sheet.round=medallion(card,i,x+94,100,164)
	label(card,C.NAMES[i],x,276,352,36,24,WHITE,true,1)
	factory_sheet.rank=pips(card,x+116,320,120,5,state.factory_ranks[i],11.)
	factory_sheet.status=label(card,"",x,340,352,24,15,MUTED,false,1)
	factory_sheet.order=paragraph(card,"",x,366,352,44,15,WHITE)
	factory_sheet.order.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	factory_sheet.buy=action(card,"",x,424,352,58,buy_factory.bind(i),true,18)
	factory_sheet.toggle=action(card,"",x,492,352,50,toggle_factory.bind(i),false,16)
	label(card,"Budget",38,606,70,42,15,MUTED)
	var shares:=segments(card,[[.4,"40 %"],[.7,"70 %"],[1.,"100 %"]],state.factory_share,112,606,260,42,set_factory_share,15)
	for button in shares: button.tooltip_text="Part de la nouvelle matière confiée aux automates"
	action(card,"Tout relancer",x,606,352,42,toggle_all_factories.bind(true),false,15)
	refresh()

func refresh_factories():
	for k in forge_tiles.size():
		var cell:Dictionary=forge_tiles[k]
		var installed:int=state.factory_ranks[k]
		var on:bool=state.factory_enabled[k]
		var order:Dictionary=state.factory_orders[k]
		set_medallion(cell.round,installed>0,maxf(.003,1.-float(order.remaining)/maxf(.001,float(order.total))) if on and not order.is_empty() else 0.,SAGE,Color(1,1,1,.34) if on else Color(1,1,1,.16))
		var over:bool=state.missing(k)=="0"
		var note:="Terminé" if over else ("Niveau %d" % installed if on else "En pause") if installed>0 else ("À installer" if factory_obstacle(k)=="" else "")
		if cell.note.text!=note or not cell.has("lit"):
			cell.lit=true
			cell.note.text=note
			cell.note.add_theme_color_override("font_color",SAGE if note=="À installer" else MUTED)
			cell.title.add_theme_color_override("font_color",WHITE if installed>0 or over or k==forge_choice or note=="À installer" else FADED)
	var i:=forge_choice
	var rank:int=state.factory_ranks[i]
	var enabled:bool=state.factory_enabled[i]
	var current:Dictionary=state.factory_orders[i]
	set_medallion(factory_sheet.round,rank>0,maxf(.003,1.-float(current.remaining)/maxf(.001,float(current.total))) if not current.is_empty() else 0.,SAGE,Color(1,1,1,.34))
	factory_sheet.rank.set_filled(rank)
	factory_sheet.status.text="Pas encore installé" if rank==0 else "Niveau %d   ·   %s" % [rank,"terminé" if state.missing(i)=="0" else "en marche" if enabled else "en pause"]
	var obstacle:=factory_obstacle(i)
	var line:="Cette famille est complète" if state.missing(i)=="0" else ("Attend de la matière" if enabled else "")
	if not current.is_empty(): line="%s   ·   %s" % [counted(current.quantity,i),dock.delay(current.remaining)]
	if line=="" and rank<5: line=obstacle
	factory_sheet.order.text=line
	factory_sheet.order.add_theme_color_override("font_color",GOLD if line==obstacle and line!="" and state.missing(i)!="0" else WHITE)
	factory_sheet.buy.tooltip_text=obstacle if obstacle!="" else ("Vitesse × %s" % ("%.2f" % ((1.+.65*rank)/(1.+.65*maxi(0,rank-1)))).replace(".",",") if rank>0 and rank<5 else "")
	factory_sheet.buy.text="Terminé" if state.missing(i)=="0" else "Niveau maximal" if rank>=5 else "%s   ·   %s" % ["Installer" if rank==0 else "Améliorer",number(state.factory_price(i))]
	factory_sheet.buy.disabled=obstacle!="" or rank>=5 or state.stock<state.factory_price(i)
	factory_sheet.toggle.text="Mettre en pause" if enabled else "Démarrer"
	factory_sheet.toggle.disabled=rank==0
	factory_sheet.toggle.visible=state.missing(i)!="0"

# Ce qui empêche encore d'installer ou d'améliorer cet automate.
func factory_obstacle(i:int)->String:
	var rank:int=state.factory_ranks[i]
	if state.missing(i)=="0": return "Cette famille est complète"
	if state.level<C.UNLOCK[i]: return "Collecteur de niveau %d nécessaire" % C.UNLOCK[i]
	if not state.category_unlocked(i): return "Lance d’abord %s" % counted(C.PREVIOUS_REQUIRED[i],i-1)
	if i>state.foundry_rank: return "Étudie d’abord son plan au laboratoire" if i>state.known_foundry else "Installe d’abord son plan à la Fonderie"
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

## Les étoiles mortes laissent un astre de plus. Seul le premier de chaque sorte s'annonce.
func process_births():
	if state.birth_events.is_empty(): return
	for event in state.birth_events:
		var kind:int=event.kind
		var entry:Dictionary=space.rocks.register_factory_batch(kind,event.quantity,true)
		if state.comfort.get("born",[]).any(func(item): return int(item)==kind): continue
		state.comfort["born"]=state.comfort.get("born",[])+[kind]
		if not state.atlas.has(C.NAMES[kind]): state.atlas.append(C.NAMES[kind])
		signs.herald(entry,["Une naine blanche est née","Une étoile à neutrons est née","Un trou noir est né"][kind-11],"Une de tes étoiles est morte : son cœur rejoint ton univers")
		choir.bell(kind)
		if idle_look(): space.look_at_sky(entry.direction)
	state.birth_events.clear()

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

# Chaque arrivée se voit : éclat discret pour un automate ; pour un envoi du
# joueur, la caméra se tourne vers les nouveaux astres.
func process_arrivals():
	for entry in space.rocks.arrivals:
		if entry.automatic: continue
		for landing in landings.duplicate():
			if landing.entries.any(func(item): return is_same(item,entry)): land(landing)
		if watching_salvo and not entry.automatic and space.salvo.has(entry):
			watching_salvo=false
			var middle:=Vector3.ZERO
			for body in space.salvo.slice(0,space.IN_SIGHT):
				if space.through_glass(body.direction): middle+=body.direction
			if dialog=="" and not dragging: space.look_at_sky(middle)
	for landing in landings.duplicate():
		landing.age+=get_process_delta_time()
		if landing.age>40.: land(landing) # Un astre fondu dans un autre n'arrive jamais.
	space.rocks.arrivals.clear()
	space.rocks.delivered.clear()

func idle_look()->bool:
	return dialog=="" and not dragging and hold<=0. and not threats.busy() and Time.get_ticks_msec()-last_touch>2500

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
		if event.kind==10 and event.phase==2: cards_wait=maxf(cards_wait,StellarShow.COLLAPSE+3.5) # Rien ne l'annonce avant l'éclair.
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
				choir.hold_breath(StellarShow.COLLAPSE)
				novas.append({"entry":entry,"note":note,"age":0.,"burst":false})
		elif event.phase==2 and tell: signs.herald(entry,"Nébuleuse planétaire","Une étoile rejette son enveloppe")
		elif event.phase==1 and fresh: signs.herald(entry,"Supergéante" if event.kind==10 else "Géante rouge","Elle a épuisé l’hydrogène de son cœur")
		elif event.phase==3 and event.kind==10:
			var key:String=stellar.legacy(event.kind,entry.slot)
			reveal(key,stellar.LEGACY[key].body)
		if tell and event.phase==2: sky_news_wait=40.
		if fresh and event.phase<3 and idle_look(): space.look_at_sky(entry.direction)
	space.rocks.stellar_events.clear()
	save()

## L'étoile s'effondre en silence ; l'éclair éclate, puis son nom s'affiche.
func process_novas(dt:float):
	for nova in novas.duplicate():
		nova.age+=dt
		if not nova.burst and nova.age>=StellarShow.COLLAPSE:
			nova.burst=true
			var soft:bool=state.comfort.has("soft_flashes")
			if choir.burst(soft) and not space.observing: space.jolt=maxf(space.jolt,.05 if soft else .10)
		if nova.age>=StellarShow.COLLAPSE+1.2:
			novas.erase(nova)
			signs.herald(nova.entry,"Supernova",nova.note)

## La famille complète se montre seule quatre secondes, puis vient sa carte.
func complete_family(kind:int):
	completing=[kind,4.]
	hush=4.
	space.rocks.set_spotlight(kind)
	var crowd:Array=space.rocks.families[kind]
	if not space.observing and not crowd.is_empty(): space.look_at_sky(space.rocks.navigation.world_to_ship(crowd[-1].direction))
	choir.fanfare()
	refresh()

func show_completed(kind:int):
	completing=[]
	if signs.family<0: space.rocks.set_spotlight(-1)
	var card=modal("milestone","Population reconstruite",true,780.,520.,"check","Cette famille est complète")
	medallion(card,kind,300,104,180,true,1.)
	label(card,PLURALS[kind],40,294,700,44,30,WHITE,true,1)
	label(card,C.compact(C.TARGETS[kind])+" envoyés",40,338,700,30,19,SAGE,true,1)
	paragraph(card,"Deux minutes de production, et +5 % sur la collecte.",90,378,600,50,17).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	action(card,"Continuer",240,440,300,56,close_dialog,true)
	card.modulate.a=0.
	create_tween().tween_property(card,"modulate:a",1.,.6)

func percent(value:float)->String: return ("%.1f" % value).replace(".",",").trim_suffix(",0")

func harvest_click():
	if not state.solved.has(0):
		return
	var before:float=state.produced
	state.click()
	if before<50. and state.produced>=50. and state.bangs==0: helper=12. # Il faut maintenant se retourner vers le laboratoire.
	space.pulse = 1
	space.works.pulse_click()
	ring_click()
	discover("Particule initiale")
	missions.tell("recolte")
	feats.count("main")
	refresh()

# Les clics montent et redescendent une gamme ; une note grave tous les dix. Maintenu,
# le geste s'efface derrière le chœur.
const SCALE:=[294,330,370,440,494,440,370,330]
var click_count:=0
var click_sum:=0.
var click_age:=9.
func ring_click():
	click_sum=state.click_amount() if click_age>1.2 else click_sum+state.click_amount()
	click_age=0.
	play(SCALE[click_count%SCALE.size()],-11. if hold>0. else -4.)
	click_count+=1
	if click_count%10==0: play(147,-5.)

## Où en est le prochain niveau du collecteur, en un seul chiffre.
func level_text()->String:
	var whole:float=state.collector_build_price()
	# Un petit niveau se paie d'un coup : son prix suffit.
	if state.stock>=whole or not state.collector_open(): return "Construire  ·  "+number(ceil(whole))
	return "Niveau %d  ·  %d %%" % [state.level+1,floori(100.*state.collector_share())]

## Ce que ferait un versement maintenant.
func pour_text()->String:
	var amount:float=state.collector_pour()
	return "Réserve vide" if amount<=0. else "Verser %s   ·   jauge +%s %%" % [number(amount),percent(maxf(.1,100.*amount/state.collector_price()))]

## Ce que fait un clic sur le collecteur, dit avant de cliquer.
func collector_task()->String:
	var whole:float=state.collector_build_price()
	if state.stock>=whole: return "Construire le niveau %d    ·    %s matière" % [state.level+1,number(ceil(whole))]
	if state.collector_open(): return "%s    ·    Niveau %d rempli à %d %%" % [pour_text(),state.level+1,floori(state.collector_share()*100.)]
	return "Niveau %d    ·    Encore %s matière" % [state.level+1,number(ceil(whole-state.stock))]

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
	var before:int=state.level
	var flow:float=state.rate()
	if state.upgrade():
		if state.level==before:
			# Un versement : la colonne monte, la production aussi, sans page ni cérémonie.
			space.works.surge=1.
			play(roundi(520.+240.*state.collector_share()))
			missions.celebrate("Production +%s %%" % percent(maxf(.1,100.*(state.rate()/maxf(.001,flow)-1.))))
			refresh()
			save()
			return
		state.built["collector"]=true
		space.animate_station(1)
		play(660)
		discover(state.MODULES[state.level-1])
		helper = 8.
		refresh()
		save()
	else:
		if state.collector_open(): announce("Réserve vide","Elle se remplit toute seule. Reviens verser quand tu veux.")
		else: announce(state.MODULES[state.level],"Il te manque "+number(ceil(state.collector_build_price()-state.stock))+" unités de matière.")

func build_or_launch(i):
	if i==state.foundry_rank+1 and forge_plan_cost()>0.:
		if install_forge_plan(): play(540)
		forge()
		return
	if state.construction==i:
		var launched_quantity:String=state.batch
		var previous_count:String=state.credited[i] if state.handmade(i) else "0"
		var first_ever:=beginning()
		introduced() # Ce que le joueur connaissait avant ce tir.
		var rung_before:int=state.rungs(i)
		if state.launch()==i:
			close_dialog()
			space.face_launch()
			space.update_fabrication(-1,0.,0.,0.)
			var entry=space.launch_body(i,state.sound,launched_quantity,first_ever)
			feats.count("tirs")
			feats.best("lot",float(launched_quantity))
			if first_ever: first_flight(entry)
			else: signs.celebrate(space.salvo,i,launched_quantity)
			watching_salvo=true
			last_launched=i
			last_distance=entry.distance_m
			in_flight = maxf(in_flight,space.rocks.launch_duration(i)-space.launcher.shots[-1].age)
			var name_of_body:String = state.BODIES[i]
			var cards:=[]
			if not state.atlas.has(name_of_body): state.atlas.append(name_of_body)
			# Un objet jamais créé, tous univers confondus, a sa fenêtre ; sinon une simple note.
			if not meet(i) and previous_count=="0" and not first_ever: cards.append(first_card(i))
			if i==6 and C.less(previous_count,"2") and not C.less(state.credited[i],"2"):
				if not meet(FirstSight.SECOND): cards.append([Landmarks.SECOND_GIANT,Landmarks.history(Landmarks.SECOND_GIANT)])
			landings.append({"rung":rung_before,"entries":space.salvo,"kind":i,"quantity":launched_quantity,"cards":cards,"first":first_ever,"age":0.})
	elif state.build(i,lot):
		play(440)
		close_dialog()
		space.face_station(5)
		space.update_fabrication(i,state.remaining,state.construction_total,0.)
	save()
	refresh()

# ---- Premières créations ----

const FirstSight=preload("first_sight.gd")

## Objets déjà présentés au joueur, tous univers confondus. Une ancienne partie ne revoit
## pas la fenêtre de ce qu'elle a déjà lancé.
func introduced()->Array:
	if not state.comfort.has("presentes"):
		var known:Array=range(C.NAMES.size()).filter(func(i): return state.handmade(i) or state.atlas.has(C.NAMES[i]))
		if known.has(6): known.append(FirstSight.SECOND)
		state.comfort["presentes"]=known
	return state.comfort.presentes.map(func(item): return int(item))

func unread()->Array: return state.comfort.get("a_lire",[]).map(func(item): return int(item))

## Vrai si cet objet vient d'être créé pour la première fois : sa fenêtre attend l'arrivée.
func meet(key:int)->bool:
	if introduced().has(key) or unread().has(key): return false
	state.comfort["a_lire"]=unread()+[key]
	return true

## La fenêtre s'ouvre dès que le joueur est libre ; elle reste due tant qu'il ne l'a pas lue.
func process_first_sights():
	var due:=unread()
	if due.is_empty() or dialog!="" or intro or hush>0. or cards_wait>0. or dragging or threats.busy() or state.allocating() or not completing.is_empty() or not space.transit.is_empty(): return
	var kind:int=6 if due[0]==FirstSight.SECOND else due[0]
	if landings.any(func(item): return item.kind==kind): return
	present(due[0])

func present(key:int):
	var card:Control=modal("premiere","",false,FirstSight.WIDE,FirstSight.TALL)
	var sheet:=FirstSight.new()
	put(card,sheet,0,0,FirstSight.WIDE,FirstSight.TALL)
	sheet.build(self,key)
	choir.chime(587.33,-8.)
	choir.chime(880.,-10.,.18)
	card.modulate.a=0.
	create_tween().tween_property(card,"modulate:a",1.,.35)

func finish_reading(key:int):
	state.comfort["presentes"]=introduced()+[key]
	state.comfort["a_lire"]=unread().filter(func(item): return item!=key)
	close_dialog()
	save()

## Une seule carte pour une famille nouvelle : son astre de référence, puis la page que
## l'Atlas retrouve.
func first_card(kind:int)->Array:
	var historic:String=Landmarks.NAMES[kind]
	var body:=Landmarks.history(historic)
	if state.built.has("archives"):
		for i in Chronicle.returned(state):
			var page:Dictionary=Chronicle.PAGES[i]
			if page.need==["famille",kind]: body+="\n\nL’encre revient dans l’Atlas : « %s »." % page.title
	return ["Premier lancement · "+C.NAMES[kind],historic+"\n"+body]

## Le tout premier astre : rien d'autre à l'écran, la vue s'approche, puis une phrase.
var followed:Dictionary={} # Le premier astre, que la vue accompagne.
func first_flight(entry:Dictionary):
	hush=14.
	followed=entry
	clear(notice)
	refresh()
	var approach:=create_tween()
	approach.tween_interval(1.6)
	approach.tween_property(space,"loupe",2.2,1.8).set_trans(Tween.TRANS_SINE)
	approach.tween_interval(5.4)
	approach.tween_property(space,"loupe",1.,1.4).set_trans(Tween.TRANS_SINE)

func land(landing:Dictionary):
	landings.erase(landing)
	choir.bell(landing.kind)
	cards_wait=2.5 # On voit d'abord l'astre, sa carte vient ensuite.
	if landing.first:
		hush=8.
		whisper=["Un fragment de Bennu. Le premier objet de ton univers.",7.6]
		return
	tally.report(landing.kind,landing.quantity)
	var rung:int=state.rungs(landing.kind)
	if rung>landing.rung: missions.celebrate("Échelon %d   ·   +%s %% %s" % [rung,percent((rung-landing.rung)*state.rung_worth(landing.kind)),state.CRAFT_EFFECTS[state.CRAFTS[landing.kind]]])
	if not landing.cards.is_empty():
		science_queue.append_array(landing.cards)

func close_dialog():
	if dialog=="win": state.comfort.erase("finale_running")
	if is_instance_valid(desk): space.lean_over(false)
	desk=null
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
	clicked = -1
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	timed_label = null
	hold = 0
	dragging = false
	refresh()

func modal(key,title,closable:=true,width:=870.,height:=650.,_glyph:="",subtitle:=""):
	close_dialog()
	clear(notice)
	dock.close()
	dialog = key
	var shade:Control = Frame.cover(panel(overlay,0,0,1440,880,Color("070a0985"),CLEAR,0))
	shade.mouse_filter = MOUSE_FILTER_STOP
	var card := screen(overlay,720.-width*.5,440.-height*.5,width,height,36,.68)
	label(card,title,36,22 if subtitle=="" else 15,width-440,50 if subtitle=="" else 40,27,WHITE,true)
	if subtitle!="": label(card,subtitle,36,54,width-180,24,15,MUTED)
	if state.challenge.is_empty() and closable: icon_action(card,"close",width-72,24,46,close_dialog,"Fermer   ·   Échap")
	purse=null
	if key in ["forge","factory"]:
		purse=label(card,"",width-420,24,262,46,20,WHITE,true,2)
		label(card,"matière",width-150,25,66,46,15,MUTED)
	hint.hide()
	for part in [dock,tally]: part.hide()
	return card

# Une énigme reportée revient une invitation sur deux : après toutes les nouvelles, elle ne reviendrait qu’en fin de partie.
var novelty:=false
func next_puzzle(_automatic:bool=true) -> int:
	var late:=-1
	for i in state.offered:
		if state.solved.has(i) or state.level<Research.LEVELS[i]: continue
		late=i
		break
	if late>=0 and novelty and state.offered[-1]!=late: return late
	for i in Research.SEQUENCE:
		if state.solved.has(i) or state.level<Research.LEVELS[i] or state.offered.has(i): continue
		return i
	return late

func reward_text(i:int) -> String:
	if state.CLICK_REWARDS[i]>0: return "+%d matière et +%d %% par clic (permanent)" % [state.CLICK_REWARDS[i],state.CLICK_REWARDS[i]]
	return "+%d %% de collecte automatique (permanent)" % state.AUTO_REWARDS[i]

func offer_puzzle(i:int):
	novelty=not state.offered.has(i)
	state.offered.erase(i)
	state.offered.append(i)
	state.puzzle_wait = state.INVITATION_INTERVAL
	save()
	if i==0:
		open_puzzle(i)
		return
	var card = modal("offer","Nouvelle expérience",true,680.,430.,"atom","Facultative : elle reviendra si tu la reportes")
	icon(card,"atom",298,112,SAGE,3.)
	label(card,Research.NAMES[i],30,210,620,46,26,WHITE,true,1)
	label(card,reward_text(i),30,262,620,36,18,SAGE,true,1)
	action(card,"Plus tard",36,344,292,56,close_dialog)
	action(card,"Accepter",352,344,292,56,open_puzzle.bind(i),true)

# Expériences E09 à E72 : une paillasse interactive, réglée par experiments.gd.
func open_experiment(i:int):
	puzzle=i
	var item:=Research.experiment(i)
	var bench=preload("experiment_view.gd").new()
	var tall:float=bench.DEEP if item.kind=="choix" else bench.H
	var card=modal("lab",item.title,true,1020.,290.+tall,"atom",reward_text(i))
	paragraph(card,item.task,40,102,940,58,19,WHITE)
	if not drafts.has(i): drafts[i]=Experiments.blank(item)
	bench.configure(item,drafts[i],self)
	put(card,bench,40,168,940,tall)
	bench.mouse_filter=MOUSE_FILTER_STOP
	status=label(card,"",40,172.+tall,940,30,17,SAGE,false,1)
	bench.changed.connect(func():
		status.text=""
		play(520)
	)
	action(card,"Plus tard",40,214.+tall,140,52,close_dialog)
	action(card,"Indice",192,214.+tall,130,52,show_hint)
	action(card,"Effacer",334,214.+tall,130,52,bench.clear_answer)
	action(card,"Valider",760,214.+tall,220,52,validate_puzzle,true)

func open_puzzle(i):
	if i>=Research.FIRST_SET:
		open_experiment(i)
		return
	puzzle = i
	var first:bool=i==0 and not state.solved.has(0)
	var card = modal("lab","Créer le premier atome" if first else Research.NAMES[i],not first,870.,650.,"atom","L’hydrogène, point de départ de toute la matière" if first else "Expérience   ·   "+reward_text(i))
	paragraph(card,Research.TASKS[i],39,109,792,108,20,WHITE)
	if not drafts.has(i): drafts[i]=blank_draft(i)
	var data: Array = drafts[i]
	var width: float = 792.0/Research.FIELDS[i].size()
	for j in Research.FIELDS[i].size():
		var x: float = 39+width*j
		var field: String = Research.FIELDS[i][j]
		if Research.ORDER_PUZZLES.has(i) or i==6:
			var chosen: bool = data.has(j) if Research.ORDER_PUZZLES.has(i) else data[j]!=0
			var btn := action(card,field,x+5,241,width-10,74,adjust.bind(j,1),chosen,15 if field.length()>15 else 19)
			if Research.ORDER_PUZZLES.has(i): btn.disabled = chosen
			else: label(card,["À placer","Bac A","Bac B"][data[j]],x,331,width,40,19,SAGE,true,1)
		else:
			label(card,field,x,223,width,39,18,MUTED,true,1)
			label(card,str(data[j]),x,267,width,83,37,WHITE,true,1)
			action(card,"−",x+width/2-89,286,48,46,adjust.bind(j,-1),false,22).disabled = data[j]==0
			action(card,"+",x+width/2+41,286,48,46,adjust.bind(j,1),false,22).disabled = data[j]>=Research.LIMITS[i][j]
	status = paragraph(card,"",40,416,786,126,18,SAGE)
	if i==0:
		var atom_view := Control.new()
		put(card,atom_view,340,355,190,156)
		atom_view.draw.connect(func():
			var center := Vector2(95,65)
			if data[2]>0:
				for ring in 3:
					atom_view.draw_arc(center,37.+ring*5.,0.,TAU,90,Color(SAGE,.22),1.,true)
			if data[0]+data[1]==0: atom_view.draw_arc(center,12.,0.,TAU,40,Color(1,1,1,.22),1.5,true)
			for j in data[0]+data[1]:
				var pos := center+Vector2.from_angle(j*2.39)*minf(24.,17.*j)
				atom_view.draw_circle(pos,9.,SAGE if j<data[0] else Color("aeb9bd"),true,-1,true)
				if j<data[0]:
					atom_view.draw_line(pos-Vector2(4,0),pos+Vector2(4,0),INK,1.6,true)
					atom_view.draw_line(pos-Vector2(0,4),pos+Vector2(0,4),INK,1.6,true)
			for j in data[2]:
				var pos := center+Vector2.from_angle(j*TAU/maxi(1,data[2])-.58)*42.
				atom_view.draw_circle(pos,5.5,SAGE,true,-1,true)
				atom_view.draw_line(pos-Vector2(3,0),pos+Vector2(3,0),INK,1.6,true)
		)
		status.position.y=488
		status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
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
	elif first: status.text = Research.atom_state(data)
	elif state.solved.has(i): status.text = "Expérience déjà réussie"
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
	status.add_theme_color_override("font_color",SAGE)

func validate_puzzle():
	if not Research.valid(puzzle,drafts[puzzle]):
		status.text = Experiments.advice(Research.experiment(puzzle),drafts[puzzle]) if puzzle>=Research.FIRST_SET else (Research.atom_advice(drafts[0]) if puzzle==0 else "Essaie encore.   "+Research.HINTS[puzzle])
		status.add_theme_color_override("font_color",GOLD)
		play(148)
		return
	var prize := 0
	if not state.solved.has(puzzle):
		state.solved.append(puzzle)
		prize = state.KNOWLEDGE[puzzle]
		save()
	if puzzle==0 and state.produced==0 and state.bangs==0: return light_up()
	play(780)
	var card = modal("lab","Expérience réussie",true,870.,650.,"check","Le savoir gagné est permanent")
	if puzzle>=Research.FIRST_SET: medallion(card,Research.experiment(puzzle).art,373,122,124)
	else: icon(card,"atom",387,150,SAGE,3.3)
	label(card,Research.NAMES[puzzle],45,268,780,49,26,WHITE,true,1)
	var body := paragraph(card,Research.NOTES[puzzle],92,340,686,132,20)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label(card,reward_text(puzzle) if prize>0 else "Expérience déjà réussie",40,479,790,41,20,SAGE,true,1)
	space.update_research_icons(state.research_rank(true)+state.click_rank,state.research_rank(false)+state.click_rank)
	space.update_unlocks(state)
	space.rocks.enable_physics(state.researched.has("inertia"),state.researched.has("gravity"),state.researched.has("kepler"),state.researched.has("angular"),state.researched.has("radiation"))
	action(card,"Continuer",325,554,220,55,close_dialog,true)
	state.puzzle_wait = state.FIRST_INVITATION if puzzle==0 else maxf(state.puzzle_wait,state.INVITATION_INTERVAL)
	save()

## Premier atome : la sphère de Matière, sombre jusque-là, s'allume devant le joueur.
func light_up():
	state.puzzle_wait=state.FIRST_INVITATION
	close_dialog()
	space.travel_to(0)
	space.works.ignite()
	space.pulse=1.
	choir.chime(293.66,-7.,.1)
	choir.chime(440.,-7.,.45)
	choir.chime(587.33,-5.,.8)
	helper=0.
	refresh()
	save()

func archive_entries()->Array:
	var names:=state.atlas.duplicate()
	for i in state.credited.size():
		if state.credited[i]!="0": names.append(Landmarks.NAMES[i])
	if not C.less(state.credited[6],"2"): names.append(Landmarks.SECOND_GIANT)
	for i in state.solved:
		if not names.has(Research.NAMES[int(i)]): names.append(Research.NAMES[int(i)])
	return names

# Pages d'un chapitre. La Chronique montre aussi ses pages pâlies.
func chapter_entries(chapter:int)->Array:
	if chapter==0: return ["chronique:titre"]+Chronicle.PAGES.map(func(page): return "chronique:"+page.id)
	return archive_entries().filter(func(key): return Atlas.chapter(key)==chapter)

func atlas(direction:=0):
	var reading:bool=dialog=="atlas" and is_instance_valid(reader)
	if not reading:
		close_dialog()
		clear(notice)
		dialog="atlas"
		hint.hide()
		for part in [dock,tally]: part.hide()
		space.hide()
		reader=preload("reader.gd").new()
		put(overlay,reader,0,0,1440,880)
		reader.build(self)
		reader.mouse_filter=MOUSE_FILTER_STOP
		direction=0
		open_returned()
	var chapters:=range(Atlas.CHAPTERS.size()).filter(func(i): return not chapter_entries(i).is_empty())
	if not chapters.has(archive_chapter): archive_chapter=0
	var entries:=chapter_entries(archive_chapter)
	archive_page=clampi(archive_page,0,maxi(0,2*floori((entries.size()-1)/2.)))
	var spread:=book_spread()
	# D'un chapitre à l'autre, plusieurs feuilles tournent ensemble.
	var jump:=absf(spread[0].folio-reader.get_meta("folio",spread[0].folio))*.5
	reader.set_meta("folio",spread[0].folio)
	reader.open_at(spread,direction,1 if jump<2. else clampi(1+roundi(jump/6.),2,5))
	reader.set_tabs(chapters,archive_chapter)
	# Les doubles pages voisines s'impriment pendant la lecture.
	reader.ahead=[]
	for step in [1,-1,2]:
		var after:=next_spread(signi(step))
		if absi(step)==2 and not after.is_empty(): after=next_spread(1,after[0],after[1])
		if not after.is_empty(): reader.ahead+=book_spread(after[0],after[1])
	reader.arrows[0].disabled=next_spread(-1).is_empty()
	reader.arrows[2].disabled=reader.arrows[0].disabled
	reader.arrows[1].disabled=next_spread(1).is_empty()
	reader.arrows[3].disabled=reader.arrows[1].disabled
	reader.count.text=" – ".join([Folio.roman(spread[0].folio),Folio.roman(spread[1].folio)].filter(func(mark): return mark!=""))
	refresh()

# Le livre s'ouvre de lui-même à la page dont l'encre vient de revenir.
func open_returned():
	var back:=Chronicle.returned(state)
	var known:Array=state.comfort.get("chronicle",[])
	var fresh:=back.filter(func(i): return not known.has(Chronicle.PAGES[i].id))
	state.comfort["chronicle"]=back.map(func(i): return Chronicle.PAGES[i].id)
	if known.is_empty(): # Première lecture : la page de titre et l'avant-propos.
		archive_chapter=0
		archive_page=0
	elif not fresh.is_empty():
		archive_chapter=0
		archive_page=2*floori((fresh[0]+1)/2.)

func returned_pages()->int:
	var known:Array=state.comfort.get("chronicle",[])
	if known.is_empty(): return 0
	return Chronicle.returned(state).filter(func(i): return not known.has(Chronicle.PAGES[i].id)).size()

# Le livre posé dans l'Arche montre la double page en cours, imprimée en petit. Quand
# une page retrouve son encre, il s'y ouvre tout seul.
var dressed:=""
func dress_book(back:int):
	if dialog!="" or in_flight>0. or not state.built.has("archives") or DisplayServer.get_name()=="headless": return
	var mark:="%d|%d|%d" % [archive_chapter,archive_page,back]
	if mark==dressed: return
	var moving:=dressed!=""
	if returned_pages()>0:
		var known:Array=state.comfort.chronicle
		var fresh:=Chronicle.returned(state).filter(func(i): return not known.has(Chronicle.PAGES[i].id))
		archive_chapter=0
		archive_page=2*floori((fresh[0]+1)/2.)
		mark="%d|%d|%d" % [archive_chapter,archive_page,back]
	dressed=mark
	var press:=preload("printer.gd").new()
	add_child(press)
	var looks:=book_spread().map(func(spec): return press.print_page(spec,.6))
	while not press.ready_to_read(): await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if mark==dressed and is_inside_tree():
		var prints:=[]
		for look in looks:
			var image:Image=look.ink.get_image()
			if image==null: break
			image.generate_mipmaps()
			prints.append(look.merged({"ink":ImageTexture.create_from_image(image)},true))
		if prints.size()==2: space.works.show_pages(prints,moving)
	press.queue_free()

func book_spread(chapter:=archive_chapter,page:=archive_page)->Array:
	var entries:=chapter_entries(chapter)
	var before:=0
	for i in chapter: before+=2*ceili(chapter_entries(i).size()/2.)
	var spread:=[]
	for side in 2:
		var at:=page+side
		spread.append(page_spec(entries[at] if at<entries.size() else "",side,before+at+1,chapter))
	return spread

# Ce que l'imprimeur doit savoir d'une page.
func page_spec(key:String,side:int,folio:int,chapter:=archive_chapter)->Dictionary:
	var spec:={"key":"%s@%d" % [key,folio],"side":side,"folio":folio,"chapter":"Chronique du monde" if chapter==0 else Atlas.CHAPTERS[chapter]}
	if key=="":
		# Un chapitre impair finit sur une page à lui, jamais sur du vide.
		var bodies:=0.
		for amount in state.credited: bodies+=amount.to_float()
		var closing:=Atlas.closing(chapter,chapter>0 or state.finished(),[number(bodies),number(state.credited[16].to_float()),str(state.solved.size()),str(state.known_collector)])
		spec.merge(closing)
		spec.key="fin %d %s" % [chapter,str(hash(closing.body))]
		return spec
	if key.begins_with("chronique:"):
		var id:=key.get_slice(":",1)
		var back:=Chronicle.returned(state).size()
		if id=="titre":
			spec.merge({"mode":"title","folio":0,"chapter":"","key":"titre %d" % back,"source":"%d pages sur %d ont retrouvé leur encre" % [back,Chronicle.PAGES.size()]},true)
			return spec
		var text:Dictionary=Chronicle.PAGES[Chronicle.index(id)]
		if not Chronicle.open(text,state):
			spec.merge({"mode":"faded","key":spec.key+" pâle","title":text.title,"date":text.date,"promise":Chronicle.promise(text)})
			return spec
		for part in ["title","date","body","caption","source","plate"]: if text.has(part): spec[part]=text[part]
		if text.has("photo"): spec.merge({"picture":Atlas.PHOTOS[text.photo][0],"photo":true})
		elif text.has("art"): spec.picture=Atlas.portrait("chronique_%d" % text.art)
		if id=="nouveau":
			var bodies:=0.
			for amount in state.credited: bodies+=amount.to_float()
			spec.facts={"left":[[number(bodies),"astres"],[number(state.credited[16].to_float()),"galaxies"],[str(state.bangs),"Big Bang"]],
				"right":[[str(state.solved.size()),"expériences"],[str(state.known_collector),"collecteurs"],[str(archive_entries().size()),"savoirs"]]}
		return spec
	var entry:=Atlas.entry(key)
	for part in ["title","body","caption","source","plate","picture","photo"]: if entry.has(part): spec[part]=entry[part]
	return spec

# Chapitre et page de la double page voisine, vide au bout du livre.
func next_spread(step:int,from:=archive_chapter,at:=archive_page)->Array:
	var page:=at+step*2
	if page>=0 and page<chapter_entries(from).size(): return [from,page]
	var chapter:=from+step
	while chapter>=0 and chapter<Atlas.CHAPTERS.size():
		var count:=chapter_entries(chapter).size()
		if count>0: return [chapter,0 if step>0 else 2*floori((count-1)/2.)]
		chapter+=step
	return []

func flip_archive(step:int):
	var spread:=next_spread(step)
	if spread.is_empty(): return
	archive_chapter=spread[0]
	archive_page=spread[1]
	atlas(step)

func open_chapter(chapter:int):
	if chapter==archive_chapter and archive_page==0: return
	var way:=1 if chapter>archive_chapter else -1
	archive_chapter=chapter
	archive_page=0
	atlas(way)

func read_entry(key):
	var index:=chapter_entries(Atlas.chapter(key)).find(key)
	if index<0: return
	atlas()
	archive_chapter=Atlas.chapter(key)
	archive_page=2*floori(index/2.)
	atlas()

func big_bang():
	if not state.big_bang_discovered: return
	state.comfort["bang_seen"]=state.bangs+1
	state.comfort["gain_seen"]=state.gain()
	var card = modal("bang","Big Bang",true,1040.,560.,"bang")
	card.name="Bang"
	# À gauche : ce que ce cycle rapporterait, et ce que cela coûte.
	bang_sheet={}
	bang_sheet.gain=label(card,"",36,92,470,72,54,WHITE,true)
	bang_sheet.gauge=gauge(card,38,176,440,4.)
	bang_sheet.value=label(card,"",38,188,440,24,14,MUTED)
	var over:bool=state.bangs>=8 or state.finished() # Il n'y en aura plus d'autre.
	var facts:=[["Production de base",""],["Tu gardes","Bonus, Atlas, expériences, rencontres"],["Tu repars sans","Matière, machines, plans, univers"]].slice(0,1 if over else 3)
	for part in [bang_sheet.gauge,bang_sheet.value]: part.visible=not over
	for i in facts.size():
		label(card,facts[i][0],38,232+i*38,150,30,15,MUTED)
		var value:=label(card,facts[i][1],188,232+i*38,290,30,15,WHITE,i==0,2)
		if i==0: bang_sheet.power=value
	status=paragraph(card,"",38,290 if over else 364,440,62,15,MUTED)
	var btn=action(card,"Déclencher le Big Bang",36,452,444,66,arm_bang,true,20)
	dress(btn,LACQUER,Color("d9493b"),Color(1,1,1,.45),Color("fff5ee"),24)
	btn.name="Reset"
	btn.visible=not over
	# À droite : les bonus acquis. Ils se choisissent juste après le Big Bang.
	label(card,"Bonus permanents",540,96,300,30,18,WHITE,true)
	if state.points>0: label(card,"%d point%s en réserve" % [state.points,"s" if state.points>1 else ""],740,96,264,30,15,MUTED,false,2)
	var effects:=["+5 % de production par niveau","+12 % par clic, par niveau","10 % plus rapide par niveau","10 % plus rapides par niveau","13 % moins chères par niveau"]
	var glyphs:=["collector","atom","foundry","automates","lab"]
	for i in state.PRESTIGE_NAMES.size():
		var y:=140.+i*64.
		var row:=panel(card,540,y,464,56,TILE,CLEAR,22)
		row.mouse_filter=MOUSE_FILTER_STOP
		icon(row,glyphs[i],18,14,WHITE)
		label(row,state.PRESTIGE_NAMES[i],62,6,260,24,16,WHITE,true)
		label(row,effects[i],62,28,270,20,14,MUTED)
		pips(row,330,23,116,5,state.prestige_ranks[i],10.)
	if not over: label(card,"Tes points se répartissent juste après.",540,470,464,30,14,MUTED,false,1)
	update_bang()
	refresh()

# Un premier appui arme le bouton, le second déclenche : tout repart de zéro.
var bang_armed:=-99.
func arm_bang():
	var now:=Time.get_ticks_msec()/1000.
	if now-bang_armed<6. and now-bang_armed>.25:
		bang_armed=-99.
		reset_universe()
		return
	bang_armed=now
	overlay.get_node("Bang/Reset").text="Confirmer : tout repart de zéro"
	play(196)

func factor(value:float)->String:
	return ("%.1f" % value).replace(".",",") if value<100. else number(value)

func update_bang():
	if bang_sheet.is_empty(): return
	var over:bool=state.bangs>=8 or state.finished()
	bang_sheet.gain.text="%d renaissance%s" % [state.bangs,"s" if state.bangs>1 else ""] if over else dock.points(state.gain())
	bang_sheet.gauge.set_value(float(state.cycle_value)/maxf(1.,float(state.next_point())))
	bang_sheet.value.text="Prochain point à %s de valeur lancée" % C.compact(state.next_point())
	bang_sheet.power.text="× "+number(state.multiplier())+("" if over else "   →   × "+number(state.multiplier()*3.))
	var text := ""
	if state.bangs>=8: text = "C’est le maximum : cet univers est le dernier."
	elif state.finished(): text = "Ton univers est complet."
	elif not state.challenge.is_empty(): text = "Termine d’abord l’épreuve du stock hors ligne."
	elif state.construction!=-1: text = "Lance d’abord le corps en fabrication."
	elif not state.can_reset(): text = "Disponible à partir d’une valeur lancée de %s." % C.compact(state.threshold())
	else: text = "Renaître triple ta production. Attendre rapporte des points." if state.maturity()<=1. else "Univers mûr : production × %s. Un Big Bang remet cette maturité à zéro." % factor(state.maturity())
	status.text = text
	var button:Button=overlay.get_node("Bang/Reset")
	button.disabled = not state.can_reset()
	if Time.get_ticks_msec()/1000.-bang_armed>6.: button.text="Déclencher le Big Bang"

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
	elif not horizon.active and dialog not in ["win","genesis"] and not intro and hush<12.7:
		horizon.wake(state.comfort,space.rocks.navigation.heading(),not (whole and fresh_universe) and not sky_begins)
	if state.sent=="0" or not horizon.awakened(): sky_begins=true
	elif horizon.active: sky_begins=false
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
	# Quitter en plein film le rejoue au lancement suivant, mais une seule fois, au cas
	# où un ordinateur ne le supporterait pas.
	if not state.comfort.has("finale_seen") and not state.comfort.has("finale_again"): state.comfort["finale_running"]=true
	state.comfort["finale_seen"]=true
	finale.ended.connect(func(): state.comfort.erase("finale_running"))
	fresh_universe=true
	space.rocks.horizon.prepare()
	save()

func reset_universe():
	var past:Array=state.bodies.duplicate()
	var points_won:float=state.gain()
	if not state.reset_cycle(): return
	feats.best("patience",points_won)
	study_places.clear()
	stop_finding()
	# Un envoi encore en vol disparaît avec son univers, ses repères aussi.
	signs.salvos.clear()
	watching_salvo=false
	in_flight=0.
	passages.finish()
	duties.finish(false)
	threats.renew()
	space.rebirth()
	science_queue.clear()
	open_genesis(past)
	save()

const Genesis=preload("res://genesis.gd")
var genesis:Control
# La cinématique, puis la répartition obligatoire des points. Sans quantités
# passées, on reprend une répartition interrompue par une fermeture du jeu.
func open_genesis(past:Array=[]):
	close_dialog()
	clear(notice)
	dock.close()
	dialog="genesis"
	for part in [dock,tally]: part.hide()
	hint.hide()
	genesis=Genesis.new()
	genesis.portraits=portraits
	genesis.past=past
	put(overlay,genesis,0,0,1440,880)
	genesis.build(self)
	genesis.start(not past.is_empty())
	space.hide()

func leave_genesis():
	close_dialog()
	genesis=null
	space.burst=1.
	space.update_unlocks(state)
	discover("Big Bang")
	announce("Univers n° %d" % (state.bangs+1),"Il est vide, et tout est à refaire. Ta production de base est multipliée par %s." % number(state.multiplier()))
	save()

func settings():
	if not state.challenge.is_empty(): return
	var card = modal("settings","Réglages",true,1040.,720.)
	var rows:=[
		["Souris",[[false,"Regard"],[true,"Curseur"]],state.comfort.has("free_mouse"),func(value): choose("free_mouse",value); settings()],
		["Sensibilité",[[0,"Douce"],[1,"Normale"],[2,"Vive"]],gaze.pace(),func(value): state.comfort["gaze_pace"]=value; save(); settings()],
		["Son",[[0,"Coupé"],[1,"Doux"],[2,"Normal"]],0 if not state.sound else 1 if state.comfort.has("quiet") else 2,set_volume],
		["Voix de l’univers",[[false,"Avec"],[true,"Sans"]],state.comfort.has("no_ambience"),func(value): choose("no_ambience",value); settings()],
		["Affichage",[[true,"Plein écran"],[false,"Fenêtre"]],get_window().mode==Window.MODE_FULLSCREEN,func(value): if value!=(get_window().mode==Window.MODE_FULLSCREEN): toggle_screen(); settings()],
		["Graphismes",[[0,"Légers"],[1,"Fluides"],[2,"Détaillés"]],graphics_level(),choose_graphics],
		["Éclairs",[[false,"Normaux"],[true,"Adoucis"]],state.comfort.has("soft_flashes"),func(value): choose("soft_flashes",value); apply_comfort(); settings()],
		["Buses",[[0,"Toujours"],[1,"Parfois"],[2,"Jamais"]],int(state.comfort.get("nozzles",0)),func(value): state.comfort["nozzles"]=value; apply_comfort(); save(); settings()]]
	# Pour les essais seulement : absent de l'application exportée.
	if OS.is_debug_build(): rows.append(["Vitesse de test",[[false,"Normale"],[true,"× 30"]],state.fast,func(value): if value!=state.fast: settings_speed()])
	for i in rows.size():
		var y:=96.+i*50.
		label(card,rows[i][0],38,y,180,42,16,WHITE)
		segments(card,rows[i][1],rows[i][2],248,y,280,42,rows[i][3],14)
	if state.sealed>0: action(card,"Récupérer le stock hors ligne   ·   "+number(state.sealed),36,512,492,48,offline,true,15)
	var extras:=[["Revoir la traversée",begin_intro],["Crédits",show_credits]]
	if state.finished(): extras.insert(1,["Revoir la fin",victory])
	var wide:=(492.-(extras.size()-1)*10.)/extras.size()
	for i in extras.size(): action(card,extras[i][0],36.+i*(wide+10.),570,wide,48,extras[i][1],false,15)
	action(card,"Reprendre la mission",36,632,340,56,close_dialog,state.sealed<=0,18)
	action(card,"Quitter",386,632,142,56,quit_game,false,16)
	# Aide-mémoire du clavier.
	var keys:=[[walk_keys(),"Marcher"],[["Maj"],"Courir"],[["Espace"],"Sauter, se lever"],[["E"],"S’asseoir"],[["R"],"Réagir, réparer"],[["1","…","6"],"Machines, deux fois : y aller"],[["Entrée"],"Faire l’action proposée"],[["C"],"Carnet de défis"],[["F"],"Chercher une famille"],[["O"],"Observatoire"],[["M"],"Carte"],[["L"],"Registre"],[["Tab"],"Machine suivante"],[["Alt"],"Afficher le curseur"],[["Échap"],"Fermer, réglages"]]
	for i in keys.size():
		var y:=96.+i*39.
		var x:=600.
		for key in keys[i][0]:
			var w:=maxf(32.,18.+heavy.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)
			keycap(card,key,x,y,w,31.)
			x+=w+5.
		label(card,keys[i][1],780,y,240,31,15,MUTED)

# Écran plus large que 1440 × 880 : l'interface se centre, les fonds s'étirent.
func fit_screen():
	Frame.side=maxf(0.,(get_viewport().get_visible_rect().size.x-Frame.SIZE.x)*.5)
	position=Vector2(Frame.side,0.)
	for node in get_tree().get_nodes_in_group("wide"): Frame.stretch(node)

# 0 légers, 1 fluides, 2 détaillés.
func graphics_level()->int:
	return 2 if state.graphics_detail else 0 if state.comfort.has("light") else 1

func set_graphics(level:int):
	state.graphics_detail=level==2
	if level==0: state.comfort["light"]=true
	else: state.comfort.erase("light")
	apply_graphics()

func apply_graphics():
	var level:=graphics_level()
	space.rocks.detail_limit=[160,400,700][level]
	get_viewport().msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][level]
	get_viewport().scaling_3d_scale=.7 if level==0 else 1.
	plain_glass=level==0
	if is_inside_tree():
		for pane in get_tree().get_nodes_in_group("glass"): pane.material.shader=glass_shader()

func choose_graphics(level:int):
	if level==graphics_level(): return
	state.comfort["graphics_chosen"]=true # Le jeu n'y touche plus.
	set_graphics(level)
	save()
	settings()

# Un ordinateur qui peine passe seul au réglage inférieur, tant que le joueur n'a
# rien choisi. Deux mesures de suite sont nécessaires : une sauvegarde, un film ou
# une fenêtre cachée ne comptent pas.
const SLOW_FRAME:=1./38.
const SLOW_SPAN:=6.
var pace_time:=0.
var pace_frames:=0
var pace_wait:=8.
var pace_slow:=0
## Y aller et agir : la touche Entrée, le bandeau et la barre du bas passent par ici.
func go_and_use(id:int):
	if id<0 or dialog!="" or intro: return
	dock.close()
	space.travel_to(id)
	space.on_arrival=func(): if dialog=="": use_machine(id)

func act_now()->bool:
	if threats.busy() or intro: return false
	if missions.act(): return true
	if first_step()=="" or step_place<0: return false
	if step_place==0 and state.solved.has(0): space.travel_to(0) # On y récolte à la main.
	else: go_and_use(step_place)
	return true

func watch_pace(dt:float):
	if state.comfort.has("graphics_chosen") or graphics_level()==0: return
	if dialog!="" or in_flight>0. or threats.busy() or not get_window().has_focus():
		pace_wait=2.
		pace_time=0.
		pace_frames=0
		return
	pace_wait-=dt
	if pace_wait>0.: return
	pace_time+=dt
	pace_frames+=1
	if pace_time<SLOW_SPAN: return
	pace_slow=pace_slow+1 if pace_time/pace_frames>SLOW_FRAME else 0
	pace_time=0.
	pace_frames=0
	if pace_slow<2: return
	pace_slow=0
	pace_wait=8.
	set_graphics(graphics_level()-1)
	save()
	if not beginning(): announce("Graphismes allégés","L’image était saccadée sur cet ordinateur. Tu peux changer ce choix dans les réglages.")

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
	# Les automates travaillent toujours ; seul le spectacle de leurs buses change.
	space.rocks.set_nozzle_rest([0.,75.,INF][clampi(int(state.comfort.get("nozzles",0)),0,2)])

func show_credits():
	var sheet:=Credits.new()
	sheet.portraits=portraits
	add_child(sheet)
	sheet.build()
	# Deux plaques de verre l'une sur l'autre brouilleraient la lecture.
	if dialog=="settings":
		overlay.hide()
		sheet.tree_exited.connect(overlay.show)

func toggle_sound():
	state.sound = not state.sound
	settings()
	play(523)

func settings_speed():
	toggle_speed()
	settings()

func toggle_screen():
	var win := get_window()
	var whole:=win.mode!=Window.MODE_FULLSCREEN
	win.mode = Window.MODE_FULLSCREEN if whole else Window.MODE_WINDOWED
	choose("fullscreen",whole)

func quit_game():
	save(true)
	get_tree().quit()

func offline():
	var card = modal("offline","Stock hors ligne",true,870.,630.,"bell")
	label(card,"+"+number(state.sealed)+" matière",40,109,790,52,29,SAGE,true)
	if state.challenge.is_empty():
		paragraph(card,"Le stock contient 5 % de ta production normale pendant ton absence, sur quatre heures maximum. Identifie deux isotopes neutres pour le récupérer.\n\nUne seule tentative de 30 secondes. Une erreur ou la fin du temps efface ce stock.",40,201,780,230,21,WHITE)
		action(card,"Abandonner le stock",40,539,291,54,resolve_offline.bind(false))
		action(card,"Commencer    ·    30 s",481,539,350,54,start_offline,true).disabled = not state.solved.has(0)
		if not state.solved.has(0): label(card,"Crée d’abord ton premier atome.",40,458,779,45,19,GOLD)
		return
	timed_label = label(card,"",555,100,268,60,28,GOLD,true,2)
	paragraph(card,"Choisis 2 atomes neutres du même élément qui totalisent %d neutrons. Même élément : autant de protons (p+). Neutre : autant d’électrons (e−) que de protons." % state.challenge.target,40,183,790,113,21,WHITE)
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
	gaze.adapt()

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
	ledger.families=shown_families()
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
			KEY_ESCAPE,KEY_BACKSPACE:
				if not observatory.back(): close_dialog()
			KEY_B,KEY_O: close_dialog()
			KEY_SPACE,KEY_I: observatory.toggle_desk()
			KEY_TAB: observatory.cycle(-1 if event.shift_pressed else 1)
			KEY_EQUAL,KEY_KP_ADD,KEY_PLUS: observatory.zoom_by(1.6)
			KEY_MINUS,KEY_KP_SUBTRACT: observatory.zoom_by(1./1.6)
			KEY_HOME: observatory.overview()
			KEY_V: observatory.toggle_tour()
			KEY_E,KEY_ENTER: observatory.aim_at(gaze.CENTER)
		if event.keycode!=KEY_ESCAPE or is_instance_valid(observatory): get_viewport().set_input_as_handled()
		return
	# Un bouton des instruments garde ses clics.
	if event is InputEventMouse and not dragging and observatory.over_desk(event.position): return
	if event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			observatory.zoom_by(pow(1.22,event.factor if event.button_index==MOUSE_BUTTON_WHEEL_UP else -event.factor),event.position)
		elif event.button_index==MOUSE_BUTTON_RIGHT and event.pressed: observatory.back()
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				dragging=true
				moved=false
				origin=event.position
			elif dragging:
				dragging=false
				if not moved: observatory.aim_at(event.position)
	elif event is InputEventMouseMotion and not dragging: observatory.hover(event.position)
	elif event is InputEventMouseMotion and dragging:
		if moved or origin.distance_to(event.position)>4.:
			moved=true
			observatory.drag(event.relative)
	elif event is InputEventMagnifyGesture: observatory.zoom_by(event.factor,event.position)
	elif event is InputEventPanGesture: observatory.zoom_by(pow(1.10,-event.delta.y),event.position) # Pavé tactile.

func _input(event):
	event=make_input_local(event) # Positions dans le repère de l'interface.
	var aiming:bool=gaze.steering and event is InputEventMouse
	if aiming:
		# Le curseur est au centre : aucun bouton de l'écran ne doit recevoir ce geste.
		event.position=gaze.CENTER
		get_viewport().set_input_as_handled()
		if event is InputEventMouseMotion:
			gaze.look(event)
			return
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
	if key and event.keycode==KEY_C and dialog in ["","log"] and not intro and missions.active():
		if dialog=="log": close_dialog()
		else: open_log()
		return
	if key and event.keycode==KEY_M and dialog in ["","map","observe"] and not intro:
		show_universe_map()
		get_viewport().set_input_as_handled()
		return
	if key and event.keycode==KEY_F and dialog in ["","observe"] and not intro:
		toggle_finder()
		get_viewport().set_input_as_handled()
		return
	if dialog=="map" and key and universe_map.handle_key(event):
		get_viewport().set_input_as_handled()
		return
	if dialog=="observe":
		observation_input(event,key)
		return
	if dialog=="" and key and event.keycode==KEY_O:
		toggle_observatory()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not dragging and not aiming:
		# L'aiguille est dans le bandeau : un clic posé dessus doit l'arrêter.
		if not intro and interface_covers(event.position) and not (threats.aligning and alert.covers(event.position)): return
	if intro:
		if key and event.keycode==KEY_ESCAPE: enter_ship()
		elif not playing and ((event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT) or (key and event.keycode in [KEY_ENTER,KEY_SPACE])):
			begin_transmission()
		elif lever>0. and ((event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT) or (key and event.keycode in [KEY_ENTER,KEY_SPACE,KEY_E])):
			pull_lever()
		get_viewport().set_input_as_handled()
		return
	if dialog=="genesis": return
	if dialog=="" and threats.aligning:
		if (key and event.keycode in [KEY_SPACE,KEY_ENTER]) or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT):
			threats.ignite()
			get_viewport().set_input_as_handled()
			return
	# Un clic sur une roche tire aussitôt, même si une machine est devant.
	if dialog=="" and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and (threats.catch(event.position) or duties.catch(event.position)):
		get_viewport().set_input_as_handled()
		return
	if key and event.keycode==KEY_ESCAPE and state.challenge.is_empty():
		if dialog=="lab" and not state.solved.has(0):
			get_viewport().set_input_as_handled()
			return
		if dialog=="premiere": confirm() # À lire d'abord : Échap ne ferme qu'une fois le bouton prêt.
		elif dialog=="research" and is_instance_valid(desk) and desk.put_back(): pass # On repose d'abord la feuille.
		elif dialog!="": close_dialog()
		elif dock.opened>=0: dock.close()
		elif signs.family>=0: stop_finding()
		else: settings()
		get_viewport().set_input_as_handled()
		return
	if key and (confirm() if event.keycode in [KEY_ENTER,KEY_KP_ENTER] else browse(event.keycode)):
		get_viewport().set_input_as_handled()
		return
	if dialog!="": return
	if key and event.physical_keycode>=KEY_1 and event.physical_keycode<=KEY_6:
		var rank:int=event.physical_keycode-KEY_1
		if rank<dock.shown.size():
			# Deux appuis rapides : on y va, comme avec un double clic.
			var now:=Time.get_ticks_msec()
			if rank==last_rank and now-last_rank_time<380: dock.go(dock.shown[rank])
			else: dock.toggle(dock.shown[rank])
			last_rank=rank
			last_rank_time=now
		get_viewport().set_input_as_handled()
		return
	if key and event.keycode==KEY_R:
		# Réagir : le levier pendant une alerte, sinon la fissure à réparer.
		dock.close() # Le regard reprend la main, même si un tiroir était resté ouvert.
		if alert.banner.visible: alert.go_to_lever()
		elif not threats.breaches.is_empty(): alert.show_breach()
		get_viewport().set_input_as_handled()
		return
	if key and event.keycode==KEY_TAB and signs.family>=0:
		signs.step(-1 if event.shift_pressed else 1)
		get_viewport().set_input_as_handled()
		return
	if key and event.keycode==KEY_E:
		if space.seated: space.stand_up()
		elif space.focus>=0 and space.focus!=space.BENCH:
			# E agit comme un clic sur ce qu'on vise.
			origin=gaze.CENTER if gaze.steering else get_local_mouse_position()
			use_machine(space.focus)
		else:
			var angle:float=space.bench_angle(space.player_position,1.3)
			if angle!=INF and absf(space.player_position.x)>2.: space.sit(angle,space.player_position.x>0.)
		refresh()
		get_viewport().set_input_as_handled()
		return
	if key and event.keycode==KEY_SPACE:
		if space.jump(): feats.count("saut")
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
			if gaze.steering:
				if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]: space.magnify(event.factor if event.button_index==MOUSE_BUTTON_WHEEL_UP else -event.factor)
			else: space.turn((-6 if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_LEFT] else 6)*event.factor,0)
	if event is InputEventMouseMotion and dragging:
		if moved or origin.distance_to(event.position)>6:
			moved = true
			hold = 0
			looking = false
			clicked = -1
			watching_salvo=false
			space.turn(-event.relative.x*.175,event.relative.y*.12)
	if event is InputEventMagnifyGesture and gaze.steering: space.magnify((event.factor-1.)*8.)
	if event is InputEventPanGesture:
		looking = false
		# Le regard suit déjà le curseur : deux doigts règlent la loupe, comme la molette.
		if gaze.steering: space.magnify(-event.delta.y*.35)
		else: space.turn(event.delta.x*2.7,event.delta.y*1.35)

# Entrée vaut un clic sur le bouton principal de l'écran, s'il n'y en a qu'un.
# Le Big Bang se déclenche toujours à la souris.
func confirm()->bool:
	if dialog=="bang": return false
	if dialog=="" and dock.opened<0: return act_now()
	var shown:=(dock if dialog=="" else overlay).find_children("*","Button",true,false).filter(func(btn): return btn.has_meta("main") and btn.is_visible_in_tree() and not btn.disabled)
	if shown.size()!=1: return false
	shown[0].pressed.emit()
	return true

# Les flèches changent de page, de feuille ou de famille.
func browse(code:int)->bool:
	var x:=int(code==KEY_RIGHT)-int(code==KEY_LEFT)
	var y:=int(code==KEY_DOWN)-int(code==KEY_UP)
	if x==0 and y==0: return false
	match dialog:
		"atlas": if x!=0: flip_archive(x)
		"research": pick_sheet(posmod(research_sheet+x+y,maxi(1,space.papers.order.size())))
		"forge","factory":
			var kind:=forge_choice+x+6*y
			if kind>=0 and kind<shown_families(): choose_family(kind)
		_: return false
	return true

func observe_body(point:Vector2):
	if passages.catch(point): return
	if not space.through_glass(Frame.ray(space.camera,point)): return
	var choice:Array=space.rocks.choose(point,space.camera)
	var object:Dictionary=choice[0]
	if object.is_empty(): return
	var ratio:float=object.diameter_m/Astro.SHIP_M
	var relative_size := ("%.3f" % ratio).rstrip("0").rstrip(".").replace(".",",") if ratio<1000. else number(ratio)
	announce(object.landmark if object.get("landmark","")!="" else C.NAMES[object.kind],"Diamètre : "+Astro.length_text(object.diameter_m)+"\nDistance : "+Astro.length_text(object.distance_m)+"\n"+relative_size+" × la longueur de l’Arche (24 m).")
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
	var pointer:Vector2=gaze.CENTER if gaze.steering else get_local_mouse_position()
	var id:int = -1 if not gaze.steering and interface_covers(pointer) else space.hit(pointer)
	if id!=space.focus:
		space.focus = id
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if id!=-1 else Input.CURSOR_ARROW)
		refresh()
	if dragging and clicked==0 and not moved and (not gaze.steering or space.focus==0):
		held_for += dt
		if held_for>=.22:
			hold = 1.
			held_for -= .11
			use_machine(0)

func _process(dt):
	poll_save()
	if is_instance_valid(menu): return
	choir.step(dt)
	if intro:
		if playing:
			elapsed += brink(dt)
			credit.visible=elapsed<3.
			transmission(elapsed)
		return
	if state.allocating() and dialog!="genesis": open_genesis()
	if state.finished() and not state.comfort.has("finale_seen") and dialog=="" and in_flight<=0. and not threats.busy() and state.milestone_events.is_empty() and state.challenge.is_empty(): victory()
	if state.solved.has(0) and dialog!="lab" and dialog!="offer" and dialog!="offline":
		state.puzzle_wait=maxf(0.,state.puzzle_wait-dt)
	if dialog=="" and not dragging and in_flight<=0 and state.puzzle_wait<=0 and state.credited[0]!="0" and not threats.busy():
		var next := next_puzzle(true)
		if next>=0: offer_puzzle(next)
	watch_pace(dt)
	update_horizon()
	if dialog=="": helper -= dt # Une consigne ne s'use pas derrière un écran.
	in_flight -= dt
	hush=maxf(0.,hush-dt)
	if not followed.is_empty():
		# La vue accompagne l'astre jusqu'à son arrivée ; ensuite, au moindre geste, elle cesse.
		if hush<=0. or (followed.age>4. and Time.get_ticks_msec()-last_touch<400) or not is_instance_valid(followed.get("body")): followed={}
		elif followed.body.visible and followed.age>.6: space.look_at_sky(followed.body.global_position-space.camera.global_position,4.)
	whisper[1]-=dt
	cards_wait-=dt
	click_age+=dt
	process_novas(dt)
	cockpit_input(dt)
	state.advance(dt)
	if not state.big_bang_discovered and state.level>=6 and state.can_reset() and dialog=="" and in_flight<=0:
		state.big_bang_discovered=true
		space.face_station(3)
		space.dim=3.
		play(98)
		announce("Transmission de l’Arche","Un bouton rouge vient de s’activer : le Big Bang.")
	if state.maturity()>1. and not state.finished() and not state.comfort.has("mature_told") and dialog=="" and in_flight<=0:
		state.comfort["mature_told"]=true
		announce("Ton univers mûrit","Sans nouveau Big Bang, il se densifie : ta production augmente à mesure que tu le peuples. Un Big Bang remettrait cette maturité à zéro.")
	if not state.milestone_events.is_empty() and dialog=="" and in_flight<=0 and not threats.busy():
		if completing.is_empty(): complete_family(state.milestone_events.pop_front())
	if not completing.is_empty():
		completing[1]-=dt
		if completing[1]<=0. and dialog=="": show_completed(completing[0])
	process_factory_launches()
	process_births()
	process_studies(dt)
	process_arrivals()
	process_first_sights()
	process_stellar_events()
	feats.step(dt)
	if not feats.fresh.is_empty():
		missions.celebrate(feats.fresh.pop_front())
		feats.fresh.clear()
	missions.step(dt)
	if not threats.busy(): passages.step(dt)
	threats.step(dt)
	duties.step(dt)
	alert.step(dt)
	supernova_wait=maxf(0.,supernova_wait-dt)
	sky_news_wait=maxf(0.,sky_news_wait-dt)
	space.update_fabrication(state.construction,state.remaining,state.construction_total,dt)
	if not state.challenge.is_empty():
		var seconds: float = state.challenge.deadline-Time.get_unix_time_from_system()
		if seconds<=0: resolve_offline(false)
		elif timed_label: timed_label.text = ("%.1f s" % seconds).replace(".",",")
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
