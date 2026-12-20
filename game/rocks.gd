extends Node3D
# A shared set of relief meshes and a seamless fine-grain material.
const Astro = preload("astronomy.gd")
const Launcher = preload("launcher.gd")
const Stellar=preload("stellar.gd")
const C=preload("campaign.gd")
const FLIGHT_END := 2.45
const MUZZLE := Launcher.MUZZLE
const FIRE_TIME := Launcher.FIRE_TIME
var trail_material := ShaderMaterial.new()
var objects := []
var launch_counts := {}
var meshes := {}
var rng := RandomNumberGenerator.new()
var texture := NoiseTexture2D.new()

func _ready():
	sky_random.seed=482069
	var grain:=SphereMesh.new()
	grain.radius=1.
	grain.height=2.
	grain.radial_segments=6
	grain.rings=3
	var material:=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo=true
	grain.material=material
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.use_colors=true
	multi.mesh=grain
	faint_points.multimesh=multi
	faint_points.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(faint_points)
	rng.seed = 31211
	trail_material.shader=preload("launch_trail.gdshader")
	var noise := FastNoiseLite.new()
	noise.frequency = 0.041
	noise.fractal_octaves = 6
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	texture.width = 512
	texture.height = 512
	texture.noise = noise
	texture.seamless = true

func shape(key:int, asteroid:bool, detail:=false) -> ArrayMesh:
	var cache_key:=key+1000 if detail else key
	if meshes.has(cache_key): return meshes[cache_key]
	var noise := FastNoiseLite.new()
	noise.seed = 3761+key
	noise.frequency = 2.4
	noise.fractal_octaves = 5
	var crater_rng := RandomNumberGenerator.new()
	crater_rng.seed=3761+key
	var craters := []
	for i in (15 if asteroid else 3):
		var dir := Vector3(crater_rng.randfn(),crater_rng.randfn(),crater_rng.randfn()).normalized()
		craters.append(Vector4(dir.x,dir.y,dir.z,crater_rng.randf_range(.11,.39)))
	var sphere := SphereMesh.new()
	sphere.radius = 1
	sphere.height = 2
	sphere.radial_segments = 288 if detail else (120 if asteroid else 72)
	sphere.rings = 180 if detail else (75 if asteroid else 48)
	var data := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var amount := .16 if asteroid else .31
	for i in verts.size():
		var v := verts[i].normalized()
		var radius := 1+amount*noise.get_noise_3dv(v)+.023*noise.get_noise_3dv(v*6.)
		for c in craters:
			var d:float = v.distance_to(Vector3(c.x,c.y,c.z))/c.w
			if d<1.38:
				radius += c.w*(.115*exp(-pow((d-.93)*6.,2))-.37*(1.-smoothstep(.15,.95,d)))
		if detail: radius+=.009*noise.get_noise_3dv(v*25.)+.003*noise.get_noise_3dv(v*90.)
		verts[i] = v*radius
	data[Mesh.ARRAY_VERTEX] = verts
	var model := ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	meshes[cache_key] = model
	return model

func launch_duration(kind:int) -> float:
	return 5.7 if kind==0 else 8.0+(kind-1)*.35

