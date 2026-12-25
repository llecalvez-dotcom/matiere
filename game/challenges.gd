extends RefCounted
## Carnet de défis : des défis au long cours, par paliers, que le joueur valide
## lui-même. Chaque palier donne des insignes, à échanger contre des avantages
## permanents qui survivent au Big Bang. Rien n'est obligatoire.
const C=preload("campaign.gd")
const CHAPTERS:=["Canon","Machines","Univers","Équipage","Dangers","Renaissances"]
# id : [chapitre, icône, titre, objectif, paliers]
const LIST:={
	"tirs":[0,"launch","Premiers tirs","%s lancements au canon",[10,50,200,500]],
	"lot":[0,"layers","Voir grand","Un lot de %s objets d’un coup",[10,50,1000,1000000]],
	"familles":[0,"orbit","Toute la gamme","%s familles lancées",[3,8,13,18]],
	"complet":[0,"check","Au complet","%s familles complètes dans un même univers",[1,4,9,18]],
	"palier":[1,"collector","Toujours plus haut","Collecteur au niveau %s",[5,12,20,30]],
	"auto":[1,"automates","À la chaîne","%s automates installés dans un même univers",[1,5,10,18]],
	"cinq":[1,"wrench","Mécanique parfaite","%s automates au niveau 5",[1,5,12]],
	"etudes":[1,"lab","Esprit curieux","%s études terminées",[5,25,80,150]],
	"filtre":[1,"filter","Air pur","%s filtres vidés",[5,30,100]],
	"rencontres":[2,"eye","Collection","%s familles étudiées en rencontre",[3,9,18]],
	"visites":[2,"bell","Bon voisinage","%s rencontres étudiées",[5,25,75]],
	"regard":[2,"telescope","L’œil au télescope","%s familles vues de près",[3,9,18]],
	"lointain":[2,"search","Au-delà","%s galaxies lointaines visées",[1,5,15]],
	"supernova":[2,"bang","Poussière d’étoiles","%s supernovas",[1,5,20]],
	"savoir":[2,"atlas","Bibliothèque","%s pages dans l’Atlas",[10,60,120]],
	"main":[3,"atom","À la main","%s récoltes au clic",[100,1000,4000]],
	"pause":[3,"seat","Contempler","%s minutes sur la banquette",[1,10,30]],
	"marche":[3,"walk","Les cent pas","%s mètres dans l’Arche",[200,1000,4000]],
	"saut":[3,"dodge","Pieds légers","%s sauts",[10,60,200]],
	"taches":[3,"wrench","Bon équipage","%s tâches de bord réussies",[5,30,100]],
	"moment":[3,"ledger","Assidu","%s défis du moment validés",[5,20,60,100]],
	"esquive":[4,"dodge","Pilote","%s esquives réussies",[1,3,6]],
	"tir":[4,"aim","Fine gâchette","%s dangers détruits au canon",[1,3,6]],
	"repare":[4,"wrench","Maître résine","%s réparations de coque",[1,3,6]],
	"intact":[4,"shield","Coque intacte","%s dangers de suite sans impact",[2,5,10]],
	"bang":[5,"bang","Tout recommencer","%s Big Bang",[1,3,5,8]],
	"patience":[5,"pause","Savoir attendre","%s points en un seul Big Bang",[8,15,30]],
	"experience":[5,"lab","Tête chercheuse","%s expériences résolues",[3,10,25,50]],
	"victoire":[5,"check","L’univers entier","Reconstruis l’univers à 100 %%",[1]]}
