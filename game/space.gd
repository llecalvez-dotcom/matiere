extends Node3D
const CABIN_RADIUS=3.25
const POLE_OFFSET=4.35
const POLE_HOME=Vector3(-4.35,0,0)
const POLE_INDUSTRY=Vector3(4.35,0,0)
const STATION_RADIUS=2.30
const LAB_RADIUS=2.42
const WALK_RADIUS=1.65
const C = preload("campaign.gd")
const STATION_IDS = [0,1,2,3,4,5,6]
const ANGLES = [-45.,-105.,45.,0.,105.,180.,180.]
const NAMES = ["MATIÈRE","COLLECTEUR","AUTOMATES","BIG BANG","ARCHIVES","FONDERIE","LABORATOIRE"]
const PAPER = "eef0ed"
const SHELL = "d4dcda"
const STEEL = "79888c"
const DARK = "53656a"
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
var lab_lamp:OmniLight3D
var lab_lamp_on:=true
var lab_papers:Array=[]
var lab_glass:MeshInstance3D
var lab_switch:MeshInstance3D
var camera := Camera3D.new()
var rocks := preload("rocks.gd").new()
var assembly := preload("assembly.gd").new()
var launcher := preload("launcher.gd").new()
var prologue := MeshInstance3D.new()
var light := OmniLight3D.new()
var player_position:=POLE_HOME
var industry_open:=false
var industry_shell:Node3D
var gate:MeshInstance3D
var transit:Array=[]
var travel_station:=-1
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
	lamp(self,Vector3(0,1.15,.28),"fffdfa",.9,8.5)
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

# Revolved panels form a continuous pressure shell around each room.
func shell_band(parent:Node3D,sections:Array,color:String)->MeshInstance3D:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(sections.size()-1):
		var low:Vector2=sections[j]
		var high:Vector2=sections[j+1]
		for i in 96:
			var a:=TAU*float(i)/96.
			var b:=TAU*float(i+1)/96.
			var p:=Vector3(cos(a)*low.x,low.y,sin(a)*low.x)
			var q:=Vector3(cos(b)*low.x,low.y,sin(b)*low.x)
			var r:=Vector3(cos(a)*high.x,high.y,sin(a)*high.x)
			var t:=Vector3(cos(b)*high.x,high.y,sin(b)*high.x)
			for v in [p,r,q,q,r,t]: surface.add_vertex(v)
	surface.generate_normals()
	var node:=part(parent,surface.commit(),Vector3.ZERO,color)
	node.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	return node

func pressure_glass()->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color=Color(.73,.88,.90,.023)
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	return m

