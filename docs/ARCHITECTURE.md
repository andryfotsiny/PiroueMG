# Architecture de PiroueMG

## Le principe
```
vidéos, GPS, mesures  →  scripts Python (outils/)  →  fichiers JSON  →  jeu Godot (jeu/)
```
Godot ne lit jamais les données brutes. On peut donc changer de source (cour, GPS, plus tard OSM)
sans réécrire le jeu.

## Les deux fichiers lus par le jeu
**`jeu/donnees/route.json`** : le chemin roulable. Chaque point contient :

| Champ | Sens |
|---|---|
| `x`, `y`, `z` | est, nord, hauteur, en mètres |
| `largeur` | en mètres |
| `revetement` | `bitume`, `beton`, `terre`... |
| `source` | `osm`, `gps`, `video` ou `invente` |
| `reel` | `false` si le point est inventé |

Le format est vérifié par `outils/format_route.py`. Pour la cour, la source est `video`.

**`jeu/donnees/lieu.json`** : murs, portes, volumes, voisins, couleurs.

**`jeu/donnees/pieces.json`** : pièces, améliorations et entretien du garage, écrit par `outils/creer_pieces.py`.
Chaque élément dit d'où il vient (`source`) et sa `precision` (mesuré, estimé, inconnu).
Créé par `outils/creer_lieu.py`, lu par `jeu/monde/decor/lieu/lieu_3d.gd`.
Les morceaux refaits dans Blender (`modeles` dans `lieu.json`) sont posés par `modele_blender.gd`, dans le même dossier.

## Repères
- JSON : x = est, y = nord, z = hauteur.
- Godot : x = est, y = haut, z = sud. Un point (x, y, z) devient `Vector3(x, z, -y)`.
  La conversion est faite à un seul endroit : `jeu/monde/route/donnees_route.gd`.

