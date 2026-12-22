extends SceneTree
## Grand final : enchaînement des tableaux, quantités du joueur, bilan et retour au jeu.
## godot --headless --path game --script res://tests/finale.gd
## godot --path game --script res://tests/finale.gd -- --photos <dossier absolu>
const SAVE="user://test-finale.json"
const C=preload("res://campaign.gd")
var game
var failures:=0
var photos:=""

func _initialize(): run.call_deferred()

func check(condition:bool,text:String):
	if condition: return
	failures+=1
	push_error(text)
	print("ÉCHEC  ",text)

func press(code:Key):
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	root.push_input(event,true)

func photo(label:String):
	if photos=="": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(photos.path_join(label+".png"))

func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()>1 and args[0]=="--photos": photos=args[1]
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	game.enter_ship()
	var state=game.state
	state.solved=range(24)
	state.sound=false
	state.bangs=3
	state.produced=7.2e33
	game.close_dialog()
	check(not state.finished(),"La partie commence inachevée")
	# Tous les objectifs sont atteints par la règle normale des envois.
	for i in 18:
		state.record_launch(i,str(C.TARGETS[i]))
	state.milestone_events.clear()
	state.update_progress()
	check(state.finished(),"Tous les objectifs sont atteints")
	for i in 4: await process_frame
	check(game.dialog=="win" and is_instance_valid(game.finale),"Le final s'ouvre de lui-même")
	var film=game.finale
	print("Préparation du film : %d ms" % film.preparation)
	for i in 8: await process_frame
	check(film.chapter==0,"Le film commence par l'atome")
	check(film.starts(6)==74.,"La musique et les tableaux ont les mêmes repères")
	if photos!="":
		film.set_process(false)
		for shot in [[0,4.],[0,8.7],[1,.7],[1,3.],[1,8.],[2,2.5],[2,6.4],[2,11.6],[3,2.2],[3,4.9],[3,6.5],[3,10.],[4,2.],[4,6.],[4,12.],[5,2.5],[5,11.],[6,4.],[6,9.],[6,15.]]:
			if film.chapter!=shot[0]: film.open(shot[0])
			film.clock=shot[1]
			film.play(shot[1])
			for i in 3: await process_frame
			await photo("%d-%04.1f" % shot)
		film.open(0)
		film.set_process(true)
	for index in film.CHAPTERS.size():
		check(film.chapter==index and film.heading.text==film.CHAPTERS[index][0],"Tableau %d" % index)
		check(film.figure.text!="" and not film.figure.text.contains("%s"),"Le tableau %d cite la partie : %s" % [index,film.figure.text])
		if index<film.CHAPTERS.size()-1:
			press(KEY_SPACE)
			await process_frame
	check(not film.finished,"Le bilan attend la fin du dernier tableau")
	film.clock=film.CHAPTERS[6][2]
	for i in 3: await process_frame
	check(film.finished and is_instance_valid(film.report),"Le bilan s'affiche")
	if photos!="":
		for i in 150: await process_frame
		await photo("7-bilan")
	film.replay()
	for i in 3: await process_frame
	check(film.chapter==0 and not film.finished,"Le film peut être revu")
	press(KEY_ESCAPE)
	await process_frame
	check(film.finished,"Échap mène au bilan")
	game.show_credits()
	await process_frame
	if photos!="":
		await photo("8-credits")
	press(KEY_ESCAPE)
	await process_frame
	film.leave(false)
	for i in 5: await process_frame
	check(game.dialog=="" and game.space.visible,"Le joueur retrouve l'Arche")
	check(not is_instance_valid(game.finale) or game.finale.is_queued_for_deletion(),"Le film est libéré")
	check(state.comfort.has("finale_seen"),"Le final n'est montré d'office qu'une fois")
	game.settings()
	if photos!="":
		for i in 5: await process_frame
		await photo("9-reglages")
	game.set_volume(1)
	check(state.sound and state.comfort.has("quiet"),"Le volume doux est retenu")
	game.set_volume(0)
	check(not state.sound,"Le son se coupe")
	game.close_dialog()
	game.toggle_observatory()
	check(game.dialog=="observe","L'univers reste observable")
	game.close_dialog()
	game.free()
	DirAccess.remove_absolute(SAVE)
	print("Grand final validé : sept tableaux, bilan, reprise et réglages" if failures==0 else "%d échecs" % failures)
	quit(1 if failures>0 else 0)
