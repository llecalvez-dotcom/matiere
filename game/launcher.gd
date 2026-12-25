extends Node3D
# Catapulte électromagnétique extérieure : trois rails fins et une suite d'anneaux
# accélérateurs. L'axe Y local est l'axe de tir.
const MOUNT := Vector3(0.,-1.74,-1.45)
const AXIS := Vector3(0.,.573576,-.819152)
const LENGTH := 3.05
const LOAD_HEIGHT := .62
const COILS := 7
const MUZZLE := MOUNT+AXIS*LENGTH
const FIRE_TIME := 1.30
const TRANSFER_TIME := 2.45
const RETRACT_TIME := 3.65
const SHOT_INTERVAL := .39
const C = preload("campaign.gd")
var mechanism := Node3D.new()
var barrel := Node3D.new()
var charge_coils:Array[MeshInstance3D]=[]
var charge_materials:Array[StandardMaterial3D]=[]
var flash := MeshInstance3D.new()
var flash_material := ShaderMaterial.new()
var glow_light := OmniLight3D.new()
var player := AudioStreamPlayer.new()
var reports:Array[AudioStreamPlayer]=[] # Les détonations d'une salve se recouvrent.
var heard := 0
signal fired(weight:float,share:float)
var sparks := MultiMeshInstance3D.new()
var spark_mesh := MultiMesh.new()
const SPARK_COUNT := 96
var charge_audio:AudioStreamWAV
var shot_audio:AudioStreamWAV
var current := {}
var sounded := false
var shots:Array=[]
var fired_index := -1
var fired_quantity := "0"
var total_quantity := "0"
var sound_enabled := true

func _ready():
	add_child(mechanism)
	mechanism.rotation.x=deg_to_rad(-55.)
	mechanism.position=MOUNT+Vector3.DOWN*.62
	# Berceau de céramique, court et arrondi.
	tube(mechanism,.02,.34,.47,.33,"e9eeee")
	tube(mechanism,.21,.05,.485,.33,"dfe3df")
	tube(mechanism,.29,.10,.45,.34,"b9beb8")
	add_child(flash)
	flash.position=MUZZLE
	var quad:=QuadMesh.new()
	quad.size=Vector2(1.75,1.75)
	flash.mesh=quad
	flash_material.shader=preload("launch_glow.gdshader")
	flash.material_override=flash_material
	flash.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash.hide()
	build_sparks()
	mechanism.add_child(barrel)
	for i in 3:
		var angle:=i*TAU/3.+PI/6.
		var side:=Vector3(cos(angle),0.,sin(angle))
		# Longeron blanc fuselé et piste conductrice tournée vers la charge.
		var spar:=CylinderMesh.new()
		spar.bottom_radius=.060
		spar.top_radius=.026
		spar.height=LENGTH-.32
		spar.radial_segments=20
		part(barrel,spar,side*.415+Vector3.UP*(.32+spar.height*.5),"eef1f0")
		var track:=CylinderMesh.new()
		track.top_radius=.013
		track.bottom_radius=.013
		track.height=LENGTH-.40
		track.radial_segments=12
		part(barrel,track,side*.350+Vector3.UP*(.36+track.height*.5),"9faeaf")
	for j in COILS:
		var height:=coil_height(j)
		ring(barrel,height,.418,.026,"dce3e3")
		var coil:=ring(barrel,height,.372,.013,"8e9790")
		var m:=StandardMaterial3D.new()
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color=Color("6d766f")
		coil.material_override=m
		charge_coils.append(coil)
		charge_materials.append(m)
	ring(barrel,LENGTH-.02,.425,.040,"f4f6f5")
	ring(barrel,LENGTH-.02,.374,.014,"dfe3df")
	add_child(glow_light)
	glow_light.position=MUZZLE+Vector3.UP*.1
	glow_light.omni_range=3.0
	glow_light.light_color=Color("fff6e4")
	glow_light.light_energy=0.
	add_child(player)
	for i in 4:
		var voice:=AudioStreamPlayer.new()
		add_child(voice)
		reports.append(voice)
	player.volume_db=-9.
	charge_audio=make_sound(false)
	shot_audio=make_sound(true)
	mechanism.hide()

func build_sparks():
	var grain:=SphereMesh.new()
	grain.radius=1.
	grain.height=2.
	grain.radial_segments=8
	grain.rings=4
	var material:=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo=true
	grain.material=material
	spark_mesh.transform_format=MultiMesh.TRANSFORM_3D
	spark_mesh.use_colors=true
	spark_mesh.mesh=grain
	spark_mesh.instance_count=SPARK_COUNT
	spark_mesh.visible_instance_count=0
	sparks.multimesh=spark_mesh
	sparks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.custom_aabb=AABB(Vector3(-5.,-4.,-16.),Vector3(10.,10.,15.))
	add_child(sparks)

