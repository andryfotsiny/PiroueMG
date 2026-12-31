class_name EcranCompteur
extends SubViewport
## Dessine la face du compteur du G6 : une image que moto_visuel.gd colle sur la pièce « EcranCompteur ».
## Formes relevées sur la photo de Michel, sens des voyants pris dans le manuel Kymco.
## L'image n'est refaite que si une valeur affichée change : presque rien à calculer pour le téléphone.

const FACE := Vector2(1024, 880)         # repère du dessin
const TAILLE := Vector2i(640, 550)       # points de l'image
const BARRES_TOURS := 11                 # une barre = 1000 tours
const BARRES_ESSENCE := 8
const METRES_VIDANGE := 1000000.0        # le voyant d'huile s'allume à 1000 km

const FOND := Color("141518")
const CARBONE := Color("26282c")
const ARGENT := Color("a9a79c")
const ARGENT_SOMBRE := Color("77766e")
const LCD := Color("a3a78c")
const ENCRE := Color("1c2018")
const SEGMENTS := {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd",
	"6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg"}
const CENTRE_ARC := Vector2(512, 433)    # milieu de l'arc des tours

# Quatre feuilles l'une sur l'autre. On ne redessine que celle qui change : tout refaire bloquait le jeu un instant sur le téléphone.
var _feuilles: Dictionary[String, Control] = {}
var _carbone := _tisser()
var _face: Control                       # la feuille en train d'être dessinée
var _vu := {"vitesse": 0, "tours": 0, "essence": BARRES_ESSENCE, "km": "0.0", "heure": "0:00",
	"gauche": false, "droite": false, "huile": false, "moteur": false, "phare": false, "batterie": false}


func _init() -> void:
	size = TAILLE
	msaa_2d = Viewport.MSAA_4X
	disable_3d = true
	transparent_bg = false
	render_target_update_mode = SubViewport.UPDATE_ONCE
	for nom: String in ["fond", "tours", "vitesse", "reste"]:
		var feuille := Control.new()
		feuille.size = FACE
		feuille.scale = Vector2(TAILLE) / FACE
		feuille.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		feuille.draw.connect(_dessiner.bind(nom))
		add_child(feuille)
		_feuilles[nom] = feuille


## Change une ou plusieurs valeurs. Sans vrai changement, on ne redessine pas.
func montrer(valeurs: Dictionary) -> void:
	var change := false
	for nom: String in valeurs:
		if _vu[nom] != valeurs[nom]:
			_vu[nom] = valeurs[nom]
			change = true
			_feuilles[nom if nom in _feuilles else "reste"].queue_redraw()
	if change:
		render_target_update_mode = SubViewport.UPDATE_ONCE


func valeur(nom: String) -> Variant:
	return _vu[nom]


static func barres_tours(tours: float) -> int:
	return clampi(roundi(tours / 1000.0), 0, BARRES_TOURS)


## Manuel : quand il ne reste qu'une barre, il reste environ 1,5 litre.
static func barres_essence(litres: float, reservoir: float) -> int:
	if litres <= MoteurScooter.LITRES_RESERVE:
		return 1
	var part := (litres - MoteurScooter.LITRES_RESERVE) / (reservoir - MoteurScooter.LITRES_RESERVE)
	return clampi(1 + ceili(part * (BARRES_ESSENCE - 1)), 1, BARRES_ESSENCE)


static func _tisser() -> ImageTexture:
	var image := Image.create_empty(32, 50, false, Image.FORMAT_RGB8)
	image.fill(FOND)
	image.fill_rect(Rect2i(0, 0, 13, 9), CARBONE)
	image.fill_rect(Rect2i(16, 25, 13, 9), CARBONE)
	return ImageTexture.create_from_image(image)


func _dessiner(nom: String) -> void:
	_face = _feuilles[nom]
	match nom:
		"fond": _dessiner_fond()
		"tours": _dessiner_tours()
		"vitesse": _nombre(str(_vu["vitesse"]), Vector2(596, 312), 132)
		"reste": _dessiner_reste()


