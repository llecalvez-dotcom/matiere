extends "res://interface.gd"
## Repères posés sur le ciel : les objets qui viennent d'arriver, et la famille
## que le joueur recherche.
const C=preload("campaign.gd")
const Astro=preload("astronomy.gd")
const Launcher=preload("launcher.gd")
const HOLD:=5.  # Durée d'un repère après la dernière arrivée.
const LIMIT:=130 # Repères dessinés à la fois ; les autres restent en surbrillance.
var game
var salvos:Array=[]
var glints:Array=[]
var family:=-1
var members:Array=[]
var in_view:Array=[]
var current:Dictionary={}
var revision:=-1
var member_wait:=0.
var view_wait:=0.
var clock:=0.
var banner:Panel
var banner_portrait:TextureRect
var banner_name:Label
var banner_note:Label
var busy:=false
var lens:TextureRect # Portrait agrandi de l'astre désigné.
var pointed:Dictionary={} # Objet du fond sous le curseur du télescope.

func build(owner_game):
	game=owner_game
	banner=screen(self,392,24,600,62,31)
	banner_portrait=medallion(banner,0,9,7,48)
	banner_name=label(banner,"",68,6,300,29,18,WHITE,true)
	banner_note=label(banner,"",68,33,300,21,14,SAGE)
	icon_action(banner,"left",360,10,42,func(): step(-1),"Précédent   ·   Maj + Tab")
	icon_action(banner,"right",408,10,42,func(): step(1),"Suivant   ·   Tab",true)
	icon_action(banner,"telescope",456,10,42,func(): game.observe_family(),"Observer au télescope   ·   O")
	icon_action(banner,"search",504,10,42,func(): game.toggle_finder(),"Choisir une autre famille   ·   F")
	icon_action(banner,"close",552,12,38,func(): game.stop_finding(),"Terminer   ·   Échap")
	banner.hide()
	lens=medallion(self,0,0,0,132)
	lens.hide()

func point_out(spot:Dictionary):
	if spot.is_empty() and pointed.is_empty(): return
	pointed=spot
	queue_redraw()

func celebrate(entries:Array,kind:int,quantity:String):
	salvos.append({"entries":entries,"kind":kind,"quantity":quantity,"since":-1.})
	if salvos.size()>4: salvos.pop_front()

# Événement du ciel : supernova, nébuleuse, géante. Une flèche le montre s'il est hors champ.
func herald(entry:Dictionary,title:String,note:String):
	salvos.append({"entries":[entry],"kind":entry.kind,"quantity":"1","since":0.,"title":title,"note":note})
	if salvos.size()>4: salvos.pop_front()

