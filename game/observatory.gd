extends "res://interface.gd"
## Observatoire. Par défaut, rien d'autre que le ciel : la souris dirige le regard, la
## molette grossit, un clic s'approche de ce qu'on vise. Espace fait apparaître les
## instruments et rend le curseur. L'astre visé grandit au milieu du vrai ciel : voir
## stage.gd.
const Astro=preload("astronomy.gd")
const C=preload("campaign.gd")
const Stellar=preload("stellar.gd")
const Stage=preload("stage.gd")
const Atlas=preload("atlas_data.gd")
const Landmarks=preload("landmarks.gd")
const FULL:=32.          # Plus fort grossissement du ciel : au-delà, plus rien à voir.
const CATCH:=1.4         # Grossissement à partir duquel la molette va jusqu'à l'astre visé.
const BACKDROP:=1.22     # Grossissement du ciel derrière un astre : sous le seuil de la loupe.
const MIDDLE:=Vector2(720,440)
const SPRING:=5.2        # Vivacité du regard guidé.
var space:Node3D
var game
var selected:Dictionary={}
var backdrop:Dictionary={} # Objet peint dans le ciel ; selected est l'astre qu'il représente.
var stage:Control          # Vue rapprochée en cours.
var fading:Array=[]        # Vues qui s'effacent.
var bare:=true
var zoom_goal:=1.
var gaze_goal:=Vector2.ZERO # Lacet et tangage visés, en degrés.
var tracking:=false        # Le regard suit la cible.
var swing:=Vector2.ZERO    # Vitesse du regard guidé, en degrés par seconde.
var drift:=0.              # Lente rotation autour de l'astre quand on ne touche à rien.
var pointer:=MIDDLE        # Point que le grossissement garde en place.
var family:=-1
var touring:=false
var tour_wait:=0.
var tour_list:Array=[]
var tour_index:=-1
var system_cursor:=-1
var catalogue:Array=[]
var catalogue_index:Dictionary={}
var last_catalogue_revision:=-1
var last_catalogue_time:=-10000
var companion_wait:=0.
var still:=0.              # Temps écoulé depuis le dernier mouvement.
var catchable:=false
var catch_wait:=0.
var clock:=0.
var heading:=0.            # Dernier cap de l'Arche, en radians.
# Instruments
var desk:Control
var glass:Control          # Dessins : point de visée, noms des compagnons.
var whisper:Label
var whisper_time:=0.
var card:Panel
var card_medal:TextureRect
var card_name:Label
var card_kind:Label
var card_facts:Array=[]
var card_text:Label
var parent_button:Button
var strip:Panel
var strip_tiles:Control
var strip_counts:Array=[]
var system_button:Button
var tour_button:Button
var slider:Control
var zoom_label:Label
var sliding:=false

