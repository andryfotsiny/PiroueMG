class_name DecorRoute
extends RefCounted
## Le décor de la RN7 : maisons, arbres, eau et petites routes, placés par OpenStreetMap (donnees/route_rn7_decor.json).
## Sorte et hauteur des maisons, place exacte des arbres, buissons et herbe : estimés.
##
## Mêmes modèles que la piste d'essai (Paysage3D), répétés avec MultiMesh. Les calculs se font à côté du jeu ;
## les fonctions « poser » créent les objets. Près : vrais arbres, par carrés de 83 m. Loin : images plates.

const FICHIER := "res://donnees/route_rn7_decor.json"
const ARBRES_EN_3D := 90.0               # m, jusqu'au milieu du carré
const CARRES := 3                        # carrés par côté d'un morceau de 250 m
const POINTS_HERBE := 10                 # points de route par morceau d'herbe (30 m)
const VOIR_HERBE := 95.0
const OUBLIER_HERBE := 130.0
const TOUFFES := 200                     # par morceau et par côté
const CONTRE_JOUR := 1.0                 # force de la lumière à travers les feuilles
const HERBE_LARGE := 14.0                # m après la terre du bord
const VERT: Array[Color] = [Color("8f9a4a"), Color("a7a352"), Color("bba85a"), Color("7d8c42"), Color("c2ae66")]
const TAILLES: Array[Vector3] = [Vector3(6.5, 4.4, 4.5), Vector3(5.5, 3.0, 4.0), Vector3.ONE]        # modèles : toit, plate, hangar
const HAUT_HANGAR := 4.6
const CREPI: Array[Color] = [Color("efe6d3"), Color("e3cfa9"), Color("d9b48c"), Color("f3efe6")]          # murs clairs, comme sur les photos de la région
const MURS: Array[Color] = [Color("ffffff"), Color("f0dccb"), Color("e2c4b4"), Color("fbe9d2")]
const MURS_HANGAR: Array[Color] = [Color("e9e5da"), Color("d8d3c6"), Color("cdbfa6"), Color("dfe3e2")]
const VITRE := Color(0.2, 0.18, 0.17)
const BORNES_VUES := 330.0               # m, jusqu'au milieu du morceau
const HAUT_BORNE := 0.8
const FAIT_OMBRE := "fait_ombre_rn7"     # groupe
const HAUT_POTEAU := 7.0
const BOIS := Color("6f5a45")
const CHEMIN_TERRE := Color("a8714c")
const CHEMIN_DUR := Color("77736a")

var _route: RouteReelle
var _morceaux: Dictionary
var _hangar: ArrayMesh
var _crepies: Array[Mesh] = []           # les deux maisons, avec des murs clairs sans briques
var _touffe: Mesh
var _reperes: Array[Mesh] = []           # borne, poteau : formes simples, estimées
var ombres := OmbresPeintes.new()
var plantes := PlantesRoute.new()
var _carre: Mesh
var _eau := ShaderMaterial.new()
var chemin: StandardMaterial3D
var _vraies_ombres := false


## Une seule fois, avant les calculs à côté : ensuite plus rien ne change ici.
func preparer(route: RouteReelle, vers_soleil: Vector3) -> void:
	_route = route
	ombres.preparer(route, vers_soleil)
	_morceaux = (load(FICHIER) as JSON).data["morceaux"]
	plantes.preparer(route, _morceaux)
	_hangar = _creer_hangar()
	_reperes = [_creer_borne(), _creer_poteau()]
	for nom: String in ["maison_toit", "maison_plate"]:
		_crepies.append(_creer_crepie(Paysage3D.modeles()[nom]))
	_touffe = Paysage3D.touffe()
	_carre = Paysage3D.image_plate(ARBRES_EN_3D)
	_eau.shader = load("res://monde/route/eau.gdshader")
	_eau.set_shader_parameter("terre", load(Piste3D.TEXTURES + "/terre.png"))
	chemin = Materiaux.texture(Piste3D.TEXTURES, "terre", 4.0, 1.0, 0.7)


## Élevé et Ultra : plantes plus fournies, et le soleil à travers les feuilles. Le soir, il est couché.
func choisir_plantes(oui: bool, vers_soleil: Vector3, soir: bool) -> void:
	var force := (CONTRE_JOUR if not soir else 0.001) if oui else 0.0      # presque rien : le creux des arbres reste
	plantes.montrer(oui)
	plantes.eclairer(vers_soleil, force)
	Paysage3D.eclairer(vers_soleil, force)
	Paysage3D.regler_contre_jour(_touffe.surface_get_material(0) as ShaderMaterial, vers_soleil, force)
	Paysage3D.regler_contre_jour(_carre.surface_get_material(0) as ShaderMaterial, vers_soleil, force)


