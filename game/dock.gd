extends "res://interface.gd"
## Barre du bas : les machines et les vues sur l'univers. Chaque machine ouvre
## un tiroir de petites actions à distance ; les vraies se font sur place.
const C=preload("campaign.gd")
const Landmarks=preload("landmarks.gd")
const Atlas=preload("atlas_data.gd")
const ORDER:=[0,6,1,5,2,4,3]
const GLYPHS:={0:"atom",6:"lab",1:"collector",5:"foundry",2:"automates",4:"atlas",3:"bang"}
const TITLES:={0:"Matière",6:"Laboratoire",1:"Collecteur",5:"Fonderie",2:"Automates",4:"Archives",3:"Big Bang"}
const TOOLS:=[["search","Chercher","F"],["telescope","Observer","O"],["map","Carte","M"],["ledger","Registre","L"]]
const FINDER:=100
const SLOT_W:=136.
const TOOL_W:=78.
const TOP:=784.
var game
var bar:Panel
var slots:Dictionary={}
var shown:Array=[]
var opened:=-1
var drawer:Panel
var live:Array=[] # Mises à jour du tiroir ouvert.
var pages_back:=0

func build(owner_game):
	game=owner_game

func machines()->Array:
	return ORDER.filter(func(id): return game.space.machines[id].base.visible)

func arrange(ids:Array):
	shown=ids
	if is_instance_valid(bar): bar.get_meta("bezel").queue_free(); bar.queue_free()
	slots.clear()
	var width:=ids.size()*SLOT_W+TOOLS.size()*TOOL_W+38.
	bar=screen(self,720.-width*.5,TOP,width,76,5,20)
	for i in ids.size():
		var id:int=ids[i]
		var btn:=tile(bar,8+i*SLOT_W,8,SLOT_W-6,60,toggle.bind(id),false,13)
		dress(btn,CLEAR,TILE_UP,CLEAR,WHITE,13)
		btn.tooltip_text="Petites actions   ·   %d\nDouble clic : y aller" % (i+1)
		btn.gui_input.connect(func(event):
			if event is InputEventMouseButton and event.double_click and event.button_index==MOUSE_BUTTON_LEFT: go(id))
		icon(btn,GLYPHS[id],9,14,MINT,1.)
		var lamp:=panel(btn,33,9,9,9,BRASS,BG,5)
		label(btn,TITLES[id],45,7,88,22,14,WHITE,true)
		var note:=label(btn,"",45,28,86,18,13,MUTED)
		note.clip_text=true
		slots[id]={"button":btn,"lamp":lamp,"note":note,"gauge":gauge(btn,45,50,76,4.)}
	var x:=ids.size()*SLOT_W+20.
	panel(bar,x-8,16,1,44,DIM,CLEAR,0)
	for i in TOOLS.size():
		var btn:=tile(bar,x+i*TOOL_W,8,TOOL_W-6,60,use_tool.bind(i),false,13)
		dress(btn,CLEAR,TILE_UP,CLEAR,WHITE,13)
		btn.tooltip_text="%s   ·   %s" % [TOOLS[i][1],TOOLS[i][2]]
		icon(btn,TOOLS[i][0],22,6,BRASS,1.)
		label(btn,TOOLS[i][1],0,36,TOOL_W-6,20,13,WHITE,true,1)

func tool_center(i:int)->Vector2:
	return bar.position+Vector2(shown.size()*SLOT_W+20.+(i+.5)*TOOL_W,38.)

func use_tool(i:int):
	match i:
		0: game.toggle_finder()
		1: game.toggle_observatory()
		2: game.show_universe_map()
		3: game.show_ledger()

func go(id:int):
	close()
	game.quick_access(id)

func toggle(id:int):
	if opened==id: close()
	else: open(id)

func close():
	opened=-1
	live.clear()
	if is_instance_valid(drawer):
		drawer.get_meta("bezel").queue_free()
		drawer.queue_free()
	drawer=null
	for id in slots: dress(slots[id].button,CLEAR,TILE_UP,CLEAR,WHITE,13)

