extends Control
const Stellar=preload("stellar.gd")

# Original scientific plates, drawn at a stable scale for the book.
const DARK := Color("17211c")
const LINE := Color("86998c")
const LIGHT := Color("eef4ee")
const CYAN := Color("b9d6c0")
const GOLD := Color("e9be78")
const PALE := Color("c2d0c6")
var entry:Dictionary
var scene_source:Node3D
var viewport:SubViewport
var random:=RandomNumberGenerator.new()

func configure(data:Dictionary,source:Node3D):
	entry=data
	scene_source=source

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	if entry.art=="photo":
		var rect:=TextureRect.new()
		# Certains clichés gardent un filet blanc au bord : on le rogne.
		var picture:=AtlasTexture.new()
		picture.atlas=load(entry.photo)
		picture.region=Rect2(Vector2(3,3),picture.atlas.get_size()-Vector2(6,6))
		if entry.kind==9: picture.region=picture.region.grow(-picture.atlas.get_width()*.030) # La date du satellite.
		rect.texture=picture
		rect.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter=MOUSE_FILTER_IGNORE
		add_child(rect)
		queue_redraw()
	elif entry.get("phase",0)==2 and entry.kind==10: # Supernova, en expansion sous les yeux du lecteur.
		var viewer:SubViewportContainer=preload("close_observation.gd").new()
		add_child(viewer)
		viewer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		viewer.build(scene_source,10,2,0)
	elif entry.art=="celestial":
		viewport=SubViewport.new()
		viewport.size=Vector2i(640,350)
		viewport.own_world_3d=true
		viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		add_child(viewport)
		var stage:=Node3D.new()
		viewport.add_child(stage)
		var camera:=Camera3D.new()
		camera.position=Vector3(0.,0.,3.1)
		camera.fov=35.
		camera.current=true
		var environment:=Environment.new()
		environment.background_mode=Environment.BG_COLOR
		environment.background_color=DARK
		environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		environment.ambient_light_color=Color("d6dcd4")
		environment.ambient_light_energy=.55
		camera.environment=environment
		stage.add_child(camera)
		var phase:int=entry.get("phase",0)
		var kind:int=entry.kind
		if phase==3: kind=Stellar.remnant_kind(kind,0)
		elif phase==2 and kind!=7: kind=14
		var object:Node3D=scene_source.create_model(kind,kind!=13)
		if phase>0 and Stellar.is_star(kind): scene_source.set_stellar_parameter(object,"phase",float(phase))
		stage.add_child(object)
		object.scale=Vector3.ONE*1.65
		object.rotation=Vector3(.1,.30,-.12) if kind in [14,16,17] else Vector3(.26,.65,-.13)
		var lamp:=DirectionalLight3D.new()
		lamp.rotation_degrees=Vector3(-32,-26,0)
		lamp.light_energy=1.1
		stage.add_child(lamp)
		var rect:=TextureRect.new()
		rect.texture=viewport.get_texture()
		rect.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter=MOUSE_FILTER_IGNORE
		add_child(rect)
	else: queue_redraw()

func _draw():
	if entry.is_empty() or entry.art=="celestial": return
	if entry.art=="photo":
		draw_rect(Rect2(Vector2.ZERO,size),Color("090e10"))
		return
	draw_set_transform(Vector2.ZERO,0.,size/Vector2(640.,350.))
	draw_rect(Rect2(0,0,640,350),DARK)
	for i in range(24,640,40): draw_line(Vector2(i,0),Vector2(i,350),Color(.34,.42,.37,.09),1.)
	for i in range(15,350,40): draw_line(Vector2(0,i),Vector2(640,i),Color(.34,.42,.37,.09),1.)
	random.seed=193+int(entry.kind)*97
	match entry.art:
		"atom","isotopes","molecule","charge","reaction","fusion": particles()
		"capture","condensation","gas","pressure","mineral","comet","moon": matter()
		"network","flow": network()
		"radiation","stars","starbirth","lifecycle","compact","accretion","orbit","nebula","cluster","galaxy","scale": astronomy()
		_: network()

func line(a:Vector2,b:Vector2,col:=LINE,width:=2.):
	draw_line(a,b,col,width,true)

func dot(p:Vector2,r:float,col:=LIGHT):
	draw_circle(p,r,col,true,-1.,true)

func arrow(a:Vector2,b:Vector2,col:=CYAN):
	line(a,b,col,2.4)
	var d:Vector2=(a-b).normalized()
	line(b,b+d.rotated(.5)*13.,col,2.4)
	line(b,b+d.rotated(-.5)*13.,col,2.4)

func orb(center:Vector2,r:float,col:Color):
	for j in range(18,0,-1):
		var ratio:=float(j)/18.
		dot(center+Vector2(-1.,1.)*(1.-ratio)*r*.23,r*ratio,col.lerp(Color.WHITE,(1.-ratio)*.57))
	draw_arc(center,r,0.,TAU,90,Color(col,.7),1.2,true)

func ring(center:Vector2,r:float,color:=LINE):
	draw_arc(center,r,0.,TAU,100,color,1.3,true)

