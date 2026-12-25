extends TextureRect
## L'astronaute du menu, entièrement modelé ici à partir de formes simples :
## aucune image extérieure. Il dérive lentement au-dessus de la planète.

const SUIT:=Color("f1ede4")
const SEAM:=Color("8d968e")
const SAGE:=Color("a9c9b2")
## La visière reflète l'horizon de la planète, sauge puis orangé, et l'étoile.
const VISOR:="""shader_type spatial;
void fragment() {
	vec3 r=reflect(-VIEW,NORMAL);
	float h=r.y+.30-.22*r.x+.30*r.x*r.x;
	vec3 rim=mix(vec3(.42,.62,.50),vec3(1.,.46,.17),smoothstep(-.35,.45,r.x));
	float star=pow(max(dot(r,normalize(vec3(-.52,.60,.61))),0.),260.);
	ALBEDO=vec3(.012,.018,.017);
	ROUGHNESS=.09;
	SPECULAR=.6;
	EMISSION=rim*(exp(-abs(h)*26.)*.85+exp(-max(h,0.)*4.5)*step(0.,h)*.16)+vec3(1.,.97,.9)*star*.9;
}"""
var view:=SubViewport.new()
var figure:=Node3D.new()
var limbs:Array=[] # [articulation, axe, amplitude, rythme]
var clock:=0.

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	expand_mode=EXPAND_IGNORE_SIZE
	stretch_mode=STRETCH_SCALE
	view.own_world_3d=true
	view.transparent_bg=true
	view.msaa_3d=Viewport.MSAA_4X
	add_child(view)
	texture=view.get_texture()
	light_scene()
	view.add_child(figure)
	model()
	pose()
	resized.connect(fit)
	fit()

func fit():
	view.size=Vector2i((size*maxf(1.,get_window().size.y/880.)).clamp(Vector2(64,64),Vector2(1200,1200)))

func light_scene():
	var camera:=Camera3D.new()
	camera.fov=26.
	camera.position=Vector3(0,0,5.6)
	view.add_child(camera)
	camera.current=true
	var world:=WorldEnvironment.new()
	var air:=Environment.new()
	var sky:=Sky.new()
	var dome:=ProceduralSkyMaterial.new()
	dome.sky_top_color=Color("1a2422")
	dome.sky_horizon_color=Color("3c4a44")
	dome.ground_horizon_color=Color("7a4426")
	dome.ground_bottom_color=Color("20130c")
	sky.sky_material=dome
	air.background_mode=Environment.BG_CLEAR_COLOR
	air.sky=sky
	air.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	air.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	air.ambient_light_energy=1.1
	world.environment=air
	view.add_child(world)
	# Une étoile en haut à gauche, puis la lueur orangée de l'horizon.
	lamp(Vector3(-38,-32,0),Color("fff6e8"),1.25)
	lamp(Vector3(48,150,0),Color("ff9a58"),1.5)

func lamp(angles:Vector3,color:Color,energy:float):
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=angles
	sun.light_color=color
	sun.light_energy=energy
	view.add_child(sun)

func paint(color:Color,roughness:=.62,metal:=0.)->StandardMaterial3D:
	var skin:=StandardMaterial3D.new()
	skin.albedo_color=color
	skin.roughness=roughness
	skin.metallic=metal
	return skin

func solid(parent:Node3D,mesh:Mesh,at:Vector3,skin:Material,stretch:=Vector3.ONE)->MeshInstance3D:
	var item:=MeshInstance3D.new()
	item.mesh=mesh
	item.position=at
	item.scale=stretch
	item.material_override=skin
	parent.add_child(item)
	return item

func ball(radius:float)->SphereMesh:
	var mesh:=SphereMesh.new()
	mesh.radius=radius
	mesh.height=radius*2.
	return mesh

func band(radius:float,thick:float)->TorusMesh:
	var mesh:=TorusMesh.new()
	mesh.inner_radius=radius-thick
	mesh.outer_radius=radius+thick
	return mesh

## Pavé aux arêtes rondes.
func block(half:Vector3,round_by:float)->ArrayMesh:
	var box:=BoxMesh.new()
	box.size=Vector3.ONE*2.
	box.subdivide_width=11
	box.subdivide_height=11
	box.subdivide_depth=11
	var data:=box.get_mesh_arrays()
	var places:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var core:=half-Vector3.ONE*round_by
	for i in places.size():
		var p:Vector3=places[i]*half
		var inner:=p.clamp(-core,core)
		var way:=(p-inner).normalized()
		places[i]=inner+way*round_by
		normals[i]=way
	data[Mesh.ARRAY_VERTEX]=places
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_TANGENT]=null
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh

