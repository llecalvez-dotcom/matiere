extends "res://interface.gd"
## Barre du bas, en icônes : les machines et les vues sur l'univers. Le nom
## apparaît au survol. Chaque machine ouvre un tiroir de petites actions à
## distance ; les vraies se font sur place. L'Atlas ne se lit qu'à sa machine.
const C=preload("campaign.gd")
const ORDER:=[0,6,1,5,2,3]
const GLYPHS:={0:"atom",6:"lab",1:"collector",5:"foundry",2:"automates",3:"bang"}
const TITLES:={0:"Matière",6:"Laboratoire",1:"Collecteur",5:"Fonderie",2:"Automates",3:"Big Bang"}
const TOOLS:=[["search","Chercher","F"],["telescope","Observer","O"],["map","Carte","M"],["ledger","Registre","L"]]
const FINDER:=100
const SLOT_W:=52.
const TOOL_W:=46.
const TOP:=814.
const BAR_H:=50.
var game
var bar:Panel
var slots:Dictionary={}
var shown:Array=[]
var opened:=-1
var drawer:Panel
var live:Array=[] # Mises à jour du tiroir ouvert.
var bubble:Panel # Nom et état de l'icône survolée.
var bubble_name:Label
var bubble_note:Label
var hovered:=-1

func build(owner_game):
	game=owner_game

func machines()->Array:
	return ORDER.filter(func(id): return game.space.machines[id].base.visible)

func arrange(ids:Array):
	shown=ids
	hovered=-1
	if is_instance_valid(bar): bar.queue_free()
	slots.clear()
	var width:=ids.size()*SLOT_W+TOOLS.size()*TOOL_W+25.
	bar=screen(self,720.-width*.5,TOP,width,BAR_H,31)
	for i in ids.size():
		var id:int=ids[i]
		var btn:=tile(bar,8+i*SLOT_W,4,42,42,toggle.bind(id),false,21)
		dress(btn,CLEAR,TILE_UP,CLEAR,WHITE,21)
		btn.gui_input.connect(func(event):
			if event is InputEventMouseButton and event.double_click and event.button_index==MOUSE_BUTTON_LEFT: go(id))
		icon(btn,GLYPHS[id],9,8,WHITE,.86)
		var lamp:=panel(btn,31,5,7,7,SAGE,CLEAR,4)
		slots[id]={"button":btn,"lamp":lamp,"gauge":gauge(btn,12,35,18,2.)}
		watch(btn,id)
	var x:=ids.size()*SLOT_W+15.
	panel(bar,x-6,13,1,24,DIM,CLEAR,0)
	for i in TOOLS.size():
		var btn:=tile(bar,x+i*TOOL_W,4,42,42,use_tool.bind(i),false,21)
		dress(btn,CLEAR,TILE_UP,CLEAR,WHITE,21)
		icon(btn,TOOLS[i][0],9,8,MUTED,.84)
		watch(btn,200+i)
	if not is_instance_valid(bubble):
		bubble=screen(self,0,TOP-42.,100,32,16)
		bubble_name=label(bubble,"",12,0,80,31,14,WHITE,true)
		bubble_note=label(bubble,"",12,0,80,31,13,MUTED)
	bubble.hide()

func watch(btn:Button,id:int):
	btn.mouse_entered.connect(func(): hovered=id; name_it())
	btn.mouse_exited.connect(func():
		if hovered==id: hovered=-1; name_it())

func icon_center(id:int)->Vector2:
	if id>=200: return tool_center(id-200)
	return bar.position+slots[id].button.position+slots[id].button.size*.5

func name_it():
	bubble.visible=hovered>=0 and opened<0
	if not bubble.visible: return
	var title:String=TOOLS[hovered-200][1] if hovered>=200 else TITLES[hovered]
	var note:String=TOOLS[hovered-200][2] if hovered>=200 else str(status_of(hovered)[0])
	if bubble_name.text==title and bubble_note.text==note: return
	bubble_name.text=title
	bubble_note.text=note
	var first:=heavy.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
	var second:=regular.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
	bubble_name.size.x=first+4.
	bubble_note.position.x=first+24.
	bubble_note.size.x=second+4.
	bubble.size.x=first+second+38.
	bubble.position.x=icon_center(hovered).x-bubble.size.x*.5

