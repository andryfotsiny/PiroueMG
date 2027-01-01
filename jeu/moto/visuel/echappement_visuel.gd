class_name EchappementVisuel
extends Node3D
## L'échappement en 3D : le tuyau, le silencieux et la chicane du modèle choisi (outils/blender/creer_echappements.py).
## Au garage, l'échappement regardé flotte à côté du scooter ; le monter démonte d'abord l'ancien.

signal pose                                          # le nouvel échappement est en place

const MODELES := preload("res://moto/visuel/echappements.glb")
const PIVOT := Vector3(0, 0.30, 0.05)                # le même que dans mouvements.gd
const EXPOSE := Vector3(0.42, 0.02, 0.10)            # m : à côté du scooter, côté droit
const SORTIE := Vector3(0.45, 0.0, 0.05)             # m : par où une pièce s'en va, et arrive
const DUREE := 0.45                                  # s par mouvement

# matière -> couleur, métal, rugosité
const ASPECTS := {
	"acier": [Color("7c7e80"), 0.7, 0.45], "inox": [Color("c4c6c8"), 0.95, 0.22], "aluminium": [Color("b9bcc0"), 0.7, 0.42],
	"titane": [Color("a39c92"), 0.9, 0.3], "carbone": [Color.WHITE, 0.2, 0.3], "noir": [Color("1c1c1e"), 0.3, 0.5],
}
const BLEU := [Color("c9a45c"), Color("8a5a8c"), Color("3f62b8"), Color("6fa3d8"), Color("a9b0b8")]      # métal chauffé, du raccord au bout

var _maillages := {}                                 # nom -> dessin
var _origine := {}                                   # matières du pot d'origine, que AspectScooter règle
var _monte: Node3D
var _expose: Node3D
var _vieux: Node3D                                   # celui qui s'en va
var _id := Echappements.ORIGINE
var _id_expose := ""
var _bout := Vector3.ZERO
var _mouvement: Tween

static var _matieres := {}


func installer(groupe: Node3D) -> void:
	var ancien := groupe.get_node("Echappement") as MeshInstance3D
	ancien.visible = false
	for i in ancien.mesh.get_surface_count():
		var m := ancien.mesh.surface_get_material(i)
		_origine[m.resource_name] = m
	var modeles := MODELES.instantiate()
	for piece: MeshInstance3D in modeles.find_children("*", "MeshInstance3D", true, false):
		_maillages[String(piece.name)] = piece.mesh
	modeles.free()
	position = -PIVOT
	groupe.add_child(self)
	_monte = _assembler(_id)


## Les pièces montées sur le scooter.
func pieces() -> Array[MeshInstance3D]:
	var montees: Array[MeshInstance3D] = []
	montees.assign(_monte.find_children("*", "MeshInstance3D", true, false))
	return montees


## Met l'échappement tout de suite, sans mouvement.
func montrer(id: String) -> void:
	if _monte == null:                               # le scooter n'est pas encore construit : installer() s'en servira
		_id = id
		return
	exposer("")
	_finir()
	if id != _id:
		_monte.queue_free()
		_id = id
		_monte = _assembler(id)


## Démonte l'ancien (le silencieux, puis le tuyau), puis monte le nouveau (le tuyau, puis le silencieux).
func remplacer(id: String) -> void:
	exposer("")
	if id == _id:                                    # déjà en place, ou en train d'arriver
		return
	_finir()
	_vieux = _monte
	_id = id
	_monte = _assembler(id)
	var tuyau := _monte.get_node("Tuyau") as Node3D
	var silencieux := _monte.get_node("Silencieux") as Node3D
	for piece: Node3D in [tuyau, silencieux]:
		piece.position = SORTIE
		piece.visible = false
	_mouvement = create_tween().set_trans(Tween.TRANS_CUBIC)
	for nom: String in ["Silencieux", "Tuyau"]:
		_mouvement.tween_property(_vieux.get_node(nom), "position", SORTIE, DUREE).set_ease(Tween.EASE_IN)
		_mouvement.tween_callback((_vieux.get_node(nom) as Node3D).hide)
	_mouvement.tween_callback(_vieux.queue_free)
	for piece: Node3D in [tuyau, silencieux]:
		_mouvement.tween_callback(piece.show)
		_mouvement.tween_property(piece, "position", Vector3.ZERO, DUREE).set_ease(Tween.EASE_OUT)
	_mouvement.tween_callback(pose.emit)


