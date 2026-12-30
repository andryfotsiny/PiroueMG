class_name ModeleBlender
## Pose un modèle créé par outils/blender/ (une façade, par exemple) et lui donne les matières du jeu.
## Le modèle est déjà à sa place dans la cour. Il n'arrête pas la moto : ce sont les murs de lieu.json qui le font.

const DOSSIER := "res://monde/decor/lieu"
## nom -> [mètres couverts par la texture, rugosité, force du relief]
const TEXTUREES := {
	"beton": [4.0, 0.95, 1.0],
	"peinture": [3.0, 0.85, 1.0],
	"carreaux_clairs": [1.4, 0.45, 0.8],
	"carreaux_blancs": [1.4, 0.45, 0.8],
	"carreaux_bleus": [1.4, 0.45, 0.8],
	"carreaux_rouges": [1.4, 0.45, 0.8],
	"claustra": [0.517, 0.9, 1.0],
	"porte_ecaillee": [1.0, 0.8, 1.0],
	"bois": [1.0, 0.7, 0.8],
	"bois_ecaille": [1.0, 0.8, 1.0],
}
const OMBRE_AU_SOLEIL := 0.55       # les joints restent sombres même en plein soleil (réglé à l'œil)


static func poser(nom: String) -> Node3D:
	var modele := (load("%s/%s.glb" % [DOSSIER, nom]) as PackedScene).instantiate() as Node3D
	var ombre := load("%s/textures/%s_ombre.png" % [DOSSIER, nom]) as Texture2D
	for piece: MeshInstance3D in modele.find_children("*", "MeshInstance3D", true, false):
		for i in piece.mesh.get_surface_count():
			piece.set_surface_override_material(i, _matiere(piece.mesh.surface_get_material(i).resource_name, ombre))
	return modele


static func _matiere(nom: String, ombre: Texture2D) -> StandardMaterial3D:
	var m: StandardMaterial3D
	if TEXTUREES.has(nom):
		var r: Array = TEXTUREES[nom]
		m = Materiaux.texture(DOSSIER + "/textures", nom, r[0], r[1], r[2])
	else:
		m = Materiaux.sommets(0.8)
	m.vertex_color_is_srgb = false           # Blender donne des couleurs déjà converties
	m.ao_enabled = nom != "uni"                      # creux sombres calculés une fois dans Blender : presque gratuits
	m.ao_texture = ombre
	m.ao_on_uv2 = true
	m.ao_light_affect = OMBRE_AU_SOLEIL
	if nom == "verre":
		m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
		m.roughness = 0.15
	return m
