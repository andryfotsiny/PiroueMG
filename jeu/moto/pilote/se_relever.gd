class_name SeRelever
extends RefCounted
## Le pilote par terre se relève : de sa pose du moment jusqu'à debout, en 2,5 s.
## Sur le ventre, il se met à quatre pattes, puis un genou au sol. Sur le dos, il s'assoit, puis s'accroupit.
## Les gestes sont calculés, pas copiés d'une vidéo : estimés.
##
## Repère : l'endroit du sol sous son bassin, tourné vers où il va regarder (avant = -z). Mètres et degrés.

const DUREE := 2.5                       # s
const PART_MELANGE := 0.34               # part du temps où il quitte sa pose couchée
const PLACE := Vector2(0.24, 1.25)       # m : rayon et hauteur qu'il lui faut pour être debout
const SOUS_LE_CORPS := 0.45              # m : plus bas que ça, ce n'est pas un mur
const TROP_HAUT := 0.8                   # m : il est posé sur quelque chose, pas par terre
const TOURS := [0.0, 40.0, -40.0, 80.0, -80.0, 130.0, -130.0]      # un mur devant ? Il se tourne
const ECARTS := [0.0, 0.35, 0.7]         # m : emmêlé avec le scooter, il s'en dégage d'abord
const COTES := 8
const EPAISSEUR := {"pelvis": 0.09, "neck_01": 0.07, "head": 0.10, "lowerarm_l": 0.04, "lowerarm_r": 0.04, "hand_l": 0.03, "hand_r": 0.03,
	"calf_l": 0.05, "calf_r": 0.05, "foot_l": 0.045, "foot_r": 0.045}

# Une pose : quand (0 à 1), bassin [hauteur, recul, penché], dos et tête [penchés en plus],
# mains et pieds [côté, hauteur, recul, ...]. Le côté est compté vers l'extérieur. Mains : sens des doigts. Pieds : talon levé.
const VENTRE := [
	{"t": 0.00, "bassin": [0.44, 0.0, 64.0], "dos": 20.0, "tete": -50.0, "main_l": [0.21, 0.07, -0.50, "avant"], "main_r": [0.21, 0.07, -0.50, "avant"], "pied_l": [0.13, 0.14, 0.40, 62.0], "pied_r": [0.12, 0.14, 0.40, 62.0]},
	{"t": 0.38, "bassin": [0.44, 0.0, 60.0], "dos": 20.0, "tete": -40.0, "main_l": [0.21, 0.07, -0.50, "avant"], "main_r": [0.21, 0.07, -0.50, "avant"], "pied_l": [0.13, 0.15, 0.32, 55.0], "pied_r": [0.12, 0.14, 0.40, 62.0]},
	{"t": 0.60, "bassin": [0.46, -0.02, 22.0], "dos": 16.0, "tete": -18.0, "main_l": [0.17, 0.57, -0.33, "avant"], "main_r": [0.27, 0.42, -0.28, "bas"], "pied_l": [0.14, 0.07, -0.36, 0.0], "pied_r": [0.12, 0.14, 0.40, 62.0]},
	{"t": 0.79, "bassin": [0.66, -0.18, 26.0], "dos": 18.0, "tete": -24.0, "main_l": [0.17, 0.62, -0.50, "avant"], "main_r": [0.27, 0.56, -0.44, "bas"], "pied_l": [0.14, 0.07, -0.36, 0.0], "pied_r": [0.12, 0.16, 0.16, 42.0]},
	{"t": 0.96, "bassin": [0.885, -0.31, 1.0], "dos": 2.0, "tete": 0.0, "main_l": [0.27, 0.85, -0.35, "bas"], "main_r": [0.27, 0.85, -0.35, "bas"], "pied_l": [0.13, 0.07, -0.36, 0.0], "pied_r": [0.12, 0.07, -0.28, 0.0]},
]
const DOS := [
	{"t": 0.00, "bassin": [0.11, 0.0, -24.0], "dos": 4.0, "tete": 16.0, "main_l": [0.28, 0.06, 0.26, "arriere"], "main_r": [0.28, 0.06, 0.26, "arriere"], "pied_l": [0.13, 0.07, -0.50, 0.0], "pied_r": [0.13, 0.07, -0.50, 0.0]},
	{"t": 0.38, "bassin": [0.11, 0.0, -14.0], "dos": 16.0, "tete": 8.0, "main_l": [0.28, 0.06, 0.24, "arriere"], "main_r": [0.28, 0.06, 0.24, "arriere"], "pied_l": [0.13, 0.07, -0.48, 0.0], "pied_r": [0.13, 0.07, -0.48, 0.0]},
	{"t": 0.60, "bassin": [0.34, -0.32, 40.0], "dos": 24.0, "tete": -34.0, "main_l": [0.20, 0.36, -0.98, "avant"], "main_r": [0.20, 0.36, -0.98, "avant"], "pied_l": [0.13, 0.07, -0.48, 0.0], "pied_r": [0.13, 0.07, -0.48, 0.0]},
	{"t": 0.79, "bassin": [0.66, -0.42, 30.0], "dos": 16.0, "tete": -26.0, "main_l": [0.19, 0.58, -0.76, "avant"], "main_r": [0.19, 0.58, -0.76, "avant"], "pied_l": [0.13, 0.07, -0.48, 0.0], "pied_r": [0.13, 0.07, -0.48, 0.0]},
	{"t": 0.96, "bassin": [0.885, -0.47, 1.0], "dos": 2.0, "tete": 0.0, "main_l": [0.27, 0.85, -0.51, "bas"], "main_r": [0.27, 0.85, -0.51, "bas"], "pied_l": [0.13, 0.07, -0.48, 0.0], "pied_r": [0.13, 0.07, -0.48, 0.0]},
]

