extends Control
## Planches de la Chronique, dessinées comme des bois gravés puis coloriés à la main.
const INK:=Color("26170d")
const RED:=Color("9a3a24")
const OCHRE:=Color("c08a3e")
const GREEN:=Color("6d7f4f")
const SLATE:=Color("65747a")
const BLUSH:=Color("d9a878")
const PAPER:=Color("ead9b0")
const W:=616.
const H:=318.
var scene:=""
var facts:={}
var random:=RandomNumberGenerator.new()

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	clip_contents=true

func _draw():
	random.seed=hash(scene)
	if has_method("cut_"+scene): call("cut_"+scene)

# ---- Le burin ----

static func star(on:CanvasItem,at:Vector2,r:float,color:Color,rays:=8):
	var points:=PackedVector2Array()
	for i in rays*2: points.append(at+Vector2.from_angle(PI*i/rays-PI*.5)*(r if i%2==0 else r*.40))
	on.draw_colored_polygon(points,color)

static var ribbons:={}
static var tints:={}
static var round_dot:ImageTexture

static func ribbon(n:int)->PackedInt32Array:
	if not ribbons.has(n):
		var order:=PackedInt32Array()
		for i in n-1:
			for k in 3:
				var a:=i*4+k
				order.append_array([a,a+1,a+4,a+1,a+5,a+4])
		ribbons[n]=order
	return ribbons[n]

static func tint(n:int,color:Color)->PackedColorArray:
	var key:=[n,color]
	if not tints.has(key):
		var tones:=PackedColorArray()
		for i in n: tones.append_array([Color(color,0.),color,color,Color(color,0.)])
		tints[key]=tones
	return tints[key]

# Point d'encre, tiré d'une même petite image.
func dot(at:Vector2,r:float,color:Color):
	if round_dot==null:
		var image:=Image.create(48,48,true,Image.FORMAT_RGBA8)
		for y in 48:
			for x in 48: image.set_pixel(x,y,Color(1,1,1,clampf(22.6-Vector2(x-23.5,y-23.5).length(),0.,1.)))
		image.generate_mipmaps()
		round_dot=ImageTexture.create_from_image(image)
	var wide:=r*48./44.
	draw_texture_rect(round_dot,Rect2(at-Vector2.ONE*wide,Vector2.ONE*wide*2.),false,color)

# Trait tenu à la main : il tremble et s'amincit aux deux bouts.
func stroke(path:Array,width:=2.,color:=INK,shake:=.7,taper:=true):
	if path.size()<2: return
	var points:=PackedVector2Array()
	for i in path.size()-1:
		var a:Vector2=path[i]
		var b:Vector2=path[i+1]
		var cuts:=maxi(1,ceili(a.distance_to(b)/9.))
		for k in cuts: points.append(a.lerp(b,float(k)/cuts)+Vector2(random.randf_range(-shake,shake),random.randf_range(-shake,shake)))
	points.append(path[-1])
	# Un seul ruban par trait, aux bords fondus : bien plus rapide que segment par segment.
	var n:=points.size()
	var skin:=PackedVector2Array()
	skin.resize(n*4)
	for i in n:
		var t:=(i+.25)/n
		var half:=maxf(.12,width*(minf(1.,.35+minf(t,1.-t)*7.) if taper else 1.)*.5-.25)
		var p:=points[i]
		var side:=(points[mini(i+1,n-1)]-points[maxi(i-1,0)]).normalized().orthogonal()
		skin[i*4]=p-side*(half+.9)
		skin[i*4+1]=p-side*half
		skin[i*4+2]=p+side*half
		skin[i*4+3]=p+side*(half+.9)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),ribbon(n),skin,tint(n,color))
	if not taper or width>4.:
		for end in [points[0],points[-1]]: dot(end,width*.5,color)

func ring(c:Vector2,r:float,width:=2.,color:=INK,squash:=1.,from:=0.,to:=TAU,shake:=.5):
	var path:=[]
	var n:=maxi(10,ceili(r*absf(to-from)*.12))
	for i in n+1: path.append(c+Vector2(cos(lerpf(from,to,float(i)/n)),sin(lerpf(from,to,float(i)/n))*squash)*r)
	stroke(path,width,color,shake,absf(to-from)<TAU-.01)

func round_shape(c:Vector2,r:float,squash:=1.,n:=48)->PackedVector2Array:
	var out:=PackedVector2Array()
	for i in n: out.append(c+Vector2(cos(TAU*i/n),sin(TAU*i/n)*squash)*r)
	return out

# Lavis posé par-dessus le trait, un peu décalé comme sur les livres coloriés.
func wash(shape:PackedVector2Array,color:Color,strength:=.42):
	if shape.size()>2: draw_colored_polygon(Transform2D(0.,Vector2(1.6,-1.2))*shape,Color(color,strength))

# Hachures parallèles limitées à une forme.
func hatch(shape:PackedVector2Array,angle:=.6,gap:=6.,width:=1.3,color:=INK):
	var turn:=Transform2D(-angle,Vector2.ZERO)
	var back:=Transform2D(angle,Vector2.ZERO)
	var flat:=turn*shape
	var low:=INF
	var high:=-INF
	for p in flat:
		low=minf(low,p.y)
		high=maxf(high,p.y)
	var y:=low+gap*.5
	while y<high:
		var hits:Array[float]=[]
		for i in flat.size():
			var a:=flat[i]
			var b:=flat[(i+1)%flat.size()]
			if (a.y<=y)!=(b.y<=y): hits.append(a.x+(y-a.y)/(b.y-a.y)*(b.x-a.x))
		hits.sort()
		for i in range(0,hits.size()-1,2):
			if hits[i+1]-hits[i]>2.: stroke([back*Vector2(hits[i],y),back*Vector2(hits[i+1],y)],width,color,.35)
		y+=gap*random.randf_range(.88,1.12)

# Sphère : contour, et croissants d'ombre du côté opposé à la lumière.
func ball(c:Vector2,r:float,color:=PAPER,shade:=.75,strength:=.55):
	wash(round_shape(c,r),color,strength)
	var rows:=maxi(3,int(r/7.))
	for k in rows:
		var t:=float(k)/rows
		var span:=lerpf(1.25,.45,t)
		ring(c,r*(1.-t*.62),lerpf(1.9,.8,t),INK,1.,shade-span,shade+span,.3)
	ring(c,r,2.2)

