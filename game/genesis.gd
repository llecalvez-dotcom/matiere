extends "res://finale.gd"
## Cinématique du Big Bang : l'univers du joueur se contracte, tient dans un point,
## puis s'étend à nouveau. Elle s'ouvre sur la répartition des points ; tant que ses
## points ne sont pas placés, le joueur ne peut rien faire d'autre.
const SOUND=preload("res://sounds/genesis.res")
# Titre, texte, durée. Le son est écrit sur ces durées (tools/effets_sonores.py).
const CUTS:=[
	["Tout se rejoint","Tes astres retombent vers un même point. Cette contraction est imaginée : l’univers réel, lui, s’étend toujours.",7.],
	["Un seul point","Tout ce que nous voyons du ciel aurait tenu dans moins que la taille d’un atome.",3.5],
	["Big Bang","Très chaud et très dense, l’univers se dilate et se refroidit. La matière pourra bientôt s’assembler.",9.]]
const LAW_WORDS:=["Roches doublées : ta collecte grandit deux fois plus vite","Planètes doublées : elles nourrissent aussi ta collecte","Étoiles doublées, et ta collecte s’en nourrit","Astres compacts doublés, et ta collecte s’en nourrit","Galaxies doublées, et ta collecte s’en nourrit"]
const SIZES:=[.30,.42,.40,.55,.85,.90,1.25,.80,1.0,1.15,1.5,.55,.42,.55,1.7,1.5,2.3,2.6]
const EFFECTS:=[["Collecte","collector","Production de matière",5],["Clics","atom","Matière par clic",12],["Fabrication","foundry","Vitesse de fabrication",10],["Automates","automates","Vitesse des automates",10],["Recherche","lab","Prix des recherches",-13]]
var past:Array=[]        # Quantités de l'univers qui s'achève.
var story:Dictionary={}
var falling:Array=[]
var stars:ShaderMaterial
var placed:=[0,0,0,0,0]  # Niveaux ajoutés pendant cette répartition.
var budget:=0
var lit:=0.
var leaving:=false

func build(owner_game):
	stagehand(owner_game)
	# Le texte se lit à gauche de l'image, loin du panneau de répartition.
	controls=Control.new()
	controls.mouse_filter=MOUSE_FILTER_IGNORE
	put(self,controls,0,0,1440,880)
	action(controls,"Passer",1296,812,112,42,finish,false,15)
	music=AudioStreamPlayer.new()
	music.stream=SOUND
	music.volume_db=-3.
	game.add_child(music)
	for i in CUTS.size():
		var stage:=Node3D.new()
		view.add_child(stage)
		stages.append(stage)
		actors.append({})
	budget=game.state.points
	var universes:Array=game.state.comfort.get("universes",[])
	if not universes.is_empty(): story=universes[-1]
	prepare()

func prepare():
	var random:=RandomNumberGenerator.new()
	random.seed=1927
	# 0 · La matière de l'ancien univers, aux couleurs de ses familles.
	var kinds:=[]
	for kind in past.size(): if past[kind]!="0": kinds.append(kind)
	if kinds.is_empty(): kinds=[0]
	var first:=PackedVector3Array()
	var second:=PackedVector3Array()
	var colors:=PackedColorArray()
	var sizes:=PackedVector2Array()
	for i in 17000:
		var bearing:=random.randf()*TAU
		var reach:=1.2+9.5*pow(random.randf(),.62)
		var mist:=i%7==0
		first.append(Vector3(cos(bearing)*reach,random.randfn(0.,.42+reach*.09),sin(bearing)*reach))
		second.append(direction(random)*.03*random.randf())
		var tone:Color=rocks.launch_tint(kinds[random.randi()%kinds.size()]).lerp(Color("ffe6c4"),random.randf_range(.1,.5))
		tone.a=random.randf_range(.035,.09) if mist else random.randf_range(.3,.95)
		colors.append(tone)
		sizes.append(Vector2(random.randf(),random.randf_range(480.,1100.) if mist else random.randf_range(16.,52.)*(3. if i%80==0 else 1.)))
	actors[0].dust=cloud(stages[0],first,second,colors,sizes)
	actors[0].glare=sprite(stages[0],preload("stellar_flash.gdshader"),{"strength":0.,"turn":.3})
	# Ses propres astres, des plus grands aux plus petits.
	kinds.reverse()
	var shown:Array=kinds.slice(0,9)
	for j in shown.size():
		var kind:int=shown[j]
		var body:=body_of(stages[0],kind,0)
		var plane:=kind>=16
		falling.append([body,j*2.399963+.6,2.5+j*.62,random.randf_range(-.8,.8),SIZES[kind],plane])
		if kind<=6: each_material(body,"orbital_lighting",false)
	# 1 · Le point.
	actors[1].spark=sprite(stages[1],preload("stellar_flash.gdshader"),{"strength":.4,"turn":.15})
	# 2 · L'expansion, et les étoiles que les points rallument.
	actors[2]=make_burst(stages[2],random)
	first=PackedVector3Array(); second=PackedVector3Array(); colors=PackedColorArray(); sizes=PackedVector2Array()
	for i in 1300:
		var place:=direction(random)*random.randf_range(17.,40.)
		first.append(place)
		second.append(place)
		colors.append([Color("ff9a63"),Color("ffd9a0"),Color("fff3da"),Color("a9c8ff")][random.randi()%4]*Color(1,1,1,random.randf_range(.5,1.)))
		sizes.append(Vector2(random.randf(),random.randf_range(60.,150.)*(3. if i%26==0 else 1.)))
	stars=cloud(stages[2],first,second,colors,sizes)
	stars.set_shader_parameter("reveal",0.)

