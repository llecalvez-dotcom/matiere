extends "res://brush.gd"
## Planches des collecteurs et des plans : une machine ou un ouvrage par page de l'Atlas.
## Les mêmes dessins sont sur les feuilles du laboratoire.

func p_module_0():
	# Collecteur initial : un entonnoir de laiton sous une pluie de grains.
	paper()
	floor_at(352)
	shadow(Vector2(308,356),150)
	for x in [-86.,0.,86.]: rod(Vector2(308+x*.35,212),Vector2(308+x,350),4.,WOOD)
	glass(Vector2(308,340),[[34,0],[44,8],[46,70],[30,86],[20,94]])
	lathe(Vector2(308,338),[[32,0],[42,8],[42,34]],Color("c89a5c"),false,.22)
	lathe(Vector2(308,250),[[9,0],[11,30],[96,112],[104,116],[104,124]],BRASS,true)
	for i in 5: stroke([Vector2(236+i*30,150+absf(i-2)*-6),Vector2(300+i*4,214)],1.,Color(INK,.35),.2)
	for i in 120:
		var t:=random.randf()
		dot(Vector2(308+random.randf_range(-1,1)*lerpf(210,58,t),lerpf(16,124,t)),random.randf_range(1.2,3.6),tone([OCHRE,STONE,RED][i%3],random.randf_range(.2,.6)))
	for i in 12: dot(Vector2(308+random.randf_range(-3,3),244+i*8),1.8,tone(OCHRE,.3))
	leader(Vector2(402,136),Vector2(452,112),"entonnoir")
	leader(Vector2(348,306),Vector2(424,300),"réservoir")

func p_module_1():
	# Condensation : alambic, serpentin et gouttes.
	paper(SLATE)
	floor_at(352)
	shadow(Vector2(150,356),110)
	shadow(Vector2(410,356),130)
	block(84,300,132,50,30,Color("a5604a"))
	for i in 5: soft(Vector2(110+i*20,300),15,Color(GOLD,.8),24)
	lathe(Vector2(150,292),supple([[40,0],[62,20],[62,54],[34,92],[20,110],[26,130],[40,146],[30,164],[6,172]]),COPPER)
	pipe([Vector2(172,142),Vector2(226,116),Vector2(290,124),Vector2(356,150)],11.,COPPER,1.6,8.)
	glass(Vector2(410,344),[[76,0],[80,10],[80,200]])
	soft(Vector2(410,260),84,Color(AZURE,.42),92)
	var coil:=[Vector2(356,150),Vector2(392,160)]
	for i in 27:
		var a:=i*PI/3.
		coil.append(Vector2(410+cos(a-1.)*50,172+i*5.2+sin(a-1.)*11))
	coil.append(Vector2(470,318))
	coil.append(Vector2(512,322))
	pipe(coil,6.,COPPER,1.3)
	glass(Vector2(530,350),[[20,0],[27,6],[27,40],[10,56],[10,66]])
	lathe(Vector2(530,349),[[18,0],[25,6],[25,20]],AZURE)
	for y in [292.,300.,310.]: orb(Vector2(518,y+14),2.6,AZURE,Callable(),.8)
	for i in 6: soft(Vector2(120+random.randf_range(-40,90),40+random.randf()*60),34,Color(CREAM,.6))
	note(Vector2(150,76),"vapeur")
	leader(Vector2(456,214),Vector2(516,188),"serpentin")

func p_module_2():
	# Extraction rocheuse : le foret traverse les strates.
	paper()
	var layers:=[[178.,Color("a9906a")],[226.,Color("8d7a62")],[276.,Color("a5604a")],[326.,Color("6e6a66")],[DEEP+10,Color("4c4846")]]
	for i in layers.size()-1:
		var band:=[]
		for k in 23: band.append(Vector2(k*28,layers[i][0]+9*sin(k*.6+i*1.7)))
		var low:=[]
		for k in 23: low.append(Vector2((22-k)*28,layers[i+1][0]+9*sin((22-k)*.6+(i+1)*1.7)))
		draw_colored_polygon(PackedVector2Array(band+low),Color(layers[i][1],.86))
		stroke(band,1.7)
		for k in 34: dot(Vector2(random.randf()*W,lerpf(layers[i][0]+14,layers[i+1][0]-8,random.randf())),random.randf_range(1,3),Color(INK,.28))
	for item in [[430.,300.,20.,ICE,.3],[462.,308.,26.,ICE,-.1],[498.,300.,17.,ICE,-.5],[150.,350.,24.,GOLD,.2],[118.,352.,17.,GOLD,-.3]]: crystal(Vector2(item[0],item[1]),item[2],item[3],item[4])
	pipe([Vector2(308,120),Vector2(308,330)],10.,STEEL)
	for y in range(150,325,17): stroke([Vector2(296,y+7),Vector2(320,y-5)],2.4)
	draw_colored_polygon([Vector2(290,322),Vector2(326,322),Vector2(308,362)],tone(STEEL,.35))
	contour([Vector2(290,322),Vector2(326,322),Vector2(308,362)])
	for s:float in [-1.,1.]:
		rod(Vector2(308+s*96,174),Vector2(308+s*14,30),5.,WOOD)
		stroke([Vector2(308+s*62,114),Vector2(308-s*36,68)],2.)
	block(262,96,80,34,22,BRASS)
	gear(Vector2(302,113),21,12,COPPER)
	leader(Vector2(498,296),Vector2(520,250),"minéral")
	rock(Vector2(110,160),22,STONE)
	rock(Vector2(146,166),14,Color("a5604a"))
	rock(Vector2(76,166),12,STONE)

func p_module_3():
	# Réseau de collecteurs : quatre entonnoirs, une seule cuve.
	paper()
	floor_at(356)
	shadow(Vector2(308,360),120)
	for i in 4:
		var x:=86.+i*148.
		var y:float=[128.,96.,96.,128.][i]
		pipe([Vector2(x,y+30),Vector2(x,y+84),Vector2(lerpf(x,308,.45),y+110),Vector2(lerpf(x,308,.86),246+absf(i-1.5)*14)],7.,COPPER)
		lathe(Vector2(x,y+36),[[8,0],[9,14],[52,58],[57,60],[57,66]],BRASS,true)
		grains(Rect2(x-46,8,92,y-40),26,tone([OCHRE,STONE,RED,SLATE][i],.4))
	lathe(Vector2(308,346),[[72,0],[78,8],[78,112],[64,126],[30,134],[30,144]],STEEL)
	for y in [18.,62.,104.]: stroke(ellipse_path(Vector2(308,346-y),78,17,0,0,PI),2.2)
	for k in 9: dot(Vector2(308+cos(PI*(k+.5)/9.)*76,342-18+sin(PI*(k+.5)/9.)*17),2.2,INK)
	orb(Vector2(308,286),20,CREAM)
	stroke([Vector2(308,286),Vector2(319,275)],2.6,RED)
	rays(Vector2(308,286),14,19,9,INK,1.2,PI*1.5,PI*.75)

