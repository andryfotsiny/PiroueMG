class_name Compteur
extends CanvasLayer
## L'affichage en roulant : le cadran rond, le nom de l'endroit, un conseil, la prochaine borne et les images par seconde.
## Les cartes et le chrono sont ajoutés par chaque lieu.

const COIN := Vector2(24, 22)            # la place des cartes, en haut à gauche
const HAUT_AIDE := 66.0
const HAUT_AIDE_BORNE := 106.0           # plus bas quand une borne est affichée

var cadran := Cadran.new()
var _distance := cadran.distance
var _nature := _large(30, 20.0)
var _aide := _large(28, HAUT_AIDE)
var _borne := _large(44, 10.0)
var _nom_borne := _large(24, 62.0, StyleCompteur.JAUNE)
var _images := _large(22, 22.0)


func _ready() -> void:
	add_child(cadran)
	for l: Label in [_nature, _aide, _borne, _nom_borne, _images]:
		add_child(l)
	_images.offset_right = -30
	_images.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _process(_dt: float) -> void:
	if _images.visible:
		_images.text = "%d images/s" % int(Engine.get_frames_per_second())


## Sur toute la largeur, texte au milieu.
func _large(taille: int, haut: float, couleur := StyleCompteur.BLANC) -> Label:
	var l := StyleCompteur.etiquette(taille, couleur, HORIZONTAL_ALIGNMENT_CENTER)
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = haut
	return l


func montrer_images(oui: bool) -> void:
	_images.visible = oui


## Le cadran se met à côté du gaz, sans cacher une touche.
func placer_cadran(touches: Array[Rect2], gaz_a_gauche: bool) -> void:
	cadran.position = Cadran.chercher_place(get_viewport().get_visible_rect().size, touches, gaz_a_gauche)


func afficher_distance(metres: float) -> void:
	_distance.text = ReglagesJoueur.texte_distance(metres)


## Un conseil sous le nom de l'endroit. Vide = rien.
func afficher_aide(texte: String) -> void:
	_aide.text = texte


func afficher_lieu(nom: String) -> void:
	_nature.text = nom


## Ce qui vient : « 627 M », « KILOMÈTRE 4 ». Vide = rien.
func afficher_borne(metres: float, nom: String) -> void:
	_borne.text = "" if nom == "" else "%d M" % ceili(maxf(metres, 0.0))
	_nom_borne.text = nom
	_aide.offset_top = HAUT_AIDE if nom == "" else HAUT_AIDE_BORNE


func afficher_nature(est_reel: bool, source: String) -> void:
	if not est_reel:
		_nature.text = "ROUTE INVENTÉE (pas du GPS)"
	elif source == "video":
		_nature.text = "Ma cour"
	else:
		_nature.text = "Route réelle (GPS)"
	_nature.add_theme_color_override("font_color", Color.WHITE if est_reel else Color(1.0, 0.65, 0.2))
