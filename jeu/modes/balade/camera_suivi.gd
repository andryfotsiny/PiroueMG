class_name CameraSuivi
extends Camera3D
## Caméra derrière la moto, qui tourne avec un léger retard.

const DISTANCE := 6.0
const HAUTEUR := 2.6

var _cap := 0.0


func _ready() -> void:
	fov = 70.0
	far = 3000.0


## poids : 1 = se place tout de suite, plus petit = suit en douceur.
func suivre(moto: MotoPhysique, poids: float) -> void:
	_cap = lerp_angle(_cap, moto.cap, poids)
	position = moto.position + Vector3(sin(_cap), 0.0, cos(_cap)) * DISTANCE + Vector3(0, HAUTEUR, 0)
	look_at(moto.position + Vector3(0, 1.1, 0))
