extends Node3D
## Le livre ancien de l'Atlas, ouvert : ais de bois couverts de cuir, nerfs, coins,
## fermoirs, signet et cahiers de parchemin. Une unité vaut la largeur d'une page.
## Le même livre est posé dans l'Arche et sert à la lecture (reader.gd).
const TALL:=1.3125
const BOARD:=.036
const FAN:=.62    # Les pages du dessous avancent davantage : la tranche se voit en biais.
const SQUARE:=.046 # Ce que les plats dépassent des pages.
const TILT:=.145  # Ouverture de chaque moitié.
const TURN_TIME:=1.05
const LIFT:=.0005  # Une feuille en l'air passe devant les pages posées.
var thick:=[.115,.150]
var faces:Array=[]  # Matières des deux pages posées, gauche puis droite.
var halves:Array=[]
var open:Array=[{},{}]   # Ce que montrent les deux pages posées.
var goal:Array=[{},{}]   # Ce qu'elles montreront quand tout sera retombé.
var flights:Array=[]     # Feuilles en l'air, de la plus à gauche à la plus à droite.
var spare:Array=[]       # Feuilles rangées, prêtes à resservir.
var reading:=false       # Le livre ouvert sous les yeux du joueur, et non celui de la table.
var brass:Material
static var sheets:Array=[] # Recto et verso d'une feuille, à plat.
static var mold:Array=[] # Pièces du premier livre construit : le second réutilise les mêmes formes.
var pieces:Array=[]

func build(metal:Material,left:=.115,right:=.150):
	brass=metal
	thick=[left,right]
	if mold.is_empty():
		for side in 2: half(side)
		spine()
		for item in pieces: mold.append([halves.find(item.get_parent()),item.mesh,item.material_override,item.transform])
		pieces.clear()
	else: recast()
	# Les deux pages posées ont exactement la forme d'une feuille arrivée.
	for side in 2:
		var skin:=page_skin(side==0)
		skin.set_shader_parameter("turn",1.-side)
		skin.set_shader_parameter("seed",3.1+side*5.7)
		var page:=MeshInstance3D.new()
		page.name="Page"
		page.mesh=flat(side==0)
		page.material_override=skin
		page.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		page.custom_aabb=AIR
		add_child(page)
		faces.append(skin)

const AIR:=AABB(Vector3(-1.3,-.2,-.8),Vector3(2.6,1.6,1.6))

func page_skin(verso:bool)->ShaderMaterial:
	var skin:=ShaderMaterial.new()
	skin.shader=preload("parchment_read.gdshader") if reading else preload("parchment.gdshader")
	for pair in [["back",verso],["tilt",TILT],["thick_left",thick[0]],["thick_right",thick[1]]]: skin.set_shader_parameter(pair[0],pair[1])
	return skin

## Une face de feuille : la forme vient du shader, il ne reste que la grille.
static func flat(verso:bool)->ArrayMesh:
	if sheets.is_empty():
		for face in 2:
			var out:=SurfaceTool.new()
			out.begin(Mesh.PRIMITIVE_TRIANGLES)
			var across:=52
			var down:=26
			for j in down+1:
				for i in across+1:
					var u:=pow(float(i)/across,1.5) # Plus serré près du pli, où la page plonge.
					var v:=float(j)/down
					out.set_uv(Vector2(1.-u if face==1 else u,v))
					out.set_uv2(Vector2(u,v))
					out.set_normal(Vector3.UP)
					out.add_vertex(Vector3(u,0.,(v-.5)*TALL))
			for j in down:
				for i in across:
					var a:=j*(across+1)+i
					for index in ([a,a+1,a+across+1,a+1,a+across+2,a+across+1] if face==0 else [a,a+across+1,a+1,a+1,a+across+1,a+across+2]): out.add_index(index)
			sheets.append(out.commit())
	return sheets[1 if verso else 0]

func recast():
	for side in 2:
		var root:=Node3D.new()
		add_child(root)
		root.rotation.z=(-1. if side==0 else 1.)*TILT
		halves.append(root)
	for item in mold:
		piece(self if item[0]<0 else halves[item[0]],item[1],item[2]).transform=item[3]
	pieces.clear()