## `film` faux : reprise d'une répartition interrompue, sans revoir la cinématique.
func start(film:bool):
	if film: return
	warm=4
	finish()

func open(index:int):
	chapter=index
	clock=0.
	for i in stages.size(): stages[i].visible=i==index
	heading.text=CUTS[index][0]
	body.text=CUTS[index][1]
	figure.text=["%s objets lancés   ·   %s" % [C.compact(str(story.get("sent","0"))),story.get("progress","")] if not story.is_empty() else "","",
		"Univers n° %d" % (game.state.bangs+1)][index]
	if index==0 and game.state.sound: music.play()
	play(0.)

func next():
	if finished: return
	if chapter<CUTS.size()-1: open(chapter+1)
	else: finish()

func finish():
	if finished: return
	if chapter!=2:
		open(2)
		clock=CUTS[2][2]
		# Le son saute la contraction, mais garde la résonance.
		if music.playing:
			music.seek(13.)
			ease_music(-3.)
	finished=true
	controls.hide()
	show_report()
	ended.emit()

func _process(dt):
	if warm<4:
		for stage in stages: stage.show()
		look(Vector3(0,2.4,10.))
		warm+=1
		if warm==4 and chapter<0: open(0)
		return
	clock+=dt
	play(clock)
	if not finished and clock>=CUTS[chapter][2]: next()

func play(t:float):
	var long:float=CUTS[chapter][2]
	flash.color=Color(1,1,1,0)
	veil.color.a=0.
	caption_box.modulate.a=0. if finished else smoothstep(.4,1.5,t)*(1.-smoothstep(long-.8,long-.1,t))
	camera.h_offset=0.
	var cast:Dictionary=actors[chapter]
	match chapter:
		0:
			veil.color.a=1.-smoothstep(0.,.9,t)
			var u:=clampf(t/long,0.,1.)
			var fall:=pow(u,2.6)
			var shake:=.05*pow(u,4.)
			look(Vector3(sin(.3+u*.7)*lerpf(12.5,5.2,u*u),lerpf(4.6,1.5,u),cos(.3+u*.7)*lerpf(12.5,5.2,u*u))+Vector3(sin(t*47.),cos(t*39.),0.)*shake)
			cast.dust.set_shader_parameter("settle",fall)
			cast.dust.set_shader_parameter("stagger",.55)
			cast.dust.set_shader_parameter("swirl",t*.25+7.*pow(u,3.))
			cast.dust.set_shader_parameter("size",lerpf(1.25,.8,u))
			cast.dust.set_shader_parameter("gain",1.2+2.6*pow(u,5.))
			for j in falling.size():
				var item:Array=falling[j]
				# Les plus proches tombent les premiers.
				var own:=clampf(u*(1.18+.05*(falling.size()-j))-.02*j,0.,1.)
				var left:=1.-pow(own,3.)
				var angle:float=item[1]+u*.9+5.5*pow(own,3.4)
				var body_node:Node3D=item[0]
				body_node.position=Vector3(cos(angle)*item[2],item[3]*left,sin(angle)*item[2])*Vector3(left,1.,left)
				body_node.scale=Vector3.ONE*maxf(.001,item[4]*pow(left,.8))
				if item[5]: body_node.quaternion=Basis.looking_at(-camera.position.normalized(),Vector3.UP).get_rotation_quaternion()*Quaternion(Vector3.RIGHT,.75)*Quaternion(Vector3.BACK,t*.5)
				else: body_node.rotation.y=t*.5
				body_node.visible=left>.02
			glow_at(cast.glare,3.+9.*pow(u,6.),.15+1.5*pow(u,3.),0.)
		1:
			look(Vector3(0.,0.,5.))
			# Le point tremble de plus en plus vite.
			var pulse:=.5+.5*sin(t*(5.+t*5.))
			var spark:=smoothstep(0.,.5,t)
			glow_at(cast.spark,.55+.10*pulse+.5*pow(clampf((t-long+.35)/.35,0.,1.),2.),(.35+.22*pulse)*spark,0.)
		2:
			look(Vector3(sin(.55+t*.02)*7.5,1.2,cos(.55+t*.02)*7.5),Vector3.ZERO,52.)
			flash.color=Color(1.,.98,.95,1.-smoothstep(.12,1.9,t))
			expand(cast,t)
			lit=lerpf(lit,goal(),.03)
			stars.set_shader_parameter("reveal",lit)
			stars.set_shader_parameter("size",1.2)
			stars.set_shader_parameter("gain",1.3)
			camera.h_offset=3.1*smoothstep(long-1.,long+1.6,t)
	camera.v_offset=0. if finished else -.10*camera.position.length()*tan(deg_to_rad(camera.fov*.5))*2.
	if game.state.comfort.has("soft_flashes"): flash.color.a*=.25

