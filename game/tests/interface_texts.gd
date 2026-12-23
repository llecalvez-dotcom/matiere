extends SceneTree
## Textes justes et entiers, écrans utilisables au clavier, plan de Fonderie sans impasse.
const SAVE="user://test-textes.json"
const C=preload("res://campaign.gd")
var game
var s
var failures:=0

func _initialize(): run.call_deferred()

func check(ok:bool,what:String):
	if ok: return
	failures+=1
	print("ÉCHEC : ",what)

func press(code:int):
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=code
		event.pressed=down
		root.push_input(event,true)

func button(from:Node,text:String)->Button:
	for btn in from.find_children("*","Button",true,false): if btn.text==text and btn.is_visible_in_tree(): return btn
	return null

# Aucune ligne ne doit dépasser la plaque qui la porte.
func whole(where:String,from:Node):
	for item in from.find_children("*","Label",true,false):
		var holder=item.get_parent()
		if not item.is_visible_in_tree() or not holder is Control or item.text=="" or item.autowrap_mode!=TextServer.AUTOWRAP_OFF: continue
		if not (holder is Panel or holder is Button): continue
		var wide:float=item.get_theme_font("font").get_string_size(item.text,HORIZONTAL_ALIGNMENT_LEFT,-1,item.get_theme_font_size("font_size")).x
		if item.text_overrun_behavior!=TextServer.OVERRUN_NO_TRIMMING: wide=minf(wide,item.size.x)
		var left:float=item.position.x+[0.,.5,1.][item.horizontal_alignment]*(item.size.x-wide)
		check(left>=-1. and left+wide<=holder.size.x+1.,"%s : « %s » dépasse (%d → %d sur %d)" % [where,item.text,left,left+wide,holder.size.x])

func run():
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	game.enter_ship()
	game.close_dialog()
	s=game.state
	s.solved=[0]
	s.puzzle_wait=9e9
	s.sound=false
	numbers()
	beginning()
	plan()
	await screens()
	print("Textes et clavier validés" if failures==0 else "%d échecs" % failures)
	game.queue_free()
	await process_frame
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	quit(failures)

func numbers():
	for value in [1e9,1e12,1e15,1e18,1e33,999999999.,9.999e20]: check(game.number(value).begins_with("1,00 × 10"),"Écriture de %s : %s" % [value,game.number(value)])
	check(game.number(9.99e8)=="999,00 M" and game.number(12345.)=="12\u202f345","Nombres courants")
	check(game.counted("3",1)=="3 astéroïdes" and game.counted("1",1)=="1 astéroïde","Familles en minuscules après un nombre")
	check(game.dock.points(1)=="+1 point" and game.dock.points(0)=="+0 point" and game.dock.points(5)=="+5 points","Accord de « point »")

func beginning():
	check(game.dock.eta(50.)=="","Sans production, aucune attente n'est annoncée")
	s.stock=60.
	s.produced=60. # Il a déjà cliqué : l'aide au déplacement laisse place à l'étape.
	s.known_collector=1
	game.refresh()
	check(game.caption.text.contains("à gauche") and wrapf(game.space.station_heading(1)-game.space.station_heading(0),-180.,180.)<0.,"Le Collecteur est à gauche de Matière")
	# Tourner la tête ne fait pas oublier comment marcher.
	game.looking=true
	var event:=InputEventMouseMotion.new()
	event.screen_relative=Vector2(80,0)
	game.gaze.look(event)
	check(game.looking,"L'aide de marche survit au regard")
	# Le bandeau de recherche s'ouvre sous une bulle déjà affichée.
	s.level=1
	for i in 3: s.record_launch(0,"5")
	game.space.rocks.launch(0,false)
	game.helper=9.
	game.refresh()
	game.signs.search(0)
	game.refresh()
	check(game.hint.position.y>=game.signs.banner.position.y+game.signs.banner.size.y,"La bulle d'aide passe sous le bandeau")
	game.stop_finding()