## Hauteur de la page au-dessus du plat, du pli (0) au bord (1).
static func crest(u:float,tall:float)->float:
	return tall*lerpf(.16,1.,1.-exp(-u*12.))+.026*sin(PI*u)

func half(side:int):
	var s:=-1. if side==0 else 1.
	var root:=Node3D.new()
	add_child(root)
	root.rotation.z=s*TILT
	halves.append(root)
	var tall:float=thick[side]
	var edge:float=1.+FAN*tall
	# Deux feuilles qui bâillent, juste sous la page ouverte.
	for k in 2:
		var under:=ShaderMaterial.new()
		under.shader=preload("vellum.gdshader")
		under.set_shader_parameter("seed",11.+k*4.+side*2.)
		piece(root,sheet(s,tall,.007*(k+1),.007+.006*k),under)
	# Tranches : bord, tête et queue.
	var layers:=ShaderMaterial.new()
	layers.shader=preload("tranche.gdshader")
	layers.set_shader_parameter("tall",tall)
	var out:=SurfaceTool.new()
	out.begin(Mesh.PRIMITIVE_TRIANGLES)
	var low:=.004
	for i in 24:
		for j in 6: quad(out,func(a,b):
			var z:=lerpf(-TALL*.5,TALL*.5,(i+a)/24.)
			var d:float=(j+b)/6.
			var wave:=.0035*sin(z*31.+d*17.)+.002*sin(z*83.)
			return [Vector3(s*(lerpf(1.,edge,d)+wave*sin(PI*d)),lerpf(crest(1.,tall)-low,0.,d),z),Vector2(z*2.,d)],s>0.)
	for end in [-1.,1.]:
		for i in 26:
			for j in 5: quad(out,func(a,b):
				var u:float=(i+a)/26.
				var d:float=(j+b)/5.
				return [Vector3(s*u*lerpf(1.,edge,d),lerpf(crest(u,tall)-low,0.,d),end*(TALL*.5-.004+.003*sin(u*40.)*sin(PI*d))),Vector2(u*2.+end,d)],s*end<0.)
	out.generate_normals()
	piece(root,out.commit(),layers)
	# Plat : une planche couverte de cuir, plus grande que les pages.
	var reach:=edge+SQUARE
	var deep:=TALL*.5+SQUARE
	var hide_skin:=ShaderMaterial.new()
	hide_skin.shader=preload("leather.gdshader")
	hide_skin.set_shader_parameter("extent",Vector2(reach,deep))
	piece(root,plank(s*.004,s*reach,deep,BOARD,.035),hide_skin)
	# Coins de laiton rabattus sur le plat, avec leur clou.
	for end in [-1.,1.]:
		piece(root,bar(Vector3(s*(reach-.075),-BOARD*.5,end*(deep-.010)),Vector3(.166,BOARD+.013,.032)),brass)
		piece(root,bar(Vector3(s*(reach-.010),-BOARD*.5,end*(deep-.075)),Vector3(.032,BOARD+.013,.166)),brass)
		stud(root,Vector3(s*(reach-.020),.006,end*(deep-.020)),.015)
	for end in [-1.,1.]:
		var at:=Vector3(s*reach,0.,end*.36)
		if side==0:
			# Contre-agrafes du fermoir.
			piece(root,bar(at+Vector3(.014,.004,0.),Vector3(.050,.012,.085)),brass)
			stud(root,at+Vector3(.012,.010,0.),.009)
		else: strap(root,at,hide_skin)
	if side==1: ribbon(root,tall)

func strap(root:Node3D,at:Vector3,skin:Material):
	# La lanière retombe le long du plat, son agrafe au bout.
	var path:=[Vector2(-.045,.005),Vector2(-.004,.006),Vector2(.016,-.006),Vector2(.028,-.045),Vector2(.034,-.10),Vector2(.044,-.155)]
	var cloth:=SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in path.size()-1:
		for lift in [0.,.009]: quad(cloth,func(a,b):
			var p:Vector2=path[i].lerp(path[i+1],a)
			return [at+Vector3(p.x+lift,p.y+lift*.5,(b-.5)*.062),Vector2(p.x,b)],lift>0.)
	cloth.generate_normals()
	piece(root,cloth.commit(),skin)
	piece(root,bar(at+Vector3(.049,-.168,0.),Vector3(.016,.052,.074)),brass)
	stud(root,at+Vector3(-.028,.010,0.),.008)

