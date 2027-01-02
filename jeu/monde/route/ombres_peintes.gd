class_name OmbresPeintes
extends RefCounted
## Les ombres des maisons, arbres, poteaux et bornes de la RN7, dessinées sur le sol. Bien moins cher que de vraies ombres.
##
## Chaque point haut glisse dans le sens du soleil jusqu'au sol : l'ombre suit la pente et passe sur la route.
## Calculées une fois, à côté du jeu, avec le morceau de sol. Elles ne montent pas sur les murs et ne touchent pas le scooter.

const AU_DESSUS := 0.08                  # m : sinon elle clignote avec le sol
const PAS := 3.0                         # m entre deux points, pour suivre la pente
const BORD := 0.5                        # m de bord doux
const TROP_LONGUE := 2.0                 # fois l'ombre sur sol plat : en descente, elle ne part pas à l'infini
const CASE := 8.0                        # m, carte de la route
const AU_PLUS := 12                      # rangées de points par ombre
const MAISONS_VUES := 330.0
const ARBRES_VUS := 110.0
const FORCE_MAISONS := 0.62
const FORCE_ARBRES := 0.58
## Coins de chaque modèle (toit, plate, hangar), bords du toit compris : x, hauteur, z.
## Pas « Array[PackedVector3Array] » : avec des listes simples dedans, Godot 4.8 lit des nombres au hasard.
const TOITS := [
	[Vector3(-3.7, 4.05, -2.8), Vector3(3.7, 4.05, -2.8), Vector3(3.7, 4.05, 2.8), Vector3(-3.7, 4.05, 2.8), Vector3(-3.7, 6.44, 0), Vector3(3.7, 6.44, 0)],
	[Vector3(-3.05, 3.45, -2.25), Vector3(3.05, 3.45, -2.25), Vector3(3.05, 2.68, 2.4), Vector3(-3.05, 2.68, 2.4)],
	[Vector3(-0.52, 0.78, -0.54), Vector3(0.52, 0.78, -0.54), Vector3(0.52, 0.78, 0.54), Vector3(-0.52, 0.78, 0.54), Vector3(-0.52, 1.12, 0), Vector3(0.52, 1.12, 0)]]
const MURS: Array[Vector2] = [Vector2(3.25, 2.25), Vector2(2.75, 2.0), Vector2(0.5, 0.5)]       # demi-longueur, demi-largeur


## Les triangles d'un morceau.
class Lot:
	var sommets := PackedVector3Array()
	var couleurs := PackedColorArray()
	var images := PackedVector2Array()
	var indices := PackedInt32Array()

	func point(p: Vector3, plein: float, image := Vector2.ZERO) -> void:
		sommets.append(p)
		couleurs.append(Color(1, 1, 1, plein))
		images.append(image)

	## Relie deux rangées de n points qui se suivent, la première commence à « debut ».
	func relier(debut: int, n: int) -> void:
		for i in n - 1:
			var a := debut + i
			indices.append_array([a, a + n, a + n + 1, a, a + n + 1, a + 1])

	func tableaux() -> Array:
		var t := []
		t.resize(Mesh.ARRAY_MAX)
		t[Mesh.ARRAY_VERTEX] = sommets
		t[Mesh.ARRAY_COLOR] = couleurs
		t[Mesh.ARRAY_TEX_UV] = images
		t[Mesh.ARRAY_INDEX] = indices
		return t


var _route: RouteReelle
var _sens: Vector3                       # à plat, à l'opposé du soleil
var _travers: Vector3
var _carte: Dictionary[Vector2i, int] = {}
var _raideur: float                      # m de hauteur perdus par mètre d'ombre
var _maisons := ShaderMaterial.new()
var _arbres := ShaderMaterial.new()