func p_module_4():
	# Collecte cométaire : la raquette d'une sonde dans la chevelure.
	sky(AZURE)
	comet(Vector2(196,236),44,Vector2(1,-.46),420)
	for k in 7:
		var a:=-2.6+k*.62
		stroke([Vector2(196,236)+Vector2.from_angle(a)*46,Vector2(196,236)+Vector2.from_angle(a)*(78+k%3*14)],2.2,Color(CREAM,.75),1.)
	var c:=Vector2(430,218)
	var frame:=round_shape(c,56,.94,32)
	draw_colored_polygon(frame,Color(ICE,.35))
	for i in 7:
		var x:=-48.+i*16.
		var h:=sqrt(maxf(0.,54.*54.-x*x))*.94
		stroke([c+Vector2(x,-h),c+Vector2(x,h)],1.4,CREAM,.1,false)
		stroke([c+Vector2(-h,x),c+Vector2(h,x)],1.4,CREAM,.1,false)
	pipe(ellipse_path(c,56,53).slice(0,72,3)+[c+Vector2(56,0)],4.5,BRASS,1.2)
	rod(c+Vector2(40,38),c+Vector2(86,82),5.,STEEL)
	block(500,292,56,44,26,BRASS)
	for s in [0.,1.]:
		draw_colored_polygon([Vector2(574+s*4,270),Vector2(608,250),Vector2(608,300),Vector2(578,318)],Color("3d5a70")) if s==0. else null
	contour([Vector2(574,270),Vector2(608,250),Vector2(608,300),Vector2(578,318)],1.4)
	grains(Rect2(250,120,170,150),40,Color(CREAM,.85),.8,2.2)
	note(Vector2(196,322),"noyau de glace et de poussière",18)

func p_module_5():
	# Extraction lunaire : une pelle au travail sous la Terre.
	sky(SLATE,60)
	earth(Vector2(500,84),44)
	soft(Vector2(500,84),74,Color(AZURE,.25))
	var hill:=[Vector2(0,DEEP)]
	for k in 23: hill.append(Vector2(k*28,268+14*sin(k*.42+.6)+6*sin(k*1.3)))
	hill.append(Vector2(W,DEEP))
	draw_colored_polygon(PackedVector2Array(hill),Color("b9b2a2"))
	draw_polygon([Vector2(0,330),Vector2(W,330),Vector2(W,DEEP),Vector2(0,DEEP)],[Color("8e887b",0.),Color("8e887b",0.),Color("6b665d"),Color("6b665d")])
	pen=INK
	stroke(hill.slice(1,24),2.)
	for item in [[84.,320.,40.],[520.,338.,54.],[236.,372.,30.],[400.,300.,18.],[588.,292.,16.]]: crater(Vector2(item[0],item[1]),item[2],Color("b9b2a2"),.34)
	shadow(Vector2(278,338),96,.5)
	for x in [232.,266.,300.,334.]:
		orb(Vector2(x,326),14,STEEL)
		dot(Vector2(x,326),4,INK)
	stroke([Vector2(218,326),Vector2(228,309),Vector2(338,309),Vector2(350,326),Vector2(338,342),Vector2(228,342),Vector2(218,326)],3.,INK,.3,false)
	block(236,262,84,42,26,BRASS)
	block(256,226,44,36,20,ICE)
	pipe([Vector2(330,270),Vector2(372,214),Vector2(410,222)],7.,COPPER)
	pipe([Vector2(410,222),Vector2(440,262),Vector2(436,292)],6.,COPPER)
	shape(PackedVector2Array([Vector2(414,286),Vector2(458,286),Vector2(452,316),Vector2(424,322)]),tone(STEEL,.45))
	for i in 5: stroke([Vector2(418+i*8,320-i),Vector2(420+i*8,330-i)],2.4)
	for i in 16: dot(Vector2(430+random.randf_range(-26,30),322+random.randf_range(-6,16)),random.randf_range(1.5,4.),tone(STONE,random.randf_range(.2,.7)))

func p_module_6():
	# Raffinage minéral : trois tamis, trois tailles de grain.
	paper()
	floor_at(358)
	shadow(Vector2(230,362),130)
	for s:float in [-1.,1.]: rod(Vector2(230+s*104,356),Vector2(230+s*104,54),5.,WOOD)
	for i in 3:
		var y:=128.+i*82.
		lathe(Vector2(230,y),[[88,0],[92,4],[92,26]],WOOD,true,.20)
		for k in 9: stroke([Vector2(150+k*20,y-24+absf(k-4)*-1.2),Vector2(150+k*20,y-22+sqrt(maxf(0,1-pow((k-4)/4.4,2)))*15)],1.,Color(INK,.5),.1,false)
		for k in [16,30,56][i]:
			var a:=random.randf()*TAU
			var d:=sqrt(random.randf())*76.
			var r:float=[8.,4.6,2.4][i]*random.randf_range(.8,1.2)
			var p:=Vector2(230+cos(a)*d,y-28+sin(a)*d*.17)
			if i==0: rock(p,r,[STONE,Color("a5604a"),STEEL][k%3],k,1.)
			else: orb(p,r,[STONE,Color("a5604a"),GOLD][k%3],Callable(),.9)
		for k in 14: dot(Vector2(230+random.randf_range(-64,64),y+26+random.randf_range(0,24)),random.randf_range(.9,2.4-i*.4),tone(OCHRE,.3))
	for i in 3:
		var x:=404.+i*72.
		lathe(Vector2(x,352),[[20,0],[29,10],[31,40]],[Color("7d7468"),COPPER,BRASS][i],true)
		soft(Vector2(x,308),27,Color([STONE,FLAME,GOLD][i],.95),9)
		note(Vector2(x,390),["roche","cuivre","or"][i],18)
	pipe([Vector2(320,322),Vector2(364,300),Vector2(396,304)],5.,COPPER)

func p_module_7():
	# Industrie planétaire : une ceinture d'ateliers autour d'un monde.
	sky(OCHRE)
	var c:=Vector2(308,214)
	for front in [false,true]:
		var arc:=ellipse_path(c,232,62,-.12,PI if not front else 0.,TAU if not front else PI,30)
		pipe(arc.slice(0,31,2),9.,BRASS,1.4)
		for i in 7:
			var a:=(PI+PI*(i+.5)/7.) if not front else PI*(i+.5)/7.
			var p:Vector2=c+Vector2(cos(a)*232,sin(a)*62).rotated(-.12)
			var s:=1.15 if front else .72
			block(p.x-15*s,p.y-30*s,28*s,24*s,14*s,[COPPER,STEEL,CREAM][i%3],1.3)
			rod(p+Vector2(6*s,-34*s),p+Vector2(6*s,-56*s),3.6*s,STEEL,-1.,1.2)
			soft(p+Vector2(12*s,-68*s),15*s,Color(CREAM,.35))
		if not front: earth(c,104)

func p_module_8():
	# Compression atmosphérique : le même gaz, dans deux fois moins de place.
	paper(SLATE)
	floor_at(350)
	for side in 2:
		var x:=176.+side*264.
		var gas:=150. if side==0 else 62.
		shadow(Vector2(x,354),104)
		soft(Vector2(x,342-gas*.5),86,Color(AZURE if side==0 else FLAME,.40 if side==0 else .55),gas*.62)
		for i in 46: orb(Vector2(x+random.randf_range(-60,60),340-random.randf_range(4,gas-8)),3.4,AZURE if side==0 else FLAME,Callable(),.8)
		glass(Vector2(x,342),[[74,0],[76,6],[76,206]])
		lathe(Vector2(x,342-gas),[[70,0],[72,4],[72,20]],STEEL)
		rod(Vector2(x,342-gas-18),Vector2(x,112-side*-46),7.,STEEL)
		if side==1: lathe(Vector2(x,160),[[44,0],[48,4],[48,34],[14,40],[14,52]],COPPER)
		else: lathe(Vector2(x,114),[[26,0],[28,3],[28,9]],COPPER)
	arrow(Vector2(524,120),Vector2(524,214),RED,4.)
	note(Vector2(176,50),"détendu")
	note(Vector2(440,50),"comprimé, plus chaud")
	arrow(Vector2(274,226),Vector2(346,226),INK,2.4)

