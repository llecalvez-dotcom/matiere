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
var save_path := "user://arche.json"
var state := preload("res://economy.gd").new()
var space := preload("res://space.gd").new()
var hud := Control.new()
var overlay := Control.new()
var notice := Control.new()
var toast_time := 0.0
var save_time := 0.0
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
	add_child(score)
	for kind in 2:
		for i in mini(state.bodies[kind],45): space.rocks.launch(kind,false)
	for layer in [hud,notice,overlay]:
		put(self,layer,0,0,1440,880)
	build_hud()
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
	shade.gradient.colors = PackedColorArray([Color("040d1500"),Color("040d15ea")])
	var edge := TextureRect.new()
	edge.texture = shade
	edge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	put(hud,edge,0,765,1440,115)
	stock_label = label(hud,"",31,812,550,48,20,WHITE,true)
	progress = label(hud,"",921,812,486,48,19,WHITE,true,2)
	hint = panel(hud,230,713,980,60,Color("06111aea"),Color("41556073"),24)
	caption = label(hint,"",9,4,962,52,21,WHITE,true,1)
	credit = label(hud,"NGC 1232   ·   ESO   /   CC BY 4.0   ·   Mise en scène animée",29,817,780,42,16,WHITE)
	skip = label(hud,"Échap    Passer",1110,819,295,38,16,WHITE,false,2)

func begin_intro():
	close_dialog()
	intro = true
	playing = false
	elapsed = 0.
	space.target = null
	space.cinema(0.)
	stock_label.hide()
	progress.hide()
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
	save()

func save():
	if not state.save_game(save_path): announce("Sauvegarde impossible","Vérifie l’espace disponible sur le disque.")

func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		hold = 0
		dragging = false
		clicked = -1
		if is_node_ready(): save()

func number(value: float) -> String:
	if value >= 1e9: return ("%.2f Md" % (value/1e9)).replace(".",",")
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
	var card := panel(notice,27,584,332,184,Color("10232ef8"),Color("2b5058"))
	label(card,title,16,10,300,28,15,MINT,true)
	paragraph(card,body,16,44,300,135,16,WHITE)

func discover(key):
	if not state.atlas.has(key):
		state.atlas.append(key)
		announce("Découverte   ·   "+key,INFO[key])

func refresh():
	if intro: return
	var percent := ("%.7f" % state.best) if state.best < 0.01 else ("%.2f" % state.best)
	stock_label.text = "%s matière     ·     +%s / min" % [number(state.stock),number(state.per_minute())]
	progress.text = "Univers %02d    ·    %s %%" % [state.bangs+1,percent.replace(".",",")]
	var collect := "NIVEAU  4"
	if state.level<4:
		collect = "E07  REQUIS" if state.level==3 and not state.solved.has(6) else number(ceil(state.PRICES[state.level]))+"  MAT."
	var texts := ["+"+number(state.multiplier())+"   /   CLIC",collect,"%d  /  8" % state.solved.size(),
		"PRÊT" if state.can_reset() else "NIVEAU  4","%d  FICHES" % (state.atlas.size()+state.solved.size()),
		"NIVEAU  1" if state.level==0 else ("LANCER" if state.construction>=0 and state.remaining<=0 else "FABRIQUER")]
	var ready := [true,state.level<4 and state.stock>=state.PRICES[state.level] and (state.level!=3 or state.solved.has(6)),true,state.can_reset(),true,state.level>0]
	for i in 6:
		var machine = space.machines[i]
		machine.active = ready[i]
		if machine.caption.text!=texts[i]: machine.caption.text = texts[i]
	if dialog=="forge":
		for i in launch_buttons.size():
			var btn:Button = launch_buttons[i]
			if state.construction==i:
				btn.text = "Lancer" if state.remaining <= 0 else "%.1f s" % state.remaining
				btn.disabled = state.remaining>0
			else:
				btn.text = "Fabriquer" if state.level>=1+i*2 else "Niveau "+str(1+i*2)
				btn.disabled = state.level<1+i*2 or state.stock<state.COSTS[i] or state.construction>=0
	var text := ""
	if dialog=="" and not dragging:
		match space.focus:
			0: text = "Matière    ·    Maintiens le clic pour produire"
			1:
				if state.level==4: text = "Collecteur    ·    Niveau maximal"
				elif state.level==3 and not state.solved.has(6): text = "Résous E07 sur la machine Atomes, à droite du collecteur"
				else: text = "Acheter    ·    "+state.MODULES[state.level]+"    /    "+number(ceil(state.PRICES[state.level]))+" matière"
			2: text = "Atomes    ·    Ouvrir le laboratoire"
			3: text = "Big Bang    ·    Examiner le prochain cycle"
			4: text = "Archives    ·    Relire les découvertes"
			5: text = "Fonderie    ·    Fabriquer et lancer" if state.level>0 else "Fonderie verrouillée    ·    Active le collecteur"
			_:
				if state.level==0 and state.stock>=50: text = "Collecteur disponible    ·    À droite de la machine Matière"
				elif state.level==0 and state.stock<50 and helper>0: text = "Maintiens le clic sur Matière pour collecter 50 unités"
				elif state.level==3 and not state.solved.has(6) and helper>0: text = "Résous E07 sur la machine Atomes"
				elif state.level==4 and helper>0: text = "Big Bang    ·    Le premier chapitre est terminé"
		if looking and state.produced==0:
			text = "Glisse vers la gauche ou appuie sur → pour voir la machine Matière"
		elif state.level==0 and state.stock>=50 and space.focus!=1:
			text = "Collecteur disponible    ·    À droite de la machine Matière"
		elif state.level==0 and absf(space.yaw-51.)<18 and state.stock<50:
			text = "Maintiens le clic sur Matière pour collecter 50 unités"
		elif state.level==1 and state.bodies[0]==0 and helper>0 and space.focus!=5:
			text = "La Fonderie est active, à gauche de la baie. B pour revenir à la baie."
		elif state.level==3 and not state.solved.has(6) and helper>0:
			text = "Résous E07 sur la machine Atomes, à droite du Collecteur"
	hint.visible = text!="" and in_flight<=0 and notice.get_child_count()==0
	caption.text = text

