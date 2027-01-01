# La vraie conduite

But : 60 km/h facile sur la RN7, 80 demande de l'attention, 105 oblige à freiner avant les virages serrés.
Une étape à la fois. Ce fichier garde les mesures « avant », pour comparer.

## Étape 0 : le scooter avant tout changement (31 décembre 2026)

Calculé avec la vraie conduite du jeu, sur du plat, plein gaz, sans pièce du garage (`outils/essais/mesures.gd`).

| | Assis | Baissé (BOULE) |
|---|---|---|
| 0 à 50 km/h | 4,9 s | 4,8 s |
| 0 à 80 km/h | 12,0 s | 11,2 s |
| Vitesse maximale | 86 km/h | 91 km/h |
| Arrêt depuis 50 km/h | 13 m | |

À 105 km/h, le scooter avance bien de 29,1 m par seconde : la vitesse est juste, c'est la sensation qui manque.

### La RN7 à vitesse tenue, sans jamais freiner

« Adhérence » : ce que les pneus doivent tenir. Les pneus du jeu sont réglés à 0,8 (estimé).

| Vitesse | Adhérence la plus forte | Virages au-dessus de 0,8 | Sorti du goudron |
|---|---|---|---|
| 60 km/h | 0,41 | 0 | non |
| 80 km/h | 0,71 | 0 | non |
| 105 km/h | 0,93 | 12 | 40 cm, au km 4,9 |

Mesuré avec la route à 6 m partout. À 7 m, l'adhérence demandée était la même. Depuis, trois villages sont à 7 m.

Les 12 virages : km 0,7 ; 1,1 ; 1,5 ; 1,7 ; 1,9 ; 2,15 ; 2,35 ; 2,5 ; 2,8 ; 3,0 ; 3,4 ; 4,85.
**C'est la cause du « trop facile »** : dans ces virages le jeu donne plus que ce que ses pneus peuvent tenir.

### 60 ou 120 calculs par seconde (PC)

| | Images/s | Avancée dessinée |
|---|---|---|
| 60 calculs | 106 à 126 | saccadée : l'écart entre deux images varie d'environ 100 % |
| 120 calculs, avec interpolation | 103 à 128 | régulière : 0 % |

Le scooter roule pareil dans les deux cas.

Sur le S22 (31 décembre 2026, étapes 1 à 3 comprises, de jour, tous les effets, RN7 du km 0 au km 1, 58 km/h, une minute chacun) :

| | Images/s | Images de plus de 25 ms |
|---|---|---|
| 60 calculs | 58,8 | 25 sur 3528 |
| 120 calculs | 57,5 | 82 sur 3450 |

Avant ces étapes : environ 59. Le jeu **reste à 60**. Les 120 ont été mesurés en deuxième, téléphone un peu plus chaud.
Pas mesuré sur le S22 : le reste de la route, 105 km/h, la nuit.

## Étape 1 : la sensation de vitesse

La force du scooter n'a pas changé. Toutes les valeurs sont estimées.

| | À 30 km/h et moins | À 105 km/h |
|---|---|---|
| Image, vue arrière (RN7) | 66° | 80° |
| Image, vue guidon | 76° | 86° |
| Caméra derrière | 4,2 m | rapprochée de 14 % |
| Vibration de l'image | rien ou presque | environ 2 cm (« Forte », réglage de départ) |
| Vent | rien ou presque | 5 fois plus fort qu'à 50 km/h |
| Pneus | | 1,7 fois plus forts qu'à 50 km/h |

- Réglages, « Caméra » : hauteur basse (1,6 m), normale (2,2 m) ou haute (2,9 m), et vibration (non, petite, forte).
- Bord de la RN7 : 188 bornes et 99 poteaux, « décor estimé ». Un poteau arrête la moto, une borne non.
- Goudron plus contrasté, aussi sur la piste d'essai.
- PC, en roulant à 105, moyenne de 5 passages : 59 images/s avant, 67 après. L'écart entre deux passages est plus grand que ça :
  pas de ralentissement visible, rien de plus. S22 : voir l'étape 0.

## Étape 2 : le gaz donne une force (31 décembre 2026)

