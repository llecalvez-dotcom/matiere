extends Node3D
# A shared set of relief meshes and a seamless fine-grain material.
const Landmarks=preload("landmarks.gd")
const Physics=preload("orbital_dynamics.gd")
const Astro = preload("astronomy.gd")
const Launcher = preload("launcher.gd")
const Stellar=preload("stellar.gd")
const C=preload("campaign.gd")
const Variety=preload("variety.gd")
const FLIGHT_END := 2.45
const MUZZLE := Launcher.MUZZLE
const FIRE_TIME := Launcher.FIRE_TIME
var trail_material := ShaderMaterial.new()
var objects := []
var launch_counts := {}
var meshes := {}
var rng := RandomNumberGenerator.new()
var texture := NoiseTexture2D.new()
var volume := NoiseTexture3D.new()

func _ready():
	port_activity.resize(AUTO_PORT_COUNT)
	port_activity.fill(0.)
	packet_model.radius=.17
	packet_model.height=.34
	packet_model.radial_segments=12
	packet_model.rings=6
	sky_random.seed=482069
	point_material.shader=preload("navigating_points.gdshader")
	faint_points.material_override=point_material
	faint_points.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	faint_points.custom_aabb=AABB(Vector3(-150,-150,-150),Vector3(300,300,300))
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
	var gas := FastNoiseLite.new()
	gas.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	gas.frequency=.075
	gas.fractal_octaves=2
	volume.width=64
	volume.height=64
	volume.depth=64
	volume.noise=gas
	volume.seamless=true

# Silhouettes des petits corps. Le relief fin est ajouté par mineral.gdshader.
# level : 0 ciel, 1 laboratoire, 2 exploration rapprochée.
func rock_shape(kind:int,variant:int,level:int)->ArrayMesh:
	var cache_key:=kind*100+variant*10+level
	if meshes.has(cache_key): return meshes[cache_key]
	var rough:=FastNoiseLite.new()
	rough.seed=3761+kind*61+variant*17
	rough.frequency=1.
	rough.fractal_octaves=3
	var random:=RandomNumberGenerator.new()
	random.seed=kind*1301+variant*97+5
	var cuts:Array=[]
	var craters:Array=[]
	for i in (9 if kind==0 else 3 if kind==1 and variant%3==2 else 0):
		var direction:=Vector3(random.randfn(),random.randfn(),random.randfn()).normalized()
		cuts.append([direction,random.randf_range(.60,.86)])
	for i in (0 if kind==0 else 7):
		var direction:=Vector3(random.randfn(),random.randfn(),random.randfn()).normalized()
		craters.append([direction,random.randf_range(.16,.46)])
	# Bennu : toupie. Itokawa et 67P : deux lobes réunis par un col.
	var round_body:=kind==1 and variant==0
	var spinning_top:=kind==1 and variant%3==1
	var lobes:=kind==2 and variant%4!=2 or kind==1 and variant==3
	var neck:=random.randf_range(.38,.54)
	var head:=random.randf_range(.66,.86)
	var sphere:=SphereMesh.new()
	sphere.radius=1.
	sphere.height=2.
	sphere.radial_segments=[44,104,184][level]
	sphere.rings=[24,56,100][level]
	var data:=sphere.get_mesh_arrays()
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	for i in points.size():
		var v:=points[i].normalized()
		var radius:=1.
		if lobes: radius=lerpf(neck,1. if v.x>0. else head,pow(absf(v.x),.85))+.10*absf(v.y)
		if spinning_top: radius=1.-.20*pow(absf(v.y),1.4)+.055*exp(-pow(v.y*5.5,2.))
		var bulk:=.045 if round_body else .11 if spinning_top else .26 if kind==0 else .19
		radius+=bulk*rough.get_noise_3dv(v*1.15)+bulk*.34*rough.get_noise_3dv(v*3.7)
		for cut in cuts:
			var toward:float=v.dot(cut[0])
			if toward>.05: radius=minf(radius,lerpf(radius,cut[1]/toward,.86))
		if not round_body:
			for crater in craters:
				var d:float=v.distance_to(crater[0])/crater[1]
				if d<1.45: radius+=crater[1]*(.075*exp(-pow((d-1.)*5.,2.))-.23*(1.-smoothstep(.25,1.,d)))
		points[i]=v*radius
	data[Mesh.ARRAY_VERTEX]=points
	var surface:=SurfaceTool.new()
	surface.create_from_arrays(data)
	surface.generate_normals()
	var model:=surface.commit()
	meshes[cache_key]=model
	return model

func ring_mesh(inner:float,outer:float)->ArrayMesh:
	var key:=int(outer*1000.)+2000000
	if meshes.has(key): return meshes[key]
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 128:
		var a:=Vector3(cos(i*TAU/128.),0.,sin(i*TAU/128.))
		var b:=Vector3(cos((i+1)*TAU/128.),0.,sin((i+1)*TAU/128.))
		for point in [a*inner,a*outer,b*outer,a*inner,b*outer,b*inner]:
			surface.set_normal(Vector3.UP)
			surface.add_vertex(point)
	var mesh:=surface.commit()
	meshes[key]=mesh
	return mesh

func ball(radius:float,detail:=false)->SphereMesh:
	var sphere:=SphereMesh.new()
	sphere.radius=radius
	sphere.height=radius*2.
	if detail:
		sphere.radial_segments=128
		sphere.rings=64
	return sphere

func shaded(shader:Shader,values:Dictionary)->ShaderMaterial:
	var result:=ShaderMaterial.new()
	result.shader=shader
	for key in values: result.set_shader_parameter(key,values[key])
	return result

# Halo, faisceau : décor lumineux exclu des dimensions et de l'assemblage.
func effect(parent:Node3D,mesh:Mesh,material:ShaderMaterial,extent:float)->MeshInstance3D:
	var item:=MeshInstance3D.new()
	item.mesh=mesh
	item.material_override=material
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.custom_aabb=AABB(-Vector3.ONE*extent,Vector3.ONE*extent*2.)
	item.set_meta("effect",true)
	parent.add_child(item)
	return item

func dress_world(item:MeshInstance3D,kind:int,slot:int,level:int):
	var look:=Variety.world(kind,slot)
	item.material_override=shaded(preload("celestial.gdshader"),{"quality":level,"world_type":look.world,"color_a":look.colors[0],"color_b":look.colors[1],"color_c":look.colors[2],
		"seed":look.seed,"cap":look.cap,"cloud":look.cloud,"heat":look.heat,"spot":look.spot,"tilt":look.tilt})
	if look.ring>0.:
		var rings:=MeshInstance3D.new()
		rings.mesh=ring_mesh(1.25,2.3)
		rings.material_override=shaded(preload("rings.gdshader"),{"quality":level,"ring_color":Color(look.colors[2]).lerp(Color("cbbd9f"),.5),"opacity":look.ring,"seed":look.seed,"inner":1.32,"outer":2.25})
		rings.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rings.set_meta("rings",true)
		rings.rotation.z=look.tilt
		rings.scale=Vector3.ONE*item.mesh.radius
		item.add_child(rings)

func dress_star(item:MeshInstance3D,kind:int,slot:int,level:int):
	var look:=Variety.star(kind,slot)
	var values:={"quality":level,"tint":look.tint,"seed":look.seed,"activity":look.activity,"compact":kind>=11,"phase":0.,"ignition":1.}
	item.material_override=shaded(preload("star_surface.gdshader"),values)
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE*2.
	var corona:=effect(item,quad,shaded(preload("star_corona.gdshader"),values),2.4)
	corona.scale=Vector3.ONE*item.mesh.radius
	if kind==12:
		for side in [-1.,1.]:
			var cone:=CylinderMesh.new()
			cone.height=3.1
			cone.top_radius=.62 if side>0. else .06
			cone.bottom_radius=.06 if side>0. else .62
			cone.radial_segments=40
			cone.cap_top=false
			cone.cap_bottom=false
			var beam:=SurfaceTool.new()
			beam.append_from(cone,0,Transform3D(Basis.IDENTITY,Vector3.UP*side*2.45))
			effect(item,beam.commit(),shaded(preload("pulsar_beam.gdshader"),{"seed":look.seed,"tint":look.tint}),4.2)

# Répercute l'évolution d'une étoile sur sa surface et sa couronne.
func set_stellar_parameter(model:Node3D,key:String,value:float):
	if not is_instance_valid(model) or model.get_child_count()==0: return
	var surface:=model.get_child(0)
	for node in [surface]+surface.get_children():
		if node is MeshInstance3D and node.material_override is ShaderMaterial: node.material_override.set_shader_parameter(key,value)

func launch_duration(kind:int) -> float:
	return 5.7 if kind==0 else 8.0+(kind-1)*.35

