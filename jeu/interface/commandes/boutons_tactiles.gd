class_name BoutonsTactiles
extends Control
## Commandes tactiles, à plusieurs doigts en même temps : volant à glisser, barre de gaz, frein...
## Les dessins des touches rondes sont dans icones_touches.gd.
## Chaque commande « appuie » sur une action (gauche, droite, gaz, frein, recul) comme une touche
## du clavier, avec une force de 0 à 1 pour le volant et le gaz.

signal appui(action: String)                    # boutons à un seul coup

const EN_HAUT := ["vue", "libre", "pause"]     # ne changent pas de côté pour un gaucher
const PAR_APPUI := ["vue", "libre", "pause", "cligno_gauche", "cligno_droit", "moteur", "feux", "boule", "relever"]    # un doigt qui glisse dessus ne les déclenche pas
const TOUJOURS := ["gaz", "pause", "relever"]    # ne se cachent pas
const GLISSIERES := ["volant", "gaz"]           # le doigt posé dessus les garde, même s'il déborde. Toujours dessinées en direct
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
var _image: ImageTouches                        # les autres touches, en une seule image. null en édition
var _etat_image := []                           # ce que l'image montre : pour ne la refaire que si ça change


func _ready() -> void:
	# Le parent est un CanvasLayer (pas un Control) : on prend la taille de l'écran nous-mêmes.
	size = get_viewport_rect().size
	get_viewport().size_changed.connect(func() -> void: size = get_viewport_rect().size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # on lit les doigts nous-mêmes
	resized.connect(queue_redraw)
	if not edition:
		_image = ImageTouches.new(_dessiner_fixes)
		add_child(_image)
	appliquer_transparence()


func appliquer_transparence() -> void:
	modulate.a = ReglagesJoueur.actuels().opacite_touches()
	if _image != null:
		_image.choisir_opacite(modulate.a)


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
	# Un pouce pour la direction, un pouce pour le gaz. À côté du gaz, de haut en bas : frein avant, frein arrière,
	# marche arrière (ordre choisi par Michel). Plus haut, ce qui sert parfois. Tout en haut, la vue et la pause.
	var frein := Vector2(u * 0.16, u * 0.16)
	var rond := u * 0.115
	var large := u * 0.42
	var milieu := gauche + (large - rond) / 2.0
	var colonne := droite - u * 0.165 - frein.x
	var rects := {
		"pause": Rect2(droite - u * 0.09, 62.0, u * 0.09, u * 0.09),
		"libre": Rect2(droite - u * 0.205, 62.0, u * 0.09, u * 0.09),
		"vue": Rect2(droite - u * 0.32, 62.0, u * 0.09, u * 0.09),
		"volant": Rect2(gauche, bas - u * 0.16, large, u * 0.16),
		"cligno_gauche": Rect2(gauche, bas - u * 0.295, rond, rond),
		"klaxon": Rect2(milieu, bas - u * 0.295, rond, rond),
		"cligno_droit": Rect2(gauche + large - rond, bas - u * 0.295, rond, rond),
		"boule": Rect2(gauche, bas - u * 0.43, rond, rond),
		"feux": Rect2(milieu, bas - u * 0.43, rond, rond),
		"gaz": Rect2(droite - u * 0.14, bas - u * 0.29, u * 0.14, u * 0.29),
		"frein_avant": Rect2(Vector2(colonne, bas - u * 0.475), frein),
		"frein_arriere": Rect2(Vector2(colonne, bas - u * 0.295), frein),
		"recul": Rect2(colonne + (frein.x - rond) / 2.0, bas - rond, rond, rond),
		"moteur": Rect2(droite - (u * 0.14 + rond) / 2.0, bas - u * 0.455, rond, rond),
	}
	if reglages.gaucher:                                    # comme dans un miroir, sauf les boutons du haut
		for nom: String in rects:
			if nom not in EN_HAUT:
				rects[nom].position.x = size.x - rects[nom].end.x
		var r: Rect2 = rects["cligno_gauche"]               # la flèche gauche reste à gauche
		rects["cligno_gauche"] = rects["cligno_droit"]
		rects["cligno_droit"] = r
	rects = _personnaliser(rects, reglages)
	if "relever" in seulement:                              # seulement par terre : on ne la déplace pas
		rects["relever"] = Rect2(size.x / 2.0 - h * 0.21, bas - h * 0.15, h * 0.42, h * 0.13)
	if reglages.gyroscope:                                  # on tourne en penchant le téléphone : pas de volant
		rects.erase("volant")
	for nom: String in rects.keys():
		if not seulement.is_empty() and nom not in seulement:
			rects.erase(nom)
		elif seulement.is_empty() and not edition and nom in reglages.touches_cachees:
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


## Toutes les touches montrées.
func rectangles() -> Array[Rect2]:
	var liste: Array[Rect2] = []
	liste.assign(_rectangles().values())
	return liste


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
	var en_image := _image != null and _image.visible
	for nom: String in rects:
		if not en_image or nom in GLISSIERES:
			_dessiner_touche(self, nom, rects[nom])
	if en_image:
		_actualiser_image(rects)


func _actualiser_image(rects: Dictionary) -> void:
	for nom: String in GLISSIERES:
		rects.erase(nom)
	var tenues := doigts.values().filter(func(nom: String) -> bool: return nom not in GLISSIERES)
	var etat := [size, get_window().size, rects, tenues, clignotant, feux, plein_phare, boule, boule_possible, moteur_tourne, passer]
	if etat == _etat_image:
		return
	_etat_image = etat
	var morceaux: Array[Rect2] = []
	morceaux.assign(rects.values())
	_image.refaire(morceaux, size)


func _dessiner_fixes(o: CanvasItem) -> void:
	var rects := _rectangles()
	for nom: String in rects:
		if nom not in GLISSIERES:
			_dessiner_touche(o, nom, rects[nom])


func _dessiner_touche(o: CanvasItem, nom: String, r: Rect2) -> void:
	var tenu := (doigts.values().has(nom) and nom != "boule") or (nom == "boule" and boule) or (edition and nom == choisie)
	var couleur := JAUNE if tenu else CLAIR
	match nom:
		"volant": _dessiner_volant(r, tenu)
		"gaz":
			_plaque(o, r, r.size.x * 0.16, JAUNE if tenu else BORD)
			_dessiner_gaz(r)
		"relever":
			_plaque(o, r, r.size.y * 0.25, CLAIR, Color(StyleMenu.ROSE, 0.9))
			_texte(o, "PASSER" if passer else "RELEVER", r, 0.46, CLAIR)
		_: _dessiner_rond(o, nom, r, tenu, couleur)
	if edition and nom in ReglagesJoueur.actuels().touches_cachees:      # cachée en roulant : ici on la voit barrée
		draw_line(r.position, r.end, ROUGE, 5.0, true)
		draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), ROUGE, 5.0, true)