func covers(point:Vector2)->bool:
	if not visible: return false
	for item in [bar,drawer]:
		if is_instance_valid(item) and item.visible and Rect2(item.position-Vector2(6,6),item.size+Vector2(12,12)).has_point(point): return true
	return false

func refresh():
	var ids:=machines()
	if ids!=shown: arrange(ids)
	if opened>=0 and opened<FINDER and not ids.has(opened): close()
	for id in slots:
		var status:=status_of(id)
		var slot:Dictionary=slots[id]
		if slot.note.text!=status[0]: slot.note.text=status[0]
		slot.lamp.visible=status[2]
		slot.gauge.visible=status[1]>=0.
		slot.gauge.set_value(maxf(0.,status[1]),BRASS if status[2] else MINT)
	for update_part in live: update_part.call()

func delay(seconds:float)->String:
	if seconds<1.: return "1 s"
	if seconds<60.: return "%d s" % ceili(seconds)
	if seconds<3600.: return "%d min" % ceili(seconds/60.)
	if seconds<360000.: return "%d h %02d" % [floori(seconds/3600.),floori(fmod(seconds,3600.)/60.)]
	return "plus tard"

func wait_for(cost:float)->float:
	return maxf(0.,cost-game.state.stock)/maxf(.001,game.state.rate()*game.state.speed())

# [texte, jauge (-1 : aucune), attention requise]
func status_of(id:int)->Array:
	var s=game.state
	match id:
		0: return ["+%s / clic" % game.number(s.click_amount()) if s.solved.has(0) else "1er atome",-1.,not s.solved.has(0)]
		6:
			var ready:=0
			var options:Array=game.laboratory_options()
			for item in options:
				if s.stock>=s.laboratory_cost(item[2]): ready+=1
			return ["%d à étudier" % ready if ready>0 else ("%d feuille%s" % [options.size(),"s" if options.size()>1 else ""] if options.size()>0 else "À jour"),-1.,ready>0]
		1:
			if s.level>=C.MODULE.size(): return ["Niveau max",1.,false]
			if s.known_click_rank>s.click_rank: return ["Amplificateur",-1.,true]
			if s.known_collector<=s.level: return ["Plan requis",-1.,false]
			var cost:float=s.collector_build_price()
			return ["À construire" if s.stock>=cost else delay(wait_for(cost)),s.stock/cost,s.stock>=cost]
		5:
			if s.construction>=0:
				if s.remaining<=0.: return ["À lancer",1.,true]
				return [delay(s.remaining),1.-s.remaining/maxf(.001,s.construction_total),false]
			if not s.built.has("foundry"): return ["À construire",-1.,true]
			if s.known_foundry>s.foundry_rank: return ["Nouveau plan",-1.,true]
			return ["Libre",-1.,false]
		2:
			var running:=0
			for enabled in s.factory_enabled:
				if enabled: running+=1
			if not s.built.has("automates"): return ["À construire",-1.,true]
			return ["%d actif%s" % [running,"s" if running>1 else ""],-1.,false]
		4:
			if not s.built.has("archives"): return ["À construire",-1.,true]
			return ["%d pages" % game.archive_entries().size(),-1.,false]
		_:
			if s.finished(): return ["Terminé",-1.,false]
			var gain:int=s.gain()
			return ["+%d points" % gain if gain>0 else "En attente",clampf(float(s.cycle_value)/maxf(1.,float(s.next_point())),0.,1.),s.can_reset()]

# ---- Tiroirs ----

