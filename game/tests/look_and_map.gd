extends SceneTree
## Regard à la souris, télescope sans interface et carte en relief.
const SAVE="user://test-regard-carte.json"
var game
var failures:=0

func _initialize(): run.call_deferred()

func check(ok:bool,what:String):
	if ok: return
	failures+=1
	print("ÉCHEC : ",what)

func move(x:float,y:float):
	var event:=InputEventMouseMotion.new()
	event.position=Vector2(720,440)
	event.relative=Vector2(x,y)
	event.screen_relative=Vector2(x,y)
	root.push_input(event,true)

func press(code:int,shift:=false):
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.shift_pressed=shift
		event.pressed=down
		root.push_input(event,true)

func click(button:=MOUSE_BUTTON_LEFT,at:=Vector2(720,440)):
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=button
		event.position=at
		event.global_position=at
		event.pressed=down
		event.factor=1.
		root.push_input(event,true)

func run():
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	game.enter_ship()
	game.close_dialog()
	game.state.solved=[0,1,2]
	game.state.puzzle_wait=9e9
	game.state.sound=false
	for kind in 18:
		game.state.record_launch(kind,"3")
		for i in 3: game.space.rocks.launch(kind,false)
	game.science_queue.clear()
	game.clear(game.notice)
	game.refresh()
	cabin()
	telescope()
	approaches()
	await map()
	print("Regard, télescope et carte validés" if failures==0 else "%d échecs" % failures)
	game.queue_free()
	await process_frame
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	quit(1 if failures>0 else 0)

func cabin():
	var gaze=game.gaze
	check(not gaze.steering,"Un essai ne confisque pas la souris")
	gaze.enabled=true
	gaze.focused=true
	gaze.adapt()
	check(gaze.steering,"À bord, la souris dirige le regard")
	game.space.target=null
	var yaw:float=game.space.yaw
	var pitch:float=game.space.pitch
	move(120.,-60.)
	check(absf(wrapf(game.space.yaw-yaw,-180.,180.))>2. and game.space.pitch>pitch,"Bouger la souris tourne la tête, sans clic")
	for i in 80: move(0.,-90.)
	check(game.space.pitch<=58.01,"Le regard ne se renverse pas vers le haut")
	for i in 160: move(0.,90.)
	check(game.space.pitch>=-64.01,"Le regard ne se renverse pas vers le bas")
	game.dock.open(1)
	gaze.adapt()
	check(not gaze.steering,"Un tiroir ouvert rend le curseur")
	game.dock.close()
	gaze.adapt()
	check(gaze.steering,"Le tiroir fermé, la souris dirige de nouveau")
	click(MOUSE_BUTTON_LEFT,Vector2(1384,54))
	check(game.dialog=="","Pendant la visée, un clic n'atteint pas la roue des réglages")
	gaze.focused=false
	gaze.adapt()
	check(not gaze.steering,"Une fenêtre quittée rend le curseur")
	click(MOUSE_BUTTON_LEFT,Vector2(1384,54))
	check(game.dialog=="settings","Avec le curseur, la même roue répond")
	game.close_dialog()
	gaze.focused=true
	gaze.adapt()
	game.settings()
	gaze.adapt()
	check(not gaze.steering,"Les réglages rendent le curseur")
	game.close_dialog()
	game.state.comfort["free_mouse"]=true
	gaze.adapt()
	check(not gaze.steering,"Le réglage « Curseur » est respecté")
	game.state.comfort.erase("free_mouse")