func create_model(kind:int, laboratory:=false, detail:=false) -> Node3D:
	var item := MeshInstance3D.new()
	if kind<=3:
		item.mesh = shape(kind*5,kind==1 or kind==3,detail)
	else:
		var sphere := SphereMesh.new()
		sphere.radius=1.
		sphere.height=2.
		if detail:
			sphere.radial_segments=256
			sphere.rings=128
		item.mesh=sphere
	var mat := ShaderMaterial.new()
	mat.shader = preload("mineral.gdshader")
	mat.set_shader_parameter("regolith",texture)
	mat.set_shader_parameter("seed_shift",kind*1.83)
	mat.set_shader_parameter("tint",Color("bfb6a8") if kind else Color("939daa"))
	mat.set_shader_parameter("studio",laboratory or detail)
	mat.set_shader_parameter("close_detail",detail)
	if kind<=3:
		if kind==2:
			mat.set_shader_parameter("tint",Color("b1c8cc"))
			item.scale=Vector3(1.,.72,.8)
		if kind==0: item.scale=Vector3(1.0,.62,.78)
		item.material_override = mat
	elif kind in [14,16,17]:
		var quad := QuadMesh.new()
		quad.size=Vector2(2.4,2.4)
		item.mesh=quad
		var m:=ShaderMaterial.new()
		m.shader=preload("galactic.gdshader")
		m.set_shader_parameter("image",preload("res://ngc1232.jpg"))
		m.set_shader_parameter("noise_map",texture)
		m.set_shader_parameter("kind",kind)
		item.material_override=m
		if kind==17:
			for j in 4:
				var galaxy := MeshInstance3D.new()
				galaxy.mesh=quad
				galaxy.material_override=m
				galaxy.position=Vector3(cos(j*TAU/4.),sin(j*TAU/4.),0.)*1.1
				galaxy.scale=Vector3.ONE*.44
				galaxy.rotate_z(j*.7)
				item.add_child(galaxy)
	elif kind==15:
		var sun:=StandardMaterial3D.new()
		sun.albedo_color=Color("fff3d4")
		sun.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		item.material_override=sun
		var central:=SphereMesh.new()
		central.radius=.23
		central.height=.46
		item.mesh=central
		for j in 3:
			var planet:=MeshInstance3D.new()
			var globe:=SphereMesh.new()
			globe.radius=.11+j*.035
			globe.height=globe.radius*2.
			planet.mesh=globe
			var planet_mat:=ShaderMaterial.new()
			planet_mat.shader=preload("celestial.gdshader")
			planet_mat.set_shader_parameter("regolith",texture)
			planet_mat.set_shader_parameter("kind",4+j)
			planet_mat.set_shader_parameter("tint",Color("668ab4") if j==1 else Color("afa08a"))
			planet.material_override=planet_mat
			planet.position=Vector3(cos(j*2.39),sin(j*.8)*.21,sin(j*2.39))*(.53+j*.27)
			item.add_child(planet)
	elif kind>=7 and kind<=12:
		var stellar_material:=ShaderMaterial.new()
		stellar_material.shader=preload("star_surface.gdshader")
		stellar_material.set_shader_parameter("regolith",texture)
		stellar_material.set_shader_parameter("tint",Stellar.COLORS[kind-7])
		stellar_material.set_shader_parameter("detail",1. if detail else 0.)
		item.material_override=stellar_material
	elif kind==13 and not laboratory and not detail:
		var plane:=QuadMesh.new()
		plane.size=Vector2.ONE*22.
		item.mesh=plane
		var shader:=ShaderMaterial.new()
		shader.shader=preload("black_hole_sky.gdshader")
		item.material_override=shader
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif kind==13:
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color.BLACK
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		item.material_override=m
		var disk:=MeshInstance3D.new()
		disk.mesh=accretion_mesh()
		var glow:=ShaderMaterial.new()
		glow.shader=preload("accretion_disk.gdshader")
		glow.set_shader_parameter("regolith",texture)
		disk.material_override=glow
		item.add_child(disk)
		var halo:=MeshInstance3D.new()
		var shell:=SphereMesh.new()
		shell.radius=1.06
		shell.height=2.12
		shell.radial_segments=128
		shell.rings=64
		halo.mesh=shell
		var photon:=ShaderMaterial.new()
		photon.shader=preload("photon_ring.gdshader")
		halo.material_override=photon
		item.add_child(halo)
	else:
		var m := ShaderMaterial.new()
		m.shader=preload("celestial.gdshader")
		m.set_shader_parameter("regolith",texture)
		m.set_shader_parameter("kind",kind)
		m.set_shader_parameter("close_detail",detail)
		var colors := ["828b91","5d9bb8","d0b18a","e68161","e7ad6c","fff1cd","acd6ff","effaff","b9d9ff"]
		m.set_shader_parameter("tint",Color(colors[kind-4]))
		item.material_override=m
	var model := Node3D.new()
	model.add_child(item)
	var bounds := mesh_bounds(model)
	var extent := maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
	var factor := 1./maxf(extent,.001)
	item.scale *= factor
	item.position = (item.position-bounds.get_center())*factor
	return model