func use_machine(id:int):
	if id<0 or dialog!="" or intro: return
	looking = false
	match id:
		0: harvest_click()
		1: upgrade()
		2: laboratory()
		3: big_bang()
		4: atlas()
		5:
			if state.level>0: forge()
			else: announce("Fonderie verrouillée","Récolte 50 unités sur Matière, puis clique sur le Collecteur pour activer la fonderie.")

func forge():
	var card = modal("forge","Fonderie")
	paragraph(card,"Fabrique un corps, puis lance-le. La vue se tourne vers la baie pour suivre son départ.",40,112,795,85,19,WHITE)
	launch_buttons.clear()
	for i in 2:
		var y := 210+i*141
		var line := panel(card,39,y,790,119,Color("152631"))
		icon(line,"cube" if i==0 else "orbit",24,36,MINT,1.56)
		label(line,state.BODIES[i],99,16,334,42,24,WHITE,true)
		label(line,number(state.COSTS[i])+" matière    ·    %d lancé(s)" % state.bodies[i],99,61,408,32,17,MUTED)
		launch_buttons.append(action(line,"",530,27,228,63,build_or_launch.bind(i),true))
	label(card,"Lancements / min    %d" % state.launches.size(),43,517,500,40,18,MINT)
	action(card,"Retour",605,542,222,58,close_dialog)
	refresh()

func harvest_click():
	state.click()
	space.pulse = 1
	play(330+30*(int(state.produced)%5))
	discover("Particule initiale")
	refresh()

func toggle_speed():
	state.fast = not state.fast
	refresh()
	save()

func upgrade():
	if state.level==4:
		announce("Collecteur au maximum","La machine Big Bang se trouve à côté des Archives.")
		return
	if state.level==3 and not state.solved.has(6):
		announce("Protocole E07","Utilise la machine Atomes à droite pour résoudre le protocole des débris.")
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
		if state.launch()==i:
			close_dialog()
			space.face_station(-1)
			space.rocks.launch(i)
			in_flight = 5.7
			play(880)
			discover(state.BODIES[i])
	elif state.build(i): play(440)
	save()
	refresh()

func close_dialog():
	clear(overlay)
	dialog = ""
	launch_buttons.clear()
	clicked = -1
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	timed_label = null
	hold = 0
	dragging = false
	refresh()

func modal(key,title):
	close_dialog()
	clear(notice)
	dialog = key
	var shade := panel(overlay,0,0,1440,880,Color("02070dc9"),CLEAR,0)
	shade.mouse_filter = MOUSE_FILTER_STOP
	var card := panel(overlay,285,112,870,650,Color("0c1923"),Color("334b56"),22)
	label(card,title,38,19,748,59,31,WHITE,true)
	if state.challenge.is_empty():
		action(card,"×",784,25,48,44,close_dialog,false,26)
	panel(card,38,88,794,1,DIM,CLEAR,0)
	hint.hide()
	return card

