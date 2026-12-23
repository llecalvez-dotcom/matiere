extends Control
## Vue rapprochée. L'astre visé part exactement de sa place et de sa taille dans le
## ciel, puis grandit au milieu du vrai ciel, en plein écran : aucune coupure ni cadre.
## La caméra du télescope et celle de la scène partagent la même orientation : tourner
## autour de l'astre fait défiler les étoiles derrière lui.
const Stellar=preload("stellar.gd")
const Physics=preload("orbital_dynamics.gd")
const C=preload("campaign.gd")
const LENS:=38.
const DISC:=.58          # Part de la hauteur occupée par l'astre à l'arrivée.
const COMPANIONS:=12
var space:Node3D
var rocks:Node3D
var entry:Dictionary={}
var kind:=0
var origin_spot:Dictionary={} # Galaxie peinte dans le ciel, quand c'est elle qu'on a visée.
var view:=SubViewport.new()
var camera:=Camera3D.new()
var picture:=TextureRect.new()
var veil:=ColorRect.new()     # Nuit derrière une galaxie, dont la lumière est diffuse.
var veil_depth:=0.
var skin:=ShaderMaterial.new()
var model:Node3D
var spin:Node3D              # Porte l'orientation de l'astre, puis sa lente rotation.
var span:=1.                 # Diamètre du disque dans un modèle de taille 1.
var travel:=0.               # 0 : vu de l'Arche, 1 : arrivé.
var leaving:=false
var retired:=false
var fade:=0.
var share:=.01               # Part de la hauteur occupée par le modèle entier.
var share_start:=.01
var share_framed:=.6
var share_goal:=.6
var share_aim:=.6            # Suit share_goal en douceur, même pendant l'approche.
var trip:=1.6                # Durée de l'approche : plus longue pour un astre minuscule.
var pace:=0.                 # Vitesse de travel : un demi-tour se fait sans à-coup.
var origin:=Vector3.ZERO     # Départ autre que la place de l'astre dans le ciel.
var held:=.45                # Avancement où l'astre quitte sa place pour le milieu de l'image.
var turned_at:=1.            # Avancement au moment du retour.
var painted:=0.              # Effacement de la galaxie peinte que l'on remplace.
var quality:=1
var phase:=-1
var hole:ShaderMaterial
var tilt:=Basis.IDENTITY     # Plan du disque d'un trou noir.
var galaxy:Node3D
var galaxy_layers:Array=[]
var blast:MeshInstance3D
var extras:Array=[]          # Éléments hors du modèle : queues, trou noir.
var cloud:Node3D
var swelling:=false
var elapsed:=0.
var companions:Array=[]      # [{entry,node,factor,semi_major}]
var clock_scale:=1.
var sunlight:=Vector3(-.7,.4,.5)

## from : place d'un compagnon déjà à l'écran, {direction, share, basis}, ou vide.
func build(owner_space:Node3D,target:Dictionary,spot:Dictionary,level:int,from:={}):
	space=owner_space
	rocks=space.rocks
	entry=target
	origin_spot=spot
	kind=target.kind if spot.is_empty() else int(spot.kind)
	quality=level
	mouse_filter=MOUSE_FILTER_IGNORE
	view.own_world_3d=true
	view.transparent_bg=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][level]
	add_child(view)
	camera.near=.01
	camera.far=6000.
	view.add_child(camera)
	camera.current=true
	veil.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(veil)
	skin.shader=preload("stage.gdshader")
	picture.material=skin
	picture.texture=view.get_texture()
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode=TextureRect.STRETCH_SCALE
	picture.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(picture)
	spin=Node3D.new()
	view.add_child(spin)
	if origin_spot.is_empty(): rocks.update_projection(entry,false)
	compose()
	share_start=apparent_share()
	if not from.is_empty():
		share_start=from.share
		origin=from.direction
		held=.1
		spin.basis=from.basis
	place_light()
	share=share_start
	share_goal=share_framed
	share_aim=share_framed
	trip=clampf(.80+.18*absf(log(share_framed/share_start)),.95,1.8)
	arrange()
	fit()
	pose()
	apply_fade()

