# Données de campagne 0.33 — référence de lecture

Tableaux extraits des constantes GDScript. Après toute modification d'équilibrage, le code demeure la référence. Les quotas sont des objectifs du jeu et des extrapolations cosmologiques ; ils ne constituent pas un recensement scientifique exact. Repères et sources : [sources.md](sources.md).

## Familles et prérequis

| ID | Famille | Quota cumulé | Niveau minimal | Lancements famille précédente | Coût matière | Durée de base (s) | Manuels avant automate |
|---:|---|---:|---:|---:|---:|---:|---:|
| 0 | Débris | 10^34 | 1 | 0 | 275 | 12 | 10 |
| 1 | Astéroïde | 10^28 | 3 | 10 | 60000 | 62 | 5 |
| 2 | Comète | 10^33 | 5 | 3 | 1e+06 | 95 | 4 |
| 3 | Satellite naturel | 10^23 | 6 | 3 | 1e+08 | 130 | 3 |
| 4 | Planète rocheuse | 6000000000000000000000 | 8 | 3 | 1e+10 | 180 | 3 |
| 5 | Sous-Neptune | 3000000000000000000000 | 9 | 2 | 5e+10 | 205 | 3 |
| 6 | Géante gazeuse | 10^21 | 10 | 2 | 1e+11 | 240 | 3 |
| 7 | Naine rouge | 7300000000000000000000 | 11 | 2 | 1e+12 | 270 | 3 |
| 8 | Étoile orangée | 1300000000000000000000 | 12 | 2 | 5e+14 | 300 | 3 |
| 9 | Étoile solaire | 600000000000000000000 | 13 | 2 | 1e+15 | 330 | 3 |
| 10 | Étoile massive | 800000000000000000000 | 14 | 2 | 1e+16 | 360 | 3 |
| 11 | Naine blanche | 10^21 | 15 | 2 | 2e+16 | 390 | 3 |
| 12 | Étoile à neutrons | 10^19 | 18 | 2 | 1e+17 | 450 | 3 |
| 13 | Trou noir stellaire | 40000000000000000000 | 19 | 2 | 1e+18 | 510 | 3 |
| 14 | Nébuleuse planétaire | 10^15 | 21 | 2 | 1e+20 | 570 | 3 |
| 15 | Système stellaire | 7000000000000000000000 | 23 | 2 | 1e+17 | 630 | 3 |
| 16 | Galaxie | 2000000000000 | 28 | 2 | 1e+25 | 690 | 3 |
| 17 | Amas de galaxies | 10^9 | 31 | 2 | 1e+28 | 810 | 3 |

Fabrication manuelle : lots de 1, 3, 10, 50 ou maximum. Un lot fixe exige toute la matière nécessaire ; il ne se réduit que s'il reste moins d'objets à produire. Le maximum vaut 10^(niveau − 1), avec un minimum de 50 ; les automates gardent la limite sans ce minimum.

Depuis la barre du bas : débris, astéroïde, comète et satellite seulement, par 1 ou 3 (`POCKET_KINDS`, `POCKET_LOTS`), aux mêmes coûts et durées qu'à la Fonderie. « Vider le filtre » donne 5 secondes de production, au plus une fois par minute (`PURGE_SECONDS`, `PURGE_DELAY`), soit au mieux 8 % de collecte en plus.

La durée réelle utilise en plus les niveaux supplémentaires, le facteur de lot, le facteur global 0,45 et les rangs de prestige. Les plans et constructions au laboratoire/Fonderie restent des prérequis supplémentaires. Chaque famille vaut 10^ID unités pondérées par lancement. Voir `economy.construction_duration`, `available` et `main.laboratory_options`.

## Énigmes effectivement implémentées

