extends "res://interface.gd"
## Lecture de l'Atlas : le livre ancien lui-même, posé sous une lampe. Les pages sont
## imprimées par printer.gd ; tome.gd tourne les feuilles, plusieurs à la fois s'il le faut.
signal closed
const Atlas=preload("atlas_data.gd")
const Tome=preload("tome.gd")
const NEAR:=3.50
var game
var view:=SubViewport.new()
var picture:=TextureRect.new()
var camera:=Camera3D.new()
var book:Node3D
var press:Node
var tabs:=Control.new()
var count:Label
var arrows:Array=[]
var shown:=[{},{}]
var ahead:Array=[] # Doubles pages voisines, imprimées d'avance pendant la lecture.
var rested:=0.     # Temps depuis le dernier cran de molette.
var still:=0.
var distance:=4.3
var rustle:AudioStreamPlayer
static var paper_sound:AudioStreamWAV

func build(owner_game):
	game=owner_game
	mouse_filter=MOUSE_FILTER_STOP
	press=preload("printer.gd").new()
	add_child(press)
	view.own_world_3d=true
	view.msaa_3d=Viewport.MSAA_4X
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(view)
	stage()
	picture.texture=view.get_texture()
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	Frame.cover(put(self,picture,0,0,1440,880))
	fit()
	get_window().size_changed.connect(fit)
	# Chaque page est un bouton : la droite avance, la gauche recule.
	for side in 2:
		var zone:=Button.new()
		zone.focus_mode=FOCUS_NONE
		zone.flat=true
		for look in ["normal","hover","pressed","disabled","focus"]: zone.add_theme_stylebox_override(look,StyleBoxEmpty.new())
		put(self,zone,140. if side==0 else 720.,70,580,740)
		zone.mouse_filter=MOUSE_FILTER_STOP
		zone.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		zone.pressed.connect(game.flip_archive.bind(-1 if side==0 else 1))
		zone.gui_input.connect(wheel)
		arrows.append(zone)
	put(self,tabs,0,0,1440,880)
	arrows.append(icon_action(self,"left",584,826,42,game.flip_archive.bind(-1),"Page précédente"))
	arrows.append(icon_action(self,"right",814,826,42,game.flip_archive.bind(1),"Page suivante"))
	count=label(self,"",630,826,180,42,15,Color("d9c79c"),false,1)
	count.add_theme_font_override("font",preload("folio.gd").family(true))
	icon_action(self,"close",1376,18,46,game.close_dialog,"Fermer   ·   Échap")
	rustle=AudioStreamPlayer.new()
	if paper_sound==null: paper_sound=crumple()
	rustle.stream=paper_sound
	rustle.volume_db=-9.
	add_child(rustle)

func stage():
	var environment:=Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("0a0604")
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("eadccb")
	environment.ambient_light_energy=.31
	camera.environment=environment
	camera.fov=26.
	camera.near=.1
	camera.far=20.
	view.add_child(camera)
	camera.current=true
	aim()
	# La lampe du copiste, en haut à gauche ; le bord de la table reste dans l'ombre.
	var lamp:=SpotLight3D.new()
	lamp.light_color=Color("ffeeda")
	lamp.light_energy=.67
	lamp.spot_range=9.
	lamp.spot_angle=40.
	lamp.spot_angle_attenuation=.75
	lamp.spot_attenuation=.6
	view.add_child(lamp)
	lamp.position=Vector3(-1.25,3.3,-1.35)
	lamp.look_at(Vector3(.12,0,.05))
	# L'ombre vient d'une lumière dirigée : elle suit la feuille à chaque image.
	var ray:=DirectionalLight3D.new()
	ray.light_color=Color("fff0de")
	ray.light_energy=.30
	ray.shadow_enabled=true
	ray.shadow_blur=1.5
	ray.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	ray.directional_shadow_max_distance=7.
	view.add_child(ray)
	ray.position=lamp.position
	ray.look_at(Vector3(.10,0,.10))
	var desk:=MeshInstance3D.new()
	var top:=PlaneMesh.new()
	top.size=Vector2(9,7)
	desk.mesh=top
	desk.material_override=wood()
	desk.position.y=-.075
	view.add_child(desk)
	book=Tome.new()
	book.reading=true
	view.add_child(book)
	book.build(game.space.material("@laiton"))

static func wood()->ShaderMaterial:
	var skin:=ShaderMaterial.new()
	skin.shader=preload("finish.gdshader")
	for pair in [["pattern",4],["base",Color("5a3d27")],["base2",Color("382213")],["gloss",.22],["mirror",.004]]: skin.set_shader_parameter(pair[0],pair[1])
	return skin

func aim():
	var lean:=deg_to_rad(73.)
	camera.position=Vector3(0,sin(lean),cos(lean))*distance+Vector3(0,.05,.035)
	camera.look_at(Vector3(0,.05,.035))

func fit():
	var seen:=get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1440,880)
	var window:=Vector2(get_window().size) if is_inside_tree() else seen
	window=seen*minf(window.x/seen.x,window.y/seen.y)
	view.size=Vector2i((window*minf(1.,2560./maxf(1.,window.x))).max(Vector2(320,196)))

func _enter_tree(): fit.call_deferred()

## Finesse d'impression : une page occupe environ 490 × 640 points de l'écran.
func definition()->float:
	return clampf(view.size.y/880.*.78,.8,1.9)

