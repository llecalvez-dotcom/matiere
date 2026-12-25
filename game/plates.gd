extends "res://plates_machines.gd"
## Planches de physique : une par loi, une par expérience, et la dernière page de chaque chapitre.
## exp_N suit le numéro des expériences (research.gd puis experiments.gd).

## Nom de la planche d'une page de l'Atlas ou d'une feuille du laboratoire.
static func scene_for(key:String)->String:
	const LAWS:={"inertia":"law_inertia","gravity":"law_gravity","angular":"law_angular","kepler":"law_kepler","fusion":"law_fusion","radiation":"law_radiation","relativity":"law_relativity","pole:industry":"pole","foundry":"foundry","automates":"automates","archives":"archives"}
	if LAWS.has(key): return LAWS[key]
	match key.get_slice(":",0):
		"collector": return "module_"+key.get_slice(":",1)
		"click": return "amplifier"
		"forge": return "fabrique"
		"auto": return "automate"
	return "matter"

static var known:={}
static func new_has(name:String)->bool:
	if known.is_empty():
		for item in (load("res://plates.gd") as GDScript).get_script_method_list(): known[item.name]=true
	return known.has("p_"+name) or name in ["fabrique","automate"]

func _draw():
	if scene in ["fabrique","automate"]:
		mix_colors()
		random.seed=hash(scene)+int(facts.get("kind",0))
		pen=INK
		if scene=="fabrique":
			paper(FLAME)
			foundry_at(facts.get("kind",0))
		else: automate_at(facts.get("kind",0),facts.get("rank",1))
	else: super()

# ---- Les lois ----

func p_law_inertia():
	sky(SLATE,50)
	for i in 6:
		var x:=74.+i*92.
		if i<5: ring(Vector2(x,176),26,1.2,Color(CREAM,.20+.10*i))
		stroke([Vector2(x,252),Vector2(x,268)],2.,CREAM,.1,false)
		note(Vector2(x,292),str(i),20)
	rock(Vector2(534,176),32,STONE)
	dashes([Vector2(60,176),Vector2(494,176)],Color(CREAM,.55),1.6)
	arrow(Vector2(574,176),Vector2(612,176),GOLD,3.4)
	stroke([Vector2(52,260),Vector2(560,260)],1.8,CREAM,.2,false)
	note(Vector2(308,342),"même distance à chaque seconde, sans rien pousser",19)

func p_law_gravity():
	sky(AZURE,50)
	var a:=Vector2(176,196)
	var b:=Vector2(482,196)
	for k in 5: ring(a,96+k*26,1.,Color(CREAM,.34-k*.05))
	earth(a,78)
	moon(b,36)
	arrow(Vector2(270,184),Vector2(352,184),GOLD,4.2)
	arrow(Vector2(436,208),Vector2(354,208),GOLD,4.2)
	note(Vector2(176,310),"m₁",24)
	note(Vector2(482,262),"m₂",24)
	stroke([Vector2(176,338),Vector2(482,338)],1.6,CREAM,.1,false)
	for x in [176.,482.]: stroke([Vector2(x,328),Vector2(x,348)],1.8,CREAM,.1,false)
	note(Vector2(329,366),"r",24)
	note(Vector2(329,60),"F = G m₁ m₂ / r²",30,GOLD)

func p_law_angular():
	paper(PLUM)
	floor_at(346)
	for side in 2:
		var c:=Vector2(178+side*262,196)
		var arm:=96. if side==0 else 32.
		shadow(c+Vector2(0,152),60)
		stroke(ellipse_path(c+Vector2(0,148),arm*.9,13),1.4,RED if side else SLATE)
		pipe([c+Vector2(-6,146),c+Vector2(-9,96),c+Vector2(-2,46)],8.,Color("39404a"),1.5,12.)
		pipe([c+Vector2(8,120),c+Vector2(26,104),c+Vector2(4,52)],7.,Color("39404a"),1.5,11.) if side==0 else pipe([c+Vector2(6,146),c+Vector2(9,96),c+Vector2(3,46)],8.,Color("39404a"),1.5,11.)
		lathe(c+Vector2(0,74),supple([[44 if side else 60,0],[22,26],[14,40],[22,66],[20,92],[9,100]]),RED.lightened(.08),false,.24)
		for s:float in [-1.,1.]:
			if side==0:
				pipe([c+Vector2(s*18,-10),c+Vector2(s*62,-20),c+Vector2(s*arm,-26)],6.,Color("e3b48a"))
				orb(c+Vector2(s*(arm+8),-28),10,BRASS)
			else:
				pipe([c+Vector2(s*18,-10),c+Vector2(s*32,14),c+Vector2(s*10,18)],6.,Color("e3b48a"))
				orb(c+Vector2(s*8,14),10,BRASS)
		orb(c+Vector2(0,-46),19,Color("e3b48a"))
		draw_colored_polygon(PackedVector2Array(ellipse_path(c+Vector2(0,-50),20,19,0.,PI,TAU,18)),tone(WOOD,.3))
		orb(c+Vector2(0,-70),7,tone(WOOD,.3),Callable(),1.2)
		for k in 1+side*3: arrow(c+Vector2(-arm*.9-14,-92-k*9),c+Vector2(arm*.9+14,-92-k*9),RED if side else SLATE,2.2,-.12)
	note(Vector2(178,384),"bras ouverts : lent",19)
	note(Vector2(440,384),"bras serrés : rapide",19)

func p_law_kepler():
	paper(OCHRE)
	var c:=Vector2(308,196)
	var a:=236.
	var b:=138.
	var focus:=c+Vector2(-sqrt(a*a-b*b),0)
	for item:Array in [[PI-.62,PI+.62,GOLD],[-.17,.17,AZURE]]:
		var fan:=[focus]
		for k in 17:
			var e:=lerpf(item[0],item[1],k/16.)
			fan.append(c+Vector2(cos(e)*a,sin(e)*b))
		draw_colored_polygon(PackedVector2Array(fan),Color(item[2],.62))
		contour(fan,1.6)
	stroke(ellipse_path(c,a,b),2.4)
	sun(focus,27,GOLD,18)
	for e in [PI-.62,PI+.62]: earth(c+Vector2(cos(e)*a,sin(e)*b),13)
	for e in [-.17,.17]: earth(c+Vector2(cos(e)*a,sin(e)*b),13)
	arrow(c+Vector2(cos(PI-.9)*a,sin(PI-.9)*b)+Vector2(-20,22),c+Vector2(cos(PI-.5)*a,sin(PI-.5)*b)+Vector2(-26,14),RED,3.)
	arrow(c+Vector2(a+20,40),c+Vector2(a+24,-6),RED,2.2)
	note(Vector2(150,48),"vite, tout près",20)
	note(Vector2(500,48),"lentement, au loin",20)
	note(Vector2(308,380),"les deux parts ont la même surface",19)

func p_law_fusion():
	paper(GOLD,.24)
	var c:=Vector2(196,204)
	soft(c,230,Color(GOLD,.45))
	draw_colored_polygon(round_shape(c,150,1.,64),Color("e59a4a"))
	draw_colored_polygon(round_shape(c,116,1.,64),Color("eeb655"))
	draw_colored_polygon(round_shape(c,70,1.,64),Color("f6d58c"))
	soft(c,60,CREAM)
	for i in 40:
		var a:=TAU*i/40.
		stroke([c+Vector2.from_angle(a)*74,c+Vector2.from_angle(a+random.randf_range(-.05,.05))*112],1.1,Color(RED,.6),1.4)
	for i in 14:
		var a:=TAU*i/14.
		stroke(ellipse_path(c+Vector2.from_angle(a)*133,13,11,a,0.,PI*1.6),1.6,Color(RED,.75),.4)
	for r in [70.,116.,150.]: ring(c,r,1.8)
	leader(c+Vector2(30,-40),Vector2(380,66),"cœur : la fusion")
	leader(c+Vector2(94,-16),Vector2(380,102),"la lumière voyage")
	leader(c+Vector2(134,20),Vector2(380,138),"le gaz bouillonne")
	for i in 4: proton(Vector2(396+i%2*36,214+floori(i/2.)*36),14)
	arrow(Vector2(456,232),Vector2(500,232),RED,3.)
	pack(Vector2(546,232),2,2,14)
	rays(Vector2(546,232),42,62,14,GOLD,2.4)
	note(Vector2(414,298),"4 hydrogènes",18)
	note(Vector2(546,318),"1 hélium",18)
	note(Vector2(480,366),"E = mc²",28,RED)

func p_law_radiation():
	sky(GOLD,46)
	sun(Vector2(70,206),50,GOLD,26,1.7)
	for i in 5: wave(Vector2(158,110+i*48),Vector2(376,110+i*48),5.,10.,Color(GOLD,.9),2.2)
	for i in 5: arrow(Vector2(364,110+i*48),Vector2(394,110+i*48),GOLD,2.2)
	var sail:=PackedVector2Array(curve([Vector2(412,70),Vector2(440,140),Vector2(448,206),Vector2(440,272),Vector2(412,342)],8))
	var back:=Array(sail)
	back.reverse()
	draw_polygon(sail+PackedVector2Array(back.map(func(p): return p+Vector2(-26,0))),[Color(CREAM,.92)])
	contour(Array(sail)+back.map(func(p): return p+Vector2(-26,0)),1.6)
	for i in range(4,30,5): stroke([sail[i],sail[i]+Vector2(-26,0)],1.,Color(INK,.45),.1)
	for y in [84.,206.,328.]: stroke([Vector2(430 if y!=206 else 448,y),Vector2(530,206)],1.5,CREAM,.1,false)
	block(526,194,30,24,14,BRASS)
	arrow(Vector2(572,250),Vector2(612,250),FLAME,4.)
	note(Vector2(474,378),"la lumière pousse la voile",19)

func p_law_relativity():
	sky(PLUM,50)
	var c:=Vector2(308,214)
	var sink:=func(p:Vector2)->Vector2:
		var d:=(p-c)/Vector2(1.,.42)
		return p+Vector2(0,150.*exp(-d.length_squared()/9800.))
	for i in 21:
		var x:=-60.+i*37.
		var path:=[]
		for k in 41: path.append(sink.call(Vector2(lerpf(x,308+(x-308)*1.35,k/40.),lerpf(110,322,k/40.))))
		stroke(path,1.2,Color(ICE,.62),.1,false)
	for j in 10:
		var y:=112.+j*23.
		var path:=[]
		for k in 61: path.append(sink.call(Vector2(-20+k*11,y)))
		stroke(path,1.2,Color(ICE,.62),.1,false)
	sun(c+Vector2(0,104),36,GOLD,22,1.6)
	var ray:=curve([Vector2(604,64),Vector2(440,152),Vector2(330,196),Vector2(200,182),Vector2(24,96)],14)
	stroke(Array(ray),3.2,GOLD,.1,false)
	arrow(ray[-4],ray[-1],GOLD,3.2)
	star(self,Vector2(596,66),13,GOLD,8)
	dashes([ray[-20],Vector2(560,22)],Color(CREAM,.7),1.6)
	star(self,Vector2(566,20),8,Color(CREAM,.7),6)
	eye(Vector2(38,66),22,1.)
	note(Vector2(150,362),"l’espace se creuse,",18)
	note(Vector2(150,384),"la lumière suit la pente",18)

func p_matter():
	sky(GOLD,40)
	var c:=Vector2(308,200)
	for k in 4: soft(c,170-k*34,Color(AZURE,.20))
	for i in 700:
		var d:=absf(random.randfn())*58.
		dot(c+Vector2.from_angle(random.randf()*TAU)*d,random.randf_range(.7,1.7),Color(Color("bcd6f0"),clampf(1.1-d/170.,.08,.9)))
	soft(c,30,Color(GOLD,.9))
	proton(c,13)
	leader(c+Vector2(12,-6),Vector2(476,120),"noyau",20)
	leader(c+Vector2(-84,62),Vector2(150,330),"nuage de l’électron",20)

func p_bigbang():
	sky(FLAME,20)
	var o:=Vector2(56,200)
	var top:=[]
	var low:=[]
	for i in 41:
		var t:=i/40.
		var x:=lerpf(56,590,t)
		var r:=2.+128.*pow(minf(1.,t*3.4),.55)+46.*pow(t,2.4)
		top.append(Vector2(x,200-r))
		low.append(Vector2(x,200+r))
	for i in 40:
		var t:=i/40.
		var color:=Color("fff3cf").lerp(FLAME,minf(1.,t*7.)).lerp(Color("5a3a52"),clampf(t*4.-.5,0.,1.)).lerp(Color("243247"),clampf(t*2.2-.6,0.,1.))
		draw_colored_polygon([top[i],top[i+1],low[i+1],low[i]],color)
	stroke(top,1.8,CREAM,.2,false)
	stroke(low,1.8,CREAM,.2,false)
	for x in [118.,200.,330.,460.,590.]:
		var i:=int((x-56)/534.*40)
		stroke(ellipse_path(Vector2(x,200),(200-top[i].y)*.14,200-top[i].y),1.1,Color(CREAM,.5),.1,false)
	soft(o,46,Color.WHITE)
	rays(o,14,44,16,GOLD,2.)
	for i in 90:
		var p:=Vector2(random.randf_range(120,205),200+random.randf_range(-100,100))
		dot(p,random.randf_range(.8,2.),Color(CREAM,.7))
	for i in 16: sun(Vector2(random.randf_range(226,320),200+random.randf_range(-116,116)),random.randf_range(2.5,5.),[GOLD,Color("bcd2ea")][i%2],8,2.)
	for i in 12:
		var p:=Vector2(random.randf_range(350,560),200+random.randf_range(-126,126))
		if i%3: spiral(p,random.randf_range(16,30),random.randf_range(.4,.9),random.randf()*3.,Color("cfd8e8"),2,3.4,.2)
		else: ellip(p,random.randf_range(9,16))
	note(Vector2(96,372),"le début",18)
	note(Vector2(270,390),"premières étoiles",18)
	note(Vector2(500,390),"aujourd’hui",18)

# ---- Les dix-huit premières expériences ----