const GRAND_PRIZE:=5 # Insignes de la victoire.
# id : [icône, nom, effet par rang, coût de chaque rang]
const PERKS:={
	"main":["atom","Main sûre","Récolte au clic +20 %",[1,2,4,6,8]],
	"methode":["lab","Méthode","Études 15 % plus rapides",[2,4,6,8,10]],
	"atelier":["foundry","Atelier rodé","Fabrication 8 % plus rapide",[2,4,6,8,10]],
	"convoi":["automates","Convoi","Automates 8 % plus rapides",[2,4,6,8,10]],
	"glane":["eye","Bon accueil","Matière des rencontres +40 %",[2,5,8]],
	"radar":["bell","Radar","Rencontres 15 % plus fréquentes",[4,9]],
	"filtre":["filter","Grand filtre","Filtre vidé : +5 s de production",[2,4,7]],
	"poche":["layers","Établi de poche","Lots de 10 depuis la barre du bas",[5]],
	"paillasse":["plus","Nouveau cadre","Un cadre d’étude de plus sur le bureau",[6]],
	"blindage":["shield","Blindage","Les fissures coûtent moins cher",[3,8]]}
var game
var ready:Dictionary={} # Défis dont le palier est atteint, à valider.
var fresh:Array=[] # Titres à annoncer.
var wait:=0.
var last_position:=Vector3.INF
var seen_view:=-1
var seen_far:="" # Alterner entre deux galaxies ne compte qu'une fois chacune.
var seen_fars:={}

func _init(owner_game):
	game=owner_game
	check(false)

func book()->Dictionary:
	var feats=game.state.comfort.get("feats")
	if not feats is Dictionary:
		feats={}
		game.state.comfort["feats"]=feats
	for key in ["claimed","counts","perks"]:
		if not feats.get(key) is Dictionary: feats[key]={}
	for key in ["won","spent"]:
		if not feats.has(key): feats[key]=0
	return feats

# ---- Compter ----

func count(key:String,amount:=1.):
	var counts:Dictionary=book().counts
	counts[key]=float(counts.get(key,0.))+amount

func best(key:String,value:float):
	var counts:Dictionary=book().counts
	if value>float(counts.get(key,0.)): counts[key]=value

func mark(key:String,value:String):
	var counts:Dictionary=book().counts
	if not counts.get(key) is Dictionary: counts[key]={}
	counts[key][value]=1

func counted(key:String)->float:
	var value=book().counts.get(key,0.)
	return float(value.size()) if value is Dictionary else float(value)

func value(id:String)->float:
	var s=game.state
	var c:Dictionary=s.comfort
	match id:
		"familles":
			var known:=0
			for name in C.NAMES: if s.atlas.has(name): known+=1
			return known
		"rencontres": return c.get("studied",{}).size()
		"visites":
			var total:=0.
			for kind in c.get("studied",{}): total+=float(c.studied[kind])
			return total
		"supernova": return float(c.get("supernovae",0))
		"savoir": return game.archive_entries().size() # Le nombre affiché par l'Atlas.
		"pause": return floorf(counted("pause")/60.)
		"moment": return float(game.missions.done) if is_instance_valid(game.missions) else 0.
		"esquive","tir","repare": return float(c.get("dangers",{}).get(id,0))
		"bang": return s.bangs
		"experience": return maxf(0.,s.solved.size()-1.) # Le premier atome est obligatoire.
		"victoire": return 1. if s.finished() or c.has("finale_seen") else 0.
	return floorf(counted(id))

## Paliers déjà validés.
func tier(id:String)->int:
	return int(book().claimed.get(id,0))

func complete(id:String)->bool:
	return tier(id)>=LIST[id][4].size()

func goal(id:String)->float:
	var steps:Array=LIST[id][4]
	return float(steps[mini(tier(id),steps.size()-1)])

func prize(id:String)->int:
	return GRAND_PRIZE if id=="victoire" else tier(id)+1

func words(id:String)->String:
	var text:String=LIST[id][3]
	var number:=goal(id)
	var shown:String=C.compact(str(int(number))) if number>=1e6 else game.missions.amount(str(int(number)))
	text=text % shown if text.contains("%s") else text.replace("%%","%")
	if number<=1.:
		for pair in [["lancements","lancement"],["familles complètes","famille complète"],["familles","famille"],["galaxies lointaines visées","galaxie lointaine visée"],["automates installés","automate installé"],["automates","automate"],["supernovas","supernova"],["minutes","minute"],["esquives réussies","esquive réussie"],["dangers détruits","danger détruit"],["réparations","réparation"]]: text=text.replace(pair[0],pair[1])
	return text

