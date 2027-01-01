class_name CarteRonde
extends Control
## La carte ronde de la course : elle tourne avec le scooter et montre la route devant lui, penchée.
## Le dessin est fait par carte_ronde.gdshader ; ici on prépare la route une fois, puis on donne la place du scooter.

const OMBRE := preload("res://interface/compteur/carte_ronde.gdshader")
const RAYON := 100.0
const RECUL := 70.0                      # m, comme dans le dessin (carte_ronde.gdshader)
const PRES := 14.0
const FOCALE := 86.0
const HAUTEUR := 128.0
const HORIZON := -86.0

var _milieu := Vector2(RAYON, RAYON)
var _route := MeshInstance2D.new()
var _matiere := ShaderMaterial.new()
var _dessus := Control.new()             # le cercle et la flèche
var _nord := StyleCompteur.etiquette(20, StyleCompteur.BLANC, HORIZONTAL_ALIGNMENT_CENTER)
var _bornes: Array[Control] = []
var _lieux: Array[Vector2] = []          # une par borne
var _metres_bornes: Array[float] = []


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(2.0 * RAYON, 2.0 * RAYON)
	_matiere.shader = OMBRE
	_matiere.set_shader_parameter("rayon", RAYON)
	for c: Array in [["bleu", StyleCompteur.BLEU], ["rose", StyleCompteur.ROSE]]:
		_matiere.set_shader_parameter(c[0], Vector3(c[1].r, c[1].g, c[1].b))
	_route.material = _matiere
	_route.position = _milieu
	add_child(_route)
	_dessus.mouse_filter = MOUSE_FILTER_IGNORE
	_dessus.draw.connect(_dessiner_dessus)
	add_child(_dessus)
	_nord.text = "N"
	_nord.size = Vector2(24, 24)
	add_child(_nord)


## « points » : le milieu de la route, en mètres (x, z). « rang_depart » : le point du kilomètre 0.
func preparer(points: PackedVector2Array, pas: float, rang_depart: int, bornes: Dictionary[int, float], chemins: Array) -> void:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Array in chemins:                            # dessous
		_ruban(t, PackedVector2Array([c[0], c[1]]), 0.0, 0.0, 0.0)
	_ruban(t, points, pas, -rang_depart * pas, 1.0)
	_route.mesh = t.commit()
	RenderingServer.canvas_item_set_custom_rect(_route.get_canvas_item(), true, Rect2(-RAYON, -RAYON, 2.0 * RAYON, 2.0 * RAYON))
	for numero: int in bornes:
		_lieux.append(points[mini(rang_depart + roundi(bornes[numero] / pas), points.size() - 1)])
		_metres_bornes.append(bornes[numero])
		var b := Control.new()
		b.mouse_filter = MOUSE_FILTER_IGNORE
		b.draw.connect(_dessiner_borne.bind(b, str(numero)))
		add_child(b)
		_bornes.append(b)


func _ruban(t: SurfaceTool, points: PackedVector2Array, pas: float, debut: float, route: float) -> void:
	var avant: Array[Color] = []
	for i in points.size():
		var v := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized().orthogonal()
		avant.append(Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, route))
	for i in points.size() - 1:
		for coin: Array in [[0, -1.0], [1, -1.0], [1, 1.0], [0, -1.0], [1, 1.0], [0, 1.0]]:
			var k: int = i + coin[0]
			t.set_color(avant[k])
			t.set_uv(Vector2(debut + k * pas, coin[1]))
			t.add_vertex(Vector3(points[k].x, points[k].y, 0.0))


## « metres » : déjà faits. « borne » : la fin de la partie bleue.
func suivre(ici: Vector2, cap: float, metres: float, borne: float) -> void:
	var avant := Vector2(-sin(cap), -cos(cap))
	_matiere.set_shader_parameter("ici", ici)
	_matiere.set_shader_parameter("avant", avant)
	_matiere.set_shader_parameter("metres", metres)
	_matiere.set_shader_parameter("borne", borne)
	_nord.position = _milieu + Vector2(-avant.x, avant.y) * (RAYON - 14.0) - _nord.size / 2.0
	for i in _bornes.size():
		var p := projeter(_lieux[i] - ici, avant)
		_bornes[i].position = _milieu + p
		_bornes[i].visible = _metres_bornes[i] > metres and (p - Vector2(0, 16)).length() < RAYON - 10.0 and (_lieux[i] - ici).dot(avant) < 900.0


## Un endroit (en mètres, depuis le scooter) -> sa place sur la carte, depuis le milieu.
static func projeter(d: Vector2, avant: Vector2) -> Vector2:
	var z := maxf(d.dot(avant) + RECUL, PRES)
	return Vector2(d.dot(Vector2(-avant.y, avant.x)) * FOCALE / z, HORIZON + HAUTEUR * FOCALE / z)


func _draw() -> void:
	draw_circle(_milieu, RAYON, Color(StyleCompteur.FOND, 0.6), true, -1.0, true)


func _dessiner_dessus() -> void:
	_dessus.draw_arc(_milieu, RAYON, 0.0, TAU, 96, Color(StyleCompteur.BLANC, 0.75), 1.8, true)
	_dessus.draw_set_transform(_milieu + projeter(Vector2.ZERO, Vector2.UP))
	_dessus.draw_colored_polygon(StyleCompteur.fleche(14.5), StyleCompteur.FOND)
	_dessus.draw_colored_polygon(StyleCompteur.fleche(12.0), StyleCompteur.BLANC)


func _dessiner_borne(b: Control, numero: String) -> void:
	b.draw_line(Vector2.ZERO, Vector2(0, -10), StyleCompteur.BLANC, 1.6, true)
	b.draw_circle(Vector2(0, -18), 9.0, StyleCompteur.BLANC, true, -1.0, true)
	b.draw_string(StyleCompteur.POLICE, Vector2(-9, -12.5), numero, HORIZONTAL_ALIGNMENT_CENTER, 17, 16, StyleCompteur.FOND)
