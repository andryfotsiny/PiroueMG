class_name CameraSuivi
extends Camera3D
## Trois vues : derrière la moto (elle tourne avec un léger retard), à la place des yeux du pilote,
## ou libre (on tourne autour du scooter, ou on regarde le paysage).

const MARGE_MUR := 0.25
const VISE := 1.1                                 # m : hauteur du point regardé, vue arrière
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

# Freinage, accélération, virage, bosses et chocs : les valeurs sont dans ce fichier
const REGLAGES := preload("res://modes/balade/reglages_camera.tres")
const DISTANCES: Array[float] = [0.55, 0.74, 0.98]  # proche, normale, loin : part de la distance du lieu
const PART_DESCENTE := 0.5                        # elle descend moins qu'elle n'approche, pour voir la route par-dessus le casque

const TOUR_PAR_ECRAN := 3.6                       # rad pour un doigt qui traverse la hauteur de l'écran
const CIBLE_LIBRE := 0.85                         # m : hauteur du point regardé sur le scooter
const DISTANCES_LIBRES := Vector2(1.3, 7.0)       # m : plus près, plus loin
const HAUTEUR_MIN := 0.2                          # m : jamais sous le sol
const HAUTEUR_PAYSAGE := 2.15                     # m : juste au-dessus du casque
const CHAMPS_LIBRES := Vector2(20.0, 75.0)        # degrés : zoom du paysage

# Chute : la caméra passe du scooter au pilote. Valeurs estimées
const DUREE_PASSAGE := 0.5                        # s
const PART_SCOOTER := 0.35                        # on regarde un peu vers le scooter ...
const DECALE_MAX := 1.2                           # ... m au plus, pour ne jamais perdre le pilote
const RECUL_CHUTE := Vector2(0.8, 0.5)            # m en plus, et par mètre entre le pilote et le scooter
const RECUL_CHUTE_MAX := 2.6
const MONTE_CHUTE := 0.8                          # m
const COTES: Array[float] = [0.6, -0.6, 1.1, -1.1, 1.6, -1.6]    # rad : si le scooter cache le pilote, la caméra passe sur le côté
const PLACE_COTE := 2.8                           # m libres de murs, au moins, pour passer sur le côté
const CACHE_DEPUIS := 0.25                        # s
const ENTRE_DEUX := 1.0                           # s avant de changer encore de côté
const VERS_LE_COTE := Vector2(0.45, 0.9)          # ressort : battements par seconde, amorti
const HAUT_CHUTE := 0.4                           # m : on vise juste au-dessus du corps couché
const CALME_HAUT := 5.0                           # par seconde : ses rebonds ne secouent pas l'image
const CALME_RECUL := 2.5
const AU_SOL := 0.7                               # m : jamais plus bas au-dessus du sol

var pilote_tombe := Callable()                    # () -> où est son bassin. Vide = il est sur le scooter
var points_du_pilote := Callable()                # () -> bassin, dos et cou
var _passage := 0.0                               # 0 = on suit le scooter, 1 = le pilote
var _vise_y := 0.0
var _recul_chute := 0.0
var _cache := 0.0                                 # s depuis que le scooter cache le pilote
var _cote := 0.0                                  # rad : l'angle choisi
var _angle_cote := Ressort.new(VERS_LE_COTE.x, VERS_LE_COTE.y)
var guidon := false
var libre := false
var paysage := false
var champ_arriere := 70.0
var ouverture := 0.0                              # degrés en plus ou en moins, choisis par le joueur
var distance := 6.0
var hauteur := 2.6
var hauteur_choisie := 1                          # place dans HAUTEURS
var distance_choisie := 0                         # place dans DISTANCES
var vibration := 2                                # place dans FORCES