func stars(count:int,area:Rect2,color:=INK,avoid:=Rect2()):
	for i in count:
		var p:=Vector2(random.randf_range(area.position.x,area.end.x),random.randf_range(area.position.y,area.end.y))
		if avoid.has_point(p): continue
		if i%4==0: star(self,p,random.randf_range(4.5,8.),color,6)
		else: dot(p,random.randf_range(.9,1.9),color)

func words(at:Vector2,text:String,size_at:=17,color:=INK,align:=0,width:=-1.):
	var font:Font=preload("folio.gd").slanted
	if font!=null: draw_string(font,at,text,align as HorizontalAlignment,width,size_at,color)

func night(area:Rect2,gap:=5.):
	var y:=area.position.y
	while y<area.end.y:
		stroke([Vector2(area.position.x,y),Vector2(area.end.x,y)],2.4,INK,.6,false)
		y+=gap

# ---- Les planches ----

func cut_lecteur():
	# Une main, un roseau, une tablette ; par la fenêtre, le ciel d'avant.
	var window:=Rect2(396,26,176,150)
	night(window,5.2)
	for i in 11: star(self,window.position+Vector2(random.randf_range(14,162),random.randf_range(14,136)),random.randf_range(4,9),PAPER,6)
	dot(Vector2(536,64),19,PAPER)
	ring(Vector2(536,64),19,1.6)
	for g in [0.,5.]: draw_rect(window.grow(4.+g),INK,false,2.,true)
	stroke([Vector2(0,250),Vector2(W,250)],2.6)
	var table:=PackedVector2Array([Vector2(0,251),Vector2(W,251),Vector2(W,H),Vector2(0,H)])
	wash(table,OCHRE,.40)
	hatch(table,.04,9.,1.2)
	var slab:=PackedVector2Array([Vector2(126,236),Vector2(166,112),Vector2(330,112),Vector2(352,236)])
	wash(slab,BLUSH,.65)
	stroke([slab[0],slab[1],slab[2],slab[3],slab[0]],3.)
	hatch(PackedVector2Array([slab[0],slab[3],slab[3]+Vector2(3,14),slab[0]+Vector2(-3,14)]),.8,4.,1.4)
	for row in 5:
		for k in 8-row%2:
			var at:=Vector2(lerpf(178,150,row/4.)+k*lerpf(18,24,row/4.),130+row*22)
			if row==4 and k>4: break
			wedge(at,random.randf_range(-.3,1.4),8.)
	# Main droite tenant le calame.
	var hand:=PackedVector2Array([Vector2(290,206),Vector2(304,190),Vector2(330,182),Vector2(362,186),Vector2(396,204),Vector2(452,236),Vector2(520,262),Vector2(504,300),Vector2(424,284),Vector2(372,262),Vector2(334,244),Vector2(306,232)])
	draw_colored_polygon(hand,PAPER)
	wash(hand,BLUSH,.45)
	var edge:=Array(hand)
	edge.append(hand[0])
	stroke(edge,2.8)
	for k in 3: stroke([Vector2(302+k*9,232-k*2+k*4),Vector2(322+k*11,212+k*7),Vector2(350+k*10,206+k*10)],1.8)
	hatch(PackedVector2Array([Vector2(372,262),Vector2(424,284),Vector2(504,300),Vector2(512,282),Vector2(440,262)]),.45,5.,1.2)
	stroke([Vector2(276,226),Vector2(388,104)],5.5,INK,.4,false)
	stroke([Vector2(279,222),Vector2(386,106)],2.2,OCHRE,.3,false)
	# Lampe à huile.
	var lamp:=round_shape(Vector2(66,232),34,.42)
	draw_colored_polygon(lamp,PAPER)
	wash(lamp,RED,.45)
	ring(Vector2(66,232),34,2.4,INK,.42)
	var flame:=PackedVector2Array([Vector2(92,222),Vector2(84,204),Vector2(94,180),Vector2(103,204),Vector2(98,222)])
	wash(flame,OCHRE,.9)
	stroke([flame[0],flame[1],flame[2],flame[3],flame[4]],1.8)
	for k in 9: stroke([Vector2(94,200)+Vector2.from_angle(-PI+k*PI/8.)*34.,Vector2(94,200)+Vector2.from_angle(-PI+k*PI/8.)*(46.+k%2*12.)],1.3)

func wedge(at:Vector2,angle:float,length:float,color:=INK):
	var turn:=Transform2D(angle,at)
	draw_colored_polygon(turn*PackedVector2Array([Vector2(-length*.42,0),Vector2(length*.42,0),Vector2(0,length*.55)]),color)
	draw_line(turn*Vector2(0,length*.2),turn*Vector2(0,length*1.7),color,1.7,true)

func cut_origine():
	var c:=Vector2(W*.5,H*.5)
	for k in 5: wash(round_shape(c,150.-k*30.),[SLATE,GREEN,OCHRE,OCHRE,RED][k],.20+k*.08)
	for k in 120:
		var a:=TAU*k/120.+random.randf_range(-.012,.012)
		var from:=24.+(k%3)*12.
		var to:float=[330.,190.,118.][k%3]+random.randf_range(-14.,14.)
		stroke([c+Vector2.from_angle(a)*from,c+Vector2.from_angle(a)*to],[2.2,1.4,1.][k%3],INK,.4)
	for r in [64.,106.,152.]:
		var wave:=[]
		for i in 121: wave.append(c+Vector2.from_angle(TAU*i/120.)*(r+4.*sin(i*TAU/120.*18.)))
		stroke(wave,1.6,INK,.2,false)
	for i in 80: dot(c+Vector2.from_angle(random.randf()*TAU)*random.randf_range(60.,300.),random.randf_range(1.3,3.4),INK)
	dot(c,23,PAPER)
	star(self,c,20,RED,12)
	ring(c,23,2.6)