## L'image couvre toute la fenêtre, à sa vraie définition : rien ne devient flou.
func fit():
	var area:=Frame.area()
	position=area.position
	size=area.size
	picture.size=size
	veil.size=size
	var pixels:=Vector2(get_window().size) if is_inside_tree() else area.size
	var grain:float=[.62,.85,1.][quality]*(.62 if hole!=null else 1.)
	var wanted:=Vector2i((pixels*grain).clamp(Vector2(320,200),Vector2(3840,2400)))
	if view.size!=wanted: view.size=wanted

const Frame=preload("frame.gd")

func direction()->Vector3:
	return rocks.horizon.heading_of(origin_spot) if not origin_spot.is_empty() else entry.direction

## Taille de l'astre dans le ciel du télescope, rapportée à la hauteur de l'image.
func apparent_share()->float:
	var angle:float
	if not origin_spot.is_empty(): angle=float(origin_spot.size)*.84
	else: angle=float(entry.scale)*float(entry.size_factor)/maxf(.01,entry.render_depth)
	var disc:=angle*.5/tan(deg_to_rad(space.camera.fov*.5))
	return clampf(disc/span,.0035,.9)

func compose():
	for child in spin.get_children():
		spin.remove_child(child)
		child.queue_free()
	for node in extras: node.queue_free()
	extras=[]
	hole=null
	galaxy=null
	galaxy_layers=[]
	blast=null
	cloud=null
	swelling=false
	elapsed=0.
	phase=int(entry.get("phase",0)) if Stellar.is_star(kind) else 0
	var slot:int=entry.slot
	var shown:int=Stellar.remnant_kind(kind,slot) if Stellar.is_star(kind) and phase==3 else kind
	model=Node3D.new()
	spin.add_child(model)
	span=1.
	if shown==13:
		var sheet:=ColorRect.new()
		sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sheet.mouse_filter=MOUSE_FILTER_IGNORE
		hole=ShaderMaterial.new()
		hole.shader=preload("black_hole_view.gdshader")
		sheet.material=hole
		view.add_child(sheet)
		extras.append(sheet)
		span=1.
	elif shown in [16,17]:
		galaxy=preload("galaxy_view.gd").new()
		model.add_child(galaxy)
		galaxy.build(shown,slot,rocks)
		for node in galaxy.find_children("*","MeshInstance3D",true,false):
			if not node.material_override is ShaderMaterial: continue
			if node.mesh is ArrayMesh: galaxy_layers.append(node.material_override)
			else: node.material_override.set_shader_parameter("close",1. if quality>0 else 0.)
		span=.92
	elif kind==10 and phase==2:
		add_body(Stellar.remnant_kind(10,slot),slot,.10)
		blast=MeshInstance3D.new()
		blast.mesh=QuadMesh.new()
		blast.custom_aabb=AABB(-Vector3.ONE,Vector3.ONE*2.)
		blast.material_override=rocks.shaded(preload("stellar_shell.gdshader"),{"style":1,"seed":fmod(slot*1.618,6.2)})
		model.add_child(blast)
	elif Stellar.is_star(kind) and phase==2 and kind!=7: # Une naine rouge s'éteint sans nébuleuse.
		cloud=add_body(14,slot,1.)
		swelling=true
		add_body(kind,slot,.09)
	else:
		var body:=add_body(shown,slot,1.)
		span=float(body.get_meta("margin",1.))
		if shown==14: cloud=body
		if shown==2: tails()
		if kind>=7 and kind<=10 and phase<3 and body.get_child_count()>0: rocks.set_stellar_parameter(body,"phase",float(phase))
	# Le disque remplit l'image, sans que ses anneaux ou son halo en sortent.
	share_framed=minf(DISC/span,1.02) if galaxy==null else 1.62 if shown==16 else 1.6
	if shown==14 or cloud!=null: share_framed=.94
	if shown==13: share_framed=.90
	if shown==15: share_framed=1.75
	veil_depth=.88 if shown==16 else .74 if shown==17 else .35 if cloud!=null else 0.
	# L'astre garde l'orientation qu'il avait dans le ciel.
	var facing:=Basis.IDENTITY
	if galaxy!=null:
		# Un disque se présente de trois quarts, jamais par la tranche.
		var look:Vector3=direction()
		var side:=look.cross(Vector3.UP).normalized() if absf(look.y)<.95 else Vector3.RIGHT
		facing=Basis(side,-(.95+.25*sin(slot*1.7)))*Basis(Vector3.UP,slot*.9)
		if absf(look.y)>.6: facing=Basis(side,-.35)*facing
	elif is_instance_valid(entry.get("body")) and shown!=13:
		facing=entry.body.global_basis.orthonormalized()
	if shown==15:
		# Un système se regarde d'un peu plus haut que le plan de ses planètes.
		var look:Vector3=direction()
		var side:=look.cross(Vector3.UP).normalized() if absf(look.y)<.95 else Vector3.RIGHT
		facing=Basis(side,.42+asin(clampf(look.y,-1.,1.)))
	spin.basis=facing
	if hole!=null:
		# Disque presque par la tranche : c'est là que la lumière courbée se voit le mieux.
		var look:Vector3=direction()
		var across:=look.cross(Vector3.UP).normalized() if absf(look.y)<.97 else Vector3.RIGHT
		var over:=across.cross(look).normalized()
		var axis:=(over*cos(deg_to_rad(14.))-look*sin(deg_to_rad(14.))).rotated(look,.20)
		tilt=Basis(axis.cross(look).normalized(),axis,axis.cross(look).normalized().cross(axis)).orthonormalized()

