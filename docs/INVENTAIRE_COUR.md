# Inventaire de la cour (vidéos « test-3-reel » du 29/12/2026)

Fait à partir de 103 images regardées en planches, environ 1,5 par seconde. Relu par Michel.

`A69` = image 69 de l'aller, `R33` = image 33 du retour (`donnees/traite/images/aller/069.jpg`, etc.).
Ces images ne sont pas dans Git. Pour les refaire, depuis `donnees/traite/images/` :
`ffmpeg -i <trajet>/video_001.mp4 -vf fps=3 -q:v 2 aller/%03d.jpg`

**Sûr** = bien visible. **À vérifier** = caché en partie, loin, ou interprété.

## Disposition générale
Le chemin fait un U autour de la **maison A**. D'après le GPS (approximatif), le nord est en haut :
```
            escalier   maison B                enclos vert et rose
   muret ┌───────────────────────────────────────────────┐
   rouge │  cour du linge  │  entre A et B  │ grande cour │ niches, mur beige
         │                 └────────────────┘             │
         │ passage          MAISON A          porche      │ portail
         │ étroit                                         │
         └ petite porte                        garage ────┘
```
Ce croquis montre seulement qui est à côté de quoi. Il n'est pas à l'échelle : le vrai plan est
l'objet de l'étape 3.

## 1. Passage étroit
| Élément | Description | Images | Fiabilité |
|---|---|---|---|
| Sol | béton peint en rouge, très délavé, avec des traînées rouge vif au bout | A3, A29 | sûr |
| Muret | rouge foncé, piliers en saillie, dessus en béton brut | A1, A15 | sûr |
| Maison A, côté passage | haut blanc ou crème, bas brun très foncé | A1, A17 | sûr |
| Banquette | le long de la maison, dessus en carreaux cassés bleus, verts et bruns | A1, R85 | sûr |
| Marche | carrelage foncé devant les portes | A23, R79 | sûr |
| Portes de la maison A | brunes ; une à la peinture blanche écaillée | A23, A29 | 2 retenues |
| Volets | bois brun-violet, ouverts | A1, R91 | sûr |
| Tuyaux de descente | gris en haut, bruns en bas | A17, R87 | sûr |
| Bout du passage | mur blanc, bas rouge à droite, porte en bois brun foncé, petit auvent en tôle | R95, R99 | sûr |
| Deuxième porte au bout | métal rouillé, à droite, contre un pilier gris | R97, R99 | sûr |

## 2. Cour du linge
| Élément | Description | Images | Fiabilité |
|---|---|---|---|
| Abri | toit en tôle à bord rouge, piliers blancs à bas rouge, banc en béton | A29, R69 | sûr |
| Table | plateau en béton brut sur pieds maçonnés | A35, R63 | sûr |
| Poteaux à linge | 4 poteaux en béton, barres et fils | A37, R59 | sûr |
| Sol | béton gris, fissures, zone quadrillée sous les fils | A39, R61 | sûr |
| Muret rouge | se prolonge autour de cette cour | A37, R61 | sûr |
| Escalier | contre la maison B, marches foncées, 3 marches basses en béton et carreaux | A43, A45 | sûr |
| Porte en bois à côté de l'escalier | planches brunes, ouverte | A45 | sûr |
| Fond derrière l'escalier | bâtiment blanc abîmé, porte ou grille noire, objets | A45 | à vérifier |

## 3. Entre les maisons A et B
| Élément | Description | Images | Fiabilité |
|---|---|---|---|
| Maison B, long mur | haut crème, bas brun très foncé, traînée noire verticale | A49, A57, R39 | sûr |
| 2 portes de la maison B | bois brun à panneaux, chacune sous un auvent rouge à deux pentes | A49, R37 | sûr |
| Petites fenêtres de la maison B | cadre foncé, lames de verre, petite casquette brune | A41, A55 | nombre à vérifier |
| Bordure au pied de B | étroite, carreaux cassés jaunes, noirs et blancs | A49, R35 | sûr |
| Maison A de ce côté | crème et brun, porte brune, tuyau gris, bordure carrelée | A53, R47 | sûr |

## 4. Grande cour
| Élément | Description | Images | Fiabilité |
|---|---|---|---|
| Sol | béton gris clair usé, fissures, plaques, zones de sable | A69, R31 | sûr |
| Pignon de la maison B | vert d'eau et brun, balcon brun à balustres blancs, boule blanche, toit en tôle rouge | R29, R33 | sûr |
| Mur d'enclos | vert d'eau en haut, rose en bas, rebord rose | R23, R31 | sûr |
| Grand mur beige | haut, avec piliers plats, gouttière, bas rose | A69 | sûr |
| Muret rose arrondi | devant le mur beige | A67, A69 | sûr |
| Niches à chien | 2 niches en bois à toit rouge, enclos en planches entre les deux | A69 | sûr |
| Portail | 2 battants métalliques noirs, pointes en haut | A69, A75 | sûr |
| Piliers du portail | rouge en haut, blanc rayé de noir, bas rose, boule au sommet | A69, A83 | sûr |
| Petite porte noire | à droite du portail, avec 2 marches roses | A69, R11 | sûr |

