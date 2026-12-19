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
var save_path := "user://univers.json"
var state := preload("res://economy.gd").new()
var space := preload("res://space.gd").new()
var hud := Control.new()
var stage := Control.new()
var overlay := Control.new()
var notice := Control.new()
var toast_time := 0.0
var save_time := 0.0
var refresh_time := 0.0
var page := 0
var dialog := ""
var puzzle := -1
var drafts := {}
var picked := []
var dragging := false
var hold := 0.0
var timed_label: Label
var status: Label
var stats := []
var stock_label: Label
var click_label: Label
var cycle_label: Label
var count_label: Label
var upgrade_button: Button
var launch_buttons := []
var bar: Panel
var goal: Label
var speed_button: Button
var progress_fill: Panel
var tones := {}

func _ready():
	Engine.max_fps = 60
	get_window().min_size = Vector2i(900,550)
	state.load_game(save_path)
	if not state.atlas.has("Particule initiale"): state.atlas.append("Particule initiale")
	put(self,space,0,0,1440,880)
	for kind in 2:
		for i in mini(state.bodies[kind],45): space.launch(kind,false)
	for layer in [hud,stage,overlay,notice]:
		put(self,layer,0,0,1440,880)
	build_hud()
	workshop()
	refresh()
	if not state.challenge.is_empty(): offline()
	elif state.sealed > 0: offline()
	elif state.produced == 0: announce("Découverte   ·   Particule initiale",INFO["Particule initiale"])
	save()

func save():
	if not state.save_game(save_path): announce("Sauvegarde impossible","Vérifie l’espace disponible sur le disque.")

func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		hold = 0
		dragging = false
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

func build_hud():
	panel(hud,0,0,1440,91,Color("071019f5"),Color("1b2b35"),0)
	icon(hud,"atom",39,22,MINT,1.58)
	label(hud,"M A T I È R E",99,22,211,45,25,WHITE,true)
	var names := ["Matière / min","Énergie / min","Lancements / min","Campagne"]
	for i in 4:
		var x := 339+i*223
		icon(hud,["cube","bolt","launch","orbit"][i],x,32,MINT,0.98)
		label(hud,names[i],x+42,13,170,27,15,MUTED)
		stats.append(label(hud,"0",x+42,38,172,35,22,WHITE,true))
	panel(hud,1050,76,151,3,DIM,CLEAR,1)
	progress_fill = panel(hud,1050,76,1,3,MINT,CLEAR,1)
	speed_button = action(hud,"×30",1255,23,71,44,toggle_speed)
	speed_button.tooltip_text = "Changer la vitesse de production automatique"
	var gear := action(hud,"",1339,23,55,44,settings)
	icon(gear,"settings",16,10,WHITE,0.85)
	gear.tooltip_text = "Réglages"
	panel(hud,0,786,1440,94,Color("08131bfa"),Color("1b2b35"),0)
	cycle_label = label(hud,"",45,813,230,38,19,WHITE,true)
	for i in 5:
		var tab := action(hud,"     "+["Atelier","Laboratoire","Atlas","Univers","Big Bang"][i],315+192*i,804,181,57,navigate.bind(i),false,18)
		tab.name = "Tab"+str(i)
		icon(tab,["layers","lab","atlas","orbit","bang"][i],15,16,MINT,0.88)

func navigate(index):
	if not state.challenge.is_empty(): return
	close_dialog()
	if index == 1: laboratory()
	elif index == 2: atlas()
	elif index == 4: big_bang()
	else:
		page = index
		space.overview = page==3
		space.zoom = 1.0
		clear(stage)
		if page==0: workshop()
		else: universe()
	refresh()

