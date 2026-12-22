extends SceneTree
## Place le joueur dans l'Arche juste après le film de fin, tout l'univers lancé.
## Part d'une copie de la sauvegarde du joueur, qui est seulement lue, puis
## termine la campagne par les fonctions du jeu. La copie est effacée à la sortie.
## godot --path game --script res://tests/end_universe.gd [-- --photos <dossier absolu>]
const SOURCE="user://arche-19.json"
const SAVE="user://test-univers-complet.json"
const C=preload("res://campaign.gd")
const ALWAYS=["pole:industry","collector","foundry","archives","automates","inertia","gravity","angular","kepler","fusion","radiation","relativity"]
## Représentants par famille : ce que laissent des lots lancés à la main.
const GROUPS=[60,40,40,40,60,40,40,60,50,50,40,40,30,24,40,40,70,24]
var game

func _initialize(): run.call_deferred()

func finished_save()->Dictionary:
	var data:Dictionary={}
	if FileAccess.file_exists(SOURCE):
		var text:=FileAccess.get_file_as_string(SOURCE)
		var parsed=JSON.parse_string(text)
		if parsed is Dictionary: data=parsed
	return data

func write(data:Dictionary):
	var file:=FileAccess.open(SAVE,FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

func run():
	clean()
	var data:=finished_save()
	if not data.is_empty():
		# Dans l'Arche, face à la baie du pôle de recherche.
		data.navigation_state.cabin_position=[-4.35,0.]
		data.sealed=0.
		data.challenge={}
		data.construction=-1
		data.remaining=0.
		write(data)
	game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	game.background_save=true # Enregistre sans à-coup, comme une vraie partie.
	root.add_child(game)
	await process_frame
	complete(game.state)
	fill_sky()
	if game.intro: game.enter_ship()
	game.close_dialog()
	game.science_queue.clear()
	game.refresh()
	var arguments:=OS.get_cmdline_user_args()
	if arguments.size()>1 and arguments[0]=="--photos": await photos(arguments[1])

func complete(state):
	state.arrived=true
	state.level=C.MODULE.size()
	state.known_collector=state.level
	state.click_rank=10
	state.known_click_rank=10
	state.foundry_rank=17
	state.known_foundry=17
	state.big_bang_discovered=true
	for key in ALWAYS: state.researched[key]=true
	for i in state.level: state.researched["collector:%d" % i]=true
	for i in 10: state.researched["click:%d" % i]=true
	for i in 18:
		state.researched["forge:%d" % i]=true
		for rank in 5: state.researched["auto:%d:%d" % [i,rank]]=true
		state.factory_ranks[i]=5
		state.factory_enabled[i]=true
	for key in ["collector","foundry","archives","automates"]: state.built[key]=true
	state.solved=range(82)
	state.offered=range(82)
	for name in C.NAMES+C.MODULE+["Particule initiale","Big Bang"]:
		if not state.atlas.has(name): state.atlas.append(name)
	state.comfort["finale_seen"]=true

func fill_sky():
	var state=game.state
	var rocks=game.space.rocks
	for kind in 18:
		var quantity:String=state.missing(kind)
		if quantity=="0": continue
		state.record_launch(kind,quantity)
		for share in rocks.named_salvo(kind,quantity,GROUPS[kind]): rocks.launch(kind,false,share)
	state.milestone_events.clear()
	state.update_progress()
	state.stock=maxf(state.stock,1e30)

func photos(folder:String):
	DirAccess.make_dir_recursive_absolute(folder)
	game.state.sound=false
	for i in 240: await process_frame
	print("terminée ",game.state.finished(),"  ",game.state.progress_text,"  astres visibles ",game.space.rocks.objects.size()," dont détaillés ",game.space.rocks.detailed_sky.size()," dialogue «",game.dialog,"»")
	for view in [["baie",0.,4.],["matiere",-45.,4.],["couloir",45.,4.],["laboratoire",180.,-8.]]:
		await look(view[1],view[2])
		await shot(folder,view[0])
	game.space.player_position=game.space.limit_position(Vector3(4.6,0.,0.))
	await look(100.,4.)
	await shot(folder,"industrie")
	game.toggle_observatory()
	await look(0.,8.)
	await shot(folder,"telescope")
	game.toggle_observatory()
	game.find_family(16)
	await look(-20.,8.)
	await shot(folder,"chercher")
	quit()

func look(yaw:float,pitch:float):
	game.space.turn(yaw-game.space.yaw,pitch-game.space.pitch)
	for k in 20: await process_frame

func shot(folder:String,name:String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(name+".png"))

func clean():
	for suffix in ["",".tmp",".secours",".abimee"]:
		if FileAccess.file_exists(SAVE+suffix): DirAccess.remove_absolute(SAVE+suffix)

func _finalize():
	if is_instance_valid(game) and game.save_thread!=null: game.save_thread.wait_to_finish()
	clean()
