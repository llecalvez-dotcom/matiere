extends Node3D
## Buses de lancement des automates : douze tubes posés sur le pourtour extérieur
## des deux pôles. Douze lamelles de laiton s'ouvrent, les bobines montent en charge,
## l'objet sort, le tube recule puis se referme.
## Tout est instancié : une douzaine d'appels de dessin pour l'ensemble.
const PETALS:=12
const COILS:=[.17,.27,.37]
const LIP:=.525
const OPENING:=.50 # Avance de l'ouverture sur la sortie de l'objet, en secondes.
const IDLE:=Color("1f4a4f")
var space:Node3D
var places:Array[Transform3D]=[]
var fixed:Array[MultiMesh]=[]
var sliding:Array[MultiMesh]=[]
var petals:MultiMesh
var coils:MultiMesh
var throats:MultiMesh
var flashes:Array[MeshInstance3D]=[]
var opened:=PackedFloat32Array()
var held:=PackedFloat32Array()
var heat:=PackedFloat32Array()
var kick:=PackedFloat32Array()
var tints:=PackedColorArray()
var awake:=PackedByteArray()
var shots:=0

func build(owner_space:Node3D):
	space=owner_space
	var count:int=space.rocks.AUTO_PORT_COUNT
	for list in [opened,held,heat,kick]: list.resize(count)
	tints.resize(count)
	awake.resize(count)
	for i in count:
		var out:Vector3=space.rocks.port_direction(i)
		var side:=out.cross(Vector3.UP).normalized()
		places.append(Transform3D(Basis(side,out,side.cross(out)),space.rocks.port_anchor(i)))
		tints[i]=IDLE
	var works=space.works
	var draft:=Node3D.new()
	add_child(draft)
	# Embase vissée à la coque.
	fixed.append(field(works.turned(draft,[Vector2(.02,-.05),Vector2(.31,-.05),Vector2(.318,-.03),Vector2(.310,.0),Vector2(.262,.055),Vector2(.225,.06)],"@email"),count))
	fixed.append(field(works.turned(draft,[Vector2(.272,.018),Vector2(.292,.030),Vector2(.272,.046)],"@laiton"),count))
	var braces:=field(works.pipe(draft,[Vector3(.292,.0,0),Vector3(.287,.12,0),Vector3(.262,.25,0),Vector3(.232,.33,0)],.017,"@laiton"),count*3)
	for i in count:
		for k in 3: braces.set_instance_transform(i*3+k,places[i]*Transform3D(Basis(Vector3.UP,TAU*(k+.25)/3.),Vector3.ZERO))
	# Tube fuselé, qui recule au départ de l'objet.
	sliding.append(field(works.turned(draft,[Vector2(.226,.0),Vector2(.214,.13),Vector2(.205,.30),Vector2(.214,.43),Vector2(.236,.495),Vector2(.238,.525),Vector2(.214,.535),Vector2(.196,.520),Vector2(.180,.46),Vector2(.176,.10)],"@email"),count))
	sliding.append(field(works.turned(draft,[Vector2(.177,.47),Vector2(.170,.30),Vector2(.170,.02),Vector2(.0,.02)],"@joint"),count))
	sliding.append(field(works.turned(draft,[Vector2(.232,.482),Vector2(.247,.497),Vector2(.232,.512)],"@laiton"),count))
	petals=field(petal(draft),count*PETALS)
	coils=field(space.hoop(draft,0.,.213,.0105,"#ffffff"),count*COILS.size(),true)
	throats=field(works.turned(draft,[Vector2(.168,.0),Vector2(.0,.0)],"#ffffff"),count,true)
	draft.queue_free()
	for i in count:
		for list in fixed: list.set_instance_transform(i,places[i])
		var quad:=QuadMesh.new()
		quad.size=Vector2.ONE*1.5
		var flash:=MeshInstance3D.new()
		flash.mesh=quad
		flash.material_override=ShaderMaterial.new()
		flash.material_override.shader=preload("launch_glow.gdshader")
		flash.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(flash)
		flash.position=places[i]*Vector3(0.,LIP+.10,0.)
		flash.hide()
		flashes.append(flash)
		pose(i)

