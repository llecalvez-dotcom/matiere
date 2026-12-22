# Développement, tests et livraison

## Reprendre sur macOS ou Windows

Installer Git et Godot 4.5.1 standard. Installer les modèles d'export correspondant exactement à la version Godot depuis l'éditeur. Cloner le dépôt auquel le compte GitHub du développeur a accès.

```sh
git clone https://github.com/llecalvez-dotcom/matiere.git
cd matiere
godot --editor --path game
```

Utiliser le nom ou le chemin complet de l'exécutable Godot selon le système. Sur Mac, le chemin dans l'application est généralement `Godot.app/Contents/MacOS/Godot`. Dans le workspace Codex d'origine, il se trouvait dans `../engine/Godot.app/Contents/MacOS/Godot` relativement à la racine du dépôt. Le projet reste autonome sans ce dossier. F5 ou `godot --path game` lance le jeu.

Commandes en jeu : ZQSD/WASD pour marcher, souris/flèches pour tourner, Tab pour machine suivante, B pour baie, O pour observatoire, M pour carte, L pour registre, Échap pour les réglages/fermer, E pour exploration 3D. Le mode accéléré ×30 dans les réglages sert aux essais.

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
| `reconstruction.gd` | Plans, ateliers, automation, inertie, prestige et sauvegarde |
| `playthrough.gd` | Prologue, atome, interactions, énigmes, lancements, renaissance, victoire |
| `universe.gd` | Population, automates, carte, résidus et reconstruction |
| `navigation.gd` | Mouvement, parallaxe, flux automatiques, indépendance du canon |
| `observatory.gd` | Zoom, sélection, échelle apparente, séparation |
| `planetary_systems.gd` | Relations, orbites hiérarchiques, stabilité et restauration ; vérifier la compatibilité avec la décision 0.18 |
| `pacing_full.gd` | Estimation du temps à partir de l'économie Godot, parcours simulé |
| `celestial_models.gd` | Dimensions, variété et stabilité des 18 familles, assemblage, tir, lumière et reprise |
| `hull_joints.gd` | Coque sans fuite porte ouverte ou fermée, passage dégagé, verre seul devant les baies |
| `celestial_gallery.gd`, `sky_gallery.gd`, `ship_gallery.gd` | Planches d'images dans un dossier absolu donné après `--` ; à lancer graphiquement |
| `interior.gd` | Navigation/interactions cabine ; potentiellement historique |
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

## Export macOS

Le preset est dans `game/export_presets.cfg`. Vérifier nom, identifiant, version et chemin avant de livrer. Le précédent export était une application universelle signée localement.

```sh
mkdir -p "$(pwd)/dist"
godot --headless --path game --export-release macOS "$(pwd)/dist/Matiere-Arche-19.app"
codesign --verify --deep --strict --verbose=2 dist/Matiere-Arche-19.app
dist/Matiere-Arche-19.app/Contents/MacOS/Matiere-Arche-19 --quit-after 150
open dist/Matiere-Arche-19.app
```

La signature ad hoc prouve l'intégrité locale. Les processus de signature/notarisation et d'intégration Steam pour une distribution commerciale doivent être finalisés. Le preset Windows et le pipeline Steam devront également être préparés/validés avant publication.

## Livraison des versions

1. Vérifier `git status` et les règles de sauvegarde.
2. Implémenter et tester les parcours normaux, les états migrés et les cas limites concernés.
3. En cas de nouvelle version du jeu, synchroniser `project.godot`, `export_presets.cfg`, `launch_menu.gd`, les chemins de sauvegarde de `main.gd`/`economy.gd` et les README. Si un nouveau nom de fichier de sauvegarde est utilisé, ajouter son prédécesseur au fallback.
4. Exporter, lancer réellement sur le système cible et vérifier les logs.
5. Mettre à jour la documentation, effectuer un commit lisible, pousser sur GitHub si demandé/autorisé. Conserver les binaires de test hors du dépôt.

## Contrôle scientifique et assets

Les documents historiques contiennent des références NASA, ESO et publications. Avant de modifier une affirmation scientifique ou un quota, vérifier une source fiable et conserver la référence ainsi que la nature de l'estimation. Les modèles astronomiques du jeu ont une échelle illustrative accélérée. Vérifier les droits/attributions des images d'Atlas, de l'astronaute et de la photo NGC 1232 avant la commercialisation. Le projet dispose d'assets locaux ; ils sont versionnés avec leurs imports Godot. Ne pas dépendre de services externes pendant une partie.