Avant, le gaz choisissait une vitesse à atteindre. Maintenant il donne une force. L'air, les pneus et la montée la retiennent :
la vitesse s'arrête de monter quand les deux sont égales. `vitesse_max` est la coupure du moteur (122 km/h), pas un but.

| Sur du plat, scooter d'origine | Avant | Maintenant | Cible du ticket |
|---|---|---|---|
| 0 à 80 km/h | 12,0 s | 9,6 s | 9 à 11 s |
| Vitesse maximale assis | 86 km/h | 107 km/h | 105 à 112 |
| Vitesse maximale baissé | 91 km/h | 112 km/h | |
| Montée de 5 %, plein gaz | | 94 km/h | |
| Descente de 3 %, plein gaz | | 115 km/h | |
| Arrêt depuis 50 km/h | 13 m | 13 m | |

Vitesse tenue sur du plat : un quart de gaz 63 km/h, moitié 82, trois quarts 96.
RN7 plein gaz sans freiner : 102 à 112 km/h, et le scooter sort de la route au km 4,85. Ailleurs il tourne encore trop facilement :
l'adhérence n'a pas de limite avant l'étape 3.

Les deux montages extrêmes du garage, trouvés par calcul, puis roulés en vrai dans le jeu :

| | Le plus lent | D'origine | Le plus rapide |
|---|---|---|---|
| Vitesse maximale sur du plat | 102 km/h | 107 | 132 |
| 0 à 80 km/h, piste droite | 10,3 s | 9,6 s | 6,5 s |
| 500 m, piste droite | 24,4 s | 23,7 s | 20,1 s |
| Arrêt après la ligne (mur à 100 m) | 45 m | | 76 m |
| RN7 plein gaz sans freiner | 98 à 108 km/h | 102 à 112 | sort de la route et tape le décor |

Le plus lent : galets légers et pneus tendres. Le plus rapide : piston 63, culasse sport, papillon large, filtre sport, boîtier libre,
galets lourds, engrenages longs, échappement Tsiory bleu (32 mm, court, titane, sans chicane), jantes et carénages légers.

Valeurs, toutes **estimées** et choisies pour tomber dans la cible : 8,3 kW à la roue, air 0,28 assis et 0,24 baissé, pneus 1,8 % du poids.
Seule indication trouvée pour le G6 : environ 14 ch et 10,8 N·m sur un seul site.
La cour garde sa petite limite. Essai : `outils/essais/force.gd`.

## Étape 3 : les pneus ont une limite (31 décembre 2026)

Une seule adhérence sert à freiner **et** à tourner (`moto/physique/pneus.gd`). Trop demander : le scooter élargit, puis glisse.
Si on relâche, il raccroche. Sinon, il tombe. Toutes les valeurs sont estimées.

| | Valeur |
|---|---|
| Goudron sec | 0,9 |
| Terre du bord | 0,5 |
| Autres sols | voir « Six sols », à la fin |
| La béquille touche | 46° : jamais en virage, seulement par terre (étincelles et bruit) |
| Penché le plus possible | 41° en Débutant, 44° en Réaliste, mais les pneus glissent déjà |
| Chute | glisse trop longue |
| Rayon le plus serré | 22 m à 50 km/h, 98 m à 105 km/h |

Direction à fond à 80 km/h : chute après 1,6 s. Plein frein en plein virage : chute après 0,4 s (étape 4). Plein frein tout droit : pas de chute.

RN7 sans jamais freiner, niveau Réaliste (essai automatique) :

| Vitesse | Chutes en 5 km | Sorti du goudron |
|---|---|---|
| 60 km/h | 0 | non |
| 80 km/h | 0 | non |
| 105 km/h | 3 (km 3,04 ; 3,41 ; 4,86) | oui, aux mêmes endroits |
| 105 km/h, en freinant avant les virages | 0 | non |

- **Débutant** : il glisse sans tomber, et l'aide lâche un peu le frein en virage. **Réaliste** (réglage de départ) : il peut tomber.
  Réglages, « Conduite ».
