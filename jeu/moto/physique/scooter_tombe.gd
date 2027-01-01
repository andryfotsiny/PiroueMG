class_name ScooterTombe
extends RigidBody3D
## Le scooter une fois par terre : un vrai objet lourd, que Jolt fait tomber, glisser, tourner et taper les murs.
## MotoPhysique le crée au moment de la chute et l'efface quand on se relève. Même repère que la moto : zéro au sol, entre les roues.

signal cogne(force: float)               # m/s perdus d'un coup
signal touche(lieu: Vector3, normale: Vector3, force: float)      # le même coup, et où
signal retro_casse(cote: int, elan: Vector3, force: float)        # 0 = gauche, 1 = droite ; m/s du rétroviseur à ce moment

const COUCHE_SOL := 8
const COUCHE_SCOOTER := 16
const MASSE := 128.0                     # kg, sans le pilote
const MILIEU := Vector3(0, 0.45, 0.08)   # centre de gravité sans le pilote (estimé)
# Part du poids. Goudron : des essais publiés donnent de 0,26 à 0,61 selon la moto. Terre : estimé, le plastique y creuse
const FROTTE_GOUDRON := 0.45
const FROTTE_TERRE := 0.70
const REBOND := 0.08
const FREIN_TOUR := 0.6                  # par seconde : le tour ralentit (estimé)
const VERS_LE_SOL := 2.8                 # rad/s : il finit de se coucher
const TOUR := Vector2(0.8, 0.12)         # rad/s, et en plus par m/s : l'arrière part vers l'extérieur (estimé)
const LENT := Vector2(0.25, 0.5)         # m/s et rad/s : plus lent, il est arrêté
const DUREE_APPUI := 0.08                # s
const COUP_MINI := 0.7                   # m/s : la gravité et le frottement en changent 0,2 au plus
const DUREE_ARRET := 0.3                 # s sans bouger
const POUSSE_COUCHER := 6.0              # rad/s² : sans pilote ni béquille, il ne reste pas debout
const POUSSE_COINCE := 50.0              # rad/s² de plus par seconde : penché à moitié ou sur la tête, il finit toujours par basculer
const PART_DEBOUT := 0.3                 # encore sur ses roues, il frotte moins : sinon le sol le retient de travers, à moitié penché
const COUCHE := 0.5                      # cosinus de l'angle : au-delà de 60°, il est couché
const DEBOUT_NORMAL := 0.3               # s : le temps d'une chute ordinaire
const DUREE_MAX := 9.0                   # s : au-delà, on le compte arrêté

# Formes simples, mesurées sur le dessin du scooter : milieu, puis demi-taille (m). Avant = -z.
const BLOCS := [
	[Vector3(0, 0.55, 0.38), Vector3(0.20, 0.36, 0.42)],         # selle et arrière
	[Vector3(0, 0.30, 0.52), Vector3(0.26, 0.14, 0.32)],         # moteur et pot
	[Vector3(0, 0.23, -0.10), Vector3(0.19, 0.11, 0.30)],        # plancher
	[Vector3(0, 0.55, -0.52), Vector3(0.18, 0.28, 0.17)],        # tablier
	[Vector3(0, 1.00, -0.33), Vector3(0.37, 0.05, 0.05)],        # guidon
]
const RETROS: Array[Vector3] = [Vector3(-0.265, 1.22, -0.345), Vector3(0.265, 1.22, -0.345)]      # gauche, droite
const DEMI_RETRO := Vector3(0.065, 0.07, 0.025)
const CASSE_RETRO := 3.0                 # m/s : il tape lui-même le sol ou un mur (estimé)
const PART_FROTTE := 0.2                 # en raclant, le coup compte moins (estimé)
const CASSE_SECOUSSE := 10.0             # m/s perdus d'un coup : il casse même sans rien toucher (estimé)
const GUIDON := 4                        # sa place dans BLOCS
const RACLE := 11.0                      # m/s : le guidon racle le sol si vite qu'il tourne, et le rétroviseur du bas casse (estimé)
const AU_MILIEU := 0.10                  # m : un coup si près du milieu secoue les deux
const ROUES: Array[Vector3] = [Vector3(0, 0.24, -0.68), Vector3(0, 0.24, 0.67)]
const TAILLE_ROUE := Vector2(0.24, 0.05)                         # rayon, largeur : étroite, il ne tient pas debout seul

