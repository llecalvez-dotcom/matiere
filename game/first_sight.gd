extends "res://interface.gd"
## La fenêtre d'un objet créé pour la première fois : sa grande image, ce que c'est, et
## l'astre réel dont il porte le nom. Elle ne se ferme qu'après le temps de la lire.
const Atlas=preload("atlas_data.gd")
const Landmarks=preload("landmarks.gd")
const C=preload("campaign.gd")
const Chronicle=preload("chronicle.gd")
const SECOND:=51            # La deuxième géante gazeuse a sa propre page.
const PACE:=50.             # Caractères lus par seconde, au plus vite.
const WAIT:=[4.,7.]         # Attente minimale et maximale, en secondes.
const WIDE:=1190.
const TALL:=570.
## Ce que l'astre change dans le ciel, et pourquoi (voir grow, dans horizon.gd).
const SKY:={
	0:"Il ne produit aucune lumière. Sans étoile, ton univers reste noir.",
	2:"Sans étoile pour chauffer sa glace, elle n’a pas encore de queue.",
	7:"Le ciel était noir : voici sa première lumière, faible et rouge.",
	8:"Sa surface plus chaude ajoute de l’orange au ciel.",
	9:"Sa lumière commence à éclairer la poussière entre les étoiles.",
	10:"Ses ultraviolets font rougeoyer l’hydrogène, et la poussière renvoie son bleu.",
	11:"Minuscule mais brûlante, elle ajoute des points blancs au ciel.",
	12:"La supernova dont elle est née laisse des gaz lumineux dans le ciel.",
	13:"Il n’émet pas de lumière visible : seul le gaz qui tourne autour de lui brille.",
	14:"Son oxygène brille en vert, son hydrogène en rouge.",
	15:"Ses étoiles renforcent la bande lumineuse du ciel.",
	16:"Des milliards d’étoiles, si loin qu’elles forment une seule tache de lumière.",
	17:"Des centaines de galaxies s’allument dans la même région du ciel."}
var game
var key:=0
var wait:=0.
var next:Button
var bottom:=0.              # Bas du texte, qui ne doit jamais toucher le bouton.

## Ce que dit la fenêtre : {over, title, body, name, story, picture, page}.
static func words(which:int,state)->Dictionary:
	if which==SECOND:
		return {"over":"Ta deuxième géante gazeuse","title":Landmarks.SECOND_GIANT,"body":"","name":"","sky":"","story":Landmarks.history(Landmarks.SECOND_GIANT),"picture":Atlas.portrait("nom_51"),"page":""}
	var page:=""
	if state.built.has("archives"):
		for item in Chronicle.PAGES: if item.need==["famille",which]: page=item.title
	return {"over":("Ta toute première création" if which==0 else "Première création"),"title":C.NAMES[which],"body":opening(Atlas.BODY_TEXT[which]),
		"name":Landmarks.NAMES[which],"story":Landmarks.HISTORY[which],"sky":"" if which==2 and lit(state) else SKY.get(which,""),"picture":Atlas.portrait("nom_%d" % which),"page":page}

## Vrai si une étoile brille déjà.
static func lit(state)->bool: return range(7,11).any(func(i): return state.bodies[i]!="0")

## Les premières phrases d'un texte, jusqu'à deux cents caractères environ.
static func opening(text:String)->String:
	var out:=""
	for part in text.split(". "):
		var more:=part if part.ends_with(".") else part+"."
		if out!="" and out.length()+more.length()>200: break
		out+=(" " if out!="" else "")+more
	return out

func build(owner_game,which:int):
	game=owner_game
	key=which
	var said:=words(which,game.state)
	var photo:=TextureRect.new()
	photo.texture=load(said.picture)
	photo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	photo.texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	photo.material=ShaderMaterial.new()
	photo.material.shader=preload("window_photo.gdshader")
	photo.material.set_shader_parameter("extent",Vector2(688,514))
	put(self,photo,28,28,688,514)
	photo.mouse_filter=MOUSE_FILTER_IGNORE
	label(self,said.over,752,34,400,28,16,SAGE,true)
	label(self,said.title,752,62,400,52,34,WHITE,true)
	var y:=130.
	if said.body!="": y=block(said.body,y,17)+20.
	if said.name!="":
		label(self,said.name,752,y,400,28,16,SAND,true)
		y+=30.
	y=block(said.story,y,16 if said.body!="" else 18)
	if said.sky!="":
		y+=18.
		var line:=ColorRect.new()
		line.color=Color(1,1,1,.12)
		line.mouse_filter=MOUSE_FILTER_IGNORE
		put(self,line,752,y,408,1)
		y=block(said.sky,y+14.,16,SAGE)
	bottom=y
	if said.page!="" and y<446.: label(self,"Page retrouvée dans l’Atlas : "+said.page,752,452,400,24,14,SAND)
	wait=clampf((said.body.length()+said.story.length()+said.sky.length())/PACE,WAIT[0],WAIT[1])
	next=action(self,"",752,486,408,56,func(): game.finish_reading(key),true,19)
	show_wait()

## Un texte à sa hauteur exacte ; rend la position de la suite.
func block(text:String,y:float,size:int,color:=Color("dfe5e0"))->float:
	var part:=paragraph(self,text,752,y,408,300,size,color)
	part.clip_text=false
	var tall:float=part.get_line_count()*(part.get_line_height()+part.get_theme_constant("line_spacing"))
	part.size.y=tall
	return y+tall

func show_wait():
	next.disabled=wait>0.
	next.text="Continuer" if wait<=0. else "Continuer   ·   %d s" % ceili(wait)

func _process(dt):
	if wait<=0.: return
	wait-=dt
	show_wait()
	if wait<=0.: game.play(587,-6.)