## Plan étudié mais trop cher : la Fonderie s'ouvre et dit ce qui manque.
func plan():
	s.level=6
	s.known_collector=6
	for key in ["pole:industry","foundry","archives","automates"]:
		s.researched[key]=true
		s.built[key]=true
	s.foundry_rank=0
	s.known_foundry=1
	s.stock=1.
	game.use_machine(5)
	check(game.dialog=="forge" and s.foundry_rank==0,"La Fonderie s'ouvre sans la matière du plan")
	game.choose_family(1)
	check(game.launch_button.disabled and game.launch_button.text.begins_with("Manque"),"Le plan annonce ce qui manque : "+game.launch_button.text)
	s.stock=1e6
	game.refresh()
	check(game.launch_button.text=="Installer son plan","Le plan s'installe depuis l'écran")
	press(KEY_ENTER)
	check(s.foundry_rank==1 and is_equal_approx(s.stock,1e6-C.COST[1]*.05) and game.dialog=="forge","Entrée installe le plan au bon prix, sans fermer")
	press(KEY_LEFT)
	check(game.forge_choice==0,"Les flèches changent de famille")
	s.factory_orders[0]={"quantity":s.missing(0),"remaining":5.,"total":9.}
	game.refresh()
	check(game.launch_button.text=="Confié aux Automates","Derniers objets réservés : "+game.launch_button.text)
	s.factory_orders[0]={}
	s.record_launch(1,"9")
	check(game.factory_obstacle(2)=="Étudie d’abord son plan au laboratoire","Obstacle : "+game.factory_obstacle(2))
	game.close_dialog()

func screens():
	s.big_bang_discovered=true
	s.sealed=2.5e35
	s.stock=9.87e37
	s.level=C.MODULE.size()
	s.known_collector=s.level
	s.foundry_rank=17
	s.known_foundry=17
	for i in 18:
		s.record_launch(i,"123")
		s.factory_ranks[i]=3
		game.space.rocks.launch(i,false)
	s.factory_enabled[4]=true
	s.comfort["feats"]={"perks":{"paillasse":1}}
	s.comfort["goal"]="auto:14:3"
	game.science_queue.clear()
	game.tally.report(12,"150000000000000")
	game.tally.report(14,"1234")
	game.refresh()
	whole("Cabine",game.hud)
	for id in game.dock.shown+[game.dock.FINDER]:
		game.dock.open(id)
		await process_frame
		whole("Tiroir %d" % id,game.dock)
	game.dock.close()
	for i in 18:
		game.forge_choice=i
		game.forge()
		whole("Fonderie %d" % i,game.overlay)
		game.factory_panel()
		whole("Automates %d" % i,game.overlay)
	game.laboratory()
	var sheet:int=game.research_sheet
	press(KEY_DOWN)
	check(game.research_sheet==sheet+1,"Les flèches changent de feuille")
	for item in game.laboratory_options().slice(0,3): game.study_technology(item[0],item[2])
	await process_frame
	whole("Laboratoire",game.overlay)
	for page in ["defis","avantages"]:
		game.open_log(page)
		whole("Carnet",game.overlay)
	game.atlas()
	press(KEY_RIGHT)
	check(game.archive_page==2,"Les flèches tournent les pages de l'Atlas")
	press(KEY_LEFT)
	press(KEY_LEFT)
	check(game.archive_page==0,"La première page reste la première")
	game.big_bang()
	whole("Big Bang",game.overlay)
	press(KEY_ENTER)
	press(KEY_ENTER)
	check(game.dialog=="bang" and game.bang_armed<0.,"Entrée n'arme jamais le Big Bang")
	s.bangs=8
	game.big_bang()
	check(not game.overlay.get_node("Bang/Reset").visible and game.bang_sheet.gain.text=="8 renaissances","Plus rien à déclencher après la huitième renaissance")
	game.settings()
	whole("Réglages",game.overlay)
	check(button(game.overlay,"Quitter")!=null,"Quitter depuis les réglages")
	# Les crédits remplacent les réglages, puis les rendent.
	button(game.overlay,"Crédits").pressed.emit()
	check(not game.overlay.visible,"Un seul panneau à la fois")
	button(game.get_child(-1),"Licences des logiciels inclus").pressed.emit()
	check(button(game.get_child(-1),"Retour aux crédits")!=null,"Les licences se referment")
	press(KEY_ESCAPE)
	await process_frame
	await process_frame
	check(game.overlay.visible and game.dialog=="settings","Retour aux réglages")
	s.sealed=0.
	game.settings()
	press(KEY_ENTER)
	check(game.dialog=="","Entrée reprend la mission")