func wheel(event:InputEvent):
	if not event is InputEventMouseButton or not event.pressed or rested<.13 or book.flights.size()>5: return
	var step:=1 if event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_RIGHT] else -1 if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_LEFT] else 0
	if step==0: return
	rested=0.
	game.flip_archive(step)

## Ouvre le livre à une double page. direction : 1 en avançant, -1 en reculant, 0 sans feuille.
## leaves : combien de feuilles tournent, quand on saute d'un chapitre à l'autre.
func open_at(specs:Array,direction:int,leaves:=1):
	var fresh:=specs.map(func(spec): return press.print_page(spec,definition()))
	if direction==0 or shown[0].is_empty(): book.show_spread(fresh)
	else:
		var between:=[]
		for k in (leaves-1)*2: between.append(press.glimpse(0 if (k%2==0)==(direction>0) else 1,k))
		book.turn(direction,fresh,between)
	shown=fresh
	still=0.
	if direction!=0 and game.state.sound:
		rustle.pitch_scale=randf_range(.9,1.12)
		rustle.play()

## Répétition au chargement : chaque sorte de page une fois, avant que le joueur ouvre le livre.
func rehearse():
	var plain:={"folio":7,"chapter":"Chronique du monde","title":"À l’œuvre","date":"Début","body":"Voici une page. "+"abcdefghijklmnopqrstuvwxyzéèêàùçœ’ :;!? ABCDEFGHIJKLMNOPQRSTUVWXYZ 0123456789, ".repeat(2),"caption":"Légende","source":"Source"}
	var looks:=[{"mode":"title","side":0,"folio":0,"source":"Répétition"},plain.merged({"side":1,"plate":"lecteur"}),plain.merged({"side":0,"picture":Atlas.PHOTOS[1][0]}),plain.merged({"side":1,"plate":"exp_0"})]
	var prints:=[]
	for i in looks.size(): prints.append(press.print_page(looks[i].merged({"key":"répétition %d" % i}),definition()))
	book.show_spread([prints[0],prints[1]])
	book.turn(1,[prints[2],prints[3]])

## Onglets de parchemin : passés à gauche, à venir à droite.
func set_tabs(chapters:Array,current:int):
	clear(tabs)
	for k in chapters.size():
		var i:int=chapters[k]
		var past:=i<=current
		var here:=i==current
		var wide:=124. if here else 112.
		var tab:=Button.new()
		tab.text=Atlas.CHAPTERS[i]
		tab.focus_mode=FOCUS_NONE
		var color:=Color("8b2a1b") if here else Color("cbb083")
		for look in ["normal","hover","pressed","disabled","focus"]:
			var skin:=StyleBoxFlat.new()
			skin.bg_color=color.lightened(.10) if look=="hover" else color
			skin.border_color=Color(.16,.09,.05,.55)
			skin.set_border_width_all(1)
			skin.corner_radius_top_left=9 if past else 2
			skin.corner_radius_bottom_left=9 if past else 2
			skin.corner_radius_top_right=2 if past else 9
			skin.corner_radius_bottom_right=2 if past else 9
			skin.shadow_color=Color(0,0,0,.38)
			skin.shadow_size=5
			skin.shadow_offset=Vector2(0,2)
			skin.anti_aliasing=true
			tab.add_theme_stylebox_override(look,skin)
		tab.add_theme_font_override("font",preload("folio.gd").family(true))
		tab.add_theme_font_size_override("font_size",17)
		for look in ["font_color","font_hover_color","font_pressed_color"]: tab.add_theme_color_override(look,Color("f3e3bd") if here else Color("2c1a0e"))
		put(tabs,tab,EDGE.x-wide if past else EDGE.y,150.+k*58.,wide,42)
		tab.mouse_filter=MOUSE_FILTER_STOP
		tab.pressed.connect(game.open_chapter.bind(i))

const EDGE:=Vector2(138,1302) # Bords des plats, à l'écran.

func _process(dt):
	if absf(distance-NEAR)>.001:
		distance=lerpf(distance,NEAR,1.-exp(-dt*5.5))
		aim()
	book.step(dt)
	rested+=dt
	still=still+dt if not book.busy() else 0.
	if still>.10 and not ahead.is_empty():
		press.print_page(ahead.pop_front(),definition())
		still=.04

# Une feuille épaisse que l'on tourne : souffle, puis quelques craquements.
static func crumple()->AudioStreamWAV:
	var wave:=AudioStreamWAV.new()
	wave.format=AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate=22050
	var length:=15400
	var bytes:=PackedByteArray()
	bytes.resize(length*2)
	var rng:=RandomNumberGenerator.new()
	rng.seed=71
	var low:=0.
	var body:=0.
	var snap:=0.
	for i in length:
		var t:=float(i)/length
		var raw:=rng.randf_range(-1.,1.)
		low=lerpf(low,raw,.34)
		body=lerpf(body,raw,.05)
		if rng.randf()<.0035*sin(PI*t): snap=rng.randf_range(.4,1.)
		snap*=.965
		var breath:=pow(sin(PI*minf(1.,t*1.15)),2.)*.50+exp(-pow((t-.80)/.05,2.))*.55
		bytes.encode_s16(i*2,int(clampf((low-body)*(breath+snap*.7),-1.,1.)*6200.))
	wave.data=bytes
	return wave
