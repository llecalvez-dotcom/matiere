extends "res://interface.gd"
## Haut de l'écran : matière à gauche, reconstruction à droite, feuille suivie
## et journal des envois du joueur. Les automates travaillent sans rien afficher.
const C=preload("campaign.gd")
var game
var stock:Label
var rate:Label
var sent:Label
var percent:Label
var goal:Panel
var goal_name:Label
var goal_note:Label
var goal_gauge:Gauge
var feed:Array=[] # {kind, quantity, age, row, text}
var shown_goal:=""
var missions:Control

func build(owner_game):
	game=owner_game
	var matter:=screen(self,26,24,250,60,30)
	icon(matter,"atom",20,16,WHITE)
	stock=label(matter,"",62,7,176,28,21,WHITE,true)
	rate=label(matter,"",62,33,176,19,13,MUTED)
	var mission:=screen(self,1108,24,234,60,30)
	sent=label(mission,"",24,7,196,28,17,WHITE,true)
	percent=label(mission,"",24,33,196,19,13,MUTED)
	var gear:=floating(self,1354,24,60,60,func(): if game.dialog=="": game.settings(),30)
	gear.tooltip_text="Réglages   ·   Échap"
	icon(gear,"settings",16,16,WHITE)
	goal=screen(self,26,94,250,54,27)
	icon(goal,"pin",18,13,MUTED,.95)
	goal_name=label(goal,"",56,6,178,22,14,WHITE,true)
	goal_name.clip_text=true
	goal_note=label(goal,"",56,26,178,17,12,MUTED)
	goal_gauge=gauge(goal,56,46,166,3.)
	goal.hide()
	missions=preload("missions.gd").new()
	put(self,missions,0,0,1440,880)
	missions.build(game)

func refresh():
	var s=game.state
	stock.text=game.number(s.stock)
	rate.text="+%s / min" % game.number(s.per_minute())
	sent.text="%s %s" % [amount(s.sent),"objet" if s.sent in ["0","1"] else "objets"]
	percent.text=s.progress_text+" de l’univers"
	var option:Array=game.goal_option()
	goal.visible=not option.is_empty()
	if goal.visible:
		var cost:float=s.laboratory_cost(option[2])
		fit_line(goal_name,option[1] if heavy.get_string_size(option[1],HORIZONTAL_ALIGNMENT_LEFT,-1,12).x<=178. else option[1].trim_prefix("Automate "),178.,14)
		goal_note.text="Prête à étudier au laboratoire" if s.stock>=cost else "Encore %s matière" % game.number(ceil(cost-s.stock))
		goal_note.add_theme_color_override("font_color",SAGE if s.stock>=cost else MUTED)
		goal_gauge.set_value(s.stock/maxf(1.,cost),SAGE)
	missions.refresh()
	arrange()

# Le portrait dit déjà la famille : un nom trop long s'efface devant la quantité.
func gained(quantity:String,kind:int)->String:
	var text:="+"+counted(quantity,kind)
	return text if heavy.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x<=164. else "+"+amount(quantity)

# Une ligne par famille : les envois rapprochés s'additionnent.
func report(kind:int,quantity:String):
	for line in feed:
		if line.kind==kind and line.age<6.:
			line.quantity=C.plus(line.quantity,quantity)
			fit_line(line.text,gained(line.quantity,kind),164.,14)
			line.age=minf(line.age,.3)
			return
	var row:=floating(self,26,0,250,46,func(): game.find_family(kind),23)
	row.tooltip_text="Voir où ils sont"
	medallion(row,kind,6,5,36)
	var line:={"kind":kind,"quantity":quantity,"age":0.,"row":row}
	line.text=label(row,"",52,0,164,45,14,WHITE,true)
	fit_line(line.text,gained(quantity,kind),164.,14)
	icon(row,"eye",220,13,MUTED,.7)
	feed.push_front(line)
	row.modulate.a=0.
	while feed.size()>4: feed.pop_back().row.queue_free()
	arrange()

func arrange():
	var y:=158. if goal.visible else 94.
	for line in feed:
		line.row.position.y=y
		y+=52.

func _process(dt):
	for line in feed.duplicate():
		line.age+=dt
		var life:=13.
		line.row.modulate.a=minf(clampf(line.age/.25,0.,1.),clampf((life-line.age)/.8,0.,1.))
		if line.age>=life:
			line.row.queue_free()
			feed.erase(line)
			arrange()

# Bas du journal des envois, pour que les repères du ciel ne le couvrent pas.
func lowest()->float:
	return (158. if goal.visible else 94.)+52.*feed.size()

func covers(point:Vector2)->bool:
	if not visible: return false
	if Rect2(1354,24,60,60).has_point(point) or missions.covers(point): return true
	for line in feed:
		if Rect2(line.row.position,line.row.size).has_point(point): return true
	return false