func tool_center(i:int)->Vector2:
	return bar.position+Vector2(shown.size()*SLOT_W+15.+i*TOOL_W+(TOOL_W-4.)*.5,BAR_H*.5)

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
	if is_instance_valid(drawer): drawer.queue_free()
	drawer=null
	for id in slots: dress(slots[id].button,CLEAR,TILE_UP,CLEAR,WHITE,21)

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
		slot.lamp.visible=status[2] or not game.duties.current.is_empty() and game.duties.place()==id
		slot.gauge.visible=status[1]>=0.
		slot.gauge.set_value(maxf(0.,status[1]),SAGE)
	name_it()
	for update_part in live: update_part.call()

func delay(seconds:float)->String:
	if seconds<1.: return "1 s"
	if seconds<60.: return "%d s" % ceili(seconds)
	if seconds<3600.: return "%d min" % ceili(seconds/60.)
	if seconds<360000.: return "%d h %02d" % [floori(seconds/3600.),floori(fmod(seconds,3600.)/60.)]
	return "plus tard"

func wait_for(cost:float)->float:
	return maxf(0.,cost-game.state.stock)/maxf(.001,game.state.rate()*game.state.speed())

# Attente annoncée après un prix. Sans collecteur, elle ne dépend que des clics.
func eta(cost:float)->String:
	return "   ·   "+delay(wait_for(cost)) if game.state.rate()>0. else ""

func points(count:int)->String:
	return "+%d point%s" % [count,"s" if count>1 else ""]

# [texte, jauge (-1 : aucune), attention requise]
func status_of(id:int)->Array:
	var s=game.state
	match id:
		0: return ["+%s / clic" % game.number(s.click_amount()) if s.solved.has(0) else "1er atome",-1.,not s.solved.has(0)]
		6:
			if not s.studies.is_empty():
				var best:Dictionary=s.studies[0]
				for item in s.studies: if item.remaining<best.remaining: best=item
				return ["Étude en cours   ·   "+delay(best.remaining/s.speed()),1.-best.remaining/maxf(.001,best.total),false]
			var ready:=0
			var options:Array=game.laboratory_options()
			for item in options:
				if s.stock>=s.laboratory_cost(item[2]): ready+=1
			return ["%d à étudier" % ready if ready>0 else ("%d feuille%s" % [options.size(),"s" if options.size()>1 else ""] if options.size()>0 else "À jour"),-1.,ready>0]
		1:
			if s.level>=C.MODULE.size(): return ["Niveau max",1.,false]
			if s.known_click_rank>s.click_rank: return ["Amplificateur",-1.,true]
			if s.known_collector<=s.level: return ["Plan requis",-1.,false]
			var cost:float=s.collector_step_price()
			return ["À construire" if s.stock>=cost else (delay(wait_for(cost)) if s.rate()>0. else game.number(cost)+" matière"),s.stock/cost,s.stock>=cost]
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
		_:
			if s.finished() or s.bangs>=8: return ["Terminé",-1.,false]
			var gain:int=s.gain()
			return [points(gain) if gain>0 else "En attente",clampf(float(s.cycle_value)/maxf(1.,float(s.next_point())),0.,1.),s.can_reset()]

# ---- Tiroirs ----

func frame(width:float,height:float,center:float,_glyph:String,title:String,subtitle:="")->Panel:
	drawer=screen(self,clampf(center-width*.5,14.,1426.-width),TOP-16.-height,width,height,30)
	label(drawer,title,24,14,width-200,40,21,WHITE,true)
	var note:=label(drawer,subtitle,width-264,14,240,40,14,MUTED,false,2)
	drawer.set_meta("note",note)
	var slide:=create_tween().set_parallel(true)
	drawer.pivot_offset=Vector2(width*.5,height)
	drawer.modulate.a=0.
	slide.tween_property(drawer,"modulate:a",1.,.12)
	return drawer

func say(text:String):
	if is_instance_valid(drawer): drawer.get_meta("note").text=text

