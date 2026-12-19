extends Node3D
const ANGLES = [51.,102.,154.,-154.,-102.,-51.]
const NAMES = ["MATIÈRE","COLLECTEUR","ATOMES","BIG BANG","ARCHIVES","FONDERIE"]
const PAPER = "dce6e6"
const SHELL = "93aeb9"
const STEEL = "47606c"
const DARK = "172734"
const INK = "08141e"
const AMBER = "ed9031"
const CYAN = "#66fff3"
const GOLD = "#ffb05a"
var mats := {}
var boxes := {}
var machines := []
var camera := Camera3D.new()
var rocks := preload("rocks.gd").new()
var prologue := MeshInstance3D.new()
var light := OmniLight3D.new()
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
var main_light: DirectionalLight3D

func _ready():
	font.font_names = PackedStringArray(["Avenir Next","Helvetica Neue","Arial"])
	font.font_weight = 650
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("bedbea")
	env.ambient_light_energy = .31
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
	lamp(self,Vector3(0,1.15,.28),"ecfcff",1.33,5.9)
	lamp(self,Vector3(0,-.55,-2.62),"42cfff",.36,3.8)
	add_child(light)
	light.position = Vector3(0,.29,-1.47)
	light.omni_range = 5.
	light.light_energy = 0
	hull()
	for i in 6: station(i)
	update_camera()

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
	for i in 145:
		var angle := deg_to_rad(-72.+i)
		var dy := sign_y*(.32*pow(absf(angle)/1.257,2.)+.61*pow(absf(angle)/1.257,8.))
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
	drum(self,-1.66,3.94,.15,DARK)
	drum(self,-1.573,2.52,.045,STEEL)
	drum(self,-1.544,2.35,.04,DARK)
	drum(self,1.95,4.,.14,DARK)
	for y in [-1.52,1.83]:
		hoop(self,y,2.81,.16,STEEL)
		hoop(self,y,2.58,.054,INK)
		hoop(self,y,2.55,.018,CYAN)
		hoop(self,y,1.14,.043,STEEL)
	hoop(self,1.65,2.55,.12,PAPER)
	hoop(self,1.575,2.49,.045,"#d4faff")
	for i in 24:
		var panel = pivot(self,i*15,2.99)
		box(panel,Vector3(0,-1.38,0),Vector3(.774,.29,1.22),SHELL,.069)
		box(panel,Vector3(0,-1.21,.2),Vector3(.51,.05,.22),DARK)
		box(panel,Vector3(0,1.71,0),Vector3(.77,.33,1.15),SHELL,.07)
		box(panel,Vector3(0,1.53,.1),Vector3(.54,.075,.46),INK)
		box(panel,Vector3(0,1.49,.12),Vector3(.39,.038,.086),"#e2ffff")
		if i>=5 and i<=19:
			box(panel,Vector3(0,.07,-.57),Vector3(.97,3.42,.27),STEEL,.09)
			box(panel,Vector3(0,.32,-.4),Vector3(.83,2.17,.23),SHELL,.1)
			box(panel,Vector3(0,.36,-.29),Vector3(.71,1.74,.092),PAPER,.042)
			box(panel,Vector3(0,-.94,-.36),Vector3(.8,.61,.35),DARK,.06)
			for j in 4: box(panel,Vector3(0,.82+.068*j,-.23),Vector3(.39,.032,.046),DARK)
			box(panel,Vector3(.432,.1,-.28),Vector3(.03,1.53,.047),CYAN)
			box(panel,Vector3(0,-.21,-.236),Vector3(.68,.079,.03),AMBER)
			print_on(panel,Vector3(0,.48,-.235),"%02d" % (i-4),.21,STEEL)
	# lower coaming and upper canopy
	lip(3.21,-1.77,.91,.39,DARK,1.)
	lip(2.94,-1.19,.28,.59,SHELL,1.)
	lip(2.89,-1.15,.047,.18,INK,1.)
	lip(2.88,-1.11,.02,.1,CYAN,1.)
	lip(2.96,-.99,.145,.49,PAPER,1.)
	lip(3.07,-.85,.074,.31,INK,1.)
	lip(3.2,-.78,.025,.14,STEEL,1.)
	lip(3.24,1.12,.69,.38,DARK,-1.)
	lip(3.11,1.095,.11,.44,INK,-1.)
	lip(2.96,1.18,.19,.56,PAPER,-1.)
	lip(2.94,1.355,.075,.19,STEEL,-1.)
	lip(2.925,1.38,.025,.11,CYAN,-1.)
	lip(2.89,1.43,.46,.59,DARK,-1.)
	for side in [-1,1]:
		for angle in [38,67,77,128,180]:
			if angle==180 and side==1: continue
			var post = pivot(self,angle*side,3.08)
			var wide := .145 if angle==38 else .33
			box(post,Vector3(0,.23,0),Vector3(wide,2.98,.25),INK,.06)
			box(post,Vector3(0,.23,.09),Vector3(wide*.64,2.86,.19),SHELL,.05)
			box(post,Vector3(0,.18,.19),Vector3(.03,1.74,.018),STEEL)
			for end in [-1,1]:
				box(post,Vector3(0,.18+end*.995,.02),Vector3(wide*1.83,.56,.47),PAPER,.09)
				box(post,Vector3(0,.18+end*.89,.26),Vector3(wide*1.32,.08,.04),AMBER)
		for j in 7:
			var clamp_node = pivot(self,side*(6.+j*4.),2.94)
			box(clamp_node,Vector3(0,-.977+.004*j*j,.042),Vector3(.094,.031,.034),INK)
	var bridge = pivot(self,0,2.67)
	box(bridge,Vector3(0,-1.166,0),Vector3(1.48,.65,.49),SHELL,.12)
	box(bridge,Vector3(0,-1.035,.069),Vector3(1.34,.4,.45),INK,.095)
	print_on(bridge,Vector3(0,-1.003,.305),"A   R   C   H   E     /     0 1",.081,"e0fcff")
	for i in [-1,1]: box(bridge,Vector3(.546*i,-1.,.303),Vector3(.085,.021,.01),CYAN)
