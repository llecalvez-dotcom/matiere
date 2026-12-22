extends RefCounted
## Apparence propre à chaque corps, déduite de sa famille et de son rang.
## Rien n'est sauvegardé : un même rang redonne toujours le même objet. Le rang 0
## reprend l'aspect de l'objet historique dont il porte le nom (landmarks.gd).

enum World {DESERT,OCEAN,LAVA,CRATERS,ICE,VEIL,HAZE,GAS}
const ROCK_SHAPES:=8

static func random_for(kind:int,slot:int)->RandomNumberGenerator:
	var random:=RandomNumberGenerator.new()
	random.seed=hash(Vector2i(kind*7919+17,slot))
	return random

static func rock_shape(slot:int)->int:
	return 0 if slot==0 else 1+(slot-1)%(ROCK_SHAPES-1)

static func pick(random:RandomNumberGenerator,values:Array):
	return values[random.randi_range(0,values.size()-1)]

static func rock(kind:int,slot:int)->Dictionary:
	var random:=random_for(kind,slot)
	var seed_value:=random.randf_range(0.,40.)
	if kind==2:
		# Noyaux sombres et poussiéreux, glace visible par plaques.
		var tone:Array=pick(random,[["57534f","8d857b"],["4c5257","8b979d"],["625547","9b8b74"]])
		return {"tint":Color(tone[0]),"tint2":Color(tone[1]),"seed":seed_value,"ice":.62 if slot==0 else random.randf_range(.35,.8),"craters":.35,"metal":0.,"stretch":Vector3(1.,random.randf_range(.84,1.),random.randf_range(.84,1.))}
	if kind==1 and slot==0:
		# Cérès : corps presque sphérique, sombre, dépôts clairs isolés.
		return {"tint":Color("6d6a66"),"tint2":Color("8f8b84"),"seed":7.3,"ice":.16,"craters":1.,"metal":0.,"stretch":Vector3(1.,.95,1.)}
	var palette:Array=pick(random,[["57585b","8c8a86",0.],["6b5b4c","a58e73",0.],["7d776f","b8ada0",0.],["4a4642","6f675f",0.],["70706f","b3ada3",.7],["74503d","a8795a",0.]])
	return {"tint":Color(palette[0]),"tint2":Color(palette[1]),"seed":seed_value,"ice":0.,"craters":random.randf_range(.45,1.) if kind==1 else .25,"metal":palette[2],
		"stretch":Vector3(1.,random.randf_range(.66,1.),random.randf_range(.72,1.))}

