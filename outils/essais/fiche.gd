extends SceneTree
## La fiche de la moto : chaque pièce existe dans le fichier 3D, elle tient à sa place, et les cotes collent aux dessins.
var bon := 0
func ok(t: String, c: bool) -> void:
	bon += int(c)
	print(("OK    " if c else "ECHEC ") + t)
func _initialize() -> void:
	var f: FicheMoto = MotoChoisie.fiche
	var m: Node3D = f.modele.instantiate()
	root.add_child(m)
	await process_frame
	var absentes := []
	var loin := []
	var vus := {}
	var decales := []
	for p in f.pieces:
		if vus.has(p.chemin): absentes.append("double " + p.chemin)
		vus[p.chemin] = true
		var n := m.get_node_or_null(p.chemin) as MeshInstance3D
		if n == null:
			absentes.append(p.chemin)
			continue
		var place := m.global_transform.affine_inverse() * n.global_transform
		var boite := place * n.mesh.get_aabb()
		if not boite.grow(0.03).has_point(p.attache): loin.append(p.chemin)
		if not "/" in p.chemin and place.origin.length() > 0.01 and place.origin.distance_to(p.attache) > 0.002: decales.append(p.chemin)
	ok("toutes les pièces sont dans le fichier 3D %s" % [absentes], absentes.is_empty())
	ok("chaque point d'attache est sur sa pièce %s" % [loin], loin.is_empty())
	ok("l'origine 3D est au point d'attache %s" % [decales], decales.is_empty())
	var oubliees := []
	for n: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if not vus.has(str(m.get_path_to(n))) and not String(n.name).begins_with("Lot"): oubliees.append(str(m.get_path_to(n)))
	ok("aucune pièce du dessin oubliée %s" % [oubliees], oubliees.is_empty())
	ok("empattement : fiche et conduite pareils", absf(f.z_arriere - f.z_avant - f.route.empattement) < 0.001)
	var av := (m.get_node("Direction/RoueAvant") as Node3D).global_position
	var ar := (m.get_node("GroupeMoteur/RoueArriere") as Node3D).global_position
	ok("les roues du dessin sont là où la fiche le dit", absf(av.z - f.z_avant) < 0.002 and absf(ar.z - f.z_arriere) < 0.002 and absf(av.y - f.rayon_avant) < 0.003 and absf(ar.y - f.rayon_arriere) < 0.003)
	var tout := AABB()
	for n: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		var b := n.global_transform * n.mesh.get_aabb()
		tout = b if tout.size == Vector3.ZERO else tout.merge(b)
	print("      dessin : %.3f x %.3f x %.3f m ; manuel : %s" % [tout.size.x, tout.size.y, tout.size.z, f.cotes])
	ok("longueur et largeur à 3 pour cent près du manuel", absf(tout.size.z / f.cotes.z - 1.0) < 0.03 and absf(tout.size.x / f.cotes.x - 1.0) < 0.03)
	var t: MeshInstance3D = m.get_node("Direction/RetroviseurDroit")
	var coque := (t.global_transform * t.mesh.get_aabb()).grow(0.01)
	var choc := AABB(f.retro - Vector3(0, 0, f.decalage()) - f.demi_retro, f.demi_retro * 2.0)
	ok("le rétroviseur des chocs est dans celui du dessin", coque.encloses(choc))
	var faux := []
	var sommes := {}
	for p in f.pieces:
		for l: String in ([p.lot, f.lot_entier] if p.lot in f.parts_entier else [p.lot]):
			if l != "": sommes[l] = sommes.get(l, 0) + _triangles(m.get_node(p.chemin))
	for l: String in sommes:
		if sommes[l] != _triangles(m.get_node(l)): faux.append("%s %d / %d" % [l, sommes[l], _triangles(m.get_node(l))])
	ok("les gros morceaux contiennent leurs pièces %s" % [faux], faux.is_empty() and sommes.size() == 6)
	ok("courbe du moteur complète", f.route.courbe_tours.size() == f.route.courbe_parts.size() and f.boucles.size() == f.tours_boucles.size())
	var code := []
	_chercher("res://", code)
	ok("le code ne nomme plus la moto %s" % [code], code.is_empty())
	print("%d bons" % bon)
	quit()
func _triangles(d: MeshInstance3D) -> int:
	var n := 0
	for i in d.mesh.get_surface_count(): n += (d.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return n
func _chercher(d: String, trouves: Array) -> void:
	for s in DirAccess.get_directories_at(d): _chercher(d.path_join(s), trouves)
	for nom in DirAccess.get_files_at(d):
		if nom.ends_with(".gd") and nom != "moto_choisie.gd":
			for l in FileAccess.get_file_as_string(d.path_join(nom)).split("\n"):
				if not l.strip_edges().begins_with("#") and l.split("#")[0].to_lower().contains("g6"): trouves.append(nom)