func update_sparks(d:float,t:float):
	if t<FIRE_TIME or d>=.55:
		spark_mesh.visible_instance_count=0
		return
	spark_mesh.visible_instance_count=SPARK_COUNT
	for i in SPARK_COUNT:
		var angle:=i*2.39996323
		# Tirage indépendant de l'angle : sinon les étincelles dessinent une spirale.
		var seed:=fposmod(sin(i*78.233+4.1)*43758.5453,1.)
		var radial:=Vector3(cos(angle),sin(angle)*.819152,sin(angle)*.573576)
		var velocity:=AXIS*(2.5+5.*seed)+radial*(.45+1.9*seed)
		var pos:=MUZZLE+velocity*d+radial*.07
		var radius:float=(.017+.014*seed)*(1.-smoothstep(.06,.55,d))
		var direction_basis:=Basis.looking_at(velocity,Vector3.UP)
		var scale_basis:=Basis.IDENTITY.scaled(Vector3(radius,radius,radius*(1.9+seed*3.)))
		spark_mesh.set_instance_transform(i,Transform3D(direction_basis*scale_basis,pos))
		spark_mesh.set_instance_color(i,Color("f0c890").lerp(Color("fffdf4"),seed))

func coil_height(index:int)->float:
	return lerpf(.62,LENGTH-.30,float(index)/(COILS-1))

func ring(parent:Node3D,y:float,radius:float,thickness:float,color:String)->MeshInstance3D:
	var torus:=TorusMesh.new()
	torus.inner_radius=radius-thickness
	torus.outer_radius=radius+thickness
	torus.rings=64
	torus.ring_segments=16
	return part(parent,torus,Vector3.UP*y,color)

func part(parent:Node3D,shape:Mesh,pos:Vector3,color:String)->MeshInstance3D:
	var item:=MeshInstance3D.new()
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	mat.roughness=.4
	mat.metallic=.55 if color in ["9da9ad","7a8a8e","9faeaf","b9beb8"] else .13
	item.mesh=shape
	item.material_override=mat
	parent.add_child(item)
	item.position=pos
	return item

func tube(parent:Node3D,y:float,length:float,outer:float,inner:float,color:String)->MeshInstance3D:
	# Open annulus with an exterior, interior and two machined end surfaces.
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 64:
		var a:=i*TAU/64.
		var b:=(i+1)*TAU/64.
		var da:=Vector3(cos(a),0.,sin(a))
		var db:=Vector3(cos(b),0.,sin(b))
		var lower:=Vector3.DOWN*length*.5
		var upper:=Vector3.UP*length*.5
		var oa:=da*outer; var ob:=db*outer
		var ia:=da*inner; var ib:=db*inner
		for p in [oa+lower,oa+upper,ob+lower,ob+lower,oa+upper,ob+upper]:
			surface.set_normal(Vector3(p.x,0.,p.z).normalized())
			surface.add_vertex(p)
		for p in [ia+lower,ib+lower,ia+upper,ib+lower,ib+upper,ia+upper]:
			surface.set_normal(-Vector3(p.x,0.,p.z).normalized())
			surface.add_vertex(p)
		for p in [oa+upper,ia+upper,ob+upper,ob+upper,ia+upper,ib+upper]:
			surface.set_normal(Vector3.UP)
			surface.add_vertex(p)
		for p in [oa+lower,ob+lower,ia+lower,ob+lower,ib+lower,ia+lower]:
			surface.set_normal(Vector3.DOWN)
			surface.add_vertex(p)
	var item:=part(parent,surface.commit(),Vector3(0,y,0),color)
	item.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	return item

func delay_for_next_batch()->float:
	if shots.is_empty(): return 0.
	return maxf(0.,SHOT_INTERVAL-float(shots[-1].age))

func fire(entry:Dictionary,enabled:bool):
	fire_salvo([entry],enabled)

func fire_salvo(entries:Array,enabled:bool):
	if entries.is_empty(): return
	sound_enabled=enabled
	if shots.is_empty():
		current=entries[0]
		fired_index=-1
		fired_quantity="0"
		total_quantity="0"
		mechanism.show()
		if enabled:
			player.stream=charge_audio
			player.play()
		update_mechanism(0.)
	for entry in entries:
		shots.append(entry)
		total_quantity=C.plus(total_quantity,entry.get("quantity","1"))

## Le tir tel qu'il sera vu, montré aux seules caméras de `warmup.gd`. Sa lueur est
## réelle : dès qu'elle s'allume, toute la cabine change de matière éclairée.
func rehearse(on:bool,layer:int):
	if not shots.is_empty(): return
	for item in [flash,sparks]+mechanism.find_children("*","GeometryInstance3D",true,false): item.layers=layer if on else 1
	mechanism.visible=on
	flash.visible=on
	spark_mesh.visible_instance_count=1 if on else 0
	glow_light.light_energy=.002 if on else 0.
	mechanism.position=MOUNT
	barrel.position.y=0.

func stop_fire():
	current={}
	shots.clear()
	fired_index=-1
	mechanism.hide()
	flash.hide()
	glow_light.light_energy=0.
	spark_mesh.visible_instance_count=0
	player.stop()

