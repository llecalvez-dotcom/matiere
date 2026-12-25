extends RefCounted
## Les expériences E09 à E72. Elles suivent les 18 premières dans les sauvegardes
## (numéros 18 à 81) : ne jamais changer l'ordre de cette liste.
##
## Sept façons de jouer :
##  choix    une réponse, puis ce qu’elle implique → [indice, indice] : la seconde
##           question empêche de trouver en essayant tout
##  ordre    une suite à reconstituer              → indices dans l'ordre
##  lier     relier deux colonnes                  → indice de droite pour chaque ligne
##  lot      composer un ensemble sous contrainte  → quantité de chaque élément
##  bacs     répartir des blocs                    → bac de chaque bloc
##  reglage  un à trois curseurs                   → valeurs
##  reseau   un tracé ou un débit sur un graphe    → état de chaque lien
## Les optimums ne sont pas écrits : ils sont calculés à partir des règles.

const LIST:=[
{"code":"E09","level":4,"title":"Trois familles minérales","kind":"lier","art":1,
	"task":"Trois astéroïdes, trois compositions. Relie chaque famille à la matière qui la domine.",
	"left":["Carboné","Rocheux","Métallique"],"right":["Fer et nickel","Argiles et carbone","Silicates"],"solution":[1,2,0],
	"hint":"Les silicates sont les minéraux des roches ordinaires.",
	"note":"Les astéroïdes carbonés sont sombres et riches en argiles. Les rocheux sont faits de silicates. Les métalliques, surtout de fer et de nickel, viennent sans doute du cœur de petits corps brisés par des collisions."},
{"code":"E10","level":4,"title":"La glace qui s’échappe","kind":"ordre","art":2,
	"task":"Une comète approche de son étoile. Remets dans l’ordre ce qui lui arrive.",
	"items":["La glace passe à l’état de gaz","Une chevelure l’entoure","Le noyau est gelé","Sa surface se réchauffe"],"rank":[2,3,0,1],
	"hint":"La chevelure est faite du gaz et de la poussière libérés par la glace.",
	"note":"Dans le vide, la glace ne fond pas : elle se sublime, passant directement de l’état solide à l’état gazeux. Le gaz entraîne de la poussière et forme la chevelure."},
{"code":"E11","level":5,"title":"Tri par densité","kind":"lot","art":1,"figure":"densite",
	"task":"Le séparateur ne garde que les blocs dont la densité vaut au moins 3. Allume tous ceux qui passent.",
	"items":["Bloc A","Bloc B","Bloc C"],"facts":["masse 12 · volume 4","masse 10 · volume 5","masse 9 · volume 3"],"mass":[12,10,9],"volume":[4,5,3],"rule":"liste","list":[1,0,1],
	"hint":"Densité = masse ÷ volume. Un bloc lourd peut être peu dense s’il est grand.",
	"note":"La densité compare la masse au volume occupé. Elle permet de deviner la composition d’un astéroïde sans le percer : un corps peu dense est souvent un tas de gravats plein de vides."},
{"code":"E12","level":5,"title":"Le chemin de minerai","kind":"reseau","art":1,
	"task":"Trace le chemin le moins coûteux de A à D. Le nombre sur chaque lien est son coût.",
	"nodes":["A","B","C","D"],"at":[[.12,.5],[.40,.16],[.55,.84],[.88,.5]],"edges":[[0,1,2],[0,2,4],[1,2,1],[1,3,5],[2,3,2]],"mode":"chemin","from":0,"to":3,
	"hint":"Passer par plus d’étapes peut coûter moins cher qu’un lien direct.",
	"note":"Le meilleur trajet n’est pas toujours celui qui a le moins d’étapes. Les sondes spatiales exploitent la même idée : un détour par une planète peut économiser beaucoup de carburant."},
{"code":"E13","level":5,"title":"Recycler sans gaspiller","kind":"bacs","art":0,
	"task":"Remplis trois modules de 6 unités. L’un ne doit contenir que du métal.",
	"items":["Roche","Roche","Roche","Métal","Métal","Glace"],"size":[3,3,3,3,3,3],"tint":[0,0,0,1,1,2],"bins":["Module 1","Module 2","Module 3"],"need":[6,6,6],"together":[3,4],
	"hint":"Les deux blocs de métal remplissent exactement un module.",
	"note":"Trier avant de recycler évite de mélanger des matériaux difficiles à séparer ensuite. Sur un astéroïde, l’eau, les métaux et la roche ont chacun un usage différent."},
{"code":"E14","level":6,"title":"Crêtes et courants","kind":"choix","art":1,"figure":"detecteurs",
	"task":"Trois échantillons, trois détecteurs. Lequel contient du fer et du silicium, mais pas de carbone ?",
	"options":["Échantillon A","Échantillon B","Échantillon C"],"signals":[[1,1,0],[0,1,1],[1,0,0]],"ask":"Lequel contient du carbone ?","proofs":["Échantillon A","Échantillon B","Échantillon C"],"solution":[0,1],
	"hint":"Cherche les deux premières crêtes hautes et la troisième à plat.",
	"note":"Chaque élément réagit à des énergies qui lui sont propres. En lisant les pics d’un détecteur, on identifie les éléments d’une roche sans la toucher."},
{"code":"E15","level":7,"title":"Le transport minéral","kind":"reseau","art":3,
	"task":"Fais passer 7 unités par seconde de A à D. Clique sur un lien pour augmenter son débit, sans dépasser sa capacité.",
	"nodes":["A","B","C","D"],"at":[[.10,.5],[.45,.14],[.45,.86],[.90,.5]],"edges":[[0,1,4],[0,2,3],[1,3,2],[1,2,2],[2,3,5]],"mode":"flux","from":0,"to":3,"target":7,
	"hint":"Ce qui entre en B et en C doit en ressortir. Un lien relie aussi B à C.",
	"note":"Dans un réseau, rien ne se perd aux carrefours : le débit qui entre est égal à celui qui sort. Le débit total est limité par le passage le plus étroit."},
{"code":"E16","level":7,"title":"Extraction sous budget","kind":"lot","art":1,
	"task":"Choisis les sites à exploiter avec un budget de 17, pour le meilleur rendement possible.",
	"items":["Site A","Site B","Site C","Site D","Site E","Site F"],"cost":[4,5,6,3,7,8],"gain":[8,11,13,6,16,17],"units":["coût","rendement"],"rule":"budget","budget":17,
	"hint":"Compare le rendement obtenu pour chaque unité de budget, puis vérifie qu’il ne reste rien.",
	"note":"Prendre d’abord le meilleur site ne donne pas toujours le meilleur ensemble. Ce problème, dit du sac à dos, se pose aussi pour choisir les instruments d’une sonde."},
{"code":"E17","level":8,"title":"La plus dense","kind":"choix","art":4,"figure":"densite",
	"task":"Trois planètes homogènes. Laquelle est la plus dense ?",
	"options":["Planète A","Planète B","Planète C"],"mass":[4,9,12],"volume":[2,3,6],"ask":"Combien vaut sa densité ?","proofs":["2","3","6","9"],"solution":[1,1],
	"hint":"Divise la masse par le volume. La plus lourde n’est pas forcément la plus dense.",
	"note":"La Terre est la planète la plus dense du Système solaire. Saturne, bien plus massive, a une densité moyenne plus faible que celle de l’eau. Ici : 9 pour un volume de 3, donc 3."},
{"code":"E18","level":8,"title":"Une lune en mouvement","kind":"choix","art":3,"figure":"ellipse",
	"task":"Cette lune suit une orbite elliptique. À quel point va-t-elle le plus vite ?",
	"options":["1  ·  Au plus près","2  ·  Sur le côté","3  ·  Au plus loin","4  ·  De l’autre côté"],"ask":"Pourquoi ?","proofs":["La planète la repousse","Son orbite y est plus large","En tombant, elle a pris de l’élan"],"solution":[0,2],
	"hint":"Regarde la lune tourner : l’écart entre deux images grandit quand elle accélère.",
	"note":"Au plus près de la planète, le point s’appelle le périastre. La lune y échange de la hauteur contre de la vitesse, comme une balançoire en bas de sa course."},
{"code":"E19","level":9,"title":"Loi du carré inverse","kind":"reglage","art":9,"figure":"flux",
	"task":"À la distance 1, un capteur reçoit 100 unités de lumière. Règle ce que reçoivent les capteurs aux distances 2 et 5.",
	"distances":[1,2,5],"dials":[{"name":"Distance 2","min":0,"max":60,"step":1},{"name":"Distance 5","min":0,"max":60,"step":1}],"solution":[25,4],
	"hint":"À la distance 2, la même lumière couvre une surface 2 × 2 fois plus grande.",
	"note":"En s’éloignant, la lumière se répartit sur une sphère de plus en plus grande. Deux fois plus loin, on en reçoit quatre fois moins ; cinq fois plus loin, vingt-cinq fois moins."},
{"code":"E20","level":9,"title":"Le bon équilibre orbital","kind":"choix","art":3,"figure":"vitesse",
	"task":"À quelle vitesse faut-il lancer ce satellite pour que son orbite soit un cercle ? Essaie : la trajectoire se dessine.",
	"options":["Vitesse 1","Vitesse 2","Vitesse 3","Vitesse 4"],"ask":"Et sur un cercle plus éloigné ?","proofs":["Il faudrait aller plus vite","La même vitesse suffirait","Il faudrait aller moins vite"],"solution":[1,2],
	"hint":"Trop lent, il tombe. Trop rapide, il s’échappe.",
	"note":"Un satellite en orbite tombe en permanence, mais il avance assez vite pour manquer la planète. Sur un cercle, v² = G M / r : ici 16 / 4, donc une vitesse de 2. Plus loin, la gravité faiblit : il faut aller moins vite."},
{"code":"E21","level":9,"title":"Le satellite et la Lune","kind":"reglage","art":3,"figure":"periodes",
	"task":"Un satellite de télévision fait le tour de la Terre en 1 jour, la Lune en 27. Le carré de la période suit le cube de la distance. Combien de fois la Lune est-elle plus loin ?",
	"dials":[{"name":"Distance de la Lune","min":2,"max":14,"step":1,"unit":" fois"}],"solution":[9],
	"hint":"27 × 27 = 729. Cherche le nombre n pour lequel n × n × n donne aussi 729.",
	"note":"À 42 000 km du centre de la Terre, un satellite tourne au même rythme qu’elle : il semble fixe dans le ciel. La Lune, à 384 000 km, est neuf fois plus loin."},
{"code":"E22","level":10,"title":"Transit d’une planète","kind":"choix","art":6,"figure":"transit",
	"task":"Une planète passe devant une étoile de rayon 10. La lumière baisse de 4 %. Quel est le rayon de la planète ?",
	"options":["Rayon 1","Rayon 2","Rayon 3","Rayon 4"],"ask":"Et si la planète était deux fois plus grande ?","proofs":["Baisse de 6 %","Baisse de 8 %","Baisse de 16 %"],"solution":[1,2],
	"hint":"La part de lumière cachée est le rapport des surfaces : (r / 10)².",
	"note":"La majorité des exoplanètes connues ont été trouvées ainsi, en guettant une petite baisse de lumière régulière. La profondeur du creux donne la taille de la planète. Deux fois plus grande, elle cache quatre fois plus de lumière."},
{"code":"E23","level":11,"title":"Système stable de démonstration","kind":"lier","art":15,
	"task":"Trois planètes tournent en cercle autour de la même étoile (G M = 1). Relie chaque rayon à sa vitesse.",
	"left":["Rayon 1","Rayon 4","Rayon 9"],"right":["Vitesse 1/3","Vitesse 1","Vitesse 1/2"],"solution":[1,2,0],
	"hint":"Sur un cercle, v = 1 / √r.",
	"note":"Les planètes proches vont plus vite que les lointaines. Mercure file à 47 km/s, la Terre à 30 et Neptune à 5."},
{"code":"E24","level":11,"title":"Résonance 2:1","kind":"reglage","art":15,"figure":"resonance",
	"task":"La planète intérieure fait un tour en 6 jours. Donne aux autres des périodes 2 et 3 fois plus longues, puis trouve le jour où les trois s’alignent de nouveau du même côté.",
	"dials":[{"name":"Planète du milieu","values":[8,9,12,18],"unit":" jours"},{"name":"Planète extérieure","values":[8,9,12,18],"unit":" jours"},{"name":"Alignement au jour","min":6,"max":48,"step":6}],"solution":[12,18,36],
	"hint":"L’alignement a lieu quand les trois ont fait un nombre entier de tours.",
	"note":"Quand les périodes forment des rapports simples, les planètes se retrouvent souvent aux mêmes endroits et leurs attractions s’ajoutent. Io, Europe et Ganymède, autour de Jupiter, suivent une résonance 1:2:4."},
{"code":"E25","level":12,"title":"Couleur et température","kind":"lier","art":7,"right_art":["corps-bleu","corps-rouge","corps-jaune"],
	"task":"Relie chaque étoile, d’après la température de sa surface, à sa couleur dominante.",
	"left":["3 000 K","6 000 K","12 000 K"],"right":["Bleutée","Rougeâtre","Blanc jaunâtre"],"solution":[1,2,0],
	"hint":"Un métal chauffé rougit d’abord. Le bleu demande encore plus de chaleur.",
	"note":"La couleur d’une étoile est un thermomètre. Les rouges sont les plus froides en surface, les bleues les plus chaudes : l’inverse de nos robinets."},
{"code":"E26","level":12,"title":"Fusion du Soleil","kind":"choix","art":9,"figure":"fusion",
	"task":"Au cœur du Soleil, quatre noyaux d’hydrogène finissent par en former un seul. Lequel ?",
	"options":["Hydrogène 1","Hélium 4","Carbone 12"],"ask":"D’où vient l’énergie libérée ?","proofs":["D’une combustion","D’un peu de masse perdue","De la lumière absorbée"],"solution":[1,1],
	"hint":"Compte les nucléons : quatre au départ, quatre à l’arrivée.",
	"note":"La réaction passe par plusieurs étapes et libère aussi deux positons, deux neutrinos et de la lumière. L’hélium formé est un peu plus léger que les quatre noyaux de départ : la différence devient de l’énergie."},
{"code":"E27","level":13,"title":"L’empreinte d’un gaz","kind":"choix","art":9,"figure":"spectres",
	"task":"Voici la lumière d’un gaz inconnu, puis trois empreintes de référence. Lequel est-ce ?",
	"options":["Hydrogène","Hélium","Carbone"],"observed":[434,486,656],"library":[[434,486,656],[447,588,668],[427,515,658]],"span":[390,675],"ask":"Qu’est-ce qui l’identifie ?","proofs":["Le nombre de raies","L’éclat des raies","La place exacte des raies"],"solution":[0,2],
	"hint":"Les trois raies doivent tomber exactement aux mêmes endroits.",
	"note":"Chaque élément émet des couleurs bien précises. C’est ainsi qu’on a découvert l’hélium dans la lumière du Soleil, en 1868, avant de le trouver sur Terre."},
{"code":"E28","level":13,"title":"Le réseau des panneaux","kind":"bacs","art":9,
	"task":"Alimente exactement les deux batteries. Chaque panneau n’en alimente qu’une.",
	"items":["Panneau","Panneau","Panneau"],"size":[3,4,5],"tint":[3,3,3],"bins":["Batterie 7","Batterie 5"],"need":[7,5],
	"hint":"Un des panneaux suffit à lui seul pour une batterie.",
	"note":"Les panneaux solaires transforment la lumière en électricité. Sur la Station spatiale internationale, des batteries prennent le relais à chaque passage dans l’ombre de la Terre."},
{"code":"E29","level":13,"title":"En équilibre","kind":"choix","art":9,"figure":"equilibre",
	"task":"La gravité serre cette étoile avec une force de 12. Quelle pression la garde stable ?",
	"options":["Pression 6","Pression 9","Pression 12","Pression 15"],"ask":"Et si son cœur se refroidit ?","proofs":["Elle gonfle","Elle se contracte","Rien ne change"],"solution":[2,1],
	"hint":"Une étoile stable ne gonfle pas et ne s’écrase pas.",
	"note":"Une étoile est un équilibre : la gravité l’écrase, la pression du gaz chaud la soutient. Si le cœur se refroidit, elle se contracte, se réchauffe et retrouve son équilibre."},
{"code":"E30","level":14,"title":"Cycle du Soleil","kind":"lier","art":9,
	"task":"Relie chaque âge du Soleil à ce qui s’y passe.",
	"left":["Protoétoile","Séquence principale","Géante rouge","Nébuleuse planétaire"],"right":["Son enveloppe gonfle énormément","Il fusionne l’hydrogène de son cœur","Il se contracte et s’échauffe","Il rejette ses couches externes"],"solution":[2,1,0,3],
	"hint":"Une protoétoile n’a pas encore allumé sa fusion.",
	"note":"Le Soleil est au milieu de sa vie : il fusionne de l’hydrogène depuis 4,6 milliards d’années et continuera environ 5 milliards d’années."},
{"code":"E31","level":15,"title":"Le système double","kind":"reglage","art":15,"figure":"barycentre","masses":[[0,3],[8,1]],"length":8,
	"task":"Deux étoiles de masses 3 et 1 sont séparées de 8 unités. Place le point autour duquel elles tournent toutes les deux.",
	"dials":[{"name":"Distance depuis la grosse étoile","min":0,"max":8,"step":0.5}],"solution":[2],
	"hint":"Comme sur une balançoire : 3 × d₁ = 1 × d₂, avec d₁ + d₂ = 8.",
	"note":"Aucune des deux étoiles n’est immobile : elles tournent autour de leur centre de masse commun, plus proche de la plus lourde. Le Soleil oscille ainsi à cause de Jupiter."},
{"code":"E32","level":15,"title":"Énergie distribuée","kind":"bacs","art":10,
	"task":"Deux générateurs fournissent 9 et 7. Alimente les charges les plus utiles. L’une peut rester éteinte.",
	"items":["Charge A","Charge B","Charge C","Charge D"],"size":[6,5,4,3],"value":[8,7,6,5],"tint":[3,3,3,3],"bins":["Générateur 9","Générateur 7"],"cap":[9,7],
	"hint":"Cherche deux charges qui remplissent exactement le générateur de 9.",
	"note":"Les sondes lointaines ont peu d’énergie. Voyager 1 a éteint ses instruments un par un pour garder les plus utiles en marche."},
{"code":"E33","level":16,"title":"Après le Soleil","kind":"choix","art":11,"portraits":[8,11,12,13],
	"task":"Que restera-t-il du Soleil, une fois ses couches externes dispersées ?",
	"options":["Une étoile orangée","Une naine blanche","Une étoile à neutrons","Un trou noir"],"ask":"D’où vient alors sa lumière ?","proofs":["De sa chaleur restante","De la fusion de l’hydrogène","Des étoiles voisines"],"solution":[1,0],
	"hint":"Les deux derniers demandent une étoile bien plus massive.",
	"note":"Une naine blanche a la taille de la Terre et à peu près la moitié de la masse du Soleil. Elle ne fusionne plus rien : elle se refroidit pendant des milliards d’années."},
{"code":"E34","level":16,"title":"Une impulsion régulière","kind":"choix","art":12,"figure":"pulsar","pulses":[2,6,10,14],
	"task":"Un signal bat à 2, 6, 10 et 14 secondes. Quand viendra le prochain battement ?",
	"options":["16 s","18 s","20 s","22 s"],"times":[16,18,20,22],"ask":"Combien de battements en une minute ?","proofs":["4","12","15","30"],"solution":[1,2],
	"hint":"Mesure l’écart entre deux battements.",
	"note":"En 1967, Jocelyn Bell Burnell a remarqué un signal radio d’une régularité parfaite. C’était le premier pulsar : une étoile à neutrons qui balaie l’espace comme un phare. Ici, un battement toutes les 4 secondes, soit 15 par minute."},
{"code":"E35","level":17,"title":"Résidus d’étoiles","kind":"lier","art":13,"right_art":["famille-13","famille-11","famille-12"],
	"task":"Relie la masse du cœur d’une étoile en fin de vie au résidu qu’il laisse. Le Soleil vaut 1.",
	"left":["Cœur de 0,8","Cœur de 1,8","Cœur de 6"],"right":["Trou noir","Naine blanche","Étoile à neutrons"],"solution":[1,2,0],
	"hint":"Plus le cœur est lourd, moins la matière peut résister à la gravité.",
	"note":"En dessous d’environ 1,4 masse solaire, les électrons résistent : c’est une naine blanche. Au-dessus, ce sont les neutrons, jusque vers 2 ou 3 masses solaires. Plus rien n’arrête ensuite l’effondrement."},
{"code":"E36","level":17,"title":"Le disque chauffé","kind":"ordre","art":13,
	"task":"Comment un trou noir, qui n’émet aucune lumière, peut-il briller ? Remets les étapes dans l’ordre.",
	"items":["Les frottements le chauffent","Il s’enroule en disque","Il rayonne, et on peut le capter","Du gaz est capturé"],"rank":[2,1,3,0],
	"hint":"Le gaz tourne avant de tomber, comme l’eau d’un évier.",
	"note":"Ce n’est pas le trou noir qui brille, mais le gaz qui tourne autour avant d’y tomber. Chauffé à des millions de degrés, il émet des rayons X."},
{"code":"E37","level":17,"title":"La masse qui manque","kind":"reglage","art":10,"figure":"bilan","parts":[["Résidu",2],["Énergie",1]],"whole":12,
	"task":"Une étoile de masse 12 explose. Il reste un résidu de 2, et 1 part est partie en énergie (chiffre grossi). Quelle masse est éjectée dans l’espace ?",
	"dials":[{"name":"Matière éjectée","min":0,"max":12,"step":1}],"solution":[9],
	"hint":"Le total des trois parts doit redonner 12.",
	"note":"La matière éjectée enrichit l’espace en oxygène, en silicium et en fer. Une partie du fer de ton sang vient de là. En réalité, l’énergie emporte bien moins, un à deux dixièmes de Soleil, surtout sous forme de neutrinos."},
{"code":"E38","level":18,"title":"Le pulsar double","kind":"reglage","art":12,"figure":"duo","periods":[3,5],
	"task":"Deux pulsars battent ensemble à l’instant 0, l’un toutes les 3 secondes, l’autre toutes les 5. Quand battront-ils de nouveau ensemble ?",
	"dials":[{"name":"Instant","min":1,"max":20,"step":1,"unit":" s"}],"solution":[15],
	"hint":"Cherche le premier nombre qui est dans la table de 3 et dans celle de 5.",
	"note":"Un seul système de deux pulsars visibles est connu. Il a été découvert en 2003. Leurs battements ont permis de tester la relativité générale avec une grande précision."},
{"code":"E39","level":19,"title":"Aucun déficit d’énergie","kind":"lot","art":9,
	"task":"Il manque 12 unités d’énergie. Allume les générateurs nécessaires en brûlant le moins de combustible possible.",
	"items":["A","B","C","D","E"],"cost":[2,3,5,4,6],"gain":[2,4,8,5,7],"units":["brûle","fournit"],"rule":"besoin","need":12,
	"hint":"Deux générateurs bien choisis donnent exactement 12.",
	"note":"Répondre à un besoin avec le moins de ressources possible est un problème d’optimisation. Une solution qui dépasse la demande consomme souvent trop."},
{"code":"E40","level":19,"title":"Le noyau invisible","kind":"lier","art":13,"right_art":["famille-11","famille-13","famille-12"],
	"task":"Trois astres compacts ont été observés. Relie chaque observation à sa nature.",
	"left":["Des battements toutes les 5 s","Surface chaude, sans fusion","Disque brillant, centre noir"],"right":["Naine blanche","Trou noir actif","Pulsar"],"solution":[2,0,1],
	"hint":"Un battement régulier trahit une rotation.",
	"note":"On identifie un astre compact par ses effets : le rythme d’un pulsar, la lumière bleutée d’une naine blanche, ou le gaz brûlant qui entoure un trou noir."},
{"code":"E41","level":20,"title":"La naissance d’une étoile","kind":"ordre","art":14,
	"task":"D’un nuage à une étoile : remets les étapes dans l’ordre.",
	"items":["Une région s’effondre","Un gaz très dilué","Une protoétoile s’échauffe","Un nuage froid et dense"],"rank":[2,0,3,1],
	"hint":"Il faut d’abord du froid et de la densité pour que la gravité l’emporte.",
	"note":"Les étoiles naissent dans les nuages les plus froids. La chaleur du gaz s’oppose à la gravité : c’est en se refroidissant que le nuage peut s’effondrer."},
{"code":"E42","level":20,"title":"Absorption ou émission","kind":"choix","art":14,"figure":"trois-spectres",
	"task":"Lequel de ces spectres vient d’un gaz chaud et dilué, comme celui d’une nébuleuse ?",
	"options":["Spectre A","Spectre B","Spectre C"],"ask":"Et lequel a traversé un gaz froid ?","proofs":["Spectre A","Spectre B","Spectre C"],"solution":[2,1],
	"hint":"Un gaz dilué ne brille que dans quelques couleurs, sur un fond sombre.",
	"note":"Un corps dense et chaud émet toutes les couleurs. Un gaz froid devant lui y creuse des raies sombres. Le même gaz, chaud et seul, n’émet que ces raies-là."},
{"code":"E43","level":21,"title":"Réservoirs de gaz","kind":"lot","art":14,
	"task":"Prélève exactement 11 unités en vidant des réservoirs entiers, le moins possible.",
	"items":["Réservoir A","Réservoir B","Réservoir C","Réservoir D","Réservoir E"],"gain":[8,5,3,4,2],"units":["","volume"],"rule":"exact","need":11,
	"hint":"Deux réservoirs suffisent.",
	"note":"Une nébuleuse peut contenir assez de gaz pour des milliers d’étoiles, mais il est si dilué qu’un centimètre cube ne contient que quelques centaines d’atomes."},
{"code":"E44","level":21,"title":"Filaments de transit","kind":"reseau","art":16,
	"task":"Fais passer le plus grand débit possible de S à T. Clique sur un lien pour augmenter son débit.",
	"nodes":["S","A","B","T"],"at":[[.10,.5],[.45,.14],[.45,.86],[.90,.5]],"edges":[[0,1,5],[0,2,4],[1,3,3],[2,3,4],[1,2,2]],"mode":"flux","from":0,"to":3,"target":7,
	"hint":"Additionne ce que les deux liens d’arrivée peuvent laisser passer.",
	"note":"Le débit maximal d’un réseau est fixé par sa coupe la plus étroite. Ici, les deux liens qui arrivent en T ne laissent passer que 3 + 4."},
{"code":"E45","level":21,"title":"Empreinte moléculaire","kind":"lot","art":14,"figure":"melange",
	"task":"Ce nuage contient deux molécules. Trouve lesquelles en superposant leurs empreintes.",
	"items":["Dihydrogène H₂","Monoxyde de carbone CO","Eau H₂O"],"facts":["raies 1 et 4","raies 2 et 6","raies 3 et 7"],"library":[[1,4],[2,6],[3,7]],"observed":[1,2,4,6],"span":[0,8],"rule":"liste","list":[1,1,0],
	"hint":"Toutes les raies observées doivent être expliquées, sans en ajouter.",
	"note":"Le dihydrogène est la molécule la plus abondante de l’univers, mais il rayonne très peu. Les astronomes suivent donc le monoxyde de carbone pour cartographier les nuages."},
{"code":"E46","level":22,"title":"Formation d’un amas","kind":"ordre","art":15,"first":"La plus forte","last":"la plus faible",
	"task":"Trois paires d’étoiles, toutes à la même distance. Classe leurs attractions de la plus forte à la plus faible. Deux sont à égalité.",
	"items":["Masses 3 et 1","Masses 2 et 2","Masses 4 et 1"],"rank":[1,0,0],
	"hint":"À distance égale, l’attraction dépend du produit des masses.",
	"note":"La force de gravité est proportionnelle au produit des masses : 2 × 2 et 4 × 1 donnent la même attraction, 3 × 1 un peu moins."},
{"code":"E47","level":23,"title":"Recycler les couches perdues","kind":"lot","art":14,
	"task":"Tu disposes de 20 unités de gaz. Chaque procédé peut servir deux fois. Vise le meilleur rendement.",
	"items":["Procédé A","Procédé B","Procédé C"],"cost":[6,8,10],"gain":[9,13,15],"limit":2,"units":["gaz","rendement"],"rule":"budget","budget":20,
	"hint":"Deux fois le plus gros procédé remplit la réserve, mais ce n’est pas le meilleur choix.",
	"note":"La nature recycle aussi : le gaz rejeté par les étoiles mourantes finit dans de nouveaux nuages, puis dans de nouvelles étoiles et de nouvelles planètes."},
{"code":"E48","level":23,"title":"Spectre décalé","kind":"reglage","art":16,"figure":"decalage","observed":[110,165,220,250],"library":[[100,150,200],[100,150,250],[100,125,200]],"span":[80,280],
	"task":"Les raies de cette galaxie sont décalées vers le rouge, et l’une d’elles est parasite. Choisis l’élément et le décalage qui expliquent les trois autres.",
	"dials":[{"name":"Élément","values":[0,1,2],"names":["Hydrogène","Hélium","Carbone"]},{"name":"Décalage z","min":0,"max":0.25,"step":0.01,"decimals":2}],"solution":[0,0.10],
	"hint":"Fais glisser le décalage jusqu’à ce que trois raies se superposent en même temps.",
	"note":"Quand une source s’éloigne, toutes ses longueurs d’onde s’allongent dans la même proportion. Ici, elles sont multipliées par 1,10 : le décalage z vaut 0,10."},
{"code":"E49","level":24,"title":"Le centre de masse","kind":"reglage","art":17,"figure":"barycentre","masses":[[0,1],[7,2],[10,1]],"length":10,
	"task":"Trois amas de masses 1, 2 et 1 sont alignés. Place leur centre de masse sur la règle.",
	"dials":[{"name":"Position","min":0,"max":10,"step":0.5}],"solution":[6],
	"hint":"Multiplie chaque position par sa masse, additionne, puis divise par la masse totale.",
	"note":"La Voie lactée et Andromède tombent l’une vers l’autre, autour de leur centre de masse commun. D’après une étude de 2025, elles ont une chance sur deux de fusionner dans les dix milliards d’années à venir."},
{"code":"E50","level":24,"title":"Types de galaxies","kind":"lier","art":16,"left_art":["spirale","elliptique","irreguliere"],"hide_left":true,
	"task":"Relie chaque silhouette à son type.",
	"left":["Silhouette 1","Silhouette 2","Silhouette 3"],"right":["Irrégulière","Spirale","Elliptique"],"solution":[1,2,0],
	"hint":"Un ovale lisse, sans bras ni poussière, est elliptique.",
	"note":"Les spirales fabriquent encore des étoiles dans leurs bras. Les elliptiques, plus vieilles, n’en forment presque plus. Les irrégulières ont souvent été déformées par une voisine."},
{"code":"E51","level":25,"title":"Luminosité apparente","kind":"choix","art":16,"figure":"deux-sources","sources":[[16,4],[9,3]],
	"task":"La source A émet 16 et se trouve à 4 unités. La source B émet 9 et se trouve à 3. Laquelle paraît la plus brillante ?",
	"options":["La source A","Les deux à égalité","La source B"],"ask":"Si A s’éloigne deux fois plus loin, elle paraît…","proofs":["Deux fois plus pâle","Quatre fois plus pâle","Tout aussi brillante"],"solution":[1,1],
	"hint":"Divise chaque luminosité par le carré de la distance.",
	"note":"Une étoile brillante dans le ciel peut être proche ou très puissante. Sans connaître la distance, l’œil ne peut pas trancher. Deux fois plus loin, une source paraît quatre fois plus pâle."},
{"code":"E52","level":25,"title":"L’atelier à quatre branches","kind":"bacs","art":16,
	"task":"Répartis les quatre apports pour satisfaire exactement les trois nœuds.",
	"items":["Apport","Apport","Apport","Apport"],"size":[2,3,5,7],"tint":[3,3,3,3],"bins":["Nœud 7","Nœud 5","Nœud 5"],"need":[7,5,5],
	"hint":"Deux nœuds se contentent d’un seul apport.",
	"note":"Les filaments de gaz alimentent les galaxies par plusieurs côtés à la fois. Plus l’apport est grand, plus la galaxie forme d’étoiles."},
{"code":"E53","level":25,"title":"Masse totale d’un disque","kind":"reglage","art":16,"figure":"paquets","packs":[["Étoiles",12,3],["Gaz",5,2],["Poussière",1,1]],
	"task":"Une galaxie contient 12 paquets d’étoiles de masse 3, 5 de gaz de masse 2 et 1 de poussière de masse 1. Quelle est sa masse ordinaire ?",
	"dials":[{"name":"Masse totale","min":20,"max":60,"step":1}],"solution":[47],
	"hint":"Multiplie chaque nombre de paquets par sa masse, puis additionne.",
	"note":"Cette addition ne compte que la matière visible. En étudiant la rotation des galaxies, on trouve qu’il manque l’essentiel de la masse : la matière noire."},
{"code":"E54","level":26,"title":"Courbe de rotation","kind":"reglage","art":16,"figure":"rotation","radii":[1,4,9],
	"task":"Dans cette galaxie, les étoiles vont à la même vitesse, 2, aux rayons 1, 4 et 9. Règle la masse contenue dans chaque rayon : M = r × v².",
	"dials":[{"name":"Rayon 1","min":0,"max":40,"step":1},{"name":"Rayon 4","min":0,"max":40,"step":1},{"name":"Rayon 9","min":0,"max":40,"step":1}],"solution":[4,16,36],
	"hint":"v² vaut 4 partout.",
	"note":"Si la masse suivait la lumière, les étoiles du bord iraient plus lentement. Vera Rubin et Kent Ford ont montré le contraire dans les années 1970, un indice majeur de la matière noire."},
{"code":"E55","level":27,"title":"Assembler la spirale","kind":"bacs","art":16,
	"task":"Forme trois zones de 5, 6 et 7 paquets d’étoiles, en utilisant tous les lots.",
	"items":["Lot","Lot","Lot","Lot","Lot","Lot"],"size":[5,4,3,2,2,2],"tint":[4,4,4,4,4,4],"bins":["Bulbe 5","Bras 6","Bras 7"],"need":[5,6,7],
	"hint":"Commence par placer le plus gros lot, puis complète.",
	"note":"Les bras d’une spirale ne tournent pas comme les pales d’une hélice. Ce sont des embouteillages : les étoiles y entrent, ralentissent, puis en ressortent."},
{"code":"E56","level":27,"title":"Observer une galaxie","kind":"lot","art":16,"figure":"filtres",
	"task":"Chaque composante doit être vue par au moins deux filtres. Choisis les moins chers.",
	"items":["Filtre A","Filtre B","Filtre C","Filtre D","Filtre E","Filtre F"],"cost":[3,4,4,3,2,5],"units":["coût",""],"covers":[[0,1],[0,2],[0,3],[1,2],[2,3],[1,3]],"parts":["Étoiles jeunes","Étoiles anciennes","Poussière","Gaz chaud"],"rule":"couverture","need":2,
	"hint":"Quatre filtres suffisent. Commence par le moins cher.",
	"note":"Une galaxie change d’aspect selon la lumière choisie : les étoiles jeunes en ultraviolet, la poussière en infrarouge, le gaz très chaud en rayons X."},
{"code":"E57","level":28,"title":"Les masses du groupe","kind":"choix","art":17,"figure":"attraction","masses":[3,6],"gap":3,
	"task":"Deux galaxies de masses 3 et 6 sont à 3 unités l’une de l’autre. Combien vaut leur attraction, avec G = 1 ?",
	"options":["1","2","3","6"],"ask":"Et à la distance 6 ?","proofs":["0,5","1","4"],"solution":[1,0],
	"hint":"Multiplie les masses, puis divise par le carré de la distance.",
	"note":"La gravité agit entre toutes les galaxies d’un groupe. Elle les a rassemblées petit à petit, depuis de minuscules différences de densité dans l’univers jeune. À distance double, l’attraction est quatre fois plus faible."},
{"code":"E58","level":28,"title":"Les voisins les plus visibles","kind":"ordre","art":16,"first":"La plus brillante","last":"la plus pâle",
	"task":"Classe ces galaxies de la plus brillante à la plus pâle, vues d’ici. Deux sont à égalité.",
	"items":["Émet 4, distance 2","Émet 16, distance 4","Émet 9, distance 1"],"rank":[1,1,0],
	"hint":"Divise la luminosité par le carré de la distance.",
	"note":"Andromède est visible à l’œil nu parce qu’elle est proche, à 2,5 millions d’années-lumière. Des galaxies bien plus lumineuses demandent un télescope."},
{"code":"E59","level":29,"title":"Cartographie d’un filament","kind":"reseau","art":17,
	"task":"Relie A à F par un chemin de coût minimal.",
	"nodes":["A","B","C","D","E","F"],"at":[[.08,.5],[.32,.18],[.62,.14],[.34,.84],[.64,.82],[.92,.5]],"edges":[[0,1,1],[1,2,1],[2,5,1],[0,3,1],[3,4,1],[4,5,1],[1,4,5]],"mode":"chemin","from":0,"to":5,
	"hint":"Évite le lien qui coûte 5. Il y a deux bonnes réponses.",
	"note":"À très grande échelle, les galaxies dessinent des filaments qui se croisent en amas et entourent d’immenses vides. On les reconstitue galaxie par galaxie."},
{"code":"E60","level":29,"title":"Décalages des galaxies","kind":"reglage","art":16,"figure":"raies","reference":500,"seen":[510,525,490],
	"task":"Une raie attendue à 500 nm est vue à 510, 525 et 490 nm dans trois galaxies. Règle le décalage z de chacune.",
	"dials":[{"name":"Galaxie A","min":-0.06,"max":0.06,"step":0.01,"decimals":2},{"name":"Galaxie B","min":-0.06,"max":0.06,"step":0.01,"decimals":2},{"name":"Galaxie C","min":-0.06,"max":0.06,"step":0.01,"decimals":2}],"solution":[0.02,0.05,-0.02],
	"hint":"z = (observée − 500) ÷ 500. Une longueur d’onde plus courte donne un z négatif.",
	"note":"Presque toutes les galaxies s’éloignent de nous. Andromède est une des rares exceptions : sa lumière est décalée vers le bleu, car elle s’approche."},
{"code":"E61","level":29,"title":"Le réseau d’amas","kind":"bacs","art":17,
	"task":"Deux routes fournissent 8 et 12. Répartis les extracteurs pour tout utiliser.",
	"items":["Extracteur","Extracteur","Extracteur"],"size":[7,5,8],"tint":[3,3,3],"bins":["Route 8","Route 12"],"need":[8,12],
	"hint":"Un extracteur correspond exactement à une route.",
	"note":"Les amas grandissent là où les filaments se croisent. La matière y tombe depuis plusieurs directions à la fois."},
{"code":"E62","level":30,"title":"Lentille gravitationnelle","kind":"lier","art":13,"left_art":["lentille-2","lentille-0","lentille-1"],"hide_left":true,
	"task":"Un rayon de lumière passe près d’un amas invisible. Relie chaque trajet à la masse qui le courbe.",
	"left":["Trajet 1","Trajet 2","Trajet 3"],"right":["Aucune masse","Masse 1","Masse 2"],"solution":[2,0,1],
	"hint":"Plus la masse est grande, plus la lumière est déviée.",
	"note":"La masse courbe l’espace-temps, et la lumière suit cette courbure. En 1919, une éclipse a montré que le Soleil déplaçait l’image des étoiles, comme Einstein l’avait prévu."},
{"code":"E63","level":31,"title":"Réseau des superstructures","kind":"lot","art":17,
	"task":"Avec un budget de 14, choisis les routes qui rapportent le plus.",
	"items":["Route A","Route B","Route C","Route D"],"cost":[6,5,4,3],"gain":[13,11,9,5],"units":["coût","gain"],"rule":"budget","budget":14,
	"hint":"Trois routes tiennent dans le budget. Essaie de ne rien laisser.",
	"note":"Les plus grandes structures connues s’étendent sur des centaines de millions d’années-lumière. Les parcourir à la vitesse de la lumière prendrait autant d’années."},
{"code":"E64","level":31,"title":"Reconstituer la toile","kind":"reseau","art":17,
	"task":"Relie les six nœuds avec cinq liens, sans former de boucle, pour le coût le plus faible.",
	"nodes":["A","B","C","D","E","F"],"at":[[.08,.42],[.34,.10],[.26,.90],[.58,.30],[.92,.16],[.80,.90]],"marks":[.5,.5,.62,.62,.5,.28,.5,.55,.5,.42],"edges":[[0,1,4],[0,2,2],[0,3,7],[1,2,3],[1,3,5],[2,4,6],[3,4,1],[3,5,4],[4,5,2],[1,5,8]],"mode":"arbre",
	"hint":"Prends les liens les moins chers en premier, sauf s’ils ferment une boucle.",
	"note":"Cette méthode, publiée par Joseph Kruskal en 1956, donne toujours le réseau le moins cher. Des astronomes s’en servent pour repérer les filaments de galaxies."},
{"code":"E65","level":32,"title":"Matière ordinaire répartie","kind":"reglage","art":17,"figure":"bilan","parts":[["Dans les galaxies",12]],"whole":100,"tail":"Gaz diffus",
	"task":"Sur 100 parts de matière ordinaire, 12 sont dans les galaxies, dont 7 dans les étoiles. Combien en reste-t-il pour le gaz diffus, entre les galaxies ?",
	"dials":[{"name":"Gaz diffus","min":60,"max":100,"step":1}],"solution":[88],
	"hint":"Les 7 parts des étoiles sont déjà comptées dans les 12.",
	"note":"La plus grande partie de la matière ordinaire n’est pas dans les étoiles, mais dans un gaz très dilué entre les galaxies. On l’a longtemps cherchée sans la voir."},
{"code":"E66","level":32,"title":"Lire la puissance de dix","kind":"ordre","art":16,
	"task":"Classe ces quantités de la plus petite à la plus grande.",
	"items":["Étoiles de l’univers observable","Atomes de l’univers observable","Étoiles d’un gros amas globulaire","Galaxies de l’univers observable"],"big":["10²²","10⁸⁰","10⁶","10¹²"],"first":"La plus petite","last":"la plus grande","rank":[2,3,0,1],
	"hint":"Compare les exposants : chaque unité de plus multiplie par dix.",
	"note":"Entre 10²² et 10⁸⁰, l’écart n’est pas de quatre fois : il faut multiplier 58 fois par dix. Ces nombres sont des ordres de grandeur, que l’on affine encore."},
{"code":"E67","level":33,"title":"Construire sans double comptage","kind":"reglage","art":16,"figure":"venn2","sets":[5,7,9],
	"task":"Trois galaxies ont 5, 7 et 9 milliards d’étoiles. Un catalogue contient A et B, un autre B et C. Combien d’étoiles différentes en tout ?",
	"dials":[{"name":"Étoiles différentes","min":12,"max":30,"step":1,"unit":" milliards"}],"solution":[21],
	"hint":"La galaxie B figure dans les deux catalogues, mais elle n’existe qu’une fois.",
	"note":"Quand deux relevés du ciel se recouvrent, il faut repérer les objets communs. La mission Gaia a ainsi recensé près de deux milliards d’étoiles."},
{"code":"E68","level":33,"title":"Le temps de la lumière","kind":"ordre","art":16,"first":"Le plus ancien","last":"le plus récent",
	"task":"Ces trois signaux arrivent aujourd’hui. Classe-les du plus ancien au plus récent.",
	"items":["Parti à 10 millions\nd’années-lumière","Parti à 1 million\nd’années-lumière","Parti à 100 millions\nd’années-lumière"],"rank":[1,2,0],
	"hint":"Plus la source est loin, plus la lumière a voyagé longtemps.",
	"note":"Regarder loin, c’est regarder dans le passé. La plus ancienne lumière observable a été émise 380 000 ans après le Big Bang."},
{"code":"E69","level":33,"title":"Expansion simplifiée","kind":"reglage","art":17,"figure":"hubble","distances":[2,5,10],
	"task":"Un mégaparsec (Mpc) vaut 3,3 millions d’années-lumière. À chaque mégaparsec de plus, une galaxie s’éloigne 70 km/s plus vite. Règle la vitesse de ces trois galaxies.",
	"dials":[{"name":"À 2 Mpc","min":0,"max":800,"step":10,"unit":" km/s"},{"name":"À 5 Mpc","min":0,"max":800,"step":10,"unit":" km/s"},{"name":"À 10 Mpc","min":0,"max":800,"step":10,"unit":" km/s"}],"solution":[140,350,700],
	"hint":"Multiplie la distance par 70. Les trois points doivent s’aligner.",
	"note":"Plus une galaxie est loin, plus elle s’éloigne vite : c’est la loi de Hubble-Lemaître. Ce n’est pas une fuite dans l’espace, c’est l’espace lui-même qui s’étend."},
{"code":"E70","level":34,"title":"La dernière récolte","kind":"bacs","art":17,
	"task":"Répartis cinq lots pour remplir exactement les trois stocks.",
	"items":["Lot","Lot","Lot","Lot","Lot"],"size":[8,6,4,3,3],"tint":[4,4,4,4,4],"bins":["Débris 8","Comètes 6","Gaz 10"],"need":[8,6,10],
	"hint":"Il existe plus d’une bonne répartition.",
	"note":"Tout ce que tu as lancé vient des mêmes atomes, redistribués. Dans l’univers réel aussi, la matière d’une étoile a souvent servi à d’autres avant elle."},
{"code":"E71","level":34,"title":"Le dernier registre","kind":"reglage","art":16,"figure":"venn3","sets":[4,3,8],"overlaps":[1,2,1,0.5],
	"task":"Trois catalogues de 4, 3 et 8 milliards d’étoiles se recouvrent : 1 entre A et B, 2 entre A et C, 1 entre B et C, dont 0,5 dans les trois. Combien d’étoiles différentes ?",
	"dials":[{"name":"Étoiles différentes","min":8,"max":15,"step":0.5,"decimals":1,"unit":" milliards"}],"solution":[11.5],
	"hint":"Additionne les trois, retire les recouvrements deux à deux, puis rajoute la part commune aux trois.",
	"note":"C’est le principe d’inclusion-exclusion : la part commune aux trois a été comptée trois fois, puis retirée trois fois. Il faut la remettre une fois."},
{"code":"E72","level":34,"title":"Le modèle de l’univers","kind":"lot","art":17,
	"task":"Dernière expérience. Avec 20 de budget, choisis exactement trois installations, dont B ou D, pour le plus grand gain.",
	"items":["Installation A","Installation B","Installation C","Installation D","Installation E","Installation F"],"cost":[4,5,7,8,6,3],"gain":[9,12,17,18,14,5],"units":["coût","gain"],"rule":"budget","budget":20,"pick":3,"among":[1,3],
	"hint":"Le meilleur choix utilise tout le budget.",
	"note":"Un modèle de l’univers est toujours un choix : on garde ce qui compte et on laisse le reste. Le tien va du premier atome d’hydrogène aux amas de galaxies."},
]

