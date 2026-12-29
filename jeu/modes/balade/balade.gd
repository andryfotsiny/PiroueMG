extends Node3D
## Mode balade : assemble la route, le décor, la moto et l'interface.
##
## Options de test (ligne de commande, après « -- ») :
##   --demo               pilote automatique
##   --capture=fichier    enregistre une image puis quitte
##   --apres=secondes     délai avant la capture (6 par défaut)

const ROUTE_JSON := "res://donnees/route.json"
const SCENE_MOTO := preload("res://moto/moto.tscn")

var route: DonneesRoute
var moto: MotoPhysique
var camera: CameraSuivi
var terrain: TerrainPlat
var compteur: Compteur
var pilote: PiloteAuto          # null = c'est le joueur qui conduit

var _indice_route := 0
var _temps := 0.0
var _capture := ""
var _apres := 6.0


func _ready() -> void:
	ActionsClavier.installer()
	route = DonneesRoute.charger(ROUTE_JSON)

	add_child(Ambiance.new())
	terrain = TerrainPlat.new()
	add_child(terrain)
	var route_3d := Route3D.new()
	add_child(route_3d)
	route_3d.construire(route)

	compteur = Compteur.new()
	add_child(compteur)
	compteur.add_child(BoutonsTactiles.new())

	_creer_moto()
	camera = CameraSuivi.new()
	add_child(camera)
	camera.suivre(moto, 1.0)
	_lire_options()


func _creer_moto() -> void:
	moto = SCENE_MOTO.instantiate()
	moto.position = route.points[0]
	var v := route.points[mini(10, route.points.size() - 1)] - route.points[0]
	moto.cap = atan2(-v.x, -v.z)
	moto.vitesse_changee.connect(compteur.afficher_vitesse)
	add_child(moto)


func _lire_options() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--demo":
			pilote = PiloteAuto.new()
		elif a.begins_with("--capture="):
			_capture = a.trim_prefix("--capture=")
		elif a.begins_with("--apres="):
			_apres = a.trim_prefix("--apres=").to_float()


func _physics_process(_dt: float) -> void:
	if pilote != null:
		pilote.conduire(moto, route)
	else:
		moto.gaz = Input.is_action_pressed("gaz")
		moto.frein = Input.is_action_pressed("frein")
		moto.direction = Input.get_axis("droite", "gauche")


func _process(dt: float) -> void:
	_temps += dt
	camera.suivre(moto, 1.0 - exp(-3.0 * dt))
	terrain.suivre(moto.position)
	_indice_route = route.plus_proche(moto.position, _indice_route - 5, _indice_route + 40)
	compteur.afficher_nature(route.reel[_indice_route])

	if _capture != "" and _temps >= _apres:
		var fichier := _capture
		_capture = ""
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(fichier)
		get_tree().quit()
