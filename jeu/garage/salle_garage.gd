class_name SalleGarage
extends Node3D
## La salle autour du scooter : sol en béton, murs peints, tapis noir et lumière qui entre par le toit.
## Volontairement simple : l'intérieur du vrai garage de Michel n'a pas été photographié. Béton et peinture : ceux de la cour.

const TEXTURES := "res://monde/decor/lieu/textures"
const DEMI := 5.6                        # m du milieu au mur : la caméra tourne sans le toucher
const HAUTEUR := 3.0
const BAS_PEINT := 1.1
const CREME := Color("8e8478")
const VERT := Color("3f6353")            # le vert de la porte du garage, plus sombre
const OUVERTURE := Vector2(2.3, 1.9)     # demi-taille du trou du toit
const DECALAGE_TROU := Vector2(-1.9, 1.3)       # le soleil est penché : le trou n'est pas juste au-dessus
const RAYON_ROULEAU := 0.09

var rouleaux: Array[MeshInstance3D] = []


func construire(ombres: bool) -> void:
	var sol := _plan(Vector2(DEMI, DEMI) * 2.0, "beton", 2.6, Color("8b8683"))
	sol.rotation.x = -PI / 2.0
	for i in 4:
		var angle := i * PI / 2.0
		var fond := Vector3(sin(angle), 0, cos(angle)) * -DEMI
		for bas: bool in [true, false]:
			var h := BAS_PEINT if bas else HAUTEUR - BAS_PEINT
			var mur := _plan(Vector2(DEMI * 2.0, h), "peinture", 2.2, VERT if bas else CREME)
			mur.rotation.y = angle
			mur.position = fond + Vector3.UP * (h / 2.0 if bas else BAS_PEINT + h / 2.0)
	_poser_tapis()
	_poser_rouleaux()
	_eclairer(ombres)


func _plan(taille: Vector2, texture: String, metres: float, couleur: Color) -> MeshInstance3D:
	var forme := QuadMesh.new()
	forme.size = taille
	var m := Materiaux.texture(TEXTURES, texture, 1.0, 0.8, 0.6)
	m.uv1_scale = Vector3(taille.x / metres, taille.y / metres, 1.0)
	m.albedo_color = couleur
	return _poser(forme, m)


func _poser(forme: Mesh, matiere: Material) -> MeshInstance3D:
	var objet := MeshInstance3D.new()
	objet.mesh = forme
	objet.material_override = matiere
	add_child(objet)
	return objet


func _poser_tapis() -> void:
	var forme := BoxMesh.new()
	forme.size = Vector3(1.5, 0.008, 2.9)
	_poser(forme, Materiaux.uni(Color("1d1b1c"))).position = Vector3(0, 0.004, 0)


## Deux rouleaux sous la roue arrière : ils la touchent juste.
func _poser_rouleaux() -> void:
	var rayon: float = MotoChoisie.fiche.rayon_arriere
	var ecart := sqrt(pow(rayon + RAYON_ROULEAU, 2) - pow(rayon + 0.01, 2))
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("9a9698")
	m.metallic = 0.6
	m.roughness = 0.5
	for cote: float in [-1.0, 1.0]:
		var forme := CylinderMesh.new()
		forme.top_radius = RAYON_ROULEAU
		forme.bottom_radius = RAYON_ROULEAU
		forme.height = 0.34
		forme.radial_segments = 14               # des facettes : on voit le rouleau tourner
		var rouleau := _poser(forme, m)
		var pose := Node3D.new()
		pose.rotation.z = PI / 2.0               # couché, en travers de la roue
		pose.position = Vector3(0, -0.01, MotoChoisie.fiche.z_arriere + MotoChoisie.fiche.decalage() + cote * ecart)
		add_child(pose)
		rouleau.reparent(pose, false)
		rouleaux.append(rouleau)


## Le soleil passe par un trou du toit et dessine une tache claire au sol. Le métal reflète un ciel gris qu'on ne voit pas.
func _eclairer(ombres: bool) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = StyleMenu.FOND
	var ciel := ProceduralSkyMaterial.new()
	ciel.sky_top_color = Color(0.85, 0.86, 0.9)
	ciel.sky_horizon_color = Color(0.45, 0.44, 0.46)
	ciel.ground_horizon_color = Color(0.2, 0.18, 0.18)
	ciel.ground_bottom_color = Color(0.08, 0.07, 0.07)
	env.sky = Sky.new()
	env.sky.sky_material = ciel
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.96, 1.0)
	env.ambient_light_energy = 0.6
	var monde := WorldEnvironment.new()
	monde.environment = env
	add_child(monde)
	var soleil := DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-52, -55, 0)
	soleil.light_color = Color(1.0, 0.96, 0.9)
	soleil.light_energy = 1.5
	soleil.shadow_enabled = ombres
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	soleil.directional_shadow_max_distance = 12.0
	add_child(soleil)
	if ombres:                                   # quatre volets invisibles autour du trou : seulement leur ombre
		var o := OUVERTURE
		for v: Array in [[Vector2(-DEMI, -DEMI * 2), Vector2(-o.x, DEMI * 2)], [Vector2(o.x, -DEMI * 2), Vector2(DEMI * 2, DEMI * 2)],
				[Vector2(-o.x, -DEMI * 2), Vector2(o.x, -o.y)], [Vector2(-o.x, o.y), Vector2(o.x, DEMI * 2)]]:
			var taille: Vector2 = v[1] - v[0]
			var milieu: Vector2 = (v[0] + v[1]) / 2.0 + DECALAGE_TROU
			var forme := BoxMesh.new()
			forme.size = Vector3(taille.x, 0.05, taille.y)
			var volet := _poser(forme, null)
			volet.position = Vector3(milieu.x, HAUTEUR, milieu.y)
			volet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
