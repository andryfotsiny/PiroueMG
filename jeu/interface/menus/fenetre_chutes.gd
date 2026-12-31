class_name FenetreChutes
extends CanvasLayer
## Après plusieurs chutes : propose le niveau Débutant. Le jeu est arrêté derrière. Elle annonce le choix, sans rien changer.

signal debutant
signal fermee

const LARGEUR := 760.0

var _texte := StyleMenu.etiquette("", 26, StyleMenu.TEXTE_DOUX)


func _init() -> void:
	layer = 9
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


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
	colonne.add_child(StyleMenu.etiquette("TU TOMBES SOUVENT", 40, StyleMenu.TEXTE, true))
	_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	colonne.add_child(_texte)
	var boutons := HBoxContainer.new()
	boutons.add_theme_constant_override("separation", 14)
	colonne.add_child(boutons)
	var choisir := StyleMenu.bouton("Passer en Débutant", func() -> void:
		debutant.emit()
		fermer())
	for etat: String in ["normal", "hover"]:
		choisir.add_theme_stylebox_override(etat, StyleMenu.boite(StyleMenu.ROSE, 16))
	for b: Button in [choisir, StyleMenu.bouton("Rester en Réaliste", fermer)]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		boutons.add_child(b)


func ouvrir(chutes: int) -> void:
	_texte.text = ("%d chutes en peu de temps. En Débutant, le scooter glisse mais ne tombe pas : c'est bien pour apprendre.\n"
			+ "Tu peux changer quand tu veux : Options, « Niveau et caméra ».") % chutes
	visible = true


func fermer() -> void:
	if visible:
		visible = false
		fermee.emit()
