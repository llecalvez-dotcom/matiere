extends Node3D
## Instanced-in-one-draw analytic GPU orbit illustration. The CPU seeds the
## star distribution once; the GPU handles motion, twinkle and dust.
const STAR_COUNT=70000
const STARS=preload("galaxy_particles.gdshader")

func build(kind:int,slot:int,rocks:Node3D):
	var random:=RandomNumberGenerator.new()
	random.seed=9137+kind*113+slot*7
	if kind==17:
		for i in 11:
			var member:=Node3D.new()
			add_child(member)
			var bearing:=i*2.399963+random.randf()*.6
			var reach:=0. if i==0 else .14+.33*sqrt(i/11.)
			member.position=Vector3(cos(bearing)*reach,random.randf_range(-.20,.20) if i>0 else 0.,sin(bearing)*reach)
			member.scale=Vector3.ONE*(.36 if i==0 else random.randf_range(.12,.25))
			member.rotation=Vector3(random.randf_range(-.9,.9),random.randf()*TAU,random.randf_range(-.8,.8))
			disk(member,rocks,kind,slot,i)
			make_layer(member,random,2600,rocks.Variety.galaxy(kind,slot,i) if i>0 else {"arms":2.,"pitch":.3,"elliptical":1.})
	else:
		disk(self,rocks,kind,slot,0)
		make_layer(self,random,STAR_COUNT,rocks.Variety.galaxy(kind,slot))

# Le disque porte les bras et la poussière ; les particules donnent l'épaisseur.
func disk(parent:Node3D,rocks:Node3D,kind:int,slot:int,member:int):
	var plane:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE*1.06
	plane.mesh=quad
	plane.rotation.x=-PI*.5
	plane.material_override=rocks.galaxy_material(kind,slot,member,2)
	plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(plane)

func make_layer(parent:Node3D,rng:RandomNumberGenerator,count:int,look:Dictionary):
	var vertices:=PackedVector3Array()
	var colors:=PackedColorArray()
	var data:=PackedVector2Array()
	vertices.resize(count)
	colors.resize(count)
	data.resize(count)
	var spheroid:bool=look.elliptical>.5
	for i in count:
		var bulge:=spheroid or rng.randf()<.20
		var radius:=minf(.5,-.16*log(1.-rng.randf()*.95))
		var angle:=rng.randf()*TAU
		var height:=rng.randfn(0.,.008+radius*.012)
		var color:=Color("8fb0ff").lerp(Color("ffd9a8"),clampf(1.-radius*2.6+rng.randf_range(-.3,.3),0.,1.))
		if bulge:
			var direction:=Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()*absf(rng.randfn(0.,.13 if spheroid else .05))
			radius=Vector2(direction.x,direction.z).length()
			angle=atan2(direction.z,direction.x)
			height=direction.y*.75
			color=Color("ffe6c2").lerp(Color("eab47c"),rng.randf()*.6)
		color.a=rng.randf_range(.10,.42)
		vertices[i]=Vector3(cos(angle)*radius,height,sin(angle)*radius)
		colors[i]=color
		data[i]=Vector2(clampf(radius*2.,0.,1.),rng.randf())
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=data
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS,arrays)
	var particle_node:=MeshInstance3D.new()
	particle_node.mesh=mesh
	particle_node.custom_aabb=AABB(Vector3(-.6,-.3,-.6),Vector3(1.2,.6,1.2))
	particle_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material:=ShaderMaterial.new()
	material.shader=STARS
	material.set_shader_parameter("rotation_rate",.010)
	material.set_shader_parameter("particle_gain",.55)
	particle_node.material_override=material
	parent.add_child(particle_node)
