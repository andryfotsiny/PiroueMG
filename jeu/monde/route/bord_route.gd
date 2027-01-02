class_name BordRoute
extends RefCounted
## Le bord cassé de la RN7 : une bande de terre et de gravier qui mange le goudron, et des petits morceaux d'asphalte en 3D.
##
## Presque intact partout, vraiment cassé dans les zones usées (« estimé »). La marche entre la route et la terre est dessinée :
## le scooter ne la sent pas. Calculé à côté du jeu, avec le morceau de route.

const GROUPE := "bord_rn7"
const DEDANS := 0.75                     # m sur le goudron, comme dans bord_route.gdshader
const DEHORS := 0.85                     # m sur la terre
const AU_DESSUS := 0.015                 # m au-dessus du goudron dessiné
const AU_DESSUS_TERRE := 0.03
const VUE := 110.0                       # m, comme « fin » dans bord_route.gdshader
const VUE_MORCEAUX := 40.0
const PAR_METRE := 1.1                   # morceaux d'asphalte par mètre de bord très cassé
const ASPHALTE := Color("34332f")
const PIERRE := Color("a3937c")

var _route: RouteReelle
var _matiere := ShaderMaterial.new()
var _morceau: ArrayMesh
var _visible := false


func preparer(route: RouteReelle) -> void:
	_route = route
	_matiere.shader = load("res://monde/route/bord_route.gdshader")
	_matiere.set_shader_parameter("motif", load(Piste3D.TEXTURES + "/bord.png"))
	_matiere.render_priority = -2             # avant les ombres peintes
	_morceau = _creer_morceau()


func montrer(oui: bool) -> void:
	_visible = oui
	for dessin: GeometryInstance3D in (Engine.get_main_loop() as SceneTree).get_nodes_in_group(GROUPE):
		dessin.visible = oui


## Le bout de la terre n'est pas droit. Il finit un peu sous le sol, pour ne pas faire de marche.
func bout_de_terre(i: int, cote: float) -> Vector3:
	var p := _route.points[i] + _route.droites[i] * cote * (_route.largeurs[i] / 2.0 + RouteReelle.BAS_COTE * (0.8 + 0.4 * RouteReelle3D._hasard(i * 2 + int(cote))))
	p.y = _route.relief.hauteur(p) - 0.02
	return p


## Les deux côtés ne s'usent pas aux mêmes endroits.
func _force(i: int, cote: float) -> float:
	return UsureRoute.force(i * _route.pas + 1000.0 + cote * 23.0) if cote < 0.0 else UsureRoute.force(i * _route.pas + 12.0)


## Trois points en travers : sur le goudron, au bord, sur la terre.
func _coupe(i: int, cote: float) -> PackedVector3Array:
	var demi := _route.largeurs[i] / 2.0
	var travers := _route.droites[i] * cote
	var bord := _route.points[i] + travers * demi + Vector3(0, RouteReelle3D.DESSUS, 0)
	var bout := bout_de_terre(i, cote)
	var large := Vector2(bout.x - bord.x, bout.z - bord.z).length()
	return PackedVector3Array([bord - travers * DEDANS + Vector3(0, AU_DESSUS, 0), bord + Vector3(0, AU_DESSUS, 0),
			bord.lerp(bout, DEHORS / large) + Vector3(0, AU_DESSUS_TERRE, 0)])


## Renvoie la bande, et les nombres des morceaux d'asphalte (MultiMesh : 12 pour la place, 4 pour la couleur).
func calculer(i0: int, i1: int) -> Array:
	var lot := RouteReelle3D.Lot.new()
	var nombres := PackedFloat32Array()
	var r := RandomNumberGenerator.new()
	r.seed = i0 + 9001
	for i in range(i0, i1):
		if _route.sur_un_pont(i) and _route.sur_un_pont(i + 1):
			continue                                   # pas de terre sur les ponts
		for cote: float in [-1.0, 1.0]:
			var a := _coupe(i, cote)
			var b := _coupe(i + 1, cote)
			var s := i * _route.pas + (0.0 if cote > 0.0 else 1003.3)      # l'autre côté montre un autre endroit de l'image
			var ua := Color(_force(i, cote), 0, 0)
			var ub := Color(_force(i + 1, cote), 0, 0)
			for k in 2:
				var x0 := -DEDANS if k == 0 else 0.0
				var x1 := 0.0 if k == 0 else DEHORS
				if cote > 0.0:
					lot.quad(a[k], b[k], b[k + 1], a[k + 1], ua, ua, x0, x1, s, s + _route.pas)
				else:
					lot.quad(a[k + 1], b[k + 1], b[k], a[k], ua, ua, x1, x0, s, s + _route.pas)
				var n := lot.couleurs.size()
				lot.couleurs[n - 3] = ub                   # quad donne une couleur par côté ; ici, une par bout
				lot.couleurs[n - 2] = ub
			for m in int(r.randf() + ua.r * PAR_METRE * _route.pas):
				_ajouter_morceau(nombres, r, a, b)
	return [lot, nombres]


