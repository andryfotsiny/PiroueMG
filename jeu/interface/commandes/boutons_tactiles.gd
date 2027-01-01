class_name BoutonsTactiles
extends Control
## Commandes tactiles, à plusieurs doigts en même temps : volant à glisser, barre de gaz, frein...
## Chaque commande « appuie » sur une action (gauche, droite, gaz, frein, recul) comme une touche
## du clavier, avec une force de 0 à 1 pour le volant et le gaz.

signal appui(action: String)                    # boutons à un seul coup

const EN_HAUT := ["vue", "libre", "pause", "frein_arriere", "frein_avant"]     # ne changent pas de côté pour un gaucher
const PAR_APPUI := ["vue", "libre", "pause", "cligno_gauche", "cligno_droit", "moteur", "feux", "phare", "boule", "relever"]    # un doigt qui glisse dessus ne les déclenche pas
const GLISSIERES := ["volant", "gaz"]           # le doigt posé dessus les garde, même s'il déborde
const REPOS_VOLANT := 0.06                      # petit jeu au milieu du volant
const DOUCEUR_VOLANT := 1.5                     # plus grand = plus fin près du milieu
const HAUT_GAZ := 0.22                          # part de la barre où le gaz vaut 0 ...
const BAS_GAZ := 0.86                           # ... et où il vaut 1 (tout en bas)

const FOND := Color(0.07, 0.08, 0.10, 0.62)
const BORD := Color(1, 1, 1, 0.45)
const JAUNE := Color("f5c33b")
const ROUGE := Color("b3202c")
const VERT := Color("2ee08a")
const BLEU := Color("7fa8ff")
const CLAIR := Color(1, 1, 1, 0.95)

var doigts := {}                                # numéro du doigt -> commande qu'il tient
var direction_montree := 0.0:                   # -1 (droite) .. +1 (gauche) : clavier ou gyroscope
	set(v):
		if not is_equal_approx(v, direction_montree):
			direction_montree = v
			queue_redraw()

var clignotant := 0:                            # -1 gauche, 0 éteint, +1 droite
	set(v):
		clignotant = v
		queue_redraw()

var feux := FeuxScooter.Feux.ETEINTS:           # position de l'interrupteur des feux
	set(v):
		feux = v
		queue_redraw()
var boule_possible := false:                    # grisé à l'arrêt et en marche arrière
	set(v):
		if v != boule_possible:
			boule_possible = v
			queue_redraw()
var boule := false:                             # un clic : baissé, un autre : assis
	set(v):
		if v != boule:
			boule = v
			queue_redraw()
var plein_phare := false:
	set(v):
		plein_phare = v
		queue_redraw()

var moteur_tourne := false:
	set(v):
		if v != moteur_tourne:
			moteur_tourne = v
			queue_redraw()
var passer := false                              # il se relève : le même bouton passe l'animation
var seulement: Array[String] = []               # au garage et par terre : ces touches-là, les autres disparaissent
var garder_le_doigt := false                    # vue libre : un doigt qui tourne la caméra n'appuie pas en passant sur une touche
var eviter := Rect2()                           # au garage : la touche se pousse pour ne pas cacher ce panneau
var edition := false                            # page « Placer les touches » : on dessine, sans commander
var choisie := "":                              # en édition, la touche entourée de jaune
	set(v):
		choisie = v
		queue_redraw()

var _volant := 0.0                              # place du doigt : -1 (gauche) .. +1 (droite)
var _gaz_montre := 0.0


