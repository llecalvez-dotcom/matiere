extends SceneTree
## Captures 1920 × 1080 et visuels de la page Steam, tirés du vrai moteur sur une
## partie fictive : aucune sauvegarde du joueur n'est lue.
## godot --path game --script "$PWD/tools/steam_captures.gd" -- <dossier absolu> [milieu|fin|films|visuels]
const C=preload("res://campaign.gd")
const Frame=preload("res://frame.gd")
const PLANS:=["pole:industry","collector","foundry","archives","automates","inertia","gravity","angular","kepler","fusion","radiation","relativity"]
const GROUPS:=[60,40,40,40,60,40,40,60,50,50,40,40,30,24,40,40,70,24]
## Visuels demandés par Steam : nom, largeur, hauteur, corps du titre (part de la hauteur), place du titre.
const COVERS:=[["entete",920,430,.30,Vector2(.5,.52)],["petite",462,174,.44,Vector2(.5,.52)],["principale",1232,706,.24,Vector2(.5,.50)],["verticale",748,896,.150,Vector2(.5,.20)],
	["bibliotheque",600,900,.120,Vector2(.5,.18)],["banniere",3840,1240,0.,Vector2.ZERO],["logo",1280,720,.30,Vector2(.5,.5)]] # Le logo est transparent.
var file_path:=OS.get_temp_dir().path_join("matiere-steam-%d.json" % OS.get_process_id())
var out:=""
var game

func _initialize(): run.call_deferred()

func wait(seconds:float): await create_timer(seconds).timeout

func shot(name:String):
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.resize(1920,1080,Image.INTERPOLATE_LANCZOS)
	image.save_png(out.path_join(name+".png"))
	print(name)

func look(yaw:float,pitch:float):
	game.space.turn(yaw-game.space.yaw,pitch-game.space.pitch)
	await wait(.4)

func quiet():
	game.close_dialog()
	game.science_queue.clear()
	game.state.milestone_events.clear()
	game.clear(game.notice)
	game.dock.close()

func start():
	root.size=Vector2i(1920,1080)
	game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=file_path
	root.add_child(game)
	await process_frame
	var s=game.state
	s.arrived=true
	s.sound=false
	s.big_bang_discovered=true
	s.puzzle_wait=9e9
	s.solved=[0,1,2,3]
	s.comfort["finale_seen"]=true
	s.comfort["mature_told"]=true
	for key in PLANS: s.researched[key]=true
	for key in ["collector","foundry","archives","automates"]: s.built[key]=true
	game.space.industry_open=true

func fill(kind:int,quantity:String,groups:int):
	if quantity=="0": return
	game.state.record_launch(kind,quantity)
	for share in game.space.rocks.named_salvo(kind,quantity,groups): game.space.rocks.launch(kind,false,share)

# Une partie avancée, vers la moitié du chemin.
func middle():
	var s=game.state
	s.level=16
	s.known_collector=17
	s.foundry_rank=11
	s.known_foundry=11
	for kind in 12:
		fill(kind,["52000","8400","3100","960","410","220","150","340","120","70","24","9"][kind],[60,40,30,30,30,24,24,34,24,20,12,6][kind])
		if s.atlas.find(C.NAMES[kind])<0: s.atlas.append(C.NAMES[kind])
	for i in 8:
		s.factory_ranks[i]=[4,3,3,2,2,1,1,1][i]
		s.factory_enabled[i]=true
		s.researched["auto:%d:%d" % [i,s.factory_ranks[i]]]=true
	s.stock=3.4e16
	s.update_progress()
	if game.intro: game.enter_ship()
	quiet()
	game.refresh()
	await wait(2.)
	quiet()
	await look(0.,3.)
	await shot("02-arche")
	game.forge()
	await wait(.5)
	await shot("05-fonderie")
	quiet()
	game.laboratory()
	await wait(.3)
	for option in game.laboratory_options().slice(0,2): game.study_technology(option[0],option[2])
	await wait(1.)
	s.advance_studies(5.)
	await wait(.6)
	await shot("06-laboratoire")
	quiet()
	game.space.player_position=game.space.limit_position(Vector3(4.6,0.,0.))
	await look(100.,2.)
	await shot("07-machines")
	game.space.player_position=game.space.limit_position(Vector3(-4.35,0.,0.))
	await look(0.,-1.)
	game.threats.begin(1)
	game.threats.current.age=34.
	await wait(.6)
	await shot("08-alerte")

func ending():
	var s=game.state
	s.level=C.MODULE.size()
	s.known_collector=s.level
	s.click_rank=10
	s.known_click_rank=10
	s.foundry_rank=17
	s.known_foundry=17
	for kind in 18: fill(kind,s.missing(kind),GROUPS[kind])
	for name in C.NAMES+C.MODULE+["Particule initiale","Big Bang"]:
		if not s.atlas.has(name): s.atlas.append(name)
	s.update_progress()
	s.stock=1e30
	if game.intro: game.enter_ship()
	quiet()
	game.refresh()
	await wait(4.)
	quiet()

