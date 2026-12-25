extends "res://interface.gd"
## Grand final : l'histoire de l'univers en sept tableaux, avec les quantités
## réellement envoyées par le joueur, puis un bilan. On peut tout passer, et
## l'univers reste ouvert ensuite.
signal ended

const C=preload("campaign.gd")
const Landmarks=preload("landmarks.gd")
const MUSIC=preload("res://finale_music.res")
# Titre, texte, durée. La musique est écrite sur ces durées (tools/finale_music.py).
const CHAPTERS:=[
	["Un atome","Au départ, un seul atome d’hydrogène, assemblé à la main.",9.],
	["Le Big Bang","Il y a 13,8 milliards d’années, tout l’univers visible tenait dans un volume minuscule. Il s’étend encore.",11.],
	["Les premières étoiles","Le gaz s’effondre sous son propre poids. Son cœur se comprime, chauffe, puis s’allume.",13.],
	["Supernova","Les étoiles les plus massives explosent. Elles dispersent l’oxygène et le silicium dont les planètes sont faites.",13.],
	["Des mondes","Autour des jeunes étoiles, la poussière s’assemble en roches, puis en planètes encore brûlantes.",15.],
	["Une galaxie","Des centaines de milliards d’étoiles tournent ensemble, retenues par la gravité et la matière noire.",13.],
	["Ton univers","Vue d’assez loin, la matière dessine une toile immense. Elle est faite de tout ce que tu as lancé.",18.]]
var game
var rocks
var view:=SubViewport.new()
var picture:=TextureRect.new()
var camera:=Camera3D.new()
var stages:Array[Node3D]=[]
var actors:Array=[]
var chapter:=-1
var clock:=0.
var warm:=0
var flash:ColorRect
var veil:ColorRect
var caption_box:Control
var heading:Label
var body:Label
var figure:Label
var dots:Array=[]
var controls:Control
var report:Panel
var music:AudioStreamPlayer
var finished:=false
var preparation:=0 # Durée de construction, en millisecondes.

func build(owner_game):
	stagehand(owner_game)
	controls=Control.new()
	controls.mouse_filter=MOUSE_FILTER_IGNORE
	put(self,controls,0,0,1440,880)
	for i in CHAPTERS.size(): dots.append(panel(controls,720.-CHAPTERS.size()*13.+i*26.,836,14,5,Color(1,1,1,.22),CLEAR,2))
	action(controls,"Passer",1190,812,96,42,finish,false,15)
	action(controls,"Suite",1296,812,112,42,next,true,15)
	label(controls,"Espace : suite   ·   Échap : passer",28,818,340,30,14,MUTED)
	music=AudioStreamPlayer.new()
	music.stream=MUSIC
	music.volume_db=-5.
	game.add_child(music)
	for i in CHAPTERS.size():
		var stage:=Node3D.new()
		view.add_child(stage)
		stages.append(stage)
		actors.append({})
	var began:=Time.get_ticks_msec()
	prepare()
	preparation=Time.get_ticks_msec()-began

## Caméra, image, voile et légendes : la scène commune aux films du jeu.
func stagehand(owner_game):
	game=owner_game
	rocks=game.space.rocks
	mouse_filter=MOUSE_FILTER_STOP
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(view)
	view.add_child(camera)
	camera.near=.02
	camera.far=400.
	camera.current=true
	var environment:=Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("020306")
	camera.environment=environment
	picture.texture=view.get_texture()
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter=MOUSE_FILTER_IGNORE
	put(self,picture,0,0,1440,880)
	Frame.cover(picture)
	fit()
	get_window().size_changed.connect(fit)
	veil=shade(Color("020306"))
	flash=shade(Color(1,1,1,0))
	caption_box=Control.new()
	caption_box.mouse_filter=MOUSE_FILTER_IGNORE
	put(self,caption_box,0,640,1440,200)
	# Un fondu sombre derrière le texte, qui reste lisible sur les images claires.
	var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([0.,.34,1.])
	ramp.colors=PackedColorArray([Color("02030600"),Color("020306a8"),Color("020306f0")])
	var fade:=GradientTexture2D.new()
	fade.gradient=ramp
	fade.fill_to=Vector2(0,1)
	var floor_shade:=TextureRect.new()
	floor_shade.texture=fade
	floor_shade.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	floor_shade.mouse_filter=MOUSE_FILTER_IGNORE
	put(caption_box,floor_shade,0,-60,1440,300)
	Frame.cover(floor_shade)
	heading=label(caption_box,"",120,20,1200,56,40,WHITE,true,1)
	body=label(caption_box,"",120,78,1200,30,19,Color("d8dfd9"),false,1)
	figure=label(caption_box,"",120,114,1200,32,20,SAND,true,1)

