extends "res://interface.gd"
## Carte de l'univers : un disque en relief autour de l'Arche. Plus un astre est loin,
## plus il est vers le bord, en échelle logarithmique. Chaque astre lancé est un point ;
## les plus remarquables ont leur vrai visage. On tourne, on plonge, on s'arrête où on veut.
## Plus le joueur envoie, plus la carte ressemble à l'univers : poussière, système,
## galaxie, puis toile cosmique (`map_cosmos.gd`).
const C=preload("campaign.gd")
const Astro=preload("astronomy.gd")
const Stellar=preload("stellar.gd")
const Atlas=preload("atlas_data.gd")
const Landmarks=preload("landmarks.gd")
const Cosmos=preload("map_cosmos.gd")
const LENS:=42.
const CORE:=3.            # Rayon de la zone laissée à l'Arche.
const EDGE:=100.          # Rayon de la carte.
const FLAT:=.26           # Écrasement vertical : le nuage devient un disque lisible.
const FACES:=150          # Astres montrés avec leur vrai visage.
const CHUNK:=4096
const BUDGET:=2600        # Microsecondes par image pour préparer la carte.
const HOME:=[.55,.62,250.]
const BINS:=96
const PUFFS:=240         # Nappes de brume.
const WEIGHT:=[.55,.62,.80,.90,1.05,1.2,1.45,1.2,1.3,1.45,1.7,1.,1.05,2.0,2.7,2.7,4.4,5.0]
const TINT:=[Color("8f8779"),Color("9b8c78"),Color("b9d3d6"),Color("c9c4ba"),Color("d98a5c"),Color("8fc4c0"),Color("dcb688"),Color.WHITE,Color.WHITE,Color.WHITE,Color.WHITE,Color("e6e9f2"),Color("bcd6f0"),Color("f0893a"),Color("e08a86"),Color("f2cf7a"),Color("cfc3e6"),Color("ecc79a")]
const HAZE:=[Color(.62,.48,.34),Color(.30,.48,.50),Color(.80,.54,.36),Color(.52,.36,.74)]
const REGIONS:=[["Petits corps",0,3],["Planètes",4,6],["Étoiles et nébuleuses",7,15],["Galaxies",16,17]]
const ROOM:=[.24,.17,.33,.38] # Place de chaque région quand l'univers est complet.
var rocks:Node3D
var state
var observe:Callable
var entries:Array=[]
var selected:Dictionary={}
var focus_kind:=-1
# Scène
var view:=SubViewport.new()
var camera:=Camera3D.new()
var picture:=TextureRect.new()
var ark:Node3D
var disc:ShaderMaterial
var haze_skin:ShaderMaterial
var ramp:=PackedFloat32Array() # Rayon selon le logarithme de la distance.
var point_skin:ShaderMaterial
var layers:Array=[]       # Nœuds de points affichés.
var clouds:Array=[]       # [positions, rang du premier astre] pour chaque nuage.
var order:Array=[]        # Astres dans l'ordre des points.
var low:=4.
var high:=20.
var faces:Dictionary={}   # render_id -> {entry,node,size,place,show}
var queue:Array=[]
var job:Dictionary={}
var opening:=0.
var bulk:=1.              # Au début, les rares astres sont montrés plus gros.
var zones:=Vector4(.25,.5,.75,1.) # Bord de chaque région, part du rayon de la carte.
var ripe:=Vector4.ZERO            # Maturité de chaque région, de 0 à 1.
var bloom:=Vector4.ZERO           # La même, telle qu'elle se voit.
var bounds:=Vector4.ZERO          # Bord de chaque région, en logarithme de distance.
var dust_skin:ShaderMaterial
var age:Label
var last_build:=-100000
var last_size:=-1
var last_count:=""
var last_revision:=-1
# Caméra
var yaw:=.55
var pitch:=.62
var reach:=250.
var pivot:=Vector3.ZERO
var yaw_goal:=.55
var pitch_goal:=.62
var reach_goal:=250.
var pivot_goal:=Vector3.ZERO
var still:=0.
var pressed:=0
var dragged:=false
var origin:=Vector2.ZERO
var hovered:Dictionary={}
var hover_wait:=0.
var pointer:=Vector2(720,440)
# Interface
var surface:Control
var ink:Control
var desk:Control
var card:Panel
var card_medal:TextureRect
var card_name:Label
var card_kind:Label
var card_facts:Array=[]
var card_text:Label
var observe_button:Button
var strip_tiles:Control
var strip_counts:Array=[]
var scale_buttons:Array=[]
var summary:Label
var empty:Label

