# Crédits

- Moteur : Godot Engine 4.8, licence MIT (https://godotengine.org/license)
- Données et vidéos de la cour : Michel
- Reconstruction 3D : COLMAP / pycolmap, licence BSD (outil de travail, absent du jeu)
- Icône et modèle de la moto : faits pour le projet

- Son du moteur : le vrai G6 de Michel, enregistré par lui
- Matières et nuages : calculés par `outils/creer_textures.py`, faits pour le projet
- Goudron, terre, feuilles, briques et granite de la piste : calculés par `outils/creer_textures_piste.py`, faits pour le projet
- Goudron usé, plaques, fissures, bords cassés et terre de la RN7 : calculés par `outils/creer_textures_route.py`, faits pour le projet
- Nuages de la RN7 : calculés par `outils/creer_ciel.py`, faits pour le projet

Aucune texture ni aucun modèle extérieurs pour l'instant. Une seule donnée extérieure : la route RN7 (voir plus bas).

## Photos du menu
Photos recadrées et réduites, plaques floutées. Fichiers dans `jeu/interface/menus/images/cartes/`.

| Carte | Auteur | Origine |
|---|---|---|
| BALADE | M H | Unsplash, photo pQ4IyDzHRRE |
| RANDONNÉE | Yogendra Singh | Unsplash, photo isr-N399PKs |
| GARAGE | Bharat Singh | Unsplash, photo DZMqqHYWfko |
| MULTIJOUEUR | Nitin Rajput | Unsplash, photo 2XUo6MX2N7w |
| COURSE | auteur à retrouver | Unsplash, selon Michel (fichier `menu1.jpg`) |

## Mesures du scooter
Manuel du propriétaire Kymco G6 150, donné par Michel. Il sert à mesurer. Aucune page ni image du manuel n'est
dans le jeu.

## Outil 3D
Blender 5.3.1 (blender.org), gratuit, licence GPL. Il sert à construire le scooter et n'est pas dans le jeu.
- Corps et squelette du pilote : MPFB / MakeHuman pour Blender (corps en licence CC0, outil en GPL 3, non inclus dans le jeu)
  https://extensions.blender.org/add-ons/mpfb/
- Klaxon, clignotant, pneus, bruits des sols, freins, chocs et bips du feu de départ : fabriqués par calcul pour ce jeu (`outils/creer_sons.py`)

## Route RN7

- Tracé : © les contributeurs d'OpenStreetMap, licence ODbL (openstreetmap.org/copyright). Affiché dans le jeu.
- Hauteurs : Copernicus DEM GLO-30, © DLR e.V. 2010-2014 et © Airbus Defence and Space GmbH 2014-2018, fourni dans le cadre de COPERNICUS par
  l'Union européenne et l'ESA ; tous droits réservés.

## Police

- Barlow Condensed (SemiBold Italic), © 2017 The Barlow Project Authors, licence SIL OFL 1.1. Source : github.com/google/fonts. Licence dans `jeu/interface/polices/`.
