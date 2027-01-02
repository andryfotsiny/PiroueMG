# Optimisation : mesures et décisions

## Étape 1 : mesures sur S22 (2 janvier 2027, écran 120 Hz, adaptatif)

Version mesurée : `26d4aff`. 3 tours dans un ordre différent, pause entre les tours pour refroidir. 7 s par mesure (3,5 s pour une chute).
Chaque chiffre est celui du milieu des 3 tours. Entre parenthèses : le plus bas et le plus haut.

| Situation | Fluide | Équilibré | Beau |
|---|---|---|---|
| Route RN7 | 92 (88 à 95) | 72 (70 à 78) | 69 (63 à 72) |
| Chute | 86 (78 à 88) | 78 (72 à 79) | 75 (70 à 78) |
| Cour | 106 (96 à 108) | 62 (57 à 108) | 64 (54 à 73) |
| Piste d'essai | 95 (91 à 100) | 59 et 80 (2 tours) | 59 (56 à 80) |

Piste, Équilibré, tour 3 : écarté (33 images/s, un arrêt de 2,8 s, cause inconnue).

| Sur la route | Fluide | Équilibré | Beau | Pour 120 images/s |
|---|---|---|---|---|
| Puce graphique | 6,9 ms | 9,4 ms | 9,8 ms | moins de 8,3 ms |
| Code et physique du jeu | 2,2 ms | 2,8 ms | 2,9 ms | |
| Préparer le dessin | 1,6 ms | 2,0 ms | 2,2 ms | |
| 1 image sur 100 est plus lente que | 22 ms | 24 ms | 26 ms | |
| Triangles (ombres en plus) | 178 000 (0) | 190 000 (74 000) | 190 000 (74 000) | |
| Dessins 3D, 2D | 165, 340 | 166, 340 | 166, 340 | |

Un effet en moins, mode Beau, route (79 avec tout, de 58 à 83) : herbe 84, image nette 77, ombres 74, lueurs 74, reflets 73, bords lisses 73.
La chaleur fait varier le résultat de 25 images/s : ces écarts ne prouvent rien. À refaire téléphone froid, en alternant avec et sans.

Première chute : 27 ms au pire, deuxième : 28 ms. Pas d'à-coup à la première.

## Ce qu'on en retient
1. La chaleur : le S22 la signale après 1 à 2 minutes. Même scène, même mode : 83 froid, 58 chaud.
2. Équilibré n'est presque pas plus rapide que Beau.
3. Même en Fluide, 1 image sur 100 dépasse 20 ms. La puce n'en est pas la cause (7 ms) : à chercher.

Outils et chiffres bruts : `build/mesures/` (pas sur GitHub).

## Étape 2 : tous les essais, par petits groupes (2 janvier 2027, PC seulement)

`outils/essais/lancer.sh` oubliait 7 essais et en lançait environ 28 en même temps. À cette étape : 54 lancements, 6 à la fois, 2 pour ceux
qui ont besoin d'une fenêtre. Durée : environ 5 minutes et demie. On peut en choisir quelques-uns : `lancer.sh rn7 course`.

Un essai est raté s'il affiche un échec, s'il est coupé, ou s'il fait moins de vérifications que prévu. Ajouter une vérification
demande donc de changer le nombre attendu dans la liste de `lancer.sh`.

Trouvé au premier lancement :
- **Un vrai bug** : au bout de la RN7, après une chute contre le mur, le pilote se relevait dans le mur et passait derrière. Il se relève maintenant avant.
- Deux essais trop vieux (`scooter`, `conduite`) : ils cherchaient des choses déjà changées dans le jeu. Remis à jour. L'essai voulait
  au moins 2 m d'écart entre deux freins et le frein avant seul. Le jeu donne 13 m avec les deux, 14 m avec l'avant, 17 m avec l'arrière :
  l'essai vérifie maintenant seulement cet ordre. La conduite n'a pas été touchée.
- Un essai fragile (`sols`, partie 2) : il chronométrait un calcul une seule fois, et ratait quand le PC était occupé. Il garde maintenant
  le meilleur de 5 temps, avec la même limite (40 ms pour 1000 recherches).

## Étape 3A : la conduite fluide (3 janvier 2027)

Écran 120 Hz simulé sur le PC, RN7, environ 56 km/h, 60 calculs par seconde :

| | Avant | Après |
|---|---|---|
| Images où la moto ne bouge pas | 120 sur 239 | 0 sur 239 |
| Plus grand saut entre deux images | 267 mm | 134 mm |

L'essai `fluide` le vérifie (moto, roue, caméra, vue guidon, penché, guidon, moto replacée, chute). Il tourne à 120 images par seconde.

## Étape 3B : les chutes fluides

Même écran simulé, chute à 58 km/h, 60 images :

| | Avant | Après |
|---|---|---|
| Images sans bouger : scooter, pilote, pièce cassée | 30 sur 60 | 0 sur 60 |
| Irrégularité du mouvement de la caméra | 147 % | 2 % |

Ce qu'on voit a un calcul de retard (16 ms) sur ce que le jeu calcule, comme en roulant.

## Étape 3C : les images irrégulières