var sur_le_dos := false
var repere := Transform3D.IDENTITY       # où le placer dans le monde
var temps := 0.0

var _sk: Skeleton3D
var _membres: MembresPilote
var _mains: Dictionary                   # pilote.gd : repère de chaque main
var _tourner: Callable
var _hauteur: Callable
var _poses: Array
var _depart_bassin := Transform3D.IDENTITY               # dans le repère
var _depart: Array[Quaternion] = []      # chaque os, par rapport à son parent


func _init(squelette: Skeleton3D, membres: MembresPilote, mains: Dictionary, tourner: Callable) -> void:
	_sk = squelette
	_membres = membres
	_mains = mains
	_tourner = tourner


## À appeler quand il est encore couché. Faux s'il n'a pas la place.
func preparer(corps: CorpsChute, hauteur: Callable) -> bool:
	_hauteur = hauteur if hauteur.is_valid() else func(_lieu: Vector3) -> float: return 0.0      # la piste est plate
	var os := corps.places()
	var bassin: Transform3D = os["pelvis"]
	var sol: float = _hauteur.call(bassin.origin)
	if bassin.origin.y - sol > TROP_HAUT:
		return false
	var dos: Basis = (os["spine_01"] as Transform3D).basis * _sk.get_bone_global_rest(_sk.find_bone("spine_01")).basis.inverse()
	var ventre := -dos.z                                 # où regarde sa poitrine
	sur_le_dos = ventre.y > 0.25
	_poses = DOS if sur_le_dos else VENTRE
	var vers := dos.y * (-1.0 if sur_le_dos else 1.0)    # sur le ventre : vers sa tête ; sur le dos : vers ses pieds
	if Vector2(vers.x, vers.z).length() < 0.35:          # presque assis ou debout
		vers = ventre
	var cap := atan2(-vers.x, -vers.z)
	var pied := Vector3(bassin.origin.x, sol, bassin.origin.z)
	for ecart: float in ECARTS:
		for i in COTES if ecart > 0.0 else 1:
			var ou := pied + Vector3(0.0, 0.0, -ecart).rotated(Vector3.UP, cap + TAU * i / COTES)
			if _mur_entre(pied, ou):
				continue
			ou.y = _hauteur.call(ou)
			for tour: float in TOURS:
				repere = Transform3D(Basis(Vector3.UP, cap + deg_to_rad(tour)), ou)
				if _a_la_place():
					_garder_depart(os)
					temps = 0.0
					return true
	return false


