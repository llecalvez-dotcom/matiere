extends Node3D
const CABIN_RADIUS=3.25
const POLE_OFFSET=4.35
const POLE_HOME=Vector3(-4.35,0,0)
const POLE_INDUSTRY=Vector3(4.35,0,0)
const STATION_RADIUS=2.30
const LAB_RADIUS=2.42
const WALK_RADIUS=1.65
const DESK_RADIUS=.38
const C = preload("campaign.gd")
const STATION_IDS = [0,1,2,3,4,5,6]
const ANGLES = [-45.,-105.,45.,0.,105.,180.,180.]
const NAMES = ["MATIÈRE","COLLECTEUR","AUTOMATES","BIG BANG","ATLAS","FONDERIE","LABORATOIRE"]
const PAPER = "eeede7"
const SHELL = "dcddd7"
const STEEL = "9aa099"
const DARK = "8a918b"
const INK = "f1f3f3"
const GLOW = "#fbf7ea" # Lumière chaude : filets, appliques, états actifs.
var mats := {}
var boxes := {}
var machines := {}
var station_ghosts:Dictionary={}
var ghost_originals:Dictionary={}
var ghost_material:StandardMaterial3D
var ghost_screen:StandardMaterial3D
var station_animations:Dictionary={}
var lab_lamp:OmniLight3D
var lab_lamp_on:=true
var lab_glass:MeshInstance3D
var lab_switch:MeshInstance3D
var camera := Camera3D.new()
var rocks := preload("rocks.gd").new()
var assembly := preload("assembly.gd").new()
var launcher := preload("launcher.gd").new()
var prologue := MeshInstance3D.new()
var light := OmniLight3D.new()
const WALK_SPEED:=2.15
const SPRINT_SPEED:=4.3
const JUMP_SPEED:=2.9 # Environ 43 cm : la tête reste sous le plafond du corridor.
const GRAVITY:=9.81
var player_position:=POLE_HOME
var pace:=WALK_SPEED
var sprinting:=false
var walked:=false
var lift:=0. # Hauteur du saut, hors sauvegarde.
var lift_speed:=0.
var airborne:=false
var landing:=0.
const SEAT_RADIUS:=2.20
const SEAT_EYE:=-.30 # Yeux d'une personne assise, environ 1,20 m du sol.
const BENCH:=70 # Identifiant de la banquette pour hit().
const LEVER:=71 # Poste de manœuvre.
const BREACH:=72 # Fissure de la coque.
const BADGE:=100 # Médaillons des rencontres : BADGE + famille.
var seated:=false
var seat:=Vector3.ZERO
var stride:=0. # Allure d'un trajet guidé.
var seat_blend:=0.
var target_pitch:=-7.
var industry_open:=false
var industry_shell:Node3D
var gate:Node3D
var shell=preload("hull.gd").new()
var works:=preload("machines.gd").new()
var transit:Array=[]
var travel_station:=-1
var observing:=false
var observation_zoom:=1.
var loupe:=1. # Grossissement à l'œil nu, dans l'Arche.
var yaw := 0.
var pitch := -7.
var clock := 0.
var pulse := 0.
var burst := 0.
var focus := -1
var target: Variant = null
var font:Font = preload("interface.gd").type(true)
var atom: MeshInstance3D
var core: Node3D
var click_icons:Array[Node3D]=[]
var auto_icons:Array[Node3D]=[]
var tremor:=0. # Secousse douce, de 0 à 1.
var jolt:=0.   # Choc sur la coque : bref et sec.
var lean:=0.   # Roulis pendant une esquive, en degrés.
var alert_level:=0.
var threats:Node3D
var levers:Array=[]
var nozzles:=preload("nozzles.gd").new()
var main_light: DirectionalLight3D
var event_light:DirectionalLight3D # Éclair d’une supernova, à travers les vitres.

func _ready():
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(MOODS[0][0])
	env.ambient_light_energy = MOODS[0][1]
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
	event_light=DirectionalLight3D.new()
	event_light.light_color=Color("dbe9ff")
	event_light.shadow_enabled=false
	event_light.hide()
	add_child(event_light)
	main_light = DirectionalLight3D.new()
	main_light.rotation_degrees = Vector3(-53,-32,0)
	main_light.light_color = Color("fff3e3")
	main_light.light_energy = MOODS[0][2]
	add_child(main_light)
	# Au milieu du corridor, assez bas pour ne pas brûler son plafond : les rampes
	# doivent en rester le point le plus clair.
	lamp(self,Vector3(0,.42,.28),"fffdfa",.74,8.5)
	lamp(self,Vector3(0,-.55,-2.62),"e4f6f7",.15,3.8)
	add_child(light)
	light.position = Vector3(0,.29,-1.47)
	light.omni_range = 5.
	light.light_energy = 0
	add_child(shell)
	hull()
	works.space=self
	build_levers()
	build_auto_ports()
	add_child(launcher)
	for i in STATION_IDS: station(i)
	build_glows()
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

func material(key:String) -> Material:
	if mats.has(key): return mats[key]
	if key.begins_with("@"):
		mats[key]=works.finish(key)
		return mats[key]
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
	shell.build(self)
	industry_shell=shell.industry
	gate=shell.gate
	gate.visible=true

func station_pole(id:int)->Vector3:
	return POLE_INDUSTRY if id in [2,4,5] else (Vector3.ZERO if id==3 else POLE_HOME)

func position_station(id:int,base:Node3D):
	base.position+=station_pole(id)
	if id==3: base.position=BUZZER