func add_body(which:int,slot:int,scale_of:float)->Node3D:
	var body:Node3D=rocks.create_model(which,false,true,slot)
	model.add_child(body)
	body.scale=Vector3.ONE*scale_of
	return body

## Une comète montre sa chevelure et ses deux queues, à l'opposé de l'étoile.
func tails():
	var sun:Vector3=rocks.navigation.world_to_ship(rocks.sun_direction)
	var facing:Vector3=-direction()
	var across:=(sun-facing*sun.dot(facing))
	across=across.normalized() if across.length()>.1 else facing.cross(Vector3.UP).normalized()
	var away:=-(across+facing*.35).normalized()
	for dusty in 2:
		var cone:=CylinderMesh.new()
		cone.bottom_radius=.40
		cone.top_radius=2.3 if dusty else .85
		cone.height=8. if dusty else 12.
		cone.cap_top=false
		cone.cap_bottom=false
		cone.radial_segments=56
		cone.rings=12
		var node:=MeshInstance3D.new()
		node.mesh=cone
		node.material_override=rocks.shaded(preload("passage_tail.gdshader"),{"dusty":float(dusty),"seed":float(entry.slot%17)})
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		view.add_child(node)
		extras.append(node)
		var lag:=away.rotated(facing,.16*dusty)
		node.quaternion=Quaternion(Vector3.UP,lag)
		node.position=lag*cone.height*.5
	var coma:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE*3.4
	coma.mesh=quad
	var glow:=StandardMaterial3D.new()
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	glow.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	glow.no_depth_test=false
	var fall:=GradientTexture2D.new()
	fall.fill=GradientTexture2D.FILL_RADIAL
	fall.fill_from=Vector2(.5,.5)
	fall.fill_to=Vector2(1.,.5)
	fall.gradient=Gradient.new()
	fall.gradient.offsets=PackedFloat32Array([0.,.30,1.])
	fall.gradient.colors=PackedColorArray([Color(.70,.86,.95,.42),Color(.62,.82,.94,.16),Color(.6,.8,.95,0.)])
	glow.albedo_texture=fall
	coma.material_override=glow
	coma.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.add_child(coma)
	extras.append(coma)

