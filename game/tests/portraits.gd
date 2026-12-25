extends SceneTree
## Outil : peint les portraits de l'Atlas, en grand, à partir des modèles du jeu.
## Aucun filtre : c'est l'astre tel qu'on le voit au télescope, recalculé au double de la taille.
## godot --path game --script res://tests/portraits.gd [-- <dossier> [noms…]]
const Stellar=preload("res://stellar.gd")
const Night=preload("res://tests/atlas_sky.gd")
const WIDE:=1540
var game:Node
var rocks:Node3D
var folder:="res://atlas_portraits"

func _initialize(): run.call_deferred()

## clé -> [famille, exemplaire, phase, part de la hauteur, lacet, hauteur du regard, format]
static func portraits()->Dictionary:
	var list:={
		"astre_0":[0,4,0,.50,.5,.2,460], "astre_2":[2,5,0,.17,.4,.1,460], "astre_5":[5,3,0,.74,.4,.12,460],
		"astre_7":[7,2,0,.70,.3,.1,460], "astre_8":[8,2,0,.72,.3,.1,460], "astre_10":[10,3,0,.68,.3,.1,460],
		"astre_11":[11,2,0,.46,.3,.1,460], "astre_12":[12,3,0,.40,.5,.2,460], "astre_13":[13,0,0,.0,.35,.17,460],
		"astre_14":[14,3,0,.92,.3,.2,460], "astre_15":[15,4,0,1.75,.2,.40,460], "astre_17":[17,2,0,.98,.3,.75,460],
		"chronique_17":[17,5,0,1.35,.9,.8,318], "chronique_13":[13,0,0,.0,1.1,.10,318], "chronique_16":[16,3,0,1.7,.9,.42,318]}
	for kind in 18: list["nom_%d" % kind]=[kind,0,0,[.70,.74,.17,.78,.78,.74,.70,.60,.66,.72,.74,.40,.36,0.,.94,1.75,1.22,1.0][kind],.45,[.2,.15,.1,.05,.1,.1,.08,.1,.1,.1,.1,.1,.2,.26,.2,.36,.40,.80][kind],460]
	list["nom_51"]=[6,1,0,.70,.4,.1,460]
	for kind in range(7,11):
		for phase in range(1,4): list["vie_%d_%d" % [kind,phase]]=[kind,[1,1,5,1][kind-7],phase,[0,[.52,.76,.80,.86][kind-7],[.60,.92,.92,.95][kind-7],.44][phase],.3,.12,460]
	list["reste_0"]=[12,1,0,.32,-.5,.25,460]
	list["reste_1"]=[13,0,0,.0,-.3,.33,460]
	list["reste_2"]=[14,6,0,1.05,.8,.1,460]
	return list

func run():
	game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path="user://portraits-qa.json"
	root.add_child(game)
	game.state.sound=false
	rocks=game.space.rocks
	var asked:=Array(OS.get_cmdline_user_args())
	if not asked.is_empty(): folder=asked.pop_front()
	var list:=portraits()
	for key in list if asked.is_empty() else asked:
		var began:=Time.get_ticks_msec()
		var image:=await paint(key,list[key])
		image.save_jpg(folder.path_join(key+".jpg"),.94)
		print("%s · %d ms" % [key,Time.get_ticks_msec()-began])
	quit()

