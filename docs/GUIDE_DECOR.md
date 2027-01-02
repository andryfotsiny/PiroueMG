# Guide du décor

À lire avant de construire un nouveau morceau : la fin de la cour, puis la route de 1 km.
Le but : **le même style partout, un jeu fluide, et ne pas refaire les mêmes erreurs.**

Les autres fichiers : `DECISIONS.md` dit pourquoi on a choisi, `DETAILS_A_AMELIORER.md` dit ce qui reste approximatif.
Ici, on garde seulement les règles à suivre. **Chaque nouvelle erreur corrigée s'ajoute dans ce fichier.**

## 1. Avant de fabriquer, regarder si la pièce existe

Dans `outils/blender/pieces.py` :

| Besoin | Pièce |
|---|---|
| Mur en crépi avec de vrais trous | `mur_perce` |
| Pilier, banc, marche, dalle | `bloc` |
| Dessus de muret en béton usé | `chaperon` |
| Porte ou volet, fermé ou ouvert | `battant`, `ouvert`, `cadre` |
| Fenêtre à petits carreaux, ou avec une grille | `carreaux`, `fenetre_a_grille` |
| Balcon ou balustrade | `garde_corps`, `balustres`, `boule` |
| Toit en tôle ondulée, bord de toit | `tole`, `elargir` |
| Tuyau du toit | `descente` |
| Éclats de peinture | `eclats` |
| Caisse, cabane ou clôture en planches | `planches` |
| Pointes de portail en fer de lance | `pointes` |

Dans `creer_facade.py` : `boite`, `poutre`, `tuyau`, `linteau`, `auvent` (petit toit à deux pentes).
Dans `creer_pignon.py` : `parabole`. Dans `creer_garage.py` : `vantail` (battant de portail en fer).

Une pièce presque pareille : on ajoute un réglage à celle qui existe, on ne la copie pas.

## 2. Garder le même style

- **Rien n'est fin comme du papier.** Portes, murs, tôles et planches ont une épaisseur, et les bords sont un peu arrondis.
- **Les joints sont sombres.** Blender calcule les creux une fois et les garde dans une image (`<nom>_ombre.png`).
- **Rien n'est parfaitement droit ni d'une seule couleur** : petites bosses, trait de peinture fait à la main, éclats.
- **Couleurs douces.** Le rouge et le violet paraissent plus vifs dans le jeu que dans Blender : toujours vérifier dans le jeu.
- Textures : reprendre celles de `outils/creer_textures.py`. En créer une seulement si aucune ne convient.
- Un 4 temps ne fume pas : presque pas de fumée.

## 3. Garder le jeu léger

Repère : 60 images/s sur le S22. Mesuré avec environ 220 000 à 245 000 triangles affichés : 62 à l'arrêt, 60 en roulant.

- Un modèle Blender = un seul objet, moins de 10 matières. Repère : 10 000 à 20 000 triangles par grand morceau.
- Un mur plat n'a pas besoin de petits carreaux : pas de 0,30 à 0,55 m.
- Détail fin loin des yeux (panneau à jour, carreaux) : une image avec du relief. Détail proche : une vraie forme.
- Image d'ombre : 1024 × 1024, **compressée avec mipmaps**. Elle prend 6 fois moins de mémoire, sans différence à l'œil.
  Dans le fichier `.import` : `compress/mode=2` et `mipmaps/generate=true`. Un test le vérifie.
- Ce qu'on ne voit jamais (arrière, dessus d'un toit) reste très simple.
- Pour la route : couper en morceaux, pour que Godot n'affiche pas ceux qui sont derrière la moto. Réutiliser le même
  modèle pour les objets répétés (poteaux, murets, arbres). Fait pour la piste (`paysage_3d.gd`, fonction `repeter`) : à mesurer sur le S22.

## 4. Erreurs déjà faites, à ne pas refaire

