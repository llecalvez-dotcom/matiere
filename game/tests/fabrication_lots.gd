extends SceneTree
## Quantités de fabrication : 1, 3, 10, 50 et le plus possible.
## godot --headless --path game --script res://tests/fabrication_lots.gd
const SAVE="user://test-fabrication-lots.json"
const C=preload("res://campaign.gd")
func _initialize(): run.call_deferred()
func shot(name:String):
	var args:=OS.get_cmdline_user_args()
	if args.is_empty(): return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0].path_join(name+".png"))

func run():
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	var game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	game.enter_ship()
	game.state.solved=[0]
	game.close_dialog()
	var s=game.state
	s.sound=false
	s.known_collector=1
	for key in ["pole:industry","foundry","collector","automates","archives"]:
		s.researched[key]=true
		s.built[key]=true
	s.foundry_rank=17
	var sent:=0
	for level in [1,2,3,12]:
		s.level=level
		for size in [1,3,10,50]:
			# Il manque une unité de matière : la commande est refusée sans rien prendre.
			s.stock=C.COST[0]*size-1.
			var before:float=s.stock
			assert(s.lot_size(0,size)=="0" and not s.build(0,size) and s.stock==before)
			s.stock=C.COST[0]*size+5.
			assert(s.build(0,size) and s.batch==str(size) and is_equal_approx(s.stock,5.))
			assert(is_equal_approx(s.remaining,s.manual_duration(0,str(size))))
			assert(not s.build(0,1))
			s.remaining=0.
			assert(s.launch()==0)
			sent+=size
			assert(s.credited[0]==str(sent) and s.manual_sent[0]==str(sent))
	# Maximum : tout ce que la matière permet, dans la limite du collecteur.
	s.level=1
	s.stock=C.COST[0]*37+1.
	assert(s.lot_size(0,0)=="37")
	s.stock=C.COST[0]*900
	assert(s.lot_size(0,0)=="50")
	s.level=6
	assert(s.lot_size(0,0)=="900")
	# Les automates gardent leur propre limite au premier niveau.
	s.level=1
	assert(s.available(0,s.stock)=="1")
	# Fin de quota : le lot se limite aux objets manquants, sans dépassement.
	s.level=12
	s.credited[0]=C.plus(C.TARGETS[0],"7",-1)
	s.stock=1e9
	assert(s.lot_size(0,50)=="7" and s.lot_size(0,3)=="3" and s.lot_size(0,0)=="7")
	s.credited[0]="99"
	# L'écran : cinq choix, un seul actif, texte et bouton cohérents.
	s.level=9
	s.credited[1]="20"
	s.credited[2]="5"
	s.stock=C.COST[1]*12
	game.forge_choice=1
	game.forge()
	for size in s.LOTS:
		s.stock=C.COST[1]*12 # La production continue pendant les captures.
		game.choose_lot(size)
		game.refresh()
		assert(game.dialog=="forge" and game.lot==size)
		var button:Button=game.launch_button
		assert(button.disabled==(size==50))
		if size==50: assert(button.text.begins_with("Manque"))
		elif size==1: assert(button.text=="Fabriquer")
		else: assert(button.text.begins_with("Fabriquer "))
		if size in [10,50,0]: await shot("lots-%d" % size)
	game.choose_lot(3)
	game.build_or_launch(0)
	assert(s.construction==0 and s.batch=="3")
	s.remaining=0.
	game.build_or_launch(0)
	assert(game.space.launcher.shots.size()==3 and s.credited[0]=="102")
	# Un envoi arrive devant le joueur, à travers la vitre, sans que ses astres
	# se recouvrent quand ils sont montrés en grand ; le cap de l'Arche n'y change rien.
	var rocks=game.space.rocks
	for turn in [0.,130.]:
		for kind in [0,1,6,9,13,17]:
			game.space.launcher.stop_fire()
			rocks.clear_all()
			rocks.navigation.time=turn
			game.space.launch_body(kind,false,"10")
			var salvo:Array=game.space.salvo
			assert(salvo.size()==10)
			var seen:=0
			for i in 10:
				if game.space.through_glass(salvo[i].direction): seen+=1
				for j in i:
					var apart:float=rad_to_deg(salvo[i].direction.angle_to(salvo[j].direction))
					var needed:float=rad_to_deg(salvo[i].angular_radius+salvo[j].angular_radius)
					assert(apart>needed,"Famille %d : %d et %d se recouvrent (%.1f° pour %.1f°)" % [kind,i,j,apart,needed])
			assert(seen>=9,"Famille %d : %d astres visibles sur 10" % [kind,seen])
	# Un Big Bang pendant un envoi emporte l'envoi et ses repères.
	game.process_arrivals()
	s.big_bang_discovered=true
	s.construction=1
	s.batch="3"
	s.remaining=0.
	game.build_or_launch(1)
	assert(not game.signs.salvos.is_empty())
	game.reset_universe()
	assert(rocks.objects.is_empty() and rocks.flights.is_empty() and game.signs.salvos.is_empty() and game.space.launcher.shots.is_empty())
	print("Fabrication validée : 1, 3, 10, 50, maximum, quota restant et tir de chaque objet.")
	game.queue_free()
	await process_frame
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	quit()