# Le signet dépasse au pied du livre, pris entre deux cahiers : aucune feuille ne le traverse.
func ribbon(root:Node3D,tall:float):
	var path:=[]
	for i in 6: path.append(Vector3(.070,crest(.07,tall)-.020-i*.001,lerpf(TALL*.5-.030,TALL*.5+.012,i/5.)))
	for i in 10: path.append(Vector3(.072+.012*sin(i*.7),crest(.07,tall)-.030-i*.024,TALL*.5+.017+.010*sin(i*.55)))
	var cloth:=SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in path.size()-1: quad(cloth,func(a,b):
		var p:Vector3=path[i].lerp(path[i+1],a)
		# Bout taillé en queue d'aronde.
		if i==path.size()-2 and a>.5: p.y+=.022*absf(b-.5)*-2.+.022
		return [p+Vector3((b-.5)*.026,0.,0.),Vector2(a,b)],true)
	cloth.generate_normals()
	var silk:=StandardMaterial3D.new()
	silk.albedo_color=Color("8c2620")
	silk.roughness=.55
	silk.cull_mode=BaseMaterial3D.CULL_DISABLED
	piece(root,cloth.commit(),silk)

func spine():
	var skin:=ShaderMaterial.new()
	skin.shader=preload("leather.gdshader")
	skin.set_shader_parameter("extent",Vector2(1.,TALL*.5+SQUARE))
	var hull:=SurfaceTool.new()
	hull.begin(Mesh.PRIMITIVE_TRIANGLES)
	var deep:=TALL*.5+SQUARE
	var bow:=func(turn:float,radius:float,z:float)->Vector3: return Vector3(-cos(turn)*radius*1.15,-BOARD*.55-sin(turn)*radius*.62,z)
	for i in 14:
		quad(hull,func(a,b): return [bow.call(PI*(i+a)/14.,.058,lerpf(-deep,deep,b)),Vector2((i+a)/14.,b)],true)
		quad(hull,func(a,b): return [bow.call(PI*(i+a)/14.,.040,lerpf(-deep,deep,b)),Vector2((i+a)/14.,b)],false)
		for end in [-1.,1.]: quad(hull,func(a,b): return [bow.call(PI*(i+a)/14.,lerpf(.040,.058,b),end*deep),Vector2((i+a)/14.,b)],end>0.)
	# Cinq nerfs, là où les ficelles tiennent les cahiers.
	for k in 5:
		var at:=lerpf(-deep*.74,deep*.74,k/4.)
		for i in 14:
			for j in 6: quad(hull,func(a,b):
				var round_at:float=PI*(j+b)/6.
				return [bow.call(PI*(i+a)/14.,.056+.015*sin(round_at),at-.024*cos(round_at)),Vector2((i+a)/14.,b)],true)
	hull.generate_normals()
	piece(self,hull.commit(),skin)
	# Tranchefiles : fil rouge et écru, en tête et en queue.
	for end in [-1.,1.]:
		for k in 12:
			var u:=(k+.5)/12.*2.-1.
			var bead:=SphereMesh.new()
			bead.radius=.008
			bead.height=.016
			bead.radial_segments=8
			bead.rings=4
			var thread:=StandardMaterial3D.new()
			thread.albedo_color=Color("8a2f25") if k%2==0 else Color("d9c79c")
			thread.roughness=.8
			var node:=piece(self,bead,thread)
			node.position=Vector3(u*.042,.006+.026*absf(u),end*(TALL*.5+.004))

# ---- Formes ----

func piece(parent:Node3D,mesh:Mesh,skin:Material)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=skin
	parent.add_child(node)
	pieces.append(node)
	return node

func quad(out:SurfaceTool,at:Callable,flip:bool):
	var corners:=[at.call(0.,0.),at.call(1.,0.),at.call(0.,1.),at.call(1.,1.)]
	for k in ([0,2,1,1,2,3] if flip else [0,1,2,2,1,3]):
		out.set_uv(corners[k][1])
		out.add_vertex(corners[k][0])

