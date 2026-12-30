class_name ChoixEchappement
extends VBoxContainer
## Les options d'un échappement : calibre, tuyau, matière, chicane. Une option impossible reste grise ;
## la toucher donne la raison.

signal change(id: String)
signal refuse(raison: String)

const OPTIONS := {"calibre": "Calibre", "tuyau": "Tuyau", "matiere": "Matière", "chicane": "Chicane"}
const LARGEUR_NOM := 88.0
const HAUTEUR := 42.0


func _init() -> void:
	add_theme_constant_override("separation", 5)


func montrer(id: String, montees: Array[String]) -> void:
	for ancienne: Node in get_children():
		remove_child(ancienne)
		ancienne.queue_free()
	var choix := Echappements.choix(id)
	visible = not choix.is_empty()
	for option: String in choix:
		var ligne := HBoxContainer.new()
		ligne.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ligne.add_theme_constant_override("separation", 5)
		add_child(ligne)
		var nom := StyleMenu.etiquette(OPTIONS[option], 19, StyleMenu.TEXTE_DOUX)
		nom.custom_minimum_size.x = LARGEUR_NOM
		ligne.add_child(nom)
		var valeurs := Echappements.valeurs(id, option)
		for valeur: String in valeurs:
			ligne.add_child(_bouton(id, option, valeur, valeurs[valeur], choix[option] == valeur, Echappements.refus(id, option, valeur, montees)))


func _bouton(id: String, option: String, valeur: String, texte: String, choisi: bool, raison: String) -> Button:
	var b := StyleMenu.bouton(texte, func() -> void:
		if raison != "":
			refuse.emit(raison)
		elif not choisi:
			change.emit(Echappements.changer(id, option, valeur)))
	b.name = "%s_%s" % [option, valeur]
	b.custom_minimum_size.y = HAUTEUR
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 19)
	for etat: String in ["normal", "hover"]:
		b.add_theme_stylebox_override(etat, StyleMenu.boite(StyleMenu.TEXTE if choisi else Color(0.25, 0.21, 0.22, 0.9), 6))
	var couleur := StyleMenu.ROSE if choisi else StyleMenu.TEXTE if raison == "" else Color(StyleMenu.TEXTE, 0.35)
	b.add_theme_color_override("font_color", couleur)
	b.add_theme_color_override("font_hover_color", couleur)
	return b