## Tout ce qui ne change jamais.
func _dessiner_fond() -> void:
	_face.draw_rect(Rect2(Vector2.ZERO, FACE), FOND)
	_face.draw_texture_rect(_carbone, Rect2(0, 0, 1024, 900), true)      # tissage carbone : une petite image répétée
	_dessiner_cadre()
	_dessiner_couronne()
	_dessiner_lcd()
	_dessiner_reperes()


func _dessiner_cadre() -> void:
	_poly([Vector2(40, 165), Vector2(150, 88), Vector2(330, 50), Vector2(512, 40), Vector2(694, 50), Vector2(874, 88), Vector2(984, 165),
		Vector2(914, 185), Vector2(824, 128), Vector2(674, 94), Vector2(512, 85), Vector2(350, 94), Vector2(200, 128), Vector2(110, 185)], ARGENT)
	for s: float in [-1.0, 1.0]:
		_poly(_cote([Vector2(472, 165), Vector2(402, 185), Vector2(228, 318), Vector2(198, 458), Vector2(252, 470)], s), ARGENT)
		_poly(_cote([Vector2(252, 470), Vector2(198, 458), Vector2(118, 656), Vector2(118, 812)], s), ARGENT_SOMBRE)
	_poly([Vector2(394, 656), Vector2(630, 656), Vector2(630, 812), Vector2(394, 812)], ARGENT_SOMBRE.lightened(0.12))
	_texte("x1000rpm", Vector2(512, 72), 24, FOND)
	# Plaque du constructeur
	_poly([Vector2(440, 676), Vector2(584, 676), Vector2(584, 800), Vector2(440, 800)], Color("202226"))
	_face.draw_set_transform(Vector2(512, 726), 0.0, Vector2(1.45, 1.0))
	_face.draw_arc(Vector2.ZERO, 34, 0, TAU, 40, Color.WHITE, 4, true)
	_face.draw_set_transform(Vector2.ZERO)
	_texte("K", Vector2(512, 744), 50, Color.WHITE)
	_texte("KYMCO", Vector2(512, 791), 28, Color.WHITE)


## Compte-tours : barres en éventail.
func _dessiner_tours() -> void:
	var pas := deg_to_rad(100.0) / BARRES_TOURS
	for i in BARRES_TOURS:
		var a := -deg_to_rad(50.0) + pas * i
		_secteur(a + pas * 0.1, a + pas * 0.9, 226, 284, ENCRE if i < int(_vu["tours"]) else Color(ENCRE, 0.10))


## Le fond du compte-tours, puis la couronne sombre et ses traits argentés.
func _dessiner_couronne() -> void:
	_poly([Vector2(290, 140), Vector2(734, 140), Vector2(740, 318), Vector2(284, 318)], LCD.darkened(0.06))
	var pas := deg_to_rad(100.0) / BARRES_TOURS
	_secteur(-deg_to_rad(58.0), deg_to_rad(58.0), 160, 218, Color("2b2b2a"), 24)
	for i in BARRES_TOURS + 1:
		var a := -deg_to_rad(50.0) + pas * i
		_face.draw_line(_rayon(a, 178), _rayon(a, 218), ARGENT.lightened(0.25), 7, true)


func _dessiner_lcd() -> void:
	var contour: Array[Vector2] = []
	for i in 13:
		contour.append(_rayon(deg_to_rad(-50.0 + 100.0 * i / 12.0), 172))
	contour.append_array([Vector2(710, 458), Vector2(630, 656), Vector2(394, 656), Vector2(314, 458)])
	_poly(contour, LCD)
	_texte("km/h", Vector2(640, 442), 27, ENCRE)
	_texte("km", Vector2(638, 495), 20, ENCRE)
	_texte("ODO", Vector2(384, 492), 20, ENCRE)
	_texte("E", Vector2(398, 545), 30, ENCRE)
	_texte("F", Vector2(642, 545), 30, ENCRE)
	var c := Vector2(508, 592)                               # pompe à essence
	_face.draw_rect(Rect2(c - Vector2(11, 15), Vector2(20, 30)), ENCRE)
	_face.draw_rect(Rect2(c - Vector2(7, 11), Vector2(12, 9)), LCD)
	_face.draw_polyline(PackedVector2Array([c + Vector2(9, 0), c + Vector2(15, 2), c + Vector2(16, 12), c + Vector2(20, 10), c + Vector2(20, -8), c + Vector2(14, -14)]), ENCRE, 3, true)


