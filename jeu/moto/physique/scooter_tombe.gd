class_name ScooterTombe
extends RigidBody3D
## Le scooter une fois par terre : un vrai objet lourd, que Jolt fait tomber, glisser, tourner et taper les murs.
## MotoPhysique le crée au moment de la chute et l'efface quand on se relève. Même repère que la moto : zéro au sol, entre les roues.

signal cogne(force: float)               # m/s perdus d'un coup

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
const DUREE_MAX := 9.0                   # s : au-delà, on le compte arrêté

# Formes simples, mesurées sur le dessin du scooter : milieu, puis demi-taille (m). Avant = -z.
const BLOCS := [
	[Vector3(0, 0.55, 0.38), Vector3(0.20, 0.36, 0.42)],         # selle et arrière
	[Vector3(0, 0.30, 0.52), Vector3(0.26, 0.14, 0.32)],         # moteur et pot
	[Vector3(0, 0.23, -0.10), Vector3(0.19, 0.11, 0.30)],        # plancher
	[Vector3(0, 0.55, -0.52), Vector3(0.18, 0.28, 0.17)],        # tablier
	[Vector3(0, 1.00, -0.33), Vector3(0.37, 0.05, 0.05)],        # guidon
	[Vector3(0, 1.24, -0.34), Vector3(0.32, 0.05, 0.03)],        # rétroviseurs
]
const ROUES: Array[Vector3] = [Vector3(0, 0.24, -0.68), Vector3(0, 0.24, 0.67)]
const TAILLE_ROUE := Vector2(0.24, 0.05)                         # rayon, largeur : étroite, il ne tient pas debout seul

var _hauteur := Callable()
var _adherence := Callable()
var _sol := SolChute.new(COUCHE_SOL)
var appuie := 0.0                        # 0 = en l'air, 1 = il touche le sol ; passe doucement de l'un à l'autre
var contact := Vector3.ZERO              # où il touche le sol
var _avant := Vector3.ZERO               # vitesse au calcul d'avant
var _depuis := 0.0
var _depuis_lent := 0.0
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


func _ajouter(forme: Shape3D, place: Transform3D) -> void:
	var c := CollisionShape3D.new()
	c.shape = forme
	c.transform = place
	add_child(c)


## « pose » : la moto telle qu'elle est dessinée. « cote » : +1 = elle tombe à gauche. « choc » : dernier_choc de la moto, ou vide.
func lancer(ou: Node, pose: Transform3D, elan: Vector3, cote: float, choc: Dictionary, hauteur: Callable, adherence: Callable) -> void:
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
	_suivre_le_sol()


## Ses formes dépassent un peu celle de la moto qui roule : on recule pour ne pas partir dans le mur.
func _sortir_du_mur(pose: Transform3D, lieu: Vector3, normale: Vector3) -> Vector3:
	var trop := 0.0
	var tout := BLOCS.duplicate()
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
	var debout := global_basis.y.y > 0.6
	if debout:
		angular_velocity += global_basis.z * _cote * POUSSE_COUCHER * dt
	var lent := linear_velocity.length() < LENT.x and angular_velocity.length() < LENT.y and not debout
	_depuis_lent = _depuis_lent + dt if lent else 0.0
	_suivre_le_sol()


func lieu_sous(lieu: Vector3) -> Vector3:
	return Vector3(lieu.x, _hauteur.call(lieu) if _hauteur.is_valid() else 0.0, lieu.z)


## Jolt donne les points touchés : on garde le milieu de ceux du sol. Un coup, c'est une vitesse qui change d'un seul calcul.
func _integrate_forces(etat: PhysicsDirectBodyState3D) -> void:
	var somme := Vector3.ZERO
	var nombre := 0
	for i in etat.get_contact_count():
		if etat.get_contact_collider_object(i) == _sol:
			somme += etat.get_contact_local_position(i)
			nombre += 1
	appuie = move_toward(appuie, 1.0 if nombre > 0 else 0.0, etat.step / DUREE_APPUI)
	if nombre > 0:
		contact = somme / nombre
	var perdu := (etat.linear_velocity - _avant).length()
	_avant = etat.linear_velocity
	if perdu > COUP_MINI:
		cogne.emit(perdu)


func _suivre_le_sol() -> void:
	var lieu := milieu()
	_sol.suivre(lieu, _hauteur)
	var sol: float = _adherence.call(lieu) if _adherence.is_valid() else 1.0
	var terre: float = Pneus.SOLS["terre"]
	physics_material_override.friction = lerpf(FROTTE_TERRE, FROTTE_GOUDRON, clampf((sol - terre) / (1.0 - terre), 0.0, 1.0))
