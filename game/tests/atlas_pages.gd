extends SceneTree
## Tout découvert : imprime chaque page de l'Atlas et vérifie qu'aucune n'est vide,
## qu'aucune image n'est blanche, et que les portraits gardent leurs vraies couleurs.
## godot --path game --script res://tests/atlas_pages.gd [-- <dossier absolu des images> [définition]]
const SAVE:="user://atlas-pages-qa.json"
const Atlas=preload("res://atlas_data.gd")
const C=preload("res://campaign.gd")
const R=preload("res://research.gd")
const Stellar=preload("res://stellar.gd")
const Folio=preload("res://folio.gd")
const Plates=preload("res://plates.gd")
var failures:=0
var game

func _initialize(): run.call_deferred()

func check(good:bool,what:String):
	if good: return
	failures+=1
	print("ÉCHEC : ",what)

static func complete(game):
	var s=game.state
	s.level=C.MODULE.size()
	s.known_collector=s.level
	s.bangs=3
	s.solved=range(R.NAMES.size())
	s.atlas=C.NAMES+C.MODULE+["Particule initiale","Big Bang"]
	for kind in range(7,11): for phase in range(1,4): s.atlas.append(Stellar.discovery(kind,phase))
	s.atlas+=Stellar.LEGACY.keys()
	for key in game.LAW_PAGES:
		s.researched[key]=true
		s.atlas.append(game.LAW_PAGES[key][0])
	for key in ["pole:industry","collector","foundry","archives","automates"]:
		s.researched[key]=true
		s.built[key]=true
	for i in 18: s.credited[i]=C.TARGETS[i]
	s.sent=s.total

func run():
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	game.enter_ship()
	complete(game)
	game.state.sound=false
	game.close_dialog()
	game.set_process(false)
	check(game.state.finished(),"La partie d'essai est terminée")
	var out:=OS.get_cmdline_user_args()
	var definition:=float(out[1]) if out.size()>1 else .75
	var press=load("res://printer.gd").new()
	root.add_child(press)
	var queue:=[]
	var plates:={}
	var spread:=[0,0]
	while not spread.is_empty():
		for spec in game.book_spread(spread[0],spread[1]): queue.append(spec)
		spread=game.next_spread(1,spread[0],spread[1])
	var total:=queue.size()
	var slowest:=0
	while not queue.is_empty():
		var batch:=queue.slice(0,8)
		queue=queue.slice(8)
		var looks:=[]
		for spec in batch:
			var began:=Time.get_ticks_usec()
			looks.append(press.print_page(spec,definition))
			slowest=maxi(slowest,Time.get_ticks_usec()-began)
			await process_frame
		while not press.ready_to_read(): await process_frame
		await RenderingServer.frame_post_draw
		for i in batch.size(): inspect(batch[i],looks[i],plates,out)
	print("%d pages, %d images différentes, impression la plus longue %.1f ms" % [total,plates.size(),slowest/1000.])
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	print("OK : aucune page vide" if failures==0 else "%d ÉCHECS" % failures)
	quit(1 if failures>0 else 0)

func inspect(spec:Dictionary,look:Dictionary,plates:Dictionary,out:Array):
	var name:="%s (%d)" % [spec.get("title",spec.get("mode","?")),spec.folio]
	check(not spec.get("mode","") in ["blank","faded"],name+" : page sans rien")
	var image:Image=look.ink.get_image()
	if not out.is_empty():
		var sheet:=Image.create(image.get_width(),image.get_height(),false,Image.FORMAT_RGBA8)
		sheet.fill(Color("e6d5ac"))
		sheet.blend_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),Vector2i.ZERO)
		sheet.save_png(str(out[0]).path_join("page_%03d.png" % (spec.folio if spec.folio>0 else 1)))
	if spec.get("mode","")=="title": return
	check(str(spec.get("body","")).length()>40,name+" : texte manquant")
	check(str(spec.get("caption",""))!="",name+" : légende manquante")
	var key:=str(spec.get("plate",spec.get("picture","")))
	check(key!="",name+" : aucune image")
	if spec.has("picture"): check(ResourceLoader.exists(spec.picture),name+" : image introuvable")
	elif not Plates.new_has(spec.plate):
		var cut=load("res://woodcuts.gd").new()
		check(cut.has_method("cut_"+str(spec.plate)),name+" : planche inconnue")
		cut.free()
	# Une même image ne sert pas à deux pages d'un même chapitre.
	var where:=key+"|"+str(spec.chapter)
	check(not plates.has(where),name+" : image déjà vue à "+str(plates.get(where,"")))
	plates[where]=name
	# L'image contient vraiment un dessin : ses teintes varient.
	var scale_of:=image.get_width()/Folio.PAGE.x
	var left:=80. if spec.side==0 else 104.
	var top:=204. if spec.has("date") else 172.
	var mean:=0.
	var square:=0.
	var white:=0
	var seen:=0
	for y in range(6,300,6):
		for x in range(6,610,6):
			var c:=image.get_pixelv(Vector2i((Vector2(left+x,top+y)*scale_of)))
			var paper:=Color("e6d5ac").blend(c)
			var l:=paper.get_luminance()
			mean+=l
			square+=l*l
			if paper.r>.97 and paper.g>.97 and paper.b>.97: white+=1
			seen+=1
	mean/=seen
	var spread:=sqrt(maxf(0.,square/seen-mean*mean))
	check(spread>.022,name+" : image presque unie (%.3f)" % spread)
	check(white<seen*.35,name+" : image blanche")