func p_module_9():
	# Programme de fusion : l'anneau de plasma et ses bobines.
	paper(PLUM)
	var c:=Vector2(308,206)
	shadow(Vector2(308,344),220)
	for front in [false,true]:
		var from:=PI if not front else 0.
		pipe(ellipse_path(c,186,74,0.,from-.03,from+PI+.03,20),44.,STEEL,0.)
		pipe(ellipse_path(c,186,74,0.,from-.03,from+PI+.03,20),31.,Color("4a3240"),0.)
		for k in 3: pipe(ellipse_path(c,186,74,0.,from-.03,from+PI+.03,20),[20.,12.,5.][k],[PLUM,Color("e07a5c"),Color("fff0cf")][k],0.)
		for i in 8:
			var a:=from+PI*(i+.5)/8.
			var p:=c+Vector2(cos(a)*186,sin(a)*74)
			var lean:=Vector2(cos(a)*74,sin(a)*186).angle()
			pipe(ellipse_path(p,13+9*absf(cos(a)),47,lean*.0,PI*.5 if cos(a)>0 else -PI*.5,PI*1.5 if cos(a)>0 else PI*.5,10),6.,COPPER,1.3)
			pipe(ellipse_path(p,13+9*absf(cos(a)),47,0.,-PI*.5 if cos(a)>0 else PI*.5,PI*.5 if cos(a)>0 else PI*1.5,10),6.,COPPER,1.3)
		if not front:
			lathe(Vector2(308,236),[[26,0],[30,8],[30,112],[22,124]],STEEL)
			for y in range(0,10): stroke(ellipse_path(Vector2(308,226-y*11),30,7,0,0,PI),2.,COPPER)
	leader(Vector2(214,266),Vector2(150,352),"plasma")
	leader(Vector2(446,250),Vector2(484,346),"bobines")

func p_module_10():
	# Réplicateurs stellaires : du nuage à trois étoiles.
	sky(PLUM,50)
	cloud(Vector2(118,200),104,120,PLUM,22)
	cloud(Vector2(118,200),62,70,FLAME,12,60)
	for k in 7:
		var a:=-1.2+k*.4
		arrow(Vector2(118,200)+Vector2.from_angle(a+PI)*108,Vector2(118,200)+Vector2.from_angle(a+PI)*52,Color(CREAM,.85),1.8,0.,.8)
	for i in 3:
		var c:=Vector2(290+i*118,200)
		pipe(ellipse_path(c,40,86,0.,PI*.5,PI*1.5,14),8.,BRASS,1.4)
		sun(c+Vector2(4,0),18+i*8,[FLAME,Color("e59a4a"),GOLD][i],16,1.8)
		pipe(ellipse_path(c,40,86,0.,-PI*.5,PI*.5,14),8.,BRASS,1.4)
		lathe(c+Vector2(0,132),[[34,0],[34,6],[12,14],[10,44]],BRASS)
	arrow(Vector2(214,200),Vector2(246,200),GOLD,3.)

func p_module_11():
	# Collecte radiative : la lumière tombe sur des cellules.
	paper(GOLD,.26)
	sun(Vector2(104,96),50,GOLD,26,1.8)
	for i in 6:
		var a:=.12+i*.115
		wave(Vector2(104,96)+Vector2.from_angle(a)*104,Vector2(104,96)+Vector2.from_angle(a)*(286+i*7),5.,9.,FLAME.lerp(GOLD,i/6.),2.2)
	floor_at(356)
	shadow(Vector2(430,360),170)
	rod(Vector2(430,268),Vector2(430,352),8.,STEEL)
	lathe(Vector2(430,356),[[46,0],[46,6],[12,14]],STEEL)
	var a0:=Vector2(330,300)
	var u:=Vector2(170,-74)
	var v:=Vector2(56,-132)
	v=Vector2(34,-140)
	draw_colored_polygon([a0+Vector2(5,8),a0+u+Vector2(5,8),a0+u,a0],tone(STEEL,.2))
	draw_polygon([a0,a0+u,a0+u+v,a0+v],[Color("2e4a60"),Color("38586f"),Color("6e93a8"),Color("4a6d84")])
	for i in 7: stroke([a0+u*i/6.,a0+u*i/6.+v],1.5 if i%6 else 2.6,CREAM if i%6 else INK,.1,false)
	for i in 6: stroke([a0+v*i/5.,a0+v*i/5.+u],1.5 if i%5 else 2.6,CREAM if i%5 else INK,.1,false)
	pipe([Vector2(438,330),Vector2(496,340),Vector2(530,322)],3.4,COPPER,1.1)
	soft(Vector2(552,290),42,Color(GOLD,.7))
	glass(Vector2(552,312),[[12,0],[13,8],[28,30],[24,52],[6,62]])
	stroke([Vector2(544,300),Vector2(548,276),Vector2(552,288),Vector2(556,276),Vector2(560,300)],2.2,FLAME)
	lathe(Vector2(552,334),[[12,0],[14,4],[14,22]],BRASS)

func p_module_12():
	# Ingénierie solaire : un grand miroir et son foyer.
	paper(GOLD,.24)
	floor_at(358)
	var focus:=Vector2(330,196)
	var arc:=[]
	for i in 21:
		var t:=lerpf(-1.,1.,i/20.)
		arc.append(Vector2(526-70*t*t,196+t*150))
	for i in range(2,19,2):
		var p:Vector2=arc[i]
		stroke([Vector2(8,p.y),p],2.,Color(GOLD,.95),.2,false)
		stroke([p,focus],1.8,Color(FLAME,.85),.2,false)
	for i in 4: arrow(Vector2(40+i*24,110+i*58),Vector2(120+i*24,110+i*58),GOLD,2.6)
	pipe(arc,9.,STEEL)
	for i in range(1,20,3): stroke([arc[i]+Vector2(9,0),Vector2(560,196+(i-10)*9)],3.,tone(WOOD,.3),.2,false)
	rod(Vector2(560,130),Vector2(560,356),7.,WOOD)
	soft(focus,64,Color(GOLD,.8))
	rod(focus+Vector2(0,34),Vector2(330,356),6.,STEEL)
	orb(focus,30,COPPER)
	rays(focus,36,52,12,FLAME,2.)
	pipe([focus+Vector2(0,-28),Vector2(330,140),Vector2(300,112)],5.,COPPER,1.3)
	for i in 4: soft(Vector2(292-i*16,100-i*15),17+i*5,Color(CREAM,.85))
	leader(Vector2(326,222),Vector2(258,300),"foyer")

