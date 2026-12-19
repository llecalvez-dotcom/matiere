# MATIÈRE · Prototype 0.1.0

## Jouer

Sur Mac, double-clique sur `Matiere.app` si tu disposes de l’export local. Pour jouer depuis les sources, ouvre `game/project.godot` dans **Godot 4.5.1 standard** et lance le projet avec **F5**. Le jeu fonctionne hors connexion, sans extension.

1. Maintiens **Espace**, le bouton **Collecter** ou la particule centrale. Achète le collecteur avec 50 unités.
2. À 1 000 unités, fabrique un débris, puis clique sur **Lancer**. Dans **Univers**, glisse pour tourner et défile pour zoomer. Les compteurs conservent tous les lancements de l’univers en cours. La scène affiche jusqu’à 90 corps.
3. Améliore l’atelier. L’astéroïde devient disponible au niveau 3. Le **Laboratoire** propose huit énigmes, avec indices et tentatives illimitées. À 2, 6 et 18 points de connaissance (K), le bonus de production de base atteint respectivement 5, 15 et 25 %. L’**Atlas** conserve les explications.
4. Résous **E07** pour acheter le quatrième niveau. Le **Big Bang** coûte cinq points. Attendre augmente le gain. Lance toute fabrication en attente et règle le stock hors ligne avant de repartir. La matière, les machines et les corps sont remis à zéro. Les connaissances, l’atlas, le raffinage et les points non dépensés restent acquis.
5. Le nouveau cycle triple la collecte et le débit des machines. Les points supplémentaires permettent d’améliorer le rendement des corps de 5 % par rang de raffinage.

**Échap** ferme les panneaux hors défi. Les réglages en haut à droite donnent accès au son, au plein écran et au stock hors ligne. Le bouton **×30 / ×1** agit sur la production automatique en ligne. Les clics, les fabrications, les animations et le chrono gardent leur vitesse normale.

## Sauvegarde et reprise

Le jeu enregistre la partie toutes les cinq secondes, aux principales actions et à la perte de focus. L’éditeur et l’export utilisent le même fichier sur Mac, `~/Library/Application Support/Matiere-Prototype/univers.json`. Évite de lancer deux parties en parallèle.

Le stock en attente correspond à 5 % de la production automatique à vitesse normale sur quatre heures au maximum. Il se débloque après E01 avec une seule tentative de 30 secondes. Une erreur ou une expiration fait perdre uniquement ce stock. Fermer puis relancer le jeu conserve l’échéance.

## Périmètre

Le chapitre 1 représente jusqu’à 3 % de l’indicateur de campagne. La démo permet de répéter ce chapitre avec un multiplicateur de base ×3 par Big Bang, jusqu’à huit réinitialisations. Le débit d’énergie reste à zéro. Les chapitres 2 à 9, les véritables paliers de prestige suivants et Steam sont encore au stade de la conception.

## Vérifier et exporter

Depuis la racine du dépôt, avec l’exécutable Godot 4.5.1 accessible sous le nom `godot` et les modèles d’export de la même version installés pour macOS, exécute ces commandes.

```sh
godot --headless --path game --import
godot --headless --path game --script res://tests/playthrough.gd --quit-after 300
godot --headless --path game --export-release macOS ../Matiere.app
codesign --verify --deep --strict --verbose=2 Matiere.app
open Matiere.app
```

Le test doit afficher **OK** sans erreur. Il utilise un fichier séparé `user://test-cycle.json` et vérifie les clics, les huit énigmes, deux lancements, le Big Bang, la reprise, l’expiration et l’unicité des solutions de 200 défis. L’export universel Apple Silicon et Intel utilise une signature locale ad hoc. La distribution publique et la notarisation Apple restent à préparer.

## Organisation

| Fichier | Responsabilité |
| --- | --- |
| `main.tscn`, `main.gd` | Scène principale, interactions, progression, sons et fiches |
| `interface.gd` | Composants, styles et pictogrammes |
| `economy.gd` | Coûts, production, prestige et sauvegarde |
| `research.gd` | E01 à E08 et générateur H01 |
| `space.gd`, `mineral.gdshader` | Scène 3D, orbites, matière et effets |
| `tests/playthrough.gd` | Parcours automatique |
| `export_presets.cfg` | Configuration de l’export macOS |
