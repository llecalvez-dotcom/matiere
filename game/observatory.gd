extends "res://interface.gd"

const Astro=preload("astronomy.gd")
const C=preload("campaign.gd")
const Stellar=preload("stellar.gd")
const EDGE=Color("4d6168")
const PALE=WHITE
const SOFT=MUTED

var space:Node3D
var selected:Dictionary={}
var backdrop:Dictionary={} # Galaxie ou nébuleuse du fond visée ; selected est l'astre qu'elle représente.
var hover_time:=0
var zoom_label:Label
var focus_name:Label
var details:Label
var range_label:Label
var ruler:Control
var previous:Button
var following:Button
var catalogue:Array=[]
var catalogue_index:Dictionary={}
var distance_bins:=PackedInt32Array()
var ruler_span:=Vector2(0.,1.)
var last_catalogue_revision:=-1
var last_catalogue_time:=-10000
var close_view:SubViewportContainer
var close_button:Button
var instructions:Label
var reticle:Control
var evolution_label:Label
var shown_phase:=-1
var system_button:Button
var parent_button:Button
var subtitle:Label
var system_cursor:=-1
var close_mode:=""
var game
var strip:Panel
var strip_tiles:Control
var strip_counts:Array=[]
var focus_medal:TextureRect
var family:=-1
const HELP:="Molette pour zoomer   ·   Glisser pour pivoter   ·   Clic sur une galaxie, une nébuleuse ou un astre"

func build_strip():
	strip_counts=game.state.bodies.duplicate() if game!=null else []
	clear(strip_tiles)
	if strip_counts.is_empty(): return
	family_grid(strip_tiles,0,0,18,47.,50.,36.,strip_counts,family,func(kind): if kind==family: game.stop_finding() else: game.find_family(kind))

func set_family(kind:int):
	family=kind
	exit_close()
	selected={}
	backdrop={}
	rebuild_catalogue(true)
	build_strip()
	if kind>=0 and not catalogue.is_empty(): select(catalogue[0])
	update()

func release():
	selected={}
	backdrop={}

## Clic dans le ciel.
func aim_at(point:Vector2):
	var choice:Array=space.rocks.choose(point,space.camera)
	if choice[1].is_empty():
		if not choice[0].is_empty(): select(choice[0])
		return
	exit_close()
	selected=choice[0]
	backdrop=choice[1]
	# Cadre l'objet : il occupe près de la moitié de la vue.
	var fitting:float=2.*atan(tan(deg_to_rad(33.)))/maxf(.004,backdrop.size)*.46
	if space.observation_zoom<fitting*.7: space.observation_zoom=clampf(fitting,1.,40.)
	update()

func hover(point:Vector2):
	var now:=Time.get_ticks_msec()
	if game==null or now-hover_time<70: return
	hover_time=now
	var spot:Dictionary={}
	if not is_instance_valid(close_view) and point.y>104. and point.y<600. and space.rocks.spotlight<0:
		spot=space.rocks.horizon.pick(point,space.camera)
	game.signs.point_out(spot)

func follow():
	if is_instance_valid(close_view): return
	if not backdrop.is_empty():
		var direction:Vector3=space.rocks.horizon.heading_of(backdrop)
		var yaw:=rad_to_deg(atan2(direction.x,-direction.z))
		var pitch:=rad_to_deg(asin(direction.y))
		# Glisse jusqu'à l'objet, puis le garde exactement au centre.
		if absf(wrapf(yaw-space.yaw,-180.,180.))<1.2/space.observation_zoom and absf(pitch-space.pitch)<1.2/space.observation_zoom: space.focus_observation(direction)
		else:
			space.target=yaw
			space.target_pitch=pitch
	elif not selected.is_empty(): space.focus_observation(selected.direction)