static func column(key:String)->Array:
	return LIST.map(func(item): return item[key])

# Récompenses permanentes : deux expériences sur trois renforcent la collecte,
# la troisième le clic. Elles restent plus modestes que les dix-huit premières.
static func auto_rewards()->Array:
	var out:=[]
	for i in LIST.size(): out.append(0 if i%3==1 else 2+int(LIST[i].level/12))
	return out

static func click_rewards()->Array:
	var out:=[]
	for i in LIST.size(): out.append(1+int(LIST[i].level/6) if i%3==1 else 0)
	return out

static func knowledge()->Array:
	return LIST.map(func(item): return 3+int(item.level/6))

## --- Réponse vide, puis règles ---

static func dial_values(dial:Dictionary)->Array:
	if dial.has("values"): return dial.values
	var out:=[]
	for i in int(round((dial.max-dial.min)/float(dial.step)))+1: out.append(snappedf(dial.min+i*dial.step,.001))
	return out

static func blank(item:Dictionary)->Array:
	var out:=[]
	match item.kind:
		"choix": return [-1,-1]
		"ordre": return out
		"lier":
			out.resize(item.left.size())
			out.fill(-1)
		"bacs":
			out.resize(item.items.size())
			out.fill(-1)
		"lot":
			out.resize(item.items.size())
			out.fill(0)
		"reseau":
			out.resize(item.edges.size())
			out.fill(0)
		"reglage":
			for dial in item.dials: out.append(dial_values(dial)[0])
	return out

