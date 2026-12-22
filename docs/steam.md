# Préparation Steam

## Prêt

- Deux préréglages d'export : `macOS` (universel, signature locale) et `Windows` (x86_64, fichier unique).
- Crédits et licences consultables dans le jeu.
- Réglages : volume, plein écran, graphismes, éclairs adoucis.
- Copie de secours de la sauvegarde, reprise automatiquement si le fichier est illisible.

## À faire par le créateur

1. **Compte Steamworks** : inscription, identité, informations fiscales et bancaires, frais de publication.
2. **Signature Apple** : compte Apple Developer, certificat « Developer ID Application », puis notarisation. Sans elle, macOS avertit le joueur au lancement.
3. **Signature Windows** : facultative sur Steam, utile hors Steam.
4. **Astronaute du menu** : confirmer l'origine de `game/astronaut.png` ou le remplacer (voir `credits.md`).
5. **Page du magasin** : textes, captures, bande-annonce, classification par âge et avertissement sur les éclairs lumineux.

## À vérifier avant la sortie

- Installer et jouer sur un vrai PC Windows, dont un modèle modeste, et sur un Mac Intel.
- Une partie complète jouée par une personne : `tests/pacing_full.gd` n'est qu'une simulation.
- Relire les quantités et les textes scientifiques avec une source pour chacun.
- Steam Cloud : synchroniser `arche-19.json` dans le dossier `Matiere-Arche-05` du joueur.

## Exporter

Le modèle d'export doit avoir exactement la version du moteur (4.5.1).

```sh
mkdir -p dist/Matiere-Windows
godot --headless --path game --export-release macOS "$PWD/dist/Matiere.app"
godot --headless --path game --export-release Windows "$PWD/dist/Matiere-Windows/Matiere.exe"
```

Le dossier `dist/` est ignoré par Git.
