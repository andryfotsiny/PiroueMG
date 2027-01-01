class_name EcranChrono
extends Control
## Ce que le joueur voit d'un chrono : le gros bouton, le temps en grand, et l'écart au passage d'une borne.
## Il affiche seulement. La piste s'en sert en entier ; la RN7 a son temps dans bloc_chrono.gd, et garde le bouton et les messages.

const HAUT := 100.0                      # px : sous le nom du lieu et le conseil
const DUREE_ECART := 4.0                 # s

var bouton: Button
var temps := _grand(54)
var ecart := _grand(36)
var _reste := 0.0


func _init(texte: String, action: Callable) -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	temps.offset_top = HAUT
	ecart.offset_top = HAUT + 66.0
	add_child(temps)
	add_child(ecart)
	bouton = StyleMenu.bouton(texte, action, 300)
	bouton.set_anchors_and_offsets_preset(PRESET_CENTER_TOP, PRESET_MODE_MINSIZE)
	bouton.position.y = 112
	for etat: String in ["normal", "hover"]:
		bouton.add_theme_stylebox_override(etat, StyleMenu.boite(Color(StyleMenu.ROSE, 0.9), 12))
	add_child(bouton)


## Un texte pendant quelques secondes : blanc, vert si c'est mieux, rouge si c'est moins bien.
func annoncer(texte: String, couleur := StyleMenu.TEXTE) -> void:
	ecart.text = texte
	ecart.add_theme_color_override("font_color", couleur)
	_reste = DUREE_ECART


func effacer() -> void:
	temps.text = ""
	ecart.text = ""


func _process(dt: float) -> void:
	if _reste > 0.0:
		_reste -= dt
		if _reste <= 0.0:
			ecart.text = ""


static func _grand(taille: int) -> Label:
	var l := StyleMenu.etiquette("", taille)
	l.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 10)
	return l