func accretion_mesh()->ArrayMesh:
	if meshes.has(1300): return meshes[1300]
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 128:
		var first:=float(i)*TAU/128.
		var second:=float(i+1)*TAU/128.
		var a:=Vector3(cos(first)*3.,0.,sin(first)*3.)
		var b:=Vector3(cos(first)*11.,0.,sin(first)*11.)
		var c:=Vector3(cos(second)*11.,0.,sin(second)*11.)
		var d:=Vector3(cos(second)*3.,0.,sin(second)*3.)
		for point in [a,b,c,a,c,d]:
			surface.set_uv(Vector2(point.x,point.z)/22.+Vector2.ONE*.5)
			surface.add_vertex(point)
	surface.generate_normals()
	var mesh:=surface.commit()
	meshes[1300]=mesh
	return mesh

func mesh_bounds(root:Node3D) -> AABB:
	var meshes_in_model := []
	collect_meshes(root,Transform3D.IDENTITY,meshes_in_model)
	var bounds := AABB()
	var first := true
	for entry in meshes_in_model:
		var transformed: AABB = entry.transform*entry.mesh.get_aabb()
		bounds = transformed if first else bounds.merge(transformed)
		first=false
	return bounds

func collect_meshes(node:Node3D,parent_transform:Transform3D,result:Array):
	var local := parent_transform*node.transform
	if node is MeshInstance3D and node.mesh:
		result.append({"mesh":node.mesh,"transform":local})
	for child in node.get_children():
		if child is Node3D: collect_meshes(child,local,result)

func launch(kind:int, animate:=true, quantity:String="1", delay:=0., saved:Dictionary={}) -> Dictionary:
	var slot:int = saved.get("slot",launch_counts.get(kind,0))
	launch_counts[kind]=maxi(slot+1,launch_counts.get(kind,0))
	var visual_factor:=11. if kind==13 else 1.
	var placement:Dictionary
	if not saved.get("sky",false):
		placement=reserve_position(kind,slot,visual_factor,float(saved.get("distance",0.)))
	else:
		var vector:Array=saved.direction
		var old_factor:float=saved.get("visual_factor",2.35 if kind==13 else 1.)
		placement={"direction":Vector3(vector[0],vector[1],vector[2]).normalized(),"distance":float(saved.distance)*visual_factor/old_factor}
	var distance_m:float=placement.distance
	var direction:Vector3=placement.direction
	var render_depth := Astro.render_distance(distance_m)
	var apparent_size := Astro.projected_diameter(kind,distance_m)
	var faint:=apparent_size*visual_factor/render_depth<.012 and not animate
	var item:=Node3D.new() if faint else create_model(kind)
	add_child(item)
	# The distance remapping only changes the depth used by the renderer.
	item.scale = Vector3.ONE*apparent_size*visual_factor
	item.rotation = Vector3(.20,.39,.11)
	item.position = direction*render_depth
	if kind in [14,16,17]:
		item.look_at_from_position(item.position,Vector3.ZERO)
		item.rotate_object_local(Vector3.RIGHT,sin(slot*1.72+kind)*.85)
		item.rotate_object_local(Vector3.FORWARD,slot*2.39+kind*.3)
	var entry:Dictionary={"body":item,"kind":kind,"quantity":quantity,"slot":slot,"age":-delay if animate else launch_duration(kind)+1.,
		"duration":launch_duration(kind),"distance_m":distance_m,"diameter_m":Astro.diameter(kind),
		"render_depth":render_depth,"scale":apparent_size,"size_factor":visual_factor,"direction":direction,
		"angular_radius":angular_radius(Astro.diameter(kind),distance_m,visual_factor),
		"direct":kind==0 and direction.z<-.6 and absf(direction.y)<.5,
		"payload":null,"trail":null,"portal":null}
	entry.population_sample=saved.get("population_sample",false)
	entry.expanded=saved.get("expanded",false)
	objects.append(entry)
	if Stellar.is_star(kind):
		entry.stellar_age=float(saved.get("stellar_age",0.))
		entry.phase=Stellar.stage(kind,entry.stellar_age)
		stellar_entries.append(entry)
		apply_stellar_phase(entry)
	if saved.get("factory",false):
		entry.factory=true
		factory_regions[kind]=entry
	index_entry(entry)
	if faint: add_faint(entry)
	if animate:
		flights.append(entry)
		item.hide()
		build_launch_effects(entry)
	elif not entry.population_sample and not entry.expanded: queue_population(entry)
	return entry