func p_exp_0():
	# L'atome minimal : l'hydrogène.
	paper(AZURE)
	atom(Vector2(308,196),150,1,0,1,24)
	leader(Vector2(330,188),Vector2(476,96),"proton  +",22)
	leader(Vector2(436,236),Vector2(496,318),"électron  –",22)
	note(Vector2(96,350),"H",64,RED)

func p_exp_1():
	# Trois isotopes de l'hydrogène.
	paper(SLATE)
	floor_at(330)
	for i in 3:
		var c:=Vector2(112+i*196,184)
		shadow(c+Vector2(0,148),80)
		lathe(c+Vector2(0,144),[[52,0],[54,5],[54,14],[40,20]],WOOD)
		atom(c,82,1,i,1,15)
		note(c+Vector2(0,196),["H-1","H-2","H-3"][i],24)

func p_exp_2():
	# Les pièces de l'eau.
	paper(AZURE,.24)
	molecule(Vector2(210,164),"H2O",62)
	note(Vector2(210,174),"O",34,CREAM)
	for s:float in [-1.,1.]: note(Vector2(210+s*78,236),"H",28)
	arrow(Vector2(330,196),Vector2(400,196),RED,3.)
	var drop:=PackedVector2Array(curve([Vector2(486,74),Vector2(452,150),Vector2(424,214),Vector2(440,274),Vector2(486,300),Vector2(532,274),Vector2(548,214),Vector2(520,150),Vector2(486,74)],7))
	draw_colored_polygon(drop,Color("8fb9c6"))
	soft(Vector2(510,250),62,Color(tone(AZURE,.2),.6))
	soft(Vector2(462,200),30,Color(1,1,1,.8),46)
	contour(drop,2.)
	for i in 7: molecule(Vector2(464+i%3*24,212+floori(i/3.)*26),"H2O",7,i*1.3)
	note(Vector2(486,346),"une goutte en contient",18)
	note(Vector2(486,368),"des milliers de milliards de milliards",16)

func p_exp_3():
	# Neutralité : autant de + que de −.
	paper()
	var pans:=balance(Vector2(308,110),178,0.,240)
	for i in 5: proton(pans[0]+Vector2(-34+i%3*34+(17 if i>2 else 0),-8-floori(i/3.)*27),15)
	for i in 5: electron(pans[1]+Vector2(-34+i%3*34+(17 if i>2 else 0),-4-floori(i/3.)*24),11)
	note(pans[0]+Vector2(0,56),"5 charges +",20)
	note(pans[1]+Vector2(0,56),"5 charges –",20)
	note(Vector2(308,72),"0",34,RED)

func p_exp_4():
	# La chaîne : collecteur, condenseur, réservoir.
	paper(SLATE)
	floor_at(340)
	for x in [116.,308.,500.]: shadow(Vector2(x,344),84)
	lathe(Vector2(116,336),[[22,0],[24,40],[18,60],[16,86],[78,160],[82,166],[82,176]],BRASS,true)
	grains(Rect2(50,30,132,120),50,tone(OCHRE,.35),1.2,3.2)
	pipe([Vector2(136,306),Vector2(186,300),Vector2(214,236),Vector2(256,214)],8.,COPPER)
	lathe(Vector2(308,336),supple([[50,0],[58,14],[58,120],[40,150],[20,164],[20,176]]),STEEL)
	for y in [40.,80.,120.]: pipe([Vector2(246,336-y),Vector2(370,326-y)],5.,AZURE,1.2)
	for i in 5: stroke([Vector2(296+i*6,130-i%2*10),Vector2(296+i*6,144-i%2*10)],2.,AZURE)
	pipe([Vector2(362,288),Vector2(404,306),Vector2(438,270),Vector2(462,206)],8.,COPPER)
	soft(Vector2(500,280),60,Color(OCHRE,.95),52)
	glass(Vector2(500,336),[[58,0],[62,8],[62,130]])
	lathe(Vector2(500,334),[[56,0],[60,8],[60,70]],OCHRE)
	for i in 3: note(Vector2(116+i*192,382),["1 · collecter","2 · condenser","3 · garder"][i],19)

func p_exp_5():
	# Bilan de réaction : 2 H₂ + O₂ → 2 H₂O.
	paper(AZURE)
	for y in [118.,196.]: molecule(Vector2(92,y),"H2",24,.3)
	molecule(Vector2(224,158),"O2",28,-.2)
	note(Vector2(158,170),"+",38)
	arrow(Vector2(296,158),Vector2(372,158),RED,4.)
	soft(Vector2(334,120),30,Color(FLAME,.8))
	for i in 5: stroke([Vector2(334,120)+Vector2.from_angle(-PI+PI*i/4.)*14,Vector2(334,120)+Vector2.from_angle(-PI+PI*i/4.)*30],2.4,FLAME)
	for y in [92.,196.]: molecule(Vector2(486,y),"H2O",32)
	stroke([Vector2(36,272),Vector2(580,272)],1.4)
	note(Vector2(158,322),"4 H   et   2 O",26)
	note(Vector2(486,322),"4 H   et   2 O",26)
	note(Vector2(334,322),"=",34,RED)
	note(Vector2(308,372),"rien ne se perd, tout se range autrement",19)

func p_exp_6():
	# Protocole des débris : 2 + 3 d'un côté, 5 de l'autre.
	paper()
	var pans:=balance(Vector2(308,104),178,0.,248)
	rock(pans[0]+Vector2(-27,-14),19,STONE)
	rock(pans[0]+Vector2(20,-18),24,Color("a5604a"),1.)
	rock(pans[1]+Vector2(0,-26),36,STEEL,.6)
	note(pans[0]+Vector2(-28,56),"2",28)
	note(pans[0]+Vector2(0,56),"+",28)
	note(pans[0]+Vector2(28,56),"3",28)
	note(pans[1]+Vector2(0,56),"5",28)

func p_exp_7():
	# Chaîne parallèle : quatre machines, un même débit final.
	paper(LEAFY)
	pipe([Vector2(66,48),Vector2(66,358)],11.,STEEL)
	pipe([Vector2(526,48),Vector2(526,300)],13.,STEEL)
	for i in 4:
		var y:=74.+i*84.
		var on:=i!=1
		pipe([Vector2(76,y),Vector2(514,y)],[4.,6.,8.,10.][i],COPPER if on else tone(STONE,.7),1.4)
		block(224,y-28,104+i*10,50,24,[BRASS,STONE,COPPER,STEEL][i])
		gear(Vector2(262,y-3),18,11,BRASS if on else STONE,i)
		note(Vector2(302+i*4,y+7),["A","B","C","D"][i],27,INK if on else Color(INK,.45))
		for k in 3 if on else 0: arrow(Vector2(356+k*46+i*6,y-20-i*2),Vector2(378+k*46+i*6,y-20-i*2),RED,2.)
	lathe(Vector2(526,374),[[40,0],[44,6],[44,66]],BRASS,true)
	soft(Vector2(526,310),38,Color(OCHRE,.95),9)
	note(Vector2(120,34),"budget 17",19)

func p_exp_8():
	# Les orbites : quatre fois plus grand, huit fois plus long.
	sky(OCHRE,50)
	var c:=Vector2(308,196)
	for item:Array in [[66.,24.,1.],[264.,140.,8.]]:
		stroke(ellipse_path(c,item[0],item[0]*.56),1.8,Color(CREAM,.85),.2,false)
	for i in 8: orb(c+Vector2(cos(TAU*i/8.)*264,sin(TAU*i/8.)*148),4.,CREAM,Callable(),0.)
	sun(c,20,GOLD,18,1.7)
	orb(c+Vector2(66,0).rotated(-.5)*Vector2(1,.56),9,FLAME)
	giant(c+Vector2(cos(-.62)*264,sin(-.62)*148),20,true)
	stroke([c+Vector2(0,28),c+Vector2(66,28)],2.,GOLD,.1,false)
	note(c+Vector2(33,52),"1",21,GOLD)
	stroke([c+Vector2(0,166),c+Vector2(264,166)],2.,GOLD,.1,false)
	note(c+Vector2(132,190),"4",21,GOLD)
	note(Vector2(92,46),"P² ∝ a³",30,GOLD)

func p_exp_9():
	# La lumière des étoiles : 1, 4, 9 carreaux.
	paper(GOLD,.24)
	var o:=Vector2(64,206)
	soft(o,80,Color(GOLD,.7))
	for item:Array in [[158.,30.,1],[318.,60.,2],[478.,90.,3]]:
		var x:float=item[0]
		var h:float=item[1]
		var d:=h*.36
		var a:=[Vector2(x-d,206-h+d*.6),Vector2(x+d,206-h-d*.6),Vector2(x+d,206+h-d*.6),Vector2(x-d,206+h+d*.6)]
		draw_colored_polygon(PackedVector2Array(a),Color(GOLD.lerp(CREAM,.15),[.95,.62,.36][int(item[2])-1]))
		for k in range(1,item[2]):
			var t:float=float(k)/item[2]
			stroke([a[0].lerp(a[1],t),a[3].lerp(a[2],t)],1.4,INK,.2,false)
			stroke([a[0].lerp(a[3],t),a[1].lerp(a[2],t)],1.4,INK,.2,false)
		contour(a,2.)
		note(Vector2(x,358),["1","4","9"][int(item[2])-1],28)
	for k in [[-1.,-1.],[1.,-1.],[1.,1.],[-1.,1.]]: stroke([o,Vector2(478+k[0]*32,206+k[1]*90-k[0]*19)],1.3,Color(RED,.75),.1,false)
	sun(o,22,GOLD,18,1.7)
	note(Vector2(560,214),"×3",22)
	note(Vector2(398,120),"×2",22)

func p_exp_10():
	# Un photon en voyage : 2 + 5 + 9 années-lumière.
	sky(GOLD,40)
	var x:=60.
	for i in 3:
		var long:float=[2.,5.,9.][i]*31.
		draw_polygon([Vector2(x,120),Vector2(x+long,120),Vector2(x+long,250),Vector2(x,250)],[Color([AZURE,PLUM,LEAFY][i],.40)])
		if i==1: cloud(Vector2(x+long*.5,186),70,56,PLUM,10,20)
		contour([Vector2(x,120),Vector2(x+long,120),Vector2(x+long,250),Vector2(x,250)],1.4)
		note(Vector2(x+long*.5,284),["2","5","9"][i],28)
		x+=long
	wave(Vector2(60,186),Vector2(536,186),9.,22.,GOLD,2.8)
	soft(Vector2(546,186),28,GOLD)
	star(self,Vector2(546,186),12,CREAM,8)
	star(self,Vector2(46,186),16,GOLD,8)
	note(Vector2(308,72),"2 + 5 + 9 = 16 années",27,GOLD)
	note(Vector2(308,344),"une année-lumière se parcourt en un an",19)

func p_exp_11():
	# Le destin du Soleil.
	sky(FLAME,40)
	sun(Vector2(72,190),23,GOLD,18,1.7)
	sun(Vector2(232,190),72,FLAME,24,1.32)
	nebula(Vector2(414,190),72)
	soft(Vector2(558,190),36,Color("dfe9f5",.8))
	orb(Vector2(558,190),9,Color("eef4f8"))
	arrow(Vector2(110,190),Vector2(140,190),CREAM,2.6)
	arrow(Vector2(322,190),Vector2(346,190),CREAM,2.6)
	arrow(Vector2(498,190),Vector2(526,190),CREAM,2.6)
	for i in 4: note(Vector2([72,232,414,558][i],320),["Soleil","géante rouge","nébuleuse","naine blanche"][i],19)

func p_exp_12():
	# Densité extrême : dix fois plus petit, mille fois plus dense.
	paper(SLATE)
	var pans:=balance(Vector2(308,104),182,0.,248)
	orb(pans[0]+Vector2(0,-34),44,Color("b9a98a"),func(): for i in 26: dot(pans[0]+Vector2(0,-34)+Vector2.from_angle(random.randf()*TAU)*random.randf()*38,random.randf_range(1.5,4.),Color(INK,.28)))
	soft(pans[1]+Vector2(0,4),20,Color(CREAM,.9))
	orb(pans[1]+Vector2(0,5),5.,Color("3b4046"))
	note(pans[0]+Vector2(0,56),"rayon 10",20)
	note(pans[1]+Vector2(0,56),"rayon 1",20)
	note(Vector2(308,74),"même masse",21,RED)

func p_exp_13():
	# Le combustible de la fusion : deutérium et tritium.
	paper(FLAME,.22)
	pack(Vector2(94,122),1,1,24)
	pack(Vector2(94,276),1,2,24)
	note(Vector2(94,66),"deutérium",20)
	note(Vector2(94,352),"tritium",20)
	arrow(Vector2(154,140),Vector2(248,184),INK,3.)
	arrow(Vector2(154,262),Vector2(248,216),INK,3.)
	soft(Vector2(300,200),96,Color(GOLD,.9))
	rays(Vector2(300,200),24,82,26,FLAME,2.6)
	dot(Vector2(300,200),12,Color.WHITE)
	arrow(Vector2(356,184),Vector2(440,140),INK,3.)
	arrow(Vector2(356,216),Vector2(448,268),INK,3.)
	pack(Vector2(504,118),2,2,24)
	neutron(Vector2(492,292),24)
	note(Vector2(504,200),"hélium",20)
	note(Vector2(492,352),"un neutron",20)

func p_exp_14():
	# L'effondrement massif : les couches, puis la chute.
	sky(FLAME,40)
	var c:=Vector2(180,200)
	var tints:=[Color("bcd2ea"),GOLD,Color("c9d39a"),AZURE,PLUM,Color("6b6f75")]
	soft(c,210,Color("bcd2ea",.3))
	for k in 6: draw_colored_polygon(round_shape(c,146-k*24,1.,56),tints[k])
	draw_texture_rect(dusk,Rect2(c-Vector2.ONE*146,Vector2.ONE*292),false,Color(1,1,1,.55))
	for k in 6:
		ring(c,146-k*24,1.4,INK)
		note(c+Vector2(0,-125+k*24) if k<5 else c+Vector2(0,8),["H","He","C","Ne","O","Fe"][k],19,INK if k<5 else CREAM)
	arrow(Vector2(342,200),Vector2(384,200),GOLD,4.)
	var b:=Vector2(492,200)
	soft(b,130,Color(FLAME,.7))
	for k in 34: stroke([b+Vector2.from_angle(TAU*k/34.)*random.randf_range(30,44),b+Vector2.from_angle(TAU*k/34.)*random.randf_range(76,108)],2.4,[GOLD,CREAM,FLAME][k%3],.4)
	soft(b,40,Color("dcecff"))
	orb(b,9,Color("cfe0f0"))
	note(Vector2(492,352),"le cœur s’effondre, le reste s’envole",17)