func build(view:Node3D,leave:Callable):
	space=view
	gaze_goal=Vector2(space.yaw,space.pitch)
	heading=space.rocks.navigation.heading()
	glass=Control.new()
	put(self,glass,0,0,1440,880)
	glass.draw.connect(draw_glass)
	desk=Control.new()
	put(self,desk,0,0,1440,880)
	icon_action(floater(1296,24,52),"eye",0,0,52,toggle_desk,"Masquer les instruments   ·   Espace")
	icon_action(floater(1362,24,52),"close",0,0,52,leave,"Retour à bord   ·   O")
	var left:=screen(desk,26,24,330,52,26)
	tour_button=action(left,"Visite guidée",4,4,150,44,toggle_tour,false,15)
	tour_button.tooltip_text="Le télescope passe d’un astre à l’autre   ·   V"
	system_button=action(left,"Systèmes",160,4,166,44,cycle_system,false,15)
	# Fiche de l'astre visé.
	card=screen(desk,26,640,372,214,28)
	card_medal=medallion(card,0,18,18,62)
	card_name=label(card,"",96,16,262,34,22,WHITE,true)
	card_kind=label(card,"",96,48,262,24,15,SAGE)
	for i in 2:
		var title:=label(card,"",20+i*170,92,160,18,13,MUTED)
		var value:=label(card,"",20+i*170,110,164,26,17,WHITE,true)
		card_facts.append([title,value])
	card_text=paragraph(card,"",20,142,332,62,14,MUTED)
	parent_button=action(card,"Astre parent",226,166,130,36,select_parent,false,14)
	# Familles et astre suivant.
	strip=screen(desk,430,802,894,52,26)
	icon_action(strip,"left",4,4,44,func(): cycle(-1),"Précédent   ·   Maj + Tab")
	icon_action(strip,"right",846,4,44,func(): cycle(1),"Suivant   ·   Tab",true)
	strip_tiles=Control.new()
	put(strip,strip_tiles,56,5,788,44)
	# Grossissement.
	var column:=screen(desk,1362,238,52,404,26)
	icon_action(column,"plus",4,4,44,func(): zoom_by(1.6),"S’approcher   ·   +")
	icon_action(column,"minus",4,324,44,func(): zoom_by(1./1.6),"S’éloigner   ·   −")
	zoom_label=label(column,"",0,368,52,30,13,MUTED,true,1)
	slider=Control.new()
	put(column,slider,6,54,40,264)
	slider.mouse_filter=MOUSE_FILTER_STOP
	slider.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	slider.gui_input.connect(slide)
	slider.draw.connect(draw_slider)
	whisper=label(self,"",220,812,1000,30,16,Color(WHITE,.92),false,1)
	whisper.add_theme_color_override("font_outline_color",Color(0,0,0,.55))
	whisper.add_theme_constant_override("outline_size",5)
	whisper.modulate.a=0.
	build_strip()
	set_bare(true)
	# Le ciel reste nu ; les trois premières visites, une phrase s'efface aussitôt lue.
	var visits:int=int(game.state.comfort.get("scope_visits",0)) if game!=null else 9
	if visits<3:
		game.state.comfort["scope_visits"]=visits+1
		say("Clic : s’approcher      Molette : grossir      Espace : instruments      Échap : revenir",7.)
	update()

func floater(x:float,y:float,width:float)->Panel:
	return screen(desk,x,y,width,width,int(width*.5))

func say(text:String,seconds:float):
	whisper.text=text
	whisper_time=seconds

func set_bare(next:bool):
	bare=next
	desk.visible=not bare
	pointer=MIDDLE
	if game!=null:
		game.signs.visible=not bare
		game.notice.visible=not bare
		game.gaze.adapt()
	if bare: whisper_time=0.
	glass.queue_redraw()
	update()

func toggle_desk(): set_bare(not bare)

func build_strip():
	strip_counts=game.state.bodies.duplicate() if game!=null else []
	clear(strip_tiles)
	if strip_counts.is_empty(): return
	family_grid(strip_tiles,0,0,18,43.8,48.,32.,strip_counts,family,func(kind): if kind==family: game.stop_finding() else: game.find_family(kind))

func set_family(kind:int):
	family=kind
	stop_tour()
	rebuild_catalogue(true)
	build_strip()
	if kind>=0:
		if bare: set_bare(false)
		if not catalogue.is_empty(): select(catalogue[0])
	else: overview()
	update()

# Des dizaines de milliers d'astres, triés par distance. Le travail est réparti
# sur plusieurs images : tout refaire d'un coup figeait le télescope 0,4 s.
var job:Dictionary={}
const BUDGET:=3500 # Microsecondes par image.
func rebuild_catalogue(force:=false):
	if not force:
		var now:=Time.get_ticks_msec()
		if not job.is_empty(): return
		if last_catalogue_revision==space.rocks.catalogue_revision and now-last_catalogue_time<4000: return
		if now-last_catalogue_time<1500: return
	job={"source":space.rocks.objects.duplicate(),"family":family,"revision":space.rocks.catalogue_revision,"cursor":0,"phase":0,"keys":PackedInt64Array(),"list":[],"index":{}}
	advance_catalogue(1000000000 if force else BUDGET)