func beacon(salvo:Dictionary,entry:Dictionary,tint:Color,fade:float):
	var heading:=rad_to_deg(atan2(entry.direction.x,-entry.direction.z))
	var right:=wrapf(heading-game.space.yaw,-180.,180.)>0.
	var width:=maxf(heavy.get_string_size(salvo.title,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x,regular.get_string_size(salvo.note,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)+74.
	var corner:=Vector2(1440.-width-24. if right else 24.,392.)
	draw_style_box(box(Color(BG,.93*fade),Color(tint,fade),12),Rect2(corner,Vector2(width,54)))
	var x:=corner.x+(width-26. if right else 26.)
	var push:=(1. if right else -1.)*(6.+2.5*sin(clock*5.))
	draw_colored_polygon(PackedVector2Array([Vector2(x+push+(9. if right else -9.),corner.y+27.),Vector2(x+push-(5. if right else -5.),corner.y+17.),Vector2(x+push-(5. if right else -5.),corner.y+37.)]),Color(tint,fade))
	var left:=corner.x+(16. if right else 54.)
	draw_string(heavy,Vector2(left,corner.y+23.),salvo.title,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color(WHITE,fade))
	draw_string(regular,Vector2(left,corner.y+43.),salvo.note,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color(tint.lightened(.15),fade))

func glint(entry:Dictionary):
	if glints.size()<24: glints.append({"entry":entry,"age":0.})

func search(kind:int):
	family=kind
	current={}
	members=[]
	in_view=[]
	revision=-1
	member_wait=0.
	view_wait=0.
	game.space.rocks.set_spotlight(kind)
	if kind<0: return
	banner_portrait.texture=portraits.image(kind)
	lens.texture=portraits.image(kind)
	banner_name.text=PLURALS[kind]
	collect()
	survey()
	describe()

func collect():
	var rocks=game.space.rocks
	if revision==rocks.catalogue_revision: return
	revision=rocks.catalogue_revision
	members=[]
	for entry in rocks.objects:
		if entry.kind==family and entry.settled: members.append(entry)

# Où se trouve cet astre à l'écran ? [centre, rayon] ou vide.
func place(entry:Dictionary,behind_hull:=false)->Array:
	var rocks=game.space.rocks
	var camera:Camera3D=game.space.camera
	if not rocks.entry_visible(entry): return []
	var body=entry.get("body")
	var at:Vector3=body.global_position if is_instance_valid(body) else rocks.render_position(entry)
	var ray:Vector3=at-camera.global_position
	var local:Vector3=camera.global_basis.inverse()*ray
	if local.z>=-.05: return []
	if not behind_hull and not game.space.through_glass(ray.normalized()): return []
	var focal:=440./tan(deg_to_rad(camera.fov*.5))
	var center:=Vector2(720.+local.x*focal/-local.z,440.-local.y*focal/-local.z)
	var scale_now:float=body.scale.x if is_instance_valid(body) else entry.scale*entry.size_factor
	return [center,scale_now*.5*focal/-local.z]

func survey():
	in_view=[]
	var rocks=game.space.rocks
	var forward:Vector3=-game.space.camera.global_basis.z
	var candidates:Array=[]
	for i in mini(members.size(),3000):
		var entry:Dictionary=members[i]
		if entry.get("faint",false): rocks.update_projection(entry,false)
		if entry.direction.dot(forward)<.45: continue
		var spot:=place(entry)
		if spot.is_empty() or not Frame.area().has_point(spot[0]): continue
		candidates.append([spot[1]+(1000. if entry==current else 0.),entry])
	candidates.sort_custom(func(a,b): return a[0]>b[0])
	for row in candidates.slice(0,LIMIT): in_view.append(row[1])

func describe():
	if family<0: return
	var total:String=game.state.bodies[family]
	var here:=in_view.size()
	var seen:="%s sous tes yeux" % (str(here) if here<LIMIT else "plus de %d" % LIMIT) if here>0 else ("Tab pour les trouver" if game.gaze.steering else "les flèches les montrent")
	fit_line(banner_note,"%s dans cet univers   ·   %s" % [amount(total),seen],286.,14)

# Passe au suivant et tourne la tête vers lui.
func step(direction:int):
	collect()
	if members.is_empty(): return
	if game.space.observing:
		game.observatory.cycle(direction)
		return
	var candidates:Array=[]
	for i in mini(members.size(),3000):
		var entry:Dictionary=members[i]
		var heading:=rad_to_deg(atan2(entry.direction.x,-entry.direction.z))
		if game.space.through_glass(entry.direction): candidates.append([wrapf(heading-game.space.yaw,-180.,180.),entry])
	if candidates.is_empty():
		game.announce("Aucune vue depuis cette fenêtre","La coque les cache d’ici. Change de pôle ou ouvre l’Observatoire avec O.")
		return
	candidates.sort_custom(func(a,b): return a[0]<b[0])
	var at:=-1
	for i in candidates.size():
		if candidates[i][1]==current: at=i
	if at<0:
		# Premier appui : le plus proche du regard.
		at=0
		for i in candidates.size():
			if absf(candidates[i][0])<absf(candidates[at][0]): at=i
	else: at=posmod(at+direction,candidates.size())
	current=candidates[at][1]
	game.space.look_at_sky(current.direction)
	view_wait=0.

func _process(dt):
	clock+=dt
	banner.visible=family>=0 and game.dialog=="" and not game.intro and not (game.alert!=null and game.alert.banner.visible)
	if family>=0:
		member_wait-=dt
		view_wait-=dt
		if member_wait<=0.:
			member_wait=1.
			collect()
		if view_wait<=0.:
			view_wait=.35
			survey()
			describe()
	for salvo in salvos.duplicate():
		var last:Dictionary=salvo.entries[-1]
		if salvo.since<0. and last.get("arrived",false): salvo.since=0.
		if salvo.since>=0.:
			salvo.since+=dt
			if salvo.since>HOLD: salvos.erase(salvo)
	for item in glints.duplicate():
		item.age+=dt
		if item.age>1.3: glints.erase(item)
	if game.dialog!="observe": pointed={}
	var active:=not pointed.is_empty() or family>=0 or not salvos.is_empty() or not glints.is_empty()
	if active or busy: queue_redraw()
	busy=active

func ring(center:Vector2,radius:float,color:Color,width:=2.):
	draw_arc(center,radius,0.,TAU,mini(72,16+int(radius)),color,width,true)

# Quatre arcs qui tournent lentement : le repère ne se confond pas avec un anneau.
func bracket(center:Vector2,radius:float,color:Color,width:=2.4,turn:=0.):
	for i in 4: draw_arc(center,radius,turn+i*PI/2.+.28,turn+(i+1)*PI/2.-.28,14,color,width,true)

func tag(center:Vector2,radius:float,title:String,note:String,color:Color,alpha:float):
	var width:=maxf(heavy.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x,regular.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)+30.
	var right:=center.x+radius+36.+width<1420.
	var corner:=Vector2(center.x+radius+30. if right else center.x-radius-30.-width,clampf(center.y-radius-40.,118.,640.))
	# Laisse libres les panneaux du haut de l'écran.
	if corner.x+width>1034.: corner.y=maxf(corner.y,188.)
	elif corner.x<350.: corner.y=maxf(corner.y,game.tally.lowest())
	var anchor:=Vector2(corner.x if right else corner.x+width,corner.y+25.)
	draw_line(center+(anchor-center).normalized()*(radius+3.),anchor,Color(color,alpha*.8),1.6,true)
	draw_style_box(box(Color(BG,.93*alpha),Color(color,alpha),11),Rect2(corner,Vector2(width,50)))
	draw_string(heavy,corner+Vector2(15,22),title,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color(WHITE,alpha))
	draw_string(regular,corner+Vector2(15,41),note,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color(color.lightened(.15),alpha))

# Loupe : l'astre désigné est trop petit à l'œil nu, on le montre agrandi.
func magnify(center:Vector2,reach:float,title:String,note:String):
	var side:=1. if center.x<1040. else -1.
	var middle:=Vector2(center.x+side*(reach+128.),clampf(center.y-96.,196.,560.))
	var toward:=(middle-center).normalized()
	var across:=toward.orthogonal()
	for edge in [-1.,1.]: draw_line(center+across*edge*reach*.8,middle+across*edge*62.,Color(SAND,.75),1.5,true)
	draw_circle(middle,70.,Color(BG,.95),true,-1.,true)
	lens.position=middle-Vector2(66,66)
	lens.show()
	var width:=maxf(heavy.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x,regular.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)+30.
	var corner:=Vector2(clampf(middle.x-width*.5,16.,1424.-width),middle.y+76.)
	draw_style_box(box(Color(BG,.93),SAND,11),Rect2(corner,Vector2(width,50)))
	draw_string(heavy,corner+Vector2(15,22),title,HORIZONTAL_ALIGNMENT_LEFT,-1,17,WHITE)
	draw_string(regular,corner+Vector2(15,41),note,HORIZONTAL_ALIGNMENT_LEFT,-1,14,SAND)

func title_of(entry:Dictionary)->String:
	return entry.landmark if entry.get("landmark","")!="" else C.NAMES[entry.kind]

func _draw():
	lens.hide()
	if game==null or game.intro or not (game.dialog in ["","observe"]): return
	if game.dialog=="observe" and is_instance_valid(game.observatory) and is_instance_valid(game.observatory.stage): return
	if not pointed.is_empty() and game.dialog=="observe" and game.observatory.backdrop.get("direction",Vector3.ZERO)!=pointed.direction:
		var ray:Vector3=game.space.camera.global_basis.inverse()*game.space.rocks.horizon.heading_of(pointed)
		if ray.z<-.05:
			var focal:=440./tan(deg_to_rad(game.space.camera.fov*.5))
			var center:=Vector2(720.+ray.x*focal/-ray.z,440.-ray.y*focal/-ray.z)
			var reach:float=clampf(pointed.size*focal*.40,13.,300.)
			if not Rect2(-Frame.side,60,1440+2*Frame.side,560).has_point(center): return draw_marks()
			bracket(center,reach,Color(SAGE,.85),2.2,clock*.25)
			var width:=heavy.get_string_size(C.NAMES[pointed.kind],HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+24.
			var corner:=Vector2(clampf(center.x-width*.5,12.,1428.-width),clampf(center.y+reach+10.,112.,566.))
			draw_style_box(box(Color(BG,.93),Color(SAGE,.8),9),Rect2(corner,Vector2(width,28)))
			draw_string(heavy,corner+Vector2(12,19),C.NAMES[pointed.kind],HORIZONTAL_ALIGNMENT_LEFT,-1,15,WHITE)
	draw_marks()

func draw_marks():
	for item in glints:
		var spot:=place(item.entry)
		if spot.is_empty(): continue
		var t:float=item.age/1.3
		ring(spot[0],spot[1]+4.+22.*(1.-pow(1.-t,2.)),Color(game.space.rocks.launch_tint(item.entry.kind),.85*(1.-t)),1.8)
	if family>=0:
		var pulse:=.72+.20*sin(clock*3.2)
		for entry in in_view:
			if entry==current and not game.space.observing: continue
			var spot:=place(entry)
			if spot.is_empty(): continue
			# Un halo de la couleur de la famille rend visibles les plus lointains.
			if spot[1]<9.:
				var tint:Color=game.space.rocks.launch_tint(family).lightened(.25)
				for layer in 4: draw_circle(spot[0],3.+layer*3.4,Color(tint,.26*pulse),true,-1.,true)
			bracket(spot[0],maxf(12.,spot[1]+7.),Color(SAGE,pulse if in_view.size()<60 else pulse*.7),2.2,clock*.25)
		if not current.is_empty() and not game.space.observing:
			var spot:=place(current)
			if not spot.is_empty():
				var reach:=maxf(15.,spot[1]+12.)
				bracket(spot[0],reach,SAND,3.,-clock*.4)
				var note:="À %s   ·   Ø %s" % [Astro.length_text(current.distance_m),Astro.length_text(current.diameter_m)]
				if spot[1]<48.: magnify(spot[0],reach,title_of(current),note)
				else: tag(spot[0],reach,title_of(current),note,SAND,1.)
	for salvo in salvos: draw_salvo(salvo)

func draw_salvo(salvo:Dictionary):
	var tint:Color=game.space.rocks.launch_tint(salvo.kind)
	var fade:float=1. if salvo.since<0. else clampf((HOLD-salvo.since)/1.6,0.,1.)
	var labelled:=false
	for entry in salvo.entries:
		var event:bool=salvo.has("title")
		if not event and not entry.get("arrived",false): continue
		var spot:=place(entry)
		if event and (spot.is_empty() or not Rect2(60,110,1320,600).has_point(spot[0])):
			beacon(salvo,entry,tint.lightened(.25),fade)
			continue
		if spot.is_empty(): continue
		var t:float=1.5+salvo.since if event else entry.age-Launcher.TRANSFER_TIME
		var center:Vector2=spot[0]
		if t<1.5:
			# Éclat d'arrivée : une seule onde et un cœur lumineux.
			var u:=clampf(t/.6,0.,1.)
			if u>0. and u<1.: ring(center,16.+120.*(1.-pow(1.-u,2.4)),Color(tint.lightened(.25),(1.-u)*.7),2.6*(1.-u)+.8)
			var heart:=1.-clampf(t/.5,0.,1.)
			for layer in 5: draw_circle(center,(10.+layer*13.)*(.6+heart),Color(tint.lightened(.5),.16*heart),true,-1.,true)
		var radius:=maxf(13.,spot[1]+9.)
		if event: radius=maxf(radius,game.space.rocks.stellar_show.span(entry)*.49*440./tan(deg_to_rad(game.space.camera.fov*.5))/maxf(1.,entry.render_depth)+8.)
		# Seuls le premier et le dernier astre d'une salve gardent un cercle.
		if event or is_same(entry,salvo.entries[0]) or is_same(entry,salvo.entries[-1]): bracket(center,radius,Color(tint.lightened(.2),fade*clampf((t-.3)*3.,0.,1.)*(.95 if salvo.entries.size()<20 else .6)),2.4,clock*.5)
		if not labelled and t>.35 and Rect2(60,110,1320,600).has_point(center):
			labelled=true
			var title:=title_of(entry) if entry.get("landmark","")!="" and salvo.quantity=="1" else "+"+counted(salvo.quantity,salvo.kind)
			if event: tag(center,radius,salvo.title,salvo.note,tint.lightened(.25),fade)
			else: tag(center,radius,title,"Nouveau dans ton ciel   ·   à "+Astro.length_text(entry.distance_m),tint.lightened(.25),fade*clampf((t-.35)*3.,0.,1.))

func covers(point:Vector2)->bool:
	return banner.visible and Rect2(banner.position-Vector2(5,5),banner.size+Vector2(10,10)).has_point(point)