- Après une chute : debout au même endroit, à l'arrêt. Sur la piste, on repart de la ligne.
- La moitié du volant donne maintenant la moitié du virage. Avant, à 60 km/h, un quart du volant suffisait pour pencher à fond.
- Au clavier, la touche s'arrête à 80 % : sinon elle ferait tomber à chaque virage.
- Au freinage fort, la caméra avance de 55 cm au plus. À l'accélération, elle recule de 35 cm au plus. Elle revient doucement quand
  la vitesse est stable.
- Après 3 chutes en 3 minutes, une fenêtre propose le niveau Débutant, une seule fois par balade.
- La cour garde son ancienne tenue de route.
- Essai : `outils/essais/glisse.gd` (`KMH=60`, `80`, `105` ou `freine` pour la RN7).

## Étape 4 : deux freins (31 décembre 2026)

Chaque levier serre sa roue (`moto/physique/freins.gd`). Freiner envoie le poids sur l'avant : 42 % à l'arrêt, 80 % au plus fort.
Une roue trop freinée se bloque. Toutes les valeurs sont estimées.

Garder le doigt sur le frein serre 70 % en un quart de seconde, puis de plus en plus fort pendant une seconde.

| Niveau Réaliste, sans ABS | Résultat |
|---|---|
| 50 à 0 km/h, les deux freins | 13,1 m (cible 12 à 16), l'arrière dérape un peu |
| Avant seul | 16,6 m |
| Arrière seul | 26,7 m |
| 100 à 0 km/h, les deux | 45,5 m |
| Terre, avant à fond (50 km/h) | roue bloquée, chute en 0,8 s |
| Terre, arrière seul | dérape 30 m, sans chute |
| Virage à 60 km/h, avant à fond | chute en 0,8 s |
| Virage à 60 km/h, arrière à fond | chute en 1,4 s |

- **ABS** : aucune roue bloquée. 13,1 m sur le sec, 18,6 m sur la terre, debout même en virage. C'est un ABS simple, meilleur qu'un vrai en virage.
- **Débutant** : ABS toujours mis, et un seul levier serre les deux freins (14,2 m). **Réaliste** : ABS éteint au départ, au choix
  (Réglages, « Conduite »). ABS et type des freins du vrai G6 de Michel : **inconnus**.
- La cour garde ses freins d'avant. Essai : `outils/essais/freins.gd`.

## Étape 5A : pencher avec du poids (31 décembre 2026)

Avant, la moto se couchait en 0,37 s à toutes les vitesses. Maintenant elle a du poids : plus elle va vite, plus elle est lente à coucher.

| Pour se pencher à 27° (demandé : 30°) | Avant | Après |
|---|---|---|
| 40 km/h | 0,37 s | 0,48 s |
| 60 km/h | 0,37 s | 0,57 s |
| 105 km/h | 0,37 s | 0,92 s |
| 60 km/h, Débutant | 0,37 s | 0,45 s |

- **Contre-braquage** (Réaliste) : pour aller à gauche, le guidon part d'abord un peu à droite (1,6° à 60 km/h) et la moto s'écarte
  de 15 cm. Le jeu le fait tout seul. Il se calcule avec la hauteur du poids (60 cm, estimé). Débutant : pas d'écart.
- Les temps sont estimés, pas mesurés sur le vrai G6. La cour garde l'ancien calcul.
- À 105 km/h il faut regarder et tourner plus tôt : le pilote des essais regardait 0,55 s devant et tombait partout. À 0,9 s, il fait
  la RN7 sans chute en freinant avant les virages. Sans freiner : 3 chutes (km 3,04, 3,42 et 4,85), comme à l'étape 3.
- Essai : `outils/essais/pencher.gd`.

## Étape 5B : suspension et bosses (31 décembre 2026)

La plongée à l'image existait déjà (45 mm au freinage). Maintenant les bosses changent aussi la conduite (`moto/physique/suspension.gd`) :
sur une bosse le pneu appuie moins, donc il tient moins, et il met un peu de temps à raccrocher.
Les bosses sont inventées (4 et 10 mm au plus sur le goudron, 2,5 fois plus sur la terre). Aucune mesure de la RN7. Tout est estimé.