Sur PC, 2 fois 6000 images de RN7 sans dessin : le code prend 0,8 ms par image, 1,9 ms pour 1 image sur 100, 3 ms au pire. Les images les
plus lentes ne sont pas celles où un morceau de route arrive ou part : ce sont celles où un calcul de conduite tombe dans la même image.
Le code n'explique donc pas les images de plus de 20 ms du S22. Le PC est plus rapide que le téléphone, et l'envoi des morceaux
à la puce graphique n'est pas compté.

### Essai sur S22 (3 janvier 2027, 120 Hz, RN7, 3 tours dans un ordre différent)

Images/s, chiffre du milieu des 3 tours (le plus bas et le plus haut) :

| | Ancien jeu | Nouveau, `swappy_mode` 0 | Mode 1 | Mode 2 |
|---|---|---|---|---|
| RN7, Beau | 71 (70 à 75) | 69 (68 à 70) | 60 (59 à 60) | 60 (59 à 60) |
| RN7, Fluide | 91 (88 à 93) | 90 (88 à 92) | 60 (46 à 60) | 58 (33 à 60) |
| Chute, Beau | 78 (68 à 80) | 70 (58 à 70) | 59 (39 à 59) | 44 (44 à 58) |

Images où la moto ne bouge pas, en Fluide : 224 à 268 sur environ 725 avant, 0 après. En Beau : 73 à 122 sur environ 575 avant, 0 après.

- **On garde `swappy_mode` 0** : les deux autres bloquent le jeu à 60 et descendent parfois plus bas.
- Le lissage coûte 1 à 3 images/s en roulant. En chute, environ 8 de moins, mais les chutes varient d'un tour à l'autre : à revoir à l'étape 5.
- Les images de plus de 20 ms restent (1 sur 100). La cause n'est pas trouvée : ni le code sur PC, ni ce réglage.

## Étape 4 : découper `balade.gd`

De 703 à 368 lignes. Les morceaux : `chutes.gd`, `menus_balade.gd`, `vue_balade.gd`, `options_essai.gd` (décision 228).
Pas de gain d'images/s attendu. Sur PC : tous les essais bons, et 4 captures pareilles avant et après.

Sur S22 (120 Hz, RN7, 3 tours en alternant), images/s, chiffre du milieu (le plus bas et le plus haut) :

| | Avant | Après |
|---|---|---|
| RN7, Beau | 73 (69 à 73) | 78 (71 à 83) |
| RN7, Fluide | 90 (86 à 105) | 84 (83 à 90) |
| Chute, Beau | 67 (66 à 72) | 70 (68 à 70) |

Pas de gain ni de perte prouvés : un chiffre monte, l'autre descend, et la même version change de 4 à 18 images/s d'un tour à l'autre.

## Étape 5A : ce qui est lourd (2 janvier 2027)

Un seul lancement, moto arrêtée sur la RN7, mode Beau. Chaque partie est enlevée puis remise 4 fois au même endroit (`build/mesures/mesureur_5.gd`).

**Le piège** : téléphone froid, le jeu tient 118 images/s et la puce règle sa vitesse toute seule. Enlever quelque chose ne change alors pas
son temps. Les chiffres du sol, des collines, de la route et de l'herbe ne comptent donc pas : à refaire, téléphone chaud.
Ceux des arbres et du scooter sont pris juste au moment où la puce ralentit : à refaire aussi.

Téléphone chaud, sur environ 10 ms par image :

| Enlevé | Gain de la puce |
|---|---|
| Toute la 3D | 8,0 ms |
| Netteté à 70 % | 2,6 ms |
| Ombres | 1,7 ms (0,8 à 4,7) |
| Reflets du scooter | 1,2 ms (0,9 à 1,7) |
| Lueurs | 0,8 ms (0,4 à 2,0) |
| Affichage 2D | 0,6 ms, et 0,6 ms de préparation |
| Bords lisses | 0,6 ms (0,3 à 0,9) |
| Netteté à 85 % | 0,4 ms (0,3 à 1,1) |

- **La chaleur** : de 118 à environ 80 images/s en une minute, puis 58 en roulant. Batterie de 33 à 37 °C.
- **Les images lentes** (Beau, en roulant : 581 sur 2337 au-dessus de 20 ms) : elles ne viennent pas de l'arrivée des morceaux de route.
  La puce met 12 à 16 ms, entre deux rendez-vous de l'écran (8,3 et 16,7 ms) : une image attend, la suivante va plus vite. C'est l'explication
  la plus probable ; une limite à 60 images/s le montrera (5B).
- **Lire la chaleur est possible** : `AndroidRuntime` donne l'état (0, puis 1) et la marge (0,68, puis 0,88).

### Deuxième mesure, téléphone chaud, vitesse de la puce notée

