class_name PlantesRoute
extends RefCounted
## Les plantes fournies du bord de la RN7 (Élevé et Ultra) : herbe haute, arbustes, et bananiers dans les villages.
##
## Elles arrivent avec le morceau d'herbe de 30 m, et rapetissent avant sa fin. Places et sortes : estimées.
## Pas de cocotier : Fianarantsoa est vers 1 200 m d'altitude, il n'y pousse pas.

const GROUPE := "plantes_rn7"
const CASE := 4.0                        # m, carte des places prises
const HAUTES := 150                      # touffes par morceau et par côté
const ARBUSTES := 6
const ROUTE_VILLAGE := 6.2               # m : plus large, la route traverse un village
const PART_BANANIERS := 0.45             # par côté et par morceau, dans un village
const CLAIRS: Array[Color] = [Color(1.28, 1.32, 1.0), Color(1.35, 1.28, 0.9), Color(1.15, 1.25, 0.95)]      # arbustes plus clairs que les buissons de la piste
const VERTS: Array[Color] = [Color("93a84a"), Color("a9ae54"), Color("c9b468"), Color("7f9a44"), Color("d6bd74"), Color("b3a95a")]

var _route: RouteReelle
var _pris: Dictionary[Vector2i, bool] = {}
var _modeles: Array[Mesh] = []           # herbe haute, arbuste, bananier
var _visible := false


## « morceaux » : le décor, pour ne rien planter dans une maison ni sur un chemin.
func preparer(route: RouteReelle, morceaux: Dictionary) -> void:
	_route = route
	for m: Dictionary in morceaux.values():
		var n: Array = m["maisons"]
		for i in range(0, n.size(), 9):
			_prendre(Vector2(n[i + 1], -float(n[i + 2])), Vector2(float(n[i + 3]), float(n[i + 4])).length() / 2.0)
		n = m["chemins"]
		for i in range(0, n.size(), 10):
			for k: int in [2, 6]:
				_prendre(Vector2(n[i + k], -float(n[i + k + 1])), float(n[i + 1]) / 2.0)
	_modeles = [_herbe_haute(), _arbuste(), _bananier()]


func _prendre(p: Vector2, rayon: float) -> void:
	var bas := Vector2i(((p - Vector2.ONE * rayon) / CASE).floor())
	var haut := Vector2i(((p + Vector2.ONE * rayon) / CASE).floor())
	for x in range(bas.x, haut.x + 1):
		for y in range(bas.y, haut.y + 1):
			_pris[Vector2i(x, y)] = true


## Le contre-jour : l'herbe et les feuilles s'éclairent quand le soleil est derrière.
func eclairer(vers_soleil: Vector3, force: float) -> void:
	for m in _modeles:
		Paysage3D.regler_contre_jour(m.surface_get_material(0) as ShaderMaterial, vers_soleil, force)


func montrer(oui: bool) -> void:
	_visible = oui
	for dessin: GeometryInstance3D in (Engine.get_main_loop() as SceneTree).get_nodes_in_group(GROUPE):
		dessin.visible = oui


## Tourne à côté du jeu. « debut » et « fin » : points de route.
func calculer(debut: int, fin: int) -> Array[PackedFloat32Array]:
	var r := RandomNumberGenerator.new()
	r.seed = debut + 4242
	var lots: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	for cote: float in [-1.0, 1.0]:
		for i in HAUTES:
			var s := r.randf_range(debut, fin)
			if r.randf() > _epais(s, cote):
				continue                                   # par paquets, avec des trous
			_planter(lots[0], r, s, cote, 4.5 * pow(r.randf(), 2.0) - 0.15, Vector2(0.55, 1.1), true)
		for i in ARBUSTES:
			_planter(lots[1], r, r.randf_range(debut, fin), cote, r.randf_range(1.8, 11.0), Vector2(0.55, 1.15), false)
		if r.randf() < PART_BANANIERS:
			var s := r.randf_range(debut, fin)
			var loin := r.randf_range(2.5, 9.0)
			for i in r.randi_range(1, 3):                  # il pousse en famille
				_planter(lots[2], r, clampf(s + r.randf_range(-0.5, 0.5), debut, fin), cote, loin + r.randf_range(-1.0, 1.0), Vector2(0.75, 1.2), false, true)
	return lots


