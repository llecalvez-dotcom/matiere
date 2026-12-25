extends SceneTree
## Ce qui occupe le joueur entre deux fabrications : rencontres, carnet de bord,
## sélection des grands objets et sorties d'automates.
## godot --headless --path game --script res://tests/encounters.gd
const SAVE="user://test-rencontres.json"
const C=preload("res://campaign.gd")
var failures:=0
var game
var state

func _initialize(): run.call_deferred()

func check(condition:bool,text:String):
	if condition: return
	failures+=1
	print("ÉCHEC  ",text)

func open_game():
	game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	state=game.state
	state.sound=false
	state.arrived=true
	if not state.solved.has(0): state.solved.append(0)
	state.puzzle_wait=99999.
	if game.intro: game.enter_ship()
	game.close_dialog()
	game.set_process(false)

func run():
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	await open_game()
	var passages=game.passages
	var missions=game.missions
	for i in 2000: passages.step(1.)
	missions.step(1.)
	check(passages.current.is_empty() and not missions.strip.visible,"Rien ne passe avant le premier lancement")
	# Une partie en cours, avec toutes les machines.
	state.level=14
	state.known_collector=15
	for key in ["pole:industry","foundry","automates","archives"]:
		state.researched[key]=true
		state.built[key]=true
	state.foundry_rank=8
	state.known_foundry=8
	state.stock=1e30
	for kind in 8:
		state.record_launch(kind,"40")
		game.space.rocks.launch(kind,false,"40")
	game.refresh()
	rencontres()
	distances()
	carnet()
	await galaxies()
	sorties()
	await annonces() # En dernier : il laisse passer des images, et le ciel bouge.
	missions.pages[0]={"type":"canon","kind":6,"goal":"10","have":"4","shelf":0}
	game.save(true)
	var studied:Dictionary=state.comfort.studied.duplicate()
	var pages_done:int=missions.done
	game.queue_free()
	for i in 3: await process_frame
	await open_game()
	check(state.comfort.studied.size()==studied.size(),"La collection est sauvegardée")
	check(game.missions.done==pages_done and game.missions.pages[0].get("have","")=="4" and game.missions.pages[0].get("kind",-1)==6,"Le carnet reprend où il en était")
	var lit:=0
	for badge in game.space.shell.badges: if badge.lit: lit+=1
	check(lit==studied.size(),"La frise rallume les familles étudiées")
	game.queue_free()
	for i in 3: await process_frame
	DirAccess.remove_absolute(SAVE)
	print("Rencontres, carnet, sélection et buses validés" if failures==0 else "%d échecs" % failures)
	quit(1 if failures>0 else 0)

