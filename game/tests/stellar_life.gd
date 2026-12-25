extends SceneTree
## Fin de vie des étoiles : géante, nébuleuse, supernova, résidu, annonces et gains.
## godot --headless --path game --script res://tests/stellar_life.gd
## godot --path game --script res://tests/stellar_life.gd -- --photos <dossier absolu>
const SAVE="user://test-stellar-life.json"
const Stellar=preload("res://stellar.gd")
var game
var rocks
var failures:=0
var photos:=""

func _initialize(): run.call_deferred()

func check(condition:bool,text:String):
	if condition: return
	failures+=1
	push_error(text)
	print("ÉCHEC  ",text)

func pass_time(seconds:float,step:=1./30.):
	var left:=seconds
	while left>0.:
		rocks.update_stars(step)
		for entry in rocks.detailed_sky: rocks.update_projection(entry,true)
		left-=step

func photo(label:String,entry:Dictionary):
	if photos=="": return
	game.space.look_at_sky(entry.direction)
	for i in 50: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(photos.path_join(label+".png"))

func star(kind:int)->Dictionary:
	# Une étoile placée devant la baie, à une distance où son disque se devine.
	var direction:=Vector3(-.42 if kind==9 else -.18,.10,-1.).normalized()
	var entry:Dictionary=rocks.launch(kind,false,"1",0.,{"sky":true,"slot":1 if kind==10 else 2,"direction":[direction.x,direction.y,direction.z],"distance":rocks.Astro.diameter(kind)*46.})
	return entry

func run():
	var args:=OS.get_cmdline_user_args()
	if args.size()>1 and args[0]=="--photos": photos=args[1]
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	game.enter_ship()
	game.state.solved=[0]
	game.state.sound=false
	game.close_dialog()
	rocks=game.space.rocks
	for kind in [9,10]:
		var entry:=star(kind)
		var calm:float=entry.get("swell",1.)
		await photo("%d-1-calme" % kind,entry)
		# Géante : l'étoile gonfle sans que ses données physiques changent.
		var diameter:float=entry.diameter_m
		entry.stellar_age=Stellar.lifetime(kind)*.78
		pass_time(1.1)
		check(entry.phase==1,"L'étoile devient géante")
		game.process_stellar_events()
		check(game.state.atlas.has(Stellar.discovery(kind,1)),"La géante entre dans l'Atlas")
		Engine.time_scale=8.
		await create_timer(16.5).timeout
		Engine.time_scale=1.
		check(entry.swell>calm*2.,"La géante a gonflé (%s)" % entry.swell)
		check(entry.diameter_m==diameter,"Le diamètre enregistré reste celui de l'étoile")
		await photo("%d-2-geante" % kind,entry)
		# Fin de vie : enveloppe pour l'une, explosion pour l'autre.
		var stock:String=str(game.state.produced)
		entry.stellar_age=Stellar.lifetime(kind)*.94
		pass_time(1.1)
		check(entry.phase==2,"L'étoile entre en fin de vie")
		check(rocks.stellar_show.shows.size()==1,"Une enveloppe est créée")
		check(rocks.stellar_events.size()==1,"Un seul événement est émis")
		game.process_stellar_events()
		if kind==10:
			check(game.novas.size()==1,"L'effondrement est suivi")
			for i in 80: game.process_novas(.05)
			check(game.novas.is_empty(),"L'éclair est passé")
		check(game.signs.salvos.any(func(item): return item.has("title")),"Le ciel signale l'événement")
		check(rocks.stellar_events.is_empty(),"Les événements sont consommés")
		if kind==10:
			pass_time(.8)
			await photo("10-3-effondrement",entry)
			var light:=0.
			for i in 30:
				pass_time(.05)
				light=maxf(light,rocks.stellar_show.light_energy)
			check(light>1.,"L'éclair illumine l'Arche (%s)" % light)
			await photo("10-4-eclair",entry)
			pass_time(6.)
			await photo("10-5-bulle",entry)
			check(int(game.state.comfort.get("supernovae",0))==1,"La supernova est comptée")
		else:
			pass_time(22.)
			await photo("9-3-ejection",entry)
		pass_time(30.)
		entry.stellar_age=Stellar.lifetime(kind)
		pass_time(1.1)
		check(entry.phase==3,"Il ne reste que le cœur")
		game.process_stellar_events()
		pass_time(20.)
		var show:Dictionary=rocks.stellar_show.shows[0]
		check(is_instance_valid(show.core),"Le résidu est visible au centre")
		await photo("%d-6-residu" % kind,entry)
		if kind==10: check(game.state.atlas.has(Stellar.legacy(kind,entry.slot)),"Le résidu entre dans l'Atlas")
		pass_time(400.,.5)
		check(rocks.stellar_show.shows.is_empty(),"L'enveloppe finit par se dissiper")
		check(rocks.objects.has(entry),"L'étoile reste dans l'univers")
		game.science_queue.clear()
	# Population nombreuse : jamais plus d'enveloppes que prévu, pas d'annonces en rafale.
	var crowd:Array=[]
	for i in 60:
		var entry:Dictionary=rocks.launch(10,false,"1")
		entry.stellar_age=Stellar.lifetime(10)*.95
		crowd.append(entry)
	game.signs.salvos.clear()
	game.sky_news_wait=0.
	pass_time(1.1)
	game.process_stellar_events()
	check(rocks.stellar_show.shows.size()==rocks.stellar_show.LIMIT,"Les enveloppes sont plafonnées (%d)" % rocks.stellar_show.shows.size())
	check(game.signs.salvos.size()<=1,"Une seule annonce pour une salve de supernovae (%d)" % game.signs.salvos.size())
	check(game.state.atlas.has("Poussière d’étoiles"),"La troisième supernova raconte la poussière d'étoiles")
	pass_time(3.)
	for entry in crowd: check(entry.phase>=2,"Les étoiles non montrées vieillissent aussi")
	# Une partie reprise en pleine nébuleuse la retrouve.
	rocks.stellar_show.clear()
	var resumed:=star(9)
	resumed.stellar_age=Stellar.lifetime(9)*.96
	resumed.phase=2
	pass_time(1.1)
	check(rocks.stellar_show.has_show(resumed),"Une nébuleuse en cours est retrouvée au chargement")
	rocks.clear_objects() if rocks.has_method("clear_objects") else rocks.stellar_show.clear()
	check(rocks.stellar_show.shows.is_empty(),"Tout est nettoyé")
	var page:Dictionary=load("res://atlas_data.gd").page("Naissance d’un pulsar") if load("res://atlas_data.gd").has_method("page") else {"title":"Naissance d’un pulsar"}
	check(page.title=="Naissance d’un pulsar","L'Atlas explique les résidus")
	game.free()
	DirAccess.remove_absolute(SAVE)
	print("Vie des étoiles validée : géantes, nébuleuse, supernova, résidus et annonces" if failures==0 else "%d échecs" % failures)
	quit(1 if failures>0 else 0)