static func world(kind:int,slot:int)->Dictionary:
	var random:=random_for(kind,slot)
	var look:={"seed":random.randf_range(0.,40.),"cap":.92,"cloud":0.,"heat":0.,"spot":0.,"ring":0.,"tilt":random.randf_range(-.45,.45)}
	var palette:Array
	if kind==3:
		if slot==0:
			look.merge({"world":World.CRATERS,"cloud":.85,"tilt":.05},true) # La Lune et ses mers.
			palette=["4a4b4e","a9a6a0","d8d5ce"]
		else:
			var choice:Array=pick(random,[
				[World.CRATERS,"504c48","8f877c","c9c1b4"],[World.CRATERS,"3c3937","6d655c","b8ad9d"],
				[World.ICE,"8a5a41","d3d6d2","f4f7f6"],[World.ICE,"6c7c8b","b9cbd6","f1f7fb"],
				[World.VEIL,"a5682a","d99a4b","f0c77f"],[World.LAVA,"8d7a33","d2bd55","f3e6a0"]])
			look.world=choice[0]
			look.cloud=random.randf_range(0.,.7)
			if choice[0]==World.LAVA: look.heat=.42
			palette=[choice[1],choice[2],choice[3]]
	elif kind==4:
		if slot==0:
			look.merge({"world":World.DESERT,"cap":.90,"tilt":.42},true) # Mars.
			palette=["57301f","b96536","dda06b"]
		else:
			var choice:Array=pick(random,[
				[World.DESERT,"6a4a33","b98a59","e3c391"],[World.DESERT,"4d3a3a","8f5b4c","c99577"],
				[World.OCEAN,"0b2f52","4f6b35","b49a66"],[World.OCEAN,"0d4650","6c7044","c4b184"],[World.OCEAN,"14294f","6e4b3c","a98a72"],
				[World.LAVA,"1d1717","3a2c29","6b4d43"],[World.CRATERS,"4d4845","857b72","c1b5a7"],
				[World.VEIL,"a8834c","dcc084","f3e4ba"],[World.ICE,"6b7f95","b3c9d8","f2f8fc"]])
			look.world=choice[0]
			look.cap=random.randf_range(.72,.97)
			look.cloud=random.randf_range(.35,.8) if choice[0]==World.OCEAN else random.randf_range(0.,.4)
			if choice[0]==World.LAVA: look.heat=1.
			palette=[choice[1],choice[2],choice[3]]
	elif kind==5:
		look.world=World.HAZE
		palette=["2f6d8a","6fb3c4","c9e6e6"] if slot==0 else pick(random,[["274f86","5c8fc4","bcd8ee"],["2f7f7b","77bfb0","d3efe2"],["5b5a8a","9a96c2","dedaf0"],["7e6f58","bdab8a","ebe0c6"],["23405f","45789f","9fc7dd"]])
		if slot>0 and random.randf()<.16: look.ring=random.randf_range(.25,.5)
	else:
		look.world=World.GAS
		if slot==0:
			look.merge({"spot":1.,"tilt":.06},true) # Jupiter et la Grande Tache rouge.
			palette=["8c5537","cfa67c","f3e6d2"]
		elif slot==1:
			look.merge({"heat":.8,"tilt":.02},true) # 51 Pegasi b, Jupiter chaude.
			palette=["3a1c1c","7c3d2c","c98455"]
		else:
			palette=pick(random,[["9a7b4f","d6bb85","f4e6c4"],["8c5537","cfa67c","f3e6d2"],["2d4c7c","6b93bf","d5e6f2"],["66453f","a9776a","e4c4b0"],["4d5f63","93a9a5","dfe9e0"],["3a1c1c","7c3d2c","c98455"]])
			if palette[0]=="3a1c1c": look.heat=random.randf_range(.4,.9)
			look.spot=random.randf_range(.5,1.) if random.randf()<.55 else 0.
			if random.randf()<.42: look.ring=random.randf_range(.55,1.)
	look.colors=[Color(palette[0]),Color(palette[1]),Color(palette[2])]
	return look

# Teintes saturées, à la manière des images en fausses couleurs de SDO.
const PLASMA=[Color("ff4d1f"),Color("ff8a2b"),Color("ffc04a"),Color("6ea6ff"),Color("c3d8ff"),Color("74bcff")]

static func star(kind:int,slot:int)->Dictionary:
	var base:Color=PLASMA[kind-7]
	var random:=random_for(kind,slot)
	var tint:=base
	if slot>0:
		tint=Color.from_hsv(fposmod(base.h+random.randf_range(-.018,.018),1.),clampf(base.s*random.randf_range(.78,1.2),0.,1.),1.)
	# Les naines rouges sont souvent actives ; les étoiles massives ont peu de taches.
	var activity:float={7:.9,8:.6,9:.5,10:.22,11:0.,12:0.}[kind]*(1. if slot==0 else random.randf_range(.5,1.35))
	return {"tint":tint,"seed":random.randf_range(0.,40.),"activity":clampf(activity,0.,1.)}

static func nebula(slot:int)->Dictionary:
	var random:=random_for(14,slot)
	var palettes:=[["9fe4ff","4b8fd0","e0713a"],["b8f1ec","3fa79c","d95a4b"],["d6e2ff","7a72cf","e58d50"],["c8f5d4","4aa37d","cf5f6c"]]
	var colors:Array=palettes[0] if slot==0 else pick(random,palettes)
	return {"seed":4.2 if slot==0 else random.randf_range(0.,40.),"form":0 if slot==0 else random.randi_range(0,2),
		"stretch":1.18 if slot==0 else random.randf_range(.9,1.45),"colors":[Color(colors[0]),Color(colors[1]),Color(colors[2])]}

static func galaxy(kind:int,slot:int,member:=0)->Dictionary:
	var random:=random_for(kind,slot*16+member)
	if kind==16 and slot==0: # Andromède : spirale serrée à grand bulbe.
		return {"seed":3.7,"arms":2.,"pitch":.24,"bar":.1,"bulge":.75,"elliptical":0.,"warm":.35}
	var elliptical:=random.randf()<(.45 if kind==17 else .16)
	return {"seed":random.randf_range(0.,40.),"arms":float(pick(random,[2,2,2,3,4])),"pitch":random.randf_range(.22,.46),
		"bar":random.randf_range(.45,1.) if random.randf()<.4 else 0.,"bulge":random.randf_range(.3,.8),"elliptical":1. if elliptical else 0.,"warm":random.randf_range(0.,.6)}
