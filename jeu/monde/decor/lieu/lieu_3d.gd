class_name Lieu3D
extends Node3D
## Construit un lieu réel (la cour) à partir de lieu.json. Ne contient aucune mesure :
## tout vient du fichier, créé par outils/creer_lieu.py.

const HAUTEUR_SOLIDE := 1.5     # ce qui commence plus haut n'arrête pas la moto
const EPAISSEUR_MUR := 0.22      # murs des maisons, 0,20 m agrandi de 10 %
const HAUT_BALUSTRADE := 0.792
const RETRAIT_PORTE := 0.05     # les portes sont un peu en retrait dans le mur
const TEXTURES := "res://monde/decor/lieu/textures"
## nom -> [mètres couverts par la texture, rugosité, force du relief]
const MATIERES := {
	"beton": [4.0, 0.95, 1.0],
	"beton_rouge": [4.0, 0.95, 1.0],
	"peinture": [3.0, 0.85, 0.7],
	"carreaux_bleus": [1.4, 0.45, 0.8],
	"carreaux_clairs": [1.4, 0.45, 0.8],
	"carreaux_rouges": [1.4, 0.45, 0.8],
	"bois": [1.0, 0.7, 0.8],
	"tole": [0.8, 0.6, 1.0],
	"claustra": [0.517, 0.9, 1.0],
	"balustres": [0.517, 0.9, 1.0],
}
const TERRE := {"sable": 1.0, "beton_casse": 0.3}     # taches qui font de la poussière, et leur force (estimé)
const TEINTE_VITRE := Color(0.45, 0.5, 0.52)

var zones_de_terre: Array[Dictionary] = []            # {"contour": (x, z) dans le jeu, "force"}


func construire(chemin: String) -> void:
	var ressource := load(chemin) as JSON
	assert(ressource != null, "lieu.json introuvable ou illisible : " + chemin)
	var lieu: Dictionary = ressource.data
	var m := MaillageColore.new()

	for i: int in lieu["sols"].size():
		var sol: Dictionary = lieu["sols"][i]
		var haut := 0.004 * (i + 1)          # écarts de quelques mm : évite que deux sols clignotent
		m.matiere = sol["matiere"]
		m.prisme(_contour(sol["contour"]), 0.0, haut, Color.WHITE if sol["matiere"] == "beton_rouge" else Color(sol["couleur"]), false)
	for mur: Dictionary in lieu["murs"]:
		m.dessiner = not mur.has("modele")          # fait dans Blender : on garde seulement ce qui arrête la moto
		_mur(m, mur)
	for v: Dictionary in lieu["volumes"] + lieu["voisins"]:
		var solide: bool = v["groupe"] != "voisin" and v["bas"] < HAUTEUR_SOLIDE
		m.dessiner = not v.has("modele")
		m.matiere = v["matiere"]
		m.matiere_dessus = v.get("matiere_dessus", "")
		m.prisme(_contour(v["contour"]), v["bas"], v["haut"], Color(v["couleur"]), solide)
	m.matiere_dessus = ""
	for t: Dictionary in lieu["toits"]:
		m.dessiner = not t.has("modele")
		m.matiere = t["matiere"]
		_toit(m, t)

	var matieres := {"uni": Materiaux.sommets(0.8)}
	for nom: String in MATIERES:
		var r: Array = MATIERES[nom]
		matieres[nom] = Materiaux.texture(TEXTURES, nom, r[0], r[1], r[2])
	for nom: String in ["claustra", "balustres"]:          # le haut de l'image = le haut du panneau
		matieres[nom].uv1_offset.y = HAUT_BALUSTRADE / 0.517
	var dessin := MeshInstance3D.new()
	dessin.mesh = m.maillage(matieres)
	add_child(dessin)

	for nom: String in lieu["modeles"]:
		add_child(ModeleBlender.poser(nom))

	var corps := StaticBody3D.new()
	var forme := CollisionShape3D.new()
	forme.shape = m.forme_collision()
	corps.add_child(forme)
	for l: Dictionary in lieu["limites"]:
		corps.add_child(_limite(l))
	add_child(corps)

	for b: Dictionary in lieu["boules"]:
		if not b.has("modele"):
			_boule(b)
	for c: Dictionary in lieu["coulures"]:
		_coulure(c)
	for t: Dictionary in lieu["taches"]:
		_tache(t)


func _contour(points: Array) -> PackedVector2Array:
	var c := PackedVector2Array()
	for p: Array in points:
		c.append(Vector2(p[0], p[1]))
	return c