func pole_shell(center:Vector3)->Node3D:
	var root:=Node3D.new()
	add_child(root)
	root.position=center
	# Broad structural caps with rounded rims and recessed dark seals.
	drum(root,-1.62,3.05,.22,"e7eae6")
	drum(root,1.9,3.05,.18,PAPER)
	shell_band(root,[Vector2(2.92,-1.55),Vector2(3.12,-1.46),Vector2(3.23,-1.28),Vector2(3.25,-1.11)],PAPER)
	shell_band(root,[Vector2(3.25,1.18),Vector2(3.21,1.38),Vector2(3.10,1.57),Vector2(2.92,1.83)],PAPER)
	shell_band(root,[Vector2(3.23,-1.14),Vector2(3.24,-1.08)],DARK)
	shell_band(root,[Vector2(3.24,1.13),Vector2(3.23,1.19)],DARK)
	# One continuous transparent panoramic belt, with no vertical structural bars.
	var glazing:=shell_band(root,[Vector2(3.15,-1.1),Vector2(3.25,-.60),Vector2(3.28,0),Vector2(3.25,.60),Vector2(3.15,1.15)],SHELL)
	glazing.name="PanoramicWindow"
	glazing.material_override=pressure_glass()
	glazing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Indirect lighting integrated into the rim rather than exposed lamps.
	hoop(root,1.69,2.77,.035,DARK)
	hoop(root,1.66,2.75,.026,"#d3f0ed")
	hoop(root,-1.44,2.88,.025,DARK)
	hoop(root,-1.48,2.55,.012,"#9abdbb")
	hoop(root,-1.49,1.78,.013,"c3cdca")
	drum(root,1.78,1.20,.09,SHELL)
	hoop(root,1.72,1.12,.025,DARK)
	hoop(root,1.70,.96,.012,"#d3f0ed")
	shell_band(root,[Vector2(3.21,-1.29),Vector2(3.23,-1.24)],"c58b4f")
	for j in 12:
		var angle:=TAU*j/12.
		if absf(sin(angle))>.88: continue
		var utility:=Node3D.new()
		root.add_child(utility)
		utility.rotation.y=angle
		utility.position=Vector3(sin(angle)*2.97,-1.29,cos(angle)*2.97)
		box(utility,Vector3.ZERO,Vector3(.68,.27,.12),SHELL,.045)
		box(utility,Vector3(0,0,-.071),Vector3(.46,.13,.025),DARK,.018)
		for vent in 5:
			box(utility,Vector3((vent-2)*.08,0,-.09),Vector3(.025,.079,.014),STEEL,.006)
	# Recessed floor service panels and short perimeter markings.
	for j in 8:
		var angle:=TAU*j/8.
		var panel_root:=Node3D.new()
		root.add_child(panel_root)
		panel_root.rotation.y=angle
		panel_root.position=Vector3(sin(angle)*2.12,-1.502,cos(angle)*2.12)
		box(panel_root,Vector3.ZERO,Vector3(.34,.012,.16),"c8d1cf",.009)
		for k in 3: box(panel_root,Vector3(-.09+k*.09,.009,0),Vector3(.025,.008,.075),"83989a",.003)
	# A glancing warm stripe only near each corridor opening.
	var facing:=1. if center.x<0. else -1.
	for side in [-1,1]:
		box(root,Vector3(facing*2.83,-1.36,side*.95),Vector3(.18,.10,.46),"c58b4f",.02)
	lamp(root,Vector3(0,1.38,0),"e9ffff",.72,5.)
	lamp(root,Vector3(-1.5,.7,-1.2),"fff9ee",.18,3.6)
	return root

func corridor_arc(start:float,end:float,color:String)->MeshInstance3D:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 32:
		var a:=lerpf(start,end,float(i)/32.)
		var b:=lerpf(start,end,float(i+1)/32.)
		var p:=Vector3(-1.62,.12+sin(a)*1.71,cos(a)*1.27)
		var q:=Vector3(-1.62,.12+sin(b)*1.71,cos(b)*1.27)
		var r:=Vector3(1.62,p.y,p.z)
		var t:=Vector3(1.62,q.y,q.z)
		for v in [p,r,q,q,r,t]: surface.add_vertex(v)
	surface.generate_normals()
	var node:=part(self,surface.commit(),Vector3.ZERO,color)
	node.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	return node

func pressure_ring(x:float,color:String,radius:float,thickness:float):
	var ring:=hoop(self,0.,radius,thickness,color)
	ring.rotation.z=PI*.5
	ring.position=Vector3(x,.12,0)
	ring.scale=Vector3(1.35,1.,1.)

