class_name Paysage3D
extends Node3D
## Le paysage de la piste d'essai. Inventé pour le jeu, avec l'ambiance d'une photo de route : ce n'est pas un vrai lieu.
##
## Peu de modèles, répétés avec d'autres tailles et d'autres directions (MultiMesh : un seul dessin pour des centaines).
## Le bord de la route est coupé en morceaux : Godot ne dessine pas ceux qui sont derrière la moto ou trop loin.

const DOSSIER := "res://monde/piste"
const AVANT := 40.0                              # m de paysage derrière le départ
const FOND := 720.0                              # m : fin du paysage détaillé, après le mur
# Herbe
const HERBE := "herbe"                           # groupe : tous les morceaux d'herbe, ici et sur la RN7
const MORCEAU_HERBE := 30.0                      # m
const TOUFFES := 850                             # par morceau et par côté
const HERBE_LARGE := 26.0                        # m, à partir du bas-côté
const HERBE_VISIBLE := 90.0                      # m, jusqu'au milieu du morceau
const PAILLE: Array[Color] = [Color("d9bd6c"), Color("cfae5c"), Color("c2a052"), Color("b59a58"), Color("a39a55")]
# Plantes : dans l'ordre de l'image arbres_loin.png
const PLANTES: Array[String] = ["eucalyptus", "jeune", "touffu", "buisson"]
const CADRES: Array[float] = [12.0, 7.5, 6.5, 3.6]          # m montrés par une case de l'image
const MILIEUX: Array[float] = [7.5, 3.8, 3.6, 0.5]
const RAYONS: Array[float] = [4.0, 2.8, 2.4, 1.1]             # m, du milieu au bord des feuilles
const VOLUME := 0.45                             # part de lumière en moins au cœur d'un arbre, estimée
const MORCEAU_ARBRES := 80.0                     # m
const ARBRES_EN_3D := 105.0                      # m, jusqu'au milieu du morceau : plus loin, une image plate
const PRES := 60.0                               # m de chaque côté : les plantes que l'on voit en vrai
const LOIN := 520.0                              # m de chaque côté : toujours des images plates
const TEINTES: Array[Color] = [Color("ffffff"), Color("f2ead0"), Color("e3ecd0"), Color("d8d2b0")]
# Village, à droite
const NOMBRE_MAISONS := 26
const VILLAGE := Rect2(34.0, 170.0, 150.0, 330.0)            # x, puis m après le départ ; largeur, longueur
const LOIN_DU_VILLAGE := 6.0
const COULEURS_MAISONS: Array[Color] = [Color("ffffff"), Color("f0dccb"), Color("e2c4b4"), Color("fbe9d2")]

const FEUILLES_EN_DERNIER := 1                   # ordre de dessin : la découpe des feuilles gêne la puce pour tout ce qui vient après

static var _modeles: Dictionary[String, Mesh] = {}

var _maisons: Array[Vector2] = []                # places déjà prises (x, z)
var _hasard := RandomNumberGenerator.new()


## « bord » : m entre le milieu de la route et la fin du bas-côté.
func construire(bord: float) -> void:
	_hasard.seed = 2026
	eclairer(Vector3.UP, 0.0)                    # la RN7 a pu régler ces feuilles pour son soleil
	_herbe(bord)
	_village()
	_plantes(bord)
	_horizon()


## Les modèles de Blender, avec les matières du jeu. Lus une seule fois.
static func modeles() -> Dictionary[String, Mesh]:
	if _modeles.is_empty():
		var scene := (load(DOSSIER + "/paysage.glb") as PackedScene).instantiate()
		for piece: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			var m := piece.mesh
			for i in m.get_surface_count():
				m.surface_set_material(i, _matiere(m.surface_get_material(i).resource_name, String(piece.name)))
			_modeles[String(piece.name)] = m
		scene.free()
	return _modeles


## Lumière à travers les feuilles de tous les arbres. « force » 0 : comme avant.
static func eclairer(vers_soleil: Vector3, force: float) -> void:
	for nom in PLANTES:
		var m := modeles()[nom]
		for i in m.get_surface_count():
			if m.surface_get_material(i) is ShaderMaterial:
				regler_contre_jour(m.surface_get_material(i) as ShaderMaterial, vers_soleil, force)


