extends Node3D
## Rencontres dangereuses : toutes les 30 à 90 minutes de jeu, des astres foncent
## sur l'Arche. Sans réaction du joueur, ils la percutent. Trois issues :
##  - esquiver : tirer le levier du poste de manœuvre, puis viser le bon moment ;
##  - dévier : cliquer sur les roches, les buses les mitraillent (impacteur cinétique) ;
##  - encaisser : la vitre se fissure, la production baisse, et on répare sur place.
const C=preload("campaign.gd")
const Frame=preload("frame.gd")
const Keepout=preload("keepout.gd")
const INTERVAL:=[1800.,5400.]
const WARNING:=46.      # Secondes entre l'alerte et le premier choc.
const REACH:=120.       # Distance de l'astre à l'alerte, en mètres.
const RETRY:=1.3        # Attente après une manœuvre manquée.
const NEEDLE:=2.5
const ZONE:=.105        # Demi-largeur de la zone verte.
const SHOT_REST:=.16
const MAX_BREACHES:=3
const MENDS:=4          # Injections de résine par fissure.
## Vitres dégagées du pôle de recherche, en degrés ; l'autre pôle est son reflet.
## Derrière une machine, une fissure serait cachée et impossible à réparer.
const BAYS:=[[-160.,-126.],[-84.,-66.],[-24.,45.],[135.,160.]]
# Secondes de production. Trois fissures réparées ne valent pas plus qu'une esquive :
# à 60 s chacune, ne rien faire rapportait quatre fois plus que réagir.
const REWARDS:={"esquive":45.,"tir":45.,"repare":15.}
const FACTS:={
	"esquive":"La Station spatiale internationale fait la même chose : elle a changé d’orbite une quarantaine de fois depuis 1999 pour éviter des débris.",
	"tir":"C’est la défense planétaire par impact. En 2022, la sonde DART a percuté l’astéroïde Dimorphos : son orbite a raccourci de 33 minutes.",
	"repare":"Beaucoup de vaisseaux portent un bouclier de Whipple : une fine plaque, placée devant la coque, pulvérise les petits débris avant le choc."}
const SOUNDS:={"alarm":preload("res://sounds/alarm.res"),"impact":preload("res://sounds/impact.res"),"thrust":preload("res://sounds/thrust.res"),
	"shot":preload("res://sounds/shot.res"),"shatter":preload("res://sounds/shatter.res"),"weld":preload("res://sounds/weld.res"),"sealed":preload("res://sounds/sealed.res")}
var game
var rocks
var random:=RandomNumberGenerator.new()
var current:Dictionary={}  # Menace en cours.
var debris:Array=[]        # Éclats, tirs et lueurs qui s'éteignent seuls.
var breaches:Array=[]      # Fissures présentes dans la cabine.
var players:Dictionary={}
var lamp:OmniLight3D
var clock:=0.
var needle:=0.
var zone:=.5
var aligning:=false
var cooling:=0.
var shot_rest:=0.

func build(owner_game):
	game=owner_game
	rocks=game.space.rocks
	random.randomize()
	for key in SOUNDS:
		var player:=AudioStreamPlayer.new()
		player.stream=SOUNDS[key]
		player.volume_db={"alarm":-13.,"impact":-2.,"thrust":-7.,"shot":-13.,"shatter":-7.,"weld":-11.,"sealed":-9.}[key]
		player.max_polyphony=4 if key in ["shot","shatter","impact","weld"] else 1
		add_child(player)
		players[key]=player
	lamp=OmniLight3D.new()
	lamp.light_color=Color("ff6a4a")
	lamp.omni_range=6.5
	lamp.shadow_enabled=false
	add_child(lamp)
	lamp.hide()
	restore()
	# Quitter en pleine alerte ne la fait pas disparaître : elle revient peu après.
	if game.state.comfort.has("danger_open"):
		game.state.comfort.erase("danger_open")
		game.state.comfort["danger_in"]=minf(15.,float(game.state.comfort.get("danger_in",15.)))

func sound(key:String):
	if game.state.sound and is_inside_tree(): players[key].play()