func build(source:Node3D,economy,leave:Callable,watch:Callable):
	rocks=source
	state=economy
	observe=watch
	Frame.cover(panel(self,0,0,1440,880,Color("06080b"),CLEAR,0))
	build_scene()
	surface=Control.new()
	put(self,surface,0,0,1440,880)
	Frame.cover(surface)
	surface.mouse_filter=MOUSE_FILTER_STOP
	surface.gui_input.connect(steer)
	ink=Control.new()
	put(self,ink,0,0,1440,880)
	ink.mouse_filter=MOUSE_FILTER_IGNORE
	ink.draw.connect(draw_ink)
	desk=Control.new()
	put(self,desk,0,0,1440,880)
	icon_action(screen(desk,1296,24,52,52,26),"eye",0,0,52,toggle_desk,"Masquer l’interface   ·   Espace")
	icon_action(screen(desk,1362,24,52,52,26),"close",0,0,52,leave,"Retour à bord   ·   M")
	# Échelles : de l'Arche jusqu'aux galaxies.
	var left:=screen(desk,26,24,568,52,26)
	for i in 5:
		var title:String="Tout" if i==0 else ["Petits corps","Planètes","Étoiles","Galaxies"][i-1]
		var width:float=[84,130,116,104,110][i]
		var x:float=[4,92,226,346,454][i]
		var btn:=action(left,title,x,4,width,44,func(): go_scale(i-1),false,15)
		scale_buttons.append(btn)
	# Fiche.
	card=screen(desk,26,602,372,252,28)
	card_medal=medallion(card,0,18,18,62)
	card_name=label(card,"",96,16,262,34,22,WHITE,true)
	card_kind=label(card,"",96,48,262,24,15,SAGE)
	for i in 2:
		var title:=label(card,"",20+i*170,92,160,18,14,MUTED)
		var value:=label(card,"",20+i*170,110,164,26,17,WHITE,true)
		card_facts.append([title,value])
	card_text=paragraph(card,"",20,142,332,44,14,MUTED)
	observe_button=action(card,"Observer",20,192,332,44,watch_selected,true,17)
	card.hide()
	var strip:=screen(desk,430,802,894,52,26)
	icon_action(strip,"left",4,4,44,func(): cycle(-1),"Précédent   ·   Maj + Tab")
	icon_action(strip,"right",846,4,44,func(): cycle(1),"Suivant   ·   Tab")
	strip_tiles=Control.new()
	put(strip,strip_tiles,56,5,788,44)
	build_strip()
	summary=label(desk,"",1040,84,374,22,14,MUTED,false,2)
	age=label(desk,"",1040,106,374,24,15,SAND,true,2)
	empty=label(self,"Tes lancements apparaîtront ici.",420,560,600,40,20,MUTED,false,1)
	yaw=yaw_goal+.5
	reach=420.
	aim()
	update()

## Une carte miniature et invisible, pour `warmup.gd` : mêmes matières, même lumière.
func rehearse(source:Node3D):
	build_scene()
	view.size=Vector2i(48,32)
	job={"first":true,"layers":[],"mist":[[Vector3(9,0,4),0]]}
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=PackedVector3Array([Vector3.ZERO])
	arrays[Mesh.ARRAY_COLOR]=PackedColorArray([Color.WHITE])
	arrays[Mesh.ARRAY_TEX_UV]=PackedVector2Array([Vector2.ZERO])
	add_layer(arrays,point_skin)
	add_haze()
	job={}
	for kind in 18:
		var node:Node3D=source.create_model(kind,false,false,0)
		view.add_child(node)
		node.position=Vector3((kind-8.5)*6.,3.,0.)
	camera.look_at_from_position(Vector3(0,30,75),Vector3.ZERO)

func build_scene():
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.msaa_3d=Viewport.MSAA_2X
	add_child(view)
	camera.fov=LENS
	camera.near=.02
	camera.far=2400.
	view.add_child(camera)
	camera.current=true
	var world:=WorldEnvironment.new()
	world.environment=Environment.new()
	world.environment.background_mode=Environment.BG_COLOR
	world.environment.background_color=Color("06080b")
	world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color=Color("f4efe4")
	world.environment.ambient_light_energy=.55
	view.add_child(world)
	var sun:=DirectionalLight3D.new()
	sun.light_energy=1.1
	sun.rotation_degrees=Vector3(-48,-35,0)
	view.add_child(sun)
	var floor_mesh:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2.ONE*EDGE*2.24
	floor_mesh.mesh=plane
	disc=ShaderMaterial.new()
	disc.shader=preload("map_disc.gdshader")
	floor_mesh.material_override=disc
	view.add_child(floor_mesh)
	point_skin=ShaderMaterial.new()
	point_skin.shader=preload("map_points.gdshader")
	haze_skin=ShaderMaterial.new()
	haze_skin.shader=preload("map_haze.gdshader")
	dust_skin=ShaderMaterial.new()
	dust_skin.shader=preload("map_dust.gdshader")
	dust_skin.set_shader_parameter("edge",EDGE)
	disc.set_shader_parameter("phase",Cosmos.PHASE)
	disc.set_shader_parameter("twist",Cosmos.TWIST)
	var dust_mesh:=ArrayMesh.new()
	dust_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS,Cosmos.surface())
	var dust:=MeshInstance3D.new()
	dust.mesh=dust_mesh
	dust.material_override=dust_skin
	dust.custom_aabb=AABB(-Vector3.ONE*EDGE*1.2,Vector3.ONE*EDGE*2.4)
	view.add_child(dust)
	ark=build_ark()
	view.add_child(ark)
	picture.texture=view.get_texture()
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode=TextureRect.STRETCH_SCALE
	picture.mouse_filter=MOUSE_FILTER_IGNORE
	put(self,picture,0,0,1440,880)
	Frame.cover(picture)
	fit()

## L'Arche en miniature : deux pôles blancs et leur corridor.
func build_ark()->Node3D:
	var group:=Node3D.new()
	var shell:=StandardMaterial3D.new()
	shell.albedo_color=Color("f3efe6")
	shell.roughness=.5
	shell.emission_enabled=true
	shell.emission=Color("f3efe6")
	shell.emission_energy_multiplier=.35
	for i in 3:
		var part:=MeshInstance3D.new()
		if i<2:
			var dome:=SphereMesh.new()
			dome.radius=.5
			dome.height=.8
			part.mesh=dome
			part.position.x=-.62 if i==0 else .62
		else:
			var tube:=CapsuleMesh.new()
			tube.radius=.17
			tube.height=1.5
			part.mesh=tube
			part.rotation.z=PI*.5
		part.material_override=shell
		group.add_child(part)
	return group

