# Développement, tests et livraison

## Reprendre sur macOS ou Windows

Installer Git et Godot 4.5.1 standard. Installer les modèles d'export correspondant exactement à la version Godot depuis l'éditeur. Cloner le dépôt auquel le compte GitHub du développeur a accès.

```sh
git clone https://github.com/llecalvez-dotcom/matiere.git
cd matiere
godot --editor --path game
```

Utiliser le nom ou le chemin complet de l'exécutable Godot selon le système. Sur Mac, le chemin dans l'application est généralement `Godot.app/Contents/MacOS/Godot`. Dans le workspace Codex d'origine, il se trouvait dans `../engine/Godot.app/Contents/MacOS/Godot` relativement à la racine du dépôt. Le projet reste autonome sans ce dossier. F5 ou `godot --path game` lance le jeu.

Commandes en jeu : ZQSD/WASD pour marcher, Maj pour courir, Espace pour sauter, souris pour regarder (sans clic ; Alt rend le curseur), molette pour grossir, flèches pour tourner, Tab pour machine suivante, 1 à 6 pour les petites actions (deux fois : rejoindre la machine), R pour le levier ou la réparation, B pour baie, O pour télescope, M pour carte, L pour registre, C pour carnet, Échap pour les réglages/fermer. Au télescope : clic pour s'approcher, molette pour le zoom, clic droit ou Échap pour revenir au ciel, Espace pour les instruments, Tab pour l'astre suivant, V pour la visite guidée. Sans instruments, un clic sur l'astre cadré passe au suivant du système. « Vitesse de test ×30 » n'apparaît dans les réglages qu'en lançant le jeu depuis les sources ; une application exportée l'ignore, même si la sauvegarde l'avait activée.

## Batterie de vérification

Depuis la racine, exemple :

```sh
godot --headless --path game --script res://tests/two_poles.gd --quit-after 600
godot --headless --path game --script res://tests/gravity_field.gd --quit-after 600
godot --headless --path game --script res://tests/pacing_full.gd --quit-after 600
```

Vérifier le texte final, les assertions et les erreurs GDScript du journal, pas uniquement le code de sortie. Certains scripts de tests ont des chemins temporaires macOS (`/private/tmp`). Les adapter pour une exécution Windows si nécessaire.