static func regler_contre_jour(m: ShaderMaterial, vers_soleil: Vector3, force: float) -> void:
	m.set_shader_parameter("vers_soleil", vers_soleil)
	m.set_shader_parameter("contre_jour", force)
	m.set_shader_parameter("volume", VOLUME if force > 0.0 else 0.0)


static func _matiere(nom: String, modele: String) -> Material:
	if nom == "feuilles":
		var f := ShaderMaterial.new()
		f.shader = load(DOSSIER + "/feuillage.gdshader")
		f.set_shader_parameter("feuilles", load(DOSSIER + "/textures/feuilles.png"))
		f.set_shader_parameter("milieu", MILIEUX[PLANTES.find(modele)])
		f.set_shader_parameter("rayon", RAYONS[PLANTES.find(modele)])
		f.render_priority = FEUILLES_EN_DERNIER
		return f
	var m := Materiaux.sommets(0.9)
	m.vertex_color_is_srgb = false               # Blender donne des couleurs déjà converties
	m.cull_mode = BaseMaterial3D.CULL_BACK
	if nom != "uni":
		m.albedo_texture = load("%s/textures/%s.png" % [DOSSIER, nom])
	if modele in ["montagne", "collines"]:
		m.disable_fog = true                     # leurs couleurs sont déjà celles du lointain
	return m



static func matiere_du_sol() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(DOSSIER + "/sol.gdshader")
	m.set_shader_parameter("terre", load(DOSSIER + "/textures/terre.png"))
	m.set_shader_parameter("bord", Piste3D.SOL)
	m.set_shader_parameter("clair", Color("c9ae66"))
	m.set_shader_parameter("fonce", Color("a58a55"))
	return m


func _herbe(bord: float) -> void:
	var brins := touffe()
	var z := AVANT
	while z > -FOND:
		for cote: float in [-1.0, 1.0]:
			var lieux: Array[Transform3D] = []
			var couleurs: Array[Color] = []
			for i in TOUFFES:
				var loin := HERBE_LARGE * pow(_hasard.randf(), 1.5)          # plus serrée près de la route
				var x := cote * (bord - 0.7 + loin)
				var taille := _hasard.randf_range(0.45, 1.05) * lerpf(0.75, 1.15, minf(loin / 5.0, 1.0))
				var base := Basis(Vector3.UP, _hasard.randf() * TAU).scaled(Vector3(taille, taille * _hasard.randf_range(0.8, 1.3), taille))
				lieux.append(Transform3D(base, Vector3(x, 0.0, -MORCEAU_HERBE * (_hasard.randf() - 0.5))))
				couleurs.append(PAILLE[_hasard.randi() % PAILLE.size()])
			var morceau := repeter(brins, lieux, couleurs)
			morceau.position.z = z - MORCEAU_HERBE / 2.0
			morceau.visibility_range_end = HERBE_VISIBLE
			add_child(morceau)
			suivre_les_reglages(morceau)
		z -= MORCEAU_HERBE


## Le joueur choisit combien de touffes sont dessinées. Elles sont placées au hasard : en cacher une partie éclaircit partout.
static func suivre_les_reglages(morceau: MultiMeshInstance3D) -> void:
	morceau.add_to_group(HERBE)
	var part := ReglagesJoueur.actuels().part_herbe()
	morceau.visible = part > 0.0
	morceau.multimesh.visible_instance_count = ceili(morceau.multimesh.instance_count * part)


## Douze brins qui s'ouvrent vers le dehors. UV.y : 0 au pied, 1 au bout.
static func touffe() -> ArrayMesh:
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 12
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var a := TAU * i / 12.0 + hasard.randf_range(-0.3, 0.3)
		var dehors := Vector3(cos(a), 0, sin(a))
		var cote := Vector3(-dehors.z, 0, dehors.x) * 0.019
		var pied := dehors * hasard.randf_range(0.03, 0.2)
		var bout := pied + dehors * hasard.randf_range(0.06, 0.22) + Vector3.UP * hasard.randf_range(0.28, 0.55)
		for p: Array in [[pied - cote, 0.0], [bout, 1.0], [pied + cote, 0.0]]:
			st.set_uv(Vector2(0.0, p[1]))
			st.set_normal(Vector3.UP)
			st.add_vertex(p[0])
	var m := st.commit()
	var matiere := ShaderMaterial.new()
	matiere.shader = load(DOSSIER + "/herbe.gdshader")
	m.surface_set_material(0, matiere)
	return m