func create_model(kind:int, laboratory:=false, detail:=false, slot:=0) -> Node3D:
	var level:=2 if detail else 1 if laboratory else 0
	var item:=MeshInstance3D.new()
	var margin:=1. # Place laissée au halo ou aux anneaux dans une vue cadrée.
	if kind<=2:
		var look:=Variety.rock(kind,slot)
		item.mesh=rock_shape(kind,Variety.rock_shape(slot),level)
		item.scale=look.stretch
		item.material_override=shaded(preload("mineral.gdshader"),{"quality":level,"tint":look.tint,"tint2":look.tint2,"seed":look.seed,"ice":look.ice,"metal":look.metal,"crater_density":look.craters})
	elif kind<=6:
		item.mesh=ball(1.,detail)
		dress_world(item,kind,slot,level)
		if level>0 and item.get_child_count()>0: margin=.58
	elif kind<=12:
		item.mesh=ball(1.,detail)
		dress_star(item,kind,slot,level)
		if level>0: margin=.42 if kind==12 else .70
	elif kind==13 and level==0:
		var plane:=QuadMesh.new()
		plane.size=Vector2.ONE*22.
		item.mesh=plane
		item.material_override=shaded(preload("black_hole_sky.gdshader"),{})
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif kind==13:
		item.mesh=ball(1.,detail)
		var dark:=StandardMaterial3D.new()
		dark.albedo_color=Color.BLACK
		dark.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		item.material_override=dark
		var disk:=MeshInstance3D.new()
		disk.mesh=accretion_mesh()
		disk.material_override=shaded(preload("accretion_disk.gdshader"),{"regolith":texture})
		item.add_child(disk)
		var halo:=MeshInstance3D.new()
		halo.mesh=ball(1.06,true)
		halo.material_override=shaded(preload("photon_ring.gdshader"),{})
		item.add_child(halo)
	elif kind==14:
		var look:=Variety.nebula(slot)
		item.mesh=ball(1.)
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		item.material_override=shaded(preload("nebula.gdshader"),{"quality":level,"volume":volume,"seed":look.seed,"form":look.form,"stretch":look.stretch,"core_color":look.colors[0],"shell_color":look.colors[1],"outer_color":look.colors[2]})
	elif kind==15:
		item.mesh=ball(.23)
		var host:int=[9,8,7,9,10][absi(slot)%5]
		dress_star(item,host,slot,level)
		var random:=Variety.random_for(kind,slot)
		for j in random.randi_range(3,5):
			var pivot:=preload("orrery.gd").new()
			item.add_child(pivot)
			pivot.rotation.y=random.randf()*TAU
			pivot.rate=.34/pow(1.+j*.55,1.5)
			var planet:=MeshInstance3D.new()
			planet.mesh=ball(random.randf_range(.05,.075) if j<2 else random.randf_range(.08,.125))
			planet.set_meta("rings",true)
			pivot.add_child(planet)
			planet.position.x=.46+j*.17
			dress_world(planet,4 if j<2 else 6 if j%2==0 else 5,1+random.randi_range(1,90),level)
			planet.material_override.set_shader_parameter("quality",0 if level==0 else 1)
		# Le plan des orbites fixe aussi les dimensions du modèle.
		var tracks:=MeshInstance3D.new()
		tracks.mesh=ring_mesh(.4,1.3)
		tracks.material_override=shaded(preload("orbit_tracks.gdshader"),{})
		tracks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		item.add_child(tracks)
	else:
		var quad:=QuadMesh.new()
		quad.size=Vector2(2.4,2.4)
		item.mesh=quad
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		item.material_override=galaxy_material(kind,slot,0,level)
		if kind==17:
			var random:=Variety.random_for(17,slot)
			item.scale=Vector3.ONE
			for j in 9:
				var member:=MeshInstance3D.new()
				member.mesh=quad
				member.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				member.material_override=galaxy_material(17,slot,j+1,level)
				item.add_child(member)
				var bearing:=j*2.399963+random.randf()*.7
				var reach:=.55+.95*sqrt((j+.6)/9.)
				member.position=Vector3(cos(bearing)*reach,sin(bearing)*reach,random.randf_range(-.2,.2))
				member.rotation=Vector3(random.randf_range(-1.05,1.05),random.randf_range(-.9,.9),random.randf()*TAU)
				member.scale=Vector3.ONE*random.randf_range(.16,.36)
	var model:=Node3D.new()
	model.add_child(item)
	var bounds:=mesh_bounds(model)
	var extent:=maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
	var factor:=margin/maxf(extent,.001)
	item.scale*=factor
	item.position=(item.position-bounds.get_center())*factor
	return model

func galaxy_material(kind:int,slot:int,member:int,level:int)->ShaderMaterial:
	var look:=Variety.galaxy(kind,slot,member)
	# L'élément central d'un amas est une elliptique géante.
	if kind==17 and member==0: look.elliptical=1.
	return shaded(preload("galactic.gdshader"),{"quality":level,"seed":look.seed,"arms":look.arms,"pitch":look.pitch,"bar":look.bar,"bulge":look.bulge,"elliptical":look.elliptical,"warm":look.warm,"gain":.8 if kind==17 and member==0 else 1.})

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
	collect_meshes(root,Transform3D.IDENTITY,meshes_in_model,true)
	var bounds := AABB()
	var first := true
	for entry in meshes_in_model:
		var transformed: AABB = entry.transform*entry.mesh.get_aabb()
		bounds = transformed if first else bounds.merge(transformed)
		first=false
	return bounds

func collect_meshes(node:Node3D,parent_transform:Transform3D,result:Array,bodies_only:=false):
	var local := parent_transform*node.transform
	if node.has_meta("effect"): return
	if node is MeshInstance3D and node.mesh and not (node.has_meta("rings") and bodies_only):
		result.append({"mesh":node.mesh,"transform":local})
	for child in node.get_children():
		if child is Node3D: collect_meshes(child,local,result,bodies_only)

func launch(kind:int, animate:=true, quantity:String="1", delay:=0., saved:Dictionary={}, automatic:=false, release_port:=-1) -> Dictionary:
	var slot:int = saved.get("slot",launch_counts.get(kind,0))
	launch_counts[kind]=maxi(slot+1,launch_counts.get(kind,0))
	var visual_factor:=11. if kind==13 else 1.
	var placement:Dictionary
	if not saved.get("sky",false):
		placement=reserve_position(kind,slot,visual_factor,float(saved.get("distance",0.)),port_direction(release_port) if automatic else Vector3.ZERO)
	else:
		var vector:Array=saved.direction
		var old_factor:float=saved.get("visual_factor",2.35 if kind==13 else 1.)
		placement={"direction":Vector3(vector[0],vector[1],vector[2]).normalized(),"distance":float(saved.distance)*visual_factor/old_factor}
	var distance_m:float=placement.distance
	var direction:Vector3=placement.direction
	var render_depth := Astro.render_distance(distance_m)
	var apparent_size := Astro.projected_diameter(kind,distance_m)
	var faint:=not animate and (apparent_size*visual_factor/render_depth<.014 or detailed_sky.size()>=detail_limit)
	var orientation:=Quaternion.from_euler(Vector3(.20,.39,.11))
	if kind in [14,16,17]:
		var up:=Vector3.RIGHT if absf(direction.y)>.995 else Vector3.UP
		var axis:=Basis.looking_at(-direction,up)
		orientation=axis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,sin(slot*1.72+kind)*.85)*Quaternion(Vector3.FORWARD,slot*2.39+kind*.3)
	var item:Node3D=null
	if not faint:
		item=create_model(kind,false,false,slot)
		add_child(item)
		item.scale=Vector3.ONE*apparent_size*visual_factor
		item.quaternion=orientation
		item.position=direction*render_depth
	var entry:Dictionary={"body":item,"kind":kind,"quantity":quantity,"slot":slot,"age":-delay if animate else launch_duration(kind)+1.,
		"duration":6.2+minf(kind,12.)*.22 if automatic else launch_duration(kind),"distance_m":distance_m,"diameter_m":Astro.diameter(kind),
		"render_depth":render_depth,"scale":apparent_size,"size_factor":visual_factor,"direction":direction,
		"angular_radius":angular_radius(Astro.diameter(kind),distance_m,visual_factor),
		"direct":kind==0 and direction.z<-.6 and absf(direction.y)<.5,
		"payload":null,"trail":null,"portal":null}
	entry.landmark=Landmarks.title(kind,slot)
	entry.origin_direction=direction
	entry.origin_distance=distance_m
	entry.origin_radius=entry.angular_radius
	entry.origin_orientation=orientation
	entry.render_id=render_serial
	render_serial+=1
	entry.anchor=direction*distance_m
	entry.motion_start=float(saved.get("motion_start",navigation.time)) if saved.get("free_model",false) or kind<2 or kind>6 else navigation.time
	entry.velocity=Physics.velocity(kind,slot)
	entry.gravity_offset=Vector3.ZERO
	entry.gravity_velocity=Vector3.ZERO
	var interaction:Dictionary=saved.get("interaction",{})
	if not interaction.is_empty():
		var offset:Array=interaction.get("offset",[0.,0.,0.])
		var velocity:Array=interaction.get("velocity",[0.,0.,0.])
		entry.gravity_offset=Vector3(offset[0],offset[1],offset[2])
		entry.gravity_velocity=Vector3(velocity[0],velocity[1],velocity[2])
		entry.gravity_tracked=true
		entry.gravity_last_time=navigation.time
		gravity_targets.append(entry)
	if kind!=14 and int(gravity_sample_counts.get(kind,0))<24:
		gravity_samples.append(entry)
		gravity_sample_counts[kind]=int(gravity_sample_counts.get(kind,0))+1
	if kind>=1 and kind<=10 and int(gravity_parent_counts.get(kind,0))<32:
		gravity_parents.append(entry)
		gravity_parent_counts[kind]=int(gravity_parent_counts.get(kind,0))+1
	entry.settled=not animate
	entry.automatic=automatic
	entry.release_port=release_port
	entry.population_sample=saved.get("population_sample",false)
	entry.expanded=saved.get("expanded",false)
	objects.append(entry)
	catalogue_revision+=1
	if distance_m<120.: collision_entries.append(entry)
	if not faint: detailed_sky.append(entry)
	if gravity_active and not faint: attempt_orbit(entry)
	update_projection(entry,true)
	if Stellar.is_star(kind):
		entry.stellar_age=float(saved.get("stellar_age",0.))
		entry.phase=Stellar.stage(kind,entry.stellar_age)
		stellar_entries.append(entry)
		apply_stellar_phase(entry)
	if saved.get("factory",false):
		entry.factory=true
		factory_regions[kind]=entry
	index_entry(entry)
	if faint and not entry.get("gravity_tracked",false) and not entry.get("orbit",false): add_faint(entry)
	elif faint:
		entry.faint=true
		promote_detail(entry)
	if animate:
		item.hide()
		if automatic:
			auto_flights.append(entry)
			entry.factory=true
			var plume:=MeshInstance3D.new()
			plume.mesh=ImmediateMesh.new()
			plume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			plume.custom_aabb=AABB(Vector3(-100.,-100.,-100.),Vector3(200.,200.,200.))
			add_child(plume)
			plume.hide()
			entry.auto_trail=plume
		else:
			flights.append(entry)
			build_launch_effects(entry)
	elif not entry.population_sample and not entry.expanded: queue_population(entry)
	cache_layout_record(entry)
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
var faint_points:=MeshInstance3D.new()
var faint_entries:Array=[]
var faint_dirty:=false
var faint_tick:=0.
var detail_tick:=0.
var detail_limit:=400
var render_serial:=0
var catalogue_revision:=0
var factory_regions:Dictionary={}
var stellar_entries:Array=[]
var stellar_events:Array=[]
var stellar_tick:=0.
var stellar_revision:=0
var flights:Array=[]
const SAMPLE_LIMIT:=24000
const MAX_POSITIONS:=25000
var population_queue:Array=[]
var population_reserved:=0
var factory_times:Dictionary={}
const AUTO_PORT_COUNT:=12
const AUTO_FLIGHT_LIMIT:=120
const AUTO_PACKET_LIMIT:=72
var next_release_port:=0
var auto_flights:Array=[]
var auto_packets:Array=[]
var port_activity:Array[float]=[]
var packet_model:=SphereMesh.new()
var navigation=preload("navigation.gd").new()
var inertia_active:=false
var gravity_active:=false
var kepler_active:=false
var angular_active:=false
var radiation_active:=false
var comet_tail_mesh: CylinderMesh
var comet_tail_material: ShaderMaterial
var motion_epoch:=0.
const GravityTree=preload("gravity_tree.gd")
const INTERACTION_LIMIT=192
const FIELD_INTERVAL=.35
var gravity_tree=GravityTree.new()
var cosmic_tree=GravityTree.new()
var gravity_samples:Array=[]
var gravity_sample_counts:Dictionary={}
var gravity_population:Array=[]
var gravity_targets:Array=[]
var gravity_cursor:=0
var gravity_tick:=0.
var gravity_updates:=0
var gravity_field_time:=0.
var parent_field_cache:Dictionary={}
var metadata_cursor:=0
var nearby_collisions:Array=[]
var collision_tick:=0.
const INTERACTIONS_PER_FRAME=12
const MAX_PLANETARY_SYSTEMS=16
const MAX_STARS_PER_CLASS=4
const MAX_PLANETS_PER_STAR=4
const MAX_MOONS_PER_PLANET=2
var system_tick:=0.
var managed_children:Dictionary={}
var system_signature:=""
var system_pending:=true
var gravity_paths:MeshInstance3D
var gravity_path_tick:=0.
var capture_cursor:=0
var gravity_parents:Array=[]
var gravity_parent_counts:Dictionary={}
var orbit_counts:Dictionary={}
var orbits:Array=[]
var viewer_offset:=Vector3.ZERO
var close_preview_active:=false
var navigation_active:=false
var navigation_revision:=0
var navigation_tick:=0.
var collision_entries:Array=[]
var detailed_sky:Array=[]
var point_material:=ShaderMaterial.new()

