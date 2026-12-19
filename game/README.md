# MATIÈRE · Arche 0.3.0

## Jouer

Ouvre `Matiere-Arche-03.app` sur macOS ou importe `project.godot` dans Godot 4.5.1. Clique pour lancer la transmission, puis traverse la faille.

La première expérience consiste à fabriquer un atome d’hydrogène-1 neutre. Tant qu’elle n’est pas réussie, la collecte reste verrouillée. Les expériences suivantes apparaissent ponctuellement sous forme d’invitations. Elles sont facultatives et accordent chacune un bonus permanent de 5 % par point de connaissance. Un défi reporté reste accessible individuellement via Atomes.

Glisse pour tourner sans te déplacer. Les flèches permettent aussi de tourner, Tab sélectionne la machine suivante, B revient à la baie et Échap ouvre les réglages ou ferme un panneau.

- **Matière** collecte des unités par clic après la création du premier atome.
- **Collecteur** achète les 35 technologies à mesure que le budget le permet.
- **Atomes** propose une expérience disponible à la fois.
- **Fonderie** fabrique et lance les 18 familles, à l’unité ou en lot maximal.
- **Archives** conserve les explications.
- **Big Bang** permet une renaissance facultative.

## Règles de campagne 0.3

Les 18 cibles du catalogue cosmologique sont reprises de la conception. Elles regroupent les populations, dont effondrements stellaires, systèmes, galaxies et amas. Le total est la somme de ces quotas, environ 1,1 × 10³⁴ objets. Les chiffres très élevés sont des extrapolations de jeu. Le pourcentage indique les objets envoyés et crédités, divisés par ce total. Fabriquer, acheter ou collecter de la matière laisse le pourcentage inchangé. Seuls les lancements achevés l'augmentent. Les compteurs de population utilisent des chaînes décimales entières exactes.

Les 35 technologies et les 18 quotas sont accessibles sans Big Bang. La victoire est obtenue lorsque chaque quota est atteint. La fabrication parallèle permet d'envoyer jusqu’à 10^(niveau−1) objets par commande, dans la limite de la matière et du quota restant.

Après un Big Bang, les lancements cumulés restent acquis. Les corps visibles, la matière, les machines et le compteur de cycle repartent à zéro. Les points gagnés se basent sur les objets lancés dans le cycle depuis le dernier Big Bang. Le seuil du premier est de cinq objets, puis il est multiplié par 10⁴ à chaque renaissance (maximum huit). Au seuil, le gain est de cinq points. Chaque doublement du nombre d’objets envoyés accorde un point supplémentaire. Un Big Bang coûte cinq points et multiplie le rendement de base par trois. Les points restants financent le raffinage.

La production en ligne est accélérée par défaut à ×30 pour tester. Le mode ×1 est disponible dans les réglages. La durée réelle complète n’a pas encore été recalibrée pour ces nouvelles règles. Les anciens résultats du simulateur concernent l’équilibrage historique.

## Sauvegarde et reprise

Cette version dispose de sa propre sauvegarde, `~/Library/Application Support/Matiere-Arche-03/arche-03.json`. Les fichiers des versions précédentes sont conservés indépendamment. Le jeu enregistre automatiquement toute progression. Le stock en attente hors ligne correspond à 5 % de la production automatique à vitesse normale sur quatre heures maximum. Résoudre H01 dans les 30 secondes permet de récupérer le stock. Une erreur ou une expiration fait perdre uniquement ce stock.

## Tester et exporter

Depuis la racine du dépôt, avec Godot 4.5.1 et ses modèles d'export installés :

```sh
godot --headless --path game --import
godot --headless --path game --script res://tests/playthrough.gd --quit-after 300
godot --headless --path game --export-release macOS ../Matiere-Arche-03.app
codesign --verify --deep --strict --verbose=2 Matiere-Arche-03.app
open Matiere-Arche-03.app
```

Le parcours automatisé vérifie la première création atomique, les clics, les invitations d'énigmes et les solutions, les lancements, la renaissance, la sauvegarde, le défi hors ligne et une victoire sans renaissance avec les 18 quotas. L’export universel Apple Silicon et Intel utilise une signature locale ad hoc.

Les huit expériences du premier chapitre sont jouables. Le reste des énigmes, les cycles stellaires complets, le final scientifique cinématique, les rendus astronomiques détaillés et l’intégration Steam restent à développer.

## Image astronomique et choix de représentation

[NGC 1232, photographie eso9845d](https://www.eso.org/public/images/eso9845d/) · Crédit **ESO** · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) · [Conditions de l’ESO](https://www.eso.org/public/copyright/). Le fichier source `ngc1232.jpg` est conservé dans le projet. Le jeu applique un cadrage, une inclinaison, des réglages de luminosité et une composition avec une planète, un ciel étoilé et les effets animés de destruction et de traversée. Le crédit est visible pendant le prologue.

Le scénario de la faille relève de la fiction. Les roches sont générées en 3D avec relief, cratères et éclairage directionnel. La trajectoire et l’échelle sont ajustées pour la lisibilité depuis la baie. Chaque lancement est comptabilisé. La vue représente jusqu’à 90 corps en même temps.
