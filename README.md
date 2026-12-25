# MATIÈRE

Jeu vidéo incrémental scientifique en 3D dans lequel le joueur recrée les populations de l'univers observable depuis l'Arche, un vaisseau-laboratoire. Objectif commercial : Steam, sur macOS et Windows. Langue actuelle : français.

**Version jouable de référence : 0.29.0 (Godot 4.5.1).** Elle apporte la refonte visuelle complète, la barre du bas, 82 énigmes, les fins de vie des étoiles, le grand final, les rencontres dangereuses et la cinématique du Big Bang, puis une Arche et des écrans simplifiés, en blanc et verre dépoli. Le dépôt contient les sources, les données, les tests et les réglages d'export.

## Démarrer

Installer Godot 4.5.1 standard et, pour exporter, les modèles d'export correspondants. Importer [game/project.godot](game/project.godot), puis lancer F5.

Depuis la racine du dépôt, avec l'exécutable Godot dans le PATH :

```sh
godot --path game
godot --headless --path game --script res://tests/two_poles.gd --quit-after 600
```

[Procédure de développement, validation et export](docs/developpement.md).

## Reprise avec Claude Code

Lancer Claude Code dans la racine de ce dépôt. [CLAUDE.md](CLAUDE.md) contient les instructions persistantes et les points d'entrée prioritaires.

| Document | Usage |
|---|---|
| [Direction du jeu et décisions](docs/direction-actuelle.md) | Intentions du créateur, règles à respecter et arbitrages successifs |
| [Données de campagne](docs/donnees-actuelles.md) | Tableau des 18 familles, quotas, coûts et énigmes actuellement codés |
| [Architecture technique](docs/architecture.md) | Cartographie du code, flux de jeu, simulation, sauvegarde et performances |
| [État et feuille de route](docs/reprise.md) | Fonctionnalités présentes, preuves, limites, priorités et tâches de reprise |
| [Sources scientifiques](docs/sources.md) | Référence de chaque chiffre écrit dans le jeu |
| [Préparation Steam](docs/steam.md), [page du magasin](docs/steam-page.md) et [crédits](docs/credits.md) | Ce qui est prêt, ce que le créateur doit faire, licences des images |
| [Développement](docs/developpement.md) | Installation, tests, profils, export, sauvegardes et diffusion |
| [Guide du prototype](game/README.md) | Guide joueur et historique technique des versions |

Les documents de référence ci-dessous sont des spécifications **historiques**. Les décisions les plus récentes et les scripts jouables ont priorité lorsqu'une règle diverge.

- [Conception V0.3](docs/conception.md)
- [Équilibrage V0.2](docs/equilibrage.md)
- [Catalogue de 72 énigmes](docs/enigmes.md) et [données JSON](design/puzzles.json)
- [Défis hors ligne](docs/enigmes-hors-ligne.md)
- [Simulation V0.3](docs/simulation-v0.3.md)
- [Étude de concurrence](docs/etude-concurrents.md)

## Simulations

Les simulations Python historiques servent à reproduire le modèle initial. Leur résultat de 31,95 h, 40,45 h et 48,57 h correspond à ce modèle, avant les refontes successives du jeu.

```sh
python3 simulation/validate_catalogue.py
python3 simulation/simulate_matiere.py --catalogue design/puzzles.json --output simulation/results-v0.3
```

Pour mesurer le modèle économique effectivement implémenté dans Godot, utiliser `game/tests/pacing_full.gd`. La cible de 15 à 25 heures reste à confirmer par des essais réels du début à la fin.