func finished():
	await ending()
	await look(0.,6.)
	await shot("01-univers")
	for item in [[6,"03-rencontre"],[13,"03-rencontre-trou-noir"]]:
		game.passages.begin(item[0],"corps")
		# Face à la grande baie, au plus près, l'astre bien au centre.
		var pass_by:Dictionary=game.passages.current
		pass_by.yaw=0.
		pass_by.height=0.
		pass_by.age=pass_by.life*.40
		while pass_by.age<pass_by.life*.5:
			game.space.look_at_sky(pass_by.sign.direction)
			await process_frame
		game.clear(game.notice)
		await shot(item[1])
	game.passages.finish()
	game.toggle_observatory()
	await wait(.6)
	for entry in game.space.rocks.objects:
		if entry.kind==16:
			game.observatory.select(entry)
			break
	await wait(3.2)
	await shot("04-galaxie")
	for entry in game.space.rocks.objects:
		if entry.kind==13:
			game.observatory.select(entry)
			break
	await wait(3.2)
	await shot("04-telescope")
	game.observatory.toggle_desk()
	await wait(.6)
	await shot("04-observatoire")
	game.close_dialog()
	game.show_universe_map()
	await wait(4.)
	await shot("04-carte")
	quiet()
	game.atlas()
	await wait(.8)
	await shot("09-atlas")
	quiet()

func films():
	await ending()
	game.victory()
	var film=game.overlay.get_child(game.overlay.get_child_count()-1)
	film.set_process(false)
	for item in [[1,5.],[3,4.],[4,10.],[5,8.],[6,12.]]:
		film.open(item[0])
		for k in 40:
			film.clock=item[1]-.4+k*.01
			film.play(film.clock)
			await process_frame
		film.controls.hide()
		await shot("film-%d" % item[0])

# Le monde du jeu, vu du dehors, avec le nom du jeu composé par-dessus.
func covers():
	await ending()
	game.hide()
	var space=game.space
	var stage:=Node3D.new()
	root.add_child(stage)
	for cover in COVERS:
		var view:=SubViewport.new()
		view.size=Vector2i(cover[1],cover[2])
		view.msaa_3d=Viewport.MSAA_4X
		if cover[0]=="logo":
			view.own_world_3d=true
			view.transparent_bg=true
		else: view.world_3d=root.world_3d
		view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var camera:=Camera3D.new()
		if cover[0]!="logo": camera.environment=space.camera.environment
		camera.attributes=space.camera.attributes
		camera.far=space.camera.far
		camera.near=.02
		view.add_child(camera)
		camera.current=true
		camera.fov=58.
		camera.global_position=Vector3(0.,60.,0.)
		var wide:float=float(cover[1])/cover[2]
		camera.global_basis=Basis.from_euler(Vector3(deg_to_rad(8.),deg_to_rad(20.),0.))
		var planet:Node3D=space.rocks.create_model(6,true,true,1)
		stage.add_child(planet)
		planet.visible=cover[0]!="logo"
		var half:=tan(deg_to_rad(29.))
		var low:=Vector2(-.42*wide if wide>1.2 else 0.,-.62 if wide>1.2 else -.40)
		planet.global_position=camera.global_position+camera.global_basis*Vector3(low.x*2.*half*6.,low.y*2.*half*6.*.75,-6.)
		planet.scale=Vector3.ONE*(3.6 if wide>1.2 else 3.2)
		if cover[3]>0.:
			var title:=Label.new()
			title.text="MATIÈRE"
			title.add_theme_font_override("font",game.heavy)
			title.add_theme_font_size_override("font_size",int(cover[2]*cover[3]))
			title.add_theme_color_override("font_color",Color("f7f6f1"))
			title.add_theme_color_override("font_shadow_color",Color(0,0,0,.45))
			title.add_theme_constant_override("shadow_outline_size",maxi(2,int(cover[2]*.010)))
			title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			title.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
			title.size=Vector2(cover[1],cover[2]*.6)
			title.position=Vector2((cover[4].x-.5)*cover[1],cover[4].y*cover[2]-title.size.y*.5)
			view.add_child(title)
		await wait(.5)
		await RenderingServer.frame_post_draw
		var image:=view.get_texture().get_image()
		if cover[0]!="logo": image.convert(Image.FORMAT_RGB8)
		image.save_png(out.path_join("visuel-%s-%dx%d.png" % [cover[0],cover[1],cover[2]]))
		print("visuel ",cover[0])
		planet.queue_free()
		view.queue_free()

func run():
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or not DirAccess.dir_exists_absolute(args[0]):
		print("Dossier de sortie absolu attendu")
		quit(1)
		return
	out=args[0]
	await start()
	match args[1] if args.size()>1 else "milieu":
		"milieu": await middle()
		"fin": await finished()
		"films": await films()
		"visuels": await covers()
	quit()
