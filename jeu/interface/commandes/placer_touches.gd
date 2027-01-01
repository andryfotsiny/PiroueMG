class_name PlacerTouches
extends ColorRect
## Page où le joueur place ses touches : on les glisse avec le doigt, on les agrandit, on les réduit ou on les cache.
## Tout est gardé dans ReglagesJoueur (places, tailles et touches_cachees). « Tout remettre » revient au début.

signal ferme

const TAILLE_MIN := 0.6
const TAILLE_MAX := 1.8
const PAS_TAILLE := 1.12
const AIDE := "Glisse une touche pour la déplacer.\nTouche-la, puis choisis sa taille, ou cache-la."
const OBLIGEE := "Cette touche reste toujours à l'écran."
const COLLEES := "Attention : deux touches se touchent."

var touches := BoutonsTactiles.new()

var _reglages := ReglagesJoueur.actuels()
var _doigt := -1                         # le doigt qui tient une touche
var _ecart := Vector2.ZERO               # du doigt au milieu de la touche
var _aide: Label


func _init() -> void:
	color = StyleMenu.FOND.darkened(0.25)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	touches.edition = true
	add_child(touches)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 14)
	colonne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	colonne.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	colonne.grow_horizontal = Control.GROW_DIRECTION_BOTH
	colonne.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(colonne)
	_aide = StyleMenu.etiquette(AIDE, 24)
	_aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	colonne.add_child(_aide)
	for noms: Array in [[["Plus petit", _changer_taille.bind(1.0 / PAS_TAILLE)], ["Plus grand", _changer_taille.bind(PAS_TAILLE)]],
			[["Cacher / Montrer", _cacher]],
			[["Tout remettre", _remettre], ["Terminé", fermer]]]:
		var ligne := HBoxContainer.new()
		ligne.alignment = BoxContainer.ALIGNMENT_CENTER
		ligne.add_theme_constant_override("separation", 14)
		ligne.mouse_filter = Control.MOUSE_FILTER_IGNORE
		colonne.add_child(ligne)
		for b: Array in noms:
			ligne.add_child(StyleMenu.bouton(b[0], b[1], 210 if noms.size() > 1 else 434))
	_verifier()


func fermer() -> void:
	_reglages.enregistrer()
	ferme.emit()
	queue_free()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _doigt < 0:
			var nom := touches.touche_sous(event.position)
			touches.choisie = nom
			if nom != "":
				_doigt = event.index
				_ecart = touches.rectangle(nom).get_center() - event.position
		elif not event.pressed and event.index == _doigt:
			_doigt = -1
			_reglages.enregistrer()
		accept_event()
	elif event is InputEventScreenDrag and event.index == _doigt:
		var r := touches.rectangle(touches.choisie)
		var milieu: Vector2 = (event.position + _ecart).clamp(r.size / 2.0, size - r.size / 2.0)
		_reglages.places[touches.choisie] = milieu / size
		_verifier()
		accept_event()


func _changer_taille(rapport: float) -> void:
	if touches.choisie == "":
		_aide.text = "Touche d'abord une touche."
		return
	var avant: float = _reglages.tailles.get(touches.choisie, 1.0)
	_reglages.tailles[touches.choisie] = clampf(avant * rapport, TAILLE_MIN, TAILLE_MAX)
	_reglages.enregistrer()
	_verifier()


func _cacher() -> void:
	var nom := touches.choisie
	if nom == "" or nom in BoutonsTactiles.TOUJOURS:
		_aide.text = "Touche d'abord une touche." if nom == "" else OBLIGEE
		return
	if nom in _reglages.touches_cachees:
		_reglages.touches_cachees.erase(nom)
	else:
		_reglages.touches_cachees.append(nom)
	_reglages.enregistrer()
	_verifier()


func _remettre() -> void:
	_reglages.touches_cachees.clear()
	_reglages.places.clear()
	_reglages.tailles.clear()
	touches.choisie = ""
	_reglages.enregistrer()
	_verifier()


func _verifier() -> void:
	touches.queue_redraw()
	_aide.text = COLLEES if touches.collees() else AIDE
	_aide.add_theme_color_override("font_color", BoutonsTactiles.JAUNE if touches.collees() else StyleMenu.TEXTE)