| Test | Périmètre |
|---|---|
| `two_poles.gd` | Ouverture du corridor, machine fantôme, accès rapide sans achat distant, gravité non forcée et comète mobile |
| `gravity_field.gd` | Champ gravitationnel, comparaison Barnes–Hut/calcul direct |
| `experiments.gd` | Les 82 expériences : solutions, optimums, gestes à la souris, gains, invitations (`-- --photos <dossier> [codes…]` pour les images) |
| `stellar_life.gd` | Géantes, nébuleuse, supernova, résidus, plafonds et annonces (`-- --photos <dossier>`) |
| `finale.gd` | Film de fin, bilan, crédits et réglages (`-- --photos <dossier>`) |
| `finished_sky.gd` | Fond du ciel : croissance pendant la partie, ciel achevé inchangé après le film, reprise, recherche, aucun objet compté |
| `encounters.gd` | Rencontres (trajectoires hors de la coque, récompense unique), défis du moment, clic sur les galaxies, buses et vrais modèles |
| `accounts.gd` | Matière et quotas exacts pendant des milliers de gestes au hasard, reprises comprises ; familles complètes, stock hors ligne, grands nombres, plan de la Fonderie non payé |
| `studies.gd` | Études : durée, cadres, remboursement, absence du joueur, Big Bang ; bureau : éparpiller, déplacer, prendre, ranger, Échap, une planche et un texte à la bonne taille pour chaque feuille |
| `challenges.gd` | Carnet : paliers, validation unique, insignes, avantages, sauvegarde et Big Bang |
| `clearance.gd` | Rien ne traverse la coque : vols, livraisons, astres voisins, rencontres, essaims et queues ; réglage « Buses » |
| `threats.gd` | Dangers : délai, esquive depuis chaque baie, tir, impact, production, réparation et sauvegarde |
| `genesis.gd` | Big Bang : film, remise à zéro, répartition obligatoire, reprise après fermeture |
| `nouveautes.gd` | Déclenche tout de suite un danger (`-- danger`) ou un Big Bang (`-- bigbang`) sur une copie de la partie |
| `end_universe.gd` | Place le joueur dans l'Arche, univers achevé, à partir d'une copie de sa sauvegarde (`-- --photos <dossier>` pour les images) |
| `finale_preview.gd` | Joue le film de fin en entier, avec la musique, sur une partie fictive |
| `old_saves.gd` | Sauvegardes aux formats 0.5 à 0.18 : chargement, écrans principaux, réenregistrement. Accepte des copies réelles (`-- <copie.json>…`) |
| `graphics_levels.gd` | Trois niveaux de graphismes, reprise au lancement, allègement automatique |
| `wide_screen.gd` | 16:9, 21:9 et 16:10 : fonds étendus, clics justes jusqu'aux bords |
| `telescope_light.gd` | Même lumière du ciel à l'œil nu et au télescope. **Demande une fenêtre** (sans `--headless`) |
| `saved_settings.gd` | Volume doux et éclairs adoucis repris au lancement suivant |
| `save_recovery.gd` | Sauvegarde abîmée ou vide, copie de secours, écriture coupée, version plus récente, relances répétées |
| `resume_states.gd` | Consignes du début, alerte et film interrompus, deux fenêtres ouvertes, fermeture pendant une écriture |
| `interface_texts.gd` | Textes jamais coupés sur tous les écrans, nombres, accords, touches Entrée et flèches |
| `reconstruction.gd` | Plans, ateliers, automation, inertie, prestige et sauvegarde |
| `playthrough.gd` | Prologue, atome, interactions, énigmes, lancements, renaissance, victoire |
| `universe.gd` | Population, automates, carte, résidus et reconstruction |
| `navigation.gd` | Mouvement, parallaxe, flux automatiques, indépendance du canon |
| `observatory.gd` | Télescope nu, approche, orbite, zoom, retour au ciel, échelle apparente, séparation |
| `look_and_map.gd` | Regard à la souris et retour du curseur, touches du télescope, carte : ordre des distances, choix, plongée, familles |
| `planetary_systems.gd` | Relations, orbites hiérarchiques, stabilité et restauration ; vérifier la compatibilité avec la décision 0.18 |
| `pacing_full.gd` | Durée simulée selon le nombre de Big Bang et le profil de joueur ; échoue si l'objectif de 15 à 25 h n'est plus tenu |
| `celestial_models.gd` | Dimensions, variété et stabilité des 18 familles, assemblage, tir, lumière et reprise |
| `placements.gd` | Aucun objet ne flotte, ne traverse une paroi ou un voisin, ni ne dépasse de son support |
| `chronicle.gd` | Textes du livre ancien, retour de l'encre, feuilletage rapide et demi-tour, ouverture à la page revenue |
| `atlas_pages.gd` | Imprime les 210 pages du livre complet : aucune image vide ou blanche, un texte, une légende et une image propres à chacune. Avec fenêtre ; `-- <dossier> [définition]` enregistre les pages |
| `portraits.gd` | Outil : refait les portraits de `atlas_portraits/` à partir des modèles du jeu |
| `hull_joints.gd` | Coque sans fuite porte ouverte ou fermée, passage dégagé, verre seul devant les baies |
| `movement.gd` | Marche, sprint, saut, glissement contre les bords, limites et position enregistrée |
| `quick_bar.gd` | Barre du bas en icônes, silence des automates, limites des actions à distance, filtre, suivi, recherche d'une famille, envoi placé dans la vue, banquettes |
| `first_hour.gd` | Un joueur qui ne connaît qu'Entrée et le clic arrive au premier astre ; présentation des envois sans saut de taille ni astre caché ; échelons, naissances, lois, cadeaux, voix |
| `interface_gallery.gd` | Planches de tous les écrans sur une partie fictive (`-- <dossier> [écran…]`, rendu réel) |
| `fabrication_lots.gd` | Quantités 1, 3, 10, 50 et maximum : coût, quota restant, écran et tir de chaque objet |
| `machine_states.gd` | Rang, niveau de matière, vitrines, fantômes et réservoirs selon l'état ; machines cliquables depuis l'accès rapide |
| `celestial_gallery.gd`, `sky_gallery.gd`, `ship_gallery.gd` | Planches d'images dans un dossier absolu donné après `--` ; à lancer graphiquement |
| `interior.gd` | Navigation et interactions dans la cabine |
| `migrate_layout.gd` | Migration d'un fichier donné en argument après `--` |
| `assembly_preview.gd`, `launch_preview.gd`, `atlas_preview.gd`, `cosmic_preview.gd`, `motion_preview.gd` | Captures/contrôles visuels, à lancer graphiquement |
| `navigation_stress.gd` | FPS en charge à partir d'une copie d'un fichier de sauvegarde |