## « portee » : m de vraies ombres (Ultra), 0 : seulement les ombres peintes.
func choisir_ombres(portee: float, de_jour: bool) -> void:
	_vraies_ombres = portee > 0.0
	ombres.montrer(de_jour, portee)
	for dessin: GeometryInstance3D in (Engine.get_main_loop() as SceneTree).get_nodes_in_group(FAIT_OMBRE):
		_regler_ombre(dessin)


func _regler_ombre(dessin: GeometryInstance3D) -> void:
	dessin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _vraies_ombres else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Maison, arbre, poteau ou borne : il fera de l'ombre en Ultra, même s'il arrive plus tard.
func _faire_ombre(dessin: MultiMeshInstance3D) -> void:
	if dessin != null:
		dessin.add_to_group(FAIT_OMBRE)
		_regler_ombre(dessin)


## Les nombres d'un morceau de sol. Tourne à côté du jeu.
func calculer(c: int, l: int) -> Dictionary:
	var r := {}
	var m: Dictionary = _morceaux.get("%d,%d" % [c, l], {})
	if m.is_empty():
		return r
	r["ombres"] = OmbresPeintes.Lot.new()
	_calculer_maisons(m["maisons"], r)
	_calculer_arbres(m["arbres"], c, l, r)
	_calculer_reperes(m["reperes"], r)
	if not (m["eau"] as Array).is_empty():
		r["eau"] = _calculer_eau(m["eau"])
	if not (m["chemins"] as Array).is_empty():
		r["chemins"] = _calculer_chemins(m["chemins"])
	return r


func _calculer_maisons(n: Array, r: Dictionary) -> void:
	var lots: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	var murs: Array[Transform3D] = []
	var tailles: Array[Vector3] = []
	for i in range(0, n.size(), 9):
		var sorte := int(n[i])
		var long_: float = n[i + 3]
		var large: float = n[i + 4]
		var base := Basis(Vector3.UP, n[i + 5])
		var lieu := Vector3(n[i + 1], 0.0, -float(n[i + 2]))
		var bas := INF                                  # posée sur le coin le plus bas : jamais dans le vide
		var haut := -INF
		for coin: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2.ZERO]:
			var h := _route.relief.hauteur(lieu + base * Vector3(coin.x * long_ / 2.0, 0.0, coin.y * large / 2.0))
			bas = minf(bas, h)
			haut = maxf(haut, h)
		lieu.y = minf(bas + 0.6, haut) - 0.1 if haut - bas < 1.5 else (bas + haut) / 2.0 - 0.1
		var etire: Vector3
		if sorte == 2:
			etire = Vector3(long_, HAUT_HANGAR * float(n[i + 6]), large)
		else:
			etire = Vector3(long_ / TAILLES[sorte].x, float(n[i + 6]) * clampf(large / TAILLES[sorte].z, 0.75, 1.2), large / TAILLES[sorte].z)
		var crepie := sorte < 2 and int(n[i + 5] * 1000.0 + n[i + 1] * 10.0) % 2 == 0       # une sur deux, estimé
		var pose := Transform3D(base * Basis.from_scale(etire), lieu)
		ombres.maison(r["ombres"], sorte, pose)
		_ajouter(lots[sorte + 3 if crepie else sorte], pose, (MURS_HANGAR if sorte == 2 else CREPI if crepie else MURS)[int(n[i + 7])])
		if n[i + 8] > 0:
			var t := Vector3(long_, 5.0, large)
			murs.append(Transform3D(base, lieu + Vector3(0, 2.0, 0)))
			tailles.append(t)
	r["maisons"] = lots
	r["murs"] = murs
	r["tailles"] = tailles


