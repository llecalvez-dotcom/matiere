extends Node3D
## Le bureau du laboratoire : chaque étude possible est une vraie feuille de papier.
## On la survole, on la déplace, on la prend en main, on éparpille ou on range le tas.
## Une feuille choisie part dans un cadre au fond du bureau, où un faisceau la lit.
const Memo=preload("memo.gd")
const PAPER:=Vector2(.21,.273)
const TOP:=-.7185             # Dessus du plan de travail.
const AREA:=Rect2(-.485,.250,.97,.225) # Où peut se poser le milieu d'une feuille.
const PILE:=Vector2(0.,.36)
const STEP:=.0011            # Épaisseur entre deux feuilles.
const LEAN:=1.00             # Inclinaison des cadres d'étude.
const BAY_SCALE:=.80
var space:Node3D
var sheets:={}               # clé -> feuille
var bays:Array=[]
var order:Array=[]           # Ordre des études proposées.
var tidy:=true
var last:Array=[]
var fresh:=true              # Le tas s'étale tout seul la première fois qu'on se penche.
var hand:=""                 # Feuille tenue devant les yeux.
var carried:=""              # Feuille qu'on déplace.
var hovered:=""
var grip:=Vector2.ZERO
var under:=Vector3.ZERO
var clock:=0.
var awake:=2.               # Secondes de mouvement restantes : un bureau immobile ne coûte rien.
var queue:Array=[]
var press:SubViewport
var pressing:={}
var fine:SubViewport         # Impression fine de la feuille en main.
var fine_for:=""
var grid:PlaneMesh
var shade:PlaneMesh

func build(owner_space:Node3D):
	space=owner_space
	grid=PlaneMesh.new()
	grid.size=PAPER
	grid.subdivide_width=10
	grid.subdivide_depth=12
	shade=PlaneMesh.new()
	shade.size=PAPER*1.6

# ---- Cadres d'étude ----

func bay_place(i:int)->Vector3:
	return Vector3((i-(bays.size()-1)*.5)*.225,TOP+.022+PAPER.y*BAY_SCALE*.5*sin(LEAN),.006)

func set_bays(count:int):
	if bays.size()==count: return
	for bay in bays: bay.node.queue_free()
	bays.clear()
	for i in count: bays.append({})
	for i in count:
		var node:=Node3D.new()
		add_child(node)
		var at:=bay_place(i)
		node.position=Vector3(at.x,TOP,at.z)
		space.box(node,Vector3(0,.011,.022),Vector3(.198,.022,.166),"@email",.008)
		var back:=Node3D.new()
		node.add_child(back)
		back.position=Vector3(0,at.y-TOP,0)
		back.rotation.x=LEAN
		var slate:MeshInstance3D=space.box(back,Vector3(0,-.007,0),Vector3(PAPER.x*BAY_SCALE+.016,.008,PAPER.y*BAY_SCALE+.016),"@ecran",.006)
		slate.name="Ardoise"
		var line:MeshInstance3D=space.box(node,Vector3(0,.0225,.0965),Vector3(.168,.003,.0045),"#6fae7f",.001)
		var words:Label3D=space.print_on(node,Vector3(0,.0232,.0795),"",.0165,"7d8a82")
		words.rotation.x=-PI*.5
		bays[i]={"node":node,"line":line,"words":words,"key":""}

# ---- Contenu ----

