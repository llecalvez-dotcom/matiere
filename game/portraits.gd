extends Node
## Une photographie par famille, prise une seule fois sur le vrai modèle du jeu.
const SIZE:=224
var rocks:Node3D
var views:Dictionary={}
var refresh_in:=1.6 # Le relief des roches est calculé en arrière-plan au démarrage.

func image(kind:int)->ViewportTexture:
	if not views.has(kind): views[kind]=photograph(kind)
	return views[kind].get_texture()

func photograph(kind:int)->SubViewport:
	var view:=SubViewport.new()
	view.size=Vector2i(SIZE,SIZE)
	view.own_world_3d=true
	view.msaa_3d=Viewport.MSAA_4X
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(view)
	var environment:=Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("070d12")
	var camera:=Camera3D.new()
	camera.environment=environment
	camera.position=Vector3(0.,0.,3.1)
	camera.fov=[22.,22.,22.,21.,21.,21.,28.,17.,17.,17.,18.,16.,12.,26.,22.,22.,21.,21.][kind]
	view.add_child(camera)
	camera.current=true
	var model:Node3D=rocks.create_model(kind,true,false,0)
	view.add_child(model)
	model.rotation=Vector3(.62,.3,-.2) if kind in [13,15,16,17] else Vector3(.2,.65,-.13)
	return view

func _process(dt):
	if refresh_in<=0.:
		# Les portraits manquants se prennent ensuite un par un : les demander tous à la
		# première ouverture de la Fonderie figeait l'image.
		for kind in rocks.C.NAMES.size():
			if not views.has(kind):
				image(kind)
				return
		set_process(false)
		return
	refresh_in-=dt
	if refresh_in>0.: return
	for kind in views: views[kind].render_target_update_mode=SubViewport.UPDATE_ONCE