La campagne réelle et les simulations Python historiques ne sont pas interchangeables. Adapter les scénarios historiques au parcours actuel avant d'utiliser leur résultat comme preuve de durée.

Vérification graphique de l'Arche (version 0.19) :

```sh
godot --path game --script res://tests/two_poles.gd --quit-after 600 -- --capture
```

Ce script capture trois points de vue dans le répertoire parent du dépôt (chemins `res://../../arche19-*.png`). Pour les performances, préparer une sauvegarde de test avancée distincte de celle du joueur :

```sh
godot --path game --script res://tests/navigation_stress.gd -- "/chemin/vers/copie.json" --auto --physics --walk
```

Le test copie son entrée et annonce les positions, FPS, orbites, sources et interactions. Comparer les résultats sur le même matériel, les mêmes données et réglages. Ne pas prendre les mesures headless pour des FPS graphiques.

`pilot.gd` contient les gestes communs aux tests. Ne pas lancer deux fois le même test en même temps : il utilise un seul fichier de sauvegarde.

## Export macOS

Le preset est dans `game/export_presets.cfg`. Vérifier nom, identifiant, version et chemin avant de livrer. Le précédent export était une application universelle signée localement.

```sh
mkdir -p "$(pwd)/dist"
godot --headless --path game --export-release macOS "$(pwd)/dist/Matiere.app"
codesign --verify --deep --strict --verbose=2 dist/Matiere.app
dist/Matiere.app/Contents/MacOS/Matiere --quit-after 150
open dist/Matiere.app
```

La signature ad hoc prouve l'intégrité locale. Les processus de signature/notarisation et d'intégration Steam pour une distribution commerciale doivent être finalisés. Le préréglage Windows existe ; voir [steam.md](steam.md) pour ce qui reste à faire.

## Livraison des versions

1. Vérifier `git status` et les règles de sauvegarde.
2. Implémenter et tester les parcours normaux, les états migrés et les cas limites concernés.
3. En cas de nouvelle version du jeu, synchroniser `project.godot`, `export_presets.cfg`, `launch_menu.gd`, les chemins de sauvegarde de `main.gd`/`economy.gd` et les README. Si un nouveau nom de fichier de sauvegarde est utilisé, ajouter son prédécesseur au fallback.
4. Exporter, lancer réellement sur le système cible et vérifier les logs.
5. Mettre à jour la documentation, effectuer un commit lisible, pousser sur GitHub si demandé/autorisé. Conserver les binaires de test hors du dépôt.

## Contrôle scientifique et assets

Les documents historiques contiennent des références NASA, ESO et publications. Avant de modifier une affirmation scientifique ou un quota, vérifier une source fiable et conserver la référence ainsi que la nature de l'estimation. Les modèles astronomiques du jeu ont une échelle illustrative accélérée. Vérifier les droits/attributions des images d'Atlas, de l'astronaute et de la photo NGC 1232 avant la commercialisation. Le projet dispose d'assets locaux ; ils sont versionnés avec leurs imports Godot. Ne pas dépendre de services externes pendant une partie.