func shade(color:Color)->ColorRect:
	var sheet:=ColorRect.new()
	sheet.color=color
	sheet.mouse_filter=MOUSE_FILTER_IGNORE
	put(self,sheet,0,0,1440,880)
	return Frame.cover(sheet)

func fit():
	# La partie de la fenêtre réellement occupée par l'image.
	var shown:=get_viewport().get_visible_rect().size
	var window:=Vector2(get_window().size)
	window=shown*minf(window.x/shown.x,window.y/shown.y)
	var ratio:=minf(1.,1920./maxf(1.,window.x))
	view.size=Vector2i((window*ratio).max(Vector2(320,196)))

# ---- Construction des tableaux ----

func cloud(parent:Node3D,first:PackedVector3Array,second:PackedVector3Array,colors:PackedColorArray,sizes:PackedVector2Array)->ShaderMaterial:
	var custom:=PackedFloat32Array()
	custom.resize(second.size()*3)
	for i in second.size():
		custom[i*3]=second[i].x
		custom[i*3+1]=second[i].y
		custom[i*3+2]=second[i].z
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=first
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=sizes
	arrays[Mesh.ARRAY_CUSTOM0]=custom
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS,arrays,[],{},Mesh.ARRAY_CUSTOM_RGB_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.custom_aabb=AABB(-Vector3.ONE*200.,Vector3.ONE*400.)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override=rocks.shaded(preload("finale_points.gdshader"),{})
	parent.add_child(node)
	return node.material_override

func sprite(parent:Node3D,shader:Shader,values:Dictionary)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	node.mesh=quad
	node.material_override=rocks.shaded(shader,values)
	node.custom_aabb=AABB(-Vector3.ONE*3.,Vector3.ONE*6.)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func body_of(parent:Node3D,kind:int,slot:int,where:=Vector3.ZERO,extent:=1.)->Node3D:
	var model:Node3D=rocks.create_model(kind,false,true,slot)
	parent.add_child(model)
	model.position=where
	model.scale=Vector3.ONE*extent
	return model

func each_material(model:Node,key:String,value):
	for node in model.find_children("*","MeshInstance3D",true,false):
		if node.material_override is ShaderMaterial: node.material_override.set_shader_parameter(key,value)

func direction(random:RandomNumberGenerator)->Vector3:
	return Vector3(random.randfn(),random.randfn(),random.randfn()).normalized()

func make_burst(stage:Node3D,random:RandomNumberGenerator)->Dictionary:
	var first:=PackedVector3Array()
	var second:=PackedVector3Array()
	var colors:=PackedColorArray()
	var sizes:=PackedVector2Array()
	for i in 24000:
		var way:=direction(random)
		var reach:=pow(random.randf(),.45)
		# Quelques jets plus denses évitent une boule trop régulière.
		reach*=.55+.75*pow(absf(sin(way.x*3.1+1.)*cos(way.y*2.7)*sin(way.z*3.7+.6)),.35)
		first.append(way*reach*.02)
		second.append(way*reach*26.)
		var mist:=i%8==0 # Nappes de plasma entre les grains.
		colors.append(Color("8fb6ff").lerp(Color("ff7a3c"),clampf(1.25-reach*1.3+random.randf_range(-.25,.25),0.,1.))*Color(1,1,1,random.randf_range(.03,.085) if mist else random.randf_range(.35,1.)))
		sizes.append(Vector2(random.randf(),random.randf_range(500.,1100.) if mist else random.randf_range(16.,64.)*(3. if i%90==0 else 1.)))
	var burst:=cloud(stage,first,second,colors,sizes)
	return {"burst":burst,"glare":sprite(stage,preload("stellar_flash.gdshader"),{"strength":0.,"turn":.1})}

