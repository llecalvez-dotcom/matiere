extends "res://interface.gd"
const C=preload("campaign.gd")
const Astro=preload("astronomy.gd")
const Stellar=preload("stellar.gd")
const GLASS=Color("111c27")
const PALE=Color("e9f4f4")
const SOFT=Color("9fb6bf")

var rocks:Node3D
var state
var selected:Dictionary={}
var chart:Control
var stats:Label
var focus_name:Label
var detail:Label
var observe_button:Button
var production_status:Label
var progress_status:Label
var yaw:=.35
var pitch:=.25
var zoom:=1.
var dragging:=false
var dragged:=false
var origin:=Vector2.ZERO
var projected_positions:Array=[]
var entries:Array=[]
var range_max:=1.
var last_count:=""
var last_size:=-1
var last_stellar_revision:=-1
var last_navigation_revision:=-1
var landmark_picker:OptionButton
var landmark_entries:Array=[]
var landmark_revision:=-1
var point_batch:=MultiMesh.new()
var point_texture:ImageTexture
var show_families:Array[bool]=[true,true,true,true,true]

func build(source:Node3D,economy,leave:Callable,observe:Callable):
	rocks=source
	state=economy
	panel(self,0,0,1440,880,Color("071018"),CLEAR,0)
	var top:=panel(self,25,24,1390,75,GLASS,Color("45616c"),14)
	label(top,"CARTE DE L’UNIVERS",20,5,500,40,25,PALE,true)
	stats=label(top,"",20,44,750,24,15,SOFT)
	action(top,"−",854,14,55,47,func(): change_zoom(1./1.35),false,22)
	action(top,"+",921,14,55,47,func(): change_zoom(1.35),false,22)
	action(top,"Recentrer",987,14,145,47,reset_view)
	action(top,"Retour   M",1160,14,206,47,leave,true)
	point_batch.transform_format=MultiMesh.TRANSFORM_2D
	point_batch.use_colors=true
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE*2.
	point_batch.mesh=quad
	var dot_image:=Image.create(16,16,false,Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var radius:=Vector2(x-7.5,y-7.5).length()/7.5
			dot_image.set_pixel(x,y,Color(1.,1.,1.,1.-smoothstep(.76,1.,radius)))
	point_texture=ImageTexture.create_from_image(dot_image)
	chart=Control.new()
	put(self,chart,24,110,1016,696)
	chart.mouse_filter=MOUSE_FILTER_STOP
	chart.gui_input.connect(chart_input)
	chart.draw.connect(draw_chart)
	var side:=panel(self,1055,110,360,696,GLASS,Color("45616c"),14)
	label(side,"CORPS CÉLESTES",24,15,310,35,18,PALE,true)
	var names:=["Débris et petits corps","Planètes","Étoiles","Résidus stellaires","Structures cosmiques"]
	for i in names.size():
		var marker:=panel(side,26,70+i*56,12,12,rocks.point_color([0,5,9,12,16][i]),CLEAR,6)
		var btn:=action(side,names[i],49,55+i*56,280,42,filter_family.bind(i),false,15)
		btn.toggle_mode=true
		btn.set_pressed_no_signal(true)
	panel(side,24,349,312,1,Color("45616c"),CLEAR,0)
	focus_name=label(side,"Sélectionne un corps",24,372,310,42,21,PALE,true)
	detail=paragraph(side,"Clique sur une position pour lire sa distance et ouvrir le télescope.",24,425,312,130,17,SOFT)
	observe_button=action(side,"Observer le corps",24,560,312,50,func(): observe.call(selected),true)
	observe_button.disabled=true
	landmark_picker=OptionButton.new()
	put(side,landmark_picker,24,617,312,43)
	landmark_picker.item_selected.connect(select_landmark)
	label(side,"Distances en échelle logarithmique",24,663,320,23,13,SOFT)
	label(self,"Glisser  ·  Orienter la carte      Molette  ·  Zoom      Clic  ·  Sélectionner",24,808,1378,25,14,SOFT,false,1)
	production_status=label(self,"",38,839,650,34,18,PALE,true)
	progress_status=label(self,"",707,839,694,34,18,PALE,true,2)
	update()

func update_status(matter:String,progress:String):
	production_status.text=matter
	progress_status.text=progress

func family(kind:int)->int:
	if kind<=3: return 0
	if kind<=6: return 1
	if kind<=10: return 2
	if kind<=13: return 3
	return 4

func entry_family(entry:Dictionary)->int:
	if Stellar.is_star(entry.kind) and entry.get("phase",0)==3: return 3
	return family(entry.kind)

func filter_family(index:int):
	show_families[index]=not show_families[index]
	if not selected.is_empty() and not show_families[entry_family(selected)]:
		selected={}
		focus_name.text="Sélectionne un corps"
		detail.text="Choisis un point visible sur la carte."
		observe_button.disabled=true
	chart.queue_redraw()

func update():
	if last_count==state.cycle_count and last_size==rocks.objects.size() and last_stellar_revision==rocks.stellar_revision and last_navigation_revision==rocks.navigation_revision: return
	last_count=state.cycle_count
	last_size=rocks.objects.size()
	last_stellar_revision=rocks.stellar_revision
	last_navigation_revision=rocks.navigation_revision
	entries=rocks.objects
	if landmark_revision!=rocks.catalogue_revision:
		landmark_revision=rocks.catalogue_revision
		landmark_entries.clear()
		landmark_picker.clear()
		landmark_picker.add_item("Trouver un objet historique…")
		for entry in entries:
			if entry.get("landmark","")!="":
				landmark_entries.append(entry)
				landmark_picker.add_item(entry.landmark)
	range_max=1.
	for entry in entries:
		range_max=maxf(range_max,log(1.+entry.distance_m)/log(10.))
	stats.text="%s objets  ·  %d positions  ·  Arche %.1f m/s" % [C.compact(state.cycle_count),entries.size(),rocks.navigation.velocity.length()]
	if not selected.is_empty(): refresh_selection()
	chart.queue_redraw()

func select_landmark(index:int):
	if index<=0 or index>landmark_entries.size(): return
	selected=landmark_entries[index-1]
	show_families[entry_family(selected)]=true
	refresh_selection()
	chart.queue_redraw()

func change_zoom(factor:float):
	zoom=clampf(zoom*factor,.65,12.)
	chart.queue_redraw()

func reset_view():
	yaw=.35
	pitch=.25
	zoom=1.
	chart.queue_redraw()

func draw_chart():
	var center:=chart.size*.5
	var radius:=minf(chart.size.x,chart.size.y)*.45
	chart.draw_rect(Rect2(Vector2.ZERO,chart.size),Color("0a141e"))
	for i in 5:
		var r:=radius*(i+1)/5.*zoom
		if r>chart.size.length(): continue
		chart.draw_arc(center,r,0.,TAU,128,Color("243d4a"),1.,true)
	for i in 8:
		var line:=Vector2.from_angle(i*TAU/8.)
		chart.draw_line(center,center+line*radius,Color("20333f"),1.,true)
	var rotation:=Basis(Vector3.RIGHT,pitch)*Basis(Vector3.UP,yaw)
	projected_positions.clear()
	var transforms:=PackedFloat32Array()
	transforms.resize(entries.size()*12)
	var selected_point:=Vector2.INF
	for entry in entries:
		if not show_families[entry_family(entry)]: continue
		var distance:=log(1.+entry.distance_m)/log(10.)/range_max
		var direction:Vector3=rotation*entry.direction
		var p:=center+Vector2(direction.x,-direction.y)*radius*distance*zoom
		if not Rect2(Vector2.ZERO,chart.size).has_point(p): continue
		var color:Color=Stellar.phase_color(entry.kind,entry.phase) if Stellar.is_star(entry.kind) else rocks.point_color(entry.kind)
		color.a=.48 if direction.z>0 else .9
		var size:=clampf((.7 if entries.size()>3000 else 1.2)+log(1.+float(entry.quantity))*.12,.85,4.)
		# MultiMesh 2D transform (two padded rows) + RGBA per instance.
		var offset:=projected_positions.size()*12
		transforms[offset]=size
		transforms[offset+3]=p.x
		transforms[offset+5]=size
		transforms[offset+7]=p.y
		transforms[offset+8]=color.r
		transforms[offset+9]=color.g
		transforms[offset+10]=color.b
		transforms[offset+11]=color.a
		if entry==selected: selected_point=p
		projected_positions.append([p,entry])
	point_batch.instance_count=projected_positions.size()
	if point_batch.instance_count>0:
		transforms.resize(point_batch.instance_count*12)
		point_batch.buffer=transforms
		chart.draw_multimesh(point_batch,point_texture)
	if selected_point!=Vector2.INF: chart.draw_arc(selected_point,9.,0.,TAU,32,Color("ffc88a"),2.,true)
	for i in 5:
		var r:=radius*(i+1)/5.*zoom
		if r>chart.size.y*.5: continue
		var value:=Astro.length_text(pow(10.,range_max*(i+1)/5.)-1.)
		var width:=regular.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
		var position:=center+Vector2(9,-r+15)
		chart.draw_rect(Rect2(position-Vector2(4,13),Vector2(width+8,17)),Color("0a141edc"))
		chart.draw_string(regular,position,value,HORIZONTAL_ALIGNMENT_LEFT,-1,12,SOFT)
	chart.draw_circle(center,7.,Color("8ad7d8"),true,-1,true)
	chart.draw_arc(center,13.,0.,TAU,32,Color("8ad7d8"),1.,true)
	chart.draw_string(heavy,center+Vector2(18,6),"ARCHE",HORIZONTAL_ALIGNMENT_LEFT,-1,14,PALE)

func chart_input(event:InputEvent):
	if event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			change_zoom(1.2 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.2)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				dragging=true
				dragged=false
				origin=event.position
			elif dragging:
				dragging=false
				if not dragged: pick(event.position)
	elif event is InputEventMouseMotion and dragging:
		if dragged or origin.distance_to(event.position)>4.:
			dragged=true
			yaw-=event.relative.x*.006
			pitch=clampf(pitch+event.relative.y*.006,-1.55,1.55)
			chart.queue_redraw()
	elif event is InputEventMagnifyGesture:
		change_zoom(event.factor)

func pick(point:Vector2):
	var closest:=18.
	for item in projected_positions:
		var distance:float=point.distance_to(item[0])
		if distance<closest:
			selected=item[1]
			closest=distance
	if closest==18.: return
	refresh_selection()
	chart.queue_redraw()

func refresh_selection():
	focus_name.text=(selected.landmark if selected.get("landmark","")!="" else C.NAMES[selected.kind])
	detail.text="Distance   %s\nDiamètre   %s\nPopulation représentée   %s" % [Astro.length_text(selected.distance_m), Astro.length_text(selected.diameter_m), C.compact(selected.quantity)]
	if selected.get("orbit",false):
		var parent:Dictionary=selected.orbit_parent
		var parent_name:String=parent.landmark if parent.landmark!="" else C.NAMES[parent.kind]
		detail.text+="\nOrbite autour de "+parent_name
	if selected.get("gravity_tracked",false): detail.text+="\nPerturbations gravitationnelles actives"
	var children:Array=rocks.orbit_children(selected,true)
	if not children.is_empty(): detail.text+="\nSystème : %d corps en orbite" % children.size()
	observe_button.disabled=false
