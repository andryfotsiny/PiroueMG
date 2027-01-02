class_name RouteReelle3D
extends Node3D
## Dessine la RN7. La route et le sol proche sont coupés en morceaux, créés autour du scooter et enlevés derrière lui.
##
## Le calcul d'un morceau se fait à côté du jeu (WorkerThreadPool) : l'image ne s'arrête pas quand un morceau arrive.
## Le décor (decor_route.gd) arrive avec le morceau de sol qui le porte. L'horizon et les ponts sont toujours là : un seul dessin chacun. Largeur, lignes, ponts et couleurs : estimés.

const TRONCON := 80                      # points de route par morceau (240 m)
const CASES := 25                        # cases de relief par morceau (250 m)
const VOIR := 1000.0                     # m : les morceaux plus près que ça sont créés
const OUBLIER := 1250.0                  # m : plus loin, ils sont enlevés
const BARRIERE := 6                      # point de route du mur, compté depuis chaque bout
const A_LA_FOIS := 2                     # morceaux calculés en même temps
const ECART_PILES := 8                   # points entre deux piles d'un pont (24 m)
const HAUT_PARAPET := 0.85
const LARGE_PARAPET := 0.3
const TABLIER := 0.9                     # m d'épaisseur
const BETON := Color("a8a294")
const SOL := preload("res://monde/route/relief.gdshader")
const SOL_SIMPLE := preload("res://monde/route/relief_simple.gdshader")
const TAILLE_GOUDRON := 3.0              # m couverts par l'image du goudron
const TAILLE_USE := 2.0                  # pareil, goudron usé : cailloux plus fins
const TAILLE_TERRE := Vector3(4, 4, 4)
const TAILLE_TERRE_USEE := Vector3(4, 16, 4)     # plus longue, pour que les traces de roues ne se répètent pas trop
const PLUS_CLAIR := Color(1.32, 1.33, 1.36)      # un vieux goudron pâlit ; les plaques ressortent
const DESSUS := 0.02                     # m : le goudron est dessiné juste au-dessus du sol


## Des quadrilatères rangés pour la carte graphique.
class Lot:
	var sommets := PackedVector3Array()
	var normales := PackedVector3Array()
	var couleurs := PackedColorArray()
	var images := PackedVector2Array()
	var tangentes := PackedFloat32Array()
	var indices := PackedInt32Array()

	## Coins : gauche arrière, gauche avant, droite avant, droite arrière. g et d : place en travers ; s0 et s1 : le long.
	func quad(a: Vector3, b: Vector3, c: Vector3, e: Vector3, cg: Color, cd: Color, g: float, d: float, s0: float, s1: float) -> void:
		var n := sommets.size()
		var travers := (e - a).normalized()
		var normale := travers.cross(b - a).normalized()
		sommets.append_array([a, b, c, e])
		couleurs.append_array([cg, cg, cd, cd])
		images.append_array([Vector2(g, s0), Vector2(g, s1), Vector2(d, s1), Vector2(d, s0)])
		for i in 4:
			normales.append(normale)
			tangentes.append_array([travers.x, travers.y, travers.z, 1.0])
		indices.append_array([n, n + 1, n + 2, n, n + 2, n + 3])

	func tableaux() -> Array:
		var t := []
		t.resize(Mesh.ARRAY_MAX)
		t[Mesh.ARRAY_VERTEX] = sommets
		t[Mesh.ARRAY_NORMAL] = normales
		t[Mesh.ARRAY_COLOR] = couleurs
		t[Mesh.ARRAY_TEX_UV] = images
		t[Mesh.ARRAY_TANGENT] = tangentes
		t[Mesh.ARRAY_INDEX] = indices
		return t


var route: RouteReelle
var decor: DecorRoute                    # null = route nue (option --sans-decor)
var _morceaux: Dictionary[Vector3i, MeshInstance3D] = {}   # (0, n, 0) = route ; (1, colonne, ligne) = relief
var _centres: Dictionary[Vector3i, Vector3] = {}
var _taches: Dictionary[Vector3i, int] = {}
var _finis: Dictionary[Vector3i, Array] = {}
var _verrou := Mutex.new()
var usure := UsureRoute.new()
var bords := BordRoute.new()
var _teinte_goudron := Color.WHITE
var _goudron: StandardMaterial3D
var _terre: StandardMaterial3D
var _sol: ShaderMaterial


