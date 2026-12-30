extends "res://modes/balade/balade.gd"
## Balade sur la vraie route : 5 km de RN7, d'Ampopoka vers Ambalakely. Tout ce qui roule vient de la balade.
## Options de test en plus : --depart=km, --sans-decor

const TROP_LOIN := 150.0                 # m : au-delà, le scooter revient sur la route
const VUE_LOIN := 13000.0                # m : on voit les montagnes
const BRUME := 0.00016
const TERRE_AUTOUR := 25.0               # m de chaque côté : la poussière

var rn7: RouteReelle
var route_3d: RouteReelle3D


func _charger_route() -> DonneesRoute:
	rn7 = RouteReelle.charger()
	return rn7.voie()


func _creer_monde() -> void:
	terrain.visible = false                  # le vrai relief le remplace
	ambiance.choisir_brume(BRUME)
	route_3d = RouteReelle3D.new()
	add_child(route_3d)
	if not "--sans-decor" in OS.get_cmdline_user_args():      # pour mesurer ce que le décor coûte
		route_3d.decor = DecorRoute.new()
	route_3d.construire(rn7, route.points[_point_de_depart()])
	for cote: float in [-1.0, 1.0]:
		var pres := PackedVector2Array()
		var loin := PackedVector2Array()
		for i in range(0, rn7.points.size(), 4):
			for bande: Array in [[pres, rn7.largeur / 2.0], [loin, TERRE_AUTOUR]]:
				var p: Vector3 = rn7.points[i] + rn7.droites[i] * cote * float(bande[1])
				(bande[0] as PackedVector2Array).append(Vector2(p.x, p.z))
		loin.reverse()
		zones_de_terre.append({"force": 1.0, "contour": pres + loin})


func _creer_moto() -> void:
	super()
	moto.hauteur_du_sol = rn7.hauteur
	_placer_au_depart()


func _regler_camera() -> void:
	camera.distance = 4.2
	camera.hauteur = 2.2
	camera.champ_arriere = 66.0
	camera.far = VUE_LOIN


func _installer_reflets() -> void:
	reflets.installer_seule(route.points[_point_de_depart()], Vector3(14000, 900, 14000))


func _ready() -> void:
	super()
	var credit := StyleMenu.etiquette(rn7.credit + "  |  Copernicus DEM  |  décor estimé", 16)
	credit.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	credit.offset_top = -30
	credit.offset_bottom = -6
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credit.add_theme_color_override("font_outline_color", Color.BLACK)
	credit.add_theme_constant_override("outline_size", 5)
	compteur.add_child(credit)


func _point_de_depart() -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--depart="):
			return clampi(rn7.depart + int(a.trim_prefix("--depart=").to_float() * 1000.0 / rn7.pas), 0, rn7.arrivee)
	return rn7.depart


func kilometre() -> float:
	return (_indice_route - rn7.depart) * rn7.pas / 1000.0


func _afficher_lieu() -> void:
	compteur.afficher_lieu(("RN7, km %.1f sur 5" % clampf(kilometre(), 0.0, 5.0)).replace(".", ","))


func _physics_process(dt: float) -> void:
	super(dt)
	if _indice_route >= rn7.arrivee:
		compteur.afficher_aide("Tu as fait les 5 km !")
	var loin := rn7.eloignement(moto.position)
	if loin > TROP_LOIN:
		_revenir_sur_la_route()
	elif loin > TROP_LOIN * 0.5:
		compteur.afficher_aide("Reviens vers la route")


func _revenir_sur_la_route() -> void:
	_garder_distance()
	_distance_gardee = 0.0
	var i := mini(route.plus_proche(moto.position), route.points.size() - 5)
	var v := route.points[i + 4] - route.points[i]
	moto.placer(route.points[i], atan2(-v.x, -v.z))
	_indice_route = i
	camera.suivre(moto, 1.0)


func _process(dt: float) -> void:
	super(dt)
	route_3d.suivre(moto.position)