func paint(key:String,item:Array)->Image:
	var kind:int=item[0]
	var slot:int=item[1]
	var phase:int=item[2]
	var format:=Vector2(616,item[6])
	var pixels:=Vector2i(format*WIDE/616.*2.)
	var sheet:=SubViewport.new()
	sheet.size=pixels
	sheet.disable_3d=true
	sheet.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(sheet)
	var sky:=Night.new()
	sky.seed_at=hash(key)
	sheet.add_child(sky)
	sky.size=pixels
	var view:=SubViewport.new()
	view.size=pixels
	view.own_world_3d=true
	view.transparent_bg=true
	view.msaa_3d=Viewport.MSAA_4X
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	sheet.add_child(view)
	var picture:=TextureRect.new()
	picture.texture=view.get_texture()
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	var skin:=ShaderMaterial.new()
	skin.shader=preload("res://stage.gdshader")
	skin.set_shader_parameter("fade",1.)
	picture.material=skin
	sheet.add_child(picture)
	picture.size=pixels
	var camera:=Camera3D.new()
	camera.fov=26.
	camera.near=.01
	camera.far=4000.
	view.add_child(camera)
	camera.current=true
	var shown:int=Stellar.remnant_kind(kind,slot) if Stellar.is_star(kind) and phase==3 else kind
	var span:=1.
	var toward:=Vector3(-.66,.40,.64).normalized()
	var turn:=Basis(Vector3.UP,item[4])
	if shown==13:
		var hole:=ColorRect.new()
		hole.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var material:=ShaderMaterial.new()
		material.shader=preload("res://black_hole_view.gdshader")
		hole.material=material
		view.add_child(hole)
		var spot:=Vector3(sin(item[4])*cos(item[5]),sin(item[5]),cos(item[4])*cos(item[5]))*31.
		var frame:=Basis.looking_at(-spot,Vector3.UP.rotated(spot.normalized(),.22))
		for pair in [["camera_pos",spot],["camera_right",frame.x],["camera_up",frame.y],["aspect",format.x/format.y],["lens",.34]]: material.set_shader_parameter(pair[0],pair[1])
	elif shown in [16,17]:
		var galaxy:Node3D=preload("res://galaxy_view.gd").new()
		view.add_child(galaxy)
		galaxy.build(shown,slot,rocks)
		for node in galaxy.find_children("*","MeshInstance3D",true,false):
			if node.material_override is ShaderMaterial: node.material_override.set_shader_parameter("particle_gain" if node.mesh is ArrayMesh else "close",.55 if node.mesh is ArrayMesh else 1.)
		galaxy.basis=Basis(Vector3.BACK,.18)*Basis(Vector3.RIGHT,item[5])*turn
		span=.92
	elif kind==10 and phase==2:
		var blast:=MeshInstance3D.new()
		blast.mesh=QuadMesh.new()
		blast.custom_aabb=AABB(-Vector3.ONE,Vector3.ONE*2.)
		blast.material_override=rocks.shaded(preload("res://stellar_shell.gdshader"),{"style":1,"seed":fmod(slot*1.618,6.2),"progress":.50,"opacity":1.})
		view.add_child(blast)
		var left:=body(view,Stellar.remnant_kind(10,slot),slot,phase)
		left.scale=Vector3.ONE*.07
	else:
		var main:=body(view,14 if Stellar.is_star(kind) and phase==2 and kind!=7 else shown,slot,phase)
		span=float(main.get_meta("margin",1.))
		main.basis=Basis(Vector3.RIGHT,item[5])*turn*main.basis
		if Stellar.is_star(kind) and phase==2 and kind!=7:
			span=1.
			body(view,kind,slot,phase).scale=Vector3.ONE*.055
		if shown==0: swarm(view,slot)
		if shown==2: tails(view,toward)
	light(view,toward)
	camera.position.z=.5*span/(maxf(.05,item[3])*tan(deg_to_rad(13.)))
	if shown==2: camera.position+=Vector3(1.05,-.40,0.)*camera.position.z*.115
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	var image:=sheet.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.resize(WIDE,roundi(WIDE*format.y/format.x),Image.INTERPOLATE_LANCZOS)
	sheet.queue_free()
	return image

func body(view:Node,kind:int,slot:int,phase:int)->Node3D:
	var model:Node3D=rocks.create_model(kind,false,true,slot)
	view.add_child(model)
	if kind>=7 and kind<=10 and model.get_child_count()>0: rocks.set_stellar_parameter(model,"phase",float(phase))
	return model

# Un débris n'est jamais seul : ses éclats flottent autour de lui.
func swarm(view:Node,slot:int):
	var random:=RandomNumberGenerator.new()
	random.seed=5
	for i in 15:
		var chip:=body(view,0,slot+7+i*3,0)
		var way:=Vector2.from_angle(i*2.399963)*random.randf_range(.62,1.12)
		chip.position=Vector3(way.x*1.25,way.y*.78,random.randf_range(-1.6,.5))
		chip.scale*=random.randf_range(.05,.17)
		chip.rotation=Vector3(random.randf()*TAU,random.randf()*TAU,0.)

func tails(view:Node,toward:Vector3):
	var away:=-(Vector3(toward.x,toward.y,0.).normalized()+Vector3(0,0,.35)).normalized()
	for dusty in 2:
		var cone:=CylinderMesh.new()
		cone.bottom_radius=.42
		cone.top_radius=2.5 if dusty else .85
		cone.height=8. if dusty else 12.
		cone.cap_top=false
		cone.cap_bottom=false
		cone.radial_segments=96
		cone.rings=24
		var node:=MeshInstance3D.new()
		node.mesh=cone
		node.material_override=rocks.shaded(preload("res://passage_tail.gdshader"),{"dusty":float(dusty),"seed":5.})
		view.add_child(node)
		var lag:=away.rotated(Vector3.BACK,.16*dusty)
		node.quaternion=Quaternion(Vector3.UP,lag)
		node.position=lag*cone.height*.5

	# La chevelure : un halo de gaz qui fond autour du noyau.
	for item in [[9.,.55],[4.6,.60],[2.3,.50]]:
		var coma:=MeshInstance3D.new()
		var quad:=QuadMesh.new()
		quad.size=Vector2.ONE*item[0]
		coma.mesh=quad
		var glow:=StandardMaterial3D.new()
		glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		glow.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
		var fall:=GradientTexture2D.new()
		fall.width=512
		fall.height=512
		fall.fill=GradientTexture2D.FILL_RADIAL
		fall.fill_from=Vector2(.5,.5)
		fall.fill_to=Vector2(1.,.5)
		fall.gradient=Gradient.new()
		fall.gradient.offsets=PackedFloat32Array([0.,.18,.45,1.])
		fall.gradient.colors=PackedColorArray([Color(.70,.88,.92,item[1]),Color(.62,.84,.90,item[1]*.48),Color(.55,.78,.88,item[1]*.13),Color(.5,.75,.9,0.)])
		glow.albedo_texture=fall
		coma.material_override=glow
		view.add_child(coma)

func light(view:Node,toward:Vector3):
	for item in view.find_children("*","MeshInstance3D",true,false):
		if item.material_override is ShaderMaterial:
			item.material_override.set_shader_parameter("orbital_lighting",true)
			item.material_override.set_shader_parameter("orbital_light",toward)
			item.material_override.set_shader_parameter("lift",.05)