## « vers_soleil » : pour les ombres peintes du décor.
func construire(r: RouteReelle, autour: Vector3, vers_soleil: Vector3) -> void:
	route = r
	_goudron = Materiaux.texture(Piste3D.TEXTURES, "goudron", TAILLE_GOUDRON, 0.95, 0.6)
	usure.preparer(route)
	bords.preparer(route)
	_terre = Materiaux.texture(Piste3D.TEXTURES, "terre", 4.0, 1.0, 0.7)
	_sol = ShaderMaterial.new()
	_sol.shader = SOL
	_sol.set_shader_parameter("terre", load(Piste3D.TEXTURES + "/terre.png"))
	for n in ceili((route.points.size() - 1) / float(TRONCON)):
		_centres[Vector3i(0, n, 0)] = route.points[mini(n * TRONCON + TRONCON / 2, route.points.size() - 1)]
	for l in ceili((route.relief.lignes - 1) / float(CASES)):
		for c in ceili((route.relief.colonnes - 1) / float(CASES)):
			_centres[Vector3i(1, c, l)] = route.relief.lieu(c * CASES + CASES / 2, l * CASES + CASES / 2)
	if decor != null:
		decor.preparer(route, vers_soleil)
		for n in ceili((route.points.size() - 1) / float(DecorRoute.POINTS_HERBE)):
			_centres[Vector3i(2, n, 0)] = route.points[mini(n * DecorRoute.POINTS_HERBE + DecorRoute.POINTS_HERBE / 2, route.points.size() - 1)]
	var fond := _poser([_calculer_grille(route.horizon, 0, 0, route.horizon.colonnes - 1, route.horizon.lignes - 1)], [_sol])
	fond.name = "Horizon"
	for p: Vector2i in route.ponts:
		_pont(p)
	_barrieres()
	suivre(autour)
	while not _taches.is_empty():                  # au début, on attend : le joueur ne voit pas le vide
		for cle: Vector3i in _taches.keys():
			WorkerThreadPool.wait_for_task_completion(_taches[cle])
			_taches.erase(cle)
			_recevoir(cle)
		suivre(autour)


## Élevé et Ultra : vieux goudron, plaques, fissures, bords cassés et traces de roues dans la terre. Avant choisir_lumiere, qui remet la couleur.
func choisir_usure(oui: bool, soir: bool) -> void:
	var nom := "goudron_use" if oui else "goudron"
	_goudron.albedo_texture = load("%s/%s.png" % [Piste3D.TEXTURES, nom])
	_goudron.normal_texture = load("%s/%s_relief.png" % [Piste3D.TEXTURES, nom])
	_goudron.uv1_scale = Vector3.ONE / (TAILLE_USE if oui else TAILLE_GOUDRON)
	_teinte_goudron = PLUS_CLAIR if oui else Color.WHITE
	usure.montrer(oui, soir)
	bords.montrer(oui)
	choisir_terre(oui)


## Le bas-côté et les chemins de terre : lisses, ou avec des traces de roues et des cailloux. Une seule image dans les deux cas.
func choisir_terre(usee: bool) -> void:
	var nom := "terre_use" if usee else "terre"
	var matieres: Array[StandardMaterial3D] = [_terre]
	if decor != null:
		matieres.append(decor.chemin)
	for m in matieres:
		m.albedo_texture = load("%s/%s.png" % [Piste3D.TEXTURES, nom])
		m.normal_texture = load("%s/%s_relief.png" % [Piste3D.TEXTURES, nom])
		m.uv1_scale = Vector3.ONE / (TAILLE_TERRE_USEE if usee else TAILLE_TERRE)


