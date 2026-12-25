extends Node3D
## Coque de l'Arche : deux pôles, un corridor et leurs jonctions.
## Le corridor a une section fixe. Chaque pôle est découpé exactement à cette
## section, puis une collerette, un soufflet et un anneau de verrouillage
## suivent la ligne où le tube rencontre la paroi courbe.
const POLE_X:=4.35
const FLOOR_Y:=-1.505
# Section du corridor : superellipse à fond plat.
const HALF_WIDTH:=1.22
const TOP:=1.55
const BOTTOM:=1.80
const SQUARENESS:=3.2
const LOOP_STEPS:=168
const RIGID_X:=.66
const LOCK_X:=.80
# Paroi d'un pôle : rayon selon la hauteur, sans le galbe des vitres.
const WALL:=[Vector2(2.92,-1.55),Vector2(3.12,-1.46),Vector2(3.215,-1.28),Vector2(3.235,-1.11),Vector2(3.235,1.18),Vector2(3.205,1.38),Vector2(3.10,1.57),Vector2(2.92,1.83)]
const GLASS_LOW:=-1.10
const GLASS_HIGH:=1.17
const BULGE:=.30
# Joints verre contre verre, en degrés depuis l'axe du corridor. Aucun montant,
# et aucun joint au centre de la baie avant ni du laboratoire.
const SEAMS:=[0.,57.,123.,180.,237.,303.,360.]
const WINDOW_LOW:=-.66
const WINDOW_HIGH:=.86
const WINDOW_X:=.55
var space:Node3D
var industry:=Node3D.new() # Pôle industriel et sa jonction, montrés ensemble.
var gate:=Node3D.new()
var loop:Array=[] # [position (y,z), normale sortante (y,z), hauteur de seuil]

func build(owner_space:Node3D):
	space=owner_space
	add_child(industry)
	build_loop()
	pole(self,-1.)
	pole(industry,1.)
	junction(self,-1.)
	junction(industry,1.)
	corridor()
	build_gate()

# ---- Géométrie de base ----

func half_width(y:float)->float:
	var clamped:=maxf(y,FLOOR_Y)
	var height:=TOP if clamped>0. else BOTTOM
	var ratio:=absf(clamped)/height
	return HALF_WIDTH*pow(1.-pow(ratio,SQUARENESS),1./SQUARENESS) if ratio<1. else 0.

func build_loop():
	var points:Array[Vector2]=[] # x : y du monde, y : z du monde
	for i in LOOP_STEPS:
		var angle:=TAU*i/LOOP_STEPS
		var c:=cos(angle)
		var s:=sin(angle)
		var y:=signf(s)*pow(absf(s),2./SQUARENESS)*(TOP if s>0. else BOTTOM)
		points.append(Vector2(y,signf(c)*pow(absf(c),2./SQUARENESS)*HALF_WIDTH))
	# Fond plat : les points sous le plancher sont répartis sur toute sa largeur.
	var under:Array[int]=[]
	for i in LOOP_STEPS:
		if points[i].x<FLOOR_Y: under.append(i)
	var edge:=half_width(FLOOR_Y)
	for k in under.size(): points[under[k]]=Vector2(FLOOR_Y,lerpf(-edge,edge,float(k)/(under.size()-1.)))
	for i in LOOP_STEPS:
		# Normale exacte de la superellipse ; le fond plat pointe droit vers le bas.
		var at:=points[i]
		var height:=TOP if at.x>0. else BOTTOM
		var normal:=Vector2(signf(at.x)*pow(absf(at.x)/height,SQUARENESS-1.)/height,signf(at.y)*pow(absf(at.y)/HALF_WIDTH,SQUARENESS-1.)/HALF_WIDTH).normalized()
		if under.has(i): normal=Vector2.LEFT
		# Les reliefs s'effacent au sol pour ne pas barrer le passage.
		loop.append([points[i],normal,smoothstep(FLOOR_Y+.01,FLOOR_Y+.30,points[i].x)])

func wall_radius(y:float)->float:
	if y<=WALL[0].y: return WALL[0].x
	for i in range(WALL.size()-1):
		if y<=WALL[i+1].y: return lerpf(WALL[i].x,WALL[i+1].x,inverse_lerp(WALL[i].y,WALL[i+1].y,y))
	return WALL[-1].x

