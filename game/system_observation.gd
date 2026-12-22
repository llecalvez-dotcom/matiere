extends SubViewportContainer

const Astro=preload("astronomy.gd")
const Physics=preload("orbital_dynamics.gd")
const C=preload("campaign.gd")
const Stellar=preload("stellar.gd")
var view:=SubViewport.new()
var camera:=Camera3D.new()
var rocks:Node3D
var parent_body:Dictionary={}
var bodies:Array=[]
var model_entries:Array=[]
var center_model:Node3D
var yaw:=.35
var pitch:=.64
var distance:=6.6
const INITIAL_DISTANCE=6.6
var clock_scale:=1.
var min_radius:=1.
var max_radius:=1.

func build(source:Node3D,selected:Dictionary,children:Array):
	rocks=source
	parent_body=selected
	bodies=children.duplicate()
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
	environment.background_color=Color("03080d")
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("c3d6e5")
	environment.ambient_light_energy=.42
	camera.environment=environment
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-36,-42,0)
	light.light_energy=1.15
	view.add_child(light)
	var kind:int=selected.kind
	var visual_kind:int=Stellar.remnant_kind(kind,selected.slot) if Stellar.is_star(kind) and selected.get("phase",0)==3 else kind
	center_model=rocks.create_model(visual_kind,false,true,selected.slot)
	view.add_child(center_model)
	center_model.scale=Vector3.ONE*.54
	if not bodies.is_empty():
		min_radius=semi_major(bodies[0])
		max_radius=semi_major(bodies[-1])
		clock_scale=rocks.orbit_clock(bodies[0])
	for child in bodies:
		var radius:=diagram_radius(semi_major(child))
		var factor:=radius/semi_major(child)
		add_track(child,factor)
		var model:Node3D=rocks.create_model(child.kind,false,false,child.slot)
		view.add_child(model)
		var ratio:float=child.diameter_m/maxf(1.,selected.diameter_m)
		var size:=clampf(.13+sqrt(ratio)*.40,.13,.32)
		model.scale=Vector3.ONE*size
		add_caption(model,body_name(child),.28/size,Color("b8dfe3"))
		model_entries.append({"entry":child,"node":model,"factor":factor,"semi_major":semi_major(child)})
	update_positions()
	aim()

func body_name(entry:Dictionary)->String:
	return entry.landmark if entry.get("landmark","")!="" else C.NAMES[entry.kind]+" "+str(int(entry.slot)+1)

func semi_major(entry:Dictionary)->float:
	return entry.orbit_initial.length()/(1.-float(entry.orbit_eccentricity))

func diagram_radius(radius:float)->float:
	if max_radius<=min_radius*1.001: return 1.55
	return lerpf(.78,2.25,clampf(log(radius/min_radius)/log(max_radius/min_radius),0.,1.))

func add_caption(parent:Node3D,text:String,height:float,color:Color):
	var label:=Label3D.new()
	label.text=text
	label.font_size=38
	label.pixel_size=.0045/maxf(.05,parent.scale.x)
	label.modulate=color
	label.outline_size=3
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test=true
	parent.add_child(label)
	label.position.y=height

func add_track(entry:Dictionary,factor:float):
	var path:=ImmediateMesh.new()
	var material:=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color=Color("7bb8c6")
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color.a=.92
	var radial:Vector3=entry.orbit_initial.normalized()
	var tangent:Vector3=entry.orbit_axis.cross(radial).normalized()
	var a:=semi_major(entry)*factor
	var e:float=entry.orbit_eccentricity
	path.surface_begin(Mesh.PRIMITIVE_LINE_STRIP,material)
	for i in 145:
		var anomaly:=TAU*float(i)/144.
		path.surface_add_vertex(radial*a*(cos(anomaly)-e)+tangent*a*sqrt(1.-e*e)*sin(anomaly))
	path.surface_end()
	var instance:=MeshInstance3D.new()
	instance.mesh=path
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.add_child(instance)

func illuminate(model:Node3D,direction:Vector3):
	if model.get_child_count()==0: return
	var body:=model.get_child(0)
	for node in [body]+body.get_children():
		if node is MeshInstance3D and node.material_override is ShaderMaterial:
			node.material_override.set_shader_parameter("orbital_lighting",true)
			node.material_override.set_shader_parameter("orbital_light",direction)

func update_positions():
	var sunlight:=Vector3(-.7,.3,.5)
	if parent_body.get("system_orbit",false) and Stellar.is_star(parent_body.orbit_parent.kind):
		sunlight=(rocks.physical_position(parent_body.orbit_parent)-rocks.physical_position(parent_body)).normalized()
		illuminate(center_model,sunlight)
	for item in model_entries:
		var entry:Dictionary=item.entry
		var elapsed:float=(rocks.navigation.time-entry.orbit_start)*rocks.orbit_clock(entry)
		var relative:=Physics.elliptical_position(Vector3.ZERO,entry.orbit_initial,entry.orbit_axis,entry.orbit_mu,elapsed,entry.orbit_eccentricity)
		item.node.position=relative*item.factor
		illuminate(item.node,-relative.normalized() if Stellar.is_star(parent_body.kind) else sunlight)

func _process(_dt:float):
	if is_instance_valid(rocks): update_positions()

func aim():
	camera.position=Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*distance
	camera.look_at(Vector3.ZERO)

func orbit(delta:Vector2):
	yaw-=delta.x*.006
	pitch=clampf(pitch+delta.y*.006,-1.55,1.55)
	aim()

func zoom(factor:float):
	distance=clampf(distance/factor,1.15,15.)
	aim()

func body_at(point:Vector2)->Dictionary:
	var projected_point:=point*Vector2(view.size)/size
	var best:Dictionary={}
	var threshold:=24.
	for item in model_entries:
		if camera.is_position_behind(item.node.global_position): continue
		var separation:=camera.unproject_position(item.node.global_position).distance_to(projected_point)
		if separation<threshold:
			threshold=separation
			best=item.entry
	return best

func same_children(children:Array)->bool:
	if children.size()!=bodies.size(): return false
	for i in bodies.size():
		if bodies[i].render_id!=children[i].render_id: return false
		if not is_equal_approx(float(model_entries[i].semi_major),semi_major(children[i])): return false
	return true