| | Appui moyen | Au plus bas | Virage tenu sans tomber | Avec « Amortisseurs sport » |
|---|---|---|---|---|
| Goudron, 60 km/h | 96 % | 85 % | 0,89 g | 0,89 g |
| Goudron, 105 km/h | 91 % | 76 % | 0,85 g | 0,89 g |
| Terre, 60 km/h | 86 % | 63 % | 0,45 g | 0,47 g |

- Sans bosse : 0,89 g sur le goudron, 0,49 g sur la terre.
- « Amortisseurs sport » sert de nouveau : 40 % d'effet des bosses en moins, et 10 % de plongée en moins (valeurs de jeu).
- La caméra tremble 2,5 fois plus sur la terre.
- RN7 (Réaliste) : 60 et 80 km/h, 0 chute. 105 en freinant avant les virages, 0 chute. 105 sans freiner, 5 chutes (3 avant).
- Images/s sur le PC : 111 et 109 avant, 97 et 120 après. La mesure bouge trop pour voir une différence.
- Images/s sur le S22 (RN7, 58 km/h, de jour, tous les effets, 40 s chacune, l'une après l'autre) : étapes 1 à 3 : 56,9 et 55,8 ;
  étapes 1 à 5B : 56,0 et 55,9. Pas de différence due au code. Le matin même, les étapes 1 à 3 donnaient 58,8 : cause inconnue
  (le téléphone chauffait de 37 à 39 °C pendant la comparaison). L'objectif de 60 n'est pas atteint.
- La cour ne change pas. Essai : `outils/essais/bosses.gd`.

## Chocs, étape C1 (31 décembre 2026)

Avant : un mur arrêtait la moto net et debout, même à 105 km/h, et un frôlement à 15° aussi. Elle ne traversait déjà aucun mur.
Maintenant, ce qui compte est la vitesse **vers l'obstacle** (`_toucher` dans `moto_physique.gd`). Seuils estimés, dans `reglages_moto.gd`.

| Vitesse vers l'obstacle | Réaliste | Débutant |
|---|---|---|
| moins de 15 km/h | arrêt, petit rebond, ou frôlement | pareil |
| 15 à 30 km/h | chute | arrêt ou frôlement |
| plus de 30 km/h | éjecté | chute |

- 105 km/h à 15° du mur : 27 km/h vers le mur, chute. À 5° : 9 km/h, elle frotte, se remet droite et roule encore à 94 km/h après 1 s.
- Couchée, elle devient un vrai objet (étape C3A). Le signal `choc` et `dernier_choc` gardent la force, l'angle et l'endroit pour l'étape C2.
- Solides sur la RN7 : maisons, poteaux, bords du pont, murs des bouts. Arbres et bornes : non. La cour garde l'ancien calcul, sans chute.
- Pas encore de bruit de choc. Essai : `outils/essais/chocs.gd`.

## Chutes, étape C2 : le pilote quitte le scooter (31 décembre 2026)

Son corps (`moto/pilote/corps_chute.gd`) est fait de 15 morceaux, 65 kg en tout, avec les os physiques de Godot. Poids et limites estimés.