func frame(width:float,height:float,center:float,glyph:String,title:String,subtitle:String)->Panel:
	drawer=screen(self,clampf(center-width*.5,14.,1426.-width),TOP-16.-height,width,height,5,20)
	var disc:=panel(drawer,18,16,44,44,TILE_UP,CLEAR,22)
	icon(disc,glyph,8,8,MINT,1.)
	label(drawer,title,74,13,width-230,28,20,WHITE,true)
	var note:=label(drawer,subtitle,74,39,width-90,21,14,MUTED)
	drawer.set_meta("note",note)
	var slide:=create_tween().set_parallel(true)
	drawer.pivot_offset=Vector2(width*.5,height)
	for item in [drawer,drawer.get_meta("bezel")]:
		item.modulate.a=0.
		slide.tween_property(item,"modulate:a",1.,.12)
	return drawer

func say(text:String):
	if is_instance_valid(drawer): drawer.get_meta("note").text=text

func on_site(text:String):
	# Ce que la machine seule permet, en personne.
	var y:=drawer.size.y-58.
	panel(drawer,14,y,drawer.size.x-28,46,Color("231d12"),Color(BRASS,.35),13)
	icon(drawer,"pin",26,y+9,BRASS,.95)
	var body:=paragraph(drawer,text,60,y+1,drawer.size.x-222,44,14,Color("ecd9b4"))
	body.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var id:=opened
	var walk:=action(drawer,"     Y aller",drawer.size.x-150,y+6,130,34,go.bind(id),false,15)
	dress(walk,BRASS,Color("ecca8c"),CLEAR,Color("2a1d06"),11)
	icon(walk,"walk",13,5,Color("2a1d06"),.82)

func open(id:int):
	if game.dialog!="" or game.intro: return
	close()
	opened=id
	if slots.has(id): dress(slots[id].button,Color("1f3d3f"),Color("28494b"),MINT,WHITE,13)
	var center:=720.
	if slots.has(id): center=bar.position.x+slots[id].button.position.x+SLOT_W*.5
	match id:
		0: matter_drawer(center)
		6: lab_drawer(center)
		1: collector_drawer(center)
		5: foundry_drawer(center)
		2: automates_drawer(center)
		4: archives_drawer(center)
		3: bang_drawer(center)
		FINDER: finder_drawer()
	for update_part in live: update_part.call()

func reopen(): open(opened)

func fact(x:float,y:float,w:float,title:String)->Label:
	var card:=panel(drawer,x,y,w,58,TILE,CLEAR,12)
	label(card,title,14,7,w-28,18,13,MUTED)
	var value:=label(card,"",14,26,w-28,26,17,WHITE,true)
	value.clip_text=true
	return value

func toggle_row(y:float,text:String,key:String):
	var active:bool=game.state.comfort.get(key,false)
	var btn:=tile(drawer,14,y,drawer.size.x-28,46,func(): game.set_alert(key,not active); reopen(),active,12)
	icon(btn,"bell",12,9,MINT if active else MUTED,.92)
	label(btn,text,50,0,drawer.size.x-150,46,15,WHITE,true)
	label(btn,"Activé" if active else "Désactivé",drawer.size.x-138,0,96,46,14,MINT if active else MUTED,true,2)

func matter_drawer(center:float):
	frame(430,280,center,"atom","Matière","Le premier élément de ton univers")
	var s=game.state
	if not s.solved.has(0):
		paragraph(drawer,"Crée d’abord un atome d’hydrogène neutre. Toute la matière de l’Arche en découle.",20,84,390,70,16)
		action(drawer,"Créer le premier atome",14,160,402,52,func(): close(); game.open_puzzle(0),true)
	else:
		var gather:=action(drawer,"",14,78,402,66,game.harvest_click,true,20)
		icon(gather,"plus",18,19,INK)
		live.append(func(): gather.text="Récolter   +"+game.number(s.click_amount()))
		var stock:=fact(14,154,197,"Réserve")
		var flow:=fact(219,154,197,"Production")
		live.append(func():
			stock.text=game.number(s.stock)
			flow.text="+%s / min" % game.number(s.per_minute()))
	on_site("Récolte continue en maintenant le clic")

