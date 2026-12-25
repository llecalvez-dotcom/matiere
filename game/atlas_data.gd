extends RefCounted

const Landmarks=preload("landmarks.gd")
const C = preload("campaign.gd")
const R = preload("research.gd")
const Stellar=preload("stellar.gd")
const BODY_TEXT = [
	"Un débris spatial est un fragment de matériau. Dans un système planétaire, des collisions entre corps rocheux peuvent produire des fragments allant de la poussière aux blocs. Lorsqu’un petit fragment entre dans une atmosphère, sa traversée peut produire un météore.",
	"Un astéroïde est un petit corps rocheux ou métallique en orbite autour du Soleil ou d’une autre étoile. Beaucoup proviennent de matériaux qui n’ont pas formé de planète. Bennu est un exemple d’astéroïde riche en carbone.",
	"Une comète est un petit corps constitué de glace, de poussière et de roche. Près d’une étoile, ses glaces peuvent se sublimer et former une chevelure et des queues. Leur orientation dépend du rayonnement et du vent stellaire.",
	"Un satellite naturel est un corps lié gravitationnellement à un autre corps qu’il orbite. La Lune accompagne la Terre. Même de petits astéroïdes peuvent avoir leur propre satellite.",
	"Une planète rocheuse possède principalement un intérieur de silicates et de métaux. La Terre, Vénus, Mars et Mercure en sont des exemples dans le Système solaire. Une atmosphère et de l’eau liquide ne sont pas garanties.",
	"Une sous-Neptune est une exoplanète dont la taille se situe entre celle de la Terre et celle de Neptune. Son rayon peut correspondre à différentes compositions, notamment un noyau surmonté d’une enveloppe gazeuse.",
	"Une géante gazeuse est une planète massive composée surtout de gaz légers. Jupiter et Saturne possèdent principalement de l’hydrogène et de l’hélium. Les différences de température et les vents dessinent leurs bandes atmosphériques.",
	"Une naine rouge est une étoile de faible masse dont la surface est relativement froide. Elle fusionne lentement l’hydrogène dans son intérieur, ce qui lui permet de rester stable beaucoup plus longtemps que le Soleil.",
	"Une étoile orangée de la séquence principale appartient généralement au type spectral K. Moins chaude que le Soleil, elle transforme également l’hydrogène en hélium pendant la majeure partie de sa vie.",
	"Une étoile solaire est une étoile comparable au Soleil, de type spectral G. La fusion de l’hydrogène dans son cœur fournit l’énergie. Elle remonte d’abord par rayonnement, puis par de grands mouvements de gaz, jusqu’à la surface.",
	"Une étoile massive brûle son hydrogène bien plus vite que le Soleil. Au-delà d’environ huit masses solaires, elle finit en supernova ou s’effondre en trou noir. Ces géantes sont rares : le quota du jeu regroupe toutes les étoiles plus lourdes que le Soleil.",
	"Une naine blanche est le cœur très dense laissé par une étoile qui a épuisé son combustible. Elle a la taille de la Terre, mais souvent un peu plus de la moitié de la masse du Soleil.",
	"Une étoile à neutrons est le résidu compact de l’effondrement de certaines étoiles massives. Une masse comparable à celle du Soleil peut tenir dans un diamètre d’environ 20 kilomètres. Certaines sont des pulsars.",
	"Un trou noir est défini par un horizon à l’intérieur duquel aucun signal ne peut rejoindre l’extérieur. Un trou noir stellaire peut naître d’un effondrement gravitationnel. Son disque de gaz peut rayonner fortement.",
	"Une nébuleuse planétaire est une enveloppe de gaz expulsée par une étoile en fin de vie. Le cœur chaud restant ionise le gaz et le rend lumineux. Elle n’a aucun rapport avec les planètes : son nom vient de son aspect rond dans les premiers télescopes.",
	"Un système stellaire contient une ou plusieurs étoiles liées par la gravitation. Des planètes, des satellites ou des disques peuvent orbiter dans un tel système. Notre Soleil appartient à un système planétaire.",
	"Une galaxie rassemble des étoiles, des nuages de gaz, de la poussière et de la matière noire, associés par la gravitation. Les galaxies adoptent des formes spiralées, elliptiques ou irrégulières. Les deux mille milliards du quota viennent d’une estimation de 2016, encore discutée.",
	"Un amas réunit des centaines ou des milliers de galaxies liées par la gravitation, avec du gaz très chaud et beaucoup de matière noire. Ce sont les plus grandes structures liées de l’univers. Le quota du jeu compte aussi les groupes, plus petits."
]
const MODULE_TEXT = [
	"La collecte de matière consiste à intercepter des grains ou du gaz afin de les stocker. Les missions de retour d’échantillons utilisent des surfaces de capture ou des systèmes d’aspiration.",
	"La condensation est le passage d’un gaz à un liquide ou un solide selon les conditions de température et de pression. Le refroidissement d’un nuage permet à certaines substances de se rassembler.",
	"L’extraction rocheuse sépare un matériau de sa roche mère. Le concassage, le tri et les traitements thermiques permettent d’isoler des minéraux utiles.",
	"Un réseau de collecteurs relie plusieurs dispositifs de récupération. Le travail parallèle augmente la capacité totale tant que le transport et le stockage peuvent suivre.",
	"Les noyaux cométaires contiennent des glaces et des poussières. Chauffer une glace en faible pression peut libérer directement de la vapeur par sublimation.",
	"Le régolithe lunaire est une couche superficielle de fragments et de poussières issus de chocs météoritiques. Son exploitation peut fournir des matériaux pour des équipements locaux.",
	"Le raffinage sépare les composants d’un matériau afin d’en augmenter la pureté. Des propriétés comme la densité, la température de fusion ou la solubilité permettent de choisir une méthode.",
	"Une chaîne de production transforme successivement des matières premières. La capacité de la chaîne dépend notamment de son étape la plus lente.",
	"La compression d’un gaz augmente sa densité. Elle peut aussi élever sa température, d’où la nécessité de contrôler pression et refroidissement.",
	"La fusion nucléaire assemble des noyaux atomiques légers. Certaines réactions libèrent de l’énergie lorsque la masse des produits est inférieure à celle des réactifs.",
	"Les étoiles naissent lorsque des régions de nuages de gaz s’effondrent et se réchauffent. La fusion peut commencer lorsque leur cœur atteint les conditions nécessaires.",
	"Un rayonnement transporte de l’énergie. Les cellules photovoltaïques convertissent une partie de l’énergie lumineuse en électricité grâce à des matériaux semi-conducteurs.",
	"Le rayonnement solaire chauffe et éclaire les corps voisins. Des surfaces réfléchissantes peuvent concentrer ce flux vers une zone de réception.",
	"Les populations d’étoiles sont classées selon des propriétés comme leur masse, leur température et leur luminosité. Une même catégorie peut contenir des étoiles très différentes.",
	"L’évolution stellaire dépend surtout de la masse initiale et de la composition de l’étoile. Les grandes étapes correspondent à des changements dans les réactions de fusion et la structure interne.",
	"La gravitation lie les corps d’un système. Leurs vitesses et leurs masses contribuent à déterminer les orbites et la stabilité de l’ensemble.",
	"Le traitement par lots regroupe des objets semblables en une seule opération. Il permet de partager les ressources et de répartir le travail sur plusieurs installations.",
	"Après la fin des réactions de fusion, certaines étoiles laissent des résidus compacts. Selon leur masse et leur évolution, ces résidus peuvent être des naines blanches, des étoiles à neutrons ou des trous noirs.",
	"L’accrétion désigne l’accumulation de matière sous l’effet de la gravitation. Autour d’un objet compact, le gaz peut former un disque qui chauffe et rayonne.",
	"Lorsque des étoiles éjectent de la matière, elles enrichissent les nuages environnants en éléments chimiques. Ces matériaux peuvent entrer dans de nouvelles générations d’étoiles.",
	"Les nébuleuses sont de vastes régions de gaz et de poussières. Elles peuvent contenir des zones de formation stellaire ou des enveloppes expulsées en fin de vie.",
	"L’espace interstellaire contient du gaz et des particules de poussière. Ces matériaux se déplacent et se mélangent sous l’influence de la gravitation et des vents stellaires.",
	"L’automatisation coordonne capteurs, machines et commandes pour répéter un processus. À grande échelle, le contrôle du débit et des erreurs devient essentiel.",
	"Un amas stellaire rassemble des étoiles liées par la gravitation, souvent issues d’une même région de formation. Il existe notamment des amas ouverts et des amas globulaires.",
	"Les galaxies peuvent échanger du gaz et de la matière lors d’interactions gravitationnelles. L’industrie intergalactique décrite ici est une extrapolation fictive de cette échelle.",
	"La fabrication parallèle distribue les opérations entre de nombreuses unités. Sa capacité dépend de l’énergie, des matériaux disponibles et de la coordination des installations.",
	"Un réseau de transfert organise la circulation des ressources entre des points de production. Les capacités des connexions limitent le volume acheminé.",
	"Les galaxies se développent par formation d’étoiles, accrétion de gaz et interactions avec d’autres galaxies. Leur structure dépend de leur histoire gravitationnelle.",
	"Les galaxies contiennent des éléments chimiques issus de plusieurs générations stellaires. Leurs gaz et poussières participent au recyclage de la matière.",
	"Une infrastructure distribuée répartit des opérations entre plusieurs sites. Elle doit maintenir l’équilibre entre les ressources locales et les besoins des sites distants.",
	"Les amas se forment sous l’effet de la gravitation dans les régions où la densité de matière est plus élevée. Les galaxies et le gaz peuvent s’y concentrer.",
	"Les phénomènes astrophysiques comme le rayonnement des étoiles et l’accrétion autour des objets compacts transportent de grandes quantités d’énergie.",
	"Le gaz diffus occupe une partie de l’espace entre les étoiles et les galaxies. Sa densité est faible, mais il constitue une réserve importante de matière.",
	"La matière de l’univers observable s’organise à plusieurs échelles, depuis les atomes jusqu’aux galaxies et aux amas. Les mêmes lois physiques relient ces échelles.",
	"Le modèle cosmologique décrit un univers en expansion où les structures évoluent sous l’effet de la gravitation. La reconstruction complète proposée par le jeu est une fiction."
]
const MODULE_CAPTIONS = ["Un entonnoir de laiton sous une pluie de grains","L’alambic refroidit la vapeur, goutte après goutte","Le foret traverse les couches de roche","Quatre entonnoirs, une seule cuve","La raquette d’une sonde dans la chevelure d’une comète","Une pelle au travail, la Terre à l’horizon","Trois tamis, trois tailles de grain","Une ceinture d’ateliers autour d’un monde","Le même gaz, dans deux fois moins de place","L’anneau de plasma et ses bobines","D’un seul nuage, trois étoiles","La lumière tombe sur des cellules","Un grand miroir et son foyer","Sept étoiles, de la plus chaude à la plus froide","Le chemin d’une étoile","Un planétaire de laiton","Une presse, des rangées identiques","Une bille plus lourde qu’une montagne","Le gaz tombe en spirale dans l’anneau","La ronde de la matière","Un chalut tiré dans les nuages","Une ligne de nacelles entre deux étoiles","Le rouage qui règle la ronde des machines","Mille étoiles sous cloche","Deux galaxies échangent leur gaz","L’atelier en coupe, étage par étage","Des tubes d’un atelier à l’autre","Une galaxie façonnée au tour du potier","Une galaxie, et ses éléments en flacons","Des ateliers sur plusieurs petits mondes","Toutes les galaxies tombent vers le même point","Des bobines autour des jets d’un trou noir","Une immense gueule dans presque rien","Un échafaudage, de l’atome à l’amas","La grande sphère armillaire"]
const RESEARCH_TEXT = [
	"Un atome est la plus petite unité d’un élément qui en conserve l’identité chimique. Son noyau contient des protons et, sauf pour l’hydrogène-1, des neutrons. Les électrons occupent un nuage autour du noyau.",
	"Les isotopes appartiennent au même élément chimique car leur nombre de protons est identique. Ils possèdent cependant des nombres de neutrons différents.",
	"Une molécule est un ensemble d’atomes liés chimiquement. L’eau contient deux atomes d’hydrogène et un atome d’oxygène par molécule.",
	"La charge électrique totale d’un système est la somme des charges de ses constituants. Un atome neutre possède autant d’électrons que de protons.",
	"Dans une chaîne de transformations, les dispositifs ont un ordre fonctionnel. Un système ne peut dépasser durablement le débit de sa composante limitante.",
	"Une réaction chimique réorganise les atomes sans les créer ni les détruire. Une équation équilibrée respecte le même nombre de chaque type d’atome avant et après.",
	"Le tri de matériaux permet de répartir une quantité donnée entre différents contenants. La conservation de la masse impose de tenir compte de l’ensemble des fragments.",
	"Le rendement d’une chaîne dépend du coût, du débit et de la combinaison de ses machines. L’optimisation cherche la meilleure configuration sous les contraintes disponibles."
]
const PHOTOS = {
	1:["res://atlas_photos/bennu.jpg","Bennu · mosaïque OSIRIS-REx","NASA/Goddard/University of Arizona"],
	3:["res://atlas_photos/moon.jpg","Face visible de la Lune","NASA/GSFC/Arizona State University"],
	4:["res://atlas_photos/earth.jpg","Terre · Blue Marble 2002","NASA/Goddard Scientific Visualization Studio"],
	6:["res://atlas_photos/jupiter.jpg","Jupiter · mosaïque de Cassini","NASA/JPL/Space Science Institute"],
	9:["res://atlas_photos/sun.jpg","Soleil · Solar Dynamics Observatory","NASA/GSFC/Solar Dynamics Observatory"],
	16:["res://ngc1232.jpg","NGC 1232, vue par le Very Large Telescope","ESO · CC BY 4.0"]
}

