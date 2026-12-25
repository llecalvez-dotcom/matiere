extends Node3D
## Fond du ciel : la lumière des astres trop nombreux et trop lointains pour être
## dessinés un par un. Rien ne brille sans source : débris, comètes, lunes et planètes
## ne donnent aucune lumière, le ciel reste donc noir jusqu'à la première étoile.
## Chaque couleur vient ensuite d'un astre envoyé (voir grow et tints). Après le film
## de fin, il est complet. Rien ici n'est compté, ni soumis à la gravité.
## Les images sont peintes par tools/horizon.gd ; horizon_lens.gd les repeint en
## détail pour le télescope.
const Frame=preload("frame.gd")
const RADIUS:=190. # Au-delà du dernier astre projeté (environ 116 m).
const RISE:=9.     # Secondes d'apparition.
const DAWN:=.012   # Lumière gagnée par seconde : on la sent venir, on ne la voit pas sauter.
## Les premiers nuages naissent dans ce sens-là : on les amène face aux baies.
const BIRTHPLACE:=105.
const STARS:=9000
const GALAXIES:=430
## Azimut, hauteur, taille en degrés, case de la planche, inclinaison à l'écran.
const GIANTS:=[
	[-23.,13.,10.5,1,.50],[24.,16.,5.2,7,.2],[-64.,5.,4.6,4,-.32],[-36.,-9.,3.4,3,1.1],
	[118.,10.,8.,6,-.45],[165.,2.,5.4,0,0.],[-120.,14.,7.,11,.8],[-168.,17.,4.8,8,.35],
	[-88.,-6.,4.2,2,0.],[62.,19.,4.4,9,-.7],[140.,24.,3.6,12,0.],[-8.,29.,3.2,5,.6]]
## Amas de galaxies : azimut, hauteur, étendue en degrés, nombre.
const CLUSTERS:=[[-6.,19.,3.4,30],[-54.,24.,3.8,26],[46.,9.,2.8,22],[-140.,-4.,4.,30],[100.,-7.,3.4,24],[178.,24.,4.,28]]
## Nébuleuses du panorama : azimut, hauteur, rayon en radians, nom de famille.
## L'ordre est aussi celui de leur apparition.
const NEBULAE:=[[-46.,13.,.105],[33.,-7.,.080],[-12.,-24.,.085],[-72.,17.,.105],[-104.,8.,.120],[104.,17.,.100],[152.,14.,.105],[-152.,4.,.115],[128.,3.,.115],[-128.,21.,.095]]
## Lumière de chaque sorte d'étoile, de la plus froide à la plus chaude, et part qu'elle
## prend dans l'éclat total : une étoile massive éclaire bien plus qu'une naine rouge.
const LIGHTS:={"red":[Vector3(1.,.27,.10),.5],"orange":[Vector3(1.,.50,.22),1.],"solar":[Vector3(1.,.84,.62),1.6],"blue":[Vector3(.50,.69,1.),3.]}
const HYDROGEN:=Vector3(.78,.15,.17)  # Raie rouge de l'hydrogène ionisé (656 nm).
const OXYGEN:=Vector3(.22,.80,.66)    # Raie verte de l'oxygène ionisé (501 nm).
## matter : poussière et gaz éclairés. red à blue : étoiles de chaque couleur. ion, oxygen :
## gaz allumés par les ultraviolets. hue : couleurs propres du panorama.
const LAYERS:=["matter","stars","band","bloom","galaxies","red","orange","solar","blue","ion","oxygen","hue"]
var level:=nothing()
var goal:=nothing()
var complete:=false
var sparkle:=1.                # Points du ciel : 1 variés, 0 comme dans l'univers achevé.
var lens:Node
var camera:Camera3D
var places:Array=[]            # Galaxies du fond : direction, taille en degrés, case, délai.
var sky:ShaderMaterial
var star_layer:ShaderMaterial
var galaxy_layer:ShaderMaterial
var galaxies:MultiMeshInstance3D
var materials:Array=[]
var turn:=0.
var rising:=0.
var active:=false
var zoom:=1.
var searching:=false
var points:ShaderMaterial        # Points des astres trop petits, dessinés par rocks.gd.
var opaque_points:Shader
var glowing_points:Shader

static func nothing()->Dictionary:
	var out:={}
	for key in LAYERS: out[key]=0.
	return out