func fit():
	var window:=Vector2i(1440,880)
	if is_inside_tree(): window=get_window().size
	if window.x<16 or window.y<16: window=Vector2i(1440,880)
	if view.size!=window: view.size=window
	for skin in [point_skin,dust_skin]: skin.set_shader_parameter("grain",float(view.size.y)/880.)

# ---- Placement ----

func radius_of(metres:float)->float:
	var unit:=clampf((log(maxf(1.,metres))/log(10.)-low)/maxf(.1,high-low),0.,1.)
	if ramp.is_empty(): return CORE+(EDGE-CORE)*unit
	var at:=unit*(ramp.size()-1)
	var i:=mini(int(at),ramp.size()-2)
	return CORE+(EDGE-CORE)*lerpf(ramp[i],ramp[i+1],at-i)

func place_of(entry:Dictionary)->Vector3:
	var way:Vector3=entry.direction
	var radius:=radius_of(entry.distance_m)
	way=Vector3(way.x,way.y*FLAT,way.z).normalized()
	# Les étoiles se rangent dans les bras, les galaxies dans la toile.
	if entry.kind>=16: way=Cosmos.settle(way,entry.kind,(radius/EDGE-zones.z)/maxf(.01,1.-zones.z),smoothstep(0.,.8,bloom.w)).normalized()
	elif entry.kind>=7: way=Cosmos.settle(way,entry.kind,(radius/EDGE-zones.x*.55)/maxf(.01,zones.z-zones.x*.55),smoothstep(0.,.8,bloom.z)).normalized()
	return way*radius*Vector3(1.,.85,1.)

## Taille montrée : de loin, un visage reste assez grand pour être reconnu et cliqué.
func shown_size(face:Dictionary)->float:
	var least:float=(15.+face.entry.kind*.75)*bulk/maxf(.001,pixels(1.,face.place))
	return clampf(least,face.size,face.size*2.2)

func size_of(entry:Dictionary,place:Vector3)->float:
	# La taille suit l'éloignement : en plongeant vers l'Arche, rien ne se chevauche.
	return bulk*WEIGHT[entry.kind]*(.22+place.length()*.033)*(1.35 if entry.get("landmark","")!="" else 1.)

func region_of(kind:int)->int:
	for i in REGIONS.size():
		if kind<=REGIONS[i][2]: return i
	return 3

func update():
	if rocks==null or disc==null: return
	if strip_counts!=state.bodies: build_strip()
	summary.text="%s astre%s" % [C.compact(state.cycle_count),"" if state.cycle_count=="1" else "s"] if state.cycle_count!="0" else ""
	age.text=stage_text()
	empty.visible=rocks.objects.is_empty()
	var changed:bool=last_size!=rocks.objects.size() or last_count!=state.cycle_count or last_revision!=rocks.stellar_revision
	if job.is_empty() and (last_size<0 or (changed and Time.get_ticks_msec()-last_build>2500) or Time.get_ticks_msec()-last_build>45000): start_job()
	if not selected.is_empty(): refresh_card()

func start_job():
	last_build=Time.get_ticks_msec()
	last_size=rocks.objects.size()
	last_count=state.cycle_count
	last_revision=rocks.stellar_revision
	entries=rocks.objects
	job={"source":entries.duplicate(),"at":0,"step":0,"low":1e9,"high":-1e9,"order":[],"clouds":[],"layers":[],"best":[],"levels":PackedFloat32Array(),"kinds":PackedByteArray(),"mist":[],"first":layers.is_empty()}

func advance_job(budget:int):
	var stop:=Time.get_ticks_usec()+budget
	while not job.is_empty() and Time.get_ticks_usec()<stop:
		if job.step==0: measure()
		elif job.step==1: plot()
		else: finish_job()

## Bornes des distances, puis choix des astres montrés avec leur visage.
func measure():
	var source:Array=job.source
	var end:int=mini(source.size(),job.at+600)
	for i in range(job.at,end):
		var entry:Dictionary=source[i]
		if entry.get("merged",false): continue
		var level:float=log(maxf(1.,entry.distance_m))/log(10.)
		if level<job.low: job.low=level
		if level>job.high: job.high=level
		job.levels.append(level)
		job.kinds.append(entry.kind)
		var score:=float(entry.kind)
		if entry.get("landmark","")!="": score+=100.
		elif entry.get("has_orbiters",false): score+=30.
		elif entry.get("faint",false) and entry.kind<13: continue
		job.best.append([score,entry])
	job.at=end
	if end<source.size(): return
	job.at=0
	job.step=1
	if job.high<job.low:
		job.low=4.
		job.high=8.
	low=floorf(job.low)-.3
	high=maxf(low+2.,job.high+.15)
	spread()

