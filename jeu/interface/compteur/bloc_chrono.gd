class_name BlocChrono
extends Control
## À côté de la carte ronde : la part de la route déjà faite, le temps, et l'écart au dernier kilomètre.
## Il affiche seulement.

const LARGEUR := 200.0
const SANS_RECORD := Color(0.20, 0.22, 0.28, 0.85)
const MIEUX := Color(0.08, 0.41, 0.26, 0.9)
const MOINS_BIEN := Color(0.60, 0.10, 0.19, 0.9)

var temps := StyleCompteur.etiquette(29, StyleCompteur.BLANC, HORIZONTAL_ALIGNMENT_RIGHT)
var passage := StyleCompteur.etiquette(26, StyleCompteur.BLANC, HORIZONTAL_ALIGNMENT_RIGHT)
var couleur_passage := SANS_RECORD
var _part := StyleCompteur.etiquette(54)
var _mot := StyleCompteur.etiquette(23, StyleCompteur.GRIS)
var _nom_passage := StyleCompteur.etiquette(21, StyleCompteur.GRIS)


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	var nom_temps := StyleCompteur.etiquette(21, StyleCompteur.GRIS)
	nom_temps.text = "TEMPS"
	_mot.text = "PARCOURS"
	for l: Array in [[_part, Rect2(0, -6, 100, 60)], [_mot, Rect2(90, 2, 110, 34)], [nom_temps, Rect2(12, 54, 80, 32)], [temps, Rect2(60, 54, LARGEUR - 68, 32)],
			[_nom_passage, Rect2(8, 89, 80, 30)], [passage, Rect2(56, 89, LARGEUR - 68, 30)]]:
		add_child(l[0])
		l[0].position = l[1].position
		l[0].size = l[1].size


func commencer() -> void:
	visible = true
	passage.text = ""
	_nom_passage.text = ""
	avancer(0.0, "0:00,00")


func avancer(part: float, temps_: String) -> void:
	temps.text = temps_
	var texte := "%d%%" % int(clampf(part, 0.0, 1.0) * 100.0)
	if _part.text != texte:
		_part.text = texte
		_mot.position.x = StyleCompteur.largeur(texte, 54) + 10.0


## Au passage d'un kilomètre. Il reste affiché jusqu'au suivant.
func passer(nom: String, texte: String, couleur := SANS_RECORD) -> void:
	_nom_passage.text = nom
	passage.text = texte
	couleur_passage = couleur
	queue_redraw()


func effacer() -> void:
	visible = false
	temps.text = ""
	passage.text = ""
	queue_redraw()


func _draw() -> void:
	_bande(54.0, 32.0, Color(StyleCompteur.FOND, 0.65))
	if passage.text != "":
		_bande(89.0, 30.0, couleur_passage)


## Un rectangle un peu penché, comme les lettres.
func _bande(haut: float, h: float, couleur: Color) -> void:
	var biais := 0.2
	var x := (120.0 - haut) * biais - 12.0
	draw_colored_polygon(PackedVector2Array([Vector2(x, haut), Vector2(x + LARGEUR, haut), Vector2(x + LARGEUR - h * biais, haut + h), Vector2(x - h * biais, haut + h)]), couleur)
