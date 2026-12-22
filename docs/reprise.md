# Passation du projet à Claude Code

## Point de référence

Prototype 0.19.0, commit de code `527064c` (refonte de l'Arche à deux modules pressurisés). La présente passation est documentaire et peut être située dans un commit ultérieur. Dépôt GitHub : https://github.com/llecalvez-dotcom/matiere.

La version 0.19 a été exportée et lancée sur le Mac du créateur ; la signature locale a été vérifiée. Le test `two_poles.gd` a été exécuté en mode headless et en rendu réel. Les captures des deux pôles et du corridor ont été examinées. Ces vérifications couvrent la refonte récente ; elles ne certifient pas l'ensemble du jeu.

## État fonctionnel

| Domaine | Présent dans le prototype | Reste à confirmer ou améliorer |
|---|---|---|
| Intro | Menu, destruction, faille, premier atome | Mise en scène, audio, immersion, rythme et tutoriel |
| Arche | Deux pôles, corridor, baie panoramique, bureaux et machines, accès progressif | Finitions, cohérence visuelle de tous les angles, collisions et lisibilité des stations |
| Économie | 35 technologies, 18 quotas, fabrication par lots, prestige en cinq branches, automatisation | Recalibrage sur la progression actuelle avec tous les verrouillages, parcours zéro Big Bang |
| Énigmes | 18 expériences effectives s'échelonnant selon niveaux et invitations ; réserve hors ligne chronométrée | Variété, difficulté réelle, rythme tardif, adaptation des bonnes idées du catalogue historique (72) |
| Animation | Assemblage GPU, modèle solide, canon manuel, sorties automatiques, mouvements des corps | Polissage, plus de variété et détails, cohérence visuelle des gros lots |
| Univers | Positions sphériques, rendu multi-échelle, carte, télescope, observation 3D, galaxies et trous noirs procéduraux | Réalisme de la matière, lumière, textures, événements stellaires, occultations, diversité des systèmes spontanés |
| Gravitation | Inertie, gravité à résolution variable, octree, orbites liées ou libres, perturbations, anciennes orbites restaurées | Captures spontanées observables, validation sur des conditions physiques réalistes et performance à grande population |
| Évolution stellaire | Phases accélérées, récompenses, modèles de résidus, fiches scientifiques | Amélioration du réalisme et contrôle des cas limites sans pénaliser le joueur |
| Atlas et patrimoine | Pages illustrées, découvertes nommées, carte et registre | Exhaustivité, rigueur scientifique, crédits et licences |
| Final | Huit fiches illustrées, écran 100 %, retour à l'observatoire | Final cinématique spectaculaire demandé par le créateur |
| Sauvegarde | Reprise versions antérieures, snapshot compact, écriture atomique | Tests de migration exhaustifs, interruption d'écriture, performance sur grosses parties |
| Livraison | Application macOS jouable, sources GitHub, réglages d'export | Windows, Steam, tests matériels, signature commerciale et QA |

Il n'existe pas d'audit complet donnant un pourcentage fiable d'achèvement commercial. Le prototype permet une boucle de jeu jusqu'à une victoire fonctionnelle, mais la qualité finale et la durée cible ne sont pas validées.

## Priorités de reprise

1. **Réalisme et fluidité de l'univers.** Mesurer une partie représentative avec beaucoup d'objets. Évaluer la distribution 3D, la préservation des représentants, le mouvement autour de l'Arche, les captures et orbites libres. Contrôler les approximations physiques et les niveaux de détail. Corriger les limitations avec des tests numériques et graphiques.
2. **Animations et Arche.** Polir les machines, les transitions d'assemblage, l'accélération des billes et les tirs, les animations des paliers, la sortie des automates et la visibilité des orbites. Vérifier que les machines et passages restent interactifs selon les prérequis.
3. **Énigmes et science.** Diversifier les expériences facultatives sans les multiplier en fréquence. Calibrer leurs récompenses et la difficulté du défi hors ligne. Relire les fiches et les noms historiques.
4. **Évolution stellaire et final.** Renforcer les animations et le caractère spectaculaire des transitions, en préservant les quotas et récompenses. Concevoir le final comme un récit visuel de l'univers créé.
5. **Équilibrage et tests.** Rejouer de zéro à vitesse normale jusqu'au premier débris, aux premiers astéroïdes et à l'automatisation. Actualiser le simulateur Godot pour les dépendances des deux pôles. Comparer un parcours typique à plusieurs Big Bang et un parcours sans Big Bang. Mesurer la durée réelle, en particulier le temps de lecture/interactions.
6. **Préparation Steam.** Finitions UX, accessibilité, réglages, compatibilité Windows/macOS, plateformes de test, gestion des erreurs, crédits/licences, pipeline d'export, intégration et publication Steam.

Les priorités s'adaptent à la prochaine consigne du créateur. Ce document décrit le travail restant, sans présumer de nouvelles exigences.

## Attention aux documents historiques

Le README de jeu contient plusieurs sections datées. Par exemple, la section 0.17 explique la formation de systèmes attribués, remplacée en 0.18 par des conditions orbitales libres. L'ancien texte de campagne explique un coût de cinq points au Big Bang, alors que le script actuel crédite les points et les dépense dans les branches. Les simulations Python 0.2/0.3 et les durées Godot 0.10/0.14 sont des références historiques. L'ancienne proposition de 72 énigmes n'est pas entièrement implémentée. Consulter le code et [direction-actuelle.md](direction-actuelle.md) avant de reprendre une mécanique.

## Démarrage conseillé pour une nouvelle instance

Lire `CLAUDE.md`, le README et les documents de reprise, puis ouvrir le projet dans Godot. Exécuter le test des deux pôles. Vérifier les fichiers touchés par la prochaine tâche dans [architecture.md](architecture.md), contrôler les changements Git et produire une nouvelle version Mac quand le créateur demande une mise à jour jouable. Documenter les résultats et les hypothèses pour permettre la prochaine reprise, avec les liens vers les fichiers concernés.
