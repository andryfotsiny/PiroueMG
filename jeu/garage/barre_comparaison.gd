class_name BarreComparaison
extends Control
## Une performance, avant et après : le nom, les chiffres, et une barre fine. Plus la barre est longue, mieux c'est.

const EPAISSEUR := 5.0

var _nom := ""
var _parts := Vector2.ZERO               # 0 .. 1 : avant, après
var _texte := ""


func _init(nom: String) -> void:
	_nom = nom
	custom_minimum_size.y = 42


func montrer(parts: Vector2, texte: String) -> void:
	_parts = parts.clampf(0.0, 1.0)
	_texte = texte
	queue_redraw()


func _draw() -> void:
	var police := ThemeDB.fallback_font
	var ecart := _parts.y - _parts.x
	var couleur := StyleMenu.TEXTE if absf(ecart) < 0.002 else StyleMenu.VERT if ecart > 0.0 else StyleMenu.ROUGE
	draw_string(police, Vector2(0, 23), _nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, StyleMenu.TEXTE)
	draw_string(police, Vector2(0, 23), _texte, HORIZONTAL_ALIGNMENT_RIGHT, size.x, 20, couleur)
	var y := size.y - 10.0
	draw_rect(Rect2(0, y, size.x, EPAISSEUR), Color(1, 1, 1, 0.18))
	draw_rect(Rect2(0, y, minf(_parts.x, _parts.y) * size.x, EPAISSEUR), StyleMenu.TEXTE)
	draw_rect(Rect2(minf(_parts.x, _parts.y) * size.x, y, absf(ecart) * size.x, EPAISSEUR), couleur)
