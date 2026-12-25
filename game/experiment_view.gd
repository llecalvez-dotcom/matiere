extends Control
## Paillasse des expériences : dessine l'énoncé, son schéma et la réponse en cours.
## Les règles sont dans experiments.gd ; ici, uniquement l'affichage et les gestes.

signal changed

const Lab=preload("experiments.gd")
const UI=preload("interface.gd")
const W:=940.
const H:=490.
const DEEP:=552. # Paillasse à deux questions.
const SAGE:=UI.SAGE
const GOLD:=UI.GOLD
const SAND:=UI.SAND
const WHITE:=UI.WHITE
const MUTED:=UI.MUTED
const TINTS:=[Color("a58d76"),Color("b9c4c9"),Color("9fd8ee"),Color("f0c35e"),Color("cdb7ff")]

var item:Dictionary
var answer:Array
var pick:int:           # Première réponse d’un choix, -1 si elle manque.
	get: return int(answer[0]) if item.kind=="choix" and answer.size()>0 else -1
var font:Font
var bold:Font
var portraits:Node
var clock:=0.
var spots:=[]          # Zones sensibles : [rectangle, action, indice].
var hover:=-1
var held:=-1           # Bloc, ligne ou curseur tenu par la souris.
var pointer:=Vector2.ZERO
var pressed_at:=Vector2.ZERO
var picked:=-1         # Ligne de gauche en attente de sa voisine.
var deck:Array=[]      # Ordre d'affichage des cartes à classer.
var swell:=1.
var tilt:=0.

func configure(definition:Dictionary,draft:Array,interface:Control):
	item=definition
	answer=draft
	font=interface.regular
	bold=interface.heavy
	portraits=interface.portraits
	deck=range(item.get("items",[]).size())
	custom_minimum_size=Vector2(W,DEEP if item.kind=="choix" else H)
	arrange()

func _ready():
	mouse_filter=MOUSE_FILTER_STOP
	mouse_exited.connect(func(): hover=-1)

func _process(dt):
	clock+=dt
	queue_redraw()

## --- Outils de dessin ---

func text(rect:Rect2,content:String,size_px:=17,color:=WHITE,strong:=false,align:=HORIZONTAL_ALIGNMENT_CENTER):
	var face:=bold if strong else font
	var block:=face.get_multiline_string_size(content,align,rect.size.x,size_px)
	var top:=rect.position.y+maxf(0.,(rect.size.y-block.y)*.5)+face.get_ascent(size_px)
	draw_multiline_string(face,Vector2(rect.position.x,top),content,align,rect.size.x,size_px,-1,color)

func slab(rect:Rect2,color:Color,border:=Color(1,1,1,.07),radius:=14,width:=1):
	var style:=StyleBoxFlat.new()
	style.bg_color=color
	style.border_color=border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.corner_detail=10
	draw_style_box(style,rect)

func disc(at:Vector2,radius:float,color:Color):
	draw_circle(at,radius,color,true,-1.,true)

func ring(at:Vector2,radius:float,color:Color,width:=1.6,from:=0.,to:=TAU):
	draw_arc(at,radius,from,to,72,color,width,true)

func line(a:Vector2,b:Vector2,color:Color,width:=2.):
	draw_line(a,b,color,width,true)

func arrow(a:Vector2,b:Vector2,color:Color,width:=2.4):
	var way:=(b-a).normalized()
	line(a,b-way*6.,color,width)
	var side:=way.orthogonal()*6.
	draw_colored_polygon(PackedVector2Array([b,b-way*12.+side,b-way*12.-side]),color)

func dashed(a:Vector2,b:Vector2,color:Color,width:=1.6):
	draw_dashed_line(a,b,color,width,7.,true,true)

func sphere(at:Vector2,radius:float,color:Color):
	disc(at,radius,color.darkened(.45))
	var steps:=7 if radius<34. else 22
	for i in steps:
		var k:=1.-i/float(steps)
		disc(at-Vector2(radius,radius)*.30*(1.-k),radius*k*.97,color.darkened(.45*k*k))
	disc(at-Vector2(radius,radius)*.38,radius*.16,Color(1,1,1,.35))

func glow(at:Vector2,radius:float,color:Color,strength:=.10):
	# Un grand astre garde un halo étroit, pour rester dans son cadre.
	var reach:=.22*minf(1.,40./radius)
	for i in 6: disc(at,radius*(1.+i*reach),Color(color,strength*(1.-i/6.)))

func family(at:Vector2,radius:float,kind:int):
	if not is_instance_valid(portraits): return
	disc(at,radius+2.5,SAND)
	disc(at,radius,Color("111715"))
	var picture:Texture2D=portraits.image(kind)
	var points:=PackedVector2Array()
	var uvs:=PackedVector2Array()
	for i in 48:
		var spot:=Vector2.from_angle(TAU*i/48.)
		points.append(at+spot*radius)
		uvs.append(Vector2(.5,.5)+spot*.5)
	draw_colored_polygon(points,Color.WHITE,uvs,picture)

func hue(share:float)->Color:
	return Color.from_hsv(clampf(.76*(1.-share),0.,.76),.82,1.)

## --- Zones sensibles ---

func arrange():
	spots.clear()
	match item.kind:
		"choix":
			var count:int=item.options.size()
			var width:=(W-14.*(count-1))/count
			for i in count: spots.append([Rect2(i*(width+14.),406.,width,56.),"choix",i])
			count=item.proofs.size()
			width=(W-14.*(count-1))/count
			for i in count: spots.append([Rect2(i*(width+14.),500.,width,50.),"preuve",i])
		"ordre":
			var count:int=item.items.size()
			var width:=(W-34.*(count-1))/count
			for i in count: spots.append([Rect2(i*(width+34.),44.,width,150.),"retirer",i])
			width=(W-18.*(count-1))/count
			for i in count: spots.append([Rect2(i*(width+18.),300.,width,150.),"placer",deck[i]])
		"lier":
			var rows:int=item.left.size()
			var tall:=(H-20.)/rows
			for i in rows: spots.append([Rect2(0,i*tall+6.,330.,tall-14.),"gauche",i])
			for i in item.right.size(): spots.append([Rect2(W-370.,i*tall+6.,370.,tall-14.),"droite",i])
		"lot":
			var top:=lot_top()
			var count:int=item.items.size()
			var columns:int=count if count<=5 and item.has("figure") else mini(3,count)
			if count==5 and not item.has("figure"): columns=5
			if count==4: columns=4
			var rows:=ceili(count/float(columns))
			var width:=(W-14.*(columns-1))/columns
			var tall:=(H-top-(74. if item.rule!="liste" else 6.)-12.*(rows-1))/rows
			tall=minf(tall,230.)
			# Une seule rangée se place au milieu de la paillasse.
			if rows==1 and not item.has("figure"): top+=(H-74.-top-tall)*.5
			for i in count: spots.append([Rect2((i%columns)*(width+14.),top+floorf(i/float(columns))*(tall+12.),width,tall),"lot",i])
		"bacs":
			for i in item.items.size(): spots.append([block_rect(i),"bloc",i])
			for bin in item.bins.size(): spots.append([bin_rect(bin),"bac",bin])
		"reglage":
			for i in item.dials.size():
				var y:=dial_y(i)
				spots.append([Rect2(300.,y,430.,48.),"curseur",i])
				spots.append([Rect2(246.,y+4.,42.,40.),"moins",i])
				spots.append([Rect2(742.,y+4.,42.,40.),"plus",i])
		"reseau":
			for i in item.edges.size():
				var at:=badge(i)
				spots.append([Rect2(at-Vector2(34,26),Vector2(68,52)),"lien",i])

func lot_top()->float:
	if not item.has("figure"): return 20.
	return 262. if item.figure=="filtres" else 246.

func dial_y(i:int)->float:
	return H-54.*(item.dials.size()-i)

func figure_rect()->Rect2:
	match item.kind:
		"choix": return Rect2(0,0,W,H-96.)
		"lot": return Rect2(0,0,W,lot_top()-16.)
		"reglage": return Rect2(0,0,W,dial_y(0)-14.)
	return Rect2(0,0,W,H)

func node_at(i:int)->Vector2:
	var place:Array=item.at[i]
	return Vector2(20.+place[0]*600.,24.+place[1]*430.)

# Étiquette d'un lien, écartée du milieu quand deux liens se croisent.
func badge(i:int)->Vector2:
	var edge:Array=item.edges[i]
	return node_at(edge[0]).lerp(node_at(edge[1]),item.marks[i] if item.has("marks") else .5)

func spot_at(point:Vector2)->int:
	for i in spots.size():
		if spots[i][0].has_point(point): return i
	if item.kind=="reseau":
		for i in item.edges.size():
			var a:=node_at(item.edges[i][0])
			var b:=node_at(item.edges[i][1])
			if Geometry2D.get_closest_point_to_segment(point,a,b).distance_to(point)<13.: return i
	return -1

