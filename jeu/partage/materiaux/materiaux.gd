class_name Materiaux
## Fabrique de matières simples, partagée par tout le jeu.
## Murs et sols sont mats : sans le calcul du reflet des lampes, le téléphone garde ses images par seconde.


static func uni(couleur: Color, deux_faces := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = couleur
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if deux_faces:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Matière avec texture et relief. La couleur des sommets teinte la texture. `taille` = mètres couverts.
static func texture(dossier: String, nom: String, taille: float, rugosite: float, relief: float) -> StandardMaterial3D:
	var m := sommets(rugosite)
	m.albedo_texture = load("%s/%s.png" % [dossier, nom])
	m.normal_enabled = true
	m.normal_texture = load("%s/%s_relief.png" % [dossier, nom])
	m.normal_scale = relief
	m.uv1_scale = Vector3.ONE / taille
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


## Couleurs données par les sommets du maillage, sans texture.
static func sommets(rugosite: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = rugosite
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