func p_exp_15():
	# Horizon des événements : quatre fois la masse, quatre fois le rayon.
	sky(PLUM,50)
	for item:Array in [[Vector2(140,190),20.,"3 Soleils"],[Vector2(424,190),80.,"12 Soleils"]]:
		var c:Vector2=item[0]
		var r:float=item[1]
		soft(c,r*2.2,Color(FLAME,.5))
		ring(c,r*1.22,r*.10+1.,Color("ffd48a"))
		draw_colored_polygon(round_shape(c,r,1.,56),Color("08070b"))
		stroke([c,c+Vector2(r,0)],2.,GOLD,.1,false)
		note(Vector2(c.x,342),item[2],21)
	for k in 5:
		var y:=70.+k*18.
		stroke(curve([Vector2(612,y),Vector2(560,y+2),Vector2(530,y+16),Vector2(424,190)+Vector2.from_angle(-1.02+k*.13)*92]),1.6,Color(GOLD,.8),.1)
	note(Vector2(140,146),"r",20,GOLD)
	note(Vector2(462,224),"4 r",24,GOLD)

func p_exp_16():
	# Décalage spectral : de 400 à 600 nanomètres.
	paper(AZURE)
	wave(Vector2(40,84),Vector2(576,84),20.,14.,Color("6a5aa0"),3.2)
	spectrum(Rect2(40,128,536,44),[.12,.24])
	wave(Vector2(40,266),Vector2(576,266),20.,9.33,Color("d08a35"),3.2)
	spectrum(Rect2(40,310,536,44),[.62,.80])
	arrow(Vector2(104,176),Vector2(372,304),RED,3.)
	note(Vector2(500,200),"émise : 400 nm",20)
	note(Vector2(500,226),"reçue : 600 nm",20)
	note(Vector2(136,232),"z = 0,5",26,RED)

func p_exp_17():
	# Cartographie cosmique : des récepteurs quadrillent le ciel.
	sky(LEAFY,30)
	for i in 6:
		for j in 3:
			var cell:=Rect2(44+i*89,28+j*62,85,58)
			draw_rect(cell,Color(GOLD if (i+j*2)%5<3 else AZURE,.22))
			draw_rect(cell,Color(CREAM,.55),false,1.2,true)
			if (i*3+j)%4==0: spiral(cell.get_center(),22,.6,i,Color("cfd8e8"),2,3.2,.2)
			elif (i+j)%3==0: ellip(cell.get_center(),13)
			else: grains(cell.grow(-10),6,CREAM,.8,1.8)
	var ground:=PackedVector2Array([Vector2(0,344),Vector2(200,332),Vector2(420,340),Vector2(616,330),Vector2(616,400),Vector2(0,400)])
	draw_colored_polygon(ground,Color("55604c"))
	stroke([ground[0],ground[1],ground[2],ground[3]],1.8)
	for i in 3:
		var p:=Vector2(130+i*178,340)
		var s:float=[.8,1.05,.9][i]
		for k:float in [-1.,1.]: rod(p+Vector2(k*20*s,0),p+Vector2(0,-44*s),3.,STEEL,-1.,1.1)
		var dish:=PackedVector2Array(curve([p+Vector2(-52,-92)*s,p+Vector2(-34,-52)*s,p+Vector2(8,-40)*s,p+Vector2(46,-62)*s],8))
		draw_colored_polygon(dish,tone(CREAM,.55))
		contour(dish,1.8)
		stroke([p+Vector2(-4,-52)*s,p+Vector2(-14,-104)*s],2.,CREAM,.1,false)
		orb(p+Vector2(-14,-106)*s,5*s,RED,Callable(),1.)

# ---- Les soixante-quatre expériences suivantes ----

func p_exp_18():
	# E09 : trois familles minérales.
	paper()
	floor_at(322)
	for i in 3:
		var c:=Vector2(116+i*192,206)
		shadow(c+Vector2(0,120),76)
		lathe(c+Vector2(0,116),[[44,0],[46,5],[30,14],[26,30]],WOOD)
		rock(c,64,[Color("5b554e"),STONE,STEEL][i],i*.7)
		# Coupe polie, pour voir la matière dedans.
		var cut:=round_shape(c+Vector2(6,8),34,.92,30)
		draw_colored_polygon(cut,[Color("463f3a"),Color("c2a985"),Color("c3ced2")][i])
		for k in 26:
			var p:Vector2=c+Vector2(6,8)+Vector2.from_angle(random.randf()*TAU)*sqrt(random.randf())*28
			match i:
				0: dot(p,random.randf_range(1.,3.4),[Color("8a7f6e"),Color("2b2622"),Color("6d7f6a")][k%3])
				1: draw_colored_polygon(round_shape(p,random.randf_range(2.,5.),1.,5),[LEAFY,Color("8a6a4a"),CREAM][k%3])
				2: stroke([p-Vector2(8,8),p+Vector2(8,8)] if k%2 else [p-Vector2(8,-8),p+Vector2(8,-8)],1.,Color(INK,.35),.1)
		contour(cut,1.6)
		note(c+Vector2(0,150),["carboné","rocheux","métallique"][i],22)
		note(c+Vector2(0,174),["argiles et carbone","silicates","fer et nickel"][i],17,RED)

func p_exp_19():
	# E10 : la glace qui s'échappe.
	sky(AZURE,46)
	sun(Vector2(40,60),34,GOLD,20,1.7)
	var c:=Vector2(280,226)
	for k in 9:
		var a:=-2.95+k*.30
		var p:=c+Vector2.from_angle(a)*92
		for j in 7: soft(p+Vector2.from_angle(a)*j*15+Vector2(j*j*1.6,0),12+j*4.5,Color(ICE,.30-j*.032))
		for j in 6: dot(p+Vector2.from_angle(a+random.randf_range(-.12,.12))*random.randf_range(8,90)+Vector2(random.randf_range(0,26),0),random.randf_range(.9,2.4),CREAM)
	rock(c,104,Color("6d645b"),.4)
	var cut:=round_shape(c+Vector2(18,22),62,.92,40)
	draw_colored_polygon(cut,ICE)
	draw_texture_rect(dusk,Rect2(c+Vector2(-44,-35),Vector2(124,114)),false,Color(1,1,1,.4))
	for i in 46: dot(c+Vector2(18,22)+Vector2.from_angle(random.randf()*TAU)*sqrt(random.randf())*Vector2(56,50),random.randf_range(1.4,4.6),Color("6d645b"))
	contour(cut,1.8,INK)
	leader(c+Vector2(50,34),Vector2(446,300),"glace")
	leader(c+Vector2(84,-34),Vector2(446,196),"croûte de poussière")
	leader(c+Vector2(6,-146),Vector2(400,52),"vapeur")

func p_exp_20():
	# E11 : tri par densité.
	paper(AZURE)
	floor_at(356)
	shadow(Vector2(308,360),230)
	draw_polygon([Vector2(124,96),Vector2(492,96),Vector2(492,346),Vector2(124,346)],[Color("a9c9cd"),Color("a9c9cd"),Color("5f8595"),Color("5f8595")])
	for y in [178.,262.]: stroke([Vector2(124,y),Vector2(492,y)],1.2,Color(CREAM,.6),.8)
	soft(Vector2(200,120),70,Color(1,1,1,.4),20)
	rock(Vector2(190,112),30,Color("d9cfb4"),.2)
	rock(Vector2(300,218),28,STONE,.8)
	rock(Vector2(420,312),27,STEEL,1.4)
	rock(Vector2(252,322),20,Color("7a7f86"),.4)
	rock(Vector2(388,206),18,Color("a5604a"),.4)
	contour([Vector2(124,60),Vector2(492,60),Vector2(492,348),Vector2(124,348)],2.6)
	stroke([Vector2(140,76),Vector2(140,330)],4.,Color(1,1,1,.5),.2)
	for i in 3: words(Vector2(506,[118.,222.,318.][i]),["1","2","5"][i],25,RED)
	note(Vector2(308,40),"le plus dense descend",20)

func p_exp_21():
	# E12 : le chemin de minerai.
	paper(LEAFY,.24)
	var peaks:=[[Vector2(170,170),92.],[Vector2(330,140),112.],[Vector2(462,210),84.]]
	for item:Array in peaks:
		var p:Vector2=item[0]
		var h:float=item[1]
		var hill:=PackedVector2Array([p+Vector2(-h*.8,h*.62),p+Vector2(-h*.30,-h*.12),p+Vector2(0,-h*.60),p+Vector2(h*.24,-h*.20),p+Vector2(h*.82,h*.62)])
		draw_polygon(hill,[tone(STONE,.6),tone(STONE,.72),tone(STONE,.9),tone(STONE,.5),tone(STONE,.3)])
		contour(hill,1.8)
		hatch(PackedVector2Array([hill[2],hill[3],hill[4],p+Vector2(h*.14,h*.62)]),1.,6.,1.1)
	var mine:=Vector2(60,310)
	var forge:=Vector2(556,300)
	dashes(Array(curve([mine,Vector2(190,200),Vector2(330,176),Vector2(450,190),forge],12)),Color(INK,.55),2.4)
	var path:=curve([mine,Vector2(140,352),Vector2(256,300),Vector2(360,346),Vector2(462,318),forge],12)
	stroke(Array(path),5.,RED,.3,false)
	for p:Vector2 in [Vector2(140,352),Vector2(256,300),Vector2(360,346),Vector2(462,318)]: orb(p,8,CREAM,Callable(),1.6)
	block(30,284,40,34,20,WOOD)
	draw_rect(Rect2(40,294,20,24),INK)
	block(538,270,40,40,22,COPPER)
	rod(Vector2(572,262),Vector2(572,230),6.,STONE)
	soft(Vector2(578,216),16,Color(STONE,.7))
	block(232,268,40,20,14,BRASS,1.4)
	for x in [240.,264.]: orb(Vector2(x,292),6,STEEL,Callable(),1.2)
	for i in 4: rock(Vector2(238+i*9,264),6,STEEL,i,1.)
	note(Vector2(308,388),"plus d’étapes, et pourtant moins d’effort",18)

func p_exp_22():
	# E13 : recycler sans gaspiller.
	paper()
	floor_at(344)
	for i in 3:
		var x:=112.+i*196.
		shadow(Vector2(x,348),88)
		lathe(Vector2(x,342),[[48,0],[50,6],[66,96],[70,100],[70,110]],[AZURE,COPPER,STONE][i],true)
		for k in 9:
			var p:=Vector2(x-40+k%5*20+random.randf_range(-4,4),226-floori(k/5.)*18+random.randf_range(-3,3))
			match i:
				0: crystal(p,15,ICE,random.randf_range(-.6,.6))
				1: block(p.x-10,p.y-7,20,12,8,[BRASS,STEEL,COPPER][k%3],1.2)
				2: rock(p,12,STONE,k,1.2)
		note(Vector2(x,316),["eau","métaux","roche"][i],24,CREAM if i<2 else INK)
	rock(Vector2(308,74),40,Color("8f877a"),.2)
	for i in 3: arrow(Vector2(308+(i-1)*44,92),Vector2(112+i*196+(1-i)*10,186),RED,2.6,(i-1)*.10)

func p_exp_23():
	# E14 : les pics du détecteur.
	paper(AZURE)
	var area:=Rect2(196,54,374,206)
	plot(area,"énergie","rayons reçus")
	var path:=[]
	for i in 121:
		var t:=i/120.
		var y:=.07+.03*sin(t*31.)
		for peak in [[.18,.78],[.40,.40],[.62,.92],[.84,.30]]: y+=peak[1]*exp(-pow((t-peak[0])/.022,2.))
		path.append(area.position+Vector2(area.size.x*t,area.size.y*(1.-y*.92)))
	draw_colored_polygon(PackedVector2Array(path+[area.end,area.position+Vector2(0,area.size.y)]),Color(FLAME,.30))
	stroke(path,2.6,RED,.1,false)
	for i in 4: note(area.position+Vector2(area.size.x*[.18,.40,.62,.84][i],[22.,102.,4.,122.][i]),["Mg","Si","Fe","Ni"][i],20)
	floor_at(368,WOOD,30,300)
	rock(Vector2(96,336),36,STONE,.5)
	pipe([Vector2(30,176),Vector2(66,232)],13.,STEEL,1.6,17.)
	stroke([Vector2(70,240),Vector2(90,306)],2.,GOLD,.1,false)
	stroke([Vector2(98,300),Vector2(154,206)],2.,GOLD,.1,false)
	pipe([Vector2(150,214),Vector2(176,172)],15.,BRASS,1.6,11.)
	leader(Vector2(118,330),Vector2(196,328),"sans la toucher")

func p_exp_24():
	# E15 : le passage le plus étroit commande.
	paper(SLATE)
	var c:=AZURE
	pipe([Vector2(20,120),Vector2(140,120),Vector2(220,176)],24.,STEEL)
	pipe([Vector2(20,284),Vector2(140,284),Vector2(220,226)],24.,STEEL)
	pipe([Vector2(212,200),Vector2(290,200)],34.,STEEL,1.6,34.)
	pipe([Vector2(286,200),Vector2(320,200)],34.,STEEL,1.6,11.,false)
	pipe([Vector2(318,200),Vector2(400,200)],11.,COPPER,1.6,11.,false)
	pipe([Vector2(398,200),Vector2(434,200)],11.,STEEL,1.6,34.,false)
	pipe([Vector2(432,200),Vector2(600,200)],34.,STEEL,1.6,34.,false)
	for y in [120.,284.]: for k in 5: orb(Vector2(40+k*24,y+random.randf_range(-9,9)),6,GOLD,Callable(),1.)
	for k in 12: orb(Vector2(232+k%4*20,184+floori(k/4.)*16),6,GOLD,Callable(),1.)
	for k in 4: orb(Vector2(328+k*20,200),6,GOLD,Callable(),1.)
	for k in 5: orb(Vector2(452+k*30,200+random.randf_range(-12,12)),6,GOLD,Callable(),1.)
	arrow(Vector2(359,120),Vector2(359,176),RED,3.6)
	note(Vector2(359,104),"tout dépend d’ici",21,RED)
	note(Vector2(92,84),"4",26)
	note(Vector2(92,344),"4",26)
	note(Vector2(520,270),"3",26)