func cells_for(direction:Vector3,radius:float)->Array:
	var low:=((direction-Vector3.ONE*radius)/CELL_SIZE).floor()
	var high:=((direction+Vector3.ONE*radius)/CELL_SIZE).floor()
	var cells:Array=[]
	for x in range(int(low.x),int(high.x)+1):
		for y in range(int(low.y),int(high.y)+1):
			for z in range(int(low.z),int(high.z)+1): cells.append(Vector3i(x,y,z))
	return cells

func index_entry(entry:Dictionary):
	for cell in cells_for(entry.origin_direction,entry.origin_radius+.006):
		if not sky_cells.has(cell): sky_cells[cell]=[]
		sky_cells[cell].append(entry)

func free_direction(direction:Vector3,radius:float,margin:float)->bool:
	for cell in cells_for(direction,radius+margin):
		for obj in sky_cells.get(cell,[]):
			if direction.dot(obj.origin_direction)>cos(radius+float(obj.origin_radius)+margin):
				return false
	return true

func safe_deployment(direction:Vector3,distance:float,kind:int,factor:float,port:Vector3)->bool:
	var required:=maxf(10.,Astro.diameter(kind)*factor*.55+7.)
	# Do not take the length of an astronomical Vector3 in single precision.
	if distance>100000.: return distance>required and (port==Vector3.ZERO or navigation.world_to_ship(direction).dot(port)>.35)
	var relative:Vector3=direction*distance-navigation.position
	if relative.length()<required: return false
	return port==Vector3.ZERO or navigation.world_to_ship(relative.normalized()).dot(port)>.35

func reserve_position(kind:int,slot:int,factor:float,minimum_distance:=0.,port:=Vector3.ZERO)->Dictionary:
	var distance:=maxf(minimum_distance,Astro.distance(kind)*sqrt(1.+.09*slot)*pow(10.,sky_random.randf_range(0.,.65) if slot>0 else 0.))
	var margin:=.008 if objects.size()<2500 else .002
	var preferred:=Vector3.ZERO
	if slot==0 and kind==0: preferred=Vector3(-.25,.04,-1.).normalized()
	elif slot==0 and kind==1: preferred=Vector3(.29,.08,-1.).normalized()
	if preferred!=Vector3.ZERO and safe_deployment(preferred,distance,kind,factor,port) and free_direction(preferred,angular_radius(Astro.diameter(kind),distance,factor),margin):
		return {"direction":preferred,"distance":distance}
	while true:
		var radius:=angular_radius(Astro.diameter(kind),distance,factor)
		for trial in 72:
			sky_cursor+=1
			var longitude:=sky_random.randf_range(0.,TAU)
			var height:=sky_random.randf_range(-1.,1.)
			var ring:=sqrt(1.-height*height)
			var direction:=Vector3(cos(longitude)*ring,height,sin(longitude)*ring)
			if safe_deployment(direction,distance,kind,factor,port) and free_direction(direction,radius,margin):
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

func entry_visible(entry:Dictionary)->bool:
	return entry.settled or (is_instance_valid(entry.body) and entry.body.visible)

func add_faint(entry:Dictionary):
	if entry.get("faint",false) or entry.get("orbit",false) or entry.get("gravity_tracked",false): return
	if is_instance_valid(entry.get("comet_tail")): entry.comet_tail.queue_free()
	entry.comet_tail=null
	entry.faint=true
	detailed_sky.erase(entry)
	if is_instance_valid(entry.body):
		entry.body.hide()
		entry.body.queue_free()
		entry.body=null
	faint_entries.append(entry)
	faint_dirty=true

func promote_detail(entry:Dictionary):
	if not entry.get("faint",false) or not entry.settled: return
	faint_entries.erase(entry)
	entry.faint=false
	entry.body=create_model(entry.kind,false,false,entry.slot)
	add_child(entry.body)
	detailed_sky.append(entry)
	attempt_orbit(entry)
	update_projection(entry,true)
	if Stellar.is_star(entry.kind): apply_stellar_phase(entry)
	faint_dirty=true

func rebalance_details():
	var forward:=Vector3.FORWARD
	if get_parent().has_method("update_camera"):
		forward=-get_parent().camera.basis.z
	var candidates:Array=[]
	var limit:=mini(detail_limit,300) if detail_limit<=400 and objects.size()>30000 else detail_limit
	for entry in objects:
		if not entry.settled or (Stellar.is_star(entry.kind) and entry.phase==3): continue
		var angle:float=entry.scale*entry.size_factor/entry.render_depth
		if angle<.013: continue
		# Prefer bodies that occupy more screen pixels, especially in the
		# current viewing direction. Retain all other positions as GPU points.
		var score:=angle*(.24+.76*maxf(0.,entry.direction.dot(forward)))
		if not entry.get("faint",false): score*=1.08
		candidates.append([score,entry])
	candidates.sort_custom(func(a,b): return a[0]>b[0])
	var desired:Dictionary={}
	for i in mini(limit,candidates.size()):
		desired[candidates[i][1].render_id]=true
	var removed:=0
	for entry in detailed_sky.duplicate():
		if entry.settled and not entry.get("orbit",false) and not entry.get("gravity_tracked",false) and not desired.has(entry.render_id):
			add_faint(entry)
			removed+=1
			if removed>=24: break
	var current:=0
	for entry in detailed_sky:
		if entry.settled: current+=1
	var promoted:=0
	for i in mini(limit,candidates.size()):
		var entry:Dictionary=candidates[i][1]
		if current>=limit or promoted>=24: break
		if entry.get("faint",false):
			promote_detail(entry)
			promoted+=1
			current+=1

func update_faint():
	if not faint_dirty: return
	faint_dirty=false
	var count:=faint_entries.size()
	if count==0:
		faint_points.mesh=null
		return
	var positions:=PackedVector3Array()
	var colors:=PackedColorArray()
	var attributes:=PackedVector2Array()
	var motion:=PackedVector2Array()
	positions.resize(count)
	colors.resize(count)
	attributes.resize(count)
	motion.resize(count)
	for i in count:
		var entry:Dictionary=faint_entries[i]
		var depth:float=Astro.render_distance(entry.origin_distance)
		var size:=maxf(Astro.projected_diameter(entry.kind,entry.origin_distance)*entry.size_factor*.45,depth*.00075)
		if Stellar.is_star(entry.kind) and entry.phase==3: size=depth*.00075
		positions[i]=entry.origin_direction*depth
		colors[i]=Stellar.phase_color(entry.kind,entry.phase) if Stellar.is_star(entry.kind) else point_color(entry.kind)
		attributes[i]=Vector2(size,float(entry.kind))
		motion[i]=Vector2(float(entry.slot),entry.motion_start)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=positions
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=attributes
	arrays[Mesh.ARRAY_TEX_UV2]=motion
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS,arrays)
	faint_points.mesh=mesh

