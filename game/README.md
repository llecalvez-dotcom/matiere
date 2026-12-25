# MATIÈRE · Arche 0.33.0

Ce guide conserve des sections historiques par version. Pour les règles actuelles, les décisions qui remplacent les anciennes et la reprise du projet, commencer par le [README racine](../README.md), [CLAUDE.md](../CLAUDE.md) et la [direction du jeu](../docs/direction-actuelle.md). Les procédures d’export à jour sont dans le [guide de développement](../docs/developpement.md).

## Jouer

Ouvre `Matiere.app` sur macOS ou importe `project.godot` dans Godot 4.5.1. Choisis Embarquer ou Reprendre la mission sur l’écran d’accueil. Clique pour lancer la transmission lors du premier voyage, puis traverse la faille.

La première expérience consiste à fabriquer un atome d’hydrogène-1 neutre. Tant qu’elle n’est pas réussie, la collecte reste verrouillée. La première invitation facultative attend au moins huit minutes de jeu après le premier atome et le lancement d’un débris. Les suivantes sont espacées d’au moins quinze minutes. Le délai et les invitations reportées sont sauvegardés. Elles sont facultatives et apparaissent uniquement dans des invitations. Une invitation reportée pourra revenir après un intervalle normal. Certaines récompensent le clic (+1, +2 ou +3 unités de base), les autres augmentent la collecte automatique (+5, +15, +15, +25 ou +30 %). Les éléments flottants au-dessus des machines évoluent avec ces bonus. La première création atomique reste l’expérience initiale.

Utilise ZQSD (ou WASD sur un clavier QWERTY) pour marcher, Maj pour courir et Espace pour sauter. La souris dirige ton regard ; Alt fait réapparaître le curseur et la molette grossit. Un réglage permet de revenir au curseur permanent. Tab oriente vers la machine suivante, B revient à la baie, Entrée va faire ce que propose le bandeau, O ouvre le télescope et Échap ouvre les réglages ou ferme un panneau.

- **Matière** collecte des unités par clic après la création du premier atome.
- **Laboratoire** permet de découvrir les plans et les lois physiques. Chaque feuille est étudiée quelques secondes à une minute dans une chambre, sans quitter l’écran ; deux études peuvent avancer en même temps. Le collecteur et les améliorations de fonderie sont ensuite construits en matière à leur emplacement.
- **Fonderie** fabrique et lance les 18 familles, par 1, 3, 10, 50 ou le plus possible. Sélectionne une famille puis observe les billes s’assembler directement au-dessus de la machine. Une fois le modèle solide terminé, clique sur la machine pour l’envoyer. La vue se tourne vers la baie et le canon électromagnétique se déploie depuis le dessous du vaisseau.
- **Première création** : un objet jamais créé ouvre une fenêtre avec sa grande image et son histoire. Le bouton s’allume après le temps de la lire.
- **L’Atlas** conserve les explications. Il se lit à sa machine, au pôle industriel.
- **Échelons** : chaque zéro de plus dans une famille donne +1 % à l’un de cinq métiers. Ils se lisent dans le Carnet et repartent de zéro au Big Bang.
- **Carnet de défis** (touche C) : des défis facultatifs à valider, contre de la matière ou des insignes. Les insignes s’échangent contre des avantages permanents.
- **Big Bang** apparaît à l’arrière à partir du niveau 6 lorsque le premier seuil de lancement est atteint. Il fait tout repartir de zéro. Après la cinématique, tu répartis tes points entre cinq bonus permanents et, dès le deuxième, tu choisis la nature du nouvel univers.

## Déplacement d’Arche et déploiement automatique

Arche se déplace en permanence après la traversée. La trajectoire est incurvée dans le nuage local, avec correction de proximité pour éviter les débris. La vitesse et le cap évoluent continuellement. Le joueur peut marcher dans le poste de pilotage et regarder dans toutes les directions. Les distances physiques des corps proches sont recalculées depuis la position du vaisseau et projetées avec leur diamètre réel. Les objets astronomiquement éloignés changent de direction avec le cap d’Arche ; leur parallaxe de translation locale est négligeable. Les positions physiques d’origine, la position du vaisseau, son parcours et sa vitesse sont sauvegardés. Les points lointains se déplacent sur le GPU pour limiter les coûts de rendu.