static func toward_sky(yaw:float,height:float)->Vector3:
	yaw=deg_to_rad(yaw)
	height=deg_to_rad(height)
	return Vector3(sin(yaw)*cos(height),sin(height),-cos(yaw)*cos(height))

func _init(): hide()

func material_for(path:String,priority:int)->ShaderMaterial:
	var material:=ShaderMaterial.new()
	material.shader=load(path)
	material.render_priority=priority
	materials.append(material)
	return material

func add_layer(mesh_node:GeometryInstance3D,material:ShaderMaterial):
	mesh_node.material_override=material
	mesh_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_node)

func prepare():
	if not materials.is_empty(): return
	# Devant un ciel clair, un astre mal éclairé ferait un point noir : il s'ajoute
	# alors à la lumière du fond au lieu de la masquer.
	opaque_points=points.shader
	glowing_points=Shader.new()
	glowing_points.code=opaque_points.code.replace("depth_draw_opaque","depth_draw_never, blend_add")
	var dome:=MeshInstance3D.new()
	var sphere:=SphereMesh.new()
	sphere.radius=RADIUS
	sphere.height=RADIUS*2.
	sphere.radial_segments=48
	sphere.rings=24
	dome.mesh=sphere
	sky=material_for("res://horizon_sky.gdshader",-110)
	sky.set_shader_parameter("panorama",load("res://horizon_sky.webp"))
	sky.set_shader_parameter("veil_map",load("res://horizon_matter.webp"))
	sky.set_shader_parameter("order_map",load("res://horizon_order.webp"))
	var clouds:Array[Vector4]=[]
	for cloud in NEBULAE:
		var at:=toward_sky(cloud[0],cloud[1])
		clouds.append(Vector4(at.x,at.y,at.z,cos(cloud[2]*2.1)))
	sky.set_shader_parameter("nebulae",clouds)
	lens=preload("horizon_lens.gd").new()
	add_child(lens)
	lens.prepare(load("res://horizon_order.webp"))
	for view in lens.views: view.material.set_shader_parameter("nebulae",clouds)
	add_layer(dome,sky)
	var random:=RandomNumberGenerator.new()
	random.seed=2026
	# Même plan que dans tools/horizon.gd.
	var heart:=toward_sky(7.,3.)
	var side:=heart.cross(Vector3.UP).normalized()
	var pole:=heart.cross(side*cos(.56)+side.cross(heart)*sin(.56)).normalized()
	sky.set_shader_parameter("pole",pole)
	for view in lens.views: view.material.set_shader_parameter("pole",pole)
	var stars:=MeshInstance3D.new()
	stars.mesh=star_field(random,pole)
	star_layer=material_for("res://horizon_stars.gdshader",-109)
	add_layer(stars,star_layer)
	var field:=MultiMeshInstance3D.new()
	galaxies=field
	field.multimesh=galaxy_field(random,pole)
	galaxy_layer=material_for("res://horizon_galaxies.gdshader",-108)
	galaxy_layer.set_shader_parameter("sheet",load("res://horizon_galaxies.webp"))
	add_layer(field,galaxy_layer)

func anywhere(random:RandomNumberGenerator)->Vector3:
	var height:=random.randf_range(-1.,1.)
	var angle:=random.randf_range(0.,TAU)
	var ring:=sqrt(1.-height*height)
	return Vector3(cos(angle)*ring,height,sin(angle)*ring)

func star_field(random:RandomNumberGenerator,pole:Vector3)->ArrayMesh:
	var places:=PackedVector3Array()
	var colors:=PackedColorArray()
	var sizes:=PackedVector2Array()
	var heats:=PackedVector2Array()
	while places.size()<STARS:
		var place:=anywhere(random)
		if random.randf()>.26+.74*exp(-pow(place.dot(pole)/.24,2.)): continue
		# Beaucoup d'étoiles faibles, très peu de brillantes.
		var flux:=minf(1.,.012*pow(random.randf_range(.0005,1.),-.62))
		var heat:=random.randf()
		var tone:=Color("ffb27a").lerp(Color("fff1dc"),heat/.45) if heat<.45 else Color("fff1dc").lerp(Color("a9c4ff"),(heat-.45)/.55)
		places.append(place*RADIUS*.985)
		colors.append(Color(tone,clampf(.24+flux*1.6,0.,1.)))
		sizes.append(Vector2(random.randf(),1.5+7.5*pow(flux,.72)))
		heats.append(Vector2(heat,0.))
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=places
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=sizes
	arrays[Mesh.ARRAY_TEX_UV2]=heats
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS,arrays)
	return mesh

