class_name PageGalerie
extends PanneauMenu
## Les images du jeu, une par une.

var _images: Array[Texture2D]
var _place := 0
var _vue: TextureRect
var _numero: Label


func _init(images: Array[Texture2D]) -> void:
	super("GALERIE")
	_images = images


func _ready() -> void:
	var ligne := HBoxContainer.new()
	ligne.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ligne.add_theme_constant_override("separation", 20)
	contenu.add_child(ligne)
	_vue = TextureRect.new()
	_vue.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vue.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_vue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ligne.add_child(StyleMenu.bouton("<", _avancer.bind(-1), 90))
	ligne.add_child(_vue)
	ligne.add_child(StyleMenu.bouton(">", _avancer.bind(1), 90))
	_numero = StyleMenu.etiquette("", 24, StyleMenu.TEXTE_DOUX)
	_numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contenu.add_child(_numero)
	_avancer(0)


func _avancer(pas: int) -> void:
	_place = posmod(_place + pas, _images.size())
	_vue.texture = _images[_place]
	_numero.text = "%d / %d" % [_place + 1, _images.size()]