func rencontres():
	var passages=game.passages
	var count:int=game.space.rocks.objects.size()
	var sent:String=state.sent
	var waited:=0.
	while passages.current.is_empty() and waited<400.:
		passages.step(1.)
		waited+=1.
	check(not passages.current.is_empty(),"Un astre passe en moins de quatre minutes")
	var seen:={}
	for turn in 10:
		passages.begin()
		seen[passages.current.kind]=true
		check(state.bodies[passages.current.kind]!="0","Seul un astre déjà lancé peut passer")
		if passages.recent.size()>1: check(passages.recent[-1]!=passages.recent[-2],"Jamais deux fois la même famille de suite")
	check(seen.size()>=5,"Les rencontres varient : %d familles" % seen.size())
	# Quel que soit l'endroit du joueur, la trajectoire évite les deux pôles.
	for yaw in range(-150,181,30):
		for home in [game.space.POLE_HOME,game.space.POLE_INDUSTRY]:
			game.space.player_position=home
			game.space.turn(yaw-game.space.yaw,0.)
			game.space.update_camera()
			game.space.rocks.viewer_offset=home
			passages.begin(6,"corps")
			var nearest:=INF
			for i in 45:
				passages.current.age=float(i)
				passages.place(0.)
				for x in [game.space.POLE_HOME.x,game.space.POLE_INDUSTRY.x]:
					var at:Vector3=passages.current.node.position
					nearest=minf(nearest,Vector2(at.x-x,at.z).length())
			check(nearest>3.24+passages.LOOKS[6][0]*.5,"La géante traverse la coque vers %d° (%.1f m)" % [yaw,nearest])
	game.space.player_position=game.space.POLE_HOME
	game.space.rocks.viewer_offset=game.space.POLE_HOME
	game.space.turn(-game.space.yaw,-game.space.pitch)
	game.space.update_camera()
	for style in [[4,"corps"],[0,"essaim"],[2,"corps"]]:
		passages.begin(style[0],style[1])
		passages.current.yaw=0.
		passages.current.age=passages.current.life*.5
		passages.place(0.)
		var target:Vector2=game.space.camera.unproject_position(passages.current.node.global_position)
		var stock:float=state.produced
		check(not passages.catch(Vector2(1300,120) if target.x<900. else Vector2(200,120)),"Un clic ailleurs ne compte pas")
		check(passages.catch(target),"Le clic étudie la famille %d" % style[0])
		check(state.produced>stock,"Une rencontre étudiée rapporte de la matière")
		check(not passages.catch(target),"Une rencontre ne se récolte qu'une fois")
	passages.step(100.)
	check(passages.current.is_empty(),"L'astre repart")
	check(state.comfort.studied.size()==3,"Trois familles dans la collection")
	check(state.sent==sent and game.space.rocks.objects.size()==count,"Un passage n'ajoute aucun objet à l'univers")

# Toutes les familles, tous les caps, les deux sens, joueur n'importe où à bord :
# ni le corps, ni ses anneaux, ni sa queue, ni une roche d'essaim n'approche la coque.
func distances():
	const Keepout=preload("res://keepout.gd")
	var passages=game.passages
	var rocks=game.space.rocks
	var bodies:Array=state.bodies.duplicate()
	for kind in 18: state.bodies[kind]="3"
	var eyes:=[Vector3(-4.35,0,0),Vector3(4.35,0,0),Vector3(-6,0,0),Vector3(6,0,0),Vector3(0,0,.8),Vector3(-4.35,.45,1.65),Vector3(4.35,-.3,-1.65)]
	for kind in 18:
		for style in (["corps","essaim"] if kind<=1 else ["corps"]):
			var least:=INF
			for turn in (6 if style=="essaim" or kind==2 else 1):
				game.space.player_position=game.space.POLE_HOME if turn%2 else game.space.POLE_INDUSTRY
				game.space.yaw=turn*60.-150.
				game.space.pitch=0.
				game.space.update_camera()
				rocks.sun_direction=Vector3(cos(turn*2.4),.2,sin(turn*2.4)).normalized()
				passages.begin(kind,style)
				var body:Node3D=passages.current.node
				var cloud:MultiMesh=body.get_meta("cloud") if style=="essaim" else null
				var tails:Array=body.find_children("Queue*","MeshInstance3D",true,false)
				var reach:=0.
				if cloud==null:
					for item in body.find_children("*","MeshInstance3D",true,false):
						if tails.has(item) or item.mesh==null: continue
						var frame:Transform3D=body.global_transform.affine_inverse()*item.global_transform
						for point in item.mesh.get_faces(): reach=maxf(reach,(frame*point).length())
					reach*=body.scale.x
				for yaw in (range(0,360,15) if tails.is_empty() and cloud==null else [rad_to_deg(passages.current.yaw)]):
					passages.current.yaw=deg_to_rad(yaw)
					for side in [-1.,1.]:
						for height in [-.08,.08]:
							passages.current.side=side
							passages.current.height=height
							for eye in (eyes if cloud==null else [eyes[turn]]):
								rocks.viewer_offset=eye
								for i in 13:
									passages.current.age=passages.current.life*i/12.
									passages.place(0.)
									if cloud==null: least=minf(least,Keepout.gap(body.position)-reach)
									else:
										for k in cloud.instance_count:
											var rock:=cloud.get_instance_transform(k)
											least=minf(least,Keepout.gap(body.position+rock.origin)-rock.basis.x.length()*.6)
									for tail in tails:
										for k in 28:
											var share:=(k/4)/6.
											var r:float=lerpf(tail.mesh.bottom_radius,tail.mesh.top_radius,share)
											least=minf(least,Keepout.gap(body.transform*(tail.transform*Vector3(cos(k*PI*.5)*r,(share-.5)*tail.mesh.height,sin(k*PI*.5)*r))))
				passages.finish()
			check(least>1.,"%s (%s) passe à %.2f m de la coque" % [C.NAMES[kind],style,least])
	state.bodies=bodies
	rocks.viewer_offset=game.space.POLE_HOME

