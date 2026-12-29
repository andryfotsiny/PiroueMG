# PiroueMG : consignes pour Claude Code

## 1. Le projet
PiroueMG est un jeu de simulation moto en 3D pour Android. Il reproduit la route
Fianarantsoa - Ranomafana (Madagascar), environ 65 km, goudronnée, étroite et
sinueuse. C'est le VRAI projet, pas un test.

- Moteur : Godot 4.8 (version standard), GDScript typé, rendu Mobile
- Téléphone cible : Samsung SM-S9080, écran en paysage
- Outils : gratuits uniquement (en dehors de mon abonnement Claude)
- Je développe en Python mais je découvre Godot : explique-moi simplement

## 2. Priorités
1. La route : tracé, largeur, pentes, virages, revêtement
2. Le paysage : relief, végétation, rizières, maisons
3. Plus tard : simulation moto, types de moto, garage (couleurs, kits, moteurs),
   modes drag, circuit, randonnée, puis jeu en ligne

La moto actuelle reste simple : elle sert à rouler et à juger la route.

## 3. État actuel
Un prototype a validé la chaîne : GPS, script Python, route 3D, moto, boutons
tactiles, APK sur le téléphone.
- Marque-le avec un tag Git "prototype" avant tout changement.
- Tu peux réécrire son code. Garde la configuration d'export Android.

## 4. Données et premier objectif : ma cour, en réel
Premier paysage à construire : ma cour avec le garage, telle qu'elle est.
Données à utiliser (déjà dans le projet, ne modifie ni ne déplace les originaux) :
- donnees/test-3-reel_trajet_20261229_120425_aller/test-3-reel/trajet_20261229_120425_aller/
- donnees/test-3-reel_trajet_20261229_120844_retour/test-3-reel/trajet_20261229_120844_retour/
donnees/test2/ est un ancien essai : sers-t'en seulement en complément.
Lis aussi docs/INVENTAIRE_COUR.md (première observation des vidéos, à vérifier).
Avant tout commit, ajoute les fichiers .zip de donnees/ au .gitignore.

- AUCUN décor imaginaire. Ce qui n'est visible ni sur la vidéo ni sur mes photos
  reste vide ou gris, et tu me le signales.
- À cette échelle (environ 20 m), le GPS (précision 4 m) ne peut pas donner la
  forme des lieux. Utilise la vidéo (images extraites), le gyroscope et les mesures
  que je te donnerai au mètre ruban. Tu peux essayer COLMAP pour retrouver la
  trajectoire de la caméra, après m'avoir demandé.
- Avant de construire, dresse la liste de ce que tu vois (murs, portes, portails,
  couleurs, sol, bordures carrelées) et des mesures ou photos qui te manquent.
- Le résultat attendu : je reconnais ma cour et je peux y rouler lentement.

La route Fianarantsoa - Ranomafana vient ensuite, avec mes données réelles de 1 km
(dans environ 5 jours). N'utilise pas OpenStreetMap pour l'instant.

Photos à la demande : je ne les fais pas à l'avance. Construis d'abord avec la vidéo.
Ensuite, quand un détail manque ou reste flou, demande-moi des photos précises :
- numérotées, avec l'élément visé (ex. : portail, porte de garage de droite) ;
- où me placer et de quel côté regarder ;
- avec une image tirée de la vidéo pour me montrer l'endroit ;
- les mesures utiles au même moment.
Note ce qui reste approximatif dans docs/DETAILS_A_AMELIORER.md.

Format de mon application de collecte (un dossier par trajet, aller ou retour) :
video_00N.mp4, frames.csv, gps.csv (1 Hz), sensors.csv (accéléromètre et gyroscope
50 Hz, baromètre 5 Hz), marques.csv, evenements.csv, info.json.
Les images de la vidéo ne correspondent pas ligne à ligne à frames.csv : le script
aligner_frames.py (dossier trajet-3d/outils de mon collecteur, à copier ici) doit
être lancé sur chaque trajet.

## 5. Source de route remplaçable (règle essentielle)
La cour aujourd'hui, la route avec mon GPS demain, sans réécrire le jeu.

- Chaque source (osm, gps, invente) produit le même fichier route.json.
- Chaque point contient : x, y, z en mètres, largeur, revêtement, source, reel.
- Godot ne lit que route.json, jamais les données brutes.

Relief : Copernicus mesure aussi les arbres et les bâtiments. Ne colle donc pas la
route sur ce relief. Lisse son profil, puis ajuste le terrain autour d'elle. Avec
mes données, corrige les pentes à l'aide du GPS et du baromètre.

## 6. Structure du projet
```
PiroueMG/
  docs/            ARCHITECTURE.md, DECISIONS.md, CREDITS.md
  donnees/         brut/ (trajets, OSM, relief)  traite/ (route.json)
  outils/          scripts Python
    sources/       osm.py, gps.py
    relief/  video/  tests/
  jeu/             projet Godot
    coeur/         sauvegarde, réglages, signaux globaux
    monde/
      route/       maillage, collision, bords, marquage
      terrain/     relief, tuiles
      decor/       vegetation/ rizieres/ maisons/ bornes/
      ambiance/    ciel, lumière, météo
    moto/          physique/ visuel/ pieces/ (vide pour l'instant)
    garage/        (prévu, non développé)
    modes/         balade/
    interface/     commandes/ compteur/ menus/
    partage/       materiaux/ textures/ sons/
    tests/
```
Règles :
- une scène par dossier, avec son script ; noms en snake_case
- réglages et catalogues dans des Resources, pas en dur dans le code
- communication par signaux ; la physique ignore l'interface et le visuel
- prévoir le découpage de la route en tronçons chargés à la demande (65 km)
- hors ligne d'abord ; gros fichiers bruts exclus de Git