## Kilomètres, heure, essence et voyants : ils changent rarement.
func _dessiner_reste() -> void:
	_nombre(str(_vu["km"]), Vector2(612, 460), 36)
	_nombre(str(_vu["heure"]), Vector2(612, 510), 44)
	# Essence : barres en arc de E (vide) à F (plein)
	for i in BARRES_ESSENCE:
		var a0 := deg_to_rad(158.0 - 17.0 * i)
		var a1 := a0 - deg_to_rad(14.0)
		var points: Array[Vector2] = []
		for p: Vector2 in [Vector2(a0, 1.0), Vector2(a1, 1.0), Vector2(a1, 0.82), Vector2(a0, 0.82)]:
			points.append(Vector2(512, 528) + Vector2(cos(p.x) * 152, sin(p.x) * 118) * p.y)
		_poly(points, ENCRE if i < int(_vu["essence"]) else Color(ENCRE, 0.10))
	_dessiner_voyants()


## Les deux plaques MODE et ADJ., toujours pareilles.
func _dessiner_reperes() -> void:
	for s: float in [-1.0, 1.0]:
		_poly(_cote([Vector2(287, 455), Vector2(409, 455), Vector2(400, 492), Vector2(345, 540), Vector2(296, 492)], s), Color("2c2d31"))
	_texte("MODE", Vector2(164, 492), 26, Color("77787c"))
	_texte("ADJ.", Vector2(860, 492), 26, Color("77787c"))


func _dessiner_voyants() -> void:
	for s: float in [-1.0, 1.0]:
		var allume: bool = _vu["gauche"] if s < 0.0 else _vu["droite"]
		_poly(_cote([Vector2(366, 198), Vector2(279, 158), Vector2(267, 290)], s), _lampe(Color("2ee08a"), allume))
		var m := Vector2(512 + s * 303, 208)
		var fleche := PackedVector2Array()
		for p: Vector2 in [Vector2(30, 0), Vector2(4, -24), Vector2(4, -11), Vector2(-22, -11), Vector2(-22, 11), Vector2(4, 11), Vector2(4, 24), Vector2(30, 0)]:
			fleche.append(m + Vector2(p.x * s, p.y))
		_face.draw_polyline(fleche, Color.WHITE, 4, true)
	# Plein phare (bleu) et huile à changer (rouge)
	_poly(_cote([Vector2(410, 322), Vector2(338, 345), Vector2(318, 402), Vector2(408, 402)], -1.0), _lampe(Color("2f6bff"), _vu["phare"]))
	_poly(_cote([Vector2(410, 322), Vector2(338, 345), Vector2(318, 402), Vector2(408, 402)], 1.0), _lampe(Color("ff3a26"), _vu["huile"]))
	for i in 3:
		_face.draw_line(Vector2(118, 362 + i * 10), Vector2(136, 362 + i * 10), Color.WHITE, 3, true)
	_face.draw_arc(Vector2(144, 372), 14, -PI / 2.0, PI / 2.0, 16, Color.WHITE, 3, true)
	_face.draw_line(Vector2(144, 358), Vector2(144, 386), Color.WHITE, 3, true)
	_face.draw_polyline(PackedVector2Array([Vector2(846, 370), Vector2(858, 380), Vector2(858, 388), Vector2(888, 388), Vector2(904, 370), Vector2(888, 374), Vector2(858, 374)]), Color.WHITE, 3, true)
	# Contrôle du moteur et batterie
	_face.draw_circle(Vector2(236, 570), 34, _lampe(Color("ff5a22"), _vu["moteur"]), true, -1.0, true)
	_face.draw_polyline(PackedVector2Array([Vector2(216, 562), Vector2(226, 562), Vector2(226, 556), Vector2(246, 556), Vector2(252, 564), Vector2(258, 564),
		Vector2(258, 582), Vector2(250, 586), Vector2(226, 586), Vector2(216, 578), Vector2(216, 562)]), Color.WHITE, 3, true)
	_face.draw_circle(Vector2(788, 570), 34, _lampe(Color("ff2a2a"), _vu["batterie"]), true, -1.0, true)
	_face.draw_rect(Rect2(768, 560, 40, 24), Color.WHITE, false, 3)
	for x: float in [775.0, 795.0]:
		_face.draw_line(Vector2(x, 556), Vector2(x + 6, 556), Color.WHITE, 4)