var _bosses := FastNoiseLite.new()
var _chemin := 0.0        # m roulés, pour les secousses
var _cap := 0.0
var mouvement := 2        # place dans REGLAGES.forces
var avance := 0.0         # 0 .. 1 : effet du freinage ; dépasse un peu avant de se calmer
var recule := 0.0         # 0 .. 1 : effet de l'accélération
var _penche := 0.0        # rad : inclinaison du scooter, suivie par le ressort
var _haut := 0.0          # m : bosses et chocs
var _freinage := Ressort.new(REGLAGES.ressort_freinage.x, REGLAGES.ressort_freinage.y)
var _acceleration := Ressort.new(REGLAGES.ressort_acceleration.x, REGLAGES.ressort_acceleration.y)
var _virage := Ressort.new(REGLAGES.ressort_virage.x, REGLAGES.ressort_virage.y)
var _secousse := Ressort.new(REGLAGES.ressort_bosses.x, REGLAGES.ressort_bosses.y)
var _part := 1.0          # part de la distance utilisée
var _tour := 0.0          # vue libre : direction du regard, comptée depuis l'avant du scooter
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
		_cap = lerp_angle(_cap, moto.get_global_transform_interpolated().basis.get_euler().y, poids)
		_placer_librement(moto)
		return
	_suivre_les_forces(moto, poids >= 1.0, get_process_delta_time())
	var vite := smoothstep(VITESSES.x, VITESSES.y, moto.vitesse)
	fov = ouverture + (CHAMP_GUIDON + OUVERTURE_GUIDON * vite if guidon else champ_arriere + OUVERTURE * vite + REGLAGES.ouverture_deg * recule)
	var pose := moto.get_global_transform_interpolated()      # là où la moto est dessinée, même entre deux calculs
	var tourne := pose.basis.get_euler()
	if guidon:
		_cap = tourne.y          # au retour, la vue arrière est déjà bien placée
		var moto_droite := Basis(Vector3.UP, tourne.y) * Basis(Vector3.RIGHT, tourne.x)
		position = pose.origin + moto_droite * Basis(Vector3.BACK, moto.inclinaison) * (YEUX + Vector3.FORWARD * (REGLAGES.tete_avance * avance - REGLAGES.tete_recul * recule) + Vector3.UP * REGLAGES.tete_bosses * _haut + DESCENTE_BOULE * smoothstep(0.0, 1.0, moto.part_boule))
		basis = (moto_droite * Basis(Vector3.UP, REGLAGES.tete_regard * _penche) * Basis(Vector3.BACK, _virage.valeur * REGLAGES.tete_penchee)
				* Basis(Vector3.RIGHT, -deg_to_rad(lerpf(REGARD_BAS_DEG, 6.0, moto.part_boule) + REGLAGES.tete_pique_deg * avance - REGLAGES.tete_cabre_deg * recule)))
		_trembler(moto.vitesse, moto.suspension.rugosite)
		return
	_cap = lerp_angle(_cap, tourne.y, poids)
	var milieu := pose.origin
	var cible := milieu + Vector3(0, VISE, 0)
	var recul_chute := 0.0
	var monte := 0.0
	var cap := _cap
	if pilote_tombe.is_valid():
		var part := _suivre_pilote(milieu)
		recul_chute = _recul_chute * part
		monte = MONTE_CHUTE * part
		var vise := _viser_pilote(milieu)
		milieu = milieu.lerp(vise, part)
		cible = cible.lerp(vise + Vector3(0, HAUT_CHUTE, 0), part)
		_passer_a_cote(cible, _loin_derriere() + recul_chute, _haut_derriere() + monte - HAUT_CHUTE, moto)
		cap += _angle_cote.valeur
	var part_distance := minf(DISTANCES[distance_choisie], 1.0)      # de près, elle bouge moins
	var place := milieu + Vector3(sin(cap), 0.0, cos(cap)) * (recul_chute + _loin_derriere() * lerpf(1.0, RAPPROCHE, vite) - part_distance * (REGLAGES.avance * avance - REGLAGES.recul * recule)) + Vector3(0, _haut + monte + _haut_derriere() - BAISSE_ARRIERE * smoothstep(0.0, 1.0, moto.part_boule), 0)
	if pilote_tombe.is_valid() and moto.hauteur_du_sol.is_valid():
		place.y = maxf(place.y, float(moto.hauteur_du_sol.call(place)) + AU_SOL)
	var libre := _part_libre(cible, place, moto)
	# Se rapproche vite, s'éloigne en douceur, et ne traverse jamais un mur.
	var vers_lui := minf(2.0 * poids, 1.0) if pilote_tombe.is_valid() else sqrt(poids)      # par terre, rien ne presse
	_part = minf(lerpf(_part, libre["large"], poids if libre["large"] > _part else vers_lui), libre["mur"])
	position = cible.lerp(place, _part)
	look_at(cible)
	rotate_y(_penche * REGLAGES.part_regard)
	rotate_object_local(Vector3.RIGHT, deg_to_rad(REGLAGES.cabre_deg * recule - REGLAGES.pique_deg * avance))
	rotate_object_local(Vector3.BACK, _penche * REGLAGES.part_penchee)
	_trembler(moto.vitesse, moto.suspension.rugosite)


func _loin_derriere() -> float:
	return distance * DISTANCES[distance_choisie]


## Plus près, elle descend aussi un peu.
func _haut_derriere() -> float:
	return VISE + (hauteur + HAUTEURS[hauteur_choisie] - VISE) * lerpf(1.0, DISTANCES[distance_choisie], PART_DESCENTE)


## Le pilote est par terre : la caméra va vers lui sans saut. Elle garde sa direction, même s'il roule.
func montrer_pilote(ou_est_il: Callable, ses_points: Callable) -> void:
	pilote_tombe = ou_est_il
	points_du_pilote = ses_points
	_passage = 0.0
	_recul_chute = RECUL_CHUTE.x
	_cache = 0.0
	_cote = 0.0
	_angle_cote.poser(0.0)
	_vise_y = (ou_est_il.call() as Vector3).y


func montrer_scooter() -> void:
	pilote_tombe = Callable()