func build_launch_effects(obj:Dictionary):
	if not obj.direct:
		var payload:=create_model(obj.kind,true,false,obj.slot)
		add_child(payload)
		payload.scale=Vector3.ONE*.46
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
		quad.size=Vector2.ONE*(3.4 if obj.kind<4 else 5.2)
		portal.mesh=quad
		var material:=ShaderMaterial.new()
		material.shader=preload("launch_glow.gdshader")
		material.set_shader_parameter("transfer",true)
		material.set_shader_parameter("tint",launch_tint(obj.kind))
		material.set_shader_parameter("arrival",0 if obj.kind<4 else 1 if obj.kind<7 else 2 if obj.kind<13 else 3 if obj.kind==13 else 4)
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
	var end:Vector3=render_position(obj) if obj.direct else transfer_position()
	var a:=start+Launcher.AXIS*2.65
	var b:=end+Vector3(0.,.31,1.8 if obj.direct else 3.1)
	return start.bezier_interpolate(a,b,end,u)

const TRAIL_STEPS:=38

# Le ruban fait toujours face au joueur ; vu par la tranche, il paraissait haché.
func trail_eye()->Vector3:
	var camera:=get_viewport().get_camera_3d() if is_inside_tree() else null
	return to_local(camera.global_position) if camera else Vector3.ZERO

func ribbon_side(p:Vector3,q:Vector3,eye:Vector3)->Vector3:
	var side:=(q-p).cross(eye-p)
	return side.normalized() if side.length_squared()>.0000000001 else Vector3.RIGHT

func launch_tint(kind:int)->Color:
	if Stellar.is_star(kind): return Variety.PLASMA[kind-7]
	if kind==13: return Color("ff9a3c")
	if kind in [4,5,6]: return Color("ffb277")
	if kind==14: return Color("f08a5c")
	if kind>=15: return Color("8fb4ff")
	return Color("35b4c9")

# La charge lévite au fond du rail, puis franchit les bobines jusqu'à la bouche.
const LOAD_TIME:=.36
const RAIL_TIME:=.17
func update_payload_in_rail(obj:Dictionary,t:float):
	if obj.direct or not is_instance_valid(obj.payload): return
	obj.payload.visible=t>=FIRE_TIME-LOAD_TIME
	if not obj.payload.visible: return
	var run:=clampf((t-FIRE_TIME+RAIL_TIME)/RAIL_TIME,0.,1.)
	obj.payload.position=Launcher.MOUNT+Launcher.AXIS*lerpf(Launcher.LOAD_HEIGHT,Launcher.LENGTH,run*run)
	obj.payload.scale=Vector3.ONE*.46*smoothstep(0.,.13,t-FIRE_TIME+LOAD_TIME)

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
	var eye:=trail_eye()
	var tint:=launch_tint(obj.kind)
	for i in TRAIL_STEPS:
		var h1:=minf(t-float(i)*.014,FLIGHT_END)
		var h2:=minf(t-float(i+1)*.014,FLIGHT_END)
		if h1<=FIRE_TIME: continue
		var p:=trajectory(obj,h1)
		var q:=trajectory(obj,maxf(FIRE_TIME,h2))
		if p.distance_to(q)<.001: continue
		var side:=ribbon_side(p,q,eye)
		var radius1:=.115*pow(1.-float(i)/TRAIL_STEPS,.8)
		var radius2:=.115*pow(1.-float(i+1)/TRAIL_STEPS,.8)
		var fade:=1.-smoothstep(FLIGHT_END,FLIGHT_END+.32,t)
		var c1:=Color(tint,.90*pow(1.-float(i)/TRAIL_STEPS,1.5)*fade)
		var c2:=Color(tint,.90*pow(1.-float(i+1)/TRAIL_STEPS,1.5)*fade)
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

func merge_if_full(entry:Dictionary)->bool:
	if objects.size()<=MAX_POSITIONS or entry.landmark!="" or entry.get("has_orbiters",false): return false
	if entry.get("orbit",false) or entry.get("gravity_tracked",false): return false
	var region:Dictionary=factory_regions.get(entry.kind,{})
	if region.is_empty() or region==entry or not region.settled:
		for candidate in objects:
			if candidate!=entry and candidate.kind==entry.kind and candidate.settled and candidate.landmark=="":
				region=candidate
				break
	if region.is_empty() or region==entry or not region.settled: return false
	region.quantity=C.plus(region.quantity,entry.quantity)
	cache_layout_record(region)
	if factory_regions.get(entry.kind,{})==entry: factory_regions[entry.kind]=region
	for cell in cells_for(entry.origin_direction,entry.origin_radius+.006):
		if sky_cells.has(cell): sky_cells[cell].erase(entry)
	objects.erase(entry)
	detailed_sky.erase(entry)
	collision_entries.erase(entry)
	stellar_entries.erase(entry)
	if gravity_samples.has(entry):
		gravity_samples.erase(entry)
		gravity_sample_counts[entry.kind]=maxi(0,int(gravity_sample_counts.get(entry.kind,0))-1)
	if gravity_parents.has(entry):
		gravity_parents.erase(entry)
		gravity_parent_counts[entry.kind]=maxi(0,int(gravity_parent_counts.get(entry.kind,0))-1)
	if entry.get("faint",false):
		faint_entries.erase(entry)
		faint_dirty=true
	free_entry(entry)
	catalogue_revision+=1
	return true

func free_entry(obj:Dictionary):
	if is_instance_valid(obj.get("comet_tail")): obj.comet_tail.queue_free()
	free_effects(obj)
	if is_instance_valid(obj.get("auto_trail")): obj.auto_trail.queue_free()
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
		var automatic:bool=parent.get("automatic",false)
		if automatic and auto_flights.size()>=AUTO_FLIGHT_LIMIT: break
		var quantity:String=expansion.share
		if expansion.remainder>0:
			quantity=C.plus(quantity,"1")
			expansion.remainder-=1
		parent.quantity=C.plus(parent.quantity,quantity,-1)
		launch(parent.kind,automatic,quantity,0.,{"population_sample":true,"stellar_age":parent.get("stellar_age",0.)},automatic,take_port() if automatic else -1)
		expansion.remaining-=1
		population_reserved-=1
		budget-=1
		if expansion.remaining<=0:
			parent.expanded=true
			population_queue.pop_front()
		cache_layout_record(parent)

# Replace records, never mutate one after publishing it to a save snapshot.
# This lets a background writer serialize a stable view while play continues.
func cache_layout_record(entry:Dictionary):
	var orbital:Dictionary={}
	if entry.get("orbit",false):
		var initial:Vector3=entry.orbit_initial
		var axis:Vector3=entry.orbit_axis
		orbital={"parent_kind":entry.orbit_parent.kind,"parent_slot":entry.orbit_parent.slot,"initial":[initial.x,initial.y,initial.z],"axis":[axis.x,axis.y,axis.z],"mu":entry.orbit_mu,"start":entry.orbit_start,"eccentricity":entry.get("orbit_eccentricity",0.),"system":entry.get("system_orbit",false),"time_scale":entry.get("orbit_time_scale",0.)}
	var interaction:Dictionary={}
	if entry.get("gravity_tracked",false):
		var displacement:Vector3=entry.gravity_offset
		var velocity:Vector3=entry.gravity_velocity
		interaction={"offset":[displacement.x,displacement.y,displacement.z],"velocity":[velocity.x,velocity.y,velocity.z]}
	entry.layout_record={"interaction":interaction,"kind":entry.kind,"quantity":entry.quantity,"slot":entry.slot,
		"sky":true,"visual_factor":entry.size_factor,"factory":entry.get("factory",false),
		"population_sample":entry.get("population_sample",false),"expanded":entry.get("expanded",false),
		"motion_start":entry.motion_start,"free_model":true,"orbital":orbital,"stellar_age":entry.get("stellar_age",0.),"distance":entry.origin_distance,
		"direction":[entry.origin_direction.x,entry.origin_direction.y,entry.origin_direction.z]}

func save_layout()->Array:
	var layout:Array=[]
	layout.resize(objects.size())
	for i in objects.size(): layout[i]=objects[i].layout_record
	return layout

func restore_layout(layout:Array):
	var saved_orbits:Array=[]
	var parents:Dictionary={}
	for entry in layout:
		var kind:=int(entry.kind)
		if kind>=0 and kind<Astro.DIAMETER.size():
			var body:=launch(kind,false,entry.quantity,0.,entry)
			parents[Vector2i(kind,body.slot)]=body
			if not entry.get("orbital",{}).is_empty(): saved_orbits.append([body,entry.orbital])
	for pair in saved_orbits:
		var body:Dictionary=pair[0]
		var data:Dictionary=pair[1]
		var key:=Vector2i(data.parent_kind,data.parent_slot)
		if not parents.has(key): continue
		var origin:Array=data.initial
		var axis:Array=data.axis
		body.orbit=true
		body.orbit_parent=parents[key]
		body.orbit_parent["has_orbiters"]=true
		body.orbit_initial=Vector3(origin[0],origin[1],origin[2])
		body.orbit_axis=Vector3(axis[0],axis[1],axis[2])
		body.orbit_mu=float(data.mu)
		body.orbit_start=float(data.start)
		body.orbit_eccentricity=float(data.eccentricity)
		body.system_orbit=bool(data.get("system",false))
		body.orbit_time_scale=float(data.get("time_scale",0.))
		if body.system_orbit: register_system_child(body)
		orbits.append(body)
		orbit_counts[body.kind]=int(orbit_counts.get(body.kind,0))+1
		if body.get("faint",false): promote_detail(body)
		cache_layout_record(body)