var _hauteur := Callable()
var _adherence := Callable()
var _sol := SolChute.new(COUCHE_SOL)
var appuie := 0.0                        # 0 = en l'air, 1 = il touche le sol ; passe doucement de l'un à l'autre
var contact := Vector3.ZERO              # où il touche le sol
var _avant := Vector3.ZERO               # vitesse au calcul d'avant
var _tournait := Vector3.ZERO            # rad/s, pareil
var _retros: Array[CollisionShape3D] = [null, null]      # vide = déjà cassé
var _depuis := 0.0
var _depuis_lent := 0.0
var _debout_depuis := 0.0
var _cote := 1.0


func _init() -> void:
	mass = MASSE
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = MILIEU
	collision_layer = COUCHE_SCOOTER
	collision_mask = 1 | COUCHE_SOL | CorpsChute.COUCHE_CORPS
	continuous_cd = true
	can_sleep = false
	contact_monitor = true
	max_contacts_reported = 8
	angular_damp = FREIN_TOUR
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.bounce = REBOND
	physics_material_override.friction = FROTTE_GOUDRON
	for b: Array in BLOCS:
		var boite := BoxShape3D.new()
		boite.size = b[1] * 2.0
		_ajouter(boite, Transform3D(Basis.IDENTITY, b[0]))
	for lieu: Vector3 in ROUES:
		var roue := CylinderShape3D.new()
		roue.radius = TAILLE_ROUE.x
		roue.height = TAILLE_ROUE.y
		_ajouter(roue, Transform3D(Basis(Vector3.BACK, PI / 2.0), lieu))


func _ajouter(forme: Shape3D, place: Transform3D) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	c.shape = forme
	c.transform = place
	add_child(c)
	return c


## « pose » : la moto telle qu'elle est dessinée. « cote » : +1 = elle tombe à gauche. « choc » : dernier_choc de la moto, ou vide.
func lancer(ou: Node, pose: Transform3D, elan: Vector3, cote: float, choc: Dictionary, hauteur: Callable, adherence: Callable, retros: Array[bool]) -> void:
	for i in 2:
		if retros[i]:
			var boite := BoxShape3D.new()
			boite.size = DEMI_RETRO * 2.0
			_retros[i] = _ajouter(boite, Transform3D(Basis.IDENTITY, RETROS[i]))
	_cote = cote
	_hauteur = hauteur
	_adherence = adherence
	if not choc.is_empty():
		pose.origin += _sortir_du_mur(pose, choc["lieu"], choc["normale"])
	ou.add_child(_sol)
	ou.add_child(self)
	global_transform = pose
	linear_velocity = elan
	_avant = elan
	contact = lieu_sous(pose.origin)
	angular_velocity = pose.basis.z * cote * VERS_LE_SOL
	if choc.is_empty():
		angular_velocity += Vector3.UP * cote * (TOUR.x + TOUR.y * elan.length())
	_tournait = angular_velocity
	_suivre_le_sol()


## Ses formes dépassent un peu celle de la moto qui roule : on recule pour ne pas partir dans le mur.
func _sortir_du_mur(pose: Transform3D, lieu: Vector3, normale: Vector3) -> Vector3:
	var trop := 0.0
	var tout := BLOCS.duplicate()
	for r: Vector3 in RETROS:
		tout.append([r, DEMI_RETRO])
	for r: Vector3 in ROUES:
		tout.append([r, Vector3(TAILLE_ROUE.y / 2.0, TAILLE_ROUE.x, TAILLE_ROUE.x)])
	for b: Array in tout:
		var axe := pose.basis.inverse() * normale
		var demi: Vector3 = b[1]
		var bord := (pose * (b[0] as Vector3) - lieu).dot(normale) - axe.abs().dot(demi)
		trop = maxf(trop, 0.02 - bord)
	return normale * trop


func effacer() -> void:
	_sol.queue_free()
	queue_free()


func milieu() -> Vector3:
	return global_transform * MILIEU


func arrete() -> bool:
	return _depuis > DUREE_MAX or _depuis_lent > DUREE_ARRET


