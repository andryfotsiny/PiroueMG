class_name CorpsChute
extends Node
## Le corps du pilote quand il tombe : 15 morceaux tenus par des articulations, 65 kg en tout.
## Construit au moment de la chute, effacé après. Le nombre de calculs de Jolt (project.godot) empêche les bras de se tordre. Les os physiques sont ceux de Godot (PhysicalBone3D).
## Un sol plat le suit (SolChute).
## Poids, tailles et limites : estimés.

signal cogne(force: float)               # m/s perdus d'un coup par le bassin, la poitrine ou la tête

const COUCHE_CORPS := 2
const COUCHE_SOL := 4
const FROTTE := 0.6
const REBOND := 0.05
const VITESSE_MAX := 32.0                # m/s
const CALME := 0.35                      # m/s : plus lent, il ne bouge plus
const DUREE_CALME := 0.5                 # s
const PRESQUE_CALME := 0.9               # m/s : assez lent pour commencer à se relever
const SANS_TOUCHER := 0.5                # s : au début, il ne touche pas le scooter
const COUP_MINI := 1.5                   # m/s
const MARGE := 0.04                      # m
# Les seuls qui touchent le scooter : un bras ou une jambe coincés dessous se tordrait
const TOUCHENT := ["pelvis", "spine_01", "neck_01"]

# os : [kg, rayon, longueur, milieu sur l'os, axe principal de l'articulation, limites en degrés : mini et maxi, puis les deux autres axes]
# L'axe principal est donné dans la pose debout, bras à moitié ouverts (avant = -z). + = plier.
const MORCEAUX := {
	"pelvis": [10.0, 0.13, 0.34, 0.03],
	"spine_01": [16.8, 0.145, 0.46, 0.24, Vector3.LEFT, -20.0, 65.0, 25.0, 25.0],
	"neck_01": [6.0, 0.145, 0.30, 0.17, Vector3.LEFT, -50.0, 45.0, 40.0, 30.0],
	"upperarm": [1.9, 0.045, 0.26, 0.12, Vector3.RIGHT, -50.0, 110.0, 50.0, 50.0],
	"lowerarm": [1.6, 0.038, 0.26, 0.13, Vector3.ZERO, -45.0, 95.0, 4.0, 4.0],
	"hand": [1.0, 0.035, 0.16, 0.07, Vector3.ZERO, -60.0, 60.0, 45.0, 30.0],
	"thigh": [6.5, 0.070, 0.40, 0.20, Vector3.RIGHT, -20.0, 120.0, 35.0, 40.0],
	"calf": [3.8, 0.050, 0.42, 0.20, Vector3.LEFT, 3.0, 135.0, 4.0, 4.0],
	"foot": [1.3, 0.040, 0.22, 0.08, Vector3.RIGHT, -45.0, 35.0, 15.0, 15.0],
}

const SANS_MORCEAU := ["spine_02", "spine_03", "clavicle_l", "clavicle_r"]

var morceaux := {}                       # nom de l'os -> PhysicalBone3D
var _reperes := {}                       # nom de l'os -> [parent, repère de l'articulation debout, limites]
var _sk: Skeleton3D
var _simulateur: PhysicalBoneSimulator3D
var _dessin: OsDessines                  # après le simulateur : les os glissent entre deux calculs, et ne s'étirent pas
var _sol: SolChute
var _scooter: ScooterTombe
var _dedans: Array = []                  # morceaux qui ne touchent pas encore le scooter
var _depuis_lance := 0.0
var _avant := {}                         # morceau du tronc -> vitesse au calcul d'avant
var _hauteur := Callable()
var _depuis_calme := 0.0
var _vite := 0.0                          # m/s du morceau le plus rapide
var _debout := {}                        # nom de l'os -> sa place debout, dans le squelette