func p_exp_25():
	# E16 : le sac à dos.
	paper()
	floor_at(358)
	shadow(Vector2(170,362),120)
	pipe([Vector2(98,160),Vector2(66,220),Vector2(92,318)],9.,tone(WOOD,.4))
	pipe([Vector2(242,160),Vector2(274,220),Vector2(248,318)],9.,tone(WOOD,.4))
	lathe(Vector2(170,350),supple([[72,0],[84,20],[86,110],[74,170],[58,196]]),Color("9b7f52"),true,.24)
	pipe([Vector2(122,120),Vector2(170,86),Vector2(218,120)],6.,tone(WOOD,.35))
	rock(Vector2(146,138),24,STEEL,.4)
	rock(Vector2(194,134),28,Color("a5604a"),1.)
	block(124,248,92,70,8,tone(WOOD,.62))
	orb(Vector2(170,266),7,BRASS)
	for i in 4:
		var p:=Vector2(372+i%2*146,116+floori(i/2.)*160)
		rock(p,[42.,28.,34.,22.][i],[STONE,GOLD,COPPER,ICE][i],i)
		var tag:=[p+Vector2(34,20),p+Vector2(74,20),p+Vector2(86,34),p+Vector2(74,48),p+Vector2(34,48)]
		draw_colored_polygon(PackedVector2Array(tag),CREAM)
		contour(tag,1.4)
		note(p+Vector2(55,41),["9","6","5","3"][i],20,RED)
		stroke([p+Vector2(18,12),p+Vector2(36,30)],1.2)
	note(Vector2(446,388),"tout ne rentre pas",19)

func p_exp_26():
	# E17 : Saturne flotterait.
	paper(AZURE,.22)
	draw_polygon([Vector2(56,176),Vector2(560,176),Vector2(560,352),Vector2(56,352)],[Color("a6c8cd"),Color("a6c8cd"),Color("56798a"),Color("56798a")])
	giant(Vector2(210,166),62,true)
	draw_polygon([Vector2(56,186),Vector2(560,186),Vector2(560,352),Vector2(56,352)],[Color("a6c8cd",.42),Color("a6c8cd",.42),Color("56798a",.30),Color("56798a",.30)])
	stroke([Vector2(56,184),Vector2(120,180),Vector2(300,188),Vector2(420,181),Vector2(560,185)],2.4,CREAM,.8)
	earth(Vector2(440,312),36)
	for i in 6: ring(Vector2(430+random.randf_range(-20,30),256-i*12),2.+i%3,1.2,CREAM)
	pipe([Vector2(56,100),Vector2(56,356),Vector2(560,356),Vector2(560,100)],6.,STONE,1.6,-1.,false)
	note(Vector2(210,60),"Saturne : 0,7",20)
	note(Vector2(510,300),"Terre",20,CREAM)
	note(Vector2(510,322),"5,5",20,CREAM)

func p_exp_27():
	# E18 : la lune accélère en bas de sa course.
	sky(SLATE,46)
	var c:=Vector2(330,204)
	var a:=236.
	var b:=146.
	var f:=c+Vector2(-sqrt(a*a-b*b),0)
	stroke(ellipse_path(c,a,b),1.8,Color(CREAM,.8),.2,false)
	giant(f,48)
	for i in 14:
		var m:=TAU*i/14.+PI
		var e2:=m-PI
		for k in 9: e2=(m-PI)+.785*sin(e2)
		moon(c+Vector2(-cos(e2)*a,sin(e2)*b),9.)
	arrow(f+Vector2(-66,48),f+Vector2(-66,-48),GOLD,4.,-.30)
	arrow(c+Vector2(a+22,20),c+Vector2(a+22,-20),GOLD,2.,.2)
	note(Vector2(108,362),"périastre : vite",20,GOLD)
	note(Vector2(520,362),"loin : lentement",20)

func p_exp_28():
	# E19 : la lampe s'éloigne, l'éclat fond.
	paper(GOLD,.2)
	floor_at(328)
	lathe(Vector2(64,324),[[30,0],[32,6],[12,14],[10,64]],BRASS)
	var flame:=PackedVector2Array(curve([Vector2(64,196),Vector2(48,234),Vector2(64,258),Vector2(80,234),Vector2(64,196)],6))
	soft(Vector2(64,226),110,Color(GOLD,.75))
	draw_colored_polygon(flame,Color("fff0c0"))
	contour(flame,1.6,FLAME)
	for i in 3:
		var x:float=[190.,320.,540.][i]
		var shine:float=[1.,.42,.14][i]
		shadow(Vector2(x,330),44)
		rod(Vector2(x,286),Vector2(x,326),4.,WOOD)
		draw_colored_polygon(round_shape(Vector2(x,226),56,1.,48),tone(STONE,.5).lerp(Color("fff2c8"),shine))
		soft(Vector2(x,226),56,Color(GOLD,shine*.8))
		ring(Vector2(x,226),56,2.2)
		note(Vector2(x,234),["1","¼","1/25"][i],27)
	stroke([Vector2(64,360),Vector2(540,360)],1.6)
	for x in [64.,190.,320.,540.]: stroke([Vector2(x,352),Vector2(x,368)],1.8,INK,.1,false)
	note(Vector2(190,390),"1",19)
	note(Vector2(320,390),"2",19)
	note(Vector2(540,390),"5",19)

func p_exp_29():
	# E20 : trop lent, juste assez, trop vite.
	sky(AZURE,46)
	var c:=Vector2(300,236)
	earth(c,82)
	var tower:=c+Vector2(0,-92)
	block(tower.x-8,tower.y-4,16,16,8,STONE,1.2)
	rod(tower+Vector2(-8,-8),tower+Vector2(16,-11),5.,BRASS)
	stroke(curve([tower+Vector2(16,-10),tower+Vector2(52,-2),tower+Vector2(76,34),tower+Vector2(76,62)]),2.6,RED,.1,false)
	stroke(ellipse_path(c,118,118,0.,-PI*.5,PI*1.42),2.8,GOLD,.1,false)
	arrow(c+Vector2.from_angle(PI*1.38)*118,c+Vector2.from_angle(PI*1.44)*118,GOLD,2.8)
	stroke(curve([tower+Vector2(16,-10),Vector2(430,120),Vector2(520,84),Vector2(606,22)]),2.6,ICE,.1,false)
	arrow(Vector2(588,34),Vector2(610,18),ICE,2.6)
	note(Vector2(476,236),"trop lent",20,RED.lightened(.3))
	note(Vector2(120,132),"juste : l’orbite",20,GOLD)
	note(Vector2(512,136),"trop vite",20,ICE)

func p_exp_30():
	# E21 : le satellite et la Lune.
	sky(SLATE,46)
	var c:=Vector2(92,206)
	earth(c,46)
	stroke(ellipse_path(c,70,70,0.,-1.1,1.1),1.8,GOLD,.1,false)
	stroke(ellipse_path(c,452,452,0.,-.40,.40),1.6,Color(CREAM,.8),.1,false)
	var s:=c+Vector2(70,0)
	block(s.x-6,s.y-6,12,12,5,BRASS,1.1)
	for k:float in [-1.,1.]: shape(PackedVector2Array([s+Vector2(-5,k*10),s+Vector2(7,k*10),s+Vector2(7,k*26),s+Vector2(-5,k*26)]),Color("4f7488"),1.1)
	moon(c+Vector2(452,0),24)
	stroke([c+Vector2(0,112),c+Vector2(70,112)],2.4,GOLD,.1,false)
	stroke([c+Vector2(0,142),c+Vector2(452,142)],2.,CREAM,.1,false)
	note(c+Vector2(104,118),"1 jour",19,GOLD)
	note(c+Vector2(226,170),"9 fois plus loin : 27 jours",20)
	leader(s+Vector2(8,-20),Vector2(226,92),"satellite")
	note(Vector2(546,164),"Lune",20)

func p_exp_31():
	# E22 : le transit d'une planète.
	sky(GOLD,30,Rect2(0,220,W,180))
	sun(Vector2(308,112),84,GOLD,30,1.22)
	for i in 5: orb(Vector2(104+i*102,122),12,Color("231b1c"),Callable(),1.2)
	dashes([Vector2(40,122),Vector2(580,122)],Color(CREAM,.5),1.4)
	var area:=Rect2(60,250,500,110)
	draw_rect(area,Color(CREAM,.10))
	arrow(Vector2(60,366),Vector2(60,236),CREAM,1.8)
	arrow(Vector2(60,366),Vector2(576,366),CREAM,1.8)
	var path:=[]
	for i in 101:
		var x:=60.+i*5.
		var depth:=smoothstep(216.,240.,x)*(1.-smoothstep(376.,400.,x))
		path.append(Vector2(x,274+depth*54+random.randf_range(-1.2,1.2)))
	stroke(path,3.,GOLD,.1,false)
	note(Vector2(308,352),"un creux dans la lumière",19)
	words(Vector2(70,248),"éclat",17,CREAM)

func p_exp_32():
	# E23 : les plus proches vont le plus vite.
	sky(OCHRE,44)
	var c:=Vector2(40,206)
	sun(c,46,GOLD,24,1.6)
	for item:Array in [[150.,-.30,11.,STONE,150.,"Mercure : 47 km/s"],[262.,.22,17.,AZURE,96.,"Terre : 30 km/s"],[430.,-.16,28.,Color("6d8fc0"),18.,"Neptune : 5 km/s"]]:
		stroke(ellipse_path(c,item[0],item[0],0.,-1.25,1.25),1.4,Color(CREAM,.55),.1,false)
		var p:Vector2=c+Vector2.from_angle(item[1])*item[0]
		if item[0]==262.: earth(p,item[2])
		else: orb(p,item[2],item[3])
		var way:=Vector2.from_angle(item[1]-PI*.5)
		arrow(p+way*(item[2]+4),p+way*(item[2]+14+item[4]*.55),GOLD,3.)
	words(Vector2(208,170),"Mercure : 47 km/s",18,CREAM)
	words(Vector2(322,280),"Terre : 30 km/s",18,CREAM)
	words(Vector2(430,196),"Neptune : 5 km/s",18,CREAM)

func p_exp_33():
	# E24 : résonance 2:1.
	paper(OCHRE)
	var c:=Vector2(214,200)
	gear(Vector2(476,150),44,16,BRASS)
	gear(Vector2(476,274),84,32,COPPER,.1)
	note(Vector2(560,112),"2 tours",19)
	note(Vector2(560,372),"1 tour",19)
	giant(c,42)
	for r in [96.,152.]: stroke(ellipse_path(c,r,r),2.,pen,.2,false)
	orb(c+Vector2(0,-96),13,GOLD)
	orb(c+Vector2(0,-152),16,ICE)
	dashes([c+Vector2(0,-48),c+Vector2(0,-190)],RED,2.)
	arrow(c+Vector2.from_angle(-PI*.40)*96,c+Vector2.from_angle(-PI*.12)*96,RED,2.6,-.12)
	arrow(c+Vector2.from_angle(-PI*.42)*152,c+Vector2.from_angle(-PI*.30)*152,RED,2.6,-.08)
	note(Vector2(214,388),"elles se retrouvent toujours là",18)

func p_exp_34():
	# E25 : la couleur est un thermomètre.
	sky(PLUM,40)
	for i in 3:
		var c:=Vector2(112+i*196,150)
		sun(c,[34.,46.,60.][i],[Color("c9553a"),GOLD,Color("a9c4ea")][i],20,1.45)
		var x:=c.x
		glass(Vector2(x,376),[[14,0],[16,8],[8,22],[8,112],[5,118]])
		orb(Vector2(x,364),12,RED,Callable(),1.)
		draw_rect(Rect2(x-3.4,356-[26.,52.,92.][i],6.8,[26.,52.,92.][i]),RED)
		for k in 7: stroke([Vector2(x+10,350-k*13),Vector2(x+17,350-k*13)],1.4,CREAM,.1,false)
		words(Vector2(x+26,320),["3 000 °","5 800 °","20 000 °"][i],19,CREAM)

func p_exp_35():
	# E26 : la fusion du Soleil allège un peu la matière.
	paper(GOLD,.24)
	var pans:=balance(Vector2(308,104),180,-.055,248)
	for i in 4: proton(pans[0]+Vector2(-36+i*24,-4-i%2*18),14)
	pack(pans[1]+Vector2(0,-12),2,2,14)
	soft(Vector2(308,56),44,Color(GOLD,.8))
	for i in 5: wave(pans[1]+Vector2(-20+i*14,-56),pans[1]+Vector2(-70+i*36,-118),3.,4.,FLAME,1.8)
	note(pans[0]+Vector2(0,56),"4 hydrogènes",20)
	note(pans[1]+Vector2(0,56),"1 hélium",20)
	note(Vector2(308,70),"la différence devient lumière",20,RED)