func p_module_13():
	# Séries stellaires : sept couleurs, du plus chaud au plus froid.
	sky(PLUM,50,Rect2(0,60,W,250))
	var tints:=[Color("9dbbe6"),Color("bcd2ea"),Color("e6eef6"),Color("fbf3dc"),GOLD,Color("e5934a"),Color("c9553a")]
	var sizes:=[46.,38.,30.,26.,23.,19.,14.]
	var x:=64.
	for i in 7:
		sun(Vector2(x,190),sizes[i],tints[i],18,1.42)
		note(Vector2(x,300),["O","B","A","F","G","K","M"][i],30)
		x+=sizes[i]+(sizes[i+1] if i<6 else 0.)+[25.,25.,27.,29.,32.,35.,0.][i]
	stroke([Vector2(40,322),Vector2(576,322)],1.6)
	note(Vector2(92,350),"30 000 °",18)
	note(Vector2(528,350),"3 000 °",18)
	arrow(Vector2(400,346),Vector2(220,346),Color(CREAM,.8),1.8)

func p_module_14():
	# Évolution stellaire : le chemin d'une étoile.
	sky(FLAME,50)
	dashes(ellipse_path(Vector2(308,206),214,122,0.,PI*.94,PI*2.62,90),Color(CREAM,.65),1.8)
	cloud(Vector2(92,214),60,46,PLUM,14,24)
	sun(Vector2(196,98),18,GOLD,14)
	sun(Vector2(388,92),25,GOLD,16)
	sun(Vector2(508,218),62,FLAME,22,1.4)
	nebula(Vector2(330,322),62)
	dot(Vector2(330,322),5,Color.WHITE)
	note(Vector2(92,292),"nuage",18)
	note(Vector2(196,150),"étoile",18)
	note(Vector2(508,336),"géante",18)
	leader(Vector2(322,322),Vector2(226,366),"naine blanche")

func p_module_15():
	# Assemblage des systèmes : un planétaire de laiton.
	paper()
	floor_at(360)
	shadow(Vector2(308,364),140)
	lathe(Vector2(308,356),[[84,0],[86,8],[62,18],[22,34],[14,60],[20,74],[12,92]],WOOD)
	gear(Vector2(308,254),40,22,BRASS)
	for item in [[0,-1.,206.,-14.],[1,1.,232.,4.],[2,-1.,132.,30.],[3,1.,146.,34.],[4,-1.,74.,-46.]]:
		var tip:=Vector2(308+item[1]*item[2],206+item[3])
		pipe([Vector2(308,238-item[0]*7),Vector2(308+item[1]*item[2]*.6,240-item[0]*8),Vector2(tip.x,232-item[0]*6),tip],3.4,BRASS,1.2)
		match int(item[0]):
			0: giant(tip+Vector2(0,-30),25,true)
			1: orb(tip+Vector2(0,-30),30,Color("d2a670"),func(): bands(tip+Vector2(0,-30),30,[COPPER,CREAM,OCHRE,CREAM,COPPER,OCHRE],.1))
			2: earth(tip+Vector2(0,-22),19)
			3: orb(tip+Vector2(0,-18),15,FLAME)
			4: orb(tip+Vector2(0,-14),10,STONE)
	rod(Vector2(308,240),Vector2(308,150),5.,BRASS)
	sun(Vector2(308,112),32,GOLD,22,1.75)

func p_module_16():
	# Fabrication en cohortes : une presse, des rangées identiques.
	paper()
	floor_at(352)
	block(40,286,520,20,26,WOOD)
	for x in [70.,300.,530.]: rod(Vector2(x,306),Vector2(x,350),8.,WOOD)
	for i in 11:
		var x:=70.+i*46.
		orb(Vector2(x,330),7,STEEL,Callable(),1.1)
	block(212,60,150,34,34,STEEL)
	for x in [222.,352.]: rod(Vector2(x,94),Vector2(x,270),7.,STEEL)
	rod(Vector2(287,94),Vector2(287,158),16.,BRASS)
	block(228,156,118,28,26,COPPER)
	for i in 3: draw_colored_polygon(ellipse_path(Vector2(252+i*36,184),13,13,0.,PI,TAU),tone(INK,.45))
	for i in 3: orb(Vector2(252+i*36,266),14,FLAME)
	soft(Vector2(288,262),70,Color(GOLD,.45),26)
	for i in 5:
		for j in 2: orb(Vector2(404+i*34+j*13,270-j*15),14,GOLD if j==0 else tone(GOLD,.4))
	for i in 3: rock(Vector2(82+i*40,268),16,STONE,i)
	arrow(Vector2(190,120),Vector2(190,200),RED,3.4)
	arrow(Vector2(430,214),Vector2(540,214),INK,2.4)

func p_module_17():
	# Formation des résidus compacts : une bille plus lourde qu'une montagne.
	paper(SLATE)
	var pans:=balance(Vector2(308,112),180,.16,236)
	var hill:=[Vector2(-62,12),Vector2(-40,-34),Vector2(-24,-26),Vector2(2,-82),Vector2(22,-46),Vector2(36,-54),Vector2(64,12)].map(func(p): return pans[0]+p)
	shape(PackedVector2Array(hill),tone(STONE,.62))
	hatch(PackedVector2Array([hill[3],hill[4],hill[5],hill[6],pans[0]+Vector2(12,12)]),1.1,5.,1.2)
	draw_colored_polygon([hill[3],pans[0]+Vector2(-9,-60),pans[0]+Vector2(0,-66),pans[0]+Vector2(9,-62)],CREAM)
	for i in 5: stroke([pans[0]+Vector2(-52+i*12,8),pans[0]+Vector2(-50+i*12,-4-i%2*5)],1.6,LEAFY)
	soft(pans[1]+Vector2(0,-2),52,Color("dcecff",.9))
	orb(pans[1]+Vector2(0,-1),13,Color("dfe9f2"))
	rays(pans[1]+Vector2(0,-1),19,38,14,Color(SLATE,.9),1.4)
	note(pans[0]+Vector2(0,52),"une montagne",18)
	note(pans[1]+Vector2(0,48),"une bille d’étoile morte",18)

func p_module_18():
	# Accrétion contrôlée : le gaz tombe en spirale dans un anneau de collecte.
	sky(FLAME,50)
	var c:=Vector2(318,204)
	pipe([Vector2(8,60),Vector2(96,64),Vector2(170,110),Vector2(214,160)],17.,FLAME,0.,7.)
	pipe([Vector2(8,60),Vector2(96,64),Vector2(170,110),Vector2(214,160)],7.,Color("ffe2a4"),0.,3.)
	pipe(ellipse_path(c,238,86,-.16,PI,TAU,18),8.,BRASS,1.4)
	black_hole(c,48)
	pipe(ellipse_path(c,238,86,-.16,0,PI,18),8.,BRASS,1.4)
	for i in 6:
		var p:=c+Vector2(cos(PI*(i+.5)/6.)*238,sin(PI*(i+.5)/6.)*86).rotated(-.16)
		glass(p+Vector2(0,26),[[9,0],[13,5],[13,28]])
		lathe(p+Vector2(0,25),[[8,0],[12,5],[12,6+i*3]],FLAME)
	note(Vector2(90,38),"gaz attiré",18)

