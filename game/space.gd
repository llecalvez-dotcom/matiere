extends Node3D
const C = preload("campaign.gd")
const STATION_IDS = [0,1,2,3,4,5,6]
const ANGLES = [51.,102.,154.,-154.,-102.,-51.,180.]
const NAMES = ["MATIÈRE","COLLECTEUR","AUTOMATES","BIG BANG","ARCHIVES","FONDERIE","LABORATOIRE"]
const PAPER = "e9e9e5"
const SHELL = "d6d9d9"
const STEEL = "a2aab0"
const DARK = "c1c6c8"
const INK = "f1f3f3"
const AMBER = "ed9031"
const CYAN = "#8ad7d8"
const GOLD = "#ffb05a"
var mats := {}
var boxes := {}
var machines := {}
var station_ghosts:Dictionary={}
var ghost_originals:Dictionary={}
var ghost_material:StandardMaterial3D
var station_animations:Dictionary={}
var camera := Camera3D.new()
var rocks := preload("rocks.gd").new()
var assembly := preload("assembly.gd").new()
var launcher := preload("launcher.gd").new()
var prologue := MeshInstance3D.new()
var light := OmniLight3D.new()
var observing:=false
var observation_zoom:=1.
var yaw := 0.
var pitch := -7.
var clock := 0.
var pulse := 0.
var burst := 0.
var focus := -1
var target: Variant = null
var font := SystemFont.new()
var atom: MeshInstance3D
var core: Node3D
var click_icons:Array[Node3D]=[]
var auto_icons:Array[Node3D]=[]
var factory_cells:Array[MeshInstance3D]=[]
var factory_active:Array[bool]=[]
var auto_mounts:Array[Node3D]=[]
var auto_port_lights:Array[MeshInstance3D]=[]
var main_light: DirectionalLight3D

func _ready():
	font.font_names = PackedStringArray(["Avenir Next","Helvetica Neue","Arial"])
	font.font_weight = 650
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fffdf7")
	env.ambient_light_energy = .49
	camera.environment = env
	camera.fov = 66
	camera.near = .06
	add_child(camera)
	add_child(rocks)
	var screen := QuadMesh.new()
	screen.size = Vector2(80,40)
	prologue.mesh = screen
	prologue.position.z = -20
	var shader := ShaderMaterial.new()
	shader.shader = preload("passage.gdshader")
	shader.set_shader_parameter("galaxy",preload("res://ngc1232.jpg"))
	prologue.material_override = shader
	prologue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(prologue)
	prologue.visible = false
	main_light = DirectionalLight3D.new()
	main_light.rotation_degrees = Vector3(-53,-32,0)
	main_light.light_color = Color("fff3e3")
	main_light.light_energy = .48
	add_child(main_light)
	lamp(self,Vector3(0,1.15,.28),"fffdfa",.9,5.9)
	lamp(self,Vector3(0,-.55,-2.62),"e4f6f7",.15,3.8)
	add_child(light)
	light.position = Vector3(0,.29,-1.47)
	light.omni_range = 5.
	light.light_energy = 0
	hull()
	build_auto_ports()
	add_child(launcher)
	for i in STATION_IDS: station(i)
	for child in get_children():
		if child!=rocks and child!=prologue and child!=camera:
			cabin_layer(child)
	update_camera()

func cabin_layer(node:Node):
	if node is VisualInstance3D: node.layers=2
	for child in node.get_children(): cabin_layer(child)

func lamp(parent,pos,color,energy,radius):
	var source := OmniLight3D.new()
	parent.add_child(source)
	source.position = pos
	source.omni_range = radius
	source.light_color = Color(color)
	source.light_energy = energy
	return source

func material(key:String) -> StandardMaterial3D:
	if mats.has(key): return mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(key)
	m.roughness = .49 if key==PAPER else .68
	if key==INK: m.metallic_specular = .03
	if key==PAPER: m.roughness=.78
	m.metallic = .44 if key in [STEEL,DARK] else .06
	if key.begins_with("#"):
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mats[key]=m
	return m

