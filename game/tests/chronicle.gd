extends SceneTree
## Le livre ancien : son encre revient page par page, il s'ouvre à la dernière revenue
## et se feuillette dans les deux sens.
## godot --headless --path game --script res://tests/chronicle.gd
const SAVE:="user://chronicle_test.json"
const Chronicle=preload("res://chronicle.gd")
const Atlas=preload("res://atlas_data.gd")
var failures:=0
var game

func _initialize(): run.call_deferred()

func check(ok:bool,text:String):
	if ok: return
	failures+=1
	print("ÉCHEC : ",text)

func run():
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	game.enter_ship()
	game.close_dialog()
	var s=game.state
	s.sound=false
	# ---- Les textes ----
	var ids:=[]
	var cuts=load("res://woodcuts.gd").new()
	for page in Chronicle.PAGES:
		check(not ids.has(page.id),"%s est unique" % page.id)
		ids.append(page.id)
		check(page.body.length()>120 and page.body.length()<620,"%s : longueur du texte (%d)" % [page.id,page.body.length()])
		check(page.title!="" and page.date!="" and page.source!="","%s : titre, date et source" % page.id)
		check(page.has("plate") and cuts.has_method("cut_"+str(page.get("plate",""))) or page.has("photo") and Atlas.PHOTOS.has(page.photo) or page.has("art"),"%s a son image" % page.id)
	cuts.free()
	# ---- L'encre revient avec ce que le joueur recrée ----
	var first:=Chronicle.returned(s).size()
	check(first>0 and first<8,"Peu de pages lisibles au départ (%d)" % first)
	for kind in 6: s.credited[kind]="3"
	var early:=Chronicle.returned(s).size()
	for kind in 18: s.credited[kind]="9"
	var late:=Chronicle.returned(s).size()
	check(first<early and early<late,"Les pages reviennent peu à peu : %d, %d, %d" % [first,early,late])
	for page in Chronicle.PAGES:
		if not Chronicle.open(page,s): check(Chronicle.promise(page).length()>10,"%s dit comment la retrouver" % page.id)
	check(not Chronicle.open(Chronicle.PAGES[-1],s),"La dernière page attend la fin de l'univers")
	for kind in 18: s.credited[kind]="0"
	# ---- Lecture ----
	check(game.returned_pages()==0,"Rien à signaler avant la première lecture")
	game.atlas()
	check(game.archive_chapter==0 and game.archive_page==0,"Le livre s'ouvre à sa page de titre")
	check(game.reader.count.text=="II","Seule la page de droite est numérotée")
	var turns:=0
	while game.archive_chapter==0 and not game.next_spread(1).is_empty():
		game.flip_archive(1)
		turns+=1
	check(turns==13,"Toute la Chronique se feuillette (%d feuilles)" % turns)
	game.open_chapter(0)
	check(game.archive_page==0 and game.next_spread(-1).is_empty(),"Rien avant la page de titre")
	for chapter in 6:
		var closing:Dictionary=game.page_spec("",chapter,28)
		check(not closing.has("mode") and closing.has("plate") and closing.body.length()>120,"Le chapitre %d finit sur une vraie page" % chapter)
	# Les pages changent bien de côté, dans un sens puis dans l'autre.
	game.flip_archive(1)
	game.reader.book.settle()
	check(game.reader.shown[0].ink==game.reader.book.faces[0].get_shader_parameter("ink"),"La page de gauche est posée après la feuille")
	game.flip_archive(-1)
	game.reader.book.settle()
	check(game.reader.shown[1].ink==game.reader.book.faces[1].get_shader_parameter("ink"),"La page de droite est posée au retour")
	for i in 7: game.flip_archive(1) # Plus vite que la feuille ne tombe.
	check(game.archive_page==14,"On peut feuilleter vite")
	var book=game.reader.book
	check(book.flights.size()==7,"Chaque feuille vole à son tour (%d)" % book.flights.size())
	for i in 40: book.step(.02)
	check(range(book.flights.size()-1).all(func(k): return book.flights[k].x>=book.flights[k+1].x),"Les feuilles ne se croisent pas")
	game.flip_archive(-1) # On change d'avis : la dernière feuille revient sur ses pas.
	check(book.flights.size()<=7 and game.archive_page==12,"Une feuille en l'air fait demi-tour")
	for i in 300: book.step(.02)
	check(book.flights.is_empty(),"Toutes les feuilles se posent")
	for side in 2: check(book.open[side].ink==game.reader.shown[side].ink,"La page %d est la bonne" % side)
	game.close_dialog()
	check(game.space.visible and game.dialog=="","L'Arche revient en fermant le livre")
	# ---- Une page retrouve son encre ----
	s.credited[4]="1"
	check(game.returned_pages()>0,"Une page est revenue")
	game.atlas()
	var shown:Array=game.book_spread().filter(func(spec): return spec.get("mode","")=="" and str(spec.key).begins_with("chronique:"))
	check(game.archive_chapter==0 and not shown.is_empty(),"Le livre s'ouvre à la page revenue")
	check(game.returned_pages()==0,"Elle n'est signalée qu'une fois")
	game.close_dialog()
	s.atlas.append("Débris")
	game.read_entry("Débris")
	check(Atlas.CHAPTERS[game.archive_chapter]=="Astres","Une page précise s'ouvre dans son chapitre")
	game.close_dialog()
	# ---- La fin ----
	for kind in 18: s.credited[kind]="12"
	var last:Dictionary=Chronicle.PAGES[-1]
	check(last.need[0]=="fin","La dernière page se mérite")
	DirAccess.remove_absolute(SAVE)
	print("Le livre raconte %d pages" % ids.size() if failures==0 else "%d échecs" % failures)
	quit(1 if failures else 0)
