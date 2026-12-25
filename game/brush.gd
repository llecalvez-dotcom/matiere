extends "res://woodcuts.gd"
## Le lavis : volumes peints à l'aquarelle, puis cernés à la plume. Sert aux planches de
## plates_machines.gd et plates_physics.gd. La lumière vient toujours d'en haut à gauche.
const DEEP:=400.
const C0:=Vector2(308,200)
const BRASS:=Color("cc9c42")
const COPPER:=Color("bb6b3d")
const STEEL:=Color("93a1a5")
const WOOD:=Color("9d6c41")
const STONE:=Color("a59c88")
const ICE:=Color("bfd6d5")
const NIGHT:=Color("1c2531")
const CREAM:=Color("f7ecd3")
const GOLD:=Color("eebb52")
const FLAME:=Color("d8703b")
const LEAFY:=Color("7f9468")
const AZURE:=Color("6d93a8")
const PLUM:=Color("8b6381")
const LIGHT:=Vector3(-.50,-.62,.60)
const FAMILY:=[STONE,STONE,ICE,Color("b9b3a4"),Color("c08a5c"),Color("7fa9b5"),Color("d2a670"),FLAME,Color("e59a4a"),GOLD,Color("bcd2ea"),CREAM,Color("bcd2ea"),Color("120e12"),PLUM,GOLD,Color("d9cfe6"),GOLD]
static var halo:ImageTexture
static var dusk:ImageTexture
var pen:=INK # La plume : sépia sur le papier, crème sur la nuit.

static func paint(extent:int,at:Callable)->ImageTexture:
	var image:=Image.create(extent,extent,false,Image.FORMAT_RGBA8)
	for y in extent:
		for x in extent: image.set_pixel(x,y,at.call((x+.5)/extent*2.-1.,(y+.5)/extent*2.-1.))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

static func mix_colors():
	if halo!=null: return
	halo=paint(96,func(x:float,y:float): return Color(1,1,1,pow(maxf(0.,1.-(x*x+y*y)),2.)))
	# Ombre propre d'une sphère, avec un peu de reflet au bord opposé.
	dusk=paint(128,func(x:float,y:float):
		var r:=x*x+y*y
		if r>1.: return Color(.10,.055,.06,0.)
		var lit:=x*LIGHT.x+y*LIGHT.y+sqrt(1.-r)*LIGHT.z
		return Color(.10,.055,.06,clampf(.60-lit*.92,0.,.80-.20*pow(r,5.))*clampf((1.-sqrt(r))*40.,0.,1.)))

func _draw():
	mix_colors()
	random.seed=hash(scene)
	pen=INK
	if has_method("p_"+scene): call("p_"+scene)

# ---- Fonds ----

func paper(color:=OCHRE,strength:=.17):
	soft(C0,390,Color(color,strength),250)
	soft(C0+Vector2(-60,-50),240,Color(CREAM,.55),150)

func sky(warm:=PLUM,count:=70,avoid:=Rect2()):
	pen=CREAM
	draw_polygon([Vector2.ZERO,Vector2(W,0),Vector2(W,DEEP),Vector2(0,DEEP)],[Color("161d28"),Color("1f2836"),Color("2a2f3b"),Color("1b212c")])
	for i in 7: soft(Vector2(random.randf()*W,random.randf()*DEEP),random.randf_range(130,240),Color([warm,AZURE,warm][i%3],.11),random.randf_range(60,120))
	for i in count:
		var p:=Vector2(random.randf()*W,random.randf()*DEEP)
		if avoid.has_point(p): continue
		if i%9==0:
			soft(p,9,Color(CREAM,.35))
			star(self,p,random.randf_range(3.5,5.5),Color(CREAM,.9),4)
		else: dot(p,random.randf_range(.7,1.6),Color(CREAM,random.randf_range(.45,.95)))

func floor_at(y:float,color:=WOOD,from:=30.,to:=586.):
	draw_polygon([Vector2(from,y),Vector2(to,y),Vector2(to,y+26),Vector2(from,y+26)],[Color(color,.30),Color(color,.30),Color(color,0.),Color(color,0.)])
	stroke([Vector2(from,y),Vector2(to,y)],1.8,pen)

func shadow(at:Vector2,wide:float,strength:=.42):
	soft(at,wide,Color(.16,.09,.06,strength),wide*.20)

# ---- Matière ----

func soft(c:Vector2,rx:float,color:Color,ry:=-1.):
	if ry<0.: ry=rx
	draw_texture_rect(halo,Rect2(c-Vector2(rx,ry),Vector2(rx,ry)*2.),false,color)

static func tone(color:Color,k:float)->Color:
	k=clampf(k,0.,1.)
	if k<.5: return Color(color.lerp(Color(.13,.07,.06),.68*(1.-k*2.)),color.a)
	return Color(color.lerp(Color(1.,.975,.90),.62*(k*2.-1.)),color.a)

static func lit(side:Vector2,t:float)->float:
	return .40+.60*(side.x*t*LIGHT.x+side.y*t*LIGHT.y+sqrt(maxf(0.,1.-t*t))*LIGHT.z)

static func curve(path:Array,cuts:=8)->PackedVector2Array:
	var out:=PackedVector2Array()
	for i in path.size()-1:
		var a:Vector2=path[maxi(i-1,0)]
		var b:Vector2=path[i]
		var c:Vector2=path[i+1]
		var d:Vector2=path[mini(i+2,path.size()-1)]
		for k in cuts:
			var t:=float(k)/cuts
			out.append(.5*((2.*b)+(c-a)*t+(2.*a-5.*b+4.*c-d)*t*t+(3.*b-a-3.*c+d)*t*t*t))
	out.append(path[-1])
	return out