## Bornes et poteaux : posés sur la terre du bord, tournés vers la route. Un poteau arrête la moto, une borne non.
func _calculer_reperes(n: Array, r: Dictionary) -> void:
	var lots: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
	for k in range(0, n.size(), 4):
		var i := int(n[k + 1])
		var droite := _route.droites[i]
		var p := _route.points[i] + droite * float(n[k + 2]) * float(n[k + 3])
		var part := clampf((float(n[k + 3]) - _route.largeurs[i] / 2.0) / RouteReelle.BAS_COTE, 0.0, 1.0)
		p.y = lerpf(_route.points[i].y, _route.relief.hauteur(p), part) - 0.05
		var pose := Transform3D(Basis(droite, Vector3.UP, droite.cross(Vector3.UP)), p)
		_ajouter(lots[int(n[k])], pose, Color.WHITE)
		ombres.bande(r["ombres"], p, HAUT_POTEAU if int(n[k]) == 1 else HAUT_BORNE, 0.2)
		if int(n[k]) == 1:
			ombres.traverse(r["ombres"], pose * Vector3(-0.75, HAUT_POTEAU - 0.54, 0), pose * Vector3(0.75, HAUT_POTEAU - 0.54, 0), 0.12)
			r["murs"].append(pose.translated(Vector3(0, 1.5, 0)))
			r["tailles"].append(Vector3(0.3, 3.0, 0.3))
	r["reperes"] = lots


func _calculer_arbres(n: Array, c: int, l: int, r: Dictionary) -> void:
	var g := _route.relief
	var cote := g.pas * RouteReelle3D.CASES / CARRES
	var plats := PackedFloat32Array()
	var carres: Array[Dictionary] = []
	for i in CARRES * CARRES:
		var x := g.x0 + c * g.pas * RouteReelle3D.CASES + (i % CARRES + 0.5) * cote
		var y := g.y0 + l * g.pas * RouteReelle3D.CASES + (i / CARRES + 0.5) * cote
		var lots: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
		carres.append({"milieu": Vector3(x, g.hauteur(Vector3(x, 0, -y)), -y), "arbres": lots, "ombres": OmbresPeintes.Lot.new()})
	for i in range(0, n.size(), 4):
		var sorte := int(n[i])
		var p := Vector3(n[i + 1], 0.0, -float(n[i + 2]))
		p.y = g.hauteur(p)
		var taille: float = n[i + 3]
		var u := clampi(int((p.x - g.x0) / cote) - c * CARRES, 0, CARRES - 1)
		var v := clampi(int((-p.z - g.y0) / cote) - l * CARRES, 0, CARRES - 1)
		var carre := carres[v * CARRES + u]
		var m: Vector3 = carre["milieu"]
		var teinte := Paysage3D.TEINTES[i / 4 % Paysage3D.TEINTES.size()]
		_ajouter(carre["arbres"][sorte], Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3.ONE * taille), p - m), teinte)
		ombres.arbre(carre["ombres"], sorte, p, taille * Paysage3D.CADRES[sorte])
		_ajouter(plats, Transform3D(Basis.from_scale(Vector3.ONE * taille * Paysage3D.CADRES[sorte]), p), teinte)
		plats.append_array([sorte, m.x - p.x, m.z - p.z, 0.0])
	r["plats"] = plats
	r["carres"] = carres


## 12 nombres pour la place, 4 pour la couleur : l'ordre que MultiMesh attend.
static func _ajouter(lot: PackedFloat32Array, t: Transform3D, couleur: Color) -> void:
	var b := t.basis
	var c := couleur.srgb_to_linear()
	lot.append_array([b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z, c.r, c.g, c.b, 1.0])


func _calculer_eau(n: Array) -> Array:
	var g := _route.relief
	var lot := RouteReelle3D.Lot.new()
	for i in range(0, n.size(), 6):
		var coins: Array[Vector3] = []
		for k in 4:
			var p := g.lieu(int(n[i]) + [0, 1, 1, 0][k], int(n[i + 1]) + [0, 0, 1, 1][k])
			coins.append(Vector3(p.x, float(n[i + 2 + k]) * 0.01, p.z))
		lot.quad(coins[0], coins[3], coins[2], coins[1], Color.WHITE, Color.WHITE, 0.0, 1.0, 0.0, 1.0)
	return lot.tableaux()


func _calculer_chemins(n: Array) -> Array:
	var lot := RouteReelle3D.Lot.new()
	for i in range(0, n.size(), 10):
		var couleur := CHEMIN_DUR if n[i] > 0 else CHEMIN_TERRE
		var bouts: Array[Vector3] = []
		for k: int in [2, 6]:
			var p := Vector3(n[i + k], 0.0, -float(n[i + k + 1]))
			var travers := Vector3(n[i + k + 2], 0.0, -float(n[i + k + 3])) * float(n[i + 1]) / 2.0
			for cote: float in [1.0, -1.0]:                     # n va vers la gauche du chemin
				var q := p + travers * cote
				q.y = maxf(_route.relief.hauteur(q), _route.relief.hauteur(p)) + 0.05
				bouts.append(q)
		lot.quad(bouts[0], bouts[2], bouts[3], bouts[1], couleur, couleur, 0.0, n[i + 1], i * 0.6, i * 0.6 + 6.0)
	return lot.tableaux()


