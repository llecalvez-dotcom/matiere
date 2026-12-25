extends Node3D
## Tâches de bord : de courtes activités à faire de ses mains dans l'Arche. Quand rien
## d'autre n'occupe le joueur, la suivante arrive en deux à quatre minutes. Une tâche
## délaissée s'efface seule et ne coûte rien.
const C=preload("campaign.gd")
const Frame=preload("frame.gd")
const Astro=preload("astronomy.gd")
const FIRST_WAIT:=90.
const WAIT:=[140.,230.]
const PATIENCE:=200. # Secondes sans un geste avant qu'une tâche s'efface.
const REWARD:=40.    # Secondes de production.
## Titre, consigne, icône, machine (-1 : dans la cabine ou derrière la vitre), objectif.
const LIST:={
	"gouttes":["Attrape la matière échappée","Marche vers les gouttes. Saute pour les plus hautes.","atom",-1,8,"Marche vers les gouttes"],
	"fragments":["Désintègre les éclats","Clique sur les éclats qui passent derrière la vitre.","aim",-1,8,"Clique-les par la vitre"],
	"accord":["Règle le Collecteur","Clique sur lui quand l’anneau orange passe dans la bande verte.","collector",1,4,"Clique quand c’est vert"],
	"memoire":["Resynchronise les Automates","Regarde les vitrines s’allumer, puis clique dans le même ordre.","automates",2,3,"Répète l’ordre des lumières"],
	"tailles":["Complète une page de l’Atlas","Compare la taille de trois astres.","atlas",4,3,"Compare trois astres"]}
const NOTES:=[392,440,494,587,659,784,880,988]
var game
var random:=RandomNumberGenerator.new()
var wait:=FIRST_WAIT
var current:Dictionary={}
var recent:Array=[]

func build(owner_game):
	game=owner_game
	random.randomize()

# ---- Quand proposer une tâche ----

func open()->bool:
	# Une seule idée à la fois : rien avant le premier astéroïde du tout premier univers.
	return (game.state.credited[1]!="0" or game.state.credited[0]!="0" and game.state.bangs>0) and not game.state.finished() and not game.intro and not game.state.allocating()

func calm()->bool:
	return game.in_flight<=0. and not game.threats.busy() and game.passages.current.is_empty() and game.space.transit.is_empty() and not game.dragging

## Le joueur est-il dans la cabine, sans écran ouvert ?
func present()->bool:
	return game.dialog=="" and game.gaze.focused and not game.space.observing

func known()->Array:
	var list:=[]
	for kind in C.NAMES.size():
		if game.state.credited[kind]!="0" or game.state.atlas.has(C.NAMES[kind]): list.append(kind)
	return list

func possible()->Array:
	var s=game.state
	var list:=["gouttes","fragments"]
	# Le Collecteur garde son clic quand il y a de quoi verser.
	if s.level>0 and not (s.known_collector>s.level and s.collector_ready()) and s.known_click_rank<=s.click_rank: list.append("accord")
	if s.built.has("automates") and game.space.industry_open: list.append("memoire")
	if s.built.has("archives") and game.space.industry_open and not trio().is_empty(): list.append("tailles")
	return list

func begin(type:=""):
	finish(false)
	if type=="":
		var list:=possible()
		var fresh:=list.filter(func(item): return not recent.has(item))
		if fresh.is_empty(): fresh=list
		type=fresh[random.randi_range(0,fresh.size()-1)]
	recent.append(type)
	if recent.size()>2: recent.pop_front()
	current={"type":type,"have":0,"goal":LIST[type][4],"idle":0.,"age":0.,"nodes":[]}
	match type:
		"gouttes": spill()
		"fragments": scatter()
		"accord": detune()
		"memoire": scramble()
	game.play(523)
	game.missions.refresh()

func finish(won:bool):
	if current.is_empty(): return
	var type:String=current.type
	for node in current.nodes: if is_instance_valid(node): node.queue_free()
	current={}
	wait=random.randf_range(WAIT[0],WAIT[1])
	if won:
		var gift:=maxf(30.,game.state.rate()*REWARD)
		game.feats.count("taches")
		# Un collecteur bien réglé avance tout seul : le gain va droit dans sa jauge.
		if type=="accord" and game.state.collector_gift(gift*2.): game.missions.celebrate("Bien réglé   ·   %d %%" % floori(game.state.collector_share()*100.))
		else:
			game.state.earn(gift)
			game.missions.celebrate("Bien joué   ·   +%s" % game.number(gift))
		game.space.works.pulse_click()
	if game.dialog=="duty": game.close_dialog()
	if is_instance_valid(game.missions): game.missions.refresh()