func contour(points,width:=1.7,color:=Color.TRANSPARENT,shake:=.35):
	var line:=Array(points)
	line.append(line[0])
	stroke(line,width,pen if color.a==0. else color,shake,false)

func shape(points:PackedVector2Array,color:Color,width:=1.7):
	draw_colored_polygon(points,color)
	if width>0.: contour(points,width)

func grid_mesh(points:PackedVector2Array,colors:PackedColorArray,rows:int,columns:int):
	var order:=PackedInt32Array()
	for j in rows-1:
		for i in columns-1:
			var a:=j*columns+i
			order.append_array([a,a+1,a+columns,a+1,a+columns+1,a+columns])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),order,points,colors)

# Tube courbe, ombré en travers. r peut varier jusqu'à `to`.
func pipe(path:Array,r:float,color:Color,width:=1.6,to:=-1.,bent:=true):
	var line:=curve(path) if bent and path.size()>2 else PackedVector2Array(path)
	var points:=PackedVector2Array()
	var colors:=PackedColorArray()
	var edges:=[[],[]]
	for i in line.size():
		var side:=(line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]).normalized().orthogonal()
		var half:=lerpf(r,r if to<0. else to,float(i)/(line.size()-1))
		for k in 9:
			var t:=k/4.-1.
			points.append(line[i]+side*half*t)
			colors.append(tone(color,lit(side,t)))
		edges[0].append(line[i]-side*half)
		edges[1].append(line[i]+side*half)
	grid_mesh(points,colors,line.size(),9)
	if width>0.: for edge in edges: stroke(edge,width,pen,.2,false)

func rod(a:Vector2,b:Vector2,r:float,color:Color,to:=-1.,width:=1.5):
	pipe([a,b],r,color,width,to)
	if width>0.:
		var side:=(b-a).normalized().orthogonal()
		stroke([a-side*r,a+side*r],width,pen,.2,false)
		var last:=r if to<0. else to
		stroke([b-side*last,b+side*last],width,pen,.2,false)

# Pièce tournée, debout sur `at` : [[rayon, hauteur], …] de bas en haut.
func lathe(at:Vector2,profile:Array,color:Color,open:=false,sq:=.22,clear:=1.,width:=1.7):
	var points:=PackedVector2Array()
	var colors:=PackedColorArray()
	for j in profile.size():
		var r:float=profile[j][0]
		var slope:=0.
		if j<profile.size()-1 or j>0:
			var a:Array=profile[maxi(j-1,0)]
			var b:Array=profile[mini(j+1,profile.size()-1)]
			slope=clampf((a[0]-b[0])/maxf(1.,absf(b[1]-a[1])),-1.,1.)*.22
		for k in 13:
			var t:=k/6.-1.
			points.append(at+Vector2(r*t,-profile[j][1]+r*sq*sqrt(1.-t*t)))
			var c:=tone(color,lit(Vector2.RIGHT,t)+slope)
			c.a*=clear*(1. if clear>=1. else .30+.70*pow(absf(t),3.))
			colors.append(c)
	grid_mesh(points,colors,profile.size(),13)
	var top:Array=profile[-1]
	if top[0]>1.:
		var lid:=round_shape(at-Vector2(0,top[1]),top[0],sq,40)
		var skin:=tone(color,.16 if open else .80)
		skin.a*=1. if clear>=1. else clear*.5
		draw_colored_polygon(lid,skin)
		if width>0.: ring(at-Vector2(0,top[1]),top[0],width*.9,pen,sq,0.,TAU,.2)
	if width>0.:
		for s:float in [-1.,1.]: stroke(profile.map(func(item): return at+Vector2(item[0]*s,-item[1])),width,pen,.2,false)
		if profile[0][0]>1.: ring(at-Vector2(0,profile[0][1]),profile[0][0],width,pen,sq,0.,PI,.2)

# Même profil, aux courbes adoucies.
static func supple(profile:Array)->Array:
	return Array(curve(profile.map(func(item): return Vector2(item[0],item[1])),5)).map(func(p): return [maxf(p.x,.5),p.y])

# Verre : à peine teinté, plus dense au bord, avec un reflet.
func glass(at:Vector2,profile:Array,color:=ICE,sq:=.22):
	lathe(at,profile,color,true,sq,.42,1.5)
	var shine:=profile.map(func(item): return at+Vector2(-item[0]*.68,-item[1]+item[0]*sq*.6))
	stroke(shine,3.2,Color(1,1,1,.55),.2)

func block(x:float,y:float,w:float,h:float,d:float,color:Color,width:=1.7):
	var up:=Vector2(d*.72,-d*.52)
	var a:=Vector2(x,y)
	var b:=a+Vector2(w,0)
	var c:=a+Vector2(w,h)
	var e:=a+Vector2(0,h)
	draw_colored_polygon([a,b,b+up,a+up],tone(color,.88))
	draw_colored_polygon([b,c,c+up,b+up],tone(color,.20))
	draw_polygon([a,b,c,e],[tone(color,.66),tone(color,.54),tone(color,.42),tone(color,.54)])
	if width>0.:
		contour([a,b,c,e],width)
		stroke([a,a+up,b+up,b],width,pen,.3,false)
		stroke([b+up,c+up,c],width,pen,.3,false)