Travail = temps de la puce × sa vitesse : il ne change pas quand elle ralentit. Contrôle (rien d'enlevé) : 0,4 %, donc la mesure est bonne.

| Enlevé (`build/mesures/mesureur_5b.gd`) | Travail en moins |
|---|---|
| **Arbres et maisons** | **24 %** (22 à 25) |
| **Scooter et pilote, avec leurs ombres** | **23 %** (22 à 24) |
| Netteté à 85 % | 14 % (13 à 15) |
| Route | 13 % (12 à 17) |
| Ombres | 11 % (11 à 12) |
| Sol en couleur simple | 6 % (3 à 8) |
| Collines au loin | 5 % (4 à 9) |
| Herbe | 2 % (1 à 3) |
| Sol proche | rien : ce qu'il cachait se dessine à la place |

- **Le PC trompait** : il donnait presque rien pour les arbres et un tiers pour le sol et la route. On ne choisit pas une optimisation sur les mesures du PC.
- La puce passe d'environ 730 à 421 MHz en 2 minutes et demie. Même travail, temps presque doublé.

### Direction choisie par Michel
Enlever ce qui ne se voit presque pas. Garder ce qui fait la beauté (ombres, reflets, scooter) pour les niveaux Élevé et Ultra.
Deux réglages séparés : les détails et la résolution.

## Étape 5B : Détails, Résolution, Images/s max

| | Base | Moyen | Élevé | Ultra |
|---|---|---|---|---|
| Ombres, bords lisses, fumée, poussière, relief | non | oui | oui | oui |
| Reflets du scooter | non | non | oui | oui |
| Scooter et pilote avec toutes leurs formes (ajouté en 5D-2) | non | non | oui | oui |
| Lueurs, rétroviseurs vivants | non | non | non | oui |
| Herbe | peu | normale | normale | normale |

Mesures sur S22 (RN7, pilote automatique, `build/mesures/peser_6.sh`). Irrégulier : écart moyen entre deux images qui se suivent.
Effort : part occupée de la puce × sa vitesse, ce qui fait chauffer.

| Ultra, résolution élevée (3 fois chacun, en alternant) | Images/s | Irrégulier | Plus de 20 ms | Effort |
|---|---|---|---|---|
| Images/s max 60 | 60 | 2,8 ms | 5 % | 308 |
| Images/s max 120 | 75 à 80 | 5,7 ms | 7 % | 389 |

| 2 tours seulement, téléphone de plus en plus chaud | Images/s |
|---|---|
| Base | 88 et 91 |
| Moyen | 84 et 93 |
| Élevé | 79 et 73 |
| Ultra | 79 et 77 |
| Ultra, résolution basse | 92 et 69 |
| Ultra, résolution moyenne | 84 et 65 |
| Ultra, résolution élevée | 74 et 61 |

- **À 60** : image 2 fois plus régulière, 21 % d'effort en moins. Il reste 5 % d'images lentes.
- Base n'est pas plus rapide que Moyen, et Ultra pas plus lent qu'Élevé : les gros poids (arbres, scooter) sont encore pareils partout. Étapes 5C et 5D.
- Menu essayé au doigt sur le S22 : les 3 réglages changent et se gardent, l'ancien choix Beau est devenu Ultra, Élevée, 120.

Essais du PC pas lancés : le processeur n'a pas de ventilateur et surchauffe.

## Étape 5C-1 : arbres et maisons, pesés un par un

S22, RN7, Ultra, moto arrêtée, à 2 endroits. Chaque partie est enlevée puis remise 4 fois (`build/mesures/peser_7.sh`). Travail de la puce en moins :

| Enlevé | Au départ (maisons) | À 1,7 km (arbres) |
|---|---|---|
| Rien (contrôle) | -0,1 % | 0,2 % |
| Tout ensemble | 24 % | 22 % |
| Maisons | 7,6 % | 5,1 % (incertain : 2 à 11) |
| dont à plus de 250 m | 4,3 % | 1,9 % (incertain : 0 à 10) |
| Arbres 3D | rien de mesurable | 4,2 % |
| Images plates | 1,2 % | 3,1 % |
| dont à plus de 300 m | 0,6 % | 1,6 % |
| Taches sous les arbres | 0,1 % | 1,5 % (incertain) |
| Bornes et poteaux | 0,2 % | 2,1 % (incertain) |

- La somme des parties fait 7 % et 16 %, pas 24 % et 22 % : **une partie du coût est partagée**, elle ne part que si on enlève plusieurs choses à la fois.
  La 2e mesure l'explique, par groupes (`build/mesures/peser_8.sh`) :

| Enlevé | Au départ | À 1,7 km |
|---|---|---|
| Rien (contrôle) | 1,1 % | 1,6 % |
| Tout ensemble | 24 % | 21 % |
| Arbres 3D et images plates | 9 % | 19 % |
| Les mêmes et les taches | 9,5 % | 19 % |
| Maisons, bornes et poteaux | 9 % | 5 % (incertain : 1 à 7) |
| Découpe des feuilles seulement, arbres toujours là | 15 % (6 à 17) | 14 % (12 à 17) |

- **La découpe des feuilles (`ALPHA_SCISSOR`) est le gros du coût des arbres**, pas leur nombre de triangles. Elle sert aux arbres 3D et aux images plates :
  enlever un seul des deux ne fait presque rien gagner.
- À essayer, un par un : 1) dessiner les feuilles en dernier, 2) des cartes coupées au plus près des feuilles, 3) des maisons simples au loin.