# Reserve disjoint angular silhouettes from the observation point. The radius
# includes the full rotating model's bounding sphere and a clear visual margin.
func angular_radius(diameter:float,distance:float,factor:float)->float:
	return asin(clampf(diameter*factor*.87/distance,0.,.99))

# Index angular silhouettes by the Cartesian cells intersecting their bounding boxes.
# A candidate only needs to test objects in nearby cells, even on a crowded sky.
const CELL_SIZE:=.10
var sky_cells:Dictionary={}
var sky_cursor:=0
var sky_random:=RandomNumberGenerator.new()
var faint_points:=MultiMeshInstance3D.new()
var faint_entries:Array=[]
var faint_dirty:=false
var factory_regions:Dictionary={}
var stellar_entries:Array=[]
var stellar_events:Array=[]
var stellar_tick:=0.
var stellar_revision:=0
var flights:Array=[]
const SAMPLE_LIMIT:=24000
var population_queue:Array=[]
var population_reserved:=0
var factory_times:Dictionary={}

func cells_for(direction:Vector3,radius:float)->Array:
	var low:=((direction-Vector3.ONE*radius)/CELL_SIZE).floor()
	var high:=((direction+Vector3.ONE*radius)/CELL_SIZE).floor()
	var cells:Array=[]
	for x in range(int(low.x),int(high.x)+1):
		for y in range(int(low.y),int(high.y)+1):
			for z in range(int(low.z),int(high.z)+1): cells.append(Vector3i(x,y,z))
	return cells

func index_entry(entry:Dictionary):
	for cell in cells_for(entry.direction,entry.angular_radius+.006):
		if not sky_cells.has(cell): sky_cells[cell]=[]
		sky_cells[cell].append(entry)

func free_direction(direction:Vector3,radius:float,margin:float)->bool:
	for cell in cells_for(direction,radius+margin):
		for obj in sky_cells.get(cell,[]):
			if direction.dot(obj.direction)>cos(radius+float(obj.angular_radius)+margin):
				return false
	return true

func reserve_position(kind:int,slot:int,factor:float,minimum_distance:=0.)->Dictionary:
	var distance:=maxf(minimum_distance,Astro.distance(kind)*sqrt(1.+.09*slot)*pow(10.,sky_random.randf_range(0.,.65) if slot>0 else 0.))
	var margin:=.008 if objects.size()<2500 else .002
	var preferred:=Vector3.ZERO
	if slot==0 and kind==0: preferred=Vector3(-.25,.04,-1.).normalized()
	elif slot==0 and kind==1: preferred=Vector3(.29,.08,-1.).normalized()
	if preferred!=Vector3.ZERO and free_direction(preferred,angular_radius(Astro.diameter(kind),distance,factor),margin):
		return {"direction":preferred,"distance":distance}
	while true:
		var radius:=angular_radius(Astro.diameter(kind),distance,factor)
		for trial in 72:
			sky_cursor+=1
			var longitude:=sky_random.randf_range(0.,TAU)
			var height:=sky_random.randf_range(-1.,1.)
			var ring:=sqrt(1.-height*height)
			var direction:=Vector3(cos(longitude)*ring,height,sin(longitude)*ring)
			if free_direction(direction,radius,margin):
				return {"direction":direction,"distance":distance}
		distance*=1.32
		margin*=.95
	return {}

func point_color(kind:int)->Color:
	if kind<=3: return Color("c2d0d5")
	if kind<=6: return Color("9bb9d2")
	if kind<=10: return Color("ffe6aa").lerp(Color("aec9ff"),float(kind-7)/3.)
	if kind<=13: return Color("d2c7ee")
	return Color("91d8db")

