class_name PieceCassee
extends RigidBody3D
## Un morceau qui s'est détaché : il vole, rebondit, tape les murs, puis reste par terre sans plus rien coûter.

const COUCHE_SOL := 32
const REBOND := 0.25
const FROTTE := 0.6
const LENT := Vector2(0.08, 0.6)         # m/s et rad/s : plus lent, il est arrêté
const DUREE_ARRET := 0.4                 # s
const DUREE_MAX := 8.0                   # s

var _sol := SolChute.new(COUCHE_SOL)
var _hauteur := Callable()
var _depuis := 0.0
var _depuis_lent := 0.0


## Prend la place de « piece », qui est cachée, avec les pièces fixées dessus. « sort » : m, pour ne pas naître dans le mur.
## À appeler une fois dans la scène.
func partir(piece: MeshInstance3D, portees: Array[MeshInstance3D], kilos: float, sort: Vector3, elan: Vector3, tourne: Vector3, hauteur: Callable) -> void:
	_hauteur = hauteur
	mass = kilos
	collision_layer = 0
	collision_mask = 1 | COUCHE_SOL
	continuous_cd = true
	can_sleep = false
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.bounce = REBOND
	physics_material_override.friction = FROTTE
	var boite := piece.mesh.get_aabb()
	_copier(piece, Transform3D(Basis.IDENTITY, -boite.get_center()))
	for p in portees:
		_copier(p, Transform3D(Basis.IDENTITY, -boite.get_center()) * piece.global_transform.affine_inverse() * p.global_transform)
	var forme := CollisionShape3D.new()
	forme.shape = BoxShape3D.new()
	(forme.shape as BoxShape3D).size = boite.size
	add_child(forme)
	get_parent().add_child(_sol)
	global_transform = piece.global_transform.orthonormalized().translated_local(boite.get_center()).translated(sort)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	reset_physics_interpolation()
	linear_velocity = elan
	angular_velocity = tourne
	_sol.suivre(global_position, hauteur)
	piece.visible = false
	for p in portees:
		p.visible = false


## Le même dessin, rayures comprises, mais ses lampes sont éteintes : elle n'a plus de courant.
func _copier(piece: MeshInstance3D, place: Transform3D) -> void:
	var dessin := piece.duplicate() as MeshInstance3D
	dessin.transform = place
	for i in dessin.get_surface_override_material_count():
		dessin.set_surface_override_material(i, null)
	for enfant in dessin.get_children():
		if enfant is Light3D or (enfant is MeshInstance3D and (enfant as MeshInstance3D).material_override is ShaderMaterial):
			dessin.remove_child(enfant)
			enfant.free()
	add_child(dessin)


func effacer() -> void:
	if is_instance_valid(_sol):
		_sol.queue_free()
	queue_free()


func posee() -> bool:
	return freeze


func _physics_process(dt: float) -> void:
	_sol.suivre(global_position, _hauteur)
	_depuis += dt
	_depuis_lent = _depuis_lent + dt if linear_velocity.length() < LENT.x and angular_velocity.length() < LENT.y else 0.0
	if _depuis_lent > DUREE_ARRET or _depuis > DUREE_MAX:
		freeze = true
		collision_mask = 0
		_sol.queue_free()
		set_physics_process(false)
