extends SceneTree
## Vues réelles de l'Arche : pôles, machines, assemblages et tir du canon.
## godot --path game --script res://tests/ship_gallery.gd -- <dossier absolu> [poles|assemblage|tir]
const SAVE="user://test-ship-gallery.json"
var out:=""
var game

func _initialize(): run.call_deferred()

func shot(name:String):
	await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	image.resize(960,int(960.*image.get_height()/image.get_width()))
	image.save_png(out.path_join(name+".png"))

func run():
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or not DirAccess.dir_exists_absolute(args[0]):
		print("Dossier de sortie absolu attendu")
		quit(1)
		return
	out=args[0]
	var wanted:String=args[1] if args.size()>1 else ""
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	game.enter_ship()
	game.state.solved=[0]
	game.close_dialog()
	game.state.sound=false
	game.state.level=3
	game.state.known_collector=3
	for key in ["pole:industry","collector","foundry","archives","automates"]: game.state.researched[key]=true
	for key in ["collector","foundry","archives","automates"]: game.state.built[key]=true
	game.state.big_bang_discovered=true
	game.space.advance_station_animations(4.)
	game.refresh()
	for i in 40: await process_frame
	var space=game.space
	if wanted in ["","poles"]:
		for pose in [[space.POLE_HOME,0.,"recherche-avant"],[space.POLE_HOME,90.,"recherche-corridor"],[space.POLE_HOME,180.,"recherche-labo"],[space.POLE_HOME,270.,"recherche-gauche"],[Vector3(-1.6,0,0),90.,"corridor"],[space.POLE_INDUSTRY,0.,"industrie-avant"],[space.POLE_INDUSTRY,90.,"industrie-droite"],[space.POLE_INDUSTRY,180.,"industrie-fonderie"]]:
			space.player_position=pose[0]
			space.turn(float(pose[1])-space.yaw,-7.-space.pitch)
			await shot(pose[2])
	if wanted in ["","assemblage"]:
		space.player_position=space.POLE_INDUSTRY
		space.turn(space.station_heading(5)-space.yaw,-7.-space.pitch)
		for kind in [1,4,9,13,14,15,16]:
			space.assembly.clear()
			var total:=8.
			var elapsed:=0.
			for frame in 220:
				elapsed+=.05
				game.state.construction=kind
				game.state.remaining=maxf(0.,total-elapsed)
				game.state.construction_total=total
				space.update_fabrication(kind,maxf(0.,total-elapsed),total,.05)
				if frame in [40,90,128,143,160,175,215]: await shot("assemblage-%02d-%03d" % [kind,frame])
		game.state.construction=-1
		space.assembly.clear()
	if wanted in ["","tir"]:
		space.player_position=space.POLE_INDUSTRY
		space.face_launch()
		for i in 90: await process_frame # Le demi-tour vers le canon est animé.
		space.target=null
		for kind in [1,4,9,13,16]:
			var entry:Dictionary=space.launch_body(kind,false)
			for moment in [.7,1.08,1.24,1.34,1.6,2.5,2.75]:
				entry.age=moment
				await shot("tir-%02d-%03d" % [kind,int(moment*100)])
			space.launcher.stop_fire()
			space.rocks.clear_all()
	game.save_path=SAVE
	game.queue_free()
	await process_frame
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	print("Vues de l'Arche enregistrées")
	quit()
