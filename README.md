# MATIÈRE

Jeu incrémental scientifique en 3D minimaliste où le joueur recrée l’univers observable. Projet solo destiné à Steam sur Windows et macOS.

## Arche · Prototype 0.3.0

Ouvre [game/project.godot](game/project.godot) dans Godot 4.5.1 et lance le jeu avec F5. Traverse la faille, crée le premier atome et reconstruis les populations de l'univers depuis le vaisseau.

Les objets lancés déterminent l’avancement des 18 objectifs. Le Big Bang est facultatif. Les expériences arrivent par invitations et les machines se trouvent dans une cabine blanche épurée.

Le [guide du prototype](game/README.md) détaille les règles actuelles, les commandes, les tests et l’export macOS. Les documents et simulations ci-dessous décrivent les versions historiques de la conception. Leur progression basée sur la matière et leurs Big Bang obligatoires ont été remplacés dans le prototype 0.3.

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

Les 35 technologies, les 18 quotas et une victoire fonctionnelle sont jouables. Les huit premières énigmes et les rendus représentatifs sont implémentés. La durée simulée concerne les neuf chapitres prévus. L’évolution complète des étoiles, les autres énigmes, le final scientifique et l’intégration Steam restent à développer. Le dépôt contient les sources et les paramètres d’export.