func text_at(p:Vector2,value:String,color:=PALE):
	draw_string(preload("folio.gd").slanted if preload("folio.gd").slanted!=null else ThemeDB.fallback_font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,23,color)

func atom_at(center:Vector2,nuclei:int,electrons:int,r:float):
	for j in 3:
		var pts:=PackedVector2Array()
		for i in 73:
			var a:=i*TAU/72.
			pts.append(center+Vector2(cos(a)*r,sin(a)*r*.37).rotated(j*PI/3.))
		draw_polyline(pts,LINE,1.4,true)
	for j in nuclei:
		var a:=j*2.39
		orb(center+Vector2.from_angle(a)*minf(r*.24,j*5.),r*.15,GOLD if j==0 else PALE)
	for j in electrons:
		orb(center+Vector2.from_angle(j*TAU/maxi(1,electrons)+.65)*r*.8,r*.065,CYAN)

func particles():
	match entry.art:
		"atom":
			atom_at(Vector2(320,170),1,1,112.)
			text_at(Vector2(44,297),"Noyau chargé +",GOLD)
			text_at(Vector2(451,297),"Électron −",CYAN)
		"isotopes":
			for i in 3:
				atom_at(Vector2(125+i*195,168),1+i,1,64.)
				text_at(Vector2(105+i*195,280),"H-"+str(i+1))
		"molecule":
			var center:=Vector2(320,158)
			for side in [-1,1]:
				var p:=center+Vector2(side*87,76.)
				line(center,p,LINE,17.)
				orb(p,40.,PALE)
			orb(center,67.,GOLD)
			text_at(Vector2(282,298),"H₂O",LIGHT)
		"charge":
			for i in 2:
				atom_at(Vector2(180+i*280,170),3-i,3-i,92.)
				text_at(Vector2(143+i*280,298),"Charge 0")
		"reaction","fusion":
			atom_at(Vector2(120,174),2,1,53.)
			atom_at(Vector2(255,174),3,1,53.)
			arrow(Vector2(330,174),Vector2(414,174))
			atom_at(Vector2(507,174),4,2,70.)
			text_at(Vector2(309,214),"Transformation")

func matter():
	match entry.art:
		"capture","gas","condensation","pressure":
			for i in 90:
				var p:=Vector2(random.randf_range(42.,286.),random.randf_range(54.,290.))
				dot(p,random.randf_range(1.3,4.),Color(PALE,random.randf_range(.45,.94)))
			arrow(Vector2(298,175),Vector2(384,175))
			var tight:bool=entry.art in ["condensation","pressure"]
			draw_rect(Rect2(408,87,169,174),Color("1f2f27"),true)
			draw_rect(Rect2(408,87,169,174),LINE,false,2.)
			for y in 8:
				for x in 8:
					var dis:=4. if tight else 12.
					dot(Vector2(492,175)+Vector2(x-3.5,y-3.5)*dis,3.,CYAN)
			text_at(Vector2(65,321),"Matière dispersée")
			text_at(Vector2(416,321),"Matière rassemblée")
		"mineral","moon","comet":
			var points:=PackedVector2Array()
			for i in 13:
				var a:=i*TAU/12.
				points.append(Vector2(171,170)+Vector2.from_angle(a)*(91.+random.randf_range(-18.,21.)))
			draw_colored_polygon(points,Color("606c64"))
			for j in 18:
				var p:=Vector2(171,170)+Vector2.from_angle(random.randf()*TAU)*random.randf_range(0.,66.)
				dot(p,random.randf_range(3.,11.),PALE if j%3==0 else Color("3e4c44"))
			arrow(Vector2(280,170),Vector2(370,170))
			for j in 3:
				var c:=Vector2(445+j*59,180.+sin(float(j))*34.)
				orb(c,19.+j*4.,[GOLD,CYAN,PALE][j])
			text_at(Vector2(93,302),"Échantillon")
			text_at(Vector2(398,302),"Composants")

func network():
	var centers:=[Vector2(91,173),Vector2(244,111),Vector2(244,235),Vector2(394,173),Vector2(548,173)]
	if entry.art=="flow": centers=[Vector2(92,173),Vector2(203,173),Vector2(316,173),Vector2(430,173),Vector2(546,173)]
	var links:=[[0,1],[0,2],[1,3],[2,3],[3,4]] if entry.art=="network" else [[0,1],[1,2],[2,3],[3,4]]
	for pair in links: arrow(centers[pair[0]],centers[pair[1]],LINE)
	for i in centers.size():
		var p:Vector2=centers[i]
		var col:=CYAN if i==4 else PALE
		draw_rect(Rect2(p-Vector2(34,28),Vector2(68,56)),Color("2d3e35"))
		draw_rect(Rect2(p-Vector2(34,28),Vector2(68,56)),col,false,2.)
		for j in 3: line(p+Vector2(-20,j*11-10),p+Vector2(20,j*11-10),col,2.)
	text_at(Vector2(40,310),"Entrées")
	text_at(Vector2(510,310),"Sortie")