## 0,25 à 1 : l'herbe est plus ou moins serrée, avec de longues vagues.
static func _epais(s: float, cote: float) -> float:
	return 0.62 + 0.38 * sin(s * 0.43 + cote * 2.0) * sin(s * 0.17 + 1.3 - cote)


func _planter(lot: PackedFloat32Array, r: RandomNumberGenerator, s: float, cote: float, loin: float, tailles: Vector2, partout: bool, village := false) -> void:
	var k := clampi(floori(s), 0, _route.points.size() - 2)
	if _route.sur_un_pont(k) or _route.sur_un_pont(k + 1):
		return
	var p := _route.points[k].lerp(_route.points[k + 1], s - k) + _route.droites[k] * cote * (_route.largeurs[k] / 2.0 + RouteReelle.BAS_COTE + loin)
	var sorte := _route.relief.sorte(p)
	if sorte == 1 or (sorte == 2 and not partout) or (village and _route.largeurs[k] < ROUTE_VILLAGE) or _pris.has(Vector2i(floori(p.x / CASE), floori(p.z / CASE))):
		return
	p.y = _route.relief.hauteur(p) - 0.03
	var taille := r.randf_range(tailles.x, tailles.y)
	var large := taille * (1.25 if partout else 1.0)       # des touffes larges : plus fournies, pour le même travail
	var arbuste := not partout and not village
	var base := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(large, taille * r.randf_range(0.85, 1.2) * (1.5 if arbuste else 1.0), large))
	DecorRoute._ajouter(lot, Transform3D(base, p), VERTS[r.randi() % VERTS.size()] if partout else CLAIRS[r.randi() % CLAIRS.size()] if arbuste else Color.WHITE)


func poser(parent: Node3D, lots: Array[PackedFloat32Array]) -> void:
	for i in lots.size():
		var dessin := DecorRoute._repeter(parent, _modeles[i], lots[i])
		if dessin != null:
			dessin.visible = _visible
			dessin.add_to_group(GROUPE)


## Neuf brins courbés et trois épis. UV.y : 0 au pied, 1 au bout.
static func _herbe_haute() -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 31
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var epi := i >= 9
		var a := TAU * i / 9.0 + r.randf_range(-0.35, 0.35)
		var dehors := Vector3(cos(a), 0, sin(a))
		var travers := Vector3(-dehors.z, 0, dehors.x)
		var haut := r.randf_range(0.85, 1.1) if epi else r.randf_range(0.5, 0.9)
		var pied := dehors * r.randf_range(0.02, 0.16)
		var milieu := pied + dehors * 0.10 + Vector3.UP * haut * 0.6
		var bout := pied + dehors * (0.20 if epi else r.randf_range(0.30, 0.50)) + Vector3.UP * haut
		var large := 0.008 if epi else 0.022
		_ruban(st, [pied, milieu, bout], [large, large * 0.8, 0.0], travers)
		if epi:
			_ruban(st, [bout - Vector3.UP * 0.16, bout - Vector3.UP * 0.05, bout + dehors * 0.05 + Vector3.UP * 0.07], [0.004, 0.024, 0.0], travers, 0.95)
	return _finir(st, 55.0, 78.0, 0.07, 1.0)


## Un ruban le long de « points ». « depuis » : UV.y du premier point.
static func _ruban(st: SurfaceTool, points: Array[Vector3], larges: Array[float], travers: Vector3, depuis := 0.0) -> void:
	for k in points.size() - 1:
		var v0 := lerpf(depuis, 1.0, float(k) / (points.size() - 1))
		var v1 := lerpf(depuis, 1.0, float(k + 1) / (points.size() - 1))
		var g0 := points[k] - travers * larges[k]
		var d0 := points[k] + travers * larges[k]
		var g1 := points[k + 1] - travers * larges[k + 1]
		var d1 := points[k + 1] + travers * larges[k + 1]
		for t: Array in [[g0, v0], [g1, v1], [d0, v0]] + ([[d0, v0], [g1, v1], [d1, v1]] if larges[k + 1] > 0.0 else []):
			_sommet(st, t[0], t[1], Color.WHITE)


