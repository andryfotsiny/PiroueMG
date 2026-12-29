class_name CameraSuivi
extends Camera3D
## Deux vues : derrière la moto (elle tourne avec un léger retard), ou à la place des yeux du pilote.

const MARGE_MUR := 0.25
const RAYONS_BOULE: Array[float] = [0.55, 0.3]     # m : place libre voulue autour de la caméra
const DISTANCE_MIN := 1.8                         # m : plus près, le pilote cache tout

const YEUX := Vector3(0, 1.53, 0.07)             # yeux du pilote, dans le repère de la moto
const REGARD_BAS_DEG := 17.0                      # on regarde un peu vers le sol
const CHAMP_GUIDON := 76.0
const PART_INCLINAISON := 0.6                     # la tête penche moins que la moto

var guidon := false
var champ_arriere := 70.0
var distance := 6.0
var hauteur := 2.6

var _cap := 0.0
var _part := 1.0          # part de la distance utilisée


func _init() -> void:
	far = 3000.0


## poids : 1 = se place tout de suite, plus petit = suit en douceur.
func suivre(moto: MotoPhysique, poids: float) -> void:
	fov = CHAMP_GUIDON if guidon else champ_arriere
	if guidon:
		_cap = moto.cap          # au retour, la vue arrière est déjà bien placée
		var moto_droite := Basis(Vector3.UP, moto.cap)
		position = moto.position + moto_droite * Basis(Vector3.BACK, moto.inclinaison) * YEUX
		basis = (moto_droite * Basis(Vector3.BACK, moto.inclinaison * PART_INCLINAISON)
				* Basis(Vector3.RIGHT, -deg_to_rad(REGARD_BAS_DEG)))
		return
	_cap = lerp_angle(_cap, moto.cap, poids)
	var cible := moto.position + Vector3(0, 1.1, 0)
	var place := moto.position + Vector3(sin(_cap), 0.0, cos(_cap)) * distance + Vector3(0, hauteur, 0)
	var libre := _part_libre(cible, place, moto)
	# Se rapproche vite, s'éloigne en douceur, et ne traverse jamais un mur.
	_part = minf(lerpf(_part, libre["large"], poids if libre["large"] > _part else sqrt(poids)), libre["mur"])
	position = cible.lerp(place, _part)
	look_at(cible)


## Jusqu'où la caméra peut reculer, de 0 (sur la moto) à 1 (à sa place).
## « mur » : limite à ne jamais dépasser. « large » : on fait passer une grosse boule au lieu d'un point,
## pour qu'un pilier juste à côté de la caméra ne cache pas l'écran.
func _part_libre(cible: Vector3, place: Vector3, moto: MotoPhysique) -> Dictionary:
	var espace := get_world_3d().direct_space_state
	var longueur := cible.distance_to(place)
	var mur := 1.0
	var rayon := PhysicsRayQueryParameters3D.create(cible, place, 1, [moto.get_rid()])
	var choc := espace.intersect_ray(rayon)
	if not choc.is_empty():
		mur = maxf(cible.distance_to(choc["position"]) - MARGE_MUR, 0.6) / longueur
	var essai := PhysicsShapeQueryParameters3D.new()
	essai.collision_mask = 1
	essai.exclude = [moto.get_rid()]
	essai.transform.origin = cible
	essai.motion = place - cible
	for r: float in RAYONS_BOULE:
		var boule := SphereShape3D.new()
		boule.radius = r
		essai.shape = boule
		var part := espace.cast_motion(essai)[0]
		if part * longueur >= DISTANCE_MIN:
			return {"mur": mur, "large": minf(part, mur)}
	return {"mur": mur, "large": mur}
