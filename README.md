# MATIÈRE

Jeu incrémental scientifique en 3D minimaliste où le joueur recrée l’univers observable. Projet solo destiné à Steam sur Windows et macOS.

## Arche · Prototype 0.2.0

Ouvre [game/project.godot](game/project.godot) dans Godot 4.5.1 et appuie sur **F5**. Clique pour lancer la dernière transmission. L’univers disparaît devant la baie d’Arche 01. Traverse la faille et recrée la matière depuis une unique pièce du vaisseau.

Fais glisser la vue vers la gauche ou utilise **→** pour regarder la machine Matière. Maintiens le clic jusqu’à 50 unités. Tourne encore à droite et clique sur le Collecteur. **B** ramène la vue vers la baie et **Échap** ouvre les réglages.

Le [guide du prototype](game/README.md) détaille les six machines, les tests, les crédits et l’export macOS. Photographie de [NGC 1232](https://www.eso.org/public/images/eso9845d/) par ESO sous [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), intégrée à la scène animée.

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