## Segment de membre, de l'articulation vers le bas, plus fin au bout. Les plis de
## la combinaison sont des bourrelets, pas des traits.
func sleeve(joint:Node3D,length:float,top:float,low:float,skin:Material):
	for i in 7:
		var k:=i/6.
		var radius:=lerpf(top,low,k)*(1.+.055*(i%2))
		solid(joint,ball(radius),Vector3(0,-length*k,0),skin,Vector3(1.,.92,1.))
	var tube:=CylinderMesh.new()
	tube.top_radius=top*.97
	tube.bottom_radius=low*.97
	tube.height=length
	solid(joint,tube,Vector3(0,-length*.5,0),skin)

func joint(parent:Node3D,at:Vector3,angles:Vector3,axis:Vector3,sway:float,pace:float)->Node3D:
	var node:=Node3D.new()
	parent.add_child(node)
	node.position=at
	node.rotation_degrees=angles
	limbs.append([node,axis,sway,pace,node.rotation_degrees])
	return node

func arm(side:float,shoulder:Vector3,elbow:Vector3,accent:Material,suit:Material,seam:Material):
	var upper:=joint(figure,Vector3(side*.315,.235,0),shoulder,Vector3(0,0,1),2.6*side,.62)
	sleeve(upper,.27,.125,.105,suit)
	solid(upper,band(.112,.016),Vector3(0,-.13,0),accent)
	var fore:=joint(upper,Vector3(0,-.30,0),elbow,Vector3(1,0,0),3.4,.81)
	sleeve(fore,.23,.105,.088,suit)
	solid(fore,band(.088,.017),Vector3(0,-.265,0),seam)
	solid(fore,ball(.088),Vector3(0,-.345,.012),suit,Vector3(.88,1.12,.66))
	solid(fore,ball(.036),Vector3(-side*.068,-.315,.034),suit,Vector3(.9,1.5,.9))

func leg(side:float,hip:Vector3,knee:Vector3,accent:Material,suit:Material,seam:Material):
	var thigh:=joint(figure,Vector3(side*.135,-.36,0),hip,Vector3(1,0,0),2.2*side,.55)
	sleeve(thigh,.33,.155,.125,suit)
	var shin:=joint(thigh,Vector3(0,-.37,0),knee,Vector3(1,0,0),2.6,.70)
	sleeve(shin,.30,.125,.108,suit)
	solid(shin,band(.121,.016),Vector3(0,-.10,0),accent)
	solid(shin,band(.108,.018),Vector3(0,-.34,0),seam)
	solid(shin,block(Vector3(.095,.085,.165),.075),Vector3(0,-.435,.055),suit)
	solid(shin,ball(.1),Vector3(0,-.505,.055),seam,Vector3(1.02,.24,1.76))

func model():
	var suit:=paint(SUIT)
	var seam:=paint(SEAM,.42,.35)
	var sage:=paint(SAGE,.55)
	# Buste, bassin et autonomie dorsale.
	solid(figure,block(Vector3(.30,.33,.205),.17),Vector3(0,.075,0),suit)
	solid(figure,ball(.245),Vector3(0,-.265,0),suit,Vector3(1.05,.80,.84))
	solid(figure,band(.232,.017),Vector3(0,-.205,0),seam,Vector3(1.08,1.,.86))
	solid(figure,block(Vector3(.265,.375,.135),.085),Vector3(0,.13,-.285),suit)
	solid(figure,block(Vector3(.18,.030,.02),.018),Vector3(0,.33,-.425),sage)
	# Console de poitrine.
	solid(figure,block(Vector3(.125,.080,.045),.030),Vector3(0,.035,.215),seam)
	for i in 3: solid(figure,ball(.017),Vector3(-.06+i*.06,.045,.262),sage if i==0 else suit)
	# Casque : bulle blanche, visière sombre qui prend la lueur de l'horizon.
	solid(figure,band(.185,.030),Vector3(0,.42,.005),seam)
	solid(figure,ball(.262),Vector3(0,.63,0),suit)
	var shader:=Shader.new()
	shader.code=VISOR
	var visor:=ShaderMaterial.new()
	visor.shader=shader
	solid(figure,ball(.232),Vector3(0,.632,.062),visor,Vector3(.98,.90,.96))
	for side in [-1.,1.]: solid(figure,block(Vector3(.026,.062,.050),.024),Vector3(side*.262,.63,.0),seam)
	arm(-1.,Vector3(-18,0,-58),Vector3(-42,0,-8),sage,suit,seam)
	arm(1.,Vector3(-34,0,32),Vector3(-58,0,10),suit,suit,seam)
	leg(-1.,Vector3(-30,0,-9),Vector3(46,0,0),suit,suit,seam)
	leg(1.,Vector3(-6,0,11),Vector3(30,0,0),sage,suit,seam)

func pose():
	figure.position=Vector3(.02,.06+.035*sin(clock*.55),0)
	figure.rotation_degrees=Vector3(-10.+4.*sin(clock*.31),24.+13.*sin(clock*.23),-24.+5.*sin(clock*.19))
	for item in limbs: item[0].rotation_degrees=item[4]+item[1]*item[2]*sin(clock*item[3]+item[2])

func _process(dt):
	clock+=dt
	pose()