## Un mur est découpé en colonnes : entre les ouvertures, puis au-dessus et au-dessous de chacune.
func _mur(m: MaillageColore, mur: Dictionary) -> void:
	var a := Vector2(mur["a"][0], mur["a"][1])
	var b := Vector2(mur["b"][0], mur["b"][1])
	var hauteur: float = mur["hauteur"]
	var e: float = mur["epaisseur"]
	var ouvertures: Array = mur["ouvertures"].duplicate()
	ouvertures.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p["debut"] < q["debut"])
	var t := 0.0
	m.matiere = mur["matiere"]
	for o: Dictionary in ouvertures:
		var debut: float = o["debut"]
		var fin: float = debut + o["largeur"]
		_morceau(m, mur, a, b, t, debut, 0.0, hauteur, e)
		_morceau(m, mur, a, b, debut, fin, 0.0, o["bas"], e)
		_morceau(m, mur, a, b, debut, fin, o["haut"], hauteur, e)
		m.matiere = "bois" if o["type"] in ["porte", "volet"] else "uni"
		_ouverture(m, o, a, b, debut, fin, e)
		m.matiere = mur["matiere"]
		t = fin
	_morceau(m, mur, a, b, t, a.distance_to(b), 0.0, hauteur, e)


## Morceau de mur, avec le changement de couleur du soubassement.
func _morceau(m: MaillageColore, mur: Dictionary, a: Vector2, b: Vector2, t0: float, t1: float,
		bas: float, haut: float, e: float) -> void:
	if t1 - t0 < 0.001 or haut - bas < 0.001:
		return
	var limite := 0.0
	if mur["bas"] != null:
		limite = clampf(mur["bas"]["hauteur"], bas, haut)
		if limite > bas:
			_bloc(m, a, b, t0, t1, bas, limite, e, Color(mur["bas"]["couleur"]))
	limite = maxf(limite, bas)
	if haut > limite:
		_bloc(m, a, b, t0, t1, limite, haut, e, Color(mur["couleur"]))


func _bloc(m: MaillageColore, a: Vector2, b: Vector2, t0: float, t1: float, bas: float, haut: float,
		e: float, couleur: Color) -> void:
	var u := (b - a).normalized()
	var n := Vector2(u.y, -u.x) * e / 2.0
	m.prisme(PackedVector2Array([a + u * t0 + n, a + u * t1 + n, a + u * t1 - n, a + u * t0 - n]),
			bas, haut, couleur, true)      # solide même en haut : la caméra ne doit pas passer au-dessus des portes


func _ouverture(m: MaillageColore, o: Dictionary, a: Vector2, b: Vector2, t0: float, t1: float,
		e: float) -> void:
	var couleur := Color(o["couleur"])
	var bas: float = o["bas"]
	var haut: float = o["haut"]
	var fond := e - 2.0 * RETRAIT_PORTE
	var milieu := (t0 + t1) / 2.0
	match o["type"]:
		"porte_garage":
			_bloc(m, a, b, t0, t1, bas, haut, fond, couleur)
			_bloc(m, a, b, milieu - 0.01, milieu + 0.01, bas, haut, fond + 0.02, couleur.lightened(0.12))
		"porte_garage_grille":
			var h_grille := haut - 0.42
			_bloc(m, a, b, t0, t1, bas, h_grille, fond, couleur)
			_bloc(m, a, b, t0, t1, h_grille, haut, fond - 0.02, TEINTE_VITRE)
			for k in 5:
				var t := lerpf(t0, t1 - 0.05, k / 4.0)
				_bloc(m, a, b, t, t + 0.05, h_grille, haut, fond, Color(0.55, 0.36, 0.22))
			for h: float in [h_grille, haut - 0.05]:
				_bloc(m, a, b, t0, t1, h, h + 0.05, fond + 0.01, Color(0.55, 0.36, 0.22))
			for k in 24:          # barreaux
				var t := lerpf(t0 + 0.05, t1 - 0.05, k / 23.0)
				_bloc(m, a, b, t - 0.008, t + 0.008, h_grille, haut, fond + 0.03, couleur)
			_bloc(m, a, b, milieu - 0.02, milieu + 0.02, bas, haut, fond + 0.04, couleur.lightened(0.08))
		"porte", "volet":
			_bloc(m, a, b, t0, t1, bas, haut, fond, couleur)
			var demi := (t1 - t0) / 2.0
			for i in 2:           # panneaux en relief
				for j in 3:
					var g := t0 + 0.08 + i * (demi - 0.03)
					var h0 := bas + 0.12 + j * (haut - bas - 0.1) / 3.0
					_bloc(m, a, b, g - 0.02, g + demi - 0.11, h0 - 0.02, h0 + (haut - bas) / 3.0 - 0.12,
							fond + 0.01, couleur.darkened(0.45))      # rainure sombre autour du panneau
					_bloc(m, a, b, g, g + demi - 0.13, h0, h0 + (haut - bas) / 3.0 - 0.14, fond + 0.03,
							couleur.lightened(0.06))
		_:
			_bloc(m, a, b, t0, t1, bas, haut, fond, couleur)
			if t1 - t0 > 0.3:
				_bloc(m, a, b, t0 + 0.07, t1 - 0.07, bas + 0.07, haut - 0.07, fond + 0.02,
						TEINTE_VITRE.darkened(0.45))


