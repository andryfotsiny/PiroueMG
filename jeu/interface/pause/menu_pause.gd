class_name MenuPause
extends CanvasLayer
## Le menu affiché quand le jeu est en pause. Il annonce les choix par signaux.

signal reprendre
signal revenir_au_depart
signal menu_principal
signal quitter


func _init() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS       # continue de marcher quand le jeu est arrêté
	visible = false


func _ready() -> void:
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
	_bouton(colonne, "Menu principal", menu_principal)
	_bouton(colonne, "Quitter", quitter)


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		reprendre.emit()


func _bouton(parent: Control, texte: String, annonce: Signal) -> void:
	var b := Button.new()
	b.text = texte
	b.custom_minimum_size = Vector2(460, 95)
	b.add_theme_font_size_override("font_size", 38)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void: annonce.emit())
	parent.add_child(b)