func p_exp_36():
	# E27 : l'empreinte d'un gaz.
	paper(PLUM)
	block(30,190,60,90,22,WOOD)
	glass(Vector2(62,190),[[13,0],[15,6],[15,112],[8,124]])
	soft(Vector2(62,130),36,Color(PLUM.lightened(.3),.95),62)
	soft(Vector2(62,130),14,Color(1,.92,1,.95),54)
	stroke([Vector2(86,136),Vector2(228,190)],3.6,Color("f3e0ee"),.1,false)
	stroke([Vector2(86,136),Vector2(228,190)],1.2,INK,.1,false)
	prism(Vector2(254,190),52)
	for i in 5:
		var t:float=[.12,.30,.46,.62,.90][i]
		stroke([Vector2(276,184),Vector2(378,86+t*230)],3.,hue(t),.1,false)
	draw_rect(Rect2(380,60,54,280),Color("1a1a20"))
	for t in [.12,.30,.46,.62,.90]:
		soft(Vector2(407,86+t*230),30,Color(hue(t),.7),9)
		draw_rect(Rect2(382,84+t*230,50,4.4),hue(t).lightened(.25))
	contour([Vector2(380,60),Vector2(434,60),Vector2(434,340),Vector2(380,340)],2.)
	for i in 3: words(Vector2(454,126+i*44),["chaque gaz","a ses couleurs","à lui"][i],22,INK)
	note(Vector2(66,324),"hélium",20)

func p_exp_37():
	# E28 : les panneaux et les batteries.
	sky(AZURE,40)
	draw_colored_polygon(round_shape(Vector2(308,760),440,1.,120),Color("5f8fa3"))
	soft(Vector2(308,340),420,Color(ICE,.30),46)
	for i in 9: cloud(Vector2(20+i*72,372),40,9,CREAM,5)
	sun(Vector2(566,56),26,GOLD,18,1.7)
	rod(Vector2(120,190),Vector2(496,190),6.,STEEL)
	for i in 4:
		var x:=130.+i*104.+(26. if i>1 else 0.)
		for s:float in [-1.,1.]:
			var a:=[Vector2(x,190+s*10),Vector2(x+42,190+s*10),Vector2(x+42,190+s*96),Vector2(x,190+s*96)]
			draw_polygon(a,[Color("36566c"),Color("5a8299"),Color("5a8299"),Color("36566c")])
			for k in range(1,6): stroke([a[0].lerp(a[3],k/6.),a[1].lerp(a[2],k/6.)],1.,Color(CREAM,.6),.1,false)
			contour(a,1.4)
	lathe(Vector2(308,232),[[20,0],[24,6],[24,76],[16,86]],CREAM)
	block(286,196,44,20,12,BRASS,1.2)
	for i in 3: soft(Vector2(296+i*13,206),6,Color(LEAFY.lightened(.4),1.))
	leader(Vector2(320,206),Vector2(394,318),"batteries")

func p_exp_38():
	# E29 : l'équilibre d'une étoile.
	paper(GOLD,.24)
	var c:=Vector2(308,196)
	sun(c,92,GOLD,36,1.20)
	for i in 8:
		var a:=TAU*i/8.+.2
		arrow(c+Vector2.from_angle(a)*178,c+Vector2.from_angle(a)*118,SLATE,4.4)
		arrow(c+Vector2.from_angle(a+PI/8.)*36,c+Vector2.from_angle(a+PI/8.)*84,RED,4.)
	note(Vector2(86,70),"gravité",24,tone(SLATE,.3))
	note(Vector2(530,70),"pression",24,RED)
	stroke([Vector2(120,78),Vector2(166,112)],1.3)
	stroke([Vector2(494,78),Vector2(372,156)],1.3)

func p_exp_39():
	# E30 : le Soleil au milieu de sa vie.
	paper(OCHRE)
	var c:=Vector2(308,214)
	orb(c,154,CREAM)
	ring(c,140,1.6)
	var part:=[c]
	for k in 31: part.append(c+Vector2.from_angle(-PI*.5+TAU*.46*k/30.)*138)
	draw_colored_polygon(PackedVector2Array(part),Color(GOLD,.55))
	for i in 10:
		var a:=-PI*.5+TAU*i/10.
		stroke([c+Vector2.from_angle(a)*128,c+Vector2.from_angle(a)*140],2.4,INK,.1,false)
		note(c+Vector2.from_angle(a)*112+Vector2(0,7),str(i) if i else "10",20)
	var now:=-PI*.5+TAU*.46
	stroke([c-Vector2.from_angle(now)*22,c+Vector2.from_angle(now)*96],5.,RED,.1,false)
	sun(c,22,GOLD,16,1.6)
	note(Vector2(92,330),"4,6 milliards",20,RED)
	note(Vector2(92,352),"d’années",20,RED)
	sun(Vector2(536,120),13,GOLD,12)
	sun(Vector2(536,226),32,FLAME,18,1.4)
	orb(Vector2(536,318),6,CREAM)
	for y in [142.,272.]: arrow(Vector2(536,y+4),Vector2(536,y+28),INK,2.)

func p_exp_40():
	# E31 : le système double et son pivot.
	sky(PLUM,40)
	var p:=Vector2(238,196)
	sun(Vector2(118,196),52,GOLD,24,1.4)
	sun(Vector2(536,196),24,FLAME,18,1.6)
	stroke([Vector2(118,196),Vector2(536,196)],2.2,CREAM,.1,false)
	draw_colored_polygon([p,p+Vector2(-20,36),p+Vector2(20,36)],GOLD)
	contour([p,p+Vector2(-20,36),p+Vector2(20,36)],1.6)
	dot(p,6,RED)
	stroke(ellipse_path(p,120,62,0.,PI*.55,PI*1.45),1.6,Color(CREAM,.7),.1,false)
	stroke(ellipse_path(p,298,150,0.,-PI*.42,PI*.42),1.6,Color(CREAM,.7),.1,false)
	note(Vector2(118,330),"3 masses",21)
	note(Vector2(536,330),"1 masse",21)
	note(Vector2(238,268),"centre commun",18,GOLD)

func p_exp_41():
	# E32 : Voyager économise son énergie.
	sky(AZURE,70)
	var c:=Vector2(290,190)
	for s:float in [-1.,1.]: rod(c+Vector2(s*20,20),c+Vector2(s*214,84 if s<0 else -60),3.4,STEEL,-1.,1.2)
	for i in 5: stroke([c+Vector2(-214+i*38,84-i*12)+Vector2(-6,-6),c+Vector2(-214+i*38,84-i*12)+Vector2(8,10)],1.3,CREAM,.1,false)
	lathe(c+Vector2(0,60),[[44,0],[46,4],[46,40],[40,46]],BRASS)
	var dish:=PackedVector2Array(curve([c+Vector2(-86,-60),c+Vector2(-52,-4),c+Vector2(0,14),c+Vector2(52,-4),c+Vector2(86,-60)],8))
	draw_colored_polygon(dish,tone(CREAM,.45))
	draw_colored_polygon(round_shape(c+Vector2(0,-60),86,.22,48),CREAM)
	ring(c+Vector2(0,-60),86,1.8,INK,.22)
	for s:float in [-1.,1.]: stroke([c+Vector2(s*60,-60),c+Vector2(0,-122)],1.6,CREAM,.1,false)
	orb(c+Vector2(0,-122),7,BRASS)
	for i in 6:
		var x:=130.+i*72.
		var on:=i in [0,3]
		orb(Vector2(x,338),16,GOLD if on else Color("4a4f58"))
		if on: soft(Vector2(x,338),40,Color(GOLD,.6))
		stroke([Vector2(x-6,338),Vector2(x-2,330),Vector2(x+2,346),Vector2(x+6,338)],1.8,INK if on else Color(CREAM,.4),.1,false)
	note(Vector2(310,382),"on éteint pour durer",19)

func p_exp_42():
	# E33 : une naine blanche, grande comme la Terre.
	sky(FLAME,44)
	nebula(Vector2(196,190),150)
	soft(Vector2(196,190),92,Color("eaf3fb",.9))
	orb(Vector2(196,190),48,Color("eef4f8"))
	earth(Vector2(456,190),48)
	for y in [142.,238.]: dashes([Vector2(196,y),Vector2(456,y)],Color(CREAM,.6),1.4)
	note(Vector2(196,356),"naine blanche",20)
	note(Vector2(196,378),"la moitié du Soleil",17,GOLD)
	note(Vector2(456,356),"Terre",20)

func p_exp_43():
	# E34 : le pulsar, un phare régulier.
	sky(SLATE,40,Rect2(0,280,W,120))
	pulsar(Vector2(308,146),26,1.05,11.)
	draw_rect(Rect2(40,296,536,80),Color(CREAM,.92))
	for i in 9: draw_line(Vector2(40+i*67,296),Vector2(40+i*67,376),Color(INK,.16),1.)
	var path:=[Vector2(40,356)]
	for i in 8: path+=[Vector2(66+i*67,356),Vector2(73+i*67,306),Vector2(80+i*67,362),Vector2(86+i*67,356)]
	path.append(Vector2(576,356))
	stroke(path,2.4,RED,.2,false)
	contour([Vector2(40,296),Vector2(576,296),Vector2(576,376),Vector2(40,376)],1.8,INK)

func p_exp_44():
	# E35 : trois masses, trois résidus.
	paper(SLATE)
	floor_at(332)
	for i in 3:
		var x:=112.+i*196.
		var h:float=[70.,112.,154.][i]
		lathe(Vector2(x,328),[[58,0],[60,6],[60,h],[64,h+6],[64,h+16]],STONE)
		draw_colored_polygon(round_shape(Vector2(x,262-h),58,1.,48),Color("202a38"))
		ring(Vector2(x,262-h),58,2.)
		pen=CREAM
		match i:
			0:
				soft(Vector2(x,262-h),46,Color("dfe9f5",.8))
				orb(Vector2(x,262-h),17,Color("eef4f8"))
			1: pulsar(Vector2(x,262-h),9,.5,5.2)
			2: black_hole(Vector2(x,262-h),18)
		pen=INK
		note(Vector2(x,358),["naine blanche","étoile à neutrons","trou noir"][i],20)
		note(Vector2(x,382),["moins de 1,4 Soleil","jusqu’à 2 ou 3","au-delà"][i],17,RED)

func p_exp_45():
	# E36 : le disque brille parce qu'il chauffe.
	sky(FLAME,44)
	black_hole(Vector2(308,176),56,.24,-.10)
	var x:=70.
	for i in 24:
		draw_rect(Rect2(x+i*20,326,21,22),Color("fff1cc").lerp(FLAME,minf(1.,i/13.)).lerp(Color("5a231c"),maxf(0.,(i-12.)/12.)))
	contour([Vector2(70,326),Vector2(550,326),Vector2(550,348),Vector2(70,348)],1.6)
	words(Vector2(70,376),"tout près : des millions de degrés",18,CREAM)
	words(Vector2(330,376),"au bord : tiède",18,CREAM,2,220.)
	for i in 3: wave(Vector2(270+i*38,96),Vector2(230+i*78,20),4.,7.,Color("bcd2ea"),2.)
	note(Vector2(420,48),"rayons X",19)

func p_exp_46():
	# E37 : la supernova sème ses éléments.
	sky(FLAME,40)
	var c:=Vector2(200,200)
	soft(c,210,Color(FLAME,.55))
	for ring_at in 3:
		for i in 34:
			var a:=TAU*i/34.+ring_at*.1
			var d:float=[70.,112.,150.][ring_at]+random.randf_range(-9,9)
			soft(c+Vector2.from_angle(a)*d,24,Color([GOLD,FLAME,AZURE][ring_at],.46))
	for k in 40: stroke([c+Vector2.from_angle(TAU*k/40.)*24,c+Vector2.from_angle(TAU*k/40.+.02)*random.randf_range(60,164)],1.4,Color(CREAM,.75),.8)
	soft(c,40,Color.WHITE)
	orb(c,8,Color("cfe0f0"))
	for i in 3:
		var y:=100.+i*96.
		arrow(Vector2(366,lerpf(200.,y,.5)),Vector2(446,y),CREAM,2.2)
		orb(Vector2(496,y),32,[RED,STONE,STEEL][i])
		note(Vector2(496,y+10),["O","Si","Fe"][i],29,CREAM)
		words(Vector2(536,y+7),["oxygène","silicium","fer"][i],17,CREAM)

func p_exp_47():
	# E38 : deux pulsars qui valsent.
	sky(PLUM,40)
	var c:=Vector2(308,200)
	for k in 7:
		var path:=[]
		for i in 61:
			var a:=TAU*i/60.
			path.append(c+Vector2(cos(a),sin(a)*.62)*(110+k*32+6.*sin(a*2.+k)))
		stroke(path,1.3,Color(ICE,.46-k*.05),.1,false)
	stroke(ellipse_path(c,96,60),1.8,Color(GOLD,.8),.1,false)
	pulsar(c+Vector2(-96,0),14,.55,7.)
	pulsar(c+Vector2(96,0),14,-.75,7.)
	note(Vector2(308,382),"leurs battements ont mis Einstein à l’épreuve",18)

func p_exp_48():
	# E39 : juste assez d'énergie.
	paper(LEAFY)
	floor_at(340)
	for i in 3:
		var x:=130.+i*178.
		shadow(Vector2(x,344),70)
		var level:float=[46.,98.,152.][i]
		lathe(Vector2(x,336),[[50,0],[52,5],[52,level]],[SLATE,LEAFY,FLAME][i])
		glass(Vector2(x,336),[[52,0],[54,6],[54,190],[46,200]])
		lathe(Vector2(x,136),[[46,0],[48,4],[48,12],[14,16],[14,28]],BRASS)
		note(Vector2(x,374),["trop peu","juste assez","gaspillé"][i],21,[INK,INK,INK][i])
	dashes([Vector2(56,238),Vector2(560,238)],RED,2.8,12.,7.)
	note(Vector2(308,40),"ce qu’il faut, pas plus",20,RED)

func p_exp_49():
	# E40 : reconnaître un astre caché à ses effets.
	paper(PLUM)
	for i in 3:
		var c:=Vector2(112+i*196,160)
		draw_colored_polygon(round_shape(c,80,1.,56),Color("202a38"))
		pen=CREAM
		match i:
			0:
				soft(c,64,Color("cfe0f6",.9))
				orb(c,13,Color("eef4f8"))
				for k in 14: dot(c+Vector2.from_angle(k*2.4)*(30+k*3),1.4,CREAM)
			1:
				pulsar(c,11,.6,5.6)
			2: black_hole(c,22)
		pen=INK
		pipe(ellipse_path(c,82,82,0.,0.,TAU,34),5.5,BRASS)
		rod(c+Vector2(58,62),c+Vector2(96,110),7.,WOOD)
		stroke([c+Vector2(-56,-34),c+Vector2(-34,-56)],5.,Color(1,1,1,.4),.1)
		note(c+Vector2(-6,132),["lueur bleutée","battement","gaz brûlant"][i],21)
		note(c+Vector2(-6,158),["naine blanche","étoile à neutrons","trou noir"][i],17,RED)

