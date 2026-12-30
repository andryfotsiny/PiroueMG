class_name CarteParcours
extends Button
## Une carte à choisir : le petit dessin du parcours vu du ciel (nord en haut), son profil et sa longueur.

const MARGE := 24.0

var parcours: Dictionary
var _trace := PackedVector2Array()       # x est, y nord, en mètres
var _profil := PackedFloat32Array()      # hauteurs, en mètres


func _init(p: Dictionary) -> void:
	parcours = p
	for q: Array in p["trace"]:
		_trace.append(Vector2(q[0], q[1]))
	_profil = PackedFloat32Array(p.get("profil", []))
	flat = true
	focus_mode = Control.FOCUS_NONE
	disabled = p.get("bientot", false)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	resized.connect(queue_redraw)


func charger() -> void:
	disabled = true
	parcours["info"] = "Chargement..."
	queue_redraw()


static func texte_longueur(metres: float) -> String:
	return ("%.1f km" % (metres / 1000.0)).replace(".", ",") if metres >= 1000.0 else "%d m" % roundi(metres)


func _draw() -> void:
	var bientot: bool = parcours.get("bientot", false)
	var doux := StyleMenu.TEXTE_DOUX
	draw_rect(Rect2(Vector2.ZERO, size), StyleMenu.PANNEAU)
	var police := ThemeDB.fallback_font
	var large := size.x - MARGE * 2.0
	draw_string(StyleMenu.police_titre(), Vector2(MARGE, 50), parcours["nom"], HORIZONTAL_ALIGNMENT_LEFT, large, 32, StyleMenu.TEXTE)
	draw_string(police, Vector2(MARGE, 82), parcours["info"], HORIZONTAL_ALIGNMENT_LEFT, large, 20, doux)
	var bas := size.y - 78.0
	if not _profil.is_empty():
		_dessiner_profil(Rect2(MARGE, bas - 80.0, large, 58.0))
		bas -= 112.0
	_dessiner_trace(Rect2(MARGE + 14, 108, large - 28, bas - 122))
	draw_string(StyleMenu.police_titre(), Vector2(MARGE, size.y - 28), texte_longueur(parcours["longueur"]), HORIZONTAL_ALIGNMENT_LEFT, large, 40, StyleMenu.TEXTE)
	if bientot:
		draw_rect(Rect2(size.x - 132, size.y - 62, 108, 38), StyleMenu.VERT)
		draw_string(police, Vector2(size.x - 118, size.y - 35), "Bientôt", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, StyleMenu.FOND)
	else:
		draw_rect(Rect2(0, size.y - 8, size.x, 8), StyleMenu.ROSE)
	if is_pressed():
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.16))


## Le tracé remplit la place sans être déformé. Rond vert : départ ; rond rose : arrivée.
func _dessiner_trace(place: Rect2) -> void:
	var cadre := Rect2(_trace[0], Vector2.ZERO)
	for p: Vector2 in _trace:
		cadre = cadre.expand(p)
	var k := minf(place.size.x / maxf(cadre.size.x, 0.1), place.size.y / maxf(cadre.size.y, 0.1))
	var ligne := PackedVector2Array()
	for p: Vector2 in _trace:
		var v := (p - cadre.get_center()) * k
		ligne.append(place.get_center() + Vector2(v.x, -v.y))
	draw_polyline(ligne, StyleMenu.TEXTE, 6.0, true)
	draw_circle(ligne[0], 10, StyleMenu.VERT)
	draw_circle(ligne[-1], 10, StyleMenu.ROSE)


func _dessiner_profil(place: Rect2) -> void:
	var bas := _profil[0]
	var haut := _profil[0]
	for h: float in _profil:
		bas = minf(bas, h)
		haut = maxf(haut, h)
	var forme := PackedVector2Array([Vector2(place.position.x, place.end.y)])
	for i in _profil.size():
		forme.append(Vector2(place.position.x + place.size.x * i / (_profil.size() - 1.0), place.end.y - 8.0 - (place.size.y - 8.0) * (_profil[i] - bas) / maxf(haut - bas, 1.0)))
	forme.append(place.end)
	draw_colored_polygon(forme, Color(StyleMenu.VERT, 0.35))
	draw_polyline(forme.slice(1, -1), StyleMenu.VERT, 3.0, true)
	draw_string(ThemeDB.fallback_font, Vector2(place.position.x, place.end.y + 20), "Hauteur : %d m entre le plus bas et le plus haut" % roundi(haut - bas),
			HORIZONTAL_ALIGNMENT_LEFT, place.size.x, 16, StyleMenu.TEXTE_DOUX)