func advance_catalogue(budget:int):
	if job.is_empty(): return
	var start:=Time.get_ticks_usec()
	var source:Array=job.source
	if job.phase==0:
		var keys:PackedInt64Array=job.keys
		job.keys=PackedInt64Array()
		var i:int=job.cursor
		while i<source.size():
			var entry:Dictionary=source[i]
			if entry.settled and (job.family<0 or entry.kind==job.family): keys.append((int((log(entry.distance_m)+30.)*1e10)<<20)|i)
			i+=1
			if i%256==0 and Time.get_ticks_usec()-start>budget: break
		job.cursor=i
		if i>=source.size():
			keys.sort()
			job.phase=1
			job.cursor=0
		job.keys=keys
		if Time.get_ticks_usec()-start>budget: return
	var list:Array=job.list
	var index:Dictionary=job.index
	var order:PackedInt64Array=job.keys
	var at:int=job.cursor
	while at<order.size():
		var entry:Dictionary=source[order[at]&0xFFFFF]
		list.append(entry)
		index[entry.render_id]=at
		at+=1
		if at%256==0 and Time.get_ticks_usec()-start>budget: break
	job.cursor=at
	if at<order.size(): return
	if job.family==family:
		catalogue=list
		catalogue_index=index
		last_catalogue_revision=job.revision
		last_catalogue_time=Time.get_ticks_msec()
	else: last_catalogue_time=-10000
	job={}

# ---- Regard ----

## Mouvement de souris, en degrés à l'œil nu.
func sweep(travel:Vector2):
	still=0.
	if travel.length()>.25: stop_tour()
	if is_instance_valid(stage):
		if stage.travel<.35 or stage.leaving: return
		take_over()
		turn_by(travel*1.7)
		return
	if tracking and travel.length()<.05: return
	release()
	turn_by(travel*maxf(.03,1./space.observation_zoom))

# La main reprend un regard guidé là où il en est.
func take_over():
	if tracking: gaze_goal=Vector2(space.yaw,space.pitch)
	tracking=false

func turn_by(amount:Vector2):
	gaze_goal.x=wrapf(gaze_goal.x+amount.x,-180.,180.)
	gaze_goal.y=clampf(gaze_goal.y-amount.y,-86.,86.)

## Glisser avec le curseur visible : le ciel suit la main.
func drag(relative:Vector2):
	still=0.
	stop_tour()
	if is_instance_valid(stage):
		if stage.travel<.35 or stage.leaving: return
		take_over()
		turn_by(-relative*.24)
		return
	release()
	turn_by(-relative*66./880./space.observation_zoom)

func release():
	take_over()
	if not is_instance_valid(stage):
		if not selected.is_empty() or not backdrop.is_empty():
			selected={}
			backdrop={}
			update()

func heading_to(direction:Vector3)->Vector2:
	return Vector2(rad_to_deg(atan2(direction.x,-direction.z)),rad_to_deg(asin(clampf(direction.y,-1.,1.))))

func target_direction()->Vector3:
	if not backdrop.is_empty(): return space.rocks.horizon.heading_of(backdrop)
	return selected.direction if not selected.is_empty() else -space.camera.global_basis.z

# ---- Cibles ----

## Clic : ce qui se trouve sous le curseur, ou au centre de l'image.
func aim_at(point:Vector2):
	still=0.
	stop_tour()
	if is_instance_valid(stage) and not stage.leaving:
		var companion:Dictionary=stage.body_at(point)
		if not companion.is_empty():
			if game!=null: game.play(660)
			approach(companion,{},stage.departure(companion))
		elif stage.arrived():
			var next:=neighbour()
			# Loin du cadrage d'arrivée, un clic y ramène ; sinon il passe à la suite du système.
			if next.is_empty() or absf(log(stage.share_goal/stage.share_framed))>.2: stage.share_goal=stage.share_framed
			else:
				if game!=null: game.play(660)
				approach(next,{},stage.departure(next))
		return
	# Pendant le retour, l'astre qui s'éloigne se rattrape d'un clic.
	if is_instance_valid(stage) and point.distance_to(MIDDLE)<maxf(40.,stage.share*stage.span*440.):
		resume()
		return
	var choice:Array=space.rocks.choose(point,space.camera)
	if choice[0].is_empty() and choice[1].is_empty(): return
	if game!=null: game.play(660)
	approach(choice[0],choice[1])

