class_name CameraSuivi
extends Camera3D
## Trois vues : derrière la moto (elle tourne avec un léger retard), à la place des yeux du pilote,
## ou libre (on tourne autour du scooter, ou on regarde le paysage).

const MARGE_MUR := 0.25
const RAYONS_BOULE: Array[float] = [0.55, 0.3]     # m : place libre voulue autour de la caméra
const DISTANCE_MIN := 1.8                         # m : plus près, le pilote cache tout

const YEUX := Vector3(0, 1.53, 0.125)            # yeux du pilote, dans le repère de la moto
const DESCENTE_BOULE := Vector3(0, -0.20, -0.16)  # le pilote se baisse : ses yeux aussi
const BAISSE_ARRIERE := 0.35                      # m : la vue de derrière descend un peu
const REGARD_BAS_DEG := 17.0                      # on regarde un peu vers le sol
const CHAMP_GUIDON := 76.0
const PART_INCLINAISON := 0.6                     # la tête penche moins que la moto

const TOUR_PAR_ECRAN := 3.6                       # rad pour un doigt qui traverse la hauteur de l'écran
const CIBLE_LIBRE := 0.85                         # m : hauteur du point regardé sur le scooter
const DISTANCES_LIBRES := Vector2(1.3, 7.0)       # m : plus près, plus loin
const HAUTEUR_MIN := 0.2                          # m : jamais sous le sol
const HAUTEUR_PAYSAGE := 2.15                     # m : juste au-dessus du casque
const CHAMPS_LIBRES := Vector2(20.0, 75.0)        # degrés : zoom du paysage

var guidon := false
var libre := false
var paysage := false
var champ_arriere := 70.0
var distance := 6.0
var hauteur := 2.6

var _cap := 0.0
var _part := 1.0          # part de la distance utilisée
var _tour := 0.0          # vue libre : direction du regard
var _montee := 0.0        # vue libre : hauteur de la caméra (scooter), ou regard vers le haut (paysage)
var _loin := 3.4
var _champ := 70.0


func _init() -> void:
	far = 3000.0
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # placée à chaque image


## poids : 1 = se place tout de suite, plus petit = suit en douceur.
func suivre(moto: MotoPhysique, poids: float) -> void:
	if libre:
		_placer_librement(moto)
		return
	fov = CHAMP_GUIDON if guidon else champ_arriere
	var pose := moto.get_global_transform_interpolated()      # là où la moto est dessinée, même entre deux calculs
	var tourne := pose.basis.get_euler()
	if guidon:
		_cap = tourne.y          # au retour, la vue arrière est déjà bien placée
		var moto_droite := Basis(Vector3.UP, tourne.y) * Basis(Vector3.RIGHT, tourne.x)
		position = pose.origin + moto_droite * Basis(Vector3.BACK, moto.inclinaison) * (YEUX + DESCENTE_BOULE * smoothstep(0.0, 1.0, moto.part_boule))
		basis = (moto_droite * Basis(Vector3.BACK, moto.inclinaison * PART_INCLINAISON)
				* Basis(Vector3.RIGHT, -deg_to_rad(lerpf(REGARD_BAS_DEG, 6.0, moto.part_boule))))
		return
	_cap = lerp_angle(_cap, tourne.y, poids)
	var cible := pose.origin + Vector3(0, 1.1, 0)
	var place := pose.origin + Vector3(sin(_cap), 0.0, cos(_cap)) * distance + Vector3(0, hauteur - BAISSE_ARRIERE * smoothstep(0.0, 1.0, moto.part_boule), 0)
	var libre := _part_libre(cible, place, moto)
	# Se rapproche vite, s'éloigne en douceur, et ne traverse jamais un mur.
	_part = minf(lerpf(_part, libre["large"], poids if libre["large"] > _part else sqrt(poids)), libre["mur"])
	position = cible.lerp(place, _part)
	look_at(cible)


## Entre dans la vue libre, en partant de derrière le scooter.
func commencer_libre(moto: MotoPhysique) -> void:
	libre = true
	_tour = moto.cap
	_loin = 3.4
	_part = 1.0
	regarder_paysage(false)


func regarder_paysage(oui: bool) -> void:
	paysage = oui
	_montee = 0.0 if oui else 0.35
	_champ = 70.0


## Le décor suit le doigt. glissement : part de la hauteur de l'écran.
func tourner_librement(glissement: Vector2) -> void:
	var tour := glissement * TOUR_PAR_ECRAN
	if paysage:
		tour *= _champ / 100.0                # plus on zoome, plus le geste est fin
		_tour += tour.x
		_montee = clampf(_montee + tour.y, -1.2, 1.4)
	else:
		_tour -= tour.x
		_montee = clampf(_montee + tour.y, -0.5, 1.45)


func zoomer(rapport: float) -> void:
	if paysage:
		_champ = clampf(_champ * rapport, CHAMPS_LIBRES.x, CHAMPS_LIBRES.y)
	else:
		_loin = clampf(_loin * rapport, DISTANCES_LIBRES.x, DISTANCES_LIBRES.y)


func _placer_librement(moto: MotoPhysique) -> void:
	var pose := moto.get_global_transform_interpolated()
	if paysage:
		fov = _champ
		position = pose.origin + Vector3(0, HAUTEUR_PAYSAGE, 0)
		basis = Basis(Vector3.UP, _tour) * Basis(Vector3.RIGHT, _montee)
		return
	var cible := pose.origin + Vector3(0, CIBLE_LIBRE, 0)
	var vers := Vector3(sin(_tour) * cos(_montee), sin(_montee), cos(_tour) * cos(_montee))
	var place := cible + vers * _loin
	place.y = maxf(place.y, pose.origin.y + HAUTEUR_MIN)
	position = cible.lerp(place, _part_libre(cible, place, moto)["mur"])
	# Collé à un mur, on ouvre l'angle pour voir quand même tout le scooter.
	fov = clampf(remap(position.distance_to(cible), 1.0, 2.6, 88.0, 55.0), 55.0, 88.0)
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