## L'ordre des distances est respecté, mais les régions peuplées reçoivent plus de place :
## sans cela, tout s'entasserait en un anneau et le reste de la carte serait vide.
func spread():
	var levels:PackedFloat32Array=job.levels
	var kinds:PackedByteArray=job.kinds
	var counts:=PackedFloat32Array()
	counts.resize(BINS)
	var families:=[PackedFloat32Array(),PackedFloat32Array(),PackedFloat32Array(),PackedFloat32Array()]
	var skip:=maxi(1,levels.size()/12000)
	for i in range(0,levels.size(),skip):
		counts[mini(BINS-1,int((levels[i]-low)/(high-low)*BINS))]+=1.+kinds[i]*1.5
		families[region_of(kinds[i])].append(levels[i])
	var total:=0.
	var sums:=PackedFloat32Array([0.])
	for i in BINS:
		total+=pow(counts[i],.42)+.35
		sums.append(total)
	# Une couronne extérieure offre plus de surface : on rend du rayon au centre.
	for i in sums.size(): sums[i]=pow(sums[i]/total,.78)
	ramp=sums
	# Les petits corps, innombrables, ne doivent pas brûler le centre.
	job.crowd=clampf(sqrt(2600./maxf(1.,families[0].size()*skip)),.25,1.)*lerpf(1.,.6,ripe.z)
	divide(families)
	# Les structures se devinent dès les premiers envois, puis s'affirment.
	bloom=Vector4(ripe.x,ripe.y,pow(ripe.z,.42),pow(ripe.w,.50))
	for skin in [disc,dust_skin]:
		skin.set_shader_parameter("reach",zones)
		skin.set_shader_parameter("ripe",bloom)

## Part du chemin parcouru par chaque région, en ordres de grandeur : les quantités
## vont jusqu'à 10³⁴, une part simple resterait à zéro presque toute la partie.
func mature()->Vector4:
	var result:=Vector4.ZERO
	for i in 4:
		var share:=0.
		for kind in range(REGIONS[i][1],REGIONS[i][2]+1):
			share+=clampf(log(1.+float(state.bodies[kind]))/log(float(C.TARGETS[kind])),0.,1.)
		result[i]=share/(REGIONS[i][2]-REGIONS[i][1]+1)
	return result

## Donne à chaque région sa place sur le disque. Une région grandit avec ce qu'elle
## contient ; l'ordre des distances ne change jamais.
func divide(families:Array):
	ripe=mature()
	var tops:=PackedFloat32Array()
	var rooms:=PackedFloat32Array()
	var total:=0.
	for i in 4:
		var known:PackedFloat32Array=families[i]
		known.sort()
		var room:float=ROOM[i]*(.4+.6*ripe[i]) if not known.is_empty() else 0.
		rooms.append(room)
		total+=room
		tops.append(known[int(known.size()*.92)] if not known.is_empty() else low)
	var before:=low
	var filled:=0.
	var old:=ramp.duplicate()
	var marks:Array=[[0.,0.]] # [ancien rayon, nouveau rayon]
	for i in 4:
		filled+=rooms[i]
		zones[i]=clampf(filled/maxf(.001,total),.02,1.)
		# La frontière passe entre deux familles de distances, quand elles sont séparées.
		var top:=high
		for j in range(i+1,4):
			if families[j].is_empty(): continue
			var next:float=families[j][int(families[j].size()*.08)]
			top=(tops[i]+next)*.5 if next>tops[i] else tops[i]
			break
		if families[i].is_empty(): top=before
		before=clampf(maxf(before,top),low,high)
		bounds[i]=before
		marks.append([sample(old,(before-low)/(high-low)),zones[i]])
	marks.append([1.,1.])
	for n in ramp.size():
		for m in range(1,marks.size()):
			if old[n]>marks[m][0]+.00001 and m<marks.size()-1: continue
			var span:float=marks[m][0]-marks[m-1][0]
			ramp[n]=lerpf(marks[m-1][1],marks[m][1],clampf((old[n]-marks[m-1][0])/span,0.,1.) if span>.00001 else 1.)
			break
	for n in range(1,ramp.size()): ramp[n]=maxf(ramp[n],ramp[n-1])

func sample(values:PackedFloat32Array,unit:float)->float:
	var at:=clampf(unit,0.,1.)*(values.size()-1)
	var i:=mini(int(at),values.size()-2)
	return lerpf(values[i],values[i+1],at-i)

## Ce que la carte montre, en quelques mots.
func stage_text()->String:
	if state.cycle_count=="0": return ""
	if state.finished(): return "L’univers observable"
	if has_region(3): return "La toile cosmique" if ripe.w>.35 else "Les premières galaxies"
	if has_region(2): return "Une galaxie" if ripe.z>.45 else "Une galaxie se forme"
	if has_region(1): return "Un système planétaire"
	return "Un nuage de poussière"

func plot():
	var source:Array=job.source
	var end:int=mini(source.size(),job.at+CHUNK)
	var positions:=PackedVector3Array()
	var colors:=PackedColorArray()
	var marks:=PackedVector2Array()
	var first:int=job.order.size()
	for i in range(job.at,end):
		var entry:Dictionary=source[i]
		if entry.get("merged",false): continue
		positions.append(place_of(entry))
		colors.append(Stellar.phase_color(entry.kind,entry.phase) if Stellar.is_star(entry.kind) else TINT[entry.kind]*(job.crowd if entry.kind<4 else 1.))
		marks.append(Vector2(entry.kind,clampf(entry.kind/17.*.7+log(1.+float(entry.quantity))*(.003 if entry.kind<4 else .012),0.,1.6)))
		job.order.append(entry)
	job.at=end
	for i in range(0,positions.size(),maxi(1,source.size()/PUFFS)): job.mist.append([positions[i],int(marks[i].x)])
	if not positions.is_empty():
		var arrays:=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=positions
		arrays[Mesh.ARRAY_COLOR]=colors
		arrays[Mesh.ARRAY_TEX_UV]=marks
		add_layer(arrays,point_skin)
		job.clouds.append([positions,first])
	if end>=source.size(): job.step=2