static func ready(item:Dictionary,answer:Array)->bool:
	match item.kind:
		"choix": return not answer.has(-1)
		"ordre": return answer.size()==item.items.size()
		"lier": return not answer.has(-1)
		"lot","reseau": return answer.any(func(v): return v>0)
		"bacs": return not answer.has(-1) if item.has("need") else answer.any(func(v): return v>=0)
	return true

static func total(weights:Array,answer:Array)->int:
	var sum:=0
	for i in answer.size(): sum+=int(weights[i])*int(answer[i])
	return sum

static func load_of(item:Dictionary,answer:Array,bin:int)->int:
	var sum:=0
	for i in answer.size():
		if answer[i]==bin: sum+=item.size[i]
	return sum

static func coverage(item:Dictionary,answer:Array)->Array:
	var seen:=[]
	seen.resize(item.parts.size())
	seen.fill(0)
	for i in answer.size():
		if answer[i]>0:
			for part in item.covers[i]: seen[part]+=1
	return seen

# Note d'une réponse : -INF si une contrainte n'est pas respectée, sinon la
# qualité à rendre maximale. Une réponse est juste quand sa note est la meilleure.
static func score(item:Dictionary,answer:Array)->float:
	match item.kind:
		"lot":
			match item.rule:
				"liste": return 1. if answer==item.list else -INF
				"budget":
					if total(item.cost,answer)>item.budget: return -INF
					if item.has("pick"):
						if answer.count(1)!=item.pick or not item.among.any(func(i): return answer[i]>0): return -INF
					return float(total(item.gain,answer))
				"besoin": return -INF if total(item.gain,answer)<item.need else -float(total(item.cost,answer))
				"exact": return -INF if total(item.gain,answer)!=item.need else -float(answer.count(1))
				"couverture": return -INF if coverage(item,answer).min()<item.need else -float(total(item.cost,answer))
		"bacs":
			if item.has("need"):
				if answer.has(-1): return -INF
				for bin in item.bins.size():
					if load_of(item,answer,bin)!=item.need[bin]: return -INF
				if item.has("together") and answer[item.together[0]]!=answer[item.together[1]]: return -INF
				return 1.
			var value:=0
			for bin in item.bins.size():
				if load_of(item,answer,bin)>item.cap[bin]: return -INF
			for i in answer.size():
				if answer[i]>=0: value+=item.value[i]
			return float(value)
		"reseau":
			match item.mode:
				"flux":
					var balance:=[]
					balance.resize(item.nodes.size())
					balance.fill(0)
					for i in answer.size():
						if answer[i]>item.edges[i][2]: return -INF
						balance[item.edges[i][0]]-=answer[i]
						balance[item.edges[i][1]]+=answer[i]
					for node in balance.size():
						if node!=item.from and node!=item.to and balance[node]!=0: return -INF
					return float(balance[item.to])
				"arbre":
					if answer.count(1)!=item.nodes.size()-1 or reached(item,answer,0).size()!=item.nodes.size(): return -INF
					return -float(network_cost(item,answer))
				"chemin":
					if not reached(item,answer,item.from).has(item.to): return -INF
					return -float(network_cost(item,answer))
	return -INF

