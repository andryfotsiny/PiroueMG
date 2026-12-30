class_name PageGraphismes
extends PanneauMenu
## Graphismes : trois modes tout prêts, puis un bouton par effet. Changer un effet passe en mode « Au choix ».

const NOMS_MODES := ["Tout éteint", "Normal", "Tout allumé"]

var _reglages := ReglagesJoueur.actuels()
var _modes: Array[Button] = []
var _effets: Dictionary[String, Button] = {}
var _images := StyleMenu.etiquette("", 26, StyleMenu.VERT)


func _init() -> void:
	super("GRAPHISMES")


func _ready() -> void:
	contenu.add_theme_constant_override("separation", 12)
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 12)
	for i in NOMS_MODES.size():
		var b := StyleMenu.bouton(NOMS_MODES[i], func() -> void:
			_reglages.choisir_mode(i)
			_garder())
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ligne.add_child(b)
		_modes.append(b)
	contenu.add_child(ligne)
	var grille := GridContainer.new()
	grille.columns = 2
	grille.add_theme_constant_override("h_separation", 16)
	grille.add_theme_constant_override("v_separation", 10)
	contenu.add_child(grille)
	for nom: String in ReglagesJoueur.EFFETS:
		var b := StyleMenu.bouton("", func() -> void:
			_reglages.changer_effet(nom, not _reglages.effet(nom))
			_garder())
		b.toggle_mode = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 24)
		grille.add_child(b)
		_effets[nom] = b
	contenu.add_child(StyleMenu.etiquette(
			"Si le jeu ralentit, éteins d'abord « Image nette ».", 22, StyleMenu.TEXTE_DOUX))
	contenu.add_child(_images)
	_montrer()


func _process(_dt: float) -> void:
	_images.text = "%d images par seconde" % roundi(Engine.get_frames_per_second())


func _garder() -> void:
	_reglages.appliquer(get_viewport())
	_reglages.enregistrer()
	_montrer()


func _montrer() -> void:
	for i in _modes.size():
		_modes[i].set_pressed_no_signal(i == _reglages.mode_graphique)
	for nom: String in _effets:
		var allume := _reglages.effet(nom)
		_effets[nom].set_pressed_no_signal(allume)
		_effets[nom].text = "%s (%s) : %s" % [ReglagesJoueur.EFFETS[nom][0], ReglagesJoueur.EFFETS[nom][1], "OUI" if allume else "NON"]