func add_layer(arrays:Array,skin:ShaderMaterial):
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS,arrays)
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=skin
	node.custom_aabb=AABB(-Vector3.ONE*EDGE,Vector3.ONE*EDGE*2.)
	node.visible=job.first
	view.add_child(node)
	job.layers.append(node)

## Brume : des nappes très pâles dont la somme dessine la forme du nuage.
func add_haze():
	if job.mist.is_empty(): return
	var strength:=.115*sqrt(240./maxf(60.,job.mist.size()))
	# Un lot part groupé : ses nappes se fondent en une seule, dont la densité plafonne.
	# Additionnées telles quelles, elles brûlaient l'image.
	var heaps:={}
	for item in job.mist:
		var key:=Vector4i(roundi(item[0].x/12.),roundi(item[0].y/12.),roundi(item[0].z/12.),item[1])
		if heaps.has(key):
			heaps[key][0]+=item[0]
			heaps[key][2]+=1
		else: heaps[key]=[item[0],item[1],1]
	var mist:Array=heaps.values()
	var puffs:=MultiMesh.new()
	puffs.transform_format=MultiMesh.TRANSFORM_3D
	puffs.use_colors=true
	puffs.use_custom_data=true
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	puffs.mesh=quad
	puffs.instance_count=mist.size()
	for i in mist.size():
		var place:Vector3=mist[i][0]/mist[i][2]
		var dense:=.15*(1.-exp(-strength*mist[i][2]/.15))
		var size:=22.+place.length()*.86
		puffs.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),place*Vector3(1.,.6,1.)))
		# Près du centre les nappes se superposent davantage : chacune est plus pâle.
		# Sans étoile, la poussière n'a pas de couleur : rien ne l'éclaire.
		var region:int=region_of(mist[i][1])
		var hue:Color=HAZE[region] if region>1 else Color(.20,.20,.20).lerp(HAZE[region],clampf(bloom.z*1.6,0.,1.))
		puffs.set_instance_color(i,hue*dense*(.55 if mist[i][1]>=16 else 1.)*clampf(place.length()/60.,.34,1.15))
		puffs.set_instance_custom_data(i,Color(mist[i][1],0.,0.,0.))
	var node:=MultiMeshInstance3D.new()
	node.multimesh=puffs
	node.material_override=haze_skin
	node.custom_aabb=AABB(-Vector3.ONE*EDGE*1.4,Vector3.ONE*EDGE*2.8)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.add_child(node)
	job.layers.append(node)

func finish_job():
	add_haze()
	for node in layers: node.queue_free()
	layers=job.layers
	for node in layers: node.show()
	clouds=job.clouds
	order=job.order
	bulk=clampf(3.2-log(order.size()+1.)/log(10.),1.,2.6)
	# Du plus remarquable au plus commun, sans que deux visages se touchent.
	var best:Array=job.best
	best.sort_custom(func(a,b): return a[0]>b[0])
	var chosen:Dictionary={}
	var per_family:=PackedInt32Array()
	per_family.resize(18)
	for item in best:
		if chosen.size()>=FACES: break
		var entry:Dictionary=item[1]
		if per_family[entry.kind]>=(7 if entry.kind<4 else 12 if entry.kind<14 else 26): continue
		var place:=place_of(entry)
		var size:=size_of(entry,place)
		var free:=true
		for other in chosen.values():
			if other.place.distance_to(place)<(other.size+size)*.8:
				free=false
				break
		if not free: continue
		per_family[entry.kind]+=1
		chosen[entry.render_id]={"entry":entry,"place":place,"size":size,"node":null,"show":0.}
	for id in faces:
		if chosen.has(id):
			chosen[id].node=faces[id].node
			chosen[id].base=faces[id].get("base",Vector3.ONE)
			if is_instance_valid(faces[id].node): faces[id].node.position=chosen[id].place
			chosen[id].show=faces[id].show
		elif is_instance_valid(faces[id].node): faces[id].node.queue_free()
	faces=chosen
	# Les plus grands d'abord : la carte est belle dès la première seconde.
	queue=faces.keys()
	queue.sort_custom(func(a,b): return faces[a].size>faces[b].size)
	job={}
	if not selected.is_empty(): ensure_face(selected)

func ensure_face(entry:Dictionary):
	if faces.has(entry.render_id): return
	var place:=place_of(entry)
	faces[entry.render_id]={"entry":entry,"place":place,"size":size_of(entry,place),"node":null,"show":0.}
	queue.push_front(entry.render_id)

func grow_faces():
	# Quelques visages par image : l'ouverture reste fluide.
	var stop:=Time.get_ticks_usec()+BUDGET
	while not queue.is_empty() and Time.get_ticks_usec()<stop:
		var id=queue.pop_front()
		if not faces.has(id) or is_instance_valid(faces[id].node): continue
		var face:Dictionary=faces[id]
		var entry:Dictionary=face.entry
		var kind:int=entry.kind
		if Stellar.is_star(kind) and int(entry.get("phase",0))==3: kind=Stellar.remnant_kind(kind,entry.slot)
		var node:Node3D=rocks.create_model(kind,false,false,entry.slot)
		view.add_child(node)
		node.position=face.place
		node.scale=node.scale*.001
		node.rotation=Vector3(.35,float(entry.slot)*1.7,.12)
		face.node=node
		face.base=node.scale*1000.

