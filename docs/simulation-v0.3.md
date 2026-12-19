# Simulation V0.3 — Effet des 72 énigmes et des protocoles

L'équilibrage V0.2 utilisait trois coefficients constants de réussite scientifique. V0.3 lit le catalogue JSON, simule une énigme active à la fois, son déblocage par niveau, sa durée de résolution, les K et certifications acquis par chapitre, la conservation de ces certifications entre Big Bang et le contrôle de chaque module obligatoire. L'économie des coûts, la fabrication et les cibles finales restent celles de V0.2.

Les énigmes de campagne s'effectuent pendant que la production automatique continue. Avant le premier collecteur, le joueur ne clique pas en parallèle; lorsque le premier collecteur est seul, il continue à fonctionner pendant les manipulations. Les énigmes sont supposées réussies en temps de résolution de référence multiplié par 0,75, 1,00 ou 1,25 selon le profil; les problèmes éventuels d'interface et essais infructueux devront être mesurés dans le jeu.

| Profil | Stratégie de laboratoire | Énigmes résolues | K | Minutes de résolution incluses | Durée de campagne |
|---|---|---:|---:|---:|---:|
| Optimisé | Toutes les énigmes | 72 | 162 | 85,3 | 31,95 h |
| Standard | Atteindre 6 K par chapitre + protocole requis | 45 | 81 | 51,8 | 40,45 h |
| Contemplatif | Deux découvertes + protocole requis par chapitre | 27 | 45 | 39,8 | 48,57 h |

Les trois profils terminent après huit Big Bang, complètent toutes les cibles astronomiques et valident les neuf protocoles. Les durées de résolution sont incluses dans les durées de campagne; elles ne s'additionnent pas au-dessus de celles-ci. La production hors ligne n'est pas créditée, conformément au scénario de référence précédent. Le code est un modèle déterministe de l'économie et des durées supposées, pas un playtest humain ni l'implémentation du jeu.

## Sensibilité au pas de simulation

| Profil | Pas de 5 s | Pas de 10 s | Pas de 20 s |
|---|---:|---:|---:|
| Optimisé | 31,79 h | 31,95 h | 32,15 h |
| Standard | 40,29 h | 40,45 h | 40,76 h |
| Contemplatif | 48,42 h | 48,57 h | 48,80 h |

Les neuf simulations restent dans la durée cible. Les CSV des pas de 5 et 20 secondes se trouvent dans `simulation/results-v0.3-5s` et `simulation/results-v0.3-20s`. Les fichiers V0.2 antérieurs sont également conservés dans `simulation/results`, `simulation/results-v0.2-5s` et `simulation/results-v0.2-20s`.

## Reproduction

Depuis la racine du dépôt :

```sh
python3 simulation/simulate_matiere.py --catalogue design/puzzles.json --output simulation/results-v0.3
```

Sans l'argument `--catalogue`, le simulateur reproduit le modèle V0.2 avec des coefficients fixes. `--step` permet de choisir 5, 10, 20 ou 60 secondes. Les résultats CSV V0.3 comprennent les paliers, le temps des Big Bang, le HUD, chaque première découverte, les populations finales et l'historique de résolution des énigmes.

Le script `simulation/validate_catalogue.py` vérifie la structure, les neuf protocoles, les 162 K, dix solutions combinatoires de référence et les neuf instances d'exemple hors ligne. Les validateurs interactifs de l'ensemble des énigmes restent à développer et tester dans Godot.
