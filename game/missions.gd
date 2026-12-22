extends "res://interface.gd"
## Carnet de bord : trois petits objectifs à la fois, tirés de ce que le joueur
## peut vraiment faire maintenant. Aucun n'est obligatoire. Ils ne proposent
## jamais d'expérience : elles restent des invitations rares.
const C=preload("campaign.gd")
const PAUSE:=90. # Secondes avant qu'une page tournée soit remplacée.
const RANKS:=[[0,"Passager"],[4,"Observateur"],[12,"Navigateur"],[28,"Cartographe"],[55,"Astronome"],[100,"Cosmologue"]]
## Secondes de production offertes et machine où cela se passe (-1 : ailleurs).
const TYPES:={
	"canon":[22.,5,"launch"],"premier":[40.,5,"launch"],"palier":[25.,1,"collector"],"automate":[25.,2,"automates"],"loi":[18.,6,"lab"],
	"etude":[20.,-1,"eye"],"regard":[10.,-1,"telescope"],"fond":[14.,-1,"telescope"],"cherche":[6.,-1,"search"],
	"pause":[12.,-1,"seat"],"recolte":[12.,0,"atom"]}
## Une page par thème : fabriquer, regarder, et l'un ou l'autre.
const SHELVES:=[["canon","premier","palier","automate","loi"],["etude","regard","fond","cherche"],["pause","recolte","canon","regard","etude","automate","palier"]]
var game
var pages:Array=[] # {type, kind, goal, have, shelf} ou {rest, shelf}
var done:=0
var recent:Array=[]
var memory:Dictionary={}
var random:=RandomNumberGenerator.new()
var wait:=0.
var cycle:=-1
var strip:Panel
var strip_icon:Control
var strip_name:Label
var strip_note:Label
var strip_gauge:Gauge
var book:Panel
var rows:Array=[]
var title:Label
var subtitle:Label
var opened:=false
var toast:Dictionary={} # Page qui vient d'être tournée.
var shown_glyph:=""

func build(owner_game):
	game=owner_game
	random.randomize()
	strip=screen(self,1040,122,318,54,4,14)
	strip_icon=Control.new()
	put(strip,strip_icon,0,0,40,54)
	strip_name=label(strip,"",46,5,236,24,15,WHITE,true)
	strip_name.clip_text=true
	strip_note=label(strip,"",46,26,236,18,13,MUTED)
	strip_note.clip_text=true
	strip_gauge=gauge(strip,46,46,226,3.,0.,MINT)
	icon(strip,"right",286,13,MUTED,.7).rotation=0.
	var cover:=tile(strip,0,0,318,54,toggle,false,14)
	dress(cover,CLEAR,Color(1,1,1,.05),CLEAR,WHITE,14)
	cover.tooltip_text="Carnet de bord"
	book=screen(self,1040,122,318,318,5,17)
	title=label(book,"",18,10,240,26,17,WHITE,true)
	subtitle=label(book,"",18,36,286,20,13,MUTED)
	icon_action(book,"close",280,10,28,toggle,"Refermer").get_child(0).scale=Vector2.ONE*.62
	for i in SHELVES.size():
		var row:=tile(book,10,66+i*82,298,76,go.bind(i),false,13)
		var item:={"row":row,"icon":Control.new(),"glyph":""}
		put(row,item.icon,0,0,40,40)
		item.name=label(row,"",46,6,244,24,15,WHITE,true)
		item.name.clip_text=true
		item.note=label(row,"",46,29,244,18,13,MUTED)
		item.note.clip_text=true
		item.gauge=gauge(row,46,55,150,4.,0.,MINT)
		item.gift=label(row,"",200,46,88,20,13,BRASS,true,2)
		rows.append(item)
	strip.hide()
	book.hide()
	restore()

func restore():
	var saved=game.state.comfort.get("log",{})
	if not saved is Dictionary: saved={}
	done=int(saved.get("done",0))
	pages.clear()
	for i in SHELVES.size(): pages.append({"rest":0.,"shelf":i})
	var kept=saved.get("open",[])
	if kept is Array:
		for item in kept:
			if not item is Dictionary or not TYPES.has(item.get("type","")): continue
			var shelf:=clampi(int(item.get("shelf",0)),0,SHELVES.size()-1)
			pages[shelf]={"type":item.type,"kind":int(item.get("kind",0)),"goal":str(item.get("goal","1")),"have":str(item.get("have","0")),"shelf":shelf}
	cycle=game.state.bangs
	remember()