# ---- Image par image ----

func _process(dt):
	if rocks==null: return
	dt=minf(dt,.05)
	still+=dt
	opening=minf(1.,opening+dt/1.1)
	if not job.is_empty(): advance_job(BUDGET*2 if job.first else BUDGET)
	grow_faces()
	fit()
	if still>7. and pressed==0: yaw_goal+=dt*.035
	var ease_in:=1.-exp(-dt*(2.2 if opening<1. else 7.))
	yaw=lerpf(yaw,yaw_goal,ease_in)
	pitch=lerpf(pitch,pitch_goal,ease_in)
	reach=exp(lerpf(log(reach),log(reach_goal),ease_in))
	pivot=pivot.lerp(pivot_goal,1.-exp(-dt*5.))
	aim()
	# Tous les astres sont éclairés de face : aucun ne montre son côté nuit.
	RenderingServer.global_shader_parameter_set("celestial_sun",camera.global_basis*Vector3(-.50,.50,.71).normalized())
	RenderingServer.global_shader_parameter_set("celestial_sun_color",Vector3(1.,.97,.92))
	var shown:=smoothstep(0.,1.,opening)
	for skin in [point_skin,haze_skin,dust_skin]:
		skin.set_shader_parameter("opening",shown)
		skin.set_shader_parameter("focus",float(focus_kind))
	disc.set_shader_parameter("opening",shown)
	disc.set_shader_parameter("focus",float(focus_kind))
	for id in faces:
		var face:Dictionary=faces[id]
		if not is_instance_valid(face.node): continue
		var wanted:=1. if focus_kind<0 or face.entry.kind==focus_kind or is_same(face.entry,selected) else 0.
		face.show=move_toward(face.show,wanted,dt*2.6)
		face.node.visible=face.show>.01
		if not face.node.visible: continue
		face.node.scale=face.base*shown_size(face)*.5*smoothstep(0.,1.,face.show)
		face.node.rotate_y(dt*(.25 if is_same(face.entry,selected) else .04))
	hover_wait-=dt
	if hover_wait<=0. and pressed==0:
		hover_wait=.06
		hovered=face_at(pointer)
		surface.mouse_default_cursor_shape=CURSOR_ARROW if hovered.is_empty() else CURSOR_POINTING_HAND
	ink.queue_redraw()

func aim():
	var facing:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-pitch)
	camera.transform=Transform3D(facing,pivot+facing.z*reach)
	camera.near=clampf(reach*.02,.004,1.)
	camera.v_offset=-reach*.040 # Le disque reste au-dessus du bandeau.
	ark.scale=Vector3.ONE*clampf(reach*.011,.05,2.2)

## Projection dans le repère de l'interface.
func to_screen(place:Vector3)->Vector2:
	return camera.unproject_position(place)*880./float(view.size.y)-Vector2(Frame.side,0.)

func pixels(size:float,place:Vector3)->float:
	return size/maxf(.01,-(camera.global_transform.affine_inverse()*place).z)*440./tan(deg_to_rad(LENS*.5))

func face_at(point:Vector2,margin:=6.)->Dictionary:
	if over_desk(point): return {}
	var best:Dictionary={}
	var nearest:=INF
	for id in faces:
		var face:Dictionary=faces[id]
		if face.show<.5 or camera.is_position_behind(face.place): continue
		var gap:float=to_screen(face.place).distance_to(point)-maxf(9.,pixels(shown_size(face),face.place)*.5)
		if gap<margin and gap<nearest:
			nearest=gap
			best=face.entry
	return best

## L'astre sous le curseur : d'abord ceux qui ont un visage, puis les simples points.
func pick(point:Vector2)->Dictionary:
	var found:=face_at(point)
	if found.is_empty():
		var inverse:=camera.global_transform.affine_inverse()
		var unit:=440./tan(deg_to_rad(LENS*.5))
		var aim:=(point+Vector2(Frame.side,0.)-Vector2(Frame.area().size.x*.5,440.))/unit
		var best:=15./unit
		for cloud in clouds:
			var seen:PackedVector3Array=inverse*cloud[0]
			for i in seen.size():
				var at:=seen[i]
				if at.z>-.01: continue
				var x:=absf(-at.x/at.z-aim.x)
				if x>best: continue
				var y:=absf(at.y/at.z-aim.y)
				if y>best: continue
				var entry:Dictionary=order[cloud[1]+i]
				if focus_kind>=0 and entry.kind!=focus_kind: continue
				# À distance égale, une étoile ou une galaxie passe avant un débris.
				var gap:float=sqrt(x*x+y*y)*(1.6-entry.kind*.05)
				if gap<best:
					best=gap
					found=entry
	if not found.is_empty(): select(found)
	return found

func select(entry:Dictionary,approach:=true):
	selected=entry
	still=0.
	ensure_face(entry)
	var face:Dictionary=faces[entry.render_id]
	if approach:
		pivot_goal=face.place
		reach_goal=clampf(minf(reach_goal,face.size*(4.4 if entry.kind>=14 else 5.2)),face.size*2.4,HOME[2])
	refresh_card()

func release():
	selected={}
	card.hide()

func watch_selected():
	if not selected.is_empty(): observe.call(selected)