| Erreur | Règle |
|---|---|
| Ancienne tache restée en l'air après avoir ouvert une porte | Après un remplacement, chercher aussi les anciennes `coulures` et `taches` à cet endroit |
| Un mur du plan coupait le porche en deux | Comparer le plan à la vidéo **avant** de décorer, sous deux angles |
| Fente claire entre deux murs, ou au bord d'une porte | Faire dépasser une pièce de quelques cm sous l'autre |
| Pièce qui traverse une autre (dalle, boule dans un pilier) | Regarder chaque modèle de près, des deux côtés |
| Battant ouvert au milieu du chemin | Il n'arrête pas la moto : le garder près du mur ou au-dessus d'une marche |
| Moto trop grande, cour trop petite | Vérifier l'échelle avec un objet connu : le G6 (1,85 m de long) ou une porte |
| Mur vu par le bout, mince comme une feuille | Ajouter un retour de mur, noté « estimé » |
| Toit tourné du mauvais côté | Chercher dans la vidéo de quel côté est la porte, puis placer le faîte |
| Plaques du sol trop blanches | Sur le sol, les taches restent proches de la couleur du béton : regarder de loin aussi |
| Comparaison avec la moto placée ailleurs | Avant et après : même caméra, même place de la moto |
| Deux exports Android en même temps | Ils se mélangent : un seul à la fois |
| Deux gros calculs d'ombre Blender en même temps | Un seul à la fois. `--rapide` pour les essais |
| Images/s mesurées sur un PC occupé | Alterner avant et après, 3 fois. Le PC peut faire croire à une grosse baisse : le vrai résultat vient du S22 |
| Une seule mesure en roulant sur le S22 | Elle varie de 1 à 2 images/s : alterner les deux versions, 3 fois |
| Images neuves ajoutées sans « mipmaps » (petites copies pour le loin) | Le sol scintille au loin : mettre `mipmaps/generate=true` et `compress/mode=2` dans le `.import` |
| Un essai rate une fois sur quatre quand le PC est chargé | Fenêtres d'essai fermées au vrai clavier (`unfocusable`), et attentes qui comptent aussi les images |
| Collines toutes blanches au loin | La brume mange les couleurs : brume éteinte sur la montagne et les collines, couleurs déjà pâles |
| Couleurs d'un shader trop vives | Un `vec3` écrit dans le code est déjà « linéaire » : 0,42 y est très clair. Prendre des nombres plus petits |
| Remplir un tableau de couleurs d'un modèle ne change rien | Godot donne une copie : créer un nouveau tableau et le remettre |
| Lignes blanches abîmées quand la largeur de la route change | Des places écrites en mètres dans le dessin : les calculer depuis la largeur |
| Une matière découpée (feuilles) dessinée au milieu des autres ralentit toute l'image | `render_priority = 1` : elle passe en dernier. Gain sur S22 : 11 à 16 % |
| La RN7 ne finit pas de charger, sans message d'erreur | `const X: Array[PackedVector3Array] = [[...]]` donne des nombres au hasard : écrire `const X := [[...]]` |
| Nuages en forme de sapins ou en escalier | Lire l'image avec adoucissement, et sculpter avec un bruit en volume, pas avec des bosses posées dessus |
| Un ciel coûteux sur tout l'écran | Pas de `asin` ni de `pow` : ranger l'image selon `sqrt(y)` |
| Un point GPS ou une photo de la maison sur GitHub | Vérifier avant chaque envoi. `donnees/` et `build/` ne partent jamais |

## 5. Ordre de travail pour chaque morceau

1. Regarder la vidéo sous deux angles, et noter ce qu'on ne voit pas.
2. Vérifier les places dans `outils/creer_lieu.py` (la moto est arrêtée par ce plan, pas par le modèle).
3. Construire avec les pièces, en `--rapide`, puis comparer à la vidéo depuis le même endroit.
4. Construire en qualité complète, et ajouter le nom dans `MODELES` de `creer_lieu.py`.
5. Lancer tous les essais, mesurer sur le PC puis sur le S22.
6. Montrer à Michel, attendre son oui, enregistrer.
7. Ajouter ici ce qu'on a appris.

Rien d'inventé : ce qu'on ne voit pas reste simple, et c'est noté dans `DETAILS_A_AMELIORER.md`.

**Erreur à ne pas refaire (scooter en pièces) :** plus de pièces = plus de dessins par image. On garde les pièces séparées pour la casse, mais on les montre regroupées. Le regroupement se fait dans Blender, jamais pendant le jeu.
