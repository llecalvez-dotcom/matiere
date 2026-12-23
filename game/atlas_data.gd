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
# Each technology has an explicit, illustrated principle.
const MODULE_ART = ["capture","condensation","mineral","network","comet","moon","mineral","flow","pressure","fusion","starbirth","radiation","radiation","stars","lifecycle","orbit","flow","compact","accretion","lifecycle","nebula","gas","network","cluster","galaxy","flow","network","galaxy","gas","network","cluster","radiation","gas","scale","scale"]
const MODULE_CAPTIONS = ["Grains interceptés par une surface de capture","Le refroidissement rapproche les particules","Séparation des fragments par propriétés","Plusieurs points reliés à un réservoir","La glace libère du gaz par sublimation","Fragments du régolithe à la surface","Tri des composants d’un échantillon","Étapes successives d’une chaîne","Réduction du volume disponible au gaz","Deux noyaux légers forment un noyau lié","Le gaz s’effondre vers son centre","La lumière est reçue par une cellule","Un réflecteur concentre les rayons","Étoiles de températures différentes","Étapes d’évolution d’une étoile","Des corps liés par la gravitation","Fabrication de plusieurs unités en parallèle","Un résidu concentre la masse","Le gaz tourne et tombe progressivement","La matière stellaire retourne dans le milieu","Gaz ionisé et poussière dans un nuage","Nuage diffus entre les étoiles","Capteurs et unités de production reliés","Étoiles regroupées dans un amas","Interaction de deux galaxies","Plusieurs chaînes indépendantes","Transport entre les zones de production","Disque d’étoiles et de gaz en rotation","Matière recyclée dans le disque","Sites reliés par des voies de transfert","Regroupement de galaxies par gravitation","Rayonnement capté et converti","Particules dispersées dans le milieu","Différentes échelles de matière","Des atomes aux structures cosmiques"]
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
const RESEARCH_ART = ["atom","isotopes","molecule","charge","flow","reaction","mineral","network"]
const PHOTOS = {
	0:["res://atlas_photos/debris.jpg","Éjection de particules depuis Bennu","NASA/Goddard/University of Arizona/Lockheed Martin"],
	1:["res://atlas_photos/bennu.jpg","Bennu · mosaïque OSIRIS-REx","NASA/Goddard/University of Arizona"],
	3:["res://atlas_photos/moon.jpg","Face visible de la Lune","NASA/GSFC/Arizona State University"],
	4:["res://atlas_photos/earth.jpg","Terre · Blue Marble 2002","NASA/Goddard Scientific Visualization Studio"],
	6:["res://atlas_photos/jupiter.jpg","Jupiter · mosaïque de Cassini","NASA/JPL/Space Science Institute"],
	9:["res://atlas_photos/sun.jpg","Soleil · Solar Dynamics Observatory","NASA/GSFC/Solar Dynamics Observatory"],
	16:["res://ngc1232.jpg","NGC 1232 · observation du Very Large Telescope","ESO · CC BY 4.0"]
}

# Chapitres de l'Atlas, dans l'ordre des onglets.
const CHAPTERS:=["Astres","Noms célèbres","Vies d’étoiles","Physique","Collecteurs"]
const TYPES:={"OBJET CÉLESTE":0,"HISTOIRE DE L’ASTRONOMIE":1,"ÉVOLUTION STELLAIRE":2,"TECHNOLOGIE":4}
static var filed:={}
static func chapter(key:String)->int:
	if not filed.has(key): filed[key]=TYPES.get(entry(key).type,3)
	return filed[key]