func cycle(step:int):
	var known:Array=[]
	for id in faces:
		if focus_kind<0 or faces[id].entry.kind==focus_kind: known.append(faces[id].entry)
	if known.is_empty(): return
	known.sort_custom(func(a,b): return a.distance_m<b.distance_m)
	var at:=known.find(selected)
	select(known[posmod(at+step,known.size()) if at>=0 else (0 if step>0 else known.size()-1)])

func highlight(kind:int):
	focus_kind=-1 if kind==focus_kind else kind
	still=0.
	if focus_kind>=0:
		if not selected.is_empty() and selected.kind!=focus_kind: release()
		go_out(radius_of(farthest(focus_kind)))
	build_strip()

func farthest(kind:int)->float:
	var far:=1.
	for entry in order:
		if entry.kind==kind and entry.distance_m>far: far=entry.distance_m
	return far

func go_scale(index:int):
	still=0.
	release()
	if index<0: home()
	else: go_out(zones[index]*EDGE)

func go_out(radius:float):
	pivot_goal=Vector3.ZERO
	reach_goal=clampf(radius*2.45,6.,HOME[2])

func home():
	release()
	still=0.
	pivot_goal=Vector3.ZERO
	yaw_goal=yaw+wrapf(HOME[0]-yaw,-PI,PI)
	pitch_goal=HOME[1]
	reach_goal=HOME[2]

func build_strip():
	strip_counts=state.bodies.duplicate()
	clear(strip_tiles)
	family_grid(strip_tiles,0,0,18,43.8,48.,32.,strip_counts,focus_kind,highlight)

func toggle_desk():
	desk.visible=not desk.visible

func over_desk(point:Vector2)->bool:
	if not desk.visible: return false
	for node in desk.get_children():
		if node is Panel and node.visible and Rect2(node.position,node.size).has_point(point): return true
	return false

func refresh_card():
	card.show()
	var landmark:String=selected.get("landmark","")
	var kind:int=selected.kind
	if Stellar.is_star(kind) and int(selected.get("phase",0))==3: kind=Stellar.remnant_kind(kind,selected.slot)
	card_medal.texture=portraits.image(kind)
	card_name.text=landmark if landmark!="" else C.NAMES[selected.kind]
	card_name.add_theme_font_size_override("font_size",22 if card_name.text.length()<20 else 17)
	card_kind.text=Stellar.stage_name(selected.kind,selected.phase) if Stellar.is_star(selected.kind) else C.NAMES[selected.kind] if landmark!="" else "Reconstruit par l’Arche"
	card_facts[0][0].text="Distance"
	card_facts[0][1].text=Astro.length_text(selected.distance_m)
	card_facts[1][0].text="Diamètre"
	card_facts[1][1].text=Astro.length_text(selected.diameter_m)
	for row in card_facts: row[1].add_theme_font_size_override("font_size",17 if row[1].text.length()<18 else 14)
	var children:int=rocks.orbit_children(selected,true).size()
	if selected.get("orbit",false):
		var parent:Dictionary=selected.orbit_parent
		card_text.text="En orbite autour de %s." % (parent.landmark if parent.get("landmark","")!="" else C.NAMES[parent.kind].to_lower())
	elif children>0: card_text.text="%d corps tournent autour de lui." % children if children>1 else "Un corps tourne autour de lui."
	elif float(selected.quantity)>1.: card_text.text="Ce point en représente %s." % C.compact(selected.quantity)
	else:
		var text:String=Landmarks.history(landmark) if landmark!="" else Atlas.BODY_TEXT[selected.kind]
		var stop:=text.find(". ",30)
		card_text.text=text.substr(0,stop+1) if stop>0 else text

# ---- Commandes ----

func steer(event:InputEvent):
	if event is InputEventMouse: pointer=event.position-Vector2(Frame.side,0.)
	if event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			change_zoom(pow(1.17,event.factor if event.button_index==MOUSE_BUTTON_WHEEL_UP else -event.factor),pointer)
		elif event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			if event.pressed:
				pressed=event.button_index
				dragged=false
				origin=pointer
				if event.double_click and event.button_index==MOUSE_BUTTON_LEFT and not selected.is_empty():
					pressed=0
					watch_selected()
			else:
				if pressed==MOUSE_BUTTON_LEFT and not dragged and pick(pointer).is_empty(): release()
				pressed=0
	elif event is InputEventMouseMotion and pressed!=0:
		if dragged or origin.distance_to(pointer)>4.:
			dragged=true
			still=0.
			if pressed==MOUSE_BUTTON_LEFT:
				yaw_goal-=event.relative.x*.0062
				pitch_goal=clampf(pitch_goal+event.relative.y*.0052,-1.45,1.45)
			else:
				slide(-event.relative)
	elif event is InputEventMagnifyGesture: change_zoom(event.factor,pointer)
	elif event is InputEventPanGesture: change_zoom(pow(1.08,-event.delta.y),pointer)

func slide(travel:Vector2):
	var unit:=reach*tan(deg_to_rad(LENS*.5))/440.
	pivot_goal=(pivot_goal+(camera.global_basis.x*travel.x-camera.global_basis.y*travel.y)*unit).limit_length(EDGE)