## « elan » : m/s de tout le corps. « tourne » : rad/s, une petite rotation autour du bassin.
func lancer(squelette: Skeleton3D, hauteur: Callable, scooter: ScooterTombe, elan: Vector3, tourne: Vector3) -> void:
	_sk = squelette
	_hauteur = hauteur
	_depuis_calme = 0.0
	_vite = elan.length()
	_scooter = scooter
	_depuis_lance = 0.0
	_sol = SolChute.new(COUCHE_SOL)
	add_child(_sol)
	_sol.suivre(_sk.global_position, _hauteur)
	var poses: Array[Transform3D] = []
	for i in _sk.get_bone_count():
		poses.append(_sk.get_bone_pose(i))
	_sk.reset_bone_poses()                               # les articulations se règlent debout ...
	for nom: String in SANS_MORCEAU:                     # ... mais ces os gardent leur pli : aucun morceau ne les bouge
		_sk.set_bone_pose(_sk.find_bone(nom), poses[_sk.find_bone(nom)])
	_simulateur = PhysicalBoneSimulator3D.new()
	_sk.add_child(_simulateur)
	_ajouter("pelvis", "")
	_ajouter("spine_01", "pelvis")
	_ajouter("neck_01", "spine_01")
	for c: String in ["_l", "_r"]:
		_ajouter("upperarm" + c, "spine_01")
		_ajouter("lowerarm" + c, "upperarm" + c)
		_ajouter("hand" + c, "lowerarm" + c)
		_ajouter("thigh" + c, "pelvis")
		_ajouter("calf" + c, "thigh" + c)
		_ajouter("foot" + c, "calf" + c)
	for i in poses.size():
		_sk.set_bone_pose(i, poses[i])
	_dessin = OsDessines.new()
	_sk.add_child(_dessin)
	_dessin.commencer(places())
	_simulateur.physical_bones_start_simulation()
	elan = elan.limit_length(VITESSE_MAX)
	var milieu := (morceaux["pelvis"] as PhysicalBone3D).global_position
	for m: PhysicalBone3D in morceaux.values():
		m.add_collision_exception_with(scooter)
		scooter.add_collision_exception_with(m)
		PhysicsServer3D.body_set_enable_continuous_collision_detection(m.get_rid(), true)
		m.linear_velocity = elan + tourne.cross(m.global_position - milieu)
		m.angular_velocity = tourne
	_dedans = TOUCHENT.duplicate()
	for nom: String in TOUCHENT:
		_avant[nom] = (morceaux[nom] as PhysicalBone3D).linear_velocity


func arreter() -> void:
	if _simulateur != null:
		_simulateur.physical_bones_stop_simulation()
		_sk.remove_child(_simulateur)
		_simulateur.queue_free()
		_dessin.queue_free()
		_simulateur = null
		_sk.reset_bone_poses()
	if _sol != null:
		_sol.queue_free()
		_sol = null
	morceaux.clear()


func actif() -> bool:
	return _simulateur != null


func calme() -> bool:
	return not actif() or _depuis_calme >= DUREE_CALME


func presque_calme() -> bool:
	return not actif() or _vite < PRESQUE_CALME


## Où on voit son bassin.
func bassin() -> Vector3:
	return _dessin.bassin()


## Où sont ses os dans le monde, là où la chute les a mis : nom -> Transform3D.
func places() -> Dictionary:
	var liste := {}
	for nom: String in morceaux:
		var m := morceaux[nom] as PhysicalBone3D
		liste[nom] = m.global_transform * m.body_offset.affine_inverse()
	return liste


func _ajouter(nom: String, parent: String) -> void:
	var c := nom.right(2) if nom.right(2) in ["_l", "_r"] else ""
	var o: Array = MORCEAUX[nom.trim_suffix(c)]
	var debout := _sk.get_bone_global_pose(_sk.find_bone(nom))
	_debout[nom] = debout
	var place := Transform3D(Basis.IDENTITY, Vector3(0, o[3], 0))
	var m := PhysicalBone3D.new()
	m.name = nom
	m.bone_name = nom
	m.mass = o[0]
	m.friction = FROTTE
	m.bounce = REBOND
	m.linear_damp = 0.05
	m.angular_damp = 4.0
	m.collision_layer = COUCHE_CORPS                     # les morceaux ne se touchent pas entre eux
	m.collision_mask = 1 | COUCHE_SOL | ScooterTombe.COUCHE_SCOOTER
	m.body_offset = place
	var forme := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = o[1]
	capsule.height = maxf(o[2], o[1] * 2.0)
	forme.shape = capsule
	if nom == "pelvis":
		forme.rotation.z = PI / 2.0
	m.add_child(forme)
	if parent != "":
		var axe: Vector3 = o[4]
		if axe == Vector3.ZERO:                          # coude, poignet : l'axe qui plie le bras
			var haut: Vector3 = _debout["upperarm" + c].basis.y
			axe = haut.cross(_sk.get_bone_global_pose(_sk.find_bone("lowerarm" + c)).basis.y).normalized()
		var long := debout.basis.y.slide(axe).normalized()
		var repere := Basis(axe, long, axe.cross(long))
		m.joint_type = PhysicalBone3D.JOINT_TYPE_6DOF
		m.joint_offset = Transform3D(debout.basis.inverse() * repere, Vector3(0, -o[3], 0))
		var limites := [Vector2(o[5], o[6]), Vector2(-o[7], o[7]), Vector2(-o[8], o[8])]
		for k in 3:
			var debut := "joint_constraints/%s/" % ["x", "y", "z"][k]
			m.set(debut + "angular_limit_lower", -limites[k].y)      # Godot compte ces angles dans l'autre sens
			m.set(debut + "angular_limit_upper", -limites[k].x)
		_reperes[nom] = [parent, repere, limites]
	morceaux[nom] = m
	_simulateur.add_child(m)