func _mur_entre(a: Vector3, b: Vector3) -> bool:
	var haut := Vector3.UP * SOUS_LE_CORPS
	return a != b and not _sk.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a + haut, b + haut, 1)).is_empty()


## Un mur ou le scooter le gêne, là où il sera debout ou en chemin ?
func _a_la_place() -> bool:
	var espace := _sk.get_world_3d().direct_space_state
	var forme := CylinderShape3D.new()
	forme.radius = PLACE.x
	forme.height = PLACE.y
	var essai := PhysicsShapeQueryParameters3D.new()
	essai.shape = forme
	essai.collision_mask = 1 | ScooterTombe.COUCHE_SCOOTER
	var arrivee: float = _poses[-1]["bassin"][1]
	for part: float in [0.0, 0.5, 1.0]:
		var ou := repere * Vector3(0.0, 0.0, arrivee * part)
		ou.y = float(_hauteur.call(ou)) + SOUS_LE_CORPS + PLACE.y / 2.0
		essai.transform = Transform3D(Basis.IDENTITY, ou)
		if not espace.intersect_shape(essai, 1).is_empty():
			return false
	return true


## Ses os physiques donnent sa pose. Les autres os n'ont pas bougé depuis la chute.
func _garder_depart(os: Dictionary) -> void:
	_depart_bassin = repere.affine_inverse() * (os["pelvis"] as Transform3D)
	var monde: Array[Basis] = []
	_depart.clear()
	for i in _sk.get_bone_count():
		var parent := _sk.get_bone_parent(i)
		var avant := monde[parent] if parent >= 0 else repere.basis
		var nom := _sk.get_bone_name(i)
		var ici: Basis = (os[nom] as Transform3D).basis.orthonormalized() if os.has(nom) else avant * Basis(_sk.get_bone_pose_rotation(i))
		monde.append(ici)
		_depart.append((avant.inverse() * ici).get_rotation_quaternion())


func fini() -> bool:
	return temps >= DUREE


func avancer(dt: float) -> void:
	temps = minf(temps + dt, DUREE)
	var part := temps / DUREE
	var k := 0
	while k < _poses.size() - 2 and part > _poses[k + 1]["t"]:
		k += 1
	var autour: Array = [_poses[maxi(k - 1, 0)], _poses[k], _poses[k + 1], _poses[mini(k + 2, _poses.size() - 1)]]
	var u := clampf((part - autour[1]["t"]) / (autour[2]["t"] - autour[1]["t"]), 0.0, 1.0)
	_poser(autour, u)
	_melanger(smoothstep(0.0, PART_MELANGE, part))
	_sortir_du_sol()


## Entre deux poses, sans s'arrêter à chacune.
func _entre(autour: Array, nom: String, i: int, u: float) -> float:
	var v := autour.map(func(p: Dictionary) -> float: return p[nom][i])
	return cubic_interpolate(v[1], v[2], v[0], v[3], u)