# ---- Répartition ----

# Chaque niveau placé rallume une part du ciel.
func goal()->float:
	if not finished: return .06
	return clampf(.12+.88*(1.-float(game.state.points)/maxf(1.,budget)),0.,1.)

func show_report():
	clear_report()
	var state=game.state
	report=screen(self,764,58,630,764,36,.74)
	label(report,"Répartis tes points",36,24,360,40,27,WHITE,true)
	label(report,"Ces bonus sont permanents, d’un univers à l’autre.",36,62,420,24,15,MUTED)
	label(report,str(state.points),440,18,154,54,44,SAND if state.points>0 else MUTED,true,2)
	label(report,"point restant" if state.points==1 else "points restants",440,66,154,22,14,MUTED,false,2)
	for i in EFFECTS.size():
		var y:=104.+i*106.
		var rank:int=state.prestige_ranks[i]
		panel(report,26,y,578,97,TILE,CLEAR,16)
		icon(report,EFFECTS[i][1],46,y+33,SAGE,1.15)
		label(report,EFFECTS[i][0],94,y+9,200,30,19,WHITE,true)
		label(report,"%s   %s   →   %s" % [EFFECTS[i][2],effect(i,rank),effect(i,rank+1)] if rank<5 else "%s   %s" % [EFFECTS[i][2],effect(i,rank)],94,y+38,340,22,14,Color("cdd5cf"))
		pips(report,90,y+68,150,5,rank,12.)
		if placed[i]>0: icon_action(report,"minus",430,y+27,42,take_back.bind(i),"Reprendre ce niveau")
		var price:="Maximum" if rank>=5 else "+   %d pts" % state.prestige_price(i)
		var buy:=action(report,price,482,y+26,108,44,spend.bind(i),state.can_prestige(i),16)
		buy.disabled=not state.can_prestige(i)
		var need:=why_not(i)
		if need!="": label(report,need,250,y+66,222 if placed[i]==0 else 172,22,14,GOLD,false,2)
	var ready:bool=not state.affordable() and not state.choosing_law()
	var note:="Place tous tes points pour continuer." if state.affordable() else "Choisis la nature de ton univers, à gauche."
	if ready: note="Tout est prêt." if state.points==0 else "%d point%s en réserve pour le prochain Big Bang : aucun niveau n’est encore à ce prix." % [state.points,"s" if state.points>1 else ""]
	label(report,note,36,638,560,24,14,SAGE if ready else GOLD,false,1)
	var go:=action(report,"Commencer ce nouvel univers",26,676,578,62,leave.bind(false),ready,20)
	go.disabled=not ready
	go.name="Go"
	report.name="Repartition"
	summary()
	if state.comfort.has("law_offer"): offer_laws()