func cut_lumiere():
	# Le fond du ciel, déplié en ovale.
	var c:=Vector2(W*.5,H*.5-2)
	var noise:=FastNoiseLite.new()
	noise.seed=41
	noise.frequency=.021
	noise.fractal_octaves=4
	var a:=272.
	var b:=136.
	var y:=-b+3.
	while y<b:
		var half:=a*sqrt(1.-y*y/(b*b))
		var x:=-half
		while x<half:
			var v:=noise.get_noise_2d(x,y*1.35)
			var r:=clampf(1.9+v*7.5,.35,3.4)
			dot(c+Vector2(x+random.randf_range(-.8,.8),y),r+.2,RED.lerp(SLATE,clampf(.5+v*2.6,0.,1.)).lerp(INK,.42))
			x+=6.2
		y+=6.
	var oval:=[]
	for i in 121: oval.append(c+Vector2(cos(TAU*i/120.)*(a+5),sin(TAU*i/120.)*(b+5)))
	stroke(oval,3.,INK,.4,false)
	for corner in [Vector2(28,28),Vector2(W-28,28),Vector2(28,H-28),Vector2(W-28,H-28)]: star(self,corner,14,RED,8)

func cut_sombre():
	night(Rect2(0,2,W,H-2),4.6)
	var nodes:=[]
	for i in 15: nodes.append(Vector2(22.+(i%5)*143.+random.randf_range(-34,34),38.+int(i/5.)*118.+random.randf_range(-28,28)))
	for i in nodes.size():
		for j in range(i+1,nodes.size()):
			var gap:float=nodes[i].distance_to(nodes[j])
			if gap>176.: continue
			var bow:=Vector2(random.randf_range(-22,22),random.randf_range(-22,22))
			for strand in 7:
				var path:=[]
				for k in 13:
					var t:=k/12.
					path.append(nodes[i].lerp(nodes[j],t)+bow*sin(PI*t)+Vector2(strand-3,3-strand)*2.1*sin(PI*t)*random.randf_range(.6,1.2))
				stroke(path,1.5,Color(PAPER,.82),.8)
	for p in nodes:
		dot(p,random.randf_range(8,14),PAPER)
		ring(p,random.randf_range(4,7),1.2,RED)

func cut_soleil():
	var c:=Vector2(W*.5,H*.5)
	night(Rect2(0,2,W,H-2),5.)
	dot(c,143,PAPER)
	for k in 16:
		var a:=TAU*k/16.
		var ray:=PackedVector2Array()
		if k%2==0: ray=PackedVector2Array([c+Vector2.from_angle(a-.13)*76,c+Vector2.from_angle(a)*140,c+Vector2.from_angle(a+.13)*76])
		else:
			for i in 9: ray.append(c+Vector2.from_angle(a-.10+.07*sin(i*.9))*lerpf(76,130,i/8.))
			for i in 9: ray.append(c+Vector2.from_angle(a+.10-.03*(8-i)/8.+.07*sin((8-i)*.9))*lerpf(130,76,i/8.))
		wash(ray,OCHRE if k%2==0 else RED,.62)
		var edge:=Array(ray)
		stroke(edge,2.)
	dot(c,74,PAPER)
	wash(round_shape(c,72),OCHRE,.55)
	# Le visage des vieux soleils.
	for side in [-1.,1.]:
		ring(c+Vector2(side*26,-12),12,2.,INK,.55)
		dot(c+Vector2(side*26,-11),4.2,INK)
		stroke([c+Vector2(side*9,-24),c+Vector2(side*26,-32),c+Vector2(side*43,-22)],2.6)
		for k in 4: ring(c+Vector2(side*38,14),7+k*4,1.,INK,1.,.2 if side>0 else PI*.55,PI*.45 if side>0 else PI*.8)
	stroke([c+Vector2(-7,-20),c+Vector2(-9,10),c+Vector2(-1,14),c+Vector2(8,10)],2.2)
	stroke([c+Vector2(-20,32),c+Vector2(-8,28),c+Vector2(0,30),c+Vector2(8,28),c+Vector2(20,32)],2.6)
	stroke([c+Vector2(-12,38),c+Vector2(0,41),c+Vector2(12,38)],1.8)
	ring(c,74,3.)
	for i in 34:
		var p:=Vector2(random.randf_range(14,W-14),random.randf_range(14,H-14))
		if p.distance_to(c)>160: star(self,p,random.randf_range(4,9),PAPER,6)

func cut_forge():
	# Roue des éléments, du plus léger au plus lourd.
	var c:=Vector2(W*.5,H*.5)
	for r in [150.,104.,58.]: ring(c,r,2.4)
	var names:=["H","He","C","N","O","Si","S","Fe","Ag","Au","Pt","U"]
	for i in 12:
		var a:=TAU*i/12.-PI*.5
		stroke([c+Vector2.from_angle(a+PI/12.)*104,c+Vector2.from_angle(a+PI/12.)*150],2.)
		var at:=c+Vector2.from_angle(a)*127
		wash(round_shape(at,17),[SLATE,SLATE,GREEN,GREEN,GREEN,OCHRE,OCHRE,RED,OCHRE,OCHRE,SLATE,GREEN][i],.55)
		words(at+Vector2(-24,9),names[i],27,INK,1,48.)
		# Anneau du milieu : la flamme qui forge.
		for k in 3: stroke([c+Vector2.from_angle(a+(k-1)*.15)*62,c+Vector2.from_angle(a+(k-1)*.15+.09)*80,c+Vector2.from_angle(a+(k-1)*.15)*(98-absf(k-1)*12)],1.6,RED if k==1 else INK)
	ball(c,42,OCHRE)
	for side in [-1.,1.]:
		var home:=c+Vector2(side*232,0)
		ball(home,26,SLATE,PI*.5-side*.9)
		for k in 5: ring(home,36+k*11,1.2,INK,1.,PI*.5-side*PI*.5-.8,PI*.5-side*PI*.5+.8)
		stroke([home-Vector2(side*30,44),home-Vector2(side*2,56),home+Vector2(side*30,40)],1.6)
	stars(26,Rect2(8,8,W-16,H-16),INK,Rect2(140,0,336,H))