## Le grossissement plonge vers ce que montre le curseur.
func change_zoom(factor:float,at:=Vector2(720,440)):
	still=0.
	var closest:=.6
	if not selected.is_empty() and faces.has(selected.render_id): closest=faces[selected.render_id].size*1.7
	var next:=clampf(reach_goal/factor,closest,340.)
	var ratio:=next/reach_goal
	reach_goal=next
	if factor>1.:
		if not selected.is_empty() and pivot_goal.distance_to(faces[selected.render_id].place)<.01: return
		var away:=(at-Vector2(720,440))/440.*tan(deg_to_rad(LENS*.5))
		var ray:=(camera.global_basis*Vector3(away.x,-away.y,-1.))
		var goal:=pivot_goal
		# Un astre proche du curseur attire la molette : on ne plonge pas dans le vide.
		var near:=face_at(at,70.*bulk*bulk)
		if not near.is_empty(): goal=faces[near.render_id].place
		elif absf(ray.y)>.02:
			var depth:=-camera.global_position.y/ray.y
			if depth>0.: goal=(camera.global_position+ray*depth).limit_length(EDGE)
		pivot_goal=pivot_goal.lerp(goal,1.-ratio)
	# En reculant, on retrouve l'univers entier, centré sur l'Arche.
	else: pivot_goal=pivot_goal.limit_length(EDGE*1.4*maxf(0.,1.-next/HOME[2]))

func handle_key(event:InputEventKey)->bool:
	match event.keycode:
		KEY_SPACE,KEY_I: toggle_desk()
		KEY_TAB: cycle(-1 if event.shift_pressed else 1)
		KEY_HOME: home()
		KEY_EQUAL,KEY_KP_ADD,KEY_PLUS: change_zoom(1.5)
		KEY_MINUS,KEY_KP_SUBTRACT: change_zoom(1./1.5)
		KEY_ENTER,KEY_O: watch_selected()
		KEY_ESCAPE,KEY_BACKSPACE:
			if selected.is_empty() and reach_goal>HOME[2]*.9: return false
			if selected.is_empty(): home()
			else: release()
		_: return false
	return true

# ---- Noms ----

func draw_ink():
	if not desk.visible and still>2.5: return
	var busy:Array=[]
	if not selected.is_empty() and faces.has(selected.render_id):
		var face:Dictionary=faces[selected.render_id]
		if not camera.is_position_behind(face.place):
			var at:=to_screen(face.place)
			var size:=maxf(13.,pixels(shown_size(face),face.place)*(.30 if selected.kind>=16 else .5)+9.)
			# De près, l'astre se suffit : l'anneau s'efface.
			if size<130.: ink.draw_arc(at,size,0.,TAU,96,Color(SAND,.85*(1.-smoothstep(60.,130.,size))),1.8,true)
			write(busy,at+Vector2(0.,minf(size,330.)+22.),title_of(selected),17,Color(WHITE,.96),true)
	if not hovered.is_empty() and not is_same(hovered,selected) and faces.has(hovered.render_id):
		var face:Dictionary=faces[hovered.render_id]
		var at:=to_screen(face.place)
		write(busy,at+Vector2(0.,maxf(9.,pixels(shown_size(face),face.place)*.5)+18.),title_of(hovered),16,Color(WHITE,.96),true)
	if not camera.is_position_behind(Vector3.ZERO): write(busy,to_screen(Vector3.ZERO)+Vector2(0.,30.),"L’Arche",15,Color(SAND,.95),false,heavy)
	# Les échelles se lisent sur le bord avant du disque.
	var toward:=Vector3(camera.global_position.x-pivot.x,0.,camera.global_position.z-pivot.z)
	if toward.length()>.01 and absf(pitch)>.12:
		toward=toward.normalized()
		for i in 4:
			# En éventail, pour que les quatre noms ne s'empilent pas.
			var spot:=toward.rotated(Vector3.UP,(i-1.5)*.36)*zones[i]*EDGE
			if camera.is_position_behind(spot) or state.cycle_count=="0": continue
			if job.is_empty() and not has_region(i): continue
			write(busy,to_screen(spot)+Vector2(0.,16.),REGIONS[i][0],14,Color(SAND,.9),false)
	var named:Array=[]
	for id in faces:
		var face:Dictionary=faces[id]
		if face.show<.6 or face.entry.get("landmark","")=="" or is_same(face.entry,selected) or is_same(face.entry,hovered) or camera.is_position_behind(face.place): continue
		named.append([pixels(shown_size(face),face.place),face])
	named.sort_custom(func(a,b): return a[0]>b[0])
	for item in named.slice(0,26):
		if item[0]<7.: break
		write(busy,to_screen(item[1].place)+Vector2(0.,item[0]*.5+15.),item[1].entry.landmark,14,Color(WHITE,clampf(item[0]/24.,.82,.96)),false,heavy)

func has_region(index:int)->bool:
	for kind in range(REGIONS[index][1],REGIONS[index][2]+1):
		if state.bodies[kind]!="0": return true
	return false

func title_of(entry:Dictionary)->String:
	return entry.landmark if entry.get("landmark","")!="" else C.NAMES[entry.kind]

func write(busy:Array,at:Vector2,text:String,size:int,color:Color,always:bool,font:Font=null):
	if font==null: font=heavy if always else regular
	var width:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var start:=at-Vector2(width*.5,0.)
	var area:=Rect2(start-Vector2(7.,size),Vector2(width+14.,size+7.))
	if over_desk(start) or over_desk(start+Vector2(width,0.)): return
	if not always:
		for other in busy: if other.intersects(area): return
	busy.append(area)
	color.a*=smoothstep(.4,1.,opening)
	ink.draw_string_outline(font,start,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,5,Color(0,0,0,.8*color.a))
	ink.draw_string(font,start,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)