## « simple » : le soleil calculé une fois pour toute la route (elle est presque plate), et par coin de triangle pour le sol.
func choisir_lumiere(simple: bool, ambiance: Ambiance) -> void:
	_sol.shader = SOL_SIMPLE if simple else SOL
	var soleil := ambiance.force_soleil()
	var partout := ambiance.force_ambiance()
	_sol.set_shader_parameter("vers_soleil", ambiance.vers_soleil())
	_sol.set_shader_parameter("soleil", Vector3(soleil.r, soleil.g, soleil.b))
	_sol.set_shader_parameter("ambiance", Vector3(partout.r, partout.g, partout.b))
	var a_plat := partout + soleil * ambiance.vers_soleil().y
	a_plat.a = 1.0
	var plates: Array[StandardMaterial3D] = [_goudron, _terre]
	if decor != null:
		plates.append(decor.chemin)
	for m in plates:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if simple else BaseMaterial3D.SHADING_MODE_PER_PIXEL
		m.albedo_color = a_plat.linear_to_srgb() if simple else Color.WHITE
	_goudron.albedo_color *= _teinte_goudron


## Appelé à chaque image : prend les morceaux finis, en demande d'autres, enlève les plus loin.
func suivre(centre: Vector3) -> void:
	for cle: Vector3i in _taches.keys():
		if WorkerThreadPool.is_task_completed(_taches[cle]):
			WorkerThreadPool.wait_for_task_completion(_taches[cle])
			_taches.erase(cle)
			_recevoir(cle)
			break                                  # un seul par image
	var proche := Vector3i(-1, 0, 0)
	var d_min := INF
	for cle: Vector3i in _centres:
		var d := Vector2(_centres[cle].x - centre.x, _centres[cle].z - centre.z).length()
		if _morceaux.has(cle):
			if d > (OUBLIER if cle.x < 2 else DecorRoute.OUBLIER_HERBE):
				_morceaux[cle].queue_free()
				_morceaux.erase(cle)
		elif d < d_min and d < (VOIR if cle.x < 2 else DecorRoute.VOIR_HERBE) and not _taches.has(cle):
			d_min = d
			proche = cle
	if proche.x >= 0 and _taches.size() < A_LA_FOIS:
		_taches[proche] = WorkerThreadPool.add_task(_calculer.bind(proche))


func nombre_de_morceaux() -> int:
	return _morceaux.size()


func _exit_tree() -> void:
	for cle: Vector3i in _taches:
		WorkerThreadPool.wait_for_task_completion(_taches[cle])
	_taches.clear()


## Tourne à côté du jeu : ne touche à aucun objet affiché.
func _calculer(cle: Vector3i) -> void:
	var t: Array
	if cle.x == 2:
		t = decor.calculer_herbe(cle.y)
	elif cle.x == 0:
		var fin := mini((cle.y + 1) * TRONCON, route.points.size() - 1)
		t = _calculer_route(cle.y * TRONCON, fin)
		t.append(usure.calculer(cle.y * TRONCON, fin))
		t.append(bords.calculer(cle.y * TRONCON, fin))
	else:
		var c := cle.y * CASES
		var l := cle.z * CASES
		t = [_calculer_grille(route.relief, c, l, mini(c + CASES, route.relief.colonnes - 1), mini(l + CASES, route.relief.lignes - 1))]
		if decor != null:
			t.append(decor.calculer(cle.y, cle.z))
	_verrou.lock()
	_finis[cle] = t
	_verrou.unlock()


func _recevoir(cle: Vector3i) -> void:
	_verrou.lock()
	var t: Array = _finis[cle]
	_finis.erase(cle)
	_verrou.unlock()
	if cle.x == 2:
		var herbe := MeshInstance3D.new()
		add_child(herbe)
		decor.poser_herbe(herbe, t)
		_morceaux[cle] = herbe
		return
	var casse: Array = t.pop_back() if cle.x == 0 else []
	var plaques: OmbresPeintes.Lot = t.pop_back() if cle.x == 0 else null
	var ajouts: Dictionary = t.pop_back() if cle.x == 1 and decor != null else {}
	_morceaux[cle] = _poser(t, [_goudron, _terre] if cle.x == 0 else [_sol])
	if plaques != null:
		usure.poser(_morceaux[cle], plaques)
		bords.poser(_morceaux[cle], casse)
	if not ajouts.is_empty():
		decor.poser(_morceaux[cle], ajouts)