## Étape 5C-2, essai A : les feuilles dessinées en dernier (gardé)

`render_priority = 1` sur les feuilles et les images plates (`paysage_3d.gd`). S22, Ultra, moto arrêtée, avant et après en alternant (`build/mesures/peser_A.sh`) :

| Travail de la puce en moins | 1er | 2e | 3e | Contrôle |
|---|---|---|---|---|
| Au départ | 11,6 % | 14,1 % | 15,8 % | 0,6 % |
| À 1,7 km | 11,1 % | 11,4 % | 10,9 % | 1,5 % |

- Image pareille : les captures avant / après diffèrent autant que deux captures « avant » (le vent bouge les feuilles).
- Il reste peu à gagner sur la découpe (elle coûtait 14 à 15 %) : l'essai B, couper les cartes plus près des feuilles, n'est pas utile pour l'instant.

## Étape 5C-2, essai C : maisons simples au loin (annulé)

À partir de 300 m : une matière au lieu de deux, 40 et 70 triangles au lieu de 72 et 104, avec ou sans portes et fenêtres.
S22, Ultra, avant et après en alternant (`build/mesures/peser_C.sh`) :

| Travail de la puce en moins | 1er | 2e | 3e | Contrôle |
|---|---|---|---|---|
| Au départ, avec ouvertures | -3,5 % | -4,4 % | 1,5 % | -2,3 % |
| Au départ, sans | -1,4 % | -1,7 % | 0,0 % | |
| À 1,7 km, avec | 1,1 % | 1,1 % | 1,0 % | 0,3 % |
| À 1,7 km, sans | 1,5 % | 1,1 % | 0,8 % | |

- Moins de 2 % : pas de gain réel, le code est retiré. Les triangles des maisons ne sont pas le problème sur le S22.

## Étape 5D-1 : scooter, pilote et ombres, pesés un par un

S22, RN7 au départ, Ultra, moto arrêtée, 2 tours de 4 essais (`build/mesures/peser_D.sh`) :

| Enlevé ou changé | Travail de la puce en moins |
|---|---|
| Rien (contrôle) | -0,9 % et 0 % |
| Scooter, pilote et leurs ombres | 26 % et 24 % |
| Toutes les ombres | 9,9 % et 10,5 % |
| Reflets du scooter | 11,2 % et 9,6 % |
| Scooter d'une seule matière simple | 7,5 % et 7,3 % |
| Scooter avec moins de triangles (`lod_bias` 0,05) | 5,1 % et 4,7 % |
| Pilote avec moins de triangles (`lod_bias` 0,05) | 3,1 % et 3,7 % |
| Image du scooter, ombre gardée | 6,5 % et 5,6 % |
| Image du pilote, ombre gardée | pas clair : 1,7 % et -5,1 % |
| Ombre du scooter seule, ombre du pilote seule | rien de mesurable |
| Ombre calculée en 1024 au lieu de 2048 | 0,3 % et 0,7 % : inutile |

- Les ombres coûtent 10 %, mais pas à cause du modèle : enlever l'ombre du scooter ou celle du pilote ne change rien. Piste, pas prouvée : le bord doux
  de l'ombre, calculé pour chaque point du sol.
- Les reflets sont déjà éteints en Base et Moyen.
- À essayer : 1) modèles allégés en Base et Moyen, 2) bord d'ombre plus simple en Moyen. Élevé et Ultra ne changent pas.

## Étape 5D-2 : scooter et pilote allégés en Base et Moyen (gardé)

`lod_bias` : Godot prend une version du modèle avec moins de triangles, faite à l'import. S22, niveau Moyen, 2 tours de 4 essais (`build/mesures/peser_E.sh`) :

| Changé | Travail en moins | Triangles de l'image |
|---|---|---|
| Rien (contrôle) | 1,5 % et 0 % | 206 000 |
| Finesse 0,3 | 3,3 % et 3,4 % | 174 000 |
| **Finesse 0,15 (choisi)** | **5,1 % et 5,8 %** | 161 000 |
| Finesse 0,08 | 5,3 % et 6,9 % | 156 000 |
| Bord d'ombre très simple (mesure seulement) | 4,5 % et 3,1 % | |
| Bord d'ombre dur (mesure seulement) | 8,9 % et 8,2 % | |

- Vu de derrière, presque aucune différence. Quelques points clairs minuscules en bas du tee-shirt. L'avant n'est pas vérifié.
- Élevé et Ultra gardent toutes les formes. Le garage aussi. Ligne « Scooter détaillé » dans le menu.

## Étape 5D-3 : ombre à bord dur en Moyen (gardé)

Élevé et Ultra gardent le bord doux. Ligne « Ombres douces » dans le menu. Gain mesuré en 5D-2 : 8 à 9 % en Moyen. De près, la différence se voit à peine.

Les 4 niveaux après 5C et 5D, S22, RN7, pilote automatique, résolution élevée, 2 fois chacun (`build/mesures/peser_F.sh`), téléphone chaud (38 °C) :

| Niveau | Images/s | Travail par image (Ultra = 100) |
|---|---|---|
| Base | 79 et 76 | 64 |
| Moyen | 70 et 69 | 74 |
| Élevé | 61 et 61 | 95 |
| Ultra | 58 et 58 | 100 |