func collector_drawer(center:float):
	var s=game.state
	frame(450,342,center,"collector","Collecteur","Niveau %d sur %d" % [s.level,C.MODULE.size()])
	var title:=label(drawer,"",20,74,410,26,17,WHITE,true)
	title.clip_text=true
	var line:=gauge(drawer,20,106,410,10.)
	var note:=label(drawer,"",20,120,410,24,15,MUTED)
	live.append(func():
		if s.level>=C.MODULE.size():
			title.text="Tous les niveaux sont construits"
			line.set_value(1.,BRASS)
			note.text="Production au maximum"
			return
		title.text="Suivant : "+C.MODULE[s.level]
		var cost:float=s.collector_build_price()
		line.set_value(s.stock/cost,BRASS if s.stock>=cost else MINT)
		if s.known_collector<=s.level: note.text="Le plan reste à étudier au laboratoire"
		elif s.stock>=cost: note.text="Assez de matière : va le construire"
		else: note.text="%s / %s   ·   prêt dans %s" % [game.number(s.stock),game.number(cost),delay(wait_for(cost))])
	var purge:=action(drawer,"",14,156,422,60,game.purge_filter,true,18)
	icon(purge,"filter",18,16,INK)
	live.append(func():
		purge.disabled=s.level==0 or s.purge_wait>0.
		purge.text="Collecteur à construire" if s.level==0 else ("Filtre propre   ·   %d s" % ceili(s.purge_wait) if s.purge_wait>0. else "Vider le filtre   +"+game.number(s.rate()*s.PURGE_SECONDS)))
	toggle_row(228,"M’avertir quand il est finançable","collector")
	on_site("Construire le niveau suivant" if s.level<C.MODULE.size() else "Admirer la colonne pleine")

func lab_drawer(center:float):
	var s=game.state
	var options:Array=game.laboratory_options()
	options.sort_custom(func(a,b): return a[2]<b[2])
	var rows:=mini(3,options.size())
	frame(500,230+maxi(1,rows)*62,center,"lab","Laboratoire","Suis une feuille : son coût reste affiché en haut à gauche")
	if rows==0:
		paragraph(drawer,"Aucune nouvelle feuille pour l’instant. Lance d’autres objets pour en découvrir.",20,84,460,52,16)
	for i in rows:
		var item:Array=options[i]
		var chosen:bool=s.comfort.get("goal","")==item[0]
		var row:=tile(drawer,14,74+i*62,472,56,func(): game.follow("" if chosen else item[0]); reopen(),chosen,12)
		icon(row,"pin",12,13,MINT if chosen else MUTED,1.)
		var name_label:=label(row,item[1],50,5,300,26,15,WHITE,true)
		name_label.clip_text=true
		var cost:float=s.laboratory_cost(item[2])
		var note:=label(row,"",50,29,300,20,13,MUTED)
		live.append(func():
			note.text="Finançable dès maintenant" if s.stock>=cost else "%s matière   ·   %s" % [game.number(ceil(cost)),delay(wait_for(cost))]
			note.add_theme_color_override("font_color",MINT if s.stock>=cost else MUTED))
		label(row,"Suivie" if chosen else "Suivre",366,0,90,56,14,MINT if chosen else WHITE,true,2)
	var y:=80.+maxi(1,rows)*62.
	var sample:=action(drawer,"Échantillon au microscope",14,y,300,46,func(): close(); game.laboratory_samples(),false,15)
	sample.disabled=s.sent=="0"
	action(drawer,"Lampe",324,y,162,46,func(): game.space.toggle_lab_lamp(),false,15)
	label(drawer,"%d feuille%s sur le bureau" % [options.size(),"s" if options.size()>1 else ""],20,y+52,460,24,14,MUTED)
	on_site("Étudier les feuilles et découvrir les plans")

