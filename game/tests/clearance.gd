extends SceneTree
## Rien ne doit traverser l'Arche : livraisons, automates, rencontres et astres
## libres. Contrôle aussi le réglage « Buses ».
## godot --headless --path game --script res://tests/clearance.gd
const SAVE="user://test-coque.json"
const K=preload("res://keepout.gd")
var failures:=0
var game
var rocks
var least:={}

func _initialize(): run.call_deferred()

func check(condition:bool,text:String):
	if condition: return
	failures+=1
	print("ÉCHEC  ",text)

func note(key:String,gap:float):
	least[key]=minf(gap,least.get(key,INF))

func traffic():
	for pair in [["vols",rocks.auto_flights],["livraisons",rocks.deliveries]]:
		for obj in pair[1]:
			# Les premiers instants se passent dans la buse, au bord de la coque.
			if obj.age<=0. or not obj.body.visible or obj.age/obj.duration<.30: continue
			note(pair[0],K.gap(obj.body.position)-obj.body.scale.x*.5)
	for entry in rocks.detailed_sky:
		if entry.settled and is_instance_valid(entry.body) and entry.render_depth<60.: note("astres",K.gap(entry.body.position)-entry.body.scale.x*.5)

func run():
	seed(12)
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	game.state.sound=false
	game.state.arrived=true
	game.state.solved=[0]
	game.state.puzzle_wait=99999.
	if game.intro: game.enter_ship()
	game.close_dialog()
	game.set_process(false)
	rocks=game.space.rocks
	for kind in 18:
		game.state.researched["auto:"+str(kind)]=true
		game.state.record_launch(kind,"60")
	for i in 60: for kind in 3: rocks.launch(kind,false)
	game.state.factory_ranks[0]=1
	game.space.update_factories(game.state.factory_ranks,game.state.factory_enabled)
	# Toutes les familles, sorties par toutes les buses, joueur dans chaque pôle.
	for round_of in 72:
		rocks.viewer_offset=Vector3([-4.35,4.35,-3.2,5.4][round_of%4],.1,[0.,.4,-1.2,1.3][round_of%4])
		rocks.register_factory_batch(round_of%18,"1000")
		for i in 24:
			rocks._process(.1)
			traffic()
	check(least.get("vols",INF)>.0 and least.has("vols"),"Vols automatiques : marge %.2f m" % least.get("vols",INF))
	check(least.get("livraisons",INF)>.0 and least.has("livraisons"),"Livraisons : marge %.2f m" % least.get("livraisons",INF))
	check(least.get("astres",INF)>1.5,"Astres voisins : marge %.2f m" % least.get("astres",INF))
	envois()
	await rencontres()
	buses()
	for tail in ["",".secours",".tmp"]:
		if FileAccess.file_exists(SAVE+tail): DirAccess.remove_absolute(SAVE+tail)
	if failures==0: print("Coque respectée. Marges en mètres : ",least)
	quit(failures)

# Le cap de l'Arche tourne sans cesse : un débris tiré du canon ne la traverse
# à aucun moment de la partie.
func envois():
	for turn in [0.,100.,209.]:
		rocks.navigation.time=turn
		game.space.launch_body(0,false,"50")
		for i in 560:
			rocks._process(.025)
			for obj in rocks.flights:
				if obj.body.visible and obj.age>rocks.FIRE_TIME: note("envois",K.gap(obj.body.position)-obj.body.scale.x*.5)
		game.space.launcher.stop_fire()
	check(least.get("envois",-1.)>.1,"Débris envoyés à la main : marge %.2f m" % least.get("envois",-1.))

func rencontres():
	var passages=game.passages
	var seen:={}
	for turn in 60:
		var swarm:bool=turn%4==0
		game.space.yaw=float(turn*47%360)-180.
		game.space.player_position=game.space.POLE_HOME if turn%2 else game.space.POLE_INDUSTRY
		game.space.update_camera()
		passages.begin(turn%2 if swarm else 2 if turn%4==1 else -1,"essaim" if swarm else "")
		if passages.current.is_empty(): continue
		var style:String=passages.current.style
		seen[style]=true
		if style=="onde":
			passages.finish()
			continue
		var life:float=passages.current.life
		for i in 60:
			passages.current.age=life*i/60.
			passages.place(.1)
			var node:Node3D=passages.current.node
			if style=="essaim":
				var cloud:MultiMesh=node.get_meta("cloud")
				for k in cloud.instance_count:
					var rock:=node.transform*cloud.get_instance_transform(k)
					note("essaims",K.gap(rock.origin)-rock.basis.x.length()*.5)
				continue
			note("rencontres",K.gap(node.position)-float(passages.current.sign.scale)*.5)
			for tail in node.find_children("Queue*","MeshInstance3D",true,false):
				for k in 7:
					var share:=k/6.
					for q in 6:
						var r:float=lerpf(tail.mesh.bottom_radius,tail.mesh.top_radius,share)
						note("queues",K.gap(tail.global_transform*Vector3(cos(q*TAU/6.)*r,(share-.5)*tail.mesh.height,sin(q*TAU/6.)*r)))
		passages.finish()
	await process_frame
	check(seen.has("essaim") and least.has("essaims"),"Un essaim a été contrôlé")
	for key in ["rencontres","essaims","queues"]: check(least.get(key,-1.)>.2,"%s : marge %.2f m" % [key,least.get(key,-1.)])

# Le réglage change ce qu'on voit, jamais les quantités.
func buses():
	var totals:=[]
	for rest in [0,1,2]:
		game.state.comfort["nozzles"]=rest
		game.apply_comfort()
		game.space.update_factories(game.state.factory_ranks,game.state.factory_enabled)
		for i in 400: rocks._process(.1)
		var before:=represented()
		var peak:=0
		for i in 40:
			rocks.register_factory_batch(0,"50")
			for k in 10:
				rocks._process(.1)
				peak=maxi(peak,rocks.auto_flights.size())
		if rest==2:
			check(peak==0 and rocks.auto_flights.is_empty(),"« Jamais » : aucun lancement visible, %d vus" % peak)
			check(not game.space.nozzles.visible,"« Jamais » : les buses sont rangées")
		else:
			check(peak>0,"Des lancements restent visibles, réglage %d" % rest)
			check(game.space.nozzles.visible,"Les buses restent en place, réglage %d" % rest)
		for i in 400: rocks._process(.1)
		totals.append(represented()-before)
	check(totals==[2000,2000,2000],"Les mêmes objets arrivent quel que soit le réglage : %s" % [totals])

func represented()->int:
	var sum:=0
	for entry in rocks.objects: if entry.kind==0: sum+=int(entry.quantity)
	for entry in rocks.deliveries: if entry.kind==0: sum+=int(entry.get("quantity","0"))
	return sum
