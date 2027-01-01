class_name Retroviseurs
extends Node
## Les deux rétroviseurs montrent vraiment ce qui est derrière, dans la vue guidon seulement.
## Chaque glace demande de dessiner la cour une fois de plus : petite image, et une glace à la fois.

const IMAGE := Vector2i(224, 288)
const CHAMP := 34.0                      # degrés, de haut en bas (estimé)
const VERS_DEHORS := 0.20                # les glaces regardent un peu vers l'extérieur
const VERS_LE_BAS := 0.05
const DECOR := 1

var actif := false                       # l'option du menu
var vue_guidon := false

var _direction: Node3D
var _glaces: Array[MeshInstance3D] = []  # gauche, droite ; vide = cassée
var _posee := false
var _surface := -1
var _ecrans: Array[SubViewport] = []
var _cameras: Array[Camera3D] = []
var _milieux: Array[Vector3] = []
var _matiere := ShaderMaterial.new()
var _tour := 0


## glaces : gauche, droite. Leur repère est celui du guidon.
func installer(direction: Node3D, glaces: Array[MeshInstance3D]) -> void:
	_direction = direction
	_glaces = glaces
	var droite := glaces[1].mesh
	for i in droite.get_surface_count():
		if droite.surface_get_material(i).resource_name == "miroir":
			_surface = i
	var boite := Rect2()
	var fond := 0.0
	for p: Vector3 in droite.surface_get_arrays(_surface)[Mesh.ARRAY_VERTEX]:
		boite = Rect2(p.x, p.y, 0, 0) if boite == Rect2() else boite.expand(Vector2(p.x, p.y))
		fond = p.z
	_matiere.shader = preload("res://moto/visuel/retroviseur.gdshader")
	_matiere.set_shader_parameter("cadre", Vector4(boite.position.x, boite.end.x, boite.position.y, boite.end.y))
	for cote: float in [-1.0, 1.0]:
		var ecran := SubViewport.new()
		ecran.size = IMAGE
		ecran.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(ecran)
		var camera := Camera3D.new()
		camera.fov = CHAMP
		camera.cull_mask = DECOR             # sans le scooter ni le pilote
		camera.far = 200.0
		ecran.add_child(camera)
		_ecrans.append(ecran)
		_cameras.append(camera)
		_milieux.append(Vector3(cote * boite.get_center().x, boite.get_center().y, fond + 0.02))
		_matiere.set_shader_parameter("image_gauche" if cote < 0.0 else "image_droite", ecran.get_texture())


## Il casse : rend la pièce, avec sa glace ordinaire. cote : 0 = gauche, 1 = droite.
func enlever(cote: int) -> MeshInstance3D:
	var piece := _glaces[cote]
	piece.set_surface_override_material(_surface, null)
	_glaces[cote] = null
	return piece


func glaces() -> Array[MeshInstance3D]:
	return _glaces


## Scooter réparé : les deux sont de nouveau là.
func remettre(glaces: Array[MeshInstance3D]) -> void:
	_glaces = glaces
	_posee = false


func _process(_dt: float) -> void:
	var montre := actif and vue_guidon
	var posee := _posee
	if montre != posee:
		_posee = montre
		for glace in _glaces:
			if glace != null:
				glace.set_surface_override_material(_surface, _matiere if montre else null)
	if not montre:
		return
	_tour = 1 - _tour
	for i in 2 if not posee else 1:          # au début on remplit les deux glaces
		var k := (_tour + i) % 2
		if _glaces[k] == null:
			continue
		var cote := -1.0 if k == 0 else 1.0
		var repere := _direction.get_global_transform_interpolated()      # là où il est dessiné
		var vers := repere.basis * Vector3(cote * VERS_DEHORS, -VERS_LE_BAS, 1.0)
		_cameras[k].look_at_from_position(repere * _milieux[k], repere * _milieux[k] + vers, repere.basis.y)
		_ecrans[k].render_target_update_mode = SubViewport.UPDATE_ONCE