func busy()->bool:
	return not current.is_empty()

func soft()->bool:
	return game.state.comfort.has("soft_flashes")

# ---- Quand ----

func schedule():
	game.state.comfort["danger_in"]=random.randf_range(INTERVAL[0],INTERVAL[1])

func eligible()->Array:
	return [0,1,2].filter(func(kind): return game.state.bodies[kind]!="0")

func calm()->bool:
	return game.dialog=="" and not game.space.observing and game.gaze.focused and not game.dragging and game.in_flight<=0. and game.passages.current.is_empty() and game.space.transit.is_empty()

func step(dt:float):
	clock+=dt
	game.space.alert_level=1. if busy() else 0.
	fade_debris(dt)
	for item in breaches: tend(item,dt)
	if busy():
		visible=not game.space.observing
		# Un écran ouvert, le télescope ou une fenêtre à l'arrière-plan suspendent la menace.
		if game.dialog=="" and not game.space.observing and game.gaze.focused: advance(dt)
		elif players.alarm.playing: players.alarm.stop()
		return
	visible=not game.space.observing
	lamp.hide()
	if game.intro or eligible().is_empty() or breaches.size()>=MAX_BREACHES: return
	if not game.state.comfort.has("danger_in"): schedule()
	var left:float=float(game.state.comfort.danger_in)-dt
	game.state.comfort["danger_in"]=maxf(0.,left)
	if left<=0. and calm():
		schedule()
		begin()

# ---- Approche ----

## Direction du danger : une baie du pôle où se trouve le joueur, si possible
## celle qu'il regarde, jamais le corridor.
func bearing()->float:
	var west:bool=game.space.player_position.x<0.
	var yaw:float=game.space.yaw if game.space.through_glass(-game.space.camera.global_basis.z) else 0.
	var door:=90. if west else -90.
	var away:=wrapf(yaw-door,-180.,180.)
	if absf(away)<62.: yaw=door+(62. if away>=0. else -62.)
	return yaw

func clear_bay(yaw:float,west:bool)->bool:
	var at:=yaw if west else -yaw
	return BAYS.any(func(bay): return at>=bay[0]-.01 and at<=bay[1]+.01)

## Vitre dégagée la plus proche de ce cap, à l'écart des fissures déjà prises.
func nearest_bay(yaw:float,west:bool,taken:Array)->float:
	var best:=yaw
	var least:=INF
	for bay in BAYS:
		for k in 24:
			var at:=lerpf(bay[0],bay[1],k/23.)*(1. if west else -1.)
			var cost:=absf(wrapf(at-yaw,-180.,180.))
			for other in taken: cost+=6.*maxf(0.,13.-absf(wrapf(at-float(other),-180.,180.)))
			if cost<least:
				least=cost
				best=at
	return best