# Abscisse de la paroi d'un pôle ; lift avance vers l'intérieur de la pièce.
# Les cassures du profil sont adoucies : la collerette ne s'y froisse pas.
func wall_x(y:float,z:float,lift:float)->float:
	var radius:=-lift
	for k in 7: radius+=wall_radius(y+(k-3)*.02)/7.
	return POLE_X-sqrt(maxf(0.,radius*radius-z*z))

func skin(rows:Array,closed:bool,color:String,parent:Node3D)->MeshInstance3D:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns:int=rows[0].size()
	for j in range(rows.size()-1):
		for i in (columns if closed else columns-1):
			var n:=(i+1)%columns
			var corners:=[rows[j][i],rows[j+1][i],rows[j][n],rows[j][n],rows[j+1][i],rows[j+1][n]]
			if (corners[0]-corners[1]).length_squared()+(corners[0]-corners[2]).length_squared()<.0000001: continue
			for v in corners: surface.add_vertex(v)
	surface.generate_normals()
	var node:MeshInstance3D=space.part(parent,surface.commit(),Vector3.ZERO,color)
	if node.material_override is BaseMaterial3D: node.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	return node

# Profil balayé autour de la section du tube, à abscisse constante.
func tube_sweep(parent:Node3D,side:float,profile:Array,color:String,sill:=.1)->MeshInstance3D:
	var rows:Array=[]
	for p in profile:
		var row:=PackedVector3Array()
		for item in loop:
			var offset:float=p.x*lerpf(sill,1.,item[2]) if p.x<0. else p.x
			var at:Vector2=item[0]+item[1]*offset
			row.append(Vector3(side*p.y,at.x,at.y))
		rows.append(row)
	return skin(rows,true,color,parent)

# Profil balayé sur la paroi du pôle, autour de l'ouverture.
func wall_sweep(parent:Node3D,side:float,profile:Array,color:String)->MeshInstance3D:
	var rows:Array=[]
	var edge:=half_width(FLOOR_Y)-.001
	for p in profile:
		var row:=PackedVector3Array()
		for item in loop:
			# Pleine épaisseur jusqu'au plancher, puis le profil s'enfonce dessous.
			var corner:float=signf(item[0].y)*.7*p.x if absf(item[0].y)>edge else 0.
			var at:Vector2=item[0]+(Vector2(-.08,corner) if item[1].x<-.99 else item[1]*p.x)
			row.append(Vector3(side*wall_x(at.x,at.y,p.y),at.x,at.y))
		rows.append(row)
	return skin(rows,true,color,parent)

# ---- Pôles ----

# Angle de l'ouverture à cette hauteur, mesuré depuis l'axe du corridor.
func opening(y:float,radius:float)->float:
	return asin(clampf(half_width(y)/radius,0.,1.))

func around(angle:float,radius:float,y:float,side:float)->Vector3:
	return Vector3(-side*cos(angle)*radius,y,sin(angle)*radius)

func band(parent:Node3D,side:float,sections:Array,color:String)->MeshInstance3D:
	var rows:Array=[]
	for j in range(sections.size()-1):
		var low:Vector2=sections[j]
		var high:Vector2=sections[j+1]
		var steps:=maxi(1,ceili(absf(high.y-low.y)/.03))
		for k in (steps+1 if j==sections.size()-2 else steps):
			var at:=low.lerp(high,float(k)/steps)
			var gap:=opening(at.y,at.x)
			var row:=PackedVector3Array()
			for i in 145: row.append(around(lerpf(gap,TAU-gap,i/144.),at.x,at.y,side))
			rows.append(row)
	return skin(rows,false,color,parent)

