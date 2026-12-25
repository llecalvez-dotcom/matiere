extends SceneTree
## Les 82 expériences : règles, optimums, gestes à la souris, récompenses et reprise.
## Avec --photos <dossier> : une image de chaque paillasse, réponse posée à moitié puis juste.

const SAVE="user://test-experiments.json"
const R=preload("res://research.gd")
const Lab=preload("res://experiments.gd")
const Atlas=preload("res://atlas_data.gd")
# Valeurs optimales du cahier de conception (design/puzzles.json).
const EXPECTED:={"E12":-5.,"E15":7.,"E16":37.,"E32":21.,"E39":-8.,"E43":-2.,"E44":7.,"E47":31.,"E56":-12.,"E59":-3.,"E63":29.,"E64":-13.,"E72":47.}
var game

func _initialize():
	run.call_deferred()

func click(at:Vector2):
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=at
		event.global_position=at
		event.pressed=pressed
		root.push_input(event,true)

func drag(from:Vector2,to:Vector2):
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=from
	event.global_position=from
	event.pressed=true
	root.push_input(event,true)
	var move:=InputEventMouseMotion.new()
	move.position=to
	move.global_position=to
	move.relative=to-from
	move.button_mask=MOUSE_BUTTON_MASK_LEFT
	root.push_input(move,true)
	event=event.duplicate()
	event.position=to
	event.global_position=to
	event.pressed=false
	root.push_input(event,true)

func bench()->Control:
	for node in game.overlay.find_children("*","Control",true,false):
		if node.get_script()==preload("res://experiment_view.gd"): return node
	return null

# Donne la bonne réponse avec les mêmes gestes que le joueur.
func play(item:Dictionary,view:Control,goal:Array):
	var spot:=func(action,index)->Vector2: return view.global_position+view.spot_center(action,index)
	match item.kind:
		"choix":
			click(spot.call("choix",goal[0]))
			click(spot.call("preuve",goal[1]))
		"ordre":
			for index in goal: click(spot.call("placer",index))
		"lier":
			for i in goal.size():
				if i%2==0: drag(spot.call("gauche",i),spot.call("droite",goal[i]))
				else:
					click(spot.call("gauche",i))
					click(spot.call("droite",goal[i]))
		"lot":
			for i in goal.size():
				for n in goal[i]: click(spot.call("lot",i))
		"bacs":
			for i in goal.size():
				if goal[i]<0: continue
				if i%2==0: drag(spot.call("bloc",i),spot.call("bac",goal[i]))
				else:
					for n in goal[i]+1: click(spot.call("bloc",i))
		"reglage":
			for i in goal.size():
				var values:=Lab.dial_values(item.dials[i])
				var target:=0
				for j in values.size():
					if absf(float(values[j])-float(goal[i]))<.0006: target=j
				while view.dial_index(i)<target: click(spot.call("plus",i))
				while view.dial_index(i)>target: click(spot.call("moins",i))
		"reseau":
			for i in goal.size():
				for n in goal[i]: click(spot.call("lien",i))