## 7. Réalisme (à adapter au téléphone)
Dans cet ordre, en mesurant les images par seconde après chaque ajout
(objectif : 60) :
1. relief avec bosses et talus, plus de sol parfaitement plat
2. matières avec normal map et rugosité : bitume, terre rouge, roche, troncs
3. ciel HDRI, soleil bas, ombres
4. occlusion précalculée au pied des arbres et des maisons
5. végétation instanciée, avec niveaux de détail et feuilles à contre-jour
6. brouillard de distance, poussière sous les roues
7. étalonnage des couleurs et léger halo
Le rendu Mobile n'a pas le brouillard volumétrique ni les reflets à l'écran :
propose des substituts. Pas de flou de mouvement pour l'instant.

## 8. Références (à étudier, pas à copier aveuglément)
Ce sont des sources d'information. Vérifie la licence et la compatibilité avec
Godot 4.8 avant d'utiliser quoi que ce soit.

Architecture
- https://www.gdquest.com/library/modular_game_architecture/
- https://github.com/abmarnie/godot-architecture-organization-advice

Godot
- https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html
- https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html

Terrain et route (essai isolé sur le téléphone avant d'adopter)
- https://terrain3d.readthedocs.io/en/latest/docs/mobile_web.html
- https://github.com/TheDuckCow/godot-road-generator

Moto
- https://github.com/rishabhsinghio/Godot-Simple-Motorcycle-Physics
- https://store.godotengine.org/asset/kenney/starter-kit-racing/

Ressources 3D libres (CC0)
- https://polyhaven.com
- https://ambientcg.com

Données et crédits obligatoires
- https://www.openstreetmap.org/copyright/attribution-guide/
- Copernicus DEM GLO-30 : respecte la mention demandée par sa licence
- https://dataspace.copernicus.eu/explore-data/data-collections/copernicus-contributing-missions/collections-description/COP-DEM

Idées de réalisme (écrites pour three.js, à transposer)
- https://motionmaker.fr/route

## 9. Méthode de travail
1. Lis le projet et propose un plan par étapes. Attends mon oui.
2. Une étape à la fois, testée sur le PC puis sur le téléphone, puis un commit.
3. Demande avant d'installer ou de télécharger, avec la taille (ma connexion
   fait des pauses). Aucun service payant.
4. Écris des tests pour la conversion des coordonnées et la génération de route.
5. Tiens à jour ARCHITECTURE.md, DECISIONS.md et CREDITS.md, en français simple.
6. Après chaque étape : ce qui marche, ce qui ne marche pas, ce que je dois tester.

## Étapes proposées
1. Plan et structure des dossiers
2. Inventaire de la cour d'après la vidéo, liste des mesures manquantes
3. Plan au sol de la cour avec les vraies dimensions, à valider
4. Murs, portes, portails et sol en 3D avec les vraies couleurs
5. Matières, lumière, rouler dans la cour sur le téléphone
6. Performances et corrections
7. Ensuite : la route avec mes données de 1 km

## 10. Feuille de route des fonctionnalités
Les étapes ci-dessus couvrent la phase 1. Ne développe jamais une phase avant que
j'aie validé la précédente sur le téléphone. Prévois seulement leur place dans
l'architecture.

### Phase 1 : le réel, à petite puis grande échelle (maintenant)
- ma cour et le garage, puis 1 km réel de route, avec la moto simple
- caméra arrière et vue guidon
- compteur de vitesse, distance parcourue, pause, retour sur la route
- terminé quand : je reconnais les lieux, et le jeu reste fluide

### Phase 2 : la route complète
- extension progressive jusqu'aux 65 km, chargement par tronçons
- mini-carte, bornes kilométriques, villages
- météo et heure du jour (matin, pluie, brume, soir)
- sons d'ambiance enregistrés sur place

### Phase 3 : la simulation moto
- accélération, boîte de vitesses, freins avant et arrière
- inclinaison, adhérence selon le revêtement et la pluie, chute
- son du moteur, choix des commandes (boutons ou inclinaison du téléphone)

### Phase 4 : le garage
- types de moto, couleurs, kits
- moteurs et améliorations, essai avant de valider
- sauvegarde de mes motos

### Phase 5 : les modes de jeu
- randonnée (balade avec étapes), contre-la-montre
- circuit drag, circuit long
- trafic simple : voitures, taxi-brousse, piétons, zébus

### Phase 6 : en ligne (plus tard)
- hors ligne toujours possible
- classements, puis courses à plusieurs
- signale-moi le coût d'hébergement avant de commencer

### Phase 7 : publication
- menu, réglages graphiques, crédits et licences
- version de publication signée pour le Play Store

Avant toute publication du jeu, demande-moi s'il faut retirer ma maison.

Commence par l'étape 1 de la phase 1, sans modifier de fichier.
