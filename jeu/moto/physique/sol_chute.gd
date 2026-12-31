class_name SolChute
extends StaticBody3D
## Un sol plat et solide sous ce qui tombe : le pilote et le scooter ont chacun le leur.
## La route n'a pas de sol solide : celui-ci suit, à la hauteur et à la pente de la route.

const ECART := 0.6                       # m : la pente est lue de chaque côté


func _init(couche: int) -> void:
	collision_layer = couche
	collision_mask = 0
	var matiere := PhysicsMaterial.new()
	matiere.friction = 1.0               # le frottement est réglé par ce qui glisse dessus
	physics_material_override = matiere
	var forme := CollisionShape3D.new()
	forme.shape = WorldBoundaryShape3D.new()
	add_child(forme)


## hauteur : (lieu) -> m. Vide = tout est plat.
func suivre(lieu: Vector3, hauteur: Callable) -> void:
	var ici := Vector3(lieu.x, 0.0, lieu.z)
	var haut := Vector3.UP
	if hauteur.is_valid():
		ici.y = hauteur.call(lieu)
		var x: float = hauteur.call(lieu + Vector3(ECART, 0, 0)) - hauteur.call(lieu - Vector3(ECART, 0, 0))
		var z: float = hauteur.call(lieu + Vector3(0, 0, ECART)) - hauteur.call(lieu - Vector3(0, 0, ECART))
		haut = Vector3(-x, ECART * 2.0, -z).normalized()
	var cote := haut.cross(Vector3.BACK).normalized()
	global_transform = Transform3D(Basis(cote, haut, cote.cross(haut)), ici)