func station(i:int):
	if i==6:
		build_laboratory()
		return
	var base = pivot(self,ANGLES[i],STATION_RADIUS)
	position_station(i,base)
	machines[i]=works.build(i,base,"#d24c40" if i==3 else GLOW)

func build_laboratory():
	var base=pivot(self,ANGLES[6],LAB_RADIUS)
	position_station(6,base)
	# Un grand plan de travail en chêne sur deux joues blanches, et un dossier bas.
	box(base,Vector3(0,-.75,.185),Vector3(1.48,.060,.91),"@chene",.028)
	for x in [-.62,.62]: box(base,Vector3(x,-1.14,.16),Vector3(.10,.72,.70),"@gres",.04)
	works.slab(base,Vector3(0,-.395,-.13),Vector2(1.42,.69),.05,.075,"@email") # Posé sur le plan de travail.
	print_on(base,Vector3(0,-.125,-.10),"LABORATOIRE",.046,"3f4b44")
	var caption=print_on(base,Vector3(0,-.180,-.10),"PLANS ET RECHERCHES",.026,"7d8a82")
	# Microscope : un vrai instrument articulé et sa lame.
	var scope=Node3D.new()
	base.add_child(scope)
	scope.position=Vector3(.622,-.702,.008)
	scope.scale=Vector3.ONE*.72
	box(scope,Vector3(0,.0,0),Vector3(.28,.045,.30),"@gres",.022)
	box(scope,Vector3(.07,.20,-.06),Vector3(.08,.33,.11),"@gres",.03)
	var tube=drum(scope,.35,.044,.23,"@satin")
	tube.rotation.x=.38
	ball(scope,Vector3(0,.235,.052),.030,"@satin")
	box(scope,Vector3(0,.12,.02),Vector3(.18,.020,.15),"@satin",.008)
	lab_glass=box(scope,Vector3(0,.14,.035),Vector3(.15,.009,.08),GLOW,.003)
	# Petite lampe, avec son propre interrupteur.
	box(base,Vector3(-.65,-.706,.03),Vector3(.14,.030,.15),"@gres",.014)
	lab_switch=box(base,Vector3(-.65,-.688,.05),Vector3(.050,.012,.050),GLOW,.005)
	box(base,Vector3(-.68,-.355,-.02),Vector3(.022,.73,.022),"@satin",.009)
	var light_shape=box(base,Vector3(-.62,.02,.03),Vector3(.20,.034,.10),GLOW,.015)
	lab_lamp=lamp(base,Vector3(-.50,-.03,.10),"fffae5",.34,1.35)
	papers=preload("paperwork.gd").new()
	base.add_child(papers)
	papers.build(self)
	var rotor=Node3D.new()
	base.add_child(rotor)
	machines[6]={"caption":caption,"lit":light_shape,"rotor":rotor,"lamp":lab_lamp,"color":GLOW,"active":true,"base":base}

# ---- Se pencher sur le bureau ----
var papers:Node3D
var desk_goal:=0.   # 1 : le joueur est penché sur le bureau.
var desk_blend:=0.
var study_load:=0. # 0 : rien à l'étude ; sinon avancement de la première étude.
const DESK_EYE:=Vector3(0.,.05,.83)
const DESK_AIM:=Vector3(0.,-.675,.262)
const DESK_FOV:=50.

func leaning()->bool: return desk_goal>.5

func lean_over(wanted:bool):
	desk_goal=1. if wanted else 0.
	# De loin, la vue se pose directement sur le bureau.
	if player_position.distance_to(machines[6].base.position)>2.6: desk_blend=desk_goal
	if not wanted: papers.put_back()

func lean_step(dt:float):
	desk_blend=move_toward(desk_blend,desk_goal,dt/.85)

func desk_camera():
	if desk_blend<=0.: return
	var t:=smoothstep(0.,1.,desk_blend)
	var pose:Transform3D=machines[6].base.transform*Transform3D(Basis.IDENTITY,DESK_EYE).looking_at(DESK_AIM)
	# On avance d'abord la tête, puis le regard descend sur les feuilles.
	var from:=camera.transform
	camera.transform=Transform3D(Basis(Quaternion(from.basis.orthonormalized()).slerp(Quaternion(pose.basis.orthonormalized()),t)),from.origin.lerp(pose.origin,t)+Vector3.UP*.05*sin(PI*t))
	rocks.viewer_offset=camera.position

func show_studies(studies:Array):
	study_load=0.
	for item in studies: study_load=maxf(study_load,.001+1.-float(item.remaining)/maxf(.001,float(item.total)))

func toggle_lab_lamp():
	lab_lamp_on=not lab_lamp_on
	lab_lamp.light_energy=.34 if lab_lamp_on else 0.

func plane_hit(origin:Vector3,ray:Vector3,z:float)->Vector3:
	if absf(ray.z)<.00001: return Vector3.INF
	var t:float=(z-origin.z)/ray.z
	return origin+ray*t if t>0. else Vector3.INF

func lab_hit(ray:Vector3)->int:
	var base:Node3D=machines[6].base
	var origin:=base.to_local(camera.position)
	var local:=base.basis.inverse()*ray
	var near:=plane_hit(origin,local,.06)
	if near.x>.50 and near.x<.76 and near.y>-.76 and near.y<-.36: return 61
	if near.x<-.54 and near.x>-.77 and near.y>-.76 and near.y<-.62: return 62
	# Tout le reste du bureau : son dessus, son bord et son dossier.
	var back:=plane_hit(origin,local,-.10)
	if absf(back.x)<.71 and back.y>-.74 and back.y<-.05: return 6
	var edge:=plane_hit(origin,local,.64)
	if absf(edge.x)<.74 and edge.y>-.80 and edge.y<-.40: return 6
	if local.y<-.00001:
		var top:=origin+local*((-.72-origin.y)/local.y)
		if absf(top.x)<.74 and top.z>-.10 and top.z<.64: return 6
	return -1