func workshop():
	label(stage,"MATIÈRE DISPONIBLE",47,130,320,26,15,MINT,true)
	stock_label = label(stage,"0",43,159,425,72,56,WHITE,true)
	click_label = label(stage,"",48,235,272,30,17,MUTED)
	var harvest := action(stage,"    Collecter",393,675,222,59,func(): pass,true,21)
	icon(harvest,"cube",39,17,INK,0.89)
	harvest.button_down.connect(start_harvest)
	harvest.button_up.connect(stop_harvest)
	label(stage,"Clic maintenu ou barre d’espace",290,740,428,26,16,MUTED,false,1)
	var rail := panel(stage,991,122,405,630,Color("0c1923f5"),Color("253946"),22)
	label(rail,"Atelier",26,20,270,48,31,WHITE,true)
	label(rail,"Niv. %d / 4" % state.level,241,26,137,35,17,MINT,true,2)
	panel(rail,26,86,352,1,DIM,CLEAR,0)
	label(rail,"PRODUCTION",26,106,320,26,15,MUTED,true)
	if state.level < 4:
		var next := state.level
		icon(rail,"layers",28,150,MINT,1.25)
		label(rail,state.MODULES[next],79,139,292,35,21,WHITE,true)
		label(rail,["+1 matière par seconde","Débit de base de 17,8 / s","Débit de base de 158,9 / s","Débit de base de 1 415,9 / s"][next],79,174,297,29,16,MUTED)
		panel(rail,27,222,350,5,DIM,CLEAR,2)
		bar = panel(rail,27,222,1,5,MINT,CLEAR,2)
		upgrade_button = action(rail,"",26,244,352,49,upgrade,true)
	else:
		label(rail,"Réseau opérationnel",26,143,350,40,22,WHITE,true)
		paragraph(rail,"Le premier chapitre est terminé. Prépare le prochain univers.",26,187,350,60,17)
		action(rail,"Préparer le Big Bang",26,244,352,49,big_bang,true)
	label(rail,"FABRICATION",26,321,250,25,15,MUTED,true)
	launch_buttons.clear()
	for i in 2:
		var y := 364+80*i
		icon(rail,"cube" if i==0 else "orbit",27,y+13,WHITE,1.05)
		label(rail,state.BODIES[i],71,y,159,31,19,WHITE,true)
		label(rail,number(state.COSTS[i])+" matière",71,y+30,168,26,15,MUTED)
		launch_buttons.append(action(rail,"",231,y+4,147,48,build_or_launch.bind(i),false,16))
	panel(rail,26,527,352,1,DIM,CLEAR,0)
	label(rail,"OBJECTIF",26,543,320,19,14,MINT,true)
	goal = paragraph(rail,"",26,568,354,56,17,WHITE)

func universe():
	label(stage,"Univers %02d" % (state.bangs+1),47,124,500,60,36,WHITE,true)
	label(stage,"Glisse pour tourner   ·   Défile pour zoomer",48,194,600,37,18,MUTED)
	var rail := panel(stage,991,153,405,453)
	label(rail,"Corps en orbite",26,25,351,55,28,WHITE,true)
	count_label = paragraph(rail,"",27,100,352,158,20,WHITE)
	paragraph(rail,"Chaque lancement alimente le réseau. La vue représente jusqu’à 90 corps à la fois.",27,260,350,103,17)
	action(rail,"Retour à l’atelier",26,374,352,51,navigate.bind(0),true)

func refresh():
	stats[0].text = number(state.per_minute())
	stats[1].text = "0"
	stats[2].text = str(state.launches.size())
	var percent := ("%.7f" % state.best) if state.best < 0.01 else ("%.2f" % state.best)
	stats[3].text = percent.replace(".",",")+" %"
	progress_fill.size.x = 151*state.best/100
	cycle_label.text = "Univers %02d    ·    %d K" % [state.bangs+1,state.knowledge()]
	speed_button.text = "×"+str(state.speed())
	for i in 5:
		var tab = hud.get_node("Tab"+str(i))
		var active: bool = i == page if dialog=="" else dialog==["","lab","atlas","","bang"][i]
		tab.add_theme_stylebox_override("normal",box(Color("163832") if active else CLEAR,Color("33665d") if active else CLEAR,11))
	if page==3:
		count_label.text = "Débris     "+number(state.bodies[0])+"\nAstéroïdes     "+number(state.bodies[1])+"\n\nDébit total    "+number(state.rate()*state.speed()*60)+" / min"
		return
	if not is_instance_valid(stock_label): return
	stock_label.text = number(state.stock)
	click_label.text = "+"+number(state.multiplier())+" par clic"
	if state.level<4 and is_instance_valid(bar) and is_instance_valid(upgrade_button):
		var locked := state.level==3 and not state.solved.has(6)
		var price: float = state.PRICES[state.level]
		bar.size.x = 350*minf(1,state.stock/price)
		upgrade_button.text = "Résoudre le protocole E07" if locked else ("Acheter    ·    "+number(ceil(price)))
		upgrade_button.disabled = not locked and state.stock < price
	for i in 2:
		var btn: Button = launch_buttons[i]
		var req := 1+i*2
		if state.construction==i:
			btn.text = "Lancer  ↗" if state.remaining <= 0 else "%.1f s" % state.remaining
			btn.disabled = state.remaining>0
		else:
			btn.text = "Fabriquer" if state.level >= req else "Niveau "+str(req)
			btn.disabled = state.level<req or state.stock<state.COSTS[i] or state.construction>=0
	goal.text = objective()

