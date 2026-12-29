class_name CarteMenu
extends Button
## Une carte du menu : une image du jeu avec un titre, ou un dessin simple avec un titre.

const MARGE := 24.0

var titre := ""
var sous_titre := ""
var image: Texture2D
var icone := ""                # "pilote", "galerie", "options", "quitter"
var bientot := false
var taille_titre := 34


static func creer(titre_: String, image_: Texture2D, taille: int, bientot_ := false) -> CarteMenu:
	var c := CarteMenu.new()
	c.titre = titre_
	c.image = image_
	c.taille_titre = taille
	c.bientot = bientot_
	return c


static func creer_simple(titre_: String, icone_: String) -> CarteMenu:
	var c := creer(titre_, null, 27)
	c.icone = icone_
	return c


func _ready() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	disabled = bientot
	clip_contents = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	resized.connect(queue_redraw)


func changer_sous_titre(texte: String) -> void:
	sous_titre = texte
	queue_redraw()


func _draw() -> void:
	var cadre := Rect2(Vector2.ZERO, size)
	if image != null:
		draw_texture_rect_region(image, cadre, _zone_visible(), Color(0.66, 0.63, 0.66) if bientot else Color.WHITE)
		_ombre_du_titre()
	else:
		draw_rect(cadre, StyleMenu.PANNEAU)
	var police := StyleMenu.police_titre()
	var y := MARGE + taille_titre * 0.85
	draw_string(police, Vector2(MARGE, y), titre, HORIZONTAL_ALIGNMENT_LEFT, size.x - MARGE * 2.0,
			taille_titre, StyleMenu.TEXTE)
	if sous_titre != "":
		draw_string(ThemeDB.fallback_font, Vector2(MARGE, y + 32), sous_titre, HORIZONTAL_ALIGNMENT_LEFT,
				size.x - MARGE * 2.0 - (60.0 if icone != "" else 0.0), 21, StyleMenu.TEXTE if image != null else StyleMenu.TEXTE_DOUX)
	if bientot:
		_marque_bientot()
	if icone != "":
		_dessiner_icone(Vector2(size.x - 56.0, size.y * 0.5))
	if button_pressed or is_pressed():
		draw_rect(cadre, Color(1, 1, 1, 0.16))
	if not bientot and image != null:
		draw_rect(Rect2(0, size.y - 8, size.x, 8), StyleMenu.ROSE)


## La partie de l'image qui remplit la carte sans la déformer.
func _zone_visible() -> Rect2:
	var t := image.get_size()
	var k := minf(t.x / size.x, t.y / size.y)
	return Rect2((t - size * k) / 2.0, size * k)


func _ombre_du_titre() -> void:
	var h := minf(taille_titre * 3.4, size.y)
	var haut := Color(0, 0, 0, 0.72)
	var bas := Color(0, 0, 0, 0.0)
	draw_polygon([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, h), Vector2(0, h)], [haut, haut, bas, bas])


func _marque_bientot() -> void:
	var police := ThemeDB.fallback_font
	var l := police.get_string_size("Bientôt", HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	var r := Rect2(size.x - MARGE - l - 28, size.y - MARGE - 38, l + 28, 38)
	draw_rect(r, StyleMenu.VERT)
	draw_string(police, r.position + Vector2(14, 27), "Bientôt", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, StyleMenu.FOND)


func _dessiner_icone(c: Vector2) -> void:
	var t := StyleMenu.TEXTE
	const E := 3.0
	match icone:
		"pilote":                                   # casque
			draw_arc(c, 24, PI, TAU + 0.5, 24, t, E, true)
			draw_polyline([c + Vector2(-24, 0), c + Vector2(-22, 18), c + Vector2(14, 18), c + Vector2(21, 11)], t, E, true)
			draw_rect(Rect2(c + Vector2(-4, -8), Vector2(26, 13)), t, false, E)
		"galerie":                                  # photo
			draw_rect(Rect2(c + Vector2(-26, -20), Vector2(52, 40)), t, false, E)
			draw_polyline([c + Vector2(-24, 14), c + Vector2(-8, -4), c + Vector2(4, 8), c + Vector2(12, 0),
					c + Vector2(24, 14)], t, E, true)
			draw_circle(c + Vector2(12, -9), 4, t)
		"options":                                  # curseurs
			var hauteurs := [10.0, -8.0, 4.0]
			for i in 3:
				var x := (i - 1) * 19.0
				draw_line(c + Vector2(x, -24), c + Vector2(x, 24), t, E, true)
				draw_circle(c + Vector2(x, hauteurs[i]), 8, StyleMenu.PANNEAU)
				draw_arc(c + Vector2(x, hauteurs[i]), 8, 0, TAU, 20, t, E, true)
		"quitter":                                  # porte et flèche
			draw_polyline([c + Vector2(2, -22), c + Vector2(-22, -22), c + Vector2(-22, 22), c + Vector2(2, 22)], t, E, true)
			draw_line(c + Vector2(-8, 0), c + Vector2(24, 0), t, E, true)
			draw_polyline([c + Vector2(13, -11), c + Vector2(24, 0), c + Vector2(13, 11)], t, E, true)
