extends SceneTree

const C=preload("res://campaign.gd")

func _initialize():
	run.call_deferred()

func run():
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Pass the path of a save to inspect; the file will be read only.")
		quit(1)
		return
	var state=load("res://economy.gd").new()
	state.load_game(args[0])
	var rocks=preload("res://rocks.gd").new()
	root.add_child(rocks)
	if state.visual_layout is Array: rocks.restore_layout(state.visual_layout)
	for kind in state.bodies.size():
		var represented:="0"
		for entry in rocks.objects:
			if entry.kind==kind: represented=C.plus(represented,entry.quantity)
		if C.less(represented,state.bodies[kind]):
			for quantity in C.salvo_quantities(C.plus(state.bodies[kind],represented,-1),5):
				rocks.launch(kind,false,quantity)
	rocks.expand_populations(24000)
	var counts:Array=[]
	counts.resize(C.NAMES.size())
	counts.fill("0")
	var sectors:=[0,0,0,0,0,0,0,0]
	for entry in rocks.objects:
		counts[entry.kind]=C.plus(counts[entry.kind],entry.quantity)
		var d:Vector3=entry.direction
		sectors[int(d.x>0.)+2*int(d.y>0.)+4*int(d.z>0.)]+=1
	assert(counts==state.bodies)
	print("Migration : ",state.cycle_count," objets exacts, ",rocks.objects.size()," positions, secteurs ",sectors)
	quit()
