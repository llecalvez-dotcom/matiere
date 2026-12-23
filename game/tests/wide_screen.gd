extends SceneTree
## Écrans 16:9, 21:9 et 16:10 : la scène remplit la largeur, l'interface reste
## centrée, et un clic atteint bien ce qui est dessiné sous lui, bords compris.
## godot --headless --path game --script res://tests/wide_screen.gd
const Frame=preload("res://frame.gd")
var file_path:=OS.get_temp_dir().path_join("matiere-ecran-large-%d.json" % OS.get_process_id())
var failures:=0
var game

func check(condition:bool,text:String):
	if condition: return
	failures+=1
	print("ÉCHEC  ",text)

func _initialize(): run.call_deferred()

func resize(width:int,height:int):
	root.size=Vector2i(width,height)
	for i in 3: await process_frame

# Clic en pixels de la fenêtre, comme une vraie souris.
func click(canvas:Vector2):
	var at:Vector2=root.get_final_transform()*canvas
	for pressed in [true,false]:
		var mouse:=InputEventMouseButton.new()
		mouse.button_index=MOUSE_BUTTON_LEFT
		mouse.position=at
		mouse.global_position=at
		mouse.pressed=pressed
		root.push_input(mouse)
		await process_frame

func covered(text:String):
	var wide:=get_nodes_in_group("wide")
	check(wide.size()>0,text+" : aucun fond étendu")
	for node in wide:
		if not node.is_visible_in_tree(): continue
		var rect:Rect2=node.get_global_rect()
		check(rect.position.x<=.5 and rect.end.x>=root.get_visible_rect().size.x-.5,text+" : un fond laisse voir le bord")

func run():
	game=load("res://main.tscn").instantiate()
	game.save_path=file_path
	root.add_child(game)
	await process_frame
	await resize(1920,1080)
	check(absf(Frame.side-62.22)<.6,"16:9 : marge de %.2f" % Frame.side)
	covered("Menu")
	game.skip_menu=true
	game.state.arrived=true
	game.state.sound=false
	game.start_game()
	game.state.solved=[0]
	game.state.puzzle_wait=9e9
	if game.intro: game.enter_ship()
	game.close_dialog()
	game.science_queue.clear()
	for kind in 8: for i in 30: game.space.rocks.launch(kind,false)
	for i in 5: await process_frame
	var space=game.space
	for size in [[1920,1080],[3440,1440],[1440,900],[1152,704]]:
		await resize(size[0],size[1])
		var name:="%d × %d" % size
		var view:=root.get_visible_rect().size
		check(absf(view.y-880.)<.5 and view.x>=1439.5,name+" : hauteur logique de 880")
		check(absf(game.position.x-Frame.side)<.01 and absf(view.x-1440.-2.*Frame.side)<.5,name+" : interface centrée")
		# Un même point de l'interface donne le même rayon par les deux calculs.
		for x in [-Frame.side+4.,300.,720.,1200.,1436.+Frame.side]:
			var xy:=(Vector2(x,300.)-Vector2(720,440))*tan(deg_to_rad(space.camera.fov*.5))/440.
			var ray:Vector3=(space.camera.global_basis*Vector3(xy.x,-xy.y,-1.)).normalized()
			check(ray.angle_to(Frame.ray(space.camera,Vector2(x,300.)))<.001,name+" : rayon du point %d" % x)
		# Un clic sur la barre et sur une machine.
		game.dock.close()
		await click(game.dock.get_global_transform()*Vector2(game.dock.bar.position+game.dock.slots[0].button.position+Vector2(21,21)))
		check(game.dock.opened==0,name+" : le bouton de la barre répond")
		game.dock.close()
		space.face_station(6)
		for i in 90: await process_frame
		var spot:=Vector2(-1,-1)
		for y in range(200,640,40):
			for x in range(300,1140,40):
				if spot.x<0. and space.hit(Vector2(x,y)) in [6,60]: spot=Vector2(x,y)
		check(spot.x>=0.,name+" : le laboratoire est à l'écran")
		await click(spot+Vector2(Frame.side,0.))
		check(game.dialog in ["lab","research"],name+" : la machine s'ouvre au clic, écran « %s »" % game.dialog)
		covered(name)
		game.close_dialog()
		# Un astre visible dans la marge peut être visé.
		if Frame.side>30.:
			var entry:Dictionary=space.rocks.detailed_sky[0]
			var margin:=Vector2(1440.+Frame.side*.5,300.)
			var direction:=Frame.ray(space.camera,margin)
			space.rocks.set_process(false)
			entry.body.global_position=space.camera.global_position+direction*30.
			entry.render_depth=30.
			var found:Dictionary=space.rocks.inspect_at(margin,space.camera,-1,[entry])
			check(not found.is_empty() and found.render_id==entry.render_id,name+" : un astre de la marge se vise")
			space.rocks.set_process(true)
	for page in ["show_ledger","show_universe_map","toggle_observatory","settings"]:
		await resize(1920,1080)
		game.call(page)
		for i in 3: await process_frame
		if page!="toggle_observatory": covered(page)
		await resize(2560,1080)
		if page!="toggle_observatory": covered(page+" après agrandissement")
		game.close_dialog()
	print("Écrans larges validés" if failures==0 else "%d échecs" % failures)
	game.queue_free()
	await process_frame
	quit(1 if failures>0 else 0)
