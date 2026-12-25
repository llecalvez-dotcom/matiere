# Passation du projet à Claude Code

## Point de référence

Version 0.33.0, branche `refonte-visuelle`. La 0.33 est la dernière version poussée sur GitHub (25 décembre 2026, avec ce document) ; la précédente était la 0.32 (commit `d052b64`). Dépôt GitHub (public) : https://github.com/llecalvez-dotcom/matiere. La branche `main` contient encore la 0.19.0 (commit `86a4257`).

La 0.20 a été exportée pour macOS (application universelle, signature locale) et lancée sans erreur dans un dossier utilisateur isolé. L'export Windows est configuré, mais aucun fichier `.exe` n'a été produit : le modèle d'export Windows de Godot 4.5.1 n'est pas installé sur le Mac du créateur.

## Refonte visuelle des objets et du lancement (22 décembre 2026)

Direction validée par le créateur : « une Arche blanche et calme, un univers spectaculaire ». Ordre convenu : objets lancés, assemblage et lancement (faits), jonctions et vitres de l'Arche (faites, voir plus bas), machines, décoration de l'Arche et interfaces (faites, voir plus bas).

- **Apparence propre à chaque corps.** `variety.gd` déduit forme, couleurs, relief, anneaux et type de monde de la famille et du rang (`slot`). Rien n'est ajouté à la sauvegarde. Le rang 0 garde l'aspect de l'objet historique (Bennu, Cérès, Lune, Mars, Jupiter, Soleil, Andromède…). Changer l'ordre des tirages de `variety.gd` modifierait l'aspect des corps des parties existantes.
- **Modèles.** `rocks.create_model(kind, laboratory, detail, slot)`. Le relief est calculé dans les shaders, qui partagent `celestial_common.gdshaderinc`. L'uniforme `quality` règle le détail : 0 ciel, 1 laboratoire, 2 exploration. Un halo ou un faisceau porte la métadonnée `effect` et ne compte pas dans les dimensions ; anneaux et planètes d'un système portent `rings`. Tout shader d'un modèle doit déclarer `assembly_reveal` et `assembly_center`.
- **Lumière commune.** `rocks.update_sunlight` publie les globales `celestial_sun` et `celestial_sun_color` : astre lointain au début, puis étoile du joueur la plus brillante vue de l'Arche. Un léger rappel vers l'observateur évite les corps entièrement noirs ; c'est un choix de lisibilité, pas de physique.
- **Assemblage.** Uniforme `staging` de `bead.gdshader` : grappes (petits corps), disque d'accrétion puis refroidissement (planètes), effondrement puis allumage (étoiles), compression (trou noir), déploiement (gaz et galaxies).
- **Lancement.** Canon remplacé par une catapulte à trois rails et sept anneaux ; la charge y est visible. Sillage orienté vers la caméra et teinté selon l'objet. Effet d'arrivée propre à chaque échelle.

Vérifié le 22 décembre : `celestial_models.gd` (nouveau), `two_poles.gd`, `gravity_field.gd`, `planetary_systems.gd`, `observatory.gd`, `pacing_full.gd` et `atlas_preview.gd`. Sur une copie d'une partie de 83 286 positions, 53 à 54 images/s avant comme après (Apple M5, sans synchronisation verticale).

`playthrough.gd` (l. 74), `universe.gd` (l. 47), `navigation.gd` (l. 45) et `reconstruction.gd` (l. 33) échouent au même endroit sur le code du dépôt avant ces changements ; `interior.gd` ne se termine pas non plus. Ils sont à adapter au parcours à deux pôles. Non vérifié : Windows, Mac moins puissant, export de l'application.

## Jonctions et vitres de l'Arche (22 décembre 2026)

Demande du créateur : améliorer les jointures entre les modules et poser de vraies vitres bombées, invisibles quand on est devant.

- **Coque.** `hull.gd` remplace l'ancienne construction de `space.gd`. Le corridor a une section unique (`loop`, superellipse à fond plat). Chaque pôle est découpé à cette section, et les pièces de jonction suivent la ligne où le tube rencontre la paroi : collerette blanche, joint, liseré, soufflet, anneau de verrouillage. Modifier `HALF_WIDTH`, `TOP` ou `BOTTOM` déplace l'ensemble.
- **Vitres.** Six panneaux galbés par pôle, verre contre verre, sans montant ; un hublot galbé de chaque côté du corridor. `glass.gdshader` est additif : aucun voile de face, reflets et tranche visibles seulement de biais. Les reflets sont calculés à partir d'une pièce simplifiée, ils ne montrent ni les machines ni le joueur.
- **Porte industrielle.** Elle ferme désormais l'anneau de verrouillage. Limite de marche porte fermée : x = 0,34 au lieu de 1,05.
- **Sortie automatique 0** déplacée à 0,72 rad pour dégager la collerette.

Vérifié : `hull_joints.gd` (nouveau, étanchéité par lancers de rayons), `two_poles.gd`, `celestial_models.gd`, `gravity_field.gd`, `planetary_systems.gd`, `observatory.gd`, `pacing_full.gd`, et planches `ship_gallery.gd -- <dossier> coque`. Sur la copie de 83 286 positions : 54 images/s avant, 53 après. Non vérifié : Windows, Mac moins puissant, export.

## Machines (22 décembre 2026)

Principe : corps blancs, couleur réservée à la matière derrière du verre. Chaque pupitre montre le rang en segments et la progression en filet orange. `main.refresh()` appelle `space.works.update(state, pages)` ; `machines.gd` ne modifie jamais l'état du jeu.

| Machine | Rang (segments) | Matière et activité |
|---|---|---|
| Matière | Améliorations de clic (8 affichées au plus) | Nuage d'hydrogène, contracté à chaque clic |
| Collecteur | 35 paliers | Niveau = part du prochain palier déjà versée (en stock avant le niveau 4) ; teinte et débit suivent le palier ; réservoirs ajoutés aux paliers 6, 13, 20 et 28 |
| Automates | Familles équipées sur 18 | Une vitrine par famille : miniature, rang sur 5, avancement, éclairage si active |
| Big Bang | Cycles accomplis sur 8 | Chambre sous le bouton, plus intense quand le cycle prend de la valeur |
| Atlas (ancien nom : Archives) | Familles lancées sur 18 | Arche de spécimens ; globe plus dense avec les pages |
| Fonderie | Plans construits sur 18 | Réservoirs vidés pendant l'assemblage ; bain teinté selon l'objet |

- Un nœud portant la métadonnée `matter` n'est pas copié par l'animation de construction ; les microbilles sont masquées sur les machines fantômes.
- L'accès rapide s'arrête plus loin des machines, l'assemblage est descendu de 12 cm et la barre d'aide a rejoint la ligne du bas, pour laisser voir les pupitres.

**Matériaux (demande du créateur : « change totalement les matières des machines »).** `machines.gd` décrit les recettes dans `FINISHES` ; une couleur commençant par `@` désigne l'une d'elles dans `space.material()`. Retour du créateur : il adore les Archives, n'aime pas le carbone, trouve les autres machines « bien, sans plus ». Toutes reprennent donc le langage des Archives : chêne, laiton gradué, grès émaillé. Automates : cabinet de naturaliste à neuf tiroirs, en grès et émail, seul le plateau est en chêne. Matière : globe à méridien gradué. Collecteur : colonne à réglettes. Fonderie : cuve de cuivre dans un fût de grès, un seul anneau de chêne. Ne pas réintroduire le carbone. Les reflets sont calculés à partir d'une pièce simplifiée, ils ne montrent ni les autres machines ni le joueur.

