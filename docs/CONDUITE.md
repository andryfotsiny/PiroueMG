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

Mesuré avec la route à 6 m. À 7 m, l'adhérence demandée était la même.

Les 12 virages : km 0,7 ; 1,1 ; 1,5 ; 1,7 ; 1,9 ; 2,15 ; 2,35 ; 2,5 ; 2,8 ; 3,0 ; 3,4 ; 4,85.
**C'est la cause du « trop facile »** : dans ces virages le jeu donne plus que ce que ses pneus peuvent tenir.

### 60 ou 120 calculs par seconde (PC)

| | Images/s | Avancée dessinée |
|---|---|---|
| 60 calculs | 106 à 126 | saccadée : l'écart entre deux images varie d'environ 100 % |
| 120 calculs, avec interpolation | 103 à 128 | régulière : 0 % |

Le scooter roule pareil dans les deux cas. **Pas encore mesuré sur le S22.** Le jeu reste à 60 en attendant.

## À savoir pour l'étape 2

Michel : son G6 d'origine, sans limiteur et sans kit, atteint 125 km/h sur une longue ligne droite (lu sur le scooter ou au GPS : inconnu).
Avec nos valeurs estimées de l'air et des pneus, 125 km/h demanderait 13 à 16 kW à la roue ; le jeu en a 7,5. Une au moins de ces valeurs est donc fausse.

## Se servir des mesures

Options, « Mesures : OUI ». Les chiffres s'affichent à gauche (TEST les cache) et chaque balade écrit un fichier CSV dans `user://mesures`.
Les places y sont en mètres du jeu, pas en GPS. Le bouton « Calculs » passe de 60 à 120.