# Reprend la forme et la matière d'une pièce modèle, pour toutes les buses.
func field(model:MeshInstance3D,count:int,colored:=false)->MultiMesh:
	var result:=MultiMesh.new()
	result.transform_format=MultiMesh.TRANSFORM_3D
	result.use_colors=colored
	result.mesh=model.mesh
	result.instance_count=count
	var node:=MultiMeshInstance3D.new()
	node.multimesh=result
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if colored:
		var glow:=StandardMaterial3D.new()
		glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.vertex_color_use_as_albedo=true
		glow.cull_mode=BaseMaterial3D.CULL_DISABLED
		node.material_override=glow
	else: node.material_override=model.material_override
	add_child(node)
	return result

# Lamelle galbée à bout rond. L'origine est la charnière, sur la lèvre du tube ;
# fermées, les lamelles se recouvrent en coupole.
func petal(parent:Node3D)->MeshInstance3D:
	var rows:Array=[]
	for face in 2: # Deux faces : la lamelle a une épaisseur.
		for j in 11:
			var t:float=(j if face==0 else 10-j)/10.
			var row:=PackedVector3Array()
			var width:float=.0515*sqrt(maxf(0.,1.-pow(t,5.)))
			var inward:=.204*(1.-cos(t*PI*.44))
			var up:=.112*sin(t*PI*.5)-.007*face
			for i in 9:
				var across:=lerpf(-1.,1.,i/8.)
				row.append(Vector3(-inward-across*across*width*.13-.004*face,up,across*width))
			rows.append(row)
	rows.append(rows[0])
	return space.shell.skin(rows,false,"@laiton",parent)

## L'objet arrive dans le tube : la buse s'ouvre et se met en charge.
func prepare(index:int,tint:Color):
	if index<0 or index>=places.size(): return
	tints[index]=tint
	held[index]=maxf(held[index],OPENING+1.05)
	awake[index]=1

## L'objet franchit la lèvre.
func fire(index:int,tint:Color):
	prepare(index,tint)
	shots+=1
	heat[index]=1.
	kick[index]=1.
	held[index]=.85

func pose(i:int):
	var place:=places[i]
	var back:=kick[i]*kick[i]*(3.-2.*kick[i])*.105
	var tube:=place*Transform3D(Basis.IDENTITY,Vector3(0.,-back,0.))
	for list in sliding: list.set_instance_transform(i,tube)
	var swing:=smoothstep(0.,1.,opened[i])*deg_to_rad(96.)
	for k in PETALS:
		var turn:=Basis(Vector3.UP,TAU*k/PETALS)
		petals.set_instance_transform(i*PETALS+k,tube*Transform3D(turn*Basis(Vector3.BACK,-swing),turn*Vector3(.204,LIP+.006+.003*(k%2),0.)))
	var charge:=clampf(opened[i]*1.15,0.,1.)
	for k in COILS.size():
		var lit:=clampf(charge*3.-k*.8,0.,1.)*(.55+.45*heat[i])
		coils.set_instance_transform(i*COILS.size()+k,tube*Transform3D(Basis.IDENTITY,Vector3(0.,COILS[k],0.)))
		coils.set_instance_color(i*COILS.size()+k,IDLE.lerp(tints[i].lerp(Color.WHITE,.30+.45*heat[i]),lit))
	throats.set_instance_transform(i,tube*Transform3D(Basis.IDENTITY,Vector3(0.,.06,0.)))
	throats.set_instance_color(i,Color("0c1719").lerp(tints[i].lerp(Color.WHITE,.25+.6*heat[i]),charge*(.35+.65*heat[i])))

func step(dt:float,eye:Vector3):
	if not visible: return
	for i in places.size():
		if awake[i]==0: continue
		held[i]=maxf(0.,held[i]-dt)
		opened[i]=move_toward(opened[i],1. if held[i]>0. else 0.,dt/(OPENING*.8 if held[i]>0. else 1.1))
		heat[i]=maxf(0.,heat[i]-dt*1.25)
		kick[i]=maxf(0.,kick[i]-dt*(1.6 if kick[i]<.85 else 6.))
		pose(i)
		var flash:=flashes[i]
		flash.visible=heat[i]>.05
		if flash.visible:
			var toward:=eye-flash.position
			if toward.length_squared()>.01: flash.look_at_from_position(flash.position,flash.position-toward,Vector3.UP if absf(toward.normalized().y)<.98 else Vector3.RIGHT)
			flash.material_override.set_shader_parameter("time_ratio",1.-heat[i])
			flash.material_override.set_shader_parameter("power",.85*heat[i])
			flash.material_override.set_shader_parameter("tint",tints[i])
		if held[i]<=0. and opened[i]<=0. and heat[i]<=0. and kick[i]<=0.:
			awake[i]=0
			flash.hide()
