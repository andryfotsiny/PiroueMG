class_name ReglagesPilote
extends Resource
## Comment le corps du pilote suit le freinage et l'accélération. Toutes les valeurs sont estimées.
## Pour chaque ressort : x = battements par seconde, y = amorti (plus petit = dépasse plus).

@export_group("Freinage : il part vers l'avant")
@export var freinage := Vector2(0.5, 7.0)                 ## m/s² : début et plein effet
@export var penche_avant_deg := 17.0
@export var glisse_avant := 0.045                         ## m : sur la selle
@export var ressort_freinage := Vector2(1.3, 0.5)

@export_group("Accélération : il se tasse vers l'arrière")
@export var acceleration := Vector2(0.3, 3.0)             ## m/s²
@export var penche_arriere_deg := 8.0
@export var glisse_arriere := 0.008                       ## m : plus, et ses mains quittent le guidon
@export var tasse := 0.012                                ## m : il s'enfonce dans la selle
@export var ressort_acceleration := Vector2(1.1, 0.5)