func _ajouter_morceau(nombres: PackedFloat32Array, r: RandomNumberGenerator, a: PackedVector3Array, b: PackedVector3Array) -> void:
	var t := r.randf()
	var x := r.randfn(0.05, 0.22)                      # m depuis le bord : surtout juste à côté de la cassure
	var p: Vector3
	if x < 0.0:
		p = a[1].lerp(b[1], t).lerp(a[0].lerp(b[0], t), minf(-x / DEDANS, 1.0))
	else:
		p = a[1].lerp(b[1], t).lerp(a[2].lerp(b[2], t), minf(x / DEHORS, 1.0))
	var taille := lerpf(0.025, 0.085, pow(r.randf(), 2.5))
	var base := Basis.from_euler(Vector3(r.randf_range(-0.3, 0.3), r.randf() * TAU, r.randf_range(-0.3, 0.3))).scaled_local(Vector3(taille * r.randf_range(0.9, 1.6), taille * 0.7, taille))
	p.y += taille * 0.15 - AU_DESSUS
	var c := (ASPHALTE if r.randf() < 0.7 else PIERRE).srgb_to_linear() * r.randf_range(0.7, 1.3)
	nombres.append_array([base.x.x, base.y.x, base.z.x, p.x, base.x.y, base.y.y, base.z.y, p.y, base.x.z, base.y.z, base.z.z, p.z, c.r, c.g, c.b, 1.0])


func poser(parent: Node3D, resultat: Array) -> void:
	var lot: RouteReelle3D.Lot = resultat[0]
	if not lot.indices.is_empty():
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, lot.tableaux())
		m.surface_set_material(0, _matiere)
		var bande := MeshInstance3D.new()
		bande.mesh = m
		_ranger(parent, bande, VUE + m.get_aabb().size.length() / 2.0)
	var nombres: PackedFloat32Array = resultat[1]
	if not nombres.is_empty():
		var beaucoup := MultiMesh.new()
		beaucoup.transform_format = MultiMesh.TRANSFORM_3D
		beaucoup.use_colors = true
		beaucoup.mesh = _morceau
		beaucoup.instance_count = nombres.size() / 16
		beaucoup.buffer = nombres
		var dessin := MultiMeshInstance3D.new()
		dessin.multimesh = beaucoup
		_ranger(parent, dessin, VUE_MORCEAUX + beaucoup.get_aabb().size.length() / 2.0)


func _ranger(parent: Node3D, dessin: GeometryInstance3D, vue: float) -> void:
	dessin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dessin.visibility_range_end = vue                  # compté depuis le milieu du morceau
	dessin.visible = _visible
	dessin.add_to_group(GROUPE)
	parent.add_child(dessin)


## Un caillou de 20 faces plates, un peu tordu.
static func _creer_morceau() -> ArrayMesh:
	var or_ := (1.0 + sqrt(5.0)) / 2.0
	var coins: Array[Vector3] = [Vector3(-1, or_, 0), Vector3(1, or_, 0), Vector3(-1, -or_, 0), Vector3(1, -or_, 0), Vector3(0, -1, or_), Vector3(0, 1, or_),
			Vector3(0, -1, -or_), Vector3(0, 1, -or_), Vector3(or_, 0, -1), Vector3(or_, 0, 1), Vector3(-or_, 0, -1), Vector3(-or_, 0, 1)]
	for i in coins.size():
		coins[i] = coins[i].normalized() * (0.75 + 0.5 * RouteReelle3D._hasard(i + 40))
	var faces := [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
			3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	t.set_smooth_group(-1)
	for i: int in faces:
		t.set_color(Color.WHITE)
		t.add_vertex(coins[i])
	t.generate_normals()
	var matiere := Materiaux.sommets(1.0)
	matiere.vertex_color_is_srgb = false
	t.set_material(matiere)
	return t.commit()