func preparer(route: RouteReelle, vers_soleil: Vector3) -> void:
	_route = route
	var a_plat := Vector3(vers_soleil.x, 0, vers_soleil.z)
	_sens = -a_plat.normalized()
	_travers = Vector3(-_sens.z, 0, _sens.x)
	_raideur = vers_soleil.y / a_plat.length()
	_dessiner_carte()
	for m: ShaderMaterial in [_maisons, _arbres]:
		m.shader = load("res://monde/route/ombre_peinte.gdshader")
		m.render_priority = -1                   # avant la fumée et la poussière
	_arbres.set_shader_parameter("forme", load(Piste3D.TEXTURES + "/arbres_loin.png"))
	_arbres.set_shader_parameter("debut", ARBRES_VUS * 0.7)
	_arbres.set_shader_parameter("fin", ARBRES_VUS)
	_maisons.set_shader_parameter("debut", MAISONS_VUES * 0.75)
	_maisons.set_shader_parameter("fin", MAISONS_VUES)
	montrer(true)


## Le soir, le soleil est couché : aucune ombre.
## « vraies » : m où le soleil fait déjà de vraies ombres (Ultra).
func montrer(oui: bool, vraies := 0.0) -> void:
	for m: ShaderMaterial in [_maisons, _arbres]:
		m.set_shader_parameter("vraies", vraies)
	_maisons.set_shader_parameter("force", FORCE_MAISONS if oui else 0.0)
	_arbres.set_shader_parameter("force", FORCE_ARBRES if oui else 0.0)


## Quel point de la route est près de chaque case de 8 m. Fait une seule fois : plus court que de chercher à chaque
## ombre dans tous les points de la route.
func _dessiner_carte() -> void:
	var points := _route.points
	var ecarts: Dictionary[Vector2i, float] = {}
	for i in points.size():
		var q := Vector2(points[i].x, points[i].z)
		var portee := ceili((_route.largeurs[i] / 2.0 + RouteReelle.BAS_COTE) / CASE) + 1
		var ici := Vector2i((q / CASE).floor())
		for x in range(-portee, portee + 1):
			for z in range(-portee, portee + 1):
				var c := ici + Vector2i(x, z)
				var d := ((Vector2(c) + Vector2(0.5, 0.5)) * CASE).distance_squared_to(q)
				if d < ecarts.get(c, INF):
					ecarts[c] = d
					_carte[c] = i


## Tourne à côté du jeu, donc sans RouteReelle.hauteur, qui garde en mémoire la place du scooter.
func _sol(p: Vector3) -> float:
	var h := _route.relief.hauteur(p)
	var i: int = _carte.get(Vector2i(floori(p.x / CASE), floori(p.z / CASE)), -1)
	if i < 0:
		return h
	var points := _route.points
	var dernier := points.size() - 2
	i = mini(i, dernier)
	var part := 0.0
	for essai in 2:                                       # la case donne un point proche ; on avance jusqu'au bon
		var avant := points[i + 1] - points[i]
		part = (p - points[i]).dot(avant) / maxf(avant.length_squared(), 0.01)
		if part >= 0.0 and part < 1.0:
			break
		i = clampi(i + floori(part), 0, dernier)
	var bord := _route.largeurs[i] / 2.0
	var cote := absf((p - points[i]).dot(_route.droites[i]))
	if cote > bord + RouteReelle.BAS_COTE or part < -2.0 or part > 3.0:
		return h
	var y := lerpf(points[i].y, points[i + 1].y, clampf(part, 0.0, 1.0))
	return y if cote <= bord else maxf(lerpf(y, h, (cote - bord) / RouteReelle.BAS_COTE), h)


func _pose(p: Vector3) -> Vector3:
	return Vector3(p.x, _sol(p) + AU_DESSUS, p.z)


## Là où l'ombre d'un point tombe sur le sol.
func _tombe(p: Vector3) -> Vector3:
	var haut := maxf(p.y - _sol(p), 0.0)
	var t := haut / _raideur
	for i in 3:
		t = clampf((p.y - _sol(p + _sens * t)) / _raideur, 0.0, haut / _raideur * TROP_LONGUE)
	return p + _sens * t


