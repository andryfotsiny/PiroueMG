class_name IconesTouches
## Les dessins des touches, tracés par le code. « c » : le milieu, « t » : la taille de la touche, « couleur » : celle du trait.


static func dessiner(nom: String, o: CanvasItem, c: Vector2, t: float, couleur: Color) -> void:
	match nom:
		"pause":
			for x: float in [-0.11, 0.11]:
				_trait(o, c + Vector2(x, -0.17) * t, c + Vector2(x, 0.17) * t, couleur, t * 0.085)
		"vue": _oeil(o, c, t, couleur)
		"libre": _appareil(o, c, t, couleur)
		"klaxon": _trompe(o, c, t, couleur)
		"cligno_gauche": _fleche(o, c, t, couleur, -1.0)
		"cligno_droit": _fleche(o, c, t, couleur, 1.0)
		"boule": _pilote_couche(o, c, t, couleur)
		"moteur":
			o.draw_arc(c, t * 0.19, -PI / 2.0 + 0.62, 1.5 * PI - 0.62, 32, couleur, t * 0.05, true)
			_trait(o, c + Vector2(0, -0.25) * t, c + Vector2(0, -0.04) * t, couleur, t * 0.05)
		"recul":
			_trait(o, c + Vector2(0, -0.20) * t, c + Vector2(0, 0.16) * t, couleur, t * 0.06)
			o.draw_polyline(PackedVector2Array([c + Vector2(-0.14, 0.05) * t, c + Vector2(0, 0.19) * t, c + Vector2(0.14, 0.05) * t]), couleur, t * 0.06, true)
		"frein_arriere", "frein_avant": _disque(o, c, t, couleur)


static func _trait(o: CanvasItem, a: Vector2, b: Vector2, couleur: Color, large: float) -> void:
	o.draw_line(a, b, couleur, large, true)
	for p: Vector2 in [a, b]:
		o.draw_circle(p, large / 2.0, couleur, true, -1.0, true)


## Une lampe : le verre à droite, les rayons à gauche. 0 éteinte, 1 code : rayons vers le bas. 2 plein phare : rayons droits.
static func lampe(o: CanvasItem, c: Vector2, t: float, etat: int, couleur: Color) -> void:
	var verre := PackedVector2Array()
	for i in 21:
		var a := -PI / 2.0 + PI * i / 20.0
		verre.append(c + Vector2(0.03 + 0.22 * cos(a), 0.20 * sin(a)) * t)
	verre.append(verre[0])
	if etat > 0:
		o.draw_colored_polygon(verre.slice(0, 21), Color(couleur, 0.35))
	o.draw_polyline(verre, couleur, t * 0.045, true)
	for y: float in [-0.14, 0.0, 0.14]:
		_trait(o, c + Vector2(-0.06, y) * t, c + Vector2(-0.27, y + (0.0 if etat == 2 else 0.09)) * t, couleur, t * 0.045)


static func _oeil(o: CanvasItem, c: Vector2, t: float, couleur: Color) -> void:
	var bord := PackedVector2Array()
	for i in 33:
		var a := TAU * i / 32.0
		bord.append(c + Vector2(0.28 * cos(a), 0.165 * sin(a) * sqrt(absf(sin(a)))) * t)
	o.draw_polyline(bord, couleur, t * 0.045, true)
	o.draw_circle(c, t * 0.08, couleur, true, -1.0, true)


static func _appareil(o: CanvasItem, c: Vector2, t: float, couleur: Color) -> void:
	c += Vector2(0, 0.03) * t
	var b := StyleBoxFlat.new()
	b.bg_color = Color.TRANSPARENT
	b.border_color = couleur
	b.set_border_width_all(maxi(2, roundi(t * 0.04)))
	b.set_corner_radius_all(roundi(t * 0.07))
	o.draw_style_box(b, Rect2(c - Vector2(0.27, 0.18) * t, Vector2(0.54, 0.36) * t))
	_trait(o, c + Vector2(-0.08, -0.22) * t, c + Vector2(0.08, -0.22) * t, couleur, t * 0.05)
	o.draw_arc(c, t * 0.09, 0.0, TAU, 28, couleur, t * 0.04, true)


static func _trompe(o: CanvasItem, c: Vector2, t: float, couleur: Color) -> void:
	c -= Vector2(0.06, 0) * t
	o.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.20, -0.07) * t, c + Vector2(-0.07, -0.07) * t, c + Vector2(0.09, -0.19) * t,
			c + Vector2(0.09, 0.19) * t, c + Vector2(-0.07, 0.07) * t, c + Vector2(-0.20, 0.07) * t]), couleur)
	for r: float in [0.13, 0.22]:                           # le bruit qui part
		o.draw_arc(c + Vector2(0.08, 0) * t, r * t, -0.8, 0.8, 14, couleur, t * 0.04, true)


static func _fleche(o: CanvasItem, c: Vector2, t: float, couleur: Color, cote: float) -> void:
	var points := PackedVector2Array()
	for p: Vector2 in [Vector2(0.27, 0), Vector2(0.03, -0.21), Vector2(0.03, -0.09), Vector2(-0.22, -0.09), Vector2(-0.22, 0.09), Vector2(0.03, 0.09), Vector2(0.03, 0.21)]:
		points.append(c + Vector2(p.x * cote, p.y) * t)
	o.draw_colored_polygon(points, couleur)


## Le pilote couché derrière le guidon, sur ses deux roues.
static func _pilote_couche(o: CanvasItem, c: Vector2, t: float, couleur: Color) -> void:
	o.draw_circle(c + Vector2(0.15, -0.15) * t, t * 0.075, couleur, true, -1.0, true)                                # le casque
	var l := t * 0.075
	_trait(o, c + Vector2(-0.17, -0.01) * t, c + Vector2(0.05, -0.09) * t, couleur, l)                                # le dos, presque à plat
	_trait(o, c + Vector2(0.05, -0.07) * t, c + Vector2(0.17, 0.02) * t, couleur, t * 0.045)                          # le bras
	_trait(o, c + Vector2(-0.17, 0.0) * t, c + Vector2(-0.01, 0.07) * t, couleur, t * 0.055)                          # la jambe
	_trait(o, c + Vector2(0.17, 0.01) * t, c + Vector2(0.22, 0.17) * t, couleur, t * 0.04)                            # la fourche
	_trait(o, c + Vector2(-0.17, 0.10) * t, c + Vector2(0.10, 0.12) * t, couleur, t * 0.045)
	for x: float in [-0.20, 0.23]:
		o.draw_arc(c + Vector2(x, 0.19) * t, t * 0.07, 0.0, TAU, 24, couleur, t * 0.04, true)


## Un disque de frein et sa pince.
static func _disque(o: CanvasItem, c: Vector2, t: float, couleur: Color) -> void:
	c -= Vector2(0, 0.06) * t
	o.draw_arc(c, t * 0.19, 0.0, TAU, 40, couleur, t * 0.03, true)
	o.draw_arc(c, t * 0.07, 0.0, TAU, 24, couleur, t * 0.03, true)
	for i in 6:
		o.draw_circle(c + Vector2.from_angle(TAU * i / 6.0 + 0.3) * t * 0.13, t * 0.016, couleur, true, -1.0, true)
	o.draw_arc(c, t * 0.25, -0.75, 0.75, 18, couleur, t * 0.07, true)