func port_direction(index:int)->Vector3:
	var port:=posmod(index,AUTO_PORT_COUNT)
	if port<8:
		var angle:=port*TAU/8.+PI/8.
		if port==0: angle=.72 # Écarté de la collerette du corridor.
		return Vector3(cos(angle),-.16 if port%2==0 else .16,sin(angle)).normalized()
	var angle:=(port-8)*TAU/4.+PI/4.
	return Vector3(cos(angle)*.58,.82 if port%2==0 else -.82,sin(angle)*.58).normalized()

func port_position(index:int)->Vector3:
	var direction:=port_direction(index)
	var height:=(-1.12 if index%2==0 else 1.24) if index<8 else direction.y*2.7
	var center:=Vector3(-4.35 if index<6 else 4.35,0,0)
	return center+Vector3(direction.x*3.35,height,direction.z*3.35)

func take_port()->int:
	var index:=next_release_port
	next_release_port=(next_release_port+1)%AUTO_PORT_COUNT
	return index

func flash_port(index:int):
	if index>=0: port_activity[index]=1.

func named_salvo(kind:int,quantity:String,limit:int=90)->Array:
	var result:Array=[]
	var remaining:=quantity
	var needed:=maxi(0,(2 if kind==6 else 1)-int(launch_counts.get(kind,0)))
	while needed>0 and remaining!="0":
		result.append("1")
		remaining=C.plus(remaining,"1",-1)
		needed-=1
	result.append_array(C.salvo_quantities(remaining,maxi(1,limit-result.size())))
	return result

func register_factory_batch(kind:int,quantity:String)->Dictionary:
	# Automatic traffic has its own emitters, independent of the cannon queue.
	# Very dense astronomical regions retain an exact quantity and receive
	# visible deliveries while the existing representatives remain present.
	var now:=Time.get_ticks_msec()
	var saturated:=objects.size()>=SAMPLE_LIMIT or auto_flights.size()>=AUTO_FLIGHT_LIMIT
	var recent:=factory_regions.has(kind) and now-int(factory_times.get(kind,-30000))<30000
	if factory_regions.has(kind) and (auto_flights.size()>=AUTO_FLIGHT_LIMIT or (saturated and recent)):
		var region:Dictionary=factory_regions[kind]
		region.quantity=C.plus(region.quantity,quantity)
		cache_layout_record(region)
		spawn_auto_packets(kind,quantity,region.direction)
		return region
	var limit:=maxi(1,mini(12,AUTO_FLIGHT_LIMIT-auto_flights.size()))
	if saturated: limit=1
	var plan:=named_salvo(kind,quantity,limit)
	var first:Dictionary={}
	for i in plan.size():
		var entry:=launch(kind,true,plan[i],float(i)*.19,{},true,take_port())
		if first.is_empty(): first=entry
	factory_regions[kind]=first
	factory_times[kind]=now
	return first

func spawn_auto_packets(kind:int,quantity:String,target:Vector3):
	var limit:=mini(4,AUTO_PACKET_LIMIT-auto_packets.size())
	if limit<=0: return
	var plan:=named_salvo(kind,quantity,limit)
	for i in plan.size():
		var port:=take_port()
		var node:=MeshInstance3D.new()
		node.mesh=packet_model
		var material:=StandardMaterial3D.new()
		material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color=point_color(kind)
		node.material_override=material
		add_child(node)
		node.hide()
		auto_packets.append({"node":node,"port":port,"age":-float(i)*.16,"duration":5.3+float(i)*.22,"target":target})

func update_auto_plume(entry:Dictionary,u:float,start:Vector3,a:Vector3,b:Vector3,destination:Vector3):
	var plume:MeshInstance3D=entry.get("auto_trail")
	if not is_instance_valid(plume): return
	var mesh_line:ImmediateMesh=plume.mesh
	mesh_line.clear_surfaces()
	if u<.01 or u>.62:
		plume.hide()
		return
	plume.show()
	mesh_line.surface_begin(Mesh.PRIMITIVE_TRIANGLES,trail_material)
	var eye:=trail_eye()
	var tint:=launch_tint(entry.kind)
	for i in 8:
		var t1:=maxf(0.,u-float(i)*.016)
		var t2:=maxf(0.,u-float(i+1)*.016)
		var p:=start.bezier_interpolate(a,b,destination,.68*t1+.32*smoothstep(0.,1.,t1))
		var q:=start.bezier_interpolate(a,b,destination,.68*t2+.32*smoothstep(0.,1.,t2))
		if p.distance_to(q)<.001: continue
		var side:=ribbon_side(p,q,eye)
		var width:=.048*(1.-float(i)/9.)
		var fade:=.56*(1.-float(i)/8.)*(1.-smoothstep(.3,.62,u))
		for point in [[p-side*width,Vector2(0,0),fade],[p+side*width,Vector2(1,0),fade],[q+side*width,Vector2(1,1),fade*.65],[p-side*width,Vector2(0,0),fade],[q+side*width,Vector2(1,1),fade*.65],[q-side*width,Vector2(0,1),fade*.65]]:
			mesh_line.surface_set_color(Color(tint,point[2]))
			mesh_line.surface_set_uv(point[1])
			mesh_line.surface_add_vertex(point[0])
	mesh_line.surface_end()

func update_auto_traffic(dt:float):
	for i in port_activity.size(): port_activity[i]=maxf(0.,port_activity[i]-dt*1.1)
	var completed:Array=[]
	for obj in auto_flights:
		var before:float=obj.age
		obj.age+=dt
		if obj.age<0.: continue
		if before<=0.: flash_port(obj.release_port)
		var u:=clampf(obj.age/obj.duration,0.,1.)
		var start:=port_position(obj.release_port)
		var out:=port_direction(obj.release_port)
		var destination:Vector3=render_position(obj)
		var control_a:=start+out*5.
		var control_b:=destination*.72+out*2.
		# The body begins condensed near an exterior aperture and grows while
		# moving away, reaching its real projected size only at deployment.
		var progress:=.68*u+.32*smoothstep(0.,1.,u)
		obj.body.position=start.bezier_interpolate(control_a,control_b,destination,progress)
		var initial_size:=.50 if obj.kind==0 else .27
		var final_size:float=obj.scale*obj.size_factor
		obj.body.scale=Vector3.ONE*lerpf(initial_size,final_size,smoothstep(.15,.98,u))
		obj.body.show()
		obj.body.rotate_y(dt*.33*(1.-u))
		if is_visible_in_tree(): update_auto_plume(obj,u,start,control_a,control_b,destination)
		if u>=1.:
			if is_instance_valid(obj.get("auto_trail")): obj.auto_trail.queue_free()
			obj.auto_trail=null
			obj.settled=true
			catalogue_revision+=1
			update_projection(obj,true)
			if not merge_if_full(obj):
				if obj.scale*obj.size_factor/obj.render_depth<.012: add_faint(obj)
				if not obj.population_sample and not obj.expanded: queue_population(obj)
			completed.append(obj)
	for obj in completed: auto_flights.erase(obj)
	var finished_packets:Array=[]
	for packet in auto_packets:
		var previous:float=packet.age
		packet.age+=dt
		if packet.age<0.: continue
		if previous<=0.: flash_port(packet.port)
		var u:=clampf(packet.age/packet.duration,0.,1.)
		var direction:=port_direction(packet.port).slerp(packet.target.normalized(),u*.65).normalized()
		var start:=port_position(packet.port)
		packet.node.position=start.lerp(direction*(19.+14.*u),u)
		packet.node.scale=Vector3.ONE*(1.-.86*smoothstep(.48,1.,u))
		packet.node.show()
		if u>=1.:
			packet.node.queue_free()
			finished_packets.append(packet)
	for packet in finished_packets: auto_packets.erase(packet)

func clear_all():
	if is_instance_valid(gravity_paths): gravity_paths.mesh.clear_surfaces()
	gravity_tree.rebuild([])
	cosmic_tree.rebuild([])
	gravity_samples.clear()
	gravity_sample_counts.clear()
	gravity_targets.clear()
	gravity_cursor=0
	metadata_cursor=0
	nearby_collisions.clear()
	collision_tick=0.
	gravity_tick=0.
	system_tick=0.
	managed_children.clear()
	system_signature=""
	system_pending=true
	gravity_updates=0
	gravity_parents.clear()
	gravity_parent_counts.clear()
	orbit_counts.clear()
	orbits.clear()
	motion_epoch=0.
	for obj in objects: free_entry(obj)
	objects.clear()
	launch_counts.clear()
	sky_cells.clear()
	sky_cursor=0
	sky_random.seed=482069
	factory_regions.clear()
	factory_times.clear()
	for packet in auto_packets: packet.node.queue_free()
	auto_packets.clear()
	auto_flights.clear()
	next_release_port=0
	port_activity.fill(0.)
	stellar_entries.clear()
	stellar_events.clear()
	flights.clear()
	population_queue.clear()
	population_reserved=0
	faint_entries.clear()
	collision_entries.clear()
	detailed_sky.clear()
	catalogue_revision+=1
	navigation.reset()
	navigation_tick=0.
	apply_navigation_offset()
	faint_dirty=true
	update_faint()

