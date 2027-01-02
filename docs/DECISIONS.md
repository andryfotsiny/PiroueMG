# Décisions

## 29/12/2026
1. **Prototype gardé** sous le tag Git `prototype`.
2. **Deux fichiers pour le jeu** : `route.json` (où l'on roule) et `lieu.json` (murs, portes, sol).
   Une route est une ligne avec une largeur, elle ne peut pas décrire une cour.
3. **Les trajets d'origine restent où ils sont**, sans passer par `donnees/brut/`, car ils ne doivent
   pas être déplacés. Les résultats vont dans `donnees/traite/`.
4. **Pas de dossiers vides.** Les places prévues sont décrites dans `ARCHITECTURE.md`.
5. **Aucun décor imaginaire.** Ce qui n'est pas visible reste vide ou gris, et est signalé.
6. **Maisons voisines** visibles dans les vidéos, surtout la grande rouge : elles sont gardées, en
   volumes simples avec leurs couleurs, marquées « estimé ».
7. **Moto rouge garée, seau, cartons** : non reproduits, sauf demande.
8. **`aligner_frames.py`** est une copie de trajet-3d. Une option `--sortie` a été ajoutée pour ne pas
   écrire dans les originaux. Le projet trajet-3d n'est pas modifié.
9. **Quota** : les images des vidéos sont regardées en planches ; seuls les détails utiles sont
   ouverts en grand.
10. **Le dépôt reste local.** Il contient la position et des images de la maison : à rediscuter avant
    toute mise en ligne.
11. **Cour plate**, portes de la maison B fermées, niches gardées, meuble blanc enlevé, 2 portes à la
    maison A côté passage (voir `INVENTAIRE_COUR.md`).
12. **COLMAP** (pycolmap 4.2.1, dans `.venv`, hors Git) donne la forme de la cour. L'échelle vient du
    mètre ruban : 2 portes du garage = 5 m, corrigé ensuite (voir 20).
13. **`lieu.json`** est produit par `outils/creer_lieu.py`, avec le plan `docs/plan_cour.svg`.
14. **La cour en 3D** est un seul grand maillage avec une couleur par sommet : un seul dessin, donc
    léger pour le téléphone. Tout vient de `lieu.json`, rien n'est mesuré dans le code Godot.
15. **`route.json` contient maintenant le parcours de la cour** (source `video`). La route d'essai du
    prototype se refait avec `outils/creer_route.py`, et la cour avec `outils/creer_lieu.py`.
16. **Gris autour de la cour** = jamais filmé. Une limite invisible ferme le fond de la cour du linge.
17. **Moto lente dans la cour** : 22 km/h au plus (`moto_cour.tres`).
18. **Le scooter du jeu a les dimensions du Kymco G6** (site officiel, relevées par Michel) : 1,85 m de
    long, 0,735 m de large, 1,115 m de haut, empattement 1,26 m, selle à 0,785 m. Le pilote fait 1,68 m
    debout, donc 1,66 m assis avec le casque. L'ancien pilote montait à 1,99 m : la cour semblait petite.
19. **La caméra copie les photos** : 3,4 m derrière, 2,05 m de haut, donc plus haut que la tête.
20. **La cour est agrandie de 10 %** (`CORRECTION_ECHELLE = 1.10`). Règle utilisée : le scooter G6 sur la
    photo de la maison B, et la personne de 1,68 m devant le garage. La porte de la maison B fait 2,00 m
    (1,80 m avant). Contradiction connue : les 2 portes du garage font alors 5,5 m, pas 5 m.
    À vérifier au mètre ruban.
21. **Marche arrière** : bouton ARRIÈRE (touche R sur le PC). Le scooter n'en a pas en vrai : c'est le
    pilote qui recule avec les pieds, à 3 km/h (`vitesse_recul`).
22. **Matières calculées, rien de téléchargé** : `outils/creer_textures.py` dessine béton, peinture, carreaux,
    bois et tôle, avec leur relief. Les motifs imitent les vidéos, sans copier d'image réelle : le dépôt est public.
23. **Une matière par élément** dans `lieu.json` (`matiere`). La cour est dessinée en une partie par matière,
    donc une dizaine de dessins au lieu d'un seul.
24. **Soleil calculé** pour le 29 décembre à 12 h 05 : hauteur 86,7°, direction 235,6°. Les nuages sont inventés
    dans leur forme, mais il y en avait bien ce jour-là.
25. **Caméra** : elle fait passer une boule de 0,55 m au lieu d'un simple rayon, pour qu'un pilier voisin ne
    cache pas l'écran. Une barrière invisible l'empêche de passer au-dessus du portail.
26. **Une seule carte d'ombres** (2048) au lieu de deux (4096) : moins de travail pour le téléphone.
27. **Taches transparentes** (sable, béton cassé, coulures, peinture écaillée) posées 1 à 2 cm devant la surface.
28. **Vue guidon** : bouton VUE (touche V). La caméra est à la place des yeux du pilote. Le guidon, la roue avant
    et les avant-bras tournent avec la direction.
29. **Pause** : bouton II (touche P) ou bouton « retour » du téléphone. Le menu permet de revenir au départ.
    Le jeu se met aussi en pause quand on le quitte pour une autre application.
30. **La route de 1 km attend** : Michel veut d'abord tout corriger dans la cour.
31. **Menu principal** (`jeu/interface/menus/`) : le jeu s'ouvre sur le menu. BALADE marche. RANDONNÉE
    (balade avec étapes, phase 5), COURSE, GARAGE et MULTIJOUEUR sont marqués « Bientôt ». Les cartes utilisent 5 photos choisies par Michel ;
    la galerie garde les captures du jeu. Les plaques d'immatriculation sont floutées.
32. **Réglages** (`jeu/partage/reglages/`) : gardés dans le téléphone. « Moyenne » = la qualité d'avant.
    « Basse » calcule moins de points, « Haute » lisse les bords. Le jeu n'a pas encore de son.
33. **Portes et fenêtres** refaites d'après la vidéo : fenêtre à volets au pignon de la maison B (avant : une porte),
    2 portes et 2 fenêtres de plus sous le porche, petite fenêtre haute dans le passage.
34. **Bouton « retour » du téléphone** : Android l'annonce deux fois. `bouton_retour.gd` ne garde que la première,
    sinon le jeu se fermait depuis Options et la pause s'annulait.
35. **Scooter et pilote faits dans Blender** (`outils/blender/creer_moto.py`), aux dimensions du G6. Le script
    fabrique `scooter_g6.glb` : on corrige le script, jamais le fichier. Rien n'est copié d'un autre modèle 3D.
36. **Une pièce = un objet** (carénages, selle, moteur, transmission, amortisseurs, échappement...), pour pouvoir
    les cacher plus tard dans le GARAGE (idée de Michel).
37. **Photos HEIC lues avec Blender** (`outils/photos/convertir_heic.sh`) : Fedora n'a pas le décodeur, Blender l'a.
    Rien à installer. Les copies `.jpg` n'ont plus la position GPS et restent dans `donnees/`.
38. **La vitesse s'affiche sur le compteur du scooter**, comme sur le vrai.
39. **Formes du scooter mesurées en 3D.** Le même point repéré sur plusieurs photos donne sa vraie place.
    `outils/photos/comparer.sh` montre la photo et le modèle vus du même endroit, pour corriger sans deviner.
40. **Commandes progressives** : le volant se glisse, la barre de gaz se tire vers le bas. Un petit gaz accélère
    doucement et limite la vitesse ; tout en bas, c'est la pleine puissance. Le frein reste tout ou rien.
41. **Option « Gyroscope »** : on penche le téléphone comme un volant. Le jeu lit la direction du bas (capteur de
    gravité) et non le gyroscope seul, qui se décale avec le temps. Le doigt sur le volant passe avant.
42. **Vue libre** (bouton appareil photo) : on regarde seulement. Les commandes sont cachées et le scooter s'arrête.
    La caméra ne traverse pas les murs : dans le passage étroit, elle reste donc près du scooter.
43. **Le manuel Kymco sert de règle** (PDF donné par Michel, SR30GG/GH/GJ). Longueur 1,85 m, largeur 0,735 m,
    1,26 m entre les roues. Les roues ont été déplacées pour que l'avant et l'arrière dépassent comme sur
    les vues de côté du manuel. Les photos restent la règle pour les formes et les couleurs.
44. **Zéro du jeu au milieu des roues.** Dans Blender, les points restent mesurés depuis la carrosserie. Le jeu recule
    le modèle de 5,5 cm (`DECALAGE` dans `moto_visuel.gd`).
45. **Moteur refait d'après le dessin du manuel**, en pièces séparées : Moteur, Admission, Transmission, Échappement,
    Béquilles. Elles serviront au GARAGE. Les pages du manuel ne sont ni dans le jeu ni sur GitHub.
46. **Compteur complet, comme sur le vrai G6** : vitesse, tours, essence, heure du téléphone, kilomètres, voyants.
    Le jeu dessine la face dans une petite image (`ecran_compteur.gd`), refaite seulement quand une valeur change.
47. **Moteur séparé de la conduite** (`moteur_scooter.gd`) : il calcule les tours et l'essence en regardant la moto,
    sans changer sa façon de rouler. Le son du moteur utilisera ces tours.
48. **Réservoir vide = plein automatique**, tant qu'il n'y a pas de station-service. Michel peut changer cette règle.
49. **Son du vrai G6 de Michel** (`outils/decouper_sons.py`). L'enregistrement est dans `donnees/moto/`, jamais publié.
    Le script mesure les tours, puis fabrique quatre boucles de 7 s à 2000, 3000, 5000 et 7200 tours. Le jeu les mélange.
    On y lit aussi le vrai ralenti (environ 2000 tours) et la descente lente des tours.
50. **Tours liés à la vitesse** (demande de Michel) : environ 3500 tours à 20 km/h, 7300 à 90 km/h, et au plus
    1300 tours de plus quand on accélère à fond. Son plus calme et sans bruit qui revient : boucles de 7 s où les
    bruits étrangers sont écartés, toutes calées sur les mêmes explosions.
51. **Touches à placer soi-même** (Options, « Placer les touches ») : on les glisse et on change leur taille. Les places
    sont gardées en part de l'écran, donc elles restent bonnes sur un autre téléphone.
52. **Le moteur se démarre avec un bouton** (DÉMARRER / STOP, touche E). Moteur éteint, le gaz ne fait rien. Sur le vrai,
    il faut tenir le frein pour démarrer (manuel) : dans le jeu, le pilote le fait tout seul. On ne coupe pas en roulant.
53. **Frein et gaz ensemble** : les tours montent jusqu'à 5500 (estimé), la moto reste retenue. Le frein lâché, elle part.
54. **Feux d'après le manuel** (pages 3-7 à 3-9) : un bouton à trois positions (éteint, position, phare), un bouton
    code / plein phare avec le voyant bleu. Le feu arrière et la lumière du compteur suivent les feux. Les feux demandent
    le moteur ; le stop, les clignotants et le klaxon non. Les clignotants ne s'éteignent pas tout seuls.
55. **Une matière par lampe** dans le modèle : le jeu l'allume par son nom et ajoute une lueur. Seul le phare
    éclaire vraiment la cour, le soir et sans ombre. Avec trois petites lumières de plus (feu arrière, clignotants), le
    S22 tombait à 30 images/s. Pour la même raison, les murs mats ne calculent plus de reflet des lampes.
56. **Mode soir** (Options, « Moment ») : soleil couché, faible lumière bleue. Tout y est estimé.
57. **Klaxon et clignotant fabriqués par calcul** (`outils/creer_sons.py`), à la demande de Michel. Ce ne sont pas les sons
    du vrai G6 : un enregistrement pourra les remplacer, avec les mêmes noms de fichiers.
58. **Pilote avec squelette** (`outils/blender/creer_pilote.py`) : corps de 1,68 m fait avec MPFB, habits taillés dans le
    corps, casque gardé. Mixamo est écarté : ses fichiers ne doivent pas être redistribués, et le dépôt est public.
59. **Mains et pieds tenus par notre petit calcul** (`membres.gd`) et non par `TwoBoneIK3D` : sa documentation est vide dans
    cette version, et il fallait aussi orienter la main sur la poignée. Le principe est le même (deux os).
60. **Les gestes sont calculés**, pas animés à l'avance : chaque geste a une force de 0 à 1 et ils se mélangent. Le pilote lit
    ce que fait la moto, il ne commande rien.
61. **BOULE** (touche B, un clic pour se baisser, un clic pour se relever ; voir 118) : 6 % de vitesse en plus, estimé. Impossible sous 5 km/h, en reculant ou en freinant.
62. **Cadence fixe sur Android** (`swappy_mode=0` dans `project.godot`). En automatique, Godot pouvait descendre à 15
    images par seconde et y rester, alors que la carte graphique travaillait à 18 %. Mesuré sur le S22, qualité Haute, en
    roulant, avec le nouveau pilote : 60 images/s le jour, 58 le soir avec les feux.
63. **Suspension visuelle** (`mouvements.gd`) : la carrosserie bouge sur deux ressorts, les roues restent au sol. La conduite
    n'en dépend pas. Le moteur, le pot et la roue arrière tournent ensemble autour d'un pivot, comme sur un vrai scooter.
64. **Béquille latérale automatique** : elle se pose quand le moteur est coupé à l'arrêt, et se plie au démarrage ou en
    reculant. Pas de bouton en plus. La béquille centrale est une pièce à part, repliée : elle servira au GARAGE.
65. **Casque de Michel** (`outils/blender/casque.py`) : forme et dessins relevés sur ses 6 photos. Le décor est une image
    calculée par le script ; les photos ne sont ni dans le jeu ni sur GitHub.
66. **Conduite par les forces** (`moto_physique.gd`) : 128 kg (manuel) plus le pilote. L'embrayage colle en une demi-seconde,
    la courroie pousse fort, puis la puissance du moteur et l'air limitent la vitesse. Mesuré en calcul : 0 à 40 km/h en
    3,8 s, environ 85 km/h en pointe. Dans la cour, le moteur donne 70 % de sa force et s'arrête à 21 km/h.
67. **Deux freins.** (Touches changées : voir 95.) FREIN serre les deux, comme le demande le manuel (page 5-4). FREIN AR. (touche X) serre l'arrière seul,
    N l'avant seul au clavier. À 50 km/h : 13 m avec les deux, 17 m avec l'avant, 25 m avec l'arrière. Les roues ne se
    bloquent pas et la moto ne tombe pas.
68. **Virages** : lentement, le guidon fait tourner ; vite, la moto se couche d'abord, puis elle tourne. Sous 15 km/h elle se
    balance un peu : c'est visuel, le chemin ne change pas.
69. **Ralenti** : tremblement d'environ 1 mm, visuel. Il est ralenti exprès, un écran ne peut pas montrer le vrai rythme.
    Mesuré sur le S22 avec la nouvelle conduite, qualité Haute, en roulant : 61 images/s le jour, 58 le soir (avant : 60 et 58).
70. **Bruit des pneus et des freins** (`son_roues.gd`) : deux boucles fabriquées par calcul (`outils/creer_sons.py`). Les pneus
    suivent la vitesse, les freins suivent les leviers. Le moteur reste le plus fort. Pas de grincement : on ne l'a pas entendu.
71. **Page GRAPHISMES** : trois modes (tout éteint, normal, tout allumé) et sept effets à régler un par un. Toucher un effet
    passe en « au choix ». NORMAL reprend l'ancienne qualité « Haute », avec les reflets. Elle remplace Basse / Moyenne / Haute.
72. **Reflets par photos de la cour** (`reflets_cour.gd`) : sur téléphone, Godot n'a ni reflets d'écran ni ombres de contact.
    Des sondes prennent la cour une seule fois, tous les 4 m. Seuls le scooter et le casque les reflètent.
73. **Matières du scooter** (`aspect_scooter.gd`) : rouge métallisé sous vernis, plastique mat, métal, vitre bombée devant le
    phare. Reflets éteints, on revient aux matières simples du modèle Blender.
74. **Rétroviseurs vivants** : une petite caméra par glace, dessinées une fois sur deux, seulement en vue guidon. Le scooter et
    le pilote n'y sont pas dessinés.
75. **Poids des effets, mesuré sur le S22** (travail de la carte graphique en plus, effet seul, vue guidon) : image nette 58 %,
    reflets 19 %, lueurs 8 %, ombres 7 %, rétroviseurs et relief 5 %, bords lisses 3 %. Tout allumé, en roulant : 61 images/s
    le jour et 59 le soir vu de derrière ; 59 le jour et 57 le soir en vue guidon. Tout éteint : 62.
    Mode NORMAL avec les reflets : 60 le jour, 59 le soir.
76. **Fumée et poussière** : petits ronds flous (CPUParticles3D), 30 et 60 au plus. La fumée est plus forte 2,5 s après le démarrage.
    La poussière dépend de la tache au sol sous la roue arrière (`lieu.json`) et de la vitesse. La physique les ignore.
77. **Ombre sous les roues** : un petit dessin plat posé au sol, sombre sous chaque pneu. L'ombre du soleil est aussi plus nette.
78. **Contact par-dessus ou par-dessous** : la moto ne cherche plus à longer un mur qui n'existe pas. Cela remplissait le journal d'erreurs.
79. **Moteur de contact Jolt**, fourni avec Godot, à la place de celui par défaut. Contre les murs, le calcul de la moto passe
    de 0,42 à 0,06 ms par image en moyenne sur le PC, et de 3,9 à 0,4 ms au pire. Sur 149 essais contre les murs, 142 finissent
    au même endroit à 10 cm près ; le plus grand écart est de 58 cm, après 12 s à frotter en reculant.
80. **Fumée, poussière, ombre et murs, mesurés sur le S22** (mode Normal) : 61 images/s le jour et 61 le soir, 61 avec la poussière
    forcée tout le temps. Poussé de face contre un mur : 62, avec l'ancien moteur de contact comme avec Jolt.
81. **Presque plus de fumée** : le G6 est un 4 temps. Une petite vapeur 1,2 s au démarrage, puis rien, même avec le gaz.
82. **La cour se refait dans Blender, un morceau à la fois.** Premier morceau : le long mur de la maison B
    (`outils/blender/creer_facade.py` → `maison_b.glb`). Dans `lieu.json`, les éléments remplacés portent `modele` : le jeu ne les
    dessine plus, mais ils arrêtent toujours la moto. Les creux sombres (joints, dessous des toits) sont calculés une fois dans
    Blender et gardés dans une image. Sur le PC, même vue : 164 images/s avant, 154 après.
83. **Regarder la construction** : `outils/blender/regarder.py` ouvre Blender et monte la façade pièce par pièce, avec une phrase
    par étape. Il ne change rien dans le jeu.
84. **Reste de la maison B refait** (`outils/blender/creer_pignon.py` → `maison_b_pignon.glb`) : mur vert, volets, étage, balcon, toit,
    escalier. Les tailles du pignon sont mesurées sur une image de la vidéo, en retrouvant la place de la caméra. Les marches gardent
    leur place sur le plan. Une porte en planches est ajoutée à droite de l'escalier ; elle arrête la moto.
    Sur le PC, face au pignon (4 mesures, PC occupé, donc peu précises) : 128 à 163 images/s avant la refonte de la maison B,
    96 à 129 après. 103 000 triangles affichés au lieu de 23 000.
85. **Maison B mesurée sur le S22**, moto arrêtée face à la maison : 62 images/s avant et après la refonte, en Normal, en mode 2 et le
    soir, aucune image perdue. Puce graphique en Normal : 75 % à 377 MHz avant, 82 % à 329 MHz après (elle peut monter à 818 MHz).
    En roulant dans le passage : 61 images/s. Attention : deux exports Android lancés en même temps se mélangent, les faire l'un après l'autre.
86. **Passage refait dans Blender** (`outils/blender/creer_passage.py`) en deux modèles : `maison_a_passage.glb` (mur, volets, portes,
    dalle, bancs, tuyaux) et `passage.glb` (muret, abri, table, poteaux à linge, mur du fond). Places et tailles viennent toujours de
    `lieu.json` : la conduite ne change pas. Les battants ouverts ne sont que du dessin, ils n'arrêtent pas la moto. Ils sont plus courts
    que dans la vidéo, pour rester au-dessus de la marche. Le sol rouge a sa propre image, rose et usée.
    Sur le PC, dans le passage (3 mesures, PC occupé, donc peu précises) : 43 à 122 images/s avant, 98 à 138 après.
    245 000 triangles affichés au lieu de 205 000.
87. **Passage mesuré sur le S22**, moto arrêtée au départ, face au passage : 62 images/s avant et après, en Normal et en mode 2, 62 le soir
    (après seulement), aucune image perdue. Puce graphique en Normal : 70 % avant, 78 % après, à la même vitesse de 285 MHz
    (elle peut monter à 818 MHz). En roulant : 60 images/s, puce à 72 % en moyenne.
88. **Boîte de pièces communes** (`outils/blender/pieces.py`) et **guide du décor** (`docs/GUIDE_DECOR.md`), demandés par Michel : réutiliser
    au lieu de refabriquer, et ne pas répéter les erreurs sur la route de 1 km. Les anciens modèles reconstruits avec ces pièces
    sont restés identiques.
89. **Grande maison refaite** (`outils/blender/creer_maison_a.py` → `maison_a.glb`) presque entièrement avec ces pièces. Le mur vert
    « Garage, côté » coupait le porche en deux et n'est pas dans la vidéo : raccourci de 4,4 m à 1,5 m. La balustrade est allongée de
    29 cm au nord, pour que sa boule ne soit plus cachée dans le pilier.
    Sur le PC, face à la maison (3 mesures alternées) : 55 à 68 images/s avant, 42 à 47 après, 219 000 triangles au lieu de 185 000.
    Mesure peu sûre : PC occupé, la même image prend de 12 à 25 ms selon le moment.
90. **Images d'ombre compressées**, avec mipmaps, pour tous les modèles : environ 0,7 Mo de mémoire au lieu de 4 chacune. Comparées
    sur 12 vues : aucune différence visible.
91. **Grande maison mesurée sur le S22.** À l'arrêt face à la maison : 62 images/s avant et après, en Normal et en mode 2, 62 le soir
    (après seulement), aucune image perdue. Puce graphique en Normal : 81 % à 319 MHz avant, 80 % à 350 MHz après (maximum 818 MHz).
    En roulant dans le passage, les deux versions en alternance, 3 fois chacune : 60,1 en moyenne avant, 60,0 après.
    Une première mesure, seule, donnait 58,9.
92. **Fin de la cour dans Blender : garage, portail, murs et niches.** Deux modèles, `garage.glb` (9 900 triangles) et `murs_cour.glb`
    (11 700), faits surtout avec `pieces.py`. Deux pièces nouvelles : `planches` et `pointes`. Plan corrigé d'après la vidéo : le toit des
    niches est tourné (porte côté sud) et la petite porte du portail est plus haute (1,80 au lieu de 1,45 avant l'échelle).
93. **Sol de la cour** : béton bleuté et sableux par endroits, fissures plus marquées, plaques parties, trait blanc devant la petite porte.
    Presque tout est dans les images qui existaient déjà : une seule tache de plus à dessiner.
94. **Fin de la cour mesurée sur le S22.** À l'arrêt face au garage et au portail : 62 images/s avant et après, en Normal, en mode 2 et le
    soir, aucune image perdue. La puce graphique travaille un peu plus : 85 % avant, 92 % après, à 285 MHz (maximum 818 MHz).
    En roulant dans le passage, 3 fois chaque version en alternance : 58,7 en moyenne avant, 58,9 après. C'est un peu moins que les 60 du
    test précédent, pour les deux versions. Téléphone plus chaud (37 à 39 °C) : cause possible, pas vérifiée.
95. **Un frein de chaque côté** (demande de Michel), comme sur le vrai guidon : FREIN AR. en haut à gauche, FREIN AV. en haut à droite.
    Plus de touche qui serre les deux : il faut appuyer sur les deux en même temps. Au clavier : S, flèche bas ou X pour l'arrière, Espace ou
    N pour l'avant. Même pour un gaucher, l'arrière reste à gauche. Une ancienne touche FREIN déjà placée devient le frein du même côté.
    Tant que le frein avant n'est pas déplacé à la main, il reste en face du frein arrière, comme dans un miroir.
96. **Garage avant la route de 1 km** (choix de Michel). Une amélioration remplace une pièce précise et change les réglages de la conduite
    (force, poids, freins...), jamais la vitesse directement. Piston de 63 mm : 170 cm³, de 86 à 90 km/h, 0 à 60 de 6,4 à 5,5 s.
97. **Banc d'essai** : le vrai scooter du jeu roule sur place, avec la même conduite que sur la route. Les barres « avant et après » font le
    même calcul d'un coup : les chiffres sont donc identiques. On peut essayer une pièce fermée, mais pas la monter.
98. **La cour reste limitée à 22 km/h**, même avec un piston de 63 : seuls le départ, le poids et les freins y changent.
99. **Les pièces s'ouvrent avec les kilomètres roulés**, sans argent. Seuls les kilomètres en balade comptent, pas ceux du banc.
100. **Écran du garage** d'après une capture choisie par Michel (jeu de moto) : scooter en grand, nom de la pièce à gauche, performances et
    fiche technique à droite, familles et cartes en bas. Seule la disposition est reprise : ni image, ni marque, ni argent. Les dessins des
    cartes sont faits par le code (`dessins_pieces.gd`). Pendant un essai, les cartes laissent la place au compteur.
101. **Garage mesuré sur le S22**, tous les effets allumés : 62 images/s à l'arrêt, 58 pendant un essai plein gaz, aucune image perdue.
    Balade en mode Normal, 3 fois chaque version en alternance : 59,8 en moyenne avant, 59,8 après.
102. **Au banc, le gaz est tenu par le joueur** (demande de Michel), avec la même touche GAZ qu'en balade, à la place choisie dans les options.
    Sans appui : ralenti. Le chronomètre 0 à 60 part quand la roue part, et repart à zéro après chaque arrêt complet. Les barres
    « avant et après » restent calculées plein gaz.
103. **Atelier mécanique avant la peinture** : 6 lots, un à la fois. Examen et plan du lot 1 dans `ATELIER.md`.
104. **Pas d'argent dans le jeu** pour le moment (choix de Michel) : les pièces s'ouvrent avec les kilomètres.
105. **Courbe de couple estimée** (`courbe_moteur.gd`) : 10,8 N·m à 6500 tours, lu sur un seul site, avec la forme d'un petit moteur
    4 temps ordinaire. Elle donne 10,9 ch au plus ; le même site annonce 14 ch, donc à vérifier. Le scooter d'origine roule comme avant
    (86 km/h, 0 à 60 en 6,4 s) : la conduite n'utilise que ce qu'une pièce **change** à la courbe, en bas (départ) ou en haut (vitesse).
    Aucune pièce ne le fait encore : ce sera le travail des échappements (étape 1B).
106. **Mesures en direct au banc** : couple, puissance, accélération, consommation, température, état du moteur. Toutes estimées.
    « Trop chaud » est seulement un message : la chaleur n'abîme encore rien.
107. **Le premier son du jeu, calculé, servira aux gros calibres** (idée de Michel). Recette remise dans `outils/creer_son_gros_calibre.py`,
    aux mêmes régimes que le vrai son du G6. Il entrera dans le jeu à l'étape 1C, avec les échappements en 3D.
108. **Catalogue d'échappements** : 3 modèles de marques inventées, plus l'origine. Un échappement choisi s'écrit en un seul mot
    (`pot:modèle:calibre:tuyau:matière:chicane`) : il se range avec les autres pièces, et le reste du garage n'a pas changé.
    Ajouter un modèle = une ligne dans `outils/creer_pieces.py`, l'écran le montre tout seul.
109. **Effet du calibre, valeur de jeu** : le bon calibre est 26 mm pour 149 cm³ (estimé) et grandit avec la racine de la cylindrée.
    Plus gros : on perd en bas, on gagne en haut, puis de moins en moins. Le 35 mm demande le piston de 63.
110. **Le « Pot sport » est devenu le « Rond long »** de Vorona Sport. Un scooter qui l'avait le garde, avec le nouveau nom.
111. **Trois montages gardés** dans la famille « Montages ». Remplacer un montage demande un deuxième appui. « Revenir à l'origine » enlève
    toutes les pièces, mais ne touche pas aux montages gardés.
112. **Les échappements ont leur propre fichier 3D** (`echappements.glb`). Le modèle du scooter n'a pas changé : son pot est caché et remplacé.
    Les cotes viennent de `pieces.json`, donc la 3D et la fiche disent la même chose. Les couleurs des matières sont données par le jeu.
113. **Le pot regardé flotte à côté du scooter**, et la caméra passe du côté droit. « Monter » ou « Essayer » démonte d'abord l'ancien.
114. **Le son mélange le vrai G6 et le son calculé des gros calibres** : 0 % avec le pot d'origine, 100 % avec le plus gros tuyau sans chicane.
    Les explosions des huit boucles sont calées ensemble, sinon elles se gomment. Les parts sont estimées.
115. **Bruit des pots limité à 3,5 dB de plus** dans les haut-parleurs, même si la fiche annonce plus : au-delà, le son grésille.
116. **Mode test** (demande de Michel) : toutes les pièces sont ouvertes et gratuites (`MODE_TEST` dans `ameliorations.gd`). Les kilomètres
    demandés restent écrits dans `pieces.json` pour plus tard. Une pièce impossible à monter reste grisée, avec la raison.
117. **Chaque pièce compte ses kilomètres**, montée ou en test, seulement en roulant (pas au banc). Un échappement garde les siens quand on
    change ses options. Pas d'usure. « Fiabilité réduite » est seulement écrit sur la fiche.
118. **BOULE : un clic pour se baisser, un autre pour se relever.** Il se relève pendant le freinage, puis se rebaisse. À l'arrêt complet, la touche s'éteint.
119. **« Essayer » part rouler dans la cour** avec le montage, sans le monter pour de bon. Le banc reste, sur le bouton « Banc d'essai ».
    L'essai finit au retour au garage ou au menu.
120. **Fenêtre « Mon matériel »**, la même au garage, au banc et en roulant : ce qui est monté (vert) et ce qui est en test (rose).
121. **Le limiteur n'est pas dans le variateur.** Sur ce genre de moteur, c'est le boîtier électronique qui coupe quand le moteur tourne trop vite ;
    le variateur et les galets changent le rapport. Rien trouvé sur le vrai G6 : son limiteur reste inconnu. La pièce « Sans limiteur »
    donne 6 % de vitesse en plus (valeur de jeu) et enlève aussi la petite limite de 22 km/h de la cour, qui est un choix du jeu.
122. **Piste d'essai droite et plate** (menu COURSE) : 500 ou 300 m, puis 100 m pour freiner et un petit mur au bout. Goudron de 7 m. Elle est
    inventée d'après les mesures demandées par Michel. Ce n'est pas le relevé d'une vraie route, et aucun point GPS n'a servi.
123. **La course réutilise la balade** (`course.gd` hérite de `balade.gd`) : même scooter, mêmes touches, même matériel. Seuls le lieu, la caméra et
    les reflets changent. Sur la piste, le scooter a sa vraie vitesse, sans la limite de la cour.
124. **« Essayer » part maintenant sur la piste.** La cour reste dans BALADE. (Remplace le lieu de la décision 119.)
125. **Une route légère** : tout le goudron et ses lignes sont un seul dessin. Deux petites images (goudron, terre) se répètent. Le numéro d'une
    borne disparaît à 180 m. Une seule photo de reflets pour toute la piste.
126. **Le temps part quand le scooter bouge**, pas au feu vert. La réaction du pilote est comptée à part. Avancer de plus de 10 cm au rouge
    est un faux départ : le scooter revient tout seul à la ligne.
127. **L'origine est calculée** avec la même physique que le jeu (`ChronoCourse.calculer`) : gaz à fond, pilote assis, tout droit. Un essai vérifie
    qu'une vraie course avec le scooter d'origine donne le même temps. Le freinage est comparé en partant de la même vitesse.
128. **Frein arrière serré à l'arrêt : la roue reste bloquée**, même plein gaz. On peut donc donner du gaz au rouge, puis lâcher le frein au vert.
129. **Paysage de la piste inventé**, avec l'ambiance de la capture de Michel : herbe sèche, eucalyptus, village en brique à droite, grand dôme de
    granite. La capture n'est ni dans le jeu ni sur GitHub. Ce n'est pas un vrai lieu, et aucun point GPS n'a servi.
130. **Peu de modèles, beaucoup de copies** (MultiMesh) : 4 plantes, 2 maisons, 1 montagne, 1 rang de collines. L'herbe s'arrête à 72 m et
    rapetisse avant. Les arbres deviennent des images plates vers 105 m. Pas d'ombre calculée : une tache sombre sous chaque arbre.
131. **Les maisons arrêtent la moto, pas les arbres ni les buissons.**
132. **Vraie route : 5 km de RN7**, d'Ampopoka vers Ambalakely. Tracé d'OpenStreetMap (1 m d'écart au plus, coins arrondis), hauteurs du
    Copernicus DEM lissées. Le jeu reçoit des mètres : ni latitude ni longitude. Largeur de 7 m et ponts droits : estimés, acceptés par Michel.
133. **La route et le sol sont coupés en morceaux** de 240 m et 250 m. On crée ceux à moins de 1 000 m, on enlève ceux à plus de 1 250 m.
    Le calcul se fait à côté du jeu. L'horizon (vraies montagnes, une mesure tous les 125 m) est un seul dessin.
134. **La moto suit le sol** grâce à une fonction donnée par le lieu (`hauteur_du_sol`). Sans fonction, tout est plat : la cour et la piste ne
    changent pas. En montée le poids retient, en descente il pousse. À l'arrêt en montée, le pilote pose les pieds.
135. **BALADE et COURSE ouvrent le choix de la carte** : petit dessin vu du ciel, longueur, et profil pour la RN7.
136. **Décor de la RN7 placé par OpenStreetMap** : 900 bâtiments avec leur vraie longueur, largeur et direction, bois, rizières, cultures, rivières
    et petites routes. Estimés : sorte, hauteur et couleur des maisons, place de chaque arbre, buissons du bord, herbe. C'est écrit à l'écran.
137. **Les photos de paysage de Michel ne viennent pas de la RN7** : elles donnent seulement des couleurs (murs clairs, terre rouge). Aucune n'est
    placée, copiée dans le jeu ni envoyée sur GitHub.
138. **Le décor voyage avec le morceau de sol qui le porte.** Vrais arbres jusqu'à 90 m, images plates ensuite. Rizières, bois et villages sont des
    couleurs du sol : aucun dessin en plus. Les maisons arrêtent la moto, pas les arbres.
139. **On mesure avant de changer la conduite** : l'option « Mesures » montre l'adhérence demandée et écrit un CSV. Éteinte par défaut, elle ne change
    rien au scooter. Le tableau « avant » est dans `CONDUITE.md`.
140. (remplacée en partie par la 223) **120 calculs par seconde seulement en test** : bien plus régulier sur le PC, mais à mesurer sur le S22 avant de l'adopter.
141. **RN7 à 6 m de large au lieu de 7** (choix de Michel, remplace la largeur de la décision sur la vraie route). Une voie fait 3 m ; tout le dessin
    suit la largeur. Reste « estimée » : le document n'est pas vérifié.
142. **La vitesse se voit et s'entend sans toucher à la conduite** : image qui s'ouvre, caméra plus proche, vibration réglable, vent et pneus.
    Rien ne change à la vitesse de la cour. Pas de flou.
143. **Bornes et poteaux estimés au bord de la RN7** : ils servent de repères de vitesse, et sont compris dans « décor estimé ».
144. **Le gaz donne une force, pas une vitesse** (étape 2 de la conduite). La vitesse vient de la puissance, de l'air, des pneus et de la pente.
    `vitesse_max` devient la coupure du moteur. La cour garde l'ancienne règle : elle est trop petite. (Remplace la vitesse cible.)
145. **8,3 kW à la roue et moins de frottement**, estimés pour atteindre 0-80 en 9 à 11 s et 105 à 112 km/h. Une pièce qui donne « +5 % de vitesse »
    donne de la force à haut régime, car l'air freine de plus en plus fort.
146. **Vibration forte et caméra normale au départ**, choisies par Michel.
147. **Une seule adhérence pour freiner et tourner** (étape 3). Au-delà : le scooter élargit, glisse, puis tombe si on insiste. Pas dans la cour.
148. **Deux niveaux**, Réaliste au départ car Michel trouvait la conduite trop facile. Débutant : glisse sans chute.
149. **Le volant règle la part du virage possible**, pas l'angle du guidon : plus précis à grande vitesse.
150. **La caméra avance au freinage**, à la demande de Michel. Rien dans la conduite n'en dépend.
151. **La béquille touche à 46°, pas à 36-38°** : Michel ne l'a jamais vue frotter sur le goudron. Les pneus glissent bien avant. (Remplace le ticket.)
152. **La caméra recule à l'accélération**, et **3 chutes en 3 minutes proposent le niveau Débutant** : demandés par Michel. Réaliste reste au départ.
153. **Deux freins séparés** (étape 4) : le poids passe sur l'avant, une roue peut se bloquer. À l'avant on tombe vite, à l'arrière on dérape.
    Sur le sec et tout droit, l'avant ne bloque pas : avec un bouton, on ne peut pas doser aussi bien qu'avec un vrai levier.
154. **ABS** : toujours mis en Débutant, au choix en Réaliste et éteint au départ. Celui du vrai G6 est inconnu.
155. **La moto a du poids quand elle penche** (étape 5A) : 0,5 s à 40 km/h, 0,9 s à 105. Le contre-braquage vient du calcul, le joueur
    tourne toujours du côté où il veut aller. Le pilote automatique regarde 0,9 s devant lui sur la route.
156. **Les bosses allègent les pneus** (étape 5B), et un pneu allégé met du temps à raccrocher : sans ce retard, elles ne changeaient rien.
    Mêmes bosses pour la conduite et l'image. Pas de trou placé à un endroit précis : on ne sait pas où ils sont.
157. **Un choc se juge sur la vitesse vers l'obstacle** (étape C1) : 15 km/h fait tomber, 30 éjecte. Débutant : chute seulement à partir de 30.
    Un frôlement longe le mur au lieu d'arrêter la moto. La cour (22 km/h au plus) ne fait jamais tomber.
158. **Le corps du pilote est construit au moment de la chute** (étape C2), avec les os physiques de Godot, sans addon. Il coûte zéro le reste du temps.
    Jolt fait plus de calculs par articulation (40 et 12, dans project.godot) : avec les réglages de base, les bras se tordaient.
159. **Un sol plat suit le corps** au lieu d'un sol solide sur 5 km : plus léger, et rien à charger.
160. **Le scooter tombé est un autre objet** (étape C3A) : la conduite garde sa physique maison, et Jolt ne sert que pendant la chute.
    La moto le suit à plat sans tourner, donc la caméra reste calme.
161. **Seul le tronc du pilote touche le scooter.** Avec tout le corps, 6 chutes sur 70 tordaient un membre ; avec le tronc seul, 4.
162. **Le petit écran du scooter est en quatre feuilles** (fond, tours, vitesse, reste). Tout redessiner à chaque km/h bloquait le téléphone un instant.
    Pour chercher une lenteur : rester au même endroit, et couper une chose à la fois. Comparer deux endroits différents trompe.
163. **Un choc s'entend à la vitesse perdue d'un coup** (étape C3B), pas au signal `choc` : un scooter qui retombe ou tape deux fois fait deux bruits.
164. **Après une chute, la caméra suit le pilote, pas le scooter** (étape C4), et ne tourne que si le scooter le cache.
    Monter la caméra ne suffisait pas : contre un mur, le scooter est juste entre elle et lui.
165. **C'est le joueur qui choisit quand se relever.** Sans réponse, on se relève seul, pour ne jamais rester bloqué.
166. **La caméra bouge avec des ressorts calculés exactement**, pas avec un lissage : elle peut dépasser, et le résultat ne dépend pas des images/s.
    Ses réglages sont dans un seul fichier, et le joueur peut réduire ou couper le mouvement (mal au cœur).
167. **La caméra est proche par défaut.** Le pilote prend plus de place à l'image et la route défile plus vite. Normale et Loin restent au choix.
168. **Le corps du pilote suit les forces, pas les touches** : une roue bloquée ou un frein seul le poussent moins qu'un vrai gros freinage.
169. **En vue libre, on conduit encore.** Un doigt qui tourne la caméra n'appuie jamais sur une touche en passant dessus.
170. **RN7 : 7 m dans les villages, 6 m ailleurs** (choix de Michel, complète la 141). Villages : km 0 à 0,7, km 3,4 à 3,6, km 4,1 à 4,4. La route
    s'élargit sur 40 m ; les ponts restent à 6 m. Estimé. Les largeurs sont dans `route_rn7.json`, écrites par `preparer_route.py`. Essai : `largeur.gd`.
171. **Un seul menu Réglages, en cinq onglets** (Caméra, Conduite, Commandes, Graphismes, Son) à la place des trois pages d'options. Une ligne par réglage,
    son explication à droite. Pendant une balade, le jeu se voit derrière : assombri, pas flouté, car un flou coûterait des images par seconde.
172. **« Réinitialiser » demande deux appuis** et ne touche que l'onglet ouvert. « Commandes » remet aussi les boutons déplacés à leur place.
173. **Fluide, Équilibré, Beau** sont les anciens « Tout éteint », « Normal » et « Tout allumé » : les choix déjà gardés restent bons.
174. **Angle de vue** : 8° de plus ou de moins que l'angle du lieu, au bout du curseur. Au milieu, rien ne change. Vue de derrière et vue guidon.
175. **Sensibilité du volant à l'écran** : elle change le début du geste, pas la fin. À fond, le scooter tourne pareil en Douce et en Vive, pour pouvoir
    toujours éviter un mur. Le même réglage sert au gyroscope.
176. **Trois voies de son** (Moteur, Vent, Chocs) dans `default_bus_layout.tres`. Pneus, freins, klaxon et clignotants suivent le volume général. Le jeu est muet
    en pause : le menu joue donc un petit bout du son quand on lâche son curseur.
177. **Herbe : Non, Peu (4 touffes sur 10), Normale.** On cache une partie des touffes déjà placées : rien à recalculer. « Fluide » met Peu.
178. **Un rétroviseur casse** s'il tape lui-même à plus de 3 m/s, si le scooter perd plus de 10 m/s d'un coup, ou si le guidon racle le sol à plus de 40 km/h.
    Ces forces sont estimées. Cassé, il ne compte plus dans les chocs.
179. **Les dégâts restent toute la balade**, et le scooter est neuf à la suivante. Ils ne changent pas la conduite.
180. **Les éclats sont un seul dessin** (64 au plus, les plus vieux resservent), calculés sans Jolt. Le carénage garde sa forme.
181. **Les rayures sont des bandes fines collées sur les pièces**, pas une image sur tout le scooter : 48 au plus, environ 400 triangles et 3 dessins. On lance un
    rayon du sol (ou du mur) vers le scooter, et seule une pièce à moins de 11 cm est rayée. Elles partent à la balade suivante.
182. **Toute nouvelle matière qui apparaît en roulant est dessinée une fois au chargement** (`_preparer` dans `casse_scooter.gd`). Sinon le téléphone se bloque ; le PC ne le montre pas.
183. **Tête du G6 refaite en 4 pièces** (ticket moto, étape 1) : `TeteAvant` (coque rouge), `TeteArriere` (coque noire, compteur), `Phare` (intérieur), `VerrePhare`.
    Elles sont sous `Direction` et tournent avec le guidon. 13 points calculés en 3D sur 3 photos de Michel ; profil et intérieur du phare d'après des photos d'autres G6.
184. **La tête, le guidon et les rétroviseurs descendent de 4,5 cm** (`BAISSE` dans `creer_moto.py`). Les 3 photos calées disent la même chose, et la tête touche presque le nez.
    Le haut du compteur est à 1,065 m, le manuel donne 1,115 m de hauteur totale : les photos décident. Le pilote se penche de 3° de plus pour garder les mains sur les poignées.
185. **Nez du G6 refait en 7 pièces** (ticket moto, étape 2) : `FaceAvant`, `Ecusson`, `OptiqueGauche`, `OptiqueDroite`, `AileGauche`, `AileDroite`, `Tablier` (l'intérieur noir et le côté jambes).
    Points calculés en 3D sur les photos 130, 437 et 442. L'emblème G6 est redessiné d'après la photo 437. Le scooter a 69 000 triangles, moins qu'avant le ticket (69 750), mais plus de morceaux à dessiner : images/s à mesurer sur le S22.
186. **Arrière du G6 refait en 6 pièces** (ticket moto, étape 3) : `FlancGauche`, `FlancDroit`, `Aileron`, `FeuArriere`, `BlocFume`, `Bavette`. Points calculés sur les photos 146, 157, 358 et 407.
    L'aileron suit la photo de Michel, pas celle des pièces démontées : c'est un autre modèle. `Carenages` ne garde que le centre noir et le plancher.
187. **Chaque pièce du nez et de l'arrière a son point d'attache** (`ATTACHES` dans `creer_moto.py`), prêt pour la casse. Les vraies vis ne sont pas mesurées : places estimées.
188. **Rétroviseurs, selle et leviers refaits d'après les photos** (ticket moto, étape 4). Rétroviseurs environ 10 cm plus hauts et plus grands qu'avant : la place des chocs (`RETROS`) suit.
    `LevierGauche`, `LevierDroit` et `Plancher` deviennent des pièces à part. L'autocollant « 150 » est redessiné, pas copié.
189. **Une fiche par moto** (ticket moto, étape 5) : `jeu/moto/fiches/g6.tres`. Cotes, conduite, courbe du moteur, son, place du pilote, formes de la chute et liste des 40 pièces (attache, coup qui la détache, poids, se raye, lampe).
    `moto_choisie.gd` est le seul code qui nomme la moto. Aucune valeur n'a changé : la conduite donne les mêmes chiffres qu'avant. L'essai `fiche.gd` compare la fiche au fichier 3D.
190. **Pas encore dans la fiche** : le dessin du compteur, le son des gros calibres et la liste des pièces du garage (`pieces.json`). On les y mettra avec la deuxième moto.
191. **Casse pièce par pièce** (ticket moto, étape 6). Un choc touche les pièces proches de l'obstacle ; celles qui dépassent leur limite (`seuil` dans la fiche) partent, une pour 5 m/s de choc.
    Certaines en emportent d'autres (`porte`) : la face avant part avec l'écusson. 8 débris au plus, rétroviseurs compris. Visuel seulement : la conduite ne change pas.
192. **Ne partent jamais** : selle, plancher, tablier, arrière du guidon (il porte le compteur) et phare. Sans eux, le pilote flotterait ou on ne verrait plus la vitesse. Dessous, tout est fermé : pas de trou.
193. **« Réparer le scooter »** est dans le menu pause, seulement si le scooter est abîmé. Il remet les pièces, enlève rayures et débris. Par terre, il relève aussi.
194. **Pièces regroupées tant que rien n'est cassé.** Avec 40 pièces séparées, la glissade tombait de 58 à 50 images/s sur S22. Blender fait maintenant aussi de gros morceaux (`Lot…` dans le fichier 3D) ; `lots_pieces.gd` montre les lots, et les vraies pièces seulement là où ça casse.
    Regrouper pendant le jeu a été essayé : Godot perd alors les versions simplifiées des pièces, et dessine 90 000 triangles de plus. Le fichier 3D passe de 2,1 à 5,2 Mo.
    Mesuré sur S22, avant le ticket puis après : route 59 et 59, chocs contre un mur 59 et 59, glissade 58 et 57 images/s.
195. **Chercher où rayer est étalé** : 3 essais par image au lieu de 12 d'un coup, et les pièces trop loin du sol sont ignorées tout de suite.
196. **Le pilote se relève par calcul** (`jeu/moto/pilote/se_relever.gd`). Cinq poses écrites à la main pour « sur le ventre », cinq pour « sur le dos ». Il part de sa vraie pose couchée, et ses mains et ses pieds restent posés au sol. Pas de fichier d'animation à télécharger. Gestes estimés.
    Emmêlé avec le scooter, il s'en écarte d'abord de 70 cm au plus. Essayé sur 24 chocs contre un mur : il se lève 22 fois. Les autres fois il n'a pas la place, et il revient tout de suite sur la route.
197. **RELEVER puis PASSER.** Un premier appui le fait se relever, dès qu'il ne glisse plus. Un deuxième passe l'animation.
198. **Ralenti seulement quand il est éjecté** : 35 % de la vitesse, 1,5 vraie seconde. Godot fait autant de calculs par vraie seconde, mais plus courts : l'image ne saccade pas. Réglage « Ralenti des chutes », Oui par défaut. Les sons gardent leur vitesse normale.
199. **Le sol a un nom, pas seulement une adhérence** (`Sol`, `jeu/moto/physique/sol.gd`). Le lieu dit quel sol il y a (`sol_du_lieu`), et la physique lit son tableau. Ajouter un sol = une ligne. Entre deux sols, tout change peu à peu.
200. **La RN7 suit le sol dessiné.** Mêmes données que l'image, donc ce qu'on voit est ce qu'on sent. Cultures et villages comptent comme de la terre : choix simple, estimé.
201. **Sur un sol mou, la roue patine** : la poussée s'arrête à 95 % de l'adhérence. Sans ça, plein gaz tout droit dans le sable faisait tomber.
202. **Se relever sur la piste** : sans hauteur de sol, le calcul plantait et le pilote revenait tout de suite sur le scooter. Un lieu plat vaut maintenant 0 m.
203. **Bruits des sols par calcul** (`outils/creer_sons.py`, `sol_*.wav`), sans téléchargement. Seuls les bruits qu'on entend tournent. Un vrai enregistrement pourra remplacer chaque fichier.
204. **La poussière suit le nom du sol**, plus des zones dessinées : celles-ci ne servent plus qu'à la cour. En roulant, le nuage est tiré à 80 % de la vitesse du scooter, sinon il passe sous la caméra sans qu'on le voie.
205. **Les os du pilote ne s'étirent plus à l'image** (`os_dessines.gd`). À 105 km/h, un bras tourne trop vite pour le calcul et l'articulation s'ouvrait jusqu'à 8 cm. Limiter la rotation ou l'amortir n'aide pas (essayé sur 27 chutes chacun).
    Maintenant l'image garde la longueur de chaque os et prend seulement les angles du calcul. La chute elle-même ne change pas.
206. **Chrono de la RN7** : bouton CHRONO à l'arrêt, au km 0. Pas de feu : le temps part quand le scooter roule. Un temps à chaque kilomètre, avec l'écart au record. Sans ce bouton, la balade ne change pas.
207. **Le temps continue pendant une chute**, et s'arrête en pause. Pendant le ralenti, il compte le temps du jeu. PASSER fait donc gagner quelques secondes : choix simple, à revoir si c'est trop facile.
208. **Un record par niveau** (`records_rn7` dans les réglages), avec les pièces du scooter ce jour-là. Si l'aide Débutant a servi, même un instant, le temps compte pour Débutant.
209. **Raccourci** : avancer de plus de 60 m d'un coup sur la route annule le chrono. La route fait 5 001 m : le kilomètre 5 va jusqu'à l'arrivée.
210. **Nouvel affichage** : un cadran rond à côté du gaz (vitesse, tours du moteur, feux, sens de marche). Il cherche seul une place où il ne cache aucune touche, aussi pour un gaucher et avec les grands boutons.
211. **Deux cartes** : toute la route en balade, carte ronde qui tourne pendant le chrono. Sur la piste, droite, une simple barre. Dans la cour, pas de carte. Réglages : Carte (Auto, Complète, Ronde, Non) et Images par seconde.
212. **La carte ronde est calculée par la carte graphique** : la route est envoyée une fois, puis le jeu donne seulement la place et la direction du scooter. Sur PC, son coût ne se mesure pas.
213. **Dessins à nous** : le style s'inspire des jeux de course, mais aucune image, police ou marque n'est reprise.
214. **Touches en icônes rondes** (`icones_touches.gd`), dessinées par le code. Le gaz ne change pas. Partie faite de la route : rose, comme le menu.
215. **Places par défaut** : à gauche la direction ; à droite le gaz, et à côté, de haut en bas : frein avant, frein arrière, marche arrière (ordre de Michel). Ce qui sert parfois est plus haut. Les places choisies avant ce changement sont oubliées une fois, car elles tombaient sur les freins. Les tailles restent.
216. **Un seul bouton pour les feux** : éteint, code, plein phare. À l'arrière, la lampe s'allume seulement au freinage, même le soir : plus simple que le vrai scooter.
217. **Après une chute, le moteur repart tout seul.** Si la touche du moteur est cachée, il démarre seul aussi.
218. **Transparence et touches cachées** dans les réglages. Le gaz et la pause restent toujours. En mode gyroscope, le volant disparaît.
219. **Main droite** : le poignet suivait le gaz sans douceur, et sautait de 3° par image quand le doigt tremblait. Il suit maintenant en douceur (0,1°). Image seulement : la conduite ne change pas.
220. **Images/s sur S22** (écran à 60 Hz, RN7 à 58 km/h, modes Beau et Équilibré) : 59 à 60 avant le nouvel affichage, 57 à 60 après. Une première mesure donnait 41 ; elle n'est pas revenue, cause inconnue (téléphone chaud ?).
221. **On ne se relève jamais dans le mur du bout** (RN7) : `bouts` dans `balade.gd` donne le nombre de points de route interdits à chaque bout.
222. **Les essais ont un nombre de vérifications attendu** dans `lancer.sh` : un essai qui s'arrête en route ne passe plus pour bon.
223. **Le dessin de la moto glisse entre deux calculs** (interpolation physique de Godot, toujours allumée, 60 calculs par seconde). La scène est
     réglée sur « non » et seule la moto sur « oui » : la caméra et les roues se placent déjà à chaque image. Coût : 16 ms de retard à l'écran.
224. **Guidon, penché et position baissée : `EntreDeux`** (`moto/physique/entre_deux.gd`) fait la même chose pour un simple nombre.
225. **Après `placer()`, lire `moto.pose_dessinee()`** et pas la fonction de Godot : dans la même image, Godot donne encore l'ancienne place.
226. **Les chutes glissent aussi entre deux calculs.** Le scooter par terre et les pièces cassées : par Godot. Le pilote : `OsDessines`
     (`moto/pilote/os_dessines.gd`, avant `longueur_os.gd`), car Godot ne le fait pas pour les os. Jolt fait les mêmes calculs (40 et 12).
227. **`swappy_mode` reste à 0** (confirme la 62) : sur S22 à 120 Hz, les modes 1 et 2 bloquent le jeu à 60 images/s ou moins. Mesures : `OPTIMISATION.md`.
228. **`balade.gd` est découpé en 5 fichiers** (703 lignes, puis moins de 370). Chaque morceau reçoit le mode (`_jeu`) et l'appelle directement :
     plus court que des signaux partout, car un morceau ne sert à rien sans son mode. La piste et la RN7 remplacent toujours
     `placer_au_depart`, `relever`, `appliquer_ecran` et `fenetre_ouverte`, restés dans `balade.gd`.
229. **Détails et résolution sont deux réglages séparés** (remplace la 173) : Détails Base, Moyen, Élevé, Ultra ; Résolution Basse (70 %),
     Moyenne (85 %), Élevée (100 %) ; et Images/s max 60 ou 120. L'ancien choix est repris une fois : Fluide = Base et Basse, Équilibré = Élevé,
     Beau = Ultra. Ce qui se voit va dans un niveau, on ne le supprime pas.
230. **Les feuilles et les images plates des arbres sont dessinées après le reste** : 11 à 16 % de travail en moins pour la puce du S22, même image.
     Toute nouvelle matière avec `ALPHA_SCISSOR` doit faire pareil.
231. **Scooter et pilote plus simples en Base et Moyen** (`MODELE_SIMPLE`, 0,15) : 5 à 6 % de travail en moins sur S22. Élevé, Ultra et le garage gardent
     toutes les formes. Pas de deuxième modèle Blender : Godot fait déjà les versions simples.
232. **Ombres à bord dur en Moyen**, douces en Élevé et Ultra : 8 à 9 % de travail en moins sur S22. Le coût des ombres vient du bord doux calculé
     partout sur le sol, pas du modèle qui fait l'ombre.
233. **Les touches qui ne bougent pas sont une seule image** (`image_touches.gd`) : environ 2,6 % de travail en moins sur S22, même netteté.
     Une nouvelle touche ronde n'a rien à faire de spécial. Un nouvel état d'une touche doit être ajouté dans `_actualiser_image`.
234. **Le jeu ne baisse jamais un réglage tout seul** (choix de Michel) : si ça ralentit ou si le téléphone chauffe, une fenêtre demande
     « Oui » ou « Non ». Un seul Oui baisse la résolution et les détails d'un cran, ensemble. Moins de 55 images/s en moyenne sur 5 s, ou chaleur « moyenne » d'Android.
     Elle attend un moment calme (scooter droit, pas de frein, pas de chrono). Après un non, elle se tait jusqu'à la fin de la balade.
     Le choix est gardé ; le jeu ne remonte pas tout seul. Réglage « Avertir si ça ralentit », Oui par défaut.
235. **`FenetreQuestion`** sert aux fenêtres Oui / Non (chutes, ralentissement).
236. **Chaque lieu a sa lumière de jour** (`Ambiance.jour`) : midi dans la cour et sur la piste, après-midi sur la RN7 (soleil à 40°, calculé pour 15 h 30,
     le 29 décembre). Michel a choisi sur une planche de trois lumières. Couleurs estimées. Le soir est pareil partout.
237. **Sur la RN7, la photo des reflets se prend près du scooter.** Avant, elle se reprenait au départ, où le sol n'est plus chargé :
     l'arrière du scooter devenait jaune quand un réglage changeait loin du départ.
238. **Téléphone faible des essais : OPPO A53** (Adreno 610, 4 Go, 1600 x 720, 90 Hz). Base et Moyen sont réglés pour lui, Élevé et Ultra pour le S22.
239. **En Base, de jour, le sol et la route de la RN7 ont une lumière simple** (`ReglagesJoueur.lumiere_simple()`). Le soir, la lumière normale revient :
     sinon le phare n'éclairerait pas la route. Moyen, Élevé et Ultra ne changent pas.
240. **Résolution « Très basse » (50 %)**, pour les petits téléphones. Dans le code elle vaut -1 : les réglages déjà enregistrés gardent leur sens.
     La question « le jeu ralentit » peut la proposer.
241. **Ombres peintes sur la RN7** (`monde/route/ombres_peintes.gd`), à tous les niveaux : maisons, arbres, poteaux, bornes. Elles remplacent la tache ronde des arbres.
     Chaque point haut glisse dans le sens du soleil de 15 h 30 jusqu'au sol : l'ombre suit la pente et passe sur la route. Le soir, aucune.
     Elles ne montent pas sur les murs, ne passent pas sur le scooter, et deux ombres qui se croisent sont un peu trop sombres.
242. **Vraies ombres du décor en Ultra, sur la RN7** : arbres, maisons, poteaux et bornes, jusqu'à 70 m. De 56 à 70 m, l'ombre peinte (décision 241) prend le relais.
     Réglage « Ombres du décor » : allumé en Ultra, au choix sinon. Deux zones : la première (16 m) garde nette l'ombre du scooter.
     Les feuilles font de l'ombre mais n'en reçoivent pas. La cour et la piste gardent leur ombre courte.
243. **Route usée sur la RN7** (Élevé et Ultra) : plaques de réparation, fissures, goudron fendu en petits morceaux, grain plus fin et gris plus clair.
     Une couche posée sur la route : elle assombrit ce qui est dessous, donc les ombres et la lumière restent justes.
     De longs passages propres, puis des zones usées. Leur place est inventée (« estimé »), toujours la même. Le scooter ne les sent pas.
     Images faites par `outils/creer_textures_route.py`. Les photos ont servi de modèle, rien n'est copié.
244. **Bords cassés de la RN7** (Élevé et Ultra, réglage « Route usée ») : la terre rouge mange le goudron, avec une marche sombre, du gravier,
     des fissures et des petits morceaux d'asphalte en 3D. Presque intact partout, vraiment cassé dans les zones usées (« estimé »).
     La marche est dessinée : le scooter ne la sent pas. La rendre vraie toucherait aux chutes, donc à faire à part, dans la conduite.
245. **Terre du bord de la RN7** (Élevé et Ultra, réglage « Route usée ») : traces de pneus, petites pierres et relief. Dessinée : le scooter ne la sent pas.
246. **Plantes fournies sur la RN7** (Élevé et Ultra, `monde/route/plantes_route.gd`) : herbe haute avec des épis, arbustes, bananiers dans les trois villages.
     Par paquets, jamais dans une maison, sur un chemin ou sur un pont. Elles rapetissent de 55 à 80 m. Places et sortes : « estimé ».
     Pas de cocotier : Fianarantsoa est vers 1 200 m d'altitude. Palmiers ou ravinala : seulement avec une photo de cette route.
     Même réglage : les feuilles s'éclairent quand le soleil est derrière, et le cœur des arbres est plus sombre.
247. **Nuages en volume sur la RN7**, à tous les niveaux (`outils/creer_ciel.py`, `monde/ambiance/ciel_rn7.gdshader`) : calculés une fois, pour le soleil de 15 h 30.
     Ils ne bougent pas : le ciel serait recalculé à chaque image. Brume un peu plus forte au loin (0,00024). La cour et la piste gardent leur ciel.
