class_name LigneReglage
extends PanelContainer
## Une ligne du menu Réglages : le nom à gauche, puis « < valeur > », un curseur, ou une flèche qui ouvre une page.
## Elle ne connaît pas le réglage : elle demande sa valeur (`lire`) et annonce ce que le joueur choisit.

signal touchee                           # le joueur s'intéresse à cette ligne
signal choisi(valeur: float)             # la place dans les noms, ou 0 à 1 pour un curseur
signal lachee                            # le doigt quitte le curseur : c'est le moment de garder
signal ouverte

const HAUT := 68.0
const FLECHE := 72.0
const VALEUR := 230.0
const FOND := Color(StyleMenu.PANNEAU, 0.86)

var nom := ""
var texte := ""                          # l'explication, montrée à droite
var poids := ""                          # ce que ça coûte au téléphone : léger, moyen, lourd ; vide = rien
var lire := Callable()
var noms: Array[String] = []
var au_choix := ""                       # affiché quand la valeur n'est pas dans `noms`

var _valeur: Label
var _curseur: HSlider
var _ligne := HBoxContainer.new()


func _init(son_nom: String, explication: String) -> void:
	nom = son_nom
	texte = explication
	custom_minimum_size.y = HAUT
	mouse_filter = Control.MOUSE_FILTER_PASS          # la liste peut défiler sous le doigt
	_ligne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ligne.add_theme_constant_override("separation", 0)
	add_child(_ligne)
	var l := StyleMenu.etiquette(nom, 28)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	_ligne.add_child(l)
	choisir(false)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		touchee.emit()


func choisir(oui: bool) -> void:
	var fond := StyleMenu.boite(StyleMenu.ROSE if oui else FOND)
	fond.content_margin_left = 22.0
	add_theme_stylebox_override("panel", fond)


## « < valeur > » : on tourne en rond parmi les noms.
func avec_choix(ses_noms: Array[String], sa_valeur: Callable) -> LigneReglage:
	noms = ses_noms
	lire = sa_valeur
	_fleche("<", _avancer.bind(-1))
	_valeur = _etiquette_valeur(VALEUR)
	_ligne.add_child(_valeur)
	_fleche(">", _avancer.bind(1))
	return self


## Un curseur de 0 à 100 %, ou entre deux mots (« Étroit », « Large »).
func avec_curseur(sa_valeur: Callable, mots: Array[String] = []) -> LigneReglage:
	lire = sa_valeur
	noms = mots
	if not mots.is_empty():
		_ligne.add_child(_etiquette_valeur(100.0, mots[0]))
	_curseur = HSlider.new()
	_curseur.max_value = 100
	_curseur.step = 5
	_curseur.custom_minimum_size = Vector2(FLECHE * 2.0 + VALEUR - 100.0, HAUT)
	_curseur.focus_mode = Control.FOCUS_NONE
	_curseur.scrollable = false
	_curseur.add_theme_stylebox_override("slider", StyleMenu.boite(Color(1, 1, 1, 0.2), 5))
	for etat: String in ["grabber_area", "grabber_area_highlight"]:
		_curseur.add_theme_stylebox_override(etat, StyleMenu.boite(StyleMenu.TEXTE_DOUX, 5))
	var rond := _rond()
	for etat: String in ["grabber", "grabber_highlight"]:
		_curseur.add_theme_icon_override(etat, rond)
	_curseur.drag_started.connect(func() -> void: touchee.emit())
	_curseur.value_changed.connect(func(v: float) -> void:
		choisi.emit(v / 100.0)
		montrer())
	_curseur.drag_ended.connect(func(_change: bool) -> void: lachee.emit())
	_ligne.add_child(_curseur)
	_valeur = _etiquette_valeur(100.0, "" if mots.is_empty() else mots[1])
	_ligne.add_child(_valeur)
	return self


func avec_page(mot: String) -> LigneReglage:
	_valeur = _etiquette_valeur(VALEUR)
	_valeur.text = mot
	_ligne.add_child(_valeur)
	_fleche(">", func() -> void: ouverte.emit())
	return self


## Relit le réglage. Appelé après chaque changement, car un réglage peut en changer un autre.
func montrer() -> void:
	if not lire.is_valid():
		return
	if _curseur != null:
		_curseur.set_value_no_signal(roundf(float(lire.call()) * 100.0))
		_valeur.text = "%d %%" % int(_curseur.value) if noms.is_empty() else noms[1]
	else:
		var i := int(lire.call())
		_valeur.text = noms[i] if i < noms.size() else au_choix


func _avancer(pas: int) -> void:
	var i := int(lire.call())
	if i >= noms.size():                 # « Au choix » : on revient au premier ou au dernier
		i = 0 if pas > 0 else noms.size() - 1
	else:
		i = posmod(i + pas, noms.size())
	touchee.emit()
	choisi.emit(float(i))
	lachee.emit()


func _fleche(signe: String, action: Callable) -> void:
	var b := StyleMenu.bouton(signe, func() -> void:
		touchee.emit()
		action.call(), FLECHE)
	b.name = "Avant" if signe == "<" else "Apres"
	b.custom_minimum_size.y = HAUT
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.add_theme_font_size_override("font_size", 36)
	for etat: String in ["normal", "hover"]:
		b.add_theme_stylebox_override(etat, StyleMenu.boite(Color(1, 1, 1, 0.12)))
	for etat: String in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(etat, StyleMenu.boite(Color(1, 1, 1, 0.35)))
	_ligne.add_child(b)


func _etiquette_valeur(large: float, mot := "") -> Label:
	var l := StyleMenu.etiquette(mot, 28 if mot == "" else 24)
	l.custom_minimum_size.x = large
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Un gros rond clair, facile à attraper avec le doigt.
func _rond() -> Texture2D:
	const T := 44
	var image := Image.create(T, T, false, Image.FORMAT_RGBA8)
	for y in T:
		for x in T:
			var r := Vector2(x + 0.5 - T / 2.0, y + 0.5 - T / 2.0).length()
			image.set_pixel(x, y, Color(StyleMenu.TEXTE, clampf(T / 2.0 - r, 0.0, 1.0)))
	return ImageTexture.create_from_image(image)