func enable_physics(inertia:bool,gravity:bool,kepler:=false,angular:=false,radiation:=false):
	radiation_active=radiation
	kepler_active=kepler
	angular_active=angular
	if inertia and not inertia_active:
		inertia_active=true
		faint_dirty=true
	if gravity and not gravity_active:
		gravity_active=true
		# When this law is unlocked, initialise a small population from each class.
		# Thousands of unresolved representatives keep inexpensive free trajectories.
		for entry in objects:
			if entry.kind<=6 and int(orbit_counts.get(entry.kind,0))<24: attempt_orbit(entry)

func orbit_clock(entry:Dictionary)->float:
	var scale:float=entry.get("orbit_time_scale",0.)
	if scale>0.: return scale
	return 86400. if entry.orbit_parent.kind>=4 else 30.

func orbit_period(entry:Dictionary)->float:
	if not entry.get("orbit",false): return 0.
	return Physics.period(entry.orbit_initial.length()/(1.-float(entry.orbit_eccentricity)),entry.orbit_mu)

func register_system_child(child:Dictionary):
	var id:int=child.orbit_parent.render_id
	if not managed_children.has(id): managed_children[id]=[]
	managed_children[id].append(child)

func orbit_children(parent:Dictionary,managed_only:=false,settled_only:=true)->Array:
	var children:Array=[]
	var source:Array=managed_children.get(parent.render_id,[]) if managed_only else orbits
	for child in source:
		if child.orbit_parent.render_id==parent.render_id and (child.settled or not settled_only): children.append(child)
	children.sort_custom(func(a,b): return orbit_period(a)<orbit_period(b))
	return children

func system_stars()->Array:
	var result:Array=[]
	for parent in gravity_parents:
		if not Stellar.is_star(parent.kind) or not parent.settled: continue
		if not orbit_children(parent,false).is_empty(): result.append(parent)
	result.sort_custom(func(a,b): return a.slot*4+a.kind<b.slot*4+b.kind)
	return result

func update_system_masses():
	# Approximate slow stellar mass loss as adiabatic orbit expansion (a*M
	# approximately constant), preserving the phase and the assigned planet.
	# The accelerated system view does not resolve an impulsive supernova shock.
	for entry in orbits:
		if not entry.get("system_orbit",false) or not Stellar.is_star(entry.orbit_parent.kind): continue
		var new_mu:=Physics.G*representative_mass(entry.orbit_parent)
		var previous:float=entry.orbit_mu
		if absf(new_mu/previous-1.)<.005: continue
		var period:=orbit_period(entry)
		var fraction:=fposmod((navigation.time-entry.orbit_start)*orbit_clock(entry),period)/period
		entry.orbit_initial*=previous/new_mu
		entry.orbit_mu=new_mu
		entry.orbit_start=navigation.time-fraction*orbit_period(entry)/orbit_clock(entry)
		cache_layout_record(entry)

func motion_clock(kind:int)->float:
	return [1.,30.,120.,1000.,10000.,10000.,10000.][clampi(kind,0,6)]

func free_position(entry:Dictionary)->Vector3:
	var base:Vector3=entry.origin_direction*entry.origin_distance
	if not inertia_active or entry.kind>6: return base
	return base+entry.velocity*maxf(0.,navigation.time-maxf(motion_epoch,entry.motion_start))*motion_clock(entry.kind)

func attempt_orbit(entry:Dictionary):
	if not gravity_active or orbits.size()>=168 or entry.kind>6 or int(orbit_counts.get(entry.kind,0))>=24 or entry.get("orbit",false) or entry.get("escaping",false): return
	for parent in gravity_parents:
		if not parent.settled or parent.kind<=entry.kind: continue
		if entry.kind==3 and parent.kind not in [4,5,6]: continue
		if entry.kind in [4,5,6] and parent.kind not in [7,8,9,10]: continue
		if entry.kind<=2 and parent.kind in [3]: continue
		var mass:float=representative_mass(parent)
		if mass<Physics.mass(entry.kind,entry.diameter_m)*10.: continue
		var relative:Vector3=physical_position(entry)-physical_position(parent)
		var radius:=relative.length()
		var maximum_radius:float=50.*Astro.AU if Stellar.is_star(parent.kind) else parent.diameter_m*(50. if parent.kind<=2 else 1000.)
		if radius<(parent.diameter_m+entry.diameter_m)*.65 or radius>maximum_radius: continue
		# Derive osculating elements from the body's existing physical velocity.
		var velocity:Vector3=entry.velocity+entry.gravity_velocity-parent.velocity-parent.gravity_velocity
		var mu:float=Physics.G*mass
		var energy:=Physics.specific_energy(mass,radius,velocity.length())
		if energy>=0.: continue
		var h:=relative.cross(velocity)
		if h.length_squared()<.001: continue
		var eccentric_vector:=velocity.cross(h)/mu-relative.normalized()
		var eccentricity:=eccentric_vector.length()
		var semi_major:float=-mu/(2.*energy)
		if eccentricity>=.95 or semi_major*(1.-eccentricity)<(parent.diameter_m+entry.diameter_m)*.65: continue
		var axis:=h.normalized()
		var radial:=eccentric_vector.normalized() if eccentricity>.0001 else relative.normalized()
		var tangent:=axis.cross(radial)
		var anomaly:=atan2(relative.dot(tangent)/(semi_major*sqrt(1.-eccentricity*eccentricity)),relative.dot(radial)/semi_major+eccentricity)
		var mean:=anomaly-eccentricity*sin(anomaly)
		entry.gravity_offset=Vector3.ZERO
		entry.gravity_velocity=Vector3.ZERO
		entry.orbit=true
		entry.orbit_parent=parent
		entry.orbit_initial=radial*semi_major*(1.-eccentricity)
		entry.orbit_axis=axis
		entry.orbit_mu=mu
		entry.orbit_eccentricity=eccentricity
		entry.orbit_time_scale=8640000. if Stellar.is_star(parent.kind) else (86400. if parent.kind>=4 else 30.)
		entry.orbit_start=navigation.time-mean/sqrt(mu/pow(semi_major,3.))/entry.orbit_time_scale
		parent["has_orbiters"]=true
		orbits.append(entry)
		orbit_counts[entry.kind]=int(orbit_counts.get(entry.kind,0))+1
		if entry.get("faint",false): promote_detail(entry)
		cache_layout_record(entry)
		return

func physical_position(entry:Dictionary)->Vector3:
	return reference_position(entry)+entry.get("gravity_offset",Vector3.ZERO)

func reference_position(entry:Dictionary)->Vector3:
	if entry.get("orbit",false):
		# Use an accelerated astronomical clock for planetary periods so motion remains observable.
		var time_scale:float=orbit_clock(entry)
		return Physics.elliptical_position(physical_position(entry.orbit_parent),entry.orbit_initial,entry.orbit_axis,entry.orbit_mu,(navigation.time-entry.orbit_start)*time_scale,entry.get("orbit_eccentricity",0.))
	return free_position(entry)

func set_gravity_population(counts:Array):
	gravity_population=counts.duplicate()

func representative_mass(entry:Dictionary)->float:
	var kind:int=entry.kind
	if Stellar.is_star(kind):
		var initial:=Physics.mass(kind,entry.diameter_m)
		var phase:int=entry.get("phase",0)
		if phase==3:
			if kind==10: return (10. if Stellar.remnant_kind(kind,entry.get("slot",0))==13 else 1.4)*1.98847e30
			return minf(initial,.6*1.98847e30)
		if phase==2: return initial*.75
		if phase==1: return initial*.95
		return initial
	if kind==11: return .6*1.98847e30
	if kind==12: return 1.4*1.98847e30
	if kind==13: return 10.*1.98847e30
	if kind==15: return 1.5*1.98847e30
	if kind==16: return 1e12*1.98847e30
	if kind==17: return 1e15*1.98847e30
	return Physics.mass(kind,entry.diameter_m)

func rebuild_gravity_field():
	var sources:Array=[]
	var cosmic_sources:Array=[]
	var cosmic_families:Dictionary={}
	var included:Dictionary={}
	var families:Dictionary={}
	for entry in gravity_samples+gravity_targets+gravity_parents:
		if not entry.settled or included.has(entry.render_id) or entry.kind==14: continue
		included[entry.render_id]=true
		var position:=physical_position(entry)
		var mass:=representative_mass(entry)
		if entry.kind>=15:
			# Composite systems are tracers at this scale. Galaxy/cluster halos
			# have their own field, separate from the local stellar population.
			if entry.kind>=16:
				cosmic_sources.append({"id":entry.render_id,"position":position,"mass":mass,"softening":entry.diameter_m*.5,"diffuse":true})
				if not cosmic_families.has(entry.kind): cosmic_families[entry.kind]=[]
				cosmic_families[entry.kind].append(position)
			continue
		sources.append({"id":entry.render_id,"position":position,"mass":mass,"softening":maxf(.05,entry.diameter_m*.5),"diffuse":false})
		if not families.has(entry.kind): families[entry.kind]=[]
		families[entry.kind].append(position)
	# Unresolved populations exert a diffuse field. Their mass is included once,
	# spread across a conservative volume rather than concentrated at a point.
	for kind in families:
		if kind>=gravity_population.size(): continue
		var positions:Array=families[kind]
		var count:=maxf(0.,float(gravity_population[kind])-positions.size())
		if count<1.: continue
		var center:=Vector3.ZERO
		for i in positions.size(): center=center.lerp(positions[i],1./float(i+1))
		var spread:=0.
		for position in positions: spread=maxf(spread,center.distance_to(position))
		var radius:float=maxf(spread,Astro.diameter(kind)*pow(count,1./3.)*1000.)
		var mass:=representative_mass({"kind":kind,"diameter_m":Astro.diameter(kind)})*count
		sources.append({"id":-100-kind,"position":center,"mass":mass,"softening":maxf(radius,1.),"diffuse":true})
	# Use one unresolved large-scale population (clusters if present, else
	# galaxies). A cluster already contains galaxies, so do not sum both inventories.
	var cosmic_kind:=17 if cosmic_families.has(17) else 16
	if cosmic_families.has(cosmic_kind) and cosmic_kind<gravity_population.size():
		var points:Array=cosmic_families[cosmic_kind]
		var count:=maxf(0.,float(gravity_population[cosmic_kind])-points.size())
		if count>=1.:
			var center:=Vector3.ZERO
			for i in points.size(): center=center.lerp(points[i],1./float(i+1))
			var spread:=0.
			for point in points: spread=maxf(spread,GravityTree.distance(center,point))
			var radius:=maxf(spread,Astro.diameter(cosmic_kind)*pow(count,1./3.)*10.)
			cosmic_sources.append({"id":-100-cosmic_kind,"position":center,"mass":representative_mass({"kind":cosmic_kind,"diameter_m":Astro.diameter(cosmic_kind)})*count,"softening":radius,"diffuse":true})
	gravity_tree.rebuild(sources)
	cosmic_tree.rebuild(cosmic_sources)
	parent_field_cache.clear()

