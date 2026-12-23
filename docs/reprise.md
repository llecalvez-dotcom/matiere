# Passation du projet à Claude Code

## Point de référence

Version 0.25.0, branche `refonte-visuelle`, poussée sur GitHub le 23 décembre 2026 à la demande du créateur. Dépôt GitHub (public) : https://github.com/llecalvez-dotcom/matiere. La branche `main` contient encore la 0.19.0 (commit `86a4257`).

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
| Collecteur | 35 paliers | Niveau = part du prochain palier déjà en stock ; teinte et débit suivent le palier ; réservoirs ajoutés aux paliers 6, 13, 20 et 28 |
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
| Collecteur | Vider le filtre (5 s de production, une fois par minute), alerte « finançable » | Construire le palier |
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

**Laissé en l'état, à décider avec le créateur.** Treize énigmes à choix se trouvent en trois ou quatre essais, sans pénalité. Vingt attentes de 20 à 35 min entre certains paliers du collecteur. « Vitesse de test ×30 » encore visible dans les réglages. Sans interface, le télescope ne permet pas de viser les planètes de l'étoile fixée. Le brouillon d'une énigme ouverte n'est pas sauvegardé.

## État fonctionnel

| Domaine | Présent dans le prototype | Reste à confirmer ou améliorer |
|---|---|---|
| Intro | Menu, destruction, faille, premier atome | Mise en scène, audio, immersion, rythme et tutoriel |
| Vie à bord | Rencontres, dangers et réparations, carnet de défis et avantages, frise de 18 familles | Fréquence et difficulté des dangers, à juger en jouant |
| Arche | Deux pôles, corridor, baie panoramique, bureaux et machines, accès progressif | Finitions, cohérence visuelle de tous les angles, collisions et lisibilité des stations |
| Économie | 35 technologies, 18 quotas, fabrication par lots, prestige en cinq branches, automatisation | Durée réelle avec des joueurs ; seule la simulation est conforme |
| Énigmes | 82 expériences en sept façons de jouer, par invitations ; réserve hors ligne chronométrée | Difficulté et clarté réelles, à observer avec des joueurs |
| Animation | Assemblage GPU, modèle solide, canon manuel, sorties automatiques, mouvements des corps | Cohérence visuelle des gros lots |
| Univers | Positions sphériques, rendu multi-échelle, carte en relief, télescope sans interface, approche continue, galaxies et trous noirs procéduraux | Occultations, diversité des systèmes spontanés |
| Gravitation | Inertie, gravité à résolution variable, octree, orbites liées ou libres, perturbations, anciennes orbites restaurées | Captures spontanées observables, validation sur des conditions physiques réalistes et performance à grande population |
| Évolution stellaire | Géantes, nébuleuses, supernovae, résidus, récompenses et fiches | Avis du créateur |
| Atlas et patrimoine | Pages illustrées, découvertes nommées, carte et registre | Origine de `astronaut.png` à confirmer |
| Final | Film de sept tableaux, bilan, retour à l'observatoire | Avis du créateur, musique comprise |
| Sauvegarde | Reprise versions antérieures, snapshot compact, écriture atomique, copie de secours, formats 0.5 à 0.18 testés | Formats antérieurs à la 0.5 |
| Livraison | Application macOS exportée, préréglage Windows, crédits | Fichier Windows, signature Apple, compte Steam, tests matériels |

Il n'existe pas d'audit complet donnant un pourcentage fiable d'achèvement commercial. Le prototype permet une boucle de jeu jusqu'à une victoire fonctionnelle, mais la qualité finale et la durée cible ne sont pas validées.

## Priorités de reprise

1. **Retours du créateur** sur la 0.25 (regard à la souris, télescope, carte), la 0.24 (graphismes légers, écrans larges, textes et images Steam), la 0.23 (simplification de l'Arche et des écrans), la 0.22 (études, carnet, rythme) et la 0.21 : dangers, cinématique et répartition du Big Bang, sons, puis énigmes, supernovae, final et musique.
2. **Windows.** Télécharger le modèle d'export de Godot 4.5.1 (archive officielle de 1,3 Go, accord du créateur nécessaire), produire le `.exe`, jouer sur un vrai PC, dont un modèle modeste.
3. **Partie complète.** Faire jouer une ou plusieurs personnes du début à la fin et comparer aux durées simulées.
4. **Sortie Steam.** Suivre [steam.md](steam.md) : comptes, signature, astronaute du menu, déclaration IA.

Les priorités s'adaptent à la prochaine consigne du créateur. Ce document décrit le travail restant, sans présumer de nouvelles exigences.

## Attention aux documents historiques

Le README de jeu contient plusieurs sections datées. Par exemple, la section 0.17 explique la formation de systèmes attribués, remplacée en 0.18 par des conditions orbitales libres. L'ancien texte de campagne explique un coût de cinq points au Big Bang, alors que le script actuel crédite les points et les dépense dans les branches. Les simulations Python 0.2/0.3 et les durées Godot 0.10/0.14 sont des références historiques. Les 72 énigmes historiques sont reprises en 0.20 sous une forme jouable adaptée ; leurs règles de déblocage et de points d'origine ne s'appliquent pas. Consulter le code et [direction-actuelle.md](direction-actuelle.md) avant de reprendre une mécanique.

## Démarrage conseillé pour une nouvelle instance

Lire `CLAUDE.md`, le README et les documents de reprise, puis ouvrir le projet dans Godot. Exécuter le test des deux pôles. Vérifier les fichiers touchés par la prochaine tâche dans [architecture.md](architecture.md), contrôler les changements Git et produire une nouvelle version Mac quand le créateur demande une mise à jour jouable. Documenter les résultats et les hypothèses pour permettre la prochaine reprise, avec les liens vers les fichiers concernés.