func objective() -> String:
	if state.construction>=0: return "Lance le corps fabriqué pour activer sa production."
	if state.level==0: return "Collecte 50 unités pour acheter ton premier collecteur."
	if state.bodies[0]==0: return "Fabrique un débris, puis lance-le dans ton univers."
	if state.level==3 and not state.solved.has(6): return "Ouvre le laboratoire et résous le protocole E07."
	if state.level==4: return "Déclenche un Big Bang pour multiplier ton débit par trois."
	return "Améliore la production et explore le laboratoire pour gagner des connaissances."

func start_harvest():
	hold = 0.32
	harvest_click()

func stop_harvest():
	hold = 0

func harvest_click():
	state.click()
	space.pulse = 1
	play(330+30*(int(state.produced)%5))
	refresh()

func toggle_speed():
	if not state.challenge.is_empty(): return
	state.fast = not state.fast
	refresh()
	announce("Production   ×"+str(state.speed()),"La vitesse agit sur le débit automatique. Les animations et les défis se déroulent en temps réel.")

func upgrade():
	if state.level==3 and not state.solved.has(6):
		open_puzzle(6)
		return
	if state.upgrade():
		play(660)
		discover(state.MODULES[state.level-1])
		navigate(0)
		save()

func build_or_launch(i):
	if state.construction==i:
		if state.launch()==i:
			space.launch(i)
			play(880)
			discover(state.BODIES[i])
	elif state.build(i): play(440)
	save()
	refresh()
func close_dialog():
	clear(overlay)
	dialog = ""
	timed_label = null
	hold = 0
	dragging = false
	refresh()

func modal(key,title):
	close_dialog()
	clear(notice)
	dialog = key
	var shade := panel(overlay,0,90,1440,696,Color("02070dc9"),CLEAR,0)
	shade.mouse_filter = MOUSE_FILTER_STOP
	var card := panel(overlay,285,112,870,650,Color("0c1923"),Color("334b56"),22)
	label(card,title,38,19,748,59,31,WHITE,true)
	if state.challenge.is_empty():
		action(card,"×",784,25,48,44,close_dialog,false,26)
	panel(card,38,88,794,1,DIM,CLEAR,0)
	refresh()
	return card

func laboratory():
	var card = modal("lab","Laboratoire")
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
	navigate(0)
	discover("Big Bang")
	save()

func settings():
	if not state.challenge.is_empty(): return
	var card = modal("settings","Réglages")
	label(card,"MATIÈRE    /    Prototype 0.1    ·    Chapitre 1",40,113,780,41,19,MINT,true)
	paragraph(card,"Clique sur la particule ou maintiens Espace. Fais glisser la scène pour tourner et défile pour zoomer. Échap ferme les fenêtres. La progression se sauvegarde automatiquement.",40,176,784,123,19,WHITE)
	action(card,"Son   ·   "+("activé" if state.sound else "coupé"),40,317,369,57,toggle_sound)
	action(card,"Plein écran / Fenêtre",439,317,386,57,toggle_screen)
	action(card,"Vitesse auto   ×"+str(state.speed()),40,393,369,57,settings_speed)
	action(card,"Stock hors ligne   ·   "+number(state.sealed),439,393,386,57,offline).disabled = state.sealed==0
	paragraph(card,"La vitesse ×30 accélère la production de matière. L’énergie et les chapitres suivants seront accessibles dans la suite du jeu.",40,483,790,81,17)
	action(card,"Reprendre",297,566,276,51,close_dialog,true)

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
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		hold = 0
		dragging = false
	if event is InputEventKey and not event.echo:
		if event.keycode==KEY_ESCAPE and event.pressed and state.challenge.is_empty(): close_dialog()
		if event.keycode==KEY_SPACE and dialog=="" and page==0:
			if event.pressed: start_harvest()
			else: stop_harvest()

func _unhandled_input(event):
	if dialog!="": return
	if event is InputEventMouseMotion and dragging:
		space.yaw += event.relative.x*0.008
	if event is InputEventPanGesture:
		space.zoom = clampf(space.zoom-event.delta.y*0.02,0.65,1.3)
	if event is InputEventMouseButton and event.pressed and event.position.x<980 and event.position.y>90 and event.position.y<786:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if page==0 and event.position.distance_to(space.CENTER)<120*space.zoom: start_harvest()
			else: dragging = true
		elif event.button_index==MOUSE_BUTTON_WHEEL_UP: space.zoom = minf(1.3,space.zoom+0.07)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN: space.zoom = maxf(0.65,space.zoom-0.07)

func _process(dt):
	if hold>0:
		hold -= dt
		if hold<=0:
			harvest_click()
			hold = 0.11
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
