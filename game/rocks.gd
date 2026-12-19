extends Node3D
# A shared set of relief meshes and a seamless fine-grain material.
var objects := []
var meshes := {}
var rng := RandomNumberGenerator.new()
var texture := NoiseTexture2D.new()

func _ready():
	rng.seed = 31211
	var noise := FastNoiseLite.new()
	noise.frequency = 0.041
	noise.fractal_octaves = 6
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	texture.width = 512
	texture.height = 512
	texture.noise = noise
	texture.seamless = true

func shape(key:int, asteroid:bool) -> ArrayMesh:
	if meshes.has(key): return meshes[key]
	var noise := FastNoiseLite.new()
	noise.seed = 3761+key
	noise.frequency = 2.4
	noise.fractal_octaves = 5
	var craters := []
	for i in (15 if asteroid else 3):
		var dir := Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
		craters.append(Vector4(dir.x,dir.y,dir.z,rng.randf_range(.11,.39)))
	var sphere := SphereMesh.new()
	sphere.radius = 1
	sphere.height = 2
	sphere.radial_segments = 120 if asteroid else 72
	sphere.rings = 75 if asteroid else 48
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
		verts[i] = v*radius
	data[Mesh.ARRAY_VERTEX] = verts
	var model := ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	meshes[key] = model
	return model

func launch(kind:int, animate:=true):
	if objects.size()>=90:
		objects.pop_front().body.queue_free()
	var item := MeshInstance3D.new()
	item.mesh = shape(kind*5+rng.randi_range(0,4),kind==1)
	item.rotation = Vector3(rng.randf(),rng.randf(),rng.randf())*TAU
	var mat := ShaderMaterial.new()
	mat.shader = preload("mineral.gdshader")
	mat.set_shader_parameter("regolith",texture)
	mat.set_shader_parameter("seed_shift",rng.randf()*15.)
	mat.set_shader_parameter("tint",Color("bfb6a8") if kind else Color("939daa"))
	item.material_override = mat
	add_child(item)
	var size := rng.randf_range(.45,.81) if kind else rng.randf_range(.16,.33)
	var v := Vector3(1.15,.84,1.) if kind else Vector3(1.28,.6,.82)
	objects.append({"body":item,"age":0.0 if animate else 7.0,"delay":.52,
		"drift":rng.randf_range(.018,.046),"phase":rng.randf()*TAU,
		"center":rng.randf_range(-.047,.047),"dist":rng.randf_range(11.,19.),
		"axis":Vector3(rng.randf(),rng.randf(),rng.randf()).normalized(),"scale":v*size})

func clear_all():
	for obj in objects: obj.body.queue_free()
	objects.clear()

func _process(dt):
	for obj in objects:
		obj.age += dt
		var t:float = maxf(0.,obj.age-obj.delay)
		var a:float = obj.phase+obj.drift*t
		var dest:Vector3 = Vector3(.54*sin(a),.139*cos(a*1.6)+obj.center+.049,-1.)*obj.dist
		var flight := smoothstep(1.35,5.75,t)
		var p := Vector3(-1.85,-2.8,-4.1).lerp(Vector3(.14,.02,-4.85),smoothstep(0.,1.62,t))
		p = p.lerp(dest,flight)
		p.y += .68*sin(flight*PI)
		obj.body.position = p
		obj.body.scale = obj.scale*(1.+(1.-smoothstep(1.4,4.,t))*.55)
		obj.body.rotate(obj.axis,dt*(.11+.54*(1.-flight)))