func telescope():
	var gaze=game.gaze
	press(KEY_O)
	check(game.dialog=="observe","O ouvre le télescope")
	var scope=game.observatory
	gaze.adapt()
	check(scope.bare and not scope.desk.visible,"Le télescope s'ouvre sans aucune interface")
	check(not game.dock.visible and not game.tally.visible and not game.signs.visible and not game.notice.visible,"Rien d'autre ne reste à l'écran")
	check(gaze.steering,"La souris dirige aussi le télescope")
	var yaw:float=scope.gaze_goal.x
	move(80.,0.)
	check(absf(wrapf(scope.gaze_goal.x-yaw,-180.,180.))>1.,"La souris balaie le ciel")
	# Plus on grossit, plus le regard est fin.
	scope.zoom_goal=16.
	for i in 60: scope._process(.05)
	yaw=scope.gaze_goal.x
	move(80.,0.)
	check(absf(wrapf(scope.gaze_goal.x-yaw,-180.,180.))<1.,"À fort grossissement, le geste devient précis")
	press(KEY_SPACE)
	gaze.adapt()
	check(scope.desk.visible and not gaze.steering,"Espace montre les instruments et rend le curseur")
	press(KEY_SPACE)
	gaze.adapt()
	check(not scope.desk.visible and gaze.steering,"Espace les retire")
	press(KEY_TAB)
	check(is_instance_valid(scope.stage),"Tab mène au premier astre")
	for i in 60: scope._process(.05)
	var shown:float=scope.stage.share_goal
	click(MOUSE_BUTTON_WHEEL_UP)
	check(scope.stage.share_goal>shown,"La molette rapproche de l'astre fixé")
	click(MOUSE_BUTTON_RIGHT)
	check(scope.stage.leaving,"Le clic droit revient au ciel")
	for i in 60: scope._process(.05)
	check(not is_instance_valid(scope.stage),"Le ciel est rendu")
	press(KEY_ESCAPE)
	check(game.dialog=="","Échap ramène à bord")

## Changer d'avis en route ne fait jamais sauter l'image.
func approaches():
	var space=game.space
	space.yaw=37.
	space.pitch=12.
	press(KEY_O)
	var scope=game.observatory
	check(absf(space.yaw-37.)<.1,"Le télescope s'ouvre sur ce qu'on regardait")
	var planet:Dictionary={}
	var star:Dictionary={}
	for entry in space.rocks.detailed_sky:
		if entry.kind==6: planet=entry
		if entry.kind==10: star=entry
	scope.select(planet)
	check(smooth(scope,18),"L'approche est continue")
	scope.back()
	check(scope.stage.leaving and smooth(scope,8),"Le retour part de la taille atteinte")
	click(MOUSE_BUTTON_LEFT)
	check(not scope.stage.leaving and smooth(scope,140) and scope.stage.arrived(),"Un clic rattrape l'astre qui s'éloigne")
	scope.back()
	for i in 80: scope._process(.05)
	check(not is_instance_valid(scope.stage),"Le retour s'achève")
	# La molette va jusqu'à l'astre visé, sans qu'on ait à cliquer.
	# On vise le corps lui-même : le joueur n'est pas au centre exact de l'Arche.
	scope.gaze_goal=scope.heading_to((planet.body.global_position-space.camera.global_position).normalized())
	for i in 20: scope._process(.05)
	for i in 3: scope.zoom_by(1.22,space.camera.unproject_position(planet.body.global_position)-Vector2(load("res://frame.gd").side,0.))
	check(is_instance_valid(scope.stage) and not scope.selected.is_empty() and scope.selected.kind>=3,"La molette mène à l'astre visé")
	# Une étoile qui change d'état garde sa taille à l'écran.
	scope.select(star)
	for i in 60: scope._process(.05)
	var seen:float=scope.stage.share*scope.stage.span
	star.phase=1
	scope._process(.016)
	check(absf(scope.stage.share*scope.stage.span/seen-1.)<.1,"Changer d'état ne change pas la taille d'un coup")
	star.phase=0
	var across:Vector3=scope.stage.between(Vector3.FORWARD,Vector3.BACK,.5)
	check(absf(across.length()-1.)<.001 and absf(across.dot(Vector3.FORWARD))<.01,"Un demi-tour complet ne perd pas l'astre")
	press(KEY_O)
	check(absf(space.yaw-37.)<.1 and absf(space.pitch-12.)<.1,"À bord, on retrouve son regard")

func smooth(scope,steps:int)->bool:
	for i in steps:
		var before:float=scope.stage.share
		scope._process(.016)
		if absf(log(scope.stage.share/before))>.2: return false
	return true