func orb(c:Vector2,r:float,color:Color,skin:=Callable(),width:=1.7):
	if r>30.: draw_colored_polygon(round_shape(c,r,1.,64),color)
	else: dot(c,r,color)
	if skin.is_valid(): skin.call()
	draw_texture_rect(dusk,Rect2(c-Vector2.ONE*r,Vector2.ONE*r*2.),false)
	soft(c+Vector2(-.36,-.42)*r,r*.46,Color(1,1,.95,.62))
	if width>0.: ring(c,r,width,pen,1.,0.,TAU,.25)

func rock(c:Vector2,r:float,color:=STONE,twist:=0.,width:=1.6):
	var outer:=[]
	var inner:=[]
	for i in 10: outer.append(c+Vector2.from_angle(TAU*i/10.+twist+random.randf_range(-.16,.16))*r*random.randf_range(.80,1.08))
	for i in 5: inner.append(c+Vector2(-.10,-.12)*r+Vector2.from_angle(TAU*(i+.5)/5.+twist)*r*random.randf_range(.40,.56))
	draw_colored_polygon(PackedVector2Array(inner),tone(color,.80))
	for i in 5:
		var a:Vector2=outer[i*2]
		var b:Vector2=outer[i*2+1]
		var d:Vector2=outer[(i*2+2)%10]
		var p:Vector2=inner[i]
		var q:Vector2=inner[(i+4)%5]
		for face in [[a,b,p],[b,d,p],[q,a,p]]:
			var middle:Vector2=((face[0]+face[1]+face[2])/3.-c)/r
			draw_colored_polygon(PackedVector2Array(face),tone(color,.46+.52*(middle.x*LIGHT.x+middle.y*LIGHT.y)+random.randf_range(-.05,.05)))
		if width>0.:
			stroke([p,b],width*.6,Color(pen,.7),.2)
			stroke([q,p],width*.6,Color(pen,.7),.2)
			stroke([p,a],width*.5,Color(pen,.5),.2)
	if width>0.: contour(outer,width)

func crater(c:Vector2,r:float,color:Color,sq:=.8):
	draw_colored_polygon(round_shape(c,r,sq,22),tone(color,.24))
	draw_colored_polygon(round_shape(c+Vector2(r*.16,r*.18),r*.80,sq,22),tone(color,.46))
	ring(c,r,1.,Color(pen,.75),sq,0.,TAU,.2)

func sun(c:Vector2,r:float,color:=GOLD,rays:=20,reach:=1.9):
	soft(c,r*reach*1.35,Color(color,.42))
	for i in rays:
		var a:=TAU*i/rays
		var out:=r*(reach if i%2==0 else lerpf(1.,reach,.55))
		var wide:=PI/rays*.62
		draw_colored_polygon([c+Vector2.from_angle(a-wide)*r*1.10,c+Vector2.from_angle(a)*out,c+Vector2.from_angle(a+wide)*r*1.10],Color(color,.85) if i%2==0 else Color(tone(color,.75),.85))
	draw_colored_polygon(round_shape(c,r,1.,56),tone(color,.44))
	soft(c,r*1.02,tone(color,.80))
	soft(c+Vector2(-.15,-.18)*r,r*.72,Color(1,1,.95,.80))
	ring(c,r,1.6,pen if pen==INK else tone(color,.18),1.,0.,TAU,.25)
	if r>26.:
		for i in int(r*.55):
			var p:=c+Vector2.from_angle(random.randf()*TAU)*r*sqrt(random.randf_range(.12,.84))
			ring(p,random.randf_range(2.,4.),.8,Color(tone(color,.10),.45),.7,random.randf()*3.,random.randf()*3.+3.,.2)

func rays(c:Vector2,from:float,to:float,count:int,color:Color,width:=1.6,span:=TAU,start:=0.):
	for i in count:
		var a:=start+span*i/(count if span>=TAU else maxi(1,count-1))
		stroke([c+Vector2.from_angle(a)*from,c+Vector2.from_angle(a)*(to if i%2==0 else lerpf(from,to,.66))],width,color,.2)

# Plusieurs sortes de galaxies : bras en spirale, vue inclinée de `sq`.
func spiral(c:Vector2,r:float,sq:=.5,turn:=0.,color:=Color("cfd8e8"),arms:=2,wind:=3.6,grains:=1.):
	soft(c,r*1.25,Color(color,.26),r*1.25*sq)
	var spin:=Transform2D(turn,Vector2(1,1),0.,c)
	for arm in arms:
		for i in 46:
			var t:=i/45.
			var a:=TAU*arm/arms+t*wind
			var p:=Vector2(cos(a),sin(a)*sq)*r*lerpf(.10,1.,pow(t,.85))
			soft(spin*p,r*lerpf(.17,.10,t),Color(color.lerp(AZURE,t*.6),lerpf(.55,.30,t)),r*lerpf(.13,.07,t))
		for i in int(90*grains):
			var t:=random.randf()
			var a:=TAU*arm/arms+t*wind+random.randfn()*.16
			var p:=Vector2(cos(a),sin(a)*sq)*r*(lerpf(.10,1.,pow(t,.85))+random.randfn()*.035)
			dot(spin*p,random.randf_range(.6,1.7),[CREAM,Color("f3d9a0"),Color("cfe0f2"),Color("e8b5a0")][i%4])
	soft(c,r*.42,Color("ffe6b0"),r*.42*maxf(sq,.62))
	soft(c,r*.20,Color.WHITE,r*.20*maxf(sq,.7))