func shown_within(node:Node3D,base:Node3D)->bool:
	while node!=base:
		if not node.visible: return false
		node=node.get_parent()
	return true

func animate_station(id:int):
	var base:Node3D=machines[id].base
	if station_animations.has(id):
		station_animations[id].effect.queue_free()
		station_animations.erase(id)
		base.show()
	var copy:=Node3D.new()
	for child in base.find_children("*","MeshInstance3D",true,false):
		if child.has_meta("matter") or not shown_within(child,base) or assembly.is_ancestor_of(child) or child.mesh==null: continue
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
	industry_open=state.researched.has("pole:industry")
	gate.visible=not industry_open
	industry_shell.visible=industry_open
	if ghost_material==null:
		ghost_material=StandardMaterial3D.new()
		ghost_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		ghost_material.albedo_color=Color(.90,.93,.88,.24)
		ghost_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		# L'écran d'un plan reste sombre : son nom et son prix se lisent devant tout.
		ghost_screen=ghost_material.duplicate()
		ghost_screen.albedo_color=Color(.075,.100,.088,.80)
	for pair in [[1,"collector"],[2,"automates"],[4,"archives"],[5,"foundry"]]:
		var id:int=pair[0]
		var known:bool=state.known_collector>0 if id==1 else state.researched.has(pair[1])
		var base:Node3D=machines[id].base
		base.visible=known and not station_animations.has(id) and (id==1 or industry_open)
		var ghost:bool=known and not state.built.has(pair[1])
		if station_ghosts.get(id,null)!=ghost:
			station_ghosts[id]=ghost
			for swarm in base.find_children("*","MultiMeshInstance3D",true,false): swarm.visible=not ghost
			for child in base.find_children("*","MeshInstance3D",true,false):
				if child.has_meta("gauge"): continue
				var node_id:int=child.get_instance_id()
				if ghost:
					ghost_originals[node_id]=child.material_override
					child.material_override=ghost_screen if child.has_meta("screen") else ghost_material
				elif ghost_originals.has(node_id):
					child.material_override=ghost_originals[node_id]
					ghost_originals.erase(node_id)
	machines[3].base.visible=state.big_bang_discovered and industry_open

func update_research_icons(click_rank:int,auto_rank:int):
	for i in click_icons.size(): click_icons[i].visible=i<click_rank
	for i in auto_icons.size(): auto_icons[i].visible=i<auto_rank

func build_auto_ports():
	add_child(nozzles)
	nozzles.build(self)
	nozzles.hide()
	rocks.nozzles=nozzles

func update_factories(ranks:Array,_enabled:Array):
	var installed:=false
	for rank in ranks:
		if rank>0: installed=true
	nozzles.visible=installed and rocks.nozzle_rest<INF

const IN_SIGHT:=12
var salvo:Array=[] # Dernier envoi manuel, à montrer au joueur.
var shots_of:={}
func launch_body(kind:int,sound_enabled:bool,quantity:String="1",premiere:=false)->Dictionary:
	var plan:=rocks.named_salvo(kind,quantity)
	var delay:=launcher.delay_for_next_batch()
	var interval:=clampf(5.5/maxf(1.,plan.size()-1.),.065,launcher.SHOT_INTERVAL)
	var entries:Array=[]
	var middle:Vector3=launcher.MUZZLE.lerp(rocks.transfer_position(),.10)-player_position
	# Plus l'envoi compte d'astres, plus chacun arrive petit : tous restent lisibles.
	rocks.company.clear()
	rocks.shown_angle=lerpf(.10,.36,kind/17.)*clampf(pow(1./plan.size(),.42),.30,1.)
	# Déjà vu trois fois, il se montre moins longtemps.
	shots_of[kind]=int(shots_of.get(kind,0))+1
	var heft:=kind/17.*(.5 if shots_of[kind]>3 else 1.)
	if premiere:
		# Le tout premier astre arrive au milieu de la baie, grand, et y reste un moment.
		rocks.shown_angle=.34
		rocks.fan=.12
		middle=middle.rotated(Vector3.UP,-.26)
		heft=1.
	for i in plan.size():
		# Les premiers objets d'un envoi arrivent devant le joueur ; les autres
		# se répartissent tout autour de l'Arche.
		rocks.gaze=Vector3(middle.x,0.,middle.z).normalized() if i<IN_SIGHT else Vector3.ZERO
		var entry:=rocks.launch(kind,true,plan[i],delay+i*interval)
		entry.heft=heft
		if premiere: entry.premiere=true
		# La présentation se termine avant que l'astre soit considéré comme posé.
		entry.duration=maxf(entry.duration,(rocks.FIRE_TIME if entry.direct else rocks.FLIGHT_END+.10)+rocks.SHOW_END+4.2*heft+.2)
		entries.append(entry)
		rocks.company.append([entry.direction,rocks.shown_reach(kind,entry.angular_radius)])
	rocks.gaze=Vector3.ZERO
	rocks.fan=1.
	rocks.company.clear()
	rocks.shown_angle=rocks.SHOWN_ANGLE
	salvo=entries
	launcher.fire_salvo(entries,sound_enabled)
	return entries[0]

