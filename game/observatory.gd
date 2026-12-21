extends "res://interface.gd"

const Astro=preload("astronomy.gd")
const C=preload("campaign.gd")
const Stellar=preload("stellar.gd")
const GLASS=Color("111c27e9")
const EDGE=Color("52747b")
const PALE=Color("e9f4f4")
const SOFT=Color("9fb6bf")

var space:Node3D
var selected:Dictionary={}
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

func build(view:Node3D,leave:Callable):
	space=view
	var top:=panel(self,25,24,1390,72,GLASS,EDGE,13)
	label(top,"OBSERVATOIRE",21,8,300,31,20,PALE,true)
	subtitle=label(top,"Arche  /  Télescope optique",21,37,290,24,15,SOFT)
	system_button=action(top,"Systèmes",323,12,135,48,cycle_system,false,16)
	close_button=action(top,"Exploration 3D",470,12,212,48,toggle_close,false,17)
	action(top,"−",700,12,55,48,func(): zoom_by(1./1.5),false,24)
	zoom_label=label(top,"×1",765,14,100,44,21,PALE,true,1)
	action(top,"+",876,12,55,48,func(): zoom_by(1.5),false,24)
	action(top,"Vue large",950,12,143,48,overview)
	action(top,"Retour   B",1174,12,194,48,leave,true)
	var bottom:=panel(self,25,643,1390,142,GLASS,EDGE,13)
	focus_name=label(bottom,"",22,7,960,34,23,PALE,true)
	details=label(bottom,"",22,43,930,28,17,SOFT)
	previous=action(bottom,"‹",1172,10,75,48,func(): cycle(-1),false,26)
	following=action(bottom,"›",1291,10,75,48,func(): cycle(1),false,26)
	parent_button=action(bottom,"Astre parent",970,45,190,32,select_parent,false,15)
	label(bottom,"DISTANCES DEPUIS ARCHE  ·  ÉCHELLE LOGARITHMIQUE",22,76,860,24,12,SOFT,true)
	evolution_label=label(bottom,"",710,8,454,34,14,Color("ffc88a"),true,2)
	range_label=label(bottom,"",820,76,545,24,13,SOFT,false,2)
	ruler=Control.new()
	put(bottom,ruler,24,101,1340,39)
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
	instructions=label(self,"Molette  ·  Zoom     Glisser  ·  Pivoter     Clic  ·  Cibler",25,598,1390,32,15,PALE,false,1)
	update()

func rebuild_catalogue(force:=false):
	# The optical catalogue can contain tens of thousands of representatives.
	# Freeze the distance ruler while inspecting a close system, and refresh
	# it immediately only when the player explicitly browses the catalogue.
	if is_instance_valid(close_view) and not force: return
	var now:=Time.get_ticks_msec()
	if not force and last_catalogue_revision==space.rocks.catalogue_revision and now-last_catalogue_time<1500: return
	if not force and now-last_catalogue_time<700: return
	last_catalogue_revision=space.rocks.catalogue_revision
	last_catalogue_time=now
	catalogue=[]
	catalogue_index.clear()
	for entry in space.rocks.objects:
		if entry.settled: catalogue.append(entry)
	catalogue.sort_custom(func(a,b): return a.distance_m<b.distance_m)
	for i in catalogue.size(): catalogue_index[catalogue[i].render_id]=i
	ruler_span=Vector2(0.,1.)
	if not catalogue.is_empty():
		var low:=floorf(log(catalogue[0].distance_m)/log(10.))
		ruler_span=Vector2(low,maxf(low+1.,ceilf(log(catalogue[-1].distance_m)/log(10.))))
	distance_bins.resize(512)
	distance_bins.fill(0)
	for entry in catalogue:
		distance_bins[clampi(roundi(fraction(entry.distance_m,ruler_span)*511.),0,511)]+=1
	ruler.queue_redraw()

func update():
	rebuild_catalogue()
	if not selected.is_empty() and not space.rocks.entry_visible(selected): selected={}
	if not selected.is_empty() and not is_instance_valid(close_view): space.focus_observation(selected.direction)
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
	close_button.text=("Corps seul" if close_mode=="system" else "Télescope") if is_instance_valid(close_view) else ("Voir les orbites" if not children.is_empty() else "Exploration 3D")
	subtitle.text="Système reconstruit" if close_mode=="system" else "Arche  /  Télescope optique"
	var baseline:float=close_view.INITIAL_DISTANCE if close_mode=="system" and is_instance_valid(close_view) else 1.75
	zoom_label.text="×"+("%.1f" % (baseline/close_view.distance if is_instance_valid(close_view) else space.observation_zoom)).trim_suffix(".0")
	previous.disabled=catalogue.is_empty()
	following.disabled=catalogue.is_empty()
	evolution_label.text=""
	if selected.is_empty():
		focus_name.text="Univers  ·  %d corps visibles" % catalogue.size()
		details.text="Sélectionne un corps dans la baie ou parcours les distances." if not catalogue.is_empty() else "Aucun corps lancé. Les premiers objets apparaîtront ici."
	else:
		focus_name.text="%s  ·  %d / %d" % [(selected.landmark if selected.get("landmark","")!="" else C.NAMES[selected.kind]),int(catalogue_index.get(selected.render_id,0))+1,catalogue.size()]
		details.text="Ø %s     •     Distance %s     •     %s objet(s) dans cette salve" % [Astro.length_text(selected.diameter_m),Astro.length_text(selected.distance_m),C.compact(selected.quantity)]
		if Stellar.is_star(selected.kind):
			evolution_label.text=Stellar.stage_name(selected.kind,selected.phase)
			details.text="Ø initial %s · Distance %s · Phase %d / 4 · %s" % [Astro.length_text(selected.diameter_m),Astro.length_text(selected.distance_m),selected.phase+1,Stellar.ACTUAL_LIFETIME[selected.kind-7]]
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
	if not selected.is_empty() and space.observation_zoom*factor>=threshold:
		enter_close()
		return
	if not selected.is_empty() and space.rocks.entry_visible(selected):
		space.focus_observation(selected.direction)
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
		put(self,close_view,25,105,1390,488)
		close_view.build(space.rocks,selected,children)
		instructions.text="Temps ×"+C.compact(str(int(close_view.clock_scale)))+"   ·   Distances comprimées, corps agrandis   ·   Clique sur un corps pour l’explorer"
	else:
		close_mode="body"
		close_view=preload("close_observation.gd").new()
		put(self,close_view,25,105,1390,488)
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
	instructions.text="Molette  ·  Zoom     Glisser  ·  Pivoter     Clic  ·  Cibler"

func overview():
	exit_close()
	selected={}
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
		ruler.draw_line(Vector2(x,7),Vector2(x,17),Color("94e6e5"),1.5,true)
	if not selected.is_empty():
		var x:=lerpf(5.,width-5.,fraction(selected.distance_m,span))
		ruler.draw_line(Vector2(x,2),Vector2(x,24),Color("ffc88a"),3.,true)
