extends SubViewportContainer
## Isolated reconstruction so the original position and scale are untouched.
var view:=SubViewport.new()
var camera:=Camera3D.new()
var yaw:=0.35
var pitch:=0.22
var distance:=1.75
var rotating_cloud:Node3D
var expansion:=false
var blast:MeshInstance3D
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
		model=rocks.create_model(visual_kind,false,true,slot)
	elif kind==10 and phase==2:
		model=rocks.create_model(visual_kind_after(stellar,slot),false,true,slot)
		model.scale=Vector3.ONE*.10
		blast=MeshInstance3D.new()
		blast.mesh=QuadMesh.new()
		blast.custom_aabb=AABB(-Vector3.ONE,Vector3.ONE*2.)
		blast.material_override=rocks.shaded(preload("stellar_shell.gdshader"),{"style":1,"seed":fmod(slot*1.618,6.2)})
		view.add_child(blast)
	elif stellar.is_star(kind) and phase==2 and kind!=7: # Une naine rouge s'éteint sans nébuleuse.
		model=rocks.create_model(14,false,true,slot)
		rotating_cloud=model
		expansion=true
		var core:Node3D=rocks.create_model(kind,false,true,slot)
		core.scale=Vector3.ONE*.09
		model.add_child(core)
	elif kind in [16,17]:
		galaxy_preview=preload("galaxy_view.gd").new()
		view.add_child(galaxy_preview)
		galaxy_preview.build(kind,slot,rocks)
		# Begin above the disk to reveal the spiral arms.
		pitch=.85
		distance=1.48
		aim()
		return
	elif kind==14:
		model=rocks.create_model(kind,false,true,slot)
		rotating_cloud=model
	else:
		model=rocks.create_model(kind,false,true,slot)
	view.add_child(model)
	if kind==15:
		pitch=.52
		distance=1.32
	if kind>=7 and kind<=10 and phase<3 and model.get_child_count()>0 and not expansion and blast==null:
		rocks.set_stellar_parameter(model,"phase",float(phase))
	aim()

func visual_kind_after(stellar,slot:int)->int:
	return stellar.remnant_kind(10,slot)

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
	if is_instance_valid(blast):
		elapsed+=dt
		var growth:=1.-exp(-elapsed/3.5)
		blast.scale=Vector3.ONE*lerpf(.12,1.5,growth)
		blast.material_override.set_shader_parameter("progress",growth*.8)
		blast.material_override.set_shader_parameter("opacity",.8+exp(-elapsed/2.))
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