## Une touche ronde avec son dessin. Allumée, le bord et le dessin prennent sa couleur.
func _dessiner_rond(o: CanvasItem, nom: String, r: Rect2, tenu: bool, couleur: Color) -> void:
	var c := r.get_center()
	var t := minf(r.size.x, r.size.y)
	var fond := Color(StyleCompteur.FOND, 0.5)
	var etat := 0
	match nom:
		"cligno_gauche", "cligno_droit":
			if clignotant == (-1 if nom == "cligno_gauche" else 1):
				couleur = VERT
		"feux":
			etat = 0 if feux == FeuxScooter.Feux.ETEINTS else 2 if plein_phare else 1
			couleur = [Color(CLAIR, 0.6), VERT, BLEU][etat]
		"boule":
			if not boule_possible and not edition:
				couleur = Color(CLAIR, 0.35)
		"moteur":
			if not moteur_tourne:
				fond = Color(ROUGE, 0.85)
	o.draw_circle(c, t / 2.0, fond, true, -1.0, true)
	if tenu:
		o.draw_circle(c, t / 2.0, Color(JAUNE, 0.18), true, -1.0, true)
	o.draw_arc(c, t / 2.0 - 1.0, 0.0, TAU, 56, couleur if couleur in [VERT, BLEU, JAUNE] else BORD, 2.0, true)
	if nom == "feux":
		IconesTouches.lampe(o, c, t, etat, couleur)
	else:
		IconesTouches.dessiner(nom, o, c, t, couleur)
	if nom == "frein_arriere" or nom == "frein_avant":
		_texte(o, "AR" if nom == "frein_arriere" else "AV", Rect2(c + Vector2(-0.25, 0.20) * t, Vector2(0.5, 0.20) * t), 0.95, couleur)