func begin(kind:=-1):
	clear()
	var list:=eligible()
	if kind<0:
		if list.is_empty(): return
		kind=list[random.randi()%list.size()]
	var west:bool=game.space.player_position.x<0.
	var home:Vector3=game.space.POLE_HOME if west else game.space.POLE_INDUSTRY
	var yaw:=bearing()
	# [taille, résistance] de chaque corps.
	var plan:Array={0:[[1.9,1],[1.4,1],[1.6,1]],1:[[4.6,4],[1.8,1]],2:[[3.2,3],[1.5,1]]}[kind]
	var bodies:=[]
	var taken:=breaches.filter(func(item): return item.record.west==west).map(func(item): return item.record.yaw)
	for i in plan.size():
		var spot:=nearest_bay(yaw+(0. if i==0 else (15. if i==1 else -15.)),west,taken)
		taken.append(spot)
		var angle:=deg_to_rad(spot)
		var out:=Vector3(sin(angle),0.,-cos(angle))
		var target:Vector3=home+out*3.36+Vector3.UP*([.12,-.28,.46][i])
		var way:Vector3=(out.rotated(Vector3.UP,random.randf_range(-.10,.10))+Vector3.UP*random.randf_range(-.02,.16)).normalized()
		var slot:=random.randi_range(1,60)
		var body:=Node3D.new()
		add_child(body)
		var model:Node3D=rocks.create_model(kind,false,true,slot)
		body.add_child(model)
		model.scale=Vector3.ONE*plan[i][0]
		if kind==2 and i==0: game.passages.tails(body,angle)
		if kind==2 and i==0: for tail in body.find_children("Queue*","MeshInstance3D",false,false):
			# La queue part du noyau : elle s'allonge vers le large, jamais vers l'Arche.
			tail.scale*=1.7
			tail.position*=1.7
		var skins:=[]
		for item in model.find_children("*","MeshInstance3D",true,false):
			if item.material_override is ShaderMaterial: skins.append(item.material_override)
		var sun:Vector3=(out.cross(Vector3.UP)*(.8 if i%2==0 else .55)+Vector3.UP*.5-out*.6).normalized()
		for skin in skins:
			skin.set_shader_parameter("orbital_lighting",true)
			skin.set_shader_parameter("orbital_light",sun)
		bodies.append({"node":body,"model":model,"kind":kind,"slot":slot,"size":plan[i][0],"hits":plan[i][1],"full":plan[i][1],"target":target,"way":way,"yaw":spot,
			"west":west,"late":i*1.5,"push":0.,"axis":Vector3(random.randfn(),random.randfn(),random.randfn()).normalized(),"spin":random.randf_range(.25,.7),"state":"vient","glow":0.})
	current={"kind":kind,"bodies":bodies,"age":0.,"phase":"alerte","hit":0,"shot":0,"yaw":yaw,"west":west}
	aligning=false
	cooling=0.
	if game.signs.family>=0: game.stop_finding() # La recherche assombrit le ciel et cacherait les roches.
	for body in bodies: place(body)
	game.state.comfort["danger_open"]=true
	sound("alarm")
	game.alert.open()
	game.space.look_at_sky(bodies[0].way)

func title()->String:
	return {0:"Une rafale de débris fonce sur l’Arche",1:"Un astéroïde fonce sur l’Arche",2:"Une comète fonce sur l’Arche"}[current.kind]

func remaining()->float:
	var least:=INF
	for body in current.bodies: if body.state=="vient": least=minf(least,WARNING+body.late-current.age)
	return maxf(0.,least) if least<INF else 0.

func distance(body:Dictionary)->float:
	var u:=clampf(current.age/(WARNING+float(body.late)),0.,1.)
	return maxf(0.,REACH*(1.-pow(u,1.5))+float(body.push)*(1.-u))

func place(body:Dictionary):
	body.node.position=body.target+body.way*(distance(body)+float(body.size)*.42)

func advance(dt:float):
	current.age+=dt
	cooling=maxf(0.,cooling-dt)
	shot_rest=maxf(0.,shot_rest-dt)
	if aligning: needle+=dt*NEEDLE
	if game.state.sound and current.phase=="alerte" and not players.alarm.playing: players.alarm.play()
	lamp.visible=true
	lamp.position=(game.space.POLE_HOME if game.space.player_position.x<0. else game.space.POLE_INDUSTRY)+Vector3.UP*1.05
	lamp.light_energy=.34 if soft() else .25+.75*pow(.5+.5*sin(clock*4.2),2.)
	var coming:=0
	for body in current.bodies:
		if not is_instance_valid(body.node): continue
		body.model.rotate(body.axis,dt*body.spin)
		body.glow=maxf(0.,body.glow-dt*3.)
		if body.state=="vient":
			coming+=1
			place(body)
			if distance(body)<=0.02: strike(body)
		elif body.state=="passe": swing(body,dt)
	if current.phase=="alerte" and coming==0: conclude()
	elif current.phase=="esquive": watch()
	if busy() and current.phase=="esquive" and current.bodies.all(func(body): return body.state!="passe"): finish()

## Le regard suit la première roche qui passe au large, sauf si le joueur le reprend.
func watch():
	if game.dragging or game.space.seated: current.follow=false
	var first:Dictionary=current.bodies[0]
	if not current.follow or not is_instance_valid(first.node) or first.since>3.6: return
	game.space.look_at_sky(first.node.position-game.space.camera.position)

