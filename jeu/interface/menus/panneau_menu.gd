class_name PanneauMenu
extends Control
## Une page qui s'ouvre par-dessus le menu : un titre, un bouton retour et un contenu.

signal ferme

var contenu: VBoxContainer


func _init(titre: String) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fond := ColorRect.new()
	fond.color = StyleMenu.FOND
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fond)
	var marges := MarginContainer.new()
	marges.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for cote: String in ["left", "right"]:
		marges.add_theme_constant_override("margin_" + cote, 90)
	for cote: String in ["top", "bottom"]:
		marges.add_theme_constant_override("margin_" + cote, 34)
	add_child(marges)
	contenu = VBoxContainer.new()
	contenu.add_theme_constant_override("separation", 22)
	marges.add_child(contenu)
	var tete := HBoxContainer.new()
	contenu.add_child(tete)
	var nom := StyleMenu.etiquette(titre, 46, StyleMenu.TEXTE, true)
	nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(nom)
	tete.add_child(StyleMenu.bouton("Retour", fermer, 190))


func fermer() -> void:
	ferme.emit()
	queue_free()


## Une ligne : le nom du réglage à gauche, les choix à droite.
func ajouter_ligne(nom: String, reglage: Control) -> void:
	var ligne := HBoxContainer.new()
	ligne.custom_minimum_size.y = 72
	var l := StyleMenu.etiquette(nom, 30)
	l.custom_minimum_size.x = 330
	ligne.add_child(l)
	reglage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reglage.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ligne.add_child(reglage)
	contenu.add_child(ligne)


## Des boutons côte à côte, un seul choisi. Chaque choix est gardé tout de suite.
func choix(noms: Array[String], actuel: int, changer: Callable) -> HBoxContainer:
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


func _garder() -> void:
	ReglagesJoueur.actuels().appliquer(get_viewport())
	ReglagesJoueur.actuels().enregistrer()
