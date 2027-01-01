class_name EntreDeux
extends RefCounted
## Une valeur calculée 60 fois par seconde, lue à chaque image sans à-coups : elle glisse du calcul d'avant au dernier.
## Godot fait pareil pour la place de la moto (interpolation physique). Le dessin a donc un calcul de retard : 16 ms.

var but := 0.0                   # à changer quand on veut ; pris au prochain « avancer »
var _avant := 0.0
var _apres := 0.0


## Une fois par calcul, même si « but » n'a pas changé.
func avancer() -> void:
	_avant = _apres
	_apres = but


## Tout de suite, sans glisser.
func poser(valeur_directe: float) -> void:
	but = valeur_directe
	_avant = valeur_directe
	_apres = valeur_directe


func valeur() -> float:
	return lerpf(_avant, _apres, Engine.get_physics_interpolation_fraction())
