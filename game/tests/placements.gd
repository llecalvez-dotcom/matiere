extends SceneTree
## Rien ne flotte, ne traverse un mur ou un voisin, ni ne dépasse de ce qui le porte.
## Les pièces visibles sont découpées en petits cubes de deux centimètres.
const CELL:=.02
var failures:=0
var game
var shell

func _initialize(): run.call_deferred()

func check(ok:bool,text:String):
	if ok: return
	failures+=1
	print("ÉCHEC : ",text)

func run():
	game=load("res://main.tscn").instantiate()
	game.skip_menu=true
	game.save_path="user://placements_test.json"
	root.add_child(game)
	await process_frame
	game.enter_ship()
	game.close_dialog()
	game.set_process(false)
	var s=game.state
	var space=game.space
	shell=space.shell
	for key in ["pole:industry","collector","foundry","archives","automates"]:
		s.researched[key]=true
		s.built[key]=true
	s.solved=[0]
	s.big_bang_discovered=true
	s.level=30
	s.known_collector=30
	for i in 18: s.credited[i]="9"
	game.refresh()
	space.advance_station_animations(9.)
	space.works.step(.1)
	var solids:={}
	for id in space.machines:
		var parts:=pieces(space.machines[id].base)
		walls(space.NAMES[id],parts)
		held(space.NAMES[id],parts)
		borne(space.NAMES[id],space.machines[id].base,parts)
		arm(space.NAMES[id],parts)
		solids[space.NAMES[id]]=merge(parts)
	# Les bancs, bacs à plantes et leviers forment le reste du mobilier.
	var rest:=[]
	for item in space.find_children("*","MeshInstance3D",true,false):
		if inside(item,space.rocks) or inside(item,space.launcher) or not item.is_visible_in_tree() or item.mesh==null: continue
		if space.machines.values().any(func(machine): return inside(item,machine.base)): continue
		var box:AABB=item.global_transform*item.get_aabb()
		if box.size.x<3. and box.size.z<3. and box.size.y<1.2 and absf(box.get_center().x)>1.3: rest.append({"node":item,"cells":cells(item)})
	check(rest.size()>20,"le mobilier est trouvé (%d pièces)" % rest.size())
	solids["LE MOBILIER"]=merge(rest)
	var names:=solids.keys()
	for a in names.size():
		for b in range(a+1,names.size()):
			var shared:=0
			for cell in solids[names[a]]:
				if cell.y*CELL>shell.FLOOR_Y+.05 and solids[names[b]].has(cell): shared+=1
			check(shared<4,"%s traverse %s (%d cubes)" % [names[a],names[b],shared])
	print("%d machines et %d pièces de mobilier contrôlées" % [space.machines.size(),rest.size()])
	print("Objets bien posés" if failures==0 else "%d objets mal posés" % failures)
	quit(1 if failures else 0)

func inside(node:Node,parent:Node)->bool:
	return node==parent or parent.is_ancestor_of(node)

func pieces(base:Node3D)->Array:
	var list:=[]
	for item in base.find_children("*","MeshInstance3D",true,false):
		if item.is_visible_in_tree() and item.mesh!=null and not item is Label3D: list.append({"node":item,"cells":cells(item)})
	return list

func merge(parts:Array)->Dictionary:
	var all:={}
	for part in parts: all.merge(part.cells)
	return all

