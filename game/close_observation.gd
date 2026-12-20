extends SubViewportContainer
## Isolated reconstruction so the original position and scale are untouched.
var view:=SubViewport.new()
var camera:=Camera3D.new()
var yaw:=0.35
var pitch:=0.22
var distance:=1.75
var rotating_cloud:Node3D
var expansion:=false
var elapsed:=0.
var black_hole_material:ShaderMaterial
var galaxy_preview:Node3D

func build(rocks:Node3D,kind:int,phase:int=0,slot:int=0):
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
	var stellar=preload("stellar.gd")
	var visual_kind:int=stellar.remnant_kind(kind,slot) if stellar.is_star(kind) and phase==3 else kind
	if visual_kind==13:
		build_black_hole()
		aim()
		return
	if stellar.is_star(kind) and phase==3:
		model=rocks.create_model(visual_kind,false,true)
	elif stellar.is_star(kind) and phase==2:
		model=volumetric(14)
		rotating_cloud=model
		expansion=true
		var core:Node3D=rocks.create_model(kind,false,true)
		core.scale=Vector3.ONE*.15
		model.add_child(core)
	elif kind in [16,17]:
		galaxy_preview=preload("galaxy_view.gd").new()
		view.add_child(galaxy_preview)
		galaxy_preview.build(kind,slot)
		# Begin above the disk to reveal the spiral arms.
		pitch=.85
		distance=1.48
		aim()
		return
	elif kind==14:
		model=volumetric(kind)
		rotating_cloud=model
	else:
		model=rocks.create_model(kind,false,true)
	view.add_child(model)
	if kind>=7 and kind<=10 and phase<2 and model.get_child_count()>0:
		var surface=model.get_child(0).material_override
		if surface is ShaderMaterial: surface.set_shader_parameter("phase",float(phase))
	aim()

func build_black_hole():
	# The ray-traced preview runs at a smaller render target for responsive orbiting.
	stretch_shrink=2
	var image:=ColorRect.new()
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	black_hole_material=ShaderMaterial.new()
	black_hole_material.shader=preload("black_hole_view.gdshader")
	image.material=black_hole_material
	view.add_child(image)

func _process(dt):
	if is_instance_valid(rotating_cloud):
		elapsed+=dt
		rotating_cloud.rotate_y(dt*.13)
		if expansion:
			rotating_cloud.scale=Vector3.ONE*lerpf(.72,1.05,smoothstep(0.,6.,elapsed))

func aim():
	camera.position=Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*distance
	camera.look_at(Vector3.ZERO)
	if is_instance_valid(black_hole_material):
		black_hole_material.set_shader_parameter("camera_pos",camera.position*18.)
		black_hole_material.set_shader_parameter("camera_right",camera.global_basis.x)
		black_hole_material.set_shader_parameter("camera_up",camera.global_basis.y)
		black_hole_material.set_shader_parameter("aspect",size.x/maxf(1.,size.y))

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