func foundry_drawer(center:float):
	var s=game.state
	frame(500,352,center,"foundry","Fonderie","Établi de poche : petits corps, par 1 ou par 3")
	if not s.built.has("foundry"):
		paragraph(drawer,"La fonderie attend d’être construite à son emplacement.",20,96,460,60,16)
	elif s.construction>=0:
		var kind:int=s.construction
		var round:=medallion(drawer,kind,22,84,136)
		label(drawer,counted(s.batch,kind),180,86,300,32,21,WHITE,true)
		var note:=label(drawer,"",180,120,300,24,16,MUTED)
		var button:=action(drawer,"",180,160,306,56,launch_small,true,19)
		live.append(func():
			if s.construction<0:
				reopen.call_deferred()
				return
			var done:=clampf(1.-s.remaining/maxf(.001,s.construction_total),0.,1.)
			set_medallion(round,true,maxf(done,.002))
			var small:bool=s.pocket_order()
			note.text="Assemblage terminé" if s.remaining<=0. else "%d %%   ·   encore %s" % [floori(done*100.),delay(s.remaining)]
			button.disabled=s.remaining>0. or not small
			button.text="Lancer" if small else "À lancer sur place")
		label(drawer,"Les petites commandes se lancent d’ici, les autres à la Fonderie." ,20,240,466,24,14,MUTED)
	else:
		for i in int(s.POCKET_KINDS):
			var kind:int=i
			var x:float=14.+i*119.
			var card:=panel(drawer,x,76,113,206,TILE,CLEAR,13)
			var known:bool=s.foundry_rank>=i
			medallion(card,i,22,10,69,known)
			var name_label:=paragraph(card,C.NAMES[i],4,82,105,36,13,WHITE if known else MUTED)
			name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			name_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
			var note:=label(card,"",3,119,107,20,12,MUTED,false,1)
			var pair:Array=[]
			for j in 2:
				var size:int=s.POCKET_LOTS[j]
				var btn:=action(card,"× %d" % size,8+j*50,150,47,46,craft_small.bind(kind,size),true,16)
				pair.append([btn,size])
			live.append(func():
				for part in pair: part[0].disabled=not s.pocket_can(kind,part[1])
				note.text=game.number(C.COST[kind]) if known else "Plan requis"
				if known and not s.category_unlocked(kind): note.text="Prérequis"
				if s.missing(kind)=="0": note.text="Complet")
	on_site("Planètes, étoiles, galaxies, et lots de 10, 50 ou Max")

func craft_small(kind:int,size:int):
	if not game.craft_from_bar(kind,size): return
	reopen()

func launch_small():
	if not game.state.pocket_order() or game.state.remaining>0.: return
	var kind:int=game.state.construction
	close()
	game.build_or_launch(kind)

func automates_drawer(center:float):
	var s=game.state
	var installed:Array=range(s.factory_ranks.size()).filter(func(i): return s.factory_ranks[i]>0)
	var rows:=maxi(1,ceili(installed.size()/6.))
	var running:=0
	for i in installed:
		if s.factory_enabled[i]: running+=1
	frame(500,228.+rows*78.,center,"automates","Automates","Clique sur un astre pour l’arrêter ou le relancer")
	if installed.is_empty():
		paragraph(drawer,"Aucun automate installé. Le premier demande un plan du laboratoire et quelques lancements manuels.",20,82,460,60,16)
	for k in installed.size():
		var i:int=installed[k]
		var btn:=tile(drawer,14+(k%6)*79,74+floori(k/6.)*78,74,72,func(): game.toggle_factory(i); reopen(),false,13)
		btn.tooltip_text="%s   ·   niveau %d" % [C.NAMES[i],s.factory_ranks[i]]
		var round:=medallion(btn,i,9,8,56)
		live.append(func():
			var order:Dictionary=s.factory_orders[i]
			var on:bool=s.factory_enabled[i]
			set_medallion(round,on,1.-float(order.remaining)/maxf(.001,float(order.total)) if on and not order.is_empty() else 0.,MINT,MINT if on else Color("46565b")))
		if not s.factory_enabled[i]: icon(btn,"pause",23,21,WHITE,1.)
	var y:=80.+rows*78.
	var all:=action(drawer,"Tout arrêter" if running>0 else "Tout relancer",14,y,196,44,func(): game.toggle_all_factories(running==0); reopen(),false,15)
	all.disabled=installed.is_empty()
	label(drawer,"Budget",222,y,70,44,14,MUTED,false,2)
	segments(drawer,[[.4,"40 %"],[.7,"70 %"],[1.,"100 %"]],s.factory_share,302,y,184,44,func(value): game.set_factory_share(value); reopen(),14)
	var note:=label(drawer,"",20,y+50,460,24,14,MUTED)
	live.append(func(): note.text="Matière réservée aux automates : "+game.number(minf(s.stock,s.factory_wallet)))
	on_site("Installer et améliorer les automates")