func hull():
	pole_shell(POLE_HOME)
	industry_shell=pole_shell(POLE_INDUSTRY)
	# The corridor is an enclosed rounded transfer module with lateral windows.
	box(self,Vector3(0,-1.62,0),Vector3(3.45,.22,2.4),PAPER,.08)
	corridor_arc(.38,PI-.38,PAPER)
	corridor_arc(PI+.38,TAU-.38,PAPER)
	var side_a:=corridor_arc(-.38,.38,SHELL)
	var side_b:=corridor_arc(PI-.38,PI+.38,SHELL)
	for pane in [side_a,side_b]:
		pane.material_override=pressure_glass()
		pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-1.52,1.52]:
		pressure_ring(x,DARK,1.29,.10)
		pressure_ring(x,PAPER,1.23,.075)
	for z in [-1.03,1.03]:
		box(self,Vector3(0,-1.39,z),Vector3(3.2,.15,.18),DARK,.035)
		box(self,Vector3(0,-1.30,z),Vector3(3.0,.025,.048),"#83b7b7",.01)
		box(self,Vector3(0,1.45,z*.72),Vector3(2.92,.045,.095),"#d7f0ed",.018)
		for x in [-1.12,-.75,.75,1.12]:
			box(self,Vector3(x,-1.49,z*.70),Vector3(.11,.014,.19),"c58b4f",.008)
	for side in [-1,1]:
		var sign_x:float=side*1.40
		box(self,Vector3(sign_x,1.35,0),Vector3(.09,.17,1.21),DARK,.035)
		var sign:=print_on(self,Vector3(sign_x-side*.061,1.35,0),"INDUSTRIE" if side==1 else "RECHERCHE",.072,"e6f4f3")
		sign.rotation.y=-side*PI*.5
	lamp(self,Vector3(0,1.3,0),"e8ffff",.62,3.5)
	# Locking hatch sits inside the pressure ring, with a central identification panel.
	gate=box(self,Vector3(1.35,0,0),Vector3(.16,2.94,2.05),"dce4e1",.10)
	box(gate,Vector3(-.096,0,0),Vector3(.028,2.64,1.78),DARK,.045)
	box(gate,Vector3(-.12,0,0),Vector3(.035,2.26,1.43),SHELL,.06)
	box(gate,Vector3(-.15,.42,0),Vector3(.02,.24,1.05),"c58b4f",.025)
	print_on(gate,Vector3(-.17,.43,0),"PÔLE INDUSTRIEL",.075,"ffffff").rotation.y=-PI*.5
	print_on(gate,Vector3(-.17,.15,0),"ACCÈS VERROUILLÉ",.045,"53656a").rotation.y=-PI*.5
	gate.visible=true

func station_pole(id:int)->Vector3:
	return POLE_INDUSTRY if id in [2,4,5] else (Vector3.ZERO if id==3 else POLE_HOME)

func position_station(id:int,base:Node3D):
	base.position+=station_pole(id)
	if id==3: base.position=Vector3(0,0,-.85)

func station(i:int):
	if i==6:
		build_laboratory()
		return
	var base = pivot(self,ANGLES[i],STATION_RADIUS)
	position_station(i,base)
	var accent := CYAN
	if i==3:
		accent="#d24c40"
	# Three-dimensional silhouettes identify the stations from across the room.
	var ring:MeshInstance3D
	match i:
		0:
			drum(base,-1.38,.53,.44,PAPER,.48)
			drum(base,-.84,.47,.68,PAPER,.48)
			drum(base,-.43,.57,.18,PAPER,.57)
			ring=hoop(base,-.322,.48,.012,accent)
		1:
			box(base,Vector3(0,-1.21,0),Vector3(.92,.56,.78),PAPER,.09)
			box(base,Vector3(0,-.73,0),Vector3(.72,.40,.65),SHELL,.055)
			for x in [-.29,.29]: box(base,Vector3(x,-.61,.34),Vector3(.11,.23,.04),STEEL,.015)
			ring=box(base,Vector3(0,-.478,.34),Vector3(.59,.025,.04),accent,.009)
		2:
			box(base,Vector3(0,-1.10,0),Vector3(1.13,.77,.71),PAPER,.035)
			for x in [-.39,0.,.39]:
				box(base,Vector3(x,-1.13,.37),Vector3(.27,.53,.035),SHELL,.022)
				box(base,Vector3(x,-.95,.40),Vector3(.12,.025,.025),STEEL,.007)
			box(base,Vector3(0,-.65,0),Vector3(1.25,.12,.79),STEEL,.04)
			ring=box(base,Vector3(0,-.573,.40),Vector3(.84,.018,.02),accent,.006)
		3:
			box(base,Vector3(0,-1.43,0),Vector3(.52,.14,.52),STEEL,.035)
			box(base,Vector3(0,-.89,0),Vector3(.18,.95,.18),PAPER,.035)
			box(base,Vector3(0,-.40,0),Vector3(.45,.12,.42),PAPER,.035)
			ring=box(base,Vector3(0,-.327,.20),Vector3(.32,.021,.022),accent,.008)
		4:
			for x in [-.43,.43]: box(base,Vector3(x,-1.16,0),Vector3(.11,.69,.59),STEEL,.025)
			box(base,Vector3(0,-.77,0),Vector3(1.10,.10,.72),PAPER,.04)
			box(base,Vector3(0,-.98,0),Vector3(.92,.28,.58),SHELL,.03)
			ring=box(base,Vector3(0,-.70,.36),Vector3(.82,.022,.025),accent,.006)
		5:
			box(base,Vector3(0,-1.16,0),Vector3(1.10,.68,.94),PAPER,.075)
			box(base,Vector3(0,-.68,0),Vector3(1.22,.25,1.04),STEEL,.055)
			for x in [-.47,.47]: box(base,Vector3(x,-.25,-.15),Vector3(.09,.55,.09),SHELL,.018)
			ring=box(base,Vector3(0,-.53,.50),Vector3(.96,.025,.035),accent,.007)
	var console := Node3D.new()
	base.add_child(console)
	console.position = Vector3(0,-.606,.516)
	console.rotation.x = -.35
	box(console,Vector3.ZERO,Vector3(.99,.44,.17),PAPER,.07)
	box(console,Vector3(0,0,.077),Vector3(.89,.35,.035),DARK,.035)
	box(console,Vector3(0,0,.101),Vector3(.80,.285,.017),"dcebea",.025)
	print_on(console,Vector3(0,.063,.117),NAMES[i],.065,"34464c")
	var caption := print_on(console,Vector3(0,-.063,.118),"",.049,"167983")
	if i!=3:
		box(base,Vector3(0,-1.445,.377),Vector3(.48,.039,.036),"a9b5b4",.012)
		for x in [-.15,-.05,.05,.15]:
			box(base,Vector3(x,-1.445,.40),Vector3(.040,.012,.009),"65777a",.003)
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
			box(motor,Vector3.ZERO,Vector3(.53,.67,.53),PAPER,.075)
			box(motor,Vector3(0,.0,0),Vector3(.60,.105,.60),STEEL,.035)
			box(motor,Vector3(0,.35,0),Vector3(.46,.065,.46),accent,.026)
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
			drum(motor,-.13,.205,.048,DARK)
			drum(motor,-.076,.105,.08,"#8d2724")
			drum(motor,-.006,.178,.065,"#d52e28")
			drum(motor,.035,.16,.025,"#ff5140",.14)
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