## Fin de l'alerte, une fois le dernier corps détruit ou encaissé.
func conclude():
	var hit:int=current.hit
	if hit==0: reward("tir","Trajectoire déviée","Toutes les roches sont détruites. ")
	else:
		game.feats.book().counts["streak"]=0.
		var loss:=roundi((1.-game.state.hull())*100.)
		game.announce("Coque fissurée","%s. L’air fuit : ta production baisse de %d %%.\nClique sur la fissure pour y injecter de la résine." % ["Un impact" if hit==1 else "%d impacts" % hit,loss])
		game.toast_time=14.
	finish()

func finish():
	players.alarm.stop()
	clear()
	game.alert.close()
	game.refresh()
	game.save()

func clear():
	for body in current.get("bodies",[]): if is_instance_valid(body.node): body.node.queue_free()
	current={}
	aligning=false
	game.state.comfort.erase("danger_open")
	if lamp!=null: lamp.hide()

func reward(key:String,name_of:String,opening:=""):
	if key!="repare":
		game.state.comfort.erase("danger_open")
		game.feats.count("streak")
		game.feats.best("intact",game.feats.counted("streak"))
	var gift:float=maxf(60.,game.state.rate()*REWARDS[key])
	game.state.earn(gift)
	var book:Dictionary=game.state.comfort.get("dangers",{})
	book[key]=int(book.get(key,0))+1
	game.state.comfort["dangers"]=book
	game.announce(name_of,opening+FACTS[key]+"\n+%s matière" % game.number(gift))
	game.toast_time=13.
	game.space.works.pulse_click()

# ---- Première issue : l'esquive ----

## Le levier du poste de manœuvre.
func pull(west:bool):
	game.space.swing_lever(west)
	if not busy() or current.phase!="alerte":
		game.play(233)
		game.announce("Poste de manœuvre","Ce levier allume les propulseurs latéraux. Il sert à esquiver un astre en route vers l’Arche.")
		return
	if aligning or cooling>0.: return
	aligning=true
	needle=random.randf()*TAU
	zone=random.randf_range(.24,.76)
	game.play(330)

func reading()->float:
	return .5+.5*sin(needle)

## Le joueur arrête l'aiguille.
func ignite():
	if not aligning: return
	aligning=false
	if absf(reading()-zone)>ZONE:
		cooling=RETRY
		game.play(147)
		game.alert.tell("Poussée mal réglée : tire le levier encore une fois")
		return
	current.phase="esquive"
	current.follow=true
	players.alarm.stop()
	sound("thrust")
	var across:=Vector3(cos(deg_to_rad(current.yaw)),0.,sin(deg_to_rad(current.yaw)))
	# L'Arche s'écarte du côté où elle a la place : loin de son autre pôle.
	if across.x*(1. if current.west else -1.)<0.: across=-across
	game.space.lean_away(1. if across.dot(game.space.camera.global_basis.x)>0. else -1.)
	for body in current.bodies:
		if body.state!="vient": continue
		body.state="passe"
		body.since=0.
		body.from=body.node.position
		body.across=across
	reward("esquive","Esquive réussie","L’Arche glisse sur le côté, les roches la manquent. ")
	game.alert.close()

# L'astre passe au large : sa route s'écarte sans jamais toucher la coque.
func swing(body:Dictionary,dt:float):
	body.since+=dt
	var home:Vector3=game.space.POLE_HOME if body.west else game.space.POLE_INDUSTRY
	var u:=clampf(body.since/6.5,0.,1.)
	var k:=u*u*(3.-2.*u)*.55+u*.45
	var out:Vector3=body.way
	var ahead:float=(body.from-home).dot(out)
	# Du côté choisi, l'autre pôle peut se trouver sur la route : on passe au-dessus.
	var bend:Vector3=home+out*maxf(7.,ahead*.35)-body.across*9.+Vector3.UP*3.2
	var end:Vector3=home-out*46.-body.across*20.+Vector3.UP*13.
	var at:Vector3=body.from.lerp(bend,k).lerp(bend.lerp(end,k),k)
	# Une comète traîne sa queue : elle passe plus loin.
	body.node.position=Keepout.push(at,float(body.size)*.6+(1.9 if body.kind==2 else .9),(Vector3.UP-body.across*.6).normalized())
	if u>=1.:
		body.state="parti"
		body.node.queue_free()