**Décoration de l'Arche.** `hull.gd` : `furnish()` pose une banquette devant chaque baie et deux jardinières près du corridor. Sol : granit clair incrusté de laiton (système planétaire côté recherche, galaxie côté industrie) et mince couronne de parquet. Plafond : planisphère. Lisse de chêne au-dessus de la plinthe. Rien ne dépasse devant l'horizon des vitres, sauf quelques feuilles près du corridor.

**Déplacements.** `space.walk(direction, dt, sprint)`, `space.jump()` et `space.advance_body(dt)`. Marche 2,15 m/s, course 4,3 m/s, saut d'environ 43 cm. `lift` ne modifie que la caméra : `player_position.y` reste à 0 et le saut n'est pas sauvegardé. Contre une limite, `slide()` fait glisser le joueur.

**Quantités de fabrication.** `state.LOTS` (1, 3, 10, 50, 0 = maximum), `state.lot_size(i, quantité)` et `state.build(i, quantité)`. Le choix revient à 1 au lancement du jeu.

Vérifié : `movement.gd`, `fabrication_lots.gd` et `machine_states.gd` (nouveaux), `hull_joints.gd`, `celestial_models.gd`, `two_poles.gd`, `gravity_field.gd`, `planetary_systems.gd`, `observatory.gd`, `pacing_full.gd`, planches `ship_gallery.gd -- <dossier> machines`. Sur la copie de 83 286 positions : 53 à 54 images/s avant les machines, 50 à 51 avec leurs nouveaux matériaux. Avec peu d'objets, 60 images/s devant chaque machine (plafond de l'écran). Non vérifié : Windows, Mac moins puissant, export.

## Interface, barre du bas, envois visibles et recherche d'astres (22 décembre 2026)

Demande du créateur : moins de bois à la Fonderie, aux Automates et dans l'Arche (« mais il faut quand même en garder »), bancs sur lesquels on peut s'asseoir, toutes les interfaces refaites, barre du bas avec de petites actions « dans l'idée de Minecraft », envois visibles immédiatement, possibilité de retrouver une famille d'astres.

- **Langage visuel.** Toutes les interfaces reprennent les pupitres : cadre d'émail ivoire, écran noir, texte clair. Turquoise = agir, laiton = rang ou action sur place, orange = ce qui manque. (Remplacé en 0.23.) Palette et composants dans `interface.gd` (`screen`, `tile`, `segments`, `gauge`, `pips`, `medallion`, `family_grid`, `icon`).
- **Portraits.** `portraits.gd` photographie une fois chaque famille avec le vrai modèle du jeu ; `medallion.gdshader` l'affiche avec un anneau d'avancement.
- **Barre du bas.** `dock.gd`. Depuis la 0.22 : icônes seules, sans l'Atlas. Un emplacement par machine connue, puis Chercher (F), Observer (O), Carte (M), Registre (L). Touches 1 à 6 pour les tiroirs, double clic pour rejoindre la machine. Règle à conserver : **à distance, petites quantités, réglages et état ; sur place, gros lots, grands corps, constructions, plans et Big Bang.**

| Machine | À distance | Sur place |
|---|---|---|
| Matière | Récolter un clic | Récolte continue |
| Laboratoire | Suivre une feuille, microscope, lampe | Étudier |
| Collecteur | Vider le filtre (5 s de production, une fois par minute), verser sa matière, alerte « finançable » | Verser sa matière, construire le palier |
| Fonderie | Débris, astéroïde, comète, satellite, par 1 ou 3, et leur lancement | Tout le reste, lots de 10, 50 et Max |
| Automates | Arrêter, relancer, budget | Installer, améliorer |
| Big Bang | Voir le gain, alerte à chaque point | Déclencher, dépenser les points |

- **État ajouté à la sauvegarde.** `state.comfort` : alertes et feuille suivie. Absent d'une ancienne sauvegarde, il vaut un dictionnaire vide. `purge_wait` : attente du filtre.
- **Envois visibles.** `space.launch_body` place les 12 premiers astres d'un envoi manuel devant le joueur (`rocks.gaze`). À l'arrivée, ils sont montrés agrandis puis reviennent à leur taille réelle en 4,3 s (`rocks.swelling`) : c'est un choix de mise en scène, pas une taille physique. Ils ne dérivent qu'après 16 s (`LOOK_TIME`), car le temps accéléré les emportait hors de vue. `signs.gd` les cercle et les nomme ; `tally.gd` les annonce à gauche, clic pour les voir. La caméra ne se tourne que si le joueur n'a pas bougé la vue.
- **Chercher une famille.** `game.find_family(kind)` éclaire la famille et assombrit les autres (globale de shader `celestial_focus`), dans la baie, au télescope et sur la carte. Les flèches passent d'un astre à l'autre ; une loupe montre ceux qui sont trop petits. Échap arrête.
- **Banquettes.** À environ 75 cm des vitres. Clic ou E pour s'asseoir, Espace ou marche pour se lever.

Vérifié : `quick_bar.gd` (nouveau) et les dix tests cités plus haut ; planches `interface_gallery.gd -- <dossier> [écran…]`. Sur la copie de 83 286 positions, mesures alternées avec la version précédant les machines : immobile 53 images/s contre 54 ; en marchant 49 à 50 contre 52 à 53. La « saccade d'environ 0,3 s » signalée alors venait de l'outil de mesure, pas du jeu ; les vraies saccades ont été supprimées en 0.20 (voir plus bas). Non vérifié : Windows, Mac moins puissant, export.

## Version 0.20 : fluidité, énigmes, étoiles, final, équilibrage (22 décembre 2026)

Demande du créateur : « continue sur le plan fait 100% de ce qu'il y avait à faire ».

- **Fluidité.** Dans `rocks.gd`, les points lointains sont répartis en blocs de 4 096 (`PointBlock`) et seuls les blocs modifiés sont renvoyés à la carte graphique. Le tri des niveaux de détail et la recherche d'orbites sont étalés sur plusieurs images. Copie de 83 286 positions, pire image : 193 ms avant, 31 ms après ; 99 % des images sous 18,2 ms (47 ms avant).
- **Énigmes.** 82 expériences jouables : les 18 d'origine et 64 autres (`experiments.gd`, sept façons de jouer, plan de travail dans `experiment_view.gd`). Les IDs 18 à 81 sont enregistrés dans les sauvegardes : **ne jamais réordonner `LIST`**. L'ordre des invitations suit `Research.SEQUENCE`, par niveau. La fréquence n'a pas changé et il n'y a toujours pas de catalogue libre.
- **Fin de vie des étoiles.** `stellar_show.gd` : géantes qui gonflent, nébuleuse planétaire, supernova avec éclair dans la cabine, pulsar ou trou noir au centre. Au plus six enveloppes à la fois et une annonce toutes les 40 s. Une supernova rapporte cinq secondes de production, au plus une fois par minute. Trois nouvelles pages d'Atlas (`Stellar.LEGACY`). La taille des enveloppes est agrandie pour rester visible : c'est une mise en scène.
- **Grand final.** `finale.gd` : sept tableaux (92 s) avec les quantités du joueur, puis un bilan. Passable, revisible depuis les réglages, et l'univers reste ouvert. Musique originale synthétisée par `tools/finale_music.py` ; changer une durée de `CHAPTERS` impose de la régénérer.
- **Ciel de l'univers achevé.** Demande du créateur : être dans l'Arche après le film, « que tout l'univers est là ». `horizon.gd` ajoute la lumière des astres trop nombreux pour être dessinés : bande d'étoiles, poussières, nébuleuses, 430 galaxies et amas. Ce décor n'est jamais compté. Le créateur le trouve magnifique et demande de **ne rien y changer** : `tests/finished_sky.gd` vérifie ses réglages. Depuis, il se remplit pendant la partie et se sélectionne au télescope, voir la section suivante.
- **Équilibrage.** Maturité de l'univers (`economy.maturity`) : au-delà de 20 points de Big Bang en attente, chaque point ajoute 8 % de production, remis à zéro par le Big Bang. Elle rend la partie sans Big Bang possible. Durées simulées, profil « typique », carnet et rencontres compris : 8 Big Bang 32 h, 4 Big Bang 41 h, aucun 114 h (52 000 h avant la 0.20). **Ce sont des simulations, pas des parties jouées.**
- **Sauvegarde.** Copie `.secours` à chaque chargement réussi, reprise automatique si le fichier est illisible ; le fichier abîmé est gardé en `.abimee`.
- **Réglages.** Volume doux, éclairs adoucis, crédits et licences dans le jeu. Voir [credits.md](credits.md) et [steam.md](steam.md).
- **Tests.** Les cinq anciens tests qui échouaient (`playthrough`, `universe`, `navigation`, `reconstruction`, `interior`) sont adaptés aux deux pôles et passent.

