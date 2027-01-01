class_name CarteComplete
extends Control
## Toute la route vue de haut, et le scooter dessus. Sert à la balade sur la RN7 et à la piste d'essai.
## Elle n'est redessinée que tous les quelques mètres : la route bouge très peu à cette taille.

const LARGEUR := 372.0
const HAUT_TITRE := 34.0

var metres := 0.0                        # déjà faits
var _titre := StyleCompteur.etiquette(36)
var _texte := StyleCompteur.etiquette(24, StyleCompteur.GRIS)
var _trace := PackedVector2Array()       # en pixels
var _longueur := 1.0                     # m
var _ecart := 100.0                      # m entre deux ronds
var _en_km := false
var _dessine := -1.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_titre)
	add_child(_texte)
	_titre.position = Vector2(0, -12)
	_texte.position.y = -2


## « points » : x vers l'est, y vers le bas de la carte, à distances égales. « ecart » : m entre deux ronds.
func preparer(titre: String, points: PackedVector2Array, longueur: float, ecart: float) -> void:
	_titre.text = titre
	_texte.position.x = StyleCompteur.largeur(titre, 36) + 12.0
	_longueur = longueur
	_ecart = ecart
	_en_km = longueur >= 1000.0
	var zone := Rect2(points[0], Vector2.ZERO)
	for p in points:
		zone = zone.expand(p)
	var echelle := LARGEUR / maxf(zone.size.x, zone.size.y * 3.0)
	_trace.clear()
	for p in points:
		_trace.append((p - zone.position) * echelle + Vector2(0, HAUT_TITRE + 12.0))
	_dessine = -1.0
	suivre(metres)


func suivre(metres_: float) -> void:
	metres = clampf(metres_, 0.0, _longueur)
	if _dessine >= 0.0 and absf(metres - _dessine) < _longueur / LARGEUR * 0.7:
		return
	_dessine = metres
	_texte.text = ("%.1f / %d KM" % [metres / 1000.0, roundi(_longueur / 1000.0)]).replace(".", ",") if _en_km else "%d / %d M" % [int(metres), int(_longueur)]
	queue_redraw()


func _a(m: float) -> Vector2:
	var t := clampf(m / _longueur, 0.0, 1.0) * (_trace.size() - 1)
	var i := mini(int(t), _trace.size() - 2)
	return _trace[i].lerp(_trace[i + 1], t - i)


func _draw() -> void:
	if _trace.size() < 2:
		return
	var ici := _a(metres)
	var n := int(metres / _longueur * (_trace.size() - 1))
	var fait := _trace.slice(0, n + 1)
	fait.append(ici)
	draw_polyline(_trace, Color(StyleCompteur.FOND, 0.65), 9.0, true)
	draw_polyline(_trace, StyleCompteur.BLANC, 4.5, true)
	draw_polyline(fait, StyleCompteur.ROSE, 4.5, true)
	for k in range(1, ceili(_longueur / _ecart - 0.5)):
		_rond(_a(k * _ecart), 4.5, StyleCompteur.FOND)
	_rond(_trace[0], 6.0, StyleCompteur.VERT)
	_rond(_trace[-1], 6.0, StyleCompteur.JAUNE)
	var vers := _a(metres + _longueur * 0.008) - _a(metres - _longueur * 0.008)
	draw_set_transform(ici, vers.angle() + PI / 2.0)
	draw_colored_polygon(StyleCompteur.fleche(16.0), StyleCompteur.FOND)
	draw_colored_polygon(StyleCompteur.fleche(12.5), StyleCompteur.BLANC)


func _rond(p: Vector2, r: float, couleur: Color) -> void:
	draw_circle(p, r + 1.6, StyleCompteur.BLANC, true, -1.0, true)
	draw_circle(p, r, couleur, true, -1.0, true)
