extends Control
## Regard à la souris. Le curseur disparaît et dirige la caméra ; un point au centre
## de l'image montre ce qu'on vise. Le curseur revient dès qu'un écran ou un tiroir
## s'ouvre, et tant que la touche Alt est maintenue.
const Frame=preload("frame.gd")
const CENTER:=Vector2(720,440)
const RATE:=.10            # Degrés par point d'écran.
const PACES:=[.55,1.,1.8]
const RESOLVE:=5.          # Degrés à parcourir pour reprendre la main sur un mouvement guidé.
var game
## Un essai lancé par un script ne doit jamais confisquer la souris du créateur.
var enabled:=DisplayServer.get_name()!="headless" and Engine.get_main_loop().get_script()==null
var steering:=false
var focused:=true
var nudge:=0.
var bloom:=0.
var tint:=0.
var told:=0. # Secondes restantes pour l'explication du premier essai.
var drawn:=-1.

func build(owner_game):
	game=owner_game
	mouse_filter=MOUSE_FILTER_IGNORE

func pace()->int: return clampi(int(game.state.comfort.get("gaze_pace",1)),0,2)

func wanted()->bool:
	if not enabled or not focused or game.state.comfort.has("free_mouse"): return false
	if game.intro or is_instance_valid(game.menu) or Input.is_key_pressed(KEY_ALT): return false
	if game.dialog=="observe": return is_instance_valid(game.observatory) and game.observatory.bare
	return game.dialog=="" and game.dock.opened<0

func adapt():
	var next:=wanted()
	if next==steering: return
	steering=next
	game.dragging=false
	game.clicked=-1
	game.hold=0
	if not enabled or DisplayServer.get_name()=="headless": return
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if next else Input.MOUSE_MODE_VISIBLE
	if next: get_viewport().notify_mouse_exited()

func look(event:InputEventMouseMotion):
	var travel:Vector2=event.screen_relative/maxf(1.,DisplayServer.screen_get_scale())*RATE*PACES[pace()]
	if game.dialog=="observe":
		game.observatory.sweep(travel)
		return
	var space=game.space
	travel*=tan(deg_to_rad(space.camera.fov*.5))/tan(deg_to_rad(33.))
	if travel.length()>.12: game.last_touch=Time.get_ticks_msec()
	if space.target!=null:
		# Un frôlement n'interrompt pas un trajet ni un regard guidé.
		nudge+=travel.length()
		if nudge<RESOLVE: return
	nudge=0.
	if travel.length()>.4: game.watching_salvo=false
	space.turn(travel.x,-travel.y)

func _notification(what):
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT: focused=false
		NOTIFICATION_APPLICATION_FOCUS_IN: focused=true
		NOTIFICATION_EXIT_TREE: if steering and enabled: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _process(dt):
	if game==null: return
	adapt()
	nudge=maxf(0.,nudge-dt*8.)
	visible=steering and game.dialog==""
	if not visible: return
	if not game.state.comfort.has("gaze_told"):
		game.state.comfort["gaze_told"]=true
		told=14.
	told=maxf(0.,told-dt)
	# L'anneau s'ouvre sur ce qu'un clic atteint : machine, astre de passage, roche.
	var held:bool=game.space.focus>=0 or game.passages.aimed(CENTER) or not game.threats.aimed(CENTER).is_empty()
	bloom=move_toward(bloom,1. if held else 0.,dt*7.)
	var look_of:float=bloom+game.hold*.01+(.001 if game.dragging else 0.)
	if look_of!=drawn:
		drawn=look_of
		queue_redraw()

func _draw():
	var ease_in:=smoothstep(0.,1.,bloom)
	draw_circle(CENTER,3.2,Color(0,0,0,.30),true,-1.,true)
	draw_circle(CENTER,2.1,Color(1,1,1,.92),true,-1.,true)
	if ease_in<=0.: return
	var reach:=lerpf(5.,12.5 if not game.dragging else 9.5,ease_in)
	draw_arc(CENTER,reach,0.,TAU,48,Color(0,0,0,.22*ease_in),4.,true)
	draw_arc(CENTER,reach,0.,TAU,48,Color("cbe0ce",ease_in),2.,true)
