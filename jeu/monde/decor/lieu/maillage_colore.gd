class_name MaillageColore
extends RefCounted
## Accumule des formes simples dans un seul maillage, avec une couleur par sommet.
## Une partie par matière (béton, peinture...) : quelques dessins seulement, donc rapide sur le téléphone.

var matiere := "uni"                     # matière des prochaines formes
var matiere_dessus := ""                 # autre matière pour le dessus des prismes (carreaux, par exemple)
var dessiner := true                     # faux : la forme arrête la moto mais ne se voit pas
var _outils := {}                        # matière -> SurfaceTool
var _st: SurfaceTool
var _solides := PackedVector3Array()     # triangles qui arrêtent la moto


func _init() -> void:
	_choisir("uni")


func _choisir(nom: String) -> void:
	if not _outils.has(nom):
		_outils[nom] = SurfaceTool.new()
		_outils[nom].begin(Mesh.PRIMITIVE_TRIANGLES)
	_st = _outils[nom]


## Position dans la texture, en mètres : à plat sur le sol, ou debout sur les murs et les toits.
static func _uv(p: Vector3, normale: Vector3) -> Vector2:
	if absf(normale.y) > 0.985:
		return Vector2(p.x, p.z)
	var droite := Vector3.UP.cross(normale).normalized()
	return Vector2(p.dot(droite), -p.dot(normale.cross(droite)))


## Position du JSON (x est, y nord, hauteur) vers Godot (x est, haut, z sud).
static func vers_godot(x: float, y: float, hauteur: float) -> Vector3:
	return Vector3(x, hauteur, -y)


func triangle(a: Vector3, b: Vector3, c: Vector3, normale: Vector3, couleur: Color, solide: bool) -> void:
	# Godot veut les sommets dans le sens des aiguilles d'une montre, vus de l'extérieur.
	if (b - a).cross(c - a).dot(normale) > 0.0:
		var t := b
		b = c
		c = t
	if dessiner:
		_choisir(matiere)
		for p: Vector3 in [a, b, c]:
			_st.set_color(couleur)
			_st.set_normal(normale)
			_st.set_uv(_uv(p, normale))
			_st.add_vertex(p)
	if solide:
		_solides.append_array([a, b, c])


func quadrilatere(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normale: Vector3, couleur: Color,
		solide := false) -> void:
	triangle(a, b, c, normale, couleur, solide)
	triangle(a, c, d, normale, couleur, solide)


## Contour au sol (x est, y nord) monté de `bas` à `haut`.
func prisme(contour: PackedVector2Array, bas: float, haut: float, couleur: Color, solide: bool) -> void:
	var points := contour.duplicate()
	if Geometry2D.is_polygon_clockwise(points):
		points.reverse()
	var indices := Geometry2D.triangulate_polygon(points)
	for i in range(0, indices.size(), 3):
		var p: Array[Vector2] = [points[indices[i]], points[indices[i + 1]], points[indices[i + 2]]]
		for niveau: Array in [[haut, Vector3.UP], [bas, Vector3.DOWN]]:
			if niveau[1] == Vector3.DOWN and bas <= 0.0:
				continue          # dessous posé au sol : jamais visible
			var h: float = niveau[0]
			var cotes := matiere
			var teinte := couleur
			if matiere_dessus != "" and niveau[1] == Vector3.UP:
				matiere = matiere_dessus
				teinte = Color.WHITE          # ces matières ont déjà leurs couleurs
			triangle(vers_godot(p[0].x, p[0].y, h), vers_godot(p[1].x, p[1].y, h),
					vers_godot(p[2].x, p[2].y, h), niveau[1], teinte, solide)
			matiere = cotes
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var dehors := Vector2(b.y - a.y, a.x - b.x).normalized()
		quadrilatere(vers_godot(a.x, a.y, bas), vers_godot(b.x, b.y, bas), vers_godot(b.x, b.y, haut),
				vers_godot(a.x, a.y, haut), Vector3(dehors.x, 0.0, -dehors.y), couleur, solide)


## Triangle arrondi : une normale par sommet, pour que la lumière glisse sur la forme.
func _triangle_lisse(p: Array[Vector3], n: Array[Vector3], couleur: Color) -> void:
	var ordre := [0, 1, 2]
	if (p[1] - p[0]).cross(p[2] - p[0]).dot(n[0] + n[1] + n[2]) > 0.0:
		ordre = [0, 2, 1]
	_choisir("uni")
	for i: int in ordre:
		_st.set_color(couleur)
		_st.set_normal(n[i])
		_st.set_uv(Vector2.ZERO)
		_st.add_vertex(p[i])


