extends SubViewportContainer
## Isolated reconstruction so the original position and scale are untouched.
var view:=SubViewport.new()
var camera:=Camera3D.new()
var yaw:=0.35
var pitch:=0.22
var distance:=1.75

func build(rocks:Node3D,kind:int):
	stretch=true
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(view)
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.add_child(camera)
	camera.fov=38.
	camera.near=.025
	camera.current=true
	var environment:=Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("050910")
	camera.environment=environment
	var model:Node3D
	if kind in [14,16,17]:
		model=volumetric(kind)
	else:
		model=rocks.create_model(kind,false,true)
	view.add_child(model)
	aim()

func aim():
	camera.position=Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*distance
	camera.look_at(Vector3.ZERO)

func orbit(delta:Vector2):
	yaw-=delta.x*.006
	pitch=clampf(pitch+delta.y*.006,-1.55,1.55)
	aim()

func zoom(factor:float):
	distance=clampf(distance/factor,.78,5.)
	aim()

func volumetric(kind:int)->Node3D:
	var root:=Node3D.new()
	var cloud:=MultiMeshInstance3D.new()
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_colors=true
	var point:=SphereMesh.new()
	point.radius=1.
	point.height=2.
	point.radial_segments=6
	point.rings=3
	var material:=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo=true
	point.material=material
	mesh.mesh=point
	mesh.instance_count=14000 if kind==17 else 9500
	var random:=RandomNumberGenerator.new()
	random.seed=1640+kind
	for i in mesh.instance_count:
		var position:Vector3
		var color:=Color("c4d9ff")
		var radius:=sqrt(random.randf())*.48
		var angle:=random.randf_range(0.,TAU)
		if kind==14:
			# Expanding, irregular shell around the central remnant.
			var shell:=random.randf_range(.27,.48)
			var latitude:=random.randf_range(-1.,1.)
			position=Vector3(cos(angle)*sqrt(1.-latitude*latitude),latitude,sin(angle)*sqrt(1.-latitude*latitude))*shell
			color=Color("82c9e6").lerp(Color("f4a086"),random.randf())
		else:
			var group:=i%7 if kind==17 else 0
			var arm:=i%3
			angle=arm*TAU/3.+radius*14.+random.randfn(0.,.28)
			position=Vector3(cos(angle)*radius,random.randfn(0.,.027+(.07*(1.-radius/.48))),sin(angle)*radius)
			color=Color("f7c88c").lerp(Color("8eaeed"),clampf(radius*2.+random.randf()*.27,0.,1.))
			if kind==17:
				position=position*.28+Vector3(cos(group*TAU/7.),sin(group*2.35)*.28,sin(group*TAU/7.))*.31
		var size:=random.randf_range(.0007,.0025)
		mesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),position))
		mesh.set_instance_color(i,color)
	cloud.multimesh=mesh
	root.add_child(cloud)
	return root