func p_module_19():
	# Recyclage stellaire : la ronde de la matière.
	sky(PLUM,46)
	var c:=Vector2(308,204)
	for i in 3:
		var a:=-PI*.5+TAU*i/3.
		var path:=ellipse_path(c,170,118,0.,a+.46,a+TAU/3.-.50,18)
		stroke(path.slice(0,18),5.,Color(GOLD,.85),.2,false)
		arrow(path[16],path[18],GOLD,5.,0.,.8)
	sun(c+Vector2(0,-118),30,GOLD,20,1.8)
	var blast:=c+Vector2(150,66)
	soft(blast,74,Color(FLAME,.8))
	for k in 26: stroke([blast+Vector2.from_angle(TAU*k/26.)*14,blast+Vector2.from_angle(TAU*k/26.)*random.randf_range(40,66)],2.2,[GOLD,CREAM,FLAME][k%3],.3)
	dot(blast,9,Color.WHITE)
	cloud(c+Vector2(-150,66),62,46,PLUM,16,30)
	note(c+Vector2(0,-44),"une étoile brille",18)
	note(c+Vector2(150,150),"elle explose",18)
	note(c+Vector2(-150,150),"ses cendres nourrissent un nuage",18)

func p_module_20():
	# Collecte des nébuleuses : un chalut tiré dans les nuages.
	sky(PLUM,40)
	cloud(Vector2(210,170),220,120,PLUM,30)
	cloud(Vector2(130,230),150,80,FLAME,20)
	cloud(Vector2(290,120),120,60,AZURE,16)
	var mouth:=Vector2(330,214)
	var tail:=Vector2(120,250)
	for i in 9:
		var a:=PI*.5+PI*i/8.
		stroke(curve([mouth+Vector2(cos(a)*22,sin(a)*74),Vector2(220,232)+Vector2(cos(a)*16,sin(a)*50),tail+Vector2(0,sin(a)*8)]),1.4,Color(CREAM,.85),.2,false)
	for k in 6:
		var t:=k/6.
		stroke(ellipse_path(mouth.lerp(tail,t),lerpf(22,5,t),lerpf(74,18,t)),1.4,Color(CREAM,.85),.2,false)
	pipe(ellipse_path(mouth,22,74,0,0,TAU,18),4.,BRASS,1.2)
	for s:float in [-1.,1.]: stroke([mouth+Vector2(0,s*74),Vector2(470,190)],2.,CREAM,.2,false)
	shape(PackedVector2Array(curve([Vector2(464,190),Vector2(486,164),Vector2(556,160),Vector2(592,188),Vector2(556,214),Vector2(486,216),Vector2(464,190)])),Color("e8dcc0"))
	draw_texture_rect(dusk,Rect2(464,158,128,60),false)
	for i in 4: orb(Vector2(500+i*20,186),6,AZURE,Callable(),1.)
	for i in 3: soft(Vector2(456-i*4,190),14,Color(FLAME,.6))
	grains(Rect2(150,180,170,80),50,Color(CREAM,.9),.8,2.)

func p_module_21():
	# Chaînes interstellaires : une ligne de nacelles entre deux étoiles.
	sky(AZURE)
	var path:=curve([Vector2(70,120),Vector2(200,178),Vector2(330,196),Vector2(450,170),Vector2(552,104)],14)
	stroke(Array(path),2.6,CREAM,.1,false)
	stroke(Array(path).map(func(p): return p+Vector2(0,9)),1.4,Color(CREAM,.6),.1,false)
	sun(Vector2(62,112),34,FLAME,20)
	sun(Vector2(556,98),30,Color("bcd2ea"),20)
	for i in 5:
		var p:Vector2=path[6+i*11]
		orb(p,5,BRASS,Callable(),1.1)
		stroke([p,p+Vector2(0,34)],1.8,CREAM,.1,false)
		lathe(p+Vector2(0,82),[[14,0],[26,10],[30,42],[30,46]],[COPPER,BRASS,STEEL,BRASS,COPPER][i],true)
		for k in 9: orb(p+Vector2(random.randf_range(-22,22),36+random.randf_range(-9,3)),random.randf_range(4,7),[GOLD,STONE,AZURE][k%3],Callable(),.9)
	arrow(Vector2(250,330),Vector2(370,330),GOLD,2.6)
	note(Vector2(308,372),"quelques années-lumière",18)

func p_module_22():
	# Automatisation interstellaire : le rouage règle la ronde des machines.
	paper()
	gear(Vector2(226,212),104,30,BRASS)
	gear(Vector2(382,142),66,19,COPPER,.09)
	gear(Vector2(434,268),72,21,STEEL,.05)
	gear(Vector2(334,322),42,12,BRASS,.2)
	soft(Vector2(226,212),44,Color(CREAM,.7))
	star(self,Vector2(226,212),36,RED,8)
	ring(Vector2(226,212),38,1.6)
	stroke([Vector2(226,212),Vector2(226,132)],4.,INK,.1,false)
	stroke([Vector2(226,212),Vector2(280,240)],5.,INK,.1,false)
	dot(Vector2(226,212),7,INK)
	pipe([Vector2(498,268),Vector2(540,240),Vector2(556,196)],6.,STEEL)
	pipe([Vector2(556,196),Vector2(566,150),Vector2(540,118)],5.,STEEL)
	orb(Vector2(556,196),10,BRASS)
	for s:float in [-1.,1.]: pipe([Vector2(540,118),Vector2(528+s*13,102),Vector2(530+s*8,82)],3.6,COPPER,1.2)
	orb(Vector2(530,76),14,GOLD)
	note(Vector2(92,372),"tout se transmet",18)

func p_module_23():
	# Production des amas stellaires : mille étoiles sous cloche.
	paper(SLATE)
	floor_at(356)
	shadow(Vector2(308,360),170)
	lathe(Vector2(308,352),[[150,0],[152,6],[140,22]],WOOD)
	var bell:=supple([[128,0],[128,90],[126,160],[112,216],[78,266],[34,292],[10,298]])
	lathe(Vector2(308,332),bell,Color("26313f"),false,.14,1.,0.)
	for k in 3: soft(Vector2(308,196),130-k*36,Color([AZURE,Color("e9dcb4"),CREAM][k],.42))
	for i in 420:
		var d:=absf(random.randfn())*42.
		var p:=Vector2(308,196)+Vector2.from_angle(random.randf()*TAU)*d
		if d<124: dot(p,random.randf_range(.8,2.6),[CREAM,Color("f6d58c"),Color("bcd6f0"),Color("e89a72")][i%4])
	pen=INK
	glass(Vector2(308,332),bell,ICE,.14)
	lathe(Vector2(308,36),[[5,0],[4,6],[10,14],[4,22]],BRASS)

func p_module_24():
	# Réplicateurs intergalactiques : deux galaxies échangent leur gaz.
	sky(AZURE,60)
	stream([Vector2(190,170),Vector2(270,118),Vector2(360,140),Vector2(440,232)],30.,Color("bcd2ea"),14.)
	stream([Vector2(170,230),Vector2(112,306),Vector2(30,346)],24.,Color("bcd2ea"),8.)
	stream([Vector2(470,250),Vector2(530,322),Vector2(604,338)],20.,Color("e8d8c0"),7.)
	spiral(Vector2(182,196),112,.62,-.5)
	spiral(Vector2(448,240),84,.42,.5,Color("e8d8c0"))
	arrow(Vector2(250,100),Vector2(392,152),GOLD,2.4,-.16)
	arrow(Vector2(372,302),Vector2(240,292),GOLD,2.4,-.16)