func select_gravity_targets():
	# The roster prioritises existing tracked bodies, then bound paths and
	# visible free bodies. A bounded rotating scan includes distant samples.
	if gravity_targets.size()>=INTERACTION_LIMIT: return
	var candidates:Array=orbits.duplicate()
	for entry in detailed_sky: candidates.append(entry)
	for entry in gravity_samples:
		if entry.kind>=15: candidates.append(entry)
	var added:=0
	# Reserve half the budget for freely travelling representatives.
	var orbit_total:=0
	var cosmic_total:=0
	for entry in gravity_targets:
		if entry.get("orbit",false): orbit_total+=1
		if entry.kind>=15: cosmic_total+=1
	for entry in candidates:
		if added>=12 or gravity_targets.size()>=INTERACTION_LIMIT: break
		if not entry.settled or entry.kind==14 or entry.get("gravity_tracked",false) or entry.get("system_orbit",false): continue
		if entry.kind<15 and gravity_targets.size()-cosmic_total>=INTERACTION_LIMIT-16: continue
		if entry.kind>=15 and cosmic_total>=16: continue
		if entry.get("orbit",false) and orbit_total>=INTERACTION_LIMIT/2: continue
		if entry.get("orbit",false): orbit_total+=1
		if entry.kind>=15:
			cosmic_total+=1
			entry.gravity_velocity=entry.velocity.normalized()*(30000. if entry.kind==15 else 200000.)
		entry.gravity_tracked=true
		entry.gravity_last_time=navigation.time
		gravity_targets.append(entry)
		if entry.get("faint",false): promote_detail(entry)
		cache_layout_record(entry)
		added+=1

func perturbation_acceleration(entry:Dictionary,base:Vector3,offset:Vector3)->Vector3:
	var position:=base+offset
	if entry.kind>=15: return cosmic_tree.acceleration(position,entry.render_id)
	if not entry.get("orbit",false): return gravity_tree.acceleration(position,entry.render_id)
	var parent:Dictionary=entry.orbit_parent
	var center:=physical_position(parent)
	# Parent field is shared by all small orbiters; subtract its acceleration
	# to obtain the tidal field in the parent's frame. The orbiters' own
	# acceleration of the parent is negligible in the test-particle approximation.
	if not parent_field_cache.has(parent.render_id):
		parent_field_cache[parent.render_id]=gravity_tree.acceleration(center,parent.render_id)
	var outside:=gravity_tree.acceleration(position,entry.render_id,parent.render_id)-Vector3(parent_field_cache[parent.render_id])
	# Add the change in the central acceleration caused by the displacement.
	var initial_mass:float=entry.orbit_mu/Physics.G
	var current_mass:=representative_mass(parent)
	var radius:float=parent.diameter_m*.5
	var actual_radius:=radius
	if Stellar.is_star(parent.kind) and parent.get("phase",0)==3: actual_radius=Astro.diameter(Stellar.remnant_kind(parent.kind,parent.slot))*.5
	return outside+GravityTree.sphere_field(position,center,current_mass,actual_radius)-GravityTree.sphere_field(base,center,initial_mass,radius)

func advance_gravity(dt:float):
	if not gravity_active: return
	system_tick+=dt
	if system_tick>=2.:
		system_tick=0.
		update_system_masses()
		if not gravity_targets.is_empty():
			for i in mini(12,gravity_targets.size()):
				capture_cursor=posmod(capture_cursor,gravity_targets.size())
				attempt_orbit(gravity_targets[capture_cursor])
				capture_cursor+=1
	gravity_tick+=dt
	if gravity_tick>=FIELD_INTERVAL or gravity_tree.source_count==0:
		gravity_field_time+=gravity_tick
		gravity_tick=0.
		select_gravity_targets()
		rebuild_gravity_field()
	if gravity_targets.is_empty(): return
	# Spread integration over render frames instead of a single periodic spike.
	for i in mini(INTERACTIONS_PER_FRAME,gravity_targets.size()):
		gravity_cursor=posmod(gravity_cursor,gravity_targets.size())
		var entry:Dictionary=gravity_targets[gravity_cursor]
		gravity_cursor+=1
		if not entry.settled: continue
		var elapsed:=clampf(navigation.time-float(entry.get("gravity_last_time",navigation.time)),0.,.5)
		entry.gravity_last_time=navigation.time
		if elapsed<=0.: continue
		var base:=reference_position(entry)
		var step:=elapsed*(1e12 if entry.kind>=15 else (motion_clock(entry.kind) if entry.kind<=6 else 1.))
		if entry.get("orbit",false):
			var scale:=86400. if entry.orbit_parent.kind>=4 else 30.
			step*=scale
			var radius:float=entry.orbit_initial.length()
			var period:=TAU*sqrt(pow(radius,3.)/float(entry.orbit_mu))
			step=minf(step,period/180.)
		# Kick-drift-kick integration of the perturbation around the analytic orbit.
		var offset:Vector3=entry.gravity_offset
		var velocity:Vector3=entry.gravity_velocity
		var acceleration:=perturbation_acceleration(entry,base,offset)
		velocity+=acceleration*step*.5
		offset+=velocity*step
		velocity+=perturbation_acceleration(entry,base,offset)*step*.5
		if offset.is_finite() and velocity.is_finite():
			entry.gravity_offset=offset
			entry.gravity_velocity=velocity
			cache_layout_record(entry)
		gravity_updates+=1


func render_position(entry:Dictionary)->Vector3:
	# Correct apparent parallax in logarithmically compressed astronomical space.
	return entry.direction*entry.render_depth+viewer_offset*(1.-minf(1.,entry.render_depth/maxf(.25,entry.distance_m)))

func update_gravity_paths(dt:float):
	if not gravity_active or not is_visible_in_tree(): return
	gravity_path_tick+=dt
	if gravity_path_tick<.25: return
	gravity_path_tick=0.
	if not is_instance_valid(gravity_paths):
		gravity_paths=MeshInstance3D.new()
		gravity_paths.mesh=ImmediateMesh.new()
		gravity_paths.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material:=StandardMaterial3D.new()
		material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color=Color(.26,.65,.70,.27)
		material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		gravity_paths.material_override=material
		add_child(gravity_paths)
	var mesh:ImmediateMesh=gravity_paths.mesh
	mesh.clear_surfaces()
	var count:=0
	var visible_orbits:=orbits.duplicate()
	visible_orbits.sort_custom(func(a,b): return a.kind>b.kind)
	for body in visible_orbits:
		if not body.settled: continue
		var parent:Dictionary=body.orbit_parent
		var center:=physical_position(parent)
		var radial:Vector3=body.orbit_initial.normalized()
		var tangent:Vector3=body.orbit_axis.cross(radial).normalized()
		var e:float=body.orbit_eccentricity
		var a:float=body.orbit_initial.length()/(1.-e)
		if GravityTree.distance(center,navigation.position)<a*1.6: continue
		mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
		for i in 65:
			var elapsed:float=(navigation.time-body.orbit_start)*orbit_clock(body)
			var point:Vector3=Physics.elliptical_position(center,body.orbit_initial,body.orbit_axis,body.orbit_mu,elapsed-orbit_period(body)*.30*(1.-float(i)/64.),e)-navigation.position
			var distance:=maxf(.25,GravityTree.distance(point,Vector3.ZERO))
			var depth:=Astro.render_distance(distance)
			mesh.surface_add_vertex(navigation.world_to_ship(point/distance)*depth+viewer_offset*(1.-minf(1.,depth/distance)))
		mesh.surface_end()
		count+=1
		if count>=8: break

func update_projection(entry:Dictionary,move_body:bool):
	var direction:Vector3=entry.origin_direction
	var distance:float=entry.origin_distance
	if distance<100000. or entry.get("orbit",false) or entry.get("gravity_tracked",false) or (inertia_active and entry.kind<=6):
		var world_position:=physical_position(entry)
		var relative:Vector3=world_position-navigation.position
		entry.anchor=world_position
		distance=maxf(.25,GravityTree.distance(relative,Vector3.ZERO))
		direction=relative/distance
		if direction==Vector3.ZERO: direction=entry.origin_direction
		entry.distance_m=distance
		entry.render_depth=Astro.render_distance(distance)
		entry.scale=entry.diameter_m/distance*entry.render_depth
		entry.angular_radius=angular_radius(entry.diameter_m,distance,entry.size_factor)
	entry.direction=navigation.world_to_ship(direction)
	if move_body and is_instance_valid(entry.body):
		entry.body.position=render_position(entry)
		entry.body.quaternion=Quaternion(Vector3.UP,-navigation.heading())*entry.origin_orientation
		if angular_active and entry.kind<=6 and entry.settled: entry.body.quaternion*=Quaternion(Vector3(.4,.8,.2).normalized(),navigation.time*(.13 if entry.kind==0 else .035))
		var visual_size:float=entry.scale*entry.size_factor
		if entry.get("residual_visual",false):
			var remnant_diameter:=Astro.diameter(Stellar.remnant_kind(entry.kind,entry.slot))
			visual_size=maxf(entry.render_depth*.001,remnant_diameter/entry.distance_m*entry.render_depth)
		entry.body.scale=Vector3.ONE*visual_size

