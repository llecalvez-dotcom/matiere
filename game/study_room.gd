extends "res://interface.gd"
## Chambres d'étude du laboratoire : chaque feuille choisie y est lue par un
## faisceau, trait après trait, jusqu'à devenir un plan ou une loi. Rien ne se
## ferme quand on étudie : le joueur regarde, choisit la feuille suivante ou part.
const HEIGHT:=186.
const DONE_FOR:=40. # Une étude terminée reste visible, sauf si la place est reprise.
const PHASES:=[[.25,"Lecture de la feuille"],[.55,"Calculs"],[.85,"Essais"],[1.01,"Mise au propre"]]
var game
var bays:Array=[]

## La vitrine : la feuille, son dessin qui se révèle et le faisceau qui la lit.
class Case extends Control:
	const Schematic=preload("lab_schematic.gd")
	var SHEET:=Rect2(17,17,126,85) # Cadre de la feuille, centré dans la vitrine.
	var progress:=-1. # -1 : vide ; 1 : terminée.
	var clock:=0.
	var window:Control
	var motes:Array=[]
	var glow:Control
	func _init():
		clip_contents=true
		for i in 26: motes.append([fposmod(i*.7549,1.),fposmod(i*.5698,1.),.05+.09*fposmod(i*.271,1.)])
	func show_sheet(key:String):
		if window!=null: window.queue_free()
		if glow!=null: glow.queue_free()
		window=null
		glow=null
		if key=="": return
		var room:=size-Vector2(34.,38.)
		var ratio:=minf(room.x/330.,room.y/222.)
		SHEET.size=Vector2(330.,222.)*ratio
		SHEET.position=(size-SHEET.size)*.5
		window=Control.new()
		window.clip_contents=true
		window.mouse_filter=MOUSE_FILTER_IGNORE
		add_child(window)
		window.position=SHEET.position
		var drawing=Schematic.new()
		drawing.configure(key)
		drawing.mouse_filter=MOUSE_FILTER_IGNORE
		drawing.size=Vector2(330,222)
		drawing.scale=Vector2(SHEET.size.x/330.,SHEET.size.y/222.)
		window.add_child(drawing)
		# Le faisceau passe devant la feuille.
		glow=Control.new()
		glow.mouse_filter=MOUSE_FILTER_IGNORE
		glow.set_anchors_preset(PRESET_FULL_RECT)
		add_child(glow)
		glow.draw.connect(beam)
	func _process(dt):
		if not is_visible_in_tree(): return
		clock+=dt
		if window!=null: window.size=Vector2(SHEET.size.x,SHEET.size.y*clampf(progress,0.,1.))
		if glow!=null: glow.queue_redraw()
		queue_redraw()
	func beam():
		if progress<0. or progress>=1.: return
		# Aller-retour court autour de la ligne atteinte.
		var y:=SHEET.position.y+SHEET.size.y*clampf(progress+.05*sin(clock*3.1),0.,1.)
		for i in 9:
			var w:=1.-i/9.
			glow.draw_rect(Rect2(SHEET.position.x-5.,y-i*2.2,SHEET.size.x+10.,2.2),Color(.80,.95,.84,.26*w*w))
		glow.draw_line(Vector2(SHEET.position.x-6.,y),Vector2(SHEET.end.x+6.,y),Color("f3fbf4"),1.6,true)
		var head:=Vector2(SHEET.position.x+SHEET.size.x*(.5+.5*sin(clock*5.3)),y)
		glow.draw_circle(head,5.,Color(.86,1.,.90,.35),true,-1.,true)
		glow.draw_circle(head,2.2,Color.WHITE,true,-1.,true)
	func _draw():
		var back:=StyleBoxFlat.new()
		back.bg_color=Color(0,0,0,.24)
		back.set_corner_radius_all(20)
		draw_style_box(back,Rect2(Vector2.ZERO,size))
		if progress<0.:
			draw_arc(size*.5,17.,0.,TAU,40,Color(1,1,1,.16),1.4,true)
			return
		draw_rect(SHEET,Color(1,1,1,.035))
		for mote in motes:
			var y:float=fposmod(mote[1]-clock*mote[2],1.)
			draw_circle(Vector2(6.+mote[0]*(size.x-12.),y*size.y),1.1,Color(.92,1.,.94,.40*sin(y*PI)),true,-1.,true)

