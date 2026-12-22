extends Node
## Premier rendu de tout ce qui peut apparaître en jeu, dans de minuscules vues
## invisibles. Sans cela, chaque matière est compilée quand le joueur la voit
## pour la première fois, et l'image se fige un instant.
const LAYER:=1<<18 # Couche vue seulement par ces caméras.
var frames:=0
var props:=Node3D.new()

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
	for item in props.find_children("*","GeometryInstance3D",true,false): item.layers=LAYER
	if props.get_child_count()>0: look(space,Vector3(0,40,22),0.,LAYER,95.)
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
		props.queue_free()
		queue_free()