func ellip(c:Vector2,r:float,sq:=.7,turn:=0.,color:=Color("f0cf95")):
	for k in 4: soft(c,r*(1.25-k*.27),Color(color,.34),r*(1.25-k*.27)*sq)
	soft(c,r*.24,CREAM)
	for i in 40:
		var p:=(Vector2.from_angle(random.randf()*TAU)*r*random.randf()*Vector2(1.,sq)).rotated(turn)
		dot(c+p,random.randf_range(.6,1.3),Color(CREAM,.8))

func cloud(c:Vector2,rx:float,ry:float,color:Color,puffs:=16,grains:=0):
	for i in puffs:
		var a:=random.randf()*TAU
		var d:=sqrt(random.randf())
		var s:=random.randf_range(.36,.72)
		soft(c+Vector2(cos(a)*rx,sin(a)*ry)*d*.72,rx*s,Color(color.lerp([CREAM,color,FLAME,color][i%4],.28),.34),ry*s)
	for i in grains:
		var a:=random.randf()*TAU
		var d:=sqrt(random.randf())
		dot(c+Vector2(cos(a)*rx,sin(a)*ry)*d,random.randf_range(.8,2.2),Color(pen,random.randf_range(.45,.9)))

# Traînée de gaz et d'étoiles, qui s'amincit.
func stream(path:Array,r:float,color:Color,to:=-1.,motes:=90):
	var line:=curve(path,12)
	for i in line.size():
		var t:=float(i)/(line.size()-1)
		soft(line[i],lerpf(r,r if to<0. else to,t)*1.5,Color(color,.20))
	for i in motes:
		var t:=random.randf()
		var p:=line[int(t*(line.size()-1))]+Vector2(random.randfn(),random.randfn())*lerpf(r,r if to<0. else to,t)*.34
		dot(p,random.randf_range(.6,1.7),[CREAM,Color("f3d9a0"),Color("cfe0f2")][i%3])

func grains(area:Rect2,count:int,color:Color,low:=1.,high:=2.6):
	for i in count: dot(area.position+Vector2(random.randf(),random.randf())*area.size,random.randf_range(low,high),color)

# ---- Signes ----

func arrow(a:Vector2,b:Vector2,color:=RED,width:=2.6,bend:=0.,head:=1.):
	var middle:=(a+b)*.5+(b-a).orthogonal()*bend
	var path:=[]
	for i in 15:
		var t:=i/14.
		path.append(a.lerp(middle,t).lerp(middle.lerp(b,t),t))
	var way:Vector2=(b-path[12]).normalized()
	var size_at:=(7.+width*2.2)*head
	path[-1]=b-way*size_at*.7
	stroke(path,width,color,.25,false)
	draw_colored_polygon([b,b-way.rotated(.42)*size_at*1.25,b-way*size_at*.72,b-way.rotated(-.42)*size_at*1.25],color)

func note(at:Vector2,text:String,size_at:=20,color:=Color.TRANSPARENT):
	words(at-Vector2(300,0),text,size_at,pen if color.a==0. else color,1,600.)

func leader(from:Vector2,to:Vector2,text:String,size_at:=18):
	stroke([from,to],1.1,Color(pen,.8),.2,false)
	dot(from,2.6,pen)
	var left:=to.x<from.x
	words(to+Vector2(-6-300 if left else 6,6),text,size_at,pen,2 if left else 0,300.)

func dashes(path:Array,color:Color,width:=1.6,on:=9.,off:=7.):
	var line:=PackedVector2Array(path)
	var pending:=0.
	for i in line.size()-1:
		var a:=line[i]
		var b:=line[i+1]
		var long:=a.distance_to(b)
		var at:=-pending
		while at<long:
			var from:=maxf(0.,at)
			var to:=minf(long,at+on)
			if to>from: draw_line(a.lerp(b,from/long),a.lerp(b,to/long),color,width,true)
			at+=on+off
		pending=fposmod(long+pending,on+off)

func ellipse_path(c:Vector2,rx:float,ry:float,turn:=0.,from:=0.,to:=TAU,n:=72)->Array:
	var out:=[]
	for i in n+1:
		var a:=lerpf(from,to,float(i)/n)
		out.append(c+Vector2(cos(a)*rx,sin(a)*ry).rotated(turn))
	return out

func wave(a:Vector2,b:Vector2,high:float,turns:float,color:Color,width:=2.,stretch:=1.):
	var path:=[]
	var side:=(b-a).normalized().orthogonal()
	for i in 121:
		var t:=i/120.
		path.append(a.lerp(b,t)+side*sin(TAU*turns*pow(t,stretch))*high)
	stroke(path,width,color,.1,false)

# ---- Instruments ----

static func hue(t:float)->Color:
	const BAND:=[Color("7b4a86"),Color("4e6aa3"),Color("5a9a93"),Color("8fae5a"),Color("e2c04f"),Color("dc8a3e"),Color("b8402c")]
	var at:=clampf(t,0.,.9999)*6.
	return BAND[int(at)].lerp(BAND[int(at)+1],fposmod(at,1.))