| ID | Expérience | Niveau minimal | Clic de base | Collecte (%) |
|---:|---|---:|---:|---:|
| 0 | L’atome minimal | 0 | +0 | +5 |
| 1 | Deux noyaux, même élément | 1 | +1 | +0 |
| 2 | Les pièces de l’eau | 1 | +0 | +15 |
| 3 | Neutralité | 2 | +2 | +0 |
| 4 | La chaîne de condensation | 2 | +0 | +15 |
| 5 | Bilan de réaction | 2 | +3 | +0 |
| 6 | Protocole des débris | 3 | +0 | +25 |
| 7 | Chaîne parallèle | 3 | +0 | +30 |
| 8 | Les orbites | 5 | +4 | +0 |
| 9 | La lumière des étoiles | 8 | +0 | +25 |
| 10 | Un photon en voyage | 11 | +5 | +0 |
| 11 | Le destin du Soleil | 13 | +0 | +30 |
| 12 | Densité extrême | 16 | +6 | +0 |
| 13 | Le combustible de la fusion | 18 | +0 | +35 |
| 14 | L’effondrement massif | 21 | +7 | +0 |
| 15 | Horizon des événements | 24 | +0 | +40 |
| 16 | Décalage spectral | 28 | +8 | +0 |
| 17 | Cartographie cosmique | 32 | +0 | +50 |

Les 64 suivantes (`game/experiments.gd`) se jouent à la souris. Leur ordre d'arrivée suit le niveau.

