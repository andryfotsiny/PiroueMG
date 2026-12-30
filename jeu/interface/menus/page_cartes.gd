class_name PageCartes
extends PanneauMenu
## Choisir où rouler. Les parcours sont dans donnees/cartes.json (écrit par outils/sources/preparer_route.py).

signal choisie(carte: CarteParcours)

const FICHIER := "res://donnees/cartes.json"

var cartes := {}                         # id -> carte


## « mode » : "balade" ou "course".
func _init(mode: String) -> void:
	super(mode.to_upper() + " : CHOISIS TA CARTE")
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 16)
	ligne.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contenu.add_child(ligne)
	var tout: Dictionary = (load(FICHIER) as JSON).data
	for p: Dictionary in tout[mode]:
		var c := CarteParcours.new(p.duplicate())
		cartes[p["id"]] = c
		c.pressed.connect(func() -> void: choisie.emit(c))
		ligne.add_child(c)
	contenu.add_child(StyleMenu.etiquette(tout["credit"], 16, StyleMenu.TEXTE_DOUX))
