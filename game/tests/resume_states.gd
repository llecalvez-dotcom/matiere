extends SceneTree
## Quitter à un mauvais moment : alerte, film de fin, écriture en cours, deux
## fenêtres ouvertes. Et le fil conducteur de la première partie, étape par étape.
## godot --headless --path game --script res://tests/resume_states.gd
const SAVE="user://test-reprises.json"
const C=preload("res://campaign.gd")
var failures:=0

func check(condition:bool,text:String):
	if condition: return
	failures+=1
	print("ÉCHEC  ",text)

func start(guard:=false):
	var game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	game.guard_save=guard
	root.add_child(game)
	await process_frame
	return game

func quit_game(game):
	game.save(true)
	game.queue_free()
	for i in 2: await process_frame

func _initialize(): run.call_deferred()

func run():
	clean()
	# Première partie : une seule consigne à la fois, jamais de silence sans raison.
	var game=await start()
	game.enter_ship()
	var state=game.state
	state.sound=false
	check(game.first_step().begins_with("Crée ton premier atome"),"D'abord l'atome")
	state.solved=[0]
	game.close_dialog()
	game.refresh()
	check(game.caption.text.contains("50 unités") and game.hint.visible,"On invite d'abord à collecter : "+game.caption.text)
	state.earn(49.5)
	game.harvest_click()
	state.earn(10.)
	check(game.caption.text.contains("regard"),"Puis à se retourner : "+game.caption.text)
	game.helper=3.
	game.refresh()
	check(game.caption.text.begins_with("ZQSD"),"Puis à marcher")
	game.helper=0.
	game.refresh()
	check(game.first_step().contains("laboratoire"),"Le collecteur s'étudie")
	state.known_collector=1
	state.stock=5.
	check(game.first_step().contains("%d unités" % ceili(state.collector_build_price())),"Le prix manquant est indiqué")
	state.stock=60.
	check(game.first_step().contains("à gauche") and wrapf(game.space.station_heading(1)-game.space.station_heading(0),-180.,180.)<0.,"Le collecteur est bien à gauche de Matière")
	state.level=1
	check(game.first_step().contains("pôle industriel"),"Le pôle industriel vient avant la Fonderie")
	state.researched["pole:industry"]=true
	check(game.first_step().contains("plan de la Fonderie"),"Puis le plan")
	state.researched["foundry"]=true
	check(game.first_step().begins_with("Construis la Fonderie"),"Puis la machine")
	state.built["foundry"]=true
	state.first_plan() # La Fonderie arrive avec le plan des débris.
	check(state.known_foundry==0 and state.foundry_rank==0,"Le premier plan est offert avec la machine")
	check(game.first_step().begins_with("Fabrique"),"Puis le premier débris")
	state.construction=0
	state.remaining=0.
	check(game.first_step().contains("prêt"),"Puis son lancement")
	state.construction=-1
	state.record_launch(0,"20")
	check(game.first_step()=="","Le fil s'arrête au premier astre")
	# Une alerte interrompue revient ; une alerte terminée, non.
	game.threats.begin(0)
	await quit_game(game)
	game=await start()
	check(not game.threats.busy() and float(game.state.comfort.danger_in)<=15.,"L'alerte interrompue revient")
	game.close_dialog()
	game.threats.begin(0)
	game.threats.strike(game.threats.current.bodies[0])
	game.threats.schedule()
	await quit_game(game)
	game=await start()
	check(game.threats.breaches.size()==1 and float(game.state.comfort.danger_in)>1000.,"Un choc encaissé ne se rejoue pas")
	# Une énigme commencée se retrouve telle qu'on l'a laissée.
	var open:=-1
	for i in range(1,82):
		if not game.blank_draft(i).is_empty() and typeof(game.blank_draft(i)[0])==TYPE_INT:
			open=i
			break
	var answer:Array=game.blank_draft(open)
	answer[0]=1
	game.drafts[open]=answer
	await quit_game(game)
	game=await start()
	check(game.drafts.get(open,[])==answer,"La réponse commencée est gardée")
	game.state.solved.append(open)
	game.save(true)
	check(not game.state.comfort.has("drafts"),"Une énigme résolue ne laisse pas de brouillon")
	# Quitter pendant une écriture en arrière-plan.
	game.background_save=true
	game.state.stock=777.
	game.save()
	game.state.stock=888.
	game.save(true)
	check(int(JSON.parse_string(FileAccess.get_file_as_string(SAVE)).stock)==888,"La fermeture attend l'écriture puis enregistre le dernier état")
	game.queue_free()
	await process_frame
	# Deux fenêtres : seule la dernière lancée enregistre.
	var old=await start(true)
	var young=await start(true)
	young.state.stock=2000.
	young.save()
	old.state.stock=3.
	old.save()
	check(int(JSON.parse_string(FileAccess.get_file_as_string(SAVE)).stock)==2000,"L'ancienne fenêtre n'efface rien")
	check(old.notice.get_child_count()>0,"Elle prévient")
	old.queue_free()
	# Film de fin quitté en route : il revient une fois, puis plus.
	game=young
	state=game.state
	state.sound=true
	state.comfort.erase("breaches")
	for i in 18: state.record_launch(i,state.missing(i))
	state.milestone_events.clear()
	game.close_dialog()
	for i in 12: await process_frame
	check(game.dialog=="win","Le film commence")
	await quit_game(game)
	game=await start()
	for i in 12: await process_frame
	check(game.dialog=="win","Le film interrompu reprend")
	var music:AudioStreamPlayer=game.finale.music
	game.finale.finish()
	check(not game.state.comfort.has("finale_running"),"Une fois terminé, il ne reprendra plus")
	game.finale.leave(false)
	check(is_instance_valid(music) and game.dialog=="","La musique s'éteint après le film")
	for i in 400:
		if not is_instance_valid(music): break
		OS.delay_msec(5)
		await process_frame
	check(not is_instance_valid(music),"Elle ne reste pas derrière lui")
	await quit_game(game)
	game=await start()
	for i in 12: await process_frame
	check(game.dialog=="","Le film ne revient plus")
	game.queue_free()
	await process_frame
	clean()
	print("Reprises validées" if failures==0 else "%d échecs" % failures)
	quit(1 if failures>0 else 0)

func clean():
	for suffix in ["",".session",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix): DirAccess.remove_absolute(SAVE+suffix)