## Une feuille posée sur le bloc. UV : la page telle qu'on la lit ; UV2 : du pli au bord.
func sheet(s:float,tall:float,sink:float,longer:=0.)->ArrayMesh:
	var out:=SurfaceTool.new()
	out.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across:=44
	var down:=22
	for j in down+1:
		for i in across+1:
			# Plus serré près du pli, où la page plonge.
			var u:=pow(float(i)/across,1.6)
			var v:=float(j)/down
			var gap:=.0045*sin(v*9.+u*3.)*u*u+.0030*sin(v*21.-u*6.)*u
			out.set_uv(Vector2(u if s>0. else 1.-u,v))
			out.set_uv2(Vector2(u,v))
			out.set_normal(Vector3.UP)
			out.add_vertex(Vector3(s*u*(1.+longer),crest(u,tall)+gap-sink,(v-.5)*TALL))
	for j in down:
		for i in across:
			var a:=j*(across+1)+i
			var turn:=[a,a+1,a+across+1,a+1,a+across+2,a+across+1] if s>0. else [a,a+across+1,a+1,a+1,a+across+1,a+across+2]
			for index in turn: out.add_index(index)
	out.generate_normals()
	return out.commit()

func plank(from:float,to:float,deep:float,thickness:float,corner:float)->ArrayMesh:
	var middle:=Vector2((from+to)*.5,0.)
	var extent:=Vector2(absf(to-from)*.5,deep)
	var outline:Array[Vector2]=[]
	for quarter in 4:
		var c:=Vector2(1. if quarter in [0,3] else -1.,1. if quarter<2 else -1.)*(extent-Vector2.ONE*corner)
		for k in 7: outline.append(c+Vector2.from_angle(PI*.5*(quarter+k/6.))*corner)
	var out:=SurfaceTool.new()
	out.begin(Mesh.PRIMITIVE_TRIANGLES)
	# [retrait, hauteur] : arêtes adoucies par l'usure.
	var rows:=[[-1.,0.],[.010,0.],[.003,-.003],[0.,-.011],[0.,-thickness+.011],[.003,-thickness+.003],[.010,-thickness],[-1.,-thickness]]
	var ring:=func(row:Array,i:int)->Vector3:
		var p:Vector2=outline[i%outline.size()]
		p=Vector2.ZERO if row[0]<0. else p-p.normalized()*row[0]
		return Vector3(p.x+middle.x,row[1],p.y)
	for j in rows.size()-1:
		for i in outline.size(): quad(out,func(a,b):
			var p:Vector3=ring.call(rows[j+int(b)],i+int(a))
			return [p,Vector2(p.x,p.z)],false)
	out.generate_normals()
	return out.commit()

func bar(center:Vector3,size:Vector3)->ArrayMesh:
	var out:=SurfaceTool.new()
	out.begin(Mesh.PRIMITIVE_TRIANGLES)
	var inner:=size*.5-Vector3.ONE*minf(.004,size[size.min_axis_index()]*.3)
	for axis in 3:
		for side in [-1.,1.]:
			var u:=(axis+1)%3
			var v:=(axis+2)%3
			for i in 3:
				for j in 3: quad(out,func(a,b):
					var p:=Vector3.ZERO
					var us:=[-size[u]*.5,-inner[u],inner[u],size[u]*.5]
					var vs:=[-size[v]*.5,-inner[v],inner[v],size[v]*.5]
					p[axis]=size[axis]*.5*side
					p[u]=us[i+int(a)]
					p[v]=vs[j+int(b)]
					var held:=p.clamp(-inner,inner)
					var n:=(p-held)
					return [center+held+(n.normalized()*minf(n.length(),(size*.5-inner).x) if n.length()>0. else n),Vector2(a,b)],side<0.)
	out.generate_normals()
	return out.commit()

func stud(root:Node3D,at:Vector3,extent:float):
	var dome:=SphereMesh.new()
	dome.radius=extent
	dome.height=extent*1.5
	dome.radial_segments=16
	dome.rings=8
	piece(root,dome,brass).position=at

# ---- Pages ----
# Une page se décrit par {ink, clear, seed} (voir printer.gd).

func paint(skin:ShaderMaterial,look:Dictionary):
	skin.set_shader_parameter("printed",look.has("ink"))
	if not look.has("ink"): return
	skin.set_shader_parameter("ink",look.ink)
	skin.set_shader_parameter("clear",Vector4(look.clear.position.x,look.clear.position.y,look.clear.size.x,look.clear.size.y))
	skin.set_shader_parameter("seed",look.seed)