## Sans instruments, le curseur reste au centre, sur l'astre lui-même : chaque clic
## mène au corps suivant du système, puis revient à l'étoile.
func neighbour()->Dictionary:
	if not bare or selected.is_empty(): return {}
	if not stage.companions.is_empty(): return stage.companions[0].entry
	# Une planète, puis ses lunes, puis la planète suivante : tout le système y passe.
	var body:Dictionary=selected
	while body.get("orbit",false):
		var family:Array=space.rocks.orbit_children(body.orbit_parent,false).slice(0,stage.COMPANIONS)
		for i in family.size():
			if is_same(family[i],body) and i+1<family.size(): return family[i+1]
		body=body.orbit_parent
	return {} if is_same(body,selected) else body

func resume():
	stage.resume()
	tracking=true
	zoom_goal=BACKDROP
	update()

func approach(entry:Dictionary,spot:Dictionary={},from:Dictionary={}):
	selected=entry
	backdrop=spot
	# Un compagnon est déjà sous les yeux : le ciel ne tourne pas pour l'atteindre.
	tracking=from.is_empty()
	if not tracking: gaze_goal=Vector2(space.yaw,space.pitch)
	system_cursor=-1
	if is_instance_valid(stage):
		stage.retire()
		fading.append(stage)
		stage=null
	# Une nébuleuse ou un amas peint dans le ciel se regarde au télescope : c'est le
	# ciel lui-même qui se rapproche. Tout le reste vient jusqu'à nous.
	if not spot.is_empty() and (spot.kind!=16 or entry.is_empty()):
		zoom_goal=clampf(2.*atan(tan(deg_to_rad(33.)))/maxf(.004,spot.size)*.62,1.3,40.)
	else:
		stage=Stage.new()
		add_child(stage)
		move_child(stage,0)
		stage.build(space,entry,spot,game.graphics_level() if game!=null else 1,from)
		zoom_goal=BACKDROP
	update()

func select(entry:Dictionary):
	if entry.is_empty(): return
	if is_instance_valid(stage) and is_same(stage.entry,entry) and stage.origin_spot.is_empty():
		if stage.leaving: resume()
		return
	approach(entry)

## Un cran en arrière : de l'astre au ciel, puis du ciel à l'Arche.
func back()->bool:
	stop_tour()
	if is_instance_valid(stage):
		if stage.leaving: return false
		stage.leave()
		zoom_goal=1.
		tracking=true
		return true
	if zoom_goal>1.05 or not backdrop.is_empty() or not selected.is_empty():
		selected={}
		backdrop={}
		tracking=false
		zoom_goal=1.
		pointer=MIDDLE
		update()
		return true
	return false

func overview():
	back()
	tracking=false if not is_instance_valid(stage) else tracking
	zoom_goal=1.
	update()

func zoom_by(factor:float,at:=MIDDLE):
	still=0.
	pointer=at
	if is_instance_valid(stage):
		if stage.leaving:
			if factor>1.: resume()
			return
		if not stage.zoom(factor): back()
		update()
		return
	# Dès le deuxième cran, la molette va jusqu'à l'astre visé. Un débris ou une galaxie
	# minuscule attendent d'être assez grands : on peut grossir le ciel qui les entoure.
	if factor>1. and backdrop.is_empty() and zoom_goal*factor>CATCH:
		# Une seule fois par geste, on cherche aussi parmi les simples points.
		var choice:Array=space.rocks.choose(at,space.camera) if zoom_goal<=CATCH else space.rocks.glimpse(at,space.camera)
		if zoom_goal<=CATCH and not choice[1].is_empty(): choice[0]={} # C'est l'objet peint que l'on vise.
		var half:=tan(deg_to_rad(space.camera.fov*.5))
		if not choice[0].is_empty() and (choice[0].kind>=3 or choice[0].scale*choice[0].size_factor/maxf(.01,choice[0].render_depth)*.5/half>.05):
			approach(choice[0])
			return
		if not choice[1].is_empty() and choice[1].kind==16 and choice[1].size*.5/half>.05:
			var host:Dictionary=space.rocks.represented(choice[1])
			if not host.is_empty():
				approach(host,choice[1])
				return
	zoom_goal=clampf(zoom_goal*factor,1.,FULL)
	if zoom_goal<=1.02 and not backdrop.is_empty(): back()
	update()