func add_faint(entry:Dictionary):
	if entry.get("faint",false): return
	entry.faint=true
	for child in entry.body.get_children(): child.queue_free()
	faint_entries.append(entry)
	faint_dirty=true

func update_faint():
	if not faint_dirty: return
	faint_dirty=false
	var multi:=faint_points.multimesh
	multi.instance_count=faint_entries.size()
	for i in faint_entries.size():
		var entry:Dictionary=faint_entries[i]
		var depth:float=entry.render_depth
		# A sub-pixel light sample keeps distant unresolved bodies locatable.
		var size:=maxf(entry.scale*entry.size_factor*.45,depth*.00075)
		if Stellar.is_star(entry.kind) and entry.phase==3: size=depth*.00075
		multi.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),entry.direction*depth))
		multi.set_instance_color(i,Stellar.phase_color(entry.kind,entry.phase) if Stellar.is_star(entry.kind) else point_color(entry.kind))

func build_launch_effects(obj:Dictionary):
	if not obj.direct:
		var payload:=create_model(obj.kind,true)
		add_child(payload)
		payload.scale=Vector3.ONE*.52
		payload.position=MUZZLE
		payload.hide()
		obj.payload=payload
	var trail:=MeshInstance3D.new()
	trail.mesh=ImmediateMesh.new()
	trail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.custom_aabb=AABB(Vector3(-20.,-10.,-35.),Vector3(40.,20.,40.))
	add_child(trail)
	trail.hide()
	obj.trail=trail
	if not obj.direct:
		var portal:=MeshInstance3D.new()
		var quad:=QuadMesh.new()
		quad.size=Vector2.ONE*3.15
		portal.mesh=quad
		var material:=ShaderMaterial.new()
		material.shader=preload("launch_glow.gdshader")
		material.set_shader_parameter("transfer",true)
		portal.material_override=material
		portal.position=transfer_position()
		portal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(portal)
		portal.hide()
		obj.portal=portal

func transfer_position()->Vector3:
	return Vector3(0.,.33,-16.)

func trajectory(obj:Dictionary,t:float)->Vector3:
	var x:=clampf((t-FIRE_TIME)/(FLIGHT_END-FIRE_TIME),0.,1.)
	# Strong initial impulse, then a controlled arrival. The first tangent is the barrel axis.
	var u:=1.-pow(1.-x,1.9)
	var start:=MUZZLE
	var end:Vector3=obj.direction*obj.render_depth if obj.direct else transfer_position()
	var a:=start+Launcher.AXIS*2.65
	var b:=end+Vector3(0.,.31,1.8 if obj.direct else 3.1)
	return start.bezier_interpolate(a,b,end,u)

func update_trail(obj:Dictionary,t:float):
	if not is_instance_valid(obj.trail): return
	var line:MeshInstance3D=obj.trail
	var mesh_line:ImmediateMesh=line.mesh
	mesh_line.clear_surfaces()
	if t<=FIRE_TIME+.004 or t>FLIGHT_END+.32:
		line.hide()
		return
	line.show()
	mesh_line.surface_begin(Mesh.PRIMITIVE_TRIANGLES,trail_material)
	for i in 22:
		var h1:=minf(t-float(i)*.020,FLIGHT_END)
		var h2:=minf(t-float(i+1)*.020,FLIGHT_END)
		if h1<=FIRE_TIME: continue
		var p:=trajectory(obj,h1)
		var q:=trajectory(obj,maxf(FIRE_TIME,h2))
		if p.distance_to(q)<.001: continue
		var side:Vector3=(q-p).normalized().cross(-p.normalized()).normalized()
		var radius1:=.102*(1.-float(i)/23.)
		var radius2:=.102*(1.-float(i+1)/23.)
		var fade:=1.-smoothstep(FLIGHT_END,FLIGHT_END+.32,t)
		var c1:=Color(1.,1.,1.,.82*(1.-float(i)/22.)*fade)
		var c2:=Color(1.,1.,1.,.82*(1.-float(i+1)/22.)*fade)
		for point in [[p-side*radius1,Vector2(0,0),c1],[p+side*radius1,Vector2(1,0),c1],[q-side*radius2,Vector2(0,1),c2],[p+side*radius1,Vector2(1,0),c1],[q+side*radius2,Vector2(1,1),c2],[q-side*radius2,Vector2(0,1),c2]]:
			mesh_line.surface_set_color(point[2])
			mesh_line.surface_set_uv(point[1])
			mesh_line.surface_add_vertex(point[0])
	# At the instant of firing the strip has no length yet.
	mesh_line.surface_end()