func station(i:int):
	var base = pivot(self,ANGLES[i],2.22)
	var accent := CYAN if i in [0,2,4] else GOLD
	drum(base,-1.34,.74,.38,INK,.65)
	hoop(base,-1.18,.63,.039,STEEL)
	drum(base,-.99,.64,.31,PAPER,.52)
	hoop(base,-.9,.554,.032,AMBER)
	drum(base,-.71,.51,.28,DARK,.62)
	drum(base,-.504,.665,.207,PAPER,.685)
	drum(base,-.38,.68,.064,INK)
	drum(base,-.34,.54,.04,STEEL)
	var ring := hoop(base,-.351,.63,.016,accent)
	var console := Node3D.new()
	base.add_child(console)
	console.position = Vector3(0,-.606,.564)
	console.rotation.x = -.35
	box(console,Vector3.ZERO,Vector3(1.05,.44,.255),PAPER,.09)
	box(console,Vector3(0,0,.088),Vector3(.945,.367,.145),DARK,.063)
	box(console,Vector3(0,0,.149),Vector3(.868,.304,.041),INK)
	print_on(console,Vector3(0,.063,.174),NAMES[i],.073,"f6ffff")
	var caption := print_on(console,Vector3(0,-.06,.175),"",.052,accent)
	for side in [-1,1]:
		box(console,Vector3(side*.464,0,.139),Vector3(.023,.16,.025),accent)
		var arm = pivot(base,side*76.,.556)
		box(arm,Vector3(0,-.148,0),Vector3(.126,.45,.144),DARK,.04)
		box(arm,Vector3(0,-.108,0),Vector3(.15,.26,.17),PAPER,.047)
		box(arm,Vector3(0,.03,0),Vector3(.106,.037,.122),accent)
		for j in 3:
			box(console,Vector3(.359*side,-.052+.052*j,.174),Vector3(.048,.015,.013),accent)
	var motor := Node3D.new()
	base.add_child(motor)
	motor.position.y = .155
	var reflector = lamp(base,Vector3(0,.13,.24),accent,.68,1.43)
	machines.append({"caption":caption,"lit":ring,"rotor":motor,"lamp":reflector,"color":accent,"active":true})
	match i:
		0:
			core = motor
			atom = ball(motor,Vector3.ZERO,.145,"#bdfff4")
			for j in 3:
				var track := hoop(motor,0,.37+.029*j,.008,CYAN)
				track.rotation = Vector3(j*PI/3.,0,.47+j*.21)
				ball(track,Vector3(.37+.029*j,0,0),.04,"#eaffff")
			for j in 4: hoop(base,-.31+.03*j,.32-.04*j,.012,accent)
		1:
			for j in 3:
				var unit = pivot(motor,120*j,.236)
				drum(unit,-.04,.157,.826,INK)
				drum(unit,.0,.135,.74,accent)
				for k in 6:
					drum(unit,-.33+.126*k,.17,.082,PAPER)
				drum(unit,.36,.158,.09,STEEL)
			drum(motor,.465,.472,.119,PAPER,.395)
			drum(motor,.535,.315,.039,AMBER)
		2:
			for j in 8:
				var v := Vector3(cos(j*2.39),sin(j*3.79),sin(j*2.39))*.156
				ball(motor,v,.132,PAPER if j%2==0 else AMBER)
			for j in 2:
				var loop := hoop(motor,0,.401,.016,accent)
				loop.rotation.z = .67+j*PI*.5
				ball(loop,Vector3(.401,0,0),.052,accent)
		3:
			for j in 4:
				var ring2 := hoop(motor,0,.49-.096*j,.034,STEEL if j%2==0 else AMBER)
				ring2.rotation = Vector3(1.57,.35*j,.05)
				hoop(ring2,0,.449-.096*j,.01,accent)
			ball(motor,Vector3.ZERO,.145,INK)
		4:
			for j in 5:
				var plate = pivot(motor,72*j,.339)
				box(plate,Vector3.ZERO,Vector3(.365,.624,.091),PAPER,.044)
				box(plate,Vector3(0,0,-.044),Vector3(.293,.54,.047),DARK)
				for row in 6:
					box(plate,Vector3(0,.16-row*.067,-.072),Vector3(.167 if row%3 else .097,.017,.009),accent)
			hoop(motor,.366,.36,.026,STEEL)
		5:
			for j in 3:
				var jaw = pivot(motor,j*120.+60,.381)
				box(jaw,Vector3(0,-.051,0),Vector3(.293,.804,.17),STEEL,.067)
				box(jaw,Vector3(0,.113,.044),Vector3(.323,.45,.198),PAPER,.059)
				box(jaw,Vector3(0,.023,.139),Vector3(.202,.208,.051),AMBER)
			for k in 4: hoop(motor,-.29+.106*k,.265,.012,accent)
			var sample = MeshInstance3D.new()
			sample.mesh = rocks.shape(0,false)
			sample.material_override = material(STEEL)
			sample.scale = Vector3(.199,.161,.218)
			motor.add_child(sample)