func cut_disque():
	var c:=Vector2(W*.5,H*.52)
	for k in 9:
		var r:=62.+k*27.
		if k%2==0: wash(round_shape(c,r+12,.30),[OCHRE,BLUSH,OCHRE,SLATE,SLATE][k/2],.14)
	for k in 26:
		var r:=58.+k*9.4
		var gap:=random.randf()*TAU
		if k in [6,13,20]: continue
		ring(c,r,random.randf_range(1.,2.2),INK,.30,gap,gap+TAU*random.randf_range(.62,.93),.5)
	for i in 210:
		var a:=random.randf()*TAU
		var r:=random.randf_range(58.,300.)
		dot(c+Vector2(cos(a),sin(a)*.30)*r,random.randf_range(.8,2.9),INK)
	for item in [[118.,.55,11.,RED],[183.,2.5,15.,SLATE],[249.,-.35,21.,OCHRE],[183.,-1.0,8.,BLUSH]]:
		var at:Vector2=c+Vector2(cos(item[1]),sin(item[1])*.30)*item[0]
		dot(at,item[2]+3,PAPER)
		ball(at,item[2],item[3])
	dot(c,33,PAPER)
	for k in 24: stroke([c+Vector2.from_angle(TAU*k/24.)*37,c+Vector2.from_angle(TAU*k/24.)*(50+k%2*13)],1.8)
	ball(c,31,OCHRE)
	stars(30,Rect2(8,8,W-16,64))
	stars(16,Rect2(8,H-46,W-16,40))

func cut_ocean():
	# Astre chevelu, pluie oblique et vagues en volutes.
	var head:=Vector2(452,62)
	for k in 17:
		var a:=PI-.30+k*.030
		stroke([head+Vector2.from_angle(a)*16,head+Vector2.from_angle(a+.03)*(150+random.randf_range(0,130))],1.7,INK,.5)
	dot(head,17,PAPER)
	star(self,head,17,RED,10)
	stars(16,Rect2(300,8,W-308,96),INK,Rect2(180,20,300,90))
	for i in 7:
		var at:=Vector2(26+i*32,48+sin(i*1.7)*12)
		dot(at,26,PAPER)
	for i in 7:
		var at:=Vector2(26+i*32,48+sin(i*1.7)*12)
		wash(round_shape(at,25),SLATE,.36)
		ring(at,26,2.2,INK,1.,PI,TAU)
		for k in 3: ring(at,20-k*6,1.2,INK,1.,PI*1.1,PI*1.9)
	for i in 46:
		var p:=Vector2(random.randf_range(0,250),random.randf_range(78,176))
		stroke([p,p+Vector2(-9,23)],1.3,INK,.2)
	var sea:=PackedVector2Array([Vector2(0,196),Vector2(W,196),Vector2(W,H),Vector2(0,H)])
	wash(sea,SLATE,.42)
	for row in 5:
		var y:=204.+row*27.
		var reach:=26.+row*5.
		var x:=-reach+(row%2)*reach*.9
		while x<W+reach:
			var crest:=[]
			for k in 24:
				var t:=k/23.
				crest.append(Vector2(x,y)+Vector2(-reach*.95+reach*1.15*minf(1.,t*1.5),10.-20.*sin(minf(1.,t*1.5)*PI*.5))+(Vector2.from_angle(-PI*.5+(t-.66)*13.)*9.*(1.-t)*3.+Vector2(0,9) if t>.66 else Vector2.ZERO))
			stroke(crest,2.2,INK,.3)
			for k in 3: stroke([Vector2(x-reach*.7+k*7,y+11-k*3),Vector2(x-reach*.2+k*6,y+3-k*4)],1.1,INK,.2)
			x+=reach*1.85

func cut_cellules():
	var c:=Vector2(W*.5,H*.5)
	dot(c,149,PAPER)
	wash(round_shape(c,146),GREEN,.20)
	var placed:=[]
	for attempt in 900:
		if placed.size()>=24: break
		var r:=random.randf_range(11.,29.)
		var p:=c+Vector2.from_angle(random.randf()*TAU)*sqrt(random.randf())*(134.-r)
		if placed.any(func(item): return item[0].distance_to(p)<item[1]+r+4.): continue
		placed.append([p,r])
	for item in placed:
		var p:Vector2=item[0]
		var r:float=item[1]
		wash(round_shape(p,r,.92),[GREEN,OCHRE,BLUSH,SLATE][random.randi()%4],.50)
		ring(p,r,2.,INK,.92)
		ring(p,r-3.5,.9,INK,.92)
		dot(p+Vector2.from_angle(random.randf()*TAU)*r*.22,r*.27,INK)
		for k in int(r/3.): dot(p+Vector2.from_angle(random.randf()*TAU)*r*random.randf_range(.45,.76),1.2,INK)
	# Filaments : des cellules en chaîne.
	for chain in 2:
		var at:=c+Vector2(-92+chain*150,-88+chain*152)
		for k in 7:
			ring(at,6.5,1.5)
			at+=Vector2.from_angle(.4+sin(k*.9+chain*2.)*.7)*12.4
	for r in [149.,155.]: ring(c,r,2.6)
	# Roches feuilletées, bâties par les microbes, de part et d'autre.
	for side in [-1.,1.]:
		for hill in 3:
			var foot:=Vector2(c.x+side*(192+hill*46),H-10)
			for k in 9:
				var r:=8.+k*(9.-hill*1.6)
				ring(foot,r,1.8 if k%2 else 1.1,INK,1.35,PI,TAU,.7)
			wash(round_shape(foot,74-hill*13,1.35),OCHRE,.12)
	stroke([Vector2(0,H-9),Vector2(W,H-9)],2.6)

