extends "res://interface.gd"
## Défis du moment : trois petits objectifs à la fois, tirés de ce que le joueur
## peut vraiment faire maintenant, à valider dans le carnet (logbook.gd). Aucun
## n'est obligatoire. Ils ne proposent jamais d'expérience : elles restent des
## invitations rares. Les défis au long cours sont dans challenges.gd.
const C=preload("campaign.gd")
const PAUSE:=45. # Secondes avant qu'un défi validé soit remplacé.
const RANKS:=[[0,"Passager"],[4,"Observateur"],[12,"Navigateur"],[28,"Cartographe"],[55,"Astronome"],[100,"Cosmologue"]]
## Secondes de production offertes et machine où cela se passe (-1 : ailleurs).
const TYPES:={
	"canon":[22.,5,"launch"],"premier":[40.,5,"launch"],"palier":[25.,1,"collector"],"automate":[25.,2,"automates"],"loi":[18.,6,"lab"],
	"etude":[20.,-1,"eye"],"regard":[10.,-1,"telescope"],"fond":[14.,-1,"telescope"],"cherche":[6.,-1,"search"],
	"pause":[12.,-1,"seat"],"recolte":[12.,0,"atom"]}
## Une page par thème : fabriquer, regarder, et l'un ou l'autre.
const SHELVES:=[["canon","premier","palier","automate","loi"],["etude","regard","fond","cherche"],["pause","recolte","canon","regard","etude","automate","palier"]]
var game
var pages:Array=[] # {type, kind, goal, have, shelf, won} ou {rest, shelf}
var done:=0
var recent:Array=[]
var memory:Dictionary={}
var random:=RandomNumberGenerator.new()
var wait:=0.
var cycle:=-1
var strip:Panel
var strip_icon:Control
var strip_name:Label
var cover:Button
var strip_gauge:Gauge
var toast:Dictionary={} # Défi qui vient d'être réussi : {text, age}.
var shown_glyph:=""

func build(owner_game):
	game=owner_game
	random.randomize()
	strip=screen(self,1108,94,306,44,22)
	strip_icon=Control.new()
	put(strip,strip_icon,4,-5,40,54)
	strip_name=label(strip,"",50,0,236,42,14,WHITE)
	strip_name.clip_text=true
	strip_gauge=gauge(strip,50,36,226,2.)
	cover=tile(strip,0,0,306,44,press,false,22)
	dress(cover,CLEAR,Color(1,1,1,.07),CLEAR,WHITE,22)
	strip.hide()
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
			pages[shelf]={"type":item.type,"kind":int(item.get("kind",0)),"goal":str(item.get("goal","1")),"have":str(item.get("have","0")),"shelf":shelf,"won":bool(item.get("won",false))}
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
			if s.level<C.PRICE.size() and s.known_collector>s.level and s.solved.has(0) and soon(s.collector_step_price(),480.): return {"kind":0,"goal":"1"}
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
		"loi": return not s.studies.is_empty() or not game.laboratory_options().is_empty()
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
	memory={"manual":s.manual_sent.duplicate(),"level":s.level*100+s.collector_step,"ranks":s.factory_ranks.duplicate(),"laws":s.researched.size()}

func add(page:Dictionary,quantity:String):
	if page.get("won",false): return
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
		elif page.type=="pause" and not page.get("won",false) and game.space.seated and game.dialog=="":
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
		if not page.has("type") or page.get("won",false): continue
		match page.type:
			"canon","premier":
				var sent:String=C.plus(s.manual_sent[page.kind],memory.manual[page.kind],-1)
				if sent!="0": add(page,sent)
			"palier": if s.level*100+s.collector_step>memory.level: add(page,"1")
			"loi": if s.researched.size()>memory.laws: add(page,"1")
			"automate":
				for i in 18:
					if s.factory_ranks[i]>memory.ranks[i]:
						add(page,"1")
						break
			"cherche": if game.signs.family==page.kind: add(page,"1")
			"regard":
				if is_instance_valid(game.observatory) and is_instance_valid(game.observatory.stage) and int(game.observatory.selected.get("kind",-1))==page.kind: add(page,"1")
			"fond":
				if is_instance_valid(game.observatory) and int(game.observatory.backdrop.get("kind",-1)) in [16,17]: add(page,"1")
		if pages[page.shelf]==page and not page.get("won",false) and not fits(page): pages[page.shelf]={"rest":3.,"shelf":page.shelf}
	remember()

func gift(page:Dictionary)->float:
	return maxf(20.,game.state.rate()*float(TYPES[page.type][0]))

## Le défi est réussi : il attend que le joueur le valide.
func complete(page:Dictionary):
	if pages[page.shelf]!=page or page.get("won",false): return
	page["won"]=true
	page.have=page.goal
	celebrate(words(page)[0])
	store()
	refresh()

func celebrate(text:String):
	toast={"text":text,"age":0.}
	game.play(659)

func ready_count()->int:
	return pages.filter(func(page): return page.get("won",false)).size()