## Même soleil que dans le ciel, corrigé pour que la face visible ne soit jamais noire.
func place_light():
	var sun:Vector3=rocks.navigation.world_to_ship(rocks.sun_direction)
	var facing:=-start_direction()
	if entry.get("system_orbit",false) and Stellar.is_star(entry.orbit_parent.kind):
		sun=(rocks.physical_position(entry.orbit_parent)-rocks.physical_position(entry)).normalized()
	var lit:=sun.dot(facing)
	# On arrive toujours du côté éclairé, avec un croissant d'ombre pour le relief.
	if lit<.52: sun=(sun+facing*(.52-lit)*1.45).normalized()
	sunlight=sun
	light_up(model,sun)

func light_up(node:Node,toward:Vector3):
	for item in node.find_children("*","MeshInstance3D",true,false):
		if item.material_override is ShaderMaterial:
			item.material_override.set_shader_parameter("orbital_lighting",true)
			item.material_override.set_shader_parameter("orbital_light",toward)
			item.material_override.set_shader_parameter("lift",.07)

# ---- Compagnons en orbite ----

func semi_major(child:Dictionary)->float:
	return child.orbit_initial.length()/(1.-float(child.orbit_eccentricity))

func arrange():
	for item in companions: item.node.queue_free()
	companions=[]
	if not origin_spot.is_empty(): return
	var children:Array=rocks.orbit_children(entry,false).slice(0,COMPANIONS)
	if children.is_empty(): return
	var low:=semi_major(children[0])
	var high:=semi_major(children[-1])
	clock_scale=rocks.orbit_clock(children[0])
	for i in children.size():
		var child:Dictionary=children[i]
		var a:=semi_major(child)
		# Distances comprimées : les orbites restent dans leur ordre, bien séparées.
		var spread:=float(i)/maxf(1.,children.size()-1.)
		if high>low*1.001: spread=lerpf(spread,clampf(log(a/low)/log(high/low),0.,1.),.45)
		var radius:=lerpf(1.15,3.6 if children.size()>3 else 2.4,spread) if children.size()>1 else 1.35
		var body:Node3D=rocks.create_model(child.kind,true,false,child.slot)
		view.add_child(body)
		var ratio:float=float(child.diameter_m)/maxf(1.,entry.diameter_m)
		body.scale=Vector3.ONE*clampf(.05+sqrt(ratio)*.34,.055,.24)
		companions.append({"entry":child,"node":body,"factor":radius/a,"semi_major":a,"size":body.scale.x})

func same_children()->bool:
	if not origin_spot.is_empty(): return true
	var children:Array=rocks.orbit_children(entry,false).slice(0,COMPANIONS)
	if children.size()!=companions.size(): return false
	for i in children.size():
		if companions[i].entry.render_id!=children[i].render_id or not is_equal_approx(companions[i].semi_major,semi_major(children[i])): return false
	return true

func move_companions():
	for item in companions:
		var child:Dictionary=item.entry
		var since:float=(rocks.navigation.time-child.orbit_start)*rocks.orbit_clock(child)
		var at:=Physics.elliptical_position(Vector3.ZERO,child.orbit_initial,child.orbit_axis,child.orbit_mu,since,child.orbit_eccentricity)
		item.node.position=at*item.factor
		# Ils n'apparaissent qu'une fois l'astre assez proche pour les séparer.
		item.node.scale=Vector3.ONE*item.size*smoothstep(.05,.30,share)
		light_up(item.node,-at.normalized() if Stellar.is_star(entry.kind) else sunlight)

# ---- Mouvement ----

## Recul au-delà duquel on revient au ciel.
func widest()->float:
	return .085 if companions.size()>1 else .14

