class_name Compteur
extends CanvasLayer
## Affiche la vitesse et dit si la route est mesurée ou inventée.

var _vitesse: Label
var _nature: Label


func _ready() -> void:
	_vitesse = _etiquette(44)
	_vitesse.position = Vector2(30, 20)
	_nature = _etiquette(30)
	_nature.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)   # toute la largeur, texte centré
	_nature.offset_top = 20
	_nature.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _etiquette(taille: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	add_child(l)
	return l


func afficher_vitesse(metres_par_seconde: float) -> void:
	_vitesse.text = "%d km/h" % int(metres_par_seconde * 3.6)


func afficher_nature(est_reel: bool) -> void:
	_nature.text = "Route réelle (GPS)" if est_reel else "ROUTE INVENTÉE (pas du GPS)"
	_nature.add_theme_color_override("font_color", Color.WHITE if est_reel else Color(1.0, 0.65, 0.2))