# Spectre : violet à gauche, rouge à droite. `marks` : positions de 0 à 1.
func spectrum(area:Rect2,marks:Array,dark:=true):
	var n:=48
	var points:=PackedVector2Array()
	var colors:=PackedColorArray()
	for j in 2:
		for i in n+1:
			points.append(area.position+Vector2(area.size.x*i/n,area.size.y*j))
			colors.append(hue(float(i)/n) if dark else Color("1a1a20"))
	grid_mesh(points,colors,2,n+1)
	for m in marks:
		var x:float=area.position.x+area.size.x*float(m)
		if dark: draw_rect(Rect2(x-2.2,area.position.y,4.4,area.size.y),Color(.08,.05,.07,.92))
		else:
			soft(Vector2(x,area.get_center().y),11,Color(hue(m),.6),area.size.y*.8)
			draw_rect(Rect2(x-2.2,area.position.y,4.4,area.size.y),hue(m).lightened(.28))
	contour([area.position,area.position+Vector2(area.size.x,0),area.end,area.position+Vector2(0,area.size.y)],1.8)

func prism(c:Vector2,r:float):
	var a:=c+Vector2(0,-r)
	var b:=c+Vector2(r*.95,r*.72)
	var d:=c+Vector2(-r*.95,r*.72)
	var up:=Vector2(r*.34,-r*.20)
	draw_colored_polygon([a,b,b+up,a+up],Color(tone(ICE,.42),.85))
	draw_polygon([a,b,d],[Color(CREAM,.85),Color(ICE,.80),Color(ICE,.60)])
	contour([a,b,d],1.9)
	stroke([a,a+up,b+up,b],1.5,pen,.2,false)
	stroke([a+Vector2(-r*.10,r*.42),d+Vector2(r*.34,-r*.22)],3.,Color(1,1,1,.7),.2)

func gear(c:Vector2,r:float,teeth:int,color:=BRASS,turn:=0.):
	var points:=PackedVector2Array()
	for i in teeth:
		for k in [[-.32,.86],[-.20,1.],[.20,1.],[.32,.86]]: points.append(c+Vector2.from_angle(turn+TAU*(i+k[0])/teeth)*r*k[1])
	draw_colored_polygon(points,tone(color,.50))
	soft(c+Vector2(-.3,-.35)*r,r*.8,Color(tone(color,1.),.75))
	contour(points,1.6)
	ring(c,r*.70,1.3,pen,1.,0.,TAU,.2)
	for i in 5: orb(c+Vector2.from_angle(turn+TAU*i/5.)*r*.45,r*.13,tone(color,.22),Callable(),1.)
	orb(c,r*.19,tone(color,.62),Callable(),1.3)

# Balance à fléau. Rend le centre des deux plateaux ; tilt>0 : la droite descend.
func balance(c:Vector2,wide:float,tilt:=0.,high:=190.)->Array:
	shadow(c+Vector2(0,high+4),110)
	lathe(c+Vector2(0,high),[[58,0],[58,9],[30,16],[10,26],[8,high*.5],[11,high*.5+8],[7,high-6]],BRASS)
	var arm:=Vector2.from_angle(tilt)*wide
	pipe([c-arm,c-arm*.5-Vector2(0,7),c-Vector2(0,10),c+arm*.5-Vector2(0,7),c+arm],5.,BRASS)
	orb(c-Vector2(0,10),11,BRASS)
	var out:=[]
	for s:float in [-1.,1.]:
		var hook:Vector2=c+arm*s
		var pan:=hook+Vector2(0,high*.60)
		for k:float in [-1.,1.]: stroke([hook,pan+Vector2(k*54,0)],1.2,pen,.2,false)
		orb(hook,5,BRASS,Callable(),1.2)
		lathe(pan+Vector2(0,17),[[12,0],[38,6],[56,17]],BRASS,true,.20)
		out.append(pan)
	return out

func plot(area:Rect2,x_name:="",y_name:=""):
	draw_rect(area,Color(CREAM,.50))
	for i in range(1,8): draw_line(area.position+Vector2(area.size.x*i/8.,0),area.position+Vector2(area.size.x*i/8.,area.size.y),Color(pen,.13),1.,true)
	for i in range(1,5): draw_line(area.position+Vector2(0,area.size.y*i/5.),area.position+Vector2(area.size.x,area.size.y*i/5.),Color(pen,.13),1.,true)
	var o:=area.position+Vector2(0,area.size.y)
	arrow(o,area.position-Vector2(0,14),pen,2.)
	arrow(o,area.end+Vector2(14,0),pen,2.)
	if x_name!="": words(Vector2(area.end.x-220,area.end.y+24),x_name,17,pen,2,220.)
	if y_name!="": words(area.position+Vector2(10,-4),y_name,17,pen)

func eye(c:Vector2,r:float,way:=1.):
	draw_colored_polygon(PackedVector2Array([c+Vector2(-r*way,0),c+Vector2(-r*.35*way,-r*.58),c+Vector2(r*.62*way,-r*.42),c+Vector2(r*.85*way,0),c+Vector2(r*.62*way,r*.42),c+Vector2(-r*.35*way,r*.50)]),CREAM)
	stroke(curve([c+Vector2(-r*way,0),c+Vector2(-r*.35*way,-r*.58),c+Vector2(r*.62*way,-r*.42),c+Vector2(r*.85*way,0)]),2.6,pen)
	stroke(curve([c+Vector2(-r*way,0),c+Vector2(-r*.35*way,r*.50),c+Vector2(r*.62*way,r*.42),c+Vector2(r*.85*way,0)]),1.8,pen)
	orb(c+Vector2(r*.42*way,-r*.02),r*.34,AZURE,Callable(),1.3)
	dot(c+Vector2(r*.52*way,-r*.02),r*.15,INK)
	for i in 5: stroke([c+Vector2(lerpf(-.7,.6,i/4.)*r*way,-r*(.42+.16*sin(i*.8))),c+Vector2(lerpf(-.85,.8,i/4.)*r*way,-r*(.72+.16*sin(i*.8)))],1.2,pen)

