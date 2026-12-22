extends SceneTree
## Montre une nouveauté sans attendre, sur une copie effacée à la fermeture.
## La vraie partie est seulement lue.
## godot --path game --script res://tests/nouveautes.gd -- danger
## godot --path game --script res://tests/nouveautes.gd -- bigbang
const PLAYER="user://arche-19.json"
const COPY="user://test-nouveautes.json"
var game
var show:="danger"
var wait:=6.
var turn:=0

func _initialize():
	for argument in OS.get_cmdline_user_args(): if argument in ["danger","bigbang"]: show=argument
	start.call_deferred()

func start():
	clean()
	if FileAccess.file_exists(PLAYER): DirAccess.copy_absolute(PLAYER,COPY)
	game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path=COPY
	game.background_save=true
	root.add_child(game)
	await process_frame
	var state=game.state
	state.challenge.clear()
	state.sealed=0.
	state.puzzle_wait=9e9
	state.arrived=true
	if not state.solved.has(0): state.solved.append(0)
	if game.intro: game.enter_ship()
	game.close_dialog()
	game.science_queue.clear()
	for kind in 3: if state.bodies[kind]=="0": state.record_launch(kind,"20")
	game.refresh()
	if show=="bigbang":
		state.construction=-1
		state.big_bang_discovered=true
		if state.gain()<5: state.cycle_value=state.threshold()+"0"
		await create_timer(3.).timeout
		game.reset_universe()

func _process(delta:float)->bool:
	if game==null or show!="danger" or game.threats==null: return false
	if game.threats.busy() or not game.threats.calm() or game.threats.breaches.size()>=3: return false
	wait-=delta
	if wait<=0.:
		wait=14.
		game.threats.begin(turn%3)
		print("Danger : ",game.threats.title())
		turn+=1
	return false

func _finalize(): clean()

func clean():
	for tail in ["",".secours",".tmp"]:
		if FileAccess.file_exists(COPY+tail): DirAccess.remove_absolute(COPY+tail)