func update_camera():
	camera.rotation_degrees = Vector3(pitch,-yaw,0)

func turn(dx:float,dy:float):
	target = null
	yaw = wrapf(yaw+dx,-180.,180.)
	pitch = clampf(pitch+dy,-35.,31.)
	update_camera()

func face_station(id:int):
	target = 0. if id<0 else ANGLES[id]

func hit(point:Vector2) -> int:
	# Projection through a fixed logical canvas. Intersect each console's local volume.
	var xy := (point-Vector2(720,440))*tan(deg_to_rad(camera.fov*.5))/440.
	var ray := camera.basis*Vector3(xy.x,-xy.y,-1.)
	for i in 6:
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
	rocks.clear_all()
	burst = 1.
	face_station(-1)

func _process(dt):
	clock += dt
	if target!=null:
		var diff := wrapf(float(target)-yaw,-180.,180.)
		var factor := 1.-exp(-dt*9.)
		yaw = wrapf(yaw+diff*factor,-180.,180.)
		pitch = lerpf(pitch,-7.,factor)
		if absf(diff)<.03 and absf(pitch+7.)<.03: target = null
		update_camera()
	for i in machines.size():
		var m = machines[i]
		var energy := 1. if m.active else .21
		m.rotor.rotate_y(dt*energy*(.31 if i!=0 else .7))
		m.rotor.position.y = .155+sin(clock*1.6+i)*.027
		m.lit.material_override = material("#ffffff" if focus==i else (m.color if m.active else STEEL))
		m.lamp.light_energy = (.24+.08*sin(clock*2.7))*energy+(.6 if i==focus else .0)
	pulse = maxf(0,pulse-dt*3.)
	core.scale = Vector3.ONE*(1.+pulse*.12)
	atom.scale = Vector3.ONE*(.93+.055*sin(clock*3.)+pulse*.26)
	if burst>0.:
		burst = maxf(0.,burst-dt*.72)
		light.light_color = Color("89fffc")
		light.light_energy = burst*9.
