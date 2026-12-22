extends SceneTree
## Vues réelles de l'Arche : pôles, machines, assemblages et tir du canon.
## godot --path game --script res://tests/ship_gallery.gd -- <dossier absolu> [poles|machines|coque|assemblage|tir]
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
	# Chaque machine de près, au début puis à un stade avancé.
	if wanted in ["","machines"]:
		for stage in ["debut","avance"]:
			if stage=="avance":
				game.state.level=29
				game.state.click_rank=4
				game.state.solved=[0,1,2,3,4,5,6,7,8,9,10]
				game.state.bangs=3
				game.state.foundry_rank=13
				for law in ["inertia","gravity","kepler"]: game.state.researched[law]=true
				for i in 14:
					game.state.credited[i]="40"
					game.state.manual_sent[i]="40"
					if i<10:
						game.state.factory_ranks[i]=1+(i*3)%5
						game.state.factory_enabled[i]=i%3!=2
						if i%3!=2: game.state.factory_orders[i]={"quantity":"1","remaining":200.+i*20.,"total":700.}
				game.state.stock=game.state.collector_build_price()*.6
				game.state.construction=4
				game.state.batch="1"
				game.state.construction_total=200.
				game.state.remaining=90.
			else: game.state.stock=game.state.collector_build_price()*.35
			game.refresh()
			game.space.advance_station_animations(4.)
			for i in 90: await process_frame
			for id in space.STATION_IDS:
				space.travel_to(id)
				for i in 200: space.advance_transit(.05)
				space.yaw=space.station_heading(id)
				space.target=null
				space.turn(0.,-9.-space.pitch)
				for i in 25: await process_frame
				await shot("%s-%d" % [stage,id])
			for pose in [[space.POLE_HOME+Vector3(.6,0,.9),-70.,"recherche"],[space.POLE_INDUSTRY+Vector3(-1.4,0,0),90.,"industrie"]]:
				space.player_position=pose[0]
				space.turn(float(pose[1])-space.yaw,-9.-space.pitch)
				for i in 25: await process_frame
				await shot("%s-%s" % [stage,pose[2]])
		game.state.construction=-1
		game.state.remaining=0.
		space.assembly.clear()
		# Plans découverts mais pas encore construits, puis chantier en cours.
		game.state.built.clear()
		game.refresh()
		space.player_position=space.POLE_INDUSTRY+Vector3(-1.4,0,0)
		space.turn(90.-space.yaw,0.)
		for i in 25: await process_frame
		await shot("plans-industrie")
		for key in ["collector","foundry","archives","automates"]: game.state.built[key]=true
		game.refresh()
		for id in [1,2,4,5]: space.animate_station(id)
		for i in 9: space.advance_station_animations(.12)
		await shot("chantier-industrie")
		for i in 12: space.advance_station_animations(.12)
		await shot("chantier-industrie-fin")
		space.player_position=space.POLE_HOME+Vector3(.6,0,.9)
		space.turn(-70.-space.yaw,0.)
		await shot("chantier-recherche")
		space.advance_station_animations(4.)
	# Jointures entre modules et baies : regards rasants, plafond, sol et vitres.
	if wanted in ["","coque"]:
		for kind in 18:
			for i in (14 if kind<13 else 5): space.rocks.launch(kind,false)
		for i in 60: await process_frame
		for pose in [[space.POLE_HOME,90.,-7.,"pole-vers-corridor"],[Vector3(-3.1,0,.5),75.,-7.,"seuil"],[Vector3(-3.0,0,0),90.,-38.,"seuil-sol"],[Vector3(-3.0,0,0),90.,32.,"seuil-plafond"],[Vector3(0,0,0),90.,-7.,"corridor-est"],[Vector3(0,0,.1),180.,-7.,"corridor-hublot"],[Vector3(-.6,0,0),-90.,-7.,"corridor-vers-recherche"],[space.POLE_HOME,-20.,0.,"baie-recherche"],[Vector3(-4.35,0,-1.5),0.,0.,"baie-de-pres"],[Vector3(-3.2,0,-1.0),-62.,2.,"baie-oblique"],[space.POLE_INDUSTRY+Vector3(-.9,0,1.0),40.,4.,"baie-industrie"],[space.POLE_INDUSTRY,-60.,-7.,"industrie-vers-corridor"]]:
			space.player_position=pose[0]
			space.target=null
			space.turn(float(pose[1])-space.yaw,float(pose[2])-space.pitch)
			await shot(pose[3])
		# Avant la recherche du pôle industriel : porte fermée.
		game.state.researched.erase("pole:industry")
		game.refresh()
		for pose in [[space.POLE_HOME,90.,-7.,"porte-fermee"],[Vector3(-.8,0,0),90.,-4.,"porte-de-pres"],[Vector3(-4.35,0,-1.3),62.,0.,"porte-dehors"]]:
			space.player_position=pose[0]
			space.turn(float(pose[1])-space.yaw,float(pose[2])-space.pitch)
			await shot(pose[3])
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
