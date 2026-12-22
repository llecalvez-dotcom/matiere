extends Node3D
## The time loom gathers chaotic filaments through a narrow core and braids them.
const PALETTE=[Color("b4cfb9"),Color("eeb47b"),Color("b1a6ed"),Color("f7f0d7"),Color("9fb8a6")]

func _ready():
	var shader:=ShaderMaterial.new()
	shader.shader=preload("loom.gdshader")
	var lines:=SurfaceTool.new()
	lines.begin(Mesh.PRIMITIVE_LINES)
	var random:=RandomNumberGenerator.new()
	random.seed=88031
	for thread in 192:
		var phase:=random.randf_range(0.,TAU)
		var radius:=random.randf_range(.09,.43)
		var start:=random.randf_range(-.91,-.68)
		var end:=random.randf_range(.75,.87)
		var twist:=random.randf_range(1.4,4.8)
		var color:Color=PALETTE[thread%PALETTE.size()].lerp(Color.WHITE,random.randf_range(0.,.45))
		var prior:=Vector3.ZERO
		for k in 89:
			var t:=float(k)/88.
			var x:=lerpf(start,end,t)
			var r:=lerpf(radius,.035,smoothstep(0.,.48,t))
			r+=smoothstep(.48,.78,t)*(.055+radius*.12)
			var angle:=phase+t*twist+smoothstep(.50,1.,t)*TAU*1.25+sin(t*12.+phase)*.3*(1.-smoothstep(.0,.44,t))
			var pos:=Vector3(x,cos(angle)*r,sin(angle)*r)
			if k>0:
				for point in [prior,pos]:
					lines.set_color(color)
					lines.set_uv(Vector2(t,float(thread)/192.))
					lines.add_vertex(point)
			prior=pos
	var filaments:=MeshInstance3D.new()
	filaments.mesh=lines.commit()
	filaments.material_override=shader
	add_child(filaments)
	var metal:=StandardMaterial3D.new()
	metal.albedo_color=Color("a7b3b3")
	metal.metallic=.55
	metal.roughness=.38
	var core_color:=StandardMaterial3D.new()
	core_color.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	core_color.albedo_color=Color("f7e8c5")
	for i in 7:
		var x:=lerpf(-.53,.61,float(i)/6.)
		var radius:=lerpf(.25,.112,smoothstep(-.55,-.03,x))
		if x>.06: radius+=smoothstep(.06,.61,x)*.063
		var torus:=TorusMesh.new()
		torus.inner_radius=radius-.012
		torus.outer_radius=radius+.012
		torus.rings=32
		torus.ring_segments=12
		var frame:=MeshInstance3D.new()
		frame.mesh=torus
		frame.material_override=core_color if i==3 else metal
		frame.rotation.z=PI/2.
		frame.position.x=x
		add_child(frame)
	for i in 6:
		var angle:=TAU*i/6.
		var a:=Vector3(-.53,cos(angle)*.25,sin(angle)*.25)
		var b:=Vector3(.61,cos(angle)*.175,sin(angle)*.175)
		var rod:=MeshInstance3D.new()
		var cylinder:=CylinderMesh.new()
		cylinder.top_radius=.006
		cylinder.bottom_radius=.006
		cylinder.height=a.distance_to(b)
		rod.mesh=cylinder
		rod.material_override=metal
		add_child(rod)
		rod.position=(a+b)*.5
		rod.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	var core:=MeshInstance3D.new()
	var sphere:=SphereMesh.new()
	sphere.radius=.045
	sphere.height=.09
	core.mesh=sphere
	core.material_override=core_color
	add_child(core)