## Un geste réussi.
func score():
	current.idle=0.
	current.have+=1
	game.play(NOTES[mini(current.have-1,NOTES.size()-1)])
	if current.have>=current.goal: finish(true)
	else: game.missions.refresh()

func step(dt:float):
	if current.is_empty():
		if not open() or not present(): return
		wait-=dt
		if wait<=0. and calm(): begin()
		return
	if not open(): return finish(false)
	if current.type=="tailles" and game.dialog=="duty": return compare(dt)
	visible=not game.space.observing
	if not present() or game.threats.busy(): return
	current.age+=dt
	current.idle+=dt
	if current.idle>PATIENCE: return finish(false)
	match current.type:
		"gouttes": gather(dt)
		"fragments": drift(dt)
		"accord": oscillate(dt)
		"memoire": recite(dt)

# ---- Ce que l'écran en dit ----

func title()->String: return LIST[current.type][0]
func glyph()->String: return LIST[current.type][2]
func place()->int: return LIST[current.type][3]
func share()->float: return float(current.have)/float(current.goal)

## Texte de la bulle d'aide : au début de la tâche, puis face à la machine concernée.
func caption(focus:int)->String:
	if current.is_empty(): return ""
	var here:=place()
	if focus>=0 and focus!=here: return ""
	if here<0: return LIST[current.type][1] if current.age<9. else ""
	if focus!=here: return ""
	match current.type:
		"accord": return "Clique quand l’anneau orange est dans la bande verte    ·    %d / %d" % [current.have,current.goal]
		"memoire": return "Regarde bien la suite" if current.phase!="repete" else "À toi : clique dans le même ordre    ·    %d / %d" % [current.at,current.suite.size()]
		"tailles": return "Atlas    ·    Clique pour compléter la page"
	return ""

## Conduit le joueur à la tâche.
func go():
	if current.is_empty() or game.dialog!="": return
	if place()>=0: return game.space.travel_to(place())
	if current.type=="fragments": return game.space.look_at_sky(current.out)
	var eye:Vector3=game.space.player_position
	var best:Vector3=Vector3.ZERO
	for drop in current.drops:
		if best==Vector3.ZERO or drop.at.distance_to(eye)<best.distance_to(eye): best=drop.at
	if best!=Vector3.ZERO: game.space.look_at_sky(best-eye)

## Clic sur une machine. Vrai si la tâche l'a pris.
func use(id:int)->bool:
	if current.is_empty() or id!=place() or game.threats.busy(): return false
	match current.type:
		"accord": return strike()
		"memoire": return touch()
		"tailles":
			ask()
			return true
	return false

# ---- Lumière commune ----

static var glow_picture:GradientTexture2D
static func halo(extent:float,strength:float)->MeshInstance3D:
	if glow_picture==null:
		var ramp:=Gradient.new()
		ramp.offsets=PackedFloat32Array([0.,.28,1.])
		ramp.colors=PackedColorArray([Color(1.,.97,.88,1.),Color(1.,.90,.70,.30),Color(1.,.85,.6,0.)])
		glow_picture=GradientTexture2D.new()
		glow_picture.gradient=ramp
		glow_picture.fill=GradientTexture2D.FILL_RADIAL
		glow_picture.fill_from=Vector2(.5,.5)
		glow_picture.fill_to=Vector2(.5,0.)
		glow_picture.width=64
		glow_picture.height=64
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE*extent
	var skin:=StandardMaterial3D.new()
	skin.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	skin.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	skin.albedo_texture=glow_picture
	skin.albedo_color=Color(1,1,1,strength)
	var node:=MeshInstance3D.new()
	node.mesh=quad
	node.material_override=skin
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

static func pane_light(color:Color)->StandardMaterial3D:
	var skin:=StandardMaterial3D.new()
	skin.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.cull_mode=BaseMaterial3D.CULL_DISABLED
	skin.albedo_color=color
	return skin

## Un exemplaire de chaque lumière, pour la préparation au chargement.
func sample()->Node3D:
	var root:=Node3D.new()
	root.add_child(halo(1.,.8))
	var plate:=MeshInstance3D.new()
	plate.mesh=QuadMesh.new()
	plate.material_override=pane_light(Color(1,1,1,.3))
	plate.position.x=.6
	root.add_child(plate)
	bead(root,.2).position.x=-.6
	game.space.hoop(root,-.6,.3,.03,"#ffae5c")
	for i in SHAPES.size():
		var rock:Node3D=game.space.rocks.create_model(0 if i<2 else 1,false,true,SHAPES[i])
		rock.position=Vector3(i-1.,1.2,0.)
		root.add_child(rock)
	return root

