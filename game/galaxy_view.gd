extends Node3D
## Instanced-in-one-draw analytic GPU orbit illustration. The CPU seeds the
## star distribution once; the GPU handles motion, twinkle and dust.
const STAR_COUNT=160000
const DUST_COUNT=5200
const STARS=preload("galaxy_particles.gdshader")

func build(kind:int,slot:int=0):
	var random:=RandomNumberGenerator.new()
	random.seed=9137+kind*113+slot*7
	if kind==17:
		var positions:=[Vector3(-.29,.04,.16),Vector3(.28,-.12,-.14),Vector3(.06,.17,.27),Vector3(-.04,-.24,-.26),Vector3(-.25,.20,-.22),Vector3(.31,.17,.19),Vector3(.03,-.08,.05)]
		for i in positions.size():
			var galaxy:=Node3D.new()
			add_child(galaxy)
			galaxy.position=positions[i]
			galaxy.scale=Vector3.ONE*random.randf_range(.19,.28)
			galaxy.rotation=Vector3(random.randf_range(-.8,.8),random.randf_range(0.,TAU),random.randf_range(-.7,.7))
			var spiral:=i%3!=0
			make_layer(galaxy,random,18000,false,spiral)
			if spiral: make_layer(galaxy,random,800,true)
	else:
		make_layer(self,random,STAR_COUNT,false)
		make_layer(self,random,DUST_COUNT,true)

func make_layer(parent:Node3D,rng:RandomNumberGenerator,count:int,is_dust:bool,spiral:=true):
	var vertices:=PackedVector3Array()
	var colors:=PackedColorArray()
	var data:=PackedVector2Array()
	vertices.resize(count)
	colors.resize(count)
	data.resize(count)
	for i in count:
		var bulge:=not is_dust and rng.randf()<(.095 if spiral else .32)
		var radius:=-.19*log(1.-rng.randf()*(1.-exp(-.50/.19)))
		if not bulge and rng.randf()<.24: radius=sqrt(rng.randf())*.49
		var angle:=rng.randf_range(0.,TAU)
		var height:=rng.randfn(0.,.015+radius*.023)
		if bulge:
			radius=absf(rng.randfn(0.,.062))
			height=rng.randfn(0.,.052)
		elif spiral and rng.randf()<(.93 if is_dust else .83):
			# Logarithmic spiral arms with turbulent scatter and a small pitch.
			var arm:=rng.randi_range(0,1)
			angle=arm*PI+2.7*log(maxf(radius,.032)/.055)+rng.randfn(0.,.24+radius*.26)
			if is_dust: angle+=.30
		if not spiral: height=rng.randfn(0.,.065+radius*.12)
		var warmth:=clampf(1.-radius*2.,0.,1.)
		var color:=Color("7898ef").lerp(Color("f4d0a1"),pow(warmth,1.8))
		if bulge or not spiral: color=Color("fff0d4").lerp(Color("dbaf7a"),rng.randf()*.5)
		elif rng.randf()<.06: color=Color("ecb6d6").lerp(Color("a8dcf5"),rng.randf())
		if is_dust: color=color.lerp(Color("a58bc7"),.55)
		color.a=rng.randf_range(.20,.65) if is_dust else rng.randf_range(.18,.58) if bulge else rng.randf_range(.26,.86)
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
	particle_node.custom_aabb=AABB(Vector3(-.6,-.24,-.6),Vector3(1.2,.48,1.2))
	particle_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material:=ShaderMaterial.new()
	material.shader=STARS
	material.set_shader_parameter("dust",is_dust)
	material.set_shader_parameter("rotation_rate",.095 if is_dust else .072)
	material.set_shader_parameter("particle_gain",.90 if is_dust else .9)
	particle_node.material_override=material
	parent.add_child(particle_node)
