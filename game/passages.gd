extends Node3D
## Rencontres : de temps en temps, un astre déjà lancé frôle l'Arche. Le joueur
## peut cliquer dessus pour l'étudier. Le manquer ne coûte rien.
## Le modèle est celui de l'astre choisi : même forme, mêmes couleurs, même nom.
const C=preload("campaign.gd")
const Frame=preload("frame.gd")
const Keepout=preload("keepout.gd")
const FIRST_WAIT:=75.
const WAIT:=[130.,230.]
const LIFE:=44.
const REWARD:=12. # Secondes de production, en plus de l'effet propre à la famille.
## Effet selon le métier de la famille (economy.gd, CRAFTS) : [texte, durée en secondes].
const BOONS:=[["+%s matière",30.],["Études en cours terminées",0.],["Clics × 10 pendant %d s",30.],["Automates × 5 pendant %d s",60.],["Production × 2 pendant %d s",30.]]
## Taille à l'approche et distance minimale, en mètres.
const LOOKS:=[[2.2,8.5],[3.4,10.],[2.6,13.],[4.6,12.],[5.6,13.],[7.,15.],[9.,18.],[5.,15.],[5.6,16.],[6.,17.],[7.5,20.],[3.6,13.],[3.,13.],[5.2,17.],[13.,22.],[15.,20.],[21.,24.],[24.,27.]]
const FACTS:=[
	["À 10 km/s, un éclat de 1 g porte autant d’énergie qu’une petite voiture lancée à 36 km/h.","Les débris d’une même collision gardent longtemps des trajectoires voisines."],
	["Beaucoup d’astéroïdes sont des tas de gravats : leur propre gravité suffit à peine à les tenir.","Bennu ne renvoie que 4 % de la lumière qu’il reçoit : il est noir comme du charbon."],
	["Une comète a deux queues : la poussière, courbée, et le gaz ionisé, soufflé à l’opposé de l’étoile.","Le noyau d’une comète mesure quelques kilomètres ; sa queue, des millions."],
	["La Lune s’éloigne de la Terre de 3,8 cm par an.","Sous la glace d’Europe, une lune de Jupiter, se cache sans doute un océan."],
	["Le noyau de fer d’une planète rocheuse peut créer un champ magnétique, qui dévie le vent de son étoile.","Si la Terre était une pomme, la couche d’air où naissent les nuages serait aussi fine que sa peau."],
	["Les sous-Neptunes sont parmi les planètes les plus courantes de la Galaxie, et le Système solaire n’en a aucune.","Leur épaisse enveloppe d’hydrogène peut être soufflée par leur étoile."],
	["La Grande Tache rouge de Jupiter est une tempête plus large que la Terre.","Les anneaux principaux de Saturne s’étendent sur plus de 270 000 km, pour une dizaine de mètres d’épaisseur le plus souvent."],
	["Une naine rouge peut briller plus de mille milliards d’années : aucune n’est encore morte de vieillesse.","Les trois quarts des étoiles de la Galaxie sont des naines rouges."],
	["Une étoile orangée vit de 15 à 45 milliards d’années, contre 10 pour le Soleil.","Les étoiles orangées sont de bonnes cibles pour chercher des planètes habitables."],
	["Chaque seconde, le Soleil convertit plus de quatre millions de tonnes de matière en lumière.","La lumière met huit minutes du Soleil à la Terre, mais l’énergie de son cœur met plus de cent mille ans à en sortir."],
	["Une étoile massive ne vit que quelques millions à quelques dizaines de millions d’années, puis finit souvent en supernova.","L’oxygène que tu respires vient surtout d’étoiles massives disparues."],
	["Une cuillère à café de naine blanche pèserait plusieurs tonnes.","Une naine blanche ne brûle plus rien : elle refroidit pendant des milliards d’années."],
	["Certaines étoiles à neutrons tournent plus de 700 fois par seconde.","Une étoile à neutrons concentre plus que la masse du Soleil dans vingt kilomètres."],
	["Un trou noir n’aspire pas tout : de loin, on peut tourner autour de lui comme autour d’une étoile.","L’anneau clair est la lumière du disque, courbée au-dessus et au-dessous du trou noir."],
	["Une nébuleuse planétaire n’a rien à voir avec une planète, et se dissipe en dix mille ans environ.","À l’œil, le vert de ces nébuleuses vient de l’oxygène, le rouge de l’hydrogène et de l’azote."],
	["Beaucoup de planètes connues bouclent leur année en quelques jours ou quelques semaines.","Les planètes naissent dans un disque de gaz et de poussière qui dure quelques millions d’années."],
	["Quand deux galaxies se croisent, leurs étoiles ne se touchent presque jamais.","La Voie lactée et Andromède se rapprochent d’environ 110 km par seconde."],
	["Dans un amas, le gaz chaud entre les galaxies pèse plus que toutes les étoiles réunies.","Un amas courbe la lumière des galaxies situées derrière lui : il sert de loupe."]]