func build(view:Node3D,leave:Callable):
	space=view
	var top:=screen(self,26,24,1388,72,5,17)
	var disc:=panel(top,14,13,46,46,TILE_UP,CLEAR,23)
	icon(disc,"telescope",9,9,MINT,1.)
	label(top,"Observatoire",74,9,260,31,21,PALE,true)
	subtitle=label(top,"Télescope de l’Arche",74,39,260,22,14,SOFT)
	system_button=action(top,"Systèmes",352,14,150,44,cycle_system,false,15)
	close_button=action(top,"Voir de près",512,14,190,44,toggle_close,false,15)
	icon_action(top,"minus",726,14,44,func(): zoom_by(1./1.5),"Zoom arrière   ·   −")
	zoom_label=label(top,"×1",774,14,76,44,19,PALE,true,1)
	icon_action(top,"plus",854,14,44,func(): zoom_by(1.5),"Zoom avant   ·   +")
	action(top,"Vue large",914,14,130,44,overview,false,15)
	action(top,"Retour à bord",1214,14,160,44,leave,true,16)
	# Une famille choisie s'illumine et devient la seule parcourue.
	strip=screen(self,196,606,1048,50,4,15)
	label(strip,"Mettre en avant",16,0,150,50,14,SOFT)
	strip_tiles=Control.new()
	put(strip,strip_tiles,150,3,860,44)
	var bottom:=screen(self,26,678,1388,178,5,17)
	focus_medal=medallion(bottom,0,16,12,84)
	focus_name=label(bottom,"",108,12,820,36,23,PALE,true)
	details=label(bottom,"",108,49,900,24,16,SOFT)
	evolution_label=label(bottom,"",108,72,820,22,14,GOLD,true)
	parent_button=action(bottom,"Astre parent",1006,22,150,44,select_parent,false,15)
	previous=icon_action(bottom,"left",1192,18,52,func(): cycle(-1),"Précédent   ·   Maj + Tab")
	label(bottom,"Suivant",1252,18,60,52,14,SOFT,false,1)
	following=icon_action(bottom,"right",1320,18,52,func(): cycle(1),"Suivant   ·   Tab",true)
	label(bottom,"Distance depuis l’Arche, échelle logarithmique",20,104,700,22,13,SOFT)
	range_label=label(bottom,"",820,104,548,22,13,SOFT,false,2)
	ruler=Control.new()
	put(bottom,ruler,20,130,1348,42)
	ruler.mouse_filter=MOUSE_FILTER_STOP
	ruler.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	ruler.gui_input.connect(pick_distance)
	ruler.draw.connect(draw_ruler)
	reticle=Control.new()
	put(self,reticle,700,420,40,40)
	reticle.draw.connect(func():
		for axis in [Vector2.RIGHT,Vector2.DOWN]:
			reticle.draw_line(Vector2(20,20)+axis*8.,Vector2(20,20)+axis*18.,Color("bce7e5aa"),1.,true)
			reticle.draw_line(Vector2(20,20)-axis*8.,Vector2(20,20)-axis*18.,Color("bce7e5aa"),1.,true))
	reticle.queue_redraw()
	instructions=label(self,HELP,25,566,1390,28,15,PALE,false,1)
	instructions.add_theme_color_override("font_outline_color",Color("05080a"))
	instructions.add_theme_constant_override("outline_size",6)
	build_strip()
	update()

