# Architecture technique (0.33)

## Exécution et responsabilités

Godot 4.5.1 standard, GDScript et shaders natifs, GL Compatibility. Le point d'entrée est `game/main.tscn`, contrôlé par `main.gd`. Les composants et scènes sont largement construits par scripts. Les fichiers ci-dessous sont dans `game/`.

| Fichier | Responsabilité |
|---|---|
| `main.gd` | Orchestration de la partie, menus, prologue, HUD, saisie, calendrier des énigmes, achats, final, sauvegardes |
| `economy.gd` | État persistant, production, clics, quotas, compteurs, fabrication, automate, prestige, sérialisation |
| `campaign.gd` | 18 familles, cibles, coûts, niveaux, temps et 35 collecteurs ; arithmétique décimale |
| `research.gd` | Noms, niveaux, indices, solutions et ordre d'invitation des 82 expériences ; générateur du défi hors ligne |
| `experiments.gd`, `experiment_view.gd` | Données et validation des 64 expériences à manipuler ; plan de travail interactif et schémas |
| `hull.gd`, `glass.gdshader` | Coque des deux pôles, corridor, jonctions, porte industrielle et vitres bombées |
| `machines.gd` | Corps des machines, pupitres, récipients, vitrines ; affichage du rang, de l'activité et de la matière à partir de l'état du jeu |
| `finish.gdshader` | Matériaux des machines et du mobilier (grès blanc à éclats, blanc lisse, métal satiné, chêne, cuivre du bain, laiton de l'Atlas, allège vert-gris, traits sombres, plafond, sol à anneau de chêne) et reflets de la cabine |
| `leaf.gdshader` | Feuillage des jardinières |
| `vessel`, `grains`, `gauge`, `specimens`, `pool` (`.gdshader`) | Verre et matière, microbilles, segments de rang, miniatures des 18 familles, bain de la Fonderie |
| `space.gd` | Arche, caméra, décor procédural, stations, déplacements, interactions, animations et accès rapide |
| `rocks.gd` | Modèles célestes, positions, lancement, groupes, niveau de détail, mouvements, orbites et gravité |
| `astronomy.gd` | Diamètres, masses/distances de référence et unités astronomiques |
| `orbital_dynamics.gd`, `gravity_tree.gd`, `navigation.gd` | Dynamique orbitale, octree Barnes–Hut et déplacement d'Arche |
| `stellar.gd` | Cohortes, phases stellaires et données d'évolution |
| `stellar_show.gd`, `stellar_shell.gdshader`, `stellar_flash.gdshader` | Fins de vie visibles : enveloppes, supernovae, éclair et résidus |
| `finale.gd`, `finale_points.gdshader`, `finale_music.res` | Film de fin, bilan et musique (`tools/finale_music.py`) |
| `horizon.gd`, `horizon_sky`, `horizon_stars`, `horizon_galaxies` (`.gdshader`), `horizon_mix`, `horizon_paint` (`.gdshaderinc`), `horizon_*.webp` | Fond du ciel : niveaux selon les envois, ciel achevé, sélection ; images peintes par `tools/horizon.gd` |
| `horizon_lens.gd`, `horizon_lens.gdshader` | Repeint net la zone visée quand le télescope grossit |
| `nozzles.gd` | Douze buses des automates : iris, recul, éclair |
| `passages.gd`, `passage_tail.gdshader`, `passage_wave.gdshader` | Rencontres : astres qui frôlent l'Arche |
| `keepout.gd` | Enveloppe de la coque : distance (`gap`), écartement (`push`), distance minimale des petits corps (`berth`) |
| `threats.gd`, `alert.gd`, `breach.gdshader`, `leak.gdshader` | Rencontres dangereuses : approche, esquive, tir, fissures, réparation ; bandeau, viseurs et aiguille |
| `genesis.gd` | Cinématique du Big Bang (hérite de `finale.gd`) et répartition obligatoire des points |
| `missions.gd` | Défis du moment : choix, suivi, récompense ; bandeau en haut à droite, qui montre une seule action, la plus utile (`now`). Un clic ou Entrée y conduit puis l'exécute (`act`, `main.act_now`, `main.go_and_use`) |
| `choir.gd` | Voix de l'univers : une boucle par famille présente, cloches d'arrivée, fanfare, ronron de la Fonderie. Sons calculés par `tools/voix.py` |
| `exposants.ttf`, `exposants_gras.ttf` | Chiffres en exposant dessinés pour le jeu (`tools/exposants.py`), placés devant la police du système par `interface.type` |
| `duties.gd` | Tâches de bord : cinq activités courtes dans l'Arche, leur rythme et leur récompense |
| `challenges.gd` | Défis au long cours, paliers, insignes, avantages permanents (`comfort.feats`, lus par `economy.perk`) |
| `first_sight.gd`, `window_photo.gdshader` | Fenêtre d'un objet créé pour la première fois, à lire avant de continuer (`main.meet`, `present`, `finish_reading`) |
| `logbook.gd` | Écran du carnet : défis, échelons, avantages |
| `paperwork.gd`, `memo.gd`, `paper.gdshader`, `paper_shadow.gdshader` | Bureau du laboratoire, dans l'Arche : une feuille de papier par étude possible (survol, déplacement, prise en main, tas, étalement) et les cadres où elles s'étudient. `memo.gd` compose la feuille, imprimée une à la fois |
| `desk.gd` | Gestes et boutons quand le joueur est penché. La caméra est dans `space.lean_over` et `space.desk_camera` ; le contenu vient de `main.sync_desk` |
| `study_room.gd`, `lab_schematic.gd` | Ancien écran du laboratoire, plus utilisé depuis la 0.29 |
| `badge.gdshader` | Médaillons des familles étudiées, posés un à un au-dessus de la baie (`hull.show_collection`) |
| `warmup.gd` | Premier rendu de toutes les matières au chargement |
| `credits.gd` | Crédits et licences affichés dans le jeu |
| `variety.gd` | Apparence déterministe de chaque corps selon sa famille et son rang |
| `celestial_common.gdshaderinc`, `mineral`, `celestial`, `rings`, `star_surface`, `star_corona`, `pulsar_beam`, `nebula` (`.gdshader`), `orrery.gd` | Matières célestes : bruit, cratères, lumière commune, atmosphères, anneaux, couronnes, gaz |
| `assembly.gd`, `bead.gdshader`, `assembly_solid.gdshader` | Assemblage par microbilles, transition vers le solide |
| `launcher.gd`, `launch_glow.gdshader`, `launch_trail.gdshader` | Catapulte à rails, sillage et effets d'arrivée |
| `gaze.gd` | Regard à la souris : souris capturée à bord et au télescope nu, point de visée, retour du curseur (Alt, écran, tiroir, perte de focus). Désactivé sans affichage et dans un script de test |
| `observatory.gd` | Télescope : ciel nu par défaut, instruments sur demande, zoom lissé, visite guidée, catalogue préparé par tranches |
| `stage.gd`, `stage.gdshader` | Vue rapprochée : l'astre part de sa taille réelle dans le ciel et grandit en plein écran devant le vrai ciel. Sa caméra copie l'orientation du télescope |
| `close_observation.gd` | Aperçu 3D de la Fonderie. `system_observation.gd` n'est plus utilisé |
| `galaxy_view.gd`, `galactic.gdshader`, `galaxy_particles.gdshader` | Galaxies et amas, particules instanciées |
| `black_hole_*.gdshader*`, `accretion_disk.gdshader`, `photon_ring.gdshader` | Modèles et effets des trous noirs |
| `map_cosmos.gd`, `map_dust.gdshader` | Structures de la carte : bras spiraux et toile cosmique, calculées à part au chargement, révélées selon les envois |
| `universe_map.gd`, `map_points`, `map_haze`, `map_disc` (`.gdshader`) | Carte en relief : un point par astre, 150 vrais visages au plus, brume et nappes d'échelle. Rayon = logarithme de la distance, étiré là où il y a foule (`spread`) ; l'ordre des distances est toujours respecté |
| `launch_ledger.gd` | Registre des quantités |
| `atlas_data.gd`, `landmarks.gd` | Catalogue illustré de découvertes en cinq chapitres après la Chronique (`Atlas.chapter`), noms historiques |
| `plates.gd`, `plates_machines.gd`, `brush.gd` | Planches des avancées physiques, des 35 collecteurs, des machines et des expériences, dessinées par le code au trait et au lavis. `Plates.scene_for(clé)` donne la planche d'une étude : l'Atlas et le laboratoire partagent les mêmes |
| `atlas_portraits/`, `photo.gdshader` | Portraits des astres pris sur les modèles du jeu (`tests/portraits.gd` les refait), montrés sans filtre ; `photo.gdshader` ne fait que fondre au noir le bord des photos |
| `chronicle.gd`, `woodcuts.gd` | Les 26 pages de l'histoire du monde, leur condition de retour, et leurs gravures dessinées par le code |
| `folio.gd`, `printer.gd` | Mise en page d'une page ancienne, impression en texture |
| `atlas_art.gd`, `engraving.gdshader` | Anciennes illustrations et filtre de gravure, plus utilisés depuis la 0.29 |
| `tome.gd`, `page.gdshaderinc`, `parchment.gdshader`, `parchment_read.gdshader`, `vellum.gdshader`, `leather.gdshader`, `tranche.gdshader` | Le livre en relief : cuir, laiton, feuilles, pages en vol. Partagé par l'Arche et la lecture. Une feuille posée occupe exactement les pixels de la page au repos (`lift` la rapproche de l'œil sans la déplacer à l'écran) |
| `reader.gd` | Lecture de l'Atlas : le même livre sous une lampe, onglets, molette, flèches, bruit de feuille |
| `frame.gd` | Zone d'interface de 1440 × 880 centrée dans l'écran. `Frame.side` : marge de chaque côté ; `Frame.cover()` : fond qui couvre tout ; `Frame.ray()` : rayon sous un point de l'interface. Ne jamais appeler `camera.project_ray_normal` avec une position d'interface |
| `interface.gd`, `frost.gdshader`, `glass_plain.gdshader` | Palette et composants communs à tous les écrans : verre dépoli, boutons en pilule, icônes rondes |
| `dock.gd` | Barre du bas : une icône par machine (sauf l'Atlas), nom au survol, tiroirs de petites actions, recherche |
| `tally.gd` | Compteurs du haut, feuille suivie et fil des envois manuels |
| `signs.gd` | Repères sur la vue : nouveaux astres, famille recherchée, loupe |
| `portraits.gd`, `medallion.gdshader` | Portraits des 18 familles et anneaux d'avancement |
| `drifter.gd` | Astronaute du menu, modelé et animé par le code |
| `launch_menu.gd`, `lab_schematic.gd`, `temporal_loom.gd` | Menu, schémas de recherche, animation de l'écran du Big Bang |

## Contrats de l'économie

L'identifiant numérique d'une famille indexe plusieurs tableaux. Dans l'ordre : débris, astéroïde, comète, satellite naturel, planète rocheuse, sous-Neptune, géante gazeuse, naine rouge, étoile orangée, étoile solaire, étoile massive, naine blanche, étoile à neutrons, trou noir stellaire, nébuleuse planétaire, système stellaire, galaxie, amas. Modifier cet ordre implique une migration de toutes les données persistantes et des références transversales.

`Campaign.plus`, `less` et `launch_value` opèrent sur des chaînes entières décimales canoniques. Les quotas dépassent les limites d'un entier 64 bits. `stock` et les calculs de prix utilisent des floats ; les populations utilisent des chaînes. `credited` compte les lancements cumulés, `bodies` les lancements du cycle courant. `manual_sent`, `automatic_sent`, `legacy_sent` sont les sous-totaux par origine. Les données anciennes non ventilées sont enregistrées dans la troisième catégorie. `sent` est le total brut accumulé ; `weighted_sent` est la somme des quantités multipliées par 10^index de famille. `update_progress` affiche le ratio pondéré. La victoire exige le total exact.

Fabrication :
1. `main.laboratory_options` et `study_technology` gèrent les plans et prérequis, `economy.begin_study`, `advance_studies` et `learn` leur durée (`study_time`), `main.process_studies` leurs annonces, `build_station` la construction sur place.
2. `economy.available` calcule le lot en fonction du stock, de la capacité (10^(niveau−1)) et du quota moins les ordres réservés.
3. `build` paie et réserve ; `advance` fait évoluer le temps restant.
4. `launch` ou `advance_factories` appelle `record_launch`. Celui-ci ventile les quantités, crédite le quota, actualise la progression et déclenche les récompenses.
5. Le rendu manuel et le rendu automatique suivent deux circuits visuels distincts. Les salves visuelles sont une représentation des quantités déjà comptabilisées.

Le premier seuil de Big Bang vaut 25 unités pondérées, multiplié par 10^4 à chaque renaissance (maximum huit). Le gain est de cinq points au seuil, puis un point par doublement. Les points sont ajoutés lors de `reset_cycle` et dépensés dans cinq branches (coût 2 + 2 × rang, maximum 5). Le multiplicateur de base vaut 3^bangs. `reset_cycle` remet tout à zéro : matière, collecteur, plans, machines, automates, quotas, totaux et pourcentage. Restent les points, les bonus, les expériences résolues, l'Atlas, les rencontres étudiées et l'historique `comfort["universes"]`. `comfort["allocate"]` marque la répartition en cours : `can_prestige` ne vaut vrai que pendant cette phase, et `main._process` la rouvre si le jeu a été fermé entre-temps.

`economy.hull()` retire 12 % de production par fissure de `comfort["breaches"]` (trois au plus).

`economy.maturity` multiplie la production d'un univers qu'on laisse grandir : 1,08 par point de Big Bang en attente au-delà de 20 ; toujours 1 après le huitième.

Le débit de base et celui des corps sont dans `economy.rate`. Le rendement propre aux familles actuellement contributrices est [2, 250, 1500, 100000, 2e7, 1e8, 2e8, 0, 0, 0, 0, 0, 0, 0, 1e11, 0, 0, 0] par seconde de simulation, avec un plafonnement relatif au débit de base. Les contributions scientifiques et l'équilibrage restent à revoir par rapport à la vision de départ.

## Arbre de recherche

Les clés persistantes de `researched` et `built` sont contractuelles. Au premier collecteur, `pole:industry` coûte 100 matière. Il ouvre le corridor ; `foundry` apparaît ensuite. Les archives nécessitent le premier débris et les automates au moins dix débris et niveau 2. `collector:N`, `forge:N`, `click:N`, `auto:famille:rang` identifient les répétitions. La recherche d'un rang et sa construction sont distinctes.

Les lois physiques sont `inertia` (niveau 1), `gravity` et `angular` (premier astéroïde + inertie), `kepler` (première comète + gravité), `fusion` (niveau 10), `radiation` (première naine rouge), `relativity` (niveau 18). Les coûts et dépendances supplémentaires sont dans `main.laboratory_options` et `physics_for_forge`.

## Simulation et rendu

Les compteurs et représentations visuelles sont indépendants. `rocks.objects` contient des représentants pondérés en mémoire. L'enveloppe supplémentaire est de 24 000 positions (limite nominale du catalogue 25 000) et les grands groupes sont agrégés ; l'expansion visuelle est progressive. Les objets dynamiques et certaines représentations supplémentaires peuvent dépasser cette limite. Les points lointains sont regroupés sur GPU ; garder les meshes détaillés pour les objets proches ou sélectionnés. Les diamètres et distances physiques sont distincts des coordonnées de rendu compressées.

`rocks.launch`, `reserve_position`, `free_direction` et l'index spatial séparent les silhouettes au moment du déploiement. À long terme, des occultations peuvent survenir physiquement. La navigation recalcule la perspective avec le déplacement du vaisseau. Les 12 buses ont un budget de vols distinct du canon manuel ; chaque sortie visible est un vrai modèle, au plus 30 à la fois, sans représenter la quantité totale produite. Le réglage « Buses » (`comfort["nozzles"]`, `rocks.set_nozzle_rest`) espace ou supprime ces vols ; les objets rejoignent alors directement leur place et les compteurs ne changent pas.

Le champ gravitationnel utilise un octree de Barnes–Hut, une reconstruction toutes les 0,35 secondes et jusqu'à 192 représentants dynamiques, avec 12 mises à jour par image. Les populations agrégées ont des champs étendus. Les orbites analytiques et la perturbation différentielle sont adaptées aux échelles spatiales, avec une horloge accélérée. La version 0.18 a retiré l'affectation forcée de systèmes ; les anciennes orbites chargées restent conservées. Les relations observables dépendent des conditions initiales et des budgets. La résolution numérique individuelle de milliards d'objets est hors du modèle actuel. Rechercher un compromis mesurable et explicite entre stabilité, plausibilité et FPS.

## Persistance

`user://arche-19.json`, même dossier utilisateur historique `Matiere-Arche-05` via `project.godot`. Sur Mac, généralement `~/Library/Application Support/Matiere-Arche-05/`. Les versions antérieures sont recherchées automatiquement lorsqu'il manque le fichier courant, de la 18 vers la 05. `snapshot_save` enregistre l'état, les plans, les commandes en cours, les minuteries, l'Atlas, les quotas, le layout et la navigation. Les données de positions sont encodées en format compact 2 par `encode_layout`; `decode_layout` conserve la compatibilité. `main.save` coordonne les snapshots, le thread d'écriture et le remplacement atomique.

`load_game` copie une sauvegarde lisible en `.secours`. Si le fichier est illisible, il est gardé en `.abimee` et la copie de secours est chargée ; `recovered` indique ce qui s'est passé.

Ne pas tester sur le fichier du joueur. Préférer un `save_path` explicitement temporaire pour les tests. Préserver les anciens fichiers. Lors d'un changement de version, synchroniser les chemins du jeu et de l'économie et ajouter l'ancien nom à la liste de reprise. Contrôler que les compteurs reconstruits et les commandes réservées demeurent cohérents.

## Défis et évolution

`research.gd` contient 18 expériences réellement utilisées, avec tableaux alignés. L'invitation initiale facultative est espacée de 480 s et les suivantes de 900 s, avec reprise en cas de report. Les gains sont dans `economy.CLICK_REWARDS` et `AUTO_REWARDS`. Le défi hors ligne est un générateur de cinq cartes d'atomes, avec une seule paire valide selon les contraintes, délai de 30 secondes et stock scellé (5 % du débit, maximum quatre heures). L'échec efface ce stock seulement.

`stellar.gd`, `rocks.gd` et `main.process_stellar_events` relient les phases visuelles, les événements de première découverte et les récompenses. La fin n'est actuellement qu'une séquence de huit fiches illustrées et une sortie vers l'observatoire.