func summary():
	var card:=Control.new()
	card.name="Resume"
	card.mouse_filter=MOUSE_FILTER_IGNORE
	put(self,card,60,470,620,340)
	# Un voile sombre garde le texte lisible sur les étoiles.
	var ramp:=Gradient.new()
	ramp.offsets=PackedFloat32Array([0.,.55,1.])
	ramp.colors=PackedColorArray([Color("020306d8"),Color("020306a0"),Color("02030600")])
	var fade:=GradientTexture2D.new()
	fade.gradient=ramp
	fade.fill=GradientTexture2D.FILL_RADIAL
	fade.fill_from=Vector2(.42,.5)
	fade.fill_to=Vector2(1.,.5)
	var shadow:=TextureRect.new()
	shadow.texture=fade
	shadow.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	shadow.mouse_filter=MOUSE_FILTER_IGNORE
	put(card,shadow,-140,-90,940,430)
	label(card,"Univers n° %d" % (game.state.bangs+1),0,0,620,64,46,WHITE,true)
	paragraph(card,"Tout repart de zéro : matière, machines, plans et astres lancés.",0,68,560,52,18,Color("d8dfd9"))
	label(card,"Production de base   × %s" % game.number(game.state.multiplier()),0,124,600,30,20,SAND,true)
	paragraph(card,"Tu gardes tes bonus, les pages de l’Atlas, tes expériences résolues et tes rencontres.",0,162,560,50,16,Color("aebab9"))
	if not story.is_empty(): label(card,"Univers précédent : %s objets, %s" % [C.compact(str(story.sent)),story.progress],0,222,620,26,15,MUTED)

## Trois univers possibles : chacun double les échelons d'un métier.
func offer_laws():
	var state=game.state
	var offer:Array=state.comfort.law_offer
	var card:=screen(self,46,96,600,102+offer.size()*78,36,.74)
	card.name="Lois"
	label(card,"Choisis ton univers",32,18,400,40,25,WHITE,true)
	for i in offer.size():
		var law:=int(offer[i])
		var chosen:bool=state.law()==law
		var row:=tile(card,22,72+i*78,556,70,choose_law.bind(law),chosen,24)
		row.name="Loi%d" % law
		icon(row,["collector","lab","atom","foundry","bang"][law],22,22,SAGE,1.1)
		label(row,state.LAWS[law],72,9,300,28,19,WHITE,true)
		label(row,LAW_WORDS[law],72,38,470,22,15,Color("cdd5cf"))
		if chosen: icon(row,"check",506,24,SAGE)

func choose_law(law:int):
	game.state.comfort["law"]=law
	game.play(587)
	game.save()
	show_report()

func clear_report():
	for name_of in ["Repartition","Resume","Lois"]:
		var old:=get_node_or_null(name_of)
		if old!=null:
			remove_child(old)
			old.queue_free()

func effect(i:int,rank:int)->String:
	if rank==0: return "0 %"
	match i:
		0: return "+%d %%" % (5*rank) if rank<2 else "+%s %%" % str(snappedf((pow(1.05,rank)-1.)*100.,.1)).replace(".",",")
		1: return "+%s %%" % whole((pow(1.12,rank)-1.)*100.)
		2,3: return "+%s %%" % whole((pow(1.10,rank)-1.)*100.)
	return "−%s %%" % whole((1.-1./pow(1.15,rank))*100.) if rank>0 else "0 %"

func whole(value:float)->String:
	return str(roundi(value))

func why_not(i:int)->String:
	var state=game.state
	var rank:int=state.prestige_ranks[i]
	if rank>=5 or state.can_prestige(i): return ""
	if state.bangs<rank+1: return "Niveau %d après %d Big Bang" % [rank+1,rank+1]
	if state.prestige_earned<(rank+1)*5: return "Dès %d points gagnés en tout" % ((rank+1)*5)
	var short:int=state.prestige_price(i)-state.points
	return "Il manque %d point%s" % [short,"s" if short>1 else ""] if short>0 else ""

func spend(i:int):
	if not game.state.buy_prestige(i): return
	placed[i]+=1
	game.play(523+i*70)
	game.save()
	show_report()

func take_back(i:int):
	if placed[i]<=0 or not game.state.refund_prestige(i): return
	placed[i]-=1
	game.play(262)
	game.save()
	show_report()

func leave(_observe:bool):
	if leaving or not game.state.finish_allocation(): return
	leaving=true
	game.save()
	flash.move_to_front()
	flash.mouse_filter=MOUSE_FILTER_STOP
	var fade:=create_tween()
	fade.tween_method(func(value:float): modulate=Color(1,1,1,value),1.,0.,.9)
	fade.tween_callback(game.leave_genesis)

func _input(event):
	if not (event is InputEventKey and event.pressed and not event.echo): return
	if finished:
		# Aucune touche ne ferme la répartition.
		if event.keycode==KEY_ENTER: leave(false)
	elif event.keycode in [KEY_SPACE,KEY_RIGHT,KEY_ENTER]: next()
	elif event.keycode==KEY_ESCAPE: finish()
	get_viewport().set_input_as_handled()