func claim(index:int)->float:
	var page:Dictionary=pages[index]
	if not page.get("won",false): return 0.
	var amount_won:=gift(page)
	var before:=rank()
	game.state.earn(amount_won)
	done+=1
	recent.append(page.type)
	if recent.size()>4: recent.pop_front()
	pages[index]={"rest":PAUSE,"shelf":page.shelf}
	store()
	if rank()!=before: game.notify_science("Carnet de défis · "+rank(),"%d défis du moment validés. L’équipage te nomme %s." % [done,rank().to_lower()])
	return amount_won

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
	var chosen:=14
	while chosen>11 and heavy.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,chosen).x>width-4.: chosen-=1
	target.add_theme_font_size_override("font_size",chosen)
	target.text=text

func count(page:Dictionary)->String:
	return "" if page.goal=="1" else "%s / %s" % [page.have,page.goal]

func headline()->Dictionary:
	var best:={}
	for page in pages:
		if page.has("type") and not page.get("won",false) and (best.is_empty() or share(page)>share(best)): best=page
	return best

func paint(holder:Control,glyph:String,color:Color):
	for child in holder.get_children(): child.queue_free()
	icon(holder,glyph,11,14,color,.92)

## Ce qu'il y a de plus utile à faire maintenant : {text, note, glyph, share, go}.
## Une tâche de bord d'abord, puis ce qui est prêt et payable, puis un défi du moment.
func now()->Dictionary:
	var s=game.state
	if is_instance_valid(game.duties) and not game.duties.current.is_empty():
		var duties=game.duties
		return {"text":duties.title(),"note":duties.LIST[duties.current.type][1],"glyph":duties.glyph(),"share":duties.share(),"go":duties.go}
	var visit:=func(id:int): return func(): game.space.travel_to(id)
	if s.construction>=0 and s.remaining<=0.: return {"text":"À lancer : "+C.NAMES[s.construction].to_lower(),"note":"À la Fonderie","glyph":"launch","share":0.,"go":visit.call(5)}
	if s.solved.has(0) and s.known_collector>s.level and s.level<C.PRICE.size() and s.stock>=s.collector_step_price():
		var parts:int=s.collector_steps()
		return {"text":"Construis le Collecteur" if parts==1 else "Collecteur : étape %d sur %d" % [s.collector_step+1,parts],"note":"La matière est prête","glyph":"collector","share":0.,"go":visit.call(1)}
	if s.known_click_rank>s.click_rank and s.stock>=s.click_upgrade_price(s.click_rank)*.5: return {"text":"Installe l’amplificateur","note":"Au Collecteur","glyph":"collector","share":0.,"go":visit.call(1)}
	if game.forge_plan_cost()>0. and s.built.has("foundry") and s.stock>=game.forge_plan_cost(): return {"text":"Pose un nouveau plan","note":"À la Fonderie","glyph":"foundry","share":0.,"go":visit.call(5)}
	if s.studies.size()<s.study_bays():
		for option in game.laboratory_options():
			if s.stock>=s.laboratory_cost(option[2]): return {"text":"Une étude est à ta portée","note":"Au laboratoire","glyph":"lab","share":0.,"go":visit.call(6)}
	if s.built.has("archives") and game.returned_pages()>0: return {"text":"Une page de l’Atlas est revenue","note":"Son encre vient de reparaître","glyph":"atlas","share":0.,"go":visit.call(4)}
	return {}

func press():
	if strip_goal.has("go"): strip_goal.go.call()
	else: game.open_log()

var strip_goal:Dictionary={}
func refresh():
	if strip==null: return
	var page:=headline()
	var waiting:int=ready_count()+game.feats.ready.size()
	var goal:=now() if active() else {}
	# Une tâche en cours passe avant les défis à valider ; le reste attend après eux.
	if waiting>0 and game.duties.current.is_empty(): goal={}
	strip_goal=goal if toast.is_empty() else {}
	strip.visible=active() and (not page.is_empty() or waiting>0 or not goal.is_empty() or not toast.is_empty())
	if not strip.visible: return
	var win:=not toast.is_empty() or (goal.is_empty() and waiting>0)
	var glyph:String="check" if win else goal.glyph if not goal.is_empty() else TYPES[page.type][2]
	if glyph!=shown_glyph:
		shown_glyph=glyph
		paint(strip_icon,glyph,SAGE)
	var part:float=0. if win else goal.share if not goal.is_empty() else share(page)
	strip_gauge.visible=part>0.
	strip_gauge.set_value(part)
	if win:
		write(strip_name,toast.text if not toast.is_empty() else ("1 défi à valider" if waiting==1 else "%d défis à valider" % waiting),236.)
		cover.tooltip_text="Carnet de défis   ·   C"
	elif not goal.is_empty():
		write(strip_name,goal.text,236.)
		cover.tooltip_text=goal.note+"   ·   Clique pour y aller"
	else:
		var text:=words(page)
		write(strip_name,text[0],236.)
		cover.tooltip_text=(count(page)+"   ·   " if count(page)!="" else "")+text[1]

## Hauteur où peuvent s'afficher les annonces sans cacher le carnet.
func bottom()->float:
	return 148. if strip!=null and strip.visible else 94.

func go(index:int):
	var page:Dictionary=pages[index]
	if not page.has("type") or game.dialog!="": return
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
	return strip!=null and strip.visible and Rect2(strip.position-Vector2(6,6),strip.size+Vector2(12,12)).has_point(point)
