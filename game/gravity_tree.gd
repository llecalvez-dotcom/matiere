extends RefCounted

# Barnes & Hut, Nature 324 (1986), doi:10.1038/324446a0.
# Positions and radii are in metres, mass in kilograms. Leaves are evaluated
# exactly with Plummer softening; distant cells use their mass centroid.
const G=6.67430e-11
const THETA=.55
const LEAF_SIZE=6
var root:Dictionary={}
var samples:Dictionary={}
var source_count:=0

func rebuild(sources:Array):
	samples.clear()
	for source in sources: samples[source.id]=source.position
	source_count=sources.size()
	root=make_node(sources,0) if not sources.is_empty() else {}

func make_node(sources:Array,depth:int)->Dictionary:
	var minimum:Vector3=sources[0].position
	var maximum:Vector3=minimum
	var center:=Vector3.ZERO
	var mass:=0.
	var softening:=0.
	for source in sources:
		var position:Vector3=source.position
		minimum=minimum.min(position)
		maximum=maximum.max(position)
		mass+=float(source.mass)
		center=center.lerp(position,float(source.mass)/mass)
		softening=maxf(softening,float(source.softening))
	var extent:Vector3=maximum-minimum
	var width:=maxf(extent.x,maxf(extent.y,extent.z))
	var node:Dictionary={"center":center,"mass":mass,"softening":softening,"minimum":minimum,"maximum":maximum,"width":width,"children":[],"sources":[]}
	if sources.size()<=LEAF_SIZE or depth>=48 or width<=.001:
		node.sources=sources
		return node
	var middle:Vector3=minimum+extent*.5
	var groups:Array=[[],[],[],[],[],[],[],[]]
	for source in sources:
		var p:Vector3=source.position
		var octant:=int(p.x>middle.x)+2*int(p.y>middle.y)+4*int(p.z>middle.z)
		groups[octant].append(source)
	for group in groups:
		if not group.is_empty(): node.children.append(make_node(group,depth+1))
	return node

func contains(node:Dictionary,position:Vector3)->bool:
	var a:Vector3=node.minimum
	var b:Vector3=node.maximum
	return position.x>=a.x and position.x<=b.x and position.y>=a.y and position.y<=b.y and position.z>=a.z and position.z<=b.z

static func distance(a:Vector3,b:Vector3)->float:
	var delta:=a-b
	return sqrt(float(delta.x)*delta.x+float(delta.y)*delta.y+float(delta.z)*delta.z)

static func field(position:Vector3,source_position:Vector3,mass:float,softening:float)->Vector3:
	var delta:Vector3=source_position-position
	# Calculate squared length in scalar doubles to support astronomical scales.
	var distance2:=float(delta.x)*delta.x+float(delta.y)*delta.y+float(delta.z)*delta.z+softening*softening
	if distance2<=0.: return Vector3.ZERO
	return delta*(G*mass/(distance2*sqrt(distance2)))

static func sphere_field(position:Vector3,source_position:Vector3,mass:float,radius:float)->Vector3:
	var delta:Vector3=source_position-position
	var distance2:=float(delta.x)*delta.x+float(delta.y)*delta.y+float(delta.z)*delta.z
	var denominator:=pow(maxf(radius,sqrt(distance2)),3.)
	return delta*(G*mass/denominator) if denominator>0. else Vector3.ZERO

func acceleration(position:Vector3,exclude:int=-1,exclude_parent:int=-1)->Vector3:
	if root.is_empty(): return Vector3.ZERO
	return traverse(root,position,exclude,exclude_parent)

func traverse(node:Dictionary,position:Vector3,exclude:int,exclude_parent:int)->Vector3:
	if node.children.is_empty():
		var total:=Vector3.ZERO
		for source in node.sources:
			if source.id!=exclude and source.id!=exclude_parent:
				total+=field(position,source.position,source.mass,source.softening) if source.get("diffuse",false) else sphere_field(position,source.position,source.mass,source.softening)
		return total
	var separation:float=distance(position,node.center)
	var excluded:bool=(samples.has(exclude) and contains(node,samples[exclude])) or (samples.has(exclude_parent) and contains(node,samples[exclude_parent]))
	if not excluded and separation>0. and node.width/separation<THETA and node.softening<separation*.5:
		return field(position,node.center,node.mass,node.softening)
	var total:=Vector3.ZERO
	for child in node.children: total+=traverse(child,position,exclude,exclude_parent)
	return total