Ne pas comparer ces images/s à celles de 5B : le téléphone n'avait pas la même chaleur. Le travail par image se compare.

## Étape 5E-1 : affichage et collines, pesés un par un

S22, RN7 au départ, Ultra, moto arrêtée, 2 tours de 3 essais (`build/mesures/peser_G.sh`). Le 2e tour est le plus sûr : au 1er, même le contrôle bougeait de 4 %.

| Enlevé ou changé | Travail de la puce en moins, 1er et 2e tour | Dessins 2D en moins |
|---|---|---|
| Rien (contrôle) | -4,4 % et 0 % | |
| Tout l'affichage | 10,9 % et 5,9 % | 342 |
| Touches | 3,0 % et 4,2 % | 233 |
| Cadran | 1,0 % et 0,8 % | 66 |
| Carte | 1,1 % et 1,1 % | 37 |
| Collines | 1,4 % et 3,4 % | |
| Collines en 64 morceaux | -0,5 % et -0,1 % : inutile, pas codé | |

- L'affichage entier coûte aussi environ 0,3 ms de préparation au processeur.
- Collines en morceaux : 12 000 triangles de moins, aucun gain. Comme les maisons : ce n'est pas le nombre de triangles qui coûte.
- À essayer : les touches regroupées en une seule image, refaite seulement quand une touche change. Le cadran et la carte pèsent trop peu.

## Étape 5E-3 : les touches en une seule image (gardé)

`image_touches.gd` : les touches rondes et « Relever » sont dessinées une fois, puis collées. L'image est refaite seulement quand une touche change.
Le volant et la barre du gaz restent en direct. S22, Ultra, avant et après en alternant (`build/mesures/peser_H.sh`), 6 essais :

- Travail de la puce en moins : 5,4 %, 1,0 %, 2,8 %, 2,1 %, 2,4 % et 2,9 %, soit **environ 2,6 %**. Contrôle : 0,1 % et -1,1 %. Petit gain, mais toujours dans le même sens.
- Dessins 2D : 342 puis 139. Préparation du processeur : 0,1 à 0,2 ms de moins.
- Image pareille : écart de 2 sur 255 au plus. Touches transparentes : couleurs un peu plus claires, car les traits ne se voient plus les uns à travers les autres.

## Étape 5F-1 : crans de résolution, à-coups et chaleur

S22, RN7 au départ, Ultra, moto arrêtée, batterie de 35 à 37 °C (`build/mesures/peser_I.sh`). Rien n'est encore codé dans le jeu.

| Résolution | Travail de la puce en moins, 1er et 2e tour |
|---|---|
| 93 % | 7,5 % et 6,5 % |
| 85 % | 10,9 % et 12,8 % |
| 77 % | 20,0 % et 19,5 % |
| 70 % | 27,6 % et 28,8 % |

- **À-coup au changement** : 24 changements, 3 images lentes (39, 49 et 59 ms). Sans changement : aucune au-dessus de 20 ms. Il faut donc changer rarement.
- **Netteté** : à l'arrêt, 85 % se voit à peine, 70 % est un peu plus flou au loin.
- **Chaleur** : lisible sans ajout, par `AndroidRuntime` et `PowerManager.getCurrentThermalStatus()`. État 0 au départ, 1 après environ 2 minutes, pareil que celui du téléphone.
  Une lecture prend 0,6 à 0,9 ms : une fois toutes les 5 secondes suffit. État 2 et plus : pas vus, donc pas essayés.

## Étape 5F-2 : une question avant de baisser un réglage

Michel ne veut pas de changement automatique. `surveillance.gd` mesure les images/s par tranches de 5 s et lit la chaleur une fois par tranche.
`fenetre_ralenti.gd` pose la question. Un Oui baisse les deux d'un cran : Élevée (100 %), Moyenne (85 %), Basse (70 %), et Ultra, Élevé, Moyen, Base.
Essai PC : `outils/essais/avertir.gd`, 21 points. Sur PC, rien n'est mesuré.

## Étape 5F-3 : ce que chaque Oui fait gagner, en roulant

S22, RN7, pilote automatique, images/s max 120, batterie de 35 à 37 °C, 3 tours en changeant l'ordre (`build/mesures/peser_J.sh`) :

| Réglage | Images/s, 3 tours | Images de plus de 20 ms |
|---|---|---|
| Ultra, résolution Élevée | 72, 75, 73 | 13, 7, 10 % |
| Après un Oui : Élevé, Moyenne | 85, 91, 78 | 6, 5, 8 % |
| Après deux Oui : Moyen, Basse | 99, 99, 93 | 3, 2, 4 % |

La question est venue sur le S22 à 58 km/h, et le Oui a tout appliqué. Pour la faire venir, la limite était montée exprès de 55 à 200 images/s :
elle n'a donc pas encore été vue avec un vrai ralentissement.

## Étape 6A : lumière d'après-midi

