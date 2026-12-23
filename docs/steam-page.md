# Page Steam : textes proposés

Brouillon à relire par le créateur. Rien n'est publié.

## Description courte (300 caractères au plus)

> Dernier passager d'une Arche blanche et calme, reconstruis l'univers à partir d'un seul atome d'hydrogène. Collecte la matière, fabrique des mondes, lance-les par la baie et regarde le ciel se remplir : astéroïdes, planètes, étoiles, trous noirs, puis galaxies entières.

## Description longue

**Tout recommence avec un atome.**

L'univers a disparu. Il reste l'Arche, un vaisseau-laboratoire, et toi. Assemble un atome d'hydrogène à la main, puis transforme la matière en astres et lance-les un par un dans le vide.

**Un ciel que tu remplis toi-même.** Chaque objet lancé existe : il a sa forme, sa place, son mouvement. Retrouve-le à l'œil nu, au télescope ou sur la carte. Les étoiles éclairent tes planètes, vieillissent et meurent.

**Des machines à habiter.** Marche dans l'Arche, étudie des plans au laboratoire, coule tes astres à la Fonderie, puis laisse les automates prendre le relais.

**82 expériences à résoudre.** Équilibre une orbite, reconnais un spectre, écoute deux trous noirs fusionner. Chaque découverte ouvre une page de l'Atlas.

**Des rencontres, parfois dangereuses.** Une comète frôle la baie, un astéroïde fonce sur toi : esquive, tire, ou encaisse et répare.

**Et un bouton rouge.** Le Big Bang efface tout et te rend plus fort. Tu peux aussi finir sans jamais y toucher.

- 18 familles d'objets, du débris à l'amas de galaxies
- Des quantités exactes, jusqu'à 10³⁴ objets
- Images de la NASA et textes scientifiques relus avec leurs sources
- Une vraie fin

## Fiche

| Champ | Proposition |
|---|---|
| Genres | Simulation, Casual, Indépendant |
| Étiquettes | Incrémental, Espace, Science, Relaxant, Éducatif, 3D, Vue à la première personne, Solo |
| Langue | Français (interface). Pas de voix |
| Joueurs | Solo |
| Durée annoncée | 15 à 25 heures : **simulée**, à confirmer par de vraies parties avant de l'écrire |

## Avertissement sur les éclairs

> Ce jeu contient des éclairs lumineux (Big Bang, supernova, impacts). Un réglage permet de les adoucir.

## Contenu créé avec l'aide d'une IA

Steam demande si des contenus du jeu (code, images, sons, textes) ont été créés avec une IA générative. C'est le cas ici : il faut répondre oui, « contenu pré-généré ». Texte proposé, à corriger si c'est inexact :

> Le code, les modèles et textures procéduraux, les effets sonores, la musique et une partie des textes ont été créés avec l'aide d'une IA, sous la direction du créateur. Les photographies viennent de la NASA. Aucun contenu n'est généré pendant la partie.

## Images

Un script produit les captures et les visuels avec le vrai moteur, sur une partie fictive :

```sh
mkdir -p dist/steam
godot --path game --script "$PWD/tools/steam_captures.gd" -- "$PWD/dist/steam" milieu
```

Remplacer `milieu` par `fin`, `films` ou `visuels` pour les autres séries.

| Image | Taille demandée | Fichier |
|---|---|---|
| Captures | 1920 × 1080 au moins, 16:9 | `01-univers.png`, etc. |
| En-tête | 920 × 430 | `visuel-entete-920x430.png` |
| Petite vignette | 462 × 174 | `visuel-petite-462x174.png` |
| Vignette principale | 1232 × 706 | `visuel-principale-1232x706.png` |
| Vignette verticale | 748 × 896 | `visuel-verticale-748x896.png` |
| Bibliothèque | 600 × 900 | `visuel-bibliotheque-600x900.png` |
| Bannière de bibliothèque | 3840 × 1240, sans texte | `visuel-banniere-3840x1240.png` |
| Logo de bibliothèque | fond transparent | `visuel-logo-1280x720.png` |

Tailles relevées dans la documentation Steamworks : [boutique](https://partner.steamgames.com/doc/store/assets/standard), [bibliothèque](https://partner.steamgames.com/doc/store/assets/libraryassets). Le titre est composé avec Avenir Next, la police du système macOS : vérifier sa licence pour un usage commercial, ou en choisir une libre.
