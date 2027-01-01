class_name PagePilote
extends PanneauMenu
## Le pilote : son nom et la distance totale. Rien ne sort du téléphone.

var _reglages := ReglagesJoueur.actuels()


func _init() -> void:
	super("PILOTE")


func _ready() -> void:
	var champ := LineEdit.new()
	champ.text = _reglages.nom_pilote
	champ.max_length = 16
	champ.custom_minimum_size.y = 72
	champ.add_theme_font_size_override("font_size", 30)
	champ.add_theme_stylebox_override("normal", StyleMenu.boite(Color(1, 1, 1, 0.1), 16))
	champ.add_theme_stylebox_override("focus", StyleMenu.boite(Color.TRANSPARENT, 16, StyleMenu.ROSE))
	champ.text_changed.connect(func(texte: String) -> void:
		var nom := texte.strip_edges()
		_reglages.nom_pilote = nom if nom != "" else ReglagesJoueur.NOM_PILOTE)
	champ.text_submitted.connect(func(_texte: String) -> void: champ.release_focus())
	tree_exiting.connect(_reglages.enregistrer)
	ajouter_ligne("Nom", champ)
	ajouter_ligne("Distance totale", StyleMenu.etiquette(
			ReglagesJoueur.texte_distance(_reglages.distance_totale), 34, StyleMenu.VERT))
	ajouter_ligne("Scooter", StyleMenu.etiquette(MotoChoisie.fiche.nom, 34, StyleMenu.VERT))
