# MATIÈRE — Défis chronométrés hors ligne

## Récupération du stock

- À la fermeture du jeu, enregistrer le débit net de matière et d'énergie, et les débits de fabrication automatique réellement actifs. La simulation hors ligne se déroule au taux de 5 % et se limite à quatre heures d'absence. Une absence de quatre heures ou davantage produit donc au maximum douze minutes équivalentes de jeu actif.
- Au retour, le stock calculé est réuni dans une enveloppe scellée, avec des quantités et un identifiant unique. Les objets potentiellement produits ne sont créés dans l'univers et ne contribuent aux objectifs qu'après déverrouillage. Les dépenses de fabrication et les consommations d'énergie correspondantes sont calculées dans la même enveloppe pour empêcher de créditer des ressources incompatibles entre elles; aucune matière d'un stock scellé ne peut être engagée pendant la partie.
- Avant de lancer le défi, le joueur voit le stock proposé et un rappel de la mécanique attendue, sans découvrir les chiffres ou la configuration à résoudre. Il peut préparer son interface et déclencher lui-même le chronomètre de **30 secondes**.
- Une seule tentative. Une réponse complète et correcte dans le délai libère 100 % du stock. Toute validation incorrecte, expiration du délai ou sortie volontaire après démarrage détruit uniquement l'enveloppe concernée. La production en ligne, les connaissances, les points de Big Bang et l'univers déjà construit restent acquis.
- Le défi peut être ignoré en laissant son stock scellé. Une nouvelle absence ne multiplie pas les enveloppes en cours : tant qu'une enveloppe existe, aucun autre crédit hors ligne ne s'ajoute. Après son règlement, une future nouvelle absence est éligible. Un Big Bang exige de régler ou abandonner l'enveloppe de cet univers avant la remise à zéro.
- La charge de 30 secondes est conçue pour être difficile même lorsque l'utilisateur connaît la mécanique. L'interface limite chaque défi à quelques opérations et affichera des chiffres de petite taille, sans calculatrice requise. La difficulté devra être testée auprès de joueurs au clavier/souris et au trackpad.
- Les solutions ne donnent ni connaissance ni points d'amélioration. Aucune information scientifique obligatoire ne dépend de ces défis.

## Génération et validation

Un défi est sélectionné parmi les générateurs déjà découverts. Le premier générateur est accessible dès l'énigme E01 réussie; avant cela, un stock scellé peut attendre que le joueur termine cette découverte. Les catégories plus avancées nécessitent la validation des énigmes préalables indiquées.

Une graine pseudo-aléatoire stable est dérivée de l'identifiant de sauvegarde et de l'identifiant d'enveloppe. Le problème est généré et résolu en amont par un validateur déterministe. Une instance est acceptée si elle présente une solution valide unique (ou une classe d'équivalence explicitement définie), des paramètres dans les intervalles ci-dessous et un nombre d'opérations compatible avec 30 secondes; sinon le générateur réessaie et peut utiliser une instance de secours prévalidée.

La configuration, la solution canonique et l'échéance sont persistées avant le démarrage du chronomètre. L'application utilise une horloge monotone pendant la session et mémorise une échéance UTC pour une reprise de session; la tentative démarrée continue même si le laboratoire est fermé. Le résultat est appliqué une fois, atomiquement avec l'état de l'enveloppe. La minuterie n'est pas réinitialisée par un changement de fenêtre ou un chargement de sauvegarde normal. Une enveloppe peut être récupérée entièrement hors connexion; la sécurité contre la modification volontaire d'une sauvegarde locale reste hors du périmètre de ce jeu solo.

## Neuf familles procédurales

Les exemples donnent une instance et sa solution; les paramètres sont renouvelés à chaque enveloppe. D3 et D4 indiquent une difficulté élevée dans la limite du chronomètre, sans prolonger les 30 secondes.

