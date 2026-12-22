# Données de campagne 0.19 — référence de lecture

Tableaux extraits des constantes GDScript. Après toute modification d'équilibrage, le code demeure la référence. Les quotas sont des objectifs du jeu et des extrapolations cosmologiques ; ils ne constituent pas un recensement scientifique exact.

## Familles et prérequis

| ID | Famille | Quota cumulé | Niveau minimal | Lancements famille précédente | Coût matière | Durée de base (s) | Manuels avant automate |
|---:|---|---:|---:|---:|---:|---:|---:|
| 0 | Débris | 10^34 | 1 | 0 | 275 | 12 | 10 |
| 1 | Astéroïde | 10^28 | 3 | 10 | 60000 | 62 | 5 |
| 2 | Comète | 10^33 | 5 | 3 | 1e+06 | 95 | 4 |
| 3 | Satellite naturel | 10^23 | 6 | 3 | 1e+08 | 130 | 3 |
| 4 | Planète rocheuse | 6000000000000000000000 | 8 | 3 | 1e+10 | 180 | 3 |
| 5 | Sous-Neptune | 3000000000000000000000 | 9 | 2 | 5e+10 | 205 | 3 |
| 6 | Géante gazeuse | 10^21 | 10 | 2 | 1e+11 | 240 | 3 |
| 7 | Naine rouge | 7300000000000000000000 | 11 | 2 | 1e+12 | 270 | 3 |
| 8 | Étoile orangée | 1300000000000000000000 | 12 | 2 | 5e+14 | 300 | 3 |
| 9 | Étoile solaire | 600000000000000000000 | 13 | 2 | 1e+15 | 330 | 3 |
| 10 | Étoile massive | 800000000000000000000 | 14 | 2 | 1e+16 | 360 | 3 |
| 11 | Naine blanche | 10^21 | 15 | 2 | 2e+16 | 390 | 3 |
| 12 | Étoile à neutrons | 10^19 | 18 | 2 | 1e+17 | 450 | 3 |
| 13 | Trou noir stellaire | 40000000000000000000 | 19 | 2 | 1e+18 | 510 | 3 |
| 14 | Nébuleuse planétaire | 10^15 | 21 | 2 | 1e+20 | 570 | 3 |
| 15 | Système stellaire | 7000000000000000000000 | 23 | 2 | 1e+17 | 630 | 3 |
| 16 | Galaxie | 2000000000000 | 28 | 2 | 1e+25 | 690 | 3 |
| 17 | Amas de galaxies | 10^9 | 31 | 2 | 1e+28 | 810 | 3 |

La durée réelle utilise en plus les niveaux supplémentaires, le facteur de lot, le facteur global 0,45 et les rangs de prestige. Les plans et constructions au laboratoire/Fonderie restent des prérequis supplémentaires. Chaque famille vaut 10^ID unités pondérées par lancement. Voir `economy.construction_duration`, `available` et `main.laboratory_options`.

## Énigmes effectivement implémentées

| ID | Expérience | Niveau minimal | Clic de base | Collecte (%) |
|---:|---|---:|---:|---:|
| 0 | L’atome minimal | 0 | +0 | +5 |
| 1 | Deux noyaux, même élément | 1 | +1 | +0 |
| 2 | Les pièces de l’eau | 1 | +0 | +15 |
| 3 | Neutralité | 2 | +2 | +0 |
| 4 | La chaîne de condensation | 2 | +0 | +15 |
| 5 | Bilan de réaction | 2 | +3 | +0 |
| 6 | Protocole des débris | 3 | +0 | +25 |
| 7 | Chaîne parallèle | 3 | +0 | +30 |
| 8 | Les orbites | 5 | +4 | +0 |
| 9 | La lumière des étoiles | 8 | +0 | +25 |
| 10 | Un photon en voyage | 11 | +5 | +0 |
| 11 | Le destin du Soleil | 13 | +0 | +30 |
| 12 | Densité extrême | 16 | +6 | +0 |
| 13 | Fusion stellaire | 18 | +0 | +35 |
| 14 | L’effondrement massif | 21 | +7 | +0 |
| 15 | Horizon des événements | 24 | +0 | +40 |
| 16 | Décalage spectral | 28 | +8 | +0 |
| 17 | Cartographie cosmique | 32 | +0 | +50 |

Le niveau minimal n'est qu'une condition d'éligibilité. La première énigme est imposée, les autres attendent le calendrier d'invitations (480 s puis 900 s). Solutions, énoncés, limites et indices se trouvent dans `game/research.gd`. Les 72 expériences du catalogue de conception historique sont dans `design/puzzles.json`.