## « pose » : la place et la taille de la maison, comme pour son dessin.
func maison(lot: Lot, sorte: int, pose: Transform3D) -> void:
	var points := PackedVector2Array()
	for p: Vector3 in TOITS[sorte]:
		var q := _tombe(pose * p)
		points.append(Vector2(q.x, q.z))
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var q := pose * Vector3(c.x * MURS[sorte].x, 0, c.y * MURS[sorte].y)
		points.append(Vector2(q.x, q.z))
	var tour := Geometry2D.convex_hull(points)            # le premier point est répété à la fin
	var bord := PackedVector2Array()
	var milieu := Vector2.ZERO
	for i in tour.size() - 1:
		var n := maxi(ceili(tour[i].distance_to(tour[i + 1]) / PAS), 1)
		for k in n:
			bord.append(tour[i].lerp(tour[i + 1], float(k) / n))
			milieu += bord[-1]
	milieu /= bord.size()
	bord.append(bord[0])
	var loin := 0.0
	for p in bord:
		loin = maxf(loin, p.distance_to(milieu))
	var tours := clampi(ceili(loin / PAS), 1, AU_PLUS)
	for k in tours + 2:                                   # du milieu vers le bord, puis le bord doux
		var debut := lot.sommets.size()
		for p in bord:
			var q := milieu.lerp(p, float(mini(k, tours)) / tours)
			if k > tours:
				q += (p - milieu).normalized() * BORD
			lot.point(_pose(Vector3(q.x, 0, q.y)), 0.0 if k > tours else 1.0)
		if k <= tours:
			lot.relier(debut, bord.size())


## La silhouette de l'image plate, couchée sur le sol. « cote » : m montrés par l'image.
func arbre(lot: Lot, sorte: int, pied: Vector3, cote: float) -> void:
	var rangs := clampi(ceili(cote / _raideur / PAS), 1, AU_PLUS)
	for k in rangs + 1:
		var haut := float(k) / rangs
		var milieu := _tombe(pied + Vector3(0, cote * haut, 0))
		var debut := lot.sommets.size()
		for i in 4:
			var u := i / 3.0
			lot.point(_pose(milieu + _travers * (u - 0.5) * cote), 1.0, Vector2((sorte + lerpf(0.02, 0.98, u)) / 4.0, 1.0 - haut))
		if k < rangs:
			lot.relier(debut, 4)


## Poteau ou borne : une bande. La traverse du poteau vient après.
func bande(lot: Lot, pied: Vector3, haut: float, large: float) -> void:
	var rangs := clampi(ceili(haut / _raideur / PAS), 1, AU_PLUS)
	for k in rangs + 1:
		var milieu := _tombe(pied + Vector3(0, haut * k / rangs, 0))
		var debut := lot.sommets.size()
		for s: float in [-0.5, 0.5]:
			lot.point(_pose(milieu + _travers * s * large), 1.0)
		if k < rangs:
			lot.relier(debut, 2)


func traverse(lot: Lot, a: Vector3, b: Vector3, epais: float) -> void:
	var debut := lot.sommets.size()
	for p: Vector3 in [a, b]:
		var q := _tombe(p)
		for s: float in [-0.5, 0.5]:
			lot.point(_pose(q + _sens * s * epais / _raideur), 1.0)
	lot.relier(debut, 2)


## Crée l'objet. « arbres » : leurs ombres se voient de moins loin.
func poser(parent: Node3D, lot: Lot, arbres: bool) -> void:
	if lot.indices.is_empty():
		return
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, lot.tableaux())
	m.surface_set_material(0, _arbres if arbres else _maisons)
	var dessin := MeshInstance3D.new()
	dessin.mesh = m
	dessin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dessin.visibility_range_end = (ARBRES_VUS if arbres else MAISONS_VUES) + m.get_aabb().size.length() / 2.0     # compté depuis le milieu
	parent.add_child(dessin)