# Lunette sur son trépied, pointée selon `angle`.
func spyglass(at:Vector2,long:float,angle:=-.6):
	var top:=at-Vector2(0,long*.62)
	for x in [-.34,0.,.34]: rod(top,at+Vector2(x*long,0.),3.,WOOD)
	var way:=Vector2.from_angle(angle)
	rod(top-way*long*.50,top-way*long*.12,5.5,BRASS)
	rod(top-way*long*.12,top+way*long*.30,8.5,WOOD)
	rod(top+way*long*.30,top+way*long*.62,11.,BRASS,12.5)
	orb(top,6,BRASS,Callable(),1.2)

func crystal(c:Vector2,r:float,color:Color,lean:=0.):
	var turn:=Transform2D(lean,c)
	var p:=[Vector2(0,-r),Vector2(r*.36,-r*.58),Vector2(r*.36,r*.8),Vector2(0,r),Vector2(-r*.36,r*.8),Vector2(-r*.36,-r*.58)].map(func(v): return turn*v)
	var ridge:=turn*Vector2(r*.06,-r*.44)
	var foot:=turn*Vector2(r*.06,r*.92)
	draw_colored_polygon([p[0],ridge,foot,p[4],p[5]],tone(color,.82))
	draw_colored_polygon([p[0],p[1],p[2],p[3],foot,ridge],tone(color,.34))
	contour(p,1.4)
	stroke([p[0],ridge,foot],1.,Color(pen,.7),.2)

# ---- Atomes ----

func nucleus(c:Vector2,protons:int,neutrons:int,r:float):
	var total:=protons+neutrons
	var spread:=0. if total==1 else r*(.62 if total<4 else .60*sqrt(total*.42))
	for i in total:
		var p:=c+Vector2.from_angle(i*2.3999+.5)*spread*(1. if total<4 else sqrt((i+.5)/total)*1.25)
		var positive:=i%2==0 and i/2<protons or (total-i)<=protons-ceili(i/2.) if total>1 else protons==1
		orb(p,r,RED.lightened(.12) if positive else STEEL,Callable(),1.3)

func proton(c:Vector2,r:float):
	orb(c,r,RED.lightened(.12))
	stroke([c-Vector2(r*.45,0),c+Vector2(r*.45,0)],maxf(2.,r*.17),CREAM,.1,false)
	stroke([c-Vector2(0,r*.45),c+Vector2(0,r*.45)],maxf(2.,r*.17),CREAM,.1,false)

func neutron(c:Vector2,r:float): orb(c,r,STEEL)

func electron(c:Vector2,r:float):
	soft(c,r*2.6,Color(AZURE,.55))
	orb(c,r,AZURE)
	stroke([c-Vector2(r*.45,0),c+Vector2(r*.45,0)],maxf(1.6,r*.24),CREAM,.1,false)

func atom(c:Vector2,r:float,protons:int,neutrons:int,electrons:int,grain:=0.):
	for k in 3: stroke(ellipse_path(c,r,r*.34,k*PI/3.),1.3,Color(pen,.75),.2,false)
	soft(c,r*.6,Color(GOLD,.35))
	if grain<=0.: grain=r*.13
	pack(c,protons,neutrons,grain)
	for i in electrons:
		var a:=.6+i*2.1
		electron(c+Vector2(cos(a)*r,sin(a)*r*.34).rotated((i%3)*PI/3.),r*.075)

# Protons rouges et neutrons gris, serrés les uns contre les autres.
func pack(c:Vector2,protons:int,neutrons:int,r:float):
	var total:=protons+neutrons
	var left:=protons
	for i in total:
		var d:=0. if total==1 else r*(1.02 if total<=4 else 1.02*sqrt(i*.9))
		var p:=c+Vector2.from_angle(i*(TAU/total if total<=4 else 2.3999)+.4)*d
		var red:=left>0 and (i%2==0 or total-i<=left)
		if red: left-=1
		if red: proton(p,r)
		else: neutron(p,r)

func bond(a:Vector2,b:Vector2,r:=7.): pipe([a,b],r,STONE)

func molecule(c:Vector2,what:String,r:float,turn:=0.):
	match what:
		"H2O":
			for s:float in [-1.,1.]:
				var p:=c+Vector2(s*1.25,.98).rotated(turn)*r
				bond(c,p,r*.18)
				orb(p,r*.56,CREAM)
			orb(c,r,RED.lightened(.10))
		"H2":
			var d:=Vector2(r*.78,0).rotated(turn)
			bond(c-d,c+d,r*.2)
			for s:float in [-1.,1.]: orb(c+d*s,r*.60,CREAM)
		"O2":
			var d:=Vector2(r*.95,0).rotated(turn)
			for k:float in [-1.,1.]: bond(c-d+d.orthogonal()*.20*k,c+d+d.orthogonal()*.20*k,r*.10)
			for s:float in [-1.,1.]: orb(c+d*s,r*.80,RED.lightened(.10))
		"CO":
			var d:=Vector2(r*.92,0).rotated(turn)
			bond(c-d,c+d,r*.2)
			orb(c-d,r*.74,Color("5d5a55"))
			orb(c+d,r*.80,RED.lightened(.10))

# ---- Astres ----

