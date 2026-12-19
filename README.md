# MATIÈRE

Jeu incrémental scientifique en 3D minimaliste où le joueur recrée l’univers observable. Projet solo destiné à Steam sur Windows et macOS.

## Prototype jouable 0.1.0

Ouvre [game/project.godot](game/project.godot) dans Godot 4.5.1 et appuie sur **F5**. Maintiens **Espace** pour récolter tes 50 premières unités de matière, puis achète le collecteur initial. Le bouton ×30 accélère la production automatique pour tester le premier Big Bang en quelques minutes.

Le [guide du prototype](game/README.md) détaille les commandes, les tests et l’export macOS.

## Documentation

- [Conception générale V0.3](docs/conception.md) — règles, progression, objectif scientifique, évolution stellaire et final.
- [Équilibrage économique V0.2](docs/equilibrage.md) — coûts, améliorations, Big Bang et simulation de référence.
- [Catalogue des 72 énigmes](docs/enigmes.md) — énoncés, solutions, déblocages, difficultés et récompenses.
- [Défis chronométrés hors ligne](docs/enigmes-hors-ligne.md) — neuf générateurs procéduraux.
- [Données du catalogue (JSON)](design/puzzles.json) — spécification structurée destinée à l'implémentation.
- [Simulation V0.3](docs/simulation-v0.3.md) — intégration des énigmes au modèle économique et résultats.
- [Comparaison des jeux existants](docs/etude-concurrents.md) — étude initiale de positionnement.

## Simulation

Python 3, bibliothèque standard uniquement. Depuis la racine :

```sh
python3 simulation/simulate_matiere.py --catalogue design/puzzles.json --output simulation/results-v0.3
```

Les trois profils de référence terminent en 31,95 h, 40,45 h et 48,57 h au pas de 10 secondes. Le modèle V0.2 est également reproductible sans le paramètre `--catalogue`. Le simulateur n'est pas le jeu Godot.

Le catalogue peut être contrôlé avec :

```sh
python3 simulation/validate_catalogue.py
```

## État du projet

Le premier chapitre est jouable. La durée simulée concerne les neuf chapitres prévus. La campagne complète, l’évolution des étoiles, le final et l’intégration Steam restent à développer. Le dépôt contient les sources et les paramètres d’export.