static func network_cost(item:Dictionary,answer:Array)->int:
	var sum:=0
	for i in answer.size():
		if answer[i]>0: sum+=item.edges[i][2]
	return sum

static func reached(item:Dictionary,answer:Array,start:int)->Array:
	var found:=[start]
	var grown:=true
	while grown:
		grown=false
		for i in answer.size():
			if answer[i]<=0: continue
			var a:int=item.edges[i][0]
			var b:int=item.edges[i][1]
			if found.has(a)!=found.has(b):
				found.append(b if found.has(a) else a)
				grown=true
	return found

# Valeurs possibles de chaque case, pour parcourir toutes les réponses.
static func choices(item:Dictionary)->Array:
	var out:=[]
	match item.kind:
		"lot":
			for i in item.items.size(): out.append(range(int(item.get("limit",1))+1))
		"bacs":
			for i in item.items.size(): out.append(range(-1,item.bins.size()))
		"reseau":
			for edge in item.edges: out.append(range(edge[2]+1) if item.mode=="flux" else range(2))
	return out

static var best_scores:={}
static func best(item:Dictionary)->float:
	if best_scores.has(item.code): return best_scores[item.code]
	var top:=-INF
	var ranges:=choices(item)
	var answer:=ranges.map(func(values): return values[0])
	var at:=ranges.map(func(_v): return 0)
	while true:
		top=maxf(top,score(item,answer))
		var i:=0
		while i<at.size():
			at[i]+=1
			if at[i]<ranges[i].size(): break
			at[i]=0
			answer[i]=ranges[i][0]
			i+=1
		if i==at.size(): break
		answer[i]=ranges[i][at[i]]
	best_scores[item.code]=top
	return top