func _plaque(o: CanvasItem, r: Rect2, arrondi: float, bord: Color, fond := FOND) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = fond
	b.border_color = bord
	b.set_border_width_all(2)
	b.set_corner_radius_all(int(arrondi))
	o.draw_style_box(b, r)


## Une barre fine et un petit volant qui glisse dessus.
func _dessiner_volant(r: Rect2, tenu: bool) -> void:
	var place := 0.0 if edition else _volant if tenu else -direction_montree
	var milieu := r.get_center()
	var course := _course_volant(r)
	var haut := r.size.y * 0.5
	_plaque(self, Rect2(milieu - Vector2(r.size.x, haut) / 2.0, Vector2(r.size.x, haut)), haut / 2.0, BORD, Color(StyleCompteur.FOND, 0.5))
	draw_line(milieu - Vector2(course, 0), milieu + Vector2(course, 0), Color(1, 1, 1, 0.25), 3.0, true)
	var f := r.size.y * 0.09
	for cote: float in [-1.0, 1.0]:                         # flèches aux deux bouts
		var p := milieu + Vector2(cote * (course + r.size.y * 0.28), 0)
		draw_polyline(PackedVector2Array([p + Vector2(-cote * f, -f), p, p + Vector2(-cote * f, f)]), CLAIR, 4.0, true)
	var c := milieu + Vector2(place * course, 0)
	var rayon := r.size.y * 0.42
	var couleur := JAUNE if tenu else CLAIR
	draw_circle(c, rayon, Color(StyleCompteur.FOND, 0.9), true, -1.0, true)
	draw_arc(c, rayon * 0.88, 0.0, TAU, 48, couleur, rayon * 0.17, true)
	for a: float in [0.0, PI, PI / 2.0]:                    # les branches tournent avec le volant
		draw_line(c, c + Vector2.from_angle(a + place * 1.4) * rayon * 0.84, couleur, rayon * 0.14, true)
	draw_circle(c, rayon * 0.24, couleur, true, -1.0, true)


func _dessiner_gaz(r: Rect2) -> void:
	var force := _gaz_montre
	var haut := r.position.y + r.size.y * HAUT_GAZ
	var bas := r.position.y + r.size.y * BAS_GAZ
	var x := r.get_center().x
	var large := r.size.x * 0.44
	_texte(self, "GAZ", Rect2(r.position, Vector2(r.size.x, r.size.y * 0.17)), 0.62, JAUNE if force > 0.0 else CLAIR)
	var glissiere := Rect2(x - large / 2.0, haut - large * 0.2, large, bas - haut + large * 0.4)
	_plaque(self, glissiere, large * 0.25, Color(1, 1, 1, 0.3), Color(1, 1, 1, 0.08))
	var y := lerpf(haut, bas, force)
	if force > 0.0:
		_plaque(self, Rect2(glissiere.position, Vector2(large, y - glissiere.position.y)), large * 0.25, JAUNE, Color(JAUNE, 0.55))
	for i in 3:                                             # flèches : tirer vers le bas
		var p := Vector2(x, lerpf(haut, bas, 0.40 + 0.22 * i))
		if p.y > y + large * 0.35:
			var f := large * 0.18
			draw_polyline(PackedVector2Array([p + Vector2(-f, -f), p, p + Vector2(f, -f)]), Color(1, 1, 1, 0.35 + 0.2 * i), 4.0, true)
	_plaque(self, Rect2(x - r.size.x * 0.34, y - large * 0.2, r.size.x * 0.68, large * 0.4), large * 0.14, JAUNE, Color("3a3222"))


func _texte(o: CanvasItem, t: String, r: Rect2, part: float, couleur: Color) -> void:
	var police: Font = StyleCompteur.POLICE
	var taille := int(r.size.y * part)
	var dim := police.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille)
	if dim.x > r.size.x * 0.84:          # texte trop long : on le réduit pour qu'il tienne
		taille = int(taille * r.size.x * 0.84 / dim.x)
		dim = police.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille)
	o.draw_string(police, r.get_center() + Vector2(-dim.x / 2.0, dim.y * 0.3), t,
		HORIZONTAL_ALIGNMENT_LEFT, -1, taille, couleur)