# ---- Gouttes de matière dans la cabine ----

const REACH:=.95
static var bead_mesh:SphereMesh # Partagée : huit billes neuves d'un coup se voyaient à l'image.
func bead(parent:Node3D,extent:float)->MeshInstance3D:
	if bead_mesh==null:
		bead_mesh=SphereMesh.new()
		bead_mesh.radius=1.
		bead_mesh.height=2.
		bead_mesh.radial_segments=20
		bead_mesh.rings=10
	var node:=MeshInstance3D.new()
	node.mesh=bead_mesh
	node.material_override=game.space.material(game.space.GLOW)
	node.scale=Vector3.ONE*extent
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func spill():
	var space=game.space
	var home:Vector3=space.POLE_HOME if space.player_position.x<0. else space.POLE_INDUSTRY
	current["drops"]=[]
	for i in current.goal:
		var spot:=home
		for attempt in 30:
			spot=home+Vector3.FORWARD.rotated(Vector3.UP,TAU*(i+random.randf_range(-.35,.35))/current.goal)*random.randf_range(.65,1.5)
			if space.can_stand(spot): break
		# Une goutte sur quatre flotte trop haut pour être prise sans sauter.
		spot.y=random.randf_range(.66,.74) if i%4==3 else random.randf_range(-.70,.10)
		var node:=Node3D.new()
		add_child(node)
		bead(node,.022 if i%4!=3 else .026)
		node.add_child(halo(.46,1.))
		space.cabin_layer(node)
		node.position=spot
		current.nodes.append(node)
		current.drops.append({"node":node,"at":spot,"turn":random.randf()*TAU,"taken":false})

func gather(dt:float):
	var space=game.space
	var eye:Vector3=space.camera.position
	for drop in current.drops.duplicate():
		drop.turn+=dt
		var flat:=Vector2(drop.at.x-eye.x,drop.at.z-eye.z).length()
		var above:float=drop.at.y-eye.y
		if not drop.taken and not space.seated and flat<REACH and above<.42: drop.taken=true
		if drop.taken:
			var goal:=eye+Vector3(0.,-.38,0.)
			drop.at=drop.at.move_toward(goal,dt*4.2)
			if drop.at.distance_to(goal)<.14:
				drop.node.queue_free()
				current.drops.erase(drop)
				space.works.pulse_click()
				score()
				if current.is_empty(): return
				continue
		drop.node.position=drop.at+(Vector3.ZERO if drop.taken else Vector3(sin(drop.turn*.7)*.04,sin(drop.turn*1.3)*.035,cos(drop.turn*.9)*.04))
		drop.node.scale=Vector3.ONE*(1.+.12*sin(drop.turn*3.1))*minf(1.,current.age*2.)

# ---- Éclats derrière la vitre ----

const FLOCK:=11
const SHAPES:=[3,7,11] # Rangs des éclats, sculptés au chargement du jeu.
func scatter():
	var space=game.space
	var west:bool=space.player_position.x<0.
	var home:Vector3=space.POLE_HOME if west else space.POLE_INDUSTRY
	var yaw:=deg_to_rad(game.threats.nearest_bay(space.yaw,west,[]))
	var out:=Vector3(sin(yaw),0.,-cos(yaw))
	current.merge({"out":out,"across":Vector3(cos(yaw),0.,sin(yaw)),"home":home,"rocks":[],"born":0})
	drift(0.)

## Un éclat de plus. Un seul par image : sculpter toute la nuée d'un coup figeait le jeu.
func hatch(i:int):
	var space=game.space
	var out:Vector3=current.out
	var bright:Vector3=(current.across*.72+Vector3.UP*.45-out*.6).normalized()
	var kind:=0 if i%3!=2 else 1
	var slot:int=SHAPES[i%3]
	var extent:=random.randf_range(.75,1.25)
	var node:=Node3D.new()
	add_child(node)
	var model:Node3D=space.rocks.create_model(kind,false,true,slot)
	node.add_child(model)
	model.scale=Vector3.ONE*extent
	for item in model.find_children("*","MeshInstance3D",true,false):
		if item.material_override is ShaderMaterial:
			item.material_override.set_shader_parameter("orbital_lighting",true)
			item.material_override.set_shader_parameter("orbital_light",bright)
	node.add_child(halo(extent*3.4,.34))
	var lane:=random.randf_range(11.,19.)
	current.nodes.append(node)
	current.rocks.append({"node":node,"model":model,"kind":kind,"slot":slot,"size":extent,"way":out,"lane":lane,"height":random.randf_range(-.17,.20)*lane,
		"x":lerpf(-1.,1.,(i+random.randf())/FLOCK)*lane,"speed":random.randf_range(.8,1.7),"axis":Vector3(random.randfn(),random.randfn(),random.randfn()).normalized(),"spin":random.randf_range(.4,1.2)})