func spot_center(action:String,index:int)->Vector2:
	for spot in spots:
		if spot[1]==action and spot[2]==index: return spot[0].get_center()
	return Vector2(-1,-1)

## --- Gestes ---

func _gui_input(event):
	if event is InputEventMouseMotion:
		pointer=event.position
		hover=spot_at(pointer)
		mouse_default_cursor_shape=CURSOR_POINTING_HAND if hover>=0 else CURSOR_ARROW
		if held>=0 and item.kind=="reglage": slide(held,pointer.x)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		pointer=event.position
		if event.pressed: grab(spot_at(pointer))
		else: drop()
	else: return
	accept_event()
	queue_redraw()

func touch():
	arrange()
	changed.emit()
	queue_redraw()

func grab(spot:int):
	pressed_at=pointer
	if spot<0:
		picked=-1
		return
	var action:String=spots[spot][1]
	var index:int=spots[spot][2]
	match action:
		"choix":
			answer[0]=index
			touch()
		"preuve":
			answer[1]=index
			touch()
		"placer":
			if not answer.has(index) and answer.size()<item.items.size():
				answer.append(index)
				touch()
		"retirer":
			if index<answer.size():
				answer.remove_at(index)
				touch()
		"gauche":
			picked=index
			held=index
		"droite":
			if picked>=0: link(picked,index)
		"lot":
			answer[index]=(int(answer[index])+1)%(int(item.get("limit",1))+1)
			touch()
		"bloc": held=index
		"curseur":
			held=index
			slide(index,pointer.x)
		"moins": nudge(index,-1)
		"plus": nudge(index,1)
		"lien":
			var top:int=item.edges[index][2] if item.mode=="flux" else 1
			answer[index]=(int(answer[index])+1)%(top+1)
			touch()

func drop():
	if held<0: return
	var index:=held
	held=-1
	if item.kind=="lier":
		var spot:=spot_at(pointer)
		if spot>=0 and spots[spot][1]=="droite": link(index,spots[spot][2])
	elif item.kind=="bacs":
		if pointer.distance_to(pressed_at)<8.:
			# Un simple clic fait passer le bloc au bac suivant.
			answer[index]=int(answer[index])+1 if int(answer[index])<item.bins.size()-1 else -1
		else:
			answer[index]=-1
			for bin in item.bins.size():
				if bin_rect(bin).grow(16.).has_point(pointer): answer[index]=bin
		touch()

func link(left:int,right:int):
	# Un élément de droite ne sert qu'une fois.
	for i in answer.size():
		if answer[i]==right: answer[i]=-1
	answer[left]=right
	picked=-1
	touch()

func dial_index(i:int)->int:
	var values:=Lab.dial_values(item.dials[i])
	for j in values.size():
		if absf(float(values[j])-float(answer[i]))<.0006: return j
	return 0

func slide(i:int,x:float):
	var values:=Lab.dial_values(item.dials[i])
	var next=values[clampi(roundi((x-316.)/398.*(values.size()-1)),0,values.size()-1)]
	if absf(float(next)-float(answer[i]))<.0006: return
	answer[i]=next
	touch()

func nudge(i:int,step:int):
	var values:=Lab.dial_values(item.dials[i])
	answer[i]=values[clampi(dial_index(i)+step,0,values.size()-1)]
	touch()

func clear_answer():
	answer.assign(Lab.blank(item))
	picked=-1
	touch()

## --- Dessin principal ---

func _draw():
	if item.is_empty(): return
	if item.has("figure"):
		var frame:=figure_rect()
		slab(frame,Color("101614"),Color(1,1,1,.05),16)
		call("figure_"+String(item.figure).replace("-","_"),frame)
	match item.kind:
		"choix": draw_choices()
		"ordre": draw_order()
		"lier": draw_links()
		"lot": draw_lot()
		"bacs": draw_bins()
		"reglage": draw_dials()
		"reseau": draw_network()

func lit(action:String,index:int)->bool:
	return hover>=0 and hover<spots.size() and spots[hover][1]==action and spots[hover][2]==index

func card(rect:Rect2,chosen:bool,hot:bool):
	slab(rect,UI.CHOSEN if chosen else (UI.TILE_UP if hot else UI.TILE),SAGE if chosen else Color(1,1,1,.16 if hot else .07),14,2 if chosen else 1)

func draw_choices():
	text(Rect2(0,468.,W,26.),item.ask,17,MUTED,true)
	for spot in spots:
		var i:int=spot[2]
		var second:bool=spot[1]=="preuve"
		card(spot[0],int(answer[1])==i if second else pick==i,lit(spot[1],i))
		text(spot[0].grow(-6.),item.proofs[i] if second else item.options[i],16 if second else 18,WHITE,true)
	if item.has("portraits"):
		slab(Rect2(0,0,W,H-96.),Color("101614"),Color(1,1,1,.05),16)
		for spot in spots:
			if spot[1]!="choix": continue
			var i:int=spot[2]
			var at:=Vector2(spot[0].get_center().x,(H-96.)*.5)
			family(at,86.,item.portraits[i])
			if pick==i: ring(at,96.,SAGE,3.)

func order_card(rect:Rect2,index:int,color:Color):
	if not item.has("big"):
		text(rect,item.items[index],17,color,true)
		return
	var half:=Vector2(rect.size.x,rect.size.y*.46)
	text(Rect2(rect.position,half),item.big[index],30,Color(SAGE,color.a),true)
	text(Rect2(rect.position+Vector2(0,half.y),half),item.items[index],15,color,true)

func draw_order():
	text(Rect2(0,6,W,28),"%s   →   %s" % [item.get("first","Du premier"),item.get("last","au dernier")],15,MUTED)
	var count:int=item.items.size()
	for spot in spots:
		var i:int=spot[2]
		var rect:Rect2=spot[0]
		if spot[1]=="retirer":
			if i<answer.size():
				card(rect,true,lit("retirer",i))
				order_card(Rect2(rect.position+Vector2(12,40),rect.size-Vector2(24,46)),answer[i],WHITE)
			else: slab(rect,Color("111715"),Color(SAND,.35 if i==answer.size() else .15),14)
			disc(rect.position+Vector2(rect.size.x*.5,24),15.,Color(SAND,.9 if i<=answer.size() else .3))
			text(Rect2(rect.position+Vector2(0,9),Vector2(rect.size.x,30)),str(i+1),16,UI.INK,true)
			if i<count-1: arrow(Vector2(rect.end.x+5.,rect.get_center().y),Vector2(rect.end.x+29.,rect.get_center().y),Color(SAND,.7))
		else:
			var used:=answer.has(i)
			card(rect,false,lit("placer",i) and not used)
			order_card(rect.grow(-12.),i,Color(WHITE,.22) if used else WHITE)
	text(Rect2(0,238,W,30),"Clique sur les cartes dans l’ordre. Clique sur une case pour la vider.",15,MUTED)

# Un coude doux plutôt qu'un angle vif.
func softplus(x:float)->float:
	return 9.*log(1.+exp(clampf(x/9.,-30.,30.)))

func wire(a:Vector2,b:Vector2,color:Color,width:float):
	var points:=PackedVector2Array()
	for i in 33:
		var t:=i/32.
		points.append(a.bezier_interpolate(a+Vector2(90,0),b-Vector2(90,0),b,t))
	draw_polyline(points,color,width,true)

func draw_links():
	for spot in spots:
		var i:int=spot[2]
		var rect:Rect2=spot[0]
		var left:bool=spot[1]=="gauche"
		var linked:bool=answer[i]>=0 if left else answer.has(i)
		card(rect,linked or (left and picked==i),lit(spot[1],i))
		var art:Array=item.get("left_art" if left else "right_art",[])
		var hidden:bool=left and item.get("hide_left",false)
		var inside:=rect.grow(-14.)
		if not art.is_empty():
			var picture:=Rect2(inside.position,Vector2(inside.size.x if hidden else minf(inside.size.y,96.),inside.size.y))
			drawing(art[i],picture)
			if not hidden:
				inside.position.x+=picture.size.x+12.
				inside.size.x-=picture.size.x+12.
		if not hidden: text(inside,item.left[i] if left else item.right[i],19,WHITE,true)
		var port:=Vector2(rect.end.x if left else rect.position.x,rect.get_center().y)
		disc(port,8.,SAGE if linked else Color(SAND,.8))
		disc(port,3.5,Color("101614"))
	for i in answer.size():
		if answer[i]<0: continue
		var from:=spot_rect("gauche",i)
		var to:=spot_rect("droite",answer[i])
		wire(Vector2(from.end.x,from.get_center().y),Vector2(to.position.x,to.get_center().y),SAGE,3.4)
	if picked>=0:
		var from:=spot_rect("gauche",picked)
		wire(Vector2(from.end.x,from.get_center().y),pointer,Color(SAGE,.55),2.6)