func prepare():
	var random:=RandomNumberGenerator.new()
	random.seed=2026
	# 0 · Atome : densité de présence de l'électron autour du proton.
	var first:=PackedVector3Array()
	var second:=PackedVector3Array()
	var colors:=PackedColorArray()
	var sizes:=PackedVector2Array()
	for i in 5200:
		var reach:=-.21*(log(1.-random.randf()*.996)+log(1.-random.randf()*.996)+log(1.-random.randf()*.996))
		first.append(direction(random)*reach*.95)
		second.append(Vector3.ZERO)
		colors.append(Color("cfe3d4").lerp(Color("f7fbf5"),random.randf())*Color(1,1,1,random.randf_range(.12,.5) if i%9 else .05))
		sizes.append(Vector2(random.randf(),random.randf_range(9.,26.) if i%9 else random.randf_range(150.,330.)))
	actors[0].electron=cloud(stages[0],first,second,colors,sizes)
	actors[0].proton=sprite(stages[0],preload("stellar_flash.gdshader"),{"strength":.5,"turn":.2})
	actors[0].proton.scale=Vector3.ONE*.9
	# 1 · Big Bang : la matière jaillit, puis se refroidit du bleu à l'orangé.
	actors[1]=make_burst(stages[1],random)
	# 2 · Premières étoiles : le gaz tombe en spirale vers le cœur.
	first=PackedVector3Array(); second=PackedVector3Array(); colors=PackedColorArray(); sizes=PackedVector2Array()
	for i in 15000:
		var way:=direction(random)
		var reach:=1.1+3.6*random.randf()
		first.append(Vector3(way.x*reach*1.5,way.y*reach*.7,way.z*reach*1.2)+direction(random)*.5)
		second.append(Vector3(way.x,way.y*.28,way.z).normalized()*random.randf_range(.05,.52))
		colors.append(Color("b04a78").lerp(Color("4c7fd0"),clampf(random.randfn(.5,.28),0.,1.))*Color(1,1,1,random.randf_range(.05,.13) if i%5==0 else random.randf_range(.25,.8)))
		sizes.append(Vector2(random.randf(),random.randf_range(420.,980.) if i%5==0 else random.randf_range(14.,46.)))
	actors[2].gas=cloud(stages[2],first,second,colors,sizes)
	actors[2].star=body_of(stages[2],9,0,Vector3.ZERO,1.5)
	actors[2].glare=sprite(stages[2],preload("stellar_flash.gdshader"),{"strength":0.,"turn":.35})
	first=PackedVector3Array(); second=PackedVector3Array(); colors=PackedColorArray(); sizes=PackedVector2Array()
	for i in 1500:
		var place:=Vector3(random.randf_range(-24.,24.),random.randf_range(-13.,13.),random.randf_range(-32.,-7.))
		first.append(place)
		second.append(place)
		colors.append([Color("ff9a63"),Color("ffd9a0"),Color("fff3da"),Color("a9c8ff")][random.randi()%4]*Color(1,1,1,random.randf_range(.5,1.)))
		sizes.append(Vector2(random.randf(),random.randf_range(45.,120.)*(3. if i%30==0 else 1.)))
	actors[2].sky=cloud(stages[2],first,second,colors,sizes)
	# 3 · Supernova.
	actors[3].star=body_of(stages[3],10,0,Vector3.ZERO,2.2)
	rocks.set_stellar_parameter(actors[3].star,"phase",1.)
	actors[3].shell=sprite(stages[3],preload("stellar_shell.gdshader"),{"style":1,"seed":2.4,"quality":2,"opacity":0.})
	actors[3].core=body_of(stages[3],12,0,Vector3.ZERO,.55)
	actors[3].glare=sprite(stages[3],preload("stellar_flash.gdshader"),{"strength":0.,"turn":.22})
	actors[3].sky=cloud(stages[3],first,second,colors,sizes)
	# 4 · Des mondes : roches autour d'une planète en fusion.
	var ocean:=1
	while rocks.Variety.world(4,ocean).world!=rocks.Variety.World.OCEAN: ocean+=1
	actors[4].planet=body_of(stages[4],4,ocean,Vector3.ZERO,2.4)
	actors[4].moon=body_of(stages[4],3,0,Vector3(2.7,.5,-1.4),.62)
	var stones:=[]
	for i in 34:
		var stone:Node3D=rocks.create_model(1 if i%5==0 else 0,true,false,i+3)
		stages[4].add_child(stone)
		var bearing:=random.randf()*TAU
		var reach:=random.randf_range(2.1,5.2)
		stone.position=Vector3(cos(bearing)*reach,random.randf_range(-.55,.55),sin(bearing)*reach)
		stone.scale=Vector3.ONE*random.randf_range(.07,.30)
		stones.append([stone,bearing,reach,random.randf_range(.10,.24),direction(random),stone.position.y,stone.scale.x])
	actors[4].stones=stones
	actors[4].sky=cloud(stages[4],first,second,colors,sizes)
	# 5 · Galaxie, gardée dans le plan suivant.
	var galaxy:=preload("galaxy_view.gd").new()
	stages[5].add_child(galaxy)
	galaxy.build(16,0,rocks)
	actors[5].galaxy=galaxy
	# 6 · Toile cosmique : des nœuds reliés par des filaments.
	web(random)

