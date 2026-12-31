# Le GARAGE

Liste validée par Michel le 30 décembre 2026. **Fait :** étapes 1 et 2 (améliorer et banc d'essai). La suite est dans `ATELIER.md`. La liste est dans `jeu/donnees/pieces.json`, écrite par `outils/creer_pieces.py`.

## 1. Ce que disent les sources

- **Manuel du G6** (page 9-1) : piston 59 mm, course 54,5 mm, 149 cm³, compression 10,4, 128 kg, pneus 110/70-12 et 120/70-12.
- **Le piston de 63 mm marche sur le papier** : 63 mm avec la même course donne 169,9 cm³. C'est le « kit 170 ».
- **Le manuel ne montre pas l'intérieur du moteur.** C'est un manuel de propriétaire. Galets et vilebrequin : « inconnu ».
- **Deuxième manuel du G6 (2015, versions GB, GC, GD)** : même piston et même course. Compression 10,6 au lieu de 10,4, ralenti
  1800 tours (à 100 près), entretien de la courroie, du filtre du variateur et de la bougie. Pas de puissance, pas d'intérieur du moteur.
- **Le site pieces-kymco.com ne propose pas le G6** en 150 : seulement Agility, Like et People. L'Agility 150 R16 est une autre moto.
  Il aide à connaître les familles de pièces. Ses dessins et ses références ne sont pas copiés.

## 2. Les 32 pièces d'origine

| Famille | Pièces |
|---|---|
| Moteur | piston (59 mm de large), cylindre (149 cm³, course 54,5 mm), culasse (compression 10,4 ou 10,6 selon le manuel), vilebrequin, injection et papillon (injection ; taille inconnue), filtre à air (en papier), bougie (type CR8E, écart 0,7 à 0,8 mm), huile moteur (0,9 litre), ventilateur |
| Transmission | variateur (automatique (CVT)), galets du variateur, courroie (taille inconnue), embrayage (à sec, centrifuge), engrenages de la roue (120 ml d'huile ; rapport inconnu) |
| Échappement | pot d'échappement, tuyau d'échappement, sonde à oxygène |
| Freins | disque et étrier avant, plaquettes de frein, frein arrière, liquide de frein |
| Suspension | fourche avant, amortisseurs arrière |
| Roues | pneu avant (110/70-12, 25 psi), pneu arrière (120/70-12, 28 psi (130/70-12 lu sur les photos)), jantes (12 pouces ; poids inconnu) |
| Carénages | face avant et tablier (rouge), flancs et arrière (rouge et noir), selle (deux places), rétroviseurs |
| Électricité | batterie (12 V, 9 Ah), phare et feux |

## 3. Les 18 améliorations (valeurs de jeu, pas des mesures)

**Mode test : pour le moment, tout est ouvert.** La colonne « Ouverte à » servira plus tard.

Calculé avec les mêmes forces que le jeu, plein gaz, pilote assis. Une seule amélioration à la fois.

| Amélioration | Remplace | Ouverte à | Vitesse maximale | 0 à 60 km/h | Arrêt depuis 50 km/h |
|---|---|---|---|---|---|
| **D'origine** |  |  | 107 km/h | 5,8 s | 13,5 m |
| Piston 63 mm (kit 170) | piston | 20 km | 112 km/h | 5,1 s | 13,5 m |
| Culasse sport | culasse | 35 km | 108 km/h | 5,7 s | 13,5 m |
| Papillon large | injection et papillon | 35 km | 108 km/h | 5,7 s | 13,5 m |
| Filtre sport | filtre à air | 5 km | 107 km/h | 5,7 s | 13,5 m |
| Variateur sport | variateur | 10 km | 107 km/h | 5,5 s | 13,5 m |
| Galets légers | galets du variateur | 2 km | 103 km/h | 5,7 s | 13,5 m |
| Galets lourds | galets du variateur | 2 km | 110 km/h | 6,0 s | 13,5 m |
| Embrayage sport | embrayage | 10 km | 107 km/h | 5,7 s | 13,5 m |
| Engrenages longs | engrenages de la roue | 35 km | 112 km/h | 5,9 s | 13,5 m |
| Sans limiteur (boîtier) | boîtier électronique | 20 km | 113 km/h | 5,6 s | 13,5 m |
| ~~Pot sport~~ | remplacé par 3 échappements au choix, voir `ATELIER.md` | | | | |
| Grand disque avant | disque et étrier avant | 20 km | 107 km/h | 5,8 s | 13,3 m |
| Plaquettes sport | plaquettes de frein | 5 km | 107 km/h | 5,8 s | 13,3 m |
| Fourche ferme | fourche avant | 10 km | 107 km/h | 5,8 s | 13,5 m |
| Amortisseurs sport | amortisseurs arrière | 20 km | 107 km/h | 5,8 s | 13,5 m |
| Pneus tendres (avant et arrière) | pneu arrière | 10 km | 106 km/h | 5,8 s | 13,4 m |
| Jantes légères | jantes | 20 km | 107 km/h | 5,7 s | 13,5 m |
| Carénages légers | flancs et arrière | 35 km | 107 km/h | 5,7 s | 13,5 m |
| Selle une place | selle | 20 km | 107 km/h | 5,7 s | 13,5 m |
| **Tout, pour la vitesse** |  |  | 130 km/h | 4,5 s | 13,0 m |

Certaines changent autre chose : la fourche plonge moins, les amortisseurs gardent mieux les pneus au sol sur les bosses.
Culasse sport, papillon large et engrenages longs demandent d'abord le piston de 63.

**Couleurs :** rouge d'origine, noir brillant, blanc, bleu nuit, vert, jaune.

## 4. Comment le garage marcherait

| Page | Ce qu'on y fait | Idée prise chez |
|---|---|---|
| ATELIER | Tourner autour du scooter, toucher une pièce, elle s'écarte et montre sa fiche | propre à notre jeu |
| AMÉLIORER | Choisir une pièce, voir avant et après, essayer avant de valider | RIDE 5 : moteur, freins, suspension, transmission |
| BANC D'ESSAI | La moto roule sur des rouleaux, plein gaz : vitesse, tours, temps de 0 à 60 | propre à notre jeu |
| RÉGLER | Galets, embrayage, pression des pneus | DiRT Rally 2.0 : réglages de la voiture |
| ENTRETIEN | Huile tous les 1000 km, filtre, liquide de frein : les vraies distances du manuel | DiRT Rally 2.0 et EA Sports WRC : usure et réparations |
| PEINTURE | Couleurs, et trois montages gardés | |

- **Pas d'argent ni de publicité.** Les pièces s'ouvrent avec les kilomètres roulés, comme dans DiRT Rally où rouler fait progresser la voiture.
- **Chaque choix a un prix** : galets légers = départ vif mais moins de vitesse. Sinon tout le monde monte tout.
- **Le banc d'essai est important** : la cour est limitée à 22 km/h. Sans lui, on ne sentirait pas un nouveau piston avant la route de 1 km.

## 5. Ordre de travail

1. Valider cette liste. **Fait.**
2. **Fait.** Les effets dans la conduite, avec une page simple et le banc d'essai. Sans nouvelle 3D.
3. La peinture et les montages gardés.
4. L'atelier : les pièces déjà séparées dans le modèle s'écartent une par une.
5. Les pièces cachées en 3D (piston, variateur, embrayage), avec des photos ou marquées « estimé ».
6. L'entretien.

## 6. Ce qui manque

- Version exacte du G6. Lu sur le scooter : moteur « SR30FA » et pièce « LHJ3 ». Aucun des deux manuels ne cite ces codes.
  Des vendeurs donnent LHJ3 pour le G6 125/150, sans doute d'avant 2015. Le piston de 59 mm reste donc à confirmer sur ce moteur.
- Photos d'un piston, d'un variateur et de galets, si Michel ou son mécanicien en a.
- Poids de Michel et temps réel de 0 à 40 km/h, pour que les chiffres soient justes.