## Crée les objets d'un morceau. « parent » : le dessin du sol ; tout part avec lui.
func poser(parent: Node3D, r: Dictionary) -> void:
	var modeles := Paysage3D.modeles()
	var sortes: Array[Mesh] = [modeles["maison_toit"], modeles["maison_plate"], _hangar, _crepies[0], _crepies[1]]
	for i in 5:
		_faire_ombre(_repeter(parent, sortes[i], r["maisons"][i]))
	for i in 2:
		var dessin := _repeter(parent, _reperes[i], r["reperes"][i])
		_faire_ombre(dessin)
		if dessin != null and i == 0:
			dessin.visibility_range_end = BORNES_VUES
	var murs: Array[Transform3D] = r["murs"]
	if not murs.is_empty():
		var corps := StaticBody3D.new()
		for i in murs.size():
			var forme := CollisionShape3D.new()
			var boite := BoxShape3D.new()
			boite.size = r["tailles"][i]
			forme.shape = boite
			forme.transform = murs[i]
			corps.add_child(forme)
		parent.add_child(corps)
	ombres.poser(parent, r["ombres"], false)
	_repeter(parent, _carre, r["plats"], true)
	var demi := _route.relief.pas * RouteReelle3D.CASES / CARRES / 2.0
	for carre: Dictionary in r["carres"]:
		ombres.poser(parent, carre["ombres"], true)
		for i in 4:
			var dessin := _repeter(parent, modeles[Paysage3D.PLANTES[i]], carre["arbres"][i])
			_faire_ombre(dessin)
			if dessin != null:
				dessin.position = carre["milieu"]
				dessin.custom_aabb = AABB(Vector3(-demi, -40, -demi), Vector3(demi * 2, 80, demi * 2))      # même milieu pour tous
				dessin.visibility_range_end = ARBRES_EN_3D
	for nom: String in ["eau", "chemins"]:
		if r.has(nom):
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r[nom])
			var dessin := MeshInstance3D.new()
			dessin.mesh = m
			dessin.material_override = _eau if nom == "eau" else chemin
			dessin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(dessin)


static func _repeter(parent: Node3D, modele: Mesh, nombres: PackedFloat32Array, en_plus := false) -> MultiMeshInstance3D:
	if nombres.is_empty():
		return null
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = en_plus
	m.mesh = modele
	m.instance_count = nombres.size() / (20 if en_plus else 16)
	m.buffer = nombres
	var dessin := MultiMeshInstance3D.new()
	dessin.multimesh = m
	dessin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(dessin)
	return dessin


## Herbe au bord, 30 m de route. Pas sur les ponts, ni dans les rizières ou l'eau.
func calculer_herbe(n: int) -> Array:
	var hasard := RandomNumberGenerator.new()
	hasard.seed = n
	var lot := PackedFloat32Array()
	var debut := n * POINTS_HERBE
	var fin := mini(debut + POINTS_HERBE, _route.points.size() - 1)
	for i in TOUFFES * 2:
		var k := hasard.randi_range(debut, fin - 1)
		var loin := HERBE_LARGE * pow(hasard.randf(), 1.5)
		if _route.sur_un_pont(k) or _route.sur_un_pont(k + 1):
			continue
		var bord := _route.largeurs[k] / 2.0 + RouteReelle.BAS_COTE - 0.5
		var p := _route.points[k].lerp(_route.points[k + 1], hasard.randf()) + _route.droites[k] * (1.0 if i % 2 else -1.0) * (bord + loin)
		p.y = _route.relief.hauteur(p)
		if _route.relief.sorte(p) == 1:
			continue
		var taille := hasard.randf_range(0.45, 1.05) * lerpf(0.7, 1.1, minf(loin / 5.0, 1.0))
		_ajouter(lot, Transform3D(Basis(Vector3.UP, hasard.randf() * TAU).scaled(Vector3(taille, taille * hasard.randf_range(0.8, 1.3), taille)), p), VERT[hasard.randi() % VERT.size()])
	return [lot, plantes.calculer(debut, fin)]


func poser_herbe(parent: Node3D, t: Array) -> void:
	var morceau := _repeter(parent, _touffe, t[0])
	if morceau != null:
		Paysage3D.suivre_les_reglages(morceau)
	plantes.poser(parent, t[1])


