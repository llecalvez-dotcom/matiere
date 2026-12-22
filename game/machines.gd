extends RefCounted
## Machines de l'Arche. Toutes parlent la même langue : un corps blanc et sobre,
## la matière visible derrière du verre, le rang en segments et la progression en
## filet orange sur le pupitre. Les valeurs affichées viennent de l'état du jeu.
const FLOOR:=-1.505
const TURN:=72
# Teinte de la matière selon le palier du collecteur.
const STAGES:=["57cfd0","5aa6f2","9a7df0","e56fa6","ff9a4a","ffd36b"]
const FAMILY:=["c98a55","c98a55","7fd0e6","b9bcc0","e0693a","55c4cf","e0a868","ff5a34","ff8f3c","ffc65a","7fa8ff","cfe0ff","7fc4ff","ff8a3a","e0709a","ffcf74","9fb4ff","b9a8ff"]
const GAUGES:={0:[8,4],1:[35,5],2:[18,6],3:[8,4],4:[18,6],5:[18,6]}
var space:Node3D
var bodies:Dictionary={} # id : {vessels, grains, gauge, ...}
var fluids:Array=[] # {glass, grains, phase, speed, energy, fill} et leurs cibles
var gauges:Dictionary={}
var fills:Dictionary={}
var clock:=0.
var click_glow:=0.
var matter:Dictionary={}
var reservoirs:Array[Node3D]=[]
var works:ShaderMaterial
var archive:ShaderMaterial
var pool:ShaderMaterial
var pool_heat:=.2
var pool_color:=Color("ff8a3a")
var buzzer:Node3D
var globe:Node3D
var crown:Node3D

