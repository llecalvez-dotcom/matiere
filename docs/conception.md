# MATIÈRE — Document de conception général (V0.3)

> Historique V0.3 de conception. Pour les règles jouables révisées dans Arche 0.3, voir le [guide du prototype](../game/README.md). La progression et le prestige sont désormais calculés à partir des objets lancés, les Big Bang sont facultatifs et les énigmes sont proposées par invitations.

MATIÈRE est le nom de travail d'un jeu incrémental scientifique solo destiné à Steam, sur Windows et macOS (Intel et Apple Silicon). Une particule initiale donne naissance à un univers observable complet. Le joueur optimise ses machines, construit des objets célestes, les lance dans l'univers, résout des énigmes et traverse des Big Bang successifs. Campagne de référence : 30 à 50 heures, soit environ 40 heures pour un parcours standard.

## Boucle principale et présentation visuelle

1. Cliquer pour obtenir de la matière puis acheter ses premières machines.
2. Fabriquer des éléments et des objets dans un atelier 3D minimaliste. Les machines s'affichent sous forme de volumes simples, avec des capacités, des connexions et une progression visibles.
3. Envoyer les objets en arrière-plan. Les premiers lancements sont individuellement animés; les grandes quantités utilisent des lots, une visualisation agrégée et des structures à différentes échelles.
4. Les créations donnent de nouvelles ressources par extraction, rayonnement récupéré ou exploitation de gaz. Les systèmes, galaxies et amas améliorent leur environnement local.
5. Explorer le laboratoire et résoudre des défis pour augmenter l'efficacité des technologies et obtenir des certifications permanentes.
6. Déclencher un Big Bang contre des points permanents lorsque le rendement ralentit, puis recommencer dans un nouvel univers plus puissant.

Style : 3D géométrique très simple, fond sombre, palette limitée, caméra libre avec dézoom progressif, animations fluides. L'atelier et l'univers sont observables sans cinématique imposée pendant l'activité. Le joueur positionne librement les principaux objets, les petits corps et les grandes populations sont placés automatiquement. Les actions sont disponibles avec souris et trackpad. Les labels de forme, signe, texte et contraste évitent de dépendre de la couleur seule.