# Légendes des portraits et des planches.
const BODY_CAPTIONS:=["Un éclat de roche et la poussière qui le suit","Bennu","Une comète près de son étoile, ses deux queues déployées","Lune","Terre","Une planète voilée d’une épaisse atmosphère","Jupiter","Une naine rouge et ses taches","Une étoile orangée, ses arches de gaz au bord","Soleil","Une étoile bleue, vingt fois plus lourde que le Soleil","Une naine blanche, encore brûlante","Une étoile à neutrons et ses deux faisceaux","Le disque de gaz, courbé par la gravité du trou noir","Le gaz soufflé par une étoile mourante","Une étoile et ses quatre planètes","Galaxie","Un amas, des galaxies de toutes formes"]
const LANDMARK_CAPTIONS:=["Une petite montagne qui perd ses cailloux","Le plus gros corps de la ceinture d’astéroïdes","Elle revient tous les 76 ans environ","Ses mers grises et ses cratères","Ses déserts de rouille et sa calotte de glace","Un monde peut-être fait de vapeur","La Grande Tache rouge, plus large que la Terre","La plus proche voisine du Soleil","Un peu plus petite et plus fraîche que le Soleil","Des taches plus grandes que des mondes","Une supergéante bleue, dans Orion","La compagne minuscule de Sirius","Le premier pulsar entendu","Le premier trou noir reconnu par les astronomes","Un anneau de gaz autour d’un cœur mourant","Le système le plus proche du nôtre","Notre grande voisine, vue de biais","Plus de mille galaxies rassemblées"]
const LEGACY_CAPTIONS:=["Deux faisceaux balaient l’espace","Plus rien ne sort de ce cercle noir","Le nuage où naîtront d’autres étoiles"]
const RESEARCH_CAPTIONS:=["L’hydrogène : un proton, un électron","Même élément, un, deux ou trois grains au noyau","Deux hydrogènes, un oxygène : une goutte","Autant de charges d’un côté que de l’autre","Du collecteur au réservoir","Les mêmes atomes, rangés autrement","Deux fragments pèsent autant qu’un gros","Trois machines ouvertes, une fermée","Quatre fois plus loin, huit fois plus lent","La même lumière sur un, quatre, puis neuf carreaux","Trois régions traversées, seize années","Du Soleil à la naine blanche","Même poids, mille fois moins de place","Deutérium et tritium, puis hélium et neutron","Les couches de l’étoile, puis sa chute","Quatre fois plus lourd, quatre fois plus large","La même lumière, avant et après le voyage","Le ciel découpé en cases","Trois astéroïdes, sciés et polis","Une comète coupée en deux","Chaque pierre flotte à son niveau","Le grand détour coûte moins cher","Une pierre, trois bacs","Chaque élément a son pic","Tout dépend du passage étroit","Un sac trop petit pour tout prendre","Saturne flotterait, la Terre coulerait","La lune, relevée à intervalles réguliers","La même bougie, vue de plus en plus loin","Trois tirs depuis la même tour","Le satellite et la Lune, à l’échelle","La planète passe, la lumière baisse","Trois planètes, trois allures","Un tour pour l’une, deux pour l’autre","Trois étoiles et leur thermomètre","L’hélium pèse un peu moins que ses quatre morceaux","La lumière d’un gaz, étalée par un prisme","La station au soleil","Deux poussées qui s’annulent","Le Soleil au milieu de sa vie","Deux étoiles et leur pivot","Voyager, un instrument après l’autre","Une naine blanche à côté de la Terre","Un phare, un battement régulier","Trois poids, trois destins","Le gaz chauffe avant de tomber","Ce que l’explosion sème","Deux pulsars qui valsent","Ni trop, ni trop peu","Trois astres cachés sous la loupe","Une étoile s’allume dans son nuage","Trois lumières, trois spectres","Une nébuleuse en bouteille","La coupe la plus étroite","Une molécule parle pour l’autre","Ce qui compte, c’est le produit","D’une étoile mourante à un monde neuf","La source s’éloigne, l’onde s’étire","Voie lactée et Andromède en équilibre","Trois sortes de galaxies","Proche et faible, ou lointaine et puissante","Quatre rivières de gaz","Le plateau vide pèse le plus lourd","Ce qu’on attendait, ce qu’on mesure","Les étoiles traversent le bras","Une galaxie sous trois lumières","Chacune tire toutes les autres","Andromède, à l’œil nu","Des épingles et un fil","Presque toutes s’en vont","Là où les filaments se croisent","Une masse, deux images fantômes","La règle ne suffit plus","Le réseau le plus court","Le gaz caché entre les galaxies","De un à dix puissance quatre-vingts","Deux relevés du même ciel","Chaque cercle est plus ancien","Le ballon gonfle, les galaxies s’écartent","L’arbre de la matière","Trois registres qui se recoupent","Le tien, dans une boule de verre"]