# Des dizaines de milliers d'astres, triés par distance. Le travail est réparti
# sur plusieurs images : tout refaire d'un coup figeait le télescope 0,4 s.
var job:Dictionary={}
const BUDGET:=3500 # Microsecondes par image.
func rebuild_catalogue(force:=false):
	if is_instance_valid(close_view) and not force: return
	if not force:
		var now:=Time.get_ticks_msec()
		if not job.is_empty(): return
		if last_catalogue_revision==space.rocks.catalogue_revision and now-last_catalogue_time<4000: return
		if now-last_catalogue_time<1500: return
	job={"source":space.rocks.objects.duplicate(),"family":family,"revision":space.rocks.catalogue_revision,"cursor":0,"phase":0,"keys":PackedInt64Array(),"list":[],"index":{},"bins":PackedInt32Array(),"span":Vector2(0.,1.)}
	job.bins.resize(512)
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
			if not keys.is_empty():
				var low:=floorf(log(source[keys[0]&0xFFFFF].distance_m)/log(10.))
				job.span=Vector2(low,maxf(low+1.,ceilf(log(source[keys[-1]&0xFFFFF].distance_m)/log(10.))))
		job.keys=keys
		if Time.get_ticks_usec()-start>budget: return
	var list:Array=job.list
	var index:Dictionary=job.index
	var order:PackedInt64Array=job.keys
	var bins:PackedInt32Array=job.bins
	job.bins=PackedInt32Array()
	var at:int=job.cursor
	while at<order.size():
		var entry:Dictionary=source[order[at]&0xFFFFF]
		list.append(entry)
		index[entry.render_id]=at
		bins[clampi(roundi(fraction(entry.distance_m,job.span)*511.),0,511)]+=1
		at+=1
		if at%256==0 and Time.get_ticks_usec()-start>budget: break
	job.cursor=at
	job.bins=bins
	if at<order.size(): return
	if job.family==family:
		catalogue=list
		catalogue_index=index
		distance_bins=bins
		ruler_span=job.span
		last_catalogue_revision=job.revision
		last_catalogue_time=Time.get_ticks_msec()
		if ruler: ruler.queue_redraw()
	else: last_catalogue_time=-10000
	job={}

func _process(_dt):
	if space==null: return
	if not job.is_empty():
		advance_catalogue(BUDGET if not catalogue.is_empty() else BUDGET*2)
		if job.is_empty() and focus_name: update()
	if not backdrop.is_empty(): follow()

