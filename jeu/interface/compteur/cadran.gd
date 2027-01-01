class_name Cadran
extends Control
## Le compteur rond : la vitesse en grand, les tours du moteur autour. Il affiche seulement.
## Le fond est dessiné une fois ; seule l'aiguille est redessinée, et seulement quand elle bouge.

const RAYON := 102.0
const TAILLE := Vector2(2.0 * RAYON, 2.0 * RAYON + 22.0)
const DEBUT := 140.0                     # degrés
const OUVERTURE := 260.0
const TOURS_MAX := 9000.0
const ZONE_ROUGE := 8000.0               # tours par minute (estimé)
const PAS_TOURS := 40.0                  # en dessous, l'aiguille ne bouge pas à l'œil

var tours := 0.0
var recule := false
var feux := false
var vitesse := StyleCompteur.etiquette(88, StyleCompteur.BLANC, HORIZONTAL_ALIGNMENT_CENTER)
var distance := StyleCompteur.etiquette(20, StyleCompteur.GRIS, HORIZONTAL_ALIGNMENT_CENTER)
var _feux := StyleCompteur.etiquette(19, StyleCompteur.GRIS, HORIZONTAL_ALIGNMENT_RIGHT)
var _aiguille := Control.new()
var _milieu := Vector2(RAYON, RAYON)


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = TAILLE
	_aiguille.mouse_filter = MOUSE_FILTER_IGNORE
	_aiguille.draw.connect(_dessiner_aiguille)
	add_child(_aiguille)
	_poser(vitesse, Rect2(0, RAYON + 6, 2.0 * RAYON, 100))
	_poser(distance, Rect2(0, 2.0 * RAYON - 4, 2.0 * RAYON, 26))
	_poser(_feux, Rect2(RAYON - 78, RAYON - 24, 50, 28))
	_feux.text = "FEUX"
	var unite := StyleCompteur.etiquette(19, StyleCompteur.GRIS)
	unite.text = "KM/H"
	_poser(unite, Rect2(RAYON + 28, RAYON - 24, 50, 28))
	for i in int(TOURS_MAX / 1000.0) + 1:
		var n := StyleCompteur.etiquette(17, StyleCompteur.ROUGE if i * 1000.0 >= ZONE_ROUGE else StyleCompteur.GRIS, HORIZONTAL_ALIGNMENT_CENTER)
		n.text = str(i)
		_poser(n, Rect2(_milieu + Vector2.from_angle(_angle(i * 1000.0)) * (RAYON - 18.0) - Vector2(12, 12), Vector2(24, 24)))
	allumer_feux(false)


func _poser(l: Label, r: Rect2) -> void:
	add_child(l)
	l.position = r.position
	l.size = r.size


static func _angle(t: float) -> float:
	return deg_to_rad(DEBUT + OUVERTURE * clampf(t / TOURS_MAX, 0.0, 1.0))


func montrer(metres_par_seconde: float, tours_: float, recule_: bool) -> void:
	var texte := str(roundi(absf(metres_par_seconde) * 3.6))
	if vitesse.text != texte:
		vitesse.text = texte
	if absf(tours_ - tours) >= PAS_TOURS or recule_ != recule or (tours_ == 0.0 and tours != 0.0):
		tours = tours_
		recule = recule_
		_aiguille.queue_redraw()


func allumer_feux(oui: bool) -> void:
	feux = oui
	_feux.add_theme_color_override("font_color", StyleCompteur.VERT if oui else Color(StyleCompteur.GRIS, 0.5))


func _draw() -> void:
	draw_circle(_milieu, RAYON, Color(StyleCompteur.FOND, 0.5), true, -1.0, true)
	for i in int(TOURS_MAX / 1000.0):
		var rouge := i * 1000.0 >= ZONE_ROUGE
		draw_arc(_milieu, RAYON, _angle(i * 1000.0) + 0.02, _angle((i + 1) * 1000.0) - 0.02, 12,
				StyleCompteur.ROUGE if rouge else Color(StyleCompteur.BLANC, 0.45), 4.0 if rouge else 2.4, true)
	draw_arc(_milieu - Vector2(0, 10), 19.0, 0.0, TAU, 32, Color(StyleCompteur.BLANC, 0.45), 1.4, true)


func _dessiner_aiguille() -> void:
	var fin := _angle(tours)
	if tours > 0.0:
		_aiguille.draw_arc(_milieu, RAYON - 16.0, _angle(0.0), fin, 40, Color(StyleCompteur.BLANC, 0.17), 21.0)
		_aiguille.draw_arc(_milieu, RAYON, _angle(0.0), minf(fin, _angle(ZONE_ROUGE) - 0.02), 48, StyleCompteur.BLANC, 4.0, true)
	var v := Vector2.from_angle(fin)
	_aiguille.draw_line(_milieu + v * (RAYON - 27.0), _milieu + v * (RAYON + 1.0), StyleCompteur.BLANC, 4.5, true)
	_aiguille.draw_set_transform(_milieu - Vector2(0, 10), PI if recule else 0.0)      # elle avance ou elle recule : pas de vitesses à passer
	_aiguille.draw_colored_polygon(StyleCompteur.fleche(11.0), StyleCompteur.ROUGE if recule else StyleCompteur.BLANC)
	_aiguille.draw_set_transform(Vector2.ZERO)


## Une place en bas, à côté des touches du gaz, où il ne cache aucune touche. Il se rapproche du milieu s'il le faut.
static func chercher_place(ecran: Vector2, touches: Array[Rect2], gaz_a_gauche: bool) -> Vector2:
	var sens := 1.0 if gaz_a_gauche else -1.0
	var y := ecran.y - TAILLE.y - 22.0
	var x := 0.0 if gaz_a_gauche else ecran.x - TAILLE.x
	while x >= 0.0 and x <= ecran.x - TAILLE.x:
		var ici := Rect2(Vector2(x, y), TAILLE)
		if absf(ici.get_center().x - ecran.x / 2.0) < RAYON + 90.0:      # le scooter est là
			break
		if not touches.any(func(t: Rect2) -> bool: return t.grow(16.0).intersects(ici)):
			return ici.position
		x += sens * 8.0
	return Vector2(ecran.x / 2.0 - sens * (RAYON + 90.0) - RAYON, y)