static func valid(item:Dictionary,answer:Array)->bool:
	match item.kind:
		"choix","lier": return answer==item.solution
		"ordre":
			if answer.size()!=item.items.size(): return false
			for i in range(1,answer.size()):
				if item.rank[answer[i]]<item.rank[answer[i-1]]: return false
			return true
		"reglage":
			for i in answer.size():
				if absf(float(answer[i])-float(item.solution[i]))>.0005: return false
			return true
	var value:=score(item,answer)
	return value>-INF and is_equal_approx(value,best(item))

# Une bonne réponse, pour les tests.
static func solve(item:Dictionary)->Array:
	match item.kind:
		"choix","lier","reglage": return item.solution.duplicate()
		"ordre":
			var order:=range(item.items.size())
			order.sort_custom(func(a,b): return item.rank[a]<item.rank[b])
			return order
	var ranges:=choices(item)
	var answer:=ranges.map(func(values): return values[0])
	var at:=ranges.map(func(_v): return 0)
	while not valid(item,answer):
		var i:=0
		while i<at.size():
			at[i]+=1
			if at[i]<ranges[i].size(): break
			at[i]=0
			answer[i]=ranges[i][0]
			i+=1
		if i==at.size(): return []
		answer[i]=ranges[i][at[i]]
	return answer

