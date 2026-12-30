class_name CourbeCouple
extends Control
## Le dessin de la courbe pendant l'essai : couple et puissance selon le régime. Le point suit le moteur en direct.

const TAILLE := Vector2(400, 200)
const DEBUT := 1500.0                    # tours, à gauche du dessin ...
const FIN := 9000.0                      # ... et à droite
const PAS := 150.0
const COUPLE_HAUT := 14.0                # N·m en haut du dessin
const CHEVAUX_HAUT := 14.0
const CADRE := Rect2(14, 40, 372, 128)

var _reglages: ReglagesMoto
var _tours := 0.0
var _gaz := 0.0


func _init() -> void:
	size = TAILLE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func montrer(reglages: ReglagesMoto, tours: float, gaz: float) -> void:
	_reglages = reglages
	_tours = tours
	_gaz = gaz
	queue_redraw()


func _draw() -> void:
	if _reglages == null:
		return
	draw_style_box(StyleMenu.boite(Color(0.08, 0.065, 0.07, 0.78), 0), Rect2(Vector2.ZERO, size))
	_texte("Couple", Vector2(14, 26), StyleMenu.VERT)
	_texte("Puissance", Vector2(92, 26), StyleMenu.TEXTE)
	_texte("estimé", Vector2(330, 26), StyleMenu.TEXTE_DOUX)
	for mille in range(2, 9, 2):
		var x := _place(mille * 1000.0, 0.0).x
		draw_line(Vector2(x, CADRE.position.y), Vector2(x, CADRE.end.y), Color(1, 1, 1, 0.12), 1.0)
		_texte("%d000" % mille, Vector2(x - 18, CADRE.end.y + 20), StyleMenu.TEXTE_DOUX)
	draw_line(Vector2(CADRE.position.x, CADRE.end.y), CADRE.end, Color(1, 1, 1, 0.35), 1.5)
	var couples := PackedVector2Array()
	var puissances := PackedVector2Array()
	var t := DEBUT
	while t <= FIN:
		var c := CourbeMoteur.couple(_reglages, t)
		couples.append(_place(t, c / COUPLE_HAUT))
		puissances.append(_place(t, CourbeMoteur.chevaux(c, t) / CHEVAUX_HAUT))
		t += PAS
	draw_polyline(puissances, Color(StyleMenu.TEXTE, 0.8), 2.5, true)
	draw_polyline(couples, StyleMenu.VERT, 2.5, true)
	if _tours >= DEBUT:
		var donne := CourbeMoteur.couple(_reglages, _tours) * _gaz
		var point := _place(_tours, donne / COUPLE_HAUT)
		draw_line(Vector2(point.x, CADRE.position.y), Vector2(point.x, CADRE.end.y), Color(StyleMenu.ROSE, 0.9), 2.0)
		draw_circle(point, 6.0, StyleMenu.ROSE, true, -1.0, true)


func _place(tours: float, hauteur: float) -> Vector2:
	return Vector2(lerpf(CADRE.position.x, CADRE.end.x, clampf((tours - DEBUT) / (FIN - DEBUT), 0.0, 1.0)),
			lerpf(CADRE.end.y, CADRE.position.y, clampf(hauteur, 0.0, 1.0)))


func _texte(texte: String, endroit: Vector2, couleur: Color) -> void:
	draw_string(ThemeDB.fallback_font, endroit, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, couleur)