func laboratory():
	var card = modal("lab","Atomes    /    Laboratoire")
	label(card,"%d / 18 K     ·     Production +%d %%     ·     Paliers à 2, 6 et 18 K" % [state.knowledge(),roundi((state.bonus()-1)*100)],38,99,790,39,18,MINT,true)
	for i in 8:
		var y := 146+60*i
		var locked: bool = state.level<Research.LEVELS[i] and not state.solved.has(i)
		var btn := action(card,"",37,y,796,52,open_puzzle.bind(i))
		btn.disabled = locked
		label(btn,"E%02d" % (i+1),17,8,66,36,16,MUTED,true)
		label(btn,Research.NAMES[i],88,8,360,36,18,MUTED if locked else WHITE,true)
		label(btn,["Découverte","Intermédiaire","Difficile","Expert"][state.KNOWLEDGE[i]-1],446,8,140,36,15,MUTED)
		var info := "Niv. %d" % Research.LEVELS[i] if locked else "+%d K" % state.KNOWLEDGE[i]
		if i==6: info = "Requis  ·  "+info
		if state.solved.has(i): info = "Résolue"
		label(btn,info,585,8,192,36,16,MUTED if locked else MINT,true,2)

func open_puzzle(i):
	puzzle = i
	var card = modal("lab","E%02d    %s" % [i+1,Research.NAMES[i]])
	paragraph(card,Research.TASKS[i],39,109,792,108,20,WHITE)
	if not drafts.has(i):
		var values := []
		if i!=4:
			values.resize(Research.FIELDS[i].size())
			values.fill(0)
		drafts[i] = values
	var data: Array = drafts[i]
	var width: float = 792.0/Research.FIELDS[i].size()
	for j in Research.FIELDS[i].size():
		var x: float = 39+width*j
		var field: String = Research.FIELDS[i][j]
		if i==4 or i==6:
			var chosen: bool = data.has(j) if i==4 else data[j]!=0
			var btn := action(card,field,x+5,241,width-10,74,adjust.bind(j,1),chosen,19)
			if i==4: btn.disabled = chosen
			else: label(card,["À placer","Bac A","Bac B"][data[j]],x,331,width,40,19,MINT,true,1)
		else:
			label(card,field,x,223,width,39,18,MUTED,true,1)
			label(card,str(data[j]),x,267,width,83,37,WHITE,true,1)
			action(card,"−",x+width/2-89,286,48,46,adjust.bind(j,-1),false,22).disabled = data[j]==0
			action(card,"+",x+width/2+41,286,48,46,adjust.bind(j,1),false,22).disabled = data[j]>=Research.LIMITS[i][j]
	status = paragraph(card,"",40,416,786,126,18,MINT)
	if i==4:
		var names := PackedStringArray()
		for value in data: names.append(Research.FIELDS[i][value])
		status.text = "   →   ".join(names)
		action(card,"Effacer",354,340,160,43,reset_chain)
	elif i==6:
		var weights := [0,0,0]
		for j in 3: weights[data[j]] += [2,3,5][j]
		status.text = "Bac A    %d / 5                Bac B    %d / 5" % [weights[1],weights[2]]
	elif i==7:
		status.text = "Budget    %d / 17            Débit    %d / s" % [data[0]*3+data[1]*5+data[2]*6+data[3]*8,data[0]*4+data[1]*7+data[2]*10+data[3]*13]
	else:
		status.text = "Récompense    +%d K" % state.KNOWLEDGE[i] if not state.solved.has(i) else "Connaissances déjà acquises"
	action(card,"Retour",39,560,135,53,laboratory)
	action(card,"Indice",192,560,140,53,show_hint)
	action(card,"Valider",611,560,220,53,validate_puzzle,true)

func adjust(index,delta):
	var answer: Array = drafts[puzzle]
	if puzzle==4: answer.append(index)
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
	var card = modal("lab","Expérience réussie")
	icon(card,"atom",387,150,MINT,3.3)
	label(card,Research.NAMES[puzzle],45,268,780,49,26,WHITE,true,1)
	var body := paragraph(card,Research.NOTES[puzzle],92,340,686,132,20)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label(card,"+%d K    ·    Total  %d / 18 K" % [prize,state.knowledge()],40,479,790,41,20,MINT,true,1)
	action(card,"Laboratoire",205,554,211,55,laboratory)
	action(card,"Continuer",439,554,216,55,close_dialog,true)

func atlas():
	var card = modal("atlas","Atlas des découvertes")
	var names := state.atlas.duplicate()
	for i in state.solved: names.append(Research.NAMES[i])
	for i in names.size():
		var x := 37+400*(i%2)
		var y := 110+61*floori(i/2.0)
		action(card,names[i],x,y,389,51,read_entry.bind(names[i]))
	label(card,"Chaque découverte est conservée après le Big Bang.",39,599,789,30,16,MUTED)

