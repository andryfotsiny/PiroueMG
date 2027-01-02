class_name UsureRoute
extends RefCounted
## Les plaques de réparation et les fissures de la RN7, posées sur le goudron. Seulement pour les yeux : le scooter ne les sent pas.
##
## De longs passages propres, puis des zones usées. Leur place est inventée (« estimé »), et toujours la même.
## Calculées à côté du jeu, avec le morceau de route. Une seule image pour tout : usure.png, faite par outils/creer_textures_route.py.

const GROUPE := "usure_rn7"
const AU_DESSUS := 0.03                  # m au-dessus du milieu de la route ; le goudron est à 0,02
const VUE := 110.0                       # m, comme « fin » dans usure_route.gdshader
const ZONE := 85.0                       # m : taille d'une zone propre ou usée
const MARGE := 0.37                      # m : la ligne blanche du bord et ce qui est dehors
## Ce qu'on pose : place dans l'image, longueur et largeur en m, part du hasard.
const PLAQUES: Array[Rect2] = [Rect2(0, 0, 0.5, 0.25), Rect2(0.5, 0, 0.5, 0.25), Rect2(0, 0.25, 0.5, 0.25), Rect2(0.5, 0.25, 0.5, 0.25)]
const FISSURES: Array[Rect2] = [Rect2(0, 0.5, 1, 0.125), Rect2(0, 0.625, 1, 0.125)]
const FENDUS: Array[Rect2] = [Rect2(0, 0.75, 0.5, 0.25), Rect2(0.5, 0.75, 0.5, 0.25)]
const TAILLE_PLAQUE := Vector2(3.0, 1.5)
const TAILLE_FISSURE := Vector2(6.0, 0.75)

var _route: RouteReelle
var _matiere := ShaderMaterial.new()
var _visible := false


func preparer(route: RouteReelle) -> void:
	_route = route
	_matiere.shader = load("res://monde/route/usure_route.gdshader")
	_matiere.set_shader_parameter("usure", load(Piste3D.TEXTURES + "/usure.png"))
	_matiere.render_priority = -2             # avant les ombres peintes


func montrer(oui: bool, soir: bool) -> void:
	_visible = oui
	_matiere.set_shader_parameter("clarte", 0.08 if soir else 1.0)
	for dessin: GeometryInstance3D in (Engine.get_main_loop() as SceneTree).get_nodes_in_group(GROUPE):
		dessin.visible = oui


static func _hasard(n: int) -> float:
	return fposmod(sin(n * 78.233 + 3.7) * 43758.5453, 1.0)


## 0 : route propre, 1 : très usée. « metres » depuis le premier point.
static func force(metres: float) -> float:
	var n := floori(metres / ZONE)
	return smoothstep(0.50, 0.80, lerpf(_hasard(n), _hasard(n + 1), smoothstep(0.0, 1.0, metres / ZONE - n)))


## Tourne à côté du jeu. Rien ne dépasse du morceau.
func calculer(i0: int, i1: int) -> OmbresPeintes.Lot:
	var lot := OmbresPeintes.Lot.new()
	var fin := i1 * _route.pas
	for cote: int in [-1, 1]:
		var r := RandomNumberGenerator.new()
		r.seed = i0 * 2 + cote + 7001
		var s := i0 * _route.pas + r.randf() * 6.0
		while s < fin:
			var usee := force(s)
			if usee < 0.05:                       # passage propre : rien, ou une fissure de temps en temps
				s += r.randf_range(8.0, 20.0)
				if r.randf() < 0.25 and force(s) < 0.05:
					s += _poser(lot, r, FISSURES, TAILLE_FISSURE, s, fin, cote, 0.9)
				continue
			var tirage := r.randf()
			if tirage < 0.45:
				s += _poser(lot, r, PLAQUES, TAILLE_PLAQUE * Vector2(r.randf_range(0.8, 1.7), r.randf_range(0.75, 1.25)), s, fin, cote, 0.35)
			elif tirage < 0.75:
				s += _poser(lot, r, FISSURES, TAILLE_FISSURE * r.randf_range(0.8, 1.2), s, fin, cote, 0.9)
			else:
				s += _poser(lot, r, FENDUS, TAILLE_PLAQUE * r.randf_range(0.9, 1.3), s, fin, cote, 0.5)
			s += r.randf_range(0.5, 2.0) + (1.0 - usee) * r.randf_range(4.0, 16.0)
	return lot


## Une image couchée sur la route, coupée à chaque point pour suivre les virages. Renvoie sa longueur.
func _poser(lot: OmbresPeintes.Lot, r: RandomNumberGenerator, images: Array[Rect2], taille: Vector2, s0: float, fin: float, cote: int, ecart: float) -> float:
	var s1 := s0 + taille.x
	if s1 >= fin:
		return taille.x
	var image := images[r.randi() % images.size()]
	var dans_la_longueur := r.randf() < 0.5      # retournée ou non : quatre dessins pour une image
	var dans_la_largeur := r.randf() < 0.5
	var voie := _route.largeurs[floori(s0 / _route.pas)] / 2.0 - MARGE
	var libre := maxf((voie - taille.y) / 2.0, 0.0)
	var milieu := cote * (voie / 2.0 + clampf(r.randf_range(-1.0, 1.0) * ecart, -libre, libre))
	var rangs := PackedFloat32Array([s0])
	for i in range(floori(s0 / _route.pas) + 1, ceili(s1 / _route.pas)):
		rangs.append(i * _route.pas)
	rangs.append(s1)
	for k in rangs.size():
		var u := (rangs[k] - s0) / taille.x
		if dans_la_longueur:
			u = 1.0 - u
		var debut := lot.sommets.size()
		for v: float in [0.0, 1.0]:
			var x := milieu + (v - 0.5) * taille.y
			lot.point(_lieu(rangs[k], x), 1.0, image.position + image.size * Vector2(u, 1.0 - v if dans_la_largeur else v))
		if k < rangs.size() - 1:
			lot.relier(debut, 2)
	return taille.x


func _lieu(s: float, x: float) -> Vector3:
	var i := clampi(floori(s / _route.pas), 0, _route.points.size() - 2)
	var part := s / _route.pas - i
	return (_route.points[i] + _route.droites[i] * x).lerp(_route.points[i + 1] + _route.droites[i + 1] * x, part) + Vector3(0, AU_DESSUS, 0)


func poser(parent: Node3D, lot: OmbresPeintes.Lot) -> void:
	if lot.indices.is_empty():
		return
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, lot.tableaux())
	m.surface_set_material(0, _matiere)
	var dessin := MeshInstance3D.new()
	dessin.mesh = m
	dessin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dessin.visibility_range_end = VUE + m.get_aabb().size.length() / 2.0     # compté depuis le milieu
	dessin.visible = _visible
	dessin.add_to_group(GROUPE)
	parent.add_child(dessin)
