extends RefCounted
## Chronique du monde : le livre raconte toute l'histoire de l'Ancien Monde. Son encre
## a pâli dans la faille ; chaque page revient quand le joueur recrée ce qu'elle évoque.
## besoin : ["famille",i], ["collecteur",n], ["loi",clé], ["bang"], ["fin"] ou [].
const C=preload("campaign.gd")
const PAGES:=[
	{"id":"lecteur","title":"À celui qui lira","date":"Avant-propos","need":[],"plate":"lecteur","caption":"Le premier copiste, sur l’argile",
		"body":"Ce livre est plus vieux que l’Arche. On l’a recopié de siècle en siècle, sur l’argile, sur la peau, puis sur ces pages. Il raconte le monde d’avant, de son premier instant jusqu’à la nuit où les galaxies se sont éteintes. Dans la faille, son encre a pâli. Elle revient chaque fois que tu recrées ce qu’elle décrit. Quand tout sera rendu, il te restera une page à écrire.",
		"source":"Main inconnue · dernière copie faite à bord"},
	{"id":"origine","title":"Le commencement","date":"Il y a 13,8 milliards d’années","need":[],"plate":"origine","caption":"L’espace lui-même s’étend",
		"body":"Au commencement, tout ce que l’on verra un jour tient dans un volume minuscule, plus chaud que le cœur de n’importe quelle étoile. Ce n’est pas une explosion dans le vide : c’est l’espace qui grandit, partout à la fois. En quelques minutes naissent les premiers noyaux, trois quarts d’hydrogène et un quart d’hélium en masse. Personne ne sait ce qu’il y avait avant.",
		"source":"NASA · ESA, mission Planck"},
	{"id":"lumiere","title":"La première lumière","date":"380 000 ans après le commencement","need":["collecteur",1],"plate":"lumiere","caption":"Le ciel entier, tel que les satellites l’ont relevé",
		"body":"Pendant 380 000 ans, le monde est un brouillard brûlant où la lumière ne va nulle part. Puis il refroidit assez pour que les électrons rejoignent les noyaux. Les premiers atomes sont entiers, le brouillard se lève et la lumière part en ligne droite. Elle voyage encore. En 1965, deux ingénieurs l’ont prise pour un bruit d’antenne.",
		"source":"NASA · Époque de la recombinaison"},
	{"id":"sombre","title":"La grande nuit","date":"Pendant plus de cent millions d’années","need":["famille",14],"plate":"sombre","caption":"La matière se rassemble en filaments",
		"body":"Les atomes sont là, mais rien ne brille. Le monde n’est plus qu’un gaz froid, presque uniforme. Presque : là où il est un peu plus dense, la gravité en attire davantage. La matière noire, invisible, tisse la première toile et le gaz coule le long de ses fils. Il ne se passe rien que l’on puisse voir, et pourtant tout se prépare.",
		"source":"ESA · Les âges sombres"},
	{"id":"etoiles","title":"Les premières étoiles","date":"Un à deux cents millions d’années après","need":["famille",10],"plate":"soleil","caption":"Une étoile géante, faite d’hydrogène et d’hélium",
		"body":"Quelque part, un nuage cède sous son propre poids, s’échauffe et s’allume. Les premières étoiles étaient sans doute des géantes, bien plus lourdes que le Soleil. Elles brûlent vite et meurent jeunes. Personne n’en a jamais vu une seule. On sait qu’elles ont existé, car tout ce qui est venu ensuite porte leur cendre.",
		"source":"NASA · Télescope James Webb. Date encore incertaine"},
	{"id":"galaxies","title":"Les îles de lumière","date":"Avant le premier demi-milliard d’années","need":["famille",17],"art":17,"caption":"Des galaxies en amas",
		"body":"Les étoiles s’assemblent par millions, puis par milliards. Les premières galaxies sont petites, tordues, pleines d’astres bleus. Elles se croisent, se déchirent et se mêlent. Le télescope James Webb en a montré qui brillaient déjà moins de 300 millions d’années après le commencement. C’était plus tôt que prévu, et on se demande encore comment elles ont fait.",
		"source":"NASA · ESA · CSA, télescope James Webb"},
	{"id":"forge","title":"Les forges du ciel","date":"Depuis les premières étoiles","need":["famille",12],"plate":"forge","caption":"Ce que les étoiles ont fabriqué",
		"body":"Le commencement n’avait donné que des atomes légers. Tout le reste est l’œuvre des étoiles : le carbone et l’azote des petites, l’oxygène et le silicium des grandes, le fer de celles qui explosent. Quand deux étoiles à neutrons se heurtent, il en sort de l’or : on l’a suivi en direct le 17 août 2017. Le métal d’un anneau est plus vieux que la Terre.",
		"source":"NASA · Collision GW170817"},
	{"id":"gouffres","title":"Les gouffres","date":"Dès le premier milliard d’années","need":["famille",13],"art":13,"caption":"La lumière se courbe autour du gouffre",
		"body":"Au centre des grandes galaxies se cache un trou noir. Celui de la Voie lactée pèse quatre millions de soleils, et l’on a photographié son ombre en 2022. Les plus gros brillaient jadis plus que toutes leurs étoiles réunies, à cause du gaz qui tombait vers eux. Ce qui passe l’horizon ne revient pas. Le reste tourne autour, tranquillement.",
		"source":"ESO · Event Horizon Telescope"},
	{"id":"voielactee","title":"La Voie lactée","date":"Il y a environ dix milliards d’années","need":["famille",16],"photo":16,"caption":"NGC 1232, qui ressemble à la nôtre · ESO, CC BY 4.0",
		"body":"Notre galaxie a grandi en mangeant les autres. Il y a une dizaine de milliards d’années, elle en a absorbé une, que l’on a nommée Gaïa-Encelade, et ses étoiles passent encore au-dessus de nos têtes. Elle compte cent milliards de soleils, ou quatre fois plus : on ne peut pas la compter, puisque l’on vit dedans.",
		"source":"ESA · Mission Gaia. Date encore discutée"},
	{"id":"soleil","title":"Le Soleil","date":"Il y a 4,6 milliards d’années","need":["famille",9],"photo":9,"caption":"Le Soleil, par le Solar Dynamics Observatory · NASA",
		"body":"Dans un bras de la galaxie, un nuage se contracte. Il contient la cendre de plusieurs générations d’étoiles mortes. Presque tout tombe au centre, et le centre s’allume. Le Soleil est une étoile ordinaire, ce qui est une chance : il brille régulièrement depuis quatre milliards et demi d’années, et il lui en restait cinq devant lui.",
		"source":"NASA · Le Soleil"},
	{"id":"poussiere","title":"La poussière des mondes","date":"Il y a 4,57 milliards d’années","need":["famille",0],"plate":"disque","caption":"Le disque, vu de biais",
		"body":"Autour du jeune Soleil tourne un disque de gaz et de grains. Les grains se collent, deviennent des cailloux, puis des montagnes qui se percutent. En une centaine de millions d’années, il reste huit planètes et beaucoup de gravats. On a retrouvé dans des météorites les premiers grains solides nés de ce disque. Ils ont 4,567 milliards d’années.",
		"source":"NASA · Formation du Système solaire"},
	{"id":"terre","title":"La Terre","date":"Il y a 4,54 milliards d’années","need":["famille",4],"photo":4,"caption":"La Terre, « Blue Marble » · NASA",
		"body":"La Terre naît brûlante, couverte de roche fondue. Le fer coule vers le centre et y forme un noyau, dont les mouvements dressent un bouclier magnétique. La surface durcit. Des volcans soufflent une atmosphère que personne n’aurait pu respirer. Rien n’annonce ce qui va suivre : c’est un caillou parmi d’autres, à la bonne distance de son étoile.",
		"source":"NASA · La Terre"},
	{"id":"lune","title":"La Lune","date":"Il y a environ 4,5 milliards d’années","need":["famille",3],"photo":3,"caption":"La Lune, par la sonde LRO · NASA",
		"body":"Un monde de la taille de Mars heurte la jeune Terre. Les débris de roche fondue restent en orbite et s’assemblent en une lune, d’abord toute proche, énorme dans le ciel. Depuis, elle s’éloigne de presque quatre centimètres par an. Elle soulève les marées et calme le balancement de la Terre. C’est elle que les humains regarderont en premier.",
		"source":"NASA · La Lune. Théorie de l’impact géant"},
	{"id":"oceans","title":"Les eaux","date":"Il y a plus de quatre milliards d’années","need":["famille",2],"plate":"ocean","caption":"La pluie, la mer et les astres chevelus",
		"body":"La vapeur retombe en pluie et la pluie devient la mer. D’où venait toute cette eau ? Une part était dans les roches, une autre est tombée du ciel avec les astéroïdes, et un peu avec les comètes. De minuscules cristaux trouvés en Australie laissent penser qu’il y avait déjà de l’eau liquide il y a 4,4 milliards d’années.",
		"source":"NASA · Origine de l’eau terrestre"},
	{"id":"vie","title":"La vie","date":"Il y a au moins 3,5 milliards d’années","need":["famille",8],"plate":"cellules","caption":"Ce que montre une goutte d’eau",
		"body":"Dans l’eau, quelque chose apprend à se recopier. On ignore où et comment. Les plus anciennes traces assez sûres sont des roches feuilletées, bâties par des microbes il y a trois milliards et demi d’années. Pendant très longtemps, il n’y a rien d’autre. Puis certains tirent leur force de la lumière et rejettent un gaz nouveau : l’oxygène, qui change le ciel.",
		"source":"Muséum de Londres · Formation de Dresser, Australie"},
	{"id":"foule","title":"Mille formes","date":"Il y a 540 millions d’années","need":["famille",5],"plate":"fossiles","caption":"Un trilobite et une ammonite, gravés d’après la pierre",
		"body":"Soudain, du moins à l’échelle des pierres, la mer se remplit d’yeux, de carapaces et de pattes. Presque toutes les grandes familles d’animaux apparaissent alors. Les plantes gagnent la terre ferme, les insectes les suivent, puis des poissons qui marchent. Cinq fois, une grande partie de tout cela disparaît. Cinq fois, ce qui reste recommence.",
		"source":"Explosion cambrienne et extinctions de masse"},
	{"id":"asteroide","title":"Le jour de la pierre","date":"Il y a 66 millions d’années","need":["famille",1],"plate":"meteore","caption":"Le dernier soir des géants",
		"body":"Une pierre large de dix kilomètres tombe au bord du Mexique. Le ciel brûle, puis s’éteint sous la suie. Trois espèces sur quatre disparaissent, et avec elles les dinosaures, qui régnaient depuis plus de cent millions d’années. Tous, sauf ceux qui avaient des plumes : ils chantent encore le matin. De petites bêtes à fourrure sortent de leurs trous.",
		"source":"National Science Foundation · Cratère de Chicxulub"},
	{"id":"hommes","title":"Les mains sur la pierre","date":"Il y a 300 000 ans et après","need":["famille",7],"plate":"mains","caption":"Mains soufflées à l’ocre sur la paroi",
		"body":"En Afrique, une espèce debout raconte des histoires autour du feu. Elle marche jusqu’au bout de toutes les terres. Dans une grotte d’Indonésie, il y a au moins 67 800 ans, quelqu’un pose la main sur la roche et souffle de la couleur autour. C’est la plus vieille page que l’on connaisse. Elle dit seulement : j’étais là.",
		"source":"Oktaviana et al. · Nature, 2026"},
	{"id":"ecriture","title":"Les signes","date":"Il y a 5 300 ans","need":["collecteur",5],"plate":"tablette","caption":"Compte de grains, sur une tablette d’Uruk",
		"body":"Les humains sèment, bâtissent des villes et se mettent à compter leurs sacs de grain. Pour ne rien oublier, ils marquent l’argile avec un roseau. Les premiers écrits sont des listes. Puis viennent les lois, les prières, les lettres d’amour et les plaintes au marchand de cuivre. Ce livre commence là, avec un copiste qui avait froid aux doigts.",
		"source":"Metropolitan Museum · Les origines de l’écriture"},
	{"id":"guetteurs","title":"La mesure de la Terre","date":"Vers l’an 240 avant notre ère","need":["collecteur",9],"plate":"eratosthene","caption":"L’ombre à Alexandrie, aucune ombre à Syène",
		"body":"À midi, le jour le plus long, le Soleil éclaire le fond des puits de Syène. À Alexandrie, au même moment, un bâton fait une ombre d’un cinquantième de cercle. La Terre est donc courbe, se dit Ératosthène, et son tour vaut cinquante fois la route entre ces deux villes. Il n’a eu besoin que d’un bâton, et de réfléchir.",
		"source":"Cléomède · récit antique de la mesure"},
	{"id":"lunette","title":"La lunette","date":"Hiver 1610","need":["famille",6],"plate":"lunette","caption":"Jupiter et ses lunes, nuit après nuit",
		"body":"À Padoue, Galilée tourne vers Jupiter un tube et deux verres. Il voit trois petites étoiles alignées, puis quatre, et chaque nuit elles ont bougé. Elles tournent autour de Jupiter. Donc tout ne tourne pas autour de nous. On lui demandera de se taire. Il se taira, mais les lunes continueront.",
		"source":"Galilée · Sidereus nuncius, 1610"},
	{"id":"newton","title":"La même loi pour tous","date":"1687","need":["loi","gravity"],"plate":"newton","caption":"Le boulet qui tombe sans jamais toucher terre",
		"body":"Newton imagine un canon sur une très haute montagne. Lent, le boulet retombe. Plus rapide, il tombe plus loin. Assez rapide, la Terre se dérobe sous lui, et il tombe sans fin : il est en orbite. La Lune tombe ainsi, et la pomme aussi. Une seule loi tient le ciel et le verger. C’est elle qui guide encore ton canon.",
		"source":"Newton · Principia, 1687"},
	{"id":"hubble","title":"Les autres galaxies","date":"1923 à 1929","need":["famille",15],"art":16,"caption":"La nébuleuse d’Andromède n’en était pas une",
		"body":"Une étoile de la nébuleuse d’Andromède pâlit et brille avec régularité. Henrietta Leavitt avait montré comment ces étoiles donnent leur distance. Hubble fait le calcul : elle est bien trop loin pour être chez nous. Ce que l’on prenait pour un nuage est une galaxie entière. Et presque toutes s’éloignent, comme Lemaître l’avait compris : le monde grandit.",
		"source":"NASA · Edwin Hubble, Henrietta Leavitt, Georges Lemaître"},
	{"id":"pas","title":"Le petit pas","date":"21 juillet 1969","need":["loi","inertia"],"plate":"pas","caption":"Une trace que nul vent n’efface",
		"body":"Un satellite en 1957, un premier voyageur en 1961, et huit ans plus tard deux autres marchent sur la Lune. Leurs traces sont restées dans la poussière, car là-haut il n’y a pas de vent. Ils étaient partis voir la Lune ; ils ont surtout photographié la Terre. En 2012, une machine nommée Voyager est sortie du vent solaire, avec un disque de musique à bord.",
		"source":"NASA · Apollo 11, Voyager 1"},
	{"id":"front","title":"La nuit du front","date":"Dernier jour de l’Ancien Monde","need":["bang"],"plate":"front","caption":"Ce que l’on vit depuis l’Arche",
		"body":"Le signal venait de l’extérieur, là où il n’y a pas d’extérieur. Les galaxies les plus lointaines se sont éteintes d’abord, puis les autres, une à une. On a chargé l’Arche de ce qui tenait dans une main : un atome, des outils, ce livre. Une faille s’est ouverte. Celui qui écrit ces lignes n’a pas eu le temps de tailler sa plume.",
		"source":"Dernière main de l’Ancien Monde"},
	{"id":"nouveau","title":"Le Nouveau Monde","date":"An premier","need":["fin"],"plate":"nouveau","caption":"Tel que tu l’as refait",
		"body":"Il n’y avait rien, pas même une nuit à regarder. Quelqu’un a pris un atome et a recommencé. Des pierres, des mondes, des soleils, puis les îles de lumière et la toile qui les porte. Tout ce que ce livre pleurait est revenu, un peu différent, parce que rien ne recommence à l’identique. La suite n’est pas écrite. Elle t’appartient.",
		"source":"Ta main"}]

