class_name StyleMenu
## Couleurs, police et petits éléments communs aux écrans du menu.
## Les couleurs sont celles de la cour : murs bruns, rose du portail, vert du garage.

const FOND := Color("1b1517")
const PANNEAU := Color("2a2022")
const ROSE := Color("c2385f")
const VERT := Color("7fc4a0")
const ROUGE := Color("f0705f")            # une valeur qui baisse
const TEXTE := Color("f6efe6")
const TEXTE_DOUX := Color("bfb2a8")


## Police épaisse et penchée pour les titres, faite à partir de celle de Godot.
static func police_titre() -> Font:
	var p := FontVariation.new()
	p.base_font = ThemeDB.fallback_font
	p.variation_embolden = 0.9
	p.variation_transform = Transform2D(Vector2(1, 0.16), Vector2(0, 1), Vector2.ZERO)
	return p


static func boite(couleur: Color, marge := 0.0, bord := Color.TRANSPARENT) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = couleur
	b.set_content_margin_all(marge)
	if bord.a > 0.0:
		b.border_color = bord
		b.set_border_width_all(3)
	return b


static func etiquette(texte: String, taille: int, couleur := TEXTE, titre := false) -> Label:
	var l := Label.new()
	l.text = texte
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	if titre:
		l.add_theme_font_override("font", police_titre())
	return l


static func bouton(texte: String, action: Callable, largeur := 0.0) -> Button:
	var b := Button.new()
	b.text = texte
	b.custom_minimum_size = Vector2(largeur, 72)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 28)
	b.add_theme_color_override("font_color", TEXTE)
	for etat: String in ["normal", "hover"]:
		b.add_theme_stylebox_override(etat, boite(Color(1, 1, 1, 0.1), 16))
	for etat: String in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(etat, boite(ROSE, 16))
	b.pressed.connect(action)
	return b