S22, RN7 au départ, 2 tours de 4 essais (`build/mesures/peser_K.sh`). Travail de la puce en plus avec la nouvelle lumière :
2 % en Moyen (contrôle 0 %), 1,5 et 2,7 % en Ultra (contrôle 0,9 et 0,6 %). Les couleurs vives seules ne coûtent presque rien.

## Premier essai sur un téléphone faible : OPPO A53

RN7, pilote automatique, 2 tours (`build/mesures/peser_L.sh`). Le jeu marche, sans erreur. Chaleur normale, batterie à 34 °C.

| Réglage | Images/s | Temps de la puce |
|---|---|---|
| Base, Basse | 30 et 32 | 28 ms |
| Moyen, Basse | 25 et 28 | 33 ms |
| Base, Élevée | 23 et 23 | 41 ms |
| Moyen, Élevée | 19 et 19 | 49 ms |
| Élevé, Moyenne | 13 et 13 | 74 ms |
| Ultra, Élevée | 11 et 11 | 95 ms |

- Pour 60 images/s, il faut moins de 16 ms : le travail de Base doit presque baisser de moitié.
- De 100 à 70 % de résolution, il y a deux fois moins de points, mais seulement 30 % de temps en moins : une grosse part ne dépend pas de la résolution. À chercher.
- Android annonce 60 Hz au jeu, même avec les 90 Hz choisis dans les réglages du téléphone. À voir quand le jeu sera plus rapide.

## Étape 6F-1 : ce qui pèse sur l'OPPO A53, en Base et résolution Basse

Moto arrêtée, une chose enlevée à la fois, 3 essais en alternant (`build/mesures/peser_M.sh`). La puce met 33 ms au départ, 36 ms aux arbres. Contrôle : 0 %.

| Enlevé ou changé | Départ | Arbres |
|---|---|---|
| Toute la 3D | -87 % | -86 % |
| **Sol sans calcul de lumière** | **-19 %** | **-28 %** |
| **Ciel** (couleur unie) | **-17 %** | pas mesuré |
| Scooter et pilote | -12 % | pas mesuré |
| Route, matière simple | -10 % | pas mesuré |
| Collines | -8 % | -10 % |
| Relief proche | -5 % | -13 % |
| Brume | -7 % | pas mesuré |
| Affichage 2D | -7 % | -6 % |
| Arbres en 3D | -5 % | -9 % |
| Maisons | -6 % | -1 % |
| Herbe | -4 % | -5 % |
| Sol, image plus simple mais avec lumière | -6 % | -7 % |
| Résolution 50 % au lieu de 70 % | -25 % | pas mesuré |

- « Pas mesuré » : mon script s'est arrêté après 5 minutes 30, avant la fin du 2e endroit.
- **Ce n'est pas le décor qui coûte, c'est le calcul de la lumière en chaque point de l'écran**, et le ciel.
- À essayer, dans l'ordre : lumière du sol et de la route calculée aux sommets en Base (sans ombres, l'image doit rester presque pareille) ; ciel plus simple ;
  puis le scooter de la même façon. Les gains ne s'ajoutent pas tout à fait.

## Étape 6F-2 : lumière simple du sol et de la route, en Base de jour

OPPO A53, Base, résolution Basse, 3 essais en alternant, puis 2 tours en roulant (`build/mesures/peser_N.sh`). Contrôle : 0 %.

| | Avant | Après |
|---|---|---|
| Puce, au départ | 33,0 ms | 23,5 ms (-29 %) |
| Puce, aux arbres | 35,7 ms | 23,4 ms (-34 %) |
| En roulant | 29 images/s | **39 images/s** |

Le soleil est calculé à chaque coin de triangle pour le sol (`relief_simple.gdshader`), et une seule fois pour la route, la terre du bord et les chemins.
L'image est presque la même : environ 7 sur 255 de bleu en moins sur la route.

## Étape 6F-3 : ciel et reflet du ciel. Annulé

OPPO A53, Base, résolution Basse, 3 essais en alternant, puis 2 tours en roulant (`peser_O.sh`, `peser_P.sh`).

| | Puce, départ | Puce, arbres | En roulant |
|---|---|---|---|
| Avant | 23,3 ms | 23,5 ms | 38,8 images/s |
| Ciel dessiné sur une boule (même image) | 23,3 ms | 23,4 ms | 39,0 images/s |
| Ciel de Godot, sans reflet du ciel sur les objets | 21,3 ms (-8 %) | 21,3 ms (-9 %) | pas mesuré |
| Boule, sans reflet | 20,9 ms (-10 %) | 21,1 ms (-10 %) | 39,7 images/s |

- Les 17 % du « ciel » trouvés en 6F-1 étaient surtout le reflet du ciel, calculé sur tous les objets éclairés. Le sol en profite déjà depuis 6F-2.
- Annulé : environ 1 image/s en roulant, et les rétroviseurs deviennent noirs. À reprendre si la puce redevient la limite.
- La puce travaille 10 % de moins, mais les images/s ne montent que de 2 %. J'ai cru que le processeur limitait le jeu : c'est faux (voir 6F-4).

## Étape 6F-4 : processeur ou puce graphique ?

OPPO A53, Base, résolution Basse, en roulant, 2 tours de 7 s (`build/mesures/peser_Q.sh`).