func web(random:RandomNumberGenerator):
	var nodes:=PackedVector3Array([Vector3.ZERO])
	while nodes.size()<74:
		var point:=direction(random)*30.*pow(random.randf(),.36)
		var free:=true
		for other in nodes: free=free and point.distance_to(other)>4.6
		if free: nodes.append(point)
	var links:=[]
	for i in nodes.size():
		var order:=range(nodes.size())
		order.sort_custom(func(a,b): return nodes[i].distance_squared_to(nodes[a])<nodes[i].distance_squared_to(nodes[b]))
		for j in range(1,4): if order[j]>i or j<=2: links.append([i,order[j]])
	# Les couleurs reprennent celles des familles du jeu.
	var tints:=[]
	for kind in 18: tints.append(rocks.launch_tint(kind).lightened(.15))
	var first:=PackedVector3Array()
	var second:=PackedVector3Array()
	var colors:=PackedColorArray()
	var sizes:=PackedVector2Array()
	for i in 34000:
		var haze:=i%9==0 # Voile de matière noire et de gaz le long des filaments.
		var place:Vector3
		var strength:=1.
		if i%5<3:
			var link:Array=links[random.randi()%links.size()]
			var a:Vector3=nodes[link[0]]
			var b:Vector3=nodes[link[1]]
			var k:=random.randf()
			var bow:=(a-b).cross(Vector3(.3,1.,.2)).normalized()*sin(k*PI)*a.distance_to(b)*.10
			place=a.lerp(b,k)+bow+Vector3(random.randfn(),random.randfn(),random.randfn())*(.16+.28*sin(k*PI))
			strength=.55
		else:
			var hub:=mini(random.randi()%nodes.size(),random.randi()%nodes.size())
			place=nodes[hub]+Vector3(random.randfn(),random.randfn(),random.randfn())*(.34+.5*random.randf())
		if place.length()<1.6: place=place.normalized()*(1.5+3.4*random.randf())
		second.append(place)
		first.append(place.normalized()*place.length()*1.0)
		var tone:Color=tints[random.randi()%18].lerp(Color("8fa8ff") if strength<1. else Color("ffdcae"),.55)
		tone.a=strength*random.randf_range(.35,1.)
		if haze: tone=Color("5b4fd6").lerp(Color("c25aa8"),random.randf()*.6 if strength<1. else .75)*Color(1,1,1,.055)
		colors.append(tone)
		sizes.append(Vector2(random.randf(),random.randf_range(2200.,4600.) if haze else random.randf_range(90.,240.)*(2.4 if i%60==0 else 1.)))
	actors[6].web=cloud(stages[6],first,second,colors,sizes)

# ---- Déroulement ----

func sum(kinds:Array)->String:
	var total:="0"
	for kind in kinds: total=C.plus(total,str(game.state.credited[kind]))
	return total

func figure_of(index:int)->String:
	var state=game.state
	match index:
		0: return "%s unités de matière collectées%s" % [game.number(state.produced)," depuis le dernier Big Bang" if state.bangs>0 else ""]
		1:
			if state.bangs==0: return "Aucun Big Bang déclenché : ton univers est né d’un seul élan"
			return "Tu as relancé l’univers %s" % ("une fois" if state.bangs==1 else "%d fois" % state.bangs)
		2: return "%s étoiles allumées" % amount(sum([7,8,9,10]))
		3:
			var seen:=int(state.comfort.get("supernovae",0))
			return "%s vue%s depuis l’Arche" % ["1 supernova" if seen==1 else "%d supernovae" % seen,"" if seen==1 else "s"] if seen>0 else "%s étoiles massives lancées" % amount(sum([10]))
		4: return "%s planètes   ·   %s petits corps" % [amount(sum([4,5,6])),amount(sum([0,1,2,3]))]
		5: return "%s galaxies" % amount(sum([16]))
	return "%s objets lancés   ·   univers reconstruit à 100 %%" % C.compact(state.sent)