À cette étape : les vingt-deux tests sans affichage et les 152 pages de l'Atlas en rendu réel. Non vérifié : Windows, Mac moins puissant, partie complète jouée par une personne, musique du final jugée à l'oreille.

## Buses, ciel de mi-partie, zoom et vie à bord (22 décembre 2026)

Demande du créateur : nouvelles buses pour les automates, uniquement de vrais objets lancés, un ciel de mi-partie moins noir, un zoom net qui attrape les galaxies, et un joueur qui ne s'ennuie jamais. Le créateur a validé les rencontres ; le reste attend son avis.

- **Buses.** `nozzles.gd` : douze buses instanciées sur la coque (six par pôle, places dans `rocks.PORTS`), à iris de douze lamelles de laiton. `rocks.take_port()` alterne et préfère une buse visible du joueur.
- **Vrais objets.** Les billes blanches ont disparu. `rocks.deliver()` envoie le modèle réel d'un astre de la famille vers sa place ; `deploy()` règle la trajectoire, `floodlight()` l'éclairage. Au plus `DELIVERY_LIMIT` (30) sorties à la fois : le nombre de modèles visibles n'est pas la quantité produite.
- **Ciel progressif.** `horizon.grow()` déduit des quantités envoyées cinq niveaux : nuages, étoiles, bande, nébuleuses, galaxies. `horizon_mix.gdshaderinc` les mélange. Les teintes et l'orientation changent à chaque Big Bang (`PALETTES`). Au-delà du film, tous les niveaux valent 1 et les nuages 0 : c'est exactement l'ancien ciel achevé.
- **Zoom net.** `horizon_paint.gdshaderinc` contient la peinture du ciel, partagée par le jeu et `tools/horizon.gd`. Au-delà de × 1,35, `horizon_lens.gd` repeint la zone visée en 2560 × 1600, par quarante bandes, puis fond les deux images. Les galaxies sont peintes en direct dès qu'elles sont grandes à l'écran.
- **Sélection.** `rocks.choose()` pèse les familles : un clic prend la galaxie ou la nébuleuse, sauf si un astre réellement grand passe devant. `observatory.aim_at()` cadre l'objet. Le catalogue du télescope est trié par morceaux (`advance_catalogue`) : le faire d'un coup figeait l'image 0,4 s.
- **Rencontres.** `passages.gd` : toutes les deux à quatre minutes, un astre déjà lancé frôle l'Arche (essaim, comète, planète, étoile, trou noir, galaxie, onde gravitationnelle). Cliquer dessus donne un fait scientifique et 12 s de production. Le manquer ne coûte rien. L'astre attend si un écran est ouvert. Les familles étudiées s'allument sur une frise de 18 médaillons au-dessus de la baie du pôle de recherche.
- **Carnet de bord.** `missions.gd` : trois petits objectifs, tirés de ce qui est faisable tout de suite, jamais une expérience. Une page remplie rapporte 6 à 40 s de production et se renouvelle après 90 s. Sauvegarde dans `comfort["log"]` et `comfort["studied"]`, conservés au Big Bang ; aucune migration nécessaire.
- **Préparation au chargement.** `warmup.gd` dessine une fois chaque matière dans de minuscules vues invisibles. Le lancement prend environ 0,8 s de plus et les à-coups de 50 à 110 ms à la première apparition d'un objet disparaissent. Tout nouveau modèle ou shader visible en jeu doit y figurer.

