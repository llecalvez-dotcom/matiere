extends "res://interface.gd"
## Penché sur le bureau du laboratoire. Les feuilles sont dans l'Arche (paperwork.gd) :
## ici, il n'y a que les gestes et les quelques boutons de la feuille tenue en main.
var game
var papers
var space
var held:=""             # Feuille dont les boutons sont affichés.
var hand:Control         # Boutons de la feuille en main.
var tray:Control         # Éparpiller, ranger.
var confirm:Button
var lack:Label
var bar
var cost:=0.
var pressed:=""
var start:=Vector2.ZERO
var moved:=false
var down:=false

func build(owner_game):
	game=owner_game
	space=game.space
	papers=space.papers
	mouse_filter=MOUSE_FILTER_STOP
	hand=Control.new()
	tray=Control.new()
	for part in [hand,tray]:
		put(self,part,-position.x,0,1440,880)
		part.mouse_filter=MOUSE_FILTER_IGNORE
	var stock:=screen(self,26-position.x,22,250,50,25,.55)
	game.purse=label(stock,"",20,0,140,50,19,WHITE,true)
	label(stock,"matière",150,0,82,50,15,MUTED,false,2)
	icon_action(self,"close",1376-position.x,24,46,game.close_dialog,"Se redresser   ·   Échap")
	screen(tray,1278,796,136,60,30,.60)
	var spread:=icon_action(tray,"scatter",1285,803,46,func(): papers.scatter(); flutter(),"Éparpiller les feuilles")
	var stack:=icon_action(tray,"layers",1361,803,46,func(): papers.gather(); flutter(),"Ranger en tas")
	spread.name="Eparpiller"
	stack.name="Ranger"
	refresh()

func flutter(): game.play(392)

func point(event:InputEventMouse)->Vector2: return event.position+position

func _gui_input(event):
	if event is InputEventMouseMotion:
		var ray:=Frame.ray(space.camera,point(event))
		var eye:Vector3=space.camera.global_position
		if down and pressed!="" and not moved and start.distance_to(event.position)>7.:
			moved=true
			if papers.hand=="": papers.grab(pressed,eye,Frame.ray(space.camera,start+position))
		if papers.carried!="": papers.drag(eye,ray)
		else: hover(papers.at(eye,ray) if not down else "")
		mouse_default_cursor_shape=CURSOR_DRAG if papers.carried!="" else CURSOR_POINTING_HAND if papers.hovered!="" else CURSOR_ARROW
	elif event is InputEventMouseButton:
		var ray:=Frame.ray(space.camera,point(event))
		var eye:Vector3=space.camera.global_position
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				down=true
				moved=false
				start=event.position
				pressed=papers.at(eye,ray)
			else:
				down=false
				if papers.carried!="": release(eye,ray)
				elif not moved: click(pressed)
		elif event.pressed and event.button_index==MOUSE_BUTTON_RIGHT: put_back()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]: leaf(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)

func hover(key:String):
	if papers.hand!="" or papers.tidy and key!="" and papers.sheets[key].place=="desk" and key!=top(): key=""
	papers.hovered=key

func top()->String:
	var best:=""
	var rank:=-1
	for sheet in papers.on_desk():
		if sheet.rank>rank:
			rank=sheet.rank
			best=sheet.key
	return best

func click(key:String):
	if papers.hand!="":
		if key!=papers.hand: put_back()
		return
	if key=="": return
	take(top() if papers.tidy and papers.sheets[key].place=="desk" else key)

## Posée sur un cadre libre, la feuille part à l'étude ; ailleurs, elle reste où on la lâche.
func release(eye:Vector3,ray:Vector3):
	var key:String=papers.carried
	var bay:int=papers.bay_at(eye,ray)
	papers.drop()
	if bay<0 or papers.bays[bay].key!="": return
	var item:Array=game.sheet_option(key)
	if item.is_empty(): return
	if game.state.stock<game.state.laboratory_cost(item[2]): take(key) # La feuille dit ce qu'il manque.
	else: game.study_technology(key,item[2])

func take(key:String):
	if key=="" or not papers.sheets.has(key): return
	papers.take(key)
	game.research_sheet=maxi(0,papers.order.find(key))
	flutter()
	refresh()

func put_back()->bool:
	if papers.hand=="": return false
	papers.put_back()
	refresh()
	return true

## Molette et flèches : la feuille suivante vient en main.
func leaf(step:int):
	if papers.order.is_empty(): return
	var from:int=papers.order.find(papers.hand)
	take(papers.order[posmod(from+step if from>=0 else 0,papers.order.size())])

## Boutons sous la feuille tenue : étudier et suivre, ou retirer, ou y aller.
func refresh():
	var key:String=papers.hand
	tray.visible=key==""
	var place:={}
	for item in game.study_places: if item.get("key","")==key and key!="": place=item
	var mood:=key+("·étude" if not place.is_empty() and not place.done else "·finie" if not place.is_empty() else "")+str(game.state.comfort.get("goal","")==key)
	if mood!=held:
		held=mood
		clear(hand)
		confirm=null
		lack=null
		bar=null
		if key!="": controls(key,place)
	if confirm==null: return
	var price:float=game.state.laboratory_cost(cost)
	var enough:bool=game.state.stock>=price
	var full:bool=game.state.studies.size()>=game.state.study_bays()
	confirm.disabled=full or not enough
	confirm.text="Cadres occupés" if full else "Étudier"
	bar.visible=not enough
	# S'il manque de la matière, les boutons laissent la place à ce qu'il reste à réunir.
	for part in hand.get_children(): if part is Button: part.position.y=782. if enough else 802.
	for part in hand.get_children(): if part is Button: part.size.y=58. if enough else 46.
	bar.set_value(game.state.stock/maxf(1.,price))
	lack.text="" if enough else "Encore %s matière%s" % [number_of(ceil(price-game.state.stock)),game.dock.eta(price)]

func number_of(value:float)->String: return game.number(value)

func controls(key:String,place:Dictionary):
	if place.is_empty():
		var item:Array=game.sheet_option(key)
		if item.is_empty(): return
		cost=item[2]
		screen(hand,484,766,472,90,40,.68)
		lack=label(hand,"",500,772,440,20,14,WHITE,false,1)
		bar=gauge(hand,560,795,320,3.)
		confirm=action(hand,"Étudier",500,782,300,58,game.study_technology.bind(key,cost),true,19)
		var chosen:bool=game.state.comfort.get("goal","")==key
		var keep:=action(hand,"Suivie" if chosen else "Suivre",812,782,128,58,func(): game.follow("" if chosen else key); game.sync_desk(); refresh(),false,16)
		mark(keep,chosen,22)
		keep.tooltip_text="Garder son coût affiché en haut à gauche"
	elif not place.done:
		screen(hand,574,766,292,90,40,.68)
		action(hand,"Retirer la feuille",590,782,260,58,func(): game.withdraw_study(key); put_back(),false,17).tooltip_text="Son coût est rendu"
	elif game.study_place(key)>=0:
		screen(hand,574,766,292,90,40,.68)
		action(hand,"Y aller",590,782,260,58,game.visit_study.bind(key),true,19)