func starts(index:int)->float:
	var at:=0.
	for i in index: at+=CHAPTERS[i][2]
	return at

func open(index:int):
	if chapter==0 and index==1: pass
	chapter=index
	clock=0.
	for i in stages.size(): stages[i].visible=i==index or (index==6 and i==5)
	heading.text=CHAPTERS[index][0]
	body.text=CHAPTERS[index][1]
	figure.text=figure_of(index)
	for i in dots.size():
		dots[i].add_theme_stylebox_override("panel",box(SAGE if i==index else Color(1,1,1,.5 if i<index else .2),CLEAR,2))
	if game.state.sound:
		var at:=starts(index)
		if not music.playing or absf(music.get_playback_position()-at)>.6:
			music.play(at)
			ease_music(-5.)
	play(0.)

# Un saut au milieu de la musique claquerait : elle revient en un sixième de seconde.
func ease_music(level:float):
	music.volume_db=-40.
	create_tween().tween_property(music,"volume_db",level,.16)

# La musique appartient au jeu, pas au film : elle s'éteint en douceur après lui.
func _exit_tree():
	if not is_instance_valid(music) or not game.is_inside_tree(): return
	var fade:Tween=game.create_tween()
	fade.tween_property(music,"volume_db",-50.,1.2 if music.playing else .01)
	fade.tween_callback(music.queue_free)

func next():
	if finished: return
	if warm<4: return
	if chapter<CHAPTERS.size()-1: open(chapter+1)
	else: finish()

# Va directement au bilan, devant la toile cosmique.
func finish():
	if finished: return
	if warm<4: warm=4
	if chapter!=6:
		open(6)
		clock=CHAPTERS[6][2]
	finished=true
	controls.hide()
	flash.color.a=0.
	show_report()
	ended.emit()

func _process(dt):
	if warm<4:
		# Une image de chaque tableau derrière le voile : aucun à-coup ensuite.
		for stage in stages: stage.show()
		camera.position=Vector3(0,.4,3.2)
		camera.look_at(Vector3.ZERO)
		warm+=1
		if warm==4 and chapter<0: open(0)
		return
	clock+=dt
	play(clock)
	if not finished and clock>=CHAPTERS[chapter][2]: next()

func look(from:Vector3,to:=Vector3.ZERO,fov:=42.):
	camera.fov=fov
	camera.look_at_from_position(from,to,Vector3.UP)

# Un éclair se place devant l'astre qui le produit.
func glow_at(node:Node3D,extent:float,strength:float,ahead:=0.):
	node.position=camera.position.normalized()*ahead
	node.scale=Vector3.ONE*extent
	node.material_override.set_shader_parameter("strength",strength)

func expand(cast:Dictionary,t:float):
	cast.burst.set_shader_parameter("settle",.22*(1.-exp(-t*1.6))+.52*(1.-exp(-t/6.)))
	cast.burst.set_shader_parameter("swirl",t*.02)
	cast.burst.set_shader_parameter("size",1.25)
	cast.burst.set_shader_parameter("gain",1.35+1.5*exp(-t*.55))
	glow_at(cast.glare,16.,1.9*exp(-t/2.4),0.)