func bands(c:Vector2,r:float,tones:Array,lean:=.12):
	var n:=tones.size()
	for i in n:
		var a:=lerpf(-1.,1.,float(i)/n)
		var b:=lerpf(-1.,1.,float(i+1)/n)
		var path:=PackedVector2Array()
		for k in 17:
			var t:=k/8.-1.
			path.append(c+Vector2(t*sqrt(1.-a*a),a+.10*(1.-t*t)*(1.-absf(a))).rotated(lean)*r)
		for k in 17:
			var t:=1.-k/8.
			path.append(c+Vector2(t*sqrt(1.-b*b),b+.10*(1.-t*t)*(1.-absf(b))).rotated(lean)*r)
		if absf(a)<.999 or absf(b)<.999: draw_colored_polygon(path,tones[i])

func earth(c:Vector2,r:float):
	orb(c,r,Color("7fa6b2"),func():
		for land in [[Vector2(-.30,-.28),[.36,.30,.42,.24,.34,.30,.22,.38]],[Vector2(.02,.40),[.22,.30,.26,.34,.20,.28,.18,.24]],[Vector2(.52,-.05),[.24,.34,.22,.26,.20,.30,.26,.22]]]:
			var coast:=[]
			for i in 8:
				var p:Vector2=land[0]+Vector2.from_angle(TAU*i/8.)*land[1][i]
				coast.append(c+p.limit_length(.97)*r)
			draw_colored_polygon(curve(coast+[coast[0]]),LEAFY.lerp(OCHRE,.35))
		for i in 5: stroke(curve([c+Vector2(-.7+i*.22,-.55+i*.25)*r,c+Vector2(-.35+i*.2,-.62+i*.25)*r,c+Vector2(-.05+i*.16,-.50+i*.24)*r]),r*.06,Color(1,1,1,.62),.4))

func moon(c:Vector2,r:float,color:=Color("c6bfae")):
	orb(c,r,color,func():
		for item in [[-.25,-.30,.26],[.28,-.05,.20],[-.10,.32,.17],[.42,.42,.14],[-.52,.12,.13],[.10,-.55,.12],[.56,-.36,.10]]: crater(c+Vector2(item[0],item[1])*r,item[2]*r,color))

func giant(c:Vector2,r:float,ringed:=false):
	if ringed:
		for k in 3: stroke(ellipse_path(c,r*(1.55+k*.22),r*(.40+k*.06),-.22,PI,TAU),r*.12,Color(tone(OCHRE,.68-k*.10),.95),.1,false)
	orb(c,r,Color("d8b484"),func():
		bands(c,r,[Color("a9805a"),Color("d9b98c"),Color("b9805a"),Color("e9d3ab"),Color("c98f63"),Color("ead7b4"),Color("b5805c"),Color("d5b184"),Color("9d7655")])
		if not ringed:
			draw_colored_polygon(round_shape(c+Vector2(.32,.30)*r,r*.20,.62,24),Color("b3482f"))
			ring(c+Vector2(.32,.30)*r,r*.20,1.,Color(INK,.6),.62))
	if ringed:
		for k in 3: stroke(ellipse_path(c,r*(1.55+k*.22),r*(.40+k*.06),-.22,0.,PI),r*.12,Color(tone(OCHRE,.78-k*.10),.97),.1,false)
		for k in 2: stroke(ellipse_path(c,r*(1.47+k*.60),r*(.375+k*.17),-.22,-.12,PI+.12),1.2,pen,.2)

func comet(c:Vector2,r:float,way:Vector2,long:float):
	way=way.normalized()
	for k in 12: soft(c+way*long*k/11.*.92,r*(1.9+k*.34),Color(ICE.lerp(CREAM,.4),.34*(1.-k/13.)),r*(1.3+k*.26))
	for i in 15:
		var a:=way.angle()+lerpf(-.17,.17,i/14.)
		stroke([c+Vector2.from_angle(a)*r*1.2,c+Vector2.from_angle(a)*long*random.randf_range(.62,1.)],1.3,Color(pen if pen==CREAM else SLATE,.62),.5)
	soft(c,r*2.6,Color(CREAM,.75))
	rock(c,r,Color("8a8076"))

func black_hole(c:Vector2,r:float,sq:=.26,turn:=-.16):
	soft(c,r*4.2,Color(FLAME,.30),r*2.4)
	for front in [false,true]:
		for k in 9:
			var a:=r*(1.55+k*.26)
			var hot:=Color("fff1cc").lerp(FLAME,minf(1.,k/6.)).lerp(Color("7d2f22"),maxf(0.,(k-5.)/4.))
			stroke(ellipse_path(c,a,a*sq,turn,0. if front else PI,PI if front else TAU),r*.20,Color(hot,.93),.2,false)
		if not front:
			ring(c,r*1.16,r*.17,Color("ffe3a8"),1.,0.,TAU,.1)
			draw_colored_polygon(round_shape(c,r*1.06,1.,56),Color("0c0a0f"))
			stroke(ellipse_path(c,r*1.42,r*1.30,0.,PI*1.06,PI*1.94),r*.12,Color("ffd48a"),.1)