static func open(page:Dictionary,state)->bool:
	var need:Array=page.need
	if need.is_empty(): return true
	match need[0]:
		"famille": return state.atlas.has(C.NAMES[need[1]]) or state.credited[need[1]]!="0"
		"collecteur": return state.level>=need[1] or state.atlas.has(C.MODULE[need[1]-1])
		"loi": return state.researched.has(need[1])
		"bang": return state.bangs>0
		"fin": return state.finished()
	return false

## Ce qui fera revenir l'encre d'une page pâlie.
static func promise(page:Dictionary)->String:
	var need:Array=page.need
	match need[0]:
		"famille": return "quand tu auras lancé %s " % ("un" if need[1] in [0,1,3,13,15,17] else "une")+str(C.NAMES[need[1]]).to_lower()
		"collecteur": return "avec ton collecteur de niveau %d" % need[1]
		"loi": return "quand tu auras étudié la gravitation" if need[1]=="gravity" else "quand tu auras étudié l’inertie"
		"bang": return "après ton premier Big Bang"
	return "quand ton univers sera complet"

static func returned(state)->Array:
	return range(PAGES.size()).filter(func(i): return open(PAGES[i],state))

static func index(id:String)->int:
	for i in PAGES.size(): if PAGES[i].id==id: return i
	return -1