## Le même modèle à beaucoup d'endroits, en un seul dessin. Jamais d'ombre portée.
static func repeter(modele: Mesh, lieux: Array[Transform3D], couleurs: Array[Color] = []) -> MultiMeshInstance3D:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = not couleurs.is_empty()
	m.mesh = modele
	m.instance_count = lieux.size()
	for i in lieux.size():
		m.set_instance_transform(i, lieux[i])
		if m.use_colors:
			m.set_instance_color(i, couleurs[i].srgb_to_linear())
	var dessin := MultiMeshInstance3D.new()
	dessin.multimesh = m
	dessin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return dessin


## Un village au hasard, assez serré. Les maisons arrêtent la moto.
func _village() -> void:
	var lieux: Array[Array] = [[] as Array[Transform3D], [] as Array[Transform3D]]
	var couleurs: Array[Array] = [[] as Array[Color], [] as Array[Color]]
	var corps := StaticBody3D.new()
	add_child(corps)
	var essais := 0
	while _maisons.size() < NOMBRE_MAISONS and essais < 2000:
		essais += 1
		var p := Vector2(VILLAGE.position.x + VILLAGE.size.x * pow(_hasard.randf(), 1.4), -VILLAGE.position.y - VILLAGE.size.y * _hasard.randf())
		if _maisons.any(func(q: Vector2) -> bool: return q.distance_to(p) < 13.0):
			continue
		_maisons.append(p)
		var sorte := 0 if _hasard.randf() < 0.55 else 1
		var taille := _hasard.randf_range(0.85, 1.15)
		var base := Basis(Vector3.UP, _hasard.randf_range(-0.35, 0.35) + (PI / 2.0 if _hasard.randf() < 0.4 else 0.0)).scaled(Vector3.ONE * taille)
		var lieu := Transform3D(base, Vector3(p.x, 0.0, p.y))
		lieux[sorte].append(lieu)
		couleurs[sorte].append(COULEURS_MAISONS[_hasard.randi() % COULEURS_MAISONS.size()])
		var forme := CollisionShape3D.new()
		var boite := BoxShape3D.new()
		boite.size = (Vector3(6.5, 4.4, 4.5) if sorte == 0 else Vector3(5.5, 3.0, 4.0)) * taille
		forme.shape = boite
		forme.transform = Transform3D(base.orthonormalized(), Vector3(p.x, boite.size.y / 2.0, p.y))
		corps.add_child(forme)
	for i in 2:
		add_child(repeter(modeles()[["maison_toit", "maison_plate"][i]], lieux[i], couleurs[i]))


## Près de la route : de vrais modèles, puis une image plate quand on s'éloigne. Plus loin : seulement des images.
func _plantes(bord: float) -> void:
	var ombres: Array[Transform3D] = []
	var z := AVANT
	while z > -FOND:
		var par_plante: Array[Array] = [[], [], [], []]
		for cote: float in [-1.0, 1.0]:
			for i in _hasard.randi_range(3, 5):
				var x := cote * _hasard.randf_range(bord + 6.0, PRES)
				_ajouter_plante(par_plante, _choisir_plante(0.45), x, z - MORCEAU_ARBRES * _hasard.randf())
			for i in 6:                          # buissons bas, plus près
				_ajouter_plante(par_plante, 3, cote * _hasard.randf_range(bord + 2.5, PRES), z - MORCEAU_ARBRES * _hasard.randf())
		for m: Vector2 in _maisons:              # des arbres ronds entre les maisons
			if m.y <= z and m.y > z - MORCEAU_ARBRES and m.x < PRES + 20.0:
				for i in 2:
					_ajouter_plante(par_plante, 2, m.x + _hasard.randf_range(-10, 10), m.y + _hasard.randf_range(-10, 10))
		var milieu := Vector3(0, 0, z - MORCEAU_ARBRES / 2.0)
		var plats: Array[Array] = []
		for i in PLANTES.size():
			var lieux: Array[Transform3D] = []
			for t: Transform3D in par_plante[i]:
				plats.append([i, t])
				ombres.append(Transform3D(Basis.from_scale(Vector3.ONE * t.basis.get_scale().x * CADRES[i] * 0.42), t.origin + Vector3.UP * 0.02))
				lieux.append(t.translated(-milieu))
			if lieux.is_empty():
				continue
			var vrais := repeter(modeles()[PLANTES[i]], lieux)
			vrais.position = milieu
			vrais.visibility_range_end = ARBRES_EN_3D
			add_child(vrais)
		var images := _images_plates(plats, milieu)
		images.visibility_range_begin = ARBRES_EN_3D
		add_child(images)
		z -= MORCEAU_ARBRES
	add_child(repeter(tache(), ombres))
	var lointains: Array[Array] = []
	for i in 620:
		var cote := -1.0 if _hasard.randf() < 0.5 else 1.0
		var x := cote * lerpf(PRES, LOIN, _hasard.randf())
		var zz := lerpf(AVANT, -1150.0, _hasard.randf())
		var sorte := _choisir_plante(0.25) if _hasard.randf() < 0.5 else 3
		if x > 0.0 and VILLAGE.grow(30.0).has_point(Vector2(x, -zz)):
			sorte = 2
		lointains.append([sorte, _lieu(x, zz)])
	add_child(_images_plates(lointains, Vector3.ZERO))