# Troisième fait de chaque famille : en vingt heures, on en croise des centaines.
const MORE:=[
	"Une étoile filante n’est pas une étoile : c’est un grain de poussière qui brûle en entrant dans l’atmosphère.",
	"La plupart des astéroïdes connus tournent entre Mars et Jupiter.",
	"Loin de son étoile, une comète n’a pas de queue : ses glaces ne s’évaporent qu’en s’en approchant.",
	"La Lune montre toujours la même face : elle tourne sur elle-même aussi vite qu’autour de la Terre.",
	"Vénus met plus de temps à tourner sur elle-même qu’à faire le tour du Soleil.",
	"On repère souvent ces planètes à leur ombre : l’étoile faiblit un peu quand elles passent devant.",
	"Une géante gazeuse n’a pas de sol : plus on descend, plus le gaz devient dense.",
	"Proxima du Centaure, l’étoile la plus proche du Soleil, est une naine rouge invisible à l’œil nu.",
	"La couleur d’une étoile dit sa température : les orangées sont plus froides que le Soleil, les bleues bien plus chaudes.",
	"Le Soleil contient plus de 99 % de la masse du Système solaire.",
	"Bételgeuse, à l’épaule d’Orion, est une étoile massive en fin de vie.",
	"Plus une naine blanche est lourde, plus elle est petite.",
	"Jocelyn Bell a découvert le premier pulsar en 1967. Son signal était si régulier qu’on a d’abord hésité sur son origine.",
	"Près d’un trou noir, le temps s’écoule plus lentement que loin de lui.",
	"Dans plusieurs milliards d’années, le Soleil finira sans doute lui aussi en nébuleuse planétaire.",
	"On voit rarement une exoplanète directement : c’est son étoile qui faiblit ou qui oscille.",
	"La plupart des grandes galaxies abritent en leur centre un trou noir géant.",
	"Les amas sont les plus grands ensembles que la gravité ait réussi à retenir."]
var game
var rocks
var wait:=FIRST_WAIT
var random:=RandomNumberGenerator.new()
var current:Dictionary={}
var recent:Array=[]

func build(owner_game):
	game=owner_game
	rocks=game.space.rocks
	random.randomize()

func eligible()->Array:
	var list:=[]
	for kind in 18:
		if game.state.bodies[kind]!="0": list.append(kind)
	return list

func studied(kind:int)->int:
	return int(game.state.comfort.get("studied",{}).get(str(kind),0))

# Une famille jamais étudiée passe avant les autres ; jamais deux fois de suite la même.
func choose()->int:
	var best:=-1
	var best_score:=-1.
	for kind in eligible():
		var score:=random.randf()+(1.2 if studied(kind)==0 else 0.)-(1.5 if recent.has(kind) else 0.)
		if best<0 or score>best_score:
			best=kind
			best_score=score
	return best

