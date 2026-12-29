class_name Route3D
extends Node3D
## Dessine la route à partir de DonneesRoute.
## Partie mesurée : gris, bords blancs. Partie inventée : bleuté, bords orange.

const BLANC := Color(1, 1, 1)
const ORANGE := Color(1.0, 0.55, 0.1)
const BITUME := Color(0.2, 0.2, 0.22)
const BITUME_INVENTE := Color(0.22, 0.24, 0.38)
const ECART_BORNES := 20            # une borne tous les 20 points


func construire(route: DonneesRoute) -> void:
	# Découpe la route en morceaux de même nature (mesuré ou inventé).
	var n := route.points.size()
	var debut := 0
	while debut < n - 1:
		var fin := debut + 1
		while fin < n - 1 and route.reel[fin + 1] == route.reel[debut + 1]:
			fin += 1
		_troncon(route, debut, fin, route.reel[debut + 1])
		debut = fin
	_bornes(route)


func _troncon(route: DonneesRoute, i0: int, i1: int, est_reel: bool) -> void:
	var bitume := BITUME if est_reel else BITUME_INVENTE
	var bord := BLANC if est_reel else ORANGE
	_ruban(route, i0, i1, 0.0, 0.0, 0.02, bitume)
	_ruban(route, i0, i1, 1.0, 0.1, 0.03, bord)
	_ruban(route, i0, i1, -1.0, 0.1, 0.03, bord)


## Une bande plate qui suit la route de i0 à i1.
## cote : 0 = toute la largeur, +1 = ligne de bord gauche, -1 = ligne de bord droite.
func _ruban(route: DonneesRoute, i0: int, i1: int, cote: float, demi_ligne: float,
		hauteur: float, couleur: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var g: Array[Vector3] = []
	var d: Array[Vector3] = []
	for i in range(i0, i1 + 1):
		var vers_gauche := route.gauche(i)
		var demi_route := route.largeurs[i] / 2.0
		var demi := demi_route if cote == 0.0 else demi_ligne
		var centre := route.points[i] + vers_gauche * cote * (demi_route - 0.35)
		centre.y += hauteur
		g.append(centre + vers_gauche * demi)
		d.append(centre - vers_gauche * demi)
	for k in range(g.size() - 1):
		for v: Vector3 in [g[k], g[k + 1], d[k], d[k], g[k + 1], d[k + 1]]:
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Materiaux.uni(couleur, true)
	add_child(mi)


func _bornes(route: DonneesRoute) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.25, 1.0, 0.25)
	var m_reel := Materiaux.uni(BLANC)
	var m_invente := Materiaux.uni(ORANGE)
	for i in range(0, route.points.size(), ECART_BORNES):
		for cote: float in [-1.0, 1.0]:
			var b := MeshInstance3D.new()
			b.mesh = mesh
			b.material_override = m_reel if route.reel[i] else m_invente
			b.position = route.points[i] + route.gauche(i) * cote * (route.largeurs[i] / 2.0 + 1.5)
			b.position.y += 0.5
			add_child(b)