func play(t:float):
	var long:float=CHAPTERS[chapter][2]
	var fade_in:=smoothstep(0.,1.1,t)
	var fade_out:=1.-smoothstep(long-.9,long,t) if chapter not in [0,5,6] else 1.
	veil.color.a=1.-(fade_in if chapter not in [1,6] else 1.)*fade_out
	flash.color.a=0.
	caption_box.modulate.a=0. if finished else smoothstep(.9,2.2,t)*(1.-smoothstep(long-1.3,long-.3,t))
	var cast:Dictionary=actors[chapter]
	match chapter:
		0:
			look(Vector3(sin(t*.10)*3.4,.5,cos(t*.10)*3.4)*lerpf(1.12,.82,smoothstep(0.,long,t)))
			# L'atome se resserre juste avant l'explosion.
			var pinch:=smoothstep(long-1.3,long,t)
			cast.electron.set_shader_parameter("jitter",.05)
			cast.electron.set_shader_parameter("spread",1.-.97*pinch)
			cast.electron.set_shader_parameter("size",.9)
			cast.electron.set_shader_parameter("gain",1.+4.*pinch)
			cast.proton.material_override.set_shader_parameter("strength",.42+.05*sin(t*3.)+1.2*pinch)
		1:
			look(Vector3(sin(.55+t*.02)*7.5,1.2,cos(.55+t*.02)*7.5),Vector3.ZERO,52.)
			flash.color=Color(1.,.98,.95,1.-smoothstep(.10,1.7,t))
			expand(cast,t)
		2:
			look(Vector3(sin(-.5+t*.05)*lerpf(7.6,4.2,smoothstep(0.,long,t)),1.1,cos(-.5+t*.05)*lerpf(7.6,4.2,smoothstep(0.,long,t))))
			var fall:=smoothstep(.2,6.6,t)
			cast.gas.set_shader_parameter("settle",fall)
			cast.gas.set_shader_parameter("stagger",.9)
			cast.gas.set_shader_parameter("swirl",t*.22+fall*1.4)
			cast.gas.set_shader_parameter("size",lerpf(1.5,.7,fall))
			var birth:=smoothstep(5.6,7.8,t)
			cast.gas.set_shader_parameter("gain",lerpf(2.1,.25,birth)*(1.-smoothstep(7.5,10.5,t)*.9))
			cast.star.visible=t>4.4
			cast.star.scale=Vector3.ONE*1.5*lerpf(.35,1.,smoothstep(4.4,7.6,t))
			rocks.set_stellar_parameter(cast.star,"ignition",birth)
			cast.star.rotation.y=t*.05
			glow_at(cast.glare,9.,1.4*smoothstep(5.7,6.3,t)*exp(-maxf(0.,t-6.3)/1.1),1.3)
			# Les autres s'allument une à une.
			cast.sky.set_shader_parameter("reveal",smoothstep(7.4,12.5,t))
			cast.sky.set_shader_parameter("size",1.1)
		3:
			var blast:=4.6
			var after:=t-blast
			var shake:=exp(-maxf(0.,after)*1.7)*.05 if after>0. else 0.
			look(Vector3(sin(.3+t*.03)*5.2+sin(t*61.)*shake,.7+sin(t*53.)*shake,cos(.3+t*.03)*5.2),Vector3.ZERO,44.)
			cast.sky.set_shader_parameter("size",1.1)
			cast.star.visible=after<.05
			var crush:=pow(clampf((t-3.1)/1.5,0.,1.),3.)
			cast.star.scale=Vector3.ONE*2.2*lerpf(1.+.02*sin(t*2.6),.12,crush)
			cast.star.rotation.y=t*.12
			cast.core.visible=after>.4
			cast.core.rotation=Vector3(.5,t*3.6,.3)
			cast.shell.visible=after>0.
			if after>0.:
				var growth:=1.-exp(-after/3.4)
				cast.shell.scale=Vector3.ONE*lerpf(.3,7.4,growth)*(1.+after*.02)
				cast.shell.material_override.set_shader_parameter("progress",growth*.8)
				cast.shell.material_override.set_shader_parameter("opacity",.85+1.1*exp(-after/1.6))
				flash.color=Color(.93,.97,1.,.92*exp(-after*2.2))
			glow_at(cast.glare,15.,(1.9*exp(-after/.75)+.24*exp(-after/5.)) if after>0. else .12*crush,1.3)
		4:
			look(Vector3(sin(-.75+t*.045)*lerpf(6.6,4.2,smoothstep(0.,long,t)),.75,cos(-.75+t*.045)*lerpf(6.6,4.2,smoothstep(0.,long,t))),Vector3(.35,0.,0.),42.)
			cast.sky.set_shader_parameter("size",.9)
			each_material(cast.planet,"glow",1.25*(1.-smoothstep(2.5,10.5,t)))
			cast.planet.rotation.y=t*.09
			var lunar:=.5+t*.07
			cast.moon.position=Vector3(cos(lunar)*2.9,.45,-sin(lunar)*2.9)
			for row in cast.stones:
				# Une partie des roches spirale et finit par tomber sur la planète.
				var falling:float=smoothstep(row[2]*1.6,row[2]*1.6+6.,t) if row[2]<4.1 else 0.
				var reach:float=lerpf(row[2],.9,falling)
				var bearing:float=row[1]+t*row[3]+falling*1.6
				row[0].position=Vector3(cos(bearing)*reach,row[5]*(1.-falling),sin(bearing)*reach)
				row[0].quaternion=Quaternion(row[4],t*(.5+row[3]))
				row[0].visible=reach>1.15
		5:
			var rise:=smoothstep(0.,long*.95,t)
			var pitch:=lerpf(.10,.98,rise)
			var far:=lerpf(.42,1.45,rise)
			look(Vector3(sin(t*.035)*cos(pitch),sin(pitch),cos(t*.035)*cos(pitch))*far,Vector3.ZERO,42.)
		6:
			# Recul continu : la galaxie devient un point parmi d'autres.
			var back:=smoothstep(0.,long*.80,t)
			var turn:=(CHAPTERS[5][2]+t)*.035
			var pitch:=lerpf(.98,.30,back)
			var far:=1.45*pow(74./1.45,back)
			var aside:=smoothstep(long-2.,long+2.,t) if finished or t>long else 0.
			look(Vector3(sin(turn)*cos(pitch),sin(pitch),cos(turn)*cos(pitch))*far,Vector3.ZERO,42.)
			camera.h_offset=17.*aside
			cast.web.set_shader_parameter("settle",1.)
			cast.web.set_shader_parameter("size",1.7)
			cast.web.set_shader_parameter("gain",smoothstep(.10,.60,back)*1.25)
	if chapter!=6: camera.h_offset=0.
	# L'image remonte pour laisser le bas de l'écran au texte.
	camera.v_offset=0. if finished else -.13*camera.position.length()*tan(deg_to_rad(camera.fov*.5))*2.*(1. if chapter!=6 else 1.-smoothstep(long-2.,long,t))
	if game.state.comfort.has("soft_flashes"): flash.color.a*=.25

