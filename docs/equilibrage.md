# MATIÈRE — Équilibrage économique V0.2

Document de conception du prototype, simulation effectuée le 19 décembre 2026. Cible Steam Windows et macOS. Toutes les valeurs économiques sont des choix de conception testables. Les cibles des populations célestes reprennent le modèle scientifique établi précédemment, avec ses extrapolations.

## Résultats de la simulation

| Profil | 5 s/pas | 10 s/pas (référence) | 20 s/pas | Victoire |
|---|---:|---:|---:|---|
| Optimisé | 30,14 h | 30,29 h | 30,51 h | 8 Big Bang, 100 % |
| Standard | 39,69 h | 39,84 h | 40,14 h | 8 Big Bang, 100 % |
| Contemplatif | 48,4 h | 48,55 h | 48,78 h | 8 Big Bang, 100 % |

Les neuf simulations terminent entre 30 et 50 heures, avec l’ensemble des quantités cibles, 23 entrées emblématiques et les huit Big Bang. La simulation ne crédite aucune production hors ligne. Les résultats décrivent des stratégies déterministes de référence, pas des mesures de joueurs réels.

### Stratégies évaluées

| Profil | Activité (rendement effectif) | Bonus des énigmes à partir du niveau 2 | Part du revenu réservée aux investissements | Capacité de raffinage de départ |
|---|---:|---:|---:|---:|
| Optimisé | ×1,2 | ×1,25 | 90 % | 35 % |
| Standard | ×1 | ×1,15 | 85 % | 25 % |
| Contemplatif | ×0,92 | ×1,05 | 82 % | 20 % |

Le reste du revenu alimente une enveloppe cumulative de fabrication. Les bonus d’énigmes représentent une moyenne obtenue en jeu. Les trois profils achètent les 35 technologies en ordre, construisent progressivement les familles accessibles, privilégient les nouvelles découvertes et les sources de matière/énergie, puis complètent tous les objectifs scientifiques dans le dernier univers. Ils achètent les deux améliorations permanentes facultatives si leurs points le permettent.

## Coûts et paliers de production

Le niveau 0 fournit une unité de matière par clic. Le modèle prend un clic par seconde comme activité de base. Le premier collecteur coûte 50 et ajoute une unité par seconde. Les paliers suivants représentent des ensembles de machines, de recherches et de capacités de fabrication. L’économie V0.2 retient ces 35 achats structurants pour éviter de superposer les multiplicateurs de l’ancienne ébauche et de ce nouvel équilibrage.

### Formules

- Production industrielle de base R(0) = 1 matière/s.
- R(k) = 2 × 10^(0,95 × (k − 1)) pour k ≥ 1.
- Chaque achat après le premier multiplie R par 10^0,95, soit environ 8,9125.
- Coût du passage du niveau k à k+1 = R(k) × T(k) × 3^⌊k/4⌋.
- T(k) vaut 50, 730, 2 750 et 2 750 pour k = 0 à 3. Pour k = 4 à 15, T vaut 2 770. Pour k = 16 à 34, T vaut 2 860.
- Le multiplicateur permanent de production industrielle est 3^b, où b est le nombre de Big Bang validés.
- Les taux affichés sont ceux du modèle de base avant les bonus d’activité, de recherche, les limitations énergétiques et le revenu céleste.