func astronomy():
	var art:String=entry.art
	match art:
		"radiation":
			orb(Vector2(136,169),87.,GOLD)
			for j in 7:
				var y:=92.+j*26.
				arrow(Vector2(233,y),Vector2(445,y),GOLD)
			draw_rect(Rect2(449,65,136,208),Color("3f5a4b"))
			for i in 4: line(Vector2(449+i*34,65),Vector2(449+i*34,273),PALE,1.)
			for i in 6: line(Vector2(449,65+i*35),Vector2(585,65+i*35),PALE,1.)
			text_at(Vector2(84,321),"Étoile")
			text_at(Vector2(453,321),"Récepteur")
		"starbirth":
			for i in 240:
				var p:=Vector2(184,173)+Vector2.from_angle(random.randf()*TAU)*sqrt(random.randf())*116.
				dot(p,random.randf_range(1.,4.),CYAN.lerp(GOLD,random.randf()*.42))
			for i in 6:
				var a:=i*TAU/6.
				arrow(Vector2(184,173)+Vector2.from_angle(a)*131.,Vector2(184,173)+Vector2.from_angle(a)*35.)
			arrow(Vector2(325,173),Vector2(411,173))
			orb(Vector2(503,173),66.,GOLD)
			text_at(Vector2(47,310),"Nuage en contraction")
			text_at(Vector2(445,310),"Protoétoile")
		"compact":
			orb(Vector2(160,168),101.,GOLD)
			arrow(Vector2(280,168),Vector2(380,168))
			orb(Vector2(472,168),30.,LIGHT)
			for j in 3: ring(Vector2(472,168),45.+j*13.,LINE)
			text_at(Vector2(80,309),"Étoile")
			text_at(Vector2(407,309),"Résidu compact")
		"orbit","accretion":
			var center:=Vector2(320,174)
			for j in 5: ring(center,44.+j*25.,LINE)
			for j in 65:
				var angle:=random.randf()*TAU
				var radius:=random.randf_range(55.,142.)
				dot(center+Vector2.from_angle(angle)*radius,random.randf_range(1.3,4.),CYAN)
			orb(center,34.,Color("09171c") if art=="accretion" else GOLD)
			arrow(Vector2(420,45),Vector2(369,123))
			text_at(Vector2(205,340),"Attraction gravitationnelle")
		"scale":
			atom_at(Vector2(89,170),2,2,43.)
			arrow(Vector2(144,170),Vector2(205,170))
			orb(Vector2(267,170),48.,GOLD)
			arrow(Vector2(323,170),Vector2(386,170))
			for i in 170:
				var radius:=sqrt(random.randf())*96.
				var a:=i%3*TAU/3.+radius*.07+random.randfn()*.3
				dot(Vector2(500,170)+Vector2(cos(a)*radius,sin(a)*radius*.48),random.randf_range(.8,2.4),CYAN.lerp(GOLD,random.randf()))
			text_at(Vector2(66,282),"Atome")
			text_at(Vector2(242,282),"Étoile")
			text_at(Vector2(469,282),"Galaxie")
		"nebula":
			for j in 500:
				var a:=random.randf()*TAU
				var radius:=random.randf_range(46.,145.)+22.*sin(a*3.)
				var p:=Vector2(320,173)+Vector2(cos(a)*radius*1.65,sin(a)*radius*.74)
				dot(p,random.randf_range(1.3,4.),Color(CYAN.lerp(GOLD,random.randf()*.65),random.randf_range(.2,.8)))
			orb(Vector2(320,173),18.,LIGHT)
			text_at(Vector2(228,317),"Gaz et poussières")
		"cluster":
			for j in 10:
				var center:=Vector2(320,172)+Vector2(cos(j*2.39)*random.randf_range(38.,210.),sin(j*2.39)*random.randf_range(30.,115.))
				for i in 38:
					var a:=i*2.4
					var radius:=sqrt(float(i)/38.)*24.
					dot(center+Vector2(cos(a)*radius,sin(a)*radius*.65),random.randf_range(.8,2.1),CYAN.lerp(GOLD,random.randf()))
				orb(center,3.8,GOLD)
			text_at(Vector2(206,317),"Ensemble lié par la gravité")
		"stars","lifecycle":
			for i in 4:
				var x:=95.+i*150.
				var size_range:=[25.,48.,66.,38.]
				orb(Vector2(x,166),size_range[i],[Color("dc896b"),GOLD,LIGHT,Color("92bde3")][i])
				if i<3 and art!="stars": arrow(Vector2(x+size_range[i]+5.,166),Vector2(x+150.-size_range[i+1]-5.,166),LINE)
			text_at(Vector2(36,318),"Étapes ou échelles représentatives")
		_:
			for center in [Vector2(200,177),Vector2(438,177)] if art=="galaxy" else [Vector2(320,174)]:
				for i in 360:
					var radius:=sqrt(random.randf())*(100. if art=="galaxy" else 140.)
					var angle:=i%3*TAU/3.+radius*.060+random.randfn()*.30
					dot(center+Vector2(cos(angle)*radius,sin(angle)*radius*.55),random.randf_range(.7,2.8),CYAN.lerp(GOLD,random.randf()))
				orb(center,21. if art!="cluster" else 10.,GOLD)