func galaxy_field(random:RandomNumberGenerator,pole:Vector3)->MultiMesh:
	var list:=[]
	for giant in GIANTS: list.append([toward_sky(giant[0],giant[1]),giant[2],giant[3],giant[4],1.])
	for cluster in CLUSTERS:
		var centre:=toward_sky(cluster[0],cluster[1])
		for i in cluster[3]:
			var away:float=pow(random.randf(),.8)*deg_to_rad(cluster[2])
			var place:=(centre+anywhere(random)*away).normalized()
			var cell:int=[12,13,14][random.randi()%3] if random.randf()<.72 else random.randi()%12
			list.append([place,(1.9 if i==0 else random.randf_range(.22,.80)),12 if i==0 else cell,random.randf_range(0.,TAU),random.randf_range(.6,1.)])
	while list.size()<GALAXIES:
		var place:=anywhere(random)
		# La poussière de la bande cache ce qui se trouve derrière elle.
		if absf(place.dot(pole))<.16: continue
		var size:=minf(3.,.22*pow(random.randf_range(.004,1.),-.55))
		list.append([place,size,random.randi()%16,random.randf_range(0.,TAU),random.randf_range(.45,1.)])
	var field:=MultiMesh.new()
	field.transform_format=MultiMesh.TRANSFORM_3D
	field.use_custom_data=true
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	field.mesh=quad
	field.instance_count=list.size()
	for i in list.size():
		var item:Array=list[i]
		var place:Vector3=item[0]
		var frame:=Basis.looking_at(place,Vector3.UP)*Basis(Vector3.BACK,item[3])
		var width:=2.*RADIUS*.97*tan(deg_to_rad(item[1]*.5))
		field.set_instance_transform(i,Transform3D(frame.scaled_local(Vector3.ONE*width),place*RADIUS*.97))
		var tone:=random.randf()
		var delay:=random.randf()
		# La première galaxie lancée allume la plus grande spirale.
		if i<GIANTS.size(): delay=pow(float(i)/GIANTS.size(),1.3)
		field.set_instance_custom_data(i,Color(item[2],item[4],tone,delay))
		places.append([place,item[1],int(item[2]),delay,item[4],tone])
	return field

## Efface une galaxie peinte pendant que le télescope montre la vraie à sa place.
func dim(index:int,amount:float):
	var item:Array=places[index]
	galaxies.multimesh.set_instance_custom_data(index,Color(item[2],item[4]*(1.-amount),item[5],item[3]))

## Ce que chaque sorte d'astre ajoute vraiment à la lumière du ciel. Les familles 0 à 6
## et les trous noirs n'en donnent aucune : elles ne comptent pas ici.
func grow(bodies:Array,quotas:Array,finished:bool):
	complete=finished
	goal=nothing()
	if finished:
		for key in LAYERS: goal[key]=1.
		goal.matter=0.
		return
	var share:=[]
	for i in bodies.size():
		share.append(0. if bodies[i]=="0" else .04+.96*clampf(log(1.+float(bodies[i]))/log(1.+float(quotas[i])),0.,1.))
	# Les étoiles isolées, chacune à la couleur de sa température.
	goal.red=share[7]
	goal.orange=share[8]
	goal.solar=share[9]
	goal.blue=maxf(share[10],.5*maxf(share[11],share[12]))
	goal.stars=.95*union([[.30,share[7]],[.40,share[8]],[.55,share[9]],[.65,share[10]],[.15,share[11]],[.10,share[12]]])
	# La bande : la somme des étoiles trop lointaines pour être séparées.
	goal.band=.97*union([[.24,share[7]],[.34,share[8]],[.46,share[9]],[.55,share[10]],[.12,share[11]],[.10,share[12]],[.50,share[15]],[.30,share[16]]])
	# La poussière ne se voit qu'éclairée : presque pas par les naines rouges, beaucoup
	# par les étoiles massives, puis par le gaz que rendent les étoiles mortes.
	goal.matter=.92*union([[.14,share[7]],[.34,share[8]],[.62,share[9]],[.95,share[10]],[.20,share[12]],[.60,share[14]],[.20,share[15]]])
	# Il faut des ultraviolets pour allumer un gaz : étoiles massives, étoiles mortes brûlantes.
	goal.ion=union([[1.,minf(1.,share[10]*1.7)],[.8,share[14]],[.3,share[12]]])
	goal.oxygen=union([[1.,minf(1.,share[14]*1.6)],[.5,share[12]],[.25,share[10]]])
	goal.hue=union([[.9,minf(1.,share[10]*1.5)],[.8,share[14]],[.3,share[16]]])
	goal.bloom=minf(.95,share[14]*.75+share[10]*.32+share[12]*.10)
	goal.galaxies=minf(.96,.08+.52*share[16]+.36*share[17]) if share[16]>0. or share[17]>0. else 0.