func update():
	rebuild_catalogue()
	if not selected.is_empty() and not space.rocks.entry_visible(selected): selected={}
	follow()
	if not selected.is_empty(): ruler.queue_redraw()
	if is_instance_valid(close_view) and not selected.is_empty() and int(selected.get("phase",0))!=shown_phase:
		exit_close()
		enter_close()
		return
	var children:Array=space.rocks.orbit_children(selected,false).slice(0,12) if not selected.is_empty() else []
	if close_mode=="system" and is_instance_valid(close_view) and not close_view.same_children(children):
		exit_close()
		enter_close()
		return
	var system_count:int=space.rocks.system_stars().size()
	system_button.disabled=system_count==0
	system_button.text="Systèmes · %d" % system_count if system_count>0 else "Systèmes"
	parent_button.visible=not selected.is_empty() and selected.get("orbit",false)
	close_button.disabled=selected.is_empty()
	close_button.text=("Corps seul" if close_mode=="system" else "Revenir au ciel") if is_instance_valid(close_view) else ("Voir les orbites" if not children.is_empty() else "Voir de près")
	subtitle.text="Système reconstruit" if close_mode=="system" else "Télescope de l’Arche"
	focus_medal.visible=not selected.is_empty()
	var margin:=108. if focus_medal.visible else 22.
	for line in [focus_name,details,evolution_label]: line.position.x=margin
	if focus_medal.visible: focus_medal.texture=portraits.image(selected.kind)
	if game!=null and strip_counts!=game.state.bodies: build_strip()
	var baseline:float=close_view.INITIAL_DISTANCE if close_mode=="system" and is_instance_valid(close_view) else 1.75
	zoom_label.text="×"+("%.1f" % (baseline/close_view.distance if is_instance_valid(close_view) else space.observation_zoom)).trim_suffix(".0")
	previous.disabled=catalogue.is_empty()
	following.disabled=catalogue.is_empty()
	evolution_label.text=""
	if selected.is_empty():
		focus_name.text="%d %s" % [catalogue.size() if job.is_empty() or family>=0 else space.rocks.objects.size(),"corps à observer" if family<0 else PLURALS[family].to_lower()+" à observer"]
		details.text="Clique sur un astre, choisis une famille ou parcours la règle des distances." if not catalogue.is_empty() else "Mesure des distances en cours…" if not job.is_empty() else "Rien à voir pour l’instant : les premiers objets lancés apparaîtront ici."
	else:
		focus_name.text="%s  ·  %d / %d" % [(selected.landmark if selected.get("landmark","")!="" else C.NAMES[selected.kind]),int(catalogue_index.get(selected.render_id,0))+1,catalogue.size()]
		details.text="Ø %s   ·   à %s   ·   représente %s objet(s)" % [Astro.length_text(selected.diameter_m),Astro.length_text(selected.distance_m),C.compact(selected.quantity)]
		if Stellar.is_star(selected.kind):
			evolution_label.text=Stellar.stage_name(selected.kind,selected.phase)
			details.text="Ø initial %s · Distance %s · Phase %d / 4 · %s" % [Astro.length_text(selected.diameter_m),Astro.length_text(selected.distance_m),selected.phase+1,Stellar.ACTUAL_LIFETIME[selected.kind-7]]
	if not backdrop.is_empty() and selected.is_empty():
		focus_name.text=C.NAMES[backdrop.kind]
		details.text="Une lueur née de tes étoiles massives. Lance des nébuleuses pour en voir d’autres."
	range_label.text="" if catalogue.is_empty() else "%s  —  %s" % [Astro.length_text(catalogue[0].distance_m),Astro.length_text(catalogue[-1].distance_m)]
	if not selected.is_empty() and not children.is_empty():
		evolution_label.text="%d corps en orbite" % children.size()
	if not selected.is_empty() and selected.get("orbit",false):
		var days:float=space.rocks.orbit_period(selected)/86400.
		details.text="Ø %s   ·   Orbite %s   ·   Période physique %.2f j" % [Astro.length_text(selected.diameter_m),Astro.length_text(selected.orbit_initial.length()/(1.-selected.orbit_eccentricity)),days]
	ruler.queue_redraw()

func select_parent():
	if not selected.is_empty() and selected.get("orbit",false):
		var parent:Dictionary=selected.orbit_parent
		select(parent)
		if not is_instance_valid(close_view): enter_close()

func cycle_system():
	var stars:Array=space.rocks.system_stars()
	if stars.is_empty(): return
	var index:=-1
	for i in stars.size():
		if stars[i].render_id==selected.get("render_id",-1): index=i
	if index<0: index=system_cursor
	system_cursor=posmod(index+1,stars.size())
	exit_close()
	select(stars[system_cursor])
	enter_close()

func select(entry:Dictionary):
	if entry.is_empty(): return
	var was_close:=is_instance_valid(close_view)
	if was_close: exit_close()
	selected=entry
	backdrop={}
	space.focus_observation(entry.direction)
	if was_close: enter_close()
	update()

func cycle(step:int):
	if is_instance_valid(close_view): rebuild_catalogue(true)
	update()
	if catalogue.is_empty(): return
	var index:int=catalogue_index.get(selected.get("render_id",-1),-1)
	if index<0: index=-1 if step>0 else 0
	select(catalogue[posmod(index+step,catalogue.size())])

func zoom_by(factor:float):
	if is_instance_valid(close_view):
		close_view.zoom(factor)
		update()
		return
	var threshold:=4. if not selected.is_empty() and not space.rocks.orbit_children(selected,false).slice(0,12).is_empty() else 8.
	# Une galaxie du fond reste nette à tout grossissement : pas de vue séparée.
	if backdrop.is_empty() and not selected.is_empty() and space.observation_zoom*factor>=threshold:
		enter_close()
		return
	if not selected.is_empty() and space.rocks.entry_visible(selected): follow()
	space.zoom_observation(factor)
	update()