| ID | Expérience | Façon de jouer | Niveau minimal | Clic de base | Collecte (%) |
|---:|---|---|---:|---:|---:|
| 18 | Trois familles minérales | Relier | 4 | +0 | +2 |
| 19 | La glace qui s’échappe | Ranger | 4 | +1 | +0 |
| 20 | Tri par densité | Composer | 5 | +0 | +2 |
| 21 | Le chemin de minerai | Tracer un réseau | 5 | +0 | +2 |
| 22 | Recycler sans gaspiller | Trier | 5 | +1 | +0 |
| 23 | Crêtes et courants | Choisir | 6 | +0 | +2 |
| 24 | Le transport minéral | Tracer un réseau | 7 | +0 | +2 |
| 25 | Extraction sous budget | Composer | 7 | +2 | +0 |
| 26 | La plus dense | Choisir | 8 | +0 | +2 |
| 27 | Une lune en mouvement | Choisir | 8 | +0 | +2 |
| 28 | Loi du carré inverse | Régler | 9 | +2 | +0 |
| 29 | Le bon équilibre orbital | Choisir | 9 | +0 | +2 |
| 30 | Le satellite et la Lune | Régler | 9 | +0 | +2 |
| 31 | Transit d’une planète | Choisir | 10 | +2 | +0 |
| 32 | Système stable de démonstration | Relier | 11 | +0 | +2 |
| 33 | Résonance 2:1 | Régler | 11 | +0 | +2 |
| 34 | Couleur et température | Relier | 12 | +3 | +0 |
| 35 | Fusion du Soleil | Choisir | 12 | +0 | +3 |
| 36 | L’empreinte d’un gaz | Choisir | 13 | +0 | +3 |
| 37 | Le réseau des panneaux | Trier | 13 | +3 | +0 |
| 38 | En équilibre | Choisir | 13 | +0 | +3 |
| 39 | Cycle du Soleil | Relier | 14 | +0 | +3 |
| 40 | Le système double | Régler | 15 | +3 | +0 |
| 41 | Énergie distribuée | Trier | 15 | +0 | +3 |
| 42 | Après le Soleil | Choisir | 16 | +0 | +3 |
| 43 | Une impulsion régulière | Choisir | 16 | +3 | +0 |
| 44 | Résidus d’étoiles | Relier | 17 | +0 | +3 |
| 45 | Le disque chauffé | Ranger | 17 | +0 | +3 |
| 46 | La masse qui manque | Régler | 17 | +3 | +0 |
| 47 | Le pulsar double | Régler | 18 | +0 | +3 |
| 48 | Aucun déficit d’énergie | Composer | 19 | +0 | +3 |
| 49 | Le noyau invisible | Relier | 19 | +4 | +0 |
| 50 | La naissance d’une étoile | Ranger | 20 | +0 | +3 |
| 51 | Absorption ou émission | Choisir | 20 | +0 | +3 |
| 52 | Réservoirs de gaz | Composer | 21 | +4 | +0 |
| 53 | Filaments de transit | Tracer un réseau | 21 | +0 | +3 |
| 54 | Empreinte moléculaire | Composer | 21 | +0 | +3 |
| 55 | Formation d’un amas | Ranger | 22 | +4 | +0 |
| 56 | Recycler les couches perdues | Composer | 23 | +0 | +3 |
| 57 | Spectre décalé | Régler | 23 | +0 | +3 |
| 58 | Le centre de masse | Régler | 24 | +5 | +0 |
| 59 | Types de galaxies | Relier | 24 | +0 | +4 |
| 60 | Luminosité apparente | Choisir | 25 | +0 | +4 |
| 61 | L’atelier à quatre branches | Trier | 25 | +5 | +0 |
| 62 | Masse totale d’un disque | Régler | 25 | +0 | +4 |
| 63 | Courbe de rotation | Régler | 26 | +0 | +4 |
| 64 | Assembler la spirale | Trier | 27 | +5 | +0 |
| 65 | Observer une galaxie | Composer | 27 | +0 | +4 |
| 66 | Les masses du groupe | Choisir | 28 | +0 | +4 |
| 67 | Les voisins les plus visibles | Ranger | 28 | +5 | +0 |
| 68 | Cartographie d’un filament | Tracer un réseau | 29 | +0 | +4 |
| 69 | Décalages des galaxies | Régler | 29 | +0 | +4 |
| 70 | Le réseau d’amas | Trier | 29 | +5 | +0 |
| 71 | Lentille gravitationnelle | Relier | 30 | +0 | +4 |
| 72 | Réseau des superstructures | Composer | 31 | +0 | +4 |
| 73 | Reconstituer la toile | Tracer un réseau | 31 | +6 | +0 |
| 74 | Matière ordinaire répartie | Régler | 32 | +0 | +4 |
| 75 | Lire la puissance de dix | Ranger | 32 | +0 | +4 |
| 76 | Construire sans double comptage | Régler | 33 | +6 | +0 |
| 77 | Le temps de la lumière | Ranger | 33 | +0 | +4 |
| 78 | Expansion simplifiée | Régler | 33 | +0 | +4 |
| 79 | La dernière récolte | Trier | 34 | +6 | +0 |
| 80 | Le dernier registre | Régler | 34 | +0 | +4 |
| 81 | Le modèle de l’univers | Composer | 34 | +0 | +4 |

Le niveau minimal n'est qu'une condition d'éligibilité. La première énigme est imposée, les autres attendent le calendrier d'invitations (480 s puis 900 s). Une énigme reportée revient une invitation sur deux. Les 18 premières sont dans `game/research.gd`, les autres dans `game/experiments.gd`. Le catalogue historique est dans `design/puzzles.json`.

## Échelons et natures d'univers

Un échelon par chiffre du nombre d'astres d'une famille présents dans l'univers : 1, 10, 100… (`rungs`, 397 en tout). Chacun donne +1 % à un métier (`CRAFTS`, `RUNG`, `craft` dans `economy.gd`). Rien n'est enregistré : tout se relit dans `bodies`. Un Big Bang les remet donc à zéro.

| Familles | Métier | Effet |
|---|---|---|
| 0 à 3 : débris, astéroïde, comète, satellite | Collecte | Production |
| 4 à 6 : planètes | Plans moins chers | Laboratoire, Fonderie, Automates |
| 7 à 10 : étoiles | Clics | Récolte à la main |
| 11 à 13 : naine blanche, étoile à neutrons, trou noir | Fabrication | Fonderie et automates |
| 14 à 17 : nébuleuse, système, galaxie, amas | Tous les échelons | Multiplie l'effet des quatre autres |

