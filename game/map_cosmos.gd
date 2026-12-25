extends RefCounted
## Les grandes structures de la carte : bras spiraux d'une galaxie, puis filaments et
## amas de la toile cosmique. Elles naissent avec les envois (`ripe`, de 0 à 1) et les
## vrais astres du joueur s'y rangent. Un grain de cette poussière n'est pas un astre :
## il montre la foule que chaque point représente.
const PHASE:=.9
const TWIST:=4.3         # Angle parcouru par un bras, du centre au bord.
const GALAXY:=24000
const WEB:=44000
const NODES:=84
const GAP:=.60           # Rayon intérieur de la toile, dans son dessin d'origine.
const WARM:=Color("f5d6a4")
const PALE:=Color("e6e4e2")
const BLUSH:=Color("e79a92")
const MAUVE:=Color("b7a3c6")
const GOLD:=Color("f6d09a")
static var task:=-1
static var cloud:Array=[]   # Surfaces prêtes pour ArrayMesh.
static var knots:Array=[]   # Amas de la toile : [part du rayon, angle, hauteur].

## Le calcul prend un dixième de seconde : il se fait à part, pendant le chargement.
static func begin():
	if task<0 and cloud.is_empty(): task=WorkerThreadPool.add_task(make)

static func surface()->Array:
	if task>=0:
		WorkerThreadPool.wait_for_task_completion(task)
		task=-1
	if cloud.is_empty(): make()
	return cloud

## Angle du bras principal à la part `u` du rayon de la galaxie.
static func arm(u:float)->float:
	return PHASE+TWIST*log(1.+3.*maxf(0.,u))/log(4.)

