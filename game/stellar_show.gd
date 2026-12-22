extends Node3D
## Fins de vie des étoiles, vues de l'Arche. Une étoile de type solaire souffle son
## enveloppe ; une étoile massive s'effondre, explose et laisse un astre compact.
## Les règles et les durées de vie sont dans stellar.gd, l'horloge dans rocks.gd.

const Stellar=preload("stellar.gd")
const LIMIT:=6           # Enveloppes dessinées en même temps.
const COLLAPSE:=2.4      # Chute du cœur, avant l'éclair.
const LINGER:=[260.,300.] # Durée de l'enveloppe après la mort de l'étoile.
const FADE:=45.
const RESPITE:=90.
var rocks:Node3D
var shows:Array=[]
var quad:=QuadMesh.new()
var serial:=0
var light_energy:=0.
var softness:=1. # Éclairs adoucis à la demande du joueur.
var light_direction:=Vector3.FORWARD

func _init():
	quad.size=Vector2.ONE

func sheet(shader:Shader,values:Dictionary)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=quad
	node.material_override=rocks.shaded(shader,values)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb=AABB(-Vector3.ONE,Vector3.ONE*2.)
	add_child(node)
	return node

func has_show(entry:Dictionary)->bool:
	return entry.get("show_id",0)>0

func begin(entry:Dictionary,age:=0.):
	if entry.get("show_id",0)!=0 or entry.kind<8: return
	if shows.size()>=LIMIT:
		# Une grande population explose sans cesse : on laisse à chaque enveloppe
		# le temps d'être regardée avant d'en montrer une autre.
		if shows[0].age<RESPITE:
			entry.show_id=-1
			return
		finish(shows[0])
	serial+=1
	entry.show_id=serial
	var style:=1 if entry.kind==10 else 0
	var show:={"entry":entry,"style":style,"age":age,"dead":0.,"from":float(entry.get("swell",1.)),"core":null,"flash":null,
		"shell":sheet(preload("stellar_shell.gdshader"),{"style":style,"seed":fmod(entry.slot*1.618,6.2),"family":float(entry.kind),"opacity":0.})}
	if style==1 and age<COLLAPSE: show.flash=sheet(preload("stellar_flash.gdshader"),{"turn":fmod(entry.slot*.7,1.)})
	shows.append(show)
	place(show)

func finish(show:Dictionary):
	for key in ["shell","core","flash"]:
		if is_instance_valid(show[key]): show[key].queue_free()
	show.entry.show_id=-1
	show.entry.swell=Stellar.swell(show.entry.kind,show.entry.phase)
	shows.erase(show)

func clear():
	while not shows.is_empty(): finish(shows[0])
	light_energy=0.

func advance(dt:float):
	light_energy=0.
	for show in shows.duplicate():
		if show.entry.get("merged",false):
			finish(show)
			continue
		show.age+=dt
		if show.entry.phase>=3: show.dead+=dt
		if show.dead>LINGER[show.style]+FADE: finish(show)
		else: place(show)

# Diamètre de l'enveloppe à l'écran, pour l'entourer sans la masquer.
func span(entry:Dictionary)->float:
	for show in shows:
		if show.entry==entry: return show.shell.scale.x if show.shell.visible else 0.
	return 0.

func core_model(show:Dictionary):
	if show.core!=null: return
	var kind:=Stellar.remnant_kind(show.entry.kind,show.entry.slot)
	show.core=rocks.create_model(kind,false,false,show.entry.slot)
	rocks.tag_family(show.core,show.entry.kind)
	add_child(show.core)

func place(show:Dictionary):
	var entry:Dictionary=show.entry
	if entry.get("faint",false): rocks.update_projection(entry,false)
	var at:Vector3=rocks.render_position(entry)
	var depth:float=entry.render_depth
	var star:float=entry.scale*entry.size_factor
	var material:ShaderMaterial=show.shell.material_override
	var gone:=1.-smoothstep(LINGER[show.style],LINGER[show.style]+FADE,show.dead)
	var size:=0.
	if show.style==1:
		var t:float=show.age-COLLAPSE
		if t<0.:
			entry.swell=lerpf(show.from,.16,pow(show.age/COLLAPSE,2.6))
			show.shell.hide()
		else:
			entry.swell=.02
			show.shell.show()
			var growth:=1.-exp(-t/7.)
			size=maxf(star*13.,depth*.17)*(.05+.95*growth)*(1.+t/500.)
			material.set_shader_parameter("progress",clampf(growth*.75+t/900.,0.,1.))
			material.set_shader_parameter("opacity",smoothstep(0.,.5,t)*gone*(.75+.9*exp(-t/14.)))
			core_model(show)
			if is_instance_valid(show.flash):
				var burst:=(1.5*exp(-t/.9)+.42*exp(-t/6.))*softness
				show.flash.position=at
				show.flash.scale=Vector3.ONE*depth*1.5
				show.flash.material_override.set_shader_parameter("strength",burst)
				if burst>light_energy:
					light_energy=burst
					light_direction=at.normalized()
				if burst<.004:
					show.flash.queue_free()
					show.flash=null
	else:
		var t:float=show.age
		var growth:=1.-exp(-t/24.)
		entry.swell=lerpf(show.from,.34,smoothstep(0.,30.,t))
		if is_instance_valid(entry.body) and t>4. and entry.phase==2: rocks.set_stellar_parameter(entry.body,"phase",2.+smoothstep(4.,34.,t))
		size=maxf(star*9.5,depth*.19)*(.10+.90*growth)*(1.+t/900.)
		material.set_shader_parameter("progress",growth)
		material.set_shader_parameter("opacity",smoothstep(0.,7.,t)*gone*.95)
		if entry.phase>=3: core_model(show)
	show.shell.position=at
	show.shell.scale=Vector3.ONE*maxf(size,.0001)
	if show.core!=null:
		# Le résidu réel est minuscule : on le grossit juste assez pour le voir.
		show.core.visible=not entry.get("residual_visual",false)
		show.core.position=at
		show.core.scale=Vector3.ONE*maxf(star*.30,depth*(.020 if entry.kind==10 else .013))*maxf(.02,gone)
		if entry.kind==10: show.core.rotation=Vector3(.5,show.age*1.7,.35)
