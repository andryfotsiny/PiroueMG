class_name VueLibre
extends CanvasLayer
## L'écran de la vue libre : un doigt tourne la caméra, deux doigts la rapprochent ou l'éloignent.
## On peut rouler en même temps : les doigts posés sur une touche de conduite ne tournent pas la caméra.
## Il ne connaît pas la caméra : il annonce les gestes par signaux.

signal tourner(glissement: Vector2)      # part de la hauteur de l'écran
signal zoomer(rapport: float)            # plus petit que 1 = se rapprocher
signal paysage_choisi(oui: bool)
signal fermer

const CRAN_MOLETTE := 0.9

var _doigts := {}                        # numéro du doigt -> position
var _paysage: Button
var _aide: Label
var _vitesse: Label
var sur_une_touche := Callable()         # (place) -> vrai si ce doigt conduit


func _init() -> void:
	visible = false


func _ready() -> void:
	var ligne := HBoxContainer.new()
	ligne.position = Vector2(30, 24)
	ligne.add_theme_constant_override("separation", 14)
	add_child(ligne)
	ligne.add_child(StyleMenu.bouton("Fermer", func() -> void: fermer.emit(), 170))
	_paysage = StyleMenu.bouton("Paysage", func() -> void:
		paysage_choisi.emit(_paysage.button_pressed)
		_ecrire_aide(), 190)
	_paysage.toggle_mode = true
	ligne.add_child(_paysage)
	for b: Button in ligne.get_children():               # fond sombre : lisible devant un mur clair
		for etat: String in ["normal", "hover"]:
			b.add_theme_stylebox_override(etat, StyleMenu.boite(Color(0.07, 0.08, 0.10, 0.75), 16))
	_aide = StyleMenu.etiquette("", 24)
	_aide.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_aide.offset_top = -60
	_aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aide.add_theme_color_override("font_outline_color", Color.BLACK)
	_aide.add_theme_constant_override("outline_size", 8)
	add_child(_aide)
	_vitesse = StyleMenu.etiquette("", 40)
	_vitesse.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_vitesse.offset_top = 24
	_vitesse.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vitesse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vitesse.add_theme_color_override("font_outline_color", Color.BLACK)
	_vitesse.add_theme_constant_override("outline_size", 8)
	add_child(_vitesse)


func ouvrir(oui: bool) -> void:
	visible = oui
	_doigts.clear()
	_paysage.set_pressed_no_signal(false)
	_ecrire_aide()


func afficher_vitesse(metres_par_seconde: float) -> void:
	if visible:
		_vitesse.text = "%d km/h" % roundi(absf(metres_par_seconde) * 3.6)


func _ecrire_aide() -> void:
	_aide.text = ("Un doigt : regarder. Deux doigts : voir de plus près."
			if _paysage.button_pressed
			else "Un doigt : tourner autour. Deux doigts : t'approcher.")


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if sur_une_touche.is_valid() and sur_une_touche.call(event.position):
				return
			_doigts[event.index] = event.position
		else:
			_doigts.erase(event.index)
	elif event is InputEventScreenDrag and _doigts.has(event.index):
		var avant := _ecart()
		var glissement: Vector2 = event.position - _doigts[event.index]
		_doigts[event.index] = event.position
		if _doigts.size() == 1:
			tourner.emit(glissement / get_viewport().get_visible_rect().size.y)
		elif avant > 1.0 and _ecart() > 1.0:
			zoomer.emit(avant / _ecart())
	elif event is InputEventMouseButton and event.pressed:          # molette, sur le PC
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoomer.emit(CRAN_MOLETTE)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoomer.emit(1.0 / CRAN_MOLETTE)


## Distance entre les deux premiers doigts.
func _ecart() -> float:
	if _doigts.size() < 2:
		return 0.0
	var places := _doigts.values()
	return (places[0] as Vector2).distance_to(places[1])
