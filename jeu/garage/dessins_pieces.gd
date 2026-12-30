class_name DessinsPieces
## Un petit dessin simple par pièce, pour les cartes du garage. Dessins faits pour le jeu, sans modèle ni marque.
## Chaque dessin tient dans un carré de 80 autour de (0, 0).

const CLAIR := Color("dcd7d4")
const GRIS := Color("96908f")
const SOMBRE := Color("5a5354")
const CREUX := Color("241d1f")


static func dessiner(c: CanvasItem, piece: String, centre: Vector2, echelle := 1.0) -> void:
	c.draw_set_transform(centre, 0.0, Vector2.ONE * echelle)
	match piece:
		"piston":
			_boite(c, -22, -34, 44, 40, CLAIR)
			for y: float in [-28.0, -21.0, -14.0]:
				_boite(c, -22, y, 44, 3, SOMBRE)
			_boite(c, -7, 0, 14, 28, GRIS)
			_rond(c, 0, -2, 7, SOMBRE)
			_anneau(c, 0, 29, 9, 6, GRIS)
		"culasse":
			for i in 5:
				_boite(c, -36, -30 + i * 9, 72, 5, GRIS if i % 2 else CLAIR)
			_boite(c, -26, 14, 52, 14, CLAIR)
			_rond(c, -12, 21, 5, CREUX)
			_rond(c, 12, 21, 5, CREUX)
			_boite(c, -3, -40, 6, 12, SOMBRE)
		"papillon":
			_boite(c, -38, -14, 76, 28, SOMBRE)
			_rond(c, 0, 0, 30, CLAIR)
			_rond(c, 0, 0, 23, CREUX)
			c.draw_line(Vector2(-16, 16), Vector2(16, -16), GRIS, 7, true)
			_rond(c, 0, 0, 4, CLAIR)
		"boitier":
			_boite(c, -32, -22, 64, 44, SOMBRE)
			_boite(c, -26, -16, 52, 32, GRIS)
			for i in 5:
				_boite(c, -22 + i * 10, 22, 5, 11, CLAIR)
			c.draw_polyline([Vector2(-16, 8), Vector2(-4, 8), Vector2(2, -8), Vector2(16, -8)], CREUX, 4, true)
		"filtre_air":
			c.draw_colored_polygon([Vector2(-18, -28), Vector2(18, -28), Vector2(30, 24), Vector2(-30, 24)], CLAIR)
			for i in 6:
				var x := -15.0 + i * 6.0
				c.draw_line(Vector2(x, -26), Vector2(x * 1.65, 22), GRIS, 2, true)
			_boite(c, -33, 22, 66, 10, SOMBRE)
			_boite(c, -20, -35, 40, 8, SOMBRE)
		"variateur":
			_rond(c, 0, 0, 36, GRIS)
			for i in 12:
				var d := Vector2.from_angle(TAU * i / 12.0)
				c.draw_line(d * 20, d * 34, CLAIR, 4, true)
			_rond(c, 0, 0, 17, CLAIR)
			_rond(c, 0, 0, 7, CREUX)
		"galets":
			for p: Vector2 in [Vector2(-22, -14), Vector2(22, -14), Vector2(0, 20)]:
				_rond(c, p.x, p.y, 18, CLAIR)
				_rond(c, p.x, p.y, 13, GRIS)
				_rond(c, p.x, p.y, 6, CREUX)
		"embrayage":
			_anneau(c, 0, 0, 34, 6, GRIS)
			for i in 3:
				var a := TAU * i / 3.0 - PI / 2.0
				c.draw_arc(Vector2.ZERO, 21, a - 0.75, a + 0.75, 20, CLAIR, 11, true)
				c.draw_arc(Vector2.ZERO, 28, a - 0.75, a + 0.75, 20, SOMBRE, 4, true)
			_rond(c, 0, 0, 9, GRIS)
			_rond(c, 0, 0, 4, CREUX)
		"engrenages":
			_roue_dentee(c, Vector2(-14, 8), 24, 14, CLAIR)
			_roue_dentee(c, Vector2(21, -17), 14, 9, GRIS)
		"pot_rond", "pot_hexagonal", "pot_ovale":
			var corps := GRIS if piece == "pot_rond" else SOMBRE if piece == "pot_ovale" else Color("5d7fb5")
			echelle *= 1.25
			c.draw_set_transform(centre, 0.0, Vector2.ONE * echelle)
			c.draw_polyline([Vector2(-40, 28), Vector2(-26, 28), Vector2(-12, 14)], CLAIR, 7, true)
			c.draw_set_transform(centre, -0.45, Vector2.ONE * echelle)
			var demi := 11.0 if piece == "pot_ovale" else 13.0
			var bout := 40.0 if piece == "pot_rond" else 28.0
			if piece == "pot_hexagonal":
				c.draw_colored_polygon([Vector2(-20, 0), Vector2(-12, -demi), Vector2(bout, -demi), Vector2(bout, demi), Vector2(-12, demi)], corps)
				c.draw_line(Vector2(-14, 0), Vector2(bout, 0), CLAIR, 2, true)
			else:
				_rond(c, -10, 0, demi, corps)
				_boite(c, -10, -demi, bout + 10, demi * 2, corps)
			_boite(c, bout - 5, -demi - 1, 6, demi * 2 + 2, CLAIR if piece != "pot_ovale" else GRIS)
			_boite(c, 4, -demi, 4, demi * 2, CLAIR)
		"montage":
			_boite(c, -24, -32, 48, 64, CLAIR)
			_boite(c, -10, -38, 20, 11, GRIS)
			for y: float in [-16.0, 0.0, 16.0]:
				_boite(c, -17, y, 7, 7, StyleMenu.VERT)
				_boite(c, -5, y + 1, 22, 5, SOMBRE)
		"pot", "pot_origine":
			c.draw_polyline([Vector2(-40, 26), Vector2(-24, 26), Vector2(-10, 12)], GRIS, 8, true)
			c.draw_set_transform(centre, -0.35, Vector2.ONE * echelle)
			_boite(c, -14, -8, 50, 24, CLAIR)
			_rond(c, -14, 4, 12, CLAIR)
			_boite(c, -4, -8, 4, 24, GRIS)
			_boite(c, 28, -8, 9, 24, SOMBRE)
			_rond(c, 37, 4, 7, CREUX)
		"disque_avant":
			_anneau(c, 0, 0, 34, 14, CLAIR)
			for i in 16:
				var d := Vector2.from_angle(TAU * i / 16.0)
				_rond(c, d.x * 27, d.y * 27, 2.4, CREUX)
			for i in 5:
				c.draw_line(Vector2.ZERO, Vector2.from_angle(TAU * i / 5.0) * 21, GRIS, 5, true)
			_rond(c, 0, 0, 7, GRIS)
			c.draw_arc(Vector2.ZERO, 30, -0.5, 0.5, 16, StyleMenu.ROSE, 17, true)
		"plaquettes":
			for x: float in [-32.0, 4.0]:
				_boite(c, x, -26, 28, 46, GRIS)
				_boite(c, x + 4, -20, 20, 34, SOMBRE)
				_boite(c, x + 12, -20, 4, 34, CREUX)
				_boite(c, x + 9, 20, 10, 10, GRIS)
		"fourche":
			_boite(c, -30, -34, 60, 9, GRIS)
			_boite(c, -5, -42, 10, 12, SOMBRE)
			for x: float in [-24.0, 14.0]:
				_boite(c, x + 1, -25, 8, 34, CLAIR)
				_boite(c, x - 2, 2, 14, 34, SOMBRE)
			_boite(c, -24, 30, 48, 5, GRIS)
		"amortisseurs":
			_boite(c, -4, -36, 8, 72, GRIS)
			_rond(c, 0, -36, 7, CLAIR)
			_rond(c, 0, 36, 7, CLAIR)
			for i in 6:
				c.draw_line(Vector2(-16, -20 + i * 8), Vector2(16, -26 + i * 8), Color("5a78d8"), 5, true)
			_boite(c, -18, -30, 36, 4, SOMBRE)
			_boite(c, -18, 22, 36, 4, SOMBRE)
		"pneu_arriere":
			_rond(c, 0, 0, 36, SOMBRE)
			for i in 20:
				var d := Vector2.from_angle(TAU * i / 20.0)
				c.draw_line(d * 29, d * 37, CREUX, 3, true)
			_rond(c, 0, 0, 23, CREUX)
			_anneau(c, 0, 0, 23, 2, GRIS)
		"jantes":
			_anneau(c, 0, 0, 35, 6, CLAIR)
			for i in 5:
				var a := TAU * i / 5.0 - PI / 2.0
				c.draw_line(Vector2.from_angle(a) * 6, Vector2.from_angle(a - 0.16) * 30, CLAIR, 5, true)
				c.draw_line(Vector2.from_angle(a) * 6, Vector2.from_angle(a + 0.16) * 30, GRIS, 5, true)
			_rond(c, 0, 0, 9, GRIS)
		"flancs":
			c.draw_colored_polygon([Vector2(-40, 14), Vector2(-26, -8), Vector2(38, -26), Vector2(30, -8), Vector2(-4, 8),
					Vector2(-14, 26)], StyleMenu.ROSE)
			c.draw_polyline([Vector2(-30, 10), Vector2(-18, -2), Vector2(26, -15)], CLAIR, 3, true)
		"selle":
			c.draw_colored_polygon([Vector2(-40, 14), Vector2(-34, -2), Vector2(-14, 4), Vector2(2, 0), Vector2(12, -18),
					Vector2(38, -22), Vector2(40, -6), Vector2(20, 16)], SOMBRE)
			c.draw_polyline([Vector2(-34, -2), Vector2(-14, 4), Vector2(2, 0), Vector2(12, -18), Vector2(38, -22)], CLAIR, 3, true)
	c.draw_set_transform(Vector2.ZERO)


static func _boite(c: CanvasItem, x: float, y: float, l: float, h: float, couleur: Color) -> void:
	c.draw_rect(Rect2(x, y, l, h), couleur)


static func _rond(c: CanvasItem, x: float, y: float, rayon: float, couleur: Color) -> void:
	c.draw_circle(Vector2(x, y), rayon, couleur, true, -1.0, true)


static func _anneau(c: CanvasItem, x: float, y: float, rayon: float, epaisseur: float, couleur: Color) -> void:
	c.draw_arc(Vector2(x, y), rayon - epaisseur / 2.0, 0, TAU, 48, couleur, epaisseur, true)


static func _roue_dentee(c: CanvasItem, p: Vector2, rayon: float, dents: int, couleur: Color) -> void:
	for i in dents:
		var d := Vector2.from_angle(TAU * i / dents)
		c.draw_line(p + d * (rayon - 3), p + d * (rayon + 5), couleur, 5, true)
	_rond(c, p.x, p.y, rayon, couleur)
	_rond(c, p.x, p.y, rayon * 0.62, SOMBRE)
	_rond(c, p.x, p.y, rayon * 0.24, CREUX)