## Coupe un mouvement en cours : l'ancien disparaît, le nouveau est tout de suite à sa place.
func _finir() -> void:
	if not en_mouvement():
		return
	_mouvement.kill()
	if is_instance_valid(_vieux):
		_vieux.queue_free()
	for nom: String in ["Tuyau", "Silencieux"]:
		var piece := _monte.get_node(nom) as Node3D
		piece.position = Vector3.ZERO
		piece.show()


func en_mouvement() -> bool:
	return _mouvement != null and _mouvement.is_running()


## Montre un échappement à côté du scooter, sans le monter. Vide, ou déjà monté : rien.
func exposer(id: String) -> void:
	if id == _id_expose:
		return
	if _expose != null:
		_expose.queue_free()
		_expose = null
	_id_expose = id
	if id != "":
		_expose = _assembler(id)
		_expose.position = EXPOSE


## Le bout du pot, dans le repère du monde.
func sortie() -> Vector3:
	return (_monte.get_node("Silencieux") as Node3D).global_transform * _bout


func _assembler(id: String) -> Node3D:
	var ensemble := Node3D.new()
	add_child(ensemble)
	var c := Echappements.choix(id)
	var modele: String = Echappements.modele(id)["id"]
	var bout := Vector3.ZERO
	if c.is_empty():
		_piece(ensemble, "Tuyau", "origine_tuyau", _origine)
		_piece(ensemble, "Silencieux", "origine_silencieux", _origine)
		bout = _trou("origine_silencieux")
	else:
		var noir: bool = modele == "fosa_noir"
		var titane: bool = c["matiere"] == "titane"
		var matieres := _origine.duplicate()
		matieres["tuyau"] = _matiere("noir" if noir else "bleu" if titane and modele == "tsiory_bleu" else "inox")
		matieres["embout"] = _matiere("noir" if noir else "inox")
		matieres["corps"] = _matiere("bleu" if modele == "tsiory_bleu" else "noir" if noir and c["matiere"] == "acier" else c["matiere"])
		_piece(ensemble, "Tuyau", "tuyau_%s_%s" % [c["tuyau"], c["calibre"]], matieres)
		var silencieux := _piece(ensemble, "Silencieux", modele, matieres)
		if c["chicane"] == "avec" and _maillages.has(modele + "_chicane"):
			_piece(silencieux, "Chicane", modele + "_chicane", matieres)
		bout = _trou(modele)
	if id == _id:
		_bout = bout
	return ensemble


func _piece(parent: Node3D, nom: String, maillage: String, matieres: Dictionary) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = nom
	piece.mesh = _maillages[maillage]
	piece.layers = RefletsCour.SCOOTER
	for i in piece.mesh.get_surface_count():
		piece.set_surface_override_material(i, matieres[piece.mesh.surface_get_material(i).resource_name])
	parent.add_child(piece)
	return piece


## Le trou du pot est la seule pièce noire brillante de l'échappement.
func _trou(maillage: String) -> Vector3:
	var milieu := Vector3.ZERO
	var mesh: Mesh = _maillages[maillage]
	for i in mesh.get_surface_count():
		if mesh.surface_get_material(i).resource_name == "noir_brillant":
			var points: PackedVector3Array = mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			for p: Vector3 in points:
				milieu += p / points.size()
	return milieu


static func _matiere(nom: String) -> StandardMaterial3D:
	if _matieres.has(nom):
		return _matieres[nom]
	var m := StandardMaterial3D.new()
	m.resource_name = nom
	if nom == "bleu":                                # le métal chauffé : doré, violet, bleu, puis gris
		var degrade := Gradient.new()
		degrade.colors = PackedColorArray(BLEU)
		degrade.offsets = PackedFloat32Array([0.10, 0.24, 0.42, 0.68, 0.95])
		var image := GradientTexture2D.new()
		image.gradient = degrade
		image.width = 4
		image.height = 128
		image.fill_to = Vector2(0, 1)
		m.albedo_texture = image
		m.metallic = 0.85
		m.roughness = 0.25
	else:
		var a: Array = ASPECTS[nom]
		m.albedo_color = a[0]
		m.metallic = a[1]
		m.roughness = a[2]
		if nom == "carbone":
			m.albedo_texture = _tissage()
			m.uv1_scale = Vector3(14, 14, 1)
			m.clearcoat_enabled = true
			m.clearcoat_roughness = 0.1
	_matieres[nom] = m
	return m


## Le carbone : des fils croisés, clairs et sombres.
static func _tissage() -> Texture2D:
	var image := Image.create(16, 16, true, Image.FORMAT_RGB8)
	for x in 16:
		for y in 16:
			var clair := ((x / 4 + y / 4) % 4) < 2
			image.set_pixel(x, y, Color("34363a") if clair else Color("17181a"))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