func run():
	var args:=OS.get_cmdline_user_args()
	var photos:=args[args.find("--photos")+1] if args.has("--photos") else ""
	assert(R.NAMES.size()==82 and R.SEQUENCE.size()==82)
	var titles:={}
	for i in 82:
		assert(not titles.has(R.NAMES[i]))
		titles[R.NAMES[i]]=true
		assert(R.valid(i,R.solution(i)))
	for i in range(1,82): assert(R.LEVELS[R.SEQUENCE[i]]>=R.LEVELS[R.SEQUENCE[i-1]])
	var kinds:={}
	for item in Lab.LIST:
		kinds[item.kind]=int(kinds.get(item.kind,0))+1
		assert(not Lab.valid(item,Lab.blank(item)) and Lab.advice(item,Lab.blank(item))!="")
		if EXPECTED.has(item.code): assert(is_equal_approx(Lab.best(item),EXPECTED[item.code]))
		if item.kind=="choix":
			# Neuf combinaisons au moins, et aucune erreur ne dit laquelle des deux réponses est fausse.
			assert(item.options.size()*item.proofs.size()>=9 and item.solution[1]<item.proofs.size())
			var said:={}
			for a in item.options.size(): for b in item.proofs.size():
				if Lab.valid(item,[a,b]): assert([a,b]==item.solution)
				else: said[Lab.advice(item,[a,b])]=true
			assert(said.size()==1)
		if item.kind=="reglage":
			for i in item.dials.size(): assert(Lab.dial_values(item.dials[i]).any(func(v): return absf(float(v)-float(item.solution[i]))<.0006))
		if item.kind=="lier":
			var seen:Array=item.solution.duplicate()
			seen.sort()
			assert(seen==range(item.right.size()) and item.left.size()==item.right.size())
	# Quelques résultats refaits à partir des formules, sans passer par la solution écrite.
	var by_code:={}
	for item in Lab.LIST: by_code[item.code]=item
	assert(by_code.E31.masses[0][1]*by_code.E31.solution[0]==by_code.E31.masses[1][1]*(8-by_code.E31.solution[0]))
	var moment:=0.
	for body in by_code.E49.masses: moment+=body[0]*body[1]
	assert(moment/4.==by_code.E49.solution[0])
	for i in 3:
		assert(absf(by_code.E60.reference*(1.+by_code.E60.solution[i])-by_code.E60.seen[i])<.001)
		assert(by_code.E69.distances[i]*70==by_code.E69.solution[i] and by_code.E54.radii[i]*4==by_code.E54.solution[i])
	assert(27*27==pow(by_code.E21.solution[0],3))
	for i in 2: assert(100/pow(by_code.E19.distances[i+1],2)==by_code.E19.solution[i])
	# Le premier atome : chaque erreur reçoit un conseil qui parle d'elle, jamais le même pour toutes.
	var advices:={}
	for p in 4: for n in 4: for e in 4:
		assert(R.atom_state([p,n,e])!="")
		if [p,n,e]!=[1,0,1]: advices[R.atom_advice([p,n,e])]=true
	assert(advices.size()==6 and R.atom_state([1,0,1]).ends_with("neutre") and R.atom_state([0,0,1]).ends_with("−1"))
	var day:int=by_code.E24.solution[2]
	for earlier in range(1,day+1):
		var aligned:=earlier%6==0 and earlier%12==0 and earlier%18==0
		assert(aligned==(earlier==day))
	assert(4+3+8-1-2-1+.5==by_code.E71.solution[0])
	# Une légende de l'Atlas tient sous son image.
	var page:=preload("res://interface.gd").new()
	for kind in range(7,11): for phase in range(1,4):
		var legend:String=Atlas.entry(Atlas.Stellar.discovery(kind,phase)).caption
		assert(page.regular.get_string_size(legend,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x<=503.)
	page.free()
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=SAVE
	root.add_child(game)
	await process_frame
	game.enter_ship()
	assert(game.dialog=="lab" and game.puzzle==0 and game.status.text=="Commence par le noyau.")
	game.adjust(0,1)
	game.validate_puzzle()
	assert(not game.state.solved.has(0) and game.status.text==R.atom_advice([1,0,0]))
	game.state.solved=[0]
	game.state.sound=false
	game.close_dialog()
	game.state.level=35
	game.state.puzzle_wait=600.
	game.refresh()
	var auto_before:float=game.state.bonus()
	var click_before:float=game.state.click_amount()
	var only:=args.slice(args.find("--photos")+2) if photos!="" else PackedStringArray()
	for i in range(R.FIRST_SET,82):
		var item:=R.experiment(i)
		game.open_puzzle(i)
		await process_frame
		var view:=bench()
		assert(view!=null and game.dialog=="lab")
		for spot in view.spots: assert(Rect2(-1,-1,942,554 if item.kind=="choix" else 492).encloses(spot[0]))
		for node in view.get_parent().find_children("*","Label",true,false):
			if node.autowrap_mode!=TextServer.AUTOWRAP_OFF: assert(game.text_height(node.text,node.size.x,19)<=node.size.y+9.)
		game.validate_puzzle()
		assert(not game.state.solved.has(i) and game.status.text!="")
		# Un conseil tient sur sa ligne : l'indice, puis l'avis donné à une réponse vide.
		for line in [item.hint,game.status.text]: assert(game.regular.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x<=940.)
		play(item,view,R.solution(i))
		assert(R.valid(i,game.drafts[i]))
		# Quitter puis revenir : la réponse posée est toujours là.
		game.close_dialog()
		game.open_puzzle(i)
		assert(not game.state.solved.has(i) and R.valid(i,bench().answer))
		if photos!="" and (only.is_empty() or only.has(item.code)):
			game.status.text=""
			for k in 40: await process_frame
			await RenderingServer.frame_post_draw
			var picture:=root.get_texture().get_image()
			picture.save_png("%s/%s.png" % [photos,item.code])
		game.validate_puzzle()
		assert(game.state.solved.has(i))
		assert(Atlas.entry(R.NAMES[i]).type=="EXPÉRIENCE")
		game.close_dialog()
	assert(game.state.bonus()>auto_before and game.state.click_amount()>click_before)
	# Une seule invitation à la fois, jamais de catalogue : les suivantes attendent leur tour.
	game.state.solved=[0]
	game.state.offered=[]
	game.state.level=4
	var offered:={}
	while true:
		var next:int=game.next_puzzle()
		if offered.has(next): break
		offered[next]=true
		assert(R.LEVELS[next]<=4)
		game.state.offered.append(next)
	assert(offered.size()==9)
	# Une énigme reportée revient après la suivante, sans attendre la fin de toutes les autres.
	game.state.offered=[]
	var first:int=game.next_puzzle()
	game.offer_puzzle(first)
	game.close_dialog()
	var second:int=game.next_puzzle()
	assert(second!=first)
	game.offer_puzzle(second)
	game.close_dialog()
	assert(game.next_puzzle()==first)
	game.offer_puzzle(first)
	game.close_dialog()
	assert(not [first,second].has(game.next_puzzle()))
	game.state.solved=[0,18,81]
	game.save(true)
	var copy=load("res://economy.gd").new()
	copy.load_game(SAVE)
	assert(copy.solved.has(81) and is_equal_approx(copy.bonus(),game.state.bonus()))
	assert(copy.offered==[second,first] and copy.puzzle_wait>0.)
	DirAccess.remove_absolute(SAVE)
	print("OK : 82 expériences, sept façons de jouer ",kinds)
	quit()