func free_effects(obj:Dictionary):
	for key in ["payload","trail","portal"]:
		if is_instance_valid(obj.get(key)): obj[key].queue_free()
		obj[key]=null

func free_entry(obj:Dictionary):
	free_effects(obj)
	if is_instance_valid(obj.body): obj.body.queue_free()

# Expand modest populations into individual persistent sky positions. Huge
# astronomical batches use exact decimal groups within a bounded visual budget.
func queue_population(entry:Dictionary):
	if entry.quantity=="1" or entry.get("population_sample",false) or entry.get("expanded",false): return
	var capacity:=SAMPLE_LIMIT-objects.size()-population_reserved
	if capacity<=0: return
	var desired:=int(entry.quantity) if entry.quantity.length()<6 and int(entry.quantity)<=12000 else 256
	var samples:=mini(desired,capacity+1)
	if samples<=1: return
	var split:=C.divide_small(entry.quantity,samples)
	population_queue.append({"entry":entry,"remaining":samples-1,"share":split.quotient,"remainder":split.remainder})
	population_reserved+=samples-1

func expand_populations(budget:int=128):
	while budget>0 and not population_queue.is_empty():
		var expansion:Dictionary=population_queue[0]
		var parent:Dictionary=expansion.entry
		var quantity:String=expansion.share
		if expansion.remainder>0:
			quantity=C.plus(quantity,"1")
			expansion.remainder-=1
		parent.quantity=C.plus(parent.quantity,quantity,-1)
		launch(parent.kind,false,quantity,0.,{"population_sample":true,"stellar_age":parent.get("stellar_age",0.)})
		expansion.remaining-=1
		population_reserved-=1
		budget-=1
		if expansion.remaining<=0:
			parent.expanded=true
			population_queue.pop_front()

func save_layout()->Array:
	var layout:=[]
	for entry in objects:
		layout.append({"kind":entry.kind,"quantity":entry.quantity,"slot":entry.slot,
			"sky":true,"visual_factor":entry.size_factor,"factory":entry.get("factory",false),"population_sample":entry.get("population_sample",false),"expanded":entry.get("expanded",false),"stellar_age":entry.get("stellar_age",0.),"distance":entry.distance_m,"direction":[entry.direction.x,entry.direction.y,entry.direction.z]})
	return layout

func restore_layout(layout:Array):
	for entry in layout:
		var kind:=int(entry.kind)
		if kind>=0 and kind<Astro.DIAMETER.size():
			launch(kind,false,entry.quantity,0.,entry)

func register_factory_batch(kind:int,quantity:String,animate:bool)->Dictionary:
	# Several automatic batches fill the same production region for a short period.
	var now:=Time.get_ticks_msec()
	if factory_regions.has(kind) and now-int(factory_times.get(kind,-30000))<30000:
		var region:Dictionary=factory_regions[kind]
		region.quantity=C.plus(region.quantity,quantity)
		return {}
	var entry:=launch(kind,animate,quantity)
	entry.factory=true
	factory_regions[kind]=entry
	factory_times[kind]=now
	return entry

func clear_all():
	for obj in objects: free_entry(obj)
	objects.clear()
	launch_counts.clear()
	sky_cells.clear()
	sky_cursor=0
	sky_random.seed=482069
	factory_regions.clear()
	factory_times.clear()
	stellar_entries.clear()
	stellar_events.clear()
	flights.clear()
	population_queue.clear()
	population_reserved=0
	faint_entries.clear()
	faint_dirty=true
	update_faint()

