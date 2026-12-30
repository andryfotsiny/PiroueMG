extends SceneTree
# Photographie les 4 plantes de paysage.glb : les images plates des arbres lointains (jeu/monde/piste/textures/arbres_loin.png).
# Lancer, après creer_paysage.py :  godot --path jeu -s ../outils/photographier_arbres.gd   puis réimporter le projet.
const COTE := 256
func _initialize():
	root.unfocusable = true
	var planche := Image.create_empty(COTE * 4, COTE, false, Image.FORMAT_RGBA8)
	for i in 4:
		var nom: String = Paysage3D.PLANTES[i]
		var haut: float = Paysage3D.CADRES[i]
		var vue := SubViewport.new()
		vue.size = Vector2i(COTE, COTE) * 4                  # quatre fois trop grand, puis réduit : bords doux
		vue.transparent_bg = true
		vue.own_world_3d = true
		vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vue)
		var plante := MeshInstance3D.new()
		plante.mesh = Paysage3D.modeles()[nom]
		for k in plante.mesh.get_surface_count():
			var m := plante.mesh.surface_get_material(k).duplicate() as Material
			if m is ShaderMaterial:
				m.set_shader_parameter("sans_lumiere", true)
				m.set_shader_parameter("vent", 0.0)
			else:
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			plante.set_surface_override_material(k, m)
		vue.add_child(plante)
		var camera := Camera3D.new()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = haut
		camera.position = Vector3(0, haut / 2.0, 30)
		vue.add_child(camera)
		for k in 6: await process_frame
		await RenderingServer.frame_post_draw
		var image := vue.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		image.resize(COTE, COTE, Image.INTERPOLATE_LANCZOS)
		_remplir(image)
		planche.blit_rect(image, Rect2i(0, 0, COTE, COTE), Vector2i(COTE * i, 0))
		vue.queue_free()
	planche.save_png("res://monde/piste/textures/arbres_loin.png")
	print("planche enregistrée")
	quit()
# Sous le vide, la couleur moyenne de l'arbre : pas de bord noir au loin
func _remplir(image: Image):
	var somme := Vector3.ZERO
	var n := 0.0
	for y in COTE: for x in COTE:
		var c := image.get_pixel(x, y)
		if c.a > 0.9:
			somme += Vector3(c.r, c.g, c.b)
			n += 1.0
	somme /= maxf(n, 1.0)
	for y in COTE: for x in COTE:
		var c := image.get_pixel(x, y)
		if c.a < 0.5:
			image.set_pixel(x, y, Color(somme.x, somme.y, somme.z, c.a))