## Dossiers existants
| Dossier | Rôle |
|---|---|
| `donnees/test*` | trajets d'origine, jamais modifiés |
| `donnees/traite/` | résultats des scripts |
| `outils/sources/` | une source de route par fichier (`gps.py`, `invente.py`) |
| `outils/video/` | `aligner_frames.py`, copié du projet trajet-3d |
| `outils/tests/` | tests Python |
| `jeu/modes/balade/` | `balade.gd` assemble tout et lit les commandes. À côté : `chutes.gd` (tomber, se relever), `menus_balade.gd` (pause, matériel, bouton « retour »), `surveillance.gd` (demande avant de baisser un réglage si ça ralentit), `vue_balade.gd` (guidon, vue libre), `camera_suivi.gd` (mouvements de la caméra), `options_essai.gd` (`--demo`, `--capture`…), `pilote_auto.gd` |
| `jeu/monde/route/` | lecture de `route.json` et dessin de la route |
| `jeu/modes/balade/` (RN7) | `route_rn7.gd`, son chrono (`chrono_route.gd`, sans écran) et sa fiche (`fiche_route.gd`) ; le bouton est commun avec la piste (`interface/compteur/ecran_chrono.gd`), le temps est dans `bloc_chrono.gd` |
| `jeu/modes/course/` | piste d'essai : hérite de la balade ; feu de départ, chrono (`chrono.gd`, sans écran) et fiche de résultats |
| `jeu/monde/piste/` | la piste droite, ses mesures (`reglages_piste.gd`), le paysage (`paysage_3d.gd`, `paysage.glb`) et leurs matières |
| `jeu/monde/terrain/` | sol (plat pour l'instant) |
| `jeu/monde/decor/lieu/` | construit la cour (dessin et collisions) à partir de `lieu.json` |
| `jeu/monde/ambiance/` | ciel (avec les nuages en volume de la RN7), brouillard, soleil, jour ou soir, photos de la cour pour les reflets |
| `jeu/moto/fiches/` | une fiche par moto (`g6.tres`) : cotes, conduite, pilote, chute et liste des pièces. `moto_choisie.gd` dit laquelle on utilise |
| `jeu/moto/physique/` | mouvement, dessin entre deux calculs (`entre_deux.gd`), réglages (`moto_simple.tres`) et chronomètre du banc (`banc_essai.gd`) |
| `jeu/moto/pieces/` | améliorations : lit `donnees/pieces.json` et change une copie des réglages |
| `jeu/garage/` | le garage : scooter sur le banc, page des améliorations, courbe du moteur en direct |
| `jeu/interface/materiel/` | la fenêtre « Mon matériel », commune au garage et à la route |
| `jeu/moto/moteur/` | tours du moteur, essence, son du moteur et klaxon |
| `jeu/moto/visuel/` | dessin de la moto, échappement choisi (`echappement_visuel.gd`), suspension, béquille, écran de son compteur, feux, matières, rétroviseurs, fumée, poussière et ombre sous les roues |
| `jeu/moto/pilote/` | le pilote : corps, gestes, mains et pieds |
| `jeu/interface/commandes/` | volant à glisser, barre de gaz, frein arrière et frein avant, démarreur, téléphone penché, clavier ; page pour placer les touches |
| `jeu/interface/commandes/icones_touches.gd` | les dessins des touches rondes |
| `jeu/interface/commandes/image_touches.gd` | les touches rondes en une seule image, refaite seulement quand une touche change |
| `jeu/interface/compteur/` | affichage en roulant : cadran rond (`cadran.gd`), route complète (`carte_complete.gd`), carte ronde (`carte_ronde.gd` et son dessin `.gdshader`), bloc du chrono (`bloc_chrono.gd`), couleurs et lettres (`style_compteur.gd`), images par seconde |
| `jeu/interface/polices/` | la police Barlow Condensed et sa licence |
| `jeu/interface/vue_libre/` | gestes et boutons de la vue libre (regarder autour du scooter, ou le paysage) |
| `jeu/interface/pause/` | menu de pause |
| `jeu/interface/menus/` | menu principal, réglages (`page_reglages.gd`, une ligne = `ligne_reglage.gd`), pilote, galerie |
| `outils/essais/` | essais automatiques du jeu : `GODOT=chemin outils/essais/lancer.sh` |
| `outils/photos/` | convertit les photos `.heic` du téléphone en `.jpg` |
| `outils/blender/` | construit le scooter, ses échappements, le pilote, les deux maisons, le passage, le garage et les murs de la cour. Pièces communes : `pieces.py`, règles : `GUIDE_DECOR.md` : `blender --background --python outils/blender/creer_moto.py` |
| `jeu/partage/reglages/` | choix du joueur, gardés dans le téléphone |
| `jeu/partage/materiaux/` | matières communes |

## Qui parle à qui
- `balade.gd` lit les commandes et les donne à la moto.
- La moto annonce `vitesse_changee` et `inclinaison_changee` (des *signaux* : elle prévient, sans
  savoir qui écoute). Le compteur écoute la vitesse, le dessin de la moto écoute l'inclinaison.

## Places prévues, dossiers pas encore créés
- `jeu/monde/decor/` : végétation, rizières, maisons, bornes
- `jeu/coeur/` : sauvegarde, réglages, signaux globaux
- Peinture, atelier et entretien du garage (voir `GARAGE.md`)
- `outils/sources/osm.py`, `outils/relief/` : route complète
- Tronçons chargés à la demande (65 km) : `route_3d.gd` dessine déjà par morceaux, mais il charge
  encore tout d'un coup.

## Commandes utiles
```
python3 outils/creer_lieu.py                     # refaire la cour (lieu.json, route.json, plan)
.venv/bin/python outils/creer_textures.py        # refaire les matières et les nuages
.venv/bin/python outils/creer_textures_piste.py  # refaire le goudron et la terre de la piste
python3 outils/creer_route.py                    # route d'essai du prototype, remplace le parcours
python3 -m unittest discover -s outils/tests     # lancer les tests
```

## La vraie route (RN7)

1. `outils/sources/route_osm.py` lit les données téléchargées dans `donnees/route_5km/` (jamais sur GitHub) ; `carte_route.py` dessine la carte.
2. `outils/sources/preparer_route.py` écrit `jeu/donnees/route_rn7.json` (route, ponts, relief) et `jeu/donnees/cartes.json` (choix de la carte).
   `decor_route.py` y ajoute l'eau et les sortes de sol, et prépare `jeu/donnees/route_rn7_decor.json` (maisons, arbres, eau, petites routes).
3. `jeu/monde/route/route_reelle.gd` lit la route et donne la hauteur du sol ; `route_reelle_3d.gd` la dessine par morceaux ;
   `decor_route.gd` pose le décor sur ces morceaux, avec les modèles de la piste (`Paysage3D`). `ombres_peintes.gd` dessine leurs ombres sur le sol, une fois pour toutes. `usure_route.gd` pose les plaques et les fissures sur le goudron (Élevé et Ultra). `bord_route.gd` casse les bords : terre, gravier et morceaux d'asphalte. `plantes_route.gd` ajoute l'herbe haute, les arbustes et les bananiers.
4. `jeu/modes/balade/route_rn7.gd` hérite de la balade. `jeu/interface/menus/page_cartes.gd` et `carte_parcours.gd` : le choix de la carte.

Essai : `outils/essais/rn7.gd`. Options de test : `--depart=km`, `--sans-decor`.