func _poser(autour: Array, u: float) -> void:
	var penche := _entre(autour, "bassin", 2, u)
	var i := _sk.find_bone("pelvis")
	var repos := _sk.get_bone_global_rest(i).basis
	_sk.set_bone_pose(i, _sk.get_bone_global_rest(0).affine_inverse()
			* Transform3D(_avant(penche) * repos, Vector3(0.0, _entre(autour, "bassin", 0, u), _entre(autour, "bassin", 1, u))))
	var dos := lerpf(autour[1]["dos"], autour[2]["dos"], smoothstep(0.0, 1.0, u))
	for os: String in ["spine_01", "spine_02", "spine_03"]:
		_tourner.call(os, _avant(dos / 3.0))
	var tete := lerpf(autour[1]["tete"], autour[2]["tete"], smoothstep(0.0, 1.0, u))
	for os: String in ["neck_01", "head"]:
		_tourner.call(os, _avant(tete / 2.0))
	for c: String in ["_l", "_r"]:
		var s := -1.0 if c == "_l" else 1.0
		_tourner.call("clavicle" + c, Basis.IDENTITY)
		var main: MembresPilote.Membre = _membres.membres["bras" + c]
		main.cible = _au_sol(Vector3(s * _entre(autour, "main" + c, 0, u), maxf(_entre(autour, "main" + c, 1, u), 0.05), _entre(autour, "main" + c, 2, u)))
		main.tour = Basis(_sens_main(autour[1]["main" + c][3], c).slerp(_sens_main(autour[2]["main" + c][3], c), smoothstep(0.0, 1.0, u)))
		main.pli = Vector3(s * 0.75, main.cible.y + 0.35, main.cible.z + 0.45)
		var pied: MembresPilote.Membre = _membres.membres["jambe" + c]
		pied.cible = _au_sol(Vector3(s * _entre(autour, "pied" + c, 0, u), maxf(_entre(autour, "pied" + c, 1, u), 0.07), _entre(autour, "pied" + c, 2, u)))
		var talon := maxf(_entre(autour, "pied" + c, 3, u), 0.0)
		pied.tour = Basis(Vector3.UP, -s * deg_to_rad(8.0)) * _avant(talon)
		pied.pli = Vector3(s * 0.16, pied.cible.y + 0.6 - 0.9 * talon / 60.0, pied.cible.z - 0.9)
	_membres._process_modification_with_delta(0.0)


static func _avant(degres: float) -> Basis:
	return Basis(Vector3.RIGHT, -deg_to_rad(degres))


## La route penche : une main ou un pied se pose sur le sol qui est dessous.
func _au_sol(lieu: Vector3) -> Vector3:
	return lieu + Vector3.UP * (float(_hauteur.call(repere * lieu)) - repere.origin.y)


func _sens_main(sens: String, c: String) -> Quaternion:
	var s := -1.0 if c == "_l" else 1.0
	var doigts := Vector3.FORWARD
	var pouce := Vector3(-s, 0.0, 0.0)
	match sens:
		"arriere":
			doigts = Vector3.BACK
			pouce = Vector3(s, 0.0, 0.0)
		"bas":
			doigts = Vector3.DOWN
			pouce = Vector3.FORWARD
	return (Basis(doigts, pouce, doigts.cross(pouce)) * (_mains[c]["repere"] as Basis).transposed()).get_rotation_quaternion()


## Au début il quitte doucement sa pose couchée.
func _melanger(part: float) -> void:
	if part >= 1.0:
		return
	for i in _sk.get_bone_count():
		_sk.set_bone_pose_rotation(i, _depart[i].slerp(_sk.get_bone_pose_rotation(i), part))
	var b := _sk.find_bone("pelvis")
	var racine := _sk.get_bone_global_pose(0)
	var voulu := racine * _sk.get_bone_pose(b)
	_sk.set_bone_pose_position(b, racine.affine_inverse() * _depart_bassin.origin.lerp(voulu.origin, part))


## Rien ne s'enfonce : s'il le faut, tout le corps monte un peu.
func _sortir_du_sol() -> void:
	var monte := 0.0
	for nom: String in EPAISSEUR:
		var ou := _sk.get_bone_global_pose(_sk.find_bone(nom)).origin
		monte = maxf(monte, _au_sol(Vector3(ou.x, EPAISSEUR[nom], ou.z)).y - ou.y)
	if monte > 0.0:
		var b := _sk.find_bone("pelvis")
		var racine := _sk.get_bone_global_pose(0)
		_sk.set_bone_pose_position(b, _sk.get_bone_pose_position(b) + racine.basis.inverse() * Vector3(0.0, monte, 0.0))