func read_entry(key):
	var card = modal("atlas",key)
	icon(card,"atom",375,164,MINT,4)
	var txt: String = INFO[key] if INFO.has(key) else Research.NOTES[Research.NAMES.find(key)]
	var copy := paragraph(card,txt,89,325,690,158,23,WHITE)
	copy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	action(card,"Retour à l’atlas",300,548,270,55,atlas,true)

func big_bang():
	var card = modal("bang","Big Bang")
	icon(card,"bang",395,112,MINT,3)
	label(card,"Univers %02d    →    Univers %02d" % [state.bangs+1,state.bangs+2],39,211,790,49,29,WHITE,true,1)
	status = paragraph(card,"",64,281,743,127,19,WHITE)
	paragraph(card,"Le Big Bang efface la matière, les machines et les corps de cet univers. Tu gardes tes découvertes, tes connaissances et les points inutilisés.",64,414,748,93,18)
	action(card,"Raffinage +5 %   ·   1 pt",63,550,283,54,refine).disabled = state.points<1
	var btn := action(card,"Déclencher   ·   5 pts",475,550,331,54,reset_universe,true)
	btn.name = "Reset"
	card.name = "Bang"
	update_bang()

func update_bang():
	var text := "Matière produite    %s      ·      Gain    +%d pts      ·      Solde    %d pts\n" % [number(state.produced),state.gain(),state.points]
	text += "Multiplicateur permanent    ×%d  →  ×%d\n" % [state.multiplier(),state.multiplier()*3]
	if state.bangs>=8: text += "Fin des huit cycles de démonstration."
	elif state.level<4: text += "Atteins le niveau 4 et résous E07 pour ouvrir le passage."
	elif state.sealed>0: text += "Règle le stock hors ligne dans les réglages."
	elif state.construction!=-1: text += "Lance d’abord le corps en fabrication."
	elif not state.can_reset(): text += "Continue à produire pour atteindre 5 points."
	else: text += "Le premier chapitre est terminé. Tu peux le rejouer à vitesse accrue."
	status.text = text
	overlay.get_node("Bang/Reset").disabled = not state.can_reset()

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
	label(card,"MATIÈRE    /    Arche 0.2    ·    Chapitre 1",40,113,780,41,19,MINT,true)
	paragraph(card,"Glisse pour tourner ou utilise les flèches. Tab passe à la machine suivante. Clique sur un appareil pour t’en servir. Maintiens le clic sur Matière pour récolter. Échap ferme les écrans.",40,176,784,123,19,WHITE)
	action(card,"Son   ·   "+("activé" if state.sound else "coupé"),40,317,369,57,toggle_sound)
	action(card,"Plein écran / Fenêtre",439,317,386,57,toggle_screen)
	action(card,"Vitesse auto   ×"+str(state.speed()),40,393,369,57,settings_speed)
	action(card,"Stock hors ligne   ·   "+number(state.sealed),439,393,386,57,offline).disabled = state.sealed==0
	paragraph(card,"×30 accélère uniquement la production automatique. La partie est sauvegardée en continu. Pour revoir la baie, appuie sur B.",40,483,790,81,17)
	action(card,"Revoir la traversée",40,566,369,51,begin_intro)
	action(card,"Reprendre",439,566,386,51,close_dialog,true)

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

func _input(event):
	var key:bool = event is InputEventKey and event.pressed and not event.echo
	if intro:
		if key and event.keycode==KEY_ESCAPE: enter_ship()
		elif not playing and ((event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT) or (key and event.keycode in [KEY_ENTER,KEY_SPACE])):
			begin_transmission()
		get_viewport().set_input_as_handled()
		return
	if key and event.keycode==KEY_ESCAPE and state.challenge.is_empty():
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
			for i in 6:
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
					use_machine(id)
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
	if intro:
		if playing:
			elapsed += dt
			transmission(elapsed)
		return
	helper -= dt
	in_flight -= dt
	cockpit_input(dt)
	state.advance(dt)
	if not state.challenge.is_empty():
		var seconds: float = state.challenge.deadline-Time.get_unix_time_from_system()
		if seconds<=0: resolve_offline(false)
		elif timed_label: timed_label.text = "%.1f s" % seconds
	toast_time -= dt
	if toast_time<=0 and notice.get_child_count(): clear(notice)
	save_time += dt
	if save_time >= 5:
		save_time = 0
		save()
	refresh_time += dt
	if refresh_time>=0.15:
		refresh_time = 0
		refresh()
		if dialog=="bang": update_bang()
