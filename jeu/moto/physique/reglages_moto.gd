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
@export var vitesse_bridee := false      ## vitesse_max est une limite du lieu : les pièces du garage n'y changent rien
@export var cylindree := 149.0           ## cm³ (manuel), affichée au garage
# Changés par les pièces du garage (moto/pieces/ameliorations.gd)
@export var prise_embrayage := 0.55      ## s pour que l'embrayage colle au départ (estimé)
@export var serrage := 0.9               ## force des freins : 1 = les roues se bloquent
@export var plongee := 1.0               ## l'avant descend au freinage : 1 = fourche d'origine
@export var consommation := 1.0          ## 1 = moteur d'origine
@export var couple_max := 10.8           ## N·m au moteur (lu sur un seul site, à confirmer)
@export var force_en_bas := 1.0          ## force à bas régime, au départ : 1 = moteur d'origine
@export var force_en_haut := 1.0         ## force à haut régime, à grande vitesse : 1 = moteur d'origine
@export var bruit_db := 0.0              ## son plus fort que celui d'origine, en décibels
@export var gros_son := 0.0              ## 0 = le vrai son du G6, 1 = le son calculé des gros calibres
@export var grave := 1.0                 ## hauteur du son : moins de 1 = plus grave