# ---- Matériaux ----
# Même famille que les Archives : chêne, laiton gradué et grès émaillé ; le cuivre
# est réservé à ce qui chauffe ou conduit la matière.
const FINISHES:={
	"@gres":{"pattern":7,"base":"e9e6de","base2":"8d8578","gloss":.86,"mirror":.055},
	"@email":{"pattern":0,"base":"e9e8e2","gloss":.80,"mirror":.045},
	"@cuivre":{"pattern":1,"base":"e59a6c","gloss":.74,"mirror":.62,"tinted":1.},
	"@laiton":{"pattern":1,"base":"e2ba6c","gloss":.72,"mirror":.58,"tinted":1.},
	"@chene":{"pattern":4,"base":"c79a66","base2":"8a5f38","gloss":.60,"mirror":.035},
	"@tourne":{"pattern":4,"grain":3,"base":"c79a66","base2":"8a5f38","gloss":.60,"mirror":.035},
	"@douves":{"pattern":4,"grain":1,"base":"c79a66","base2":"8a5f38","gloss":.60,"mirror":.035},
	"@lisse":{"pattern":4,"grain":2,"base":"c79a66","base2":"8a5f38","gloss":.60,"mirror":.035},
	"@noyer":{"pattern":4,"base":"9a6a42","base2":"5c3a22","gloss":.62,"mirror":.035},
	"@sol0":{"pattern":8,"motif":0.,"base":"e6e2d8","gloss":.74,"mirror":.045},
	"@sol1":{"pattern":8,"motif":1.,"base":"e6e2d8","gloss":.74,"mirror":.045},
	"@voute":{"pattern":9,"base":"eceae3","gloss":.35,"mirror":.02},
	"@coussin":{"pattern":2,"base":"4f8480","gloss":.20,"mirror":.0},
	"@fonte":{"pattern":5,"base":"25282a","base2":"474b4c","gloss":.36,"mirror":.10},
	"@laque":{"pattern":0,"base":"c4170f","gloss":.96,"mirror":.06},
	"@ecran":{"pattern":0,"base":"0b1518","gloss":.94,"mirror":.035},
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

func console(base:Node3D,id:int,center:Vector3,size:Vector2,tilt:float,support:float,shell:="@gres")->Label3D:
	var desk:=Node3D.new()
	base.add_child(desk)
	desk.position=center
	desk.rotation.x=tilt
	space.box(desk,Vector3.ZERO,Vector3(size.x,size.y,.07),shell,.034)
	space.box(desk,Vector3(0,0,.030),Vector3(size.x-.05,size.y-.05,.022),"@joint",.010)
	space.box(desk,Vector3(0,0,.040),Vector3(size.x-.07,size.y-.07,.012),"@ecran",.005)
	if support>0.: space.box(desk,Vector3(0,0,-support*.5-.02),Vector3(size.x*.26,size.y*.42,support),"@laiton",.02)
	var scale:=size.y/.36
	space.print_on(desk,Vector3(0,(.082 if id!=3 else .068)*scale,.049),space.NAMES[id],.066*scale,"eaf7f6")
	var caption:Label3D=space.print_on(desk,Vector3(0,.006*scale,.049),"",.052*scale,"74ddd8")
	var strip:=Node3D.new()
	desk.add_child(strip)
	strip.position=Vector3(0,-.083*scale,.049)
	var wide:=size.x-.16
	var tall:=.062*scale
	var gauge:=panel(strip,Vector2(wide,tall),preload("gauge.gdshader"))
	gauge.set_shader_parameter("count",GAUGES[id][0])
	gauge.set_shader_parameter("group",GAUGES[id][1])
	gauge.set_shader_parameter("aspect",wide/tall)
	gauges[id]=gauge
	fills[id]=0.
	return caption

func read(id:int,rank:float,progress:float,ready:bool):
	gauges[id].set_shader_parameter("filled",rank)
	gauges[id].set_shader_parameter("progress",clampf(progress,0.,1.))
	gauges[id].set_shader_parameter("ready",1. if ready else 0.)

# Graduations de laiton : traits fins, un plus long toutes les cinq divisions.
func graduate(parent:Node3D,radius:float,from:float,to:float,count:int,center:Vector3):
	for i in count+1:
		var angle:=deg_to_rad(lerpf(from,to,float(i)/count))
		var long:=i%5==0
		var tick:MeshInstance3D=space.box(parent,center+Vector3(cos(angle),sin(angle),0)*radius,Vector3(.046 if long else .026,.007,.015),"@laiton",.002)
		tick.rotation.z=angle

# ---- Construction ----

func build(id:int,base:Node3D,accent:String)->Dictionary:
	var motor:=Node3D.new()
	base.add_child(motor)
	var ring:MeshInstance3D
	var caption:Label3D
	match id:
		0:
			# Calice et sphère de confinement : l'hydrogène tourne autour du noyau.
			turned(base,[Vector2(.47,FLOOR),Vector2(.47,-1.455),Vector2(.44,-1.43),Vector2(.31,-1.36),Vector2(.24,-1.22),Vector2(.215,-1.02),Vector2(.24,-.84),Vector2(.33,-.70),Vector2(.42,-.625)],"@gres")
			turned(base,[Vector2(.38,-.645),Vector2(.455,-.615),Vector2(.505,-.57),Vector2(.515,-.52),Vector2(.49,-.475),Vector2(.42,-.46),Vector2(.30,-.50),Vector2(0,-.52)],"@tourne")
			space.hoop(base,-.545,.516,.011,"@laiton")
			space.hoop(base,-1.44,.455,.012,"@joint")
			space.hoop(base,-.635,.415,.013,"@laiton")
			ring=space.hoop(base,-.468,.452,.011,accent)
			for side in [-1.,1.]:
				pipe(base,arch(.485,-46.,62.,Vector3.ZERO) if side>0. else arch(.485,226.,118.,Vector3.ZERO),.021,"@laiton")
				graduate(base,.455,-40. if side>0. else 220.,58. if side>0. else 122.,20,Vector3.ZERO)
			turned(base,[Vector2(0,.395),Vector2(.17,.405),Vector2(.235,.425),Vector2(.25,.455),Vector2(.225,.49),Vector2(.12,.515),Vector2(0,.52)],"@laiton")
			space.hoop(base,.415,.205,.010,accent)
			matter.source=vessel(base,Vector3.ZERO,.415,.83,520,true,1.0)
			space.core=motor
			space.atom=space.ball(motor,Vector3.ZERO,.075,"#fff1dc")
			var track:MeshInstance3D=space.hoop(motor,0,.205,.0035,accent)
			track.rotation=Vector3(.73,0,.56)
			space.ball(track,Vector3(.205,0,0),.019,"#dffcff")
			for j in 3:
				var layer:MeshInstance3D=space.hoop(motor,0.,.250+j*.045,.0035,space.CYAN)
				layer.rotation=Vector3(.75+j*.49,.3+j*.9,.4+j*.48)
				space.ball(layer,Vector3(.250+j*.045,0,0),.017,"#e8ffff")
				layer.hide()
				space.click_icons.append(layer)
			caption=console(base,id,Vector3(0,-.75,.50),Vector2(.74,.31),-.48,.20)
		1:
			# Colonne : la matière captée monte jusqu'au prix du prochain palier.
			turned(base,[Vector2(.50,FLOOR),Vector2(.50,-1.455),Vector2(.47,-1.43),Vector2(.40,-1.38),Vector2(.37,-1.20),Vector2(.37,-1.00),Vector2(.39,-.94)],"@gres")
			turned(base,[Vector2(.36,-.955),Vector2(.41,-.94),Vector2(.43,-.90),Vector2(.43,-.83),Vector2(.40,-.785),Vector2(.30,-.77),Vector2(0,-.77)],"@tourne")
			space.hoop(base,-.945,.395,.012,"@laiton")
			space.hoop(base,-1.44,.485,.012,"@joint")
			space.hoop(base,-1.10,.372,.014,"@joint")
			ring=space.hoop(base,-.785,.345,.010,accent)
			matter.column=vessel(base,Vector3(0,-.14,0),.245,1.26,520,false,1.05)
			turned(base,[Vector2(0,.47),Vector2(.22,.475),Vector2(.30,.49),Vector2(.325,.52),Vector2(.325,.57),Vector2(.30,.60),Vector2(.17,.625),Vector2(0,.63)],"@tourne")
			for y in [.505,.595]: space.hoop(base,y,.318 if y<.55 else .300,.010,"@laiton")
			space.hoop(base,.488,.275,.010,accent)
			for angle in [0.,180.,270.]:
				var at:=Vector3(cos(deg_to_rad(angle)),0,sin(deg_to_rad(angle)))*.305
				space.box(base,at+Vector3(0,-.14,0),Vector3(.030,1.27,.030),"@laiton",.013)
				if angle<270.:
					# Réglettes graduées : le niveau de la colonne se lit comme sur un tube à essai.
					for k in 25: space.box(base,Vector3(at.x*(.915 if k%5==0 else .94),-.70+k*.0467,.012),Vector3(.046 if k%5==0 else .028,.006,.014),"@laiton",.002)
			# Couronne de captage, entraînée par le débit.
			crown=Node3D.new()
			base.add_child(crown)
			crown.position.y=.655
			space.hoop(crown,0.,.20,.014,"@laiton")
			for k in 6:
				var fin:=Node3D.new()
				crown.add_child(fin)
				fin.rotation.y=TAU*k/6.
				space.box(fin,Vector3(.20,.018,0),Vector3(.10,.060,.022),"@laiton",.010).rotation.y=.6
			for j in 5:
				var tier:=Node3D.new()
				motor.add_child(tier)
				tier.position.y=-.60+j*.225
				space.hoop(tier,0.,.272,.015,"@laiton")
				space.hoop(tier,0.,.286,.004,space.CYAN)
				tier.hide()
				space.auto_icons.append(tier)
			# Réservoirs ajoutés aux paliers 6, 13, 20 et 28.
			for angle in [198.,-18.,234.,-54.]:
				var tank:=Node3D.new()
				base.add_child(tank)
				tank.position=Vector3(cos(deg_to_rad(angle))*.47,0,-sin(deg_to_rad(angle))*.47)
				if angle in [198.,-18.]: tank.position.z=.14
				turned(tank,[Vector2(.105,FLOOR),Vector2(.105,-.93),Vector2(.092,-.905),Vector2(0,-.90)],"@tourne")
				turned(tank,[Vector2(0,-.30),Vector2(.092,-.295),Vector2(.105,-.27),Vector2(.095,-.215),Vector2(.05,-.19),Vector2(0,-.185)],"@laiton")
				space.hoop(tank,-.90,.090,.007,accent)
				matter["tank%d" % reservoirs.size()]=vessel(tank,Vector3(0,-.60,0),.080,.60,0,false,1.25)
				tank.hide()
				reservoirs.append(tank)
			caption=console(base,id,Vector3(0,-.84,.56),Vector2(.80,.33),-.48,.22)
		2:
			# Mur de vitrines : une par famille, avec son rang et sa production.
			space.box(base,Vector3(0,-1.10,0),Vector3(1.16,.69,.62),"@gres",.045)
			space.box(base,Vector3(0,-.748,0),Vector3(1.22,.046,.67),"@chene",.018)
			space.box(base,Vector3(0,-1.462,0),Vector3(1.08,.086,.56),"@joint",.025)
			for x in [-.37,0.,.37]:
				for row in 3:
					var y:=-.90-row*.195
					space.box(base,Vector3(x,y,.306),Vector3(.348,.178,.012),"@joint",.004)
					space.box(base,Vector3(x,y,.312),Vector3(.332,.162,.026),"@email",.010)
					space.box(base,Vector3(x,y+.030,.327),Vector3(.105,.040,.008),"@laiton",.004)
					space.box(base,Vector3(x,y+.030,.332),Vector3(.088,.024,.004),"f2eee1",.001)
					space.ball(base,Vector3(x,y-.030,.338),.014,"@laiton")
			ring=space.box(base,Vector3(0,-.752,.336),Vector3(1.02,.014,.02),accent,.005)
			var wall:=Node3D.new()
			base.add_child(wall)
			wall.position=Vector3(0,-.33,-.06)
			wall.rotation.x=-.10
			space.box(wall,Vector3(0,0,-.03),Vector3(1.26,.80,.24),"@gres",.055)
			for k in 4: space.box(wall,Vector3((-1. if k%2 else 1.)*.585,(-1. if k<2 else 1.)*.355,.086),Vector3(.060,.060,.012),"@laiton",.005)
			space.box(wall,Vector3(0,0,.088),Vector3(1.15,.69,.020),"@joint",.010)
			var plate:=Node3D.new()
			wall.add_child(plate)
			plate.position.z=.100
			works=panel(plate,Vector2(1.11,.65),preload("specimens.gdshader"))
			works.set_shader_parameter("stretch",(1.11/6.)/(.65/3.))
			for k in 7: space.box(wall,Vector3(-.555+k*.185,0,.108),Vector3(.014,.67,.026),"@laiton",.007)
			for k in 4: space.box(wall,Vector3(0,-.325+k*.21667,.108),Vector3(1.126,.014,.026),"@laiton",.007)
			# Collecteur de sortie : il s'anime quand une chaîne produit.
			var output:=Node3D.new()
			base.add_child(output)
			output.position=Vector3(0,.215,-.10)
			output.rotation.z=PI*.5
			matter.output=vessel(output,Vector3.ZERO,.055,.92,130,false,1.2)
			for side in [-1.,1.]:
				var cuff:=turned(output,[Vector2(0,-.07),Vector2(.066,-.07),Vector2(.078,-.055),Vector2(.078,.055),Vector2(.066,.07),Vector2(0,.07)],"@laiton")
				cuff.position.y=side*.51
				pipe(base,[Vector3(side*.53,.215,-.10),Vector3(side*.60,.205,-.10),Vector3(side*.635,.16,-.10),Vector3(side*.645,.08,-.10),Vector3(side*.645,-.30,-.10),Vector3(side*.63,-.72,-.10)],.026,"@laiton")
			caption=console(base,id,Vector3(0,-.86,.47),Vector2(.80,.33),-.48,.16)
		3:
			# Buzzer sur sa chambre : un univers comprimé attend sous le bouton.
			turned(base,[Vector2(.285,FLOOR),Vector2(.285,-1.455),Vector2(.26,-1.43),Vector2(.15,-1.38),Vector2(.115,-1.25),Vector2(.12,-1.09),Vector2(.155,-1.03)],"@gres")
			turned(base,[Vector2(.13,-1.05),Vector2(.185,-1.03),Vector2(.215,-1.0),Vector2(.21,-.955),Vector2(.12,-.945),Vector2(0,-.96)],"@tourne")
			space.hoop(base,-1.44,.272,.010,"@joint")
			space.hoop(base,-.965,.198,.007,accent)
			matter.seed=vessel(base,Vector3(0,-.77,0),.185,.37,240,true,3.2)
			for angle in [15.,165.,90.]:
				var path:Array=[]
				for k in 13:
					var lift:=deg_to_rad(lerpf(-62.,62.,k/12.))
					path.append(Vector3(cos(deg_to_rad(angle))*cos(lift)*.215,-.77+sin(lift)*.215,sin(-deg_to_rad(angle))*cos(lift)*.215))
				pipe(base,path,.013,"@laiton")
			turned(base,[Vector2(0,-.59),Vector2(.13,-.60),Vector2(.21,-.575),Vector2(.275,-.52),Vector2(.30,-.46),Vector2(.30,-.42),Vector2(.28,-.40),Vector2(.24,-.395),Vector2(0,-.395)],"@tourne")
			space.hoop(base,-.440,.300,.010,"@laiton")
			ring=space.hoop(base,-.398,.262,.009,accent)
			buzzer=Node3D.new()
			motor.add_child(buzzer)
			turned(motor,[Vector2(.225,-.40),Vector2(.225,-.375),Vector2(.205,-.355),Vector2(.0,-.35)],"@laiton")
			turned(buzzer,[Vector2(.13,-.36),Vector2(.13,-.30),Vector2(.175,-.295),Vector2(.190,-.275),Vector2(.186,-.235),Vector2(.155,-.205),Vector2(.09,-.19),Vector2(0,-.186)],"@laque")
			caption=console(base,id,Vector3(0,-.515,.325),Vector2(.44,.215),-.52,.06)
		4:
			# Lutrin, livre ouvert et arche de spécimens rencontrés.
			turned(base,[Vector2(.40,FLOOR),Vector2(.40,-1.455),Vector2(.37,-1.43),Vector2(.20,-1.37),Vector2(.14,-1.22),Vector2(.14,-1.02),Vector2(.22,-.90),Vector2(.30,-.86),Vector2(0,-.85)],"@gres")
			space.hoop(base,-1.44,.385,.012,"@joint")
			space.box(base,Vector3(0,-.82,0),Vector3(1.30,.09,.62),"@chene",.043)
			space.box(base,Vector3(0,-.876,0),Vector3(1.10,.035,.46),"@joint",.015)
			ring=space.box(base,Vector3(0,-.80,.309),Vector3(1.06,.012,.012),accent,.005)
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
			globe.position=Vector3(0,-.42,-.17)
			matter.atlas=vessel(globe,Vector3.ZERO,.20,.40,300,true,.8)
			var covers:=Node3D.new()
			motor.add_child(covers)
			covers.position=Vector3(0,-.735,.10)
			covers.rotation.x=.20
			for side in [-1,1]:
				var leaf:=Node3D.new()
				covers.add_child(leaf)
				leaf.position.x=side*.155
				leaf.rotation.z=side*-.16
				space.box(leaf,Vector3.ZERO,Vector3(.325,.030,.36),"5b2f22",.010)
				space.box(leaf,Vector3(0,.030,0),Vector3(.305,.045,.34),"f2eee1",.012)
				for line in 4: space.box(leaf,Vector3(.012,.054,-.10+line*.055),Vector3(.21,.003,.009),"839a9b",.001)
			caption=console(base,id,Vector3(0,-.94,.44),Vector2(.74,.31),-.48,.18)
		5:
			# Cuve ouverte : le bain nourrit l'assemblage entre deux bras émetteurs.
			turned(base,[Vector2(.54,FLOOR),Vector2(.54,-1.455),Vector2(.51,-1.43),Vector2(.44,-1.37),Vector2(.40,-1.20),Vector2(.41,-1.00),Vector2(.48,-.82),Vector2(.57,-.70),Vector2(.61,-.625),Vector2(.612,-.60)],"@gres")
			# Un seul anneau de chêne sous la lèvre, comme le plateau de Matière.
			turned(base,[Vector2(.545,-.752),Vector2(.592,-.742),Vector2(.622,-.705),Vector2(.622,-.665),Vector2(.600,-.640)],"@tourne")
			turned(base,[Vector2(.50,-.80),Vector2(.585,-.705),Vector2(.622,-.635),Vector2(.622,-.575),Vector2(.592,-.540),Vector2(.53,-.530),Vector2(.49,-.552),Vector2(.46,-.60),Vector2(.44,-.64)],"@cuivre")
			for hoop_at in [[-1.20,.406],[-.765,.545]]: space.hoop(base,hoop_at[0],hoop_at[1],.012,"@laiton")
			space.hoop(base,-1.44,.525,.012,"@joint")
			space.hoop(base,-.70,.576,.011,"@joint")
			ring=space.hoop(base,-.540,.556,.010,accent)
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
				pipe(base,path,.024,"@laiton")
				space.ball(base,way*.632+Vector3.UP*.20,.034,"@laiton")
				var eye:MeshInstance3D=space.ball(base,way*.604+Vector3.UP*.20,.017,accent)
				eye.set_meta("emitter",true)
			var head:=turned(base,[Vector2(0,.70),Vector2(.10,.705),Vector2(.25,.735),Vector2(.36,.755),Vector2(.38,.785),Vector2(.35,.825),Vector2(.20,.855),Vector2(0,.86)],"@laiton")
			head.name="EmitterHead"
			space.hoop(base,.738,.275,.010,accent)
			for side in [-1.,1.]:
				var feed:=Node3D.new()
				base.add_child(feed)
				feed.position=Vector3(side*.585,0,.17)
				turned(feed,[Vector2(.105,FLOOR),Vector2(.105,-1.31),Vector2(.092,-1.285),Vector2(0,-1.28)],"@gres")
				turned(feed,[Vector2(0,-.84),Vector2(.085,-.835),Vector2(.098,-.81),Vector2(.09,-.765),Vector2(.05,-.74),Vector2(0,-.735)],"@laiton")
				pipe(feed,[Vector3(0,-.75,0),Vector3(0,-.70,0),Vector3(-side*.03,-.655,-.02),Vector3(-side*.10,-.64,-.06)],.024,"@laiton")
				matter["feed%d" % int(side)]=vessel(feed,Vector3(0,-1.06,0),.080,.44,60,false,1.3)
			motor.add_child(space.assembly)
			caption=console(base,id,Vector3(0,-.83,.72),Vector2(.80,.33),-.48,.20)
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
	pour(matter.source,1.,.75,.55,Color("57cfd0"))
	read(0,minf(8.,state.research_rank(true)+state.click_rank),minf(1.,state.clicks.size()/20.),false)
	# Collecteur : hauteur = part du prochain palier déjà en stock.
	var full:bool=state.level>=C.PRICE.size()
	var share:float=1. if full else clampf(state.stock/maxf(1.,state.collector_build_price()),0.,1.)
	var running:bool=state.level>0
	pour(matter.column,maxf(.05,share),.35+minf(1.7,income*.13) if running else .08,.65 if running else .15,hue)
	for i in reservoirs.size():
		reservoirs[i].visible=state.level>=[6,13,20,28][i]
		pour(matter["tank%d" % i],.35+.6*share,.5+income*.06,.6,hue)
	read(1,state.level,share,running and share>=1. and not full)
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
	pour(matter.output,1. if active>0 else .0,.5+.12*active,.8,Color("ffa24e"))
	read(2,installed,best,false)
	# Big Bang : la chambre s'embrase à mesure que le cycle prend de la valeur.
	var gathered:float=clampf(log(1.+float(state.cycle_value))/maxf(1.,log(1.+float(state.threshold()))),0.,1.)
	var ripe:bool=state.can_reset()
	pour(matter.seed,.55+.45*gathered,.3+1.2*gathered+(1.2 if ripe else 0.),.25+.75*gathered,Color("ff4a1e") if ripe else Color("e8662e"))
	read(3,state.bangs,gathered,ripe)
	# Archives : une niche par famille rencontrée.
	var seen:Array=[]
	var found:=0
	for i in 18:
		var known:bool=state.credited[i]!="0"
		if known: found+=1
		seen.append(Vector4(2. if known else 0.,0.,0.,0.))
	archive.set_shader_parameter("cells",seen)
	pour(matter.atlas,clampf(.12+pages/85.,0.,1.),.35,.45,Color("8fb8e8"))
	read(4,found,pages/85.,false)
	# Fonderie : les réservoirs se vident dans le bain pendant l'assemblage.
	var busy:bool=state.construction>=0 and state.remaining>0.
	var made:float=clampf(1.-state.remaining/maxf(.001,state.construction_total),0.,1.) if state.construction>=0 else 0.
	if state.construction>=0: pool_color=Color(FAMILY[state.construction])
	pool_heat=1. if busy else .55 if state.construction>=0 else .30
	for side in [-1,1]: pour(matter["feed%d" % side],1.-.94*made if state.construction>=0 else 1.,1.6 if busy else .25,.85 if busy else .3,pool_color)
	read(5,state.foundry_rank+1,made,false)

# ---- Animation ----

func pulse_click():
	click_glow=1.

func step(dt:float):
	clock+=dt
	if space.observing: return # La cabine est masquée dans l'observatoire.
	click_glow=maxf(0.,click_glow-dt*2.4)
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
		# Seul le temps change à chaque image ; le reste attend une vraie variation.
		var changed:bool=moving>.0005 or fluid.color!=fluid.to_color or (source and click_glow>0.) or not fluid.has("sent")
		if changed:
			fluid.sent=true
			fluid.color=fluid.to_color if fluid.color.is_equal_approx(fluid.to_color) else fluid.color.lerp(fluid.to_color,blend)
			var bright:Color=fluid.color.lerp(Color.WHITE,.40)
			var glow:float=fluid.energy+(click_glow*.7 if source else 0.)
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
	var waiting:bool=space.machines[3].active
	buzzer.position.y=.008*sin(clock*3.2) if waiting else 0.