## options : [{key, tag, title, body, plate, facts, cost, time, ready, goal}] ; places : [{key, done, progress, note}]
func sync(options:Array,places:Array):
	var print_of:=[options.map(func(item): return [item.key,item.cost,item.time,item.ready,item.goal]),places.map(func(item): return [item.key,item.done])]
	if print_of!=last: awake=2.
	last=print_of
	set_bays(places.size())
	order=options.map(func(item): return item.key)
	var kept:={}
	for item in options:
		kept[item.key]=true
		var sheet:Dictionary=sheets.get(item.key,{})
		if sheet.is_empty(): sheet=add_sheet(item)
		elif sheet.spec.cost!=item.cost or sheet.spec.time!=item.time or sheet.spec.title!=item.title: reprint(sheet,item)
		if sheet.place=="bay": # Retirée de son cadre : elle revient sur le bureau.
			sheet.place="desk"
			sheet.stamp.hide()
			raise(sheet)
		sheet.ready=item.ready
		sheet.pin.visible=item.goal
	for i in places.size():
		var place:Dictionary=places[i]
		var bay:Dictionary=bays[i]
		bay.key=place.key
		bay.words.text=place.note
		bay.words.modulate=Color("3f4b44") if place.key!="" else Color("8d9791")
		bay.line.visible=place.key!=""
		bay.line.scale.x=clampf(place.progress,.001,1.)
		bay.line.position.x=-.084*(1.-bay.line.scale.x)
		if place.key=="": continue
		kept[place.key]=true
		var sheet:Dictionary=sheets.get(place.key,{})
		if sheet.is_empty(): sheet=add_sheet(place.spec)
		if sheet.place!="bay" and hand==place.key: hand=""
		if carried==place.key: carried=""
		sheet.place="bay"
		sheet.bay=i
		sheet.progress=place.progress
		sheet.done=place.done
		sheet.ready=false
		sheet.pin.hide()
		sheet.stamp.visible=place.done
	for key in sheets.keys():
		if kept.has(key): continue
		if hand==key: hand=""
		if carried==key: carried=""
		sheets[key].place="gone"

func add_sheet(spec:Dictionary)->Dictionary:
	var node:=MeshInstance3D.new()
	node.mesh=grid
	node.set_meta("matter",true)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var skin:=ShaderMaterial.new()
	skin.shader=preload("paper.gdshader")
	node.material_override=skin
	add_child(node)
	var dark:=MeshInstance3D.new()
	dark.mesh=shade
	dark.set_meta("matter",true)
	dark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dark.material_override=ShaderMaterial.new()
	dark.material_override.shader=preload("paper_shadow.gdshader")
	add_child(dark)
	# Punaise de la feuille suivie.
	var pin:Node3D=space.ball(node,Vector3(0,.006,-PAPER.y*.5+.012),.0062,"@laque")
	pin.hide()
	var stamp:Label3D=space.print_on(node,Vector3(0,.0030,-.020),"ÉTUDIÉ",.034,"2f7a4a")
	stamp.rotation=Vector3(-PI*.5,.22,0.)
	stamp.outline_size=16
	stamp.outline_modulate=Color(Memo.PAPER,.85)
	stamp.hide()
	var rank:=0
	for other in sheets.values(): rank=maxi(rank,other.rank+1)
	var spot:=PILE+Vector2(randf_range(-.004,.004),randf_range(-.004,.004)) if tidy else free_spot()
	var sheet:={"key":spec.key,"spec":spec,"node":node,"skin":skin,"dark":dark,"pin":pin,"stamp":stamp,"place":"desk","bay":-1,"rank":rank,"at":spot,"angle":randf_range(-.03,.03) if tidy else randf_range(-.09,.09),
		"pos":Vector3(spot.x,TOP+rank*STEP+(.16 if space.leaning() else 0.),spot.y),"turn":Quaternion.IDENTITY,"size":1.,"wait":0.,"speed":Vector3.ZERO,"curl":0.,"held":0.,"ready":false,"mark":0.,"progress":0.,"done":false,"printed":false}
	node.position=sheet.pos
	dark.position=Vector3(spot.x,TOP+(rank+.5)*STEP,spot.y)
	sheets[spec.key]=sheet
	queue.append(spec.key)
	return sheet

func reprint(sheet:Dictionary,spec:Dictionary):
	sheet.spec=spec
	if not queue.has(spec.key): queue.append(spec.key)
	if fine_for==spec.key: fine_for=""