## Avance le passage et le recul. Rend la part du pilote, de 0 à 1.
func _suivre_pilote(scooter: Vector3) -> float:
	var dt := get_process_delta_time()
	var lui: Vector3 = pilote_tombe.call()
	_passage = move_toward(_passage, 1.0, dt / DUREE_PASSAGE)
	_vise_y = lerpf(_vise_y, lui.y, 1.0 - exp(-CALME_HAUT * dt))
	var voulu := minf(RECUL_CHUTE.x + RECUL_CHUTE.y * lui.distance_to(scooter), RECUL_CHUTE_MAX)
	_recul_chute = lerpf(_recul_chute, voulu, 1.0 - exp(-CALME_RECUL * dt))
	return smoothstep(0.0, 1.0, _passage)


## Le scooter est entre la caméra et lui : on tourne doucement vers le premier angle d'où on le voit mieux.
## S'il est coincé dessous, ou s'il y a des murs, aucun angle ne le montre bien : la caméra reste où elle est.
func _passer_a_cote(cible: Vector3, recul: float, haut: float, moto: MotoPhysique) -> void:
	var dt := get_process_delta_time()
	if _passage >= 1.0:
		var vus := _points_vus(position)
		_cache = _cache + dt if vus < 2 else minf(_cache, 0.0)
		if _cache > CACHE_DEPUIS:
			_cache = -ENTRE_DEUX
			for a: float in COTES:
				var place := cible + Vector3(sin(_cap + a) * recul, haut, cos(_cap + a) * recul)
				var libre: float = _part_libre(cible, place, moto)["large"]
				if libre * cible.distance_to(place) < PLACE_COTE:
					continue
				var vus_de_la := _points_vus(cible.lerp(place, libre))
				if vus_de_la >= 2 and vus_de_la > vus:
					vus = vus_de_la
					_cote = a
	_angle_cote.avancer(_cote, dt)


## Combien de points de son corps on voit de là, sans le scooter devant.
func _points_vus(de: Vector3) -> int:
	var espace := get_world_3d().direct_space_state
	var vus := 0
	for p: Vector3 in points_du_pilote.call():
		if espace.intersect_ray(PhysicsRayQueryParameters3D.create(de, p, ScooterTombe.COUCHE_SCOOTER)).is_empty():
			vus += 1
	return vus


func _viser_pilote(scooter: Vector3) -> Vector3:
	var lui: Vector3 = pilote_tombe.call()
	var vers := Vector3(scooter.x - lui.x, 0.0, scooter.z - lui.z) * PART_SCOOTER
	vers = vers.limit_length(DECALE_MAX)
	return Vector3(lui.x, _vise_y, lui.z) + vers


## Chaque mouvement a son ressort. Freinage : la caméra continue sur sa lancée. Accélération : elle reste derrière.
## Puis elle revient, dépasse un peu et se calme.
func _suivre_les_forces(moto: MotoPhysique, pose_directe: bool, dt: float) -> void:
	var roule := moto.vitesse > 0.5 and not moto.a_terre
	var frein := Ressort.effet(moto.freine, REGLAGES.freinage) if roule else 0.0
	var elan := Ressort.effet(moto.accelere, REGLAGES.acceleration) if roule and not moto.reglages.vitesse_bridee else 0.0
	var virage := moto.inclinaison if roule else 0.0
	var bosse := clampf(moto.suspension.hauteur() * REGLAGES.bosses, -REGLAGES.bosses_max, REGLAGES.bosses_max) if roule else 0.0
	if pose_directe:
		_freinage.poser(frein)
		_acceleration.poser(elan)
		_virage.poser(virage)
		_secousse.poser(bosse)
	else:
		_freinage.avancer(frein, dt)
		_acceleration.avancer(elan, dt)
		_virage.avancer(virage, dt)
		_secousse.avancer(bosse, dt)
	var force := REGLAGES.forces[mouvement]
	avance = _freinage.valeur * force
	recule = _acceleration.valeur * force
	_penche = _virage.valeur * force
	_haut = _secousse.valeur * force


## Le scooter tape quelque chose. perdue : m/s perdus d'un coup.
func cogner(perdue: float) -> void:
	var coup := minf(perdue, REGLAGES.choc_max)
	_freinage.pousser(coup * REGLAGES.coup_avant)
	_secousse.pousser(-coup * REGLAGES.coup_haut)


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
	_tour = 0.0
	_cap = moto.cap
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
		basis = Basis(Vector3.UP, _cap + _tour) * Basis(Vector3.RIGHT, _montee)
		return
	var cible := pose.origin + Vector3(0, CIBLE_LIBRE, 0)
	var ou := _cap + _tour                    # en roulant, la caméra tourne avec le scooter
	var vers := Vector3(sin(ou) * cos(_montee), sin(_montee), cos(ou) * cos(_montee))
	var place := cible + vers * _loin
	place.y = maxf(place.y, pose.origin.y + HAUTEUR_MIN)
	if moto.hauteur_du_sol.is_valid():
		place.y = maxf(place.y, float(moto.hauteur_du_sol.call(place)) + HAUTEUR_MIN)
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
