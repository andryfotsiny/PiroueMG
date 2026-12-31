class_name ReglagesCamera
extends Resource
## Les mouvements de la caméra, au même endroit. Toutes les valeurs sont estimées.
## Pour chaque ressort : x = battements par seconde, y = amorti (plus petit = dépasse plus).

@export_group("Freinage")
@export var freinage := Vector2(0.5, 7.0)                 ## m/s² : début et plein effet
@export var avance := 0.6                                 ## m
@export var pique_deg := 2.5
@export var ressort_freinage := Vector2(1.1, 0.5)

@export_group("Accélération")
@export var acceleration := Vector2(0.3, 3.0)             ## m/s²
@export var recul := 0.45                                 ## m
@export var cabre_deg := 1.0
@export var ouverture_deg := 2.0
@export var ressort_acceleration := Vector2(0.9, 0.5)

@export_group("Virage, vue arrière")
@export var part_penchee := 0.30                          ## de l'inclinaison du scooter
@export var part_regard := 0.14                           ## regard vers l'intérieur
@export var ressort_virage := Vector2(1.0, 0.6)

@export_group("Vue guidon : la tête")
@export var tete_avance := 0.05                           ## m, au freinage
@export var tete_recul := 0.035                           ## m, à l'accélération
@export var tete_pique_deg := 2.0
@export var tete_cabre_deg := 0.8
@export var tete_penchee := 0.45                          ## de l'inclinaison : plus petit = horizon plus droit
@export var tete_regard := 0.12                           ## regard vers l'intérieur du virage
@export var tete_bosses := 0.5                            ## part des bosses de la vue arrière

@export_group("Bosses et chocs")
@export var bosses := 1.6                                 ## fois la hauteur des bosses
@export var bosses_max := 0.06                            ## m
@export var coup_haut := 0.10                             ## m/s vers le bas, par m/s perdu dans un choc
@export var coup_avant := 0.7                             ## vers l'avant, par m/s perdu
@export var choc_max := 6.0                               ## m/s : au-delà, le coup ne grandit plus
@export var ressort_bosses := Vector2(2.0, 0.35)

@export_group("Option")
@export var forces: Array[float] = [0.0, 0.5, 1.0]        ## Non, Doux, Fort