func store():
	var open:=[]
	for page in pages:
		if page.has("type"): open.append(page.duplicate())
	game.state.comfort["log"]={"done":done,"open":open}

func active()->bool:
	return game.state.credited[0]!="0" and not game.intro

func rank()->String:
	var name:=""
	for item in RANKS:
		if done>=item[0]: name=item[1]
	return name

# ---- Choisir ----

func soon(cost:float,seconds:float)->bool:
	return cost<=game.state.stock+game.state.rate()*seconds

func made()->Array:
	var list:=[]
	for kind in 18:
		if game.state.bodies[kind]!="0": list.append(kind)
	return list

func buildable()->Array:
	var s=game.state
	var list:=[]
	if not s.built.has("foundry"): return list
	for kind in mini(18,s.foundry_rank+1):
		if s.category_unlocked(kind) and s.missing(kind)!="0": list.append(kind)
	return list

## Une page de ce type, ou {} si elle n'a pas de sens maintenant.
func draft(type:String)->Dictionary:
	var s=game.state
	match type:
		"canon":
			var list:=buildable()
			list.reverse()
			# Les familles récentes d'abord, si le joueur peut se les offrir.
			for kind in list:
				if s.bodies[kind]=="0" or not soon(s.COSTS[kind],60.): continue
				if random.randf()<.35 and kind!=list[-1]: continue
				var lot:=1
				for size in [3,10,50]:
					if soon(s.COSTS[kind]*size,100.) and s.lot_request(kind,size)==str(size): lot=size
				return {"kind":kind,"goal":str(lot)}
		"premier":
			for kind in buildable():
				if s.bodies[kind]=="0" and soon(s.COSTS[kind],420.): return {"kind":kind,"goal":"1"}
		"palier":
			if s.level<C.PRICE.size() and s.known_collector>s.level and s.solved.has(0) and soon(s.collector_build_price(),480.): return {"kind":0,"goal":"1"}
		"automate":
			if s.built.has("automates"):
				for kind in 18:
					if s.automation_eligible(kind) and s.factory_ranks[kind]<5 and s.missing(kind)!="0" and soon(s.factory_price(kind),480.): return {"kind":kind,"goal":"1"}
		"loi":
			for option in game.laboratory_options():
				if soon(s.laboratory_cost(option[2]),480.): return {"kind":0,"goal":"1"}
		"etude": return {"kind":0,"goal":"1" if done<8 else str(random.randi_range(1,2))}
		"regard","cherche":
			var list:=made()
			if list.is_empty() or (type=="cherche" and list.size()<3): return {}
			return {"kind":list[random.randi_range(maxi(0,list.size()-7),list.size()-1)],"goal":"1"}
		"fond":
			if game.space.rocks.horizon.active and game.space.rocks.horizon.level.galaxies>.2: return {"kind":16,"goal":"1"}
		"pause": return {"kind":0,"goal":"20"}
		"recolte":
			if not s.finished(): return {"kind":0,"goal":"40"}
	return {}

func fits(page:Dictionary)->bool:
	var s=game.state
	match page.type:
		"canon": return buildable().has(page.kind)
		"premier": return s.bodies[page.kind]=="0" and buildable().has(page.kind)
		"palier": return s.level<C.PRICE.size()
		"automate": return s.built.has("automates")
		"loi": return not game.laboratory_options().is_empty()
		"regard","cherche": return s.bodies[page.kind]!="0"
		"fond": return game.space.rocks.horizon.active
		"recolte": return not s.finished()
	return true

func turn(shelf:int):
	var taken:=[]
	for page in pages:
		if page.has("type"): taken.append(page.type)
	var choices:Array=SHELVES[shelf].filter(func(type): return not taken.has(type))
	for fresh in [true,false]:
		var pool:=choices.filter(func(type): return recent.has(type)!=fresh)
		while not pool.is_empty():
			var type:String=pool.pop_at(random.randi_range(0,pool.size()-1))
			var found:=draft(type)
			if found.is_empty(): continue
			found.merge({"type":type,"have":"0","shelf":shelf})
			pages[shelf]=found
			store()
			return
	pages[shelf]={"rest":20.,"shelf":shelf}