## Réunion de plusieurs apports : chacun éclaire une part de ce qui restait sombre.
static func union(parts:Array)->float:
	var left:=1.
	for item in parts: left*=1.-item[0]*item[1]
	return 1.-left

func awakened()->bool:
	for key in LAYERS:
		if goal[key]>0.: return true
	return false

## Couleur de l'ensemble des étoiles allumées, la plus forte composante à 1.
func starlight()->Vector3:
	var sum:=Vector3.ZERO
	for key in LIGHTS: sum+=LIGHTS[key][0]*(LIGHTS[key][1]*level[key])
	var most:=maxf(sum.x,maxf(sum.y,sum.z))
	return sum/most if most>0. else Vector3.ZERO

## Teintes du gaz et de la poussière : la poussière renvoie la lumière des étoiles, un peu
## plus le bleu que le rouge ; le gaz ionisé émet la sienne.
func tints()->Dictionary:
	var light:=starlight()
	return {
		"star_tint":light.snapped(Vector3.ONE*.02),
		"cool_tint":(light*Vector3(.34,.44,.60)).snapped(Vector3.ONE*.01),
		"warm_tint":(light*Vector3(.42,.30,.20)).lerp(HYDROGEN,level.ion).snapped(Vector3.ONE*.01),
		"crest_tint":(light*.7).lerp(OXYGEN,level.oxygen).snapped(Vector3.ONE*.01)}

## Lueur du ciel dans l'Arche : rien sans étoile, puis la couleur des astres allumés,
## une lumière bleutée et froide une fois l'univers achevé.
func glow()->Vector3:
	if not active: return Vector3.ZERO
	if complete: return Vector3(.12,.15,.22)*rising
	var hue:=starlight().lerp(HYDROGEN/HYDROGEN.x,.25*level.ion)
	return hue.lerp(Vector3.ONE*(hue.x+hue.y+hue.z)/3.,.35)*.20*presence()

func presence()->float:
	if not active: return 0.
	if complete: return rising
	return clampf(maxf(level.matter,maxf(level.band,level.stars)),0.,1.)*rising

## Âge du ciel, qui éclaire l'Arche peu à peu pendant toute la partie : étoiles, bande, poussière éclairée.
func maturity()->float:
	if not active: return 0.
	if complete: return rising
	return clampf(.40*minf(1.,level.matter/.85)+.30*level.stars+.30*level.band,0.,1.)*rising

## Allume le ciel. `memory` garde son orientation d'une partie à l'autre.
func wake(memory:Dictionary,heading:float,at_once:bool):
	if active: return
	prepare()
	if not memory.has("sky_turn"): memory["sky_turn"]=heading+(0. if complete else deg_to_rad(BIRTHPLACE))
	turn=float(memory.sky_turn)
	rising=1. if at_once else 0. if complete else .30
	if at_once: level=goal.duplicate()
	active=true
	points.shader=glowing_points
	show()

func sleep():
	if not active: return
	active=false
	for key in LAYERS:
		level[key]=0.
		goal[key]=0.
	points.shader=opaque_points
	points.set_shader_parameter("sparkle",0.)
	hide()