## Une page est composée hors de l'écran, puis gardée en image : une à la fois, sans à-coup.
func print_next():
	if not pressing.is_empty():
		pressing.left-=1
		if pressing.left>0: return
		var image:Image=press.get_texture().get_image()
		if image!=null and sheets.has(pressing.key):
			image.convert(Image.FORMAT_RGB8)
			image.generate_mipmaps()
			var sheet:Dictionary=sheets[pressing.key]
			sheet.look=ImageTexture.create_from_image(image)
			sheet.printed=true
			if fine_for!=pressing.key: wear(sheet,sheet.look)
		press.queue_free()
		press=null
		pressing={}
		return
	while not queue.is_empty() and not sheets.has(queue[0]): queue.pop_front()
	if queue.is_empty(): return
	var key:String=queue.pop_front()
	press=stage(sheets[key].spec,.85)
	pressing={"key":key,"left":3}

func stage(spec:Dictionary,definition:float)->SubViewport:
	var view:=SubViewport.new()
	view.size=Vector2i(Memo.PAGE*definition)
	view.size_2d_override=Vector2i(Memo.PAGE)
	view.size_2d_override_stretch=true
	view.disable_3d=true
	view.gui_disable_input=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(view)
	var page:=Memo.new()
	view.add_child(page)
	page.size=Memo.PAGE
	page.compose(spec)
	return view

func wear(sheet:Dictionary,look:Texture2D):
	sheet.skin.set_shader_parameter("ink",look)
	sheet.skin.set_shader_parameter("printed",look!=null)

# ---- Gestes ----

func on_desk()->Array:
	return order.filter(func(key): return sheets.has(key) and sheets[key].place=="desk").map(func(key): return sheets[key])

func raise(sheet:Dictionary):
	var top:=0
	for other in sheets.values(): top=maxi(top,other.rank)
	sheet.rank=top+1
	var ranks:=sheets.values()
	ranks.sort_custom(func(a,b): return a.rank<b.rank)
	for i in ranks.size(): ranks[i].rank=i

## Étale toutes les feuilles, titres visibles, comme on les étalerait à la main.
func scatter():
	tidy=false
	fresh=false
	put_back()
	var list:=on_desk()
	if list.is_empty(): return
	var rows:=1 if list.size()<=6 else 2 if list.size()<=12 else 3 if list.size()<=21 else 4
	var columns:=ceili(float(list.size())/rows)
	var gap:=Vector2(minf(.255,AREA.size.x/maxf(1.,columns-1)),0. if rows==1 else minf(.25,AREA.size.y/(rows-1)))
	for i in list.size():
		var row:=floori(float(i)/columns)
		var in_row:=mini(columns,list.size()-row*columns)
		var x:=(i%columns-(in_row-1)*.5)*gap.x
		var z:=AREA.get_center().y+(row-(rows-1)*.5)*gap.y
		list[i].at=(Vector2(x,z)+Vector2(randf_range(-.010,.010),randf_range(-.010,.010)))
		list[i].angle=randf_range(-.085,.085)
		list[i].rank=i
		list[i].wait=i*.028

## Rassemble tout en un tas bien droit. La molette fait défiler le tas.
func gather():
	tidy=true
	fresh=false
	put_back()
	var list:=on_desk()
	for i in list.size():
		list[i].at=PILE+Vector2(randf_range(-.003,.003),randf_range(-.003,.003))
		list[i].angle=randf_range(-.018,.018)
		list[i].rank=list.size()-1-i
		list[i].wait=(list.size()-1-i)*.020

func free_spot()->Vector2:
	var best:=AREA.get_center()
	var room:=-1.
	for i in 24:
		var spot:=AREA.position+Vector2(randf(),randf())*AREA.size
		var near:=9.
		for other in on_desk(): near=minf(near,spot.distance_to(other.at))
		if near>room:
			room=near
			best=spot
	return best

func take(key:String):
	if not sheets.has(key): return
	put_back()
	hand=key
	carried=""
	hovered=""

func put_back():
	if hand!="" and sheets.has(hand) and sheets[hand].place=="desk": raise(sheets[hand])
	hand=""