func _process(_dt):
	if shots.is_empty(): return
	var t:float=shots[0].age
	var last_age:float=shots[-1].age
	while fired_index+1<shots.size() and shots[fired_index+1].age>=FIRE_TIME:
		fired_index+=1
		fired_quantity=C.plus(fired_quantity,shots[fired_index].get("quantity","1"))
		report_shot(shots[fired_index])
	var local_time:float=t if fired_index<0 else shots[fired_index].age
	current=shots[maxi(0,fired_index)]
	update_mechanism(local_time,t,last_age)
	if last_age>=RETRACT_TIME:
		current={}
		shots.clear()
		mechanism.hide()
		flash.hide()
		glow_light.light_energy=0.
		spark_mesh.visible_instance_count=0

## Plus l'astre est grand, plus le tir est grave et lourd. Au plus dix détonations par salve.
func report_shot(shot:Dictionary):
	var weight:float=shot.get("kind",0)/17.
	var every:=ceili(shots.size()/10.)
	if fired_index%every!=0: return
	var rank:=fired_index/every
	if sound_enabled:
		var voice:=reports[heard%reports.size()]
		heard+=1
		voice.stream=shot_audio
		voice.pitch_scale=lerpf(1.25,.62,weight)*(1.+.025*rank)
		voice.volume_db=lerpf(-13.,-6.,weight)-(2. if rank>0 else 0.)
		voice.play()
	fired.emit(weight,1. if rank==0 else .4)

func update_mechanism(t:float,first_age:float=-10000.,last_age:float=-10000.):
	if first_age<=-9999.: first_age=t
	if last_age<=-9999.: last_age=t
	var deployment:=smoothstep(.08,.83,first_age)*(1.-smoothstep(2.6,RETRACT_TIME,last_age))
	mechanism.position=MOUNT+Vector3.DOWN*(1.-deployment)*.94
	var d:=maxf(0.,t-FIRE_TIME)
	var recoil:=.23*exp(-d*7.5)*(1.-exp(-d*95.)) if t>=FIRE_TIME else 0.
	barrel.position.y= -2.7*(1.-deployment)-recoil
	var charge:=smoothstep(.34,FIRE_TIME,t)*(1.-smoothstep(FIRE_TIME,FIRE_TIME+.23,t))
	if fired_index>=0 and fired_index+1<shots.size(): charge=maxf(charge,smoothstep(.04,SHOT_INTERVAL,maxf(0.,t-FIRE_TIME)))
	for j in charge_materials.size():
		var wave:=smoothstep(float(j)/(COILS+1.),float(j)/(COILS+1.)+.21,charge)
		var pulse:=wave*(.52+.18*sin(t*24.-j*1.8))
		# Chaque anneau s'embrase au passage de la charge.
		var run:=clampf((t-FIRE_TIME+.17)/.17,0.,1.)
		var gap:=coil_height(j)-lerpf(LOAD_HEIGHT,LENGTH,run*run)
		if run>0. and gap<.12: pulse=maxf(pulse,exp(-absf(gap)*2.2)*(1.-smoothstep(0.,.34,d)))
		charge_materials[j].albedo_color=Color("6d766f").lerp(Color("fffdf4"),clampf(pulse,0.,1.))
	flash.visible=t>=FIRE_TIME and d<.43
	if flash.visible:
		flash_material.set_shader_parameter("time_ratio",d/.43)
		flash_material.set_shader_parameter("power",1.65*exp(-d*5.5))
		flash.scale=Vector3.ONE*(.75+d*3.1)
	glow_light.light_energy=charge*1.35+(6.4*exp(-d*12.) if t>=FIRE_TIME else 0.)
	update_sparks(d,t)

func make_sound(shot:bool)->AudioStreamWAV:
	var wave:=AudioStreamWAV.new()
	wave.format=AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate=24000
	var seconds:=1.3 if shot else FIRE_TIME
	var bytes:=PackedByteArray()
	bytes.resize(int(seconds*wave.mix_rate)*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=1207 if shot else 483
	var phase:=0.
	var noise:=0.
	for i in range(bytes.size()/2):
		var t:=float(i)/wave.mix_rate
		noise=lerpf(noise,rng.randf_range(-1.,1.),.29 if shot else .12)
		var sample:=0.
		if shot:
			phase+=TAU*(42.+84.*exp(-t*9.))/wave.mix_rate
			sample=(.48*sin(phase)+.16*sin(phase*1.63))*exp(-t*4.9)+noise*.42*exp(-t*8.)
			sample+=.11*sin(TAU*490.*t)*exp(-t*27.)
		else:
			phase+=TAU*(48.+t*87.)/wave.mix_rate
			sample=(.29*sin(phase)+.12*sin(phase*2.)+.07*noise)*smoothstep(0.,.25,t)*smoothstep(0.,.12,seconds-t)
		sample*=minf(1.,t*600.) # Sans cette attaque, le tir commence par un claquement.
		bytes.encode_s16(i*2,int(clampf(sample,-1.,1.)*28000.))
	wave.data=bytes
	return wave