func p_exp_50():
	# E41 : une étoile naît dans le froid.
	sky(AZURE,60)
	soft(Vector2(360,110),260,Color("cfa05e",.34),190)
	soft(Vector2(200,60),200,Color(AZURE,.40),120)
	for item:Array in [[Vector2(170,400),96.,330.],[Vector2(326,400),74.,250.],[Vector2(470,400),64.,176.]]:
		var foot:Vector2=item[0]
		for k in 26:
			var t:=k/25.
			var wide:float=item[1]*lerpf(1.,.42,t)*(1.+.16*sin(t*17.+foot.x))
			var p:=foot+Vector2(sin(t*5.+foot.x)*13.,-item[2]*t)
			soft(p,wide*1.12,Color("e0a868",.20),wide*.7)
			soft(p,wide*.92,Color("33242a",.72),wide*.6)
	for p:Vector2 in [Vector2(182,80),Vector2(330,164),Vector2(464,238)]:
		soft(p,30,Color(GOLD,.9))
		star(self,p,9,CREAM,8)
	sun(Vector2(180,196),17,FLAME,14,1.8)
	leader(Vector2(196,190),Vector2(268,74),"étoile naissante",19)

func p_exp_51():
	# E42 : trois lumières, trois spectres.
	paper(SLATE)
	for i in 3:
		var y:=74.+i*122.
		if i<2:
			soft(Vector2(66,y),64,Color(GOLD,.7))
			glass(Vector2(66,y+22),supple([[9,0],[10,8],[24,30],[22,48],[6,58]]))
			soft(Vector2(66,y-8),20,Color("fff3cf"))
			lathe(Vector2(66,y+42),[[10,0],[11,4],[11,20]],BRASS)
		if i>0:
			cloud(Vector2(176 if i==1 else 110,y),44,34,AZURE if i==1 else FLAME,14,16)
		arrow(Vector2(108 if i==0 else (228 if i==1 else 164),y),Vector2(282,y),INK,2.2)
		if i==0: spectrum(Rect2(300,y-28,276,52),[])
		elif i==1: spectrum(Rect2(300,y-28,276,52),[.2,.46,.72])
		else: spectrum(Rect2(300,y-28,276,52),[.2,.46,.72],false)
		note(Vector2(438,y+48),["corps chaud : tout","gaz froid devant : des manques","gaz chaud seul : des traits"][i],18)

func p_exp_52():
	# E43 : une nébuleuse en bouteille.
	paper(PLUM)
	floor_at(352,WOOD,30,360)
	shadow(Vector2(190,356),130)
	var bottle:=supple([[80,0],[98,16],[104,80],[92,150],[44,196],[26,214],[26,262],[32,268]])
	lathe(Vector2(190,346),bottle.slice(0,24),Color("232c3b"),false,.2,1.,0.)
	cloud(Vector2(190,258),74,64,PLUM,18,40)
	cloud(Vector2(176,232),44,40,FLAME,10)
	for i in 12: star(self,Vector2(190+random.randf_range(-70,70),258+random.randf_range(-60,56)),random.randf_range(3,5),CREAM,6)
	glass(Vector2(190,346),bottle,ICE,.2)
	lathe(Vector2(190,82),[[22,0],[26,6],[24,24]],WOOD)
	block(396,170,120,120,56,Color(ICE,.55))
	for i in 9: orb(Vector2(420+random.randf_range(0,110),160+random.randf_range(0,110)),4,AZURE,Callable(),1.)
	note(Vector2(470,326),"un centimètre cube",20)
	note(Vector2(470,350),"quelques centaines d’atomes",17,RED)

func p_exp_53():
	# E44 : la coupe la plus étroite.
	paper(LEAFY)
	var spots:=[Vector2(64,200),Vector2(224,96),Vector2(224,304),Vector2(384,140),Vector2(384,262),Vector2(552,200)]
	for item:Array in [[0,1,14.],[0,2,14.],[1,3,11.],[2,4,11.],[1,4,8.],[3,5,4.],[4,5,5.5]]: pipe([spots[item[0]],spots[item[1]]],item[2],AZURE if item[2]>6. else COPPER,1.5)
	for i in 6:
		orb(spots[i],24,[BRASS,CREAM,CREAM,CREAM,CREAM,RED.lightened(.1)][i])
		note(spots[i]+Vector2(0,8),["D","1","2","3","4","T"][i],23,INK if i<5 else CREAM)
	dashes([Vector2(466,58),Vector2(462,346)],RED,3.,12.,8.)
	for s:float in [-1.,1.]:
		stroke([Vector2(466,74),Vector2(466+s*17,30)],4.,STEEL,.1,false)
		ring(Vector2(466+s*21,20),10,3.,INK)
	note(Vector2(488,154),"3",24,RED)
	note(Vector2(488,264),"4",24,RED)
	note(Vector2(462,380),"3 + 4 : rien de plus ne passe",19)

func p_exp_54():
	# E45 : le monoxyde de carbone trahit l'hydrogène.
	sky(PLUM,30)
	cloud(Vector2(190,190),210,140,PLUM,24)
	for i in 34: molecule(Vector2(40+random.randf()*310,60+random.randf()*270),"H2",6.5,random.randf()*3.)
	for i in 3:
		var p:Vector2=[Vector2(110,140),Vector2(236,226),Vector2(290,110)][i]
		molecule(p,"CO",17,i*.8)
		for k in 3: ring(p,34+k*13,1.6,Color(GOLD,.8-k*.2),1.,-.5,.5)
	arrow(Vector2(370,190),Vector2(414,190),GOLD,3.)
	spectrum(Rect2(430,92,156,44),[.86],false)
	spectrum(Rect2(430,232,156,44),[],false)
	note(Vector2(508,164),"CO : on l’entend",19)
	note(Vector2(508,304),"H₂ : presque muet",19)

func p_exp_55():
	# E46 : la force suit le produit des masses.
	paper(OCHRE)
	for i in 3:
		var y:=78.+i*118.
		var pair:=[[2,2],[4,1],[3,1]][i] as Array
		var radii:=pair.map(func(m): return 15.*sqrt(m)+4.)
		orb(Vector2(150,y),radii[0],GOLD)
		orb(Vector2(372,y),radii[1],COPPER)
		note(Vector2(150,y+8),str(pair[0]),24)
		note(Vector2(372,y+8),str(pair[1]),24,CREAM)
		var pull:float=[4.6,4.6,3.2][i]
		arrow(Vector2(154+radii[0],y),Vector2(248,y),RED,pull)
		arrow(Vector2(368-radii[1],y),Vector2(276,y),RED,pull)
		note(Vector2(508,y+10),["2 × 2 = 4","4 × 1 = 4","3 × 1 = 3"][i],26)
		if i<2: stroke([Vector2(60,y+58),Vector2(560,y+58)],1.,Color(INK,.4))

func p_exp_56():
	# E47 : les couches perdues servent encore.
	sky(FLAME,44)
	nebula(Vector2(150,200),120)
	stream([Vector2(240,170),Vector2(320,96),Vector2(420,90)],22.,FLAME,9.)
	stream([Vector2(240,232),Vector2(330,306),Vector2(420,306)],22.,AZURE,9.)
	sun(Vector2(486,96),34,GOLD,20,1.7)
	earth(Vector2(486,300),36)
	stroke(ellipse_path(Vector2(486,300),64,18,-.2),1.4,Color(CREAM,.6),.1,false)
	note(Vector2(150,362),"étoile mourante",19)
	note(Vector2(486,182),"nouvelle étoile",19)
	note(Vector2(486,370),"nouveau monde",19)

func p_exp_57():
	# E48 : l'onde s'étire quand la source s'éloigne.
	sky(PLUM,40)
	spiral(Vector2(80,112),62,.6,-.3)
	wave(Vector2(150,112),Vector2(540,112),14.,9.,hue(.34),2.8)
	spiral(Vector2(118,286),62,.6,-.3,Color("e8b5a0"))
	arrow(Vector2(66,286),Vector2(10,286),FLAME,4.)
	wave(Vector2(190,286),Vector2(540,286),14.,5.6,hue(.92),2.8)
	eye(Vector2(572,112),24,-1.)
	eye(Vector2(572,286),24,-1.)
	note(Vector2(340,166),"immobile",19)
	note(Vector2(340,342),"elle s’éloigne : tout glisse vers le rouge",19)

func p_exp_58():
	# E49 : la Voie lactée et Andromède.
	sky(AZURE,44)
	var p:=Vector2(330,218)
	stroke([Vector2(120,182),Vector2(500,182)],4.,BRASS,.1,false)
	spiral(Vector2(120,150),86,.42,-.2)
	spiral(Vector2(500,140),112,.40,.3,Color("e8d8c0"))
	draw_colored_polygon([p+Vector2(0,-34),p+Vector2(-26,26),p+Vector2(26,26)],BRASS)
	contour([p+Vector2(0,-34),p+Vector2(-26,26),p+Vector2(26,26)],1.8)
	arrow(Vector2(190,262),Vector2(286,262),GOLD,3.)
	arrow(Vector2(452,262),Vector2(374,262),GOLD,3.)
	note(Vector2(120,316),"Voie lactée",20)
	note(Vector2(500,316),"Andromède",20)
	note(p+Vector2(0,128),"elles tombent vers ce point",18,GOLD)

func p_exp_59():
	# E50 : trois sortes de galaxies.
	sky(PLUM,44)
	spiral(Vector2(118,180),96,.72,-.3)
	ellip(Vector2(312,180),76,.74,.3)
	for i in 9: soft(Vector2(504,180)+Vector2(random.randf_range(-54,54),random.randf_range(-40,40)),random.randf_range(18,40),Color([AZURE,Color("cfd8e8"),PLUM][i%3],.45))
	for i in 130: dot(Vector2(504,180)+Vector2(random.randfn()*36,random.randfn()*26),random.randf_range(.7,1.9),[CREAM,Color("cfe0f2"),Color("e8b5a0")][i%3])
	for i in 3:
		note(Vector2([118,312,504][i],316),["spirale","elliptique","irrégulière"][i],23)
		note(Vector2([118,312,504][i],342),["elle crée des étoiles","vieille et calme","bousculée"][i],17,GOLD)

func p_exp_60():
	# E51 : proche ou puissante ?
	sky(SLATE,40)
	eye(Vector2(52,206),34)
	for item:Array in [[Vector2(250,206),18.,GOLD],[Vector2(520,206),54.,GOLD]]:
		stroke([Vector2(92,204),item[0]+Vector2(0,-item[1])],1.1,Color(CREAM,.5),.1,false)
		stroke([Vector2(92,208),item[0]+Vector2(0,item[1])],1.1,Color(CREAM,.5),.1,false)
		sun(item[0],item[1],item[2],18,1.4)
	note(Vector2(250,272),"petite et proche",20)
	note(Vector2(520,314),"géante et lointaine",20)
	note(Vector2(308,70),"pour l’œil, le même éclat",23,GOLD)

func p_exp_61():
	# E52 : quatre filaments nourrissent une galaxie.
	sky(AZURE,40)
	var c:=Vector2(308,200)
	for item:Vector2 in [Vector2(-20,20),Vector2(630,40),Vector2(-16,372),Vector2(626,384)]:
		var middle:Vector2=item.lerp(c,.55)+(c-item).orthogonal()*.12
		stream([item,middle,c],26.,AZURE.lerp(CREAM,.25),10.,120)
		arrow(item.lerp(c,.34),item.lerp(c,.52),GOLD,2.6,.05)
	spiral(c,112,.62,-.3,Color("cfd8e8"),2,3.8,1.5)

func p_exp_62():
	# E53 : ce que l'on voit ne pèse presque rien.
	paper(PLUM)
	var pans:=balance(Vector2(308,100),184,.20,252)
	sun(pans[0]+Vector2(-28,-12),13,GOLD,14)
	cloud(pans[0]+Vector2(4,-14),24,16,AZURE,8,8)
	for i in 14: dot(pans[0]+Vector2(34+random.randf_range(-12,10),-2+random.randf_range(-9,4)),random.randf_range(1.2,2.6),tone(WOOD,.3))
	for k in 5: soft(pans[1]+Vector2(0,-40),70-k*9,Color("2b2838",.34))
	for i in 30: stroke([pans[1]+Vector2(random.randf_range(-44,44),-40+random.randf_range(-44,40)),pans[1]+Vector2(random.randf_range(-44,44),-40+random.randf_range(-44,40))],.8,Color("8d86a0",.35),2.)
	note(pans[1]+Vector2(0,-28),"?",50,CREAM)
	note(pans[0]+Vector2(0,54),"étoiles, gaz, poussière",19)
	note(pans[1]+Vector2(0,52),"matière noire",19)

func p_exp_63():
	# E54 : la courbe qui a surpris Vera Rubin.
	sky(PLUM,30)
	soft(Vector2(310,200),300,Color(PLUM,.4),180)
	var area:=Rect2(70,46,500,280)
	for i in range(1,8): draw_line(Vector2(70+i*62,46),Vector2(70+i*62,326),Color(CREAM,.10),1.)
	arrow(Vector2(70,326),Vector2(70,34),CREAM,2.)
	arrow(Vector2(70,326),Vector2(586,326),CREAM,2.)
	var seen:=[]
	var hoped:=[]
	for i in 61:
		var t:=i/60.
		var rise:=1.-exp(-t*11.)
		seen.append(Vector2(70+t*490,326-rise*188+4.*sin(t*19.)))
		hoped.append(Vector2(70+t*490,326-188*rise*(1. if t<.22 else sqrt(.22/t))))
	stroke(seen,3.6,GOLD,.1,false)
	dashes(hoped,Color(ICE,.9),2.4)
	for i in 7: orb(seen[8+i*8],5,GOLD,Callable(),1.)
	note(Vector2(470,116),"mesuré",22,GOLD)
	note(Vector2(486,262),"attendu",22,ICE)
	words(Vector2(82,40),"vitesse des étoiles",18,CREAM)
	words(Vector2(336,354),"distance au centre",18,CREAM,2,234.)