func update_fabrication(kind:int,remaining:float,total:float,dt:float):
	if kind<0:
		if assembly.kind>=0: assembly.clear()
		return
	if assembly.kind!=kind:
		assembly.begin(kind,rocks.create_model(kind,true,false,rocks.launch_counts.get(kind,0)),rocks)
	assembly.step(dt,remaining,total)
	if assembly.clock>.5 and Engine.get_process_frames()%8==0: rocks.prepare_shape(kind)
	if observing: cabin_layer(assembly)

func update_camera():
	var stance:=player_position+Vector3.UP*(lift-landing)
	camera.position=Vector3.ZERO if observing else stance.lerp(seat+Vector3.UP*SEAT_EYE,smoothstep(0.,1.,seat_blend))
	rocks.viewer_offset=camera.position
	camera.rotation_degrees = Vector3(pitch,-yaw,0)
	# Une onde gravitationnelle berce l'Arche.
	if not observing:
		camera.rotation_degrees.z+=lean
		if jolt>.004: camera.rotation_degrees+=Vector3(sin(clock*61.),cos(clock*53.)*.7,sin(clock*47.)*1.2)*jolt*2.1
	if tremor>0. and not observing: camera.rotation_degrees+=Vector3(sin(clock*7.3),cos(clock*5.9)*.8,sin(clock*4.7)*1.5)*tremor*.42
	if not observing: desk_camera()

func walk(input:Vector2,dt:float,sprint:=false):
	if observing or input.is_zero_approx(): return
	stand_up()
	var heading:=Basis(Vector3.UP,-deg_to_rad(yaw))
	var movement:=heading*Vector3(input.x,0.,input.y).limit_length(1.)*pace*dt
	walked=true
	sprinting=sprint
	on_arrival=Callable()
	transit.clear()
	travel_station=-1
	player_position=slide(player_position+movement)
	target=null
	update_camera()

# Contre une limite, on glisse le long au lieu de s'arrêter net.
func slide(next:Vector3)->Vector3:
	if can_stand(next): return next
	# Entre le Big Bang et la paroi, rien ne passe : on glisse vers le côté libre.
	if next.z<BUZZER.z and buzzer_gap(next)<BUZZER_RADIUS:
		var aside:=player_position+Vector3(0,0,absf(next.x-player_position.x))
		if can_stand(aside): return aside
	var best:=player_position
	var choices:=[Vector3(next.x,0,clampf(next.z,-.89,.89)),Vector3(player_position.x,0,next.z)]
	for center in [POLE_HOME,POLE_INDUSTRY]: choices.append(center+(next-center).limit_length(WALK_RADIUS-.001))
	choices.append(BUZZER+(next-BUZZER).normalized()*(BUZZER_RADIUS+.001))
	for point in choices:
		if can_stand(point) and point.distance_to(next)<best.distance_to(next): best=point
	return best

# ---- Poste de manœuvre ----

const LEVER_BEARING:=34. # Entre la banquette et la jardinière, face à « Matière ».
const LEVER_RADIUS:=2.12

func lever_spot(west:bool)->Vector3:
	var angle:=deg_to_rad(LEVER_BEARING if west else -LEVER_BEARING)
	return (POLE_HOME if west else POLE_INDUSTRY)+Vector3(sin(angle),0.,-cos(angle))*LEVER_RADIUS

## Un levier par pôle : colonne blanche, trois voyants, bras à boule rouge.
func build_levers():
	for west in [true,false]:
		var root:=Node3D.new()
		(self if west else industry_shell).add_child(root)
		root.position=lever_spot(west)
		root.rotation_degrees.y=-LEVER_BEARING if west else LEVER_BEARING
		var floor_y:float=shell.FLOOR_Y
		works.turned(root,[Vector2(.17,floor_y),Vector2(.17,floor_y+.03),Vector2(.15,floor_y+.045),Vector2(.07,floor_y+.10),Vector2(.048,floor_y+.30),Vector2(.052,-.86),Vector2(.080,-.80)],"@gres")
		box(root,Vector3(0,-.735,0),Vector3(.25,.14,.19),"@gres",.045)
		var lights:=[]
		for i in 3: lights.append(ball(root,Vector3((i-1)*.050,-.735,.093),.0115,DARK))
		var arm:=Node3D.new()
		root.add_child(arm)
		arm.position=Vector3(0,-.665,0)
		works.pipe(arm,[Vector3.ZERO,Vector3(0,.12,0),Vector3(0,.33,0)],.0135,"@satin")
		ball(arm,Vector3(0,.365,0),.052,"@laque")
		arm.rotation.x=.72
		levers.append({"root":root,"arm":arm,"lights":lights,"pull":0.,"west":west})

func swing_lever(west:bool):
	for item in levers: if item.west==west: item.pull=1.

func animate_levers(dt:float):
	for item in levers:
		item.pull=maxf(0.,item.pull-dt*1.1)
		item.arm.rotation.x=.72-1.44*sin(PI*pow(item.pull,.6))
		var beat:=int(clock*4.)
		for i in 3:
			var on:bool=alert_level>0. and beat%3==i
			item.lights[i].material_override=material("#ff7a5a" if on else (GLOW if focus==LEVER else DARK))

func lever_hit(eye:Vector3,ray:Vector3)->bool:
	var west:=eye.x<0.
	if not west and not industry_open: return false
	var top:=lever_spot(west)+Vector3(0.,-.52,0.)
	var toward:=top-eye
	return toward.length()<4.9 and ray.normalized().angle_to(toward)<atan(.27/toward.length())