func blueprint(parent:Node3D,center:Vector3,angle:float,title:String,kind:int)->Node3D:
	var sheet:=Node3D.new()
	parent.add_child(sheet)
	sheet.position=center
	sheet.rotation.z=angle
	box(sheet,Vector3.ZERO,Vector3(.34,.45,.014),"fdf9ea",.006)
	print_on(sheet,Vector3(0,.162,.012),title,.032,"334b51")
	for i in 4:
		box(sheet,Vector3(-.055,-.075-i*.032,.011),Vector3(.18-i*.013,.005,.002),"91a3a2",.001)
	if kind==0:
		for j in 3:
			box(sheet,Vector3(0,.06-j*.036,.011),Vector3(.13-j*.025,.026,.004),"6f9196",.002)
		box(sheet,Vector3(.08,.02,.012),Vector3(.004,.13,.004),"69858b",.001)
	else:
		for j in 3:
			var orbit=hoop(sheet,.043,.028+j*.022,.002,"#6f9196")
			orbit.rotation.x=PI*.5
	lab_papers.append(sheet)
	return sheet

func build_laboratory():
	var base=pivot(self,ANGLES[6],LAB_RADIUS)
	position_station(6,base)
	# Worktop with steel legs and integral drawers, angled to face the pilot.
	box(base,Vector3(0,-.76,.10),Vector3(1.48,.10,.73),PAPER,.035)
	for x in [-.60,.60]:
		box(base,Vector3(x,-1.16,.11),Vector3(.095,.75,.49),STEEL,.015)
	box(base,Vector3(-.47,-1.02,.16),Vector3(.35,.39,.45),SHELL,.025)
	for i in 2:
		box(base,Vector3(-.47,-.91-i*.16,.396),Vector3(.30,.13,.026),PAPER,.012)
		box(base,Vector3(-.47,-.91-i*.16,.42),Vector3(.12,.018,.02),STEEL,.004)
	box(base,Vector3(0,-.21,-.12),Vector3(1.42,.82,.055),SHELL,.035)
	box(base,Vector3(0,-.17,-.078),Vector3(1.30,.72,.035),"dce5e4",.017)
	print_on(base,Vector3(0,.165,-.044),"LABORATOIRE",.065,"334b51")
	var caption=print_on(base,Vector3(0,-.57,.12),"PLANS ET RECHERCHES",.033,"167983")
	blueprint(base,Vector3(0,-.11,-.04),-.035,"PLANS",0)
	blueprint(base,Vector3(-.43,-.13,-.04),.07,"PHYSIQUE",1)
	# Loose sheets, a pen, and sealed sample vials on the actual worktop.
	for i in 3:
		var loose=box(base,Vector3(-.07+i*.015,-.698+i*.006,.19-i*.014),Vector3(.31,.006,.42),"fdf9ea",.002)
		loose.rotation.y=-.12+i*.07
	for i in 4:
		box(base,Vector3(-.10,-.674,.12+i*.045),Vector3(.16,.002,.006),"8aa0a0",.001)
	var pen=box(base,Vector3(.16,-.682,.22),Vector3(.025,.025,.23),"526774",.008)
	pen.rotation.y=.35
	for i in 2:
		var vial=drum(base,-.62,.035,.15,"#c6e2df")
		vial.position.x=.60-i*.09
		vial.position.z=-.10
		var cap=drum(base,-.53,.038,.03,STEEL)
		cap.position.x=vial.position.x
		cap.position.z=vial.position.z
	# Microscope: a real articulated optical instrument and its specimen slide.
	var scope=Node3D.new()
	base.add_child(scope)
	scope.position=Vector3(.43,-.68,.22)
	box(scope,Vector3(0,.02,0),Vector3(.32,.055,.34),"aebec1",.025)
	box(scope,Vector3(.07,.20,-.06),Vector3(.10,.33,.13),STEEL,.02)
	var tube=drum(scope,.35,.052,.23,"435a60")
	tube.rotation.x=.38
	ball(scope,Vector3(0,.24,.055),.047,"#a2d4d8")
	box(scope,Vector3(0,.12,.02),Vector3(.20,.025,.17),DARK,.01)
	lab_glass=box(scope,Vector3(0,.14,.035),Vector3(.15,.009,.08),"#83c8c8",.003)
	print_on(base,Vector3(.46,-.45,.29),"ÉCHANTILLONS",.032,"34464c")
	# Small articulated lamp, switchable independently of the cockpit lights.
	box(base,Vector3(-.65,-.676,.29),Vector3(.14,.035,.15),"435a60",.018)
	lab_switch=box(base,Vector3(-.65,-.65,.29),Vector3(.055,.014,.055),"#8ad7d8",.006)
	box(base,Vector3(-.70,-.34,.19),Vector3(.035,.66,.035),STEEL,.008)
	box(base,Vector3(-.62,.02,.19),Vector3(.18,.045,.045),STEEL,.008)
	var light_shape=box(base,Vector3(-.55,.06,.19),Vector3(.23,.06,.12),"#e2ffff",.02)
	lab_lamp=lamp(base,Vector3(-.55,-.03,.20),"fffae5",.34,1.35)
	var rotor=Node3D.new()
	base.add_child(rotor)
	machines[6]={"caption":caption,"lit":light_shape,"rotor":rotor,"lamp":lab_lamp,"color":CYAN,"active":true,"base":base}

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
	var point:=plane_hit(origin,local,-.04)
	if absf(point.x)<.22 and point.y>-.45 and point.y<.14: return 6
	if point.x>-.68 and point.x<-.22 and point.y>-.44 and point.y<.12: return 60
	var near:=plane_hit(origin,local,.30)
	if near.x>.22 and near.x<.75 and near.y>-.78 and near.y<-.32: return 61
	if near.x<-.48 and near.x>-.77 and near.y>-.86 and near.y<-.50: return 62
	if absf(near.x)<.73 and near.y>=-.86 and near.y<-.42: return 6
	return -1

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
	industry_open=state.researched.has("pole:industry")
	gate.visible=not industry_open
	industry_shell.visible=industry_open
	if ghost_material==null:
		ghost_material=StandardMaterial3D.new()
		ghost_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		ghost_material.albedo_color=Color(.63,.86,.87,.28)
		ghost_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	for pair in [[1,"collector"],[2,"automates"],[4,"archives"],[5,"foundry"]]:
		var id:int=pair[0]
		var known:bool=state.known_collector>0 if id==1 else state.researched.has(pair[1])
		var base:Node3D=machines[id].base
		base.visible=known and not station_animations.has(id) and (id==1 or industry_open)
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
		assembly.begin(kind,rocks.create_model(kind,true,false,rocks.launch_counts.get(kind,0)),rocks)
	assembly.step(dt,remaining,total)
	if observing: cabin_layer(assembly)