# ---- Deuxième issue : le tir ----

func aimed(point:Vector2)->Dictionary:
	var camera:Camera3D=game.space.camera
	var ray:=Frame.ray(camera,point)
	if not game.space.through_glass(ray): return {}
	var best:={}
	var least:=INF
	for body in current.get("bodies",[]):
		if body.state!="vient" or not is_instance_valid(body.node): continue
		var toward:Vector3=body.node.position-camera.global_position
		var angle:=ray.angle_to(toward)
		if angle<maxf(atan(body.size*.62/toward.length()),.045) and angle<least:
			best=body
			least=angle
	return best

func catch(point:Vector2)->bool:
	if not busy() or current.phase!="alerte" or aligning: return false
	var body:=aimed(point)
	if body.is_empty(): return false
	if shot_rest>0. or body.get("booked",0)>=body.hits: return true
	shot_rest=SHOT_REST
	body.booked=int(body.get("booked",0))+1
	sound("shot")
	var port:=0
	var nearest:=INF
	for i in rocks.AUTO_PORT_COUNT:
		var far:float=rocks.port_anchor(i).distance_to(body.target)
		if far<nearest and rocks.port_direction(i).dot(body.way)>.2:
			nearest=far
			port=i
	var from:Vector3=rocks.port_position(port)+rocks.port_direction(port)*.5
	if game.space.nozzles.visible: game.space.nozzles.fire(port,Color("cbe0ce"))
	var slug:=MeshInstance3D.new()
	slug.mesh=capsule()
	slug.material_override=glowing(Color("eef6ef"))
	slug.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(slug)
	debris.append({"node":slug,"type":"tir","age":0.,"life":clampf(body.node.position.distance_to(from)/260.,.12,.42),"from":from,"body":body})
	return true

var shapes:={}
func capsule()->CapsuleMesh:
	if not shapes.has("capsule"):
		var mesh:=CapsuleMesh.new()
		mesh.radius=.045
		mesh.height=.9
		mesh.radial_segments=8
		mesh.rings=2
		shapes.capsule=mesh
	return shapes.capsule

func glowing(color:Color)->StandardMaterial3D:
	if not shapes.has(color):
		var skin:=StandardMaterial3D.new()
		skin.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		skin.albedo_color=color
		shapes[color]=skin
	return shapes[color]

func touch(body:Dictionary):
	if body.state!="vient" or not is_instance_valid(body.node): return
	body.booked=maxi(0,int(body.get("booked",0))-1)
	body.hits-=1
	body.glow=1.
	body.push=minf(float(body.push)+2.5,14.)
	body.spin=minf(2.4,body.spin+.5)
	flare(body.node.position+(rocks.viewer_offset-body.node.position).normalized()*body.size*.5,body.size*2.2)
	if body.hits>0:
		shards(body,7,.35)
		game.play(196)
		return
	body.state="brisé"
	current.shot+=1
	shards(body,34,1.)
	flare(body.node.position,body.size*5.)
	sound("shatter")
	body.node.queue_free()

func flare(at:Vector3,extent:float):
	var quad:=MeshInstance3D.new()
	var plane:=QuadMesh.new()
	plane.size=Vector2.ONE
	quad.mesh=plane
	quad.material_override=rocks.shaded(preload("stellar_flash.gdshader"),{"strength":1.,"turn":random.randf()})
	quad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(quad)
	quad.position=at
	quad.scale=Vector3.ONE*extent
	debris.append({"node":quad,"type":"lueur","age":0.,"life":.55,"power":.5 if soft() else 1.1})