# Chapitres du livre, dans l'ordre des onglets. Le premier est dans chronicle.gd.
const CHAPTERS:=["Chronique","Astres","Noms célèbres","Vies d’étoiles","Physique","Collecteurs"]
const TYPES:={"OBJET CÉLESTE":1,"HISTOIRE DE L’ASTRONOMIE":2,"ÉVOLUTION STELLAIRE":3,"TECHNOLOGIE":5}
static var filed:={}
static func chapter(key:String)->int:
	if not filed.has(key): filed[key]=TYPES.get(entry(key).type,4)
	return filed[key]

## Dernière page d'un chapitre impair. `told` : astres, galaxies, expériences, collecteurs du joueur.
static func closing(chapter:int,done:bool,told:Array)->Dictionary:
	if chapter==0 and not done: return {"title":"La suite s’écrira ici","plate":"end_0b","caption":"La plume attend","source":"Page réservée",
		"body":"Le dernier copiste a laissé cette page à la fin de la Chronique, avec un mot dans la marge : « Pour celui qui refera le monde. » Elle restera ouverte jusqu’au jour où l’univers sera de nouveau entier."}
	return [
		{"title":"Cette page est à toi","plate":"end_0","caption":"Ton univers, et l’Arche au milieu","source":"Écrit à bord de l’Arche",
			"body":"Ici finissait l’Atlas de l’Ancien Monde. La suite t’appartient. Tu as rendu au ciel %s astres, dont %s galaxies. Il a fallu %s expériences pour comprendre et %s collecteurs pour bâtir. Quelqu’un, un jour, ouvrira ce livre et cherchera qui a rallumé les étoiles : qu’il lise ton passage ici." % told},
		{"title":"À chacun son rang","plate":"end_1","caption":"Du caillou à l’étoile","source":"Page de garde des Astres",
			"body":"Un caillou, une lune, un monde, une étoile : tous obéissent aux mêmes lois et sont faits des mêmes atomes. Seule la quantité change. Avec un peu plus de matière, Jupiter ne serait encore qu’une grosse planète ; avec quatre-vingts fois sa masse, ce serait une étoile."},
		{"title":"Ceux qui regardaient","plate":"end_2","caption":"Une nuit claire, n’importe où sur la Terre","source":"Page de garde des Noms célèbres",
			"body":"Aucun de ces noms n’est tombé du ciel. Des gens les ont donnés, après des nuits entières à regarder. Al-Soufi nota la tache pâle d’Andromède mille ans avant qu’on sache que c’était une galaxie. Henrietta Leavitt trouva, dans des étoiles qui clignotent, la règle qui mesure le ciel. Jocelyn Bell Burnell entendit le premier pulsar sur des rouleaux de papier."},
		{"title":"La ronde des étoiles","plate":"end_3","caption":"Du nuage à l’étoile, de l’étoile au nuage","source":"Page de garde des Vies d’étoiles",
			"body":"Un nuage s’effondre, une étoile s’allume, vieillit, puis rend une part de sa matière. Ce qu’elle rend nourrit le nuage suivant. Le Soleil n’est pas de la première génération : il contenait déjà, en naissant, du fer et de l’oxygène forgés par d’autres. Les atomes de ton corps ont fait le même voyage."},
		{"title":"Ce qui reste à comprendre","plate":"end_4","caption":"La part claire est tout ce que l’on sait voir","source":"Page de garde de la Physique",
			"body":"La matière que l’on sait voir ne fait qu’un vingtième environ de l’univers. Un gros quart est de la matière noire, que l’on devine à son poids. Tout le reste est de l’énergie noire, qui écarte les galaxies de plus en plus vite. Personne ne sait encore ce que sont l’une et l’autre. Cette page attend leur réponse."},
		{"title":"Du grain à l’univers","plate":"end_5","caption":"Chaque roue entraîne la suivante","source":"Page de garde des Collecteurs",
			"body":"Un entonnoir et quelques grains : tout a commencé là. Chaque machine a repris ce que la précédente savait faire, en plus grand. Au bout de la liste, ce ne sont plus des grains que l’on ramasse, mais des galaxies. Ces engins sont imaginaires ; les lois qui les font tourner, elles, sont vraies."}][chapter]

