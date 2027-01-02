class_name ImageTouches
extends Control
## Les touches qui ne bougent pas, dessinées une fois dans une image puis collées à l'écran : un seul dessin au lieu de 200.
## L'image est refaite seulement quand une touche change (allumée, tenue, déplacée...).

const MARGE := 4.0                               # autour d'une touche, pour ne pas couper son bord

var _vue := SubViewport.new()
var _dessin := Control.new()
var _morceaux: Array[Rect2] = []
var _echelle := 1.0                              # points de l'écran pour une unité du jeu : l'image reste nette


## « dessiner » reçoit le Control sur lequel tracer les touches.
func _init(dessiner: Callable) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var matiere := CanvasItemMaterial.new()
	matiere.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA      # dans l'image, les couleurs ont déjà leur transparence
	material = matiere
	_vue.transparent_bg = true
	_vue.disable_3d = true
	_vue.gui_disable_input = true
	_vue.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_dessin.draw.connect(func() -> void: dessiner.call(_dessin))
	_vue.add_child(_dessin)
	add_child(_vue)


## Transparence des touches : ici elle doit aussi baisser les couleurs.
func choisir_opacite(part: float) -> void:
	self_modulate = Color(part, part, part)


func refaire(rects: Array[Rect2], taille: Vector2) -> void:
	var ecran := get_window().size
	_echelle = ecran.y / taille.y
	if _vue.size != ecran:
		_vue.size = ecran
	_vue.oversampling_override = _echelle
	_dessin.size = taille
	_dessin.scale = Vector2.ONE * _echelle
	_morceaux = _reunir(rects)
	_dessin.queue_redraw()
	_vue.render_target_update_mode = SubViewport.UPDATE_ONCE
	queue_redraw()


## Deux touches qui se chevauchent forment un seul morceau : sinon leur coin commun serait collé deux fois.
static func _reunir(rects: Array[Rect2]) -> Array[Rect2]:
	var morceaux: Array[Rect2] = []
	for r in rects:
		var m := r.grow(MARGE)
		var i := 0
		while i < morceaux.size():
			if m.intersects(morceaux[i]):
				m = m.merge(morceaux[i])
				morceaux.remove_at(i)
				i = 0
			else:
				i += 1
		morceaux.append(m)
	return morceaux


func _draw() -> void:
	for m in _morceaux:
		draw_texture_rect_region(_vue.get_texture(), m, Rect2(m.position * _echelle, m.size * _echelle))