static func same(a:Dictionary,b:Dictionary)->bool: return a.get("ink")==b.get("ink")

func lay(side:int,look:Dictionary):
	open[side]=look
	paint(faces[side],look)

## Pose les deux pages tout de suite.
func show_spread(looks:Array):
	settle()
	goal=looks.duplicate()
	for side in 2: lay(side,looks[side])

func busy()->bool: return not flights.is_empty()

## Tourne vers une autre double page. direction 1 : vers la fin du livre.
## between : pages entrevues quand on saute plusieurs feuilles, [recto, verso, recto…].
func turn(direction:int,looks:Array,between:Array=[]):
	var way:=1. if direction>0 else 0.
	# Une feuille encore en l'air qui repart d'où elle vient.
	var opposite:=flights.filter(func(f): return f.goal!=way)
	if not opposite.is_empty():
		var leaf:Dictionary=opposite[0] if direction>0 else opposite[-1]
		if between.is_empty() and same(leaf.looks[1 if direction>0 else 0],looks[0 if direction>0 else 1]):
			leaf.goal=way
			goal=looks.duplicate()
			return
		settle()
	var chain:=[goal[1 if direction>0 else 0]]+between+[looks[0 if direction>0 else 1]]
	var count:=floori(chain.size()/2.)
	for k in count:
		var pair:=[chain[k*2],chain[k*2+1]]
		if direction<0: pair.reverse()
		var leaf:=take(pair)
		leaf.merge({"x":1.-way,"speed":0.,"goal":way,"wait":k*.075,"from":LIFT*(1+count-k),"to":LIFT*(1+k)},true)
		pose(leaf)
		if direction>0: flights.append(leaf)
		else: flights.push_front(leaf)
	goal=looks.duplicate()
	# La page d'en dessous attend déjà, prête à être découverte.
	lay(1 if direction>0 else 0,looks[1 if direction>0 else 0])

func take(looks:Array)->Dictionary:
	var leaf:Dictionary=spare.pop_back() if not spare.is_empty() else {}
	if leaf.is_empty():
		leaf={"skins":[],"nodes":[]}
		for face in 2:
			var node:=MeshInstance3D.new()
			node.name="Feuille"
			node.set_meta("matter",true)
			node.mesh=flat(face==1)
			node.material_override=page_skin(face==1)
			node.custom_aabb=AIR
			# Un seul côté porte l'ombre des deux.
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if face==0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
			leaf.skins.append(node.material_override)
			leaf.nodes.append(node)
	leaf["looks"]=looks
	for face in 2:
		paint(leaf.skins[face],looks[face])
		leaf.nodes[face].show()
	return leaf

func pose(leaf:Dictionary):
	var t:float=leaf.x
	t=t*t*(3.-2.*t)
	for skin in leaf.skins:
		skin.set_shader_parameter("turn",t)
		skin.set_shader_parameter("lift",lerpf(leaf.from,leaf.to,t) if leaf.goal>.5 else lerpf(leaf.to,leaf.from,t))

func step(dt:float):
	if flights.is_empty(): return
	var hurry:=1.+.22*(flights.size()-1) # Plusieurs feuilles à la fois : la main va plus vite.
	for leaf in flights.duplicate():
		leaf.wait-=dt
		if leaf.wait>0.: continue
		var way:=1. if leaf.goal>.5 else -1.
		leaf.speed=move_toward(leaf.speed,way*hurry,dt*9.)
		leaf.x=clampf(leaf.x+leaf.speed*dt/TURN_TIME,0.,1.)
		pose(leaf)
		if leaf.x==leaf.goal: land(leaf)

func land(leaf:Dictionary):
	flights.erase(leaf)
	var left_side:bool=leaf.goal>.5
	lay(0 if left_side else 1,leaf.looks[1 if left_side else 0])
	for node in leaf.nodes: node.hide()
	spare.append(leaf)

## Termine aussitôt les feuilles en cours.
func settle():
	for leaf in flights:
		for node in leaf.nodes: node.hide()
		spare.append(leaf)
	flights.clear()
	for side in 2: if not same(open[side],goal[side]): lay(side,goal[side])
