class_name TerrainPlat
extends MeshInstance3D
## Sol plat provisoire : un grand carré vert qui suit la moto.
## Il sera remplacé par le sol de la cour, puis par un vrai relief.


func _ready() -> void:
	var plan := PlaneMesh.new()
	plan.size = Vector2(4000, 4000)
	mesh = plan
	material_override = Materiaux.uni(Color(0.28, 0.5, 0.25))


func suivre(centre: Vector3) -> void:
	position = Vector3(centre.x, 0.0, centre.z)
