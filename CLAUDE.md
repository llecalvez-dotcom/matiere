# MATIÈRE — contexte permanent pour Claude Code

Tu reprends un jeu Godot existant et jouable, version 0.33.0. Le créateur s'appelle Léon. Les échanges et les textes du jeu sont en français. Dépôt : https://github.com/llecalvez-dotcom/matiere.

## Au début d'une session

1. Lire [README.md](README.md), puis [docs/direction-actuelle.md](docs/direction-actuelle.md) et [docs/reprise.md](docs/reprise.md).
2. Lire [docs/architecture.md](docs/architecture.md) pour localiser la logique concernée et [docs/developpement.md](docs/developpement.md) avant les tests ou un export.
3. Vérifier la branche et le statut Git. Considérer le code actuel comme source d'autorité sur les comportements réels. Les documents historiques peuvent décrire des mécaniques abandonnées.
4. Prendre en compte la dernière demande du créateur. Préserver la sauvegarde et tester les parcours normaux touchés.
5. Pour chaque changement livré, indiquer ce qui est testé, les limites restantes et l'état de publication. Mettre à jour les documents lorsque le comportement change.

## Invariants de conception

- L'avancement global et le prestige sont fondés sur les objets effectivement envoyés. Les familles plus importantes ont une valeur de lancement supérieure. Les compteurs de population restent des entiers décimaux exacts.
- Le premier atome neutre d'hydrogène-1 est une énigme obligatoire. Les autres expériences arrivent par invitations rares, jamais par un catalogue accessible à volonté.
- Le Big Bang reste facultatif, utilisable plusieurs fois et de plus en plus rentable si on attend. Il apparaît tardivement sous forme de buzzer physique au centre de l'Arche. Il fait tout repartir de zéro, progression et plans compris. Une cinématique le montre, puis le joueur répartit ses points : c'est le seul moment où il le peut, et il ne peut rien faire d'autre avant.
- Le laboratoire découvre les plans avant leur construction physique. Les études sont de vraies feuilles de papier posées sur le bureau, pas une liste dans une interface. Une étude prend du temps, se voit dans un cadre du bureau et ne fait jamais quitter le laboratoire. Les machines, les améliorations, les pôles et les lois physiques se débloquent progressivement. La barre du bas, petite et sans texte, sert surtout à rejoindre les machines ; les actions importantes nécessitent leur utilisation sur place. L'Atlas (ancienne machine « Archives », clé interne `archives`) n'y figure pas.
- Le canon tire les constructions manuelles. Les automates déploient leurs productions par les ouvertures périphériques de l'Arche et exigent des lancements manuels préalables. Leurs productions ne déclenchent aucun message à l'écran.
- Le carnet propose des défis facultatifs, que le joueur valide lui-même contre des insignes et des avantages permanents.
- L'Arche est en déplacement continu. L'univers doit entourer le joueur, avec distances et dimensions cohérentes. Les nouveaux lancements préservent les anciens représentants. Rien ne traverse jamais l'Arche, sauf un impact annoncé que le joueur a laissé venir. Pas de lignes ni de tracés d'orbite dans le ciel. La souris dirige le regard ; le télescope s'ouvre sans aucune interface.
- Les orbites apparaissent lorsque les conditions physiques les permettent. Éviter la création forcée de systèmes. Le temps peut être accéléré pour rendre les mouvements visibles. L'évolution stellaire apporte des découvertes et des récompenses sans freiner la progression.
- L'Atlas est un livre ancien venu de l'Ancien Monde. Il contient toute l'histoire du monde, et son encre revient avec ce que le joueur recrée. Ses images d'astres sont montrées sans aucun filtre, et aucune page n'est vide une fois tout découvert.
- Aucun objet de l'Arche ne flotte, n'entre dans une paroi ni ne dépasse de son support : lancer `tests/placements.gd` après tout changement de machine ou de mobilier.
- Chaque nouvelle découverte explique la science au joueur. Les premiers objets de chaque famille portent des noms historiques appropriés, accessibles dans la carte et l'Atlas.
- Direction artistique : « une Arche blanche et calme, un univers spectaculaire ». Habitat blanc cassé, lisse, formes arrondies, très peu de détails ; la couleur vient de la matière et du ciel. Un peu de chêne (anneau du sol, banquette, laboratoire, Atlas). Interfaces en verre dépoli, boutons en pilule, peu de texte. Couleur secondaire : vert sauge pâle, sable avec parcimonie. Jamais de bleu ou de turquoise électrique dans l'interface ni dans l'Arche.
- Objectif de fluidité sur Mac et Windows avec des quantités astronomiques. Utiliser les représentations échantillonnées, l'instanciation GPU et les budgets de simulation existants.
- Le jeu doit viser 15–25 h à vitesse normale avec un parcours typique utilisant plusieurs Big Bang. La victoire sans Big Bang reste possible, avec une durée nettement supérieure.

Les quantités, coûts unitaires, temps et récompenses actuellement codés sont aussi regroupés dans [docs/donnees-actuelles.md](docs/donnees-actuelles.md).

## Contraintes techniques

Godot 4.5.1, GDScript et shaders Godot, rendu GL Compatibility. Le projet est dans `game/`. Beaucoup de scènes et d'interfaces sont générées en code. Les anciens prompts React sont des inspirations visuelles adaptées au moteur natif. Préserver les IDs et les migrations pour les sauvegardes existantes. Éviter de committer les sauvegardes, les binaires exportés, les caches Godot ou les données personnelles.

Lors d'un changement d'économie, vérifier les quotas, réservations, compteurs, renaissance et une sauvegarde de test. Lors d'un changement de rendu, faire une vérification graphique et, si nécessaire, un test avec une grande population. Les tests anciens peuvent nécessiter une adaptation aux deux pôles ; documenter les échecs réels et leur cause.

Le fichier [docs/reprise.md](docs/reprise.md) constitue le point de passation. Actualise-le avec le résultat de toute nouvelle reprise significative.
