extends "res://interface.gd"
## Bandeau d'une rencontre dangereuse : compte à rebours, trois issues, viseurs
## posés sur les roches, aiguille de la manœuvre. Hors alerte, un rappel tant que
## la coque reste fissurée.
const TRACK:=510.
const CORAL:=Color("ff8264")
var game
var banner:Panel
var seconds:Label
var heading:Label
var note:Label
var options:Control
var dial:Control
var patch:Button
var patch_note:Label
var dodge_note:Label
var message:=""
var message_time:=0.

func build(owner_game):
	game=owner_game
	banner=screen(self,361,24,664,150,30)
	seconds=label(banner,"",12,12,96,70,50,CORAL,true,1)
	label(banner,"secondes",12,80,96,20,14,MUTED,false,1)
	heading=label(banner,"",122,10,526,32,21,WHITE,true)
	note=label(banner,"",122,40,526,24,15,MUTED)
	options=Control.new()
	options.mouse_filter=MOUSE_FILTER_IGNORE
	put(banner,options,0,0,664,150)
	var rows:=[["dodge","Esquiver","R : aller au levier"],["aim","Détruire","Vise et clique"],["wrench","Encaisser","Répare ensuite"]]
	for i in 3:
		var x:=120.+i*178.
		var box_of:Control
		if i==0: box_of=tile(options,x,74,170,62,go_to_lever,false,13)
		else: box_of=panel(options,x,74,170,62,TILE,CLEAR,13)
		icon(box_of,rows[i][0],12,17,SAGE if i<2 else SAND,1.)
		label(box_of,rows[i][1],48,9,120,24,16,WHITE,true)
		var line:=label(box_of,rows[i][2],48,32,120,20,14,MUTED)
		if i==0: dodge_note=line
		if i==0: box_of.tooltip_text="Aller au poste de manœuvre"
	dial=Control.new()
	dial.mouse_filter=MOUSE_FILTER_IGNORE
	put(banner,dial,128,74,520,62)
	dial.draw.connect(draw_dial)
	dial.hide()
	banner.hide()
	patch=tile(self,570,24,300,56,show_breach,false,15)
	dress(patch,CLEAR,TILE_UP,CLEAR,WHITE,28)
	frost(patch,28)
	icon(patch,"wrench",14,14,GOLD,1.)
	label(patch,"Coque fissurée",54,7,236,24,16,WHITE,true)
	patch_note=label(patch,"",54,30,240,20,14,GOLD)
	patch.hide()

func open():
	message=""
	banner.show()
	game.hint.hide()

func close():
	banner.hide()
	queue_redraw()

func tell(text:String):
	message=text
	message_time=2.6

## R, ou la case « Esquiver » : aller au levier, puis le tirer une fois devant.
func go_to_lever():
	if game.space.at_lever(): game.threats.pull(game.space.player_position.x<0.)
	else: game.space.go_to_lever()

func show_breach():
	var list:Array=game.threats.breaches
	if not list.is_empty(): game.space.face_breach(list[0].node.position)

func covers(point:Vector2)->bool:
	if not visible: return false
	if banner.visible and Rect2(355,18,676,162).has_point(point): return true
	return patch.visible and Rect2(patch.position,patch.size).has_point(point)

func step(dt:float):
	var threats=game.threats
	var on:bool=threats.busy() and threats.current.phase=="alerte" and game.dialog=="" and not game.space.observing
	banner.visible=on
	var torn:int=threats.breaches.size()
	patch.visible=torn>0 and not threats.busy() and game.dialog=="" and not game.space.observing and not game.signs.banner.visible
	if patch.visible:
		patch.position.y=84. if game.hint.visible else 24.
		patch_note.text="Production −%d %%   ·   R pour y aller" % roundi((1.-game.state.hull())*100.)
	if not on:
		queue_redraw()
		return
	message_time=maxf(0.,message_time-dt)
	var left:float=threats.remaining()
	seconds.text=str(ceili(left))
	heading.text=threats.title()
	options.visible=not threats.aligning
	dodge_note.text="R : tirer le levier" if game.space.at_lever() else "R : aller au levier"
	dial.visible=threats.aligning
	if threats.aligning:
		note.text="Appuie sur Espace, ou clique, quand l’aiguille est dans la zone claire"
		dial.queue_redraw()
	elif message_time>0.: note.text=message
	elif game.space.at_lever(): note.text="Tire le levier : clique dessus, ou appuie sur R"
	else: note.text="Choisis ta réponse. Sans rien faire, l’Arche sera percutée."
	note.add_theme_color_override("font_color",GOLD if message_time>0. and not threats.aligning else MUTED)
	queue_redraw()