func cut_fossiles():
	# Trilobite.
	var c:=Vector2(166,H*.5)
	var body:=round_shape(c,122,.66)
	var turn:=Transform2D(PI*.5,c)*Transform2D(0.,-c)
	wash(turn*body,OCHRE,.45)
	var outline:=Array(turn*body)
	outline.append(outline[0])
	stroke(outline,3.,INK,.4,false)
	ring(c+Vector2(0,-58),64,2.4,INK,.55,0.05,PI-.05)
	for k in 12:
		var y:=-22.+k*11.4
		var half:=78.*sqrt(maxf(0.,1.-pow(y/122.,2.)))
		for side in [-1.,1.]:
			stroke([c+Vector2(side*21,y),c+Vector2(side*half*.7,y+4),c+Vector2(side*half*.98,y+15)],2.1)
		stroke([c+Vector2(-21,y),c+Vector2(0,y-5),c+Vector2(21,y)],1.8)
	for side in [-1.,1.]:
		stroke([c+Vector2(side*21,-24),c+Vector2(side*18,40),c+Vector2(side*8,104)],2.)
		ring(c+Vector2(side*38,-66),14,2.2,INK,.7)
		for k in 3: ring(c+Vector2(side*38,-66),10-k*3,1.,INK,.7)
		stroke([c+Vector2(side*30,-112),c+Vector2(side*66,-138),c+Vector2(side*112,-132)],1.6)
	ring(c+Vector2(0,-72),21,2.,INK,1.3)
	# Ammonite.
	var a:=Vector2(446,H*.5+4)
	var coil:=[]
	for i in 260:
		var t:=i/259.
		coil.append(a+Vector2.from_angle(-t*TAU*3.6)*9.*exp(t*2.72))
	wash(PackedVector2Array(coil.slice(260-73)),BLUSH,.50)
	stroke(coil,3.2,INK,.3,false)
	for i in range(18,260,5):
		var t:=i/259.
		var angle:=-t*TAU*3.6
		var outer:=9.*exp(t*2.72)
		var inner:=9.*exp(maxf(0.,(t-1./3.6))*2.72) if t>1./3.6 else 0.
		stroke([a+Vector2.from_angle(angle)*lerpf(inner,outer,.10),a+Vector2.from_angle(angle-.05)*lerpf(inner,outer,.55),a+Vector2.from_angle(angle+.03)*outer*.99],1.7,INK,.3)

func cut_meteore():
	var land:=PackedVector2Array([Vector2(0,250),Vector2(90,236),Vector2(290,244),Vector2(352,170),Vector2(380,170),Vector2(452,240),Vector2(520,232),Vector2(W,246),Vector2(W,H),Vector2(0,H)])
	# Ciel traversé par la pierre.
	var fall:=Vector2(498,104)
	for k in 26:
		var a:=-.62+k*.012-.15
		var from:=Vector2.from_angle(a)*(22+random.randf_range(0,14))
		stroke([fall+from,fall+Vector2.from_angle(a)*random.randf_range(150,250)],random.randf_range(1.2,2.6),RED if k%4==0 else INK,.5)
	dot(fall,24,PAPER)
	ball(fall,22,RED,2.4)
	for k in 14: stroke([Vector2(0,20+k*12),Vector2(random.randf_range(60,206),20+k*12)],1.3,INK,.7)
	draw_colored_polygon(land,PAPER)
	wash(land,GREEN,.36)
	stroke(Array(land).slice(0,8),2.8)
	hatch(PackedVector2Array([Vector2(367,170),Vector2(380,170),Vector2(452,240),Vector2(390,242)]),1.0,5.,1.3)
	for k in 5: ring(Vector2(364-k*11,154-k*17),11+k*4.,1.7,INK,.8,PI*.2,PI*1.9)
	hatch(PackedVector2Array([Vector2(0,284),Vector2(W,272),Vector2(W,H),Vector2(0,H)]),.05,8.,1.3)
	# Long cou, longue queue.
	var spine:=[Vector2(28,214),Vector2(62,226),Vector2(98,226),Vector2(126,208),Vector2(160,198),Vector2(192,204),Vector2(214,190),Vector2(226,160),Vector2(232,128),Vector2(246,112),Vector2(262,110)]
	var thick:=[1.,5.,11.,25.,33.,28.,16.,10.,8.,8.,5.]
	var top:=PackedVector2Array()
	var under:=PackedVector2Array()
	for i in range(0,spine.size()-1):
		for k in 6:
			var t:=k/6.
			var p:Vector2=spine[i].cubic_interpolate(spine[i+1],spine[maxi(0,i-1)],spine[mini(spine.size()-1,i+2)],t)
			var ahead:Vector2=spine[i].cubic_interpolate(spine[i+1],spine[maxi(0,i-1)],spine[mini(spine.size()-1,i+2)],t+.02)
			var n:=(ahead-p).normalized().orthogonal()
			var w:=lerpf(thick[i],thick[i+1],t)
			top.append(p+n*w)
			under.append(p-n*w)
	under.reverse()
	var beast:=top.duplicate()
	beast.append(spine[-1]+Vector2(5,3))
	beast.append_array(under)
	for leg in [[132,.0],[150,-.10],[184,.05],[202,-.06]]:
		var foot:=PackedVector2Array([Vector2(leg[0]-9,212),Vector2(leg[0]+9,212),Vector2(leg[0]+8+leg[1]*50,272),Vector2(leg[0]-8+leg[1]*50,272)])
		draw_colored_polygon(foot,INK)
	draw_colored_polygon(beast,INK)
	dot(Vector2(256,108),2.,PAPER)
	for k in 9: stroke([Vector2(132+k*8,186+absf(k-4)*2.2),Vector2(135+k*8,206+absf(k-4))],1.2,Color(PAPER,.8),.3)
	# Fougères au premier plan.
	for at in [Vector2(360,H),Vector2(410,H+6),Vector2(560,H)]:
		for leaf in 5:
			var a:=-PI*.5+(leaf-2)*.36
			var stem:=[]
			for k in 9: stem.append(at+Vector2.from_angle(a+(leaf-2)*.05*k)*k*8.)
			stroke(stem,2.)
			for k in range(2,9):
				for side in [-1.,1.]: stroke([stem[k],stem[k]+Vector2.from_angle(a+side*1.0+(leaf-2)*.05*k)*(13.-k)],1.6,INK,.2)

