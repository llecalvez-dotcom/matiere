extends RefCounted
## Machines de l'Arche. Toutes parlent la même langue : un corps blanc et sobre,
## la matière visible derrière du verre, le rang en segments et la progression en
## filet clair sur le pupitre. Les valeurs affichées viennent de l'état du jeu.
const FLOOR:=-1.505
const TURN:=72
# Teinte de la matière selon le palier du collecteur.
const STAGES:=["dbe6d8","b4cfb9","e6cf98","f2aa6e","e8808c","b99be4"]
const SOURCE:=Color("dbe6d8") # Hydrogène neutre : une brume claire.
const FAMILY:=["c98a55","c98a55","7fd0e6","b9bcc0","e0693a","55c4cf","e0a868","ff5a34","ff8f3c","ffc65a","7fa8ff","cfe0ff","7fc4ff","ff8a3a","e0709a","ffcf74","9fb4ff","b9a8ff"]
const GAUGES:={0:[8,4],1:[35,5],2:[18,6],3:[8,4],4:[18,6],5:[18,6]}
var space:Node3D
var bodies:Dictionary={} # id : {vessels, grains, gauge, ...}
var fluids:Array=[] # {glass, grains, phase, speed, energy, fill} et leurs cibles
var gauges:Dictionary={}
var fills:Dictionary={}
var clock:=0.
var click_glow:=0.
var surge:=0. # Éclat de la colonne quand de la matière est versée dans le collecteur.
var matter:Dictionary={}
var reservoirs:Array[Node3D]=[]
var board:Node3D # Vitrines des Automates, face au joueur.
var works:ShaderMaterial
var archive:ShaderMaterial
const tome=preload("tome.gd")
var book:Node3D # Le livre ancien de l'Atlas.
var leaves:Array=[]
var pool:ShaderMaterial
var pool_heat:=.2
var pool_color:=Color("ff8a3a")
var buzzer:Node3D
var globe:Node3D
var crown:Node3D

# ---- Matériaux ----
# Blanc lisse partout. Le métal satiné porte, le cuivre chauffe. Le chêne et le
# laiton restent à l’Atlas, au plan de travail du laboratoire et à la banquette.
const FINISHES:={
	"@gres":{"pattern":7,"base":"eceae2","base2":"8d8578","gloss":.86,"mirror":.055}, # Pierre blanche à éclats : toutes les machines.
	"@email":{"pattern":0,"base":"e9e8e2","gloss":.80,"mirror":.045},
	"@satin":{"pattern":0,"base":"d3d5cf","gloss":.66,"mirror":.16},
	"@cuivre":{"pattern":1,"base":"e59a6c","gloss":.74,"mirror":.62,"tinted":1.},
	"@laiton":{"pattern":1,"base":"e2ba6c","gloss":.72,"mirror":.58,"tinted":1.},
	"@chene":{"pattern":4,"base":"c79a66","base2":"8a5f38","gloss":.60,"mirror":.035},
	"@lisse":{"pattern":4,"grain":2,"base":"c79a66","base2":"8a5f38","gloss":.60,"mirror":.035},
	"@noyer":{"pattern":4,"base":"9a6a42","base2":"5c3a22","gloss":.62,"mirror":.035},
	"@sol":{"pattern":8,"base":"c9c3b5","base2":"6f675a","gloss":.70,"mirror":.04},
	"@voute":{"pattern":2,"base":"b9beb2","gloss":.20,"mirror":.0}, # Feutre clair du plafond.
	"@allege":{"pattern":2,"base":"66756b","gloss":.30,"mirror":.02}, # Bas des murs.
	"@trait":{"pattern":0,"base":"333b36","gloss":.40,"mirror":.03}, # Contours des vitres et soufflet.
	"@coussin":{"pattern":2,"base":"8d9f92","gloss":.20,"mirror":.0},
	"@fonte":{"pattern":5,"base":"25282a","base2":"474b4c","gloss":.36,"mirror":.10},
	"@laque":{"pattern":0,"base":"c4170f","gloss":.96,"mirror":.06},
	"@ecran":{"pattern":0,"base":"151b18","gloss":.42,"mirror":.025},
	"@joint":{"pattern":2,"base":"17191a","gloss":.18,"mirror":.02}}

func finish(key:String)->ShaderMaterial:
	var result:=ShaderMaterial.new()
	result.shader=preload("finish.gdshader")
	var recipe:Dictionary=FINISHES[key]
	for name in recipe:
		result.set_shader_parameter(name,Color(recipe[name]) if recipe[name] is String else recipe[name])
	return result

# ---- Formes ----