func begin(kind:=-1,style:=""):
	finish()
	if kind<0: kind=choose()
	if kind<0: return
	recent.append(kind)
	if recent.size()>3: recent.pop_front()
	if style=="":
		style="corps"
		if kind<=1 and random.randf()<.45: style="essaim"
		elif kind==13 and game.state.bodies[13]!="1" and random.randf()<.35: style="onde"
	var twin:Dictionary=rocks.represented({"kind":kind,"index":random.randi_range(0,40)})
	var slot:int=twin.get("slot",0)
	# Le passage se déroule là où regarde le joueur, s'il a une vitre devant lui.
	var yaw:float=game.space.yaw if game.space.through_glass(-game.space.camera.global_basis.z) else 0.
	var body:=Node3D.new()
	add_child(body)
	var look:Array=LOOKS[kind]
	match style:
		"essaim": swarm(body,kind)
		"onde": wave(body)
		_:
			var model:Node3D
			if kind>=16:
				model=preload("galaxy_view.gd").new()
				body.add_child(model)
				model.build(kind,slot,rocks)
				model.rotation=Vector3(.85,0.,.25)
			else:
				model=rocks.create_model(kind,false,kind not in [13,14],slot)
				body.add_child(model)
			if kind==2: tails(body,deg_to_rad(yaw))
			body.scale=Vector3.ONE*float(look[0])
	var title:String=twin.get("landmark","")
	if title=="": title=C.NAMES[kind]
	current={"kind":kind,"style":style,"node":body,"age":0.,"life":14. if style=="onde" else LIFE,"yaw":deg_to_rad(yaw),"side":-1. if random.randf()<.5 else 1.,
		"height":random.randf_range(-.08,.08),"near":float(look[1]),"spin":random.randf_range(.05,.13),"done":false,"title":title}
	# Repère compatible avec les repères du ciel.
	current.sign={"kind":kind,"body":body,"direction":Vector3.FORWARD,"render_depth":float(look[1]),"distance_m":float(look[1]),"scale":float(look[0]),"size_factor":1.,"settled":true,"landmark":title}
	place(0.)
	if style=="onde":
		game.signs.herald(current.sign,"Onde gravitationnelle","Deux trous noirs ont fusionné   ·   Clique vers le front")
		game.space.tremor=1.
	else: game.signs.herald(current.sign,"Un essaim croise l’Arche" if style=="essaim" else title+" frôle l’Arche","Clique dessus pour l’étudier")
	game.play(392)

## Modèle d'exemple, pour préparer ses matières au chargement.
func sample(kind:int,style:String)->Node3D:
	var body:=Node3D.new()
	if style=="essaim": swarm(body,kind)
	elif kind==2: tails(body,0.)
	elif kind>=16:
		var galaxy:=preload("galaxy_view.gd").new()
		body.add_child(galaxy)
		galaxy.build(kind,0,rocks)
	return body

func tails(body:Node3D,yaw:float):
	# Vers le large et à l'opposé de l'étoile : une queue ne balaie jamais l'Arche.
	var bright:Vector3=rocks.navigation.world_to_ship(rocks.sun_direction).rotated(Vector3.UP,yaw)
	var side:=-1. if bright.x>0. else 1.
	for dusty in 2:
		var cone:=CylinderMesh.new()
		cone.bottom_radius=.42
		cone.top_radius=2.6 if dusty else .95
		cone.height=9. if dusty else 13.
		cone.cap_top=false
		cone.cap_bottom=false
		cone.radial_segments=40
		cone.rings=12
		var node:=MeshInstance3D.new()
		node.mesh=cone
		node.material_override=rocks.shaded(preload("passage_tail.gdshader"),{"dusty":float(dusty),"seed":random.randf()*20.})
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(node)
		node.name="Queue"
		# La poussière prend du retard sur le gaz.
		var away:Vector3=(Vector3(.80*side,.22,-.62) if dusty else Vector3(.88*side,.16,-.46)).normalized().rotated(Vector3.UP,-yaw)
		node.quaternion=Quaternion(Vector3.UP,away)
		node.position=away*cone.height*.5

func swarm(body:Node3D,kind:int):
	var cloud:=MultiMesh.new()
	cloud.transform_format=MultiMesh.TRANSFORM_3D
	cloud.mesh=rocks.rock_shape(kind,2,1)
	cloud.instance_count=110
	var node:=MultiMeshInstance3D.new()
	node.multimesh=cloud
	var look:Dictionary=rocks.Variety.rock(kind,3)
	node.material_override=rocks.shaded(preload("mineral.gdshader"),{"quality":1,"tint":look.tint,"tint2":look.tint2,"seed":look.seed,"ice":look.ice,"metal":look.metal,"crater_density":look.craters})
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(node)
	var rows:=[]
	for i in cloud.instance_count:
		var away:=Vector3(random.randfn(0.,7.),random.randfn(0.,1.9),random.randfn(0.,2.6))
		if away.z>4.: away.z=4.
		var size:=.16*pow(random.randf_range(.02,1.),-.42)
		rows.append([away,Vector3(random.randfn(),random.randfn(),random.randfn()).normalized(),random.randf_range(.2,1.1),size,random.randf()*TAU])
	node.set_meta("rows",rows)
	body.set_meta("cloud",cloud)

