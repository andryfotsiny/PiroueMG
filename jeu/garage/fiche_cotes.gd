class_name FicheCotes
extends PanelContainer
## La fiche d'un échappement, à la place des performances : chaque cote, avec l'endroit où elle est prise.

var _titre := StyleMenu.etiquette("", 26, StyleMenu.TEXTE, true)
var _grille := GridContainer.new()
var _pied := StyleMenu.etiquette("", 17, StyleMenu.VERT)


func _init() -> void:
	add_theme_stylebox_override("panel", StyleMenu.boite(Color(0.08, 0.065, 0.07, 0.95), 18))
	var colonne := VBoxContainer.new()
	add_child(colonne)
	colonne.add_child(_titre)
	_grille.columns = 3
	_grille.add_theme_constant_override("h_separation", 20)
	_grille.add_theme_constant_override("v_separation", 3)
	colonne.add_child(_grille)
	colonne.add_child(_pied)
	visible = false


func montrer(nom: String, lignes: Array[Array], pied: String) -> void:
	_titre.text = nom
	_pied.text = pied
	for ancienne: Node in _grille.get_children():
		_grille.remove_child(ancienne)
		ancienne.queue_free()
	for ligne: Array in lignes:
		_grille.add_child(StyleMenu.etiquette(ligne[0], 18, StyleMenu.TEXTE_DOUX))
		_grille.add_child(StyleMenu.etiquette(ligne[1], 18, StyleMenu.ROUGE if ligne[1] == Echappements.INCONNU else StyleMenu.TEXTE))
		_grille.add_child(StyleMenu.etiquette(ligne[2], 16, StyleMenu.TEXTE_DOUX))
