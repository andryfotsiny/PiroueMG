class_name PageOptions
extends PanneauMenu
## Options : graphismes, son, commandes. Chaque choix est appliqué et gardé tout de suite.

var _reglages := ReglagesJoueur.actuels()
var _placement: PlacerTouches
var _graphismes: PageGraphismes


func _init() -> void:
	super("OPTIONS")


func _ready() -> void:
	var graphismes := HBoxContainer.new()
	graphismes.add_theme_constant_override("separation", 12)
	graphismes.add_child(StyleMenu.bouton("Régler les graphismes", _ouvrir_graphismes))
	graphismes.get_child(0).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	graphismes.add_child(_bouton_mesures())
	ajouter_ligne("Graphismes", graphismes)
	ajouter_ligne("Moment", _choix(["Jour", "Soir"], int(_reglages.soir),
			func(i: int) -> void: _reglages.soir = i == 1))
	ajouter_ligne("Son", _curseur_du_son())
	var tailles := _choix(["Petits", "Normaux", "Grands"], _reglages.taille_boutons,
			func(i: int) -> void: _reglages.taille_boutons = i as ReglagesJoueur.Taille)
	tailles.add_child(StyleMenu.bouton("Placer les touches", _placer_les_touches, 290))
	ajouter_ligne("Touches", tailles)
	ajouter_ligne("Côté du gaz", _choix(["À droite", "À gauche"], int(_reglages.gaucher),
			func(i: int) -> void: BoutonsTactiles.choisir_cote(_reglages, i == 1)))
	ajouter_ligne("Tourner avec", _choix(["Volant à l'écran", "Gyroscope"], int(_reglages.gyroscope),
			func(i: int) -> void: _reglages.gyroscope = i == 1))
	ajouter_ligne("Force du gyroscope", _choix(["Douce", "Normale", "Vive"], _reglages.sensibilite,
			func(i: int) -> void: _reglages.sensibilite = i as ReglagesJoueur.Sensibilite))
	contenu.add_theme_constant_override("separation", 8)           # 7 lignes : il faut que tout tienne
	contenu.add_child(StyleMenu.etiquette(
			"Gyroscope : penche le téléphone comme un volant. Si le jeu ralentit, ouvre « Graphismes ».",
			22, StyleMenu.TEXTE_DOUX))


## Pour les tests : chiffres de conduite à l'écran, et un fichier gardé dans le téléphone.
func _bouton_mesures() -> Button:
	var nom := func() -> String: return "Mesures : %s" % ("OUI" if _reglages.mesures else "NON")
	var b: Array[Button] = []
	b.append(StyleMenu.bouton(nom.call(), func() -> void:
		_reglages.mesures = not _reglages.mesures
		b[0].text = nom.call()
		_garder(), 290))
	return b[0]


func _ouvrir_graphismes() -> void:
	_graphismes = PageGraphismes.new()
	add_child(_graphismes)


func _placer_les_touches() -> void:
	_placement = PlacerTouches.new()
	add_child(_placement)


## Le bouton « retour » ferme d'abord la page des touches ou des graphismes, puis les options.
func fermer() -> void:
	if is_instance_valid(_placement) and not _placement.is_queued_for_deletion():
		_placement.fermer()
	elif is_instance_valid(_graphismes) and not _graphismes.is_queued_for_deletion():
		_graphismes.fermer()
	else:
		super()


func _choix(noms: Array[String], actuel: int, changer: Callable) -> HBoxContainer:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 12)
	var groupe := ButtonGroup.new()
	for i in noms.size():
		var b := StyleMenu.bouton(noms[i], func() -> void:
			changer.call(i)
			_garder())
		b.toggle_mode = true
		b.button_group = groupe
		b.set_pressed_no_signal(i == actuel)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ligne.add_child(b)
	return ligne


func _curseur_du_son() -> HBoxContainer:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 20)
	var curseur := HSlider.new()
	curseur.max_value = 100
	curseur.step = 5
	curseur.value = _reglages.volume * 100.0
	curseur.custom_minimum_size.y = 72
	curseur.focus_mode = Control.FOCUS_NONE
	curseur.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	curseur.add_theme_stylebox_override("slider", StyleMenu.boite(Color(1, 1, 1, 0.15), 6))
	for etat: String in ["grabber_area", "grabber_area_highlight"]:
		curseur.add_theme_stylebox_override(etat, StyleMenu.boite(StyleMenu.ROSE, 6))
	var rond := _rond()
	for etat: String in ["grabber", "grabber_highlight"]:
		curseur.add_theme_icon_override(etat, rond)
	var valeur := StyleMenu.etiquette("%d %%" % int(curseur.value), 28)
	valeur.custom_minimum_size.x = 100
	valeur.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	curseur.value_changed.connect(func(v: float) -> void:
		valeur.text = "%d %%" % int(v)
		_reglages.volume = v / 100.0
		_reglages.appliquer(get_viewport()))
	curseur.drag_ended.connect(func(_change: bool) -> void: _garder())
	ligne.add_child(curseur)
	ligne.add_child(valeur)
	return ligne


## Un gros rond clair, facile à attraper avec le doigt.
func _rond() -> Texture2D:
	const T := 44
	var image := Image.create(T, T, false, Image.FORMAT_RGBA8)
	for y in T:
		for x in T:
			var r := Vector2(x + 0.5 - T / 2.0, y + 0.5 - T / 2.0).length()
			image.set_pixel(x, y, Color(StyleMenu.TEXTE, clampf(T / 2.0 - r, 0.0, 1.0)))
	return ImageTexture.create_from_image(image)


func _garder() -> void:
	_reglages.appliquer(get_viewport())
	_reglages.enregistrer()