func cycle(step:int):
	stop_tour()
	hop(step)

func hop(step:int):
	if catalogue.is_empty(): rebuild_catalogue(true)
	if catalogue.is_empty(): return
	var index:int=catalogue_index.get(selected.get("render_id",-1),-1)
	if index<0:
		# Premier appui : l'astre nommé ou le plus gros parmi ceux du champ.
		index=notable_index()
		if index<0: index=0 if step>0 else catalogue.size()-1
	else: index=posmod(index+step,catalogue.size())
	select(catalogue[index])

func notable_index()->int:
	var forward:Vector3=-space.camera.global_basis.z
	var best:=-1
	var score:=0.
	for entry in space.rocks.detailed_sky:
		if not catalogue_index.has(entry.render_id): continue
		var value:float=entry.scale*entry.size_factor/maxf(.01,entry.render_depth)*maxf(0.,entry.direction.dot(forward))*(3. if entry.get("landmark","")!="" else 1.)
		if value>score:
			score=value
			best=catalogue_index[entry.render_id]
	return best

func select_parent():
	if not selected.is_empty() and selected.get("orbit",false): select(selected.orbit_parent)

func cycle_system():
	stop_tour()
	var stars:Array=space.rocks.system_stars()
	if stars.is_empty(): return
	var index:=system_cursor
	for i in stars.size():
		if stars[i].render_id==selected.get("render_id",-1): index=i
	index=posmod(index+1,stars.size())
	select(stars[index])
	system_cursor=index
	if is_instance_valid(stage): stage.share_goal=.20 # Assez loin pour voir tourner ses planètes.

# ---- Visite guidée ----

func toggle_tour():
	if touring:
		stop_tour()
		return
	tour_list=[]
	var per_family:Dictionary={}
	for entry in space.rocks.objects:
		if not entry.settled or entry.get("merged",false) or not space.rocks.entry_visible(entry): continue
		var known:Array=per_family.get_or_add(entry.kind,[])
		if entry.get("landmark","")!="": known.push_front(entry)
		elif known.size()<4: known.append(entry)
	for round_of in 4:
		for kind in range(17,-1,-1):
			var known:Array=per_family.get(kind,[])
			if round_of<known.size(): tour_list.append(known[round_of])
	if tour_list.is_empty(): return
	touring=true
	tour_index=-1
	tour_wait=0.
	tour_button.text="Arrêter la visite"

func stop_tour():
	if not touring: return
	touring=false
	tour_button.text="Visite guidée"

func advance_tour(dt:float):
	tour_wait-=dt
	if tour_wait>0.: return
	tour_wait=13.
	for attempt in tour_list.size():
		tour_index=posmod(tour_index+1,tour_list.size())
		var entry:Dictionary=tour_list[tour_index]
		if entry.get("merged",false) or not space.rocks.entry_visible(entry): continue
		select(entry)
		return

# ---- Image par image ----