Mesuré sur une copie de la partie du créateur (83 286 astres, Mac du créateur, 1440 × 880) : 60 images/s tenues, pire image 35 ms sur 38 s de jeu (pendant l'enregistrement) ; sans plafond, 11 ms par image en cabine et 9 ms au télescope × 8. Un clic au télescope répond en 20 ms environ.

Vérifié : les vingt-trois tests sans affichage, dont `encounters.gd`. Non vérifié : Windows, Mac modeste, et l'agrément réel des rencontres et du carnet sur une longue partie.

## Version 0.21 : dangers, Big Bang et ciel sans traits (22 décembre 2026)

Demande du créateur : rien ne doit toucher l'Arche, sauf une rencontre « problématique » toutes les 30 à 90 minutes, avec deux ou trois façons de s'en sortir ; une cinématique du Big Bang, qui repart de zéro et impose de répartir les points ; une option pour les buses ; plus de traits bleus. Rien n'est encore validé par le créateur.

- **Coque respectée.** L'objet vu dans la cabine était une livraison d'automate destinée à l'autre côté du ciel : elle coupait par l'intérieur. `keepout.gd` décrit la coque ; livraisons, vols, essaims et queues de comètes la contournent, et une buse est choisie du côté de la destination. Les petits corps libres gardent une distance minimale (`berth`, même formule dans `navigating_points.gdshader`).
- **Traits supprimés.** Tracés d'orbite, anneaux concentriques des systèmes et rubans des vols automatiques. Le sillage bref du canon manuel reste.
- **Option « Buses ».** Toujours, parfois (une volée toutes les 75 s) ou jamais. Les quantités sont identiques.
- **Dangers.** `threats.gd` : les corps viennent des familles 0 à 2 déjà lancées et visent une baie du pôle où se trouve le joueur. Esquive au levier (un par pôle, aiguille à arrêter dans la zone claire), tir en cliquant sur les roches, ou impact. Une fissure coûte 12 % de production jusqu'à sa réparation sur place. L'approche est suspendue par un écran ouvert ou le télescope. Aucun danger ne commence si la coque porte déjà trois fissures.
- **Big Bang.** `genesis.gd` : contraction des astres du joueur, point, expansion (19,5 s, on peut passer), puis répartition. Aucune touche ne la contourne ; elle reprend après une fermeture du jeu. L'ancienne partie du créateur garde ses points, qui se dépenseront au prochain Big Bang.
- **Sons.** Huit effets calculés par `tools/effets_sonores.py` puis importés par `tools/import_sons.gd`. Personne ne les a encore jugés à l'oreille.

Vérifié : vingt-six tests sans affichage, dont `clearance.gd`, `threats.gd` et `genesis.gd` ; images des trois issues, du film, des réglages et du ciel. Sur la copie de 83 286 astres : 60 images/s en cabine, 59 pendant une alerte ; le déclenchement coûte une image d'environ 50 ms. Non vérifié : Windows, Mac modeste, sons, fréquence et difficulté des dangers en vraie partie.

## Version 0.22 : études visibles, carnet de défis et rythme (22 décembre 2026)

Demande du créateur : étudier sans sortir du laboratoire et sans effet immédiat, avec un compartiment où l'on voit l'étude ; barre du bas petite, en icônes, sans les Archives ; plus aucun message de création d'automate ; carnet de bord transformé en défis à valider, avec des avantages ; 15 à 25 heures de jeu ; « Archives » devient « Atlas ». Rien n'est encore validé par le créateur.

- **Études.** Le coût part au début et revient si la feuille est retirée. `economy.studies` est sauvegardé ; une étude continue quand le jeu est fermé. `main.study_places` garde chaque étude dans sa chambre. Une loi s'annonce à la sortie du laboratoire, un plan s'affiche dans sa chambre avec « Y aller ». La clé de l'amplificateur est `click:<rang>` partout.
- **Barre.** 50 px de haut. Le nom et l'état apparaissent au survol, un point de laiton signale une action possible.
- **Automates muets.** `process_factory_launches` n'appelle plus `tally.report` et les arrivées automatiques n'allument plus de repère. Les astres sortent toujours des buses, selon le réglage « Buses ». L'écran « Population reconstruite » demeure à la fin d'une famille.
- **Carnet.** Touche C ou clic en haut à droite. Les trois défis du moment attendent maintenant d'être validés. Les défis au long cours reprennent les compteurs existants : une ancienne partie en trouve plusieurs déjà réussis. Les autres compteurs partent de zéro.
- **Rythme.** `YIELD` 5 → 12 et `WORK` 0,45 → 0,25. Coûts, quotas et sauvegardes inchangés. Un assemblage manuel dure au moins 5 s pour rester visible.

Vérifié : vingt-huit tests sans affichage, dont `studies.gd` et `challenges.gd` ; images du laboratoire, de la barre, du carnet, des avantages et de l'Atlas ; 60 images/s en cabine sur la copie de 83 286 astres. Non vérifié : Windows, Mac modeste, durée et intérêt des défis en vraie partie.

## Version 0.23 : simplification visuelle (22 décembre 2026)

Demande du créateur, avec une image de référence pour les boutons : rendre le jeu « beaucoup plus simple visuellement », car « il y a trop de détail dans l'arche » ; reprendre la simplicité de l'image dans toutes les interfaces ; remplacer le bleu électrique. Rien n'est encore validé par le créateur. Cette section remplace les descriptions de matériaux, de décor et de langage visuel des sections plus anciennes.

- **Interface.** `frost.gdshader` floute la scène derrière chaque panneau. `interface.gd` : `screen` (panneau), `floating` (bouton posé sur la scène), `action`, `tile`, `segments`, `icon_action`. Palette : `WHITE`, `MUTED`, `SAGE` (agir, avancer), `SAND` (rang, récompense), `GOLD` (ce qui manque). Un seul bouton plein par écran.
- **Écrans allégés.** Sous-titres, encadrés et fiches techniques retirés de la Fonderie, des Automates, du laboratoire, du Big Bang, des réglages, du registre et des tiroirs. L'Atlas et les feuilles du laboratoire ne sont plus en papier. Le registre n'affiche plus l'ancien historique ni le ciel actuel par famille ; les données restent sauvegardées.
- **Arche.** Murs, plafond et sol unis. Retirés : grilles, laiton, planisphère, motifs incrustés, verrous, liserés lumineux, une jardinière par pôle. La frise n'apparaît qu'avec les familles étudiées. Chêne conservé : anneau du sol, banquette, plan du laboratoire, Atlas.
- **Machines.** Mêmes informations (rang, activité, matière), corps blancs sans ornement, pupitres en plaque arrondie (`machines.slab`). L'Atlas, que le créateur adore, garde son arche, son laiton et son livre. `space.CYAN` devient `space.GLOW`, une lumière chaude.
- **Buses.** Les lamelles rentrent dans la lèvre du tube ; ouverte, une buse est un anneau lisse.
- **Bleus conservés.** Ceux du ciel et des astres (étoiles massives, planètes, nébuleuses) : ils sont physiques.

Vérifié : vingt-huit tests sans affichage ; images de tous les écrans, des deux pôles, du corridor et de chaque machine ; 60 images/s en cabine sur la copie de 83 286 astres, verre dépoli compris. Non vérifié : Windows, Mac modeste, coût du flou sur une carte graphique faible.

## Version 0.24 : sciences, anciennes parties, fluidité, écrans larges, Steam (22 décembre 2026)

Demande du créateur : « continue sur la suite du plan ». Rien n'est encore validé par lui.

- **Textes scientifiques.** Relus un par un ; les affirmations fausses ou trop sûres sont corrigées. Source de chaque chiffre dans [sources.md](sources.md). Les quotas n'ont pas changé.
- **Anciennes sauvegardes.** `old_saves.gd` reconstruit les formats 0.5 à 0.18, les charge, ouvre les écrans, réenregistre et compare. Essayé aussi sur des copies des dix anciennes parties du créateur.
- **Mouvements des astres.** `gravity_tree.gd` range l'octree dans des tableaux compacts (même résultat à 5 × 10⁻⁷ près). `rocks.gd` répartit la gravité et les distances dans le temps, et replace une image sur quatre les astres situés derrière le joueur. Sur la copie de 83 286 astres, sans limite d'images : 10,3 ms par image avant, 5,2 ms après (Apple M5).
- **Graphismes « Légers ».** `main.graphics_level()`, clé `comfort.light`. Image 3D à 70 %, 160 astres détaillés, verre uni (`glass_plain.gdshader`). `watch_pace` baisse le réglage d'un cran après deux mesures de six secondes sous 38 images/s, jamais si le joueur a choisi lui-même (`comfort.graphics_chosen`).
- **Écrans larges.** `window/stretch/aspect` vaut `keep_height`. L'interface reste dans 1440 × 880, centrée ; la scène et les fonds débordent (`frame.gd`). Toute position de souris passe par `make_input_local`.
- **Ciel au télescope.** Il s'assombrissait dès qu'on zoomait. Le rendu Compatibility ne convertit aucune couleur : `horizon_sky.gdshader` et `horizon_lens.gdshader` travaillent tous deux en valeurs d'écran. Contrôle : `telescope_light.gd`, avec une fenêtre.
- **Distances.** Milliers groupés, puis « 374 millions d'al ».
- **Steam.** Textes proposés, captures et visuels : [steam-page.md](steam-page.md), `tools/steam_captures.gd`. Avertissement sur les éclairs au menu.

Vérifié : trente et un tests sans affichage, puis cinq relancés après la correction du télescope, et `telescope_light.gd` ; images 16:9 de tous les écrans principaux ; 60 images/s en cabine ; application macOS exportée et lancée dans un dossier utilisateur isolé. Non vérifié : Windows, vrai ordinateur modeste (l'allègement automatique n'est testé qu'avec des durées simulées), partie complète jouée par une personne.

## Version 0.25 : regard à la souris, télescope, carte et audit complet (23 décembre 2026)

Demande du créateur : la souris dirige la caméra ; carte et vue d'observation presque entièrement refaites ; un mode d'observation sans aucune interface, par défaut ; un meilleur zoom, surtout sur un astre fixé ; puis plusieurs agents pour auditer, tester et améliorer tout le jeu.

- **Regard à la souris.** `gaze.gd`. La souris est capturée à bord et au télescope nu. Alt, un écran, un tiroir ou la perte de focus rendent le curseur. Réglages « Souris » (Regard, Curseur) et « Sensibilité », clés `comfort.free_mouse` et `comfort.gaze_pace`. Pendant la visée, `main._input` place chaque clic au centre de l'image (`gaze.CENTER`). Jamais de capture dans un script de test. Molette à bord : loupe jusqu'à ×3,4 (`space.magnify`). Tangage de −64° à 58°.
- **Télescope.** `observatory.gd` et `stage.gd`. Rien à l'écran par défaut, sauf un point de visée qui s'efface et une phrase aux trois premières visites (`comfort.scope_visits`). L'astre visé part de sa taille réelle et grandit devant le vrai ciel, sans cadre ni coupure. Éloigner la molette rend la main au ciel. En zoomant sur un gros objet, la vue rapprochée prend le relais seule. Galaxies : détail propre à la vue rapprochée (`close` dans `galactic.gdshader`) et ciel assombri derrière. Trou noir : disque vu presque par la tranche. On arrive toujours du côté éclairé.
- **Choix d'un astre.** `rocks.glimpse()` ne regarde que les astres modélisés et sert au survol. `rocks.choose()` parcourt tout l'univers et sert au clic, puis une fois par geste de molette. `rocks.bearings` garde la direction de chaque point, ce qui écarte presque tout le ciel sans relire les astres : environ 10 ms sur 83 000 positions, contre 100 avant. Toute écriture dans `faint_entries` doit tenir `bearings` à jour.
- **Molette.** Dès le deuxième cran, elle rejoint l'astre visé (`CATCH`). Sans astre, le ciel grossit jusqu'à ×32 (`FULL`) et montre des volutes plus fines (`deep`).
- **Carte.** `universe_map.gd` : disque en relief dans sa propre vue 3D, préparée par tranches de 2,6 ms. Les anneaux sont des nappes de lumière, pas des traits.
- **Halos.** Les effets additifs (`star_corona`, `stellar_shell`, `pulsar_beam`, `passage_tail`) écrivent une opacité égale à leur éclat : même lumière à bord, et aucun disque noir dans une vue à fond transparent.

### Audit par huit agents

Chaque agent a travaillé sur sa propre copie. Les différences ont été relues, puis réunies une à une ; les tests ont été relancés sur l'ensemble. Principales corrections :

- **Économie.** Les familles complètes étaient comptées une fois de plus à chaque lancement du jeu (+5 % de production à chaque fois) : `load_game` recalcule la liste et répare les parties touchées. Matière récoltée au clic : 0,75 % d'une seconde de production s'y ajoute (`HAND`). Paliers 9 à 12 moins chers à la suite. Stock hors ligne à partir de cinq minutes d'absence (`OFFLINE_FROM`), le meilleur est gardé. Durées simulées : 19 h typique, 15 h assidu, 47 h sans Big Bang.
- **Sauvegarde.** La taille écrite est vérifiée avant de remplacer le fichier : un disque plein détruisait la partie. Une version plus récente se charge et l'original est gardé en `.recente`. Deux fenêtres ouvertes : la dernière lancée signe `arche-19.json.session`, l'ancienne n'enregistre plus. Une alerte interrompue revient au lancement suivant ; le film de fin interrompu aussi, une seule fois.
- **Début de partie.** `main.first_step()` donne une seule consigne à la fois jusqu'au premier débris. Les touches affichées suivent le clavier (`walk_keys`).
- **Laboratoire.** Première énigme réécrite, avec un conseil par erreur (`Research.atom_advice`). Les 82 énigmes ont été jouées par script ; une dizaine de schémas refaits. Une énigme reportée revient une invitation sur deux.
- **Dangers et rencontres.** Fissures seulement sur des vitres dégagées (`BAYS`). Un danger attend si la fenêtre n'est pas au premier plan. Prime de réparation : 15 s de production, contre 60. R rejoint le levier, puis le tire.
- **Interface.** `fit_line` évite les textes coupés. Entrée vaut le bouton principal (métadonnée `main`), sauf pour le Big Bang. Les flèches changent de famille, de feuille ou de page. « Quitter » dans les réglages, plein écran mémorisé.
- **Arche.** Pieds de collerette, plinthes, corridor surexposé, objets du laboratoire posés. Les pupitres disent quoi faire et à quel prix.
- **Fluidité.** Relevé du ciel pour la sauvegarde : moins de 1,5 ms contre 21. `layout_records` et `families` suivent `objects` : passer par `forget_object` pour retirer un astre. Portraits pris un par un au démarrage.
- **Télescope et carte.** Une seule courbe d'approche et de retour (`pace`), que l'on peut interrompre. Un lot groupé ne brûle plus la brume de la carte (`add_haze` regroupe les nappes et plafonne leur somme).
- **Atlas.** Cinq chapitres (`Atlas.CHAPTERS`), images propres à chaque étape de vie d'une étoile, teintes accordées au vert sauge. Une naine rouge s'éteint sans nébuleuse, au télescope comme dans l'Atlas.
- **Lancements.** Aucun débris ne traverse plus la coque quand l'Arche a tourné. Un envoi place ses premiers astres derrière une vitre, écartés les uns des autres (`company`, `clear_view`), et réduit un peu leur taille montrée pour les gros lots (`shown_angle`). Ni la taille ni l'orientation ne sautent à la pose (`facing`). Le débris se voit dans le rail comme les autres charges. `welcome_light` éclaire l'astre du côté du joueur à son arrivée : il pouvait apparaître comme un disque noir. Reste : quelques recouvrements brefs sur les lots « Max », et 5 des 12 premières géantes gazeuses visibles sur un lot de 50.

Vérifié le 23 décembre 2026 sur l'ensemble réuni : 35 tests sans fenêtre, `telescope_light.gd` avec fenêtre, planches de tous les écrans, de l'Atlas, des machines, de la carte et des lancements. Copie de 83 286 positions, Apple M5 : 60 images/s en marchant, au télescope, sur la carte et pendant les tirs ; 1 % des images les plus lentes à 22 ms au plus. Un tir de 50 et la première ouverture de la carte gardent une image longue (0,1 et 0,2 s). Ciel de fin comparé en images à la 0.24 : identique. Application `dist/Matiere-0.25.app` exportée, lancée neuve et avec une copie de partie, sans erreur. Images Steam refaites, sauf les deux rencontres et les films. **Non vérifié :** vraie souris et pavé tactile, écoute des sons, Windows, Mac moins puissant.

Les points laissés en l'état dans la 0.25 sont traités dans la 0.26.

## Version 0.26 : petits réglages (23 décembre 2026)

Demande du créateur : poursuivre le plan et faire les petits réglages listés dans le point d'étape de la 0.25.

- **Grands paliers du Collecteur.** À partir du niveau 9, un palier se construit en trois étapes (`economy.collector_step`). Chaque étape donne +15 % de production jusqu'au palier. Leur prix total augmente de 13 % (facteur 2 au lieu de 1,77) pour garder la même durée de jeu. Avec huit Big Bang, la plus longue attente simulée passe de 42 à 9 min. Sans aucun Big Bang, elle atteint encore 76 min. La colonne, le pupitre, la barre et le carnet comptent les étapes.
- **Énigmes.** Les treize énigmes à choix demandent une réponse et sa conséquence ou sa preuve (`ask`, `proofs`, `solution` à deux valeurs dans `experiments.gd`) : neuf combinaisons au moins, et un message unique qui ne dit pas laquelle des deux est fausse.
- **Brouillons.** Une énigme commencée est gardée dans la sauvegarde (`comfort.drafts`), jusqu'à sa résolution.
- **Vitesse ×30.** Réservée aux sources (`OS.is_debug_build()`), dans les réglages comme dans `economy.speed()`.
- **Astronaute du menu.** `drifter.gd` le modèle en 3D. `astronaut.png` n'est plus utilisé et les deux préréglages d'export l'excluent.
- **Télescope sans instruments.** Un clic sur l'astre cadré mène au suivant du système, lunes comprises, puis ramène à l'étoile (`observatory.neighbour`).
- **À-coups.** `warmup.gd` prépare aussi le canon déployé, son éclair, sa lueur et une carte miniature (`rehearse` dans `launcher.gd` et `universe_map.gd`).
- **Carte évolutive.** Demande du créateur : plus on avance, plus la carte doit ressembler à l'univers. Elle passe du nuage de poussière au système planétaire, à la galaxie spirale, puis à la toile cosmique ; l'étape est écrite sous le nombre d'astres (`stage_text`). La maturité d'une région (`mature`) est la moyenne, en ordres de grandeur, de ce que le joueur a envoyé dans ses familles. `map_cosmos.gd` dessine 68 000 grains de poussière et range étoiles et galaxies dans les bras et la toile : leur direction change sur la carte, jamais leur distance. Un grain n'est pas un astre et ne se clique pas. Chaque région reçoit sa place sur le disque (`divide`, `ROOM`), sans changer l'ordre des distances.
- **Détails.** « Segoe UI » dans la police de la cabine pour Windows. On contourne le pupitre de la Fonderie au lieu de le traverser (`DESK_RADIUS`). Les captures Steam des rencontres sont recadrées et refaites.

Vérifié le 23 décembre 2026 : 35 tests sans fenêtre, dont de nouveaux contrôles pour les étapes, les brouillons et le tour d'un système ; `telescope_light.gd` avec fenêtre ; images du menu, du pupitre, de la barre, des énigmes et de la carte à six moments de la partie, dont deux prises depuis l'application exportée. Copie de 83 286 positions, Apple M5 : 60 images/s ; premier tir de 50 à 24 ms au pire (0,1 s avant), ouverture de la carte à 63 ms (0,2 s avant). Durées simulées dans [donnees-actuelles.md](donnees-actuelles.md). Application `dist/Matiere-0.26.app` exportée, lancée neuve et avec une copie de partie, sans erreur ; le réglage ×30 et l'ancienne image en sont absents. **Non vérifié :** partie complète jouée par une personne, vraie souris et pavé tactile, écoute des sons, Windows, Mac moins puissant.

## Version 0.27 : pierre, couleur, médaillons et activité constante (24 décembre 2026)

Demande du créateur : rendre plus claire la rangée de médaillons du plafond, remettre la pierre blanche à éclats sur les machines, donner du corps à une Arche « juste blanc et blanc », et garantir que le joueur n'a jamais plus de cinq minutes sans rien à faire.

- **Pierre.** Le motif 7 de `finish.gdshader` est le grès émaillé des versions 0.20 à 0.22, repris à l'identique (`@gres`). L'arche de l'Atlas n'a pas changé.
- **Arche.** Allège vert-gris (`@allege`), contours de baies et soufflets sombres (`@trait`), plafond feutré (`@voute`), sol sable à éclats (`@sol`). Aucun objet ajouté.
- **Médaillons.** `hull.show_collection()` montre les 18 places dès la première rencontre étudiée, sous le titre « ASTRES RENCONTRÉS · n / 18 ». Les viser affiche leur nom et leur état (`main.encounter_text`), un clic relit les faits (`main.show_encounter`). Identifiants de visée : `space.BADGE` + famille.
- **Étapes adaptées.** `economy.plan_collector()` fixe le nombre d'étapes d'un palier selon la production. Les étapes déjà payées en 0.26 sont conservées (trois étapes).
- **Tâches de bord.** `duties.gd` : gouttes à attraper en marchant et en sautant, éclats à désintégrer derrière la vitre, anneau du Collecteur à arrêter dans la bande verte, suite de vitrines à refaire aux Automates, comparaison de tailles à l'Atlas. Une seule à la fois, jamais pendant un danger, un tir ou une rencontre. Rien n'est sauvegardé, sauf le compteur du défi « Bon équipage ».
- **Bandeau.** `missions.now()` choisit l'action la plus utile : tâche en cours, défis à valider, puis construction, plan ou étude payable. Un clic y conduit.

Vérifié le 24 décembre 2026 : 36 tests sans fenêtre, dont `duties.gd` (nouveau) ; images de l'Arche, des machines, des cinq tâches et des médaillons ; copie de 83 286 positions, Apple M5 : 60 images/s en cabine et pendant les éclats. Le départ des gouttes garde une image de 50 ms. Non vérifié : l'agrément et la difficulté des tâches avec une vraie souris, leurs sons, Windows, un Mac modeste.

## Version 0.28 : l'Atlas, livre ancien, et objets bien posés (24 décembre 2026)

Demande du créateur : un vrai livre ancien réaliste, qui contient toute l'histoire du monde, et de l'attention aux détails (pied du Big Bang dans le mur, arche plus large que la table de l'Atlas).

- **Livre.** Modelé dans `tome.gd`, d'après des photos de la Chronique de Nuremberg (1493) : cuir, nerfs, coins et fermoirs de laiton, tranche, signet. Aucun modèle téléchargé. Ses formes sont partagées entre l'Arche et la lecture (`mold`).
- **Récit.** Le livre vient de l'Ancien Monde. Dans la faille, son encre a pâli ; chaque page de `chronicle.gd` revient quand le joueur recrée ce qu'elle décrit (`need`). La dernière, « Le Nouveau Monde », donne les chiffres de sa partie, face à une page à écrire. Les anciennes fiches forment les chapitres suivants ; leurs identifiants n'ont pas changé.
- **Lecture.** `reader.gd` ; `main.page_spec()` décrit chaque page à l'imprimeur. La double page suivante est imprimée d'avance. `state.comfort["chronicle"]` retient les pages déjà vues : une page revenue est annoncée dans le bandeau, et le livre s'ouvre dessus.
- **Objets bien posés.** Big Bang avancé de 22 cm, table de l'Atlas élargie. Corrigés aussi : les bras des pupitres qui s'arrêtaient dans le vide, l'étrier de la sphère de Matière, le ciel de l'Atlas sans attache, l'écran des Automates plus large que son socle. `placements.gd` contrôle le tout ; il a été vérifié sur une copie où ces défauts étaient remis.
- **Polices.** Hoefler Text sur Mac ; Palatino Linotype ou Georgia ailleurs. L'aspect des pages sous Windows n'a pas été vu.

Vérifié le 24 décembre 2026 : 38 tests sans fenêtre, `atlas_preview.gd` avec fenêtre (179 pages), images de la lecture et de toutes les machines sous plusieurs angles. Apple M5 : lecture à plus de 110 images/s sans limite, ouverture du livre et pages tournées sous 40 ms. Non vérifié : le bruit de feuille à l'oreille, Windows, un Mac modeste. Les images Steam montrent encore l'ancien Atlas.

## Version 0.29 : images de l'Atlas et bureau du laboratoire (24 décembre 2026)

Demande du créateur : astres en haute qualité et sans filtre, transition parfaite entre les pages, refonte totale des dessins de physique et de collecteurs, aucune page vide une fois tout découvert ; au laboratoire, les mêmes dessins, et des feuilles de papier sur le bureau à la place d'une interface, avec une vue qui se penche.

- **Astres.** 49 portraits pris sur les modèles du jeu (`atlas_portraits/`), affichés avec leurs couleurs exactes : la page éclaire le papier, jamais l'image. Seule l'ombre de la feuille qui passe les assombrit.
- **Dessins.** Toutes les planches des lois, des collecteurs, des machines et des expériences sont refaites (`plates.gd`), au trait et au lavis, une par découverte.
- **Pages.** Plusieurs feuilles peuvent voler à la fois, un changement de chapitre en tourne jusqu'à cinq, et une feuille peut revenir sur ses pas. La page qui se pose ne bouge plus d'un pixel. Une double page d'avance est imprimée de chaque côté.
- **Pages sans contenu.** Les chapitres impairs finissent sur une page de conclusion au lieu d'une page à écrire.
- **Bureau.** `space.lean_over()` penche la caméra. Les feuilles sont des objets de l'Arche (`paperwork.gd`) : elles restent où le joueur les laisse tant que le jeu est ouvert, sans être sauvegardées. Clic : prendre en main ; glisser : déplacer ; lâcher sur un cadre : étudier ; molette ou flèches : feuille suivante ; Échap : reposer, puis se redresser. La première fois, le tas s'étale tout seul. Bureau au repos et joueur ailleurs, il ne calcule rien.
- **À-coup supprimé.** La vignette du trou noir figeait l'image 90 ms peu après l'arrivée ; elle est prise au chargement.

Vérifié le 24 décembre 2026 : 38 tests sans fenêtre, `atlas_pages.gd` (210 pages) et `atlas_preview.gd` avec fenêtre, feuilletage très rapide filmé image par image, bureau photographié avec 1 à 23 feuilles et en écran large. Apple M5 : aucune image au-dessus de 13 ms au bureau, 47 ms au pire au changement de chapitre. Non vérifié : une vraie souris, les sons à l'oreille, Windows, un Mac modeste. Les images Steam montrent encore l'ancien Atlas et l'ancien laboratoire.

## Version 0.30 : retours de cinq designers (25 décembre 2026)

Demande du créateur : faire juger le jeu par des agents designers qui s'appuient sur des jeux à grand succès, puis appliquer leurs retours. Cinq domaines : première heure, boucle de jeu, direction artistique, interface, sensations.

- **Chaque astre compte.** Les échelons remplacent l'ancien bonus de 25 % : un par zéro de plus dans une famille, +1 % à l'un des cinq métiers. Onglet « Échelons » du Carnet. Dès le deuxième Big Bang, le joueur choisit la nature de son univers, qui double un métier. Les étoiles massives et solaires meurent et créditent leurs résidus. Les rencontres offrent un cadeau propre à leur famille.
- **Première heure.** Le joueur tire lui-même le levier devant la faille. L'atome allume la sphère sans fenêtre. Aucune bulle avant le premier tir. La Fonderie arrive avec le plan des débris. Le premier vol se regarde sans interface : débris grand, centré, suivi du regard (`launch_body(..., premiere)`, `first_flight`), puis le ciel s'éveille autour de lui.
- **L'Arche ralentit pendant une présentation** (`rocks.hold_course`). À 3 m/s, un débris posé à vingt mètres passait derrière la cloison avant d'avoir été vu. La durée d'un envoi couvre aussi toute sa présentation : un astre lourd ne change plus de taille d'un coup.
- **Une seule action à la fois.** Bandeau avec la touche Entrée, qui y va puis agit. Défis en chiffre sur l'icône du Carnet. Seules les familles connues et la suivante sont nommées. Le Registre s'ouvre par L.
- **Lumière.** `space.follow_sky` accorde l'éclairage de l'Arche au ciel, `finish.gdshader` pose des ombres de contact, les machines éclairent autour d'elles. Ciel de milieu de partie calmé. Le ciel achevé n'a pas changé.
- **Sons.** `choir.gd` : une voix par famille présente, cloche à l'arrivée, silence avant l'éclair d'une supernova, fanfare d'une famille complète. Réglage « Voix de l'univers ».
- **Deuxième lecture.** Les mêmes designers ont rejugé la version corrigée, et leurs nouvelles remarques ont été appliquées : univers au choix rendus équivalents, naissances limitées à la moitié d'un objectif, nappes sonores qui ne battent plus, ciel qui se lève derrière le premier débris, ombres liées à la présence des machines, lumière qui mûrit toute la partie, bandeau muet pendant une alerte, un seul bouton plein par écran, familles à venir tues partout.
- **Écarté.** La reconstruction automatique après un Big Bang contredit « le Big Bang fait repartir de zéro ». Le halo reflété dans les vitres contredit les vitres invisibles de face. L'épreuve hors ligne reste en un seul essai, comme demandé à l'origine ; elle ne bloque plus le Big Bang.

Notes des designers sur 10, première puis deuxième lecture, données avant les dernières corrections : première heure 6 puis 7,5 ; boucle de jeu 6 puis 7,5 ; direction artistique 6,5 puis 7,5 ; interface 6,5 puis 8 ; sensations 6 puis 8. Ce sont des avis d'agents, pas de joueurs.

Vérifié le 25 décembre 2026 : 39 tests sans fenêtre, dont le nouveau `first_hour.gd` ; `atlas_pages.gd` et `atlas_preview.gd` avec fenêtre ; images de l'Arche, du premier vol et des écrans ; 60 images/s sur une copie d'une grosse partie (Apple M5, réglage « Fluides »), une image de 82 ms au premier tir de dix. Non vérifié : une partie jouée par une personne, les sons à l'oreille, une vraie souris, Windows, un Mac modeste.

Proposé et non fait : taille du texte et mouvements réduits dans les réglages, manette, dernier plan du film de fin.

## Version 0.31 : fenêtre des premières créations (25 décembre 2026)

Demande du créateur : l'information donnée quand on crée un objet jamais créé doit être mise en avant, dans une fenêtre que le joueur est obligé de lire.

- **Fenêtre.** `first_sight.gd` : grande image de l'astre, ce que c'est, l'astre réel dont il porte le nom, la page que l'Atlas retrouve. Une par famille, plus 51 Pegasi b pour la deuxième géante gazeuse.
- **Lecture obligatoire.** Ni croix, ni Échap. Le bouton « Continuer » s'allume après 4 à 7 secondes selon la longueur du texte (`PACE`, `WAIT`), puis clic, Entrée ou Échap ferment.
- **Moment.** Elle s'ouvre 2,5 s après l'arrivée de l'astre, jamais pendant une alerte, un trajet ou un autre écran. Le premier débris garde son vol sans interface ; sa fenêtre vient ensuite.
- **Une seule fois.** `comfort.presentes` retient ce qui a été lu, tous univers confondus ; `comfort.a_lire` ce qui reste dû, même si le joueur quitte. Une ancienne partie ne revoit pas ce qu'elle a déjà lancé. Après un Big Bang, un relancement garde sa petite note.

Vérifié : 39 tests sans fenêtre, dont `first_hour.gd` pour les 19 fenêtres ; enchaînement réel du tir au clic, filmé avec fenêtre. Non vérifié : l'effet sur un joueur qui enchaîne vite les nouvelles familles.

## Version 0.32 : la lumière vient des astres (25 décembre 2026)

Demande du créateur : la couleur de l'univers arrive très progressivement, et seulement avec une justification scientifique liée aux objets envoyés.

- **Noir au départ.** Les familles 0 à 6 (débris à géantes gazeuses) et les trous noirs ne donnent aucune lumière au fond du ciel. Avant la première étoile, on ne voit que les objets envoyés.
- **Une source par lumière** (`horizon.grow`, `horizon.tints`). Naines rouges : points rouges. Étoiles orangées puis solaires : poussière éclairée, brune. Étoiles massives : hydrogène rouge et reflets bleus. Nébuleuses planétaires : oxygène vert. Systèmes : bande lumineuse. Galaxies et amas : galaxies du fond.
- **Progressif.** Chaque part suit le logarithme de la quantité envoyée, et la lumière monte de 0,012 par seconde (`DAWN`).
- **Teintes par Big Bang supprimées** : elles étaient arbitraires.
- **Fenêtre de première création** : une phrase dit ce que l'astre change au ciel, et pourquoi (`first_sight.SKY`).
- **Carte** : la poussière reste grise tant qu'aucune étoile ne l'éclaire.
- **Ciel achevé inchangé** : huit vues comparées à la 0.30, écart nul sur chaque pixel.

Limite : les objets sans étoile restent visibles parce que les projecteurs de l'Arche les éclairent ; ce n'est dit nulle part dans le jeu.

## Version 0.33 : verser au lieu d'attendre (25 décembre 2026)

Retour du créateur : « pourquoi ça me dit tout le temps d'attendre », puis « modifie pour que ça soit plus clair ». Dans sa partie, le niveau 20 était coupé en 33 étapes à +1,4 %, avec un temps d'attente faux (112 s annoncées, 186 s réelles).

- **Versement libre** dès le niveau 4 (`collector_paid`, `collector_pour`, `upgrade`). Un clic verse toute la réserve, ou seulement ce qui manque pour finir. La jauge, la colonne et la production montent aussitôt.
- **Un seul chiffre** : « Niveau 20 · 47 % » sur le pupitre, dans la barre et dans la bulle. Plus d'étape ni de « Dans 2 min ». Les six étapes envisagées ont été écartées : un pourcentage suffit.
- **Réglage du Collecteur** : la tâche de bord fait avancer la jauge (`collector_gift`).
- **Durées justes** au laboratoire : la dépense des automates est mesurée (`net_income`).
- **Anciennes parties** : la part déjà payée en étapes est convertie au chargement.

Vérifié : 39 tests sans fenêtre, cinq profils simulés (15,1 à 22,0 h avec huit Big Bang, 19,1 h avec quatre, 39,8 h sans ; aucune attente de plus de 5 min), durées annoncées contre réelles sur une copie de la partie du créateur, images du Collecteur avant et après versement. Non vérifié : partie jouée par une personne, Windows.

Limite : un clic vide la réserve ; qui économise pour un lancement ne doit pas verser.

## État fonctionnel

| Domaine | Présent dans le prototype | Reste à confirmer ou améliorer |
|---|---|---|
| Intro | Menu, destruction, faille, premier atome | Mise en scène, audio, immersion, rythme et tutoriel |
| Vie à bord | Rencontres, dangers et réparations, cinq tâches de bord, carnet de défis et avantages, collection de 18 familles | Fréquence et difficulté des dangers et des tâches, à juger en jouant |
| Arche | Deux pôles, corridor, baie panoramique, bureaux et machines, accès progressif | Finitions, cohérence visuelle de tous les angles, collisions et lisibilité des stations |
| Économie | 35 technologies, 18 quotas, fabrication par lots, prestige en cinq branches, automatisation | Durée réelle avec des joueurs ; seule la simulation est conforme |
| Énigmes | 82 expériences en sept façons de jouer, par invitations ; réserve hors ligne chronométrée | Difficulté et clarté réelles, à observer avec des joueurs |
| Animation | Assemblage GPU, modèle solide, canon manuel, sorties automatiques, mouvements des corps | Cohérence visuelle des gros lots |
| Univers | Positions sphériques, rendu multi-échelle, carte en relief, télescope sans interface, approche continue, galaxies et trous noirs procéduraux | Occultations, diversité des systèmes spontanés |
| Gravitation | Inertie, gravité à résolution variable, octree, orbites liées ou libres, perturbations, anciennes orbites restaurées | Captures spontanées observables, validation sur des conditions physiques réalistes et performance à grande population |
| Évolution stellaire | Géantes, nébuleuses, supernovae, résidus, récompenses et fiches | Avis du créateur |
| Laboratoire | Feuilles de papier sur le bureau, vue penchée, cadres d'étude | Avis du créateur |
| Atlas et patrimoine | Livre ancien en relief, 26 pages d'histoire du monde, portraits sans filtre, planches redessinées, découvertes nommées, carte | Avis du créateur |
| Final | Film de sept tableaux, bilan, retour à l'observatoire | Avis du créateur, musique comprise |
| Sauvegarde | Reprise versions antérieures, snapshot compact, écriture atomique, copie de secours, formats 0.5 à 0.18 testés | Formats antérieurs à la 0.5 |
| Livraison | Application macOS exportée, préréglage Windows, crédits | Fichier Windows, signature Apple, compte Steam, tests matériels |

Il n'existe pas d'audit complet donnant un pourcentage fiable d'achèvement commercial. Le prototype permet une boucle de jeu jusqu'à une victoire fonctionnelle, mais la qualité finale et la durée cible ne sont pas validées.

## Priorités de reprise

1. **Retours du créateur** sur la 0.33 (versement dans le Collecteur), la 0.32 (lumière du ciel), la 0.31 (fenêtre des premières créations), la 0.30 (premier vol, échelons, choix de l'univers, voix, lumière), la 0.29 (bureau du laboratoire, planches et portraits de l'Atlas, pages qui tournent), la 0.28 (récit du livre), la 0.27 (tâches de bord, couleurs de l'Arche), la 0.26 (étapes du Collecteur, énigmes à deux réponses, astronaute), la 0.25 (regard à la souris, télescope, carte), la 0.24 (graphismes légers, écrans larges, textes et images Steam), la 0.23 (simplification de l'Arche et des écrans), la 0.22 (études, carnet, rythme) et la 0.21 : dangers, cinématique et répartition du Big Bang, sons, puis énigmes, supernovae, final et musique.
2. **Windows.** Télécharger le modèle d'export de Godot 4.5.1 (archive officielle de 1,3 Go, accord du créateur nécessaire), produire le `.exe`, jouer sur un vrai PC, dont un modèle modeste.
3. **Partie complète.** Faire jouer une ou plusieurs personnes du début à la fin et comparer aux durées simulées.
4. **Sortie Steam.** Suivre [steam.md](steam.md) : comptes, signature, déclaration IA.

Les priorités s'adaptent à la prochaine consigne du créateur. Ce document décrit le travail restant, sans présumer de nouvelles exigences.

## Attention aux documents historiques

Le README de jeu contient plusieurs sections datées. Par exemple, la section 0.17 explique la formation de systèmes attribués, remplacée en 0.18 par des conditions orbitales libres. L'ancien texte de campagne explique un coût de cinq points au Big Bang, alors que le script actuel crédite les points et les dépense dans les branches. Les simulations Python 0.2/0.3 et les durées Godot 0.10/0.14 sont des références historiques. Les 72 énigmes historiques sont reprises en 0.20 sous une forme jouable adaptée ; leurs règles de déblocage et de points d'origine ne s'appliquent pas. Consulter le code et [direction-actuelle.md](direction-actuelle.md) avant de reprendre une mécanique.

## Démarrage conseillé pour une nouvelle instance

Lire `CLAUDE.md`, le README et les documents de reprise, puis ouvrir le projet dans Godot. Exécuter le test des deux pôles. Vérifier les fichiers touchés par la prochaine tâche dans [architecture.md](architecture.md), contrôler les changements Git et produire une nouvelle version Mac quand le créateur demande une mise à jour jouable. Documenter les résultats et les hypothèses pour permettre la prochaine reprise, avec les liens vers les fichiers concernés.