func p_module_25():
	# Fabrication massive : l'atelier en coupe, étage par étage.
	paper()
	floor_at(368)
	shape(PackedVector2Array([Vector2(66,110),Vector2(308,34),Vector2(550,110)]),tone(COPPER,.56))
	for i in 11: stroke([Vector2(308,40),Vector2(90+i*43,108)],1.,Color(INK,.45),.2)
	draw_rect(Rect2(84,110,448,256),Color(CREAM,.75))
	for level in 3:
		var y:=192.+level*86.
		block(84,y,448,9,0,WOOD,1.4)
		for i in 5:
			var x:=120.+i*92.
			match (i+level)%4:
				0:
					gear(Vector2(x,y-32),25,12,[BRASS,COPPER,STEEL][level],i)
					rod(Vector2(x,y-32),Vector2(x,y),4.,STEEL)
				1:
					lathe(Vector2(x,y-1),[[20,0],[24,6],[24,34],[10,46],[8,60]],[COPPER,STEEL,BRASS][level])
				2:
					block(x-24,y-30,40,28,14,STEEL,1.3)
					soft(Vector2(x-4,y-16),16,Color(FLAME,.9))
				_:
					for k in 6: orb(Vector2(x-20+k%3*20,y-9-floori(k/3.)*17),9,[GOLD,FLAME,AZURE][level],Callable(),1.1)
	for x in [84.,532.]: rod(Vector2(x,110),Vector2(x,366),6.,STONE)
	pipe([Vector2(566,366),Vector2(576,210),Vector2(566,100),Vector2(572,62)],8.,STEEL)
	for i in 3: soft(Vector2(576+i*7,50-i*16),17+i*4,Color(STONE,.6))

func p_module_26():
	# Réseau de transfert : des tubes entre les ateliers.
	paper(LEAFY)
	var spots:=[Vector2(96,110),Vector2(250,72),Vector2(438,96),Vector2(548,212),Vector2(410,304),Vector2(214,320),Vector2(74,254),Vector2(300,196)]
	for pair in [[0,7],[1,7],[2,7],[3,4],[4,7],[5,7],[6,0],[2,3],[5,6]]:
		var a:Vector2=spots[pair[0]]
		var b:Vector2=spots[pair[1]]
		pipe([a,(a+b)*.5+(b-a).orthogonal()*.10,b],6.5,ICE,1.4)
		for t in [.28,.52,.76]: orb(a.lerp(b,t)+(b-a).orthogonal()*.10*4.*t*(1.-t)*.5,4.6,RED,Callable(),1.)
	for i in 8:
		var p:Vector2=spots[i]
		var r:=40. if i==7 else 25.
		shadow(p+Vector2(4,r*.8),r*1.3,.3)
		orb(p,r,[COPPER,BRASS,STEEL,COPPER,BRASS,STEEL,BRASS,CREAM][i])
		ring(p,r*.66,1.3)
		if i==7: gear(p,25,14,BRASS)
		else: body([0,3,4,9,6,14,1][i],p,r*.5)

func p_module_27():
	# Assemblage des galaxies : façonnées au tour du potier.
	paper(PLUM)
	floor_at(368)
	shadow(Vector2(308,372),130)
	rod(Vector2(308,300),Vector2(308,366),12.,WOOD)
	lathe(Vector2(308,366),[[78,0],[80,6],[80,18]],WOOD)
	lathe(Vector2(308,308),[[150,0],[156,6],[156,20]],STONE,false,.26)
	draw_colored_polygon(round_shape(Vector2(308,262),190,.36,60),Color("202a38",.92))
	ring(Vector2(308,262),190,1.4,Color(INK,.6),.36)
	spiral(Vector2(308,258),176,.34,0.,Color("cfd8e8"),2,4.4,1.8)
	for s:float in [-1.,1.]:
		var palm:=PackedVector2Array(curve([Vector2(308+s*300,120),Vector2(308+s*236,150),Vector2(308+s*196,190),Vector2(308+s*160,232),Vector2(308+s*150,252),Vector2(308+s*172,250),Vector2(308+s*200,232),Vector2(308+s*214,246),Vector2(308+s*236,232),Vector2(308+s*262,206),Vector2(308+s*312,190)],6))
		draw_colored_polygon(palm,Color("e3b48a"))
		stroke(Array(palm),2.)
		for k in 3: stroke([Vector2(308+s*(186+k*14),216+k*4),Vector2(308+s*(206+k*13),194+k*4),Vector2(308+s*(232+k*12),182+k*5)],1.3)
	arrow(Vector2(210,336),Vector2(404,336),RED,2.6,.10)

func p_module_28():
	# Raffinage galactique : une galaxie, ses éléments en flacons.
	paper(SLATE)
	floor_at(354)
	draw_colored_polygon(round_shape(Vector2(196,120),168,.56,60),Color("202a38",.95))
	ring(Vector2(196,120),168,1.6,INK,.56)
	pen=CREAM
	spiral(Vector2(196,120),146,.46,-.15,Color("cfd8e8"),2,3.8,1.4)
	pen=INK
	lathe(Vector2(196,278),[[10,0],[12,26],[94,62],[98,66]],BRASS,false,.18)
	pipe([Vector2(196,276),Vector2(202,312),Vector2(250,324),Vector2(318,322)],7.,COPPER)
	for i in 4:
		var x:=352.+i*62.
		shadow(Vector2(x,352),32)
		lathe(Vector2(x,346),[[20,0],[24,6],[24,24+i*9]],[AZURE,Color("5d5a55"),RED,GOLD][i])
		glass(Vector2(x,348),[[20,0],[25,6],[25,66],[11,82],[11,96]])
		note(Vector2(x,228),["H","C","O","Fe"][i],28)

func p_module_29():
	# Colonies de fabrication : des ateliers sur plusieurs petits mondes.
	sky(LEAFY)
	var spots:=[[Vector2(128,264),66.,Color("b98b62")],[Vector2(330,170),54.,Color("7fa6b2")],[Vector2(512,276),58.,Color("a9a08c")]]
	for pair in [[0,1],[1,2],[0,2]]:
		var a:Vector2=spots[pair[0]][0]
		var b:Vector2=spots[pair[1]][0]
		dashes(Array(curve([a,(a+b)*.5+(b-a).orthogonal()*(-.14 if pair!=[0,2] else .16),b],16)),GOLD,2.2,12.,8.)
	for item in spots:
		var c:Vector2=item[0]
		var r:float=item[1]
		orb(c,r,item[2],func():
			for k in 4: crater(c+Vector2.from_angle(k*1.7+r)*r*.5,r*.13,item[2]))
		for k in 3:
			var a:=-PI*.5+(k-1)*.52
			var p:=c+Vector2.from_angle(a)*r*.98
			var dome:=ellipse_path(p,r*.26,r*.26,a+PI*.5,PI,TAU,16)
			draw_colored_polygon(PackedVector2Array(dome),Color(ICE,.95))
			soft(p-Vector2(r*.06,r*.10),r*.16,Color(GOLD,.8))
			contour(dome,1.4)
			rod(p+Vector2.from_angle(a)*r*.25,p+Vector2.from_angle(a)*r*.44,1.8,STEEL,-1.,.9)
	for item:Array in [[Vector2(226,190),-.42],[Vector2(436,196),.42],[Vector2(318,330),0.]]:
		# Une petite barge ronde, avec sa cabine et sa caisse.
		var way:=Vector2.from_angle(item[1])
		var p:Vector2=item[0]
		soft(p-way*24,16,Color(GOLD,.8))
		pipe([p-way*15,p+way*13],8.,CREAM,1.3)
		orb(p+way*17,7,ICE,Callable(),1.2)
		block(p.x-8,p.y-13,12,9,4,BRASS,1.)