## Cubes touchés par la surface d'une pièce.
func cells(item:MeshInstance3D)->Dictionary:
	var found:={}
	var place:=item.global_transform
	for surface in item.mesh.get_surface_count():
		var arrays:=item.mesh.surface_get_arrays(surface)
		var points:PackedVector3Array=place*(arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var order=arrays[Mesh.ARRAY_INDEX]
		var count:int=points.size() if order==null or order.is_empty() else order.size()
		for i in range(0,count-2,3):
			var a:Vector3=points[i if order==null or order.is_empty() else order[i]]
			var b:Vector3=points[i+1 if order==null or order.is_empty() else order[i+1]]
			var c:Vector3=points[i+2 if order==null or order.is_empty() else order[i+2]]
			var n:=ceili(maxf(a.distance_to(b),maxf(b.distance_to(c),c.distance_to(a)))/(CELL*.8))
			if n<=1:
				found[Vector3i((a/CELL).floor())]=true
				found[Vector3i((b/CELL).floor())]=true
				found[Vector3i((c/CELL).floor())]=true
				continue
			for u in n+1:
				for v in n+1-u: found[Vector3i(((a+(b-a)*u/n+(c-a)*v/n)/CELL).floor())]=true
	return found

func walls(name:String,parts:Array):
	var worst:=-1.
	var low:=1.
	for part in parts:
		for cell in part.cells:
			var p:=(Vector3(cell)+Vector3.ONE*.5)*CELL
			low=minf(low,p.y-shell.FLOOR_Y)
			var over:float=absf(p.z)-shell.half_width(p.y) if absf(p.x)<1. else Vector2(p.x-signf(p.x)*shell.POLE_X,p.z).length()-shell.wall_radius(p.y)
			worst=maxf(worst,over)
	check(worst<0.,"%s entre dans la paroi de %.0f cm" % [name,worst*100.])
	check(low>-.05 and low<.03,"%s ne repose pas sur le sol (%.1f cm)" % [name,low*100.])

## Chaque pièce touche une voisine, de proche en proche jusqu'au pied. Seules flottent
## celles qui représentent la matière, prises dans une sphère de verre.
func held(name:String,parts:Array):
	var solid:=parts.filter(func(part): return not part.cells.is_empty())
	var near:={} # cube → pièces
	for i in solid.size():
		for cell in solid[i].cells:
			if not near.has(cell): near[cell]=[]
			near[cell].append(i)
	var foot:=0
	for i in solid.size():
		if low_of(solid[i])<low_of(solid[foot]): foot=i
	var reached:={foot:true}
	var queue:=[foot]
	while not queue.is_empty():
		var i:int=queue.pop_back()
		for cell in solid[i].cells:
			for x in range(-1,2):
				for y in range(-1,2):
					for z in range(-1,2):
						for j in near.get(cell+Vector3i(x,y,z),[]):
							if not reached.has(j):
								reached[j]=true
								queue.append(j)
	for i in solid.size():
		var node:MeshInstance3D=solid[i].node
		if reached.has(i) or name==game.space.NAMES[0] and inside(node,game.space.core): continue
		check(false,"%s : une pièce flotte en %s" % [name,(node.global_transform*node.get_aabb()).get_center().snappedf(.01)])

## Le bras du pupitre va jusqu'au corps de la machine.
func arm(name:String,parts:Array):
	var arms:=parts.filter(func(part): return part.node.name=="Bras")
	if arms.is_empty(): return
	var desk:Node=arms[0].node.get_parent()
	var body:=merge(parts.filter(func(part): return not inside(part.node,desk)))
	var end:Vector3=arms[0].node.global_transform*(Vector3.FORWARD*arms[0].node.get_aabb().size.z*.5)
	var touching:bool=arms[0].cells.keys().any(func(cell): return body.has(cell) and (Vector3(cell)*CELL).distance_to(end)<arms[0].node.get_aabb().size.z*.6)
	check(touching,"%s : le bras du pupitre s'arrête dans le vide" % name)

func low_of(part:Dictionary)->int:
	var low:=99999
	for cell in part.cells: low=mini(low,cell.y)
	return low

## Rien ne déborde du plateau ou du socle qui le porte. Les pieds, eux, sont
## volontairement plus étroits que leur table.
func borne(name:String,base:Node3D,parts:Array):
	var flat:=[]
	for part in parts:
		var node:MeshInstance3D=part.node
		if node.has_meta("matter") or inside(node,game.space.works.book): continue
		flat.append((base.global_transform.affine_inverse()*node.global_transform)*node.get_aabb())
	for on in flat:
		if on.size.x<.3 or on.size.y<.05: continue
		for under in flat:
			if under==on or under.size.x<1. or under.size.y<.05 or under.position.y<shell.FLOOR_Y+.03 and under.size.y<.10 or absf(under.end.y-on.position.y)>.05 or under.end.y>=on.end.y: continue
			var over:=maxf(under.position.x-on.position.x,on.end.x-under.end.x)
			check(over<.005,"%s : une pièce dépasse de %.0f cm de son support (%s sur %s)" % [name,over*100.,on,under])