## Plus on envoie, plus la carte ressemble à l'univers : poussière, système, galaxie, toile.
func shapes(map):
	var state=map.state
	var kept:Array=state.bodies.duplicate()
	var count:String=state.cycle_count
	state.cycle_count="1"
	for kind in 18: state.bodies[kind]="0"
	var seen:Array=[]
	var last:=Vector4(-1.,-1.,-1.,-1.)
	for step in [[0,"30"],[4,"40"],[9,"5000"],[9,map.C.TARGETS[9]],[16,"3"]]:
		state.bodies[step[0]]=step[1]
		var now:Vector4=map.mature()
		for i in 4: check(now[i]>=last[i],"Une région ne régresse jamais")
		last=now
		if not seen.has(map.stage_text()): seen.append(map.stage_text())
	check(seen.size()==4 and seen[0]=="Un nuage de poussière","Chaque étape porte un nom : %s" % [seen])
	for kind in 18: state.bodies[kind]=map.C.TARGETS[kind]
	check(map.mature().is_equal_approx(Vector4.ONE),"Un univers complet est mûr partout")
	for kind in 18: state.bodies[kind]=kept[kind]
	state.cycle_count=count
	# Les astres se rangent dans les bras et la toile sans changer de distance.
	var spread:=[0.,0.]
	for i in 200:
		var way:=Vector3(sin(i*2.4),.3*sin(i*.7),cos(i*2.4))
		for turn in 2:
			var set_way:Vector3=map.Cosmos.settle(way,9,.5,float(turn))
			spread[turn]+=absf(wrapf((atan2(set_way.z,set_way.x)-map.Cosmos.arm(.5))*2.,-PI,PI))/200.
	check(spread[1]<spread[0]*.4,"Une galaxie mûre a des bras")
	check(map.Cosmos.knots.size()==map.Cosmos.NODES and map.Cosmos.surface()[Mesh.ARRAY_VERTEX].size()==map.Cosmos.GALAXY+map.Cosmos.WEB,"La toile est prête")
	for entry in map.order.slice(0,200):
		var place:Vector3=map.place_of(entry)
		check(is_finite(place.length()) and place.length()<=map.radius_of(entry.distance_m)+.01,"Chaque astre garde sa distance")

func map():
	press(KEY_M)
	check(game.dialog=="map","M ouvre la carte")
	var map=game.universe_map
	game.gaze.adapt()
	check(not game.gaze.steering,"La carte garde le curseur")
	for i in 400:
		if map.job.is_empty() and map.queue.is_empty(): break
		await process_frame
	for i in 60: map._process(.05)
	check(map.order.size()==game.space.rocks.objects.size(),"Tous les astres sont sur la carte")
	# L'ordre des distances est respecté.
	var ranked:Array=map.order.duplicate()
	ranked.sort_custom(func(a,b): return a.distance_m<b.distance_m)
	var last:=0.
	for entry in ranked:
		var radius:float=map.radius_of(entry.distance_m)
		check(radius+.0001>=last,"Un astre plus lointain est plus au bord")
		last=radius
	shapes(map)
	var galaxy:Dictionary={}
	for id in map.faces: if map.faces[id].entry.kind==16: galaxy=map.faces[id].entry
	check(not galaxy.is_empty(),"Une galaxie montre son visage")
	map.pick(map.to_screen(map.faces[galaxy.render_id].place))
	check(map.selected==galaxy and map.card.visible,"Un clic choisit une galaxie")
	var before:float=map.reach_goal
	map.change_zoom(1.5)
	check(map.reach_goal<before,"La molette plonge vers l'astre")
	# Reculer rend l'univers entier, centré sur l'Arche ; la molette ne plonge pas dans le vide.
	map.release()
	for i in 20: map.change_zoom(1./1.3)
	check(map.pivot_goal.length()<.01,"En reculant, la carte se recentre sur l'Arche")
	map.home()
	for i in 80: map._process(.05)
	var place:Vector3=map.faces[galaxy.render_id].place
	check(map.pixels(map.shown_size(map.faces[galaxy.render_id]),place)>=20.,"De loin, une galaxie reste reconnaissable")
	for i in 12: map.change_zoom(1.3,map.to_screen(place)+Vector2(0.,30.))
	check(map.pivot_goal.distance_to(place)<map.EDGE*.15,"La molette va vers l'astre le plus proche du curseur")
	map.select(galaxy)
	press(KEY_SPACE)
	check(not map.desk.visible,"Espace masque aussi l'interface de la carte")
	press(KEY_SPACE)
	map.highlight(9)
	for i in 30: map._process(.05)
	for id in map.faces: check(map.faces[id].show<.01 or map.faces[id].entry.kind==9,"Une seule famille ressort")
	map.highlight(9)
	map.select(galaxy)
	press(KEY_ENTER)
	check(game.dialog=="observe" and game.observatory.selected==galaxy and is_instance_valid(game.observatory.stage),"Entrée observe l'astre choisi")
	game.close_dialog()
	check(game.dialog=="" and game.signs.visible and game.notice.visible,"De retour à bord, l'interface revient")