func spot_rect(action:String,index:int)->Rect2:
	for spot in spots:
		if spot[1]==action and spot[2]==index: return spot[0]
	return Rect2()

func meter(rect:Rect2,title:String,value:float,limit:float,mark:float,fine:bool,shown:String):
	text(Rect2(rect.position,Vector2(rect.size.x,22)),title,15,MUTED,false,HORIZONTAL_ALIGNMENT_LEFT)
	text(Rect2(rect.position,Vector2(rect.size.x,22)),shown,16,SAGE if fine else GOLD,true,HORIZONTAL_ALIGNMENT_RIGHT)
	var bar:=Rect2(rect.position+Vector2(0,29),Vector2(rect.size.x,12))
	slab(bar,Color("101513"),Color(1,1,1,.05),6)
	var share:=clampf(value/limit,0.,1.)
	if share>0.: slab(Rect2(bar.position,Vector2(maxf(12.,bar.size.x*share),12.)),SAGE if fine else GOLD,Color(0,0,0,0),6,0)
	if mark>0.: draw_rect(Rect2(bar.position.x+bar.size.x*minf(1.,mark/limit)-1.5,bar.position.y-5.,3.,22.),SAND)

func draw_lot():
	for spot in spots:
		var i:int=spot[2]
		var rect:Rect2=spot[0]
		var count:int=answer[i]
		card(rect,count>0,lit("lot",i))
		if rect.size.y<90.:
			text(Rect2(rect.position+Vector2(18,0),Vector2(rect.size.x*.5,rect.size.y)),item.items[i],17,WHITE,true,HORIZONTAL_ALIGNMENT_LEFT)
			text(Rect2(rect.position+Vector2(rect.size.x*.5,0),Vector2(rect.size.x*.5-18.,rect.size.y)),"%s %d" % [item.units[0],item.cost[i]],18,GOLD,true,HORIZONTAL_ALIGNMENT_RIGHT)
			continue
		text(Rect2(rect.position+Vector2(6,rect.size.y*.10),Vector2(rect.size.x-12.,rect.size.y*.34)),item.items[i],17,WHITE,true)
		if item.has("facts"): text(Rect2(rect.position+Vector2(6,rect.size.y*.50),Vector2(rect.size.x-12.,rect.size.y*.36)),item.facts[i],15,MUTED)
		else:
			var parts:=[]
			if item.has("cost"): parts.append(["%d" % item.cost[i],item.units[0],GOLD])
			if item.has("gain"): parts.append(["%d" % item.gain[i],item.units[1],SAGE])
			var width:=rect.size.x/parts.size()
			for j in parts.size():
				var x:=rect.position.x+j*width
				text(Rect2(x,rect.position.y+rect.size.y*.44,width,rect.size.y*.26),parts[j][0],27 if rect.size.y>110. else 22,parts[j][2],true)
				text(Rect2(x,rect.position.y+rect.size.y*.72,width,rect.size.y*.20),parts[j][1],14,MUTED)
		if int(item.get("limit",1))>1:
			disc(rect.position+Vector2(rect.size.x-24,24),15.,SAGE if count>0 else Color("36423d"))
			text(Rect2(rect.position+Vector2(rect.size.x-40,8),Vector2(32,32)),"×%d" % count,14,UI.INK if count>0 else MUTED,true)
	var y:=H-52.
	match item.rule:
		"budget":
			var spent:=Lab.total(item.cost,answer)
			meter(Rect2(0,y,W*.5-20.,44.),String(item.units[0]).capitalize(),spent,item.budget*1.25,item.budget,spent<=item.budget,"%d / %d" % [spent,item.budget])
			meter(Rect2(W*.5+20.,y,W*.5-20.,44.),String(item.units[1]).capitalize(),Lab.total(item.gain,answer),Lab.best(item)*1.25,0.,true,str(Lab.total(item.gain,answer)))
		"besoin":
			var given:=Lab.total(item.gain,answer)
			meter(Rect2(0,y,W*.5-20.,44.),"Énergie fournie",given,26.,item.need,given>=item.need,"%d / %d" % [given,item.need])
			meter(Rect2(W*.5+20.,y,W*.5-20.,44.),"Combustible brûlé",Lab.total(item.cost,answer),20.,0.,true,str(Lab.total(item.cost,answer)))
		"exact":
			var drawn:=Lab.total(item.gain,answer)
			meter(Rect2(0,y,W*.5-20.,44.),"Volume prélevé",drawn,22.,item.need,drawn==item.need,"%d / %d" % [drawn,item.need])
			meter(Rect2(W*.5+20.,y,W*.5-20.,44.),"Réservoirs vidés",answer.count(1),5.,0.,true,str(answer.count(1)))
		"couverture": meter(Rect2(0,y,W,44.),"Coût total",Lab.total(item.cost,answer),21.,0.,true,str(Lab.total(item.cost,answer)))

func bin_rect(bin:int)->Rect2:
	var count:int=item.bins.size()
	var width:=minf(250.,(W-40.*(count-1))/count)
	var left:=(W-count*width-(count-1)*40.)*.5
	return Rect2(left+bin*(width+40.),34.,width,286.)

func unit_height()->float:
	var tallest:=0
	for size in item.get("need",item.get("cap",[1])): tallest=maxi(tallest,size)
	return 246./maxf(tallest,1.)

func block_rect(i:int)->Rect2:
	var unit:=minf(unit_height(),34.)
	var bin:int=answer[i]
	if bin<0:
		var count:int=item.items.size()
		var width:=minf(150.,(W-12.*(count-1))/count)
		var left:=(W-count*width-(count-1)*12.)*.5
		return Rect2(left+i*(width+12.),388.,width,78.)
	var rect:=bin_rect(bin)
	var below:=0.
	for j in i:
		if answer[j]==bin: below+=item.size[j]
	var scale_y:=unit_height()
	return Rect2(rect.position.x+9.,rect.end.y-8.-(below+item.size[i])*scale_y,rect.size.x-18.,item.size[i]*scale_y-3.)

func draw_bins():
	for bin in item.bins.size():
		var rect:=bin_rect(bin)
		var held_load:=Lab.load_of(item,answer,bin)
		var goal:int=item.need[bin] if item.has("need") else item.cap[bin]
		var fine:=held_load==goal if item.has("need") else held_load<=goal
		slab(rect,Color("111715"),Color(SAGE if fine and held_load>0 else SAND,.7),16,2)
		var top:=rect.end.y-8.-goal*unit_height()
		dashed(Vector2(rect.position.x+8.,top),Vector2(rect.end.x-8.,top),Color(SAND,.8))
		text(Rect2(rect.position-Vector2(0,34),Vector2(rect.size.x,28)),item.bins[bin],17,WHITE,true)
		text(Rect2(rect.position+Vector2(0,rect.size.y+4.),Vector2(rect.size.x,26)),"%d / %d" % [held_load,goal],17,SAGE if fine and held_load>0 else (GOLD if held_load>goal else MUTED),true)
	text(Rect2(0,356,W,24),"Glisse un bloc dans un bac, ou clique dessus pour le changer de place.",15,MUTED)
	for pass_index in 2:
		for i in item.items.size():
			if (i==held)!=(pass_index==1): continue
			var rect:=block_rect(i)
			if i==held and pointer.distance_to(pressed_at)>=8.: rect.position+=pointer-pressed_at
			var tint:Color=TINTS[item.tint[i]]
			slab(rect,tint.darkened(.28 if not lit("bloc",i) else .12),tint.lightened(.2),9,1)
			var words:="%s  ·  %d" % [item.items[i],item.size[i]]
			if item.has("value"): words+="\nutilité %d" % item.value[i]
			text(rect.grow(-3.),words,16 if rect.size.y>34. else 14,Color("121816"),true)

func dial_text(i:int)->String:
	var dial:Dictionary=item.dials[i]
	if dial.has("names"): return dial.names[int(answer[i])]
	var value:=float(answer[i])
	var places:int=dial.get("decimals",1 if absf(value-roundf(value))>.001 else 0)
	return String.num(value,places).pad_decimals(places).replace(".",",").replace("-","−")+String(dial.get("unit",""))