| | Images/s | Puce graphique |
|---|---|---|
| Tout | 39,2 et 39,0 | 21 ms |
| Image très petite (25 %) | **57,1 et 56,2** | 14 ms |
| Sans affichage (touches, compteur) | 42,5 et 39,9 | 19 ms |
| Pilote sans le calcul de ses bras | 39,5 et 38,5 | 21 ms |
| Sans la 3D | 60 (le maximum de l'écran) | 4 ms |

- **C'est la puce graphique qui limite.** Le processeur : physique 5 ms, code 4 ms, préparation du dessin 3 ms par image.
- Scripts les plus longs : `route_rn7.gd` 2,8 ms, `moto_physique.gd` 1,4 ms, `pilote.gd` 0,7 ms. À revoir plus tard.
- Sur les 21 ms, calculé d'après l'essai à 25 % : environ 8 ms dépendent de la résolution, 4 ms sont hors de la 3D, et **environ 9 ms restent même avec une image minuscule** :
  j'ai cru que c'étaient les triangles. C'est faux pour le sol et les collines (voir 6F-5).

## Étape 6F-5 : moins de triangles dans le décor. Annulé

OPPO A53, Base, résolution Basse, 3 essais en alternant, puis 2 tours en roulant (`build/mesures/peser_R.sh`). Contrôle : 0 %.

| | Triangles, départ | Puce, départ | Puce, arbres |
|---|---|---|---|
| Collines en morceaux | -9 % | +1 % | +1 % |
| Sol lointain simple | -7 % | -1 % | 0 % |
| Les deux | -16 % | 0 % | 0 % |
| Pour savoir : scooter et pilote plus simples | -7 % | -3 % | -3 % |
| Pour savoir : maisons cachées à plus de 400 m | -9 % | -7 % | -2 % |

- En roulant : 38,9 images/s avant, 38,8 après. **Les triangles du sol et des collines ne coûtent presque rien. Annulé.**
- Les maisons coûtent surtout dans le village : elles ont leur lumière par point et 42 dessins. À regrouper ou à éclairer plus simplement un jour.
- Ce qui reste sûr : la résolution. À 25 %, l'OPPO monte à 57 images/s.

## Étape 6F-6 : résolution « Très basse » (50 %)

OPPO A53, Base, 3 essais en alternant, puis 2 tours en roulant (`build/mesures/peser_U.sh`). Contrôle : -2 % au départ, 0 % aux arbres.

| | Basse (70 %) | Très basse (50 %) |
|---|---|---|
| Puce, départ | 22,8 ms | 19,2 ms (-16 %) |
| Puce, arbres | 23,4 ms | 18,7 ms (-20 %) |
| En roulant | 37,7 et 38,9 images/s | **41,1 et 40,8 images/s** |

- Gain réel mais petit : environ 7 % en roulant. J'espérais 45 à 48.
- Une image dure environ 5 ms de plus que le travail de la puce : le processeur et la puce ne travaillent pas assez en même temps. À essayer ensuite.

## Étape 6F-7 : le dessin dans son propre fil. Annulé

Réglage de Godot `rendering/driver/threads/thread_model` : 1 (comme maintenant) ou 2 (séparé). OPPO A53, Base, résolution Basse, en roulant 10 s,
ordre 1, 2, 2, 1 (`build/mesures/peser_V.sh`).

| | Essai 1 | Essai 2 | Moitié des images plus rapides que | 1 % les plus lentes |
|---|---|---|---|---|
| Comme maintenant | 38,9 images/s | 38,7 | 25 à 29 ms | 40 à 44 ms |
| Dessin à part | **42,5** | **42,3** | 17 ms | 42 à 46 ms |

- Environ 9 % d'images en plus, sans erreur et avec la même image. Mais les images arrivent moins régulièrement : 17 ms, puis beaucoup plus. À juger à l'œil.
- Ne plus attendre l'écran (Mailbox) ne change rien.
- Godot déconseille ce réglage pour un jeu fini. Il vaut pour tout le jeu, et seule la RN7 en ligne droite a été essayée. Michel a choisi de l'annuler.

## Étape 6B-1 : ombres peintes sur la RN7

OPPO A53, Base, résolution Basse, 3 essais en alternant, puis 2 tours en roulant (`build/mesures/peser_W.sh`). Contrôle : 0 % aux deux endroits.

| | Sans aucune ombre au sol | Avec les ombres peintes |
|---|---|---|
| Puce, départ | 23,6 ms | 23,8 ms (+1 %) |
| Puce, arbres | 23,1 ms | 23,3 ms (+1 %) |
| En roulant | 38,2 et 37,9 images/s | 38,2 et 38,3 images/s |

- Coût trop petit pour être mesuré. La RN7 se charge en 5,4 s ; temps d'avant non mesuré.
- « Sans » veut dire sans les anciennes taches rondes des arbres non plus.

S22, Ultra, résolution Élevée, sans limite à 60, en roulant, 4 tours en alternant (`build/mesures/peser_Xs22.sh`) :

| | Tours 1 à 4 (images/s) | Milieu | Puce |
|---|---|---|---|
| Sans ombres | 69,1 ; 78,8 ; 80,5 ; 80,6 | 79,7 | 8,1 ms (tour 1 : 9,4) |
| Avec | 77,7 ; 76,2 ; 77,2 ; 76,6 | 76,9 | 8,2 ms |

- Environ 3 images/s de moins (3 à 4 %). La puce travaille presque pareil : le reste n'est pas expliqué.
- Un premier test de 2 tours donnait 9 images/s de moins (79 et 84 sans, 72 et 73 avec). Il n'a pas été retrouvé. Le mode photo s'était ouvert pendant ce test.
- Chargement de la RN7 : 1,9 à 2,9 s.

## Étape 6B-2 : vraies ombres du décor sur la RN7, en Ultra

S22, Ultra, résolution Élevée, sans limite à 60, en roulant (`build/mesures/peser_A2s22.sh`). Portée 70 m, deux zones, image de 2048.

| Images/s | Ombres peintes | Vraies ombres |
|---|---|---|
| Vue arrière, 3 tours | 70,6 ; 73,9 ; 76,7 | 68,5 ; 86,4 ; 76,9 |
| Vue guidon, 2 tours | 82,1 ; 76,5 | 67,6 ; 66,8 |

- Vue arrière : pas de perte nette dans ce test, mais les chiffres varient beaucoup. Le test d'avant donnait 67 contre 75 pour ce réglage (avec mélange des zones).
- Vue guidon : environ 12 images/s de moins. Toujours au-dessus de 60.
- Image de 4096 : 64 images/s, un tour à 58, et presque la même image. Pas gardée.
- Dans le premier test, les ombres proches avaient disparu avec l'image de 4096. Cause pas prouvée : la taille de l'image changeait en cours de jeu. Elle ne change plus, et les ombres étaient là aux 5 tours suivants.

## Étape 6C-1 : goudron usé sur la RN7, en Élevé et Ultra

S22, Ultra, résolution Élevée, sans limite à 60, en roulant dans les 150 m les plus usés (`build/mesures/peser_C2s22.sh`).

| Images/s, vue arrière | Tour 1 | Tour 2 | Tour 3 | Tour 4 |
|---|---|---|---|---|
| Sans usure | 73,8 | 60,4 | 59,6 | 53,0 |
| Route usée | 74,0 | 61,2 | 57,7 | 53,4 |

- Pas de perte nette. Un premier test donnait 68 contre 83 : pas retrouvé au deuxième. Vue guidon, premier test : 67 et 74, contre 71 et 67 sans usure.
- Une image lue plus simplement (sans filtre anisotrope) ne gagne rien : pas gardée.
- **À surveiller** : sans limite à 60, le S22 tombe à 53 images/s en Ultra au bout de 2 minutes, avec ou sans route usée. Il chauffe et ralentit.
  Avec la limite à 60, il travaille moins : Michel a roulé environ 10 minutes en Ultra, et le jeu reste à 60 images/s.

## Étape 6C-2 : bords cassés de la RN7, en Élevé et Ultra

S22 déjà chaud (37,7 °C au début, 38,4 °C à la fin), Ultra, résolution Élevée, sans limite à 60, dans les 150 m les plus usés (`build/mesures/peser_D1s22.sh`).

| Images/s | Sans bords cassés | Avec |
|---|---|---|
| Vue arrière, 4 tours | 54,3 ; 52,7 ; 52,1 ; 52,6 | 49,2 ; 49,1 ; 49,3 ; 49,7 |
| Vue guidon, 2 tours | 52,5 ; 51,1 | 49,1 ; 49,1 |

- Coût régulier : environ 1 ms de puce (6 à 7 %), 3 à 4 images/s.
- Téléphone chaud et sans limite, Ultra est sous 60, même sans les bords. Avec la limite à 60 : Michel a roulé environ 10 minutes en Ultra, et le jeu reste à 60 images/s.

## Étapes 6C-3, 6D et 6E : terre, plantes et ciel de la RN7

S22 chaud (37,6 °C au début, 38,5 °C à la fin), Ultra, résolution Élevée, sans limite à 60, zone la plus usée (`build/mesures/peser_F1s22.sh`).

| Images/s (puce) | Avant | Terre et plantes | Terre, plantes et ciel |
|---|---|---|---|
| Vue arrière, 3 tours | 48,9 ; 48,8 ; 48,8 (16,4 ms) | 46,2 ; 46,3 ; 46,3 (18,3 ms) | 46,6 ; 46,4 ; 46,4 (18,4 ms) |
| Vue guidon, 2 tours | 49,3 ; 48,5 (15,1 ms) | pas mesuré | 45,5 ; 45,7 (17,0 ms) |

- Terre et plantes : environ 2 ms, 2 à 3 images/s. Le ciel ne coûte rien de plus, après avoir enlevé `asin` et les `pow` de son shader (le premier essai coûtait jusqu'à 1,5 ms).
- Avec la limite à 60, Michel a roulé environ 10 minutes en Ultra : le jeu reste à 60 images/s.
- Après cette mesure, seule la forme du bananier a changé. Base et Moyen sur l'OPPO (ciel et brume seulement) : pas encore mesurés.