Le canon est réservé à la Fonderie manuelle. Les automates utilisent douze ouvertures distribuées sur le pourtour et près des extrémités verticales du vaisseau. Les lots automatiques partent de ces ouvertures de façon progressive, avec une traînée lumineuse courte. Les objets de grandes dimensions se matérialisent graduellement au cours de leur déploiement, puis atteignent leur échelle apparente à la distance attribuée. Les très grandes populations sont décrites par des représentants et des livraisons visuelles groupées ; les compteurs restent exacts. La circulation des automates se poursuit pendant une salve manuelle et n’utilise aucun élément du mécanisme du canon.

## Univers panoramique et carte

Arche dispose d’une baie circulaire ouverte sur les stations progressivement découvertes. Les corps sont disposés sur toute la sphère céleste. Une structure spatiale vérifie les séparations angulaires locales. Le télescope peut pivoter dans toutes les directions, jusqu’aux pôles.

Le télescope (O) s’ouvre sur le ciel seul, sans aucune interface. La souris vise, la molette grossit, un clic s’approche de l’astre visé : il grandit au milieu du vrai ciel, et la souris tourne alors autour de lui. Clic droit ou Échap revient au ciel. Espace affiche les instruments : fiche, familles, systèmes et visite guidée.

La carte (M) est un disque en relief autour de l’Arche, à distance logarithmique. Glisse pour tourner, utilise la molette pour plonger vers ce que montre le curseur, clique pour choisir un astre et double-clique pour l’observer. Espace masque l’interface. Les anciennes sauvegardes sont redistribuées autour du vaisseau lors de leur migration.

Les lots modestes sont répartis sur des positions individuelles persistantes. Les grandes populations sont échantillonnées dans une enveloppe graphique de 24 000 positions supplémentaires. Les représentants déjà lancés restent présents. Les corps trop petits pour être résolus sont rendus avec des points instanciés et restent accessibles dans l’observatoire. Le jeu conserve les quantités décimales exactes des lancements.

## Automatisation

La station Automates et la Fonderie donnent accès à 18 machines indépendantes. Chaque machine exige d’abord une fabrication manuelle (10 débris, 5 astéroïdes, 4 comètes ou 3 objets des autres familles), puis un plan du laboratoire. Chaque machine coûte quatre fois le coût unitaire de sa famille et peut atteindre le rang 5. Chaque rang supplémentaire multiplie le prix par trois et réduit les délais de fabrication. Les ordres et les machines sont sauvegardés. Les lots terminés sont déployés automatiquement par les sorties périphériques, même pendant une autre interaction. Les commandes payées réservent leur quota, évitant les doublons avec la Fonderie manuelle. Le joueur peut suspendre les machines et reprendre leur commande. Le budget partagé est réglable à 40, 70 ou 100 % des nouveaux revenus. Les Big Bang réinitialisent les machines de chaque cycle.

## Évolution stellaire et énigmes

82 expériences sont proposées par invitations, au même rythme qu'avant. Les plus récentes se jouent à la souris : choisir, ranger, relier, composer, trier, régler ou tracer un réseau.

Les quatre familles d’étoiles évoluent sur des durées accélérées et indépendantes de la fabrication. Les transitions donnent une récompense de matière et une nouvelle fiche d’Atlas lors de la première découverte. La vie d’une étoile est représentée sur quatre phases. La simulation conserve les populations envoyées et l’angle maximal réservé à chaque objet ; les modèles rapprochés montrent la géante, l’éjection de gaz et le résidu compact. Les durées de vie astronomiques affichées dans l’observatoire sont des ordres de grandeur, et les transitions des naines rouges représentent des prédictions de modèles.

