class_name StyleCompteur
## Les couleurs et les lettres de l'affichage en roulant : compteur, cartes, chrono.

const POLICE := preload("res://interface/polices/barlow_condensed_semibold_italic.ttf")
const BLANC := Color("fafafa")
const GRIS := Color("c6c8ce")
const FOND := Color("0a0b0f")
const BLEU := Color("34d3e8")                   # la route à suivre
const ROSE := StyleMenu.ROSE                    # la route déjà faite : la couleur du jeu
const ROUGE := Color("ff345c")
const VERT := Color("46e08a")
const JAUNE := Color("f5c33b")


## Un texte penché, avec une ombre douce : il reste lisible sur le ciel comme sur la route.
static func etiquette(taille: int, couleur := BLANC, cote := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = cote
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", POLICE)
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", 7)
	return l


## La largeur d'un texte, même avant que le Label soit à l'écran.
static func largeur(texte: String, taille: int) -> float:
	return POLICE.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x


## La flèche du joueur, pointe en haut. À tourner avec draw_set_transform.
static func fleche(taille: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(0, -taille), Vector2(taille * 0.82, taille * 0.75), Vector2(0, taille * 0.35), Vector2(-taille * 0.82, taille * 0.75)])