func apply_stellar_phase(entry:Dictionary,animate:=false):
	if entry.phase==3:
		if not entry.get("faint",false): add_faint(entry)
		faint_dirty=true
		return
	if entry.body.get_child_count()>0:
		var surface=entry.body.get_child(0).material_override
		if surface is ShaderMaterial:
			if animate:
				var start:float=surface.get_shader_parameter("phase")
				create_tween().tween_method(func(value:float): surface.set_shader_parameter("phase",value),start,float(entry.phase),4.)
			else: surface.set_shader_parameter("phase",float(entry.phase))
	if entry.get("faint",false): faint_dirty=true

func update_stars(dt:float):
	stellar_tick+=dt
	if stellar_tick<1.: return
	var step:=stellar_tick
	stellar_tick=0.
	for entry in stellar_entries:
		if not entry.body.visible or entry.phase>=3: continue
		var previous:int=entry.phase
		entry.stellar_age+=step
		entry.phase=Stellar.stage(entry.kind,entry.stellar_age)
		if previous!=entry.phase:
			stellar_revision+=1
			apply_stellar_phase(entry,true)
			for phase in range(previous+1,entry.phase+1):
				stellar_events.append({"kind":entry.kind,"phase":phase})

func _process(dt):
	update_stars(dt)
	var settled:Array=[]
	for obj in flights:
		obj.age += dt
		var t:float=obj.age
		if t>obj.duration and obj.body.visible and not is_instance_valid(obj.trail) and not is_instance_valid(obj.payload) and not is_instance_valid(obj.portal):
			# Settled bodies are permanent, and require no trajectory updates.
			if not obj.body.position.is_equal_approx(obj.direction*obj.render_depth):
				obj.body.position=obj.direction*obj.render_depth
			if obj.scale*obj.size_factor/obj.render_depth<.012 and not obj.get("faint",false): add_faint(obj)
			settled.append(obj)
			if not obj.population_sample and not obj.expanded: queue_population(obj)
			continue
		if t<FIRE_TIME: continue
		if obj.direct:
			obj.body.show()
			obj.body.position=trajectory(obj,t)
			obj.body.rotate_x(dt*(2.5 if t<FLIGHT_END else .08))
		elif t<FLIGHT_END:
			if is_instance_valid(obj.payload):
				obj.payload.show()
				obj.payload.position=trajectory(obj,t)
				obj.payload.rotate_x(dt*2.8)
		else:
			if is_instance_valid(obj.payload): obj.payload.hide()
			# Physical scale is applied at astronomical distance, never to the compact payload.
			obj.body.position=obj.direction*obj.render_depth
			obj.body.visible=t>=FLIGHT_END+.10
			obj.body.rotate_y(dt*(.08 if obj.kind<4 else .012))
		update_trail(obj,t)
		if is_instance_valid(obj.portal):
			obj.portal.visible=t>=FLIGHT_END-.12 and t<FLIGHT_END+.62
			if obj.portal.visible:
				var p:=clampf((t-FLIGHT_END+.12)/.74,0.,1.)
				obj.portal.scale=Vector3.ONE*(.45+p*1.6)
				obj.portal.material_override.set_shader_parameter("time_ratio",p)
				obj.portal.material_override.set_shader_parameter("power",1.25*(1.-p))
		if t>=FLIGHT_END+.75 and (is_instance_valid(obj.payload) or is_instance_valid(obj.trail) or is_instance_valid(obj.portal)):
			free_effects(obj)
	for obj in settled: flights.erase(obj)
	expand_populations()
	update_faint()

func inspect_at(point:Vector2,camera:Camera3D) -> Dictionary:
	var selected := {}
	var best := INF
	var focal := 440./tan(deg_to_rad(camera.fov*.5))
	for obj in objects:
		if not obj.body.visible: continue
		var relative:Vector3 = camera.global_basis.inverse()*(obj.body.global_position-camera.global_position)
		if relative.z>=-.05: continue
		var center := Vector2(720.+relative.x*focal/-relative.z,440.-relative.y*focal/-relative.z)
		var radius:float = obj.scale*obj.size_factor*.5*focal/-relative.z
		var separation:=point.distance_to(center)
		if separation<=maxf(6.,radius) and separation<best:
			selected=obj
			best=separation
	return selected
