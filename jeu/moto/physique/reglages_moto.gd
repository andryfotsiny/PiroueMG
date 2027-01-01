class_name ReglagesMoto
extends Resource
## Les chiffres d'une moto. Un fichier .tres par type de moto, modifiable dans l'éditeur.

@export var vitesse_max := 34.0          ## m/s : le moteur coupe au-dessus (122 km/h, estimé). Pas une vitesse à atteindre : l'air l'arrête avant
@export var vitesse_recul := 0.9         ## m/s en marche arrière (0,9 = 3 km/h, poussée avec les pieds)
@export var poids := 128.0               ## kg, avec les pleins (manuel)
@export var poids_pilote := 65.0         ## kg (estimé)
@export var puissance := 8300.0          ## watts à la roue : 9,7 kW au moteur, moins 14 % perdus dans la courroie (estimé)
@export var poussee_max := 700.0         ## newtons à la roue, courroie au départ (estimé d'après 10,8 N·m)
@export var part_moteur := 1.0           ## part de la force utilisée : moins de 1 pour rouler doucement
@export var adherence := 0.8             ## pneus sur sol sec (estimé)
@export var empattement := 1.4           ## m, distance entre les roues
@export var guidon_lent := 0.5           ## rad, angle maximal du guidon à l'arrêt
@export var guidon_rapide := 0.03        ## rad, angle maximal à vitesse_guidon
@export var vitesse_guidon := 25.0       ## m/s : à partir d'ici, le guidon ne tourne presque plus
@export var inclinaison_max_deg := 38.0  ## degrés : la béquille touche la route. Les pneus glissent avant (estimé)
@export var gain_boule := 0.06           ## cour seulement : limite en plus quand le pilote se baisse. Ailleurs, l'air freine moins
@export var tours_ralenti := 2000.0      ## tours par minute, moto arrêtée (mesurés sur le son du vrai)
@export var tours_max := 9000.0          ## tours par minute (estimé)
@export var reservoir := 6.0             ## litres (manuel du G6)
@export var vitesse_bridee := false      ## la cour : vitesse_max est une limite du lieu, le gaz la règle et les pièces n'y changent rien
@export var cylindree := 149.0           ## cm³ (manuel), affichée au garage
@export var choc_chute := 15.0           ## km/h vers l'obstacle : à partir d'ici, la moto tombe (estimé)
@export var choc_ejecte := 30.0          ## km/h vers l'obstacle : à partir d'ici, le pilote est éjecté (estimé)
@export var air := 0.28                  ## newtons par (m/s)² : pilote assis (estimé)
@export var air_boule := 0.24            ## pilote baissé
@export var part_avant := 0.42           ## part du poids sur la roue avant à l'arrêt (estimé)
@export var hauteur_poids := 0.60        ## m, centre de gravité avec le pilote (estimé)
# Courbe du moteur : tours par minute, et part du couple maximal à ces tours (estimé)
@export var courbe_tours: Array[float] = [1500.0, 2500.0, 3500.0, 4500.0, 5500.0, 6500.0, 7500.0, 8500.0, 9500.0]
@export var courbe_parts: Array[float] = [0.55, 0.72, 0.84, 0.92, 0.98, 1.0, 1.0, 0.98, 0.92]
# Courroie : tours par minute en roulant
@export var tours_depart := 2400.0       ## la courroie commence à tirer
@export var tours_par_kmh := 55.0        ## ajoutés par km/h : 3500 à 20 km/h, 7300 à 90 km/h
@export var tours_effort := 1300.0       ## en plus, à plein gaz, tant que la vitesse monte
# Changés par les pièces du garage (moto/pieces/ameliorations.gd)
@export var prise_embrayage := 0.55      ## s pour que l'embrayage colle au départ (estimé)
@export var serrage := 0.9               ## force des freins : 0,8 = d'origine sur la route
@export var plongee := 1.0               ## l'avant descend au freinage : 1 = fourche d'origine
@export var tenue := 1.0                 ## bosses : 1 = amortisseurs d'origine, moins = les pneus restent mieux au sol
@export var consommation := 1.0          ## 1 = moteur d'origine
@export var couple_max := 10.8           ## N·m au moteur (lu sur un seul site, à confirmer)
@export var force_en_bas := 1.0          ## force à bas régime, au départ : 1 = moteur d'origine
@export var force_en_haut := 1.0         ## force à haut régime, à grande vitesse : 1 = moteur d'origine
@export var bruit_db := 0.0              ## son plus fort que celui d'origine, en décibels
@export var gros_son := 0.0              ## 0 = le vrai son du G6, 1 = le son calculé des gros calibres
@export var grave := 1.0                 ## hauteur du son : moins de 1 = plus grave