static func portrait(name:String)->String: return "res://atlas_portraits/%s.jpg" % name

static func entry(key:String)->Dictionary:
	if key=="Fusion nucléaire stellaire":
		return {"title":key,"type":"LOI PHYSIQUE","body":"Dans une étoile de la séquence principale, les réactions nucléaires transforment l’hydrogène en hélium. L’écart de masse est converti en énergie selon E = mc². La fusion exige une température et une densité élevées.","plate":"law_fusion","caption":"Le Soleil en coupe, et ce qui brûle dans son cœur","source":"NASA · Stars"}
	if key=="Pression de radiation":
		return {"title":key,"type":"LOI PHYSIQUE","body":"La lumière transporte une quantité de mouvement. Autour d’une étoile, le rayonnement peut repousser les particules de poussière et contribuer à former la queue d’une comète avec le vent stellaire.","plate":"law_radiation","caption":"Une voile poussée par la seule lumière","source":"NASA · Comets"}
	if key=="Relativité générale":
		return {"title":key,"type":"LOI PHYSIQUE","body":"La relativité générale décrit la gravitation comme une courbure de l’espace-temps. Elle explique notamment la déviation de la lumière autour d’un objet compact et l’horizon des événements d’un trou noir.","plate":"law_relativity","caption":"Une étoile creuse l’espace, la lumière suit la pente","source":"NASA · Black Holes"}
	if key=="Lois de Kepler":
		return {"title":key,"type":"LOI PHYSIQUE","body":"Les orbites liées de deux corps peuvent être elliptiques. Le corps central se trouve à un foyer et la vitesse orbitale varie, avec un maximum au périastre. La période dépend de la taille de l’orbite et de la masse du système.","plate":"law_kepler","caption":"Deux parts égales, parcourues dans le même temps","source":"NASA · Orbits and Kepler’s Laws"}
	if key=="Conservation du moment cinétique":
		return {"title":key,"type":"LOI PHYSIQUE","body":"En l’absence de couple extérieur, le moment cinétique d’un système se conserve. Un objet irrégulier peut tourner ou osciller autour de son axe de rotation. Quand un corps se contracte, il tourne donc plus vite.","plate":"law_angular","caption":"La patineuse accélère en ramenant ses bras","source":"NASA · Gravity & Mechanics"}
	if key=="Loi d’inertie":
		return {"title":key,"type":"LOI PHYSIQUE","body":"La première loi de Newton décrit le mouvement rectiligne uniforme d’un corps lorsque la résultante des forces est nulle. Dans l’espace, un fragment conserve ainsi sa vitesse en l’absence de perturbation.","plate":"law_inertia","caption":"Un fragment lancé, vu à chaque seconde","source":"NASA · Gravity & Mechanics"}
	if key=="Gravitation universelle":
		return {"title":key,"type":"LOI PHYSIQUE","body":"Deux masses s’attirent avec une force F = G m₁ m₂ / r². Autour de Bennu, OSIRIS-REx a observé des grains en orbite temporaire, en retombée et en fuite. La vitesse d’évasion sépare les trajectoires liées des trajectoires non liées.","plate":"law_gravity","caption":"La Terre tire la Lune, la Lune tire la Terre","source":"Lauretta et al. · Science 2019 · aay3544"}
	if Stellar.LEGACY.has(key):
		return {"title":key,"type":"ÉVOLUTION STELLAIRE","body":Stellar.LEGACY[key].body,"picture":portrait("reste_%d" % Stellar.LEGACY.keys().find(key)),"caption":LEGACY_CAPTIONS[Stellar.LEGACY.keys().find(key)],"source":"NASA · Cycle de vie des étoiles"}
	var landmark_kind:=Landmarks.kind_of(key)
	if landmark_kind>=0:
		return {"title":key,"type":"HISTOIRE DE L’ASTRONOMIE","body":Landmarks.history(key),"picture":portrait("nom_51" if key==Landmarks.SECOND_GIANT else "nom_%d" % landmark_kind),"caption":"Une planète géante, tout contre son étoile" if key==Landmarks.SECOND_GIANT else LANDMARK_CAPTIONS[landmark_kind],"source":"NASA · Histoire de l’astronomie"}
	for k in range(7,11):
		for phase in range(1,4):
			if key==Stellar.discovery(k,phase):
				return {"title":key,"type":"ÉVOLUTION STELLAIRE","body":Stellar.explanation(k,phase),"picture":portrait("vie_%d_%d" % [k,phase]),"caption":"Durée de vie réelle : "+Stellar.ACTUAL_LIFETIME[k-7].left(1).to_lower()+Stellar.ACTUAL_LIFETIME[k-7].substr(1),"source":"NASA · Cycle de vie des étoiles"}
	var kind:=C.NAMES.find(key)
	if kind>=0:
		var source:="NASA · Système solaire" if kind<=6 else ("NASA · Étoiles" if kind<=15 else "NASA · Univers")
		if PHOTOS.has(kind):
			var photo:Array=PHOTOS[kind]
			return {"title":key,"type":"OBJET CÉLESTE","body":BODY_TEXT[kind],"picture":photo[0],"photo":true,"caption":photo[1],"source":photo[2]}
		return {"title":key,"type":"OBJET CÉLESTE","body":BODY_TEXT[kind],"picture":portrait("astre_%d" % kind),"caption":BODY_CAPTIONS[kind],"source":source}
	var module:=C.MODULE.find(key)
	if module>=0:
		return {"title":key,"type":"TECHNOLOGIE","body":MODULE_TEXT[module],"plate":"module_%d" % module,"caption":MODULE_CAPTIONS[module],"source":"Principe scientifique · application du jeu"}
	var experiment:=R.NAMES.find(key)
	if experiment>=0:
		return {"title":key,"type":"EXPÉRIENCE" if experiment>=R.FIRST_SET else "DÉCOUVERTE SCIENTIFIQUE","body":RESEARCH_TEXT[experiment] if experiment<RESEARCH_TEXT.size() else R.NOTES[experiment],"plate":"exp_%d" % experiment,"caption":RESEARCH_CAPTIONS[experiment],"source":"Notion de physique ou de chimie" if experiment<8 else "Notion de physique · modèle simplifié"}
	if key=="Big Bang":
		return {"title":key,"type":"COSMOLOGIE","body":"Le modèle du Big Bang décrit l’expansion de l’univers à partir d’un état initial très chaud et dense. Il ne s’agit pas d’une explosion dans un espace préexistant. La renaissance de notre vaisseau est fictionnelle.","plate":"bigbang","caption":"Du premier instant à aujourd’hui","source":"NASA · Univers"}
	return {"title":key,"type":"MATIÈRE","body":"La matière ordinaire est constituée d’atomes, d’ions et de particules. Sa masse et ses interactions déterminent les propriétés des corps et permettent la formation de structures.","plate":"matter","caption":"Un noyau minuscule dans un nuage d’électron","source":"Notion de physique"}
