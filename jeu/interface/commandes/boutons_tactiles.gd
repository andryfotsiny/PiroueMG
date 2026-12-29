class_name BoutonsTactiles
extends Control
## Boutons tactiles qui marchent à plusieurs doigts en même temps
## (gauche + gaz, par exemple). Chaque bouton "appuie" sur une action
## (gauche, droite, gaz, frein, recul), exactement comme une touche du clavier.

signal appui(action: String)            # boutons à un seul coup : vue, pause

const PAR_APPUI := ["vue", "pause"]     # un doigt qui glisse dessus ne les déclenche pas

var doigts := {}   # numéro du doigt -> nom de l'action qu'il tient


func _ready() -> void:
	# Le parent est un CanvasLayer (pas un Control) : on prend la taille de l'écran nous-mêmes.
	size = get_viewport_rect().size
	get_viewport().size_changed.connect(func() -> void: size = get_viewport_rect().size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # on lit les doigts nous-mêmes
	resized.connect(queue_redraw)


func _rectangles() -> Dictionary:
	var reglages := ReglagesJoueur.actuels()
	var u := size.y * 0.22 * reglages.echelle_boutons()     # taille d'un bouton, proportionnelle à l'écran
	var marge := u * 0.25
	var bas := size.y - marge
	var rects := {
		"pause": Rect2(size.x - marge - u * 0.6, 70.0, u * 0.6, u * 0.6),
		"vue": Rect2(size.x - marge * 1.5 - u * 1.4, 70.0, u * 0.8, u * 0.6),
		"gauche": Rect2(marge, bas - u, u, u),
		"droite": Rect2(marge * 2.0 + u, bas - u, u, u),
		"frein": Rect2(size.x - marge * 2.0 - u * 2.3, bas - u, u, u),
		"recul": Rect2(size.x - marge * 2.0 - u * 2.3, bas - u * 1.75 - marge, u, u * 0.75),
		"gaz": Rect2(size.x - marge - u * 1.3, bas - u * 1.3, u * 1.3, u * 1.3),
	}
	if reglages.gaucher:                                    # comme dans un miroir, sauf vue et pause
		for nom: String in rects:
			if nom not in PAR_APPUI:
				rects[nom].position.x = size.x - rects[nom].end.x
		var gauche: Rect2 = rects["gauche"]
		rects["gauche"] = rects["droite"]
		rects["droite"] = gauche
	return rects


func _action_sous(pos: Vector2) -> String:
	var rects := _rectangles()
	for nom: String in rects:
		if (rects[nom] as Rect2).grow(10.0).has_point(pos):
			return nom
	return ""


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var e := make_input_local(event) as InputEventScreenTouch
		if e.pressed:
			_appuyer(e.index, _action_sous(e.position))
		else:
			_appuyer(e.index, "")
	elif event is InputEventScreenDrag:
		var e := make_input_local(event) as InputEventScreenDrag
		var action := _action_sous(e.position)          # le doigt peut glisser d'un bouton à l'autre
		if action not in PAR_APPUI:
			_appuyer(e.index, action)


func _appuyer(doigt: int, action: String) -> void:
	var ancienne: String = doigts.get(doigt, "")
	if ancienne == action:
		return
	if ancienne != "":
		if ancienne not in PAR_APPUI:
			Input.action_release(ancienne)
		doigts.erase(doigt)
	if action != "":
		doigts[doigt] = action
		if action in PAR_APPUI:
			appui.emit(action)
		else:
			Input.action_press(action)
	queue_redraw()


## Lâche tous les boutons (au moment de la pause).
func relacher() -> void:
	for doigt: int in doigts.keys():
		_appuyer(doigt, "")


func _draw() -> void:
	if size.y < 50.0:
		return   # la taille de l'écran n'est pas encore connue
	var rects := _rectangles()
	var textes := {"pause": "II", "vue": "VUE", "gauche": "<", "droite": ">", "frein": "FREIN", "recul": "ARRIÈRE", "gaz": "GAZ"}
	var police := ThemeDB.fallback_font
	for nom: String in rects:
		var r: Rect2 = rects[nom]
		var appuye := doigts.values().has(nom)
		var couleur := Color(1, 1, 1, 0.55 if appuye else 0.22)
		draw_rect(r, couleur, true)
		draw_rect(r, Color(1, 1, 1, 0.7), false, 3.0)
		var taille := int(r.size.y * (0.3 if nom not in PAR_APPUI else 0.4))
		var t: String = textes[nom]
		var dim := police.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille)
		if dim.x > r.size.x * 0.86:          # texte trop long : on le réduit pour qu'il tienne
			taille = int(taille * r.size.x * 0.86 / dim.x)
			dim = police.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille)
		draw_string(police, r.get_center() + Vector2(-dim.x / 2.0, dim.y * 0.3), t,
			HORIZONTAL_ALIGNMENT_LEFT, -1, taille, Color(1, 1, 1, 0.95))
