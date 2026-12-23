extends SceneTree
## Une partie commencée sur n'importe quelle ancienne version doit reprendre
## sans rien perdre : matière, palier, objets lancés, Atlas et énigmes.
## Les parties sont fabriquées ici, au format de chaque époque, et écrites dans
## le dossier temporaire du système : rien ne touche au dossier du joueur.
## godot --headless --path game --script res://tests/old_saves.gd
## godot --headless --path game --script res://tests/old_saves.gd -- <copie.json> [copie.json…]
const C=preload("res://campaign.gd")
const Atlas=preload("res://atlas_data.gd")
var file_path:=OS.get_temp_dir().path_join("matiere-anciennes-%d.json" % OS.get_process_id())
var failures:=0

# Clés présentes à chaque époque, relevées sur de vraies parties.
const FIRST:=["arrived","atlas","bangs","batch","bodies","challenge","construction","construction_total","credited","fast","last_save","level","offered","points","produced","puzzle_wait","refining","remaining","sealed","solved","sound","stock"]
const SKY:=["visual_layout"]
const FACTORY:=["factory_enabled","factory_orders","factory_ranks","factory_share","factory_wallet"]
const NAVIGATION:=["navigation_state"]
const TWO_POLES:=["automatic_sent","big_bang_discovered","built","click_rank","foundry_rank","graphics_detail","known_click_rank","known_collector","known_foundry","layout_format","legacy_sent","manual_sent","milestone_events","milestones","prestige_earned","prestige_ranks","researched"]

func check(condition:bool,text:String):
	if condition: return
	failures+=1
	print("ÉCHEC  ",text)

func _initialize(): run.call_deferred()

func run():
	var arguments:=OS.get_cmdline_user_args()
	if arguments.size()>0:
		for path in arguments: await resume(path.get_file(),FileAccess.get_file_as_string(path))
	else:
		await resume("0.5 à 0.7",period(FIRST))
		await resume("0.8 et 0.9",period(FIRST+SKY,true))
		await resume("0.10 et 0.11",period(FIRST+SKY+FACTORY,true))
		await resume("0.12",period(FIRST+SKY+FACTORY+NAVIGATION,true))
		await resume("0.14 à 0.18",period(FIRST+SKY+FACTORY+NAVIGATION+TWO_POLES))
		await resume("nombres au lieu de textes",numbers(period(FIRST)))
	print("Anciennes parties reprises sans perte" if failures==0 else "%d échecs" % failures)
	quit(1 if failures>0 else 0)

# Une partie avancée, dont on ne garde que les clés de l'époque.
func period(keys:Array,named:=false)->String:
	var state=load("res://economy.gd").new()
	state.arrived=true
	state.stock=4.2e9
	state.produced=9.9e11
	state.level=9
	state.bangs=1
	state.points=3
	state.solved=[0,1,2,3,4,5]
	state.atlas=["Débris","Astéroïde","Comète","Collecteur initial","L’atome minimal","(1) Cérès"]
	state.bodies[0]="123456789012345678901234567890"
	state.bodies[1]="4500"
	state.bodies[2]="7"
	state.bodies[4]="1"
	state.credited=state.bodies.duplicate()
	state.credited[0]="123456789012345678901234567999"
	state.factory_ranks[0]=2
	state.factory_enabled[0]=true
	state.visual_layout=[]
	for item in [[0,"1",12.],[1,"4500",2400.],[2,"7",25000.],[4,"1",7e7]]:
		state.visual_layout.append({"kind":item[0],"quantity":item[1],"slot":0,"distance":item[2],"direction":[.6,.1,-.79]})
	if keys.has("researched"):
		for key in ["collector","foundry","archives","automates"]:
			state.researched[key]=true
			state.built[key]=true
		state.known_collector=9
		state.foundry_rank=5
		state.known_foundry=5
	var data:Dictionary=state.snapshot_save()
	# Avant la 0.14, chaque astre s'écrivait en clair.
	if not named and data.visual_layout is Array:
		data.visual_layout=state.encode_layout(data.visual_layout)
		data["layout_format"]=2
	for key in data.keys():
		if not keys.has(key): data.erase(key)
	return JSON.stringify(data,"",true,true)

func numbers(text:String)->String:
	var data:Dictionary=JSON.parse_string(text)
	data.bodies[0]="4096"
	data.erase("credited")
	data.bodies=data.bodies.map(func(value): return float(value))
	return JSON.stringify(data)

func resume(title:String,text:String):
	var before:Dictionary=JSON.parse_string(text)
	var file:=FileAccess.open(file_path,FileAccess.WRITE)
	file.store_string(text)
	file.close()
	var game=await open_game()
	compare(title,before,game)
	for i in 20: await process_frame
	# Les écrans principaux s'ouvrent sur cette partie.
	for screen in [["","laboratory"],["","settings"],["foundry","forge"],["automates","factory_panel"]]:
		if screen[0]!="" and not game.state.built.has(screen[0]): continue
		game.call(screen[1])
		await process_frame
		game.close_dialog()
	for key in before.atlas: check(str(Atlas.entry(key).body).length()>20,"%s : la page « %s » se lit" % [title,key])
	game.save(true)
	await close_game(game)
	# Une fois réécrite au format actuel, la partie reste la même.
	game=await open_game()
	compare(title+", après réécriture",before,game)
	await close_game(game)
	print("  ",title," : palier ",int(before.level),", ",C.compact(sum(before.bodies))," objets")

func compare(title:String,before:Dictionary,game):
	var state=game.state
	check(state.recovered=="",title+" : fichier lu sans réparation")
	check(state.level==int(before.level),title+" : palier")
	check(state.bangs==int(before.bangs),title+" : Big Bang")
	check(state.points==int(before.points),title+" : points")
	check(state.stock>=float(before.stock)*.999999,title+" : matière")
	var shown:Array=[]
	shown.resize(C.NAMES.size())
	shown.fill("0")
	for entry in game.space.rocks.objects: shown[entry.kind]=C.plus(shown[entry.kind],entry.quantity)
	for i in before.bodies.size():
		var count:=text_of(before.bodies[i])
		check(not C.less(state.bodies[i],count),"%s : %s" % [title,C.NAMES[i]])
		check(not C.less(shown[i],count),"%s : ciel de %s" % [title,C.NAMES[i]])
		if before.has("credited"): check(not C.less(state.credited[i],text_of(before.credited[i])),"%s : cumul de %s" % [title,C.NAMES[i]])
	for number in before.solved: check(state.solved.has(int(number)),"%s : énigme %d" % [title,int(number)])
	for key in before.atlas: check(state.atlas.has(key),"%s : page %s" % [title,key])

func text_of(value)->String:
	return value if value is String else str(int(value))

func sum(values:Array)->String:
	var total:="0"
	for value in values: total=C.plus(total,text_of(value))
	return total

func open_game():
	var game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=file_path
	root.add_child(game)
	await process_frame
	return game

func close_game(game):
	game.queue_free()
	await process_frame
	await process_frame