func wave(body:Node3D):
	var ball:=SphereMesh.new()
	ball.radius=110.
	ball.height=220.
	ball.radial_segments=48
	ball.rings=24
	var node:=MeshInstance3D.new()
	node.mesh=ball
	node.material_override=rocks.shaded(preload("passage_wave.gdshader"),{})
	node.material_override.render_priority=-100
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(node)

func place(dt:float):
	var u:float=current.age/current.life
	var forward:=Vector3(sin(current.yaw),0.,-cos(current.yaw))
	var across:=Vector3(cos(current.yaw),0.,sin(current.yaw))*float(current.side)
	var eye:Vector3=rocks.viewer_offset
	var body:Node3D=current.node
	if current.style=="onde":
		body.position=eye
		body.quaternion=Quaternion(Vector3.BACK,(forward*.5-across).normalized())
		var skin:ShaderMaterial=body.get_child(0).material_override
		skin.set_shader_parameter("front",lerpf(-.05,1.25,u))
		skin.set_shader_parameter("power",sin(PI*clampf(u,0.,1.)))
		var angle:=lerpf(-.05,1.25,u)*PI
		current.sign.direction=((forward*.5-across).normalized()*cos(angle)+forward*sin(angle)).normalized()
		return
	# Ligne droite : lente au loin, plus vive au plus près.
	var reach:float=current.near*3.4
	var at:=forward*float(current.near)+across*(u-.5)*2.*reach
	at.y=current.near*(current.height+.10*sin(u*PI))
	at-=forward*absf(u-.5)*float(current.near)*.5
	# Jamais à travers un pôle : la trajectoire s'écarte de la coque.
	var room:float=float(current.sign.scale)*(.75 if current.style=="corps" else 2.2)+3.7
	var clear:=0.
	for x in [game.space.POLE_HOME.x,game.space.POLE_INDUSTRY.x]:
		clear=maxf(clear,(Vector3(x,0.,0.)-eye*.5).dot(forward)+room-float(current.near)*.5)
	body.position=eye*.5+at+forward*minf(clear,9.)
	current.sign.direction=(body.position-eye).normalized()
	if current.style=="essaim":
		var cloud:MultiMesh=body.get_meta("cloud")
		var rows:Array=body.get_child(0).get_meta("rows")
		for i in rows.size():
			var row:Array=rows[i]
			var rock:Vector3=body.position+row[0]+across*(current.age-current.life*.5)*row[2]*.30
			rock=Keepout.push(rock,row[3]*.6+.9,forward)-body.position
			cloud.set_instance_transform(i,Transform3D(Basis(row[1],row[4]+current.age*row[2]).scaled(Vector3.ONE*row[3]),rock))
	elif current.kind!=13:
		var model:Node3D=body.get_child(0)
		model.rotate_y(dt*current.spin*(2.4 if current.kind<=2 else 1.))
	if current.kind<=6 and current.style=="corps":
		if not current.has("skins"):
			current.skins=[]
			for item in body.find_children("*","MeshInstance3D",true,false):
				if item.material_override is ShaderMaterial and item.name!="Queue": current.skins.append(item.material_override)
		# Éclairé de trois quarts, du côté de l'étoile la plus brillante : jamais à
		# contre-jour, pour que son relief se lise.
		var bright:Vector3=rocks.navigation.world_to_ship(rocks.sun_direction)
		var flank:=signf(bright.dot(across)+.001)
		var sun:=(across*flank*.72+Vector3.UP*.42-forward*.62).normalized()
		for skin in current.skins:
			skin.set_shader_parameter("orbital_lighting",true)
			skin.set_shader_parameter("orbital_light",sun)

