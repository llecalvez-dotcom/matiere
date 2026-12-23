extends RefCounted

# Barnes & Hut, Nature 324 (1986), doi:10.1038/324446a0.
# Positions and radii are in metres, mass in kilograms. Leaves are evaluated
# exactly with Plummer softening; distant cells use their mass centroid.
const G=6.67430e-11
const THETA=.55
const LEAF_SIZE=6
var samples:Dictionary={}
var source_count:=0
# Les cellules sont rangées dans l'ordre du parcours. `after` donne la cellule à
# lire quand on ne descend pas dans celle-ci : ni récursion, ni dictionnaire.
var centers:=PackedVector3Array()
var lows:=PackedVector3Array()
var highs:=PackedVector3Array()
var masses:=PackedFloat64Array()
var softenings:=PackedFloat64Array()
var widths:=PackedFloat64Array()
var after:=PackedInt32Array()
var leaf_from:=PackedInt32Array() # -1 : la cellule a des enfants.
var leaf_to:=PackedInt32Array()
# Sources, feuille après feuille.
var source_ids:=PackedInt64Array()
var source_places:=PackedVector3Array()
var source_masses:=PackedFloat64Array()
var source_softenings:=PackedFloat64Array()
var source_diffuse:=PackedByteArray()

func rebuild(sources:Array):
	samples.clear()
	for list in [centers,lows,highs,masses,softenings,widths,after,leaf_from,leaf_to,source_ids,source_places,source_masses,source_softenings,source_diffuse]: list.clear()
	for source in sources: samples[source.id]=source.position
	source_count=sources.size()
	if not sources.is_empty(): add_cell(sources,0)

func add_cell(sources:Array,depth:int):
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
	var cell:=centers.size()
	centers.append(center)
	lows.append(minimum)
	highs.append(maximum)
	masses.append(mass)
	softenings.append(softening)
	widths.append(width)
	after.append(cell+1)
	leaf_from.append(-1)
	leaf_to.append(-1)
	if sources.size()<=LEAF_SIZE or depth>=48 or width<=.001:
		leaf_from[cell]=source_ids.size()
		for source in sources:
			source_ids.append(source.id)
			source_places.append(source.position)
			source_masses.append(source.mass)
			source_softenings.append(source.softening)
			source_diffuse.append(1 if source.get("diffuse",false) else 0)
		leaf_to[cell]=source_ids.size()
		return
	var middle:Vector3=minimum+extent*.5
	var groups:Array=[[],[],[],[],[],[],[],[]]
	for source in sources:
		var p:Vector3=source.position
		var octant:=int(p.x>middle.x)+2*int(p.y>middle.y)+4*int(p.z>middle.z)
		groups[octant].append(source)
	for group in groups:
		if not group.is_empty(): add_cell(group,depth+1)
	after[cell]=centers.size()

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
	var total:=Vector3.ZERO
	# Une cellule qui contient un corps à ignorer doit être ouverte.
	var first:bool=samples.has(exclude)
	var second:bool=samples.has(exclude_parent)
	var first_at:Vector3=samples[exclude] if first else Vector3.ZERO
	var second_at:Vector3=samples[exclude_parent] if second else Vector3.ZERO
	var cell:=0
	var count:=centers.size()
	while cell<count:
		var from:=leaf_from[cell]
		if from>=0:
			for i in range(from,leaf_to[cell]):
				var id:=source_ids[i]
				if id==exclude or id==exclude_parent: continue
				total+=field(position,source_places[i],source_masses[i],source_softenings[i]) if source_diffuse[i]==1 else sphere_field(position,source_places[i],source_masses[i],source_softenings[i])
			cell=after[cell]
			continue
		var separation:=distance(position,centers[cell])
		if separation>0. and widths[cell]/separation<THETA and softenings[cell]<separation*.5 and not (first and inside(cell,first_at)) and not (second and inside(cell,second_at)):
			total+=field(position,centers[cell],masses[cell],softenings[cell])
			cell=after[cell]
		else: cell+=1
	return total

func inside(cell:int,position:Vector3)->bool:
	var a:=lows[cell]
	var b:=highs[cell]
	return position.x>=a.x and position.x<=b.x and position.y>=a.y and position.y<=b.y and position.z>=a.z and position.z<=b.z
