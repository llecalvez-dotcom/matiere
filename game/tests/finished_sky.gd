extends SceneTree
## Fond du ciel : il se remplit pendant la partie, se lève en entier après le
## film, et reste le même d'une session à l'autre.
## godot --headless --path game --script res://tests/finished_sky.gd
const SAVE="user://test-ciel-acheve.json"
const C=preload("res://campaign.gd")
var failures:=0

func _initialize(): run.call_deferred()

func check(condition:bool,text:String):
	if condition: return
	failures+=1
	print("ÉCHEC  ",text)

func open_game():
	var game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	for i in 3: await process_frame
	return game

func close_game(game):
	game.queue_free()
	for i in 3: await process_frame

## Chaque lumière du ciel a sa source : on envoie une seule famille à la fois.
func physics(sky):
	for kind in 18:
		var bodies:=[]
		for i in 18: bodies.append("0")
		bodies[kind]="1000000"
		sky.grow(bodies,C.TARGETS,false)
		var lights:Dictionary=sky.goal
		check((lights.values().max()>0.)==(kind>=7 and kind!=13),"%s : lumière seulement si l'astre en produit" % C.NAMES[kind])
		check((lights.ion>0.)==(kind in [10,12,14]),"%s : gaz ionisé seulement avec des ultraviolets" % C.NAMES[kind])
		check((lights.galaxies>0.)==(kind>=16),"%s : galaxies seulement si on en envoie" % C.NAMES[kind])
	# La couleur suit la température des étoiles allumées.
	var level:Dictionary=sky.level
	sky.level=sky.nothing()
	sky.level.red=.3
	var red:Vector3=sky.starlight()
	check(red.x>red.y*2. and red.y>red.z,"Des naines rouges seules donnent une lumière rouge")
	sky.level.blue=.3
	check(sky.starlight().z>red.z*3.,"Les étoiles massives bleuissent la lumière")
	sky.level=level

func run():
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	var game=await open_game()
	var state=game.state
	state.sound=false
	state.arrived=true
	state.solved=range(82)
	if game.intro: game.enter_ship()
	game.close_dialog()
	var sky=game.space.rocks.horizon
	for i in 3: await process_frame
	check(not sky.active,"Avant le premier lancement, le ciel est vide")
	# Le ciel grandit avec ce que le joueur envoie, sans jamais reculer.
	var before:Dictionary=sky.goal.duplicate()
	for step in [[0,"5"],[4,"1000"],[9,"100000"],[14,"100"],[16,"50"]]:
		state.record_launch(step[0],step[1])
		game.update_horizon()
		for key in sky.goal: check(sky.goal[key]>=before[key]-.001 and sky.goal[key]<1.,"%s grandit sans finir : famille %d" % [key,step[0]])
		before=sky.goal.duplicate()
		if step[0]<7: check(not sky.active and sky.goal.values().max()==0.,"Débris et planètes ne donnent aucune lumière")
		if step[0]==9: check(sky.active and sky.goal.matter>.10 and sky.goal.ion==0. and sky.goal.galaxies==0.,"Une étoile solaire éclaire la poussière, sans allumer le gaz")
	check(sky.goal.galaxies>.08 and sky.goal.bloom>.1 and not sky.complete,"Nébuleuses et galaxies arrivent en dernier")
	physics(sky)
	sky.goal=before.duplicate()
	state.level=C.MODULE.size()
	for i in 17: state.record_launch(i,state.missing(i))
	state.milestone_events.clear()
	var horizon=game.space.rocks.horizon
	for i in 5: await process_frame
	check(horizon.active and not horizon.complete,"Une famille manque : le ciel n'est pas encore entier")
	state.record_launch(17,C.TARGETS[17])
	state.milestone_events.clear()
	for i in 5: await process_frame
	check(game.dialog=="win","Le film commence au dernier lancement")
	check(not horizon.active,"Le ciel entier attend la fin du film")
	var count:int=game.space.rocks.objects.size()
	var sent:String=state.sent
	game.close_dialog()
	for i in 5: await process_frame
	check(horizon.active and horizon.visible and horizon.complete,"Le ciel entier apparaît au retour dans l'Arche")
	check(horizon.rising<.5,"Il se lève doucement juste après le film")
	check(horizon.materials.size()==3 and horizon.get_child_count()==4,"Panorama, étoiles, galaxies et loupe sont en place")
	check(horizon.sparkle==0. and horizon.level.band==1. and horizon.level.bloom==1. and horizon.level.matter==0.,"Le ciel achevé garde exactement son aspect")
	check(game.space.rocks.objects.size()==count and state.sent==sent,"Le décor ne compte aucun objet")
	check(game.space.rocks.point_material.shader==horizon.glowing_points,"Les petits astres s'ajoutent à la lumière du fond")
	horizon.advance(horizon.RISE,0.,Vector3.ZERO)
	check(is_equal_approx(horizon.rising,1.),"Il finit de se lever")
	game.find_family(16)
	for i in 3: await process_frame
	check(horizon.searching,"Il s'efface pendant une recherche")
	game.stop_finding()
	var turn:float=horizon.turn
	game.save(true)
	await close_game(game)
	game=await open_game()
	for i in 5: await process_frame
	horizon=game.space.rocks.horizon
	check(horizon.active and is_equal_approx(horizon.rising,1.),"Une partie terminée retrouve son ciel tout de suite")
	check(is_equal_approx(horizon.turn,turn),"Il garde son orientation")
	check(not game.state.can_reset(),"Un univers achevé ne se relance plus")
	horizon.sleep()
	check(not horizon.visible and game.space.rocks.point_material.shader==horizon.opaque_points,"Éteint, il rend aux points leur aspect habituel")
	await close_game(game)
	DirAccess.remove_absolute(SAVE)
	print("Ciel de l'univers achevé validé" if failures==0 else "%d échecs" % failures)
	quit(1 if failures>0 else 0)