Quatre espaces principaux : Construction, Production, Laboratoire et Univers; l'Atlas est accessible partout. Le HUD permanent indique matière brute/min, matière nette/min, énergie disponible/min, consommation, objets nouveaux/min, stade de campagne et pourcentage global (premier clic : 0,0000001 %). L'échelle scientifique actuelle et les objectifs individuels sont consultables à tout moment. Voir [l'équilibrage](equilibrage.md) pour les formules de l'interface et de l'économie.

## Ressources et économie

- Matière : crédits de production, fabrication, améliorations et collecte. La masse réelle des objets est une statistique scientifique distincte.
- Énergie : débit produit et récupéré, utilisé par les machines. Les étoiles, le chauffage de marée et géothermique, et l'accrétion alimentent des dispositifs de collecte.
- Connaissance : 162 K au total, répartis en neuf chapitres indépendants de 18 K chacun. Les points survivent aux Big Bang et déclenchent des facteurs de production du chapitre (×1,05 dès 2 K, ×1,15 dès 6 K, ×1,25 à 18 K). Les bonus du chapitre ne se cumulent pas avec ceux d'autres chapitres.
- Points de Big Bang : attribués selon la matière brute produite depuis le dernier redémarrage. Huit rangs permanents obligatoires de ×3 chacun (×6 561 au huitième), avec des branches facultatives de capacité de fabrication et de raffinage.

Le modèle économique de référence comporte 35 technologies regroupant les améliorations de machines et d'automatisation. Les coûts, formules de déblocage, limites de réseau et résultats sont [documentés ici](equilibrage.md). Les niveaux et les achats sont intégrés au premier prototype et seront testés en situation de jeu. Le modèle V0.3 fait évoluer les bonus d'énigmes pendant la campagne au lieu du coefficient fixe antérieur; ses résultats se trouvent dans [le bilan V0.3](simulation-v0.3.md).

### Structure des neuf univers

| Univers | Niveaux accessibles après reconstruction | Nouveau thème | Big Bang suivant |
|---:|---|---|---:|
| 1 | 0–4 | Particules, collecte et débris | 1 |
| 2 | 5–8 | Astéroïdes, comètes, satellites | 2 |
| 3 | 9–12 | Planètes, gravité et première étoile | 3 |
| 4 | 13–16 | Fusion, évolution solaire et systèmes | 4 |
| 5 | 17–20 | Étoiles à neutrons, trous noirs et accrétion | 5 |
| 6 | 21–24 | Nébuleuses, recyclage et amas stellaires | 6 |
| 7 | 25–28 | Production et assemblage galactiques | 7 |
| 8 | 29–32 | Amas de galaxies et toile cosmique | 8 |
| 9 | 33–35 | Reconstruction finale de l'univers observable | — |

Le modèle complet des prix et des rendements est également exporté dans `simulation/results/paliers_economie.csv`. Les niveaux précédents sont reconstruits à un rythme plus rapide après chaque Big Bang. La matière, l'énergie, les machines, les populations et les commandes de fabrication sont réinitialisées. Les découvertes, K, points non dépensés, rangs permanents et statistiques de record persistent. Le joueur peut attendre davantage pour augmenter ses points avant une remise à zéro, et voit une prévision de ses récompenses.

## Objectifs scientifiques de victoire

L'objectif s'appuie sur l'univers observable. Plusieurs quantités sont des estimations statistiques et d'autres sont des extrapolations propres au modèle du jeu. Les fiches scientifiques identifient ces statuts séparément, avec leurs sources et leur incertitude.

| Population / quantité | Cible | Statut |
|---|---:|---|
| Matière ordinaire | 10^80 nucléons équivalents | Ordre de grandeur cosmologique |
| Débris rocheux | 10^34 | Extrapolation du jeu |
| Astéroïdes | 10^28 | Extrapolation du système solaire |
| Comètes | 10^33 | Extrapolation du système solaire |
| Satellites naturels | 10^23 | Extrapolation du jeu |
| Planètes rocheuses | 6 × 10^21 | Modèle du jeu |
| Sous-Neptunes | 3 × 10^21 | Modèle du jeu |
| Planètes géantes | 10^21 | Modèle du jeu |
| Naines rouges | 7,3 × 10^21 | Répartition inspirée de la Voie lactée |
| Étoiles orangées | 1,3 × 10^21 | Répartition inspirée de la Voie lactée |
| Étoiles similaires au Soleil | 6 × 10^20 | Répartition inspirée de la Voie lactée |
| Autres étoiles | 8 × 10^20 | Modèle du jeu |
| Total étoiles actives | 10^22 | Estimation de référence |
| Naines blanches | 10^21 | Extrapolation du jeu |
| Étoiles à neutrons | 10^19 | Extrapolation du jeu |
| Trous noirs stellaires | 4 × 10^19 | Estimation de population stellaire |
| Nébuleuses planétaires | 10^15 | Extrapolation du jeu |
| Systèmes stellaires | 7 × 10^21 | Modèle du jeu |
| Galaxies | 2 × 10^12 | Estimation statistique de 2016 |
| Amas de galaxies | 10^9 | Modèle du jeu |

Sources de référence : [NASA – What is the Universe?](https://science.nasa.gov/exoplanets/what-is-the-universe/), [NASA – Asteroids](https://solarsystem.nasa.gov/asteroids-comets-and-meteors/asteroids/in-depth.amp), [NASA – Oort Cloud](https://science.nasa.gov/solar-system/oort-cloud/facts/), [Cassan et al. – fréquence des planètes](https://arxiv.org/abs/1202.0903), [NASA – population stellaire](https://science.nasa.gov/exoplanets/stars/), [Sicilia et al. – fonction de masse des trous noirs](https://arxiv.org/abs/2110.15607), [Conselice et al. – recensement des galaxies](https://arxiv.org/abs/1607.03909). Les simulations numériques utilisent des masses moyennes représentatives et des ratios de jeu documentés.

Les systèmes, galaxies et amas réutilisent les corps existants. Un corps est compté une seule fois dans sa classe et ses nucléons ne sont pas crédités une seconde fois s'il entre dans une structure supérieure. Les cibles des classes de variantes sont incluses dans leur total. Les compteurs de population utilisent des entiers arbitraires; les crédits et les masses utilisent une représentation compatible avec de grands exposants. Affichage scientifique et compteur exact sont proposés.

## Production des objets

La production individuelle et les coûts sont détaillés dans [l'équilibrage](equilibrage.md). Les débris, astéroïdes, comètes, satellites, planètes rocheuses et géantes gazeuses représentent des plates-formes d'extraction. Les étoiles, naines blanches, pulsars et trous noirs actifs alimentent la collecte d'énergie. Une nébuleuse représente une zone de collecte de gaz et de poussières. Les structures astronomiques améliorent la production des corps qui y appartiennent. Les rendements sont des valeurs de jeu, les phénomènes physiques sont décrits dans l'Atlas.

Variantes visuelles et scientifiques : astéroïdes carbonés, rocheux et métalliques; satellites rocheux, glacés et volcaniques (chauffage par les marées uniquement en cas de configuration adaptée); étoiles de divers types spectraux; galaxies spirales, elliptiques et irrégulières. Les variantes partagent la cible de leur grande catégorie, sauf classes expressément séparées dans le tableau des objectifs.

## Évolution stellaire

Les cycles visuels suivent des scénarios réalistes accélérés. Une naine rouge reste stable pendant la campagne (durée réelle très supérieure à l'âge actuel de l'univers pour les plus petites); une étoile solaire passe trois heures en phase stable de référence, puis cinq minutes en géante rouge avant éjection de ses couches externes et formation d'une naine blanche. Une étoile massive évolue environ 30 min puis deux minutes en supergéante; une étoile très massive environ dix minutes avant les étapes finales. L'issue dépend du type de progéniteur (supernova, étoile à neutrons ou trou noir; effondrement direct possible). Les horloges sont comprimées et distinctes du temps astronomique réel.

Récompenses de référence : géante rouge, énergie temporairement ×2; nébuleuse planétaire, matière éjectée (20 % du coût initial de référence); supernova, récupération (50 % du coût initial de l'étoile massive); résidus compacts, nouvelles sources et découvertes. Les phases finales enrichissent la matière, et la formation d'un remplacement est incluse dans l'économie accélérée du programme. Une évolution naturelle n'abaisse jamais le débit disponible au joueur et la population active n'est pas diminuée par le remplacement automatique. Les destructions volontaires, l'état des machines et les Big Bang restent des actions de gestion distinctes. Les énigmes stellaires n'interrompent pas les cycles physiques du jeu.

Sources : [NASA – Star Types](https://science.nasa.gov/universe/stars/types/), [NASA – Star Lifecycle](https://science.nasa.gov/mission/webb/star-lifecycle/), [NASA – Stars in an Exoplanet World](https://science.nasa.gov/exoplanets/stars/).

## Laboratoire et absence

Le jeu comporte 72 énigmes fixes, 9 protocoles obligatoires, 63 énigmes facultatives et neuf générateurs hors ligne. Les problèmes de campagne ont une solution de référence décrite, un niveau de difficulté, un moment de déblocage et une récompense en connaissances; ils n'ont pas de chronomètre. Un protocole obligatoire ouvre le dernier module de chaque chapitre. La production automatique continue, un joueur peut revoir les problèmes et aucun échec de campagne ne retire des ressources. Voir [le catalogue](enigmes.md) et [ses données JSON](../design/puzzles.json).

La progression hors ligne est limitée à 5 % pendant quatre heures cumulées au maximum. Le joueur doit résoudre un défi difficile dans les 30 secondes et en une seule tentative pour débloquer le stock scellé (100 % si réussi ou 0 % si échoué). Voir [les règles détaillées](enigmes-hors-ligne.md). Le stock hors ligne n'est pas compté dans les durées des simulations; l'interface affiche les quantités avant le défi.

## Atlas scientifique et final

Chaque première création d'une catégorie ou variante, chaque technologie de découverte et chaque nouveau phénomène physique affiche une notification avec une fiche accessible immédiatement. Une fiche est écrite en français et anglais et contient un modèle 3D, un récit court, les caractéristiques physiques réelles, un exemple reconnu et les sources. Les découvertes sont persistantes. Les fabrications identiques suivantes donnent accès à la même fiche sans interruption répétitive. Le contenu scientifique est indépendant des récompenses économiques; il reste accessible si une énigme n'est pas résolue.

23 objets emblématiques sont exigés dans la dernière reconstruction : Terre, Mars, Jupiter, Saturne; Lune, Titan, Europe, Io; comètes de Halley et Hale-Bopp; Vesta et Bennu; Soleil, Sirius A et Bételgeuse; Sirius B et le pulsar du Crabe; Sagittarius A* et M87*; nébuleuse du Crabe et piliers de la Création; Voie lactée et Andromède. Ils font partie de leur population ou de leur structure respective. Un trou noir supermassif emblématique est distinct de la cible des trous noirs stellaires.

La victoire exige huit Big Bang au minimum, les 19 cibles numériques du modèle économique final, les neuf protocoles de recherche qui donnent accès aux technologies et les 23 objets emblématiques dans l'univers final. La cinématique commence dans l'espace de fabrication, visite les objets de la reconstruction et raconte leur histoire scientifique avant le dézoom vers les systèmes stellaires, la Voie lactée, les galaxies, les amas et la toile cosmique. Le joueur peut continuer à explorer sa création, retrouver les objets de l'Atlas et relancer ce voyage après la conclusion.

## Développement et distribution

- Moteur prévu : Godot 4, projet 3D natif, architecture séparant simulation économique, sauvegarde, rendu agrégé, laboratoire, Atlas, HUD et intégrations Steam. Le choix technique reste à valider par un prototype portable.
- Plateformes cibles : Windows 64 bits, macOS Apple Silicon et Intel via Steam; clavier, souris et trackpad. Prévoir localisation français/anglais, sauvegarde locale atomique et Steam Cloud, succès et plein écran/fenêtré. [Steamworks – Platforms](https://partner.steamgames.com/doc/store/application/platforms).
- La campagne et son économie sont simulées, mais le jeu, ses contrôles, ses puzzles visuels, son Atlas et son rendu ne sont pas encore implémentés. La publication Steam n'est envisagée qu'après développement, tests Mac/Windows, équilibrage humain et préparation de la distribution.