func drift(dt:float):
	if current.born<FLOCK:
		hatch(current.born)
		current.born+=1
	for rock in current.rocks:
		rock.x+=rock.speed*dt
		if rock.x>rock.lane*1.25: rock.x=-rock.lane*1.25
		rock.node.position=current.home+current.out*rock.lane+current.across*rock.x+Vector3.UP*rock.height
		rock.model.rotate(rock.axis,rock.spin*dt)

## Clic vers le ciel. Vrai si un éclat a été touché.
func catch(point:Vector2)->bool:
	var best:=aimed(point)
	if best.is_empty(): return false
	current.rocks.erase(best)
	game.threats.flare(best.node.position,best.size*3.)
	game.threats.shards(best,16,.55)
	best.node.queue_free()
	score()
	return true

func aimed(point:Vector2)->Dictionary:
	if current.is_empty() or current.type!="fragments" or game.threats.busy(): return {}
	var ray:=Frame.ray(game.space.camera,point)
	if not game.space.through_glass(ray): return {}
	var best:={}
	var least:=INF
	for rock in current.rocks:
		var toward:Vector3=rock.node.position-game.space.camera.position
		var away:=ray.angle_to(toward)
		if away<maxf(atan(rock.size*.5/toward.length())*1.5,.045) and away<least:
			least=away
			best=rock
	return best

# ---- Anneau du Collecteur ----

const SLACK:=.085
func detune():
	var space=game.space
	var root:=Node3D.new()
	space.machines[1].base.add_child(root)
	# Un anneau orange, une bande verte : rien à voir avec les anneaux blancs du décor.
	current["ring"]=space.hoop(root,-.14,.272,.020,"#ffae5c")
	var tube:=CylinderMesh.new()
	tube.top_radius=.266
	tube.bottom_radius=.266
	tube.height=SLACK*2.
	tube.cap_top=false
	tube.cap_bottom=false
	var band:=MeshInstance3D.new()
	band.mesh=tube
	band.material_override=pane_light(Color(.62,.90,.68,.26))
	band.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(band)
	current["band"]=band
	current["marks"]=[space.hoop(root,0.,.268,.007,"#a8d8b2"),space.hoop(root,0.,.268,.007,"#a8d8b2")]
	space.cabin_layer(root)
	current.nodes.append(root)
	current["phase"]=random.randf()*TAU
	aim_ring()

func aim_ring():
	var before:float=current.get("target",9.)
	for attempt in 12:
		current["target"]=-.14+random.randf_range(-.36,.36)
		if absf(current.target-before)>.16: break
	current.marks[0].position.y=current.target-SLACK
	current.marks[1].position.y=current.target+SLACK
	current.band.position.y=current.target

func oscillate(dt:float):
	current.phase+=dt*(1.35+.30*current.have)
	current.ring.position.y=-.14+.50*sin(current.phase)

func strike()->bool:
	if absf(current.ring.position.y-current.target)<=SLACK+.012:
		game.space.works.surge=1.
		score()
		if not current.is_empty(): aim_ring()
	else:
		current.idle=0.
		game.play(196)
	return true

# ---- Suite de vitrines des Automates ----

func scramble():
	var board:Node3D=game.space.works.board
	var root:=Node3D.new()
	board.add_child(root)
	root.position.z=.012
	current.nodes.append(root)
	current["cells"]=[]
	for k in 18:
		var quad:=QuadMesh.new()
		quad.size=Vector2(1.11/6.-.012,.65/3.-.012)
		var node:=MeshInstance3D.new()
		node.mesh=quad
		var skin:=pane_light(Color(.78,.93,.81,0.))
		node.material_override=skin
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
		node.position=Vector3(((k%6)+.5)/6.*1.11-.555,.325-(floorf(k/6.)+.5)/3.*.65,0.)
		current.cells.append(skin)
	current["lights"]=[]
	current.lights.resize(18)
	current.lights.fill(0.)
	game.space.cabin_layer(root)
	compose()

func compose():
	var suite:=[]
	while suite.size()<3+int(current.have):
		var cell:=random.randi_range(0,17)
		if not suite.has(cell): suite.append(cell)
	current["suite"]=suite
	rewind(1.)

func rewind(delay:float):
	current["phase"]="montre"
	current["at"]=0
	current["clock"]=-delay