func cut_mains():
	# Paroi, puis mains en réserve dans la couleur soufflée.
	wash(PackedVector2Array([Vector2.ZERO,Vector2(W,0),Vector2(W,H),Vector2(0,H)]),OCHRE,.22)
	for k in 10:
		var crack:=[Vector2(random.randf_range(0,W),0 if k%2 else H)]
		for j in 5: crack.append(crack[-1]+Vector2(random.randf_range(-46,46),random.randf_range(16,34)*(1 if k%2 else -1)))
		stroke(crack,1.2,Color(INK,.55),1.2)
	for item in [[Vector2(116,196),-.24,1.,RED],[Vector2(262,166),.10,1.12,INK],[Vector2(408,206),-.08,.92,RED],[Vector2(526,160),.26,1.04,OCHRE.darkened(.35)]]:
		var turn:=Transform2D(item[1],Vector2.ONE*item[2],0.,item[0])
		for i in 1500:
			var spot:=Vector2.from_angle(random.randf()*TAU)*Vector2(94,108)*pow(random.randf(),.62)+Vector2(0,-14)
			dot(turn*spot,random.randf_range(.8,2.3),Color(item[3],.62))
		var skin:=Color("e2c795")
		var palm:=PackedVector2Array([Vector2(-31,2),Vector2(-34,34),Vector2(-22,62),Vector2(-18,104),Vector2(20,104),Vector2(23,62),Vector2(33,34),Vector2(33,0),Vector2(0,-8)])
		draw_colored_polygon(turn*palm,skin)
		for finger in [[Vector2(-25,4),Vector2(-41,-50),8.],[Vector2(-9,-2),Vector2(-15,-72),8.6],[Vector2(8,-2),Vector2(12,-74),8.6],[Vector2(25,4),Vector2(36,-54),8.],[Vector2(28,40),Vector2(68,4),9.5]]:
			var a:Vector2=turn*finger[0]
			var b:Vector2=turn*finger[1]
			draw_line(a,b,skin,finger[2]*2.*item[2],true)
			dot(b,finger[2]*item[2],skin)
			dot(a,finger[2]*item[2],skin)

func cut_tablette():
	var slab:=PackedVector2Array()
	for i in 80:
		var a:=TAU*i/80.
		slab.append(Vector2(W*.5,H*.5)+Vector2(signf(cos(a))*pow(absf(cos(a)),.34)*186,signf(sin(a))*pow(absf(sin(a)),.34)*138)+Vector2(random.randf_range(-2,2),random.randf_range(-2,2)))
	draw_colored_polygon(Transform2D(0.,Vector2(9,10))*slab,Color(INK,.75))
	draw_colored_polygon(slab,Color("d8b586"))
	hatch(slab,.9,9.,.8,Color(INK,.34))
	var edge:=Array(slab)
	edge.append(slab[0])
	stroke(edge,3.2,INK,.5,false)
	for y in [84.,154.,226.]: stroke([Vector2(134,y),Vector2(484,y)],2.)
	for x in [236.,364.]: stroke([Vector2(x,32),Vector2(x,288)],2.)
	# Comptes : cercles et encoches ; signes : épi, jarre, bœuf, étoile.
	for cell in [[150,50,3,2],[150,118,5,0],[150,188,2,4],[150,256,4,1]]:
		for k in cell[2]: dot(Vector2(cell[0]+k*15,cell[1]),5.6,INK)
		for k in cell[3]: wedge(Vector2(cell[0]+k*14+cell[2]*15+3,cell[1]-6),0.,9.)
	var ear:=Vector2(300,58)
	stroke([ear+Vector2(0,20),ear+Vector2(0,-22)],2.4)
	for k in 5:
		for side in [-1.,1.]: stroke([ear+Vector2(0,-16+k*7),ear+Vector2(side*12,-24+k*7)],2.2)
	var jar:=Vector2(300,120)
	stroke([jar+Vector2(-7,-24),jar+Vector2(-7,-15),jar+Vector2(-18,0),jar+Vector2(-9,24),jar+Vector2(9,24),jar+Vector2(18,0),jar+Vector2(7,-15),jar+Vector2(7,-24),jar+Vector2(-7,-24)],2.4)
	var ox:=Vector2(300,188)
	stroke([ox+Vector2(-16,-12),ox+Vector2(0,22),ox+Vector2(16,-12),ox+Vector2(-16,-12)],2.4)
	for side in [-1.,1.]: stroke([ox+Vector2(side*14,-12),ox+Vector2(side*28,-18),ox+Vector2(side*24,-30)],2.4)
	for k in 4:
		var a:=PI*k/4.
		stroke([Vector2(300,257)-Vector2.from_angle(a)*20,Vector2(300,257)+Vector2.from_angle(a)*20],2.4)
	for row in 4:
		for k in 5: wedge(Vector2(384+k*20,46+row*70+(k%2)*14-6),[0.,-1.57,.7][(k+row)%3],9.)
	# Le roseau taillé.
	stroke([Vector2(520,292),Vector2(602,94)],9.,INK,.4,false)
	stroke([Vector2(522,287),Vector2(600,98)],5.,OCHRE,.3,false)
	# Une ville au loin.
	for k in 4: draw_rect(Rect2(18+k*11,236-k*22,96-k*22,22),INK,false,2.,true)
	stroke([Vector2(66,236),Vector2(60,150),Vector2(72,150),Vector2(66,236)],1.4)
	hatch(PackedVector2Array([Vector2(84,170),Vector2(92,170),Vector2(114,258),Vector2(92,258)]),.9,5.,1.2)

func cut_eratosthene():
	var c:=Vector2(W*.42,H+330)
	var r:=500.
	wash(round_shape(c,r,1.,160),OCHRE,.26)
	ring(c,r,3.4,INK,1.,-PI*.5-.62,-PI*.5+.75)
	for k in 5: ring(c,r-8-k*8,1.1,INK,1.,-PI*.5-.60,-PI*.5+.72)
	var syene:=-PI*.5+.42
	var alex:=-PI*.5-.02
	var beam:=Vector2.from_angle(syene)
	for k in 8:
		var foot:=c+Vector2.from_angle(lerpf(alex-.28,syene+.16,k/7.))*r
		stroke([foot+beam*330,foot+beam*26],1.8,OCHRE.darkened(.2),.3)
		var tip:=foot+beam*26
		for side in [-1.,1.]: stroke([tip,tip+beam.rotated(side*.34)*13],1.8,OCHRE.darkened(.2),.2)
	# Puits à Syène.
	var well:=c+beam*r
	var side_way:=beam.orthogonal()
	for s in [-1.,1.]: stroke([well+side_way*s*13+beam*13,well+side_way*s*13-beam*52],3.)
	stroke([well+side_way*13-beam*52,well-side_way*13-beam*52],2.4)
	draw_colored_polygon(PackedVector2Array([well+side_way*11-beam*36,well-side_way*11-beam*36,well-side_way*11-beam*50,well+side_way*11-beam*50]),SLATE)
	# Bâton et ombre à Alexandrie.
	var up:=Vector2.from_angle(alex)
	var pole:=c+up*r
	stroke([pole,pole+up*76],5.5,INK,.2,false)
	stroke([pole+up*76,pole+up*76-beam*84],1.8,RED)
	stroke([pole,pole-up.orthogonal()*-34],4.4,RED,.3)
	ring(pole+up*76,40,2.,RED,1.,(-beam).angle(),(-up).angle())
	words(pole+up*54+Vector2(-86,0),"7° 12′",26,RED)
	words(c+up*(r-78)+Vector2(-80,0),"Alexandrie",23,INK,1,160.)
	words(c+beam*(r-88)+Vector2(-80,0),"Syène",23,INK,1,160.)
	stroke([c+up*(r-92),c+up*(r-160)],1.5)
	stroke([c+beam*(r-102),c+beam*(r-170)],1.5)