# Pourquoi ce n'est pas encore bon, sans donner la réponse.
static func advice(item:Dictionary,answer:Array)->String:
	if not ready(item,answer):
		return {"choix":"Réponds aux deux questions.","ordre":"Place toutes les étapes.","lier":"Relie chaque ligne.","bacs":"Tous les blocs doivent être placés." if item.has("need") else "Place au moins un bloc."}.get(item.kind,"Fais d’abord un choix.")
	# Sans dire laquelle : sinon, il suffirait d’essayer l’une puis l’autre.
	if item.kind=="choix": return "Au moins une des deux réponses ne va pas."
	if item.kind in ["lot","bacs","reseau"]:
		if score(item,answer)>-INF: return "Cette solution marche, mais il en existe une meilleure."
		if item.kind=="lot":
			match item.rule:
				"budget":
					if total(item.cost,answer)>item.budget: return "Le budget est dépassé."
					return "Il faut exactement %d installations, dont B ou D." % item.pick
				"besoin": return "Il manque encore %d." % (item.need-total(item.gain,answer))
				"exact": return "Le total fait %d, il faut %d." % [total(item.gain,answer),item.need]
				"couverture": return "Une composante n’est pas encore vue deux fois."
		if item.kind=="bacs":
			for bin in item.bins.size():
				if item.has("cap") and load_of(item,answer,bin)>item.cap[bin]: return "%s est en surcharge." % item.bins[bin]
			return "Les totaux ne tombent pas encore juste." if not item.has("together") or answer[item.together[0]]==answer[item.together[1]] else "Le métal doit rester seul dans un module."
		if item.kind=="reseau":
			if item.mode=="flux": return "Ce qui entre dans un nœud doit en ressortir."
			if item.mode=="arbre": return "Il faut cinq liens qui touchent les six nœuds, sans boucle."
			return "Le chemin n’atteint pas encore l’arrivée."
	return item.hint
