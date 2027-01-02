class_name FenetreQuestion
extends CanvasLayer
## Une question au milieu de l'écran, le jeu arrêté derrière : un titre, un texte et des boutons. Elle annonce le choix, sans rien changer.

signal fermee

const LARGEUR := 860.0

var _titre: Label
var _texte := StyleMenu.etiquette("", 26, StyleMenu.TEXTE_DOUX)
var _boutons := HBoxContainer.new()


func _init(titre: String) -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_titre = StyleMenu.etiquette(titre, 40, StyleMenu.TEXTE, true)
	_boutons.add_theme_constant_override("separation", 14)


func _ready() -> void:
	var voile := ColorRect.new()
	voile.color = Color(0, 0, 0, 0.6)
	voile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(voile)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var cadre := PanelContainer.new()
	cadre.custom_minimum_size.x = LARGEUR
	cadre.add_theme_stylebox_override("panel", StyleMenu.boite(StyleMenu.FOND, 28))
	centre.add_child(cadre)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 20)
	cadre.add_child(colonne)
	colonne.add_child(_titre)
	_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	colonne.add_child(_texte)
	colonne.add_child(_boutons)


## Un appui fait l'action, puis ferme la fenêtre. « rose » : le choix mis en avant.
func ajouter_bouton(texte: String, action := Callable(), rose := false) -> Button:
	var b := StyleMenu.bouton(texte, func() -> void:
		if action.is_valid():
			action.call()
		fermer())
	if rose:
		for etat: String in ["normal", "hover"]:
			b.add_theme_stylebox_override(etat, StyleMenu.boite(StyleMenu.ROSE, 16))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boutons.add_child(b)
	return b


func montrer(texte: String) -> void:
	_texte.text = texte
	visible = true


func fermer() -> void:
	if visible:
		visible = false
		fermee.emit()