À partir du deuxième Big Bang, le joueur choisit la nature de son univers parmi trois, tirées au sort parmi cinq (`LAWS`, `law_offer`) : elle double les échelons d'un métier pour ce cycle. Pour que les choix se valent, un univers qui double un autre métier que la collecte ajoute dix échelons de collecte, plus ceux du métier doublé × 2, 2, 3 ou 4 (`LAW_FEEDS`).

## Maturité et fins de vie

| Règle | Valeur | Constante |
|---|---|---|
| Maturité de l'univers | × 1,09 par point de Big Bang en attente au-delà de 20 | `MATURITY`, `MATURE_FROM` (`economy.gd`) |
| Supernova | 5 s de production, au plus une fois par minute | `process_stellar_events` (`main.gd`) |
| Rencontre étudiée | Selon la famille : 30 s de production (roches), études en cours terminées (planètes), clics × 10 pendant 30 s, décomptées dès la première récolte (étoiles), automates × 5 pendant 60 s (résidus), production × 2 pendant 30 s (structures) ; les durées s'ajoutent (`BOONS`) ; une toutes les 130 à 230 s | `REWARD`, `WAIT` (`passages.gd`) |
| Rencontre dangereuse | Toutes les 1 800 à 5 400 s de jeu ; 46 s pour réagir | `INTERVAL`, `WARNING` (`threats.gd`) |
| Danger esquivé ou détruit | 45 s de production, 60 au minimum | `REWARDS` (`threats.gd`) |
| Fissure | −12 % de production, trois au plus ; quatre clics pour la réparer, 15 s de production gagnées | `hull` (`economy.gd`), `MENDS`, `REWARDS` |
| Défi du moment validé | 6 à 40 s de production, 20 au minimum ; 45 s avant le suivant | `TYPES`, `PAUSE` (`missions.gd`) |
| Récolte au clic | Valeur de base des expériences, plus 0,75 % d'une seconde de production (+1 % par matière gagnée aux expériences) ; branche « Clics » et « Main sûre » multiplient le tout | `HAND`, `click_amount` (`economy.gd`) |
| Grands paliers du Collecteur | À partir du niveau 9, prix du tableau `PRICES` multiplié par 3,4 au niveau 8, jusqu'à 9 au niveau 30 (`HIGH_PRICE`), pour compenser les échelons ; un palier déjà commencé dans une ancienne partie garde son prix. Dès le niveau 4, le joueur verse la matière qu'il veut, quand il veut (`collector_paid`, sauvegardé). La production monte avec la part versée, jusqu'à +45 % juste avant le niveau suivant. Verser en plusieurs fois ou d'un coup coûte pareil. Avant le niveau 4, le niveau se paie d'un coup. Le bandeau propose de verser à partir de 150 s de production en réserve. L'étude du plan coûte environ 150 s de production, 15 % du prix au plus. Le versement s'efface au Big Bang | `POUR_FROM`, `POUR_TIME`, `LEVEL_GAIN`, `collector_pour`, `collector_share` (`economy.gd`) |
| Réglage du Collecteur (tâche de bord) | Si un niveau est en cours, la récompense est doublée (80 s de production) et va dans sa jauge, sans jamais le finir | `collector_gift` (`economy.gd`), `finish` (`duties.gd`) |
| Durées annoncées | Production moins la dépense mesurée des automates, lissée sur 30 s | `drain`, `net_income` (`economy.gd`) |
| Assemblage à la main | 180 s au plus, quel que soit l'objet | `MANUAL_MAX` (`economy.gd`) |
| Mort des étoiles | Une étoile massive laisse au bout de 7 min un trou noir (une fois sur trois) ou une étoile à neutrons ; une étoile solaire, une naine blanche au bout de 90 min. Ces astres comptent aussitôt, jusqu'à la moitié de l'objectif de leur famille ; le premier lancement à la main garde sa carte (`handmade`) | `LIVES`, `advance_births` (`economy.gd`) |
| Tâche de bord | 40 s de production ; la suivante 140 à 230 s après la fin de la précédente ; s'efface après 200 s sans un geste | `REWARD`, `WAIT`, `PATIENCE` (`duties.gd`) |
| Stock hors ligne | 5 % de la production, quatre heures au plus, à partir de cinq minutes d'absence ; un meilleur stock remplace celui qui attendait | `OFFLINE_FROM`, `load_game` (`economy.gd`) |
| Rythme général | Production × 12, durées de fabrication × 0,25 ; 5 s au moins à la main | `YIELD`, `WORK`, `SHOW_TIME` (`economy.gd`) |
| Étude au laboratoire | 6 à 57 s pour le Collecteur, 10 à 61 s pour la Fonderie, 8 à 46 s pour un automate, 8 à 70 s pour le reste ; deux cadres | `study_time`, `LAW_TIME`, `STUDY_BAYS` (`economy.gd`) |
| Première fin de vie de chaque sorte | 20 s de production et une page d'Atlas | `reveal` (`main.gd`) |