## Marche jusqu'à un point du pôle, puis regarde dans la direction voulue.
func walk_to(destination:Vector3,look:Vector3):
	stand_up()
	transit.clear()
	travel_station=-1
	var center:=POLE_HOME if destination.x<0. else POLE_INDUSTRY
	var here:=POLE_HOME if player_position.x<0. else POLE_INDUSTRY
	if here!=center or player_position.distance_to(here)>WALK_RADIUS:
		transit.append(Vector3(player_position.x,0,0))
		transit.append(Vector3(center.x,0,0))
	transit.append(destination)
	var gaze_on:=look-destination
	aim(rad_to_deg(atan2(gaze_on.x,-gaze_on.z)),clampf(rad_to_deg(atan2(gaze_on.y,Vector2(gaze_on.x,gaze_on.z).length())),-32.,24.))

# Là où l'on s'arrête pour tirer le levier du pôle.
func lever_stop(west:bool)->Vector3:
	var center:=POLE_HOME if west else POLE_INDUSTRY
	return center+(lever_spot(west)-center).normalized()*.75

func at_lever()->bool:
	return transit.is_empty() and not seated and player_position.distance_to(lever_stop(player_position.x<0.))<.35

func go_to_lever():
	var west:=player_position.x<0.
	walk_to(lever_stop(west),lever_spot(west)+Vector3(0,-.50,0))

func face_breach(point:Vector3):
	var center:=POLE_HOME if point.x<0. else POLE_INDUSTRY
	var out:=Vector3(point.x-center.x,0.,point.z-center.z).normalized()
	walk_to(center+out*.9,point)