func _lampe(couleur: Color, allumee: bool) -> Color:
	return couleur if allumee else couleur.darkened(0.62)


func _poly(points: Array[Vector2], couleur: Color) -> void:
	_face.draw_colored_polygon(PackedVector2Array(points), couleur)


## Points donnés depuis l'axe du milieu, placés à gauche (s = -1) ou à droite (s = 1).
func _cote(points: Array[Vector2], s: float) -> Array[Vector2]:
	var r: Array[Vector2] = []
	for p: Vector2 in points:
		r.append(Vector2(512 + s * p.x, p.y))
	return r


## Angle 0 = vers le haut, positif vers la droite.
func _rayon(angle: float, r: float) -> Vector2:
	return CENTRE_ARC + Vector2(sin(angle), -cos(angle)) * r


func _secteur(a0: float, a1: float, r0: float, r1: float, couleur: Color, n := 2) -> void:
	var points: Array[Vector2] = []
	for i in n + 1:
		points.append(_rayon(lerpf(a0, a1, float(i) / n), r1))
	for i in n + 1:
		points.append(_rayon(lerpf(a1, a0, float(i) / n), r0))
	_poly(points, couleur)


func _texte(t: String, bas_milieu: Vector2, taille: int, couleur: Color) -> void:
	var police := ThemeDB.fallback_font
	var large := police.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	_face.draw_string(police, bas_milieu - Vector2(large / 2.0, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, couleur)


## Chiffres à sept barres, alignés à droite. haut_droite : coin du dernier chiffre.
func _nombre(t: String, haut_droite: Vector2, h: float) -> void:
	var x := haut_droite.x
	for i in range(t.length() - 1, -1, -1):
		var c := t[i]
		if c == "." or c == ":":
			x -= h * 0.16
			for part: float in ([0.94] if c == "." else [0.3, 0.7]):
				_face.draw_rect(Rect2(x, haut_droite.y + h * part - h * 0.05, h * 0.1, h * 0.1), ENCRE)
			x -= h * 0.08
			continue
		x -= h * 0.54
		_chiffre(c, Vector2(x, haut_droite.y), h)
		x -= h * 0.20


func _chiffre(c: String, coin: Vector2, h: float) -> void:
	var l := h * 0.54
	var e := h * 0.12                                        # épaisseur
	var m := h * 0.02                                        # petit vide entre deux barres
	var barres := {"a": [Vector2(0, 0), Vector2(l, 0)], "g": [Vector2(0, h / 2.0), Vector2(l, h / 2.0)], "d": [Vector2(0, h), Vector2(l, h)],
		"f": [Vector2(0, 0), Vector2(0, h / 2.0)], "b": [Vector2(l, 0), Vector2(l, h / 2.0)],
		"e": [Vector2(0, h / 2.0), Vector2(0, h)], "c": [Vector2(l, h / 2.0), Vector2(l, h)]}
	for nom: String in SEGMENTS[c]:
		var p: Vector2 = barres[nom][0]
		var q: Vector2 = barres[nom][1]
		var sens := (q - p).normalized()
		var bord := sens.orthogonal() * e / 2.0
		p += sens * m
		q -= sens * m
		var hexa: Array[Vector2] = []
		for v: Vector2 in [p, p + sens * e / 2.0 + bord, q - sens * e / 2.0 + bord, q, q - sens * e / 2.0 - bord, p + sens * e / 2.0 - bord]:
			hexa.append(coin + v.lerp(Vector2(l, h) / 2.0, 0.06) + Vector2((h - v.y) * 0.05, 0))
		_poly(hexa, ENCRE)