# Ce que la machine seule permet, en personne.
func on_site(text:String):
	var y:=drawer.size.y-58.
	var body:=paragraph(drawer,text,24,y,drawer.size.x-180,44,14,MUTED)
	body.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	var walk:=action(drawer,"Y aller      ",drawer.size.x-136,y,120,44,go.bind(opened),false,15)
	icon(walk,"walk",86,11,WHITE,.8)

func open(id:int):
	if game.dialog!="" or game.intro: return
	close()
	opened=id
	if slots.has(id): dress(slots[id].button,CHOSEN,CHOSEN_UP,Color(SAGE,.8),WHITE,21)
	var center:=720.
	if slots.has(id): center=icon_center(id).x
	bubble.hide()
	match id:
		0: matter_drawer(center)
		6: lab_drawer(center)
		1: collector_drawer(center)
		5: foundry_drawer(center)
		2: automates_drawer(center)
		3: bang_drawer(center)
		FINDER: finder_drawer()
	for update_part in live: update_part.call()

func reopen(): open(opened)

func fact(x:float,y:float,w:float,title:String)->Label:
	var card:=panel(drawer,x,y,w,58,CLEAR,CLEAR,12)
	label(card,title,10,7,w-20,18,13,MUTED)
	var value:=label(card,"",10,26,w-20,26,18,WHITE,true)
	value.clip_text=true
	return value

func toggle_row(y:float,text:String,key:String):
	var active:bool=game.state.comfort.get(key,false)
	var btn:=tile(drawer,14,y,drawer.size.x-28,46,func(): game.set_alert(key,not active); reopen(),active,22)
	icon(btn,"bell",12,9,SAGE if active else MUTED,.92)
	label(btn,text,50,0,drawer.size.x-150,46,15,WHITE,true)
	label(btn,"Activé" if active else "Désactivé",drawer.size.x-138,0,96,46,14,SAGE if active else MUTED,true,2)

func matter_drawer(center:float):
	frame(430,280,center,"atom","Matière")
	var s=game.state
	if not s.solved.has(0):
		paragraph(drawer,"Crée d’abord un atome d’hydrogène neutre. Toute la matière de l’Arche en découle.",24,84,382,70,16)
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
	on_site("Récolter en continu")

func collector_drawer(center:float):
	var s=game.state
	var full:bool=s.level>=C.MODULE.size()
	frame(450,288 if full else 342,center,"collector","Collecteur","Niveau %d sur %d" % [s.level,C.MODULE.size()])
	var title:=label(drawer,"",24,74,402,26,17,WHITE,true)
	title.clip_text=true
	var line:=gauge(drawer,24,108,402,4.)
	var note:=label(drawer,"",24,120,402,24,15,MUTED)
	live.append(func():
		if s.level>=C.MODULE.size():
			title.text="Tous les niveaux sont construits"
			line.set_value(1.)
			note.text="Production au maximum"
			return
		title.text="Suivant : "+C.MODULE[s.level]
		var step:="étape %d sur %d" % [s.collector_step+1,s.collector_steps()] if s.collector_steps()>1 else ""
		var cost:float=s.collector_step_price()
		line.set_value(s.stock/cost,SAGE)
		if s.known_collector<=s.level: note.text="Le plan reste à étudier au laboratoire"
		elif s.stock>=cost: note.text="Assez de matière : va le construire" if step=="" or s.stock>=s.collector_build_price() else "Prêt : "+step
		else: note.text=(step.capitalize().replace(" Sur "," sur ")+"   ·   " if step!="" else "")+"%s / %s%s" % [game.number(s.stock),game.number(cost),eta(cost)])
	var purge:=action(drawer,"",14,156,422,60,game.purge_filter,true,18)
	icon(purge,"filter",18,16,INK)
	live.append(func():
		purge.disabled=s.level==0 or s.purge_wait>0.
		purge.text="Collecteur à construire" if s.level==0 else ("Filtre propre   ·   %d s" % ceili(s.purge_wait) if s.purge_wait>0. else "Vider le filtre   +"+game.number(s.rate()*s.purge_seconds())))
	if not full: toggle_row(228,"M’avertir quand je peux construire","collector")
	on_site("Construire" if s.level<C.MODULE.size() else "Admirer la colonne pleine")