# Tore interrompu devant le passage lorsqu'il est à hauteur de l'ouverture.
func rail(parent:Node3D,side:float,y:float,radius:float,thickness:float,color:String,flat:=1.)->MeshInstance3D:
	# Les filets incrustés dans le sol restent continus. Ailleurs, les deux bouts du
	# tore, fermés, se cachent sous la collerette ; la plinthe s'arrête contre elle.
	var gap:=asin(clampf((half_width(y)+(.12 if y>-1.4 else .15))/radius,0.,1.)) if y<TOP and flat==1. else 0.
	var rows:Array=[]
	for j in 13:
		var turn:=TAU*j/12.
		var row:=PackedVector3Array()
		row.append(around(gap,radius,y,side))
		for i in 161: row.append(around(lerpf(gap,TAU-gap,i/160.),radius+cos(turn)*thickness,y+sin(turn)*thickness*flat,side))
		row.append(around(TAU-gap,radius,y,side))
		rows.append(row)
	return skin(rows,false,color,parent)

func pole(parent:Node3D,side:float):
	var root:=Node3D.new()
	parent.add_child(root)
	root.position.x=side*POLE_X
	space.drum(root,-1.62,3.05,.22,"@sol")
	space.drum(root,1.9,3.05,.18,"@voute")
	band(root,side,WALL.slice(0,4),"@allege")
	band(root,side,WALL.slice(4),space.PAPER)
	glazing(root,side)
	# Feuillures rondes qui reçoivent la tranche des vitres.
	rail(root,side,-1.10,3.215,.036,"@trait")
	rail(root,side,1.17,3.215,.036,"@trait")
	# Une seule lumière indirecte, et un plafonnier rond.
	rail(root,side,1.66,2.75,.024,space.GLOW)
	rail(root,side,-1.50,2.965,.022,space.PAPER)
	space.drum(root,1.78,1.02,.06,space.PAPER)
	space.hoop(root,1.745,.96,.012,space.GLOW)
	furnish(root,side)
	space.lamp(root,Vector3(0,1.38,0),"fff9ee",.62,5.)
	space.lamp(root,Vector3(-1.5,.7,-1.2),"fff9ee",.18,3.6)

# ---- Mobilier ----

# Angle mesuré depuis la baie avant ; les zones devant les machines restent libres.
func furnish(root:Node3D,side:float):
	bench(root,-BENCH_ANGLE,BENCH_ANGLE)
	# Une seule plante par pôle.
	planter(root,-side*90.+39.,int(-side*90.)+439)

func arc_sweep(root:Node3D,from:float,to:float,profile:Array,color:String):
	var rows:Array=[]
	for p in profile:
		var row:=PackedVector3Array()
		for i in 41:
			var angle:=deg_to_rad(lerpf(from,to,i/40.))
			row.append(Vector3(sin(angle)*p.x,p.y,-cos(angle)*p.x))
		rows.append(row)
	skin(rows,false,color,root)
	# Joues : ferment les deux bouts du profil.
	for angle in [deg_to_rad(from),deg_to_rad(to)]:
		var cap:Array=[]
		var center:=Vector2.ZERO
		for p in profile: center+=p/float(profile.size())
		for shrink in [1.,0.]:
			var row:=PackedVector3Array()
			for p in profile:
				var at:Vector2=center.lerp(p,shrink)
				row.append(Vector3(sin(angle)*at.x,at.y,-cos(angle)*at.x))
			cap.append(row)
		skin(cap,true,color,root)

# Banquette face à la baie, à 75 cm des vitres : on peut passer derrière du
# regard et s'y asseoir (voir space.sit). Elle reste sous l'horizon.
const BENCH_IN:=1.98
const BENCH_OUT:=2.42
const BENCH_ANGLE:=22.
const BENCH_TOP:=-1.09
func bench(root:Node3D,from:float,to:float):
	var top:=BENCH_TOP
	# Deux pieds pleins laissent voir le sol dessous.
	for share in [.16,.84]:
		var middle:=lerpf(from,to,share)
		arc_sweep(root,middle-2.6,middle+2.6,[Vector2(2.08,-1.51),Vector2(2.08,top-.11),Vector2(2.32,top-.11),Vector2(2.32,-1.51)],"@gres")
	arc_sweep(root,from,to,[Vector2(BENCH_IN,top-.11),Vector2(BENCH_IN-.012,top-.095),Vector2(BENCH_IN,top-.07),Vector2(BENCH_OUT,top-.07),Vector2(BENCH_OUT+.012,top-.095),Vector2(BENCH_OUT,top-.11),Vector2(BENCH_IN,top-.11)],"@lisse")
	for k in 3:
		var a:=lerpf(from+.8,to-.8,k/3.)+.4
		var b:=lerpf(from+.8,to-.8,(k+1)/3.)-.4
		arc_sweep(root,a,b,[Vector2(BENCH_IN+.02,top-.07),Vector2(BENCH_IN+.008,top-.045),Vector2(BENCH_IN+.022,top-.012),Vector2(BENCH_IN+.06,top),Vector2(BENCH_OUT-.06,top),Vector2(BENCH_OUT-.022,top-.012),Vector2(BENCH_OUT-.008,top-.045),Vector2(BENCH_OUT-.02,top-.07)],"@coussin")