func build(owner_game):
	game=owner_game
	var count:int=game.state.study_bays()
	var gap:=12.
	var width:=(size.x-gap*(count-1))/count
	for i in count:
		var card:=panel(self,i*(width+gap),0,width,HEIGHT,TILE,CLEAR,28)
		var bay:={"card":card,"key":"-","done":false}
		bay.vitrine=Case.new()
		var case_w:=258. if count<3 else 150.
		put(card,bay.vitrine,12,12,case_w,162 if count<3 else 112)
		var left:=case_w+(32. if count<3 else 26.)
		var room:=width-left-14.
		bay.name=paragraph(card,"",left,13,room-34.,56 if count<3 else 72,16 if count<3 else 14,WHITE)
		bay.name.add_theme_font_override("font",heavy)
		bay.note=paragraph(card,"",left,70 if count<3 else 86,room,46,15 if count<3 else 13,MUTED)
		bay.gauge=gauge(card,left if count<3 else 14.,128. if count<3 else 156.,room if count<3 else width-28.,4.)
		bay.leave=icon_action(card,"close",width-42.,12,30,func(): game.withdraw_study(bay.key),"Retirer la feuille   ·   son coût est rendu")
		bay.leave.get_child(0).scale=Vector2.ONE*.62
		bay.leave.get_child(0).position=Vector2(6.4,6.4)
		bay.visit=action(card,"Y aller",left if count<3 else 14.,126. if count<3 else 136.,minf(150.,room) if count<3 else width-28.,38,func(): game.visit_study(bay.key),false,15)
		bays.append(bay)
	step(0.)

func phase(progress:float)->String:
	for item in PHASES:
		if progress<item[0]: return item[1]
	return ""

func _process(dt):
	step(dt)

func step(_dt:float):
	var places:Array=game.study_places
	for i in bays.size():
		var bay:Dictionary=bays[i]
		var place:Dictionary=places[i] if i<places.size() else {}
		var key:String=place.get("key","")
		var done:bool=place.get("done",false)
		if bay.key!=key or bay.done!=done:
			if bay.key!=key: bay.vitrine.show_sheet(key)
			bay.key=key
			bay.done=done
			bay.name.text=game.study_title(key) if key!="" else "Chambre libre"
			var letters:=16 if bays.size()<3 else 14
			while letters>11 and heavy.get_multiline_string_size(bay.name.text,HORIZONTAL_ALIGNMENT_LEFT,bay.name.size.x,letters).y>(48. if bays.size()<3 else 66.): letters-=1
			bay.name.add_theme_font_size_override("font_size",letters)
			bay.name.add_theme_color_override("font_color",WHITE if key!="" else MUTED)
			bay.leave.visible=key!="" and not done
			bay.gauge.visible=key!="" and not done
			bay.visit.visible=done and game.study_place(key)>=0
			bay.note.add_theme_color_override("font_color",SAGE if done else MUTED)
			if key=="":
				bay.vitrine.progress=-1.
				bay.note.text=""
			elif done:
				bay.vitrine.progress=1.
				bay.note.text=game.study_result(key)
		if key=="" or done: continue
		for item in game.state.studies:
			if item.key!=key: continue
			var progress:=1.-float(item.remaining)/maxf(.001,float(item.total))
			bay.vitrine.progress=minf(progress,.999)
			bay.gauge.set_value(progress,SAGE)
			bay.note.text="%s\nEncore %s" % [phase(progress),game.dock.delay(float(item.remaining)/game.state.speed())]