func finish():
	if current.is_empty(): return
	if is_instance_valid(current.node): current.node.queue_free()
	for salvo in game.signs.salvos.duplicate():
		if salvo.entries[0]==current.sign: game.signs.salvos.erase(salvo)
	current={}

## Tourne la vue vers le passage en cours, ou dit quand attendre le prochain.
func show_me():
	if current.is_empty(): game.announce("Rencontre","Rien n’approche pour l’instant. Reste dans la cabine : un astre passera d’ici quelques minutes.")
	else: game.space.look_at_sky(current.sign.direction)

func step(dt:float):
	if not current.is_empty():
		current.node.visible=not game.space.observing
		# L'astre attend le joueur occupé dans un écran ou dans une autre fenêtre.
		if game.dialog!="" or not game.gaze.focused: return
		current.age+=dt
		if current.age>=current.life: finish()
		else: place(dt)
		return
	if game.dialog!="" or not game.gaze.focused or game.state.credited[0]=="0": return
	wait-=dt
	if wait<=0.:
		wait=random.randf_range(WAIT[0],WAIT[1])*pow(.85,game.state.perk("radar"))
		begin()

## Clic du joueur. Vrai si le passage l'a reçu.
func catch(point:Vector2)->bool:
	if not aimed(point): return false
	study()
	return true

## L'astre de passage est-il sous ce point de l'écran ?
func aimed(point:Vector2)->bool:
	if current.is_empty() or current.done: return false
	var camera:Camera3D=game.space.camera
	var ray:=Frame.ray(camera,point)
	if not game.space.through_glass(ray): return false
	var body:Node3D=current.node
	if current.style=="onde":
		if ray.angle_to(current.sign.direction)>.45: return false
	else:
		var toward:=body.global_position-camera.global_position
		var half:float=current.sign.scale*(.5 if current.style=="corps" else 2.6)
		if current.kind==13: half=7.
		if ray.angle_to(toward)>maxf(atan(half/toward.length())*1.15,.055): return false
	return true

## Chaque sorte d'astre donne autre chose, et les effets se cumulent.
func reward(kind:int,gift:float)->String:
	var state=game.state
	var craft:int=state.CRAFTS[kind]
	var more:float=1.+.4*state.perk("glane")
	var spell:float=BOONS[craft][1]*more
	if craft==1 and state.studies.is_empty() or craft==3 and not state.factory_enabled.has(true): craft=0
	match craft:
		1:
			for item in state.studies: item.remaining=0.
			return BOONS[1][0]
		2: state.grant("clics",spell)
		3: state.grant("automates",spell)
		4: state.grant("production",spell)
		_:
			var more_gift:float=state.rate()*BOONS[0][1]*more
			state.earn(more_gift)
			return BOONS[0][0] % game.number(gift+more_gift)
	return BOONS[craft][0] % roundi(spell)

func study():
	current.done=true
	var state=game.state
	var kind:int=current.kind
	var book:Dictionary=state.comfort.get("studied",{})
	var first:=not book.has(str(kind))
	book[str(kind)]=studied(kind)+1
	state.comfort["studied"]=book
	var gift:float=maxf(25.,state.rate()*REWARD)*(1.+.4*state.perk("glane"))
	state.earn(gift)
	for salvo in game.signs.salvos.duplicate():
		if salvo.entries[0]==current.sign: game.signs.salvos.erase(salvo)
	game.signs.glint(current.sign)
	game.space.works.pulse_click()
	var facts:Array=FACTS[kind]+[MORE[kind]]
	var fact:String=facts[(studied(kind)-1)%facts.size()]
	if current.style=="onde": fact="Deux trous noirs ont fusionné. Sur Terre, une telle onde change la longueur d’un détecteur de 4 km de mille fois moins que la taille d’un proton. La lueur est imagée."
	var gain:="\n"+reward(kind,gift)
	if first: gain+="\nCollection de rencontres : %d / 18" % book.size()
	game.announce("Onde gravitationnelle" if current.style=="onde" else current.title,fact+gain,kind)
	game.toast_time=11.
	game.play(784)
	game.missions.tell("etude",kind)
	if first: game.space.shell.show_collection(book,game.portraits,true)
	game.save()