static func entry(key:String)->Dictionary:
	if key=="Fusion nucléaire stellaire":
		return {"title":key,"type":"LOI PHYSIQUE","body":"Dans une étoile de la séquence principale, les réactions nucléaires transforment l’hydrogène en hélium. L’écart de masse est converti en énergie selon E = mc². La fusion exige une température et une densité élevées.","art":"celestial","kind":9,"caption":"Énergie interne d’une étoile","source":"NASA · Stars"}
	if key=="Pression de radiation":
		return {"title":key,"type":"LOI PHYSIQUE","body":"La lumière transporte une quantité de mouvement. Autour d’une étoile, le rayonnement peut repousser les particules de poussière et contribuer à former la queue d’une comète avec le vent stellaire.","art":"celestial","kind":2,"caption":"La poussière d’une comète","source":"NASA · Comets"}
	if key=="Relativité générale":
		return {"title":key,"type":"LOI PHYSIQUE","body":"La relativité générale décrit la gravitation comme une courbure de l’espace-temps. Elle explique notamment la déviation de la lumière autour d’un objet compact et l’horizon des événements d’un trou noir.","art":"celestial","kind":13,"caption":"Courbure de la lumière autour d’un trou noir","source":"NASA · Black Holes"}
	if key=="Lois de Kepler":
		return {"title":key,"type":"LOI PHYSIQUE","body":"Les orbites liées de deux corps peuvent être elliptiques. Le corps central se trouve à un foyer et la vitesse orbitale varie, avec un maximum au périastre. La période dépend de la taille de l’orbite et de la masse du système.","art":"celestial","kind":2,"caption":"Comète et trajectoire elliptique","source":"NASA · Orbits and Kepler’s Laws"}
	if key=="Conservation du moment cinétique":
		return {"title":key,"type":"LOI PHYSIQUE","body":"En l’absence de couple extérieur, le moment cinétique d’un système se conserve. Un objet irrégulier peut tourner ou osciller autour de son axe de rotation. Quand un corps se contracte, il tourne donc plus vite.","art":"celestial","kind":1,"caption":"Rotation d’un petit corps","source":"NASA · Gravity & Mechanics"}
	if key=="Loi d’inertie":
		return {"title":key,"type":"LOI PHYSIQUE","body":"La première loi de Newton décrit le mouvement rectiligne uniforme d’un corps lorsque la résultante des forces est nulle. Dans l’espace, un fragment conserve ainsi sa vitesse en l’absence de perturbation.","art":"celestial","kind":0,"caption":"Débris en mouvement libre","source":"NASA · Gravity & Mechanics"}
	if key=="Gravitation universelle":
		return {"title":key,"type":"LOI PHYSIQUE","body":"Deux masses s’attirent avec une force F = G m₁ m₂ / r². Autour de Bennu, OSIRIS-REx a observé des grains en orbite temporaire, en retombée et en fuite. La vitesse d’évasion sépare les trajectoires liées des trajectoires non liées.","art":"celestial","kind":1,"caption":"Géométrie des petits corps","source":"Lauretta et al. · Science 2019 · aay3544"}
	if Stellar.LEGACY.has(key):
		return {"title":key,"type":"ÉVOLUTION STELLAIRE","body":Stellar.LEGACY[key].body,"art":"celestial","kind":Stellar.LEGACY[key].kind,"caption":"Ce que laisse une étoile massive","source":"NASA · Cycle de vie des étoiles"}
	var landmark_kind:=Landmarks.kind_of(key)
	if landmark_kind>=0:
		return {"title":key,"type":"HISTOIRE DE L’ASTRONOMIE","body":Landmarks.history(key),"art":"celestial","kind":landmark_kind,"caption":"Illustration de la famille céleste","source":"NASA · Histoire de l’astronomie"}
	for k in range(7,11):
		for phase in range(1,4):
			if key==Stellar.discovery(k,phase):
				return {"title":key,"type":"ÉVOLUTION STELLAIRE","body":Stellar.explanation(k,phase),"art":"celestial","kind":k,"phase":phase,"caption":"Durée de vie réelle : "+Stellar.ACTUAL_LIFETIME[k-7].left(1).to_lower()+Stellar.ACTUAL_LIFETIME[k-7].substr(1),"source":"NASA · Cycle de vie des étoiles"}
	var kind:=C.NAMES.find(key)
	if kind>=0:
		var source:="NASA · Système solaire" if kind<=6 else ("NASA · Étoiles" if kind<=15 else "NASA · Univers")
		if PHOTOS.has(kind):
			var photo:Array=PHOTOS[kind]
			return {"title":key,"type":"OBJET CÉLESTE","body":BODY_TEXT[kind],"art":"photo","kind":kind,"photo":photo[0],"caption":photo[1],"source":photo[2]}
		return {"title":key,"type":"OBJET CÉLESTE","body":BODY_TEXT[kind],"art":"celestial","kind":kind,"caption":"Illustration 3D représentative","source":source}
	var module:=C.MODULE.find(key)
	if module>=0:
		return {"title":key,"type":"TECHNOLOGIE","body":MODULE_TEXT[module],"art":MODULE_ART[module],"kind":module,"caption":MODULE_CAPTIONS[module],"source":"Principe scientifique · application du jeu"}
	var experiment:=R.NAMES.find(key)
	if experiment>=R.FIRST_SET:
		return {"title":key,"type":"EXPÉRIENCE","body":R.NOTES[experiment],"art":"celestial","kind":R.experiment(experiment).art,"caption":"Un astre lié à cette expérience","source":"Notion de physique · modèle simplifié pour le jeu"}
	if experiment>=0:
		if experiment>=RESEARCH_TEXT.size():
			var illustration:int=[15,9,16,11,12,9,10,13,16,17][experiment-8]
			return {"title":key,"type":"DÉCOUVERTE SCIENTIFIQUE","body":R.NOTES[experiment],"art":"celestial","kind":illustration,"caption":"Illustration du phénomène étudié","source":"NASA · Étoiles et univers / physique"}
		return {"title":key,"type":"DÉCOUVERTE SCIENTIFIQUE","body":RESEARCH_TEXT[experiment],"art":RESEARCH_ART[experiment],"kind":experiment,"caption":"Schéma du principe étudié","source":"Notion de physique ou de chimie"}
	if key=="Big Bang":
		return {"title":key,"type":"COSMOLOGIE","body":"Le modèle du Big Bang décrit l’expansion de l’univers à partir d’un état initial très chaud et dense. Il ne s’agit pas d’une explosion dans un espace préexistant. La renaissance de notre vaisseau est fictionnelle.","art":"scale","kind":0,"caption":"Évolution des structures au cours du temps","source":"NASA · Univers"}
	return {"title":key,"type":"MATIÈRE","body":"La matière ordinaire est constituée d’atomes, d’ions et de particules. Sa masse et ses interactions déterminent les propriétés des corps et permettent la formation de structures.","art":"atom","kind":0,"caption":"Représentation d’un atome et de son nuage","source":"Notion de physique"}