func _poser(tableaux: Array, matieres: Array) -> MeshInstance3D:
	var m := ArrayMesh.new()
	for i in tableaux.size():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux[i])
		m.surface_set_material(i, matieres[i])
	var dessin := MeshInstance3D.new()
	dessin.mesh = m
	dessin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dessin)
	return dessin


func _calculer_grille(g: RouteReelle.Grille, c0: int, l0: int, c1: int, l1: int) -> Array:
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	var sommets := PackedVector3Array()
	var normales := PackedVector3Array()
	var couleurs := PackedColorArray()
	var indices := PackedInt32Array()
	var large := c1 - c0 + 1
	for l in range(l0, l1 + 1):
		for c in range(c0, c1 + 1):
			sommets.append(g.lieu(c, l))
			normales.append(g.pente(c, l))
			couleurs.append(g.couleur(c, l))
			if c < c1 and l < l1:
				var n := (l - l0) * large + c - c0
				indices.append_array([n, n + large + 1, n + 1, n, n + large, n + large + 1])
	t[Mesh.ARRAY_VERTEX] = sommets
	t[Mesh.ARRAY_NORMAL] = normales
	t[Mesh.ARRAY_COLOR] = couleurs
	t[Mesh.ARRAY_INDEX] = indices
	return t


## Goudron avec ses lignes, puis la terre du bord. Mêmes couleurs et même dessin que la piste d'essai.
func _calculer_route(i0: int, i1: int) -> Array:
	var goudron := Lot.new()
	var terre := Lot.new()
	var use := [4, 5, 10, 11]                      # les roues passent ici
	for i in range(i0, i1):
		var a := route.points[i] + Vector3(0, DESSUS, 0)
		var b := route.points[i + 1] + Vector3(0, DESSUS, 0)
		var da := route.droites[i]
		var db := route.droites[i + 1]
		var s0 := i * route.pas
		var s1 := s0 + route.pas
		var x := _coupe(i)
		var y := _coupe(i + 1)                     # la route s'élargit dans les villages
		var demi := x[-1]
		var teinte := 0.95 + 0.1 * _hasard(i)
		for k in x.size() - 1:
			var cg := (Piste3D.USE if k in use else Piste3D.GOUDRON) * teinte
			var cd := (Piste3D.USE if k + 1 in use else Piste3D.GOUDRON) * teinte
			if k in [1, 13] or (k == 7 and i % 2 == 0):
				cg = Piste3D.BLANC * teinte
				cd = cg
			goudron.quad(a + da * x[k], b + db * y[k], b + db * y[k + 1], a + da * x[k + 1], cg, cd, x[k], x[k + 1], s0, s1)
		if route.sur_un_pont(i) and route.sur_un_pont(i + 1):
			continue
		for cote: float in [-1.0, 1.0]:
			var pa := bords.bout_de_terre(i, cote)
			var pb := bords.bout_de_terre(i + 1, cote)
			var qa := a + da * demi * cote
			var qb := b + db * y[-1] * cote
			var fin := RouteReelle.BAS_COTE + demi
			if cote < 0.0:
				terre.quad(pa, pb, qb, qa, Piste3D.TERRE, Piste3D.TERRE, -fin, -demi, s0, s1)
			else:
				terre.quad(qa, qb, pb, pa, Piste3D.TERRE, Piste3D.TERRE, demi, fin, s0, s1)
	return [goudron.tableaux(), terre.tableaux()] if terre.sommets.size() > 0 else [goudron.tableaux()]


