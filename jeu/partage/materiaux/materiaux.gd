class_name Materiaux
## Fabrique de matières simples, partagée par tout le jeu.


static func uni(couleur: Color, deux_faces := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = couleur
	if deux_faces:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