## Relie des anneaux de points entre eux. `centres` sert à trouver l'extérieur ; les bouts sont fermés.
func _relier(anneaux: Array[PackedVector3Array], centres: PackedVector3Array, couleur: Color) -> void:
	var nb := anneaux[0].size()
	for i in anneaux.size() - 1:
		for j in nb:
			var k := (j + 1) % nb
			var a := anneaux[i][j]
			var b := anneaux[i][k]
			var c := anneaux[i + 1][k]
			var d := anneaux[i + 1][j]
			var na := (a - centres[i]).normalized()
			var nb2 := (b - centres[i]).normalized()
			var nc := (c - centres[i + 1]).normalized()
			var nd := (d - centres[i + 1]).normalized()
			_triangle_lisse([a, b, c], [na, nb2, nc], couleur)
			_triangle_lisse([a, c, d], [na, nc, nd], couleur)
	var dernier := anneaux.size() - 1
	for bout: Array in [[0, 1], [dernier, dernier - 1]]:
		var i: int = bout[0]
		var n := (centres[i] - centres[bout[1]]).normalized()
		for j in nb:
			triangle(centres[i], anneaux[i][j], anneaux[i][(j + 1) % nb], n, couleur, false)


func _anneau(centre: Vector3, u: Vector3, v: Vector3, cotes: int) -> PackedVector3Array:
	var r := PackedVector3Array()
	for j in cotes:
		var angle := TAU * j / cotes
		r.append(centre + u * cos(angle) + v * sin(angle))
	return r


func tube(a: Vector3, b: Vector3, rayon_a: float, rayon_b: float, couleur: Color, cotes := 10) -> void:
	var axe := (b - a).normalized()
	var u := axe.cross(Vector3.RIGHT if absf(axe.x) < 0.9 else Vector3.UP).normalized()
	var v := axe.cross(u)
	_relier([_anneau(a, u * rayon_a, v * rayon_a, cotes), _anneau(b, u * rayon_b, v * rayon_b, cotes)],
			PackedVector3Array([a, b]), couleur)


## Forme arrondie qui passe par des sections [hauteur, z, demi-largeur, demi-épaisseur], symétrique en x.
func peau(sections: Array, couleur: Color, cotes := 12) -> void:
	var centres := PackedVector3Array()
	for s: Array in sections:
		centres.append(Vector3(0.0, s[0], s[1]))
	var anneaux: Array[PackedVector3Array] = []
	for i in sections.size():
		var axe := (centres[mini(i + 1, centres.size() - 1)] - centres[maxi(i - 1, 0)]).normalized()
		var epaisseur := axe.cross(Vector3.RIGHT)
		anneaux.append(_anneau(centres[i], Vector3.RIGHT * float(sections[i][2]), epaisseur * float(sections[i][3]), cotes))
	_relier(anneaux, centres, couleur)


func boule(centre: Vector3, rayons: Vector3, couleur: Color) -> void:
	const TRANCHES := 8
	const COTES := 12
	var points: Array[PackedVector3Array] = []
	for i in TRANCHES + 1:
		var a := PI * i / TRANCHES
		points.append(_anneau(Vector3(0, cos(a), 0), Vector3.RIGHT * sin(a), Vector3.BACK * sin(a), COTES))
	for i in TRANCHES:
		for j in COTES:
			var k := (j + 1) % COTES
			for t: Array in [[points[i][j], points[i][k], points[i + 1][k]], [points[i][j], points[i + 1][k], points[i + 1][j]]]:
				if (t[1] - t[0]).cross(t[2] - t[0]).length() < 0.00001:
					continue          # triangle plat, aux pôles
				var p: Array[Vector3] = []
				var n: Array[Vector3] = []
				for q: Vector3 in t:
					p.append(centre + q * rayons)
					n.append((q / rayons).normalized())
				_triangle_lisse(p, n, couleur)


## `matieres` : nom -> Material. Sans lui, tout est uni (la moto).
func maillage(matieres := {}) -> ArrayMesh:
	var m := ArrayMesh.new()
	for nom: String in _outils:
		var outil: SurfaceTool = _outils[nom]
		if nom != "uni":
			outil.generate_tangents()        # nécessaire pour le relief des textures
		var avant := m.get_surface_count()
		outil.commit(m)
		if m.get_surface_count() > avant and matieres.has(nom):
			m.surface_set_material(avant, matieres[nom])
	return m


func forme_collision() -> ConcavePolygonShape3D:
	var forme := ConcavePolygonShape3D.new()
	forme.backface_collision = true
	forme.set_faces(_solides)
	return forme
