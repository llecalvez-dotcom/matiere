extends SceneTree
## Les trois niveaux de graphismes, leur reprise au lancement et l'allègement
## automatique, qui s'arrête dès que le joueur a choisi lui-même.
## godot --headless --path game --script res://tests/graphics_levels.gd
var file_path:=OS.get_temp_dir().path_join("matiere-graphismes-%d.json" % OS.get_process_id())
var failures:=0

func check(condition:bool,text:String):
	if condition: return
	failures+=1
	print("ÉCHEC  ",text)

func _initialize(): run.call_deferred()

func open_game():
	var game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=file_path
	root.add_child(game)
	await process_frame
	game.state.arrived=true
	game.state.sound=false
	game.state.solved=[0]
	game.state.puzzle_wait=9e9
	if game.intro: game.enter_ship()
	game.close_dialog()
	game.science_queue.clear()
	return game

func close_game(game):
	game.queue_free()
	await process_frame
	await process_frame

func glasses(game,expected:String):
	var panes:=get_nodes_in_group("glass")
	check(panes.size()>3,"Des panneaux sont affichés")
	for pane in panes: check(pane.material.shader.resource_path.ends_with(expected),"Vitre : "+expected)

func slow(game,seconds:float,step:float):
	var spent:=0.
	while spent<seconds:
		game.watch_pace(step)
		spent+=step

func run():
	var game=await open_game()
	check(game.graphics_level()==1,"Réglage de départ : fluides")
	glasses(game,"frost.gdshader")
	# Fluide : rien ne bouge, même longtemps.
	game.get_window().grab_focus()
	var focused:bool=game.get_window().has_focus()
	slow(game,60.,1./60.)
	check(game.graphics_level()==1,"Un jeu fluide garde son réglage")
	if focused:
		slow(game,9.,1./25.)
		check(game.graphics_level()==1,"Une seule mesure lente ne suffit pas")
		slow(game,12.,1./25.)
		check(game.graphics_level()==0,"Un jeu saccadé s'allège")
		slow(game,60.,1./25.)
		check(game.graphics_level()==0,"Le niveau le plus léger est le dernier")
	else:
		slow(game,60.,1./25.)
		check(game.graphics_level()==1,"Une fenêtre cachée ne compte pas")
		game.set_graphics(0)
	await process_frame
	glasses(game,"glass_plain.gdshader")
	check(is_equal_approx(root.scaling_3d_scale,.7) and game.space.rocks.detail_limit==160,"L'image est allégée")
	game.settings()
	await process_frame
	glasses(game,"glass_plain.gdshader")
	game.save(true)
	await close_game(game)
	game=await open_game()
	check(game.graphics_level()==0,"Le réglage léger est repris au lancement")
	# Le choix du joueur l'emporte ensuite.
	game.choose_graphics(2)
	check(game.graphics_level()==2 and root.scaling_3d_scale==1. and root.msaa_3d==Viewport.MSAA_2X,"Détaillés")
	await process_frame
	glasses(game,"frost.gdshader")
	game.close_dialog()
	slow(game,60.,1./20.)
	check(game.graphics_level()==2,"Le jeu ne touche plus au choix du joueur")
	await close_game(game)
	print("Niveaux de graphismes validés"+("" if focused else " (allègement automatique non joué : fenêtre sans focus)") if failures==0 else "%d échecs" % failures)
	quit(1 if failures>0 else 0)