func _ready() -> void:
	# Le parent est un CanvasLayer (pas un Control) : on prend la taille de l'écran nous-mêmes.
	size = get_viewport_rect().size
	get_viewport().size_changed.connect(func() -> void: size = get_viewport_rect().size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # on lit les doigts nous-mêmes
	resized.connect(queue_redraw)


func _process(_dt: float) -> void:
	if edition:
		return
	var gaz := Input.get_action_strength("gaz")
	if not is_equal_approx(gaz, _gaz_montre):
		_gaz_montre = gaz
		queue_redraw()


func _rectangles() -> Dictionary:
	var reglages := ReglagesJoueur.actuels()
	# Tailles relevées sur l'image modèle de Michel, en part de la hauteur de l'écran.
	var h := size.y
	var u := h * reglages.echelle_boutons()
	var gauche := h * 0.08
	var droite := size.x - h * 0.06
	var bas := h * 0.95
	# Comme sur le vrai guidon : levier gauche = frein arrière, levier droit = frein avant.
	var haut_freins := bas - u * 0.635 - h * 0.02           # juste au-dessus de BOULE
	var frein := Vector2(u * 0.15, u * 0.17)
	var rects := {
		"pause": Rect2(droite - u * 0.09, 62.0, u * 0.09, u * 0.09),
		"libre": Rect2(droite - u * 0.205, 62.0, u * 0.09, u * 0.09),
		"vue": Rect2(droite - u * 0.34, 62.0, u * 0.11, u * 0.09),
		"volant": Rect2(gauche, bas - u * 0.16, u * 0.42, u * 0.16),
		"cligno_gauche": Rect2(gauche + u * 0.02, bas - u * 0.265, u * 0.11, u * 0.08),
		"cligno_droit": Rect2(gauche + u * 0.29, bas - u * 0.265, u * 0.11, u * 0.08),
		"klaxon": Rect2(gauche + u * 0.15, bas - u * 0.265, u * 0.12, u * 0.08),
		"boule": Rect2(gauche + u * 0.02, bas - u * 0.465, u * 0.38, u * 0.08),
		"feux": Rect2(gauche + u * 0.02, bas - u * 0.365, u * 0.18, u * 0.08),
		"phare": Rect2(gauche + u * 0.22, bas - u * 0.365, u * 0.18, u * 0.08),
		"gaz": Rect2(droite - u * 0.14, bas - u * 0.29, u * 0.14, u * 0.29),
		"frein_arriere": Rect2(Vector2(h * 0.33, haut_freins), frein),
		"frein_avant": Rect2(Vector2(size.x - h * 0.33 - frein.x, maxf(haut_freins, 62.0 + u * 0.09 + h * 0.02)), frein),
		"moteur": Rect2(droite - u * 0.315, bas - u * 0.28, u * 0.15, u * 0.085),
		"recul": Rect2(droite - u * 0.315, bas - u * 0.11, u * 0.15, u * 0.11),
	}
	if reglages.gaucher:                                    # comme dans un miroir, sauf les boutons du haut
		for nom: String in rects:
			if nom not in EN_HAUT:
				rects[nom].position.x = size.x - rects[nom].end.x
		var r: Rect2 = rects["cligno_gauche"]               # la flèche gauche reste à gauche
		rects["cligno_gauche"] = rects["cligno_droit"]
		rects["cligno_droit"] = r
		if rects["frein_avant"].intersects(rects["boule"]):     # BOULE est passée dessous
			rects["frein_avant"].position = Vector2(droite - u * 0.51 - h * 0.03, haut_freins)
	rects = _personnaliser(rects, reglages)
	if "relever" in seulement:                              # seulement par terre : on ne la déplace pas
		rects["relever"] = Rect2(size.x / 2.0 - h * 0.21, bas - h * 0.15, h * 0.42, h * 0.13)
	for nom: String in rects.keys():
		if not seulement.is_empty() and nom not in seulement:
			rects.erase(nom)
		elif eviter.has_area() and eviter.intersects(rects[nom]):
			rects[nom].position.y = minf(eviter.end.y + 6.0, size.y - rects[nom].size.y)
			if eviter.intersects(rects[nom]):
				rects[nom].position.x = eviter.position.x - rects[nom].size.x - 6.0
	return rects


## Applique les places et les tailles choisies par le joueur. Une touche reste toujours entière à l'écran.
func _personnaliser(rects: Dictionary, reglages: ReglagesJoueur) -> Dictionary:
	for nom: String in rects:
		if not reglages.places.has(nom) and not reglages.tailles.has(nom):
			continue
		var r: Rect2 = rects[nom]
		var taille: Vector2 = r.size * reglages.tailles.get(nom, 1.0)
		var milieu: Vector2 = reglages.places[nom] * size if reglages.places.has(nom) else r.get_center()
		milieu = milieu.clamp(taille / 2.0, size - taille / 2.0)
		rects[nom] = Rect2(milieu - taille / 2.0, taille)
	if reglages.places.has("frein_arriere") and not reglages.places.has("frein_avant"):
		var ar: Vector2 = rects["frein_arriere"].get_center()           # le frein avant reste en face, comme dans un miroir
		rects["frein_avant"].position = Vector2(size.x - ar.x, ar.y) - rects["frein_avant"].size / 2.0
	return rects


## Change le côté du gaz. Les touches déjà placées passent aussi de l'autre côté.
static func choisir_cote(reglages: ReglagesJoueur, gaucher: bool) -> void:
	if reglages.gaucher == gaucher:
		return
	reglages.gaucher = gaucher
	var autre := {"cligno_gauche": "cligno_droit", "cligno_droit": "cligno_gauche"}
	var places := reglages.places.duplicate()
	var tailles := reglages.tailles.duplicate()
	reglages.places.clear()
	reglages.tailles.clear()
	for nom: String in places:
		var p: Vector2 = places[nom]
		reglages.places[autre.get(nom, nom)] = p if nom in EN_HAUT else Vector2(1.0 - p.x, p.y)
	for nom: String in tailles:
		reglages.tailles[autre.get(nom, nom)] = tailles[nom]


func rectangle(nom: String) -> Rect2:
	return _rectangles()[nom]


## Vide = toutes les touches. Un doigt posé sur une touche qui disparaît la lâche.
func montrer_seulement(noms: Array[String]) -> void:
	seulement = noms
	for doigt: int in doigts.keys():
		if not noms.is_empty() and doigts[doigt] not in noms:
			_tenir(doigt, "")
	queue_redraw()


func touche_sous(pos: Vector2) -> String:
	return _action_sous(pos)


func collees() -> bool:
	var rects := _rectangles().values()
	for i in rects.size():
		for j in i:
			if (rects[i] as Rect2).intersects(rects[j]):
				return true
	return false


func _action_sous(pos: Vector2) -> String:
	var rects := _rectangles()
	for nom: String in rects:
		if (rects[nom] as Rect2).grow(10.0).has_point(pos):
			return nom
	return ""


func _input(event: InputEvent) -> void:
	if edition:
		return
	if event is InputEventScreenTouch:
		var e := make_input_local(event) as InputEventScreenTouch
		_tenir(e.index, _action_sous(e.position) if e.pressed else "")
		_glisser(e.index, e.position)
	elif event is InputEventScreenDrag:
		var e := make_input_local(event) as InputEventScreenDrag
		if doigts.get(e.index, "") not in GLISSIERES and (doigts.has(e.index) or not garder_le_doigt):
			var action := _action_sous(e.position)          # le doigt peut passer du frein à la marche arrière
			if action not in PAR_APPUI and action not in GLISSIERES:
				_tenir(e.index, action)
		_glisser(e.index, e.position)


func _tenir(doigt: int, action: String) -> void:
	var ancienne: String = doigts.get(doigt, "")
	if ancienne == action or (action in GLISSIERES and doigts.values().has(action)):
		return
	if ancienne != "":
		doigts.erase(doigt)
		if ancienne == "volant":
			_tourner(0.0)
		elif ancienne not in PAR_APPUI:
			Input.action_release(ancienne)
	if action != "":
		doigts[doigt] = action
		if action in PAR_APPUI:
			appui.emit(action)
		elif action not in GLISSIERES:
			Input.action_press(action)
	queue_redraw()


## Le doigt bouge sur le volant ou sur la barre de gaz.
func _glisser(doigt: int, pos: Vector2) -> void:
	var nom: String = doigts.get(doigt, "")
	if nom not in GLISSIERES:
		return
	var r: Rect2 = _rectangles()[nom]
	if nom == "volant":
		_tourner(clampf((pos.x - r.get_center().x) / _course_volant(r), -1.0, 1.0))
	else:
		var force := clampf(((pos.y - r.position.y) / r.size.y - HAUT_GAZ) / (BAS_GAZ - HAUT_GAZ), 0.0, 1.0)
		if force > 0.0:
			Input.action_press("gaz", force)
		else:
			Input.action_release("gaz")
	queue_redraw()


func _tourner(place: float) -> void:
	_volant = place
	var force := pow(maxf(absf(place) - REPOS_VOLANT, 0.0) / (1.0 - REPOS_VOLANT), DOUCEUR_VOLANT * ReglagesJoueur.actuels().courbe_volant())
	for action: String in ["gauche", "droite"]:
		if force > 0.0 and (place < 0.0) == (action == "gauche"):
			Input.action_press(action, force)
		else:
			Input.action_release(action)


func _course_volant(r: Rect2) -> float:
	return (r.size.x - r.size.y) / 2.0


## Lâche toutes les commandes (au moment de la pause).
func relacher() -> void:
	for doigt: int in doigts.keys():
		_tenir(doigt, "")
	queue_redraw()


func _draw() -> void:
	if size.y < 50.0:
		return   # la taille de l'écran n'est pas encore connue
	var rects := _rectangles()
	for nom: String in rects:
		var r: Rect2 = rects[nom]
		var tenu := (doigts.values().has(nom) and nom != "boule") or (nom == "boule" and boule) or (edition and nom == choisie)
		_plaque(r, r.size.y / 2.0 if nom == "volant" else r.size.x * 0.16, JAUNE if tenu else BORD)
		var couleur := JAUNE if tenu else CLAIR
		match nom:
			"volant": _dessiner_volant(r, tenu)
			"gaz": _dessiner_gaz(r)
			"pause":
				for x: float in [-0.12, 0.12]:
					draw_rect(Rect2(r.get_center() + Vector2((x - 0.04) * r.size.x, -0.18 * r.size.y), Vector2(0.08, 0.36) * r.size), couleur)
			"libre": _dessiner_appareil(r, couleur)
			"moteur":
				_plaque(r, r.size.x * 0.16, JAUNE if tenu else BORD, Color(FOND if moteur_tourne else ROUGE, 0.8))
				_texte("STOP" if moteur_tourne else "DÉMARRER", r, 0.42, couleur)
			"cligno_gauche": _dessiner_fleche(r, -1)
			"cligno_droit": _dessiner_fleche(r, 1)
			"boule": _texte("BOULE", r, 0.42, couleur if boule_possible or edition else Color(CLAIR, 0.35))
			"klaxon": _dessiner_klaxon(r, couleur)
			"feux": _texte(["FEUX : NON", "POSITION", "PHARE"][feux], r, 0.36, CLAIR if feux == FeuxScooter.Feux.ETEINTS else VERT)
			"phare": _texte("PLEIN" if plein_phare else "CODE", r, 0.36, BLEU if plein_phare else CLAIR)
			"relever":
				_plaque(r, r.size.y * 0.25, CLAIR, Color(StyleMenu.ROSE, 0.9))
				_texte("PASSER" if passer else "RELEVER", r, 0.46, CLAIR)
			"vue": _texte("VUE", r, 0.36, couleur)
			"recul": _texte("ARRIÈRE", r, 0.26, couleur)
			"frein_arriere", "frein_avant":
				var pedale := Rect2(r.position + r.size * Vector2(0.17, 0.16), r.size * Vector2(0.66, 0.42))
				_plaque(pedale, pedale.size.y * 0.2, couleur, Color.TRANSPARENT)
				for i in 3:
					var y := pedale.position.y + pedale.size.y * (0.28 + 0.22 * i)
					draw_line(Vector2(pedale.position.x + pedale.size.x * 0.2, y), Vector2(pedale.end.x - pedale.size.x * 0.2, y), couleur, 2.5, true)
				_texte("FREIN AR." if nom == "frein_arriere" else "FREIN AV.", Rect2(r.position + Vector2(0, r.size.y * 0.62), Vector2(r.size.x, r.size.y * 0.32)), 0.62, couleur)


func _plaque(r: Rect2, arrondi: float, bord: Color, fond := FOND) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = fond
	b.border_color = bord
	b.set_border_width_all(2)
	b.set_corner_radius_all(int(arrondi))
	draw_style_box(b, r)


func _dessiner_volant(r: Rect2, tenu: bool) -> void:
	var place := 0.0 if edition else _volant if tenu else -direction_montree
	var milieu := r.get_center()
	var course := _course_volant(r)
	draw_line(milieu - Vector2(course, 0), milieu + Vector2(course, 0), Color(1, 1, 1, 0.3), 3.0, true)
	var f := r.size.y * 0.11
	for cote: float in [-1.0, 1.0]:                         # flèches aux deux bouts
		var p := milieu + Vector2(cote * (course + r.size.y * 0.2), 0)
		draw_polyline(PackedVector2Array([p + Vector2(-cote * f, -f), p, p + Vector2(-cote * f, f)]), CLAIR, 4.0, true)
	var c := milieu + Vector2(place * course, 0)
	var rayon := r.size.y * 0.42
	draw_circle(c, rayon, JAUNE, true, -1.0, true)
	var noir := Color("1b1a17")
	draw_arc(c, rayon * 0.66, 0.0, TAU, 40, noir, rayon * 0.16, true)
	for a: float in [0.0, PI, PI / 2.0]:                    # les branches tournent avec le volant
		draw_line(c, c + Vector2.from_angle(a + place * 1.4) * rayon * 0.62, noir, rayon * 0.17, true)
	draw_circle(c, rayon * 0.2, noir, true, -1.0, true)


func _dessiner_gaz(r: Rect2) -> void:
	var force := _gaz_montre
	var haut := r.position.y + r.size.y * HAUT_GAZ
	var bas := r.position.y + r.size.y * BAS_GAZ
	var x := r.get_center().x
	var large := r.size.x * 0.44
	_texte("GAZ", Rect2(r.position, Vector2(r.size.x, r.size.y * 0.17)), 0.62, JAUNE if force > 0.0 else CLAIR)
	var glissiere := Rect2(x - large / 2.0, haut - large * 0.2, large, bas - haut + large * 0.4)
	_plaque(glissiere, large * 0.25, Color(1, 1, 1, 0.3), Color(1, 1, 1, 0.08))
	var y := lerpf(haut, bas, force)
	if force > 0.0:
		_plaque(Rect2(glissiere.position, Vector2(large, y - glissiere.position.y)), large * 0.25, JAUNE, Color(JAUNE, 0.55))
	for i in 3:                                             # flèches : tirer vers le bas
		var p := Vector2(x, lerpf(haut, bas, 0.40 + 0.22 * i))
		if p.y > y + large * 0.35:
			var f := large * 0.18
			draw_polyline(PackedVector2Array([p + Vector2(-f, -f), p, p + Vector2(f, -f)]), Color(1, 1, 1, 0.35 + 0.2 * i), 4.0, true)
	_plaque(Rect2(x - r.size.x * 0.34, y - large * 0.2, r.size.x * 0.68, large * 0.4), large * 0.14, JAUNE, Color("3a3222"))


## Flèche de clignotant, verte quand il est mis.
func _dessiner_fleche(r: Rect2, cote: int) -> void:
	var points := PackedVector2Array()
	for p: Vector2 in [Vector2(0.30, 0), Vector2(0.02, -0.30), Vector2(0.02, -0.13), Vector2(-0.28, -0.13), Vector2(-0.28, 0.13), Vector2(0.02, 0.13), Vector2(0.02, 0.30)]:
		points.append(r.get_center() + Vector2(p.x * cote, p.y) * r.size.y * Vector2(1.2, 1.0))
	draw_colored_polygon(points, VERT if clignotant == cote else CLAIR)


## Une petite trompe, comme sur le vrai bouton.
func _dessiner_klaxon(r: Rect2, couleur: Color) -> void:
	var c := r.get_center()
	var h := r.size.y
	draw_colored_polygon(PackedVector2Array([c + Vector2(-0.35, -0.07) * h, c + Vector2(0.1, -0.09) * h, c + Vector2(0.38, -0.28) * h,
			c + Vector2(0.38, 0.28) * h, c + Vector2(0.1, 0.09) * h, c + Vector2(-0.35, 0.07) * h]), couleur)
	draw_arc(c + Vector2(-0.13, 0.1) * h, h * 0.13, 0.0, PI, 16, couleur, 2.5, true)


## Un petit appareil photo, pour la vue libre.
func _dessiner_appareil(r: Rect2, couleur: Color) -> void:
	var c := r.get_center() + Vector2(0, r.size.y * 0.03)
	var l := r.size.x
	_plaque(Rect2(c - Vector2(0.28, 0.19) * l, Vector2(0.56, 0.38) * l), l * 0.07, couleur, Color.TRANSPARENT)
	draw_line(c + Vector2(-0.1, -0.24) * l, c + Vector2(0.1, -0.24) * l, couleur, l * 0.07, true)
	draw_arc(c, l * 0.1, 0.0, TAU, 28, couleur, 2.5, true)


func _texte(t: String, r: Rect2, part: float, couleur: Color) -> void:
	var police := ThemeDB.fallback_font
	var taille := int(r.size.y * part)
	var dim := police.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille)
	if dim.x > r.size.x * 0.84:          # texte trop long : on le réduit pour qu'il tienne
		taille = int(taille * r.size.x * 0.84 / dim.x)
		dim = police.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille)
	draw_string(police, r.get_center() + Vector2(-dim.x / 2.0, dim.y * 0.3), t,
		HORIZONTAL_ALIGNMENT_LEFT, -1, taille, couleur)
