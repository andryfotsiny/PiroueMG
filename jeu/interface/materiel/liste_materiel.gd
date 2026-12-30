class_name ListeMateriel
extends CanvasLayer
## La fenêtre « Mon matériel » : ce qui est monté, et ce qui est seulement en test. La même au garage et en roulant.
## Elle ne change rien : elle annonce le bouton choisi.

signal choisi(bouton: String)            # le texte du bouton
signal fermee

const TAILLE := Vector2(980, 600)
const LARGEUR_LIGNE := 452.0
const FERMER := "Fermer"

var _titre := StyleMenu.etiquette("MON MATÉRIEL", 38, StyleMenu.TEXTE, true)
var _texte := StyleMenu.etiquette("", 20, StyleMenu.TEXTE_DOUX)
var _grille := GridContainer.new()
var _boutons := HBoxContainer.new()


func _init() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS      # en roulant, le jeu est arrêté derrière
	visible = false


func _ready() -> void:
	var voile := ColorRect.new()
	voile.color = Color(0, 0, 0, 0.6)
	voile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	voile.gui_input.connect(func(e: InputEvent) -> void:      # un appui à côté ferme aussi
		if e is InputEventMouseButton and e.pressed:
			fermer())
	add_child(voile)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var cadre := PanelContainer.new()
	cadre.custom_minimum_size = TAILLE
	cadre.add_theme_stylebox_override("panel", StyleMenu.boite(StyleMenu.FOND, 24))
	centre.add_child(cadre)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 10)
	cadre.add_child(colonne)
	colonne.add_child(_titre)
	_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	colonne.add_child(_texte)
	var defile := ScrollContainer.new()
	defile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	colonne.add_child(defile)
	_grille.columns = 2
	_grille.add_theme_constant_override("h_separation", 12)
	_grille.add_theme_constant_override("v_separation", 10)
	defile.add_child(_grille)
	_boutons.add_theme_constant_override("separation", 12)
	colonne.add_child(_boutons)


## « pieces » : sur le scooter en ce moment. « montees » : gardées pour de bon. La différence est en test.
func ouvrir(pieces: Array[String], montees: Array[String], boutons: Array[String]) -> void:
	for boite: Node in [_grille, _boutons]:
		for ancien: Node in boite.get_children():
			boite.remove_child(ancien)
			ancien.queue_free()
	var en_test := pieces.filter(func(id: String) -> bool: return id not in montees)
	for id: String in en_test:
		_grille.add_child(_ligne(id, true))
	for id: String in pieces:
		if id in montees:
			_grille.add_child(_ligne(id, false))
	var parties := montees.filter(func(id: String) -> bool: return id not in pieces).map(_nom)
	_texte.text = "Aucune pièce changée : tout est d'origine." if pieces.is_empty() else "Tout le reste est d'origine."
	if not parties.is_empty():
		_texte.text += " Enlevé pendant l'essai : %s." % ", ".join(parties)
	for nom: String in boutons + [FERMER]:
		var b := StyleMenu.bouton(nom, _appuyer.bind(nom))
		b.add_theme_font_size_override("font_size", 23)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_boutons.add_child(b)
	visible = true


func fermer() -> void:
	if visible:
		visible = false
		fermee.emit()


func _appuyer(nom: String) -> void:
	fermer()
	if nom != FERMER:
		choisi.emit(nom)


func _nom(id: String) -> String:
	return Ameliorations.trouver(id)["nom"].get_slice(" (", 0)


func _ligne(id: String, en_test: bool) -> Control:
	var a := Ameliorations.trouver(id)
	var cadre := PanelContainer.new()
	cadre.custom_minimum_size.x = LARGEUR_LIGNE
	cadre.mouse_filter = Control.MOUSE_FILTER_PASS         # le doigt peut faire défiler la liste
	cadre.add_theme_stylebox_override("panel", StyleMenu.boite(StyleMenu.PANNEAU, 10, StyleMenu.ROSE if en_test else Color.TRANSPARENT))
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 12)
	cadre.add_child(ligne)
	var dessin := Control.new()
	dessin.custom_minimum_size = Vector2(62, 56)
	dessin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dessin.draw.connect(func() -> void:
		DessinsPieces.dessiner(dessin, a.get("dessin", a["piece"]), dessin.size / 2.0, 0.6))
	ligne.add_child(dessin)
	var textes := VBoxContainer.new()
	textes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textes.add_theme_constant_override("separation", -2)
	ligne.add_child(textes)
	var nom := StyleMenu.etiquette(_nom(id), 21)
	nom.clip_text = true
	textes.add_child(nom)
	var km := ReglagesJoueur.texte_distance(ReglagesJoueur.actuels().distance_piece(id))
	textes.add_child(StyleMenu.etiquette("%s · %s" % [Ameliorations.famille(id).capitalize(), km], 17, StyleMenu.TEXTE_DOUX))
	var badge := PanelContainer.new()
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", StyleMenu.boite(StyleMenu.ROSE if en_test else StyleMenu.VERT, 6))
	badge.add_child(StyleMenu.etiquette("EN TEST" if en_test else "MONTÉ", 16, StyleMenu.TEXTE if en_test else StyleMenu.FOND))
	ligne.add_child(badge)
	return cadre