| ID | Générateur | Prérequis | Difficulté | Données et génération | Exemple et réponse |
|---|---|---|---|---|---|
| H01 | Neutralité isotopique | E01 | D3 | 5 cartes `(protons, neutrons, électrons)`, protons 1–4, neutrons 0–5, électrons 0–5. Choisir deux atomes neutres distincts de même élément dont les neutrons totalisent une valeur donnée. Générer la paire valide, puis sélectionner 3 distracteurs; vérifier les 10 paires. | A(1,0,1), B(1,2,1), C(2,2,2), D(1,1,0), E(3,3,3); total de neutrons 2. Réponse A+B. |
| H02 | Route minérale | E12 | D3 | Graphe de 5 nœuds, 6 à 8 arêtes non orientées, poids entiers 1–9. Trouver le chemin minimal unique et son coût entre deux points. Énumérer tous les chemins simples. | AB=2, AC=5, BC=1, BD=5, CD=2, DE=1, CE=5. De A à E : A-B-C-D-E, coût 6. |
| H03 | Triple orbite | E20 et E21 | D4 | Choisir un modèle G=1 et M carré parfait, trois rayons carrés parfaits 1,4,9 ou 16. Assigner les vitesses circulaires exactes et indiquer le rapport de périodes entre les deux rayons désignés. Les valeurs sont proposées comme fractions entières courtes. | M=36, r=1,4,9; vitesses 6,3,2; P(r4)/P(r1)=8. |
| H04 | Raies décalées | E27 | D3 | Générer 3 motifs de 3 raies entières entre 2 et 30, facteur commun parmi 1/2, 1, 3/2, 2, et une raie parasite. N'accepter que les configurations pour lesquelles un seul couple motif/facteur est compatible. | A=[4,8,12], B=[3,9,14], C=[6,10,16]; observé [6,12,18,25]. Réponse A, facteur 3/2, parasite 25. |
| H05 | Pulsars en phase | E38 | D4 | Deux périodes entières p,q entre 2 et 9, différentes et avec PPCM ≤36; émettent ensemble à t=0. Choisir le premier instant commun suivant et les deux instants suivants du pulsar désigné, après le premier instant commun. | p=4 et q=6; premier commun 12; les deux impulsions suivantes du pulsar q sont 18 et 24. |
| H06 | Charge de l’extracteur | E43 | D4 | Générer 5 sites coût 2–7, rendement 3–15, budget 8–14. Choisir exactement 2 sites différents maximisant le rendement sans dépasser le budget. Comparer les 10 paires; conserver uniquement les optimums uniques. | A(2,4), B(3,7), C(4,9), D(5,12), E(6,13), budget 9. Réponse C+D, rendement21, coût9. |
| H07 | Centre de masse | E49 | D3 | Deux masses entières 1–6, écart d entre 4 et 12, choisir des valeurs donnant un barycentre entier ou demi-entier et calculer la distance à chacune. | mA=3, mB=1, d=8; distance à A=2, à B=6. |
| H08 | Réseau de transfert | E64 | D4 | Graphe de 4 nœuds entièrement connecté ou avec 5 arêtes, coûts distincts 1–9. Sélectionner les 3 arêtes de l'arbre couvrant minimum et le coût. Vérifier les triplets d'arêtes, la connexité et le coût minimal unique. | AB=5, AC=2, AD=7, BC=3, BD=6, CD=4. Réponse AC, BC, CD; coût9. |
| H09 | Catalogues recoupés | E67 et E71 | D4 | Trois ensembles A,B,C de 3–12 unités. Deux ou trois intersections 0–3, triple intersection 0–2. Construire depuis les sept régions disjointes du diagramme de Venn, puis demander la taille de l'union et la valeur de correction des doublons. | A=8,B=7,C=6; AB=2, AC=1, BC=2, ABC=1. Union17, correction nette4. |

## Exemple d'écran à l'ouverture

```
STOCK SCELLÉ
+ 2,40 × 10^18 matière
+ 4,25 × 10^12 énergie
+ 830 000 débris

Défi disponible : analyse des flux    Difficulté : difficile
                      [Commencer — 30 s]
```

Une fois démarré, afficher le temps de 30 à 0, l'objectif et les données de l'instance, puis une seule action de validation (ex : Confirmer le chemin). Les réponses à plusieurs champs sont validées ensemble. Des résultats partiels ou des réponses successives ne permettent pas de gagner du stock. Les défis hors ligne ne remplacent pas une validation obligatoire du laboratoire.