func shards(body:Dictionary,count:int,vigour:float):
	var cloud:=MultiMesh.new()
	cloud.transform_format=MultiMesh.TRANSFORM_3D
	cloud.mesh=rocks.rock_shape(mini(body.kind,1),body.slot%3,0)
	cloud.instance_count=count
	var node:=MultiMeshInstance3D.new()
	node.multimesh=cloud
	node.material_override=body.model.find_children("*","MeshInstance3D",true,false)[0].material_override
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var rows:=[]
	for i in count:
		var way:=Vector3(random.randfn(),random.randfn(),random.randfn()).normalized()
		# Les éclats partent vers le large, jamais vers la cabine.
		way=(way+Vector3(body.way)*1.1).normalized()
		rows.append([way*random.randf_range(.1,.5)*body.size,way*random.randf_range(1.5,9.)*vigour,Vector3(random.randfn(),random.randfn(),random.randfn()).normalized(),random.randf_range(-5.,5.),body.size*random.randf_range(.05,.24)*(1. if vigour>.5 else .6)])
	debris.append({"node":node,"type":"éclats","age":0.,"life":2.8,"cloud":cloud,"rows":rows,"at":body.node.position,"way":body.way})

func fade_debris(dt:float):
	for item in debris.duplicate():
		item.age+=dt
		var u:=clampf(item.age/item.life,0.,1.)
		match item.type:
			"tir":
				var body:Dictionary=item.body
				if not is_instance_valid(body.node): u=1.
				else:
					var goal:Vector3=body.node.position
					item.node.position=item.from.lerp(goal,u)
					var way:Vector3=(goal-item.from).normalized()
					item.node.quaternion=Quaternion(Vector3.UP,way)
					if u>=1.: touch(body)
			"lueur": item.node.material_override.set_shader_parameter("strength",item.power*pow(1.-u,2.))
			"éclats":
				for i in item.rows.size():
					var row:Array=item.rows[i]
					var at:Vector3=Keepout.push(item.at+row[0]+row[1]*item.age,row[4]*.6,item.way)
					item.cloud.set_instance_transform(i,Transform3D(Basis(row[2],row[3]*item.age).scaled(Vector3.ONE*maxf(.0001,row[4]*(1.-u*u))),at))
		if u>=1.:
			item.node.queue_free()
			debris.erase(item)

# ---- Troisième issue : encaisser, puis réparer ----

func strike(body:Dictionary):
	body.state="heurté"
	game.state.comfort.erase("danger_open") # Un choc déjà encaissé ne se rejoue pas.
	current.hit+=1
	sound("impact")
	game.space.jolt=.55 if soft() else 1.
	shards(body,30,.8)
	flare(body.target+body.way*.5,3.)
	body.node.queue_free()
	if breaches.size()>=MAX_BREACHES: return
	var record:={"yaw":body.yaw,"y":clampf(body.target.y,-.45,.62),"west":body.west,"mend":0,"kind":body.kind,"slot":body.slot}
	var list:Array=game.state.comfort.get("breaches",[])
	list.append(record)
	game.state.comfort["breaches"]=list
	open_breach(record,true)

func restore():
	for item in breaches: if is_instance_valid(item.node): item.node.queue_free()
	breaches.clear()
	var taken:=[]
	for record in game.state.comfort.get("breaches",[]):
		# Une ancienne fissure cachée par une machine rejoint la vitre dégagée voisine.
		if not clear_bay(float(record.yaw),record.west): record.yaw=nearest_bay(float(record.yaw),record.west,taken)
		taken.append(record.yaw)
		open_breach(record,false)