func closest()->float:
	return 5.5 if galaxy!=null else 2.6 if hole!=null else 4. if kind==15 else (1.9 if kind<=5 else 1.45)/span

func zoom(factor:float)->bool:
	if leaving: return true
	var next:=share_goal*factor
	# Un long coup de molette s'arrête sur l'astre bien cadré ; le suivant plonge.
	if travel<.9: next=minf(next,maxf(share_goal,share_framed))
	if next<widest(): return false
	share_goal=clampf(next,widest(),closest())
	return true

func leave():
	if leaving: return
	leaving=true
	turned_at=maxf(.001,travel)
	share_goal=share_aim

## L'astre a été repris pendant le retour : l'approche repart d'où elle en est.
func resume():
	if not leaving: return
	share_start=start_share()
	origin=start_direction()
	leaving=false
	share_goal=share_framed

func retire():
	retired=true

# Point de départ du trajet. Pendant le retour, il glisse vers la place et la taille
# que l'astre a maintenant dans le ciel.
func loosened()->float: return clampf(1.-travel/turned_at,0.,1.) if leaving else 0.
func start_share()->float: return exp(lerpf(log(share_start),log(apparent_share()),loosened())) if leaving else share_start
func start_direction()->Vector3:
	if origin==Vector3.ZERO: return direction()
	return between(origin,direction(),loosened())

## Rotation d'une direction vers l'autre, même quand elles sont opposées.
func between(from:Vector3,to:Vector3,part:float)->Vector3:
	var axis:=from.cross(to)
	axis=axis.normalized() if axis.length()>.001 else camera.basis.y
	return from.rotated(axis,from.angle_to(to)*part).normalized()

func arrived()->bool: return travel>=1. and not leaving
func gone()->bool: return (leaving and travel<=0. and fade<=0.) or (retired and fade<=0.)

func pose():
	var ease_in:=smoothstep(0.,1.,travel)
	camera.fov=lerpf(space.camera.fov,LENS,ease_in)
	camera.basis=space.camera.global_basis
	var forward:=-camera.basis.z
	var toward:=between(start_direction(),forward,smoothstep(held,.96,travel))
	var away:=.5/(share*tan(deg_to_rad(camera.fov*.5)))
	camera.position=-toward*away
	if hole!=null:
		# Loin du trou noir, l'image est calculée à distance fixe puis réduite.
		var units:=away*18.
		var near:=minf(units,60.)
		hole.set_shader_parameter("camera_pos",tilt.inverse()*(-toward*near))
		hole.set_shader_parameter("camera_right",tilt.inverse()*camera.basis.x)
		hole.set_shader_parameter("camera_up",tilt.inverse()*camera.basis.y)
		hole.set_shader_parameter("aspect",size.x/maxf(1.,size.y))
		hole.set_shader_parameter("lens",tan(deg_to_rad(camera.fov*.5))*units/near)
		var local:=camera.basis.inverse()*toward
		if local.z<-.01: hole.set_shader_parameter("center",Vector2(local.x/size.x*size.y,-local.y)/(-local.z*tan(deg_to_rad(camera.fov*.5))))

func apply_fade():
	skin.set_shader_parameter("fade",smoothstep(0.,1.,fade))
	veil.color=Color(.006,.007,.014,veil_depth*smoothstep(0.,1.,fade)*smoothstep(.25,.95,travel))

