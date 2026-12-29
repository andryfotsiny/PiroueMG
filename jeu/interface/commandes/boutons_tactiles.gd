class_name BoutonsTactiles
extends Control
## Boutons tactiles qui marchent à plusieurs doigts en même temps
## (gauche + gaz, par exemple). Chaque bouton "appuie" sur une action
## (gauche, droite, gaz, frein, recul), exactement comme une touche du clavier.

var doigts := {}   # numéro du doigt -> nom de l'action qu'il tient


func _ready() -> void:
	# Le parent est un CanvasLayer (pas un Control) : on prend la taille de l'écran nous-mêmes.
	size = get_viewport_rect().size
	get_viewport().size_changed.connect(func() -> void: size = get_viewport_rect().size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # on lit les doigts nous-mêmes
	resized.connect(queue_redraw)


func _rectangles() -> Dictionary:
	var u := size.y * 0.22        # taille d'un bouton, proportionnelle à l'écran
	var marge := u * 0.25
	var bas := size.y - marge
	return {
		"gauche": Rect2(marge, bas - u, u, u),
		"droite": Rect2(marge * 2.0 + u, bas - u, u, u),
		"frein": Rect2(size.x - marge * 2.0 - u * 2.3, bas - u, u, u),
		"recul": Rect2(size.x - marge * 2.0 - u * 2.3, bas - u * 1.75 - marge, u, u * 0.75),
		"gaz": Rect2(size.x - marge - u * 1.3, bas - u * 1.3, u * 1.3, u * 1.3),
	}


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
		_appuyer(e.index, _action_sous(e.position))   # le doigt peut glisser d'un bouton à l'autre


func _appuyer(doigt: int, action: String) -> void:
	var ancienne: String = doigts.get(doigt, "")
	if ancienne == action:
		return
	if ancienne != "":
		Input.action_release(ancienne)
		doigts.erase(doigt)
	if action != "":
		Input.action_press(action)
		doigts[doigt] = action
	queue_redraw()


func _draw() -> void:
	if size.y < 50.0:
		return   # la taille de l'écran n'est pas encore connue
	var rects := _rectangles()
	var textes := {"gauche": "<", "droite": ">", "frein": "FREIN", "recul": "ARRIÈRE", "gaz": "GAZ"}
	var police := ThemeDB.fallback_font
	for nom: String in rects:
		var r: Rect2 = rects[nom]
		var appuye := doigts.values().has(nom)
		var couleur := Color(1, 1, 1, 0.55 if appuye else 0.22)
		draw_rect(r, couleur, true)
		draw_rect(r, Color(1, 1, 1, 0.7), false, 3.0)
		var taille := int(r.size.y * 0.3)
		var t: String = textes[nom]
		var dim := police.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille)
		if dim.x > r.size.x * 0.86:          # texte trop long : on le réduit pour qu'il tienne
			taille = int(taille * r.size.x * 0.86 / dim.x)
			dim = police.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille)
		draw_string(police, r.get_center() + Vector2(-dim.x / 2.0, dim.y * 0.3), t,
			HORIZONTAL_ALIGNMENT_LEFT, -1, taille, Color(1, 1, 1, 0.95))
