# Crédits et licences

Le jeu affiche ces crédits dans **Réglages → Crédits** (`game/credits.gd`). Garder les deux à jour ensemble.

## Images incluses dans le jeu

| Fichier | Sujet | Crédit | Conditions |
|---|---|---|---|
| `game/ngc1232.jpg` | NGC 1232, photo eso9845d | ESO | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) : citer « ESO » et signaler les modifications. Dans l'Atlas, l'image est montrée telle quelle, légende « ESO, CC BY 4.0 » |
| `game/atlas_photos/debris.jpg` | Particules éjectées de Bennu (plus affichée depuis la 0.29) | NASA/Goddard/University of Arizona/Lockheed Martin | [Règles d'usage des médias de la NASA](https://www.nasa.gov/nasa-brand-center/images-and-media/) |
| `game/atlas_photos/bennu.jpg` | Mosaïque de Bennu | NASA/Goddard/University of Arizona | idem |
| `game/atlas_photos/moon.jpg` | Face visible de la Lune | NASA/GSFC/Arizona State University | idem |
| `game/atlas_photos/earth.jpg` | Blue Marble 2002 | NASA/Goddard Scientific Visualization Studio | idem |
| `game/atlas_photos/jupiter.jpg` | Mosaïque de Cassini | NASA/JPL/Space Science Institute | idem |
| `game/atlas_photos/sun.jpg` | Soleil par SDO | NASA/GSFC/SDO | idem |

Ni la NASA ni l'ESO ne soutiennent le jeu : ne pas utiliser leurs logos, ni le laisser entendre sur la page Steam.

## Créations du projet

- Planètes, étoiles, galaxies, machines, Arche et interface : générées par le code du dépôt.
- Astronaute du menu : modelé par `game/drifter.gd` depuis la 0.26. L'ancienne image `game/astronaut.png`, d'origine inconnue, reste dans le dépôt mais ne sert plus et n'entre pas dans les applications exportées.
- `game/finale_music.res` : musique du grand final, synthétisée par `tools/finale_music.py`, sans échantillon extérieur.
- Sons du jeu : synthétisés au lancement (`main.gd`).
- `game/sounds/` : Big Bang, alerte, impact, propulseurs, tir, éclatement et soudure, synthétisés par `tools/effets_sonores.py` ; voix des 18 familles, cloche, ronron et éclat, synthétisés par `tools/voix.py`. Aucun échantillon extérieur.
- `game/exposants.ttf`, `game/exposants_gras.ttf` : chiffres en exposant, tracés par `tools/exposants.py`.
- `game/icon.svg` : icône du projet.

## Logiciels

Godot Engine 4.5.1, licence MIT. L'écran « Licences des logiciels inclus » affiche le texte complet fourni par le moteur, composants tiers compris : cette mention est obligatoire dans toute version distribuée.

Les textes utilisent les polices du système du joueur (`SystemFont`). Aucune police n'est distribuée avec le jeu, mais l'apparence peut donc changer d'un ordinateur à l'autre.
