class_name CameraSuivi
extends Camera3D
## Caméra derrière la moto, qui tourne avec un léger retard.

const MARGE_MUR := 0.25

var distance := 6.0
var hauteur := 2.6

var _cap := 0.0


func _init() -> void:
	fov = 70.0
	far = 3000.0


## poids : 1 = se place tout de suite, plus petit = suit en douceur.
func suivre(moto: MotoPhysique, poids: float) -> void:
	_cap = lerp_angle(_cap, moto.cap, poids)
	var cible := moto.position + Vector3(0, 1.1, 0)
	var place := moto.position + Vector3(sin(_cap), 0.0, cos(_cap)) * distance + Vector3(0, hauteur, 0)
	position = _devant_le_mur(cible, place, moto)
	look_at(cible)


## Si un mur se trouve entre la moto et la caméra, rapproche la caméra.
func _devant_le_mur(cible: Vector3, place: Vector3, moto: MotoPhysique) -> Vector3:
	var rayon := PhysicsRayQueryParameters3D.create(cible, place, 1, [moto.get_rid()])
	var choc := get_world_3d().direct_space_state.intersect_ray(rayon)
	if choc.is_empty():
		return place
	var d := maxf(cible.distance_to(choc["position"]) - MARGE_MUR, 0.6)
	return cible + cible.direction_to(place) * d
