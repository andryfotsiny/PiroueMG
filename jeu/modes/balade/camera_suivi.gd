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
# Sensation de vitesse : l'image s'ouvre, la caméra se rapproche et tremble un peu. Valeurs estimées.
const VITESSES := Vector2(8.0, 29.0)              # m/s : début et plein effet (30 et 105 km/h)
const OUVERTURE := 14.0                           # degrés en plus, vue arrière
const OUVERTURE_GUIDON := 10.0
const RAPPROCHE := 0.86                           # part de la distance gardée à pleine vitesse
const HAUTEURS: Array[float] = [-0.65, 0.0, 0.7]  # m : basse, normale, haute
const FORCES: Array[float] = [0.0, 0.5, 1.0]      # vibration : non, petite, forte
const TREMBLE := 0.022                            # m, au plus
const TREMBLE_DEG := 0.28
const LONGUEUR_ONDE := 2.6                        # m de route par secousse : plus vite = plus serré

# Freinage fort : la caméra continue sur sa lancée. Accélération : elle reste un peu derrière. Puis elle revient doucement
const FREINAGE := Vector2(2.0, 7.0)               # m/s² : début et plein effet
const ACCELERATION := Vector2(0.4, 3.0)           # m/s² : début et plein effet
const RECULE := 0.35                              # m
const VERS_RECUL := 2.5                           # par seconde
const AVANCE := 0.55                              # m
const AVANCE_GUIDON := 0.05                       # m : la tête part vers l'avant
const PLONGE_DEG := 2.0
const VERS_AVANT := 7.0                           # par seconde
const VERS_ARRIERE := 2.2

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
var hauteur_choisie := 1                          # place dans HAUTEURS
var vibration := 2                                # place dans FORCES

var _bosses := FastNoiseLite.new()
var _chemin := 0.0        # m roulés, pour les secousses
var _cap := 0.0
var avance := 0.0         # 0 .. 1 : effet du freinage
var recule := 0.0         # 0 .. 1 : effet de l'accélération
var _part := 1.0          # part de la distance utilisée
var _tour := 0.0          # vue libre : direction du regard
var _montee := 0.0        # vue libre : hauteur de la caméra (scooter), ou regard vers le haut (paysage)
var _loin := 3.4
var _champ := 70.0


func _init() -> void:
	far = 3000.0
	_bosses.frequency = 1.0 / LONGUEUR_ONDE
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # placée à chaque image


## poids : 1 = se place tout de suite, plus petit = suit en douceur.
func suivre(moto: MotoPhysique, poids: float) -> void:
	if libre:
		h_offset = 0.0
		v_offset = 0.0
		_placer_librement(moto)
		return
	_suivre_les_forces(moto, poids)
	var vite := smoothstep(VITESSES.x, VITESSES.y, moto.vitesse)
	fov = CHAMP_GUIDON + OUVERTURE_GUIDON * vite if guidon else champ_arriere + OUVERTURE * vite
	var pose := moto.get_global_transform_interpolated()      # là où la moto est dessinée, même entre deux calculs
	var tourne := pose.basis.get_euler()
	if guidon:
		_cap = tourne.y          # au retour, la vue arrière est déjà bien placée
		var moto_droite := Basis(Vector3.UP, tourne.y) * Basis(Vector3.RIGHT, tourne.x)
		position = pose.origin + moto_droite * Basis(Vector3.BACK, moto.inclinaison) * (YEUX + Vector3.FORWARD * AVANCE_GUIDON * avance + DESCENTE_BOULE * smoothstep(0.0, 1.0, moto.part_boule))
		basis = (moto_droite * Basis(Vector3.BACK, moto.inclinaison * PART_INCLINAISON)
				* Basis(Vector3.RIGHT, -deg_to_rad(lerpf(REGARD_BAS_DEG, 6.0, moto.part_boule) + PLONGE_DEG * avance)))
		_trembler(moto.vitesse, moto.suspension.rugosite)
		return
	_cap = lerp_angle(_cap, tourne.y, poids)
	var cible := pose.origin + Vector3(0, 1.1, 0)
	var place := pose.origin + Vector3(sin(_cap), 0.0, cos(_cap)) * (distance * lerpf(1.0, RAPPROCHE, vite) - AVANCE * avance + RECULE * recule) + Vector3(0, hauteur + HAUTEURS[hauteur_choisie] - BAISSE_ARRIERE * smoothstep(0.0, 1.0, moto.part_boule), 0)
	var libre := _part_libre(cible, place, moto)
	# Se rapproche vite, s'éloigne en douceur, et ne traverse jamais un mur.
	_part = minf(lerpf(_part, libre["large"], poids if libre["large"] > _part else sqrt(poids)), libre["mur"])
	position = cible.lerp(place, _part)
	look_at(cible)
	_trembler(moto.vitesse, moto.suspension.rugosite)


func _suivre_les_forces(moto: MotoPhysique, poids: float) -> void:
	var voulue := smoothstep(FREINAGE.x, FREINAGE.y, moto.freine) if moto.vitesse > 0.5 else 0.0
	var rapidite := VERS_AVANT if voulue > avance else VERS_ARRIERE
	avance = voulue if poids >= 1.0 else lerpf(avance, voulue, 1.0 - exp(-rapidite * get_process_delta_time()))
	voulue = smoothstep(ACCELERATION.x, ACCELERATION.y, moto.accelere) if moto.vitesse > 0.5 and not moto.reglages.vitesse_bridee else 0.0
	recule = voulue if poids >= 1.0 else lerpf(recule, voulue, 1.0 - exp(-VERS_RECUL * get_process_delta_time()))


## Les défauts de la route passent dans l'image : rien à l'arrêt, le carré de la vitesse ensuite.
func _trembler(vitesse: float, rugosite: float) -> void:
	_chemin += vitesse * get_process_delta_time()
	var force := FORCES[vibration] * minf(pow(vitesse / VITESSES.y, 2.0), 1.5) * rugosite
	h_offset = _bosses.get_noise_2d(_chemin, 40.0) * TREMBLE * 0.5 * force
	v_offset = _bosses.get_noise_2d(_chemin, 0.0) * TREMBLE * force
	rotate_object_local(Vector3.BACK, deg_to_rad(_bosses.get_noise_2d(_chemin, 80.0) * TREMBLE_DEG * force))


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