func p_exp_64():
	# E55 : les bras sont des embouteillages.
	sky(SLATE,40)
	var c:=Vector2(308,204)
	spiral(c,178,.70,.2,Color("cfd8e8"),2,4.2,2.2)
	for item:Array in [[.95,.88],[1.18,.90],[1.42,.92],[1.66,.93]]:
		var p:=c+Vector2(cos(item[0])*178*item[1],sin(item[0])*125*item[1])
		sun(p,7,GOLD,10,1.8)
	arrow(c+Vector2(150,-86),c+Vector2(176,-14),GOLD,2.6,-.1)
	arrow(c+Vector2(34,132),c+Vector2(-52,128),GOLD,2.6,-.1)
	note(Vector2(500,364),"on entre, on ralentit, on ressort",18)

func p_exp_65():
	# E56 : une galaxie, trois lumières.
	paper()
	for i in 3:
		var c:=Vector2(112+i*196,166)
		draw_colored_polygon(round_shape(c,84,1.,56),Color("171c26"))
		match i:
			0:
				for a in 2:
					for k in 26:
						var t:=k/25.
						soft(c+Vector2.from_angle(a*PI+t*3.8)*68*lerpf(.24,1.,t),13,Color("9d8fe0",.55))
						dot(c+Vector2.from_angle(a*PI+t*3.8+random.randfn()*.12)*68*lerpf(.24,1.,t),1.6,Color("e4e0ff"))
			1:
				for a in 2:
					for k in 22:
						var t:=k/21.
						soft(c+Vector2.from_angle(a*PI+t*3.8+.3)*66*lerpf(.10,1.,t),17,Color("d86a34",.46))
				soft(c,34,Color("ffc880",.95))
			2:
				soft(c,82,Color("5fb0a4",.6))
				for k in 6: soft(c+Vector2.from_angle(k*1.9)*random.randf_range(18,52),15,Color("d9fff3",.8))
				soft(c,20,Color.WHITE)
		pipe(ellipse_path(c,85,85,0.,0.,TAU,34),6.,[PLUM,COPPER,STEEL][i])
		note(c+Vector2(0,136),["ultraviolet","infrarouge","rayons X"][i],23)
		note(c+Vector2(0,162),["étoiles jeunes","poussière","gaz très chaud"][i],18,RED)

func p_exp_66():
	# E57 : toutes s'attirent.
	sky(AZURE,40)
	var spots:=[Vector2(126,124),Vector2(476,112),Vector2(320,306)]
	for i in 3:
		for j in 3:
			if i==j: continue
			var a:Vector2=spots[i]
			var b:Vector2=spots[j]
			arrow(a.lerp(b,.24),a.lerp(b,.42),GOLD,2.8)
		
	for i in 3:
		for j in range(i+1,3): dashes([spots[i].lerp(spots[j],.44),spots[i].lerp(spots[j],.56)],Color(CREAM,.5),1.4)
	spiral(spots[0],74,.6,.3)
	spiral(spots[1],92,.5,-.4,Color("e8d8c0"))
	ellip(spots[2],52,.76,.2)
	note(spots[0]+Vector2(0,90),"3",23)
	note(spots[1]+Vector2(0,90),"6",23)

func p_exp_67():
	# E58 : Andromède, à l'œil nu.
	sky(PLUM,90)
	soft(Vector2(420,60),340,Color("cfd8e8",.16),60)
	spiral(Vector2(400,120),60,.34,-.5)
	var hill:=PackedVector2Array(curve([Vector2(-20,330),Vector2(140,286),Vector2(300,322),Vector2(470,300),Vector2(640,336)],8))
	draw_colored_polygon(hill+PackedVector2Array([Vector2(640,420),Vector2(-20,420)]),Color("26302c"))
	stroke(Array(hill),1.8,Color(CREAM,.6))
	var p:=Vector2(150,286)
	pipe([p+Vector2(-7,0),p+Vector2(-5,-34)],4.5,Color("37414a"),1.2)
	pipe([p+Vector2(7,0),p+Vector2(5,-34)],4.5,Color("37414a"),1.2)
	pipe([p+Vector2(0,-30),p+Vector2(-2,-70)],11.,RED,1.4,9.)
	pipe([p+Vector2(4,-62),p+Vector2(26,-78),p+Vector2(48,-96)],3.6,RED,1.2)
	orb(p+Vector2(0,-84),10,Color("e3b48a"),Callable(),1.4)
	dashes([p+Vector2(52,-100),Vector2(352,140)],Color(GOLD,.8),1.8)
	note(Vector2(430,196),"Andromède",22,GOLD)
	note(Vector2(430,222),"2,5 millions d’années-lumière",18)

func p_exp_68():
	# E59 : épingler un filament sur la carte.
	paper()
	var sheet:=PackedVector2Array([Vector2(48,54),Vector2(560,38),Vector2(574,352),Vector2(60,364)])
	draw_colored_polygon(Transform2D(0.,Vector2(6,8))*sheet,Color(INK,.25))
	draw_colored_polygon(sheet,CREAM)
	contour(sheet,2.)
	for i in range(1,8): stroke([sheet[0].lerp(sheet[1],i/8.),sheet[3].lerp(sheet[2],i/8.)],.8,Color(INK,.20),.1)
	for i in range(1,5): stroke([sheet[0].lerp(sheet[3],i/5.),sheet[1].lerp(sheet[2],i/5.)],.8,Color(INK,.20),.1)
	for i in 170: dot(Vector2(80+random.randf()*470,64+random.randf()*280),random.randf_range(.8,1.8),Color(INK,.45))
	var pins:=[Vector2(104,300),Vector2(178,232),Vector2(262,250),Vector2(334,172),Vector2(430,190),Vector2(518,96),Vector2(410,292),Vector2(236,112)]
	for pair in [[0,1],[1,2],[2,3],[3,4],[4,5],[2,6],[1,7]]: stroke([pins[pair[0]],pins[pair[1]]],2.2,RED,.3,false)
	for p:Vector2 in pins:
		for k in 9: dot(p+Vector2(random.randfn(),random.randfn())*11,1.6,INK)
		shadow(p+Vector2(6,6),12,.5)
		stroke([p,p+Vector2(7,-19)],1.6,INK,.1,false)
		orb(p+Vector2(8,-23),7,RED.lightened(.1),Callable(),1.2)

func p_exp_69():
	# E60 : presque toutes s'éloignent.
	sky(PLUM,50)
	var c:=Vector2(308,204)
	soft(c,60,Color(GOLD,.5))
	spiral(c,46,.6,0.)
	for i in 7:
		var a:=TAU*i/8.-.4
		var p:=c+Vector2(cos(a)*200,sin(a)*122)
		if i%2: ellip(p,20,.7,a)
		else: spiral(p,32,.5,a,Color("e8b5a0"),2,3.4,.3)
		arrow(p+(p-c).normalized()*32,p+(p-c).normalized()*66,Color("e0694a"),3.)
	var b:=c+Vector2(cos(TAU*7/8.-.4)*170,sin(TAU*7/8.-.4)*122)
	spiral(b,42,.5,.6,Color("9dc0ea"),2,3.4,.4)
	arrow(b.lerp(c,.24),b.lerp(c,.58),Color("8fb8ea"),3.6)
	note(b+Vector2(70,-32),"Andromède",18,Color("a9caf0"))

func p_exp_70():
	# E61 : là où les filaments se croisent.
	sky(PLUM,30)
	var c:=Vector2(308,200)
	for item:Vector2 in [Vector2(-10,60),Vector2(300,-20),Vector2(630,90),Vector2(560,420),Vector2(210,430),Vector2(-20,330)]:
		stream([item,item.lerp(c,.5)+(c-item).orthogonal()*.10,c],20.,Color("d9b98c"),16.,70)
		arrow(item.lerp(c,.42),item.lerp(c,.60),Color(GOLD,.9),2.2)
	soft(c,110,Color(GOLD,.6))
	cluster(c,74,10)
	note(Vector2(308,320),"amas",23,GOLD)

func p_exp_71():
	# E62 : la lentille gravitationnelle.
	sky(AZURE,40)
	var lens:=Vector2(308,196)
	for s:float in [-1.,1.]:
		stroke(curve([Vector2(540,196),Vector2(430,196+s*48),Vector2(308,196+s*76),Vector2(180,196+s*40),Vector2(74,196)]),2.4,GOLD,.1,false)
		dashes([Vector2(74,196),Vector2(560,196+s*152)],Color(CREAM,.55),1.4)
		spiral(Vector2(572,196+s*150),24,.6,.4,Color("9dc0ea"),2,3.4,.25)
	soft(lens,86,Color(GOLD,.5))
	ellip(lens,52,.85)
	spiral(Vector2(556,196),40,.6,.4,Color("9dc0ea"))
	eye(Vector2(44,196),30)
	note(Vector2(308,318),"une masse courbe l’espace",19)
	note(Vector2(500,388),"images fantômes",18)

func p_exp_72():
	# E63 : traverser une superstructure.
	sky(PLUM,30)
	web(Rect2(20,30,576,250),17,96.)
	stroke([Vector2(60,318),Vector2(556,318)],2.4,GOLD,.1,false)
	for i in 6: stroke([Vector2(60+i*99.2,308),Vector2(60+i*99.2,328)],2.4,GOLD,.1,false)
	note(Vector2(308,360),"des centaines de millions d’années-lumière",20,GOLD)
	ark(Vector2(60,296),.15)

func web(area:Rect2,count:int,reach:float,tint_at:=Color("d9b98c"),tree:=false)->Array:
	var nodes:=[]
	for i in count:
		var best:=area.get_center()
		var gap:=-1.
		for k in 14:
			var p:=area.position+Vector2(random.randf(),random.randf())*area.size
			var near:=INF
			for q in nodes: near=minf(near,p.distance_to(q))
			if near>gap:
				gap=near
				best=p
		nodes.append(best)
	for i in count:
		for j in range(i+1,count):
			var d:float=nodes[i].distance_to(nodes[j])
			if d<reach*1.5 and not tree: stream([nodes[i],(nodes[i]+nodes[j])*.5+(nodes[j]-nodes[i]).orthogonal()*random.randf_range(-.14,.14),nodes[j]],7.,tint_at,5.,int(d*.24))
	for p:Vector2 in nodes:
		soft(p,24,Color(GOLD,.6))
		for k in 7: dot(p+Vector2(random.randfn(),random.randfn())*7,random.randf_range(1.,2.6),CREAM)
	return nodes

func p_exp_73():
	# E64 : relier tout le monde au moindre prix.
	sky(AZURE,30)
	var nodes:=web(Rect2(40,40,536,300),15,1.,CREAM,true)
	var links:=[]
	for i in 15:
		for j in range(i+1,15):
			links.append([nodes[i].distance_to(nodes[j]),i,j])
	links.sort_custom(func(a,b): return a[0]<b[0])
	var group:=range(15)
	for item in links:
		if group[item[1]]!=group[item[2]]:
			var old:int=group[item[2]]
			var now:int=group[item[1]]
			for k in 15: if group[k]==old: group[k]=now
			stroke([nodes[item[1]],nodes[item[2]]],3.4,GOLD,.2,false)
		elif item[0]<150.: dashes([nodes[item[1]],nodes[item[2]]],Color(CREAM,.26),1.2)
	for p:Vector2 in nodes: orb(p,7,CREAM,Callable(),1.2)
	note(Vector2(308,386),"le réseau le plus court, sans jamais boucler",18)

func p_exp_74():
	# E65 : où est la matière ordinaire.
	paper(SLATE)
	floor_at(352)
	shadow(Vector2(200,356),120)
	lathe(Vector2(200,346),[[88,0],[92,8],[92,36]],GOLD,false,.2)
	lathe(Vector2(200,310),[[92,0],[92,206]],Color("6f8b99"),false,.2,.9)
	for i in 120: dot(Vector2(200+random.randf_range(-84,84),310-random.randf_range(0,200)),random.randf_range(.8,1.7),Color(CREAM,.75))
	for i in 5: spiral(Vector2(136+i*32,334),13,.5,i,CREAM,2,3.,.1)
	glass(Vector2(200,346),[[90,0],[94,8],[94,270]],ICE,.2)
	leader(Vector2(286,328),Vector2(352,320),"dans les galaxies : 12 %",22)
	leader(Vector2(286,200),Vector2(352,180),"dans le gaz, entre elles",22)

func p_exp_75():
	# E66 : l'échelle des puissances de dix.
	paper()
	for x in [70.,150.]: rod(Vector2(x,386),Vector2(x+34,14),6.,WOOD)
	for i in 9: rod(Vector2(72+i*4,364-i*42),Vector2(150+i*4,364-i*42),4.,WOOD,-1.,1.3)
	var marks:=[[364.,"1","un atome"],[262.,"10²²","les étoiles visibles"],[96.,"10⁸⁰","les atomes de l’univers"]]
	for item:Array in marks:
		stroke([Vector2(190,item[0]),Vector2(252,item[0])],1.6)
		words(Vector2(262,item[0]+9),item[1],32,RED)
	atom(Vector2(414,350),30,1,0,1)
	words(Vector2(462,358),"un atome",19)
	sun(Vector2(414,254),17,GOLD,14)
	words(Vector2(462,262),"les étoiles",19)
	draw_colored_polygon(round_shape(Vector2(420,92),58,.8,40),Color("1c2532"))
	cluster(Vector2(420,92),44,8)
	ring(Vector2(420,92),58,1.8,INK,.8)
	words(Vector2(488,90),"tous les",19)
	words(Vector2(488,112),"atomes",19)