func _process(dt):
	if space==null: return
	clock+=dt
	still+=dt
	if not job.is_empty():
		advance_catalogue(BUDGET if not catalogue.is_empty() else BUDGET*2)
	if touring: advance_tour(dt)
	if not selected.is_empty() and backdrop.is_empty() and not space.rocks.entry_visible(selected): lose_target()
	advance_gaze(dt)
	advance_stage(dt)
	whisper_time=maxf(0.,whisper_time-dt)
	whisper.modulate.a=move_toward(whisper.modulate.a,1. if whisper_time>0. and not desk.visible else 0.,dt*1.6)
	catch_wait-=dt
	if catch_wait<=0.:
		catch_wait=.09
		watch_center()
	if bare or is_instance_valid(stage): glass.queue_redraw()

func lose_target():
	selected={}
	if is_instance_valid(stage):
		stage.retire()
		fading.append(stage)
		stage=null
	zoom_goal=1.
	tracking=false
	update()

func advance_gaze(dt:float):
	var zoom_before:float=space.observation_zoom
	# L'Arche tourne sans cesse. Dès qu'on grossit, le télescope suit le ciel : sinon,
	# tout ce qu'on vise glisserait hors du champ en quelques secondes.
	var cap:float=space.rocks.navigation.heading()
	var slip:=rad_to_deg(wrapf(cap-heading,-PI,PI))*smoothstep(1.,1.5,zoom_before)
	heading=cap
	gaze_goal.x=wrapf(gaze_goal.x+slip,-180.,180.)
	space.yaw=wrapf(space.yaw+slip,-180.,180.)
	var staged:=is_instance_valid(stage)
	var rate:=6. if not staged else 2.6
	space.observation_zoom=exp(lerpf(log(zoom_before),log(zoom_goal),1.-exp(-dt*rate)))
	if absf(space.observation_zoom-zoom_goal)<.002: space.observation_zoom=zoom_goal
	# Laissé tranquille, le regard tourne lentement autour de l'astre.
	drift=move_toward(drift,1. if staged and stage.arrived() and (touring or still>5.) else 0.,dt*(.4 if still>1. else 6.))
	gaze_goal.x=wrapf(gaze_goal.x+dt*2.4*drift,-180.,180.)
	# Vers la fin de l'approche, l'astre est au milieu : le ciel cesse de le suivre.
	if tracking and (not staged or stage.leaving or stage.travel<.6): gaze_goal=heading_to(target_direction())
	elif not tracking and pointer!=MIDDLE and not staged:
		# Le point désigné par le curseur reste sous le curseur pendant le grossissement.
		var reach:=(pointer-MIDDLE)/440.*tan(deg_to_rad(33.))
		var shift:=Vector2(atan(reach.x/zoom_before)-atan(reach.x/space.observation_zoom),atan(reach.y/zoom_before)-atan(reach.y/space.observation_zoom))
		var turn_now:=Vector2(rad_to_deg(shift.x)/maxf(.2,cos(deg_to_rad(space.pitch))),rad_to_deg(shift.y))
		turn_by(turn_now)
		space.yaw=wrapf(space.yaw+turn_now.x,-180.,180.)
		space.pitch=clampf(space.pitch-turn_now.y,-89.,89.)
	var away:=Vector2(wrapf(gaze_goal.x-space.yaw,-180.,180.),gaze_goal.y-space.pitch)
	var turned:=away*(1.-exp(-dt*22.))
	if tracking:
		# Regard guidé : il part et s'arrête en douceur.
		var step:=minf(dt,.05)
		swing+=(away*SPRING*SPRING-swing*2.*SPRING)*step
		turned=swing*step
	else: swing=Vector2.ZERO
	space.yaw=wrapf(space.yaw+turned.x,-180.,180.)
	space.pitch=clampf(space.pitch+turned.y,-89.,89.)
	space.camera.fov=rad_to_deg(2.*atan(tan(deg_to_rad(33.))/space.observation_zoom))
	space.update_camera()

func advance_stage(dt:float):
	for old in fading.duplicate():
		old.advance(dt)
		if old.gone():
			fading.erase(old)
			old.queue_free()
	if not is_instance_valid(stage): return
	stage.advance(dt)
	if stage.gone():
		stage.queue_free()
		stage=null
		selected={}
		backdrop={}
		tracking=false
		gaze_goal=Vector2(space.yaw,space.pitch)
		update()
		return
	companion_wait-=dt
	if companion_wait<=0.:
		companion_wait=.6
		if not stage.leaving and not stage.same_children(): stage.arrange()

