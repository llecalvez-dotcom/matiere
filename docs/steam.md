# Préparation Steam

## Prêt

- Deux préréglages d'export : `macOS` (universel, signature locale) et `Windows` (x86_64, fichier unique).
- Crédits et licences consultables dans le jeu.
- Réglages : volume, plein écran, trois niveaux de graphismes, éclairs adoucis. Le jeu s'allège seul si l'image est saccadée.
- Écrans 16:9, 16:10 et 21:9 : la scène occupe toute la largeur.
- Avertissement sur les éclairs dès le menu.
- « Vitesse de test ×30 » absente des applications exportées : réglage réservé au lancement depuis les sources.
- Astronaute du menu modelé par le code (`game/drifter.gd`) : aucune image d'origine inconnue dans l'application.
- Textes scientifiques relus : [sources.md](sources.md).
- Textes de la page, captures et visuels : [steam-page.md](steam-page.md).
- Copie de secours de la sauvegarde, reprise automatiquement si le fichier est illisible.

## À faire par le créateur

1. **Compte Steamworks** : inscription, identité, informations fiscales et bancaires, frais de publication.
2. **Signature Apple** : compte Apple Developer, certificat « Developer ID Application », puis notarisation. Sans elle, macOS avertit le joueur au lancement.
3. **Signature Windows** : facultative sur Steam, utile hors Steam.
4. **Page du magasin** : relire [les textes proposés](steam-page.md), choisir cinq captures ou plus, monter une bande-annonce, remplir le questionnaire de contenu.
5. **Déclaration IA** : le [questionnaire de contenu](https://partner.steamgames.com/doc/gettingstarted/contentsurvey) demande de déclarer les contenus créés avec une IA.

## Calendrier

D'après la documentation Steamworks : [frais de 100 $ par jeu](https://partner.steamgames.com/steamdirect/), [page « Prochainement » visible au moins deux semaines](https://partner.steamgames.com/doc/store/coming_soon) avant la sortie, [examen de 3 à 5 jours ouvrés](https://partner.steamgames.com/doc/store/releasing). Un délai s'ajoute entre le paiement et la sortie : 21 ou 30 jours selon les versions de la documentation, à vérifier dans Steamworks.

## À vérifier avant la sortie

- Installer et jouer sur un vrai PC Windows, dont un modèle modeste, et sur un Mac Intel.
- Une partie complète jouée par une personne : `tests/pacing_full.gd` n'est qu'une simulation.
- Steam Cloud ([Auto-Cloud](https://partner.steamgames.com/doc/features/cloud)) : racine `WinAppDataRoaming`, dossier `Matiere-Arche-05`, fichier `arche-19.json` ; pour macOS, remplacer la racine par `MacAppSupport` avec le même dossier. À essayer sur deux ordinateurs.

## Exporter

Le modèle d'export doit avoir exactement la version du moteur (4.5.1).

```sh
mkdir -p dist/Matiere-Windows
godot --headless --path game --export-release macOS "$PWD/dist/Matiere.app"
godot --headless --path game --export-release Windows "$PWD/dist/Matiere-Windows/Matiere.exe"
```

Le dossier `dist/` est ignoré par Git.
