class_name Rayures
extends Node
## Les rayures du scooter : des bandes fines, collées sur les pièces là où elles touchent le sol ou un mur.
## On lance un rayon du sol vers le scooter : seules les pièces presque à ras sont rayées. Un dessin par pièce rayée, rien à recalculer ensuite.

const AU_PLUS := 48                      # traces pour toute la balade
const PRES := 0.11                       # m entre le sol et la pièce : au-delà, elle ne touche pas (estimé, les formes des chocs sont simples)
const LONGUEURS := Vector2(0.07, 0.24)   # m (estimé)
const LARGEURS := Vector2(0.018, 0.045)
const PAS := 7                           # points le long d'une trace
const ECART := 0.0016                    # m au-dessus de la peinture
const MARCHE := 0.015                    # m : une marche plus haute que ça entre deux points coupe la trace…
const PENTE := 1.6                       # …en plus de la pente normale d'une pièce inclinée, comme le nez (m par m)
const COULEUR := Color(0.66, 0.64, 0.61) # le plastique clair sous la peinture (estimé)
const RECUL := 0.6                       # m : d'où part le rayon

static var _matiere: StandardMaterial3D

var nombre := 0
var _pieces: Array[MeshInstance3D] = []
var _boites := {}                        # pièce -> la boîte autour d'elle
var _dessins := {}                       # pièce -> [MeshInstance3D, sommets, normales, images, couleurs, triangles]


func installer(pieces: Array[MeshInstance3D]) -> void:
	_pieces = pieces
	for p in pieces:
		_boites[p] = p.mesh.get_aabb()
		p.mesh.generate_triangle_mesh()      # gardé par le modèle : préparé une seule fois, au chargement


## lieu : un point du sol ou du mur. vers : de l'obstacle vers le scooter. glisse : sens du mouvement. force : 0 .. 1. pres : m.
func rayer(lieu: Vector3, vers: Vector3, glisse: Vector3, force: float, pres := PRES) -> bool:
	if nombre >= AU_PLUS:
		return false
	glisse = glisse.slide(vers)
	if glisse.length() < 0.01:
		glisse = vers.cross(Vector3(0.3, 0.2, 1.0))
	glisse = glisse.normalized()
	var piece: MeshInstance3D = null
	var loin := pres
	for p in _pieces:
		if p.is_visible_in_tree() and _boites[p].grow(pres).has_point(p.global_transform.affine_inverse() * lieu):      # les autres sont trop loin
			var touche := _toucher(p, lieu, vers)
			if not touche.is_empty() and absf(touche["loin"]) < loin:
				loin = absf(touche["loin"])
				piece = p
	if piece == null:
		return false
	return _coller(piece, lieu, vers, glisse, force)


## La surface de la pièce en face de ce point, dans le repère de la pièce. loin : m depuis l'obstacle.
func _toucher(piece: MeshInstance3D, lieu: Vector3, vers: Vector3) -> Dictionary:
	var repere := piece.global_transform.affine_inverse()
	var sens := (repere.basis * vers).normalized()
	var t := piece.mesh.generate_triangle_mesh().intersect_ray(repere * (lieu - vers * RECUL), sens)
	if t.is_empty():
		return {}
	var n: Vector3 = t["normal"]
	if n.dot(sens) > 0.0:
		n = -n
	return {"place": t["position"], "normale": n, "loin": (piece.global_transform * (t["position"] as Vector3) - lieu).dot(vers)}


