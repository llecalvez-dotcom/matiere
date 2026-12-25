extends Node
## Premier rendu de tout ce qui peut apparaître en jeu, dans de minuscules vues
## invisibles. Sans cela, chaque matière est compilée quand le joueur la voit
## pour la première fois, et l'image se fige un instant.
const LAYER:=1<<18 # Couche vue seulement par ces caméras.
var frames:=0
var props:=Node3D.new()
var launcher:Node3D

func build(game):
	var space=game.space
	space.add_child(props)
	var x:=0.
	for kind in 18:
		# La qualité est un réglage de la même matière : le modèle simple suffit.
		var model:Node3D=space.rocks.create_model(kind,false,false,0)
		model.position=Vector3(x-10.,40.,0.)
		x+=1.
		props.add_child(model)
	for style in [[2,"corps"],[0,"essaim"],[16,"corps"]]:
		var model:Node3D=game.passages.sample(style[0],style[1])
		model.position=Vector3(x-10.,40.,0.)
		x+=1.
		props.add_child(model)
	var damage:Node3D=game.threats.sample()
	damage.position=Vector3(x-10.,40.,0.)
	props.add_child(damage)
	var glow:Node3D=game.duties.sample()
	glow.position=Vector3(x-9.,40.,0.)
	props.add_child(glow)
	# Le sillage d'un tir, dont le ruban n'existe qu'en vol.
	var ribbon:=PlaneMesh.new()
	var tones:=ribbon.get_mesh_arrays()
	var pale:=PackedColorArray()
	pale.resize(tones[Mesh.ARRAY_VERTEX].size())
	pale.fill(Color(1,1,1,.5))
	tones[Mesh.ARRAY_COLOR]=pale
	var strip:=ArrayMesh.new()
	strip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,tones)
	var trail:=MeshInstance3D.new()
	trail.mesh=strip
	trail.material_override=space.rocks.trail_material
	trail.position=Vector3(0.,44.,0.)
	trail.rotation.x=PI*.5
	props.add_child(trail)
	for item in props.find_children("*","GeometryInstance3D",true,false): item.layers=LAYER
	if props.get_child_count()>0: look(space,Vector3(0,40,22),0.,LAYER,95.)
	# Le canon déployé, son éclair et sa lueur ; puis la carte, dans son propre monde.
	launcher=space.launcher
	launcher.rehearse(true,LAYER)
	look(space,launcher.MUZZLE+Vector3(0,.5,7.),0.,LAYER,80.)
	var map:=preload("universe_map.gd").new()
	add_child(map)
	map.hide()
	map.rehearse(space.rocks)
	# Le livre ouvert : ses pages imprimées, une gravure, une photo et une feuille en vol.
	var reader:=preload("reader.gd").new()
	add_child(reader)
	reader.hide()
	reader.build(game)
	reader.rehearse()
	# La vignette du trou noir, la plus lourde, est prise dès maintenant.
	game.portraits.image(13)
	# Les feuilles du bureau, posées avant le premier regard.
	game.sync_desk()
	# Le tour de chaque pôle, puis le corridor.
	for home in [space.POLE_HOME,space.POLE_INDUSTRY]:
		for yaw in [0.,90.,180.,270.]: look(space,home,yaw,(1<<20)-1-LAYER,95.)

func look(space:Node3D,from:Vector3,yaw:float,mask:int,fov:float):
	var view:=SubViewport.new()
	view.size=Vector2i(48,32)
	view.msaa_3d=space.get_viewport().msaa_3d
	view.world_3d=space.get_world_3d()
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(view)
	var camera:=Camera3D.new()
	camera.fov=fov
	camera.far=space.camera.far
	camera.near=space.camera.near
	camera.cull_mask=mask
	camera.position=from
	camera.rotation_degrees.y=-yaw
	view.add_child(camera)
	camera.current=true

func _process(_dt):
	frames+=1
	if frames>3:
		if is_instance_valid(launcher): launcher.rehearse(false,1)
		props.queue_free()
		queue_free()