func draw_dials():
	for i in item.dials.size():
		var y:=dial_y(i)
		text(Rect2(4,y,234,48),item.dials[i].name,17,WHITE,true,HORIZONTAL_ALIGNMENT_LEFT)
		var values:=Lab.dial_values(item.dials[i])
		var share:=dial_index(i)/maxf(1.,values.size()-1)
		var track:=Rect2(316,y+20,398,8)
		slab(track,Color("101513"),Color(1,1,1,.08),4)
		if share>0.: slab(Rect2(track.position,Vector2(track.size.x*share,8)),Color(SAGE,.85),Color(0,0,0,0),4,0)
		if values.size()<=14:
			for j in values.size(): draw_rect(Rect2(track.position.x+track.size.x*j/(values.size()-1.)-1.,y+34.,2.,6.),Color(SAND,.7))
		var knob:=Vector2(track.position.x+track.size.x*share,y+24.)
		disc(knob,14. if lit("curseur",i) or held==i else 12.,WHITE)
		disc(knob,5.,SAGE)
		for part in [["moins",246.,"−"],["plus",742.,"+"]]:
			var rect:=Rect2(part[1],y+4.,42.,40.)
			slab(rect,UI.TILE_UP if lit(part[0],i) else UI.TILE,Color(1,1,1,.12),10)
			text(rect,part[2],22,WHITE,true)
		text(Rect2(794,y,142,48),dial_text(i),20,SAGE,true,HORIZONTAL_ALIGNMENT_RIGHT)

func draw_network():
	slab(Rect2(0,0,640,H-6.),Color("101614"),Color(1,1,1,.05),16)
	var flux:bool=item.mode=="flux"
	for i in item.edges.size():
		var edge:Array=item.edges[i]
		var a:=node_at(edge[0])
		var b:=node_at(edge[1])
		var on:bool=answer[i]>0
		var hot:bool=hover==i
		var width:float=2.+(9.*answer[i]/5. if flux else (5. if on else 0.))
		line(a,b,SAGE if on else Color(SAND,.75 if hot else .35),width)
		if flux:
			var way:=(b-a).normalized()
			var tip:=a.lerp(b,.76)
			draw_colored_polygon(PackedVector2Array([tip+way*11.,tip-way*6.+way.orthogonal()*8.,tip-way*6.-way.orthogonal()*8.]),SAGE if on else Color(SAND,.7))
			if on:
				for j in 5: disc(a.lerp(b,fposmod(clock*.24+j/5.,1.)),3.6,Color("eef6ef"))
	for i in item.edges.size():
		var at:=badge(i)
		var on:bool=answer[i]>0
		# Fond opaque : le trait épais du lien choisi passe dessous et brouillerait le nombre.
		slab(Rect2(at-Vector2(25,16),Vector2(50,32)),Color("3a4a41") if on else Color("1e2724"),SAGE if on else Color(SAND,.8 if hover==i else .5),10)
		text(Rect2(at-Vector2(25,16),Vector2(50,32)),"%d/%d" % [answer[i],item.edges[i][2]] if flux else str(item.edges[i][2]),17,WHITE,true)
	for i in item.nodes.size():
		var at:=node_at(i)
		var terminal:bool=item.mode!="arbre" and (i==item.from or i==item.to)
		disc(at,27.,SAND if terminal else WHITE)
		disc(at,23.,Color("1e2724"))
		text(Rect2(at-Vector2(25,25),Vector2(50,50)),item.nodes[i],21,WHITE,true)
	var side:=Rect2(664,0,W-664.,H-6.)
	slab(side,UI.TILE,Color(1,1,1,.07),16)
	var rows:=[]
	if flux:
		var arrived:=0
		for i in item.edges.size():
			if item.edges[i][1]==item.to: arrived+=answer[i]
		text(Rect2(side.position+Vector2(0,30),Vector2(side.size.x,24)),"Arrivée en %s" % item.nodes[item.to],16,MUTED)
		text(Rect2(side.position+Vector2(0,56),Vector2(side.size.x,60)),"%d" % arrived if item.code!="E15" else "%d / %d" % [arrived,item.target],44,SAGE,true)
		for node in item.nodes.size():
			if node==item.from or node==item.to: continue
			var enter:=0
			var leave:=0
			for i in item.edges.size():
				if item.edges[i][1]==node: enter+=answer[i]
				if item.edges[i][0]==node: leave+=answer[i]
			rows.append(["Nœud %s" % item.nodes[node],"entre %d · sort %d" % [enter,leave],enter==leave])
	else:
		text(Rect2(side.position+Vector2(0,30),Vector2(side.size.x,24)),"Coût du réseau" if item.mode=="arbre" else "Coût du chemin",16,MUTED)
		text(Rect2(side.position+Vector2(0,56),Vector2(side.size.x,60)),str(Lab.network_cost(item,answer)),44,SAGE,true)
		var linked:=Lab.reached(item,answer,0 if item.mode=="arbre" else item.from)
		if item.mode=="arbre":
			rows.append(["Liens posés","%d / 5" % answer.count(1),answer.count(1)==5])
			rows.append(["Nœuds reliés","%d / 6" % linked.size(),linked.size()==6])
		else: rows.append(["Arrivée en %s" % item.nodes[item.to],"atteinte" if linked.has(item.to) else "pas encore",linked.has(item.to)])
	for i in rows.size():
		var y:=side.position.y+150.+i*74.
		text(Rect2(side.position.x,y,side.size.x,24),rows[i][0],16,MUTED)
		text(Rect2(side.position.x,y+26.,side.size.x,28),rows[i][1],19,SAGE if rows[i][2] else GOLD,true)
	text(Rect2(side.position+Vector2(16,side.size.y-94.),Vector2(side.size.x-32.,80)),"Clique sur un lien pour changer son débit." if flux else "Clique sur un lien pour l’ajouter ou le retirer.",15,MUTED)

## --- Petits dessins des colonnes à relier ---

func drawing(key:String,rect:Rect2):
	var at:=rect.get_center()
	var radius:=minf(rect.size.x,rect.size.y)*.46
	if key.begins_with("famille-"): family(at,radius-3.,int(key.get_slice("-",1)))
	elif key.begins_with("corps-"):
		var color:Color={"bleu":Color("8fb8ff"),"rouge":Color("ff8a5c"),"jaune":Color("fff0c9")}[key.get_slice("-",1)]
		glow(at,radius*.62,color,.13)
		sphere(at,radius*.62,color)
	elif key=="spirale":
		for arm in 2:
			for i in 70:
				var t:=i/69.
				var angle:=arm*PI+t*7.2+clock*.12
				var spread:=sin(i*12.9898+arm)*4.*t
				disc(at+Vector2(cos(angle)*1.55,sin(angle)*.82)*(radius*(.12+.88*t)+spread),2.7*(1.-.55*t)+.5,Color("bcd6ff").lerp(Color("ffe2b0"),1.-t))
		glow(at,radius*.20,Color("ffe2b0"),.30)
	elif key=="elliptique":
		for i in 14:
			var k:=1.-i/14.
			draw_set_transform(at,.35,Vector2(1.5,.86))
			disc(Vector2.ZERO,radius*k,Color(1.,.87,.68,.075))
		draw_set_transform(Vector2.ZERO)
	elif key=="irreguliere":
		for i in 90:
			var angle:=fmod(i*2.39996,TAU)
			var far:=sqrt(i/90.)*radius*(1.+.55*sin(angle*2.+1.)+.3*cos(angle*5.))
			disc(at+Vector2(cos(angle)*1.2,sin(angle)*.75)*far,1.2+1.8*absf(sin(i*4.7)),Color("bcd6ff") if i%5 else Color("ff9ab0"))
	elif key.begins_with("lentille-"):
		var force:=int(key.get_slice("-",1))
		var middle:=at+Vector2(0,rect.size.y*.22)
		if force>0: glow(middle,9.+force*5.,Color("7a6bd0"),.16)
		ring(middle,10.+force*5.,Color("8f86c9") if force>0 else Color(1,1,1,.12),1.6)
		var path:=PackedVector2Array()
		for i in 41:
			var x:=(i/40.-.5)*rect.size.x*.92
			var bend:=softplus(x)*force*.19
			path.append(at+Vector2(x,-rect.size.y*.24+bend))
		draw_polyline(path,Color("ffe9a8"),3.,true)
		var shift:=fposmod(clock*.35,1.)
		disc(path[int(shift*40.)],5.,Color("fff7d8"))

## --- Schémas animés ---

func figure_densite(frame:Rect2):
	var count:int=item.mass.size()
	for i in count:
		var column:=Rect2(frame.position.x+i*frame.size.x/count,frame.position.y,frame.size.x/count,frame.size.y)
		var side:=pow(float(item.volume[i]),1./3.)*(frame.size.y*.30 if item.kind=="lot" else frame.size.y*.31)
		var at:=column.get_center()-Vector2(0,14)
		if item.kind=="choix": sphere(at,side*.62,[Color("c98d6a"),Color("8aa5b5"),Color("d8bd8a")][i])
		else: slab(Rect2(at-Vector2.ONE*side*.5,Vector2.ONE*side),Color(["8d7a68","6f7f86","a08a6a"][i]),Color(1,1,1,.25),6)
		# Un grain par unité de masse : la densité se voit.
		for j in int(item.mass[i]):
			var spot:=Vector2(fmod(j*.6180339+.21,1.)-.5,fmod(j*.7548776+.33,1.)-.5)*side*.82
			disc(at+spot,4.6,Color("fff2d2"))
		if not item.has("facts"): text(Rect2(column.position+Vector2(0,frame.size.y-34.),Vector2(column.size.x,26)),"masse %d   ·   volume %d" % [item.mass[i],item.volume[i]],16,MUTED)