func update_camera():
	camera.position=Vector3.ZERO if observing else player_position
	rocks.viewer_offset=camera.position
	camera.rotation_degrees = Vector3(pitch,-yaw,0)

func walk(input:Vector2,dt:float):
	if observing or input.is_zero_approx(): return
	var heading:=Basis(Vector3.UP,-deg_to_rad(yaw))
	var movement:=heading*Vector3(input.x,0.,input.y).limit_length(1.)*2.15*dt
	transit.clear()
	travel_station=-1
	var next:=player_position+movement
	if can_stand(next): player_position=next
	target=null
	update_camera()

func can_stand(point:Vector3)->bool:
	if point.distance_to(POLE_HOME)<=WALK_RADIUS: return true
	if industry_open and point.distance_to(POLE_INDUSTRY)<=WALK_RADIUS: return true
	return absf(point.z)<=.89 and point.x>=-POLE_OFFSET and point.x<=(POLE_OFFSET if industry_open else 1.05)

func limit_position(point:Vector3)->Vector3:
	return point if can_stand(point) else POLE_HOME

func travel_to(id:int):
	if not machines.has(id) or not machines[id].base.visible: return
	var center:=station_pole(id)
	var destination:Vector3=center
	if id!=3:
		destination=center+(machines[id].base.position-center).normalized()*1.25
	else: destination=Vector3(0,0,.65)
	transit.clear()
	var current_center:=POLE_HOME if player_position.x<0 else POLE_INDUSTRY
	if current_center!=center or player_position.distance_to(center)>WALK_RADIUS:
		transit.append(Vector3(player_position.x,0,0))
		transit.append(Vector3(center.x,0,0))
	transit.append(destination)
	travel_station=id
	face_station(id)