## Blanche avec le haut rouge. Pas de chiffre : aucune photo d'une vraie borne pour l'instant.
func _creer_borne() -> ArrayMesh:
	var lot := RouteReelle3D.Lot.new()
	_boite(lot, Vector3(-0.09, -0.3, -0.07), Vector3(0.09, HAUT_BORNE - 0.2, 0.07), Piste3D.PIEDS)
	_boite(lot, Vector3(-0.09, HAUT_BORNE - 0.2, -0.07), Vector3(0.09, HAUT_BORNE, 0.07), Piste3D.ROUGE)
	return _finir(lot)


## Poteau en bois avec sa traverse, sans fils.
func _creer_poteau() -> ArrayMesh:
	var lot := RouteReelle3D.Lot.new()
	_boite(lot, Vector3(-0.1, -0.4, -0.1), Vector3(0.1, HAUT_POTEAU, 0.1), BOIS)
	_boite(lot, Vector3(-0.75, HAUT_POTEAU - 0.6, -0.06), Vector3(0.75, HAUT_POTEAU - 0.48, 0.06), BOIS)
	return _finir(lot)


## Quatre côtés et le dessus.
static func _boite(lot: RouteReelle3D.Lot, a: Vector3, b: Vector3, c: Color) -> void:
	var bas: Array[Vector3] = [Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z), Vector3(b.x, a.y, a.z), Vector3(a.x, a.y, a.z)]
	var haut := Vector3(0, b.y - a.y, 0)
	for i in 4:
		var p := bas[i]
		var q := bas[(i + 1) % 4]
		lot.quad(p, p + haut, q + haut, q, c, c, 0.0, 1.0, 0.0, 1.0)
	lot.quad(bas[0] + haut, bas[3] + haut, bas[2] + haut, bas[1] + haut, c, c, 0.0, 1.0, 0.0, 1.0)


static func _finir(lot: RouteReelle3D.Lot) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, lot.tableaux())
	m.surface_set_material(0, Materiaux.sommets(0.9))
	return m


## Le même modèle, mais les briques deviennent un mur uni : la couleur vient de chaque maison.
func _creer_crepie(modele: Mesh) -> ArrayMesh:
	var m := ArrayMesh.new()
	for i in modele.get_surface_count():
		var t := modele.surface_get_arrays(i)
		var matiere := modele.surface_get_material(i) as StandardMaterial3D
		if matiere.albedo_texture != null:
			var blanc := PackedColorArray()
			blanc.resize((t[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
			blanc.fill(Color.WHITE)
			t[Mesh.ARRAY_COLOR] = blanc
			matiere = matiere.duplicate()
			matiere.albedo_texture = null
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
		m.surface_set_material(i, matiere)
	return m


## Un grand bâtiment simple, d'un mètre de côté, étiré ensuite. Murs clairs, toit de tôle à deux pentes.
func _creer_hangar() -> ArrayMesh:
	var lot := RouteReelle3D.Lot.new()
	var mur := Color.WHITE
	var tole := Color(0.62, 0.60, 0.58)
	var b := [Vector3(-0.5, -0.3, 0.5), Vector3(0.5, -0.3, 0.5), Vector3(0.5, -0.3, -0.5), Vector3(-0.5, -0.3, -0.5)]
	for i in 4:
		var p: Vector3 = b[i]
		var q: Vector3 = b[(i + 1) % 4]
		lot.quad(p, p + Vector3(0, 1.1, 0), q + Vector3(0, 1.1, 0), q, mur, mur, 0.0, 1.0, 0.0, 1.0)
	for s: float in [-0.505, 0.505]:                      # fenêtres sombres sur les deux longs côtés
		for i in 5:
			var x := -0.36 + 0.18 * i
			lot.quad(Vector3(x - 0.035, 0.35, s), Vector3(x - 0.035, 0.6, s), Vector3(x + 0.035, 0.6, s), Vector3(x + 0.035, 0.35, s), VITRE, VITRE, 0.0, 1.0, 0.0, 1.0)
	for s: float in [-1.0, 1.0]:                          # pignons, puis pans du toit
		var bas := Vector3(0.5 * s, 0.8, 0.5 * s)
		var fin := Vector3(0.5 * s, 0.8, -0.5 * s)
		lot.quad(bas, Vector3(0.5 * s, 1.1, 0), Vector3(0.5 * s, 1.1, 0), fin, mur, mur, 0.0, 1.0, 0.0, 1.0)
		lot.quad(Vector3(-0.52 * s, 0.78, 0.54 * s), Vector3(-0.52 * s, 1.12, 0), Vector3(0.52 * s, 1.12, 0), Vector3(0.52 * s, 0.78, 0.54 * s), tole, tole, 0.0, 1.0, 0.0, 1.0)
	return _finir(lot)