func p_exp_76():
	# E67 : deux relevés qui se recouvrent.
	sky(SLATE,20)
	var a:=Rect2(60,60,300,210)
	var b:=Rect2(256,120,300,210)
	draw_rect(a,Color(GOLD,.20))
	draw_rect(b,Color(AZURE,.34))
	var spots:=[]
	for i in 26: spots.append(Vector2(70+random.randf()*480,66+random.randf()*258))
	for p:Vector2 in spots:
		var both:=a.has_point(p) and b.has_point(p)
		if not a.has_point(p) and not b.has_point(p): continue
		star(self,p,7 if both else 5,RED.lightened(.25) if both else CREAM,6)
		if both: ring(p,12,1.4,RED.lightened(.25))
	for r in [a,b]: contour([r.position,r.position+Vector2(r.size.x,0),r.end,r.position+Vector2(0,r.size.y)],2.4,GOLD if r==a else ICE)
	note(Vector2(308,372),"les astres communs ne comptent qu’une fois",19)

func p_exp_77():
	# E68 : voir loin, c'est voir avant.
	sky(GOLD,10)
	var o:=Vector2(70,360)
	for k in 5:
		var r:=540.-k*98.
		draw_colored_polygon(PackedVector2Array([o]+ellipse_path(o,r,r,0.,-PI*.5,0.,40)),[Color("a4552f"),Color("43304a"),Color("33405a"),Color("2b3a4c"),Color("25303f")][k])
		stroke(ellipse_path(o,r,r,0.,-PI*.5,0.,40),1.4,Color(CREAM,.7),.1,false)
	for i in 60: dot(o+Vector2.from_angle(-random.randf()*PI*.5)*random.randf_range(446,536),random.randf_range(1.,2.6),Color(GOLD,.8))
	for i in 7: sun(o+Vector2.from_angle(-.12-i*.21)*392,5,[GOLD,Color("bcd2ea")][i%2],10,2.)
	for i in 5: spiral(o+Vector2.from_angle(-.16-i*.30)*292,18,.6,i,Color("cfd8e8"),2,3.2,.15)
	for i in 4: spiral(o+Vector2.from_angle(-.24-i*.34)*192,24,.6,i,Color("e8d8c0"),2,3.2,.2)
	earth(o+Vector2(8,-10),26)
	words(Vector2(268,352),"hier",18,CREAM)
	words(Vector2(424,352),"jadis",18,CREAM)
	words(Vector2(522,352),"au début",18,CREAM)

func p_exp_78():
	# E69 : l'espace gonfle comme un ballon.
	paper(PLUM)
	for i in 3:
		var c:=Vector2([64,216,458][i],196)
		var r:float=[38.,74.,132.][i]
		shadow(c+Vector2(0,r+16),r)
		orb(c,r,Color("5a6f8c"))
		for k in 9:
			var d:=Vector2.from_angle(k*2.3999)*sqrt((k+.4)/9.)*.80
			var p:=c+d*r
			soft(p,9,Color(CREAM,.6))
			spiral(p,9,.7,k,CREAM,2,3.,.08)
		for k in 4: stroke(ellipse_path(c,r*(.2+k*.24),r),.9,Color(CREAM,.22),.1,false)
	arrow(Vector2(110,196),Vector2(136,196),RED,3.)
	arrow(Vector2(296,196),Vector2(320,196),RED,3.)
	note(Vector2(308,386),"les galaxies ne bougent pas : c’est l’espace entre elles qui grandit",18)

func p_exp_79():
	# E70 : l'arbre de la matière.
	paper(LEAFY,.24)
	floor_at(352,LEAFY)
	pipe([Vector2(300,354),Vector2(296,290),Vector2(306,236),Vector2(302,190)],19.,WOOD,1.8,11.)
	for item:Array in [[Vector2(300,250),Vector2(230,206),Vector2(166,176)],[Vector2(304,236),Vector2(372,196),Vector2(448,178)],[Vector2(302,206),Vector2(260,142),Vector2(236,84)],[Vector2(302,196),Vector2(338,136),Vector2(372,80)],[Vector2(302,196),Vector2(304,130),Vector2(304,58)]]: pipe(item,8.,WOOD,1.5,3.)
	for k:float in [-1.,1.]: pipe([Vector2(300,346),Vector2(300+k*34,356),Vector2(300+k*70,352)],8.,WOOD,1.5,2.)
	var tips:=[Vector2(166,170),Vector2(448,172),Vector2(236,78),Vector2(372,74),Vector2(304,50)]
	for p:Vector2 in tips: cloud(p,54,38,LEAFY,9)
	for i in 5:
		for k in 3:
			var p:Vector2=tips[i]+Vector2.from_angle(k*2.1+i)*28
			match (i+k)%5:
				0: sun(p,8,GOLD,10,1.7)
				1: orb(p,10,AZURE)
				2: rock(p,9,STONE,k,1.2)
				3: giant(p,11)
				4: orb(p,8,FLAME)
	lathe(Vector2(486,350),[[34,0],[40,6],[50,38]],Color("b58b52"),true)
	for i in 7: orb(Vector2(456+i*10,306-i%2*8),9,[GOLD,AZURE,FLAME,STONE][i%4])

func p_exp_80():
	# E71 : trois registres qui se croisent.
	paper(OCHRE)
	var centers:=[Vector2(246,150),Vector2(370,150),Vector2(308,250)]
	for i in 3: draw_colored_polygon(round_shape(centers[i],108,1.,56),Color([GOLD,AZURE,RED][i],.36))
	for c:Vector2 in centers: ring(c,108,2.4)
	note(Vector2(200,130),"une fois",20)
	note(Vector2(416,130),"une fois",20)
	note(Vector2(308,320),"une fois",20)
	note(Vector2(308,102),"–",26)
	note(Vector2(232,224),"–",26)
	note(Vector2(384,224),"–",26)
	star(self,Vector2(308,180),20,CREAM,8)
	note(Vector2(308,188),"+",25,RED)
	pipe([Vector2(500,340),Vector2(560,196)],4.,WOOD,1.3)
	shape(PackedVector2Array([Vector2(496,336),Vector2(504,340),Vector2(494,356)]),INK)

func p_exp_81():
	# E72 : le modèle de l'univers, dans une boule de verre.
	paper(PLUM)
	floor_at(368)
	shadow(Vector2(308,372),130)
	lathe(Vector2(308,364),[[104,0],[108,8],[92,22],[84,52]],WOOD)
	var c:=Vector2(308,176)
	draw_colored_polygon(round_shape(c,148,1.,64),Color("1a2230"))
	pen=CREAM
	for i in 60: dot(c+Vector2.from_angle(random.randf()*TAU)*sqrt(random.randf())*140,random.randf_range(.7,1.6),CREAM)
	spiral(c+Vector2(0,-30),84,.42,-.2)
	sun(c+Vector2(-74,58),14,GOLD,14)
	earth(c+Vector2(-20,84),16)
	giant(c+Vector2(50,72),15,true)
	comet(c+Vector2(86,10),6,Vector2(1,-.5),44)
	black_hole(c+Vector2(-88,-64),7)
	ellip(c+Vector2(76,-82),16)
	pen=INK
	draw_texture_rect(dusk,Rect2(c-Vector2.ONE*148,Vector2.ONE*296),false,Color(1,1,1,.40))
	stroke(ellipse_path(c,130,130,0.,PI*1.05,PI*1.42),7.,Color(1,1,1,.45),.1)
	ring(c,148,2.4)
	lathe(Vector2(308,318),[[62,0],[66,6],[58,14]],BRASS)

# ---- Dernière page de chaque chapitre ----

func p_end_0():
	# Ton univers, vu de loin, avec l'Arche au milieu.
	sky(GOLD,90)
	web(Rect2(10,10,596,380),13,86.)
	soft(C0,190,Color(GOLD,.34),120)
	for item:Array in [[6,Vector2(120,96),26.],[14,Vector2(502,92),38.],[13,Vector2(520,300),44.],[16,Vector2(106,300),62.],[9,Vector2(308,64),24.],[4,Vector2(220,330),20.],[2,Vector2(404,338),22.]]: body(item[0],item[1],item[2])
	ark(C0,.74)

func p_end_0b():
	# Encrier et plume, avant que l'histoire continue.
	paper(OCHRE,.24)
	floor_at(330)
	shadow(Vector2(220,334),80)
	lathe(Vector2(220,328),supple([[46,0],[56,10],[54,46],[26,62],[24,80],[30,86]]),Color("32404c"),true)
	soft(Vector2(220,244),24,Color(INK,.95),6)
	var quill:=curve([Vector2(222,244),Vector2(300,170),Vector2(372,104),Vector2(470,50)],10)
	var upper:=[]
	var lower:=[]
	for i in range(8,quill.size()):
		var full:=sin(PI*clampf((i-8.)/(quill.size()-9.)*.92+.04,0.,1.))
		upper.append(quill[i]+Vector2(-9,-13)*full*1.5)
		lower.append(quill[i]+Vector2(12,16)*full*1.6)
	for i in upper.size()-1: draw_polygon([upper[i],upper[i+1],lower[i+1],lower[i]],[CREAM])
	stroke(upper,1.6)
	stroke(lower,1.6)
	for i in range(10,quill.size()-2): stroke([quill[i],quill[i].lerp(lower[i-8],.8)+Vector2(9,-7)],.8,Color(INK,.4),.1)
	stroke(Array(quill),3.4,tone(OCHRE,.4),.1,false)
	for i in 5: dot(Vector2(318+i*21,308+i%2*7),random.randf_range(2,5),INK)

func p_end_1():
	# L'échelle des astres.
	sky(OCHRE,50)
	var x:=40.
	for item:Array in [[1,14.],[3,20.],[4,28.],[6,46.],[7,60.],[9,80.]]:
		body(item[0],Vector2(x+item[1],206),item[1])
		x+=item[1]*2.+17.
	stroke([Vector2(36,322),Vector2(580,322)],1.8,CREAM,.1,false)
	note(Vector2(308,356),"chacun à son rang, aucun à sa vraie taille",19)

func p_end_2():
	# Ceux qui regardaient.
	sky(PLUM,110)
	soft(Vector2(200,90),420,Color("cfd8e8",.16),70)
	var hill:=PackedVector2Array(curve([Vector2(-20,320),Vector2(150,290),Vector2(330,306),Vector2(500,280),Vector2(640,310)],8))
	draw_colored_polygon(hill+PackedVector2Array([Vector2(640,420),Vector2(-20,420)]),Color("222b29"))
	stroke(Array(hill),1.8,Color(CREAM,.6))
	for item:Array in [[96.,298.,Color("8a6a4a")],[196.,292.,RED],[298.,300.,LEAFY],[520.,284.,AZURE]]:
		var p:=Vector2(item[0],item[1]+6)
		lathe(p,supple([[17,0],[13,24],[9,46],[5,52]]),item[2])
		orb(p+Vector2(2,-60),9,Color("e3b48a"),Callable(),1.4)
	spyglass(Vector2(420,296),92,-.62)
	pipe([Vector2(200,262),Vector2(218,246),Vector2(236,230)],3.4,RED,1.1)
	comet(Vector2(120,120),7,Vector2(1,-.35),120)
	moon(Vector2(520,84),26)

func p_end_3():
	# La ronde des étoiles.
	sky(PLUM,50)
	var c:=C0
	stroke(ellipse_path(c,196,128),1.4,Color(CREAM,.5),.2,false)
	for i in 6:
		var a:=-PI*.5+TAU*i/6.
		var p:=c+Vector2(cos(a)*196,sin(a)*128)
		match i:
			0: cloud(p,56,34,PLUM,14,24)
			1: sun(p,22,GOLD,18)
			2: sun(p,46,FLAME,22,1.35)
			3: nebula(p,54)
			4: black_hole(p,20)
			5: pulsar(p,9,.6,6.)
		var b:=a+TAU/12.
		var q:=c+Vector2(cos(b)*196,sin(b)*128)
		var way:=Vector2(-sin(b)*196,cos(b)*128).normalized()
		arrow(q-way*9,q+way*9,GOLD,3.)
	note(c+Vector2(0,-2),"rien ne se perd,",22)
	note(c+Vector2(0,26),"tout recommence",22)

func p_end_4():
	# Ce qui reste à comprendre.
	paper(PLUM)
	var c:=Vector2(308,196)
	draw_colored_polygon(round_shape(c,150,1.,64),Color("1c2532"))
	draw_colored_polygon(PackedVector2Array([c]+ellipse_path(c,150,150,0.,-PI*.5,-PI*.5+TAU*.05,12)),GOLD)
	draw_colored_polygon(PackedVector2Array([c]+ellipse_path(c,150,150,0.,-PI*.5+TAU*.05,-PI*.5+TAU*.32,24)),PLUM)
	draw_texture_rect(dusk,Rect2(c-Vector2.ONE*150,Vector2.ONE*300),false,Color(1,1,1,.4))
	ring(c,150,2.4)
	note(c+Vector2(-40,40),"énergie noire",24,CREAM)
	note(c+Vector2(80,-24),"matière noire",20,CREAM)
	leader(c+Vector2(18,-128),Vector2(470,58),"ce qu’on voit",19)
	for i in 3: note(Vector2(70,130+i*70),"?",46-i*8,Color(INK,.55-i*.12))

func p_end_5():
	# Du premier grain à l'univers : le grand atelier.
	paper(OCHRE,.24)
	for item:Array in [[Vector2(96,280),32,11,COPPER],[Vector2(176,214),52,17,BRASS],[Vector2(302,166),76,25,STEEL],[Vector2(470,170),94,31,BRASS]]: gear(item[0],item[1],item[2],item[3])
	for item:Array in [[Vector2(96,280),17.,0],[Vector2(176,214),28.,4],[Vector2(302,166),40.,9],[Vector2(470,170),54.,16]]:
		draw_colored_polygon(round_shape(item[0],item[1],1.,40),Color("202a38"))
		pen=CREAM
		body(item[2],item[0],item[1]*.78)
		pen=INK
		ring(item[0],item[1],1.8)
	note(Vector2(308,344),"un grain, un monde, une étoile, une galaxie",21)