## Degrés pliés sur les trois axes d'une articulation, depuis la pose debout. Sert aux essais.
func angles(nom: String) -> Vector3:
	var r: Array = _reperes[nom]
	var enfant := (morceaux[nom] as PhysicalBone3D).global_basis * (_debout[nom] as Transform3D).basis.inverse()
	var parent := (morceaux[r[0]] as PhysicalBone3D).global_basis * (_debout[r[0]] as Transform3D).basis.inverse()
	var repere: Basis = r[1]
	var q := (repere.inverse() * parent.inverse() * enfant * repere).get_rotation_quaternion()
	if q.w < 0.0:
		q = -q
	var torsion := Quaternion(q.x, 0, 0, q.w).normalized()
	var reste := q * torsion.inverse()
	return Vector3(rad_to_deg(2.0 * atan2(torsion.x, torsion.w)), rad_to_deg(2.0 * atan2(reste.y, reste.w)), rad_to_deg(2.0 * atan2(reste.z, reste.w)))


func limites(nom: String) -> Array:
	return _reperes[nom][2]


## m entre les deux bouts d'une articulation : zéro si elle ne s'étire pas.
func etire(nom: String) -> float:
	var enfant := morceaux[nom] as PhysicalBone3D
	var bout := enfant.global_transform * enfant.joint_offset.origin
	var parent: String = _reperes[nom][0]
	var p := morceaux[parent] as PhysicalBone3D
	var os_parent := p.global_transform * p.body_offset.affine_inverse()
	var ou := (_debout[parent] as Transform3D).affine_inverse() * (_debout[nom] as Transform3D).origin
	return bout.distance_to(os_parent * ou)


## Au début, il traverse le scooter : il est assis dessus. Un morceau le touche dès qu'il en est sorti.
func _toucher_le_scooter() -> void:
	var espace := _sk.get_world_3d().direct_space_state
	for nom: String in _dedans.duplicate():
		var m := morceaux[nom] as PhysicalBone3D
		var forme := m.get_child(0) as CollisionShape3D
		var essai := PhysicsShapeQueryParameters3D.new()
		essai.shape = forme.shape
		essai.transform = m.global_transform * forme.transform
		essai.margin = MARGE
		essai.collision_mask = ScooterTombe.COUCHE_SCOOTER
		if espace.intersect_shape(essai, 1).is_empty():
			m.remove_collision_exception_with(_scooter)
			_scooter.remove_collision_exception_with(m)
			_dedans.erase(nom)


func _physics_process(dt: float) -> void:
	if not actif():
		return
	_dessin.avancer(places())
	_sol.suivre((morceaux["pelvis"] as PhysicalBone3D).global_position, _hauteur)
	_depuis_lance += dt
	if _depuis_lance > SANS_TOUCHER and not _dedans.is_empty() and is_instance_valid(_scooter):
		_toucher_le_scooter()
	var coup := 0.0
	for nom: String in TOUCHENT:
		var v := (morceaux[nom] as PhysicalBone3D).linear_velocity
		coup = maxf(coup, v.distance_to(_avant[nom]))
		_avant[nom] = v
	if coup > COUP_MINI:
		cogne.emit(coup)
	var vite := 0.0
	for m: PhysicalBone3D in morceaux.values():
		vite = maxf(vite, m.linear_velocity.length())
	_vite = vite
	_depuis_calme = _depuis_calme + dt if vite < CALME else 0.0