## Carnet de défis

29 défis au long cours, un à quatre paliers chacun. Le palier 1 donne 1 insigne, le palier 2 en donne 2, et ainsi de suite ; la victoire en donne 5. Seuils et chapitres : `LIST` dans `challenges.gd`.

| Avantage | Effet par rang | Coût des rangs |
|---|---|---|
| Main sûre | Récolte au clic +20 % | 1, 2, 4, 6, 8 |
| Méthode | Études 15 % plus rapides | 2, 4, 6, 8, 10 |
| Atelier rodé | Fabrication 8 % plus rapide | 2, 4, 6, 8, 10 |
| Convoi | Automates 8 % plus rapides | 2, 4, 6, 8, 10 |
| Bon accueil | Matière des rencontres +40 % | 2, 5, 8 |
| Radar | Rencontres 15 % plus fréquentes | 4, 9 |
| Grand filtre | Filtre vidé : +5 s de production | 2, 4, 7 |
| Établi de poche | Lots de 10 depuis la barre | 5 |
| Nouveau cadre | Un cadre d'étude de plus | 6 |
| Blindage | Fissure à −8 %, puis −5 % | 3, 8 |

Les avantages survivent au Big Bang.

## Durées simulées

| Big Bang | Profil | Durée | Plus longue attente entre deux actions payables |
|---:|---|---:|---:|
| 8 | Typique (1 clic/s, un quart du temps perdu) | 19,9 h | 3 min 45 |
| 8 | Assidu (3 clics/s) | 15,1 h | 3 min |
| 8 | Manuel, sans automates ni améliorations de clic | 22,0 h | 3 min |
| 4 | Typique | 19,1 h | 3 min 45 |
| 0 | Typique | 39,8 h | 3 min 45 |

Chaque Big Bang repart de zéro, plans compris. Obtenues avec `tests/pacing_full.gd`, qui compte 14 % de production en plus pour le carnet, les rencontres et les tâches de bord (25 % pour le profil assidu, 13 % pour le manuel). Les avantages du carnet arrivent peu à peu (14 h pour tous les avoir en jouant assidûment, 26 h sinon). Les dangers ne sont pas simulés. Le joueur simulé ne se trompe pas : une vraie partie sera plus longue.

Avant la 0.27, le profil typique à huit Big Bang passait 9,8 h sur 19,5 h dans 88 attentes de plus de cinq minutes. Ces attentes ne comptent que les actions payables : dans l'Arche, une tâche de bord ou une rencontre se présente en moins de quatre minutes (`tests/duties.gd`, trois heures simulées sans rien toucher).