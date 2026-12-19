# MATIÈRE · Arche 0.2.0

## Première traversée

Sur Mac, double-clique sur `Matiere-Arche.app`. Depuis les sources, importe `game/project.godot` dans **Godot 4.5.1 standard** et lance le projet avec **F5**. Le jeu fonctionne hors connexion, sans extension.

Clique pour recevoir la transmission. La séquence dure environ 23 secondes. **Échap** permet de passer la traversée. Une fois la faille franchie, les réglages permettent de la revoir sans effacer la partie. Le premier ciel est totalement vide jusqu’au premier lancement.

## Depuis le poste de pilotage

Le regard pivote à 360° en restant au même endroit. Glisse avec la souris, balaie le pavé tactile à deux doigts ou utilise les flèches. **Tab** et **Maj + Tab** orientent le regard vers la machine suivante ou précédente. **B** regarde vers la baie. Clique sur la machine ou sur son écran pour l’utiliser.

| En partant vers la droite depuis la baie | Fonction |
| --- | --- |
| Matière | Maintiens le clic sur le générateur pour récolter 50 unités. |
| Collecteur | Clique pour acheter la production automatique, puis les améliorations. Le prix est indiqué sur la machine. |
| Atomes | Construis ton premier atome et résous les énigmes E01 à E08. Le protocole E07 donne accès au quatrième niveau du collecteur. |
| Big Bang | Consulte les gains avant de confirmer la renaissance. Les points supplémentaires financent le raffinage. |
| Archives | Relis les découvertes scientifiques et les explications des expériences. |
| Fonderie | Dès le niveau 1, fabrique un débris avec 1 000 unités. Lance-le pour le voir passer devant la baie. L’astéroïde devient disponible au niveau 3. |

Les compteurs de matière, de production et de progression restent au bas de la vue. **Échap** ferme un panneau ou ouvre les réglages. La vitesse ×30 par défaut s’applique uniquement à la production automatique en ligne. Les clics, les fabrications, la traversée et le défi gardent leur durée normale.

Les connaissances apportent 5, 15 et 25 % de bonus à la production de base aux paliers de 2, 6 et 18 K. Le Big Bang coûte cinq points. Attendre augmente le gain. Lance toute fabrication en attente et traite le stock hors ligne avant de repartir. Les connaissances, les archives, le raffinage et les points non dépensés restent acquis.

## Sauvegarde et reprise

Le jeu enregistre la partie toutes les cinq secondes, aux principales actions et à la perte de focus. L’éditeur et l’export utilisent le même fichier sur Mac, `~/Library/Application Support/Matiere-Prototype/arche.json`. Le fichier `univers.json` de la version 0.1 est conservé séparément pour permettre une première traversée depuis zéro. Évite de lancer deux parties en parallèle.

Le stock en attente correspond à 5 % de la production automatique à vitesse normale sur quatre heures au maximum. Il se débloque après E01 avec une seule tentative de 30 secondes. Une erreur ou une expiration fait perdre uniquement ce stock. Fermer puis relancer le jeu conserve l’échéance.

## Périmètre

Le chapitre 1 représente jusqu’à 3 % de l’indicateur de campagne. La démo permet de répéter ce chapitre avec un multiplicateur de base ×3 par Big Bang, jusqu’à huit réinitialisations. Le débit d’énergie reste à zéro. Les chapitres 2 à 9, les véritables paliers de prestige suivants et Steam sont encore au stade de la conception.

## Vérifier et exporter

Depuis la racine du dépôt, avec l’exécutable Godot 4.5.1 accessible sous le nom `godot` et les modèles d’export de la même version installés pour macOS, exécute ces commandes.

```sh
godot --headless --path game --import
godot --headless --path game --script res://tests/playthrough.gd --quit-after 300
godot --headless --path game --export-release macOS ../Matiere-Arche.app
codesign --verify --deep --strict --verbose=2 Matiere-Arche.app
open Matiere-Arche.app
```

Le test doit afficher **OK** sans erreur. Il utilise un fichier séparé `user://test-cycle.json` et vérifie le prologue, la rotation sans déplacement, la sélection des six machines, les clics, les huit énigmes, deux lancements, le Big Bang, la reprise, l’expiration et l’unicité des solutions de 200 défis. L’export universel Apple Silicon et Intel utilise une signature locale ad hoc. La distribution publique et la notarisation Apple restent à préparer.

## Organisation

| Fichier | Responsabilité |
| --- | --- |
| `main.tscn`, `main.gd` | Scène principale, interactions, progression, sons et fiches |
| `interface.gd` | Composants, styles et pictogrammes |
| `economy.gd` | Coûts, production, prestige et sauvegarde |
| `research.gd` | E01 à E08 et générateur H01 |
| `space.gd`, `passage.gdshader` | Cabine, optique, machines et effets de la faille |
| `rocks.gd`, `mineral.gdshader` | Relief, éclairage, rotation et trajectoires |
| `tests/interior.gd` | Captures de contrôle de la cabine avec rendu graphique |
| `tests/playthrough.gd` | Parcours automatique |
| `export_presets.cfg` | Configuration de l’export macOS |

## Image astronomique et choix de représentation

[NGC 1232, photographie eso9845d](https://www.eso.org/public/images/eso9845d/) · Crédit **ESO** · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) · [Conditions de l’ESO](https://www.eso.org/public/copyright/). Le fichier source `ngc1232.jpg` est conservé dans le projet. Le jeu applique un cadrage, une inclinaison, des réglages de luminosité et une composition avec une planète, un ciel étoilé et les effets animés de destruction et de traversée. Le crédit est visible pendant le prologue.

Le scénario de la faille relève de la fiction. Les roches sont générées en 3D avec relief, cratères et éclairage directionnel. La trajectoire et l’échelle sont ajustées pour la lisibilité depuis la baie. Chaque lancement est comptabilisé. La vue représente jusqu’à 90 corps en même temps.