func advance(dt:float):
	if entry.get("faint",false): rocks.update_projection(entry,false)
	if retired: fade=maxf(0.,fade-dt*3.2)
	elif leaving and travel<=0.: fade=maxf(0.,fade-dt*5.)
	else: fade=minf(1.,fade+dt*(7. if origin_spot.is_empty() else 2.6))
	if (pace>0.)==leaving and travel in [0.,1.]: pace=0.
	pace=move_toward(pace,-1./maxf(.95,trip*.78) if leaving else 1./trip,dt*4.)
	travel=clampf(travel+pace*dt,0.,1.)
	share_aim=exp(lerpf(log(share_aim),log(share_goal),1.-exp(-dt*7.)))
	# Une seule courbe pour l'aller et le retour : on peut changer d'avis en route.
	var t:=pow(travel,.72)
	t=t*t*t*(t*(t*6.-15.)+10.)
	share=exp(lerpf(log(start_share()),log(share_aim),t))
	if not origin_spot.is_empty() and painted!=fade:
		painted=fade
		rocks.horizon.dim(origin_spot.index,smoothstep(0.,1.,fade))
	if arrived() or travel>.3: spin.rotate_y(dt*(.035 if galaxy==null else 0.))
	elapsed+=dt
	if is_instance_valid(blast):
		var growth:=1.-exp(-elapsed/3.5)
		blast.scale=Vector3.ONE*lerpf(.12,1.5,growth)
		blast.material_override.set_shader_parameter("progress",growth*.8)
		blast.material_override.set_shader_parameter("opacity",.8+exp(-elapsed/2.))
	if is_instance_valid(cloud):
		cloud.rotate_y(dt*.05)
		if swelling: cloud.scale=Vector3.ONE*lerpf(.72,1.05,smoothstep(0.,6.,elapsed))
	for layer in galaxy_layers: layer.set_shader_parameter("particle_gain",.55*smoothstep(.02,.55,share))
	if Stellar.is_star(kind) and origin_spot.is_empty() and int(entry.get("phase",0))!=phase:
		# L'étoile change d'état sous nos yeux, sans changer de taille d'un coup.
		var before:=span
		var framed:=share_goal/share_framed
		compose()
		share_aim*=before/span
		share*=before/span
		share_goal=clampf(share_framed*framed,widest(),closest())
		light_up(model,sunlight)
	if not companions.is_empty(): move_companions()
	if origin_spot.is_empty() and is_instance_valid(entry.get("body")): entry.body.visible=leaving and travel<=.02
	fit()
	pose()
	apply_fade()

func _exit_tree():
	if origin_spot.is_empty():
		if is_instance_valid(entry.get("body")): entry.body.visible=true
	elif is_instance_valid(rocks): rocks.horizon.dim(origin_spot.index,0.)

## Place d'un compagnon à l'écran, d'où partira sa propre vue rapprochée.
func departure(child:Dictionary)->Dictionary:
	for item in companions:
		if not is_same(item.entry,child) or camera.is_position_behind(item.node.position): continue
		var at:=camera.unproject_position(item.node.position)*size/Vector2(view.size)+position
		item.node.hide()
		return {"direction":Frame.ray(space.camera,at),"basis":item.node.basis.orthonormalized(),
			"share":item.node.scale.x*.5/tan(deg_to_rad(camera.fov*.5))/-(camera.basis.inverse()*(item.node.position-camera.position)).z}
	return {}

## Compagnons visibles : [centre à l'écran, rayon, astre], dans le repère de l'interface.
func marks()->Array:
	var result:=[]
	var scale_of:=size/Vector2(view.size)
	for item in companions:
		if camera.is_position_behind(item.node.position): continue
		var at:=camera.unproject_position(item.node.position)*scale_of+position
		var reach:float=item.node.scale.x*.5*440./tan(deg_to_rad(camera.fov*.5))/maxf(.05,item.node.position.distance_to(camera.position))
		# Caché derrière l'astre ?
		var hidden:bool=item.node.position.distance_to(camera.position)>camera.position.length() and at.distance_to(Vector2(720,440))<share*span*440.
		if not hidden: result.append([at,reach,item.entry])
	return result

func body_at(point:Vector2)->Dictionary:
	var best:Dictionary={}
	var least:=INF
	for mark in marks():
		var gap:float=point.distance_to(mark[0])
		if gap<maxf(26.,mark[1]+10.) and gap<least:
			least=gap
			best=mark[2]
	return best