func planter(root:Node3D,angle:float,seed_value:int):
	arc_sweep(root,angle-6.5,angle+6.5,[Vector2(2.66,-1.51),Vector2(2.64,-1.30),Vector2(2.63,-1.225),Vector2(2.65,-1.215),Vector2(2.675,-1.225),Vector2(2.68,-1.265),Vector2(2.95,-1.265),Vector2(2.955,-1.225),Vector2(2.98,-1.215),Vector2(2.99,-1.51)],"@gres")
	# Les deux bouts montent jusqu'au rebord et retiennent la terre.
	for bout in [angle-6.35,angle+6.35]:
		arc_sweep(root,bout-.25,bout+.25,[Vector2(2.662,-1.51),Vector2(2.642,-1.30),Vector2(2.632,-1.225),Vector2(2.65,-1.215),Vector2(2.98,-1.215),Vector2(2.988,-1.51)],"@gres")
	arc_sweep(root,angle-6.3,angle+6.3,[Vector2(2.67,-1.245),Vector2(2.97,-1.245)],"3a2c22")
	var random:=RandomNumberGenerator.new()
	random.seed=seed_value
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for plant in 3:
		var turn:=deg_to_rad(angle-3.6+plant*3.6)
		var foot:=Vector3(sin(turn),0,-cos(turn))*random.randf_range(2.75,2.88)+Vector3.UP*-1.25
		var tint:=Color("4f8a4a").lerp(Color("8fb35a"),random.randf()).lerp(Color("2f6f5e"),random.randf()*.6)
		var tall:=random.randf_range(.26,.44)
		var leaves:=random.randi_range(11,15)
		for leaf in leaves:
			var heading:=TAU*leaf/leaves+random.randf_range(-.3,.3)
			var out:=Vector3(cos(heading),0,sin(heading))
			# Côté vitre, les feuilles se redressent pour rester dans la cabine.
			var spread:=random.randf_range(.16,.34)*(.30 if out.dot(foot*Vector3(1,0,1))>0. else 1.)
			var height:=tall*random.randf_range(.65,1.)
			var across:=Vector3(-out.z,0,out.x)
			var width:=random.randf_range(.016,.026)
			var phase:=random.randf()
			var steps:=7
			for i in steps:
				for at in [[0,0],[1,0],[0,1],[0,1],[1,0],[1,1]]:
					var u:=float(i+at[0])/steps
					var half:=width*pow(sin(PI*minf(.97,.12+u*.86)),.7)
					var spine:=foot+out*spread*pow(u,1.5)+Vector3.UP*height*(u*1.55-.75*u*u*u)
					surface.set_color(tint)
					surface.set_uv(Vector2(at[1],u))
					surface.set_uv2(Vector2(phase,0.))
					surface.add_vertex(spine+across*half*(at[1]*2.-1.))
	surface.generate_normals()
	var node:=MeshInstance3D.new()
	node.name="Foliage"
	node.mesh=surface.commit()
	node.material_override=ShaderMaterial.new()
	node.material_override.shader=preload("leaf.gdshader")
	root.add_child(node)

# ---- Frise des rencontres ----