# ---- Bilan ----

func show_report():
	var state=game.state
	report=screen(self,790,96,560,690,36,.74)
	label(report,"100 %",40,26,480,84,68,SAGE,true,1)
	label(report,"Ton univers est complet",40,112,480,38,26,WHITE,true,1)
	var solved:int=state.solved.size()
	var rows:=[["Objets lancés",C.compact(state.sent)],["Big Bang déclenchés",str(state.bangs) if state.bangs>0 else "Aucun"],
		["Expériences résolues","%d / %d" % [solved,preload("research.gd").NAMES.size()]],["Pages de l’Atlas",str(state.atlas.size())]]
	for i in rows.size():
		var y:=172.+i*48.
		panel(report,36,y,488,42,TILE,CLEAR,12)
		label(report,rows[i][0],56,y,250,42,16,Color("cdd5cf"))
		label(report,rows[i][1],270,y,234,42,18,WHITE,true,2)
	label(report,"Les premiers de ton ciel",40,374,480,26,15,SAND,true,1)
	for i in 6:
		var kind:int=[3,4,9,14,13,16][i]
		var x:=40.+i*80.
		medallion(report,kind,x+8,406,64)
		var name_of:=paragraph(report,Landmarks.title(kind,0).get_slice(" · ",0),x-2,474,84,40,14,WHITE)
		name_of.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var closing:=paragraph(report,"L’Arche continue sa route. Tes étoiles vieillissent, tes planètes tournent : tout reste à observer.",46,522,468,50,16,Color("cdd5cf"))
	closing.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	action(report,"Observer l’univers",36,584,240,52,func(): leave(true),true,17)
	action(report,"Rester dans l’Arche",284,584,240,52,func(): leave(false),false,17)
	action(report,"Revoir le film",36,642,240,34,replay,false,14)
	action(report,"Crédits",284,642,240,34,func(): game.show_credits(),false,14)
	report.modulate.a=0.
	create_tween().tween_property(report,"modulate:a",1.,1.2)

func replay():
	report.queue_free()
	finished=false
	controls.show()
	open(0)

func leave(observe:bool):
	game.close_dialog()
	if observe: game.toggle_observatory()

func _input(event):
	if finished or not (event is InputEventKey and event.pressed and not event.echo): return
	if event.keycode in [KEY_SPACE,KEY_RIGHT,KEY_ENTER]: next()
	elif event.keycode==KEY_ESCAPE: finish()
	else: return
	get_viewport().set_input_as_handled()