func _choisir_plante(part_eucalyptus: float) -> int:
	var h := _hasard.randf()
	return 0 if h < part_eucalyptus else 1 if h < part_eucalyptus + 0.35 else 2


func _lieu(x: float, z: float) -> Transform3D:
	var taille := _hasard.randf_range(0.7, 1.2)
	return Transform3D(Basis(Vector3.UP, _hasard.randf() * TAU).scaled(Vector3.ONE * taille), Vector3(x, 0.0, z))


func _ajouter_plante(par_plante: Array[Array], sorte: int, x: float, z: float) -> void:
	if _maisons.any(func(m: Vector2) -> bool: return m.distance_to(Vector2(x, z)) < LOIN_DU_VILLAGE):
		return                                   # pas d'arbre dans une maison
	if x < 0.0 or x > Piste3D.PLACE_BORNES + 2.0:
		par_plante[sorte].append(_lieu(x, z))


## Une plante lointaine : un carré avec son image. « cacher_pres » : m, voir loin.gdshader.
static func image_plate(cacher_pres := 0.0) -> QuadMesh:
	var carre := QuadMesh.new()
	carre.center_offset = Vector3(0, 0.5, 0)
	var matiere := ShaderMaterial.new()
	matiere.shader = load(DOSSIER + "/loin.gdshader")
	matiere.set_shader_parameter("planche", load(DOSSIER + "/textures/arbres_loin.png"))
	carre.material = matiere
	matiere.set_shader_parameter("cacher_pres", cacher_pres)
	matiere.render_priority = FEUILLES_EN_DERNIER
	return carre


## « plats » : [numéro de la plante, lieu]. Un seul dessin pour toutes.
func _images_plates(plats: Array[Array], milieu: Vector3) -> MultiMeshInstance3D:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = true
	m.mesh = image_plate()
	m.instance_count = plats.size()
	for i in plats.size():
		var sorte: int = plats[i][0]
		var t: Transform3D = plats[i][1]
		m.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * t.basis.get_scale().x * CADRES[sorte]), t.origin - milieu))
		m.set_instance_color(i, TEINTES[i % TEINTES.size()].srgb_to_linear())
		m.set_instance_custom_data(i, Color(sorte, 0, 0, 0))
	var dessin := MultiMeshInstance3D.new()
	dessin.multimesh = m
	dessin.position = milieu
	dessin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return dessin


## Une tache sombre sous chaque plante proche : le soleil est presque au-dessus. Bien moins cher qu'une vraie ombre.
static func tache() -> PlaneMesh:
	var degrade := Gradient.new()
	degrade.set_color(0, Color(0.10, 0.07, 0.03, 0.5))
	degrade.set_color(1, Color(0.10, 0.07, 0.03, 0.0))
	var image := GradientTexture2D.new()
	image.gradient = degrade
	image.fill = GradientTexture2D.FILL_RADIAL
	image.fill_from = Vector2(0.5, 0.5)
	image.fill_to = Vector2(0.5, 0.0)
	var matiere := Materiaux.uni(Color.WHITE)
	matiere.albedo_texture = image
	matiere.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var rond := PlaneMesh.new()
	rond.size = Vector2.ONE
	rond.material = matiere
	return rond


func _horizon() -> void:
	for nom: String in ["collines", "montagne"]:
		var dessin := MeshInstance3D.new()
		dessin.mesh = modeles()[nom]
		dessin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dessin)