Sources : [NASA – cycle de vie des étoiles](https://science.nasa.gov/universe/stars/), [NASA – types d’étoiles](https://science.nasa.gov/universe/stars/types/).

## Rendu des trous noirs et des galaxies

L’observation rapprochée d’un trou noir utilise un shader Godot qui intègre des trajectoires lumineuses dans un modèle de Schwarzschild sans rotation. Le disque lumineux tourne, et ses images déformées autour de l’ombre varient avec l’angle de la caméra. Le disque s’étend entre 3 et 11 rayons de Schwarzschild dans l’illustration. Une version spatiale du même calcul sert à la vue du télescope. Les positions des anciens trous noirs sont conservées en direction et leur distance d’observation est recalculée une seule fois pour garder la même étendue angulaire du disque. Le diamètre affiché reste celui de l’horizon des événements. Le modèle et les couleurs sont des approximations visuelles pour le jeu.

Les galaxies proches utilisent 160 000 points stellaires et 5 200 particules de poussière, animés sur le GPU avec des mouvements orbitaux différentiels. Les amas présentent des galaxies de morphologies variées. Les galaxies lointaines conservent une représentation légère basée sur la photographie de NGC 1232, enrichie d'une animation discrète. Le joueur peut explorer les modèles sous tous les angles. Les deux références de design fournies ont été adaptées en shaders et scripts natifs de Godot. Le composant React de trou noir fourni appelle un module de rendu externe absent du texte.

Source scientifique du principe de lentille et de l’asymétrie lumineuse : [NASA – visualisation d’un trou noir](https://science.nasa.gov/svs/black-hole-accretion-disk-visualization/).

## Observatoire et direction artistique

La façade vitrée donne accès au bouton Observer l’univers (touche O). La molette, le pincement du pavé tactile et les boutons − et + règlent le grossissement optique de ×1 à ×64. Glisse pour orienter le télescope. Clique sur un corps, sur sa position dans la règle logarithmique du bas ou parcours les objets par distance avec les flèches du panneau (Tab et Maj+Tab). Vue large recentre la baie et B revient dans le laboratoire. Le cadrage conserve le point de vue du vaisseau et le rapport entre le diamètre et la distance physique. Sélectionne un corps, puis Exploration 3D (E), ou augmente le zoom au-delà de ×8. La caméra orbitale permet d’observer le modèle rapproché sous tous les angles, avec davantage de relief et de détails. Les nébuleuses et galaxies sont reconstruites en volume.

Chaque corps visible réserve un disque angulaire conservateur avec une marge de séparation. Les nouveaux corps sont répartis autour du vaisseau et, si nécessaire, déployés plus loin pour que les silhouettes restent distinctes. Les distances, orientations et quantités des représentations sont sauvegardées dans la version 0.8. Les représentations historiques restent présentes lors des nouvelles salves. Au chargement, les populations absentes des anciennes sauvegardes visuelles sont reconstruites par groupes. La sauvegarde 0.11 est reprise automatiquement. Les compteurs de campagne conservent leur précision indépendamment des représentations visuelles.

L’accueil reprend le ciel étoilé animé, les halos sauge et cuivre, le panneau translucide et l’astronaute fourni dans le prompt de design. Le bouton de reprise charge la sauvegarde locale. La station de Big Bang et sa fenêtre présentent le métier temporel, une animation 3D de filaments convergents, de cage et de tressage inspirée du premier prompt.

## Règles de campagne 0.10

Les 18 cibles du catalogue cosmologique sont reprises de la conception. Elles regroupent les populations, dont effondrements stellaires, systèmes, galaxies et amas. Le total est la somme de ces quotas, environ 1,1 × 10³⁴ objets. Les chiffres très élevés sont des extrapolations de jeu. Le pourcentage repose sur les lancements pondérés par famille. Un débris vaut 1, un astéroïde 10, une comète 100, et chaque famille suivante vaut dix fois la précédente. Le numérateur et le dénominateur utilisent les mêmes poids. Le compteur d’objets reste le nombre réellement envoyé. Fabriquer, acheter ou collecter de la matière laisse le pourcentage inchangé. Seuls les lancements achevés l'augmentent. Les compteurs de population utilisent des chaînes décimales entières exactes.

Les 35 technologies et les 18 quotas sont accessibles sans Big Bang. La victoire est obtenue lorsque chaque quota est atteint. Chaque classe a un niveau de technologie et un seuil de lancements de la classe précédente. Il faut dix débris pour ouvrir l’astéroïde au niveau 3, puis trois astéroïdes pour ouvrir la comète au niveau 5. La fabrication parallèle permet d’envoyer jusqu’à 10^(niveau−1) objets par commande, dans la limite de la matière et du quota restant. Le mode à l’unité est activé au départ. Le premier débris prend 5,4 s, l’astéroïde 27,9 s au déblocage, la comète 42,75 s, puis les durées augmentent avec les familles. Les niveaux supérieurs réduisent ces durées jusqu’à un quart du temps de base. La durée d’un lot est multipliée par 1 + 0,45 × log10(quantité), avec un maximum de ×4, afin d’éviter des attentes exponentielles. Le lancement visuel des objets de plus grande importance dure aussi davantage.

Après un Big Bang, les lancements cumulés restent acquis. Les corps visibles, la matière, les machines et le compteur de cycle repartent à zéro. Les points gagnés se basent sur les objets lancés dans le cycle depuis le dernier Big Bang. Le seuil du premier est d’une valeur totale de lancement de 25, puis il est multiplié par 10⁴ à chaque renaissance (maximum huit). Les valeurs par famille sont identiques à celles du calcul de l’avancement. Au seuil, le gain est de cinq points. Chaque doublement de la valeur des objets envoyés accorde un point supplémentaire. Un Big Bang coûte cinq points et multiplie le rendement de base par trois. Les points restants financent le raffinage.

La production en ligne démarre à ×1 avec un rendement de base cinq fois supérieur à celui de la version 0.8. Le mode de test ×30 est disponible dans les réglages. Une simulation de début de partie à trois clics par seconde, avec le seul bonus de la première expérience, donne 0,9 minute jusqu’au premier débris, 7,4 minutes jusqu’au premier astéroïde, 17,6 minutes jusqu’à la première comète et 26,8 minutes jusqu’au premier satellite. Ces valeurs excluent le temps de lecture et les rotations. Le test de campagne v0.10 utilise directement les mécanismes de l’économie Godot. Avec huit Big Bang, un parcours déterministe (3 clics/s, expériences au calendrier, aucune collecte hors ligne) donne 30,72 h en fabrication manuelle et 30,21 h avec les 18 automates au dernier cycle. Les prix des technologies à partir du niveau 9 ont été calibrés pour ces résultats. Les mesures en conditions réelles restent à réaliser.

## Assemblage et tailles

Le moteur `assembly.gd` échantillonne les triangles de chaque modèle en fonction de leur surface. Pour les nébuleuses et les galaxies, il distribue les points dans des formes adaptées. Il répartit 22 000 microbilles de surface et 1 800 grains de transport. Les positions et l’animation sont calculées dans un shader GPU, avec des trajectoires en spirale, un amortissement à l’arrivée sur la surface et des vagues lumineuses. Le MultiMesh dessine les grains en un lot. Leurs normales et leur éclairage restituent le relief. Les objets flottent tous dans un volume de laboratoire dont la dimension maximale est de 76 cm. Pendant la fabrication, le champ de vision se resserre doucement lorsque le joueur regarde la Fonderie. La dernière phase fait passer une vague de matérialisation de bas en haut. Les billes disparaissent à mesure que le matériau solide est révélé dans la même forme. Le lancement est disponible uniquement à la fin de la fabrication.

Le canon extérieur charge ses bobines, tire à 1,30 s, recule, projette des grains lumineux puis se rétracte. Pour les lots jusqu’à 90 objets, chaque tir correspond à un seul objet. Au-delà, 90 salves se partagent exactement le nombre fabriqué, y compris le reste de la division. Le compteur affiche la quantité éjectée pendant la rafale. La cadence augmente pour les grands lots. La vraie trajectoire dans la scène 3D commence à sa bouche. Un petit débris est envoyé directement, à sa taille physique. Un objet plus grand traverse sous forme condensée, puis prend son diamètre et sa position d’observation après une impulsion de transfert hors du vaisseau. Le tir déclenche aussi une légère vibration de la vue et un son synthétique quand le son est activé. Les distances et les quotas suivent le catalogue cosmologique.

Les diamètres de référence et les distances d'observation figurent dans `astronomy.gd`. Arche mesure 24 m dans la fiction. Les valeurs d’échantillons représentent des exemples scientifiques, comme un débris de 50 cm, un astéroïde de 492 m (inspiré de Bennu), une planète de 12 742 km (Terre) et une galaxie d’environ 100 000 années-lumière (Voie lactée). Ces valeurs ne sont pas des dimensions universelles pour une catégorie donnée. Les distances de déploiement sont choisies pour le jeu.

Les corps proches sont rendus en mètres. Pour les distances astronomiques, le moteur ramène les profondeurs dans une plage compatible avec le rendu 3D, tout en préservant exactement le rapport diamètre/distance et donc l’angle apparent au point de vue du joueur. Cela permet de voir simultanément des objets de tailles et de distances très différentes. Le diamètre d’un trou noir désigne son horizon, dont le disque d’accrétion est plus étendu. Clique sur un objet dans la baie pour afficher sa taille réelle, sa distance et sa comparaison avec la longueur d’Arche. Les positions et distances sont des choix de scène au sein de la fiction du jeu.

Références : [NASA – Bennu](https://science.nasa.gov/solar-system/why-bennu-10-reasons/), [NASA – tailles du système solaire](https://science.nasa.gov/resource/solar-system-sizes/), [NASA – types d’étoiles](https://science.nasa.gov/universe/stars/types/), [NASA – galaxies](https://science.nasa.gov/universe/galaxies/), [NASA – glossaire de l’univers](https://science.nasa.gov/universe/glossary/).

## Atlas illustré

Le livre ouvert contient une page par découverte ou progrès, débloquée quand le joueur réalise l’action correspondante. Le catalogue contient 85 entrées (18 familles d’objets, 35 technologies, 18 expériences, 12 phases stellaires et deux pages générales). Les fiches décrivent le phénomène scientifique ou le principe qui inspire la technologie fictive. Elles comportent un schéma original, une illustration 3D ou une photographie légendée. Les expériences ne peuvent pas être relancées depuis le livre. Les photographies d’observation sont utilisées à des fins d’illustration.

Sources scientifiques principales : [NASA – Système solaire](https://science.nasa.gov/solar-system/solar-system-facts/), [NASA – types d’étoiles](https://science.nasa.gov/universe/stars/types/), [NASA – glossaire de l’univers](https://science.nasa.gov/universe/glossary/), [DOE – réactions de fusion](https://www.energy.gov/science/doe-explainsfusion-reactions).

Photographies de l’atlas :
- Débris : [Asteroid Bennu Particles](https://science.nasa.gov/photojournal/asteroid-bennu-particles/), NASA/Goddard/University of Arizona/Lockheed Martin.
- Astéroïde : [Bennu Mosaic](https://science.nasa.gov/resource/bennu-mosaic/), NASA/Goddard/University of Arizona.
- Satellite : [Lunar Near Side](https://science.nasa.gov/resource/lunar-near-side/), NASA/Goddard Space Flight Center/Arizona State University.
- Terre : [Blue Marble 2002](https://science.nasa.gov/svs/blue-marble-2002/), NASA/Goddard Scientific Visualization Studio.
- Jupiter : [Cassini Jupiter Portrait](https://science.nasa.gov/resource/cassini-jupiter-portrait/), NASA/JPL/Space Science Institute.
- Soleil : [Image of Sun From NASA’s Solar Dynamics Observatory](https://science.nasa.gov/photojournal/image-of-sun-from-nasas-solar-dynamics-observatory/), NASA/GSFC/Solar Dynamics Observatory.
- Galaxie : [NGC 1232](https://www.eso.org/public/images/eso9845d/), ESO, CC BY 4.0.

Les images NASA sont redimensionnées pour le livre selon les [conditions d’utilisation des médias NASA](https://www.nasa.gov/nasa-brand-center/images-and-media/). L’illustration est indépendante de toute affiliation avec les agences citées.

## Sauvegarde et reprise

Cette version dispose de sa propre sauvegarde, `~/Library/Application Support/Matiere-Arche-05/arche-12.json`. Au premier démarrage, elle reprend la sauvegarde précédente disponible (0.11 à 0.5). Les fichiers d’origine sont conservés. Le jeu enregistre automatiquement toute progression (intervalle de 5 secondes, ou de 15 secondes pour les scènes de plus de 10 000 positions, avec sauvegarde à la fermeture). Le stock en attente hors ligne correspond à 5 % de la production automatique à vitesse normale sur quatre heures maximum. Résoudre H01 dans les 30 secondes permet de récupérer le stock. Une erreur ou une expiration fait perdre uniquement ce stock.

## Tester et exporter

Depuis la racine du dépôt, avec Godot 4.5.1 et ses modèles d'export installés :

```sh
godot --headless --path game --import
godot --headless --path game --script res://tests/playthrough.gd --quit-after 600
godot --headless --path game --script res://tests/universe.gd --quit-after 600
godot --headless --path game --script res://tests/observatory.gd --quit-after 600
godot --headless --path game --script res://tests/navigation.gd --quit-after 600
godot --headless --path game --script res://tests/pacing_full.gd --quit-after 600
godot --path game --script res://tests/cosmic_preview.gd --quit-after 600 -- --capture
godot --headless --path game --export-release macOS ../Matiere-Arche-12.app
codesign --verify --deep --strict --verbose=2 Matiere-Arche-12.app
open Matiere-Arche-12.app
```

Le parcours automatisé vérifie la première création atomique, les clics, les invitations d'énigmes et les solutions, les lancements, la renaissance, la sauvegarde, le défi hors ligne et une victoire sans renaissance avec les 18 quotas. Il contrôle aussi l’assemblage, la transition solide, la reprise d’une fabrication, le tir du canon, le recul, la trajectoire, le transfert et les proportions de projection pour les 18 classes. L’export universel Apple Silicon et Intel utilise une signature locale ad hoc.

Les scripts `tests/assembly_preview.gd` et `tests/launch_preview.gd` capturent les séquences de fabrication et de tir dans le vaisseau. Le script `tests/atlas_preview.gd` ouvre les pages du catalogue. `tests/universe.gd` vérifie les installations automatiques, les commandes payées, la carte, les résidus stellaires et la migration de 12 000 positions. `tests/migrate_layout.gd` vérifie en lecture seule un fichier de sauvegarde passé après `--`.

Les 18 expériences, les phases stellaires et le final scientifique illustré sont jouables. Les tests de performance sur d’autres Mac, les essais de durée avec des joueurs, le polissage visuel et sonore ainsi que l’intégration Steam restent à réaliser pour la sortie commerciale.

## Image astronomique et choix de représentation

[NGC 1232, photographie eso9845d](https://www.eso.org/public/images/eso9845d/) · Crédit **ESO** · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) · [Conditions de l’ESO](https://www.eso.org/public/copyright/). Le fichier source `ngc1232.jpg` est conservé dans le projet. Le jeu applique un cadrage, une inclinaison, des réglages de luminosité et une composition avec une planète, un ciel étoilé et les effets animés de destruction et de traversée. Le crédit est visible pendant le prologue.

Le scénario de la faille relève de la fiction. Les roches sont générées en 3D avec relief, cratères et éclairage directionnel. La trajectoire et l’échelle sont ajustées pour la lisibilité depuis la baie. Chaque lancement est comptabilisé. La vue conserve les représentations lancées depuis le dernier Big Bang. Les lots jusqu’à 12 000 sont progressivement détaillés tant que le budget graphique le permet.

La victoire déclenche un récit illustré en huit étapes scientifiques et permet ensuite d’explorer l’univers.

## Recherche et physique (0.14)

Le laboratoire apparaît dès le départ. On y découvre les plans du collecteur, de la fonderie, des archives et des automates. Les plans connus sont visibles sous forme de machines fantômes, puis deviennent solides après fabrication. Les rangs du collecteur et les familles de la fonderie ont leurs propres étapes de recherche et construction. L'amplification améliore les clics et le débit automatique de 4 % multiplicatifs par rang. Les plans appris sont conservés au Big Bang. Les machines et la matière sont reconstruits au cycle suivant.

L'inertie anime les petits corps sur des trajectoires libres. La gravitation active un modèle analytique à deux corps avec une masse estimée par famille, constante G en SI et vitesse orbitale déduite de celle-ci. Une sélection plafonnée à 24 orbites par classe (168 au total) simplifie les grandes populations. Les trajectoires peuvent être liées ou libres ; les ellipses se débloquent avec les lois de Kepler. Le temps orbital est accéléré (30× autour des petits corps et 86 400× autour des planètes et étoiles) afin que les mouvements de longue période soient perceptibles. Le modèle ne simule pas les perturbations mutuelles complètes, dissipations, captures naturelles ou collisions entre toutes les particules. Les objets libérés sur une orbite reçoivent une vitesse initiale compatible. Les trajectoires sont enregistrées avec leurs paramètres. La rotation locale est débloquée avec la conservation du moment cinétique. La fusion et la relativité sont des prérequis aux premières étoiles et aux trous noirs. La pression de radiation révèle la partie intérieure des queues de comètes dirigées à l’opposé des étoiles proches.

Références :
- [Lauretta et al., Science 366 (2019), eaay3544](https://doi.org/10.1126/science.aay3544), particules éjectées, orbites transitoires et échappement autour de Bennu.
- [NASA, Orbits and Kepler’s Laws](https://science.nasa.gov/solar-system/orbits-and-keplers-laws/).
- [NASA, Gravity & Mechanics](https://science.nasa.gov/learn/basics-of-space-flight/chapter3-3/).
- [NASA, Cérès](https://science.nasa.gov/dwarf-planets/ceres/facts/) et [51 Pegasi b](https://science.nasa.gov/universe/exoplanets/nobel-winners-changed-our-understanding-with-exoplanet-discovery/).

La carte inclut une liste des objets historiques. Lorsqu'une famille est lancée, le premier représentant reçoit un nom historique et une fiche de l'atlas ; Jupiter et 51 Pegasi b sont les deux premiers noms de géantes gazeuses. Les objets connus depuis la préhistoire n'ont pas de date de découverte individuelle documentée. Les modèles restent ceux de leur famille céleste et représentent une reconstitution inspirée de l'objet nommé.

Chaque quota terminé accorde deux minutes de production et +5 % sur la base de collecte, puis désactive ses constructions. Le registre (L) affiche le cumul exact, les fabrications manuelles, automatiques, l'ancien historique non ventilé, et le cycle actuel. Les sauvegardes 0.13+ stockent des tableaux compacts et les nouvelles sauvegardes sont écrites en arrière-plan avec remplacement atomique. Un mode graphique Fluide limite les modèles de proximité à 400 (hors objets en mouvement et orbites conservées) et un mode Détaillé monte à 700. Le rendu des points distants utilise un lot GPU et la carte un MultiMesh 2D.

Simulation indicative de la campagne (3 clics/s, expériences au calendrier, plans et construction des collecteurs/fonderie, 8 Big Bangs, automates au dernier cycle): environ 31,4 h avec investissement des points et amplifications, 49,7 h sans investissement. Le temps réel dépend des choix, des énigmes, des pauses et de l'économie de chaque cycle.


## Gravitation à plusieurs corps et bureau (0.15)

Le calcul des perturbations gravitationnelles utilise un octree de Barnes–Hut, avec un angle d’ouverture de 0,55 et des feuilles de six sources au maximum. Les sources proches sont traitées avec la gravité d’une sphère de densité uniforme (force newtonienne à l’extérieur, champ linéaire à l’intérieur). Les groupes non résolus utilisent un champ de Plummer étendu, avec une taille déduite des positions échantillonnées et d’une hypothèse de dilution conservative. Les populations agrégées sont incluses une seule fois dans le champ local. Les halos de galaxies et amas sont évalués dans un arbre séparé afin de distinguer les échelles et limiter les doubles comptes des populations stellaires. Les systèmes stellaires peuvent servir de traceurs à grande échelle. La population cosmique non résolue est représentée par un halo diffus de l’échelle la plus vaste effectivement construite (amas, sinon galaxies). Les positions sont en mètres, les masses en kilogrammes et les calculs de distance utilisent des produits scalaires en double précision.

Jusqu’à 192 représentants sont intégrés dynamiquement : des corps libres soumis au champ total et des orbiteurs soumis à la perturbation différentielle des autres sources. Le mouvement de référence de Kepler est conservé, la perte de masse stellaire modifie le champ central lors de l’évolution, et les corrections suivent une intégration de type kick–drift–kick. Le pas est borné pour les orbites courtes. L’horloge est accélérée à l’échelle spatiale correspondante (jusqu’à 10¹² secondes physiques par seconde de jeu pour les structures cosmiques). Les positions et vitesses de correction sont sauvegardées. Il s’agit d’une approximation à résolution variable, sans résolution individuelle de toutes les collisions, captures dissipatives ou sous-structures des galaxies.

Le champ est reconstruit toutes les 0,35 secondes de jeu. Douze représentants sont traités au maximum par image et la mise à jour des métadonnées des points lointains se fait par tranches de 1 800. Les quantités exactes continuent d’être comptabilisées indépendamment de la résolution graphique. Le test numérique `tests/gravity_field.gd` vérifie l’accélération solaire à la distance terrestre, la force d’un troisième corps, les distances cosmiques et compare un arbre de 1 000 masses au calcul direct.

Le laboratoire est un bureau physique à l’arrière, avec plans et feuilles de physique sur un panneau, un microscope affichant les échantillons des familles découvertes et une lampe à interrupteur. Chaque feuille de recherche comporte un schéma, un coût et un bouton de validation. Les gestes de recherche et construction gardent les mêmes prérequis que la version précédente.

Références : [Barnes & Hut, Nature 324, 446–449 (1986)](https://doi.org/10.1038/324446a0), [Dehnen & Read, N-body simulations of gravitational dynamics (2011)](https://arxiv.org/abs/1105.1082), [Trajectoires des particules autour de Bennu](https://doi.org/10.1029/2019JE006363).


## Cabine circulaire (0.16)

La cabine a un diamètre de 10,9 m, avec une vitre circulaire continue à 360°, sans montant intermédiaire. Les stations occupent la périphérie et le centre est réservé aux déplacements à pied. La marche est limitée à un rayon de 2,85 m pour maintenir une distance suffisante des machines. Les interactions de la cabine sont calculées depuis la position réelle du joueur. Le point de vue du télescope reste centré sur l’Arche ; la position du joueur est conservée au retour. Les positions célestes compressées corrigent la parallaxe de la caméra en déplacement. Les machines utilisent des socles distincts et les assemblages en billes sont conservés.


## Systèmes planétaires (0.17)

Une fois la gravitation connue, jusqu’à quatre représentants stellaires par classe spectrale peuvent accueillir un système planétaire. Les planètes et satellites proviennent exclusivement des objets effectivement lancés ; le regroupement des représentants existants ne change aucune quantité du registre. Lors d’un déploiement, les corps admissibles peuvent recevoir des conditions orbitales liées, avec une énergie mécanique négative, des orbites quasi coplanaires et faiblement excentriques, et une séparation d’au moins quatre rayons de Hill mutuels entre leurs extrêmes radiaux. Les satellites progrades sont placés à l’intérieur de 30 % du rayon de Hill de leur planète, à distance du corps central. La perte de masse stellaire est représentée par un élargissement adiabatique des orbites.

La vue « Systèmes » dans l’observatoire permet de parcourir les systèmes construits, d’examiner les trajectoires, de cliquer sur une planète pour observer ses satellites et de remonter vers son astre parent. L’horloge orbitale est accélérée à l’échelle de chaque système ; les périodes relatives entre planètes sont conservées et les périodes physiques sont affichées. Le catalogue optique est figé durant l’exploration rapprochée et les métadonnées hors champ sont rafraîchies par tranches réduites, pour préserver la fluidité. Les distances du diagramme sont compressées, les diamètres agrandis pour la lisibilité et les phases lumineuses suivent la direction de l’étoile. Ce sont des systèmes reconstruits à partir des représentants de la partie, dont certains portent des noms historiques. Ils ne reproduisent pas les configurations particulières des objets historiques. Les trajectoires gérées restent képlériennes et le calcul des perturbations multi-corps demeure réservé à une population distincte ; les instabilités chaotiques et les explosions stellaires impulsives ne sont pas résolues dans ces systèmes.

La vérification `tests/planetary_systems.gd` vérifie les orbites hiérarchiques, la stabilité géométrique de Hill, les périodes, la vitesse d’observation, la sélection d’un corps et la restauration de la sauvegarde. Références : [NASA, lois de Kepler](https://science.nasa.gov/solar-system/orbits-and-keplers-laws/), [Gladman, 1993](https://www.sciencedirect.com/science/article/pii/S0019103583711693), [Domingos et al., 2006](https://doi.org/10.1111/j.1365-2966.2006.11104.x).


## Deux pôles et gravitation libre (0.18)

Le pôle de recherche est accessible au départ. Le pôle industriel nécessite une recherche au laboratoire après le premier collecteur (100 matière). Les sauvegardes qui disposent déjà de la fonderie, des archives ou des automates conservent cet accès. Le corridor relie les deux sphères au buzzer central. La barre d’accès permet de collecter de la matière ou de rejoindre rapidement les emplacements connus ; les machines doivent être utilisées sur place. Les trajectoires ne sont plus regroupées en systèmes artificiels. Les conditions orbitales sont dérivées des vitesses et positions existantes, en rejetant les trajectoires non liées ou passant à l’intérieur des corps. Les orbites déjà enregistrées sont conservées. De courts arcs des trajectoires liées peuvent être tracés directement dans la baie, et les comètes se déplacent plus rapidement sans cône de poussière fixe. La simulation reste une approximation à résolution variable et à horloge accélérée.

## Architecture (0.19)

Les deux pôles deviennent des modules scientifiques pressurisés, avec coque claire arrondie, vitrage panoramique continu, corridor tubulaire, joints, éclairages intégrés et signalétique. Les postes de travail sont plus compacts et leurs composants reposent sur leurs supports.

## Barre du bas, envois et recherche

La barre du bas réunit les machines connues et quatre outils : chercher (F), observer (O), carte (M), carnet (C). Le registre s’ouvre avec L. Les touches 1 à 6 ouvrent les petites actions d'une machine ; un double clic rejoint son poste. Les gros lots, les grands corps, les constructions, les plans et le Big Bang demandent d'être sur place.

Les astres lancés à la main arrivent devant le joueur, agrandis quelques secondes avant de reprendre leur taille réelle. « Chercher » illumine une famille dans la baie, au télescope et sur la carte. E ou un clic permet de s'asseoir sur une banquette.