func advance(dt:float,heading:float,viewer:Vector3):
	if not active: return
	rising=minf(1.,rising+dt/(RISE if complete else 5.))
	for key in LAYERS: level[key]=goal[key] if complete else move_toward(level[key],goal[key],dt*DAWN)
	sparkle=0. if complete else 1.
	points.set_shader_parameter("sparkle",sparkle)
	position=viewer
	rotation.y=turn-heading
	# Le décor s'efface pendant une recherche ; au télescope il reste lumineux.
	var gain:=.16 if searching else 1.
	for material in materials: material.set_shader_parameter("gain",gain)
	sky.set_shader_parameter("rising",rising)
	# Une étoile de fond n'apparaît que si sa couleur a été envoyée.
	var born:=Vector4.ONE if complete else Vector4(level.red,level.orange,level.solar,level.blue)
	star_layer.set_shader_parameter("born",born*(rising if complete else .70))
	# Sur un ciel encore noir, les premières étoiles ressortent davantage.
	star_layer.set_shader_parameter("young",0. if complete else 1.-smoothstep(.15,.85,level.stars))
	sky.set_shader_parameter("born",born)
	galaxy_layer.set_shader_parameter("rising",rising if complete else (.25+.75*level.galaxies if level.galaxies>0. else 0.))
	var mix:=blend()
	for key in mix: sky.set_shader_parameter(key,mix[key])
	if camera==null: return
	var tall:=tan(deg_to_rad(camera.fov*.5))
	var pixel:=2.*tall/maxf(200.,get_viewport().size.y)
	sky.set_shader_parameter("zoom",zoom)
	sky.set_shader_parameter("pixel",pixel)
	star_layer.set_shader_parameter("zoom",zoom)
	galaxy_layer.set_shader_parameter("pixel",pixel)
	lens.advance(dt,zoom,global_basis.inverse()*camera.global_basis,Vector2(tall*Frame.area().size.x/880.,tall),mix)
	lens.apply(sky)

# Arrondi : le télescope ne repeint pas sa vue à chaque image d'un fondu.
func blend()->Dictionary:
	if complete: return {"band":1.,"bloom":1.,"matter":0.,"spread":0.,"hue":1.}
	var mix:=tints()
	mix.merge({"band":snappedf(level.band,.01),"bloom":snappedf(level.bloom,.01),"hue":snappedf(level.hue,.01),
		"matter":snappedf(1.90*pow(level.matter,.55)*(1.-.74*level.band),.01),"spread":snappedf(.10+.90*pow(level.matter,.70),.01)})
	return mix

## Grand objet du fond sous le curseur : amas, nébuleuse ou galaxie. Vide sinon.
func pick(point:Vector2,view:Camera3D)->Dictionary:
	if not active: return {}
	var ray:=Frame.ray(view,point)
	var local:=(global_basis.inverse()*ray).normalized()
	var pixel:=2.*tan(deg_to_rad(view.fov*.5))/880.
	var best:={}
	var score:=1.
	var shown_galaxies:float=1. if complete else level.galaxies
	for i in places.size():
		var item:Array=places[i]
		if shown_galaxies<=0. or item[3]*.5+.10>shown_galaxies*.75: continue
		var away:float=local.angle_to(item[0])
		var radius:=deg_to_rad(item[1])*.42
		var result:float=away/maxf(radius,15.*pixel)
		# À égalité, la plus grande l'emporte.
		if result<1. and result-item[1]*.03<score:
			score=result-item[1]*.03
			best={"kind":16,"index":i,"direction":item[0],"size":deg_to_rad(item[1]),"cell":item[2]}
	for i in NEBULAE.size():
		if (1. if complete else level.bloom)<i*.08+.06: continue
		var at:=toward_sky(NEBULAE[i][0],NEBULAE[i][1])
		var result:float=local.angle_to(at)/(NEBULAE[i][2]*.95)
		if result<1. and result<score:
			score=result
			best={"kind":14,"index":i,"direction":at,"size":NEBULAE[i][2]*2.,"cell":-1}
	if best.is_empty() and shown_galaxies>.55:
		for i in CLUSTERS.size():
			var at:=toward_sky(CLUSTERS[i][0],CLUSTERS[i][1])
			if local.angle_to(at)<deg_to_rad(CLUSTERS[i][2])*.9: best={"kind":17,"index":i,"direction":at,"size":deg_to_rad(CLUSTERS[i][2]*2.),"cell":-1}
	return best

## Direction d'un objet du fond dans le repère de l'Arche.
func heading_of(spot:Dictionary)->Vector3:
	return (global_basis*(spot.direction as Vector3)).normalized()