func cut_lunette():
	# Carnet de Galilée : ronds, étoiles et dates.
	var nights:=[["7 janvier",[-96,-54,78]],["8 janvier",[52,86,132]],["10 janvier",[-118,-62]],["11 janvier",[-132,-74]],["12 janvier",[-104,-40,70]],["13 janvier",[-88,54,82,112]]]
	for i in 6:
		var y:=34.+i*50.
		var c:=Vector2(446,y)
		words(Vector2(206,y+7),nights[i][0],21)
		dot(c,14,PAPER)
		ball(c,13,OCHRE)
		for x in nights[i][1]: star(self,c+Vector2(x*1.05,random.randf_range(-2,2)),8,RED,6)
	for i in 5: stroke([Vector2(204,59+i*50),Vector2(600,59+i*50)],.9,Color(INK,.5))
	# La lunette sur son pied.
	var tube:=Transform2D(-.62,Vector2(104,140))
	var pipe:=tube*PackedVector2Array([Vector2(-104,-9),Vector2(70,-14),Vector2(70,14),Vector2(-104,9)])
	draw_colored_polygon(pipe,PAPER)
	wash(pipe,RED,.5)
	stroke([pipe[0],pipe[1],pipe[2],pipe[3],pipe[0]],2.6)
	hatch(tube*PackedVector2Array([Vector2(-104,1),Vector2(70,2),Vector2(70,14),Vector2(-104,9)]),-.62,4.,1.2)
	for x in [-70.,0.,52.]: stroke([tube*Vector2(x,-14),tube*Vector2(x,14)],3.)
	var cap:=tube*PackedVector2Array([Vector2(70,-18),Vector2(84,-18),Vector2(84,18),Vector2(70,18)])
	wash(cap,OCHRE,.8)
	stroke([cap[0],cap[1],cap[2],cap[3],cap[0]],2.6)
	stroke([Vector2(98,152),Vector2(98,232)],5.,INK,.3,false)
	for x in [46.,98.,152.]: stroke([Vector2(98,226),Vector2(x,296)],3.8,INK,.4,false)
	stroke([Vector2(14,297),Vector2(190,297)],2.4)

func cut_newton():
	var c:=Vector2(W*.5,H*.56)
	var r:=82.
	stars(30,Rect2(6,6,W-12,H-12),INK,Rect2(c.x-168,0,336,H))
	dot(c,r,PAPER)
	ball(c,r,GREEN,.9,.42)
	var peak:=c+Vector2(0,-r-32)
	var hill:=PackedVector2Array([c+Vector2(-26,-r+4),peak+Vector2(-4,0),peak+Vector2(4,0),c+Vector2(26,-r+4)])
	draw_colored_polygon(hill,PAPER)
	wash(hill,OCHRE,.6)
	stroke([hill[0],hill[1],hill[2],hill[3]],2.6)
	hatch(PackedVector2Array([peak+Vector2(4,0),hill[3],c+Vector2(2,-r+2)]),1.1,4.,1.2)
	stroke([peak+Vector2(-3,-4),peak+Vector2(15,-7)],6.,INK,.2,false)
	# Trois chutes, puis l'orbite, tirées par le calcul.
	for shot in [[.52,RED],[.72,RED],[.87,RED],[1.0,INK]]:
		var at:=Vector2(0,-r-32)
		var speed:=Vector2(sqrt(1./(r+32))*shot[0],0)*100.
		var path:=[]
		for i in 900:
			var pull:=-at.normalized()*10000./at.length_squared()
			speed+=pull*.1
			at+=speed*.1
			if i%6==0: path.append(c+at)
			if at.length()<r or (i>60 and at.distance_to(Vector2(0,-r-32))<1.2): break
			if (c+at).y>H-3 or absf(at.x)>300: break
		stroke(path,2.2 if shot[1]==INK else 1.9,shot[1],.15)
	words(peak+Vector2(24,-10),"canon",20)
	words(Vector2(c.x+132,c.y+6),"en orbite",21)
	words(Vector2(c.x+132,c.y+30),"pour toujours",21)
	# La pomme.
	var apple:=Vector2(80,H*.5)
	stroke([Vector2(18,58),Vector2(60,70),Vector2(88,92)],4.)
	for k in 5: wash(round_shape(Vector2(30+k*15,54+k%2*22),13,.55),GREEN,.7)
	for k in 5: ring(Vector2(30+k*15,54+k%2*22),13,1.4,INK,.55)
	for k in 3: stroke([Vector2(72+k*9,106),Vector2(72+k*9,136-k%2*8)],1.3)
	ball(apple+Vector2(1,12),17,RED)
	stroke([apple+Vector2(1,-4),apple+Vector2(5,-14)],2.4)

