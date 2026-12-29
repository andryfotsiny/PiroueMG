extends Node3D
## Mode balade : assemble la route, le décor, la moto et l'interface.
##
## Options de test (godot --path jeu res://modes/balade/balade.tscn -- ...) :
##   --demo               pilote automatique
##   --capture=fichier    enregistre une image puis quitte
##   --vue=guidon         commence dans la vue guidon
##   --apres=secondes     délai avant la capture (6 par défaut)
##   --pose=x,y,h,...     place la caméra comme le téléphone dans la vidéo (position, visée, haut :
##                        9 nombres dans le repère du JSON), sans moto ni interface
##                        Pour une photo avec le scooter : ajouter x, y, direction x, y, angle vertical

const ROUTE_JSON := "res://donnees/route.json"
const MENU := "res://interface/menus/menu_principal.tscn"
const LIEU_JSON := "res://donnees/lieu.json"
const REGLAGES_COUR := preload("res://moto/physique/moto_cour.tres")
const POINT_DEPART_COUR := 5       # 2,5 m après le début : la caméra a la place derrière la moto
const CHAMP_VIDEO := 44.8          # angle vertical de la vidéo, en degrés
const SCENE_MOTO := preload("res://moto/moto.tscn")

var route: DonneesRoute
var moto: MotoPhysique
var camera: CameraSuivi
var terrain: TerrainPlat
var compteur: Compteur
var boutons: BoutonsTactiles
var menu: MenuPause
var pilote: PiloteAuto          # null = c'est le joueur qui conduit

var _indice_route := 0
var _temps := 0.0
var _capture := ""
var _apres := 6.0
var _pose_fixe := false
var _distance_gardee := 0.0     # part de la distance déjà ajoutée au total du pilote


func _ready() -> void:
	ActionsClavier.installer()
	ReglagesJoueur.actuels().appliquer(get_viewport())
	route = DonneesRoute.charger(ROUTE_JSON)

	add_child(Ambiance.new())
	terrain = TerrainPlat.new()
	add_child(terrain)
	if _dans_la_cour():
		var lieu := Lieu3D.new()
		add_child(lieu)
		lieu.construire(LIEU_JSON)
	else:
		var route_3d := Route3D.new()
		add_child(route_3d)
		route_3d.construire(route)

	compteur = Compteur.new()
	add_child(compteur)
	boutons = BoutonsTactiles.new()
	compteur.add_child(boutons)
	boutons.appui.connect(_sur_appui)
	_creer_menu()

	_creer_moto()
	camera = CameraSuivi.new()
	if _dans_la_cour():
		# Comme les photos de Michel : à 3,4 m derrière, téléphone tenu à 2,05 m de haut.
		camera.distance = 3.4
		camera.hauteur = 2.05
		camera.champ_arriere = 60.0
	add_child(camera)
	camera.suivre(moto, 1.0)
	_lire_options()


func _dans_la_cour() -> bool:
	return route.source == "video"


func _creer_moto() -> void:
	moto = SCENE_MOTO.instantiate()
	if _dans_la_cour():
		moto.reglages = REGLAGES_COUR
	moto.vitesse_changee.connect(compteur.afficher_vitesse)
	moto.distance_changee.connect(compteur.afficher_distance)
	add_child(moto)
	_placer_au_depart()


func _placer_au_depart() -> void:
	_garder_distance()
	_distance_gardee = 0.0
	var depart := POINT_DEPART_COUR if _dans_la_cour() else 0
	var v := route.points[mini(depart + 4, route.points.size() - 1)] - route.points[depart]
	moto.placer(route.points[depart], atan2(-v.x, -v.z))
	_indice_route = depart


func _creer_menu() -> void:
	menu = MenuPause.new()
	add_child(menu)
	menu.reprendre.connect(_mettre_en_pause.bind(false))
	menu.quitter.connect(func() -> void: get_tree().quit())
	menu.menu_principal.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file(MENU))
	menu.revenir_au_depart.connect(func() -> void:
		_placer_au_depart()
		camera.suivre(moto, 1.0)
		_mettre_en_pause(false))
	get_tree().quit_on_go_back = false          # le bouton « retour » du téléphone met en pause


func _mettre_en_pause(oui: bool) -> void:
	boutons.relacher()
	menu.visible = oui
	get_tree().paused = oui
	if oui:
		_garder_distance()


## Ajoute au total du pilote les mètres faits depuis la dernière fois.
func _garder_distance() -> void:
	if pilote != null or moto.distance <= _distance_gardee:
		return
	ReglagesJoueur.actuels().distance_totale += moto.distance - _distance_gardee
	_distance_gardee = moto.distance
	ReglagesJoueur.actuels().enregistrer()


func _sur_appui(action: String) -> void:
	if action == "vue":
		_changer_de_vue()
	elif action == "pause":
		_mettre_en_pause(true)


func _unhandled_key_input(event: InputEvent) -> void:
	for action: String in BoutonsTactiles.PAR_APPUI:
		if event.is_action_pressed(action):
			_sur_appui(action)
			get_viewport().set_input_as_handled()


func _changer_de_vue() -> void:
	camera.guidon = not camera.guidon
	(moto.get_node("Visuel") as MotoVisuel).vue_guidon(camera.guidon)
	camera.suivre(moto, 1.0)


func _notification(quoi: int) -> void:
	if menu == null:
		return
	if quoi == NOTIFICATION_WM_GO_BACK_REQUEST and BoutonRetour.est_un_nouvel_appui():
		_mettre_en_pause(not get_tree().paused)
	elif quoi == NOTIFICATION_APPLICATION_PAUSED:          # appel reçu, écran éteint...
		_mettre_en_pause(true)


func _lire_options() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--demo":
			pilote = PiloteAuto.new()
		elif a == "--vue=guidon":
			_changer_de_vue()
		elif a.begins_with("--capture="):
			_capture = a.trim_prefix("--capture=")
		elif a.begins_with("--apres="):
			_apres = a.trim_prefix("--apres=").to_float()
		elif a.begins_with("--pose="):
			_placer_comme_la_video(a.trim_prefix("--pose=").split_floats(","))


func _placer_comme_la_video(n: PackedFloat64Array) -> void:
	_pose_fixe = true
	moto.visible = n.size() >= 14
	if moto.visible:
		moto.position = MaillageColore.vers_godot(n[9], n[10], 0.0)
		moto.cap = atan2(-n[11], n[12])
		moto.rotation.y = moto.cap
	compteur.visible = false
	camera.fov = n[13] if n.size() >= 14 else CHAMP_VIDEO
	camera.position = MaillageColore.vers_godot(n[0], n[1], n[2])
	camera.look_at(camera.position + MaillageColore.vers_godot(n[3], n[4], n[5]),
			MaillageColore.vers_godot(n[6], n[7], n[8]))


func _physics_process(_dt: float) -> void:
	if pilote != null:
		pilote.conduire(moto, route)
	else:
		moto.gaz = Input.is_action_pressed("gaz")
		moto.frein = Input.is_action_pressed("frein")
		moto.recul = Input.is_action_pressed("recul")
		moto.direction = Input.get_axis("droite", "gauche")


func _process(dt: float) -> void:
	_temps += dt
	if not _pose_fixe:
		camera.suivre(moto, 1.0 - exp(-3.0 * dt))
	terrain.suivre(moto.position)
	_indice_route = route.plus_proche(moto.position, _indice_route - 5, _indice_route + 40)
	compteur.afficher_nature(route.reel[_indice_route], route.source)

	if _capture != "" and _temps >= _apres:
		var fichier := _capture
		_capture = ""
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(fichier)
		get_tree().quit()
