extends Control

const CENTER = Vector2(504,429)
const MINT = Color("7dfbe0")
var random := RandomNumberGenerator.new()
var clock := 0.0
var yaw := 0.0
var zoom := 1.0
var pulse := 0.0
var burst := 0.0
var overview := false
var core: MeshInstance3D
var objects := []
var lights := []
var dust := []
var front: Control
var glow: GradientTexture2D
var world: SubViewport
var spin := 1.0

func _ready():
	mouse_filter = MOUSE_FILTER_IGNORE
	random.seed = 7134
	glow = GradientTexture2D.new()
	glow.width = 512
	glow.height = 512
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5,0.5)
	glow.fill_to = Vector2(0.5,0.0)
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0,0.23,0.52,1])
	glow.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0.48),Color(1,1,1,0.14),Color.TRANSPARENT])
	for i in 1150:
		dust.append([Vector2(random.randf_range(0,1440),random.randf_range(0,880)),random.randf_range(0.4,1.35),random.randf_range(0.06,0.52)])
	var container := SubViewportContainer.new()
	container.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(container)
	world = SubViewport.new()
	world.size = Vector2i(1440,880)
	world.transparent_bg = true
	world.msaa_3d = Viewport.MSAA_4X
	container.add_child(world)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 8.8
	camera.position.z = 15
	world.add_child(camera)
	core = rock(1.0,2,true)
	for i in 3:
		lights.append(rock(0.082 if i else 0.105,2,true))
	front = Control.new()
	front.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(front)
	front.draw.connect(draw_front)

func rock(radius: float, detail: int, radiant: bool) -> MeshInstance3D:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := [Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT,Vector3.BACK]
	for i in 4:
		face(mesh,Vector3.UP,corners[i],corners[(i+1)%4],detail,radiant)
		face(mesh,Vector3.DOWN,corners[(i+1)%4],corners[i],detail,radiant)
	var body := MeshInstance3D.new()
	body.mesh = mesh.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("mineral.gdshader")
	mat.set_shader_parameter("radiant",radiant)
	body.material_override = mat
	body.scale = Vector3.ONE*radius
	world.add_child(body)
	return body

func face(mesh: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,depth: int,radiant: bool):
	if depth > 0:
		var ab := (a+b).normalized()
		var ac := (a+c).normalized()
		var bc := (b+c).normalized()
		face(mesh,a,ab,ac,depth-1,radiant)
		face(mesh,ab,b,bc,depth-1,radiant)
		face(mesh,ac,bc,c,depth-1,radiant)
		face(mesh,ab,bc,ac,depth-1,radiant)
		return
	var vertices := []
	for v in [a,b,c]:
		var bump := sin(v.x*8.3+v.y*6.7+v.z*3.2)
		vertices.append(v*(1.0+bump*(0.047 if radiant else 0.22)))
	var normal: Vector3 = (vertices[1]-vertices[0]).cross(vertices[2]-vertices[0]).normalized()
	if normal.dot(a)<0: normal = -normal
	for v in vertices:
		mesh.set_normal(normal)
		mesh.add_vertex(v)

func place(body: MeshInstance3D,p: Vector2,z: float):
	body.position = Vector3((p.x-720)/100.0,(440-p.y)/100.0,z)

func orbit(i: int,t: float) -> Vector2:
	var radius: float = [282,238,203][i]*zoom
	var tilt: float = [-0.39,0.83,-1.47][i]+sin(clock*0.12+i)*0.08+yaw
	return Vector2(cos(t),sin(t)*[0.34,0.43,0.52][i]).rotated(tilt)*radius

func halo(canvas: Control, p: Vector2, width: float, color: Color):
	canvas.draw_texture_rect(glow,Rect2(p-Vector2.ONE*width*0.5,Vector2.ONE*width),false,color)

func paths(canvas: Control, near: bool):
	if overview: return
	for i in 3:
		var points := PackedVector2Array()
		for j in 121:
			var t: float = PI*j/120.0 + (0 if near else PI)
			points.append(CENTER + orbit(i,t))
		canvas.draw_polyline(points,Color(MINT if i != 1 else Color.WHITE,0.53 if near else 0.25),1.25,true)
		var phase := clock*(0.68+i*0.13)+i*2.15
		if (sin(phase)>0) == near:
			var p := CENTER+orbit(i,phase)
			halo(canvas,p,92,Color(MINT,0.52))
			for j in 32:
				canvas.draw_circle(CENTER+orbit(i,phase-j*0.017),2.1-0.048*j,Color(MINT,0.6-0.018*j),true,-1,true)

func _draw():
	draw_rect(Rect2(0,0,1440,880), Color("050c13"))
	halo(self,CENTER,1490,Color("10393f"))
	halo(self,Vector2(95,690),960,Color("0c192c96"))
	for point in dust:
		draw_circle(point[0],point[1],Color(0.78,0.95,1,point[2]),true,-1,true)
	if not overview:
		halo(self,CENTER,615*zoom,Color(MINT,0.25+pulse*0.4))
		halo(self,CENTER,360*zoom,Color(MINT,0.5))
		for i in 130:
			var angle := i*2.39996+clock*(0.04+0.006*(i%9))
			var r := (124+((i*73)%177))*zoom
			draw_circle(CENTER+Vector2.from_angle(angle)*r,0.9+(i%5)*0.22,Color(MINT,0.2+0.1*(i%6)),true,-1,true)
	paths(self,false)

func draw_front():
	paths(front,true)
	if burst>0:
		halo(front,CENTER,1800*(1.1-burst),Color(MINT,burst))
		front.draw_arc(CENTER,800*(1-burst),0,TAU,180,Color(MINT,burst),4,true)

func launch(kind: int,animate := true):
	if objects.size() >= 90:
		var old = objects.pop_front()
		old.body.queue_free()
	var item := rock(1,1,false)
	item.rotation = Vector3(random.randf(),random.randf(),random.randf())*TAU
	objects.append({"body":item,"age":0.0 if animate else 5.0,"kind":kind,
		"angle":random.randf()*TAU,"radius":random.randf_range(255,428),
		"speed":random.randf_range(0.04,0.12),"size":random.randf_range(0.07,0.14)*(2 if kind else 1)})

func explode():
	for entry in objects: entry.body.queue_free()
	objects.clear()
	burst = 1

func _process(dt):
	clock += dt*spin
	burst = maxf(0,burst-dt*0.65)
	pulse = maxf(0,pulse-dt*3)
	place(core,CENTER,0)
	core.rotation = Vector3(clock*0.099,clock*0.24+yaw,clock*0.07)
	core.scale = Vector3.ONE*(0.32 if overview else 1.04+pulse*0.12+0.022*sin(clock*1.6))*zoom
	for i in 3:
		var phase := clock*(0.68+i*0.13)+i*2.15
		var point := orbit(i,phase)
		place(lights[i],CENTER+point,sin(phase)*2.1)
		lights[i].visible = not overview
	for entry in objects:
		entry.age += dt
		var t: float = entry.angle+clock*entry.speed+yaw
		var distance: float = entry.radius*zoom
		var end := Vector2(cos(t),sin(t)*0.72)*distance
		var travel := 1-pow(1-minf(1,entry.age/1.6),3)
		var p := CENTER+end*travel+Vector2(0,-95*sin(travel*PI))
		place(entry.body,p,3.0-2.7*travel)
		entry.body.scale = Vector3.ONE*lerpf(0.52,entry.size*zoom*(1.6 if overview else 1.0),travel)
		entry.body.rotate_y(dt*0.55)
	queue_redraw()
	front.queue_redraw()
