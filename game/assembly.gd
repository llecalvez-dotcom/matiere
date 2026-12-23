extends Node3D
# A fixed surface sample plus smaller grains flowing through the emitter.
# Every particle is rendered and animated in one GPU-instanced draw call.
const COUNT := 22000
const FLUX_COUNT := 1800
const LAB_DIAMETER := .76
const REVEAL_SECONDS := 1.45
const SETTLE_SECONDS := 1.9
var surface_count:=COUNT
var flux_count:=FLUX_COUNT
var renderer := MultiMeshInstance3D.new()
var mesh := MultiMesh.new()
var bead_material := ShaderMaterial.new()
var rng := RandomNumberGenerator.new()
var model:Node3D
var kind := -1
var targets := PackedVector3Array()
var normals := PackedVector3Array()
var ranks := PackedFloat32Array()
var material_layers: Array[ShaderMaterial] = []
var clock := 0.
var staging := 0
var settling := 0. # secondes depuis la fin de l'assemblage
var last_progress := 0.
var phase := "idle"

func _ready():
	var bead := QuadMesh.new()
	bead.size=Vector2(2.,2.)
	bead_material.shader=preload("bead.gdshader")
	bead_material.set_shader_parameter("surface_count",surface_count)
	bead.material=bead_material
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_colors=true
	mesh.use_custom_data=true
	mesh.mesh=bead
	mesh.instance_count=surface_count+flux_count
	mesh.visible_instance_count=0
	renderer.multimesh=mesh
	renderer.custom_aabb=AABB(Vector3(-.72,-.65,-.72),Vector3(1.44,1.30,1.44))
	renderer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(renderer)
	targets.resize(surface_count)
	normals.resize(surface_count)
	ranks.resize(surface_count)

func clear():
	if is_instance_valid(model):
		remove_child(model)
		model.queue_free()
	model=null
	material_layers.clear()
	kind=-1
	phase="idle"
	mesh.visible_instance_count=0

func collect_materials(node:Node3D):
	if node is MeshInstance3D and node.material_override:
		var material:Material=node.material_override
		if material is StandardMaterial3D:
			var replacement:=ShaderMaterial.new()
			replacement.shader=preload("assembly_solid.gdshader")
			replacement.set_shader_parameter("base_color",material.albedo_color)
			node.material_override=replacement
			material=replacement
		if material is ShaderMaterial and not material_layers.has(material):
			material_layers.append(material)
	for child in node.get_children():
		if child is Node3D: collect_materials(child)