func p_module_30():
	# Assemblage des amas : la gravité tire les galaxies vers le même point.
	sky(PLUM,40)
	var c:=Vector2(308,202)
	soft(c,150,Color(GOLD,.40))
	for i in 9:
		var a:=TAU*i/9.+.2
		var p:=c+Vector2(cos(a)*244,sin(a)*146)
		arrow(p.lerp(c,.20),p.lerp(c,.58),Color(GOLD,.85),2.2,.10)
		if i%2==0: spiral(p,46,.5,a,Color("cfd8e8"),2,3.4,.35)
		else: ellip(p,30,.74,a)
	ellip(c,54,.82,.3)
	ring(c,72,1.5,Color(CREAM,.6))
	cluster(c,60,5)

func p_module_31():
	# Générateurs cosmiques : des bobines autour des jets d'un trou noir.
	sky(FLAME,50)
	var c:=Vector2(308,214)
	for s:float in [-1.,1.]:
		for k in 3: draw_polygon([c,c+Vector2(-40+k*12,s*206),c+Vector2(40-k*12,s*206)],[Color("dcecff",.75),Color("9fc4e8",.05),Color("9fc4e8",.05)])
	for s:float in [-1.,1.]:
		for i in 3:
			var y:float=c.y+s*(84+i*32)
			if y<16 or y>390: continue
			pipe(ellipse_path(Vector2(308,y),44+i*9,12+i*2,0.,0.,TAU,20),5.5,COPPER,1.2)
	black_hole(c,34,.24,0.)
	for s:float in [-1.,1.]:
		pipe([Vector2(308+s*60,118),Vector2(308+s*140,110),Vector2(308+s*214,150),Vector2(308+s*226,232)],4.,COPPER,1.1)
		lathe(Vector2(308+s*226,328),[[40,0],[44,6],[44,78],[36,90]],BRASS)
		soft(Vector2(308+s*226,284),30,Color(GOLD,.85))
		stroke([Vector2(308+s*226+6,262),Vector2(308+s*226-10,288),Vector2(308+s*226+6,284),Vector2(308+s*226-6,310)],3.4,RED,.2,false)

func p_module_32():
	# Collecte du gaz diffus : une immense gueule dans presque rien.
	sky(AZURE,40)
	grains(Rect2(0,20,330,360),90,Color(CREAM,.8),.8,2.)
	var mouth:=Vector2(330,204)
	for i in 13:
		var y:=-150.+i*25.
		stroke(curve([Vector2(20+absf(i-6)*8,204+y*1.28),Vector2(200,204+y*1.1),mouth+Vector2(-10,y*.92),Vector2(436,204+y*.16)]),1.3,Color(ICE,.55),.3)
	for k in 5: pipe(ellipse_path(mouth+Vector2(k*24,0),40-k*7,146-k*28,0,0,TAU,26),4.4,BRASS if k%2==0 else COPPER,1.2)
	for s:float in [-1.,1.]: rod(mouth+Vector2(0,s*146),mouth+Vector2(110,s*30),4.,STEEL,-1.,1.1)
	pipe([Vector2(430,204),Vector2(560,204)],27.,STEEL)
	for x in [452.,486.,520.]: stroke([Vector2(x,177),Vector2(x,231)],1.6,INK,.1,false)
	for i in 3: soft(Vector2(574+i*14,204),20,Color(FLAME,.7))
	soft(Vector2(470,204),30,Color(GOLD,.7))
	note(Vector2(470,376),"un atome par mètre cube",18)

func p_module_33():
	# Construction universelle : un échafaudage de l'atome à l'amas.
	paper()
	floor_at(376)
	for s:float in [-1.,1.]: rod(Vector2(308+s*140,374),Vector2(308+s*92,22),6.,WOOD)
	for i in 5:
		var y:=372.-i*78.
		var half:=140.-i*10.7
		rod(Vector2(308-half,y),Vector2(308+half,y),4.5,WOOD)
		if i<4:
			stroke([Vector2(308-half,y),Vector2(308-half+30,y-78)],2.4,tone(WOOD,.25))
			stroke([Vector2(308+half,y),Vector2(308+half-30,y-78)],2.4,tone(WOOD,.25))
	atom(Vector2(308,334),32,1,0,1)
	rock(Vector2(262,274),17,STONE)
	earth(Vector2(312,262),27)
	moon(Vector2(360,274),13)
	sun(Vector2(308,180),20,GOLD,18,1.6)
	draw_colored_polygon(round_shape(Vector2(308,98),74,.42,40),Color("202a38",.95))
	pen=CREAM
	spiral(Vector2(308,98),68,.36,-.1,Color("cfd8e8"),2,3.6,.7)
	pen=INK
	ring(Vector2(308,98),74,1.5,INK,.42)
	for item in [[334.,"l’atome"],[262.,"les mondes"],[184.,"les étoiles"],[104.,"les galaxies"]]: words(Vector2(470,item[0]),item[1],19,INK)
	pipe([Vector2(100,374),Vector2(116,220),Vector2(150,60)],3.,WOOD,1.2)
	pipe([Vector2(126,374),Vector2(140,222),Vector2(170,64)],3.,WOOD,1.2)
	for i in 12: stroke([Vector2(102+i*4.2,356-i*25),Vector2(127+i*4,356-i*25)],2.4,tone(WOOD,.25))

func p_module_34():
	# Synthèse de l'univers : la grande sphère armillaire.
	paper(OCHRE,.24)
	floor_at(378)
	shadow(Vector2(308,382),110)
	lathe(Vector2(308,376),[[70,0],[72,6],[44,16],[14,28],[10,44],[18,54],[8,62]],WOOD)
	var c:=Vector2(308,170)
	pipe(ellipse_path(c,150,150,0.,PI*.12,PI*.88,18),6.,BRASS)
	draw_colored_polygon(round_shape(c,126,1.,64),Color("1c2532"))
	pen=CREAM
	var nodes:=[]
	for i in 15: nodes.append(c+Vector2.from_angle(i*2.3999)*108.*sqrt((i+.4)/15.))
	for i in 15:
		for j in range(i+1,15):
			if nodes[i].distance_to(nodes[j])<72: stroke(curve([nodes[i],(nodes[i]+nodes[j])*.5+Vector2(random.randf_range(-8,8),random.randf_range(-8,8)),nodes[j]]),1.6,Color(Color("d9b98c"),.75),.6)
	for p in nodes:
		soft(p,16,Color(GOLD,.7))
		dot(p,3.4,CREAM)
	pen=INK
	draw_texture_rect(dusk,Rect2(c-Vector2.ONE*126,Vector2.ONE*252),false,Color(1,1,1,.65))
	ring(c,126,2.)
	pipe(ellipse_path(c,140,140,0.,0.,TAU,34),5.,BRASS)
	pipe(ellipse_path(c,140,44,-.40,0.,PI,18),5.,BRASS)
	pipe(ellipse_path(c,48,140,.35,-PI*.5,PI*.5,18),5.,BRASS)
	for k in 12: stroke([c+Vector2.from_angle(TAU*k/12.)*134,c+Vector2.from_angle(TAU*k/12.)*146],1.6)
	orb(c+Vector2(0,-150),9,BRASS)

