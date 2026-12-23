extends SceneTree
## Coque : aucune fuite aux jonctions, passage dégagé, vitres devant le vide.
## godot --headless --path game --script res://tests/hull_joints.gd
const SAVE="user://test-hull-joints.json"
var solids:Array=[]

func _initialize(): run.call_deferred()

func gather(node:Node):
	for child in node.get_children():
		if child is MeshInstance3D and child.is_visible_in_tree():
			solids.append([child.global_transform.affine_inverse(),child.mesh.generate_triangle_mesh(),child.name])
		gather(child)

func collect(shell:Node3D):
	solids.clear()
	gather(shell)

func hits(from:Vector3,to:Vector3)->Array:
	var found:Array=[]
	for item in solids:
		var result:Dictionary=item[1].intersect_segment(item[0]*from,item[0]*to)
		if not result.is_empty(): found.append(item[2])
	return found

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
	game.state.known_collector=1
	var space=game.space
	var shell=space.shell
	# Porte fermée : le passage est coupé et l'autre pôle reste absent.
	game.refresh()
	assert(space.gate.visible and not space.industry_shell.visible)
	collect(shell)
	assert(not hits(space.POLE_HOME,Vector3(1.2,0,0)).is_empty())
	assert(not space.can_stand(Vector3(.6,0,0)) and space.can_stand(Vector3(.3,0,0)))
	var random:=RandomNumberGenerator.new()
	random.seed=5
	var leaks:=0
	for i in 2500:
		var direction:=Vector3(random.randfn(),random.randfn(),random.randfn()).normalized()
		for origin in [space.POLE_HOME,Vector3(-2.2,0,0),Vector3(-1.,.2,.3)]:
			if hits(origin,origin+direction*14.).is_empty(): leaks+=1
	assert(leaks==0,"Fuites, porte fermée : %d" % leaks)
	# Porte ouverte : le passage est libre et la coque reste étanche partout.
	game.state.researched["pole:industry"]=true
	game.refresh()
	assert(not space.gate.visible and space.industry_shell.visible)
	collect(shell)
	for y in [-1.42,-1.2,-.6,0.,.6,1.1,1.28]:
		for z in [-.5,-.25,0.,.25,.5]:
			var blocked:=hits(Vector3(-3.4,y,z),Vector3(3.4,y,z))
			assert(blocked.is_empty(),"Passage gêné à %s, %s : %s" % [y,z,blocked])
	for i in 2500:
		var direction:=Vector3(random.randfn(),random.randfn(),random.randfn()).normalized()
		for origin in [space.POLE_HOME,space.POLE_INDUSTRY,Vector3(-1.1,0,0),Vector3(1.1,.1,-.3),Vector3(0,.2,0)]:
			if hits(origin,origin+direction*14.).is_empty(): leaks+=1
	assert(leaks==0,"Fuites, porte ouverte : %d" % leaks)
	# La plinthe rejoint la collerette, dont les pieds s'enfoncent dans le plancher.
	for side in [-1.,1.]:
		for way in [-1.,1.]:
			for k in 40:
				var turn:float=way*lerpf(.336,.50,k/39.)
				var at:=Vector3(side*(4.35-cos(turn)*2.965),0.,sin(turn)*2.965)
				var above:Array=[]
				for step in [-.012,0.,.012]: above+=hits(at+Vector3(side*step,-1.30,0.),at+Vector3(side*step,-1.488,0.))
				assert(not above.is_empty(),"Trou au pied de la collerette, côté %s, angle %.3f" % [side,turn])
	# Le plafond du corridor garde ses distances avec les lampes : au-delà, il brûle.
	for child in space.get_children()+shell.get_children():
		if child is OmniLight3D and absf(child.position.x)<1. and child.light_energy>.1: assert(child.position.y<.9)
	# Devant la baie, seul le verre sépare le joueur de l'espace.
	for angle in [-30.,-12.,0.,14.,30.]:
		var direction:=Basis(Vector3.UP,deg_to_rad(angle))*Vector3.FORWARD
		for pole in [space.POLE_HOME,space.POLE_INDUSTRY]:
			assert(hits(pole,pole+direction*8.)==[&"PanoramicWindow"])
	assert(hits(Vector3.ZERO,Vector3(0,0,4.))==[&"CorridorWindowSouth"])
	print("Coque validée : jonctions étanches, passage libre, vitres seules devant la baie.")
	game.queue_free()
	await process_frame
	if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(SAVE)
	quit()
