extends "res://interface.gd"
## Haut de l'écran : matière à gauche, reconstruction à droite, feuille suivie
## et journal des envois.
const C=preload("campaign.gd")
var game
var stock:Label
var rate:Label
var sent:Label
var percent:Label
var advance:Gauge
var goal:Panel
var goal_name:Label
var goal_note:Label
var goal_gauge:Gauge
var feed:Array=[] # {kind, quantity, automatic, age, row, text}
var shown_goal:=""
var missions:Control

func build(owner_game):
	game=owner_game
	var matter:=screen(self,26,24,318,76,5,17)
	icon(matter,"atom",16,20,MINT,1.28)
	stock=label(matter,"",66,8,240,36,25,WHITE,true)
	rate=label(matter,"",66,42,240,24,15,MINT)
	var mission:=screen(self,1040,24,318,76,5,17)
	sent=label(mission,"",18,8,286,34,20,WHITE,true)
	percent=label(mission,"",18,38,286,20,14,MUTED)
	advance=gauge(mission,18,62,282,5.,0.,BRASS)
	var gear:=icon_action(self,"settings",1374,24,42,func(): if game.dialog=="": game.settings(),"Réglages   ·   Échap")
	dress(gear,Color(BG,.93),TILE_UP,ENAMEL,WHITE,13)
	goal=screen(self,26,122,318,58,4,14)
	icon(goal,"pin",10,15,BRASS,.95)
	goal_name=label(goal,"",46,5,262,25,15,WHITE,true)
	goal_name.clip_text=true
	goal_note=label(goal,"",46,27,262,18,13,MUTED)
	goal_gauge=gauge(goal,46,48,258,4.,0.,BRASS)
	goal.hide()
	missions=preload("missions.gd").new()
	put(self,missions,0,0,1440,880)
	missions.build(game)

func refresh():
	var s=game.state
	stock.text=game.number(s.stock)
	rate.text="+%s / min" % game.number(s.per_minute())
	sent.text="%s %s" % [amount(s.sent),"objet lancé" if s.sent=="1" else "objets lancés"]
	percent.text="Univers reconstruit à "+s.progress_text
	advance.set_value(magnitude(s.sent,s.total))
	var option:Array=game.goal_option()
	goal.visible=not option.is_empty()
	if goal.visible:
		var cost:float=s.laboratory_cost(option[2])
		goal_name.text=option[1]
		goal_note.text="Prête à étudier au laboratoire" if s.stock>=cost else "Encore %s matière" % game.number(ceil(cost-s.stock))
		goal_note.add_theme_color_override("font_color",MINT if s.stock>=cost else MUTED)
		goal_gauge.set_value(s.stock/maxf(1.,cost),MINT if s.stock>=cost else BRASS)
	missions.refresh()
	arrange()

# Une ligne par famille : les envois rapprochés s'additionnent.
func report(kind:int,quantity:String,automatic:bool):
	for line in feed:
		if line.kind==kind and line.automatic==automatic and line.age<6.:
			line.quantity=C.plus(line.quantity,quantity)
			line.text.text="+"+counted(line.quantity,kind)
			line.age=minf(line.age,.3)
			return
	var row:=tile(self,26,0,318,50,func(): game.find_family(kind),false,14)
	dress(row,Color(BG,.93),TILE_UP,Color(ENAMEL,.55) if automatic else MINT,WHITE,14)
	row.tooltip_text="Voir où ils sont"
	medallion(row,kind,7,6,38)
	var line:={"kind":kind,"quantity":quantity,"automatic":automatic,"age":0.,"row":row}
	line.text=label(row,"+"+counted(quantity,kind),54,4,232,25,15,WHITE,true)
	line.text.clip_text=true
	label(row,"Automate   ·   Voir" if automatic else "Envoyés   ·   Voir",54,26,220,18,13,MUTED if automatic else MINT)
	icon(row,"eye",286,15,MUTED,.7)
	feed.push_front(line)
	row.modulate.a=0.
	while feed.size()>4: feed.pop_back().row.queue_free()
	arrange()

func arrange():
	var y:=198. if goal.visible else 122.
	for line in feed:
		line.row.position.y=y
		y+=57.

func _process(dt):
	for line in feed.duplicate():
		line.age+=dt
		var life:=7. if line.automatic else 13.
		line.row.modulate.a=minf(clampf(line.age/.25,0.,1.),clampf((life-line.age)/.8,0.,1.))
		if line.age>=life:
			line.row.queue_free()
			feed.erase(line)
			arrange()

# Bas du journal des envois, pour que les repères du ciel ne le couvrent pas.
func lowest()->float:
	return (198. if goal.visible else 122.)+57.*feed.size()

func covers(point:Vector2)->bool:
	if not visible: return false
	if Rect2(1374,24,42,42).has_point(point) or missions.covers(point): return true
	for line in feed:
		if Rect2(line.row.position,line.row.size).has_point(point): return true
	return false
