extends SceneTree
## Planche de contrôle de toutes les interfaces, sur une partie avancée fictive.
## godot --path game --script res://tests/interface_gallery.gd -- <dossier absolu> [écran…]
const SAVE="user://test-interface-gallery.json"
const C=preload("res://campaign.gd")
var out:=""
var only:Array=[]
var game

func _initialize(): run.call_deferred()

func shot(name:String,frames:=3):
	if not only.is_empty() and not only.has(name): return
	for i in frames: await process_frame
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	image.resize(1440,int(1440.*image.get_height()/image.get_width()),Image.INTERPOLATE_LANCZOS)
	image.save_png(out.path_join(name+".png"))

func wants(names:Array)->bool:
	if only.is_empty(): return true
	for name in names:
		if only.has(name): return true
	return false

func prepare():
	var s=game.state
	s.sound=false
	s.solved=[0,1,2,3]
	s.level=16
	s.known_collector=17
	for key in ["pole:industry","collector","foundry","archives","automates","inertia","gravity","angular","kepler","fusion","radiation"]: s.researched[key]=true
	for key in ["collector","foundry","archives","automates"]: s.built[key]=true
	s.foundry_rank=10
	s.known_foundry=10
	s.big_bang_discovered=true
	s.bangs=1
	s.points=7
	s.prestige_earned=12
	s.prestige_ranks=[1,1,0,0,0]
	for i in 10:
		var amount:=str([5200,840,310,96,41,22,15,34,12,7][i])
		s.manual_sent[i]="12"
		s.credited[i]=amount
		s.automatic_sent[i]=C.plus(amount,"12",-1) if int(amount)>12 else "0"
		s.bodies[i]=amount
		s.sent=C.plus(s.sent,amount)
		s.cycle_count=C.plus(s.cycle_count,amount)
		s.weighted_sent=C.plus(s.weighted_sent,C.launch_value(i,amount))
		s.cycle_value=C.plus(s.cycle_value,C.launch_value(i,amount))
		s.atlas.append(C.NAMES[i])
	s.factory_ranks=[4,3,3,2,2,1,1,1,0,0,0,0,0,0,0,0,0,0]
	for i in 8:
		s.factory_enabled[i]=i!=5
		s.researched["auto:%d:%d" % [i,s.factory_ranks[i]]]=true
	s.stock=3.4e16
	s.update_progress()
	for kind in 10:
		for i in [30,24,12,14,10,8,9,16,8,6][kind]: game.space.rocks.launch(kind,false)

func run():
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or not DirAccess.dir_exists_absolute(args[0]):
		print("Dossier de sortie absolu attendu")
		quit(1)
		return
	out=args[0]
	only=args.slice(1)
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	game=load("res://main.tscn").instantiate()
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	await shot("menu",20)
	game.skip_menu=true
	game.state.arrived=true
	game.start_game()
	game.state.solved=[0]
	game.close_dialog()
	prepare()
	game.refresh()
	game.clear(game.notice)
	for i in 50: await process_frame
	game.clear(game.notice)
	await shot("cabine")
	game.announce("Plan découvert","La machine Fonderie peut être construite à son emplacement.")
	await shot("annonce")
	game.clear(game.notice)
	for id in [0,1,2,3,4,5,6]:
		if not wants(["tiroir-%d" % id]): continue
		game.dock.open(id)
		await shot("tiroir-%d" % id,12)
	game.dock.close()
	if wants(["chercher","naines-rouges"]):
		game.toggle_finder()
		await shot("chercher",12)
		game.find_family(7)
		await shot("naines-rouges",50)
		game.stop_finding()
	var asked:=only.duplicate()
	if wants(["envoi"]):
		for order in [[1,3,"trois"],[4,1,"planete"],[7,10,"dix"]]:
			only=[]
			game.space.player_position=game.space.POLE_HOME
			game.state.construction=-1
			game.state.stock=1e30
			game.state.build(order[0],order[1])
			game.state.remaining=0.
			game.build_or_launch(order[0])
			var began:=Time.get_ticks_msec()
			for moment in [1.6,2.75,3.3,4.6,7.2]:
				while Time.get_ticks_msec()-began<moment*1000.: await process_frame
				await shot("envoi-%s-%.1f" % [order[2],moment],0)
			game.clear(game.notice)
			game.science_queue.clear()
			while not game.space.rocks.flights.is_empty(): await process_frame
		only=asked
	game.forge_choice=7
	game.lot=10
	if wants(["fonderie"]):
		game.forge()
		await shot("fonderie")
	if wants(["automates"]):
		game.factory_panel()
		await shot("automates")
	if wants(["laboratoire"]):
		game.laboratory()
		await shot("laboratoire")
	if wants(["microscope"]):
		game.laboratory_samples()
		await shot("microscope",20)
	if wants(["archives"]):
		game.atlas()
		await shot("archives",30)
	if wants(["bigbang"]):
		game.big_bang()
		await shot("bigbang")
	for page in ["defis","echelons","avantages"]:
		if not wants([page]): continue
		game.open_log(page)
		await shot(page)
	if wants(["lois"]):
		game.state.comfort["law_offer"]=[0,2,4]
		game.open_genesis([])
		game.genesis.show_report()
		await shot("lois",30)
		game.genesis.queue_free()
		game.state.comfort.erase("law_offer")
	if wants(["invitation"]):
		game.offer_puzzle(4)
		await shot("invitation")
	if wants(["enigme"]):
		game.open_puzzle(4)
		await shot("enigme")
	if wants(["atome"]):
		game.state.solved=[]
		game.open_puzzle(0)
		await shot("atome")
		game.state.solved=[0,1,2,3]
	if wants(["horsligne"]):
		game.state.sealed=2.5e15
		game.offline()
		await shot("horsligne")
		game.state.sealed=0.
	if wants(["reglages"]):
		game.settings()
		await shot("reglages")
	game.close_dialog()
	if wants(["registre"]):
		game.show_ledger()
		await shot("registre")
		game.close_dialog()
	if wants(["carte"]):
		game.show_universe_map()
		await shot("carte",120)
		game.close_dialog()
	if wants(["observatoire"]):
		game.toggle_observatory()
		await shot("observatoire",20)
		game.observatory.toggle_desk()
		for entry in game.space.rocks.objects:
			if entry.kind==6:
				game.observatory.select(entry)
				break
		await shot("observatoire-cible",140)
		game.close_dialog()
	if wants(["victoire"]):
		game.victory()
		await shot("victoire",70)
		game.close_dialog()
	print("Interfaces enregistrées")
	game.queue_free()
	await process_frame
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	quit()
