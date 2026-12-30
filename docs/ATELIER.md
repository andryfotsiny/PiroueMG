# L'ATELIER MÉCANIQUE : examen et plan du lot 1

Demande de Michel : la mécanique d'abord. Pas de peinture pour le moment. Un lot à la fois, après son oui.

## 1. Ce qui existe déjà

| Élément | État |
|---|---|
| Banc d'essai | marche. Le gaz est tenu par le joueur, avec la touche GAZ de la balade |
| 32 pièces, 17 améliorations, 3 échappements | dans `jeu/donnees/pieces.json` |
| Avant et après, monter, enlever | marche, et agit en balade |
| Modèle 3D | moteur, transmission, pot, roues, fourche et ressorts sont déjà des objets séparés |
| Son | vrai son du G6 de Michel, à 4 régimes |

## 2. Ce qui manque

- La force du moteur est une valeur fixe : pas de **courbe de couple** selon le régime. Sans elle, un calibre ne peut pas agir vraiment.
- Pas de température ni de fiabilité.
- Le pot et son tuyau sont **un seul objet 3D** : il faut les séparer pour les démonter.
- L'intérieur du moteur n'est pas dessiné (lots 2 et 3).
- Une pièce n'a ni marque, ni dimensions, ni étiquette de vérité.

## 3. Ce que la recherche a donné sur l'échappement

| Sujet | Trouvé | Confiance |
|---|---|---|
| Tuyau avant « LHJ3 » du G6 125/150 à injection | existe chez des vendeurs taïwanais, le code LHJ3 est aussi sur le scooter de Michel | moyenne |
| Joint d'échappement vendu pour G6, 125 et 150 | intérieur 26 mm, extérieur 32 mm | un seul vendeur, à mesurer |
| Échappements complets pour G6 150 | existent, avec ou sans chicane (marque OM) | moyenne |
| Calibre d'origine du collecteur | **inconnu** | |
| HKR, JM et SC Project pour le G6 | rien trouvé, sauf l'annonce citée par Michel | |
| Akrapovič, Yoshimura | modèles trouvés pour d'autres scooters, rien pour le G6 | |
| Puissance du G6 150 | 14 ch et 10,8 N·m sur un seul site | faible |

Dr. Pulley, Malossi, Polini, NCY, Naraku, NGK, Bando et Gates : à étudier avec leur lot.

**Attention au mot « calibre ».** Un même tuyau vendu pour un autre 150 fait 28 mm **dehors** et 23,2 mm **dedans**. Un « 28 » de vendeur
peut donc être une mesure extérieure. La fiche dira toujours où la cote est prise.

**Le son.** Une explosion tous les deux tours : à 6000 tours, 50 par seconde. Un forum dit qu'un tuyau plus large sonne plus grave ;
la chicane retirée donne surtout un son plus fort. Aucune mesure trouvée pour un petit scooter : nos réglages seront estimés, à l'oreille.
Un vrai échappement enregistré près de Michel serait meilleur.

## 4. Plan du lot 1, en trois étapes

### 1A. Le moteur qui répond — fait sur le PC, pas encore testé sur le S22
- Une courbe de couple estimée, réglée pour garder les chiffres actuels du scooter d'origine (86 km/h, 0 à 60 en 6,4 s).
- Pendant l'essai : régime, vitesse, accélération, couple, puissance, température, consommation et état du moteur.
- Tout ce qui n'est pas mesuré est marqué « estimé ».

### 1B. Le catalogue d'échappements — fait sur le PC, pas encore testé sur le S22
- Nouvelle fiche dans `pieces.json` : marque fictive, modèle, dimensions, matière, poids, son, source et étiquette de vérité.
- Origine + 3 familles : inox rond, reflets bleus, ligne noire.
- Choix : calibre (origine, 26, 28, 29, 32, 35), collecteur court ou long, silencieux, matière, chicane mise ou retirée.
- Un gros calibre perd au départ sur le moteur d'origine. Les choix impossibles sont grisés, avec la raison.
- 3 montages gardés et un bouton « Revenir à l'origine ».

### 1C. La 3D et le son — fait sur le PC, pas encore testé sur le S22
- Le pot d'origine est coupé en deux : tuyau et silencieux. Bride et patte des nouveaux pots : formes et places estimées.
- 3 familles dessinées aux cotes de la fiche, sans logo ni copie de photo (`outils/blender/creer_echappements.py`).
- L'ancien se démonte, puis le nouveau se monte, avec un mouvement visible. Le pot choisi se voit aussi en balade.
  Le son d'origine reste le vrai son du G6. Les gros calibres vont vers le premier son calculé (`outils/creer_son_gros_calibre.py`).

Chaque étape : essais sur le PC, puis S22 (images/s et captures), puis accord de Michel.

## 5. Choix proposés

- **Kilomètres, pas d'argent** : on garde la règle actuelle. Le prix reste « inconnu » dans la fiche.
- **Le « Pot sport »** est devenu le « Rond long » de Vorona Sport.
- **Le calibre d'origine reste « inconnu »** tant qu'il n'est pas mesuré. La simulation utilise 26 mm, marqué « estimé ».

## 6. Ce que Michel peut mesurer

1. Diamètre extérieur du tuyau qui sort du moteur (pied à coulisse, **moteur froid**).
2. Longueur du silencieux, sans la patte.
3. Photos : tuyau à la sortie du moteur, bride avec ses écrous, patte de fixation, bout du pot.
