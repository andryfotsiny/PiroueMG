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
