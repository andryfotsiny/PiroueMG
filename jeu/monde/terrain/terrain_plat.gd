class_name TerrainPlat
extends MeshInstance3D
## Sol plat provisoire : un grand carré gris qui suit la moto.
## Gris = lieu inconnu, jamais filmé. Il sera remplacé par un vrai relief sur la route.


func _ready() -> void:
	var plan := PlaneMesh.new()
	plan.size = Vector2(4000, 4000)
	mesh = plan
	material_override = Materiaux.uni(Color(0.5, 0.5, 0.5))


## Une matière qui se repère dans le monde : le sol suit la moto sans qu'on le voie bouger.
func habiller(matiere: Material) -> void:
	material_override = matiere


func suivre(centre: Vector3) -> void:
	position = Vector3(centre.x, 0.0, centre.z)