func watch_center():
	catchable=false
	if not bare or is_instance_valid(stage) or still>1.8: return
	var choice:Array=space.rocks.glimpse(MIDDLE,space.camera)
	catchable=not choice[1].is_empty() or (not choice[0].is_empty() and choice[0].kind>=3)

func hover(point:Vector2):
	if game==null or bare: return
	var spot:Dictionary={}
	if not is_instance_valid(stage) and not over_desk(point) and space.rocks.spotlight<0: spot=space.rocks.horizon.pick(point,space.camera)
	game.signs.point_out(spot)

func over_desk(point:Vector2)->bool:
	if bare: return false
	for node in desk.get_children():
		if node is Control and node.visible and Rect2(node.position,node.size).grow(6.).has_point(point): return true
	return false

# ---- Instruments ----

func magnification()->float:
	return stage.share/maxf(.0001,stage.share_start) if is_instance_valid(stage) else space.observation_zoom

func update():
	if space==null or card==null: return
	rebuild_catalogue()
	if bare: return
	if game!=null and strip_counts!=game.state.bodies: build_strip()
	var system_count:int=space.rocks.system_stars().size()
	system_button.disabled=system_count==0
	system_button.text="Systèmes   %d" % system_count if system_count>0 else "Systèmes"
	zoom_label.text="×"+C.compact(str(roundi(magnification()))) if magnification()>=10. else "×"+("%.1f" % magnification()).trim_suffix(".0").replace(".",",")
	slider.queue_redraw()
	var known:=not selected.is_empty() or not backdrop.is_empty()
	card.visible=known or catalogue.is_empty()
	if not card.visible: return
	card_medal.visible=known
	parent_button.visible=false
	for row in card_facts:
		row[0].text=""
		row[1].text=""
	if not known:
		card_name.text=""
		card_kind.text=""
		card_text.text="Le ciel est encore vide. Tes premiers lancements apparaîtront ici." if job.is_empty() else "Mesure des distances…"
		return
	var kind:int=backdrop.kind if not backdrop.is_empty() else selected.kind
	var face:=kind
	if Stellar.is_star(kind) and int(selected.get("phase",0))==3: face=Stellar.remnant_kind(kind,selected.slot)
	card_medal.texture=portraits.image(face)
	if selected.is_empty() or (not backdrop.is_empty() and backdrop.kind!=16):
		card_name.text=C.NAMES[kind]
		card_kind.text="Dans le fond du ciel"
		card_text.text=first_sentence(Atlas.BODY_TEXT[kind])
		return
	var landmark:String=selected.get("landmark","")
	card_name.text=landmark if landmark!="" else C.NAMES[kind]
	card_name.add_theme_font_size_override("font_size",22 if card_name.text.length()<20 else 17)
	card_kind.text=Stellar.stage_name(kind,selected.phase) if Stellar.is_star(kind) else C.NAMES[kind] if landmark!="" else "Reconstruit par l’Arche"
	card_facts[0][0].text="Distance"
	card_facts[0][1].text=Astro.length_text(selected.distance_m)
	card_facts[1][0].text="Diamètre"
	card_facts[1][1].text=Astro.length_text(selected.diameter_m)
	for row in card_facts: row[1].add_theme_font_size_override("font_size",17 if row[1].text.length()<18 else 14)
	var companions:int=stage.companions.size() if is_instance_valid(stage) else 0
	card_text.text=first_sentence(Landmarks.history(landmark)) if landmark!="" else "%d corps en orbite autour de lui." % companions if companions>1 else "Un corps en orbite autour de lui." if companions==1 else first_sentence(Atlas.BODY_TEXT[kind])
	if selected.get("orbit",false):
		parent_button.visible=true
		parent_button.text="Son étoile" if Stellar.is_star(selected.orbit_parent.kind) else "Son astre"
		card_text.text="Fait le tour de %s en %s." % [title_of(selected.orbit_parent),duration(space.rocks.orbit_period(selected))]
	card_text.size.x=200. if parent_button.visible else 332.