| Niveau obtenu | Amélioration | Prix en matière | Production de base /s | Big Bang minimum |
|---:|---|---:|---:|---:|
| 1 | Collecteur initial | 50 | 2 | 0 |
| 2 | Condensation | 1 460 | 17,83 | 0 |
| 3 | Extraction rocheuse | 49 018,8 | 158,87 | 0 |
| 4 | Réseau de collecteurs | 436 880,53 | 1 415,89 | 0 |
| 5 | Collecte cométaire | 1,18 × 10^7 | 12 619,15 | 1 |
| 6 | Extraction lunaire | 1,05 × 10^8 | 112 468,27 | 1 |
| 7 | Raffinage minéral | 9,35 × 10^8 | 1,00 × 10^6 | 1 |
| 8 | Industrie planétaire | 8,33 × 10^9 | 8,93 × 10^6 | 1 |
| 9 | Compression atmosphérique | 2,23 × 10^11 | 7,96 × 10^7 | 2 |
| 10 | Programme de fusion | 1,98 × 10^12 | 7,10 × 10^8 | 2 |
| 11 | Réplicateurs stellaires | 1,77 × 10^13 | 6,32 × 10^9 | 2 |
| 12 | Collecte radiative | 1,58 × 10^14 | 5,64 × 10^10 | 2 |
| 13 | Ingénierie solaire | 4,22 × 10^15 | 5,02 × 10^11 | 3 |
| 14 | Séries stellaires | 3,76 × 10^16 | 4,48 × 10^12 | 3 |
| 15 | Évolution stellaire | 3,35 × 10^17 | 3,99 × 10^13 | 3 |
| 16 | Assemblage des systèmes | 2,98 × 10^18 | 3,56 × 10^14 | 3 |
| 17 | Fabrication en cohortes | 8,24 × 10^19 | 3,17 × 10^15 | 4 |
| 18 | Formation des résidus compacts | 7,34 × 10^20 | 2,83 × 10^16 | 4 |
| 19 | Accrétion contrôlée | 6,54 × 10^21 | 2,52 × 10^17 | 4 |
| 20 | Recyclage stellaire | 5,83 × 10^22 | 2,24 × 10^18 | 4 |
| 21 | Collecte des nébuleuses | 1,56 × 10^24 | 2,00 × 10^19 | 5 |
| 22 | Chaînes interstellaires | 1,39 × 10^25 | 1,78 × 10^20 | 5 |
| 23 | Automatisation interstellaire | 1,24 × 10^26 | 1,59 × 10^21 | 5 |
| 24 | Production des amas stellaires | 1,10 × 10^27 | 1,42 × 10^22 | 5 |
| 25 | Réplicateurs intergalactiques | 2,95 × 10^28 | 1,26 × 10^23 | 6 |
| 26 | Fabrication massive | 2,63 × 10^29 | 1,12 × 10^24 | 6 |
| 27 | Réseau de transfert | 2,34 × 10^30 | 1,00 × 10^25 | 6 |
| 28 | Assemblage des galaxies | 2,09 × 10^31 | 8,93 × 10^25 | 6 |
| 29 | Raffinage galactique | 5,59 × 10^32 | 7,96 × 10^26 | 7 |
| 30 | Colonies de fabrication | 4,98 × 10^33 | 7,10 × 10^27 | 7 |
| 31 | Assemblage des amas | 4,44 × 10^34 | 6,32 × 10^28 | 7 |
| 32 | Générateurs cosmiques | 3,96 × 10^35 | 5,64 × 10^29 | 7 |
| 33 | Collecte du gaz diffus | 1,06 × 10^37 | 5,02 × 10^30 | 8 |
| 34 | Construction universelle | 9,43 × 10^37 | 4,48 × 10^31 | 8 |
| 35 | Synthèse de l’univers | 8,40 × 10^38 | 3,99 × 10^32 | 8 |

Le programme de fusion (niveau 10) inclut une première naine rouge, dont la formation prend 120 s. Les autres exemplaires s’achètent au tarif de leur catégorie. Ce prix de lancement est intégré au programme de fusion, ce qui facilite la première découverte sans rendre les étoiles suivantes gratuites.

### Fabrication et ressources

- Emplacements parallèles de fabrication au niveau k = max(1, ⌊10^(1,05 × max(0,k−1)) × min(10,3^b) × 1,20^rang atelier⌋). Le code arrondit d’abord le nombre de base puis applique le bonus d’atelier.
- Vitesse de fabrication = 1,25^min(20,k), soit jusqu’à ×86,74. Durée d’une commande = durée initiale / vitesse, avec une place occupée par objet jusqu’à sa création. Le premier exemplaire inclus dans le programme de fusion conserve sa durée normale.
- La matière céleste est traitée par des installations de raffinage. Le revenu utilisable est le minimum entre le rendement céleste et la capacité de raffinage (rendement industriel × capacité de départ du profil × 1,05^rang raffinage).
- À partir du niveau 4, la consommation énergétique vaut 1 % du rendement industriel potentiel en unités d’énergie/s. Les installations intégrées aux niveaux fournissent 80 % du besoin. Les objets couvrent le reste. Le rendement industriel est proportionnel à l’énergie disponible jusqu’à 100 %.
- L’accrétion d’un trou noir consomme au maximum 10^9 crédits de matière/s par objet et restitue 1 000 unités d’énergie par crédit. Elle ne s’active que pour satisfaire une demande restante, et ne peut prélever plus de 3 % du rendement industriel.
- Les structures multiplient localement le rendement des objets. À l’échelle agrégée, le modèle utilise les facteurs (1+0,2 × part des systèmes), (1+part des galaxies), (1+4 × part des amas). Les parts sont mesurées par rapport à leur cible finale.
- La construction d’un objet ne crée un revenu qu’à son achèvement. Les chronomètres et les capacités sont résolus par cohortes dans le modèle numérique.