# La dernière ligne d'une annonce dit ce qu'elle rapporte : elle doit se lire.
func annonces():
	var rows:=[]
	for kind in 18: for fact in game.passages.FACTS[kind]+[game.passages.MORE[kind]]: rows.append([fact+"\n+3,45 × 10¹² matière\nCollection de rencontres : 12 / 18",kind])
	for key in game.threats.FACTS: rows.append(["Toutes les roches sont détruites. "+game.threats.FACTS[key]+"\n+3,45 × 10¹² matière",-1])
	for row in rows:
		game.announce("Titre",row[0],row[1])
		await process_frame
		for item in game.notice.find_children("*","Label",true,false):
			if item.text==row[0]: check(item.get_visible_line_count()==item.get_line_count(),"Annonce coupée : "+row[0].left(60))
	game.clear(game.notice)

func carnet():
	var missions=game.missions
	var types:={}
	for round_index in 60:
		for shelf in 3:
			missions.turn(shelf)
			var page:Dictionary=missions.pages[shelf]
			if not page.has("type"): continue
			types[page.type]=true
			check(missions.fits(page),"Une page proposée est faisable : "+page.type)
			check(missions.words(page)[0]!="","Une page a un titre : "+page.type)
			missions.recent.append(page.type)
			if missions.recent.size()>4: missions.recent.pop_front()
		var open:Array=missions.pages.filter(func(page): return page.has("type")).map(func(page): return page.type)
		for type in open: check(open.count(type)==1,"Deux pages identiques : "+type)
	for type in ["canon","premier","palier","automate","loi","etude","regard","cherche","pause","recolte"]:
		check(types.has(type),"Type jamais proposé : "+type)
	# Aucun titre n'est coupé, même pour les noms les plus longs.
	for kind in 18:
		for type in ["canon","premier","regard","cherche"]:
			missions.write(missions.strip_name,missions.words({"type":type,"kind":kind,"goal":"50"})[0],236.)
			var size:int=missions.strip_name.get_theme_font_size("font_size")
			check(missions.heavy.get_string_size(missions.strip_name.text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=236.,"Titre coupé : "+missions.strip_name.text)
	# Un vrai envoi au canon fait avancer la page.
	missions.remember()
	missions.pages[0]={"type":"canon","kind":4,"goal":"3","have":"0","shelf":0}
	state.record_launch(4,"50",true)
	missions.step(1.)
	check(missions.pages[0].get("have","")=="0","Les automates ne remplissent pas une page de canon")
	state.record_launch(4,"2")
	missions.step(1.)
	check(missions.pages[0].have=="2","Deux objets sur trois")
	var done:int=missions.done
	var stock:float=state.produced
	state.record_launch(4,"1")
	missions.step(1.)
	check(missions.done==done and missions.pages[0].get("won",false) and missions.ready_count()==1,"Un défi réussi attend d'être validé")
	missions.step(1.)
	check(missions.pages[0].get("won",false) and state.produced==stock,"Rien n'est donné avant la validation")
	check(missions.claim(0)>0. and missions.claim(0)==0.,"Un défi se valide une seule fois")
	check(missions.done==done+1 and missions.pages[0].has("rest") and state.produced>stock,"Le défi validé rapporte")
	missions.pages[2]={"type":"recolte","kind":0,"goal":"40","have":"0","shelf":2}
	for i in 40: game.harvest_click()
	missions.claim(2)
	check(missions.done==done+2,"Quarante récoltes réussissent le défi")
	missions.pages[2]={"type":"pause","kind":0,"goal":"20","have":"0","shelf":2}
	game.space.sit(0.,false)
	for i in 21: missions.step(1.)
	missions.claim(2)
	check(missions.done==done+3,"Vingt secondes assis réussissent le défi")
	game.space.stand_up()
	# Après un Big Bang, une page devenue impossible disparaît.
	missions.pages[0]={"type":"canon","kind":7,"goal":"3","have":"1","shelf":0}
	var rank:int=state.foundry_rank
	state.foundry_rank=0
	missions.step(1.)
	check(missions.pages[0].has("rest"),"Une page impossible est remplacée")
	state.foundry_rank=rank
	game.clear(game.notice)
	game.science_queue.clear()

# Au télescope, un clic sur une galaxie du décor prend la galaxie, pas la poussière devant.
func galaxies():
	for kind in [14,16,17]:
		state.record_launch(kind,"5000")
		game.space.rocks.launch(kind,false,"5000")
	for kind in 3:
		for i in 40: game.space.rocks.launch(kind,false,"1")
	game.update_horizon()
	var horizon=game.space.rocks.horizon
	horizon.level=horizon.goal.duplicate()
	game.toggle_observatory()
	var taken:=0
	var tried:=0
	for i in horizon.places.size():
		if tried>=12: break
		var spot:={"kind":16,"index":i,"direction":horizon.places[i][0],"size":.03,"cell":0}
		var way:Vector3=horizon.heading_of(spot)
		if absf(way.y)>.9 or horizon.places[i][3]*.5+.10>horizon.level.galaxies*.75: continue
		game.space.focus_observation(way)
		game.space.observation_zoom=1.
		game.space.camera.fov=66.
		game.space.update_camera()
		var at:Vector2=game.space.camera.unproject_position(game.space.camera.global_position+way)
		if is_instance_valid(game.observatory.stage):
			game.observatory.stage.queue_free()
			game.observatory.stage=null
		game.observatory.backdrop={}
		game.observatory.selected={}
		game.observatory.aim_at(at)
		tried+=1
		if game.observatory.backdrop.get("kind",-1) in [14,16,17]: taken+=1
		# Un vrai astre de bonne taille, placé juste devant, passe avant le décor.
		elif game.observatory.selected.get("kind",-1)>=3: taken+=1
		else: print("  manqué : ",game.observatory.selected.get("kind",-1))
	check(tried>5 and taken==tried,"Galaxies attrapées : %d sur %d" % [taken,tried])
	for i in 50: game.observatory._process(.05)
	check(game.space.observation_zoom>1.2 or is_instance_valid(game.observatory.stage),"Le télescope cadre l'objet choisi")
	game.close_dialog()
	await process_frame

# Les automates n'envoient que de vrais modèles, par des buses qui alternent.
func sorties():
	var rocks=game.space.rocks
	check(game.space.nozzles.get_child_count()>0 and rocks.nozzles==game.space.nozzles,"Les buses sont en place")
	var used:={}
	for i in 24:
		rocks.register_factory_batch(i%7,"1000000")
		for entry in rocks.deliveries:
			used[entry.release_port]=true
			check(entry.body.find_children("*","MeshInstance3D",true,false).size()+int(entry.body is MeshInstance3D)>0,"Chaque sortie porte un vrai modèle")
	check(rocks.deliveries.size()<=rocks.DELIVERY_LIMIT,"Le nombre de sorties simultanées reste borné")
	check(used.size()>=8,"Les sorties alternent entre les buses : %d" % used.size())