func _physics_process(dt: float) -> void:
	_depuis += dt
	var debout := absf(global_basis.y.y) > 0.6           # sur ses roues, ou sur la tête
	_debout_depuis = _debout_depuis + dt if debout else 0.0
	if debout:
		angular_velocity += global_basis.z * _cote * (POUSSE_COUCHER + POUSSE_COINCE * maxf(_debout_depuis - DEBOUT_NORMAL, 0.0)) * dt
	var lent := linear_velocity.length() < LENT.x and angular_velocity.length() < LENT.y and not debout
	_depuis_lent = _depuis_lent + dt if lent else 0.0
	_suivre_le_sol()


func lieu_sous(lieu: Vector3) -> Vector3:
	return Vector3(lieu.x, _hauteur.call(lieu) if _hauteur.is_valid() else 0.0, lieu.z)


## Jolt donne les points touchés : on garde le milieu de ceux du sol. Un coup, c'est une vitesse qui change d'un seul calcul.
func _integrate_forces(etat: PhysicsDirectBodyState3D) -> void:
	var somme := Vector3.ZERO
	var nombre := 0
	var fort := -1
	var centre := etat.transform * MILIEU
	var coups := [0.0, 0.0]
	for i in etat.get_contact_count():
		if etat.get_contact_collider_object(i) == _sol:
			somme += etat.get_contact_local_position(i)
			nombre += 1
			if etat.get_contact_local_shape(i) == GUIDON and _avant.length() > RACLE:
				var bas := 0 if etat.transform.basis.x.y > 0.0 else 1
				coups[bas] = maxf(coups[bas], CASSE_RETRO + PART_FROTTE * _avant.length())
		if fort < 0 or etat.get_contact_impulse(i).length() > etat.get_contact_impulse(fort).length():
			fort = i
		for k in 2:
			if _retros[k] != null and shape_owner_get_owner(shape_find_owner(etat.get_contact_local_shape(i))) == _retros[k]:
				coups[k] = maxf(coups[k], _force_du_coup(etat.get_contact_local_position(i) - centre, etat.get_contact_local_normal(i)))
	appuie = move_toward(appuie, 1.0 if nombre > 0 else 0.0, etat.step / DUREE_APPUI)
	if nombre > 0:
		contact = somme / nombre
	var perdu := (etat.linear_velocity - _avant).length()
	if perdu > COUP_MINI:
		cogne.emit(perdu)
		if fort >= 0:
			var lieu := etat.get_contact_local_position(fort)
			touche.emit(lieu, etat.get_contact_local_normal(fort), perdu)
			var x := (etat.transform.affine_inverse() * lieu).x
			for k in 2:
				if perdu > CASSE_SECOUSSE and (absf(x) < AU_MILIEU or (x > 0.0) == (k == 1)):
					coups[k] = maxf(coups[k], perdu)
	for k in 2:
		if coups[k] > CASSE_RETRO and _retros[k] != null:
			_retros[k].set_deferred("disabled", true)
			_retros[k] = null
			retro_casse.emit(k, etat.linear_velocity + etat.angular_velocity.cross(etat.transform.basis * (RETROS[k] - MILIEU)), coups[k])
	_avant = etat.linear_velocity
	_tournait = etat.angular_velocity


## m/s de ce point juste avant de toucher : droit dans l'obstacle, et un peu en raclant.
func _force_du_coup(depuis_le_centre: Vector3, normale: Vector3) -> float:
	var v := _avant + _tournait.cross(depuis_le_centre)
	var droit := maxf(-v.dot(normale), 0.0)
	return droit + PART_FROTTE * v.slide(normale).length()


func _suivre_le_sol() -> void:
	var lieu := milieu()
	_sol.suivre(lieu, _hauteur)
	var sol: float = _adherence.call(lieu) if _adherence.is_valid() else 1.0
	var terre: float = Pneus.SOLS["terre"]
	physics_material_override.friction = (PART_DEBOUT if global_basis.y.y > COUCHE else 1.0) * lerpf(FROTTE_TERRE, FROTTE_GOUDRON, clampf((sol - terre) / (1.0 - terre), 0.0, 1.0))