func advance_transit(dt:float):
	if transit.is_empty() or observing: return
	var goal:Vector3=transit[0]
	player_position=player_position.move_toward(goal,5.5*dt)
	if player_position.distance_to(goal)<.03:
		transit.pop_front()
		if transit.is_empty() and travel_station>=0: face_station(travel_station)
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

func station_heading(id:int)->float:
	if id<0: return 0.
	var direction:Vector3=machines[id].base.position-player_position
	return rad_to_deg(atan2(direction.x,-direction.z))

func face_station(id:int):
	target=station_heading(id)

func face_launch():
	# Entre la bouche du canon et le point de transfert : tout le tir reste à l'écran.
	var direction:Vector3=launcher.MUZZLE.lerp(rocks.transfer_position(),.10)-player_position
	target=rad_to_deg(atan2(direction.x,-direction.z))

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
	advance_transit(dt)
	advance_station_animations(dt)
	clock += dt
	var fabrication_in_view := assembly.kind>=0 and absf(wrapf(yaw-station_heading(5),-180.,180.))<20.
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
		if i==6:
			lab_lamp.light_energy=.34 if lab_lamp_on else 0.
			lab_switch.material_override=material("#8ad7d8" if lab_lamp_on else "#526774")
			lab_glass.material_override=material("#e8ffff" if focus==61 else "#83c8c8")
			for paper_index in lab_papers.size():
				var selected:bool=focus==(6 if paper_index==0 else 60)
				lab_papers[paper_index].scale=lab_papers[paper_index].scale.lerp(Vector3.ONE*(1.025 if selected else 1.),minf(1.,dt*8.))
			continue
		var energy := 1. if m.active else .21
		if i in [0,5]:
			m.rotor.rotate_y(dt*energy*(.31 if i!=0 else .7))
			m.rotor.position.y = .155+sin(clock*1.6+i)*.027
		else:
			m.rotor.position.y = {1:-.21,2:-.23,3:-.19,4:-.64}[i]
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