## Feuille visée par un rayon du monde.
func at(origin:Vector3,ray:Vector3)->String:
	var best:=""
	var near:=INF
	for sheet in sheets.values():
		if sheet.place=="gone" or sheet.key==carried: continue
		var frame:Transform3D=(global_transform*Transform3D(Basis(sheet.turn),sheet.pos)).affine_inverse()
		var a:=frame*origin
		var b:=frame.basis*ray
		if absf(b.y)<.00001: continue
		var t:=-a.y/b.y
		if t<=0. or t>=near: continue
		var p:=a+b*t
		if absf(p.x)<PAPER.x*.5*sheet.size and absf(p.z)<PAPER.y*.5*sheet.size:
			near=t
			best=sheet.key
	return best

## Cadre d'étude visé par un rayon, ou -1.
func bay_at(origin:Vector3,ray:Vector3)->int:
	var a:=to_local(origin)
	var b:=global_transform.basis.inverse()*ray
	for i in bays.size():
		var frame:=Transform3D(Basis(Vector3.RIGHT,LEAN),bay_place(i)).affine_inverse()
		var o:=frame*a
		var d:=frame.basis*b
		if absf(d.y)<.00001: continue
		var p:=o-d*(o.y/d.y)
		if absf(p.x)<PAPER.x*.5 and absf(p.z)<PAPER.y*.56: return i
	return -1

func spot_under(origin:Vector3,ray:Vector3,height:=0.)->Vector3:
	var a:=to_local(origin)
	var b:=global_transform.basis.inverse()*ray
	if b.y>-.00001: return Vector3.INF
	return a+b*((TOP+height-a.y)/b.y)

func grab(key:String,origin:Vector3,ray:Vector3):
	if not sheets.has(key) or sheets[key].place!="desk": return
	var spot:=spot_under(origin,ray)
	if spot==Vector3.INF: return
	carried=key
	hovered=""
	grip=sheets[key].at-Vector2(spot.x,spot.z)
	raise(sheets[key])
	tidy=false

func drag(origin:Vector3,ray:Vector3):
	var spot:=spot_under(origin,ray)
	if carried=="" or spot==Vector3.INF: return
	sheets[carried].at=Vector2(clampf(spot.x+grip.x,-.66,.66),clampf(spot.z+grip.y,-.02,.54))

func drop():
	if carried=="": return
	var sheet:Dictionary=sheets[carried]
	sheet.at=sheet.at.clamp(AREA.position,AREA.end)
	carried=""

# ---- Mouvement ----

