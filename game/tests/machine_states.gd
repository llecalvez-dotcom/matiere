extends SceneTree
## Machines : ce qu'elles affichent suit l'état du jeu, et chacune reste cliquable.
## godot --headless --path game --script res://tests/machine_states.gd
const SAVE="user://test-machine-states.json"
func _initialize(): run.call_deferred()

func settle(game,seconds:=4.):
	game.refresh()
	for i in int(seconds/.05): game.space.works.step(.05)

func shown(works,id:int,key:String)->float:
	return works.gauges[id].get_shader_parameter(key)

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
	game.state.sound=false
	var state=game.state
	var space=game.space
	var works=space.works
	settle(game)
	# Début : aucun rang, aucune vitrine éclairée, aucun réservoir.
	assert(shown(works,1,"filled")==0. and shown(works,5,"filled")==0. and shown(works,3,"filled")==0.)
	for cell in works.works.get_shader_parameter("cells"): assert(cell.y==0. and cell.w==0.)
	for tank in works.reservoirs: assert(not tank.visible)
	# Plan connu mais non construit : fantôme sans matière en mouvement.
	for key in ["pole:industry","foundry","archives","automates"]: state.researched[key]=true
	state.known_collector=1
	game.refresh()
	assert(space.machines[2].caption.text=="CONSTRUIRE  ·  150" and space.machines[5].caption.text=="CONSTRUIRE  ·  20")
	assert(space.machines[1].caption.text.begins_with("CONSTRUIRE  ·  "))
	for id in [1,2,4,5]:
		assert(space.station_ghosts[id])
		# Le nom et le prix d'un plan se lisent sur un écran resté sombre.
		var screens:Array=space.machines[id].base.find_children("*","MeshInstance3D",true,false).filter(func(piece): return piece.has_meta("screen"))
		assert(screens.size()==1 and screens[0].material_override==space.ghost_screen)
		for swarm in space.machines[id].base.find_children("*","MultiMeshInstance3D",true,false): assert(not swarm.visible)
	for key in ["collector","foundry","archives","automates"]: state.built[key]=true
	state.big_bang_discovered=true
	# La colonne suit la part du prochain niveau, versée ou en stock.
	for level in [1,6,13,20,28,34]:
		state.level=level
		for share in [.25,.8]:
			state.known_collector=level+1 # Dès le niveau 4, la colonne montre ce qui est versé.
			state.collector_paid=state.collector_price()*share if state.collector_open() else 0.
			state.stock=0. if state.collector_open() else state.collector_build_price()*share
			settle(game)
			assert(absf(works.matter.column.fill-share)<.01)
			assert(absf(shown(works,1,"progress")-share)<.001 and shown(works,1,"filled")==level)
		state.collector_paid=0.
		var expected:=0
		for limit in [6,13,20,28]: expected+=int(level>=limit)
		var visible_tanks:=0
		for tank in works.reservoirs: visible_tanks+=int(tank.visible)
		assert(visible_tanks==expected)
	# Un grand niveau se remplit par versements : chacun produit aussitôt, rien ne se perd.
	state.level=12
	state.known_collector=13
	state.collector_paid=0.
	state.stock=0.
	assert(state.collector_open() and state.collector_pour()==0. and not state.upgrade())
	var flat:float=state.rate()
	var whole:float=state.collector_build_price()
	for step in 3:
		state.stock=whole/3.*1.0001
		assert(state.upgrade() and state.stock<whole*.001)
		if step==2: break
		assert(state.level==12 and absf(state.collector_share()-(step+1)/3.)<.001)
		assert(absf(state.rate()/(flat*(1.+.15*(step+1)))-1.)<.001)
		settle(game)
		assert(absf(works.matter.column.fill-(step+1)/3.)<.01)
	assert(state.level==13 and state.collector_paid==0.)
	# Assez de matière pour tout : le niveau se construit d'un coup, au même prix.
	state.known_collector=14
	state.stock=state.collector_build_price()
	assert(state.upgrade() and state.level==14 and state.collector_paid==0.)
	# Un cadeau avance la jauge sans jamais finir le niveau.
	state.known_collector=15
	assert(state.collector_gift(state.collector_price()*5.) and state.collector_share()<1. and state.level==14)
	# Un versement survit à la sauvegarde.
	state.collector_paid=state.collector_price()*.4
	game.save(true)
	var copy=load("res://economy.gd").new()
	copy.load_game(SAVE)
	assert(copy.level==14 and absf(copy.collector_share()-.4)<.001)
	# Une partie d'avant la 0.33 garde ce que ses étapes avaient payé.
	var old:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	old.erase("collector_paid")
	old["collector_step"]=5
	old["collector_parts"]=33
	var file:=FileAccess.open(SAVE,FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	copy=load("res://economy.gd").new()
	copy.load_game(SAVE)
	assert(absf(copy.collector_share()-5./33.)<.001)
	state.collector_paid=0.
	state.known_collector=1
	state.level=34
	state.stock=state.collector_build_price()*2.
	settle(game)
	assert(shown(works,1,"ready")==1. and works.matter.column.fill>.99)
	state.level=35
	settle(game)
	assert(shown(works,1,"filled")==35. and shown(works,1,"ready")==0.)
	# Automates : rang, activité et avancement de chaque chaîne.
	assert(works.matter.output.fill<.01)
	state.factory_ranks[4]=3
	state.factory_enabled[4]=true
	state.factory_orders[4]={"quantity":"1","remaining":30.,"total":120.}
	settle(game)
	var cell:Vector4=works.works.get_shader_parameter("cells")[4]
	assert(cell.x==2. and cell.y==3. and absf(cell.z-.75)<.01 and cell.w==1.)
	assert(shown(works,2,"filled")==1. and works.matter.output.fill>.99)
	# Les pupitres accordent leurs mots et disent ce qui manque.
	assert(space.machines[2].caption.text=="1 ACTIF" and space.machines[1].caption.text=="MAX")
	state.level=1
	game.refresh()
	assert(space.machines[1].caption.text=="PLAN À ÉTUDIER")
	state.level=0
	game.refresh()
	assert(space.machines[5].caption.text=="COLLECTEUR REQUIS")
	state.level=35
	# Archives et Fonderie.
	state.credited[2]="7"
	state.foundry_rank=6
	state.construction=9
	state.construction_total=100.
	state.remaining=25.
	settle(game)
	assert(works.archive.get_shader_parameter("cells")[2].x==2. and works.archive.get_shader_parameter("cells")[3].x==0.)
	assert(shown(works,5,"filled")==7. and absf(shown(works,5,"progress")-.75)<.001)
	assert(works.matter.feed1.fill<.4 and works.pool.get_shader_parameter("tint")==Color(works.FAMILY[9]))
	state.construction=-1
	state.remaining=0.
	state.bangs=3
	settle(game)
	assert(shown(works,3,"filled")==3.)
	# Depuis l'arrêt de l'accès rapide, le corps et le pupitre répondent au clic.
	for id in space.STATION_IDS:
		space.travel_to(id)
		for i in 300: space.advance_transit(.05)
		assert(space.can_stand(space.player_position))
		space.target=null
		space.yaw=space.station_heading(id)
		space.pitch=-7.
		space.camera.fov=66.
		space.update_camera()
		if id==6: continue
		var base:Node3D=space.machines[id].base
		var caption:Label3D=space.machines[id].caption
		for at in [caption.global_position,base.global_position+Vector3.UP*(-.28 if id==3 else 0.)]:
			var local:Vector3=space.camera.basis.inverse()*(at-space.camera.position)
			var scale:=440./tan(deg_to_rad(33.))/-local.z
			var point:=Vector2(720.+local.x*scale,440.-local.y*scale)
			assert(point.y>90. and point.y<830.,"Machine %d hors de l'écran : %s" % [id,point])
			assert(space.hit(point)==id,"Machine %d non cliquable en %s" % [id,point])
	# Un fantôme retrouve exactement ses matériaux une fois construit.
	var before:Array=[]
	var pieces:Array=space.machines[4].base.find_children("*","MeshInstance3D",true,false)
	for piece in pieces: before.append(piece.material_override)
	state.built.erase("archives")
	game.refresh()
	assert(pieces[0].material_override==space.ghost_material)
	state.built["archives"]=true
	game.refresh()
	for i in pieces.size():
		if pieces[i]!=space.machines[4].lit: assert(pieces[i].material_override==before[i])
	# Au laboratoire, le panneau, la lampe et le microscope touchent le plan de travail.
	var desk:Node3D=space.machines[6].base
	for spot in [Vector3(0,0,-.13),Vector3(-.65,0,.03),Vector3(.622,0,.008)]:
		var lowest:=9.
		for piece in desk.find_children("*","MeshInstance3D",true,false):
			var box:AABB=desk.global_transform.affine_inverse()*piece.global_transform*piece.get_aabb()
			if box.position.y>-.76 and box.grow(.001).has_point(Vector3(spot.x,box.get_center().y,spot.z)): lowest=minf(lowest,box.position.y)
		assert(lowest<-.715,"Objet flottant au-dessus du plan de travail : %.3f" % lowest)
	# Un nouveau cycle remet les machines à zéro.
	state.level=0
	state.stock=0.
	state.foundry_rank=-1
	settle(game)
	assert(shown(works,1,"filled")==0. and shown(works,5,"filled")==0.)
	print("Machines validées : rangs, niveaux, vitrines, fantômes, réservoirs et clics.")
	game.queue_free()
	await process_frame
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	quit()
