extends Node3D
# Each bead has a spring target sampled from the requested model's actual surface.
# MultiMesh batches the small 3D spheres into one draw call.
const COUNT := 1450
const LAB_DIAMETER := .76
var renderer := MultiMeshInstance3D.new()
var mesh := MultiMesh.new()
var rng := RandomNumberGenerator.new()
var model:Node3D
var kind := -1
var targets := PackedVector3Array()
var positions := PackedVector3Array()
var velocities := PackedVector3Array()
var phases := PackedFloat32Array()
var stiffness := PackedFloat32Array()
var clock := 0.
var last_progress := 0.
var phase := "idle"

func _ready():
	var bead := SphereMesh.new()
	bead.radius=1.
	bead.height=2.
	bead.radial_segments=8
	bead.rings=4
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.29
	mat.metallic=.28
	bead.material=mat
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_colors=true
	mesh.mesh=bead
	mesh.instance_count=COUNT
	mesh.visible_instance_count=0
	renderer.multimesh=mesh
	renderer.custom_aabb=AABB(Vector3(-1,-1,-1),Vector3(2,2,2))
	add_child(renderer)
	targets.resize(COUNT)
	positions.resize(COUNT)
	velocities.resize(COUNT)
	phases.resize(COUNT)
	stiffness.resize(COUNT)

func clear():
	if is_instance_valid(model):
		remove_child(model)
		model.queue_free()
	model=null
	kind=-1
	phase="idle"
	mesh.visible_instance_count=0

func begin(id:int,new_model:Node3D,geometry):
	clear()
	kind=id
	model=new_model
	add_child(model)
	model.scale=Vector3.ONE*LAB_DIAMETER
	model.hide()
	rng.seed=73921+id*173
	clock=0.
	last_progress=0.
	phase="assembling"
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
			var weight:=((b-a).cross(c-a)).length()
			if weight<.000000001: continue
			area+=weight
			cumulative.append(area)
			triangles.append([a,b,c])
	for i in COUNT:
		var p := Vector3.ZERO
		if id in [16,17]:
			# A galactic disc uses spiral-arm samples instead of the corners of its photograph.
			var radius:=sqrt(rng.randf())*.48
			var a:=TAU*rng.randf()+radius*9.
			var arm:=TAU*(i%3)/3.
			a=arm+radius*8.+rng.randfn()*(.30+radius*.4)
			p=Vector3(cos(a)*radius,sin(a)*radius,rng.randfn()*.038)
			if id==17:
				p=p*.47+Vector3(cos(i%5*TAU/5.),sin(i%5*TAU/5.),0.)*.28
		elif id==14:
			var a:=rng.randf()*TAU
			var radius:=rng.randf_range(.15,.43)
			p=Vector3(cos(a)*radius,sin(a)*radius,rng.randfn()*.08)
		elif area>0.:
			var j:=clampi(cumulative.bsearch(rng.randf()*area),0,triangles.size()-1)
			var triangle:Array=triangles[j]
			var a:=sqrt(rng.randf())
			var b:=rng.randf()
			p=triangle[0]*(1.-a)+triangle[1]*a*(1.-b)+triangle[2]*a*b
		targets[i]=p*LAB_DIAMETER
		phases[i]=rng.randf()*TAU
		stiffness[i]=rng.randf_range(24.,49.)
		positions[i]=Vector3(cos(phases[i]),rng.randf_range(-.43,.43),sin(phases[i]))*.65
		velocities[i]=Vector3.ZERO
		var shade:=rng.randf()
		mesh.set_instance_color(i,Color("#88abb4").lerp(Color("#e1f4f4"),shade))
	model.scale=Vector3.ONE*LAB_DIAMETER

func step(dt:float,remaining:float,total:float):
	if kind<0: return
	var complete:=remaining<=0.
	if complete:
		phase="ready"
		model.show()
		model.scale=Vector3.ONE*LAB_DIAMETER
		mesh.visible_instance_count=0
		last_progress=1.
		return
	clock+=dt
	var progress:=clampf(1.-remaining/maxf(.001,total),0.,1.)
	last_progress=progress
	# All beads arrive before the final material transition.
	var formation:=clampf((total-remaining)/maxf(.1,total-1.4),0.,1.)
	var count:=mini(COUNT,maxi(75,ceili(formation*COUNT)))
	mesh.visible_instance_count=count
	var transition:=1.-smoothstep(0.,.85,remaining)
	phase="materializing" if transition>0. else "assembling"
	model.visible=transition>0.
	model.scale=Vector3.ONE*LAB_DIAMETER*lerpf(.88,1.,transition)
	var h:=minf(dt,.04)
	for i in count:
		var activation:=clampf((formation-float(i)/COUNT)*13.+.2,0.,1.)
		var t:=clock*(.75+float(i%7)*.07)+phases[i]
		var swirl:=Vector3(cos(t)*.59,sin(t*.72+phases[i])*.43,sin(t)*.59)
		var destination:=swirl.lerp(targets[i],smoothstep(0.,1.,activation))
		if formation>=.99: destination=targets[i]
		var velocity:Vector3=(velocities[i]+(destination-positions[i])*stiffness[i]*h)*exp(-h*7.)
		velocities[i]=velocity
		positions[i]+=velocity*h
		var pulse:=.9+.12*sin(clock*4.2+phases[i])
		var radius:=.012*pulse*(1.-transition)
		mesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*maxf(radius,.0001)),positions[i]))