func lab_drawer(center:float):
	var s=game.state
	var options:Array=game.laboratory_options()
	options.sort_custom(func(a,b): return a[2]<b[2])
	var rows:=mini(3,options.size())
	var busy:int=s.studies.size()
	frame(500,206+maxi(1,rows)*62+busy*44,center,"lab","Laboratoire")
	for i in busy:
		var key:String=s.studies[i].key
		var name_label:=label(drawer,"",24,72+i*44,330,24,15,WHITE,true)
		fit_line(name_label,game.study_title(key),330.,15)
		var left_label:=label(drawer,"",346,72+i*44,130,24,14,SAGE,true,2)
		var line:=gauge(drawer,24,99+i*44,452,5.)
		live.append(func():
			if not s.studying(key):
				if opened==6: reopen.call_deferred()
				return
			for item in s.studies:
				if item.key==key:
					left_label.text=delay(item.remaining/s.speed())
					line.set_value(1.-item.remaining/maxf(.001,item.total),SAGE))
	if rows==0:
		paragraph(drawer,"Tu as tout étudié." if game.studied_all() else "Aucune autre feuille pour l’instant. Lance de nouveaux objets pour en découvrir.",24,80+busy*44,452,52,16)
	for i in rows:
		var item:Array=options[i]
		var chosen:bool=s.comfort.get("goal","")==item[0]
		var row:=tile(drawer,14,74+busy*44+i*62,472,56,func(): game.follow("" if chosen else item[0]); reopen(),chosen,22)
		icon(row,"pin",12,13,SAGE if chosen else MUTED,1.)
		var name_label:=label(row,"",50,5,300,26,15,WHITE,true)
		fit_line(name_label,item[1],300.,15)
		var cost:float=s.laboratory_cost(item[2])
		var note:=label(row,"",50,29,300,20,13,MUTED)
		live.append(func():
			note.text="Prête à étudier" if s.stock>=cost else "%s matière%s" % [game.number(ceil(cost)),eta(cost)]
			note.add_theme_color_override("font_color",SAGE if s.stock>=cost else MUTED))
		label(row,"Suivie" if chosen else "Suivre",366,0,90,56,14,SAGE if chosen else WHITE,true,2)
	var y:=80.+busy*44.+maxi(1,rows)*62.
	var sample:=action(drawer,"Échantillon au microscope",14,y,300,46,func(): close(); game.laboratory_samples(),false,15)
	sample.disabled=s.sent=="0"
	action(drawer,"Lampe",324,y,162,46,func(): game.space.toggle_lab_lamp(),false,15)
	on_site("Étudier les feuilles")

func foundry_drawer(center:float):
	var s=game.state
	if not s.built.has("foundry"): return site(center,5,20.)
	frame(500,310 if s.construction>=0 else 352,center,"foundry","Fonderie","Petits corps, petits lots" if s.construction<0 else "")
	if s.construction>=0:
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
	else:
		for i in int(s.POCKET_KINDS):
			var kind:int=i
			var x:float=14.+i*119.
			var card:=panel(drawer,x,66,113,216,CLEAR,CLEAR,22)
			var known:bool=s.foundry_rank>=i
			medallion(card,i,22,10,69,known)
			var name_label:=paragraph(card,C.NAMES[i],4,82,105,36,13,WHITE if known else MUTED)
			name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			name_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
			var note:=label(card,"",3,119,107,20,13,MUTED,false,1)
			var pair:Array=[]
			var lots:Array=s.pocket_lots()
			var wide:=(103.-3.*lots.size())/lots.size()
			for j in lots.size():
				var size:int=lots[j]
				var btn:=action(card,("× %d" if lots.size()<3 else "×%d") % size,6+j*(wide+3.),150,wide,46,craft_small.bind(kind,size),true,16 if lots.size()<3 else 13)
				pair.append([btn,size])
			live.append(func():
				for part in pair: part[0].disabled=not s.pocket_can(kind,part[1])
				note.text=game.number(C.COST[kind]) if known else "Plan requis"
				if known and not s.category_unlocked(kind): note.text="Prérequis"
				if s.missing(kind)=="0": note.text="Terminé"
				elif s.lot_request(kind,1)=="0": note.text="Réservé")
	on_site("Assister à l’assemblage" if s.construction>=0 else "Le reste, et les grands lots")