# ---- Suivre ----

func remember():
	var s=game.state
	memory={"manual":s.manual_sent.duplicate(),"level":s.level,"ranks":s.factory_ranks.duplicate(),"laws":s.researched.size()}

func add(page:Dictionary,quantity:String):
	page.have=C.plus(page.have,quantity)
	if not C.less(page.have,page.goal): complete(page)

## Signalé par le jeu : « etude » et « recolte ».
func tell(type:String,_kind:=0):
	if not active(): return
	for page in pages:
		if page.get("type","")==type:
			add(page,"1")
			refresh()

func step(dt:float):
	if not toast.is_empty():
		toast.age+=dt
		if toast.age>4.5:
			toast={}
			refresh()
	if not active(): return
	var s=game.state
	for page in pages:
		if page.has("rest"):
			page.rest-=dt
			if page.rest<=0. and game.dialog=="" and s.challenge.is_empty(): turn(page.shelf)
		elif page.type=="pause" and game.space.seated and game.dialog=="":
			page.time=float(page.get("time",float(page.have)))+dt
			page.have=str(floori(page.time))
			if page.time>=float(page.goal): complete(page)
	wait-=dt
	if wait>0.: return
	wait=.3
	if cycle!=s.bangs:
		cycle=s.bangs
		remember()
	for page in pages.duplicate():
		if not page.has("type"): continue
		match page.type:
			"canon","premier":
				var sent:String=C.plus(s.manual_sent[page.kind],memory.manual[page.kind],-1)
				if sent!="0": add(page,sent)
			"palier": if s.level>memory.level: add(page,"1")
			"loi": if s.researched.size()>memory.laws: add(page,"1")
			"automate":
				for i in 18:
					if s.factory_ranks[i]>memory.ranks[i]:
						add(page,"1")
						break
			"cherche": if game.signs.family==page.kind: add(page,"1")
			"regard":
				if is_instance_valid(game.observatory) and is_instance_valid(game.observatory.close_view) and int(game.observatory.selected.get("kind",-1))==page.kind: add(page,"1")
			"fond":
				if is_instance_valid(game.observatory) and int(game.observatory.backdrop.get("kind",-1)) in [16,17]: add(page,"1")
		if page.has("type") and pages[page.shelf]==page and not fits(page): pages[page.shelf]={"rest":3.,"shelf":page.shelf}
	remember()

func gift(page:Dictionary)->float:
	return maxf(20.,game.state.rate()*float(TYPES[page.type][0]))

func complete(page:Dictionary):
	if pages[page.shelf]!=page: return
	var amount_won:=gift(page)
	var before:=rank()
	game.state.earn(amount_won)
	done+=1
	recent.append(page.type)
	if recent.size()>4: recent.pop_front()
	pages[page.shelf]={"rest":PAUSE,"shelf":page.shelf}
	toast={"page":page,"age":0.,"text":"+%s matière" % game.number(amount_won)}
	store()
	game.play(659)
	game.space.works.pulse_click()
	refresh()
	if rank()!=before: game.notify_science("Carnet de bord · "+rank(),"%d pages remplies. L’équipage te nomme %s." % [done,rank().to_lower()])
	game.save()

# ---- Montrer ----

func words(page:Dictionary)->Array:
	var kind:int=page.kind
	match page.type:
		"canon": return ["Envoie "+counted(page.goal,kind).to_lower(),"Au canon, depuis la Fonderie"]
		"premier": return ["À créer : "+C.NAMES[kind].to_lower(),"À fabriquer à la Fonderie"]
		"palier": return ["Construis un palier du Collecteur","Sur place"]
		"automate": return ["Installe ou améliore un automate","Au mur de vitrines"]
		"loi": return ["Étudie une feuille au laboratoire","Au bureau"]
		"etude": return ["Étudie une rencontre" if page.goal=="1" else "Étudie %s rencontres" % page.goal,"Clique sur un astre qui frôle l’Arche"]
		"regard": return ["À voir de près : "+C.NAMES[kind].to_lower(),"Au télescope, puis zoome"]
		"fond": return ["Trouve une galaxie lointaine","Au télescope, dans le décor"]
		"cherche": return ["Retrouve tes "+PLURALS[kind].to_lower(),"Avec Chercher"]
		"pause": return ["Assieds-toi face à l’univers","20 secondes sur la banquette"]
		"recolte": return ["Récolte 40 fois à la main","Sur la sphère de Matière"]
	return ["",""]