func _process(dt):
	if space==null or space.observing: return
	clock+=dt
	print_next()
	if space.leaning() or space.desk_blend>0. or not queue.is_empty() or not pressing.is_empty(): awake=2.
	awake-=dt
	if awake<=0. and fine_for==hand:
		for sheet in sheets.values():
			if sheet.place=="bay": sheet.skin.set_shader_parameter("scan",sheet.progress if not sheet.done else -1.)
		return
	var eye:Transform3D=global_transform.affine_inverse()*space.camera.global_transform
	if fine_for!=hand:
		if fine!=null: fine.queue_free()
		fine=null
		if fine_for!="" and sheets.has(fine_for): wear(sheets[fine_for],sheets[fine_for].get("look"))
		fine_for=hand
		if hand!="":
			fine=stage(sheets[hand].spec,clampf(space.get_viewport().get_visible_rect().size.y*space.get_window().content_scale_factor/880.*1.05,1.1,2.2) if space.is_inside_tree() else 1.2)
			fine.set_meta("left",3)
	elif fine!=null and int(fine.get_meta("left"))>0:
		fine.set_meta("left",int(fine.get_meta("left"))-1)
		if int(fine.get_meta("left"))==0:
			wear(sheets[hand],fine.get_texture())
			fine.render_target_update_mode=SubViewport.UPDATE_DISABLED
	for key in sheets.keys():
		var sheet:Dictionary=sheets[key]
		var goal:=Vector3(sheet.at.x,TOP+(sheet.rank+1)*STEP,sheet.at.y)
		var pose:=Quaternion(Vector3.UP,sheet.angle)
		var size:=1.
		var curl:=0.
		var light:=0.
		var pace:=9.
		if key==hand:
			# Devant les yeux, un peu au-dessus du milieu de l'image.
			var far:=PAPER.y/(.700*2.*tan(deg_to_rad(space.camera.fov*.5)))
			var high:=far*2.*tan(deg_to_rad(space.camera.fov*.5))*.079
			goal=eye*Vector3(.0010*sin(clock*.9),high+.0010*sin(clock*1.3),-far)
			pose=Quaternion(Basis(eye.basis.x,eye.basis.z,-eye.basis.y).orthonormalized())
			curl=.10
			light=1.
			pace=11.
		elif sheet.place=="bay" and sheet.bay<bays.size():
			goal=bay_place(sheet.bay)
			pose=Quaternion(Vector3.RIGHT,LEAN)
			size=BAY_SCALE
			light=.75 if sheet.done else .35
			pace=6.
		elif sheet.place=="gone":
			goal=Vector3(sheet.pos.x,TOP-.30,-.16)
			size=.2
			pace=7.
			if sheet.size<.25:
				for node in [sheet.node,sheet.dark]: node.queue_free()
				sheets.erase(key)
				continue
		elif key==carried:
			goal.y=TOP+.045
			curl=.7
			pace=20.
		elif key==hovered:
			goal.y+=.012
			curl=.55
		if sheet.wait>0.:
			sheet.wait-=dt
			goal=sheet.pos
			pose=sheet.turn
		var before:Vector3=sheet.pos
		var blend:=1.-exp(-dt*pace)
		# Une feuille qui voyage passe au-dessus des autres.
		var away:=Vector2(goal.x-before.x,goal.z-before.z).length()
		if key!=hand and key!=carried and sheet.place!="gone" and sheet.wait<=0.: goal.y+=minf(.16,away*.75)
		sheet.pos=before.lerp(goal,blend)
		sheet.turn=sheet.turn.slerp(pose,blend).normalized()
		sheet.size=lerpf(sheet.size,size,blend)
		sheet.speed=sheet.speed.lerp((sheet.pos-before)/maxf(dt,.001),1.-exp(-dt*12.))
		sheet.curl=lerpf(sheet.curl,curl+minf(.6,away*3.),1.-exp(-dt*9.))
		sheet.held=lerpf(sheet.held,light,blend)
		sheet.mark=lerpf(sheet.mark,1. if sheet.ready else 0.,1.-exp(-dt*6.))
		var tilt:=Quaternion.IDENTITY
		if key==carried: tilt=Quaternion.from_euler(Vector3(clampf(sheet.speed.z*.22,-.35,.35),0.,clampf(-sheet.speed.x*.22,-.35,.35)))
		sheet.node.transform=Transform3D(Basis(tilt*sheet.turn).scaled(Vector3.ONE*sheet.size),sheet.pos)
		var height:=maxf(0.,sheet.pos.y-TOP-(sheet.rank+1)*STEP)
		sheet.dark.visible=sheet.place=="desk" and key!=hand and height<.2
		sheet.dark.transform=Transform3D(Basis(Vector3.UP,sheet.angle),Vector3(sheet.pos.x+height*.35,TOP+(sheet.rank+.5)*STEP,sheet.pos.z+height*.25))
		for pair in [["curl",sheet.curl],["held",sheet.held],["ready",sheet.mark],["glow",1. if key==hovered else 0.],["sway",clampf(sheet.speed.y*.5,-1.,1.) if key!=hand else 0.],["scan",sheet.progress if sheet.place=="bay" and not sheet.done and key!=hand else -1.]]: sheet.skin.set_shader_parameter(pair[0],pair[1])
		sheet.dark.material_override.set_shader_parameter("height",height)