## 5. Garage et porche de la maison A
| Élément | Description | Images | Fiabilité |
|---|---|---|---|
| Mur du garage | haut vert d'eau, bas rose, dessus blanc | A83, A91 | sûr |
| Porte de gauche | métal noir, 2 battants, pleine | A93, A97 | sûr |
| Porte de droite | métal noir, 2 battants, grille en haut sur cadre en bois | A97, A99 | sûr |
| Tuyaux | 3 tuyaux verts verticaux et une traverse, sur le mur rose | A95, A97 | sûr |
| Muret ou bac rose | à droite du garage, avec tuyau en long | A83, A89 | intérieur non visible |
| Porche | murs vert vif et bas noir, piliers blancs, sol en carreaux cassés noirs et blancs | A79, R23 | sûr |
| Balustrade | noire, panneaux ajourés et balustres, portillon blanc à lattes, boules blanches | A83, R13 | sûr |
| Bordure du porche | carreaux cassés rouges, bruns et blancs | A77, R5 | sûr |
| Fenêtre du porche | volets bruns, grille blanche en losanges | R23 | sûr |
| Balcon au-dessus | bandeau noir, panneaux ajourés, antenne parabolique | A83, R15 | sûr |

## 6. Voisinage (volumes simples, « estimé »)
| Élément | Description | Images |
|---|---|---|
| Grande maison rouge | rouge foncé, 2 niveaux, encadrements de fenêtres blancs | A1, R63, R67 |
| Maison blanche derrière le portail | haut blanc, bas beige, balcon à balustres | A71, A75 |
| Maison à balcon derrière le garage | blanche, balustres blancs | A83, A87 |
| Maison à toit vert derrière l'enclos | toit pointu vert, à côté d'un toit brun | R17, R25 |
| Immeuble blanc au loin | plusieurs étages | A55 |
| Maison en brique et tôle après le passage | parabole, volets bruns | R85, R91 |
| Bâtiment blanc abîmé derrière l'escalier | mur taché | A29, A37 |
| Grand arbre sombre derrière le muret | très reconnaissable | A15, R59 |
| Eucalyptus, colline, ville au loin | fond de décor | R59, R81 |

## Objets mobiles
Non reproduits, sauf si tu le demandes :
- moto rouge, seau noir, bidons vert et orange, perche en bois, sacs
- panier et tas d'objets au pied du pignon de B (R33)
- meuble blanc à échelle, qui ressemble à un lit superposé (R33)

Le chien est visible près de la niche de droite (A69) : non reproduit.

Les portes de la maison B sont fermées à l'aller et ouvertes au retour. Elles seront **fermées**
dans le jeu.

## Couleurs relevées
Valeurs brutes, lues sur un carré de 30 × 30 pixels. Elles dépendent du soleil et de l'exposition :
par exemple, le rose va de `#773b4a` (muret) à `#c17990` (mur du garage au soleil). Elles seront réglées dans le jeu, à
l'étape 4, en comparant avec la vidéo.

| Élément | Couleur | Image |
|---|---|---|
| Garage, vert d'eau | `#789c98` | A91 |
| Garage, rose au soleil | `#c17990` | A95 |
| Portes de garage | `#24272c` | A95 |
| Muret rose | `#773b4a` | A91 |
| Grand mur beige | `#8a847d` | A69 |
| Pilier du portail, blanc / rouge | `#80868f` / `#3d272b` | A83 |
| Sol de la grande cour | `#aba8a3` | A85 |
| Sol du passage, au soleil | `#e4d5ce` | A3 |
| Maison B, crème / brun | `#7e7367` / `#282627` | R33 |
| Porte de la maison B | `#473a38` | A63 |
| Pignon de B, vert d'eau | `#83a29b` | R35 |
| Porche, vert vif | `#5c7156` | R25 |
| Enclos, vert / rose | `#61786d` / `#783744` | R31 |
| Muret rouge / dessus en béton | `#543032` / `#aba696` | R61, A1 |
| Grande maison rouge | `#361e27` | R63 |
| Volet du passage | `#473b41` | A1 |
| Mur blanc du bout | `#97979f` | R99 |
| Toit en tôle de B | `#a88082` | R27 |

## Corrections apportées au premier inventaire
- Les « cartons » sont des bidons, vert et orange.
- Les « niches ou caisses » sont bien des niches à chien.
- Le « banc ou étagère blanche » a une échelle et ressemble à un lit superposé.
- La petite porte au bout du passage est brun foncé, en bois. Il y en a une deuxième, en métal.

## Ce que la vidéo ne montre pas
Ces parties resteront vides ou grises :
- l'arrière de la maison B, et les toits vus d'en haut
- l'intérieur du garage et des maisons
- l'espace entre le garage et la maison A, à peine aperçu (A89)
- le fond de la cour derrière l'escalier
- l'extérieur du portail

**Pente du sol** : aucune, d'après Michel. Le baromètre n'était pas assez stable pour le dire.

## Réponses de Michel (29/12/2026)
1. La cour est **plate**.
2. Les niches sont gardées, le meuble blanc est enlevé.
3. Les portes de la maison B sont **fermées** dans le jeu.
4. Portes de la maison A côté passage : choix laissé à Claude. On en met **2**, celles qu'on voit
   (A23, A29). À corriger si Michel remarque un manque.

## Mesures à prendre
Voir `DETAILS_A_AMELIORER.md`.