## Coup de propulseurs : l'Arche roule d'un côté, puis se redresse.
func lean_away(side:float):
	var roll:=create_tween()
	roll.tween_property(self,"lean",-13.*side,1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	roll.tween_property(self,"lean",3.*side,2.2).set_trans(Tween.TRANS_SINE)
	roll.tween_property(self,"lean",0.,1.4).set_trans(Tween.TRANS_SINE)
	tremor=maxf(tremor,.35)

# ---- Banquettes ----

# Banquette la plus proche : angle sur l'assise, ou INF si aucune n'est à portée.
func bench_angle(point:Vector3,reach:float)->float:
	var center:=POLE_HOME if point.x<0. else POLE_INDUSTRY
	var offset:=point-center
	var angle:=rad_to_deg(atan2(offset.x,-offset.z))
	var on_bench:=center+Vector3(sin(deg_to_rad(clampf(angle,-20.,20.))),0,-cos(deg_to_rad(clampf(angle,-20.,20.))))*SEAT_RADIUS
	return clampf(angle,-19.,19.) if Vector2(point.x-on_bench.x,point.z-on_bench.z).length()<=reach else INF

func sit(angle:float,industry:bool):
	if observing or seated: return
	var center:=POLE_INDUSTRY if industry else POLE_HOME
	var way:=Vector3(sin(deg_to_rad(angle)),0,-cos(deg_to_rad(angle)))
	seated=true
	seat=center+way*SEAT_RADIUS
	player_position=center+way*(WALK_RADIUS-.05)
	transit.clear()
	travel_station=-1
	aim(angle,1.)

func stand_up():
	if not seated: return
	seated=false
	target=null
	target_pitch=-7.

func jump()->bool:
	if seated:
		stand_up()
		return false
	if observing or airborne: return false
	airborne=true
	lift_speed=JUMP_SPEED
	return true

func advance_body(dt:float):
	if observing:
		airborne=false
		lift=0.
		landing=0.
		lift_speed=0.
	seat_blend=move_toward(seat_blend,1. if seated else 0.,dt*2.1)
	pace=move_toward(pace,SPRINT_SPEED if walked and sprinting else WALK_SPEED,dt*9.)
	if not walked: sprinting=false
	walked=false
	landing=move_toward(landing,0.,dt*.28)
	if not airborne: return
	lift+=lift_speed*dt-.5*GRAVITY*dt*dt
	lift_speed-=GRAVITY*dt
	if lift<=0.:
		# Une légère flexion amortit la réception.
		lift=0.
		lift_speed=0.
		airborne=false
		landing=.045

const BUZZER:=Vector3(0.,0.,-.63) # Pied du Big Bang : posé à 4 cm de la paroi, on le contourne.
const BUZZER_RADIUS:=.56

## Distance au pied du Big Bang, prolongé jusqu'à la paroi.
func buzzer_gap(point:Vector3)->float:
	return Vector2(point.x-BUZZER.x,maxf(0.,point.z-BUZZER.z)).length()

func can_stand(point:Vector3)->bool:
	# S'il apparaît sur le joueur, celui-ci peut toujours s'en éloigner.
	if machines.has(3) and machines[3].base.visible and buzzer_gap(point)<minf(BUZZER_RADIUS,buzzer_gap(player_position)): return false
	# Le pupitre de la Fonderie avance dans la pièce : on le contourne.
	if machines.has(5) and machines[5].base.visible:
		var desk:Vector3=machines[5].base.position+machines[5].base.basis*Vector3(0,0,.72)
		desk.y=0.
		if point.distance_to(desk)<minf(DESK_RADIUS,player_position.distance_to(desk)): return false
	if point.distance_to(POLE_HOME)<=WALK_RADIUS: return true
	if industry_open and point.distance_to(POLE_INDUSTRY)<=WALK_RADIUS: return true
	return absf(point.z)<=.89 and point.x>=-POLE_OFFSET and point.x<=(POLE_OFFSET if industry_open else .34)

func limit_position(point:Vector3)->Vector3:
	return point if can_stand(point) else POLE_HOME

func travel_to(id:int):
	on_arrival=Callable()
	if not machines.has(id) or not machines[id].base.visible: return
	loupe=1.
	var center:=station_pole(id)
	var destination:Vector3=center
	if id!=3:
		destination=center+(machines[id].base.position-center).normalized()*(1.05 if id==6 else .10 if id==5 else .50)
	else: destination=Vector3(0,0,.80)
	stand_up()
	transit.clear()
	var current_center:=POLE_HOME if player_position.x<0 else POLE_INDUSTRY
	if current_center!=center or player_position.distance_to(center)>WALK_RADIUS:
		transit.append(Vector3(player_position.x,0,0))
		transit.append(Vector3(center.x,0,0))
	transit.append(destination)
	travel_station=id
	face_station(id)

func clear_path(from:Vector3,to:Vector3)->bool:
	var steps:=ceili(from.distance_to(to)/.15)
	for i in range(1,steps+1): if not can_stand(from.lerp(to,float(i)/steps)): return false
	return true

func advance_transit(dt:float):
	if transit.is_empty() or observing:
		stride=0.
		if on_arrival.is_valid() and not observing and (target==null or absf(wrapf(float(target)-yaw,-180.,180.))<7.):
			var act:=on_arrival
			on_arrival=Callable()
			act.call()
		return
	# On coupe les angles dès que la voie est libre, on part et on s'arrête en douceur.
	if transit.size()>1 and clear_path(player_position,transit[1]): transit.pop_front()
	var goal:Vector3=transit[0]
	var left:=player_position.distance_to(goal)
	for i in transit.size()-1: left+=transit[i].distance_to(transit[i+1])
	stride=minf(move_toward(stride,5.5,dt*18.),maxf(.7,left*6.))
	player_position=player_position.move_toward(goal,stride*dt)
	if player_position.distance_to(goal)<.03:
		transit.pop_front()
		if transit.is_empty() and travel_station>=0: face_station(travel_station)
var on_arrival:=Callable() # Geste à faire une fois devant la machine.
func turn(dx:float,dy:float):
	target = null
	yaw = wrapf(yaw+dx,-180.,180.)
	pitch = clampf(pitch+dy,-89.,89.) if observing else clampf(pitch+dy,-64.,58.)
	update_camera()

var cabin_look:=Vector2(0.,-7.) # Où regardait le joueur avant de prendre le télescope.
func set_observation(active:bool):
	if active and not observing: cabin_look=Vector2(yaw,pitch)
	observing=active
	camera.cull_mask=1 if active else 3
	observation_zoom=1.
	target=null
	# Le télescope s'ouvre sur ce qu'on regardait ; au retour, on retrouve sa place.
	yaw=cabin_look.x
	pitch=clampf(cabin_look.y,-10.,50.) if active else cabin_look.y
	update_camera()

func focus_observation(direction:Vector3):
	target=null
	yaw=rad_to_deg(atan2(direction.x,-direction.z))
	pitch=rad_to_deg(asin(direction.y))
	update_camera()

## Plisser les yeux : la molette rapproche un peu ce qu'on regarde par la vitre.
func magnify(steps:float):
	loupe=clampf(loupe*pow(1.16,steps),1.,3.4)

func zoom_observation(multiplier:float):
	observation_zoom=clampf(observation_zoom*multiplier,1.,64.)

func station_heading(id:int)->float:
	if id<0: return 0.
	var direction:Vector3=machines[id].base.position-player_position
	return rad_to_deg(atan2(direction.x,-direction.z))

func aim(heading:float,tilt:=-7.):
	target=heading
	target_pitch=tilt

# Tourne la tête vers un astre, sans perdre la cabine de vue.
func look_at_sky(direction:Vector3,lift:=0.):
	if direction.is_zero_approx(): return
	aim(rad_to_deg(atan2(direction.x,-direction.z)),clampf(rad_to_deg(asin(clampf(direction.normalized().y,-1.,1.)))+lift,-24.,24.))

# Le regard, dans cette direction, traverse-t-il une vitre de l'Arche ?
func through_glass(direction:Vector3)->bool:
	if observing: return true
	var eye:=camera.position
	var center:=POLE_HOME if eye.x<0. else POLE_INDUSTRY
	var from:=Vector2(eye.x-center.x,eye.z)
	var radius:float=shell.WALL[3].x
	var flat:=Vector2(direction.x,direction.z)
	var a:=flat.length_squared()
	if a<.0001 or from.length()>radius-.05: return false
	var b:=from.dot(flat)
	var travel:=(-b+sqrt(b*b-a*(from.length_squared()-radius*radius)))/a
	var height:=eye.y+direction.y*travel
	if height<shell.GLASS_LOW+.03 or height>shell.GLASS_HIGH-.03: return false
	var at:=from+flat*travel
	# Côté corridor, la collerette remplace les vitres.
	return at.x*signf(center.x)>0. or absf(at.y)>1.62

# Place offerte à un envoi : derrière une vitre, ou par les hublots du corridor.
func clear_view(direction:Vector3)->bool:
	return through_glass(direction) or Vector2(absf(camera.position.x)-POLE_OFFSET,camera.position.z).length()>2.9

func face_station(id:int):
	# Assez bas pour que la plaque de la machine passe au-dessus de la barre du bas.
	aim(station_heading(id),-13.)

func face_launch():
	# Entre la bouche du canon et le point de transfert : tout le tir reste à l'écran.
	var direction:Vector3=launcher.MUZZLE.lerp(rocks.transfer_position(),.10)-player_position
	aim(rad_to_deg(atan2(direction.x,-direction.z)))

# Rencontre du regard avec le plan horizontal de l'assise.
func seat_hit(origin:Vector3,ray:Vector3)->Vector3:
	if ray.y>-.00001: return Vector3.INF
	return origin+ray*((shell.BENCH_TOP-origin.y)/ray.y)

func bench_under(point:Vector2)->Array:
	var xy := (point-Vector2(720,440))*tan(deg_to_rad(camera.fov*.5))/440.
	var at:=seat_hit(camera.position,camera.basis*Vector3(xy.x,-xy.y,-1.))
	if at==Vector3.INF: return []
	var angle:=bench_angle(at,.30)
	return [] if angle==INF else [angle,at.x>0.]

func hit(point:Vector2) -> int:
	# Projection through a fixed logical canvas. Intersect each console's local volume.
	var xy := (point-Vector2(720,440))*tan(deg_to_rad(camera.fov*.5))/440.
	var ray := camera.basis*Vector3(xy.x,-xy.y,-1.)
	var lab_id:=lab_hit(ray) if player_position.distance_to(POLE_HOME)<3.3 else -1
	var best_distance:float=machines[6].base.position.distance_squared_to(camera.position) if lab_id>=0 else INF
	var best_id:=lab_id
	for i in STATION_IDS:
		if i==6 or not machines[i].base.visible or machines[i].base.position.distance_to(camera.position)>3.6: continue
		var base:Node3D=machines[i].base
		var origin:=base.to_local(camera.position)
		var local:=base.basis.inverse()*ray
		var p:=plane_hit(origin,local,0.)
		var control:=plane_hit(origin,local,.61)
		if (absf(p.x)<.69 and p.y>=-.48 and p.y<.72) or (absf(control.x)<.68 and control.y>=-1.11 and control.y<=-.263):
			var distance:float=base.position.distance_squared_to(camera.position)
			if distance<best_distance:
				best_distance=distance
				best_id=i
	if best_id<0 and threats!=null and threats.breach_hit(camera.position,ray)>=0: return BREACH
	if best_id<0 and lever_hit(camera.position,ray): return LEVER
	if best_id<0:
		var kind:int=shell.badge_hit(camera.position,ray)
		if kind>=0: return BADGE+kind
	if best_id<0 and not seated:
		var at:=seat_hit(camera.position,ray)
		if at!=Vector3.INF and at.distance_to(camera.position)<3.8 and bench_angle(at,.30)!=INF and (at.x<0. or industry_open): return BENCH
	return best_id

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
	light.light_color = Color("ff6322").lerp(Color("fff1d8"),breach)
	light.light_energy = (.35+.3*sin(t*4.))*smoothstep(1.,4.,t)+breach*3.5
	light.light_energy *= 1.-smoothstep(16.3,17.4,t)
	pitch = lerpf(-3.,-7.,smoothstep(16.,19.,t))
	yaw = 0.
	update_camera()

## Nouvel univers : ciel vide, corridor refermé, joueur au pôle de recherche.
func rebirth():
	launcher.stop_fire()
	rocks.clear_all()
	burst = 1.
	if seated: stand_up()
	transit.clear()
	player_position=POLE_HOME
	face_station(-1)

# ---- La lumière de l'Arche suit le ciel ----
## Vide, univers en cours, univers achevé : couleur et force de l'ambiance, lumière du plafond.
const MOODS:=[["fff8ee",.24,.14],["f7f3fd",.43,.42],["fdfcff",.48,.48]]
var mood:=Vector2.ZERO      # Présence du ciel, achèvement.
var sky_tint:=Vector3.ZERO
var sent_tint:=Vector3.INF
var dim:=0.                 # Secondes pendant lesquelles les lumières baissent.
var dimming:=0.
var feet:=PackedVector4Array() # Pieds posés au sol : x, z, rayon, présence.
const FEET:=[[0,.44],[1,.44],[2,.62],[4,.40],[5,.62]]
var glows:={}               # Lumière propre de chaque machine : [lampe, énergie, couleur].
func follow_sky(dt:float):
	var horizon=rocks.horizon
	var ease:=1.-exp(-dt/1.4)
	mood=mood.lerp(Vector2(horizon.maturity(),1. if horizon.complete and horizon.active else 0.),ease)
	sky_tint=sky_tint.lerp(horizon.glow(),ease)
	dim=maxf(0.,dim-dt)
	dimming=move_toward(dimming,1. if dim>.8 else 0.,dt*1.6)
	var low:=1.-.72*dimming
	var env:Environment=camera.environment
	var colour:=Color(MOODS[0][0]).lerp(Color(MOODS[1][0]),mood.x).lerp(Color(MOODS[2][0]),mood.y)
	env.ambient_light_color=colour
	env.ambient_light_energy=lerpf(lerpf(MOODS[0][1],MOODS[1][1],mood.x),MOODS[2][1],mood.y)*low
	main_light.light_energy=lerpf(lerpf(MOODS[0][2],MOODS[1][2],mood.x),MOODS[2][2],mood.y)*low
	var tint:=sky_tint*low
	if tint.distance_squared_to(sent_tint)>.0000004:
		sent_tint=tint
		RenderingServer.global_shader_parameter_set("arche_ciel",tint)
	# L'ombre d'une machine apparaît et disparaît avec elle ; un plan transparent n'en a pas.
	var moved:=false
	for i in FEET.size():
		var id:int=FEET[i][0]
		var there:bool=station_animations.has(id) or machines[id].base.visible and not station_ghosts.get(id,false)
		var now:=move_toward(feet[i].w,1. if there else 0.,dt/.6)
		if now!=feet[i].w:
			feet[i].w=now
			moved=true
	if moved: (material("@sol") as ShaderMaterial).set_shader_parameter("feet",feet)
	for id in glows:
		var glow:Array=glows[id]
		glow[0].light_energy=move_toward(glow[0].light_energy,glow[1]*lerpf(1.,.62,maxf(mood.x*.6,mood.y))*low,dt*.6)
		glow[0].light_color=glow[0].light_color.lerp(glow[2],ease)

## Chaque machine éclaire ce qui l'entoure, avec la couleur de ce qu'elle contient.
func build_glows():
	for item in [[0,Vector3.ZERO,3.4],[1,Vector3(0,-.3,0),2.6],[5,Vector3.ZERO,3.],[4,Vector3(0,-.35,.2),1.8],[2,Vector3(0,.1,.3),2.]]:
		var glow:OmniLight3D=lamp(machines[item[0]].base,item[1],"ffffff",0.,item[2])
		glow.light_specular=0.
		glows[item[0]]=[glow,0.,Color.WHITE]
	for item in FEET:
		var at:Vector3=machines[item[0]].base.position
		feet.append(Vector4(at.x,at.z,item[1],0.))
	for side in [-.62,.62]: # Les deux joues du bureau, puis les leviers.
		var cheek:Vector3=machines[6].base.transform*Vector3(side,0.,0.)
		feet.append(Vector4(cheek.x,cheek.z,.30,1.))
	for west in [true,false]:
		var at:=lever_spot(west)
		feet.append(Vector4(at.x,at.z,.20,1.))
	(material("@sol") as ShaderMaterial).set_shader_parameter("feet",feet)

func set_glow(id:int,energy:float,color:Color):
	if not glows.has(id): return
	glows[id][1]=energy
	glows[id][2]=color

func _process(dt):
	follow_sky(dt)
	var burst:float=rocks.stellar_show.light_energy
	event_light.visible=burst>.02
	if event_light.visible:
		event_light.light_energy=burst*2.2
		event_light.look_at_from_position(Vector3.ZERO,-rocks.stellar_show.light_direction,Vector3.UP if absf(rocks.stellar_show.light_direction.y)<.95 else Vector3.RIGHT)
	tremor=maxf(0.,tremor-dt*.09)
	jolt*=exp(-dt*4.2)
	animate_levers(dt)
	lean_step(dt)
	advance_transit(dt)
	advance_body(dt)
	advance_station_animations(dt)
	clock += dt
	var fabrication_in_view := assembly.kind>=0 and absf(wrapf(yaw-station_heading(5),-180.,180.))<20.
	var field_of_view := 51.5 if fabrication_in_view else 66.
	if pace>WALK_SPEED+.1 and not fabrication_in_view: field_of_view=66.+5.*(pace-WALK_SPEED)/(SPRINT_SPEED-WALK_SPEED)
	if loupe>1.: field_of_view=rad_to_deg(2.*atan(tan(deg_to_rad(field_of_view*.5))/loupe))
	if desk_blend>0.: field_of_view=lerpf(field_of_view,DESK_FOV,smoothstep(0.,1.,desk_blend))
	if not observing: camera.fov=DESK_FOV if desk_blend>=1. else lerpf(camera.fov,field_of_view,1.-exp(-dt*(5. if loupe<=1. else 9.)))
	if target!=null:
		var diff := wrapf(float(target)-yaw,-180.,180.)
		var factor := 1.-exp(-dt*9.)
		yaw = wrapf(yaw+diff*factor,-180.,180.)
		pitch = lerpf(pitch,target_pitch,factor)
		if absf(diff)<.03 and absf(pitch-target_pitch)<.03: target = null
		update_camera()
	update_camera()
	if not observing and not launcher.current.is_empty():
		var recoil_time:float=launcher.current.age-launcher.FIRE_TIME
		if recoil_time>=0. and recoil_time<.55:
			var recoil:=exp(-recoil_time*10.)*sin(recoil_time*29.)
			camera.rotation_degrees += Vector3(recoil*1.32,recoil*.13,recoil*.20)
	for i in STATION_IDS:
		var m = machines[i]
		if i==6:
			lab_lamp.light_energy=.34 if lab_lamp_on else 0.
			lab_switch.material_override=material(GLOW if lab_lamp_on else STEEL)
			lab_glass.material_override=material("#ffffff" if focus==61 else "#d9dbd3")
			continue
		var energy := 1. if m.active else .21
		if i in [0,5]:
			m.rotor.rotate_y(dt*energy*(.31 if i!=0 else .7))
			m.rotor.position.y = (.03 if i==5 else 0.)+sin(clock*1.6+i)*(.027 if i==5 else .012)
		if not station_ghosts.get(i,false): m.lit.material_override = material("#ffffff" if focus==i else (m.color if m.active else STEEL))
		m.lamp.light_energy = (.13+.04*sin(clock*2.7))*energy+(.16 if i==focus else .0)
	nozzles.step(dt,camera.position)
	works.step(dt)
	pulse = maxf(0,pulse-dt*3.)
	core.scale = Vector3.ONE*(1.+pulse*.12)
	atom.scale = Vector3.ONE*(.93+.055*sin(clock*3.)+pulse*.26)
	if burst>0.:
		burst = maxf(0.,burst-dt*.72)
		light.light_color = Color("fff3dc")
		light.light_energy = burst*9.