## Le goudron en travers au point i : bords, lignes blanches et traces de roues, de gauche à droite.
func _coupe(i: int) -> Array[float]:
	var demi := route.largeurs[i] / 2.0
	var ligne := demi - Piste3D.BORD - Piste3D.TRAIT
	var trait_ := Piste3D.TRAIT
	var v := route.largeurs[i] * RouteReelle.VOIE * 0.4                # les traces de roues suivent la largeur de la voie
	return [-demi, -ligne - trait_, -ligne, -4.0 * v, -3.0 * v, -2.0 * v, -v, -trait_ / 2.0, trait_ / 2.0, v, 2.0 * v, 3.0 * v, 4.0 * v, ligne, ligne + trait_, demi]


static func _hasard(n: int) -> float:
	return fposmod(sin(n * 12.9898) * 43758.5453, 1.0)


## Tablier, parapets et piles. Formes estimées : aucune photo de ces ponts pour l'instant.
func _pont(p: Vector2i) -> void:
	var lot := Lot.new()
	var demi := route.largeurs[p.x] / 2.0
	var corps := StaticBody3D.new()
	for i in range(p.x, p.y):
		var a := route.points[i]
		var b := route.points[i + 1]
		var da := route.droites[i]
		var db := route.droites[i + 1]
		var s0 := i * route.pas
		var s1 := s0 + route.pas
		var dehors := demi + LARGE_PARAPET
		# le tour de la coupe, de l'intérieur gauche à l'intérieur droit, en passant par-dessous
		var coupe: Array[Vector2] = [Vector2(-demi, 0), Vector2(-demi, HAUT_PARAPET), Vector2(-dehors, HAUT_PARAPET), Vector2(-dehors, -TABLIER),
				Vector2(dehors, -TABLIER), Vector2(dehors, HAUT_PARAPET), Vector2(demi, HAUT_PARAPET), Vector2(demi, 0)]
		for k in coupe.size() - 1:
			var u := coupe[k + 1]
			var v := coupe[k]
			var ombre := BETON * (0.55 if k == 3 else (1.0 if k in [1, 5] else 0.85))
			lot.quad(a + da * u.x + Vector3(0, u.y, 0), b + db * u.x + Vector3(0, u.y, 0), b + db * v.x + Vector3(0, v.y, 0), a + da * v.x + Vector3(0, v.y, 0),
					ombre, ombre, u.x, v.x, s0, s1)
		for cote: float in [-1.0, 1.0]:
			var bas := (a + b) / 2.0 + (da + db).normalized() * cote * (demi + LARGE_PARAPET / 2.0)
			var forme := CollisionShape3D.new()
			var boite := BoxShape3D.new()
			boite.size = Vector3(LARGE_PARAPET, 3.0, route.pas + 0.1)
			forme.shape = boite
			forme.transform = Transform3D(Basis.looking_at(Vector3(b.x - a.x, 0, b.z - a.z)), bas + Vector3(0, 1.0, 0))
			corps.add_child(forme)
	add_child(corps)
	_poser([lot.tableaux()], [Materiaux.sommets(0.9)])
	var piles := MaillageColore.new()
	var nombre := 0
	for i in range(p.x + ECART_PILES, p.y - 2, ECART_PILES):
		var c := route.points[i]
		var sol := route.relief.hauteur(c)
		var haut := c.y - TABLIER - sol + 1.0
		for cote: float in [-2.0, 2.0]:
			var lieu := c + route.droites[i] * cote
			Piste3D.boite(piles, Vector3(lieu.x, sol - 1.0 + haut / 2.0, lieu.z), Vector3(0.9, haut, 0.9), BETON * 0.8)
		nombre += 1
	if nombre > 0:
		var dessin := MeshInstance3D.new()
		dessin.mesh = piles.maillage({"uni": Materiaux.sommets(0.9)})
		dessin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dessin)


## Un mur bas rouge et blanc à chaque bout : la route continue en vrai, pas dans le jeu.
func _barrieres() -> void:
	for i: int in [BARRIERE, route.points.size() - 1 - BARRIERE]:
		var b := Piste3D.barriere(route.largeurs[i] + RouteReelle.BAS_COTE * 2.0)
		b.transform = Transform3D(Basis.looking_at(route.droites[i].cross(Vector3.UP)), route.points[i])
		add_child(b)