func toggle_close():
	if is_instance_valid(close_view):
		if close_mode=="system":
			exit_close()
			enter_close(true)
		else: exit_close()
	elif not selected.is_empty(): enter_close()
	update()

func enter_close(body_only:=false):
	if selected.is_empty() or is_instance_valid(close_view): return
	shown_phase=int(selected.get("phase",0))
	var children:Array=space.rocks.orbit_children(selected,false).slice(0,12)
	if not body_only and not children.is_empty():
		close_mode="system"
		close_view=preload("system_observation.gd").new()
		put(self,close_view,26,104,1388,456)
		close_view.build(space.rocks,selected,children)
		instructions.text="Temps ×"+C.compact(str(int(close_view.clock_scale)))+"   ·   Distances comprimées, corps agrandis   ·   Clique sur un corps pour l’explorer"
	else:
		close_mode="body"
		close_view=preload("close_observation.gd").new()
		put(self,close_view,26,104,1388,456)
		close_view.build(space.rocks,selected.kind,int(selected.get("phase",0)),int(selected.slot))
		instructions.text="Reconstruction 3D   ·   Glisser pour tourner autour du corps   ·   Molette pour zoomer"
	reticle.hide()
	space.rocks.close_preview_active=true
	space.rocks.hide()
	update()

func click_close(point:Vector2):
	if close_mode!="system" or not is_instance_valid(close_view): return
	var entry:Dictionary=close_view.body_at(point-close_view.position)
	if not entry.is_empty(): select(entry)

func exit_close():
	if not is_instance_valid(close_view): return
	remove_child(close_view)
	close_view.queue_free()
	close_view=null
	close_mode=""
	space.rocks.close_preview_active=false
	space.rocks.show()
	reticle.show()
	instructions.text=HELP

func overview():
	exit_close()
	selected={}
	backdrop={}
	space.set_observation(true)
	update()

func log_range()->Vector2:
	return ruler_span

func fraction(distance:float,span:Vector2)->float:
	return clampf((log(distance)/log(10.)-span.x)/(span.y-span.x),0.,1.)

func pick_distance(event:InputEvent):
	if not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return
	if is_instance_valid(close_view): rebuild_catalogue(true)
	if catalogue.is_empty(): return
	var target:=clampf((event.position.x-5.)/(ruler.size.x-10.),0.,1.)
	var span:=log_range()
	var best:=INF
	var closest:Dictionary={}
	for entry in catalogue:
		var separation:=absf(fraction(entry.distance_m,span)-target)
		if separation<best:
			best=separation
			closest=entry
	select(closest)

func draw_ruler():
	var width:=ruler.size.x
	ruler.draw_line(Vector2(0,12),Vector2(width,12),EDGE,2.,true)
	if catalogue.is_empty(): return
	var span:=log_range()
	var tick_count:=mini(6,int(span.y-span.x))
	for i in tick_count+1:
		var unit:=float(i)/tick_count
		var x:=lerpf(5.,width-5.,unit)
		ruler.draw_line(Vector2(x,7),Vector2(x,17),EDGE,1.,true)
		var text:=Astro.length_text(pow(10.,lerpf(span.x,span.y,unit)))
		var label_width:=regular.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
		ruler.draw_string(regular,Vector2(clampf(x-label_width*.5,0.,width-label_width),36),text,HORIZONTAL_ALIGNMENT_LEFT,-1,12,SOFT)
	for i in distance_bins.size():
		if distance_bins[i]==0: continue
		var x:=lerpf(5.,width-5.,float(i)/511.)
		ruler.draw_line(Vector2(x,7),Vector2(x,17),MINT,1.5,true)
	if not selected.is_empty():
		var x:=lerpf(5.,width-5.,fraction(selected.distance_m,span))
		ruler.draw_line(Vector2(x,2),Vector2(x,24),BRASS,3.,true)