func pulsar(c:Vector2,r:float,lean:=.5,reach:=6.):
	var way:=Vector2.from_angle(-PI*.5+lean)
	for s:float in [-1.,1.]:
		var side:=way.orthogonal()
		for k in 3: draw_polygon([c,c+way*s*r*reach+side*r*(1.7-k*.5),c+way*s*r*reach-side*r*(1.7-k*.5)],[Color("e8f3ff",.55),Color("a9cbe6",0.),Color("a9cbe6",0.)])
	for k in 3:
		for s:float in [-1.,1.]: stroke(ellipse_path(c+way.orthogonal()*s*r*(1.1+k*.55),r*(1.05+k*.55),r*(1.5+k*.75),lean),1.1,Color(pen,.55),.2,false)
	soft(c,r*2.4,Color("d6e8ff",.8))
	orb(c,r,Color("cfe0f0"))

func nebula(c:Vector2,r:float):
	for i in 26:
		var a:=TAU*i/26.
		var d:=r*(.60+.10*sin(a*3.))
		soft(c+Vector2(cos(a)*d*1.15,sin(a)*d*.85),r*.34,Color([FLAME,PLUM,AZURE,LEAFY][i%4],.40))
	soft(c,r*.55,Color("a8d3cf",.45))
	for k in 4: stroke(ellipse_path(c,r*(.42+k*.17)*1.12,r*(.42+k*.17)*.84,.2+k*.05),1.,Color(pen,.42),1.2,false)
	soft(c,r*.16,Color.WHITE)
	dot(c,r*.035+1.2,Color.WHITE)

func cluster(c:Vector2,r:float,count:=9):
	for i in count:
		var d:=r*.92*sqrt((i+.35)/count)
		var p:=c+Vector2.from_angle(i*2.3999)*d*Vector2(1.15,.82)
		if i%3==1: spiral(p,r*random.randf_range(.17,.26),random.randf_range(.35,.8),random.randf()*3.,Color("cfd8e8"),2,3.2,.18)
		else: ellip(p,r*random.randf_range(.12,.20),random.randf_range(.6,.95),random.randf()*3.)

func system(c:Vector2,r:float,sq:=.34):
	for k in 4: stroke(ellipse_path(c,r*(.38+k*.205),r*(.38+k*.205)*sq,-.10),1.2,Color(pen,.7),.2,false)
	sun(c,r*.15,GOLD,14,1.8)
	for item in [[.38,.7,.045,STONE],[.585,3.6,.07,Color("7fa6b2")],[.79,5.6,.055,FLAME],[.995,2.4,.12,Color("d2a670")]]:
		var p:=c+Vector2(cos(item[1])*r*item[0],sin(item[1])*r*item[0]*sq).rotated(-.10)
		orb(p,r*item[2],item[3],Callable(),1.2)

## Chaque famille du jeu, dessinée d'après ce qu'elle est.
func body(kind:int,c:Vector2,r:float):
	match kind:
		0: rock(c,r,STONE,.3)
		1:
			orb(c,r,Color("8f877a"),func():
				for item in [[-.30,-.25,.24],[.30,.10,.28],[-.15,.42,.16],[.42,-.42,.15],[-.58,.18,.13]]: crater(c+Vector2(item[0],item[1])*r,item[2]*r,Color("8f877a")))
		2: comet(c+Vector2(-r*.5,r*.2),r*.34,Vector2(1,-.42),r*1.7)
		3: moon(c,r)
		4: earth(c,r)
		5: orb(c,r,Color("86b0ba"),func(): bands(c,r,[Color("6f9aa8"),Color("8fb8c0"),Color("7ea8b4"),Color("a5c8ca"),Color("7ea8b4"),Color("94bcc3"),Color("6b95a4")],-.2))
		6: giant(c,r*.62 if r>50. else r*.8,r>50.)
		7: sun(c,r*.42,FLAME,16,1.7)
		8: sun(c,r*.50,Color("e59a4a"),18,1.7)
		9: sun(c,r*.55,GOLD,20,1.75)
		10: sun(c,r*.62,Color("bcd2ea"),24,1.6)
		11:
			soft(c,r,Color("dfe9f5",.75))
			orb(c,r*.30,Color("eaf1f7"))
			rays(c,r*.38,r*.80,16,Color(pen,.6),1.2)
		12: pulsar(c,r*.17,.5,5.4)
		13: black_hole(c,r*.30)
		14: nebula(c,r)
		15: system(c,r)
		16: spiral(c,r,.55,-.35)
		17: cluster(c,r,9)

## L'Arche vue de dessus : deux pôles ronds, leur corridor vitré.
func ark(at:Vector2,size_at:float,angle:=0.):
	var way:=Vector2.from_angle(angle)
	pipe([at-way*40.*size_at,at+way*40.*size_at],15.*size_at,CREAM,1.6)
	if size_at>.8:
		for k in 5: stroke([at+way*(k-2)*13.*size_at-way.orthogonal()*15.*size_at,at+way*(k-2)*13.*size_at+way.orthogonal()*15.*size_at],1.2,Color(INK,.45),.1,false)
	for side:float in [-1.,1.]:
		var c:=at+way*side*66.*size_at
		soft(c,62.*size_at,Color(GOLD,.22))
		orb(c,46.*size_at,CREAM)
		draw_colored_polygon(round_shape(c,36.*size_at,1.,48),tone(AZURE,.40))
		draw_colored_polygon(round_shape(c,29.*size_at,1.,48),tone(OCHRE,.70))
		if size_at<.5: continue
		ring(c,36.*size_at,1.4,INK)
		ring(c,29.*size_at,1.2,INK)
		orb(c,8.*size_at,GOLD,Callable(),1.2)
		for k in 12: stroke([c+Vector2.from_angle(TAU*k/12.)*36.*size_at,c+Vector2.from_angle(TAU*k/12.)*46.*size_at],1.4,INK,.2,false)
