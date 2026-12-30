class_name CartePiece
extends Button
## Une amélioration dans la rangée du bas : son dessin, son nom, et si elle est montée ou fermée.

const LARGEUR := 196.0
const HAUTEUR := 136.0
const HAUT_NOM := 46.0

var _piece := ""
var _nom := ""
var _etat := ""
var _montee := false
var _choisie := false


func _init(amelioration: Dictionary) -> void:
	_piece = amelioration.get("dessin", amelioration["piece"])
	_nom = (amelioration.get("carte", amelioration["nom"]) as String).get_slice(" (", 0)      # la précision entre parenthèses est dans le titre
	flat = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(LARGEUR, HAUTEUR)


func montrer(choisie: bool, montee: bool, etat: String) -> void:
	_choisie = choisie
	_montee = montee
	_etat = etat
	queue_redraw()


func _draw() -> void:
	var police := ThemeDB.fallback_font
	var ferme := _etat != "" and not _montee
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.055, 0.06, 0.92))
	DessinsPieces.dessiner(self, _piece, Vector2(size.x / 2.0, (size.y - HAUT_NOM) / 2.0), 0.95)
	if ferme:
		draw_rect(Rect2(0, 0, size.x, size.y - HAUT_NOM), Color(0.07, 0.055, 0.06, 0.45))
	var bande := Rect2(0, size.y - HAUT_NOM, size.x, HAUT_NOM)
	if _choisie:
		draw_rect(bande, StyleMenu.TEXTE)
		draw_rect(Rect2(Vector2.ZERO, size).grow(-2), StyleMenu.ROSE, false, 4)
	draw_string(police, Vector2(10, size.y - 16), _nom, HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, 19,
			StyleMenu.ROSE if _choisie else StyleMenu.TEXTE)
	if _montee:                                      # coche verte
		draw_rect(Rect2(size.x - 38, 8, 30, 26), StyleMenu.VERT)
		draw_polyline([Vector2(size.x - 31, 21), Vector2(size.x - 25, 27), Vector2(size.x - 15, 15)], StyleMenu.FOND, 3.5, true)
	elif ferme:
		draw_string(police, Vector2(0, 28), _etat, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 10, 20, StyleMenu.TEXTE)
