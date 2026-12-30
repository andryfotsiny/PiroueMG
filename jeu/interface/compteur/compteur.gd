class_name Compteur
extends CanvasLayer
## Affiche la vitesse, la distance parcourue, le nom de l'endroit et le nombre d'images par seconde.

var _vitesse: Label
var _distance: Label
var _nature: Label
var _images: Label
var _aide: Label


func _ready() -> void:
	_vitesse = _etiquette(44)
	_vitesse.position = Vector2(30, 20)
	_distance = _etiquette(30)
	_distance.position = Vector2(30, 78)
	_nature = _etiquette(30)
	_nature.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)   # toute la largeur, texte centré
	_nature.offset_top = 20
	_nature.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aide = _etiquette(28)
	_aide.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_aide.offset_top = 66
	_aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_images = _etiquette(22)
	_images.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_images.offset_top = 24
	_images.offset_right = -30
	_images.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _process(_dt: float) -> void:
	_images.text = "%d images/s" % int(Engine.get_frames_per_second())


func _etiquette(taille: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	add_child(l)
	return l


func afficher_vitesse(metres_par_seconde: float) -> void:
	var recule := "  R" if metres_par_seconde < -0.05 else ""
	_vitesse.text = "%d km/h%s" % [roundi(absf(metres_par_seconde) * 3.6), recule]


func afficher_distance(metres: float) -> void:
	_distance.text = ReglagesJoueur.texte_distance(metres)


## Un conseil sous le nom de l'endroit. Vide = rien.
func afficher_aide(texte: String) -> void:
	_aide.text = texte


func afficher_lieu(nom: String) -> void:
	_nature.text = nom


func afficher_nature(est_reel: bool, source: String) -> void:
	if not est_reel:
		_nature.text = "ROUTE INVENTÉE (pas du GPS)"
	elif source == "video":
		_nature.text = "Ma cour"
	else:
		_nature.text = "Route réelle (GPS)"
	_nature.add_theme_color_override("font_color", Color.WHITE if est_reel else Color(1.0, 0.65, 0.2))