func figure_detecteurs(frame:Rect2):
	for i in 3:
		var pane:=Rect2(frame.position.x+18.+i*306.,frame.position.y+20.,290.,frame.size.y-40.)
		slab(pane,Color("18201d") if pick==i else Color("131917"),Color(SAGE if pick==i else SAND,.5),12)
		text(Rect2(pane.position+Vector2(0,10),Vector2(pane.size.x,26)),item.options[i],16,WHITE,true)
		var base:=pane.end.y-56.
		var path:=PackedVector2Array()
		for k in 121:
			var x:=k/120.
			var level:=.02*sin(k*1.7+clock*5.+i)
			for peak in 3: level+=item.signals[i][peak]*exp(-pow((x-(.2+peak*.3))/.045,2.))
			path.append(Vector2(pane.position.x+14.+x*(pane.size.x-28.),base-level*(pane.size.y-130.)))
		draw_polyline(path,SAGE,2.6,true)
		for peak in 3: text(Rect2(pane.position.x+14.+(.2+peak*.3)*(pane.size.x-28.)-45.,base+10.,90.,26.),["Fer","Silicium","Carbone"][peak],15,MUTED)

func kepler(mean:float,e:float)->float:
	var ecc:=mean
	for i in 8: ecc-=(ecc-e*sin(ecc)-mean)/(1.-e*cos(ecc))
	return ecc

func figure_ellipse(frame:Rect2):
	var e:=.58
	var a:=frame.size.y*.50
	var b:=a*sqrt(1.-e*e)
	var center:=frame.get_center()+Vector2(a*e*.35,0)
	var focus:=center-Vector2(a*e,0)
	var place:=func(ecc:float)->Vector2: return center-Vector2(cos(ecc)*a,sin(ecc)*b)
	var path:=PackedVector2Array()
	for i in 97: path.append(place.call(TAU*i/96.))
	draw_polyline(path,Color(SAND,.55),1.8,true)
	for i in 22: disc(place.call(kepler(TAU*i/22.,e)),3.2,Color(WHITE,.34))
	glow(focus,24.,Color("7fb0c9"))
	sphere(focus,24.,Color("6f9fb8"))
	var marks:=[0.,PI*.5,PI,PI*1.5]
	for i in 4:
		var at:Vector2=place.call(marks[i])
		var chosen:=pick==i
		disc(at,17.,SAGE if chosen else Color("2c3834"))
		ring(at,17.,SAGE if chosen else SAND,2.)
		text(Rect2(at-Vector2(17,17),Vector2(34,34)),str(i+1),17,UI.INK if chosen else WHITE,true)
	sphere(place.call(kepler(fposmod(clock*.75,TAU),e)),9.,Color("e6e0d4"))

func figure_flux(frame:Rect2):
	var values:=[100,int(answer[0]),int(answer[1])]
	var star:=Vector2(frame.position.x+80.,frame.get_center().y-10.)
	var step:=150.
	var spread:=.115
	draw_colored_polygon(PackedVector2Array([star,star+Vector2(step*5.5,-step*5.5*spread),star+Vector2(step*5.5,step*5.5*spread)]),Color(1.,.88,.55,.10))
	glow(star,26.,Color("ffd98a"),.2)
	sphere(star,26.,Color("ffdf9a"))
	for i in 3:
		var d:int=item.distances[i]
		var x:=star.x+step*d
		var cell:=33.
		var size:=cell*d
		for r in d:
			for c in d:
				var rect:=Rect2(x-size*.5+c*cell,star.y-size*.5+r*cell,cell-2.,cell-2.)
				draw_rect(rect,Color(1.,.88,.55,clampf(values[i]/100.,.06,1.)))
				draw_rect(rect,Color(SAND,.7),false,1.4)
		text(Rect2(x-100,frame.end.y-64,200,24),"Distance %d" % d,16,MUTED)
		text(Rect2(x-100,frame.end.y-38,200,28),str(values[i]),22,WHITE if i==0 else SAGE,true)

func figure_vitesse(frame:Rect2):
	var center:=frame.get_center()+Vector2(-30,14)
	var unit:=frame.size.y*.095
	ring(center,4.*unit,Color(SAND,.35),1.4)
	glow(center,1.2*unit,Color("7fb0c9"))
	sphere(center,1.2*unit,Color("6f9fb8"))
	var speed:=float(answer[0]+1) if pick>=0 else 0.
	var start:=Vector2(0,-4.)
	if speed>0.:
		var path:=PackedVector2Array()
		var at:=start
		var velocity:=Vector2(speed,0.)
		var crashed:=false
		var gone:=false
		for i in 2600:
			var pull:=-at*16./pow(at.length(),3.)
			velocity+=pull*.004
			at+=velocity*.004
			if i%6==0: path.append(center+at*unit)
			if at.length()<1.2: crashed=true; break
			if at.length()>11.: gone=true; break
			if i>400 and at.distance_to(start)<.04 and speed<2.5: break
		var visible_path:=PackedVector2Array()
		for spot in path:
			if frame.grow(-6.).has_point(spot): visible_path.append(spot)
			else: break
		if visible_path.size()>2:
			draw_polyline(visible_path,Color(SAGE if not crashed and not gone else GOLD,.9),2.6,true)
			sphere(visible_path[int(fposmod(clock*46.,visible_path.size()))],8.,Color("f0ead9"))
		text(Rect2(frame.end.x-300,frame.position.y+24,276,60),"Il s’écrase." if crashed else ("Il s’échappe." if gone else "L’orbite se referme."),19,GOLD if crashed or gone else SAGE,true)
	var from:=center+start*unit
	disc(from,7.,WHITE)
	if speed>0.: arrow(from,from+Vector2(26.+speed*18.,0),WHITE)
	text(Rect2(frame.position.x+20,frame.end.y-70,250,56),"Masse centrale 16\nDistance 4",15,MUTED,false,HORIZONTAL_ALIGNMENT_LEFT)

func figure_periodes(frame:Rect2):
	var center:=frame.get_center()-Vector2(120,0)
	var radius:=frame.size.y*.033
	glow(center,6.,Color("7fb0c9"))
	sphere(center,6.,Color("6f9fb8"))
	for i in 2:
		var r:=radius*(1. if i==0 else float(answer[0]))
		var angle:=-PI*.5+TAU*clock/(2. if i==0 else 54.)
		ring(center,r,Color(SAND,.5))
		ring(center,r,Color(SAGE,.8),3.,angle-.7,angle)
		sphere(center+Vector2.from_angle(angle)*r,3.5 if i==0 else 8.,Color("e6e0d4"))
	text(Rect2(frame.end.x-290,frame.position.y+80,270,60),"Satellite\ndistance 1, 1 jour",16,MUTED)
	text(Rect2(frame.end.x-290,frame.position.y+170,270,60),"Lune\ndistance %d, 27 jours" % int(answer[0]),16,SAGE)
	text(Rect2(frame.end.x-290,frame.position.y+266,270,60),"Deux secondes de l’image\nvalent un jour",14,MUTED)

func figure_resonance(frame:Rect2):
	var center:=Vector2(frame.position.x+300.,frame.get_center().y)
	var periods:=[6.,float(answer[0]),float(answer[1])]
	var day:=float(answer[2])
	line(center,center+Vector2(0,-frame.size.y*.47),Color(SAND,.8),1.6)
	glow(center,15.,Color("ffd98a"))
	sphere(center,15.,Color("ffdf9a"))
	var ok:=true
	for i in 3:
		var r:=frame.size.y*(.17+.14*i)
		var turns:float=day/periods[i]
		var angle:=-PI*.5+TAU*turns
		ring(center,r,Color(SAND,.35))
		if absf(turns-roundf(turns))>.01: ok=false
		sphere(center+Vector2.from_angle(angle)*r,8.+i,[Color("d8b088"),Color("7fb8c9"),Color("cfa7d8")][i])
		text(Rect2(frame.end.x-380,frame.position.y+38+i*62.,350,50),"%s : %s tours" % [["Intérieure","Milieu","Extérieure"][i],String.num(turns,2).trim_suffix(".0").replace(".",",")],18,SAGE if absf(turns-roundf(turns))<.01 else MUTED,true)
	text(Rect2(frame.end.x-380,frame.position.y+230,350,40),"Position au jour %d" % int(day),16,WHITE if ok else MUTED)

