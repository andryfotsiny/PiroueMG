class_name ReglagesMoto
extends Resource
## Les chiffres d'une moto. Un fichier .tres par type de moto, modifiable dans l'éditeur.

@export var vitesse_max := 25.0          ## m/s (25 = 90 km/h)
@export var vitesse_recul := 0.9         ## m/s en marche arrière (0,9 = 3 km/h, poussée avec les pieds)
@export var poids := 128.0               ## kg, avec les pleins (manuel)
@export var poids_pilote := 65.0         ## kg (estimé)
@export var puissance := 7500.0          ## watts à la roue : environ 10 kW au moteur, moins les pertes (estimé)
@export var poussee_max := 700.0         ## newtons à la roue, courroie au départ (estimé d'après 10,8 N·m)
@export var part_moteur := 1.0           ## part de la force utilisée : moins de 1 pour rouler doucement
@export var adherence := 0.8             ## pneus sur béton sec (estimé)
@export var empattement := 1.4           ## m, distance entre les roues
@export var guidon_lent := 0.5           ## rad, angle maximal du guidon à l'arrêt
@export var guidon_rapide := 0.03        ## rad, angle maximal à vitesse_max
@export var inclinaison_max_deg := 38.0  ## degrés, au plus (estimé)
@export var gain_boule := 0.06           ## vitesse en plus quand le pilote se baisse (estimé)
@export var tours_ralenti := 2000.0      ## tours par minute, moto arrêtée (mesurés sur le son du vrai)
@export var tours_max := 9000.0          ## tours par minute (estimé)
@export var reservoir := 6.0             ## litres (manuel du G6)