# Au-dessus de la grande baie : un médaillon par famille, posé dès que le
# joueur a étudié un astre de passage. Rien avant la première étude ; ensuite
# les places vides se voient, avec un titre et le compte.
var badges:Array=[]
var badge_title:Label3D
const BADGE_RADIUS:=3.165
const BADGE_Y:=1.385
func show_collection(book:Dictionary,portraits:Node,fresh:bool):
	if badges.is_empty():
		var quad:=QuadMesh.new()
		quad.size=Vector2.ONE*.205
		for kind in 18:
			var angle:=deg_to_rad((kind-8.5)*5.9)
			var node:=MeshInstance3D.new()
			node.name="Badge%d" % kind
			node.layers=2 # Intérieur : le télescope ne le voit pas.
			node.mesh=quad
			node.material_override=ShaderMaterial.new()
			node.material_override.shader=preload("badge.gdshader")
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
			node.position=Vector3(-POLE_X+sin(angle)*BADGE_RADIUS,BADGE_Y,-cos(angle)*BADGE_RADIUS)
			node.rotation=Vector3(.20,-angle,0)
			node.hide()
			badges.append({"node":node,"lit":false})
		badge_title=space.print_on(self,Vector3(-POLE_X,1.535,-2.985),"",.080,"3f4b44")
		badge_title.rotation.x=.42
		badge_title.layers=2
	badge_title.text="ASTRES RENCONTRÉS   ·   %d / 18" % book.size() if not book.is_empty() else ""
	if not book.is_empty(): for badge in badges: badge.node.show()
	for kind in 18:
		var badge:Dictionary=badges[kind]
		if badge.lit or not book.has(str(kind)): continue
		badge.lit=true
		badge.node.show()
		var skin:ShaderMaterial=badge.node.material_override
		skin.set_shader_parameter("portrait",portraits.image(kind))
		if fresh:
			var tween:Tween=badge.node.create_tween()
			tween.set_parallel()
			tween.tween_method(func(v): skin.set_shader_parameter("lit",v),0.,1.,1.2)
			tween.tween_method(func(v): skin.set_shader_parameter("shine",v),1.,0.,2.6)
		else: skin.set_shader_parameter("lit",1.)

## Famille du médaillon visé, ou -1.
func badge_hit(eye:Vector3,ray:Vector3)->int:
	if badges.is_empty() or not badges[0].node.visible or eye.x>0.: return -1
	for kind in badges.size():
		var toward:Vector3=badges[kind].node.position-eye
		if ray.angle_to(toward)<.125/toward.length(): return kind
	return -1

# ---- Vitres bombées ----

func glass_material(room:float)->ShaderMaterial:
	var result:=ShaderMaterial.new()
	result.shader=preload("glass.gdshader")
	result.set_shader_parameter("room",room)
	return result

# Chaque panneau se gonfle vers l'extérieur. UV : position dans le panneau.
func glazing(root:Node3D,side:float):
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pane in range(SEAMS.size()-1):
		var columns:=40
		var lines:=30
		var points:Array=[]
		for j in lines+1:
			var v:=float(j)/lines
			var y:=lerpf(GLASS_LOW,GLASS_HIGH,v)
			var gap:=opening(y,wall_radius(y))
			var start:=maxf(gap,deg_to_rad(SEAMS[pane]))
			var finish:=minf(TAU-gap,deg_to_rad(SEAMS[pane+1]))
			var row:Array=[]
			for i in columns+1:
				var u:=float(i)/columns
				var angle:=lerpf(start,finish,u)
				# Le galbe s'annule contre la collerette et s'adoucit aux joints.
				var near:=smoothstep(0.,.42,minf(angle-gap,TAU-gap-angle))
				var across:=1.-.16*pow(absf(u*2.-1.),4.)
				var radius:=wall_radius(y)+BULGE*pow(sin(PI*v),.72)*across*near
				row.append([around(angle,radius,y,side),Vector2(u,v)])
			points.append(row)
		surface.set_smooth_group(pane)
		for j in lines:
			for i in columns:
				for at in [[j,i],[j+1,i],[j,i+1],[j,i+1],[j+1,i],[j+1,i+1]]:
					surface.set_uv(points[at[0]][at[1]][1])
					surface.add_vertex(points[at[0]][at[1]][0])
	surface.generate_normals()
	var glass:=MeshInstance3D.new()
	glass.name="PanoramicWindow"
	glass.mesh=surface.commit()
	glass.material_override=glass_material(3.)
	glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(glass)

# ---- Jonctions ----