func title_of(entry:Dictionary)->String:
	return entry.landmark if entry.get("landmark","")!="" else C.NAMES[entry.kind].to_lower()

func duration(seconds:float)->String:
	if seconds<7200.: return "%d minutes" % roundi(seconds/60.)
	if seconds<172800.: return "%d heures" % roundi(seconds/3600.)
	if seconds<63115200.: return "%s jours" % Astro.brief(roundf(seconds/86400.))
	return "%s ans" % Astro.brief(roundf(seconds/31557600.))

func first_sentence(text:String)->String:
	var stop:=text.find(". ",34)
	return text.substr(0,stop+1) if stop>0 else text

# Échelle du curseur : de la vue large au plus près.
func zoom_span()->Vector2:
	if is_instance_valid(stage): return Vector2(log(stage.widest()),log(stage.closest()))
	return Vector2(0.,log(FULL))

func slide(event:InputEvent):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT: sliding=event.pressed
	if not sliding or not (event is InputEventMouse): return
	var span:=zoom_span()
	var unit:=clampf(1.-(event.position.y-8.)/(slider.size.y-16.),0.,1.)
	pointer=MIDDLE
	still=0.
	if is_instance_valid(stage):
		if not stage.leaving: stage.share_goal=exp(lerpf(span.x,span.y,unit))
	else: zoom_goal=exp(lerpf(span.x,span.y,unit))

func draw_slider():
	var x:=slider.size.x*.5
	var top:=8.
	var bottom:=slider.size.y-8.
	slider.draw_line(Vector2(x,top),Vector2(x,bottom),Color(1,1,1,.20),4.,true)
	var span:=zoom_span()
	var now:float=log(maxf(.0001,stage.share)) if is_instance_valid(stage) else log(space.observation_zoom)
	var y:=lerpf(bottom,top,clampf((now-span.x)/(span.y-span.x),0.,1.))
	slider.draw_line(Vector2(x,y),Vector2(x,bottom),SAGE,4.,true)
	slider.draw_circle(Vector2(x,y),8.,WHITE,true,-1.,true)

func draw_glass():
	if bare:
		# Le point de visée s'efface dès qu'on ne bouge plus.
		var alpha:=0. if is_instance_valid(stage) else 1.-smoothstep(1.1,1.9,still)
		if alpha<=0.: return
		glass.draw_circle(MIDDLE,3.,Color(0,0,0,.28*alpha),true,-1.,true)
		glass.draw_circle(MIDDLE,1.9,Color(1,1,1,.9*alpha),true,-1.,true)
		if catchable: glass.draw_arc(MIDDLE,13.,0.,TAU,48,Color(SAGE_UP,.85*alpha),1.8,true)
		return
	if not is_instance_valid(stage) or stage.travel<.8: return
	var busy:Array=[]
	for mark in stage.marks():
		var name_of:String=title_of(mark[2])
		name_of=name_of.substr(0,1).to_upper()+name_of.substr(1)
		var width:=regular.get_string_size(name_of,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
		var at:=Vector2(mark[0].x-width*.5,mark[0].y+mark[1]+20.)
		var spot:=Rect2(at-Vector2(6,16),Vector2(width+12,22))
		if over_desk(at) or over_desk(at+Vector2(width,0)): continue
		var free:=true
		for other in busy: if other.intersects(spot): free=false
		if not free: continue
		busy.append(spot)
		glass.draw_string_outline(regular,at,name_of,HORIZONTAL_ALIGNMENT_LEFT,-1,14,4,Color(0,0,0,.5))
		glass.draw_string(regular,at,name_of,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color(WHITE,.86))

func _exit_tree():
	if game!=null:
		game.signs.visible=true
		game.notice.visible=true