# Machine étudiée mais pas encore bâtie : son prix, et le chemin.
func site(center:float,id:int,cost:float):
	frame(430,142,center,GLYPHS[id],TITLES[id])
	on_site("Construire pour %s matière" % game.number(cost))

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
	if not s.built.has("automates"): return site(center,2,150.)
	var installed:Array=range(s.factory_ranks.size()).filter(func(i): return s.factory_ranks[i]>0)
	var rows:=maxi(1,ceili(installed.size()/6.))
	var running:=0
	for i in installed:
		if s.factory_enabled[i]: running+=1
	frame(500,204.+rows*78.,center,"automates","Automates")
	if installed.is_empty():
		paragraph(drawer,"Aucun automate installé. Le premier demande un plan du laboratoire et quelques lancements manuels.",24,82,452,60,16)
	for k in installed.size():
		var i:int=installed[k]
		var btn:=tile(drawer,14+(k%6)*79,74+floori(k/6.)*78,74,72,func(): game.toggle_factory(i); reopen(),false,22)
		var over:bool=s.missing(i)=="0"
		btn.disabled=over
		btn.tooltip_text="%s   ·   %s" % [C.NAMES[i],"terminé" if over else "niveau %d" % s.factory_ranks[i]]
		var round:=medallion(btn,i,9,8,56)
		live.append(func():
			var order:Dictionary=s.factory_orders[i]
			var on:bool=s.factory_enabled[i]
			set_medallion(round,on or over,1.-float(order.remaining)/maxf(.001,float(order.total)) if on and not order.is_empty() else 0.,SAGE,SAGE if on else Color(1,1,1,.12)))
		if over: icon(btn,"check",44,42,SAGE,.8)
		elif not s.factory_enabled[i]: icon(btn,"pause",23,21,WHITE,1.)
	var y:=80.+rows*78.
	var all:=action(drawer,"Tout arrêter" if running>0 else "Tout relancer",14,y,196,44,func(): game.toggle_all_factories(running==0); reopen(),false,15)
	all.disabled=installed.is_empty()
	label(drawer,"Budget",222,y,70,44,14,MUTED,false,2)
	segments(drawer,[[.4,"40 %"],[.7,"70 %"],[1.,"100 %"]],s.factory_share,302,y,184,44,func(value): game.set_factory_share(value); reopen(),14)
	on_site("Installer, améliorer")

func bang_drawer(center:float):
	var s=game.state
	if s.bangs>=8 or s.finished():
		frame(430,142,center,"bang","Big Bang")
		on_site("Huit renaissances : c’est le maximum" if s.bangs>=8 else "Ton univers est complet")
		return
	frame(450,314,center,"bang","Big Bang")
	var gained:=fact(14,76,206,"Gain si déclenché")
	var power:=fact(230,76,206,"Production de base")
	var line:=gauge(drawer,24,150,402,4.)
	var note:=label(drawer,"",24,164,402,24,14,MUTED)
	live.append(func():
		gained.text=points(s.gain())
		power.text="× "+game.number(s.multiplier())+("   →   × "+game.number(s.multiplier()*3.) if s.bangs<8 else "")
		line.set_value(float(s.cycle_value)/maxf(1.,float(s.next_point())))
		note.text="Prochain point : %s / %s de valeur" % [C.compact(s.cycle_value),C.compact(s.next_point())] if s.bangs<8 else "Huit renaissances : c’est le maximum")
	toggle_row(200,"M’avertir à chaque nouveau point","bang")
	on_site("Déclencher")

func finder_drawer():
	var s=game.state
	frame(852,362,720.,"search","Chercher dans ton univers","Il est encore vide" if s.cycle_count=="0" else "")
	family_grid(drawer,14,78,9,92,136,56,s.bodies,game.signs.family,func(kind): game.find_family(kind))
	if game.signs.family>=0: action(drawer,"Tout réafficher",672,16,164,42,func(): game.stop_finding(); reopen(),false,15)