static func _sommet(st: SurfaceTool, p: Vector3, v: float, couleur: Color) -> void:
	st.set_color(couleur)
	st.set_uv(Vector2(0.0, v))
	st.set_normal(Vector3.UP)
	st.add_vertex(p)


static func _finir(st: SurfaceTool, debut_fin: float, fin: float, vent: float, deux_tons: float) -> ArrayMesh:
	var m := st.commit()
	var matiere := ShaderMaterial.new()
	matiere.shader = load(Paysage3D.DOSSIER + "/herbe.gdshader")
	matiere.set_shader_parameter("debut_fin", debut_fin)
	matiere.set_shader_parameter("fin", fin)
	matiere.set_shader_parameter("vent", vent)
	matiere.set_shader_parameter("deux_tons", deux_tons)
	m.surface_set_material(0, matiere)
	return m


## Le buisson de Blender, qui rapetisse au loin. Une copie : l'autre ne change pas.
static func _arbuste() -> Mesh:
	var m := Paysage3D.modeles()["buisson"].duplicate() as Mesh
	var matiere := m.surface_get_material(0).duplicate() as ShaderMaterial
	matiere.set_shader_parameter("fin", 80.0)
	m.surface_set_material(0, matiere)
	return m


## Un tronc vert et neuf grandes feuilles pliées. Forme simple, estimée. 2,5 m environ.
static func _bananier() -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var a := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0))
		var b := Vector3(cos(TAU * (i + 1) / 6.0), 0, sin(TAU * (i + 1) / 6.0))
		var ton := Color(0.30, 0.27, 0.10) * (0.7 + 0.3 * absf(a.x))
		for t: Array in [[a * 0.13, 0.5], [a * 0.07 + Vector3.UP * 1.5, 0.62], [b * 0.07 + Vector3.UP * 1.5, 0.62], [a * 0.13, 0.5], [b * 0.07 + Vector3.UP * 1.5, 0.62], [b * 0.13, 0.5]]:
			_sommet(st, t[0], t[1], ton)
	for i in 9:
		var a := TAU * i * 0.382 + r.randf_range(-0.2, 0.2)
		var dehors := Vector3(cos(a), 0, sin(a))
		var travers := Vector3(-dehors.z, 0, dehors.x)
		var leve := lerpf(1.45, 0.55, i / 8.0)             # les jeunes montent, les vieilles pendent
		var long_ := r.randf_range(1.5, 2.0)
		var ton := Color(0.085, 0.20, 0.03).lerp(Color(0.26, 0.22, 0.05), 0.8 if i == 8 else r.randf() * 0.35)
		var p := Vector3.UP * 1.45
		var pente := leve
		for k in 6:
			var suite := p + (dehors * cos(pente) + Vector3.UP * sin(pente)) * long_ / 6.0
			var l0 := 0.33 * sin(PI * (k + 0.25) / 6.3)
			var l1 := 0.33 * sin(PI * (k + 1.25) / 6.3) if k < 5 else 0.0
			for cote: float in [-1.0, 1.0]:                # deux moitiés pliées, une plus claire
				var c := ton * (1.25 if cote > 0.0 else 0.8)
				var b0 := p + travers * cote * l0 + Vector3.UP * l0 * 0.35
				var b1 := suite + travers * cote * l1 + Vector3.UP * l1 * 0.35
				for t: Vector3 in [p, suite, b1, p, b1, b0]:
					_sommet(st, t, lerpf(0.7, 1.0, k / 5.0), c if t != p and t != suite else ton * 1.35)
			p = suite
			pente -= 0.34
	return _finir(st, 62.0, 80.0, 0.05, 0.0)