- **Chute** : il garde la vitesse du scooter et glisse à côté. **Éjecté** (30 km/h et plus vers l'obstacle) : il part devant et bascule.
- La route et la piste n'ont pas de sol solide : un sol plat suit le corps, à la hauteur et à la pente de la route.
- On se relève avec le bouton « Relever », ou tout seul (étape C4). En vue guidon, la caméra passe derrière pendant la chute.
- 70 chutes au hasard : 69 propres. Un membre dépasse sa limite de plus de 20° dans 1 % des images ; étirement au plus de 6 cm, un instant.
- Coût sur le PC : 4 ms pour construire le corps, puis 1 ms par calcul.
- S22 (RN7, de jour, tous les effets, environ 45 s chacune, téléphone à 40 °C) : le corps ne coûte rien de visible.

  | Images/s | Avant C2 | Avec C2 |
  |---|---|---|
  | En roulant, sans chute | 55,1 | 55,0 |
  | En roulant, entre deux chutes | 50,1 | 50,1 |
  | Pendant une chute | 42,3 | 43,5 |

  Ces chiffres trompaient : avec des chutes, le scooter restait dans le village. Au même endroit, debout ou tombé, c'est pareil (étape C3A). Construire le corps : 9 ms au plus.
- Pas encore : ses bras ne se touchent pas entre eux.
- Essai : `outils/essais/ejecte.gd` (IMAGES=1 pour des photos).

## Chutes, étape C3A : le scooter tombe pour de vrai (31 décembre 2026)

Au moment de la chute, un objet de 128 kg (`moto/physique/scooter_tombe.gd`) prend la place du scooter. Jolt calcule le reste. Il est effacé quand on se relève.

- Il garde sa vitesse et son angle, se couche, glisse, tourne et tape les murs. Dans un mur de face, l'arrière se lève.
- **Frottement** : goudron 0,45, terre 0,70 (estimés). Pour le goudron, un tableau qui rassemble plusieurs essais donne de 0,26 à 0,61 ; je n'ai pas lu les études elles-mêmes (SAE 840250, 961017). Pour la terre, aucun chiffre trouvé.
- À 60 km/h, il s'arrête en 26 m sur le goudron et 18 m sur la terre. À 105 km/h : 67 m, relevé après 6,6 s.
- Le moteur cale, puis il repart tout seul quand le pilote est de nouveau assis.
- **Pilote et scooter** : la tête, la poitrine et le bassin touchent le scooter après 0,5 s, dès qu'ils en sont sortis. Les bras et les jambes le traversent : coincés dessous, ils se tordaient.
- 70 chutes au hasard : aucun mur traversé, jamais sous la route. Pilote : 66 propres, 4 avec un membre trop plié un moment ; étirement au plus 8 cm, un instant.
- **S22, au même endroit dans le village** : 42 images/s debout, 42 tombé, avec l'ancien petit écran. Mesure plus juste dans C3B : une chute coûte un peu.
- **La vraie cause** : le petit écran du scooter se redessinait en entier à chaque km/h. Il est maintenant en quatre feuilles, et on ne refait que celle qui change.
  Même image. Village, gaz ouvert, deux mesures chacun : 50 et 49 images/s avant, 56 et 59 après.
- Essai : `outils/essais/scooter_tombe.gd`.

## Chutes, étape C3B : bruits, étincelles et poussière (31 décembre 2026)

- **Un coup** = la vitesse du scooter change d'un seul calcul (0,7 m/s ou plus). Plus il en perd, plus le bruit est fort (`moto/moteur/son_choc.gd`).
  Un autre bruit, sourd, pour le bassin, la poitrine et la tête du pilote. Un petit choc sans chute s'entend aussi.
- **Le frottement** s'entend seulement quand le scooter touche le sol. Il est plus doux sur la terre. Couché, les pneus se taisent.
- **Étincelles** sur le goudron, **poussière** rouge sur la terre : elles partent du point que Jolt donne, derrière le scooter.
- Sons fabriqués par calcul, pas de vrais enregistrements. Forces et couleurs estimées.
- **S22**, même endroit dans le village, téléphone à 39-40 °C, deux passages :

  | Images/s | Goudron | Terre |
  |---|---|---|
  | Debout | 58,5 et 58,8 | 58,9 et 59,0 |
  | Tombé | 53,4 et 49,4 | 55,2 et 55,5 |
  | Tombé, sans étincelles, poussière ni choc | 55,2 et 53,5 | 54,9 et 50,1 |

  Une chute coûte donc 4 à 9 images/s. Avant, la lenteur du petit écran le cachait. La poussière ne coûte rien de visible ; les étincelles, peut-être 2 à 4.
- Essai : `outils/essais/scooter_tombe.gd` (19 contrôles pour C3A et C3B).

## Chutes, étape C4 : la caméra suit le pilote, bouton « Relever » (31 décembre 2026)

- **Caméra** (`modes/balade/camera_suivi.gd`) : elle passe du scooter au pilote en 0,5 s, recule et monte un peu. Elle garde sa direction, même s'il roule.
- Si le scooter le cache, elle tourne doucement vers le premier angle d'où on voit au moins 2 points sur 3 (bassin, dos, cou), sans mur sur le chemin.
  S'il est coincé dessous, aucun angle ne le montre bien : elle reste où elle est.
- **Bouton « Relever »** (Entrée sur le PC) : il arrive 1 s après la chute. Retour sur la route, arrêté, moteur coupé. Sur la piste : retour à la ligne.
- Sans appuyer : on se relève seul, 3 s après que tout s'est arrêté. Par terre, il ne reste que Pause et « Relever ».
- Essai `outils/essais/apres_chute.gd` : murs à 30, 60 et 105 km/h, choc de biais, glissades, terre, couloir de 3 m.
  Le pilote reste dans l'image, la caméra n'entre dans aucun mur. Toutes les valeurs sont estimées.
- Après « Relever », le pilote garde le frein arrière. Sinon le scooter partait seul dans la descente (4 km/h en 2 s). Gaz, frein ou ARRIÈRE le lâche.
- **S22, au même endroit dans le village, 41 °C** : debout 58,6 images/s ; tombé avec l'ancienne caméra 53,7 ; tombé avec la nouvelle 57,7.
  Les deux caméras ne montrent pas la même image : l'écart ne prouve pas que la nouvelle est plus rapide, seulement qu'elle ne ralentit pas ici.
- S22, bouton touché à l'écran : relevé, et toujours à l'arrêt 3 s après, dans une descente de 6,1 %.

## Caméra vivante, partie A : la vue arrière (31 décembre 2026)

- Chaque mouvement a son **ressort** (`partage/ressort.gd`) : il va vers la valeur voulue, dépasse un peu, puis se calme. Le calcul est exact :
  même mouvement à 30, 60 et 120 images/s.
- **Tous les réglages sont dans `modes/balade/reglages_camera.tres`** (explications dans `reglages_camera.gd`). Ils sont estimés.
- Freinage : dès 0,5 m/s², jusqu'à 0,6 m vers l'avant et 2,5° vers le bas. Accélération : 0,45 m en arrière, 1° vers le haut, image 2° plus ouverte.
- Virage : la caméra penche de 30 % du scooter et regarde un peu vers l'intérieur. Bosses et chocs : un coup dans le ressort.
- Mesuré sur PC, avec le dépassement : départ plein gaz 0,52 m ; freinage fort 0,68 m et 2,8° ; frein arrière seul 0,46 m ; bosses 1,1 cm (goudron), 2,8 cm (terre).
- Réglage « Mouvement » : Non, Doux (la moitié), Fort (par défaut). Il est à part de « Secousses » (avant : « Vibration »).
- La vue guidon garde ses petits mouvements, mais ils passent déjà par le ressort du freinage. Le reste : partie B.
- Essai : `outils/essais/camera.gd`.
- **S22, même trajet dans le village, 40 °C** (gaz, deux virages, frein) : 53,5 images/s sans mouvement, 54,5 avec « Fort ». Pas de coût visible.

## Caméra vivante, partie B : vue guidon, corps du pilote et distance (31 décembre 2026)

- **Vue guidon** : au freinage, la tête avance de 5 cm et pique de 2° ; à l'accélération, elle recule un peu. Elle regarde vers l'intérieur du virage,
  sent les bosses, et penche de 45 % du scooter au lieu de 60 % : l'horizon reste plus droit. Réglages avec ceux de la partie A.
- **Corps du pilote** : il suit le vrai freinage et la vraie accélération, plus les leviers. Freinage fort : tête 17 cm devant, 19 avec le dépassement ;
  accélération : 8 cm derrière. Réglages dans `moto/pilote/reglages_pilote.gd`, estimés. Il bouge même avec l'option sur « Non ».
  Plus de 8° en arrière au départ : ses bras sont trop courts et ses mains quittent le guidon (3 cm à 11°).
- **Distance de la caméra** : Proche (2,5 m du scooter), Normale (3,3), Loin (4,3). Rapprochées deux fois à la demande de Michel (3,3, 4,3 et 5,9 au début).
  Elle descend moins qu'elle n'approche, pour voir la route par-dessus le casque. Proche par défaut : c'est la plus réaliste pour lui.
- **Vue libre** : le scooter ne freine plus tout seul. Il reste la direction, le gaz, les freins et ARRIÈRE (et DÉMARRER si le moteur est coupé) ;
  un doigt ailleurs tourne la caméra, deux doigts zooment. La caméra tourne avec le scooter. Une chute ferme la vue libre. Essai : `outils/essais/vue_libre.gd`.
- Après une chute, la caméra passe sur le côté s'il reste 2,8 m sans mur ; elle démarre et se rapproche en douceur, aux trois distances.
- Essais : `outils/essais/camera.gd`, et `apres_chute.gd` avec `DISTANCE=0`, `1` ou `2`.
- **S22, même trajet dans le village, versions A et B l'une après l'autre** : 54,9 / 54,9, puis 54,0 / 52,2 quand il chauffe (38 à 40 °C). Pas de coût net.
  Dans une série plus lente (téléphone bridé) : Normale 44,7, Proche 42,2, guidon 43,6. Proche coûte peut-être 2 images/s.
  Ne jamais comparer deux séries faites à des moments différents : le téléphone peut perdre 10 images/s tout seul.

## La question des 125 km/h

Michel : son G6 d'origine, sans limiteur et sans kit, atteint 125 km/h sur une longue ligne droite (lu sur le scooter ou au GPS : inconnu).
Le jeu en donne 107 assis et 112 baissé, sur du plat. À 125, il faudrait environ 13 kW à la roue, plus que les 14 ch annoncés au moteur.
Un compteur de scooter montre souvent plus que la vraie vitesse : à vérifier au GPS, puis on règle.

## Se servir des mesures

Réglages, « Conduite », « Chiffres de test : Oui ». Les chiffres s'affichent à gauche (TEST les cache) et chaque balade écrit un fichier CSV dans `user://mesures`.
Les places y sont en mètres du jeu, pas en GPS. Le bouton « Calculs » passe de 60 à 120.
Depuis l'étape 3A (voir `OPTIMISATION.md`), le dessin est lissé même à 60 calculs.

## Chutes, étape C5A : ce qui casse (1er janvier 2027)

- **Rétroviseurs** : deux pièces à part dans le modèle 3D. Chacun se détache, rebondit et reste par terre. En vue guidon, il n'est plus là.
- **Éclats** : de petits morceaux rouges et noirs sur un gros choc, avec un bruit de plastique fabriqué (`casse.wav`).

  | Chute | Rétroviseurs | Éclats |
  |---|---|---|
  | Mur à 10 km/h, ou chute à 8 km/h | entiers | 0 |
  | Mur à 30 km/h | entiers | 5 |
  | Mur à 60 km/h | les deux cassés | 21 |
  | Mur à 105 km/h | les deux cassés | 24 |
  | Mur à 60 km/h, de biais (30°) | un cassé | 5 (glace) |
  | Glissade à 60 ou 105 km/h | celui du bas cassé | 5 (glace) |

- Sur la tête, le scooter bascule maintenant toujours sur le côté.
- Défaut de C3A corrigé : tombé presque droit et vite (avant bloqué), il restait à moitié penché plusieurs secondes. Encore sur ses roues, il frotte
  maintenant moins. Essayé de 40 à 100 km/h, goudron et terre : couché en moins de 0,4 s.
- **S22, pendant une chute**, à 37–39 °C : avant C5A, 52 à 60 images/s (3 passages). Après, 54 à 59 sur 3 passages, et 41 à 42 sur un passage où le jeu
  était lent aussi sans chute (43) : sans doute la chaleur. Mesuré avant la correction ci-dessus.
- Essai : `outils/essais/casse.gd`, avec `PARTIE=1` (murs) ou `2` (glissades).

## Chutes, étape C5B : les rayures (1er janvier 2027)

- Une trace tous les 90 cm de glisse, là où une pièce est presque au sol : carters et carénages à gauche, pot et carénages à droite. Un choc raye aussi.
- Chute lente (8 km/h) : aucune. Glissade à 60 km/h : 9 à 17. À 105 km/h : 28 à 39. Jamais plus de 48 par balade.
- Une trace coûte moins de 1 ms de calcul sur le PC, une seule fois. Préparer les pièces : environ 60 ms, au premier chargement seulement.
- **Blocage corrigé** : sur S22, la première rayure arrêtait le jeu 1,1 s, le temps de préparer sa matière. Un grain de chaque matière est maintenant dessiné,
  caché dans le scooter, pendant le chargement. Pire image ensuite : 42 et 44 ms, comme sans rayures (40 et 42).
- **S22, à 37–40 °C** : pendant une glissade à 90 km/h, 54 et 59 images/s sans rayures, 50 et 55 avec. Après les chutes, avec 48 traces : 59 et 60, pareil.
- Essai : `outils/essais/rayures.gd`, avec `IMAGES=1` pour les photos.

## Chutes, étape C5C : se relever et ralenti (1er janvier 2027)

- RELEVER : il se relève en 2,5 s, puis il est assis sur le scooter, à l'arrêt, sur la route. Un deuxième appui passe l'animation.
- Éjecté : ralenti de 1,5 s. RELEVER ou Pause l'arrête.
- Essai : `outils/essais/relever.gd` (`PARTIE=1` se relever, `PARTIE=2` ralenti).
- **S22**, 12 chocs contre un mur à 100 km/h, à 38 °C : 59,3 images/s sans ralenti, 58,6 avec. Pendant qu'il se relève : 57,9.

## Six sols (1er janvier 2027)

Chaque sol a son adhérence, sa façon de ralentir, ses bosses et un guidon qui flotte ou non (`moto/physique/sol.gd`).
**Tout est estimé** : rien n'a été mesuré sur un vrai scooter. Chiffres du jeu, niveau Réaliste, ABS pour le freinage :

| Sol | Adhérence | 50 à 0 km/h | Roue libre depuis 50 | Plein gaz pendant 40 s | Virage tenu à 40 km/h |
|---|---|---|---|---|---|
| Goudron | 0,90 | 13,1 m | 116 m | 106 km/h | 0,90 g |
| Terre | 0,50 | 18,5 m | 91 m | 102 km/h | 0,46 g |
| Gravier | 0,45 | 19,2 m | 75 m | 97 km/h | 0,42 g |
| Herbe | 0,40 | 20,7 m | 65 m | 92 km/h | 0,34 g |
| Sable | 0,35 | 16,0 m | 32 m | 59 km/h | 0,34 g |
| Boue | 0,30 | 16,7 m | 30 m | 30 km/h, après 39 s | 0,26 g |

- Dans le sable et la boue il s'arrête plus court que sur l'herbe : le sol mou freine lui-même.
- Le guidon flotte dans le gravier, le sable et la boue (2 à 3° au plus), deux fois moins en Débutant.
- La roue arrière ne pousse jamais plus que ce que le sol tient : plein gaz tout droit ne fait pas tomber.
- Débutant : pas de chute, même direction à fond à 40 km/h sur les six sols. Réaliste : chute possible.
- **RN7** : goudron, terre sur 3 m, puis le sol dessiné là : herbe (champs et bois), boue (rizières), terre (cultures, villages, chemins).
  Peu de rizières touchent la route : 6 points sur 1 912 essayés à moins de 60 m. Ni sable ni gravier sur la RN7 : on ne sait pas où il y en a.
- **Piste d'essai**, à gauche du goudron : gravier de 40 à 140 m, sable de 180 à 280 m.
- Le goudron n'a pas changé : mêmes chiffres qu'avant dans `freins`, `glisse` et `force`. La terre freine un peu plus (30 m au lieu de 32, arrière seul).
- Essai : `outils/essais/sols.gd`.

### Bruit et poussière de chaque sol

| Sol | Bruit (fabriqué par calcul, estimé) | Poussière |
|---|---|---|
| Goudron | comme avant | aucune |
| Terre | sourd, un peu granuleux | rouge |
| Gravier | petits cailloux, aigu | grise, légère |
| Herbe | froissement | très peu, paille |
| Sable | souffle grave | beaucoup, beige |
| Boue | mouillé, par paquets | aucune |

Le bruit passe d'un sol à l'autre en 0,25 s. Un pneu qui glisse crisse seulement sur le goudron. Plus on va vite, plus il y a de poussière.
Le scooter couché soulève la poussière du sol où il glisse.