func open_breach(record:Dictionary,fresh:bool):
	var home:Vector3=game.space.POLE_HOME if record.west else game.space.POLE_INDUSTRY
	var angle:=deg_to_rad(float(record.yaw))
	var out:=Vector3(sin(angle),0.,-cos(angle))
	var root:=Node3D.new()
	add_child(root)
	root.position=home+out*3.13+Vector3.UP*float(record.y)
	root.quaternion=Basis.looking_at(out,Vector3.UP).get_rotation_quaternion()
	var pane:=MeshInstance3D.new()
	var plane:=QuadMesh.new()
	plane.size=Vector2.ONE*1.25
	pane.mesh=plane
	pane.material_override=rocks.shaded(preload("breach.gdshader"),{"seed":float(int(record.slot)%17),"mend":float(record.mend)/MENDS,"growth":.12 if fresh else 1.})
	pane.material_override.render_priority=4
	pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pane)
	var stone:Node3D=rocks.create_model(int(record.kind),true,false,int(record.slot))
	root.add_child(stone)
	stone.scale=Vector3.ONE*.13
	stone.position.z=.02
	var cone:=CylinderMesh.new()
	cone.bottom_radius=.02
	cone.top_radius=.20
	cone.height=.75
	cone.cap_top=false
	cone.cap_bottom=false
	cone.radial_segments=20
	var leak:=MeshInstance3D.new()
	leak.mesh=cone
	leak.material_override=rocks.shaded(preload("leak.gdshader"),{})
	leak.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(leak)
	leak.quaternion=Quaternion(Vector3.UP,Vector3(.10,.22,1.).normalized())
	leak.position=leak.quaternion*Vector3.UP*.39
	for item in root.find_children("*","GeometryInstance3D",true,false): item.layers=2
	breaches.append({"node":root,"skin":pane.material_override,"stone":stone,"leak":leak,"record":record,"growth":.12 if fresh else 1.,"mend":float(record.mend)/MENDS,"fade":1.})

func tend(item:Dictionary,dt:float):
	item.growth=minf(1.,item.growth+dt*3.5)
	item.mend=move_toward(item.mend,float(item.record.mend)/MENDS,dt*1.2)
	item.skin.set_shader_parameter("growth",item.growth)
	item.skin.set_shader_parameter("mend",item.mend)
	item.leak.material_override.set_shader_parameter("opacity",1.-item.mend)

func reachable(at:int)->bool:
	var spot:Vector3=breaches[at].node.position
	return spot.distance_to(game.space.camera.position)<5.2

## Fissure visée, la plus proche du regard, ou -1.
func breach_hit(eye:Vector3,ray:Vector3)->int:
	var best:=-1
	var least:=INF
	for i in breaches.size():
		var toward:Vector3=breaches[i].node.position-eye
		var angle:=ray.angle_to(toward)
		if toward.length()<5.2 and angle<maxf(.10,atan(.42/toward.length())) and angle<least:
			least=angle
			best=i
	return best

func mend(at:int):
	if at<0 or at>=breaches.size(): return
	var item:Dictionary=breaches[at]
	item.record.mend=int(item.record.mend)+1
	sound("weld")
	flare(item.node.position-(item.node.position-game.space.camera.position).normalized()*.12,.55)
	if int(item.record.mend)<MENDS:
		game.refresh()
		return
	breaches.remove_at(at)
	game.state.comfort["breaches"].erase(item.record)
	if game.state.comfort["breaches"].is_empty(): game.state.comfort.erase("breaches")
	item.leak.hide()
	item.stone.hide()
	item.skin.set_shader_parameter("mend",1.)
	var fade:=create_tween()
	fade.tween_method(func(value:float): item.skin.set_shader_parameter("opacity",value),1.,0.,1.6)
	fade.tween_callback(item.node.queue_free)
	sound("sealed")
	reward("repare","Fissure réparée" if breaches.size()>0 else "Coque réparée","Tu gardes l’éclat comme échantillon. ")
	game.refresh()
	game.save()

## Un Big Bang rend une Arche neuve.
func renew():
	clear()
	for item in breaches: item.node.queue_free()
	breaches.clear()
	game.state.comfort.erase("breaches")
	schedule()
	if game.alert!=null: game.alert.close()

## Modèles d'exemple, pour préparer leurs matières au chargement.
func sample()->Node3D:
	var root:=Node3D.new()
	for shader in [preload("breach.gdshader"),preload("leak.gdshader"),preload("stellar_flash.gdshader")]:
		var pane:=MeshInstance3D.new()
		pane.mesh=QuadMesh.new()
		pane.material_override=rocks.shaded(shader,{})
		root.add_child(pane)
	return root
