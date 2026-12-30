class_name TerrainPlat
extends MeshInstance3D
## Sol plat provisoire : un grand carré gris qui suit la moto.
## Gris = lieu inconnu, jamais filmé. Il sera remplacé par un vrai relief sur la route.


var _pas := 0.0                          # m : taille de l'image du sol, 0 = sans image


func _ready() -> void:
	var plan := PlaneMesh.new()
	plan.size = Vector2(4000, 4000)
	mesh = plan
	material_override = Materiaux.uni(Color(0.5, 0.5, 0.5))


## Une matière qui se répète. Le sol avance alors d'une image entière à la fois : on ne le voit pas bouger.
func habiller(matiere: StandardMaterial3D, pas: float) -> void:
	matiere.uv1_scale = Vector3.ONE * (mesh as PlaneMesh).size.x / pas
	material_override = matiere
	_pas = pas


func suivre(centre: Vector3) -> void:
	if _pas > 0.0:
		centre = centre.snappedf(_pas)
	position = Vector3(centre.x, 0.0, centre.z)