func draw_dial():
	var threats=game.threats
	var frame:=Rect2(0,16,TRACK,30)
	dial.draw_style_box(box(TILE,CLEAR,15),frame)
	var half:float=threats.ZONE*TRACK
	dial.draw_style_box(box(SAGE,CLEAR,12),Rect2(threats.zone*TRACK-half,19,half*2.,24))
	for i in 21: dial.draw_line(Vector2(i*TRACK/20.,48),Vector2(i*TRACK/20.,54 if i%5==0 else 51),MUTED,1.,true)
	var x:float=clampf(threats.reading()*TRACK,8.,TRACK-8.)
	dial.draw_line(Vector2(x,8),Vector2(x,54),WHITE,4.,true)
	dial.draw_circle(Vector2(x,8),6.,CORAL,true,-1.,true)

# Viseurs : quatre coins autour de chaque roche, sa distance et sa résistance.
func _draw():
	if game==null or not banner.visible or not game.threats.busy(): return
	var camera:Camera3D=game.space.camera
	var focal:=440./tan(deg_to_rad(camera.fov*.5))
	var outside:=0.
	# La roche visée s'éclaire : c'est elle que le clic touchera.
	var locked:Dictionary=game.threats.aimed(game.gaze.CENTER if game.gaze.steering else get_local_mouse_position())
	for body in game.threats.current.bodies:
		if body.state!="vient" or not is_instance_valid(body.node): continue
		var ray:Vector3=body.node.position-camera.global_position
		var local:Vector3=camera.global_basis.inverse()*ray
		var heading_of:=wrapf(rad_to_deg(atan2(ray.x,-ray.z))-game.space.yaw,-180.,180.)
		if local.z>-.05 or not game.space.through_glass(ray.normalized()):
			outside=signf(heading_of)
			continue
		var at:=Vector2(720.+local.x*focal/-local.z,440.-local.y*focal/-local.z)
		if not Rect2(20.-Frame.side,20,1400.+2.*Frame.side,740).has_point(at) or (at.y<330. and (at.x<350. or at.x>1034.)) or (at.y<180. and at.x>350.):
			outside=signf(heading_of)
			continue
		var half:=clampf(body.size*.62*focal/-local.z,17.,230.)
		var hot:bool=locked.get("node")==body.node
		var tone:Color=CORAL.lerp(WHITE,1. if hot else body.glow)
		var arm:=clampf(half*.45,8.,34.)
		for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			var tip:Vector2=at+corner*half
			draw_polyline(PackedVector2Array([tip-Vector2(corner.x*arm,0),tip,tip-Vector2(0,corner.y*arm)]),tone,3.4 if hot else 2.4,true)
		draw_string(heavy,at+Vector2(-60,half+20.),"%d m" % roundi(ray.length()),HORIZONTAL_ALIGNMENT_CENTER,120,14,tone)
		if body.full>1:
			for i in body.full:
				draw_circle(at+Vector2((i-(body.full-1)*.5)*13.,-half-11.),4.,tone if i<body.hits else Color(tone,.25),true,-1.,true)
	if outside!=0.:
		var x:=1396. if outside>0. else 44.
		var push:=5.*sin(Time.get_ticks_msec()*.006)*outside
		draw_circle(Vector2(x,440),26.,Color(BG,.93),true,-1.,true)
		draw_arc(Vector2(x,440),26.,0.,TAU,48,CORAL,2.,true)
		draw_colored_polygon(PackedVector2Array([Vector2(x+push+11.*outside,440),Vector2(x+push-6.*outside,429),Vector2(x+push-6.*outside,451)]),CORAL)
