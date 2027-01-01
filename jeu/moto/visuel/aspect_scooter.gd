class_name AspectScooter
extends RefCounted
## Les matières du scooter d'après les photos de Michel : rouge métallisé sous vernis, plastique mat, métal, verre du phare.
## Reflets éteints : on revient aux matières simples du modèle Blender, moins chères à calculer.

# matière -> métal, rugosité, vernis. Réglées à l'œil d'après les photos (estimé).
const AVEC_REFLETS := {
	"rouge": [0.55, 0.34, 0.9],
	"rouge_sombre": [0.4, 0.3, 0.8],
	"noir_brillant": [0.0, 0.16, 0.5],
	"casque_noir": [0.0, 0.2, 0.6],
	"casque_decor": [0.0, 0.25, 0.6],
	"argent": [0.75, 0.40, 0.0],
	"gris": [0.45, 0.45, 0.0],
	"metal": [1.0, 0.28, 0.0],
	"jante": [0.8, 0.38, 0.0],
	"bleu": [0.5, 0.28, 0.3],
	"etrier": [0.2, 0.35, 0.3],
	"carbone": [0.2, 0.3, 0.4],
	"clair": [0.8, 0.3, 0.0],
	"phare": [0.95, 0.2, 0.0],
	"ampoule": [1.0, 0.12, 0.0],
	"plastique": [0.0, 0.80, 0.0],
	"pneu": [0.0, 0.95, 0.0],
	"miroir": [1.0, 0.04, 0.0],
}
const VERNIS_RUGOSITE := 0.08
const BOMBE_VERRE := Vector2(0.001, 0.020)   # m devant le réflecteur : au bord, puis au milieu, devant l'ampoule

var _matieres: Array[StandardMaterial3D] = []
var _simples: Array[Vector2] = []        # métal et rugosité du modèle
var _verre: MeshInstance3D


func installer(modele: Node3D, direction: MeshInstance3D) -> void:
	for piece: MeshInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
		for i in piece.mesh.get_surface_count():
			var m := piece.get_active_material(i) as StandardMaterial3D
			if m != null and AVEC_REFLETS.has(m.resource_name) and m not in _matieres:
				_matieres.append(m)
				_simples.append(m.get_meta("simple", Vector2(m.metallic, m.roughness)))
				m.set_meta("simple", _simples[-1])       # le modèle reste en mémoire d'une balade à l'autre
			if m != null and m.resource_name == "phare" and piece == direction:
				_poser_verre(piece, i)


func couleur(matiere: String, sinon: Color) -> Color:
	for m in _matieres:
		if m.resource_name == matiere:
			return m.albedo_color
	return sinon


func choisir_reflets(oui: bool) -> void:
	for i in _matieres.size():
		var m := _matieres[i]
		var v: Array = AVEC_REFLETS[m.resource_name]
		m.metallic = v[0] if oui else _simples[i].x
		m.roughness = v[1] if oui else _simples[i].y
		m.clearcoat_enabled = oui and v[2] > 0.0
		m.clearcoat = v[2]
		m.clearcoat_roughness = VERNIS_RUGOSITE
	_verre.visible = oui


## Une vitre claire et bombée, copiée sur la forme du phare.
func _poser_verre(piece: MeshInstance3D, surface: int) -> void:
	var formes := piece.mesh.surface_get_arrays(surface)
	var points: PackedVector3Array = formes[Mesh.ARRAY_VERTEX]
	var normales: PackedVector3Array = formes[Mesh.ARRAY_NORMAL]
	var boite := AABB(points[0], Vector3.ZERO)
	for p: Vector3 in points:
		boite = boite.expand(p)
	for i in points.size():
		var ecart := points[i] - boite.get_center()
		var bord := Vector2(ecart.x / boite.size.x, ecart.y / boite.size.y).length() * 2.0     # 0 au milieu, 1 au bord
		points[i] += normales[i] * lerpf(BOMBE_VERRE.y, BOMBE_VERRE.x, clampf(bord * bord, 0.0, 1.0))
	formes[Mesh.ARRAY_VERTEX] = points
	var vitre := ArrayMesh.new()
	vitre.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, formes)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.86, 0.92, 0.94, 0.20)
	m.roughness = 0.04
	m.metallic_specular = 0.9
	_verre = MeshInstance3D.new()
	_verre.mesh = vitre
	_verre.material_override = m
	_verre.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.add_child(_verre)