func cut_pas():
	night(Rect2(0,2,W,118),4.6)
	var ground:=PackedVector2Array([Vector2(0,122),Vector2(170,112),Vector2(360,120),Vector2(W,110),Vector2(W,H),Vector2(0,H)])
	draw_colored_polygon(ground,PAPER)
	wash(ground,SLATE,.25)
	stroke(Array(ground).slice(0,4),2.8)
	var home:=Vector2(486,62)
	dot(home,38,PAPER)
	wash(round_shape(home,37),SLATE,.62)
	for k in 4: wash(round_shape(home+Vector2(-14+k*11,-14+k*9),9,.6),GREEN,.8)
	for k in 5: ring(home,36-k*5.5,1.4,INK,1.,.2-(5-k)*.2,.9+(5-k)*.2)
	ring(home,38,2.4)
	for i in 15: star(self,Vector2(random.randf_range(12,420),random.randf_range(12,98)),random.randf_range(4,8),PAPER,6)
	for i in 13:
		var p:=Vector2(random.randf_range(10,W-10),random.randf_range(140,H-10))
		if Rect2(200,130,220,190).has_point(p): continue
		ring(p,random.randf_range(8,24),1.7,INK,.34)
		ring(p+Vector2(0,2),random.randf_range(5,12),1.1,INK,.30,.2,PI-.2)
	# L'empreinte.
	var turn:=Transform2D(.16,Vector2(312,222))
	var sole:=PackedVector2Array()
	for i in 60:
		var a:=TAU*i/60.
		var waist:=1.-.20*exp(-pow((sin(a)-.10)/.24,2.))
		sole.append(turn*Vector2(cos(a)*41*waist*(1.08 if sin(a)<0 else .94),signf(sin(a))*pow(absf(sin(a)),.72)*84))
	draw_colored_polygon(sole,Color(INK,.20))
	var edge:=Array(sole)
	edge.append(sole[0])
	stroke(edge,3.6,INK,.4,false)
	for k in 10:
		var y:=-68.+k*15.
		var half:=(33. if y<0 else 28.)*(sqrt(maxf(0.,1.-pow(y/86.,4.))))*(.86 if absf(y-10)<14 else 1.)
		stroke([turn*Vector2(-half,y),turn*Vector2(half,y)],5.4,INK,.3,false)
	for i in 70: dot(Vector2(random.randf_range(0,W),random.randf_range(130,H)),random.randf_range(.7,1.6),INK)

func cut_front():
	# À droite, la nuit gagne ; à gauche, la faille et l'Arche.
	for i in 90:
		var y:=4.+i*3.55
		var reach:=300.+46.*sin(y*.021+1.)+24.*sin(y*.067)+random.randf_range(-9,9)
		stroke([Vector2(W,y),Vector2(reach,y)],3.6,INK,.3)
	for i in 30:
		var p:=Vector2(random.randf_range(170,330),random.randf_range(12,H-12))
		star(self,p,random.randf_range(4,8),RED,6)
	for i in 13:
		var p:=Vector2(random.randf_range(380,W-24),random.randf_range(18,H-18))
		var r:=random.randf_range(8,17)
		ring(p,r,1.3,Color(PAPER,.75),.42)
		ring(p,r*.5,1.,Color(PAPER,.60),.42)
	var rift:=Vector2(78,H*.5)
	var slit:=PackedVector2Array()
	for i in 40: slit.append(rift+Vector2(sin(TAU*i/40.)*21*(1.+.16*sin(i*2.1)),-cos(TAU*i/40.)*142))
	wash(slit,OCHRE,.85)
	var edge:=Array(slit)
	edge.append(slit[0])
	stroke(edge,3.,INK,.6,false)
	for k in 26:
		var a:=TAU*k/26.
		var from:=rift+Vector2(cos(a)*30,sin(a)*146)
		stroke([from,from+Vector2(cos(a)*random.randf_range(16,52),sin(a)*random.randf_range(8,26))],1.5)
	ship(Vector2(214,H*.5),.62,-.06)
	for k in 9: stroke([Vector2(276,H*.5-16+k*4),Vector2(276+random.randf_range(34,86),H*.5-24+k*6)],1.4)

# L'Arche vue de dessus : deux pôles ronds et leur corridor.
func ship(at:Vector2,size_at:float,angle:=0.):
	var turn:=Transform2D(angle,Vector2.ONE*size_at,0.,at)
	for side in [-1.,1.]:
		var c:=turn*Vector2(side*66,0)
		dot(c,46*size_at,PAPER)
	var tube:=turn*PackedVector2Array([Vector2(-40,-15),Vector2(40,-15),Vector2(40,15),Vector2(-40,15)])
	draw_colored_polygon(tube,PAPER)
	stroke([tube[0],tube[1]],2.4)
	stroke([tube[3],tube[2]],2.4)
	for side in [-1.,1.]:
		var c:=turn*Vector2(side*66,0)
		wash(round_shape(c,45*size_at),OCHRE,.42)
		ring(c,46*size_at,2.8)
		ring(c,36*size_at,1.4)
		ring(c,14*size_at,1.4)
		for k in 12: stroke([c+Vector2.from_angle(TAU*k/12.)*36*size_at,c+Vector2.from_angle(TAU*k/12.)*46*size_at],1.4)

func cut_nouveau():
	# Les sphères du monde refait, comme sur les vieilles cosmographies.
	var c:=Vector2(W*.5,H*.5)
	var tints:=[OCHRE,RED,GREEN,BLUSH,SLATE,OCHRE,SLATE]
	for k in 7: wash(round_shape(c,153.-k*19.),tints[k],.20)
	for k in 7: ring(c,153.-k*19.,2. if k%2==0 else 1.3)
	for k in 6:
		var r:=143.-k*19.
		var a:=k*1.9+.6
		var at:=c+Vector2.from_angle(a)*r
		dot(at,9,PAPER)
		match k:
			0,1: star(self,at,9,RED,8)
			2: ball(at,7.5,OCHRE)
			3: ball(at,7.5,GREEN)
			4: ball(at,6.,SLATE)
			_: ball(at,5.,BLUSH)
	for k in 30: star(self,c+Vector2.from_angle(TAU*k/30.)*162,4.2,INK,5)
	ship(c,.24)
	for side in [-1.,1.]:
		var x:float=c.x+side*236
		var lines:Array=facts.get("left" if side<0 else "right",[])
		for i in lines.size():
			words(Vector2(x-66,72+i*62),lines[i][0],27,RED,1,132.)
			words(Vector2(x-66,95+i*62),lines[i][1],18,INK,1,132.)
