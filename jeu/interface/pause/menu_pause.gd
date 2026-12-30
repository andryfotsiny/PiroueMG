class_name MenuPause
extends CanvasLayer
## Le menu affiché quand le jeu est en pause. Il annonce les choix par signaux.

signal reprendre
signal ouvrir_options
signal revenir_au_depart
signal menu_principal
signal quitter

var _options: PageOptions


func _init() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS       # continue de marcher quand le jeu est arrêté
	visible = false


func _ready() -> void:
	ouvrir_options.connect(_ouvrir_options)
	var voile := ColorRect.new()
	voile.color = Color(0, 0, 0, 0.6)
	voile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(voile)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 18)
	centre.add_child(colonne)
	var titre := Label.new()
	titre.text = "PAUSE"
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_size_override("font_size", 60)
	colonne.add_child(titre)
	_bouton(colonne, "Reprendre", reprendre)
	_bouton(colonne, "Revenir au départ", revenir_au_depart)
	_bouton(colonne, "Options", ouvrir_options)
	_bouton(colonne, "Menu principal", menu_principal)
	_bouton(colonne, "Quitter", quitter)


func _ouvrir_options() -> void:
	_options = PageOptions.new()
	add_child(_options)


## Ferme la page Options si elle est ouverte. Répond vrai si elle l'était.
func fermer_options() -> bool:
	if not is_instance_valid(_options) or _options.is_queued_for_deletion():
		return false
	_options.fermer()
	return true


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if not fermer_options():
			reprendre.emit()


func _bouton(parent: Control, texte: String, annonce: Signal) -> void:
	var b := Button.new()
	b.text = texte
	b.custom_minimum_size = Vector2(460, 84)
	b.add_theme_font_size_override("font_size", 38)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void: annonce.emit())
	parent.add_child(b)