func share(page:Dictionary)->float:
	return clampf(float(page.have)/maxf(1.,float(page.goal)),0.,1.)

# Réduit un titre trop long au lieu de le couper.
func write(target:Label,text:String,width:float):
	if target.text==text: return
	var chosen:=15
	while chosen>11 and heavy.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,chosen).x>width-4.: chosen-=1
	target.add_theme_font_size_override("font_size",chosen)
	target.text=text

func count(page:Dictionary)->String:
	return "" if page.goal=="1" else "%s / %s" % [page.have,page.goal]

func headline()->Dictionary:
	var best:={}
	for page in pages:
		if page.has("type") and (best.is_empty() or share(page)>share(best)): best=page
	return best

func paint(holder:Control,glyph:String,color:Color):
	for child in holder.get_children(): child.queue_free()
	icon(holder,glyph,11,14,color,.92)

func refresh():
	if strip==null: return
	var page:=headline()
	var showing:bool=active() and (not page.is_empty() or not toast.is_empty())
	strip.visible=showing and not opened
	book.visible=opened and active()
	if strip.visible:
		var glyph:String="check" if not toast.is_empty() else TYPES[page.type][2]
		if glyph!=shown_glyph:
			shown_glyph=glyph
			paint(strip_icon,glyph,MINT)
		if not toast.is_empty():
			write(strip_name,words(toast.page)[0],236.)
			strip_note.text=toast.text
			strip_note.add_theme_color_override("font_color",MINT)
			strip_gauge.set_value(1.,MINT)
		else:
			var text:=words(page)
			write(strip_name,text[0],236.)
			strip_note.text=(count(page)+"   ·   " if count(page)!="" else "")+text[1]
			strip_note.add_theme_color_override("font_color",MUTED)
			strip_gauge.set_value(share(page),BRASS)
	if not book.visible: return
	title.text="Carnet de bord"
	var studied:int=game.state.comfort.get("studied",{}).size()
	subtitle.text="%s   ·   %s   ·   %d / 18 rencontres" % [rank(),"1 page" if done==1 else "%d pages" % done,studied]
	for i in rows.size():
		var item:Dictionary=rows[i]
		var here:Dictionary=pages[i]
		var ready:=here.has("type")
		item.row.disabled=not ready
		var glyph:String=TYPES[here.type][2] if ready else "check"
		if item.glyph!=glyph:
			item.glyph=glyph
			paint(item.icon,glyph,MINT if ready else MUTED)
		item.gauge.visible=ready
		if ready:
			var text:=words(here)
			write(item.name,text[0],244.)
			item.note.text=(count(here)+"   ·   " if count(here)!="" else "")+text[1]
			item.gauge.set_value(share(here),BRASS)
			item.gift.text="+"+game.number(gift(here))
		else:
			write(item.name,"Page suivante",244.)
			item.note.text="Dans %d s" % maxi(1,ceili(here.rest))
			item.gift.text=""

func toggle():
	opened=not opened
	if opened: game.toast_time=0.
	refresh()

## Hauteur où peuvent s'afficher les annonces sans cacher le carnet.
func bottom()->float:
	return 190. if strip!=null and strip.visible else 122.

func go(index:int):
	var page:Dictionary=pages[index]
	if not page.has("type") or game.dialog!="": return
	opened=false
	refresh()
	var place:int=TYPES[page.type][1]
	if place>=0: return game.quick_access(place)
	match page.type:
		"etude": game.passages.show_me()
		"regard":
			game.toggle_observatory()
			game.observatory.set_family(page.kind)
		"fond": game.toggle_observatory()
		"cherche": game.dock.toggle(game.dock.FINDER)
		"pause": game.space.face_station(-1)

func covers(point:Vector2)->bool:
	for item in [strip,book]:
		if item!=null and item.visible and Rect2(item.position-Vector2(6,6),item.size+Vector2(12,12)).has_point(point): return true
	return false