## Vitrine visée, ou -1.
func pane(point:Vector2)->int:
	var camera:Camera3D=game.space.camera
	var board:Node3D=game.space.works.board
	var from:Vector3=board.to_local(camera.global_position)
	var ray:Vector3=board.global_basis.inverse()*Frame.ray(camera,point)
	if absf(ray.z)<.0001: return -1
	var at:=from+ray*(-from.z/ray.z)
	if absf(at.x)>=.555 or absf(at.y)>=.325: return -1
	return clampi(floori((at.x+.555)/1.11*6.),0,5)+6*clampi(floori((.325-at.y)/.65*3.),0,2)

func recite(dt:float):
	var space=game.space
	var beside:bool=space.player_position.distance_to(space.machines[2].base.position*Vector3(1,0,1))<3.4 and absf(wrapf(space.station_heading(2)-space.yaw,-180.,180.))<38.
	var aim:=-1
	if current.phase=="montre" and beside:
		# La suite attend que le joueur soit devant pour se jouer.
		current.clock+=dt
		var at:=floori(current.clock/.66)
		if current.clock>=0. and at>=current.suite.size():
			current.phase="repete"
			current.at=0
		elif current.clock>=0. and at>=current.at:
			current.at=at+1
			current.lights[current.suite[at]]=1.
			game.play(NOTES[current.suite[at]%NOTES.size()])
	elif current.phase=="repete":
		if not beside: rewind(.6)
		elif space.focus==2: aim=pane(game.gaze.CENTER if game.gaze.steering else game.get_local_mouse_position())
	for k in 18:
		current.lights[k]=maxf(0.,current.lights[k]-dt*1.9)
		var floor_light:=.16 if k==aim else 0.
		current.cells[k].albedo_color.a=maxf(floor_light,minf(1.,current.lights[k]*1.5)*.80)

func touch()->bool:
	var cell:=pane(game.origin)
	if cell<0: return false # Le pupitre garde son usage.
	if current.phase!="repete": return true
	current.idle=0.
	current.lights[cell]=1.
	if cell!=current.suite[current.at]:
		game.play(196)
		rewind(1.1)
		return true
	current.at+=1
	game.play(NOTES[cell%NOTES.size()])
	if current.at>=current.suite.size():
		score()
		if not current.is_empty(): compose()
	return true

# ---- Comparer trois astres ----

## Trois familles connues de tailles nettement différentes, ou [].
func trio()->Array:
	var pool:=known()
	for attempt in 40:
		if pool.size()<3: break
		pool.shuffle()
		var pick:=pool.slice(0,3)
		var sizes:=pick.map(func(kind): return Astro.diameter(kind))
		sizes.sort()
		if sizes[1]>sizes[0]*1.6 and sizes[2]>sizes[1]*1.6: return pick
	return []

var words:Array=[]
func ask():
	var pick:=trio()
	if pick.is_empty(): return finish(false)
	var largest:=random.randf()<.5
	var best:int=pick[0]
	for kind in pick: if (Astro.diameter(kind)>Astro.diameter(best))==largest and kind!=best: best=kind
	current["pick"]=pick
	current["answer"]=best
	current["clock"]=-1.
	var card:Panel=game.modal("duty","Lequel est le plus grand ?" if largest else "Lequel est le plus petit ?",true,860.,420.,"atlas","Clique sur un astre")
	words=[]
	for i in 3:
		var kind:int=pick[i]
		var btn:Button=game.tile(card,36.+i*266.,110.,256.,226.,answer.bind(i),false,24)
		game.medallion(btn,kind,58,16,140)
		game.label(btn,C.NAMES[kind],8,162,240,26,15,game.WHITE,true,1)
		words.append([btn,game.label(btn,"",8,190,240,24,14,game.MUTED,false,1)])
	game.pips(card,36.,370.,788.,current.goal,current.have,8.)

func answer(i:int):
	if current.is_empty() or current.type!="tailles" or current.clock>=0.: return
	var good:bool=current.pick[i]==current.answer
	current["good"]=good
	current.clock=0.
	current.idle=0.
	for k in 3:
		words[k][1].text="Environ "+Astro.length_text(Astro.diameter(current.pick[k]))
		if current.pick[k]==current.answer: game.mark(words[k][0],true,24)
	game.play(NOTES[current.have+3] if good else 196)

func compare(dt:float):
	if current.clock<0.: return
	current.clock+=dt
	if current.clock<(1.5 if current.good else 2.6): return
	current.clock=-1.
	if current.good:
		score()
		if current.is_empty(): return
	ask()