# ---- Plans du laboratoire ----

func p_pole():
	# Le corridor s'ouvre vers le pôle industriel.
	sky(OCHRE,60)
	ark(Vector2(308,190),2.3)
	arrow(Vector2(214,196),Vector2(398,196),GOLD,5.)
	note(Vector2(156,336),"pôle de recherche",19)
	note(Vector2(460,336),"pôle industriel",19)

func p_foundry():
	# La Fonderie : cuves, creuset et corps qui prend forme.
	paper(FLAME)
	foundry_at(9)

func foundry_at(kind:int):
	floor_at(360)
	shadow(Vector2(308,364),190)
	for s:float in [-1.,1.]:
		lathe(Vector2(308+s*194,354),[[46,0],[50,6],[50,118],[34,136],[14,144]],COPPER)
		for y in [30.,72.,112.]: stroke(ellipse_path(Vector2(308+s*194,354-y),50,11,0,0,PI),1.8)
		pipe([Vector2(308+s*194,214),Vector2(308+s*190,168),Vector2(308+s*140,154),Vector2(308+s*112,196),Vector2(308+s*96,250)],7.,COPPER)
	lathe(Vector2(308,356),[[62,0],[70,8],[108,52],[116,84],[116,92]],STEEL,true,.24)
	soft(Vector2(308,262),110,Color(FLAME,.95),26)
	soft(Vector2(308,260),70,Color("ffe6ac"),15)
	for i in 5: stroke(curve([Vector2(250+i*29,252),Vector2(244+i*31,222),Vector2(256+i*27,196)]),1.6,Color(FLAME,.7),1.)
	soft(Vector2(308,120),130,Color(GOLD,.28))
	if kind in [2,12,13,14,15,16,17]:
		draw_colored_polygon(round_shape(Vector2(308,120),96,1.,56),Color("1e2734"))
		pen=CREAM
		body(kind,Vector2(308,120),80)
		pen=INK
		pipe(ellipse_path(Vector2(308,120),98,98,0.,0.,TAU,34),4.,BRASS,1.3)
	else: body(kind,Vector2(308,120),76)

func automate_at(kind:int,rank:int):
	# L'automate : sa vitrine, son bras, et autant de rouages que de rangs.
	paper(LEAFY)
	floor_at(360)
	shadow(Vector2(250,364),150)
	block(130,300,250,54,40,CREAM)
	for i in 5: gear(Vector2(162+i*46,328),16,10,BRASS if i<rank else tone(STONE,.75),i*.3)
	draw_colored_polygon(PackedVector2Array([Vector2(160,300),Vector2(160,110),Vector2(350,110),Vector2(350,300)]),Color("202a38",.94))
	pen=CREAM
	soft(Vector2(255,206),100,Color(AZURE,.25))
	body(kind,Vector2(255,208),70)
	pen=INK
	for x in [160.,350.]: rod(Vector2(x,300),Vector2(x,104),5.,BRASS)
	lathe(Vector2(255,112),[[104,0],[106,4],[96,18]],BRASS)
	pipe([Vector2(392,286),Vector2(440,238),Vector2(436,170)],8.,STEEL)
	pipe([Vector2(436,170),Vector2(432,112),Vector2(480,84)],7.,STEEL)
	for p in [Vector2(392,286),Vector2(436,170)]: orb(p,12,BRASS)
	pipe([Vector2(480,84),Vector2(520,78),Vector2(556,64)],20.,CREAM,1.6,27.)
	soft(Vector2(566,60),32,Color(GOLD,.8))
	arrow(Vector2(560,130),Vector2(596,30),RED,2.6,-.2) if rank>0 else null

func p_automates(): automate_at(4,1)

func p_archives():
	# Le lutrin et le livre de l'Ancien Monde.
	paper(OCHRE,.24)
	floor_at(368)
	shadow(Vector2(308,372),130)
	lathe(Vector2(308,366),[[92,0],[94,8],[40,22],[18,40],[14,110],[24,128],[16,140]],WOOD)
	draw_colored_polygon([Vector2(146,240),Vector2(470,240),Vector2(440,136),Vector2(176,136)],tone(WOOD,.44))
	contour([Vector2(146,240),Vector2(470,240),Vector2(440,136),Vector2(176,136)],2.)
	for s:float in [-1.,1.]:
		var page:=[Vector2(308,222),Vector2(308+s*40,206),Vector2(308+s*144,214),Vector2(308+s*122,116),Vector2(308+s*34,108),Vector2(308,124)]
		for k in 3: stroke([Vector2(308,226+k*3),Vector2(308+s*42,210+k*3),Vector2(308+s*146,218+k*3)],1.2)
		draw_colored_polygon(PackedVector2Array(page),tone(CREAM,.62))
		soft(Vector2(308+s*14,170),24,Color(INK,.30),64)
		contour(page,1.8)
		for i in 6: stroke([Vector2(308+s*40,176+i*5.4-i*.2),Vector2(308+s*126,180+i*5.4)],1.2,Color(INK,.55),.4)
		if s<0: star(self,Vector2(222,146),19,RED,10)
		else: ring(Vector2(392,146),19,1.6); 
	spiral(Vector2(392,146),16,.7,0.,GOLD,2,3.,.2)
	for i in 16: soft(Vector2(308+random.randf_range(-120,120),70+random.randf_range(-40,40)),random.randf_range(6,16),Color(GOLD,.35))
	rays(Vector2(308,120),70,104,11,Color(GOLD,.9),2.,PI*.7,-PI*.85)

func p_amplifier():
	# L'amplificateur : une main, une sphère de matière, un éclat plus grand.
	paper(GOLD,.22)
	soft(Vector2(308,150),190,Color(GOLD,.45))
	rays(Vector2(308,150),104,170,30,Color(OCHRE,.95),2.2)
	var hand:=PackedVector2Array(curve([Vector2(120,400),Vector2(170,330),Vector2(196,276),Vector2(214,246),Vector2(232,262),Vector2(236,292),Vector2(300,300),Vector2(372,286),Vector2(404,250),Vector2(424,254),Vector2(414,296),Vector2(384,338),Vector2(330,366),Vector2(276,400)],6))
	draw_colored_polygon(hand,Color("e3b48a"))
	stroke(Array(hand),2.4)
	for k in 3: stroke(curve([Vector2(262+k*36,300-k*3),Vector2(270+k*34,316-k*3),Vector2(262+k*34,336-k*4)]),1.5)
	orb(Vector2(308,196),80,Color(ICE,.55))
	for i in 90:
		var d:=sqrt(random.randf())*64
		dot(Vector2(308,196)+Vector2.from_angle(random.randf()*TAU)*d,random.randf_range(1,3.4),tone(GOLD,random.randf_range(.3,1.)))
	soft(Vector2(308,196),46,Color(1,1,.92,.9))
