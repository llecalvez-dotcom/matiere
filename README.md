# MATIÈRE

Nom de travail d'un jeu incrémental scientifique en 3D minimaliste où le joueur recrée l'univers observable. Un projet solo destiné à Steam, Windows et macOS, dont le développement commence après validation de la conception.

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

La conception et le modèle numérique sont en cours de validation. Le code du jeu et les ressources visuelles seront versionnés ici, dans `game/`, lors du développement du prototype Godot 4. Le dépôt ne contient pas encore d'exécutable ni de publication Steam.