func _toit(m: MaillageColore, t: Dictionary) -> void:
	var p: Array[Vector3] = []
	for q: Array in t["points"]:
		p.append(MaillageColore.vers_godot(q[0], q[1], q[2]))
	var normale := (p[1] - p[0]).cross(p[2] - p[0]).normalized()
	if normale.y < 0.0:
		normale = -normale
	m.quadrilatere(p[0], p[1], p[2], p[3], normale, Color(t["couleur"]))


## Barrière invisible, pour les endroits jamais filmés.
func _limite(l: Dictionary) -> CollisionShape3D:
	var a := MaillageColore.vers_godot(l["a"][0], l["a"][1], 2.0)
	var b := MaillageColore.vers_godot(l["b"][0], l["b"][1], 2.0)
	var boite := BoxShape3D.new()
	boite.size = Vector3(0.2, 4.0, a.distance_to(b))
	var forme := CollisionShape3D.new()
	forme.shape = boite
	forme.transform = Transform3D(Basis.looking_at(b - a), (a + b) / 2.0)
	return forme


## Tache transparente posée à 1 cm devant le mur, des deux côtés possibles : seul le côté cour se voit.
func _coulure(c: Dictionary) -> void:
	var a := Vector2(c["a"][0], c["a"][1])
	var b := Vector2(c["b"][0], c["b"][1])
	var u := (b - a).normalized()
	var dehors := Vector2(u.y, -u.x)
	var largeur: float = c["largeur"]
	var bas: float = c["bas"]
	var haut: float = c["haut"]
	var p := a + u * (float(c["debut"]) + largeur / 2.0) + dehors * (EPAISSEUR_MUR / 2.0 + 0.01)
	var plan := QuadMesh.new()
	plan.size = Vector2(largeur, haut - bas)
	var dessin := _transparent(plan, c["texture"])
	dessin.transform = Transform3D(Basis.looking_at(-MaillageColore.vers_godot(dehors.x, dehors.y, 0.0)),
			MaillageColore.vers_godot(p.x, p.y, (bas + haut) / 2.0))
	add_child(dessin)


## Tache au sol (sable, béton cassé) : l'image est étirée entre 4 coins, 1 cm au-dessus du sol.
func _tache(t: Dictionary) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var coins := _contour(t["contour"])          # nord-ouest, nord-est, sud-est, sud-ouest
	var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(Vector3.UP)
		st.set_uv(uv[i])
		st.add_vertex(MaillageColore.vers_godot(coins[i].x, coins[i].y, 0.024))
	add_child(_transparent(st.commit(), t["texture"]))
	if TERRE.has(t["texture"]):
		var contour := PackedVector2Array()
		for p: Vector2 in coins:
			contour.append(Vector2(p.x, -p.y))
		zones_de_terre.append({"contour": contour, "force": TERRE[t["texture"]]})


func _transparent(forme: Mesh, texture: String) -> MeshInstance3D:
	var matiere := StandardMaterial3D.new()
	matiere.albedo_texture = load("%s/%s.png" % [TEXTURES, texture])
	matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	matiere.roughness = 1.0
	matiere.cull_mode = BaseMaterial3D.CULL_DISABLED
	var dessin := MeshInstance3D.new()
	dessin.mesh = forme
	dessin.material_override = matiere
	dessin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return dessin


func _boule(b: Dictionary) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = b["rayon"]
	sphere.height = 2.0 * sphere.radius
	sphere.radial_segments = 16
	sphere.rings = 8
	var mi := MeshInstance3D.new()
	mi.mesh = sphere
	mi.material_override = Materiaux.uni(Color(b["couleur"]))
	mi.position = MaillageColore.vers_godot(b["centre"][0], b["centre"][1], b["centre"][2])
	add_child(mi)