func figure_transit(frame:Rect2):
	var radius:=float(answer[0]+1) if pick>=0 else 0.
	var center:=Vector2(frame.position.x+210.,frame.get_center().y)
	var unit:=frame.size.y*.038
	glow(center,10.*unit,Color("ffc86e"),.12)
	sphere(center,10.*unit,Color("ffd58a"))
	var phase:=fposmod(clock*.16,1.)
	var x:=(phase*2.-1.)*15.
	if radius>0.: disc(center+Vector2(x*unit,0),radius*unit,Color("101614"))
	var plot:=Rect2(frame.position.x+470.,frame.position.y+50.,430.,frame.size.y-120.)
	line(plot.position,Vector2(plot.position.x,plot.end.y),Color(SAND,.6),1.6)
	line(Vector2(plot.position.x,plot.end.y),plot.end,Color(SAND,.6),1.6)
	var level:=func(where:float)->float:
		var cover:=smoothstep(10.+radius,10.-radius,absf(where)) if radius>0. else 0.
		return cover*pow(radius/10.,2.)
	var place:=func(share:float,dip:float)->Vector2: return Vector2(plot.position.x+share*plot.size.x,plot.position.y+24.+dip/.18*(plot.size.y-40.))
	dashed(place.call(0.,.04),place.call(1.,.04),GOLD)
	text(Rect2(plot.end.x-150,place.call(0.,.04).y+4.,150,22),"baisse observée : 4 %",13,GOLD,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var curve:=PackedVector2Array()
	for i in 121:
		var share:=i/120.
		curve.append(place.call(share,level.call((share*2.-1.)*15.)))
	draw_polyline(curve,SAGE,2.8,true)
	disc(place.call(phase,level.call(x)),6.,WHITE)
	text(Rect2(plot.position.x,plot.end.y+8.,plot.size.x,26),"Lumière reçue au cours du passage",15,MUTED)

func nucleus(at:Vector2,count:int,size:float):
	for i in count:
		var spot:=Vector2.from_angle(i*2.39996)*size*.92*sqrt(i+.35)
		sphere(at+(spot if count>1 else Vector2.ZERO),size,Color("e8785e") if i%2==0 or count==1 else Color("a9b6bc"))

func figure_fusion(frame:Rect2):
	var middle:=frame.get_center()
	for i in 4:
		var way:=Vector2.from_angle(TAU*i/4.+PI*.25)
		nucleus(Vector2(frame.position.x+200,middle.y)+way*(70.+6.*sin(clock*2.+i)),1,20.)
	text(Rect2(frame.position.x+60,frame.end.y-52,280,30),"4 noyaux, 4 nucléons",17,MUTED)
	arrow(Vector2(middle.x-70,middle.y),Vector2(middle.x+70,middle.y),SAND,4.)
	glow(middle,14.+3.*sin(clock*3.),Color("ffd98a"),.2)
	var at:=Vector2(frame.end.x-200,middle.y)
	if pick>=0:
		var count:int=[1,4,12][answer[0]]
		nucleus(at,count,20.)
		text(Rect2(at.x-140,frame.end.y-52,280,30),"1 noyau, %d nucléon%s" % [count,"s" if count>1 else ""],17,SAGE)
	else: ring(at,56.,Color(SAND,.6),2.)

func band(rect:Rect2,lines:Array,span:Array,continuum:=0.,dark:=false,color=null,width:=5.):
	slab(rect,Color("0a0e0c"),Color(1,1,1,.10),7)
	if continuum>0.:
		var steps:=94
		for i in steps:
			draw_rect(Rect2(rect.position.x+3.+i*(rect.size.x-6.)/steps,rect.position.y+3.,(rect.size.x-6.)/steps+1.,rect.size.y-6.),Color(hue(i/float(steps-1)),continuum))
	for value in lines:
		var share:float=(float(value)-span[0])/(float(span[1])-span[0])
		if share<0. or share>1.: continue
		var x:=rect.position.x+share*rect.size.x
		var tint:Color=Color("0a0e0c") if dark else (color if color!=null else hue(share))
		if not dark: draw_rect(Rect2(x-width*1.6,rect.position.y+3.,width*3.2,rect.size.y-6.),Color(tint,.22))
		draw_rect(Rect2(x-width*.5,rect.position.y+3.,width,rect.size.y-6.),tint)

func figure_spectres(frame:Rect2):
	text(Rect2(frame.position+Vector2(24,16),Vector2(400,24)),"Lumière du gaz inconnu",16,WHITE,true,HORIZONTAL_ALIGNMENT_LEFT)
	band(Rect2(frame.position.x+24,frame.position.y+46,W-48,78),item.observed,item.span)
	for i in 3:
		var y:=frame.position.y+158.+i*74.
		var chosen:=pick==i
		band(Rect2(frame.position.x+24,y,W-48,50),item.library[i],item.span,0.,false,null if chosen else Color(.62,.70,.72),4.)
		text(Rect2(frame.position.x+36,y,140,50),item.options[i],15,WHITE if chosen else MUTED,chosen,HORIZONTAL_ALIGNMENT_LEFT)
	if pick>=0:
		for value in item.library[answer[0]]:
			var x:float=frame.position.x+24.+(value-item.span[0])/float(item.span[1]-item.span[0])*(W-48.)
			dashed(Vector2(x,frame.position.y+126.),Vector2(x,frame.position.y+158.+answer[0]*74.),SAGE if item.observed.has(value) else GOLD)

func figure_trois_spectres(frame:Rect2):
	var lines:=[1.4,3.1,3.9,6.2,8.3]
	for i in 3:
		var y:=frame.position.y+30.+i*118.
		text(Rect2(frame.position.x+24,y,60,86),["A","B","C"][i],26,SAGE if pick==i else MUTED,true)
		band(Rect2(frame.position.x+96,y,W-124,86),[] if i==0 else lines,[0,10],0. if i==2 else .85,i==1)
		if pick==i: draw_rect(Rect2(frame.position.x+92,y-4.,W-116.,94.),SAGE,false,2.)

func figure_melange(frame:Rect2):
	var lines:=[]
	for i in 3:
		if answer[i]>0: lines.append_array(item.library[i])
	text(Rect2(frame.position+Vector2(24,10),Vector2(400,24)),"Signal observé",15,WHITE,true,HORIZONTAL_ALIGNMENT_LEFT)
	band(Rect2(frame.position.x+24,frame.position.y+38,W-48,62),item.observed,item.span)
	# Les cartes parlent de « raies 1 et 4 » : chaque position porte son numéro.
	for n in range(1,8): text(Rect2(frame.position.x+24.+(W-48.)*n/8.-20.,frame.position.y+106.,40,26),str(n),15,MUTED)
	text(Rect2(frame.position+Vector2(24,112),Vector2(400,24)),"Ton mélange",15,SAGE,true,HORIZONTAL_ALIGNMENT_LEFT)
	band(Rect2(frame.position.x+24,frame.position.y+140,W-48,62),lines,item.span)

func figure_decalage(frame:Rect2):
	var model:Array=item.library[int(answer[0])]
	var shifted:=model.map(func(value): return value*(1.+float(answer[1])))
	var matches:=0
	for value in shifted:
		for seen in item.observed:
			if absf(value-seen)<.6: matches+=1
	text(Rect2(frame.position+Vector2(24,16),Vector2(500,24)),"Galaxie observée",16,WHITE,true,HORIZONTAL_ALIGNMENT_LEFT)
	band(Rect2(frame.position.x+24,frame.position.y+46,W-48,96),item.observed,item.span)
	text(Rect2(frame.position+Vector2(24,146),Vector2(W-48.,50)),"Empreinte décalée",16,SAGE,true,HORIZONTAL_ALIGNMENT_RIGHT)
	band(Rect2(frame.position.x+24,frame.position.y+200,W-48,96),shifted,item.span)
	for value in shifted:
		var x:float=frame.position.x+24.+(value-item.span[0])/float(item.span[1]-item.span[0])*(W-48.)
		dashed(Vector2(x,frame.position.y+142.),Vector2(x,frame.position.y+200.),Color(SAGE,.6))
	text(Rect2(frame.position.x,frame.position.y+308,W,30),"%d raie%s superposée%s" % [matches,"s" if matches>1 else "","s" if matches>1 else ""],17,SAGE if matches==3 else MUTED,true)

func figure_raies(frame:Rect2):
	var tall:=(frame.size.y-24.)/3.
	for i in 3:
		var y:=frame.position.y+12.+i*tall
		var rect:=Rect2(frame.position.x+120,y+8.,W-150.,tall-20.)
		band(rect,[item.seen[i]],[460,540])
		text(Rect2(frame.position.x+12,y,100,tall),"Galaxie %s" % ["A","B","C"][i],16,WHITE,true)
		var place:=func(value:float)->float: return rect.position.x+(value-460.)/80.*rect.size.x
		dashed(Vector2(place.call(500.),rect.position.y),Vector2(place.call(500.),rect.end.y),Color(WHITE,.6))
		var guess:float=item.reference*(1.+float(answer[i]))
		var x:float=place.call(guess)
		var fine:=absf(guess-item.seen[i])<.6
		draw_colored_polygon(PackedVector2Array([Vector2(x,rect.end.y-2.),Vector2(x-9.,rect.end.y+11.),Vector2(x+9.,rect.end.y+11.)]),SAGE if fine else GOLD)
		text(Rect2(rect.end.x-96,rect.position.y,88,rect.size.y),"%d nm" % item.seen[i],15,WHITE,true,HORIZONTAL_ALIGNMENT_RIGHT)

func figure_equilibre(frame:Rect2):
	var center:=frame.get_center()
	var push:float=[6.,9.,12.,15.][answer[0]] if pick>=0 else 0.
	var goal:=1. if push==0. else pow(push/12.,.9)
	swell=lerpf(swell,goal,.04)
	var breathe:=1.+(.012*sin(clock*2.) if push==12. else 0.)
	var radius:=frame.size.y*.25*swell*breathe
	glow(center,radius,Color("ffb35c").lerp(Color("ff7a4a"),clampf(swell-1.,0.,1.)),.13)
	sphere(center,radius,Color("ffc36e"))
	for i in 8:
		var way:=Vector2.from_angle(TAU*i/8.+PI/8.)
		arrow(center+way*(radius+66.),center+way*(radius+14.),GOLD)
		if push>0.: arrow(center+way*(radius*.35),center+way*(radius*.35+push*3.4),Color("eef6ef"))
	text(Rect2(frame.position.x+20,frame.position.y+24,230,60),"Gravité\n12",18,GOLD,true)
	text(Rect2(frame.end.x-250,frame.position.y+24,230,60),"Pression\n%s" % ("?" if push==0. else str(int(push))),18,Color("eef6ef"),true)
	if push>0.: text(Rect2(frame.position.x,frame.end.y-38,W,28),"Elle s’effondre." if push<12. else ("Elle est stable." if push==12. else "Elle gonfle."),18,SAGE if push==12. else GOLD,true)

func figure_barycentre(frame:Rect2):
	var length:=float(item.length)
	var pivot:=float(answer[0])
	var moment:=0.
	for body in item.masses: moment+=body[1]*(body[0]-pivot)
	tilt=lerpf(tilt,clampf(moment*.035,-.30,.30),.08)
	var unit:=(frame.size.x-260.)/length
	var origin:=Vector2(frame.position.x+130.,frame.position.y+frame.size.y*.52)
	var foot:=origin+Vector2(pivot*unit,0)
	draw_colored_polygon(PackedVector2Array([foot+Vector2(0,6),foot+Vector2(-26,62),foot+Vector2(26,62)]),SAND)
	var way:=Vector2.from_angle(tilt)
	line(foot-way*pivot*unit,foot+way*(length-pivot)*unit,WHITE,6.)
	for i in int(length)+1:
		var at:=foot+way*(i-pivot)*unit
		line(at,at+way.orthogonal()*10.,Color(SAND,.8),1.6)
		text(Rect2(at.x-20,frame.end.y-40,40,24),str(i),14,MUTED)
	for body in item.masses:
		var radius:float=20.+9.*body[1]
		var at:Vector2=foot+way*(body[0]-pivot)*unit+Vector2(way.y,-way.x)*(radius+3.)
		glow(at,radius,Color("ffd08a"))
		sphere(at,radius,Color("ffd79a"))
		text(Rect2(at-Vector2(radius,radius),Vector2(radius,radius)*2.),str(body[1]),20,Color("2a1d08"),true)

func timeline(rect:Rect2,ticks:Array,last:float,color:Color):
	line(Vector2(rect.position.x,rect.end.y),rect.end,Color(SAND,.6),1.6)
	var path:=PackedVector2Array()
	for i in 401:
		var time:=last*i/400.
		var level:=.03*sin(i*2.1+clock*6.)
		for tick in ticks: level+=exp(-pow((time-tick)/(last*.006),2.))
		path.append(Vector2(rect.position.x+rect.size.x*i/400.,rect.end.y-6.-level*(rect.size.y-16.)))
	draw_polyline(path,color,2.4,true)

func figure_pulsar(frame:Rect2):
	var star:=Vector2(frame.position.x+120.,frame.position.y+110.)
	var beat:=pow(.5+.5*cos(TAU*clock/4.),18.)
	for side in [0.,PI]:
		var way:=Vector2.from_angle(TAU*clock/8.+side)
		draw_colored_polygon(PackedVector2Array([star,star+way.rotated(.13)*100.,star+way.rotated(-.13)*100.]),Color(.55,.86,1.,.22+.4*beat))
	glow(star,18.+8.*beat,Color("9fd8ff"),.2)
	sphere(star,18.,Color("cfeaff"))
	var plot:=Rect2(frame.position.x+40.,frame.position.y+230.,W-80.,96.)
	timeline(plot,item.pulses,24.,SAGE)
	for time in [0,2,6,10,14]: text(Rect2(plot.position.x+plot.size.x*time/24.-30.,plot.end.y+8.,60,24),"%d s" % time,14,MUTED)
	if pick>=0:
		var x:float=plot.position.x+plot.size.x*item.times[answer[0]]/24.
		dashed(Vector2(x,plot.position.y),Vector2(x,plot.end.y),GOLD)
		text(Rect2(x-40.,plot.end.y+8.,80,24),"%d s ?" % item.times[answer[0]],15,GOLD,true)
	text(Rect2(frame.position.x+260,frame.position.y+80,W-300,60),"Un faisceau balaie l’espace. Chaque passage donne un battement.",17,MUTED)

func figure_duo(frame:Rect2):
	for i in 2:
		var ticks:=[]
		var time:int=item.periods[i]
		while time<=20:
			ticks.append(time)
			time+=item.periods[i]
		var plot:=Rect2(frame.position.x+40.,frame.position.y+40.+i*170.,W-80.,110.)
		timeline(plot,ticks,20.,[SAGE,Color("ffc27a")][i])
		text(Rect2(plot.position-Vector2(0,24),Vector2(400,24)),"Pulsar %s, toutes les %d s" % [["A","B"][i],item.periods[i]],16,MUTED,false,HORIZONTAL_ALIGNMENT_LEFT)
	var x:=frame.position.x+40.+(W-80.)*float(answer[0])/20.
	dashed(Vector2(x,frame.position.y+24.),Vector2(x,frame.position.y+336.),WHITE,2.)
	text(Rect2(x-60,frame.position.y+346,120,28),"%d s" % int(answer[0]),18,WHITE,true)

func figure_bilan(frame:Rect2):
	var bar:=Rect2(frame.position.x+60.,frame.get_center().y-46.,W-120.,92.)
	slab(bar,Color("0a0e0c"),Color(SAND,.7),12,2)
	var unit:=(bar.size.x-8.)/float(item.whole)
	var x:=bar.position.x+4.
	var parts:Array=item.parts.duplicate()
	parts.append([item.get("tail",item.dials[0].name),float(answer[0])])
	var sum:=0.
	for i in parts.size():
		var share:=float(parts[i][1])
		var tint:Color=[Color("9fb4bd"),Color("f0c35e")][i] if i<parts.size()-1 else SAGE
		sum+=share
		if share>0.: slab(Rect2(x,bar.position.y+4.,minf(share*unit,bar.end.x+40.-x)-2.,84.),tint.darkened(.15),Color(0,0,0,0),6,0)
		x+=share*unit
		text(Rect2(frame.position.x+60.+i*(W-120.)/parts.size(),bar.end.y+22.,(W-120.)/parts.size(),50),"%s\n%s" % [parts[i][0],str(int(share))],17,tint,true)
	text(Rect2(frame.position.x,bar.position.y-60.,W,34),"Total de départ : %d      Tes parts : %d" % [item.whole,int(sum)],20,SAGE if is_equal_approx(sum,item.whole) else MUTED,true)

func figure_deux_sources(frame:Rect2):
	var eye:=Vector2(frame.position.x+470.,frame.get_center().y)
	for i in 2:
		var side:=-1. if i==0 else 1.
		var far:=float(item.sources[i][1])*92.
		var star:=eye+Vector2(side*far,0)
		var size:float=14.+item.sources[i][0]*1.1
		draw_colored_polygon(PackedVector2Array([star+Vector2(0,-size),star+Vector2(0,size),eye+Vector2(side*24,10),eye+Vector2(side*24,-10)]),Color(1.,.88,.55,.13))
		glow(star,size,[Color("ffd38a"),Color("9fd0ff")][i],.16)
		sphere(star,size,[Color("ffd99a"),Color("a9d4ff")][i])
		text(Rect2(star.x-90,star.y+size+16.,180,52),"Source %s\német %d" % [["A","B"][i],item.sources[i][0]],17,WHITE,true)
		text(Rect2(minf(star.x,eye.x)+30.,eye.y-70.,absf(star.x-eye.x)-60.,24),"distance %d" % item.sources[i][1],15,MUTED)
	slab(Rect2(eye-Vector2(22,22),Vector2(44,44)),Color("1e2724"),SAND,22,2)
	disc(eye,8.,SAGE)
	text(Rect2(eye.x-70,eye.y+30,140,24),"Toi",15,MUTED)

func figure_paquets(frame:Rect2):
	var colors:=[Color("ffd99a"),Color("8fc7ff"),Color("b99878")]
	for i in item.packs.size():
		var pack:Array=item.packs[i]
		var y:float=frame.position.y+30.+i*112.
		text(Rect2(frame.position.x+24,y,190,80),"%s\n%d paquet%s de %d" % [pack[0],pack[1],"s" if pack[1]>1 else "",pack[2]],17,colors[i],true,HORIZONTAL_ALIGNMENT_LEFT)
		for j in int(pack[1]):
			var at:=Vector2(frame.position.x+260.+(j%12)*54.,y+40.)
			for k in int(pack[2]): sphere(at+Vector2.from_angle(TAU*k/maxf(1.,pack[2])+.4)*(11. if pack[2]>1 else 0.),9.,colors[i])

func figure_rotation(frame:Rect2):
	var center:=Vector2(frame.position.x+190.,frame.get_center().y)
	drawing("spirale",Rect2(center-Vector2(120,120),Vector2(240,240)))
	var plot:=Rect2(frame.position.x+440.,frame.position.y+24.,460.,frame.size.y-78.)
	line(plot.position,Vector2(plot.position.x,plot.end.y),Color(SAND,.6),1.6)
	line(Vector2(plot.position.x,plot.end.y),plot.end,Color(SAND,.6),1.6)
	var points:=PackedVector2Array([Vector2(plot.position.x,plot.end.y)])
	for i in 3:
		var share:float=item.radii[i]/10.
		draw_set_transform(center,0.,Vector2(1.,.53))
		ring(Vector2.ZERO,28.+item.radii[i]*14.,Color(SAGE,.5),1.6)
		draw_set_transform(Vector2.ZERO)
		var at:=Vector2(plot.position.x+share*plot.size.x,plot.end.y-float(answer[i])/40.*plot.size.y)
		points.append(at)
		text(Rect2(at.x-40.,plot.end.y+6.,80,24),"rayon %d" % item.radii[i],14,MUTED)
	draw_polyline(points,Color(SAGE,.7),2.4,true)
	for i in 3: disc(points[i+1],8.,SAGE)
	text(Rect2(plot.position.x+10,plot.position.y,220,24),"Masse contenue",15,MUTED,false,HORIZONTAL_ALIGNMENT_LEFT)

func figure_filtres(frame:Rect2):
	var seen:=Lab.coverage(item,answer)
	var colors:=[Color("8fc7ff"),Color("ffd99a"),Color("c99a78"),Color("e29bff")]
	for part in 4:
		var y:=frame.position.y+14.+part*56.
		text(Rect2(frame.position.x+24,y,220,48),item.parts[part],17,colors[part],true,HORIZONTAL_ALIGNMENT_LEFT)
		for i in 6:
			var at:=Vector2(frame.position.x+310.+i*76.,y+24.)
			var covers:bool=item.covers[i].has(part)
			disc(at,16.,(colors[part] if answer[i]>0 else colors[part].darkened(.66)) if covers else Color("18201d"))
			text(Rect2(at-Vector2(16,16),Vector2(32,32)),"ABCDEF"[i],14,(UI.INK if answer[i]>0 else WHITE) if covers else Color(1,1,1,.13),true)
		text(Rect2(frame.end.x-170,y,146,48),"%d fois" % seen[part],17,SAGE if seen[part]>=2 else GOLD,true,HORIZONTAL_ALIGNMENT_RIGHT)

func figure_attraction(frame:Rect2):
	var y:=frame.get_center().y-10.
	for i in 2:
		var at:=Vector2(frame.position.x+(230. if i==0 else W-230.),y)
		drawing("spirale" if i==0 else "elliptique",Rect2(at-Vector2.ONE*(60.+item.masses[i]*7.),Vector2.ONE*(120.+item.masses[i]*14.)))
		text(Rect2(at.x-100,frame.end.y-52,200,30),"masse %d" % item.masses[i],18,WHITE,true)
		var way:=1. if i==0 else -1.
		var force:=float([1,2,3,6][answer[0]]) if pick>=0 else 0.
		if force>0.: arrow(at+Vector2(way*(130. if i==0 else 150.),0),at+Vector2(way*((138. if i==0 else 158.)+force*14.),0),SAGE,4.)
	dashed(Vector2(frame.position.x+230,frame.position.y+36),Vector2(frame.end.x-230,frame.position.y+36),Color(SAND,.8))
	text(Rect2(frame.position.x,frame.position.y+42,W,26),"distance 3",16,MUTED)

func figure_venn2(frame:Rect2):
	var y:float=frame.position.y+40.
	slab(Rect2(frame.position.x+90,y,500,250),Color(.45,.86,.83,.12),SAGE,26,2)
	slab(Rect2(frame.position.x+350,y+36.,500,250),Color(.95,.67,.42,.12),GOLD,26,2)
	text(Rect2(frame.position.x+110,y+6.,220,28),"Catalogue 1",16,SAGE,true,HORIZONTAL_ALIGNMENT_LEFT)
	text(Rect2(frame.position.x+610,y+252.,220,28),"Catalogue 2",16,GOLD,true,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 3:
		var at:=Vector2(frame.position.x+[215.,470.,730.][i],y+130.+[0,12,36][i])
		drawing(["spirale","elliptique","spirale"][i],Rect2(at-Vector2(52,52),Vector2(104,104)))
		text(Rect2(at.x-90,at.y+46.,180,50),"%s : %d milliards" % [["A","B","C"][i],item.sets[i]],17,WHITE,true)

func figure_venn3(frame:Rect2):
	var center:=frame.get_center()+Vector2(-150,4)
	var colors:=[SAGE,GOLD,Color("b9a7ff")]
	for i in 3:
		var at:=center+Vector2.from_angle(-PI*.5+TAU*i/3.)*78.
		draw_circle(at,126.,Color(colors[i],.13),true,-1.,true)
		ring(at,126.,colors[i],2.2)
		var name_at:=center+Vector2.from_angle(-PI*.5+TAU*i/3.)*(150. if i>0 else 138.)
		text(Rect2(name_at-Vector2(70,26),Vector2(140,52)),"%s\n%d" % [["A","B","C"][i],item.sets[i]],19,colors[i],true)
	text(Rect2(center-Vector2(30,16),Vector2(60,32)),"0,5",18,WHITE,true)
	text(Rect2(frame.end.x-300,frame.position.y+70,280,180),"Communes à A et B : 1\nCommunes à A et C : 2\nCommunes à B et C : 1\ndont 0,5 dans les trois",18,MUTED)

func figure_hubble(frame:Rect2):
	var plot:=Rect2(frame.position.x+110.,frame.position.y+20.,W-190.,frame.size.y-74.)
	line(plot.position,Vector2(plot.position.x,plot.end.y),Color(SAND,.6),1.6)
	line(Vector2(plot.position.x,plot.end.y),plot.end,Color(SAND,.6),1.6)
	for i in 5:
		var y:float=plot.end.y-plot.size.y*i/4.
		line(Vector2(plot.position.x,y),Vector2(plot.end.x,y),Color(1,1,1,.05),1.)
		text(Rect2(plot.position.x-86,y-12,78,24),str(i*200),14,MUTED,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var points:=PackedVector2Array([Vector2(plot.position.x,plot.end.y)])
	for i in 3:
		var x:float=plot.position.x+plot.size.x*item.distances[i]/11.
		points.append(Vector2(x,plot.end.y-plot.size.y*float(answer[i])/800.))
		text(Rect2(x-50,plot.end.y+6,100,24),"%d Mpc" % item.distances[i],14,MUTED)
	draw_polyline(points,Color(SAGE,.45),2.,true)
	for i in 3:
		glow(points[i+1],11.,Color("ffd99a"),.18)
		disc(points[i+1],8.,Color("ffe2b0"))