# Les angles du profil sont adoucis : aucune arête vive ni facette visible.
func soften(profile:Array)->Array:
	for pass_index in 3:
		var smooth:Array=[profile[0]]
		for i in range(profile.size()-1):
			var a:Vector2=profile[i]
			var b:Vector2=profile[i+1]
			# Un long segment garde sa ligne droite ; seul son bout s'arrondit.
			var cut:=minf(.25,.022/maxf(.001,a.distance_to(b)))
			smooth.append(a.lerp(b,cut))
			smooth.append(b.lerp(a,cut))
		smooth.append(profile[-1])
		profile=smooth
	return profile

func turned(parent:Node3D,profile:Array,color:String)->MeshInstance3D:
	profile=soften(profile)
	var rows:Array=[]
	for p in profile:
		var row:=PackedVector3Array()
		for i in TURN: row.append(Vector3(cos(TAU*i/TURN)*p.x,p.y,sin(TAU*i/TURN)*p.x))
		rows.append(row)
	return space.shell.skin(rows,true,color,parent)

func pipe(parent:Node3D,path:Array,radius:float,color:String,flat:=1.)->MeshInstance3D:
	var rows:Array=[]
	var side:=Vector3.ZERO
	for i in path.size():
		var along:Vector3=(path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		if i==0: side=along.cross(Vector3.UP if absf(along.y)<.9 else Vector3.RIGHT).normalized()
		side=(side-along*side.dot(along)).normalized()
		var up:=along.cross(side)
		var row:=PackedVector3Array()
		for k in 14: row.append(path[i]+(side*cos(TAU*k/14.)*flat+up*sin(TAU*k/14.))*radius)
		rows.append(row)
	return space.shell.skin(rows,true,color,parent)

# Passe par les mêmes points, sans coude visible.
func supple(path:Array,cuts:=5)->Array:
	var result:Array=[path[0]]
	for i in path.size()-1:
		for k in cuts: result.append(path[i].cubic_interpolate(path[i+1],path[maxi(0,i-1)],path[mini(path.size()-1,i+2)],(k+1.)/cuts))
	return result

func arch(radius:float,from:float,to:float,center:Vector3,steps:=40)->Array:
	var path:Array=[]
	for i in steps+1:
		var angle:=deg_to_rad(lerpf(from,to,float(i)/steps))
		path.append(center+Vector3(cos(angle)*radius,sin(angle)*radius,0.))
	return path

func panel(parent:Node3D,size:Vector2,shader:Shader)->ShaderMaterial:
	var plane:=QuadMesh.new()
	plane.size=size
	var node:=MeshInstance3D.new()
	node.mesh=plane
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta("matter",true)
	var result:=ShaderMaterial.new()
	result.shader=shader
	node.material_override=result
	parent.add_child(node)
	return result

# Récipient de verre rempli de matière, avec ses microbilles en circulation.
func vessel(parent:Node3D,center:Vector3,radius:float,height:float,beads:int,round_shape:=false,dense:=1.)->Dictionary:
	var glass:=MeshInstance3D.new()
	if round_shape:
		var sphere:=SphereMesh.new()
		sphere.radius=radius
		sphere.height=radius*2.
		glass.mesh=sphere
	else:
		var tube:=CylinderMesh.new()
		tube.top_radius=radius
		tube.bottom_radius=radius
		tube.height=height
		tube.cap_top=false
		tube.cap_bottom=false
		glass.mesh=tube
	glass.set_meta("matter",true)
	glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var skin:=ShaderMaterial.new()
	skin.shader=preload("vessel.gdshader")
	glass.material_override=skin
	parent.add_child(glass)
	glass.position=center
	var materials:Array=[skin]
	if beads>0:
		var quad:=QuadMesh.new()
		quad.size=Vector2(2.,2.)
		var swarm:=MultiMesh.new()
		swarm.transform_format=MultiMesh.TRANSFORM_3D
		swarm.mesh=quad
		swarm.instance_count=beads
		for i in beads: swarm.set_instance_transform(i,Transform3D.IDENTITY)
		var grains:=MultiMeshInstance3D.new()
		grains.multimesh=swarm
		grains.custom_aabb=AABB(-Vector3(radius,height*.5,radius),Vector3(radius*2.,height,radius*2.))
		grains.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var look:=ShaderMaterial.new()
		look.shader=preload("grains.gdshader")
		look.set_shader_parameter("flow",1 if round_shape else 0)
		grains.material_override=look
		glass.add_child(grains)
		materials.append(look)
	skin.set_shader_parameter("shape",1 if round_shape else 0)
	skin.set_shader_parameter("density",dense)
	for item in materials:
		item.set_shader_parameter("radius",radius)
		item.set_shader_parameter("low",-height*.5)
		item.set_shader_parameter("high",height*.5)
	var fluid:={"node":glass,"materials":materials,"phase":randf()*9.,"speed":.4,"energy":.4,"fill":1.,"to_speed":.4,"to_energy":.4,"to_fill":1.,"color":Color.WHITE,"to_color":Color(STAGES[0])}
	fluids.append(fluid)
	return fluid

func pour(fluid:Dictionary,fill:float,speed:float,energy:float,color:Color):
	fluid.to_fill=clampf(fill,0.,1.)
	fluid.to_speed=speed
	fluid.to_energy=energy
	fluid.to_color=color

# Plaque à coins ronds, vue de face : le même dessin que les panneaux de l’interface.
func slab(parent:Node3D,center:Vector3,size:Vector2,depth:float,corner:float,color:String)->MeshInstance3D:
	var outline:Array[Vector2]=[]
	for quarter in 4:
		var middle:=Vector2(1. if quarter in [0,3] else -1.,1. if quarter<2 else -1.)*(size*.5-Vector2.ONE*corner)
		for k in 11: outline.append(middle+Vector2.from_angle(PI*.5*(quarter+k/10.))*corner)
	var rows:Array=[]
	var bevel:=minf(.012,depth*.4)
	for step_at in [[0.,depth*.5],[1.,depth*.5,bevel*1.4],[1.,depth*.5,bevel],[1.,depth*.5-bevel*.3,bevel*.3],[1.,depth*.5-bevel,0.],[1.,-depth*.5,0.],[0.,-depth*.5]]:
		var row:=PackedVector3Array()
		for at in outline:
			var spot:Vector2=at*step_at[0]
			if step_at.size()>2: spot-=Vector2(signf(at.x),signf(at.y))*step_at[2]*.7
			row.append(Vector3(spot.x,spot.y,step_at[1]))
		rows.append(row)
	var node:MeshInstance3D=space.shell.skin(rows,true,color,parent)
	node.position=center
	return node

func console(base:Node3D,id:int,center:Vector3,size:Vector2,tilt:float,support:float)->Label3D:
	var desk:=Node3D.new()
	base.add_child(desk)
	desk.position=center
	desk.rotation.x=tilt
	slab(desk,Vector3.ZERO,size,.036,.075,"@email")
	slab(desk,Vector3(0,0,.019),size-Vector2(.034,.034),.012,.060,"@ecran").set_meta("screen",true)
	if support>0.: space.box(desk,Vector3(0,0,-support*.5-.01),Vector3(.088,.060,support),"@satin",.018).name="Bras"
	var scale:=size.y/.36
	space.print_on(desk,Vector3(0,(.082 if id!=3 else .068)*scale,.028),space.NAMES[id],.060*scale,"f7f6f1")
	var caption:Label3D=space.print_on(desk,Vector3(0,.004*scale,.028),"",.050*scale,"b4cfb9")
	var strip:=Node3D.new()
	desk.add_child(strip)
	strip.position=Vector3(0,-.086*scale,.028)
	var wide:=size.x-.17
	var tall:=.050*scale
	var gauge:=panel(strip,Vector2(wide,tall),preload("gauge.gdshader"))
	gauge.set_shader_parameter("count",GAUGES[id][0])
	gauge.set_shader_parameter("group",GAUGES[id][1])
	gauge.set_shader_parameter("aspect",wide/tall)
	strip.get_child(0).set_meta("gauge",true)
	gauges[id]=gauge
	fills[id]=0.
	return caption

func read(id:int,rank:float,progress:float,ready:bool):
	gauges[id].set_shader_parameter("filled",rank)
	gauges[id].set_shader_parameter("progress",clampf(progress,0.,1.))
	gauges[id].set_shader_parameter("ready",1. if ready else 0.)

# ---- Construction ----

func build(id:int,base:Node3D,accent:String)->Dictionary:
	var motor:=Node3D.new()
	base.add_child(motor)
	var ring:MeshInstance3D
	var caption:Label3D
	match id:
		0:
			# Un pied, une coupe et la sphère où l'hydrogène tourne autour du noyau.
			turned(base,[Vector2(.44,FLOOR),Vector2(.44,-1.46),Vector2(.40,-1.44),Vector2(.24,-1.36),Vector2(.17,-1.18),Vector2(.17,-.92),Vector2(.26,-.72),Vector2(.42,-.60),Vector2(.49,-.52),Vector2(.48,-.47),Vector2(.42,-.46),Vector2(.30,-.50),Vector2(0,-.52)],"@gres")
			ring=space.hoop(base,-.468,.452,.007,accent)
			# L'étrier part du bord de la coupe et tient la sphère par le haut.
			for side in [-1.,1.]:
				var yoke:=[Vector3(.440,-.480,0),Vector3(.449,-.36,0),Vector3(.457,-.22,0),Vector3(.461,-.10,0)]+arch(.462,0.,86.,Vector3.ZERO)
				pipe(base,yoke.map(func(at): return Vector3(at.x*side,at.y,0)),.012,"@satin")
				turned(base,[Vector2(0,-.455),Vector2(.026,-.457),Vector2(.028,-.475),Vector2(0,-.476)],"@satin").position.x=side*.441
			turned(base,[Vector2(0,.425),Vector2(.09,.430),Vector2(.115,.448),Vector2(.09,.472),Vector2(0,.478)],"@satin")
			matter.source=vessel(base,Vector3.ZERO,.415,.83,520,true,1.0)
			space.core=motor
			space.atom=space.ball(motor,Vector3.ZERO,.075,"#fff1dc")
			var track:MeshInstance3D=space.hoop(motor,0,.205,.0035,accent)
			track.rotation=Vector3(.73,0,.56)
			space.ball(track,Vector3(.205,0,0),.019,"#fbfaf4")
			for j in 3:
				var layer:MeshInstance3D=space.hoop(motor,0.,.250+j*.045,.0030,space.GLOW)
				layer.rotation=Vector3(.75+j*.49,.3+j*.9,.4+j*.48)
				space.ball(layer,Vector3(.250+j*.045,0,0),.015,"#fbfaf4")
				layer.hide()
				space.click_icons.append(layer)
			caption=console(base,id,Vector3(0,-.75,.50),Vector2(.74,.31),-.48,.40)
		1:
			# Colonne : la matière captée monte avec la part du prochain niveau.
			turned(base,[Vector2(.42,FLOOR),Vector2(.42,-1.46),Vector2(.40,-1.44),Vector2(.34,-1.40),Vector2(.31,-1.25),Vector2(.31,-.86),Vector2(.30,-.80),Vector2(.27,-.775),Vector2(0,-.77)],"@gres")
			ring=space.hoop(base,-.778,.268,.007,accent)
			matter.column=vessel(base,Vector3(0,-.14,0),.245,1.26,520,false,1.05)
			turned(base,[Vector2(0,.49),Vector2(.24,.49),Vector2(.285,.505),Vector2(.30,.54),Vector2(.285,.60),Vector2(.20,.64),Vector2(0,.65)],"@gres")
			for angle in [0.,180.]: space.box(base,Vector3(cos(deg_to_rad(angle))*.272,-.14,0),Vector3(.020,1.28,.030),"@satin",.009)
			# Couronne de captage, entraînée par le débit.
			crown=Node3D.new()
			base.add_child(crown)
			crown.position.y=.638 # Les ailettes reposent sur le chapeau.
			for k in 3:
				var fin:=Node3D.new()
				crown.add_child(fin)
				fin.rotation.y=TAU*k/3.
				space.box(fin,Vector3(.13,.012,0),Vector3(.15,.030,.022),"@satin",.010)
			for j in 5:
				var tier:=Node3D.new()
				motor.add_child(tier)
				tier.position.y=-.60+j*.225
				space.hoop(tier,0.,.254,.006,space.GLOW)
				tier.hide()
				space.auto_icons.append(tier)
			# Réservoirs ajoutés aux paliers 6, 13, 20 et 28.
			for angle in [198.,-18.,234.,-54.]:
				var tank:=Node3D.new()
				base.add_child(tank)
				tank.position=Vector3(cos(deg_to_rad(angle))*.47,0,-sin(deg_to_rad(angle))*.47)
				if angle in [198.,-18.]: tank.position.z=.14
				turned(tank,[Vector2(.105,FLOOR),Vector2(.105,-.93),Vector2(.092,-.905),Vector2(0,-.90)],"@gres")
				turned(tank,[Vector2(0,-.30),Vector2(.092,-.295),Vector2(.105,-.27),Vector2(.095,-.215),Vector2(.05,-.19),Vector2(0,-.185)],"@gres")
				matter["tank%d" % reservoirs.size()]=vessel(tank,Vector3(0,-.60,0),.080,.60,0,false,1.25)
				tank.hide()
				reservoirs.append(tank)
			caption=console(base,id,Vector3(0,-.84,.56),Vector2(.80,.33),-.48,.33)
		2:
			# Mur de vitrines : une par famille, avec son rang et sa production.
			space.box(base,Vector3(0,-1.10,0),Vector3(1.30,.74,.56),"@gres",.09)
			space.box(base,Vector3(0,-1.475,0),Vector3(1.14,.06,.42),"@joint",.02)
			ring=space.box(base,Vector3(0,-.728,.06),Vector3(1.10,.010,.010),accent,.004)
			var wall:=Node3D.new()
			base.add_child(wall)
			wall.position=Vector3(0,-.33,-.06)
			wall.rotation.x=-.10
			slab(wall,Vector3(0,0,-.02),Vector2(1.24,.78),.14,.075,"@gres")
			slab(wall,Vector3(0,0,.050),Vector2(1.17,.71),.014,.050,"@ecran")
			var plate:=Node3D.new()
			wall.add_child(plate)
			plate.position.z=.060
			board=plate
			works=panel(plate,Vector2(1.11,.65),preload("specimens.gdshader"))
			works.set_shader_parameter("stretch",(1.11/6.)/(.65/3.))
			# Tube de sortie : il s'anime quand une chaîne produit.
			var output:=Node3D.new()
			base.add_child(output)
			output.position=Vector3(0,.175,-.10)
			output.rotation.z=PI*.5
			matter.output=vessel(output,Vector3.ZERO,.050,.92,130,false,1.2)
			for side in [-1.,1.]:
				var cuff:=turned(output,[Vector2(0,-.05),Vector2(.050,-.05),Vector2(.060,-.038),Vector2(.060,.038),Vector2(.050,.05),Vector2(0,.05)],"@satin")
				cuff.position.y=side*.49
				space.box(base,Vector3(side*.49,.095,-.10),Vector3(.036,.12,.036),"@satin",.012)
			caption=console(base,id,Vector3(0,-.86,.47),Vector2(.80,.33),-.48,.27)
		3:
			# Buzzer sur sa chambre : un univers comprimé attend sous le bouton.
			turned(base,[Vector2(.27,FLOOR),Vector2(.27,-1.46),Vector2(.25,-1.44),Vector2(.13,-1.38),Vector2(.095,-1.24),Vector2(.10,-1.06),Vector2(.17,-.97),Vector2(.16,-.95),Vector2(0,-.955)],"@gres")
			matter.seed=vessel(base,Vector3(0,-.77,0),.185,.37,240,true,3.2)
			for angle in [15.,165.,90.]:
				var path:Array=[]
				for k in 13:
					var lift:=deg_to_rad(lerpf(-62.,62.,k/12.))
					path.append(Vector3(cos(deg_to_rad(angle))*cos(lift)*.215,-.77+sin(lift)*.215,sin(-deg_to_rad(angle))*cos(lift)*.215))
				pipe(base,path,.010,"@satin")
			turned(base,[Vector2(0,-.59),Vector2(.13,-.60),Vector2(.21,-.575),Vector2(.265,-.52),Vector2(.285,-.46),Vector2(.28,-.41),Vector2(.24,-.395),Vector2(0,-.395)],"@gres")
			ring=space.hoop(base,-.398,.250,.007,accent)
			buzzer=Node3D.new()
			motor.add_child(buzzer)
			turned(motor,[Vector2(.225,-.40),Vector2(.225,-.375),Vector2(.205,-.355),Vector2(.0,-.35)],"@satin")
			turned(buzzer,[Vector2(.13,-.36),Vector2(.13,-.30),Vector2(.175,-.295),Vector2(.190,-.275),Vector2(.186,-.235),Vector2(.155,-.205),Vector2(.09,-.19),Vector2(0,-.186)],"@laque")
			caption=console(base,id,Vector3(0,-.515,.325),Vector2(.44,.215),-.52,.06)
		4:
			# Lutrin, livre ancien ouvert et arche de spécimens rencontrés.
			turned(base,[Vector2(.40,FLOOR),Vector2(.40,-1.455),Vector2(.37,-1.43),Vector2(.20,-1.37),Vector2(.14,-1.22),Vector2(.14,-1.02),Vector2(.22,-.90),Vector2(.30,-.86),Vector2(0,-.85)],"@gres")
			# La table porte toute l'arche : ses tubes tombent à 6 cm du bord.
			space.box(base,Vector3(0,-.82,.03),Vector3(1.62,.09,.70),"@chene",.043)
			space.box(base,Vector3(0,-.876,.03),Vector3(1.40,.035,.52),"@joint",.015)
			ring=space.box(base,Vector3(0,-.80,.379),Vector3(1.36,.012,.012),accent,.005)
			for side in [-1,1]: turned(base,[Vector2(0,-.767),Vector2(.052,-.768),Vector2(.052,-.778),Vector2(0,-.779)],"@laiton").position=Vector3(side*.72,0,-.17)
			var frame:=Vector3(0,-.62,-.17)
			pipe(base,[Vector3(.72,-.80,-.17)]+arch(.72,0.,180.,frame,60)+[Vector3(-.72,-.80,-.17)],.026,"@laiton")
			pipe(base,[Vector3(.52,-.80,-.17)]+arch(.52,0.,180.,frame,60)+[Vector3(-.52,-.80,-.17)],.018,"@laiton")
			var strip:=SurfaceTool.new()
			strip.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in 72:
				for at in [[0,0],[1,0],[0,1],[0,1],[1,0],[1,1]]:
					var u:float=(i+at[0])/72.
					var angle:=PI*(1.-u)
					var r:=lerpf(.70,.54,float(at[1]))
					strip.set_uv(Vector2(u,float(at[1])))
					strip.set_normal(Vector3.BACK)
					strip.add_vertex(frame+Vector3(cos(angle)*r,sin(angle)*r,0.))
			var cases:=MeshInstance3D.new()
			cases.mesh=strip.commit()
			cases.set_meta("matter",true)
			cases.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			archive=ShaderMaterial.new()
			archive.shader=preload("specimens.gdshader")
			archive.set_shader_parameter("columns",18)
			archive.set_shader_parameter("rows",1)
			archive.set_shader_parameter("ranks",false)
			archive.set_shader_parameter("stretch",.68)
			cases.material_override=archive
			base.add_child(cases)
			for k in 19:
				var angle:=PI*k/18.
				var tick:MeshInstance3D=space.box(base,frame+Vector3(cos(angle)*.62,sin(angle)*.62,.004),Vector3(.18,.007,.018),"@laiton",.003)
				tick.rotation.z=angle
			# Atlas en relief : il se densifie avec les pages découvertes.
			globe=Node3D.new()
			base.add_child(globe)
			globe.position=Vector3(0,-.375,-.17)
			matter.atlas=vessel(globe,Vector3.ZERO,.20,.40,300,true,.8)
			# Une tige de laiton le suspend à la clé de l'arche.
			turned(base,[Vector2(0,-.094),Vector2(.016,-.10),Vector2(.0075,-.122),Vector2(.0075,-.160),Vector2(.034,-.170),Vector2(.046,-.182),Vector2(0,-.183)],"@laiton").position.z=-.17
			# Le livre repose sur son pupitre de chêne, retenu par une tringle.
			var desk:=Node3D.new()
			motor.add_child(desk)
			desk.position=Vector3(0,-.682,.075)
			var wedge:=PrismMesh.new()
			wedge.left_to_right=0.
			wedge.size=Vector3(.45,.122,.30)
			space.part(base,wedge,Vector3(0,-.716,.080),"@noyer").rotation.y=-PI*.5
			desk.rotation.x=.24
			for side in [-1,1]:
				var wing:=Node3D.new()
				desk.add_child(wing)
				wing.rotation.z=side*tome.TILT
				space.box(wing,Vector3(side*.150,-.020,0),Vector3(.26,.018,.40),"@chene",.007)
				space.box(wing,Vector3(side*.150,-.014,.206),Vector3(.24,.034,.012),"@laiton",.005)
			book=tome.new()
			desk.add_child(book)
			book.scale=Vector3.ONE*.355
			book.build(space.material("@laiton"))
			caption=console(base,id,Vector3(0,-.94,.50),Vector2(.74,.31),-.48,.43)
		5:
			# Cuve ouverte : le bain nourrit l'assemblage entre deux bras émetteurs.
			turned(base,[Vector2(.48,FLOOR),Vector2(.48,-1.46),Vector2(.45,-1.44),Vector2(.37,-1.38),Vector2(.34,-1.22),Vector2(.36,-1.00),Vector2(.46,-.80),Vector2(.57,-.68),Vector2(.61,-.60),Vector2(.60,-.55),Vector2(.565,-.535),Vector2(.53,-.545)],"@gres")
			# Le cuivre ne tapisse que l'intérieur du bassin, là où il chauffe.
			turned(base,[Vector2(.545,-.540),Vector2(.51,-.540),Vector2(.48,-.565),Vector2(.46,-.60),Vector2(.44,-.64)],"@cuivre")
			ring=space.hoop(base,-.540,.556,.006,accent)
			var bath:=Node3D.new()
			base.add_child(bath)
			bath.position.y=-.615
			bath.rotation.x=-PI*.5
			pool=panel(bath,Vector2(.92,.92),preload("pool.gdshader"))
			var disc:=CylinderMesh.new()
			disc.top_radius=.46
			disc.bottom_radius=.46
			disc.height=.05
			var under:MeshInstance3D=space.part(base,disc,Vector3(0,-.655,0),"@joint")
			under.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# Deux bras seulement : rien ne passe derrière l'objet en formation.
			for angle in [8.,172.]:
				var way:=Vector3(cos(deg_to_rad(angle)),0,sin(-deg_to_rad(angle)))
				var path:Array=[]
				for p in [Vector2(.57,-.62),Vector2(.61,-.50),Vector2(.645,-.32),Vector2(.655,-.10),Vector2(.645,.14),Vector2(.61,.36),Vector2(.55,.55),Vector2(.46,.69),Vector2(.36,.755)]:
					path.append(way*p.x+Vector3.UP*p.y)
				pipe(base,supple(path),.018,"@satin")
				var eye:MeshInstance3D=space.ball(base,way*.632+Vector3.UP*.20,.013,accent)
				eye.set_meta("emitter",true)
			var head:=turned(base,[Vector2(0,.70),Vector2(.10,.705),Vector2(.25,.735),Vector2(.36,.755),Vector2(.38,.785),Vector2(.35,.825),Vector2(.20,.855),Vector2(0,.86)],"@gres")
			head.name="EmitterHead"
			for side in [-1.,1.]:
				var feed:=Node3D.new()
				base.add_child(feed)
				feed.position=Vector3(side*.585,0,.17)
				turned(feed,[Vector2(.105,FLOOR),Vector2(.105,-1.31),Vector2(.092,-1.285),Vector2(0,-1.28)],"@gres")
				turned(feed,[Vector2(0,-.84),Vector2(.085,-.835),Vector2(.098,-.81),Vector2(.09,-.765),Vector2(.05,-.74),Vector2(0,-.735)],"@gres")
				pipe(feed,[Vector3(0,-.75,0),Vector3(0,-.70,0),Vector3(-side*.03,-.655,-.02),Vector3(-side*.10,-.64,-.06)],.016,"@satin")
				matter["feed%d" % int(side)]=vessel(feed,Vector3(0,-1.06,0),.080,.44,60,false,1.3)
			motor.add_child(space.assembly)
			caption=console(base,id,Vector3(0,-.83,.72),Vector2(.80,.33),-.48,.45)
	motor.position.y=.03 if id==5 else 0.
	var reflector=space.lamp(base,Vector3(0,.13,.34),"f5fbff",.17,1.43)
	return {"caption":caption,"lit":ring,"rotor":motor,"lamp":reflector,"color":accent,"active":true,"base":base}

# ---- État du jeu ----

func stage_color(level:int)->Color:
	var at:=clampf(level/35.,0.,1.)*(STAGES.size()-1)
	return Color(STAGES[floori(at)]).lerp(Color(STAGES[ceili(at)]),fposmod(at,1.))

func update(state,pages:int):
	const C=preload("campaign.gd")
	var hue:=stage_color(state.level)
	var income:=log(1.+maxf(0.,state.rate()))/log(10.)
	pour(matter.source,1. if state.solved.has(0) else .16,.75 if state.solved.has(0) else .06,.55 if state.solved.has(0) else .12,SOURCE)
	space.core.visible=state.solved.has(0) # L'atome n'existe pas avant d'avoir été créé.
	read(0,minf(8.,state.research_rank(true)+state.click_rank),minf(1.,state.clicks.size()/20.),false)
	# Collecteur : hauteur = part du prochain niveau déjà versée, ou en stock s'il se paie d'un coup.
	var full:bool=state.level>=C.PRICE.size()
	var share:float=1. if full else 1. if state.stock>=state.collector_build_price() else state.collector_share() if state.collector_open() else clampf(state.stock/maxf(1.,state.collector_build_price()),0.,1.)
	var running:bool=state.level>0
	pour(matter.column,maxf(.05,share),.35+minf(1.7,income*.13) if running else .08,.65 if running else .15,hue)
	for i in reservoirs.size():
		reservoirs[i].visible=state.level>=[6,13,20,28][i]
		pour(matter["tank%d" % i],.35+.6*share,.5+income*.06,.6,hue)
	read(1,state.level,share,running and not full and state.collector_ready())
	# Automates : chaque vitrine reflète sa chaîne.
	var cells:Array=[]
	var installed:=0
	var active:=0
	var best:=0.
	for i in 18:
		var rank:int=state.factory_ranks[i]
		var on:bool=state.factory_enabled[i]
		var order:Dictionary=state.factory_orders[i]
		var done:=0.
		if not order.is_empty(): done=clampf(1.-float(order.remaining)/maxf(.001,float(order.get("total",state.construction_duration(i,order.quantity)))),.02,1.)
		if rank>0: installed+=1
		if on:
			active+=1
			best=maxf(best,done)
		cells.append(Vector4(2. if rank>0 else 1. if state.automation_eligible(i) and state.category_unlocked(i) else 0.,rank,done,1. if on else 0.))
	works.set_shader_parameter("cells",cells)
	space.set_glow(0,.38 if state.solved.has(0) else 0.,Color("e9fff2"))
	space.set_glow(1,.7 if running else 0.,hue)
	space.set_glow(2,.35 if active>0 else 0.,Color("ffa24e"))
	space.set_glow(4,.4 if state.built.has("archives") else 0.,Color("ffd9a0"))
	space.set_glow(5,(1. if state.construction>=0 else .6) if state.built.has("foundry") else 0.,pool_color.lerp(Color("ff9a4a"),.35))
	pour(matter.output,1. if active>0 else .0,.5+.12*active,.8,Color("ffa24e"))
	read(2,installed,best,false)
	# Big Bang : la chambre s'embrase à mesure que le cycle prend de la valeur.
	var gathered:float=clampf(log(1.+float(state.cycle_value))/maxf(1.,log(1.+float(state.threshold()))),0.,1.)
	var ripe:bool=state.can_reset()
	pour(matter.seed,.55+.45*gathered,.3+1.2*gathered+(1.2 if ripe else 0.),.25+.75*gathered,Color("ff4a1e") if ripe else Color("e8662e"))
	read(3,state.bangs,gathered,ripe)
	# Atlas : une niche par famille rencontrée.
	var seen:Array=[]
	var found:=0
	for i in 18:
		var known:bool=state.credited[i]!="0"
		if known: found+=1
		seen.append(Vector4(2. if known else 0.,0.,0.,0.))
	archive.set_shader_parameter("cells",seen)
	pour(matter.atlas,clampf(.12+pages/85.,0.,1.),.35,.45,Color("c9dccb"))
	read(4,found,pages/85.,false)
	# Fonderie : les réservoirs se vident dans le bain pendant l'assemblage.
	var busy:bool=state.construction>=0 and state.remaining>0.
	var made:float=clampf(1.-state.remaining/maxf(.001,state.construction_total),0.,1.) if state.construction>=0 else 0.
	if state.construction>=0: pool_color=Color(FAMILY[state.construction])
	pool_heat=1. if busy else .55 if state.construction>=0 else .30
	for side in [-1,1]: pour(matter["feed%d" % side],1.-.94*made if state.construction>=0 else 1.,1.6 if busy else .25,.85 if busy else .3,pool_color)
	read(5,state.foundry_rank+1,made,false)

## Le livre de l'Arche s'ouvre à une nouvelle double page, en tournant une feuille.
func show_pages(prints:Array,moving:bool):
	if moving and not leaves.is_empty(): book.turn(1,prints)
	else: book.show_spread(prints)
	leaves=prints

# ---- Animation ----

## Premier atome : la sphère se remplit et rayonne.
func ignite():
	click_glow=1.
	surge=1.

func pulse_click():
	click_glow=1.

func step(dt:float):
	clock+=dt
	if space.observing: return # La cabine est masquée dans l'observatoire.
	click_glow=maxf(0.,click_glow-dt*7.)
	surge=maxf(0.,surge-dt*.7)
	var blend:=1.-exp(-dt*3.)
	for fluid in fluids:
		fluid.phase+=dt*fluid.speed
		var moving:=0.
		for key in ["speed","energy","fill"]:
			var goal:float=fluid["to_"+key]
			moving=maxf(moving,absf(goal-fluid[key]))
			fluid[key]=lerpf(fluid[key],goal,blend)
		if not fluid.node.is_visible_in_tree(): continue
		var source:bool=is_same(fluid,matter.source)
		var flash:float=click_glow*.7 if source else surge*1.6 if is_same(fluid,matter.column) else 0.
		# Seul le temps change à chaque image ; le reste attend une vraie variation.
		var changed:bool=moving>.0005 or fluid.color!=fluid.to_color or flash>0. or not fluid.has("sent")
		if changed:
			fluid.sent=true
			fluid.color=fluid.to_color if fluid.color.is_equal_approx(fluid.to_color) else fluid.color.lerp(fluid.to_color,blend)
			var bright:Color=fluid.color.lerp(Color.WHITE,.40)
			var glow:float=fluid.energy+flash
			for item in fluid.materials:
				item.set_shader_parameter("fill",fluid.fill)
				item.set_shader_parameter("energy",glow)
				item.set_shader_parameter("tint",fluid.color)
				item.set_shader_parameter("tint2",bright)
		for item in fluid.materials: item.set_shader_parameter("phase",fluid.phase)
	matter.source.materials[1].set_shader_parameter("gather",click_glow)
	for id in gauges: gauges[id].set_shader_parameter("phase",clock)
	works.set_shader_parameter("phase",clock)
	archive.set_shader_parameter("phase",clock)
	var heat:float=pool.get_meta("heat",.3)
	heat=lerpf(heat,pool_heat*(1.+.08*sin(clock*3.1)),blend)
	pool.set_meta("heat",heat)
	pool.set_shader_parameter("energy",heat)
	pool.set_shader_parameter("tint",pool_color)
	pool.set_shader_parameter("phase",clock*(.5+heat))
	crown.rotate_y(dt*matter.column.speed*1.3)
	globe.rotate_y(dt*.18)
	book.step(dt)
	var waiting:bool=space.machines[3].active
	buzzer.position.y=.008*sin(clock*3.2) if waiting else 0.
