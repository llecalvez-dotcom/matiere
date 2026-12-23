extends SceneTree
## Modèles célestes, assemblage et tir : dimensions, variété, stabilité et nettoyage.
## godot --headless --path game --script res://tests/celestial_models.gd
const SAVE="user://test-celestial-models.json"

func _initialize(): run.call_deferred()

func signature(rocks:Node3D,kind:int,slot:int)->String:
	var model:Node3D=rocks.create_model(kind,true,false,slot)
	var result:=""
	var pending:Array=[model]
	while not pending.is_empty():
		var node:Node=pending.pop_back()
		pending.append_array(node.get_children())
		if node is MeshInstance3D:
			result+=str(node.transform,node.mesh.get_aabb())
			if node.material_override is ShaderMaterial:
				for key in ["seed","tint","color_a","color_b","world_type","form","arms","ice"]:
					result+=str(node.material_override.get_shader_parameter(key))
	model.free()
	return result

func run():
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	var game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	game.enter_ship()
	game.state.solved=[0]
	game.close_dialog()
	game.state.sound=false
	var space=game.space
	var rocks:Node3D=space.rocks
	for kind in 18:
		var seen:Dictionary={}
		for slot in 12:
			var model:Node3D=rocks.create_model(kind,false,false,slot)
			var bounds:AABB=rocks.mesh_bounds(model)
			if kind==15:
				# Un système : son étoile au centre, et toutes ses planètes dans le volume réservé.
				assert(bounds.size.x>.15 and bounds.get_center().length()<.01)
				var parts:=[]
				rocks.collect_meshes(model,Transform3D.IDENTITY,parts)
				assert(parts.size()>=4)
				for item in parts: assert(item.transform.origin.length()<.5,"Planète hors du système, rang %d" % slot)
				model.free()
				seen[signature(rocks,kind,slot)]=true
				continue
			var extent:=maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
			assert(absf(extent-1.)<.01,"Diamètre unitaire, famille %d rang %d : %f" % [kind,slot,extent])
			model.free()
			seen[signature(rocks,kind,slot)]=true
		# Un rang redonne toujours le même corps, et deux rangs diffèrent (trou noir excepté).
		assert(signature(rocks,kind,5)==signature(rocks,kind,5))
		assert(kind==13 or seen.size()==12,"Variété insuffisante, famille %d : %d" % [kind,seen.size()])
	# Assemblage complet des 18 familles.
	var slowest:=0
	for kind in 18:
		var started:=Time.get_ticks_msec()
		space.update_fabrication(kind,8.,8.,.016)
		slowest=maxi(slowest,Time.get_ticks_msec()-started)
		var assembly=space.assembly
		assert(assembly.kind==kind and assembly.phase=="assembling" and not assembly.model.visible)
		space.update_fabrication(kind,.4,8.,.016)
		assert(assembly.phase=="materializing" and assembly.model.visible)
		for i in 30: space.update_fabrication(kind,0.,8.,.1)
		assert(assembly.phase=="ready" and assembly.mesh.visible_instance_count==0)
		assert(is_equal_approx(assembly.model.scale.x,assembly.LAB_DIAMETER))
		for material in assembly.material_layers:
			if assembly.staging==1: assert(is_zero_approx(material.get_shader_parameter("glow")))
			if assembly.staging==2: assert(is_equal_approx(material.get_shader_parameter("ignition"),1.))
		space.assembly.clear()
	# Tir de chaque famille : charge dans le rail, vol, arrivée, nettoyage.
	for kind in 18:
		var entry:Dictionary=space.launch_body(kind,false)
		var start:float=rocks.FIRE_TIME
		entry.age=start-.12
		rocks._process(.001)
		# Un débris est sa propre charge : il occupe le rail, pas plus gros qu'elle.
		assert(entry.body.visible==entry.direct and (not entry.direct or entry.body.scale.x<=rocks.LOAD_SIZE+.01))
		if not entry.direct: assert(entry.payload.visible and entry.payload.position.distance_to(rocks.MUZZLE)>.5)
		entry.age=start+.25
		rocks._process(.001)
		space.launcher._process(0.)
		assert(entry.trail.visible and entry.trail.mesh.get_surface_count()==1)
		entry.age=rocks.FLIGHT_END+.2
		rocks._process(.001)
		assert(entry.body.visible and (entry.direct or entry.portal.visible and not entry.payload.visible))
		# Un astre arrive éclairé du côté du joueur, jamais en silhouette noire.
		var skins:Array=[] if kind>=7 and kind<=10 else rocks.skins_of(entry).duplicate()
		var toward:Vector3=(rocks.viewer_offset-entry.body.position).normalized()
		for skin in skins: assert(skin.get_shader_parameter("orbital_lighting") and skin.get_shader_parameter("orbital_light").dot(toward)>.5,"Arrivée éclairée, famille %d" % kind)
		# Ni la taille ni l'orientation ne sautent quand l'astre prend sa place.
		var pause:float=(entry.duration-.002-entry.age)/40.
		for i in 40: rocks._process(pause)
		var pose:Transform3D=entry.body.transform
		var final:=Basis(rocks.facing(entry))
		assert(pose.basis.get_rotation_quaternion().angle_to(final.get_rotation_quaternion())<.01,"Rotation à la pose, famille %d" % kind)
		assert(absf(pose.basis.x.length()/(entry.scale*entry.size_factor)-1.)<.02,"Taille à la pose, famille %d" % kind)
		entry.age=rocks.FLIGHT_END+20.
		for i in 3: rocks._process(.001)
		assert(entry.settled and rocks.flights.is_empty() and not is_instance_valid(entry.trail))
		for skin in skins: assert(not skin.get_shader_parameter("orbital_lighting"),"Lumière du ciel une fois posé, famille %d" % kind)
		space.launcher.stop_fire()
	# Le canon se déploie, recule au tir puis disparaît.
	var fired:Dictionary=space.launch_body(1,false)
	space.launcher.update_mechanism(1.02)
	assert(space.launcher.mechanism.visible and space.launcher.barrel.position.y>=-.01)
	space.launcher.update_mechanism(rocks.FIRE_TIME+.12)
	assert(space.launcher.flash.visible and space.launcher.barrel.position.y<0. and space.launcher.spark_mesh.visible_instance_count>0)
	fired.age=fired.duration+1.
	for i in 3: rocks._process(0.)
	space.launcher._process(0.)
	assert(not space.launcher.mechanism.visible and fired.trail==null)
	# La lumière suit l'étoile la plus brillante, et l'évolution atteint la couronne.
	for i in 8: rocks.update_sunlight(1.)
	assert(rocks.sun_direction.dot(rocks.FAR_SUN.normalized())<.999)
	for entry in rocks.stellar_entries:
		if entry.kind>9 or not is_instance_valid(entry.body): continue
		entry.phase=1
		rocks.apply_stellar_phase(entry)
		var surface:Node=entry.body.get_child(0)
		assert(is_equal_approx(surface.material_override.get_shader_parameter("phase"),1.))
		assert(is_equal_approx(surface.get_child(0).material_override.get_shader_parameter("phase"),1.))
	# Une reprise de partie redonne les mêmes corps aux mêmes rangs.
	var layout:Array=rocks.save_layout()
	var before:Dictionary=rocks.launch_counts.duplicate()
	rocks.clear_all()
	rocks.restore_layout(layout)
	assert(not rocks.objects.is_empty() and rocks.launch_counts==before)
	print("Modèles célestes validés : 18 familles, 12 rangs, assemblage (%d ms au pire), tir et reprise." % slowest)
	game.queue_free()
	await process_frame
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	quit()