func begin(id:int,new_model:Node3D,geometry):
	clear()
	kind=id
	model=new_model
	add_child(model)
	model.hide()
	rng.seed=73921+id*173
	clock=0.
	last_progress=0.
	settling=0.
	phase="assembling"
	staging=1 if id in [4,5,6] else 2 if id>=7 and id<=12 else 3 if id==13 else 5 if id==15 else 4 if id in [14,16,17] else 0
	# Les disques sont penchés vers le joueur, sinon il les verrait par la tranche.
	if id<32: rotation.x=.52 if id in [13,15] else -.55 if id in [16,17] else 0.
	bead_material.set_shader_parameter("staging",staging)
	bead_material.set_shader_parameter("kind_rock",1. if id<4 else 0.)
	var hot:=Color("ff7a24")
	if staging==2: hot=geometry.Variety.PLASMA[id-7]
	elif id==14: hot=Color("e58a5a")
	elif staging==4: hot=Color("d8cbe6")
	bead_material.set_shader_parameter("hot",hot)
	var triangles := []
	var surfaces := []
	# Sample the original normalised model in its own coordinates.
	model.scale=Vector3.ONE
	geometry.collect_meshes(model,Transform3D.IDENTITY,surfaces)
	var cumulative := PackedFloat64Array()
	var area:=0.
	for entry in surfaces:
		var faces:PackedVector3Array = entry.mesh.get_faces()
		for i in range(0,faces.size(),3):
			var a:Vector3=entry.transform*faces[i]
			var b:Vector3=entry.transform*faces[i+1]
			var c:Vector3=entry.transform*faces[i+2]
			var cross_vector := (b-a).cross(c-a)
			var weight:=cross_vector.length()
			if weight<.000000001: continue
			area+=weight
			cumulative.append(area)
			triangles.append([a,b,c,cross_vector.normalized()])
	# Stratified sampling distributes tiny grains evenly across the actual relief.
	# Rang et numéro dans un même entier : le tri natif évite une image figée.
	var order:=PackedInt64Array()
	order.resize(surface_count)
	for i in surface_count:
		var point := Vector3.ZERO
		var normal := Vector3.UP
		if id in [16,17]:
			var radius:=sqrt((i+rng.randf())/surface_count)*.48
			var arm:=TAU*(i%3)/3.
			var angle:=arm+radius*8.+rng.randfn()*(.23+radius*.38)
			if i%13==0: angle=rng.randf()*TAU
			point=Vector3(cos(angle)*radius,sin(angle)*radius,rng.randfn()*.018)
			if id==17:
				point=point*.47+Vector3(cos(i%5*TAU/5.),sin(i%5*TAU/5.),0.)*.28
			normal=Vector3.BACK
		elif id==14:
			var angle:=rng.randf()*TAU
			var radius:=rng.randf_range(.15,.43)
			point=Vector3(cos(angle)*radius,sin(angle)*radius,rng.randfn()*.08)
			normal=point.normalized()
		elif area>0.:
			var pick := (i+rng.randf())/surface_count*area
			var j:=clampi(cumulative.bsearch(pick),0,triangles.size()-1)
			var triangle:Array=triangles[j]
			var a:=sqrt(rng.randf())
			var b:=rng.randf()
			point=triangle[0]*(1.-a)+triangle[1]*a*(1.-b)+triangle[2]*a*b
			normal=triangle[3]
			if normal.dot(point)<0.: normal=-normal
		targets[i]=point*LAB_DIAMETER
		normals[i]=normal
		# Build upward along a slightly twisted front, with no abrupt planar cut.
		ranks[i]=point.y+.055*sin(atan2(point.z,point.x)*3.+point.y*9.)+rng.randf_range(-.032,.032)
		order[i]=int((ranks[i]+4.)*1.e8)*65536+i
	order.sort()
	for j in surface_count:
		var i:=order[j]%65536
		var point:=targets[i]
		var normal:=normals[i]*.5+Vector3.ONE*.5
		mesh.set_instance_transform(j,Transform3D(Basis.IDENTITY,point))
		mesh.set_instance_color(j,Color(normal.x,normal.y,normal.z,1.))
		mesh.set_instance_custom_data(j,Color(point.x+.5,point.y+.5,point.z+.5,rng.randf()))
	for j in range(surface_count,surface_count+flux_count):
		mesh.set_instance_transform(j,Transform3D.IDENTITY)
		mesh.set_instance_color(j,Color(.5,1.,.5,1.))
		mesh.set_instance_custom_data(j,Color(.5,.5,.5,rng.randf()))
	model.scale=Vector3.ONE*LAB_DIAMETER
	collect_materials(model)
	set_reveal(0.)

func set_reveal(value:float):
	if not is_instance_valid(model): return
	for material in material_layers:
		material.set_shader_parameter("assembly_reveal",value)
		material.set_shader_parameter("assembly_center",model.global_position.y)

# Refroidissement d'une planète ou allumage d'une étoile, à la fin de l'assemblage.
func finish(progress:float):
	if staging==1: tune("glow",1.15*pow(1.-progress,1.6))
	elif staging==2 or staging==5: tune("ignition",smoothstep(.05,1.,progress))

func tune(key:String,value:float):
	for material in material_layers: material.set_shader_parameter(key,value)

func step(dt:float,remaining:float,total:float):
	if kind<0: return
	# Le socle tourne ; un disque garde sa face vers le joueur.
	if kind<32 and staging>=3: rotation.y=-get_parent().rotation.y
	elif kind<32: rotation.y=0.
	if remaining<=0.:
		if phase!="ready":
			phase="ready"
			model.show()
			model.scale=Vector3.ONE*LAB_DIAMETER
			set_reveal(1.)
			mesh.visible_instance_count=0
			last_progress=1.
			finish(0.)
		if settling<SETTLE_SECONDS:
			settling+=dt
			finish(clampf(settling/SETTLE_SECONDS,0.,1.))
			var pulse:=sin(minf(settling/.55,1.)*PI)*.045 if staging==2 else 0.
			model.scale=Vector3.ONE*LAB_DIAMETER*(1.+pulse)
		return
	clock+=dt
	var elapsed:=clampf(total-remaining,0.,total)
	last_progress=elapsed/maxf(.001,total)
	var reveal_time:=minf(REVEAL_SECONDS,total*.32)
	var formation_seconds:=maxf(.1,total-reveal_time)
	var transition:=smoothstep(0.,reveal_time,maxf(0.,reveal_time-remaining))
	phase="materializing" if transition>0. else "assembling"
	model.visible=transition>0.
	mesh.visible_instance_count=surface_count+flux_count
	bead_material.set_shader_parameter("clock",clock)
	bead_material.set_shader_parameter("elapsed",elapsed)
	bead_material.set_shader_parameter("formation_seconds",formation_seconds)
	bead_material.set_shader_parameter("materialization",transition)
	if transition>0.:
		finish(0.)
		set_reveal(transition)