func junction(parent:Node3D,side:float):
	# Collerette posée sur la paroi du pôle, avec son joint.
	wall_sweep(parent,side,[Vector2(-.012,-.10),Vector2(-.022,.030),Vector2(-.008,.060),Vector2(.018,.074),Vector2(.105,.074),Vector2(.132,.060),Vector2(.146,.030),Vector2(.148,-.06)],space.PAPER)
	wall_sweep(parent,side,[Vector2(.140,-.02),Vector2(.143,.030),Vector2(.160,.042),Vector2(.178,.030),Vector2(.186,-.03)],space.SHELL)
	# Soufflet : il rattrape la courbe entre la paroi et l'anneau plan.
	var rows:Array=[]
	var folds:=3
	for k in folds*8+1:
		var w:=float(k)/(folds*8)
		var ridge:=.052*pow(absf(sin(PI*folds*w)),.65)
		var row:=PackedVector3Array()
		for item in loop:
			var offset:=ridge*lerpf(.08,1.,item[2])
			var at:Vector2=item[0]+item[1]*offset
			row.append(Vector3(side*lerpf(LOCK_X-.01,wall_x(item[0].x,item[0].y,0.)+(.06 if item[1].x<-.99 else .01),w),at.x+.004*(1.-item[2]),at.y))
		rows.append(row)
	skin(rows,true,"@trait",parent)

func lock_ring(side:float):
	tube_sweep(self,side,[Vector2(.075,RIGID_X-.03),Vector2(.085,RIGID_X),Vector2(-.028,RIGID_X-.02),Vector2(-.046,RIGID_X+.005),Vector2(-.052,RIGID_X+.03),Vector2(-.052,LOCK_X-.03),Vector2(-.044,LOCK_X-.008),Vector2(-.026,LOCK_X+.012),Vector2(.085,LOCK_X+.012),Vector2(.095,LOCK_X-.02),Vector2(.075,RIGID_X-.03)],space.PAPER)

# ---- Corridor ----

func corridor():
	for side in [-1.,1.]: lock_ring(side)
	# Tube rigide, percé d'un hublot de chaque côté.
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stations:=[-RIGID_X,-WINDOW_X,WINDOW_X,RIGID_X]
	for i in LOOP_STEPS:
		var a:Vector2=loop[i][0]
		var b:Vector2=loop[(i+1)%LOOP_STEPS][0]
		var glazed:=minf(a.x,b.x)>WINDOW_LOW and maxf(a.x,b.x)<WINDOW_HIGH
		for k in 3:
			if k==1 and glazed: continue
			var p:=Vector3(stations[k],a.x,a.y)
			var q:=Vector3(stations[k],b.x,b.y)
			var r:=Vector3(stations[k+1],a.x,a.y)
			var t:=Vector3(stations[k+1],b.x,b.y)
			for v in [p,r,q,q,r,t]: surface.add_vertex(v)
	surface.generate_normals()
	var tube:MeshInstance3D=space.part(self,surface.commit(),Vector3.ZERO,space.PAPER)
	tube.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	for side in [-1.,1.]: porthole(side)
	# Plancher technique et lumières rasantes, limités à la partie rigide.
	space.box(self,Vector3(0,FLOOR_Y+.004,0),Vector3(1.24,.012,1.34),"@gres",.006)
	for z in [-1.,1.]:
		space.box(self,Vector3(0,-1.41,z*.955),Vector3(1.28,.13,.10),"@email",.03)
		space.box(self,Vector3(0,1.435,z*.60),Vector3(1.24,.030,.060),space.GLOW,.012)
	for side in [-1.,1.]:
		space.box(self,Vector3(side*.60,1.39,0),Vector3(.05,.15,.92),"@email",.024)
		var sign:Label3D=space.print_on(self,Vector3(side*.60-side*.027,1.39,0),"INDUSTRIE" if side>0. else "RECHERCHE",.064,"5d6a62")
		sign.rotation.y=-side*PI*.5
	space.lamp(self,Vector3(0,.42,0),"fff9ee",.14,3.5)