| Objet | Prix (matière) | Temps initial | Matière /s | Énergie /s | Débloqué au niveau |
|---|---:|---:|---:|---:|---:|
| Débris | 1 000 | 2 s | 2 | 0 | 1 |
| Astéroïdes | 100 000 | 10 s | 250 | 0 | 3 |
| Comètes | 1,00 × 10^6 | 15 s | 1 500 | 0 | 5 |
| Satellites | 1,00 × 10^8 | 30 s | 100 000 | 0 | 6 |
| Planètes rocheuses | 1,00 × 10^10 | 60 s | 2,00 × 10^7 | 100 000 | 8 |
| Sous-Neptunes | 5,00 × 10^10 | 60 s | 1,00 × 10^8 | 500 000 | 9 |
| Planètes géantes | 1,00 × 10^11 | 90 s | 2,00 × 10^8 | 1,00 × 10^6 | 10 |
| Naines rouges | 1,00 × 10^12 | 120 s | 0 | 1,00 × 10^8 | 10 |
| Étoiles orangées | 5,00 × 10^14 | 120 s | 0 | 2,00 × 10^9 | 12 |
| Étoiles solaires | 1,00 × 10^15 | 120 s | 0 | 1,00 × 10^10 | 13 |
| Autres étoiles | 1,00 × 10^16 | 120 s | 0 | 1,00 × 10^11 | 14 |
| Naines blanches | 1,00 × 10^15 | 10 800 s | 0 | 1,00 × 10^8 | 15 |
| Étoiles à neutrons | 1,00 × 10^17 | 1 800 s | 0 | 1,00 × 10^11 | 18 |
| Trous noirs stellaires | 1,00 × 10^18 | 1 800 s | 0 | 0 à 10^12 (accrétion) | 19 |
| Nébuleuses planétaires | 1,00 × 10^20 | 300 s | 1,00 × 10^11 | 0 | 21 |

Les coûts des résidus stellaires budgètent la formation puis l’évolution de leur progéniteur et le renouvellement des étoiles. La naine blanche rend 2 × 10^14 crédits par cycle achevé. Les étoiles à neutrons et trous noirs rendent 5 × 10^15 crédits (50 % du prix de référence d’une étoile massive). Les récompenses d’évolution sont créditées sans baisse de la population active. Dans les premières générations, un programme de résidu nécessite la découverte dans l’univers actuel d’un type stellaire progéniteur. Les autres bonus de phases représentatives (géante rouge, variations de luminosité) seront détaillés dans le prototype d’évolution.

### Reconstruction cosmologique finale

À partir du niveau 35, le joueur répartit sa matière entre les quantités d’objets restantes et le gaz diffus. Un crédit alloué au gaz diffus représente 10^40 nucléons équivalents dans la simulation. Les nucléons déjà compris dans les corps construits sont ajoutés selon leur masse moyenne représentative. Il n’y a pas de double comptage avec un coût supplémentaire d’assemblage de ces mêmes nucléons. La masse totale à reconstituer atteint ainsi 10^80 nucléons équivalents. Les systèmes, galaxies et amas sont constitués des étoiles déjà présentes, avec des ratios agrégés respectivement de 0,7 système par étoile, 5 × 10^9 étoiles par galaxie et 2 000 galaxies par amas dans ce scénario. Ces ratios sont des hypothèses du modèle, les quantités de référence restant des estimations. Les 23 objets emblématiques sont budgétés à 10^34 crédits par entrée dans la phase de fin de campagne. Cette allocation est un coût de programme/collection, les modèles scientifiques individuels à implémenter utiliseront leurs types et propriétés réels.

## Les huit Big Bang

