extends SceneTree
## Sauvegarde abîmée : la copie de secours prend le relais et rien n'est effacé.
## godot --headless --path game --script res://tests/save_recovery.gd
const Economy=preload("res://economy.gd")
const SAVE="user://test-secours.json"
var failures:=0

func check(condition:bool,text:String):
	if condition: return
	failures+=1
	print("ÉCHEC  ",text)

func _initialize():
	clean()
	var first=Economy.new()
	first.solved=[0]
	first.stock=1234.
	first.level=4
	first.comfort={"supernovae":2}
	check(first.save_game(SAVE),"La partie s'enregistre")
	var second=Economy.new()
	second.keep_backup=true
	second.load_game(SAVE)
	check(second.stock==1234. and second.recovered=="","Un chargement normal ne signale rien")
	check(FileAccess.file_exists(SAVE+Economy.BACKUP),"Une copie de secours est prise au chargement")
	# Coupure pendant l'écriture : le fichier est tronqué.
	var text:=FileAccess.get_file_as_string(SAVE)
	var file:=FileAccess.open(SAVE,FileAccess.WRITE)
	file.store_string(text.left(text.length()/2))
	file.close()
	var third=Economy.new()
	third.load_game(SAVE)
	check(third.recovered=="secours" and third.stock==1234. and third.level==4,"La copie de secours est reprise")
	check(int(third.comfort.get("supernovae",0))==2,"Les réglages suivent")
	check(FileAccess.file_exists(SAVE+Economy.DAMAGED),"Le fichier abîmé est conservé")
	# Sans copie de secours, on repart de zéro mais le fichier reste.
	DirAccess.remove_absolute(SAVE+Economy.BACKUP)
	var fourth=Economy.new()
	fourth.load_game(SAVE)
	check(fourth.recovered=="perdue" and fourth.level==0,"Une perte est signalée")
	check(FileAccess.file_exists(SAVE+Economy.DAMAGED),"Le fichier abîmé reste disponible")
	reloads()
	newer()
	clean()
	print("Récupération de sauvegarde validée" if failures==0 else "%d échecs" % failures)
	quit(1 if failures>0 else 0)

func write(data:Dictionary,path:=SAVE):
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(data,"",true,true))
	file.close()

# Relancer le jeu ne donne rien et ne retire rien.
func reloads():
	clean()
	var state=Economy.new()
	state.solved=[0]
	state.level=6
	state.record_launch(0,state.C.TARGETS[0])
	state.milestone_events.clear()
	state.purge_wait=42.
	var rate:float=state.rate()
	for i in 4:
		check(state.save_game(SAVE),"La partie s'enregistre")
		state=Economy.new()
		state.load_game(SAVE)
	check(is_equal_approx(state.rate(),rate) and state.milestones==[0],"Une famille complète ne compte qu'une fois après quatre relances")
	check(state.purge_wait==42.,"L'attente du filtre est conservée")
	check(state.sealed==0.,"Relancer aussitôt n'ouvre pas de stock hors ligne")
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	data.milestones=[0,0,0,0]
	data.last_save-=3600
	write(data)
	state=Economy.new()
	state.load_game(SAVE)
	check(state.milestones==[0],"Une partie déjà gonflée est réparée")
	check(state.sealed>0.,"Une vraie absence ouvre le stock hors ligne")
	# Il ne reste que l'écriture complète, pas encore renommée.
	write(data,SAVE+".tmp")
	DirAccess.remove_absolute(SAVE)
	state=Economy.new()
	state.load_game(SAVE)
	check(state.level==6,"Une écriture complète non renommée est reprise")
	FileAccess.open(SAVE,FileAccess.WRITE).close()
	state=Economy.new()
	state.load_game(SAVE)
	check(state.recovered=="perdue","Un fichier vide est signalé")

# Une version plus récente connaît d'autres familles, paliers et expériences.
func newer():
	clean()
	var state=Economy.new()
	state.solved=[0,3]
	state.level=6
	state.record_launch(0,"12")
	state.save_game(SAVE)
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	for key in ["bodies","credited","manual_sent","automatic_sent","legacy_sent"]: data[key].append("7")
	data.factory_ranks.append(1)
	data.factory_enabled.append(true)
	data.factory_orders.append({})
	data.solved.append(900)
	data.construction=18
	data.level=60
	data.layout_format=9
	data.visual_layout=[{"inconnu":1}]
	data.erase("fast")
	write(data)
	state=Economy.new()
	state.load_game(SAVE)
	check(state.recovered=="récente" and FileAccess.file_exists(SAVE+Economy.NEWER),"L'original plus récent est mis de côté")
	check(state.bodies.size()==18 and state.bodies[0]=="12" and state.factory_ranks.size()==18,"Les familles connues sont reprises")
	check(state.solved==[0,3] and state.level==state.C.PRICE.size() and state.construction==-1 and state.visual_layout==null,"Le reste est ignoré sans erreur")
	state.advance(1.)

func clean():
	for suffix in ["",Economy.BACKUP,Economy.DAMAGED,Economy.NEWER,".tmp"]:
		if FileAccess.file_exists(SAVE+suffix): DirAccess.remove_absolute(SAVE+suffix)