static func make():
	var dice:=RandomNumberGenerator.new()
	dice.seed=20261223
	var places:=PackedVector3Array() # part du rayon, hauteur, angle
	var tones:=PackedColorArray()
	var marks:=PackedVector2Array()  # structure (0 galaxie, 1 toile) + taille, rang d'apparition
	places.resize(GALAXY+WEB)
	tones.resize(GALAXY+WEB)
	marks.resize(GALAXY+WEB)
	for i in GALAXY:
		var u:=pow(dice.randf(),.80)
		var side:=dice.randf()
		var angle:=dice.randf()*TAU
		var inside:=side<.84
		if inside:
			# Deux grands bras, deux plus pâles.
			var branch:=(0. if side<.34 else PI) if side<.68 else (PI*.5 if side<.76 else PI*1.5)
			angle=arm(u)+branch+dice.randfn()*(.15+.10*(1.-u))
		var tone:=WARM.lerp(PALE,smoothstep(.05,.75,u))
		if inside and dice.randf()<.07: tone=BLUSH
		places[i]=Vector3(u,dice.randfn()*.016*(1.6-u),angle)
		tones[i]=tone*(.45+.55*dice.randf())
		marks[i]=Vector2(.35+.55*pow(dice.randf(),5.) if dice.randf()<.985 else .95,dice.randf())
	# Amas : les plus écartés possible, puis reliés à leurs voisins.
	var dots:=PackedVector3Array()
	for i in NODES:
		var best:=Vector3.ZERO
		var gap:=-1.
		for turn in 9:
			var r:=sqrt(lerpf(GAP*GAP,1.,dice.randf()))
			var a:=dice.randf()*TAU
			var spot:=Vector3(cos(a)*r,dice.randf_range(-.16,.16),sin(a)*r)
			var near:=9.
			for other in dots: near=minf(near,other.distance_to(spot))
			if near>gap:
				gap=near
				best=spot
		dots.append(best)
	var threads:Array=[]
	var length:=0.
	for i in NODES:
		var around:Array=[]
		for j in NODES: if j!=i: around.append([dots[i].distance_to(dots[j]),j])
		around.sort_custom(func(a,b): return a[0]<b[0])
		for k in 4:
			var j:int=around[k][1]
			if j<i and dots[j].distance_to(dots[i])<around[2][0]*1.2: continue
			var bend:Vector3=Vector3(dice.randfn(),dice.randfn()*.5,dice.randfn())*around[k][0]*.13
			threads.append([dots[i],(dots[i]+dots[j])*.5+bend,dots[j],around[k][0]])
			length+=around[k][0]
	knots=[]
	for dot in dots: knots.append([clampf((Vector2(dot.x,dot.z).length()-GAP)/(1.-GAP),0.,1.),atan2(dot.z,dot.x),dot.y])
	var at:=GALAXY
	var filament:=int(WEB*.80)
	var laid:=0
	for n in threads.size():
		var row:Array=threads[n]
		var count:int=int(filament*row[3]/length) if n<threads.size()-1 else filament-laid
		laid+=count
		for i in count:
			var t:=dice.randf()
			var spot:Vector3=row[0].lerp(row[1],t).lerp(row[1].lerp(row[2],t),t)
			var loose:=.007+.012*sin(PI*t)
			spot+=Vector3(dice.randfn(),dice.randfn(),dice.randfn())*loose*(1. if dice.randf()<.8 else 2.6)
			# Un grain sur trente est une lueur large : le filament se lit d'un seul tenant.
			var glow:=dice.randf()<.033
			var tone:Color=MAUVE.lerp(GOLD,.65*pow(absf(t*2.-1.),3.))
			lay(places,tones,marks,at,spot,tone*(.8 if glow else .65+.55*dice.randf()),.99 if glow else .32+.5*pow(dice.randf(),4.),dice.randf())
			at+=1
	while at<GALAXY+WEB:
		# Chaque amas est dense au centre ; un grain sur quarante en est le halo.
		var heart:Vector3=dots[int(pow(dice.randf(),1.5)*NODES)]
		var wide:=absf(dice.randfn())*.020
		var way:=Vector3(dice.randfn(),dice.randfn(),dice.randfn()).normalized()
		var halo:=dice.randf()<.025
		lay(places,tones,marks,at,heart+way*wide*(.3 if halo else 1.),(GOLD if not halo else GOLD*.5)*(.55+.45*dice.randf()),.99 if halo else .35+.45*pow(dice.randf(),3.),dice.randf())
		at+=1
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=places
	arrays[Mesh.ARRAY_COLOR]=tones
	arrays[Mesh.ARRAY_TEX_UV]=marks
	cloud=arrays

static func lay(places:PackedVector3Array,tones:PackedColorArray,marks:PackedVector2Array,i:int,spot:Vector3,tone:Color,size:float,rank:float):
	places[i]=Vector3((Vector2(spot.x,spot.z).length()-GAP)/(1.-GAP),spot.y,atan2(spot.z,spot.x))
	tones[i]=tone
	marks[i]=Vector2(1.+size,rank)

## Range un astre dans la structure de sa famille. Seule sa direction change : sa
## distance à l'Arche reste exacte. `way` : direction ; `u` : part du rayon.
static func settle(way:Vector3,kind:int,u:float,pull:float)->Vector3:
	if pull<=0.: return way
	var angle:=atan2(way.z,way.x)
	var flat:=Vector2(way.x,way.z).length()
	if kind<16:
		var off:=wrapf((angle-arm(u))*2.,-PI,PI)*.5
		angle-=off*.68*pull
		return Vector3(cos(angle)*flat,way.y*lerpf(1.,.35,pull),sin(angle)*flat)
	var best:Array=[]
	var least:=INF
	for knot in knots:
		var gap:float=pow((knot[0]-u)*2.2,2.)+pow(wrapf(knot[1]-angle,-PI,PI),2.)
		if gap<least:
			least=gap
			best=knot
	if best.is_empty(): return way
	angle+=wrapf(best[1]-angle,-PI,PI)*.78*pull
	var tall:float=best[2]/maxf(.2,lerpf(GAP,1.,best[0]))
	return Vector3(cos(angle),lerpf(way.y/maxf(.05,flat),tall,.8*pull),sin(angle))