Chaque Big Bang nécessite d’avoir acheté le dernier module accessible de son chapitre et de pouvoir financer le nouveau rang permanent. Le joueur peut attendre pour obtenir plus de points. Les points sont calculés sur la matière brute réellement produite depuis le début de l’univers. Les remboursements de construction ne donnent pas de points supplémentaires. Un Big Bang réinitialise matière, énergie, machines, commandes et populations de l’univers. Les points restants, les rangs permanents et les découvertes scientifiques sont conservés. Une campagne réussie exige les huit rangs de production et la reconstruction complète de l’univers actuel.

Points obtenus = ⌊10 × max(0, log10(matière produite) − 5)^2⌋.

| Big Bang | Niveau requis | Prix de l’expansion permanente | Multiplicateur industriel cumulé | Prix par branche facultative |
|---:|---:|---:|---:|---:|
| 1 | 4 | 5 pts | ×3 | 1 pts |
| 2 | 8 | 200 pts | ×9 | 16 pts |
| 3 | 12 | 700 pts | ×27 | 56 pts |
| 4 | 16 | 1 500 pts | ×81 | 120 pts |
| 5 | 20 | 2 600 pts | ×243 | 208 pts |
| 6 | 24 | 4 000 pts | ×729 | 320 pts |
| 7 | 28 | 5 700 pts | ×2 187 | 456 pts |
| 8 | 32 | 7 800 pts | ×6 561 | 624 pts |

À chaque nouveau rang, le joueur peut acheter une amélioration d’atelier (+20 % d’emplacements parallèles) et une amélioration de raffinage (+5 % de capacité de collecte). Le prix de chaque branche est max(1, ⌊8 % du prix du rang d’expansion⌋). Les deux améliorations sont cumulatives. Le profil de référence atteint le rang 7 dans chaque branche après le huitième Big Bang, et termine avec un reliquat de points. Des Big Bang supplémentaires seront possibles en fin de jeu, avec des branches facultatives supplémentaires à équilibrer; ils ne sont pas requis dans le scénario simulé.

### Résultat de chaque Big Bang pour le profil standard

| Fin de cycle | Temps de jeu cumulé | Matière brute du cycle | Points reçus | Total dépensé | Points restants | Multiplicateur suivant |
|---|---:|---:|---:|---:|---:|---:|
| Big Bang 1 | 1,62 h | 574 104,22 | 5 | 5 | 0 | ×3 |
| Big Bang 2 | 5,46 h | 1,10 × 10^10 | 254 | 232 | 22 | ×9 |
| Big Bang 3 | 9,5 h | 2,09 × 10^14 | 868 | 812 | 78 | ×27 |
| Big Bang 4 | 13,61 h | 3,96 × 10^18 | 1 848 | 1 740 | 186 | ×81 |
| Big Bang 5 | 18,03 h | 7,71 × 10^22 | 3 199 | 3 016 | 369 | ×243 |
| Big Bang 6 | 23,43 h | 1,46 × 10^27 | 4 912 | 4 640 | 641 | ×729 |
| Big Bang 7 | 29,37 h | 2,76 × 10^31 | 6 990 | 6 612 | 1 019 | ×2 187 |
| Big Bang 8 | 35,4 h | 5,22 × 10^35 | 9 435 | 9 048 | 1 406 | ×6 561 |
| Victoire | 39,84 h | 1,13 × 10^40 | 0 | 0 | 1 406 | ×6 561 |

### Premières découvertes observées dans la simulation standard

| Objet | Temps de jeu cumulé | Univers |
|---|---:|---:|
| Débris | 20 min | 1 |
| Astéroïdes | 2 h 13 | 2 |
| Comètes | 3 h 03 | 2 |
| Satellites | 4 h 20 | 2 |
| Planètes rocheuses | 7 h 05 | 3 |
| Sous-Neptunes | 7 h 39 | 3 |
| Naines rouges | 8 h 15 | 3 |
| Planètes géantes | 8 h 17 | 3 |
| Étoiles orangées | 12 h 58 | 4 |
| Étoiles solaires | 12 h 58 | 4 |
| Autres étoiles | 15 h 12 | 5 |
| Naines blanches | 15 h 17 | 5 |
| Étoiles à neutrons | 16 h 38 | 5 |
| Trous noirs stellaires | 17 h 20 | 5 |
| Nébuleuses planétaires | 20 h 32 | 6 |