# ---- Suivre ----

func step(dt:float):
	var space=game.space
	if space.seated and game.dialog=="": count("pause",dt)
	var here:Vector3=space.player_position
	if last_position!=Vector3.INF and space.walked and game.dialog=="":
		var moved:=Vector2(here.x-last_position.x,here.z-last_position.z).length()
		if moved>0. and moved<.6: count("marche",moved)
	last_position=here
	var telescope=game.observatory if is_instance_valid(game.observatory) else null
	var view:=int(telescope.selected.get("kind",-1)) if telescope!=null and is_instance_valid(telescope.stage) and telescope.stage.travel>.6 else -1
	if view>=0 and view!=seen_view: mark("regard",str(view))
	seen_view=view
	var far:=""
	if telescope!=null and int(telescope.backdrop.get("kind",-1)) in [16,17]: far=str(telescope.backdrop.get("direction",telescope.backdrop.get("name","?")))
	if far!="" and far!=seen_far and not seen_fars.has(far):
		seen_fars[far]=true
		count("lointain")
	seen_far=far
	wait-=dt
	if wait>0.: return
	wait=.5
	var s=game.state
	best("palier",s.level)
	best("complet",s.milestones.size())
	# Une famille complète arrête son automate : en compter 18 « en marche » à la
	# fois était presque impossible, les premières finissent avant les dernières.
	var running:=0
	var top:=0
	for i in s.factory_ranks.size():
		if s.factory_ranks[i]>0: running+=1
		if s.factory_ranks[i]>=5: top+=1
	best("auto",running)
	best("cinq",top)
	check(true)

func check(tell:bool):
	for id in LIST:
		var reached:bool=not complete(id) and value(id)>=goal(id)
		if reached and not ready.has(id):
			ready[id]=true
			if tell: fresh.append(LIST[id][2])
		elif not reached: ready.erase(id)

# ---- Valider ----

func insignia()->int:
	return int(book().won)-int(book().spent)

func claim(id:String)->int:
	if not LIST.has(id) or complete(id) or value(id)<goal(id): return 0
	var won:=prize(id)
	book().claimed[id]=tier(id)+1
	book()["won"]=int(book().won)+won
	ready.erase(id)
	check(false)
	return won

func claim_all()->int:
	var total:=0
	while not ready.is_empty():
		var won:=claim(ready.keys()[0])
		if won==0: break
		total+=won
	return total

func rank(id:String)->int:
	return game.state.perk(id)

func price(id:String)->int:
	var costs:Array=PERKS[id][3]
	return costs[rank(id)] if rank(id)<costs.size() else 0

func can_buy(id:String)->bool:
	return rank(id)<PERKS[id][3].size() and insignia()>=price(id)

func buy(id:String)->bool:
	if not can_buy(id): return false
	book()["spent"]=int(book().spent)+price(id)
	book().perks[id]=rank(id)+1
	return true

## Effet cumulé, en clair.
func effect(id:String,ranks:int)->String:
	match id:
		"main": return "+%d %%" % (ranks*20)
		"methode": return "−%d %% de temps" % roundi((1.-pow(.85,ranks))*100.)
		"atelier","convoi": return "+%d %% de vitesse" % roundi((pow(1.08,ranks)-1.)*100.)
		"glane": return "+%d %%" % (ranks*40)
		"radar": return "−%d %% d’attente" % roundi((1.-pow(.85,ranks))*100.)
		"filtre": return "%d s de production" % (5+ranks*5)
		"poche": return "lots de 1, 3 et 10"
		"paillasse": return "%d cadres" % (2+ranks)
		"blindage": return "−%d %% par fissure" % [12,8,5][mini(2,ranks)]
	return ""