func _coller(piece: MeshInstance3D, lieu: Vector3, vers: Vector3, glisse: Vector3, force: float) -> bool:
	var long := lerpf(LONGUEURS.x, LONGUEURS.y, force) * randf_range(0.7, 1.3)
	var large := randf_range(LARGEURS.x, LARGEURS.y)
	var travers := glisse.cross(vers).normalized()
	var rangs: Array = []
	var avant := INF
	for i in PAS:
		var t := float(i) / (PAS - 1)
		var bords: Array = []
		for cote: float in [-0.5, 0.5]:
			var ici := _toucher(piece, lieu + glisse * (t - 0.5) * long + travers * cote * large, vers)
			if not ici.is_empty():
				bords.append(ici)
		if bords.size() < 2 or absf(bords[0]["loin"] - bords[1]["loin"]) > MARCHE + PENTE * large \
				or (rangs.size() > 0 and absf(bords[0]["loin"] - avant) > MARCHE + PENTE * long / (PAS - 1)):
			if rangs.size() >= 3:
				break
			rangs.clear()
			continue
		avant = bords[0]["loin"]
		rangs.append(bords)
	if rangs.size() < 3:
		return false
	var d: Array = _dessin_de(piece)
	var debut: int = d[1].size()
	var bande := randf() * 0.5                               # un autre morceau de l'image à chaque fois
	for i in rangs.size():
		var t := float(i) / (rangs.size() - 1)
		for k in 2:
			var ici: Dictionary = rangs[i][k]
			d[1].append((ici["place"] as Vector3) + (ici["normale"] as Vector3) * ECART)
			d[2].append(ici["normale"])
			d[3].append(Vector2(bande + t * 0.5, k))
			d[4].append(Color(COULEUR, sin(t * PI) ** 0.5 * lerpf(0.65, 1.0, force)))
		if i > 0:
			var q := debut + i * 2
			d[5].append_array(PackedInt32Array([q - 2, q - 1, q, q, q - 1, q + 1]))
	(d[0] as MeshInstance3D).mesh = _modele(d)
	nombre += 1
	return true


static func _modele(d: Array) -> ArrayMesh:
	var tout := []
	tout.resize(Mesh.ARRAY_MAX)
	tout[Mesh.ARRAY_VERTEX] = d[1]
	tout[Mesh.ARRAY_NORMAL] = d[2]
	tout[Mesh.ARRAY_TEX_UV] = d[3]
	tout[Mesh.ARRAY_COLOR] = d[4]
	tout[Mesh.ARRAY_INDEX] = d[5]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tout)
	return mesh


## Un triangle fait comme une vraie trace, pour préparer la matière au chargement.
static func modele_vide() -> ArrayMesh:
	return _modele([null, PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP]), PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK]),
			PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN]), PackedColorArray([COULEUR, COULEUR, COULEUR]), PackedInt32Array([0, 1, 2])])


## Scooter réparé : plus une trace.
func effacer() -> void:
	for d: Array in _dessins.values():
		(d[0] as MeshInstance3D).queue_free()
	_dessins.clear()
	nombre = 0


func _dessin_de(piece: MeshInstance3D) -> Array:
	if not _dessins.has(piece):
		var dessin := MeshInstance3D.new()
		dessin.material_override = matiere()
		dessin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dessin.layers = RefletsCour.SCOOTER
		piece.add_child(dessin)
		_dessins[piece] = [dessin, PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
	return _dessins[piece]


## Traits fins et irréguliers, tous dans le même sens. Dessinée par calcul, pas une photo.
static func matiere() -> StandardMaterial3D:
	if _matiere != null:
		return _matiere
	var hasard := RandomNumberGenerator.new()
	hasard.seed = 7
	var image := Image.create(256, 32, true, Image.FORMAT_RGBA8)
	image.fill(Color(1, 1, 1, 0))
	for trait_ in 70:
		var y := clampi(roundi(hasard.randfn(15.5, 6.0)), 1, 30)
		var x := hasard.randi_range(0, 255)
		var force := hasard.randf_range(0.35, 1.0)
		for k in hasard.randi_range(20, 150):
			var ou := Vector2i((x + k) % 256, y)
			image.set_pixelv(ou, Color(1, 1, 1, maxf(image.get_pixelv(ou).a, force)))
	image.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(image)
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	_matiere = m
	return m