## Interface permanente

Le bandeau reste visible dans la fabrication, le laboratoire, l’atlas et l’univers. Il affiche la matière disponible, la matière produite par minute et le solde de matière par minute, l’énergie produite par minute et consommée, les objets lancés par minute (total et possibilité d’épingler un type), la progression de la campagne, et le numéro de l’univers. Les taux matériels/énergétiques sont des estimations actualisées du débit; les objets/min se basent sur les quantités réellement terminées dans les 60 dernières secondes. Les opérations isolées de récupération sont identifiées séparément. La production hors ligne reste en attente et ne contribue aux compteurs qu’après l’énigme réussie.

### Calcul du pourcentage de campagne

- 80 % pour les paliers technologiques répartis sur neuf univers, avec pondérations successives 3, 7, 8, 8, 8, 10, 12, 14 et 10 points. On ne récompense que la partie de l’arbre inédite dans chaque univers; reconstruire les niveaux précédents ne remet pas la progression à zéro.
- 15 % pour le meilleur progrès scientifique global jamais atteint dans un seul univers. Pour chaque famille, le score vaut log10(1+quantité)/log10(1+objectif), borné à 1. La moyenne des 19 scores (15 populations, matière, systèmes, galaxies, amas) est élevée à la puissance 1,5.
- 5 % pour les 23 objets emblématiques.
- La valeur affichée est le maximum atteint, avec 0 % avant le premier clic et une valeur minimale de 0,0000001 % après le premier clic. Les valeurs sont limitées à 99,9999999 % tant que l’univers actuel ne remplit pas toutes les conditions de victoire.

Les objectifs astronomiques possèdent également une jauge séparée exprimant leur véritable rapport quantité/objectif. Le pourcentage de campagne tient compte des technologies et des connaissances de progression; il ne représente pas un pourcentage massique de l’univers observable.

### Instantanés réellement calculés, profil standard

| Temps | Univers | Matière brute /min | Progression affichée |
|---|---:|---:|---:|
| Départ (10 s) | 1 | 60 | 0,0000001 % |
| 0,25 h | 1 | 120 | 0,75 % |
| 1 h | 1 | 11 921,73 | 2,3 % |
| 5 h | 2 | 2,07 × 10^8 | 8,367 % |
| 10 h | 4 | 1,34 × 10^10 | 18,202 % |
| 20 h | 6 | 3,66 × 10^22 | 34,629 % |
| 30 h | 8 | 1,92 × 10^26 | 57,202 % |
| 35 h | 8 | 7,78 × 10^33 | 67,969 % |
| 39,84 h | 9 | 2,04 × 10^38 | 100 % |

L’interface utilise des décimales adaptées pour les pourcentages inférieurs à 1 %. Les quantités immenses peuvent être affichées sous la forme scientifique (par exemple 1,23 × 10^28), toujours avec accès au compteur exact pour les objets. Les populations sont représentées par des entiers arbitraires dans le moteur, et les ressources utilisent une représentation compatible avec les ordres de grandeur extrêmes.

## Portée de la vérification

Le programme Python joint exécute la simulation discrète des budgets, des coûts, de la réserve de construction, des emplacements, des délais de cohortes, de la production, de la demande d’énergie, de l’accrétion, des remises à zéro, des améliorations permanentes et des 19 cibles scientifiques. Il vérifie neuf univers et la réussite des cibles, sans créditer de temps hors ligne. Le temps simulé se mesure en heures pendant lesquelles le jeu est ouvert.

Le système agrège les machines et les améliorations ordinaires en 35 paliers. Les performances aux énigmes sont modélisées par des coefficients, et les cycles stellaires par des programmes de cohortes; les 23 objets emblématiques ont une enveloppe fixe de référence. Les énigmes individuelles, le parcours de chaque étoile particulière, la manipulation 3D, les choix d’achat libres, les rechargements de sauvegarde et l’interface réelle seront à tester pendant l’implémentation. Ces résultats ne garantissent pas la durée de tous les joueurs et de toutes les stratégies. La production hors ligne (5 %, quatre heures maximum, énigme chronométrée) peut accélérer une vraie partie.

Les coûts et le rendement de ce document constituent une révision de la première ébauche chiffrée, établie après simulation. Tout changement significatif de la structure d’améliorations devra être simulé de nouveau.