func archives_drawer(center:float):
	var entries:Array=game.archive_entries()
	pages_back=clampi(pages_back,0,maxi(0,entries.size()-1))
	var key:String=entries[entries.size()-1-pages_back] if not entries.is_empty() else ""
	var entry:Dictionary=Atlas.entry(key) if key!="" else {}
	var body:String=entry.get("body","")
	var stop:=body.find(". ",70)
	if stop>0 and stop<230: body=body.left(stop+1)
	var height:=minf(150.,text_height(body,300.,15))
	frame(500,maxf(126.,height+46.)+198.,center,"atlas","Archives","Relis une page, où que tu sois")
	if key=="":
		paragraph(drawer,"Les premières découvertes apparaîtront ici.",20,84,460,40,16)
	else:
		var kind:=C.NAMES.find(key)
		if kind<0: kind=Landmarks.NAMES.find(key)
		var note_x:=20.
		if kind>=0:
			medallion(drawer,kind,20,82,118)
			note_x=160.
		var title:=label(drawer,entry.title,note_x,78,480.-note_x,30,18,WHITE,true)
		title.clip_text=true
		paragraph(drawer,body,note_x,112,480.-note_x,height,15,Color("cbd5d5"))
	var y:=drawer.size.y-116.
	action(drawer,"Page précédente",14,y,180,44,func(): pages_back+=1; reopen(),false,15).disabled=pages_back>=entries.size()-1
	label(drawer,"%d / %d" % [entries.size()-pages_back,entries.size()],200,y,100,44,15,MUTED,true,1)
	action(drawer,"Page suivante",306,y,180,44,func(): pages_back-=1; reopen(),false,15).disabled=pages_back<=0
	on_site("Ouvrir l’Atlas illustré complet")

func bang_drawer(center:float):
	var s=game.state
	frame(450,338,center,"bang","Big Bang","Facultatif : plus tu attends, plus il rapporte")
	var points:=fact(14,76,206,"Gain si déclenché")
	var power:=fact(230,76,206,"Production de base")
	var line:=gauge(drawer,20,150,410,8.,0.,BRASS)
	var note:=label(drawer,"",20,164,410,24,14,MUTED)
	live.append(func():
		points.text="+%d points" % s.gain()
		power.text="× %s   →   × %s" % [game.number(s.multiplier()),game.number(s.multiplier()*3.)]
		line.set_value(float(s.cycle_value)/maxf(1.,float(s.next_point())))
		note.text="Prochain point : %s / %s de valeur" % [C.compact(s.cycle_value),C.compact(s.next_point())])
	toggle_row(200,"M’avertir à chaque nouveau point","bang")
	label(drawer,"Tu as %d point%s à dépenser." % [s.points,"s" if s.points>1 else ""],20,250,410,24,14,BRASS if s.points>0 else MUTED)
	on_site("Déclencher le Big Bang, choisir tes bonus")

func finder_drawer():
	var s=game.state
	frame(852,362,720.,"search","Chercher dans ton univers","La famille choisie s’illumine, le reste du ciel s’estompe")
	drawer.get_meta("note").size.x=560
	family_grid(drawer,14,78,9,92,136,56,s.bodies,game.signs.family,func(kind): game.find_family(kind))
	if game.signs.family>=0: action(drawer,"Tout réafficher",672,16,164,42,func(): game.stop_finding(); reopen(),false,15)
