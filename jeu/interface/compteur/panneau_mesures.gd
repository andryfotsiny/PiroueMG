class_name PanneauMesures
extends VBoxContainer
## Les chiffres de test à l'écran, à gauche. On touche TEST pour les cacher ou les revoir : l'enregistrement continue.
## « Calculs » : 60 ou 120 calculs de conduite par seconde. À 120, le dessin glisse entre deux calculs.

const LIEU := Vector2(370, 150)         # à droite de la carte et du frein
const LARGEUR := 168.0

var mesure: MesureConduite
var _chiffres := StyleMenu.etiquette("", 17)
var _calculs: Button


func _ready() -> void:
	position = LIEU
	custom_minimum_size.x = LARGEUR
	add_theme_constant_override("separation", 4)
	add_child(_petit("TEST", func() -> void:
		_chiffres.visible = not _chiffres.visible
		_calculs.visible = _chiffres.visible))
	_chiffres.add_theme_color_override("font_outline_color", Color.BLACK)
	_chiffres.add_theme_constant_override("outline_size", 6)
	add_child(_chiffres)
	_calculs = _petit("", func() -> void:
		choisir_calculs(get_tree(), 60 if Engine.physics_ticks_per_second > 60 else 120)
		_nommer())
	add_child(_calculs)
	_nommer()


func _process(_dt: float) -> void:
	if _chiffres.visible:
		_chiffres.text = "%.1f m par s\nPenché : %.0f°\nAdhérence : %.2f\nLa plus forte : %.2f" % [mesure.moto.vitesse,
				 absf(rad_to_deg(mesure.moto.inclinaison)), mesure.adherence, mesure.plus_forte]


func _exit_tree() -> void:
	choisir_calculs(get_tree(), 60)


static func choisir_calculs(arbre: SceneTree, par_seconde: int) -> void:
	Engine.physics_ticks_per_second = par_seconde
	arbre.physics_interpolation = par_seconde > 60


func _nommer() -> void:
	_calculs.text = "Calculs : %d" % Engine.physics_ticks_per_second


func _petit(texte: String, action: Callable) -> Button:
	var b := StyleMenu.bouton(texte, action, LARGEUR)
	b.custom_minimum_size.y = 34
	b.add_theme_font_size_override("font_size", 17)
	for etat: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(etat, StyleMenu.boite(Color(0, 0, 0, 0.55), 8))
	return b
