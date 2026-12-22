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
	clean()
	print("Récupération de sauvegarde validée" if failures==0 else "%d échecs" % failures)
	quit(1 if failures>0 else 0)

func clean():
	for suffix in ["",Economy.BACKUP,Economy.DAMAGED,".tmp"]:
		if FileAccess.file_exists(SAVE+suffix): DirAccess.remove_absolute(SAVE+suffix)