func porthole(side:float):
	# Contour arrondi du hublot, suivi par un cadre blanc et son joint.
	var outline:Array[Vector2]=[]
	var corner:=.20
	var center:=Vector2(0.,(WINDOW_LOW+WINDOW_HIGH)*.5)
	var half:=Vector2(WINDOW_X,(WINDOW_HIGH-WINDOW_LOW)*.5)
	for quarter in 4:
		var sign_x:=1. if quarter in [0,3] else -1.
		var sign_y:=1. if quarter<2 else -1.
		for k in 13:
			var angle:=PI*.5*(quarter+k/12.)
			outline.append(center+Vector2(sign_x*(half.x-corner),sign_y*(half.y-corner))+Vector2(cos(angle),sin(angle))*corner)
	for part_data in [[[Vector2(.055,.015),Vector2(.060,-.030),Vector2(.030,-.048),Vector2(-.045,-.048),Vector2(-.070,-.030),Vector2(-.074,.05)],space.PAPER],[[Vector2(-.068,.05),Vector2(-.070,-.016),Vector2(-.086,-.020),Vector2(-.098,.0),Vector2(-.098,.05)],space.DARK]]:
		var rows:Array=[]
		for p in part_data[0]:
			var row:=PackedVector3Array()
			for i in outline.size():
				var tangent:=(outline[(i+1)%outline.size()]-outline[posmod(i-1,outline.size())]).normalized()
				var at:Vector2=outline[i]+Vector2(tangent.y,-tangent.x)*p.x
				row.append(Vector3(at.x,at.y,side*(half_width(at.y)+p.y)))
			rows.append(row)
		skin(rows,true,part_data[1],self)
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(0)
	var steps:=24
	for j in steps:
		for i in steps:
			for at in [[i,j],[i+1,j],[i,j+1],[i,j+1],[i+1,j],[i+1,j+1]]:
				var uv:=Vector2(at[0],at[1])/float(steps)
				var x:=lerpf(-WINDOW_X,WINDOW_X,uv.x)
				var y:=lerpf(WINDOW_LOW,WINDOW_HIGH,uv.y)
				var swell:=.17*pow(sin(PI*uv.x)*sin(PI*uv.y),.6)
				surface.set_uv(uv)
				surface.add_vertex(Vector3(x,y,side*(half_width(y)+.012+swell)))
	surface.generate_normals()
	var glass:=MeshInstance3D.new()
	glass.name="CorridorWindowSouth" if side>0. else "CorridorWindowNorth"
	glass.mesh=surface.commit()
	glass.material_override=glass_material(1.05)
	glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glass)

# ---- Porte du pôle industriel ----

func plate(inset:float,x:float,color:String):
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in LOOP_STEPS:
		var next:=(i+1)%LOOP_STEPS
		var a:Vector2=loop[i][0]*(1.-inset/HALF_WIDTH)
		var b:Vector2=loop[next][0]*(1.-inset/HALF_WIDTH)
		surface.set_normal(Vector3.LEFT)
		for v in [Vector3(x,0,0),Vector3(x,b.x,b.y),Vector3(x,a.x,a.y)]: surface.add_vertex(v)
		surface.set_normal(Vector3(0.,loop[i][1].x,loop[i][1].y))
		var lip:=x+.05
		for v in [Vector3(x,a.x,a.y),Vector3(lip,a.x,a.y),Vector3(x,b.x,b.y),Vector3(x,b.x,b.y),Vector3(lip,a.x,a.y),Vector3(lip,b.x,b.y)]: surface.add_vertex(v)
	var node:MeshInstance3D=space.part(gate,surface.commit(),Vector3.ZERO,color)
	node.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build_gate():
	add_child(gate)
	plate(.0,LOCK_X-.02,space.SHELL)
	plate(.10,LOCK_X-.055,space.PAPER)
	var face:=LOCK_X-.06
	# Deux vantaux et une poignée.
	# Le joint central s'interrompt autour du texte.
	space.box(gate,Vector3(face,-.565,0),Vector3(.012,1.57,.010),space.STEEL,.004)
	space.box(gate,Vector3(face,.835,0),Vector3(.012,.63,.010),space.STEEL,.004)
	space.box(gate,Vector3(face-.01,-.42,0),Vector3(.05,.050,.50),"@satin",.022)
	space.print_on(gate,Vector3(face-.014,.43,0),"PÔLE INDUSTRIEL",.075,"4b5750").rotation.y=-PI*.5
	space.print_on(gate,Vector3(face-.014,.29,0),"VERROUILLÉ",.042,"7d8a82").rotation.y=-PI*.5