func part(parent:Node3D,mesh:Mesh,pos:Vector3,color:String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material(color)
	parent.add_child(node)
	node.position = pos
	return node

# Bevels keep the same physical width on all edges, even on thin enclosures.
func casing(size:Vector3,bevel:float) -> Mesh:
	var key := Vector4(size.x,size.y,size.z,bevel)
	if boxes.has(key): return boxes[key]
	var half := size*.5
	var b := minf(half[half.min_axis_index()]*.98,bevel)
	var inner := half-Vector3.ONE*b
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis in 3:
		var u := (axis+1)%3
		var v := (axis+2)%3
		for side in [-1,1]:
			var us := [-half[u],-inner[u]-b*.414,-inner[u],inner[u],inner[u]+b*.414,half[u]]
			var vs := [-half[v],-inner[v]-b*.414,-inner[v],inner[v],inner[v]+b*.414,half[v]]
			for i in 5:
				for j in 5:
					for k in [0,2,1,1,2,3]:
						var p := Vector3.ZERO
						p[axis] = half[axis]*side
						p[u] = us[i+k%2]*side
						p[v] = vs[j+(1 if k>1 else 0)]
						var inside := p.clamp(-inner,inner)
						var n := (p-inside).normalized()
						surface.set_normal(n)
						surface.add_vertex(inside+n*b)
	surface.index()
	boxes[key] = surface.commit()
	return boxes[key]

func box(parent,pos,size,color,b:=.022):
	return part(parent,casing(size,b),pos,color)

func drum(parent,y,r,h,color,top:float=-1.) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r if top<0 else top
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 64
	return part(parent,m,Vector3(0,y,0),color)

func ball(parent,pos,r,color):
	var m := SphereMesh.new()
	m.height = 2*r
	m.radius = r
	return part(parent,m,pos,color)

func hoop(parent,y,r,t,color) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = r-t
	m.outer_radius = r+t
	m.rings = 80
	m.ring_segments = 10
	return part(parent,m,Vector3(0,y,0),color)

func print_on(parent,pos,words,height,color,weight:=1.) -> Label3D:
	var l := Label3D.new()
	l.font = font
	l.font_size = 70
	l.pixel_size = height/70.
	l.modulate = Color(color)
	l.outline_size = 0
	l.text = words
	parent.add_child(l)
	l.position = pos
	l.scale.x = weight
	return l

func pivot(parent,angle,distance):
	var node := Node3D.new()
	parent.add_child(node)
	node.rotation.y = -deg_to_rad(angle)
	node.position = -node.basis.z*distance
	return node

# The panoramic opening follows two curved seals that meet the rear bulkhead.
func lip(r:float,y:float,h:float,depth:float,col:String,sign_y:float):
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := []
	for i in 361:
		var angle := deg_to_rad(-180.+i)
		var dy := sign_y*.075*cos(angle*6.)
		var direction := Vector3(sin(angle),0,-cos(angle))
		var vs := [direction*r+Vector3.UP*(y+dy),direction*(r+depth)+Vector3.UP*(y+dy),
			direction*(r+depth)+Vector3.UP*(y+dy+h),direction*r+Vector3.UP*(y+dy+h)]
		if i>0:
			for j in 4:
				var k := (j+1)%4
				for p in [prev[j],prev[k],vs[j],vs[j],prev[k],vs[k]]: st.add_vertex(p)
		prev = vs
	st.generate_normals()
	var node := part(self,st.commit(),Vector3.ZERO,col)
	node.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED

func hull():
	drum(self,-1.62,3.8,.22,"b6b9b8")
	drum(self,1.9,3.8,.18,PAPER)
	# Two continuous white curves frame the opening.
	lip(2.94,-1.38,.42,.67,PAPER,1.)
	lip(3.05,-.954,.026,.29,STEEL,1.)
	lip(3.0,1.15,.66,.55,PAPER,-1.)
	lip(3.04,1.109,.032,.29,STEEL,-1.)
	hoop(self,1.59,2.52,.045,"#f8fafc")
	for i in 6:
		var post = pivot(self,81.+i*60.,3.12)
		box(post,Vector3(0,.05,0),Vector3(.12,3.25,.18),PAPER,.04)

func station(i:int):
	var base = pivot(self,ANGLES[i],2.22)
	var accent := CYAN
	if i==3:
		accent="#d24c40"
	var reach:=.35 if i in [3,6] else 1.
	base.scale=Vector3(reach,1.,reach)
	drum(base,-1.38,.53,.44,PAPER,.48)
	drum(base,-.84,.47,.68,PAPER,.48)
	drum(base,-.43,.57,.18,PAPER,.57)
	var ring := hoop(base,-.322,.48,.012,accent)
	var console := Node3D.new()
	base.add_child(console)
	console.position = Vector3(0,-.606,.516)
	console.rotation.x = -.35
	box(console,Vector3.ZERO,Vector3(.99,.44,.17),PAPER,.07)
	box(console,Vector3(0,0,.077),Vector3(.89,.35,.03),INK,.013)
	print_on(console,Vector3(0,.063,.099),NAMES[i],.065,"34464c")
	var caption := print_on(console,Vector3(0,-.063,.100),"",.049,"167983")
	var motor := Node3D.new()
	base.add_child(motor)
	motor.position.y = .155
	var reflector = lamp(base,Vector3(0,.13,.24),"f5fbff",.17,1.43)
	machines[i]={"caption":caption,"lit":ring,"rotor":motor,"lamp":reflector,"color":accent,"active":true,"base":base}
	match i:
		0:
			core = motor
			atom = ball(motor,Vector3.ZERO,.14,"#dbeaec")
			var track := hoop(motor,0,.34,.009,accent)
			track.rotation = Vector3(.73,0,.56)
			ball(track,Vector3(.34,0,0),.035,"#dbeaec")
			for j in 3:
				var ring_layer:=hoop(motor,0.,.39+j*.048,.008,CYAN)
				ring_layer.rotation=Vector3(.75+j*.49,.3+j*.9,.4+j*.48)
				ball(ring_layer,Vector3(.39+j*.048,0,0),.028,"#e8ffff")
				ring_layer.hide()
				click_icons.append(ring_layer)
		1:
			drum(motor,0,.28,.67,PAPER)
			drum(motor,.0,.291,.12,STEEL)
			drum(motor,.35,.25,.07,accent)
			for j in 5:
				var tier:=Node3D.new()
				motor.add_child(tier)
				tier.position.y=-.24+j*.118
				hoop(tier,0.,.303,.019,CYAN)
				for k in 3:
					var angle:=k*TAU/3.+j*.3
					ball(tier,Vector3(cos(angle)*.329,0.,sin(angle)*.329),.022,"#e9ffff")
				tier.hide()
				auto_icons.append(tier)
		2:
			box(motor,Vector3(0,.01,0),Vector3(.85,.67,.40),STEEL,.045)
			box(motor,Vector3(0,.01,.211),Vector3(.78,.60,.035),"526774",.024)
			for index in 18:
				var x:=float(index%6)*.112-.28
				var y:=float(floori(index/6.))* .18-.17
				box(motor,Vector3(x,y,.247),Vector3(.085,.135,.045),PAPER,.018)
				factory_cells.append(ball(motor,Vector3(x,y,.28),.026,"#829399"))
				factory_active.append(false)
		3:
			box(motor,Vector3(0,-.27,0),Vector3(1.02,.075,.52),"526774",.04)
			drum(motor,0.,.26,.32,"#ba211c")
			ball(motor,Vector3(0,.15,0),.28,"#ff3029")
		4:
			# Physical open book on the pedestal.
			var covers:=Node3D.new()
			motor.add_child(covers)
			for side in [-1,1]:
				var leaf:=Node3D.new()
				covers.add_child(leaf)
				leaf.position.x=side*.205
				leaf.rotation.z=side*-.22
				box(leaf,Vector3(0,0,0),Vector3(.425,.075,.53),"496970",.018)
				box(leaf,Vector3(0,.044,0),Vector3(.398,.073,.50),"f2eee1",.016)
				box(leaf,Vector3(0,.090,0),Vector3(.382,.010,.48),"faf7ee",.008)
				for line in 4:
					box(leaf,Vector3(.026,.098,-.14+line*.071),Vector3(.265,.003,.012),"839a9b",.003)
			box(covers,Vector3(0,.045,0),Vector3(.035,.07,.53),"405e63",.006)

		5:
			hoop(base,-.25,.43,.018,STEEL)
			motor.add_child(assembly)

		6:
			box(motor,Vector3.ZERO,Vector3(.9,.48,.7),STEEL,.045)
			ball(motor,Vector3(0,.27,0),.2,CYAN)

func animate_station(id:int):
	var base:Node3D=machines[id].base
	if station_animations.has(id):
		station_animations[id].effect.queue_free()
		station_animations.erase(id)
		base.show()
	var copy:=Node3D.new()
	for child in base.find_children("*","MeshInstance3D",true,false):
		if not child.visible or assembly.is_ancestor_of(child) or child.mesh==null: continue
		var part_copy:=MeshInstance3D.new()
		part_copy.mesh=child.mesh
		var original:Material=ghost_originals.get(child.get_instance_id(),child.material_override)
		if original!=null: part_copy.material_override=original.duplicate()
		part_copy.transform=base.global_transform.affine_inverse()*child.global_transform
		copy.add_child(part_copy)
	var bounds:=rocks.mesh_bounds(copy)
	var extent:=maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
	if extent<=.01:
		copy.free()
		return
	for piece in copy.get_children():
		piece.position=(piece.position-bounds.get_center())/extent
		piece.scale/=extent
	var effect=preload("assembly.gd").new()
	effect.surface_count=3200
	effect.flux_count=280
	add_child(effect)
	effect.transform=base.transform*Transform3D(Basis.from_scale(Vector3.ONE*extent/effect.LAB_DIAMETER),bounds.get_center())
	effect.begin(32+id,copy,rocks)
	cabin_layer(effect)
	base.hide()
	station_animations[id]={"effect":effect,"remaining":3.2}

func advance_station_animations(dt:float):
	var completed:Array=[]
	for id in station_animations:
		var item:Dictionary=station_animations[id]
		item.remaining=maxf(0.,float(item.remaining)-dt)
		item.effect.step(dt,item.remaining,3.2)
		if item.remaining<=0.:
			item.effect.queue_free()
			machines[id].base.show()
			completed.append(id)
	for id in completed: station_animations.erase(id)

func update_unlocks(state):
	if ghost_material==null:
		ghost_material=StandardMaterial3D.new()
		ghost_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		ghost_material.albedo_color=Color(.63,.86,.87,.28)
		ghost_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	for pair in [[1,"collector"],[2,"automates"],[4,"archives"],[5,"foundry"]]:
		var id:int=pair[0]
		var known:bool=state.known_collector>0 if id==1 else state.researched.has(pair[1])
		var base:Node3D=machines[id].base
		base.visible=known and not station_animations.has(id)
		var ghost:bool=known and not state.built.has(pair[1])
		if station_ghosts.get(id,null)!=ghost:
			station_ghosts[id]=ghost
			for child in base.find_children("*","MeshInstance3D",true,false):
				var node_id:int=child.get_instance_id()
				if ghost:
					ghost_originals[node_id]=child.material_override
					child.material_override=ghost_material
				elif ghost_originals.has(node_id):
					child.material_override=ghost_originals[node_id]
					ghost_originals.erase(node_id)
	machines[3].base.visible=state.big_bang_discovered

func update_research_icons(click_rank:int,auto_rank:int):
	for i in click_icons.size(): click_icons[i].visible=i<click_rank
	for i in auto_icons.size(): auto_icons[i].visible=i<auto_rank

func build_auto_ports():
	for i in rocks.AUTO_PORT_COUNT:
		var mount:=Node3D.new()
		add_child(mount)
		mount.position=rocks.port_position(i)-rocks.port_direction(i)*.19
		mount.quaternion=Quaternion(Vector3.UP,rocks.port_direction(i))
		hoop(mount,-.04,.135,.020,STEEL)
		hoop(mount,.035,.114,.017,PAPER)
		auto_port_lights.append(hoop(mount,.07,.084,.012,"#427a81"))
		mount.hide()
		auto_mounts.append(mount)

func update_factories(ranks:Array,enabled:Array):
	var installed:=false
	for rank in ranks:
		if rank>0: installed=true
	for mount in auto_mounts: mount.visible=installed
	for i in factory_cells.size():
		factory_active[i]=enabled[i]
		var color:=CYAN if enabled[i] else (GOLD if ranks[i]>0 else "#829399")
		factory_cells[i].material_override=material(color)

func launch_body(kind:int,sound_enabled:bool,quantity:String="1")->Dictionary:
	var plan:=rocks.named_salvo(kind,quantity)
	var delay:=launcher.delay_for_next_batch()
	var interval:=clampf(5.5/maxf(1.,plan.size()-1.),.065,launcher.SHOT_INTERVAL)
	var entries:Array=[]
	for i in plan.size():
		entries.append(rocks.launch(kind,true,plan[i],delay+i*interval))
	launcher.fire_salvo(entries,sound_enabled)
	return entries[0]

func update_fabrication(kind:int,remaining:float,total:float,dt:float):
	if kind<0:
		if assembly.kind>=0: assembly.clear()
		return
	if assembly.kind!=kind:
		assembly.begin(kind,rocks.create_model(kind,true),rocks)
	assembly.step(dt,remaining,total)
	if observing: cabin_layer(assembly)

func update_camera():
	camera.rotation_degrees = Vector3(pitch,-yaw,0)

func turn(dx:float,dy:float):
	target = null
	yaw = wrapf(yaw+dx,-180.,180.)
	pitch = clampf(pitch+dy,-89.,89.) if observing else clampf(pitch+dy,-35.,31.)
	update_camera()

func set_observation(active:bool):
	observing=active
	camera.cull_mask=1 if active else 3
	observation_zoom=1.
	target=null
	yaw=0.
	pitch=0. if active else -7.
	update_camera()

func focus_observation(direction:Vector3):
	target=null
	yaw=rad_to_deg(atan2(direction.x,-direction.z))
	pitch=rad_to_deg(asin(direction.y))
	update_camera()

func zoom_observation(multiplier:float):
	observation_zoom=clampf(observation_zoom*multiplier,1.,64.)

func face_station(id:int):
	target = 0. if id<0 else ANGLES[id]

func hit(point:Vector2) -> int:
	# Projection through a fixed logical canvas. Intersect each console's local volume.
	var xy := (point-Vector2(720,440))*tan(deg_to_rad(camera.fov*.5))/440.
	var ray := camera.basis*Vector3(xy.x,-xy.y,-1.)
	for i in STATION_IDS:
		if not machines[i].base.visible: continue
		var local := ray.rotated(Vector3.UP,deg_to_rad(ANGLES[i]))
		if local.z>=0: continue
		var p := local*(-2.22/local.z)
		var control := local*(-1.64/local.z)
		if (absf(p.x)<.65 and p.y>=-.48 and p.y<.72) or (absf(control.x)<.62 and control.y>=-1.11 and control.y<=-.263):
			return i
	return -1

func cinema(t:float):
	prologue.visible = t>=0
	rocks.visible = t<0
	rocks.navigation_active=t<0
	if t>=0 and not launcher.current.is_empty(): launcher.stop_fire()
	if t<0:
		light.light_energy = 0
		return
	prologue.material_override.set_shader_parameter("seconds",t)
	var breach := smoothstep(9.,12.,t)
	light.light_color = Color("ff6322").lerp(Color("65ffff"),breach)
	light.light_energy = (.35+.3*sin(t*4.))*smoothstep(1.,4.,t)+breach*3.5
	light.light_energy *= 1.-smoothstep(16.3,17.4,t)
	pitch = lerpf(-3.,-7.,smoothstep(16.,19.,t))
	yaw = 0.
	update_camera()

func explode():
	launcher.stop_fire()
	rocks.clear_all()
	burst = 1.
	face_station(-1)

func _process(dt):
	advance_station_animations(dt)
	clock += dt
	var fabrication_in_view := assembly.kind>=0 and absf(wrapf(yaw-ANGLES[5],-180.,180.))<20.
	var field_of_view := 51.5 if fabrication_in_view else 66.
	if observing: field_of_view=rad_to_deg(2.*atan(tan(deg_to_rad(33.))/observation_zoom))
	camera.fov=lerpf(camera.fov,field_of_view,1.-exp(-dt*5.))
	if target!=null:
		var diff := wrapf(float(target)-yaw,-180.,180.)
		var factor := 1.-exp(-dt*9.)
		yaw = wrapf(yaw+diff*factor,-180.,180.)
		pitch = lerpf(pitch,-7.,factor)
		if absf(diff)<.03 and absf(pitch+7.)<.03: target = null
		update_camera()
	update_camera()
	if not observing and not launcher.current.is_empty():
		var recoil_time:float=launcher.current.age-launcher.FIRE_TIME
		if recoil_time>=0. and recoil_time<.55:
			var recoil:=exp(-recoil_time*10.)*sin(recoil_time*29.)
			camera.rotation_degrees += Vector3(recoil*1.32,recoil*.13,recoil*.20)
	for i in STATION_IDS:
		var m = machines[i]
		var energy := 1. if m.active else .21
		if i not in [2,3]: m.rotor.rotate_y(dt*energy*(.31 if i!=0 else .7))
		m.rotor.position.y = .155+sin(clock*1.6+i)*.027
		if not station_ghosts.get(i,false): m.lit.material_override = material("#ffffff" if focus==i else (m.color if m.active else STEEL))
		m.lamp.light_energy = (.13+.04*sin(clock*2.7))*energy+(.16 if i==focus else .0)
	for i in auto_port_lights.size():
		var intensity:float=rocks.port_activity[i]
		auto_port_lights[i].material_override=material("#e2ffff" if intensity>.28 else CYAN if intensity>0. else "#427a81")
		auto_port_lights[i].scale=Vector3.ONE*(1.+intensity*.15)
	for i in factory_cells.size():
		var energy:=1.+.22*sin(clock*5.+i*.65) if factory_active[i] else 1.
		factory_cells[i].scale=Vector3.ONE*energy
	pulse = maxf(0,pulse-dt*3.)
	core.scale = Vector3.ONE*(1.+pulse*.12)
	atom.scale = Vector3.ONE*(.93+.055*sin(clock*3.)+pulse*.26)
	if burst>0.:
		burst = maxf(0.,burst-dt*.72)
		light.light_color = Color("89fffc")
		light.light_energy = burst*9.
