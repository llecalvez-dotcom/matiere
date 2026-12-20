extends SceneTree

const Gravity=preload("res://gravity_tree.gd")
const Physics=preload("res://orbital_dynamics.gd")

func _initialize():
	var tree=Gravity.new()
	var solar_mass:=1.98847e30
	var earth_distance:=149597870700.
	var source={"id":1,"position":Vector3.ZERO,"mass":solar_mass,"softening":6.957e8,"diffuse":false}
	tree.rebuild([source])
	var acceleration:=tree.acceleration(Vector3(earth_distance,0,0))
	assert(acceleration.x<0. and absf(acceleration.length()-.00593)<.00002)
	assert(tree.acceleration(Vector3.ZERO,1)==Vector3.ZERO)
	var rng:=RandomNumberGenerator.new()
	rng.seed=1234
	var sources:Array=[]
	for i in 1000:
		var position:=Vector3(rng.randf_range(-1000.,1000.),rng.randf_range(-1000.,1000.),rng.randf_range(-1000.,1000.))
		sources.append({"id":i,"position":position,"mass":rng.randf_range(1e8,1e10),"softening":1.,"diffuse":false})
	tree.rebuild(sources)
	var worst:=0.
	for i in range(0,1000,77):
		var position:Vector3=sources[i].position
		var direct:=Vector3.ZERO
		for sample in sources:
			if sample.id!=i: direct+=Gravity.sphere_field(position,sample.position,sample.mass,sample.softening)
		var approximated:=tree.acceleration(position,i)
		var error:=approximated.distance_to(direct)/maxf(1e-10,direct.length())
		worst=maxf(worst,error)
	assert(worst<.10)
	# A passing third mass changes the acceleration of an orbiting body.
	var base:=[{"id":1,"position":Vector3.ZERO,"mass":1e12,"softening":20.,"diffuse":false}]
	tree.rebuild(base)
	var position:=Vector3(1000.,0.,0.)
	var first:=tree.acceleration(position)
	base.append({"id":2,"position":Vector3(1400.,500.,0.),"mass":5e11,"softening":10.,"diffuse":false})
	tree.rebuild(base)
	var perturbed:=tree.acceleration(position)
	assert(perturbed.y>0. and perturbed.distance_to(first)>0.)
	var center:=Vector3(0.,0.,0.)
	assert(Gravity.sphere_field(center,center,1e12,10.).is_zero_approx())
	var cosmic_distance:=1e23
	var cosmic_field:=Gravity.field(Vector3(cosmic_distance,0,0),Vector3.ZERO,1e15*solar_mass,1e21)
	assert(is_finite(Gravity.distance(Vector3(cosmic_distance,0,0),Vector3.ZERO)) and cosmic_field.x<0. and cosmic_field.is_finite())
	print("Champ Barnes-Hut : accélération terrestre ",acceleration.length()," m/s², erreur maximale ",worst*100.," %, perturbation à trois corps validée")
	quit()
