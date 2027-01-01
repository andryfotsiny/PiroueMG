class_name MenuPause
extends CanvasLayer
## Le menu affiché quand le jeu est en pause. Il annonce les choix par signaux.

signal reprendre
signal ouvrir_options
signal reparer
signal revenir_au_depart
signal menu_principal
signal quitter
signal reglages_ouverts(oui: bool)       # le jeu cache ses boutons pour qu'on le voie derrière

var _options: PageReglages
var _bouton_reparer: Button
var _voile := ColorRect.new()
var _centre := CenterContainer.new()


func _init() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS       # continue de marcher quand le jeu est arrêté
	visible = false


func _ready() -> void:
	ouvrir_options.connect(_ouvrir_options)
	_voile.color = Color(0, 0, 0, 0.6)
	_voile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_voile)
	_centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_centre)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 12)
	_centre.add_child(colonne)
	var titre := Label.new()
	titre.text = "PAUSE"
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.add_theme_font_size_override("font_size", 60)
	colonne.add_child(titre)
	_bouton(colonne, "Reprendre", reprendre)
	_bouton(colonne, "Revenir au départ", revenir_au_depart)
	_bouton_reparer = _bouton(colonne, "Réparer le scooter", reparer)
	_bouton(colonne, "Réglages", ouvrir_options)
	_bouton(colonne, "Menu principal", menu_principal)
	_bouton(colonne, "Quitter", quitter)


## Le bouton « Réparer » ne sert que si le scooter est abîmé.
func montrer_reparer(oui: bool) -> void:
	_bouton_reparer.visible = oui


func _ouvrir_options() -> void:
	_options = PageReglages.new(true)
	_options.ferme.connect(_laisser_la_place.bind(false))
	add_child(_options)
	_laisser_la_place(true)


func _laisser_la_place(oui: bool) -> void:
	_voile.visible = not oui
	_centre.visible = not oui
	reglages_ouverts.emit(oui)


## Ferme la page Réglages si elle est ouverte. Répond vrai si elle l'était.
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


func _bouton(parent: Control, texte: String, annonce: Signal) -> Button:
	var b := Button.new()
	b.text = texte
	b.custom_minimum_size = Vector2(460, 78)
	b.add_theme_font_size_override("font_size", 38)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void: annonce.emit())
	parent.add_child(b)
	return b