func apply_navigation_offset():
	point_material.set_shader_parameter("ship_offset",navigation.position)
	point_material.set_shader_parameter("ship_heading",navigation.heading())
	point_material.set_shader_parameter("viewer_offset",viewer_offset)
	navigation_revision+=1

func restore_navigation(data:Dictionary):
	navigation.restore(data)
	motion_epoch=float(data.get("motion_epoch",navigation.time))
	apply_navigation_offset()

func refresh_navigation_metadata():
	for entry in faint_entries:
		if entry.settled: update_projection(entry,false)

func advance_metadata():
	if faint_entries.is_empty(): return
	# GPU points are exact every frame; CPU positions are needed for map picking
	# and detail selection. Update a bounded slice each frame.
	var count:=mini(300 if close_preview_active else 1800,faint_entries.size())
	for i in count:
		metadata_cursor=posmod(metadata_cursor,faint_entries.size())
		var entry:Dictionary=faint_entries[metadata_cursor]
		if entry.settled: update_projection(entry,false)
		metadata_cursor+=1

func refresh_collision_neighborhood():
	nearby_collisions.clear()
	for entry in collision_entries:
		if not entry.settled: continue
		var radius:float=entry.diameter_m*.5+40.
		if navigation.position.distance_squared_to(entry.anchor)<radius*radius: nearby_collisions.append(entry)


func advance_navigation(dt:float):
	if not navigation_active: return
	collision_tick+=dt
	if collision_tick>=.4 or navigation.time==0.:
		collision_tick=0.
		refresh_collision_neighborhood()
	navigation.advance(dt,nearby_collisions)
	advance_gravity(dt)
	update_gravity_paths(dt)
	advance_metadata()
	point_material.set_shader_parameter("ship_offset",navigation.position)
	point_material.set_shader_parameter("ship_heading",navigation.heading())
	point_material.set_shader_parameter("viewer_offset",viewer_offset)
	point_material.set_shader_parameter("motion_time",navigation.time if inertia_active else 0.)
	point_material.set_shader_parameter("motion_epoch",motion_epoch)
	var visible:=is_visible_in_tree()
	if visible:
		for entry in detailed_sky: update_projection(entry,entry.settled)
	else:
		for entry in flights: update_projection(entry,false)
		for entry in auto_flights: update_projection(entry,false)
	navigation_tick+=dt
	if navigation_tick>.3:
		navigation_tick=0.
		if not visible:
			for entry in detailed_sky: update_projection(entry,false)
		navigation_revision+=1

func apply_stellar_phase(entry:Dictionary,animate:=false):
	if entry.phase==3:
		if entry.get("gravity_tracked",false) and is_instance_valid(entry.body):
			if not entry.get("residual_visual",false):
				entry.body.queue_free()
				entry.body=create_model(Stellar.remnant_kind(entry.kind,entry.slot),false,false,entry.slot)
				entry.residual_visual=true
				add_child(entry.body)
				update_projection(entry,true)
		elif not entry.get("faint",false): add_faint(entry)
		faint_dirty=true
		return
	if is_instance_valid(entry.body) and entry.body.get_child_count()>0:
		var body:Node3D=entry.body
		if animate:
			var start:float=body.get_child(0).material_override.get_shader_parameter("phase")
			body.create_tween().tween_method(func(value:float): set_stellar_parameter(body,"phase",value),start,float(entry.phase),4.)
		else: set_stellar_parameter(body,"phase",float(entry.phase))
	if entry.get("faint",false): faint_dirty=true

func update_stars(dt:float):
	stellar_tick+=dt
	if stellar_tick<1.: return
	var step:=stellar_tick
	stellar_tick=0.
	for entry in stellar_entries:
		if not entry_visible(entry) or entry.phase>=3: continue
		var previous:int=entry.phase
		entry.stellar_age+=step
		cache_layout_record(entry)
		entry.phase=Stellar.stage(entry.kind,entry.stellar_age)
		if previous!=entry.phase:
			stellar_revision+=1
			apply_stellar_phase(entry,true)
			for phase in range(previous+1,entry.phase+1):
				stellar_events.append({"kind":entry.kind,"phase":phase})

# Tout le ciel partage une même lumière. Elle vient d'un astre lointain au début,
# puis de l'étoile du joueur qui paraît la plus brillante depuis l'Arche.
const FAR_SUN:=Vector3(-.80,.52,.30)
const LUMINOSITY=[.0017,.5,1.,120000.,.05,.0]
var sun_direction:=FAR_SUN.normalized()
var sun_color:=Color(1.,.96,.90)
var sun_target:=FAR_SUN.normalized()
var sun_target_color:=Color(1.,.96,.90)
var sun_tick:=1.
func update_sunlight(dt:float):
	sun_tick+=dt
	if sun_tick>=1.5:
		sun_tick=0.
		var brightest:=0.
		sun_target=FAR_SUN.normalized()
		sun_target_color=Color(1.,.96,.90)
		for i in mini(stellar_entries.size(),240):
			var star:Dictionary=stellar_entries[i]
			if not star.settled or star.phase>=3 or not entry_visible(star): continue
			var ratio:float=float(star.distance_m)/1.0e11
			var apparent:float=LUMINOSITY[star.kind-7]/maxf(ratio*ratio,1.0e-20)
			if apparent>brightest:
				brightest=apparent
				sun_target=star.origin_direction
				# Teinte adoucie : les couleurs propres des mondes doivent rester lisibles.
				sun_target_color=Color(1.,.98,.95).lerp(Variety.PLASMA[star.kind-7],.22)
	var blend:=1.-exp(-dt*1.6)
	if sun_direction.dot(sun_target)>-.995: sun_direction=sun_direction.slerp(sun_target,blend).normalized()
	else: sun_direction=sun_target
	sun_color=sun_color.lerp(sun_target_color,blend)
	RenderingServer.global_shader_parameter_set("celestial_sun",navigation.world_to_ship(sun_direction))
	RenderingServer.global_shader_parameter_set("celestial_sun_color",Vector3(sun_color.r,sun_color.g,sun_color.b))

func _process(dt):
	advance_navigation(dt)
	update_sunlight(dt)
	update_auto_traffic(dt)
	update_stars(dt)
	var settled:Array=[]
	for obj in flights:
		obj.age += dt
		var t:float=obj.age
		if t>obj.duration and obj.body.visible and not is_instance_valid(obj.trail) and not is_instance_valid(obj.payload) and not is_instance_valid(obj.portal):
			# Settled bodies are permanent, and require no trajectory updates.
			if not obj.body.position.is_equal_approx(render_position(obj)):
				obj.body.position=render_position(obj)
			obj.settled=true
			catalogue_revision+=1
			update_projection(obj,true)
			if not merge_if_full(obj):
				if obj.scale*obj.size_factor/obj.render_depth<.012 and not obj.get("faint",false): add_faint(obj)
				if not obj.population_sample and not obj.expanded: queue_population(obj)
			settled.append(obj)
			continue
		if t<FIRE_TIME:
			update_payload_in_rail(obj,t)
			continue
		if obj.direct:
			obj.body.show()
			obj.body.position=trajectory(obj,t)
			obj.body.rotate_x(dt*(2.5 if t<FLIGHT_END else .08))
		elif t<FLIGHT_END:
			if is_instance_valid(obj.payload):
				obj.payload.show()
				obj.payload.scale=Vector3.ONE*.46*(1.-.7*smoothstep(FLIGHT_END-.16,FLIGHT_END,t))
				obj.payload.position=trajectory(obj,t)
				obj.payload.rotate_x(dt*2.8)
		else:
			if is_instance_valid(obj.payload): obj.payload.hide()
			# Physical scale is applied at astronomical distance, never to the compact payload.
			obj.body.position=render_position(obj)
			obj.body.scale=Vector3.ONE*obj.scale*obj.size_factor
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
	expand_populations(48)
	detail_tick+=dt
	if detail_tick>=.75 and navigation_active and is_visible_in_tree():
		detail_tick=0.
		rebalance_details()
		if gravity_active and orbits.size()<168:
			for entry in detailed_sky: attempt_orbit(entry)
	faint_tick+=dt
	if faint_tick>=.18 and is_visible_in_tree():
		faint_tick=0.
		update_faint()

func inspect_at(point:Vector2,camera:Camera3D) -> Dictionary:
	refresh_navigation_metadata()
	var selected := {}
	var best := INF
	var focal := 440./tan(deg_to_rad(camera.fov*.5))
	for obj in objects:
		if not entry_visible(obj): continue
		var location:Vector3=render_position(obj) if obj.get("faint",false) else obj.body.global_position
		var relative:Vector3 = camera.global_basis.inverse()*(location-camera.global_position)
		if relative.z>=-.05: continue
		var center := Vector2(720.+relative.x*focal/-relative.z,440.-relative.y*focal/-relative.z)
		var radius:float = obj.scale*obj.size_factor*.5*focal/-relative.z
		var separation:=point.distance_to(center)
		if separation<=maxf(6.,radius) and separation<best:
			selected=obj
			best=separation
	return selected
