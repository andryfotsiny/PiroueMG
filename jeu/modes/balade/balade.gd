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
var moteur: MoteurScooter
var visuel: MotoVisuel
var klaxon: Klaxon
var camera: CameraSuivi
var terrain: TerrainPlat
var compteur: Compteur
var boutons: BoutonsTactiles
var menu: MenuPause
var vue_libre: VueLibre
var reflets := RefletsCour.new()
var zones_de_terre: Array[Dictionary] = []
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

	var ambiance := Ambiance.new()
	add_child(ambiance)
	ReglagesJoueur.actuels().changed.connect(_appliquer_choix.bind(ambiance))
	terrain = TerrainPlat.new()
	add_child(terrain)
	if _dans_la_cour():
		var lieu := Lieu3D.new()
		add_child(lieu)
		lieu.construire(LIEU_JSON)
		zones_de_terre = lieu.zones_de_terre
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
	_creer_vue_libre()

	_creer_moto()
	add_child(reflets)
	reflets.installer(route.points)
	_appliquer_choix(ambiance)
	camera = CameraSuivi.new()
	if _dans_la_cour():
		# Comme les photos de Michel : à 3,4 m derrière, téléphone tenu à 2,05 m de haut.
		camera.distance = 3.4
		camera.hauteur = 2.05
		camera.champ_arriere = 60.0
	add_child(camera)
	vue_libre.tourner.connect(camera.tourner_librement)
	vue_libre.zoomer.connect(camera.zoomer)
	vue_libre.paysage_choisi.connect(camera.regarder_paysage)
	camera.suivre(moto, 1.0)
	_lire_options()


## Jour ou soir, et effets du menu Graphismes. Appelé à chaque changement dans les options.
func _appliquer_choix(ambiance: Ambiance) -> void:
	var r := ReglagesJoueur.actuels()
	ambiance.choisir_soir(r.soir)
	ambiance.choisir_effets(r.effet("ombres"), r.effet("lueurs"))
	visuel.choisir_soir(r.soir)
	visuel.choisir_reflets(r.effet("reflets"), r.effet("retroviseurs"))
	(moto.get_node("Effets") as EffetsScooter).choisir_effets(r.effet("fumee"), r.effet("poussiere"), r.effet("contact"), r.soir)
	reflets.allumer(r.effet("reflets"))
	reflets.refaire()


func _dans_la_cour() -> bool:
	return route.source == "video"


func _creer_moto() -> void:
	moto = SCENE_MOTO.instantiate()
	if _dans_la_cour():
		moto.reglages = REGLAGES_COUR
	moto.reglages = Ameliorations.appliquer(moto.reglages, ReglagesJoueur.actuels().pieces_montees)
	moto.vitesse_changee.connect(compteur.afficher_vitesse)
	moto.distance_changee.connect(compteur.afficher_distance)
	moto.distance_changee.connect(_montrer_total)
	add_child(moto)
	moteur = moto.get_node("Moteur")
	moteur.essence = minf(ReglagesJoueur.actuels().essence, moto.reglages.reservoir)
	visuel = moto.get_node("Visuel")
	klaxon = moto.get_node("Klaxon")
	(moto.get_node("Effets") as EffetsScooter).zones = zones_de_terre
	visuel.reservoir = moto.reglages.reservoir
	visuel.mouvements.plongee = moto.reglages.plongee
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


## Le compteur du scooter montre le total de toutes les balades.
func _montrer_total(metres: float) -> void:
	visuel.afficher_total(ReglagesJoueur.actuels().distance_totale + maxf(metres - _distance_gardee, 0.0))


## Garde l'essence, et ajoute au total du pilote les mètres faits depuis la dernière fois.
func _garder_distance() -> void:
	if pilote != null or moteur == null:
		return
	ReglagesJoueur.actuels().essence = moteur.essence
	ReglagesJoueur.actuels().distance_totale += maxf(moto.distance - _distance_gardee, 0.0)
	_distance_gardee = moto.distance
	ReglagesJoueur.actuels().enregistrer()


func _sur_appui(action: String) -> void:
	if action == "vue":
		_changer_de_vue()
	elif action == "libre":
		_regarder_librement(true)
	elif action == "cligno_gauche":
		_clignoter(-1)
	elif action == "cligno_droit":
		_clignoter(1)
	elif action == "feux":                           # éteints, position, phare, puis éteints
		visuel.feux.feux = ((visuel.feux.feux + 1) % FeuxScooter.Feux.size()) as FeuxScooter.Feux
		boutons.feux = visuel.feux.feux
	elif action == "phare":
		visuel.feux.plein = not visuel.feux.plein
		boutons.plein_phare = visuel.feux.plein
	elif action == "moteur":
		if moteur.allume:
			moteur.couper()
		else:
			moteur.demarrer()
	elif action == "pause":
		_mettre_en_pause(true)


## Un deuxième appui du même côté éteint le clignotant.
func _clignoter(cote: int) -> void:
	boutons.clignotant = 0 if boutons.clignotant == cote else cote
	visuel.clignoter(boutons.clignotant)


func _unhandled_key_input(event: InputEvent) -> void:
	for action: String in BoutonsTactiles.PAR_APPUI:
		if event.is_action_pressed(action):
			if camera.libre:                     # une touche suffit pour sortir de la vue libre
				_regarder_librement(false)
			else:
				_sur_appui(action)
			get_viewport().set_input_as_handled()


func _creer_vue_libre() -> void:
	vue_libre = VueLibre.new()
	add_child(vue_libre)
	vue_libre.fermer.connect(_regarder_librement.bind(false))


## Vue libre : seulement regarder. Les commandes disparaissent et la moto freine jusqu'à l'arrêt.
func _regarder_librement(oui: bool) -> void:
	boutons.relacher()
	boutons.set_process_input(not oui)
	compteur.visible = not oui
	vue_libre.ouvrir(oui)
	visuel.vue_guidon(camera.guidon and not oui)
	if oui:
		camera.commencer_libre(moto)
	else:
		camera.libre = false
	camera.suivre(moto, 1.0)


func _changer_de_vue() -> void:
	camera.guidon = not camera.guidon
	visuel.vue_guidon(camera.guidon)
	camera.suivre(moto, 1.0)


func _notification(quoi: int) -> void:
	if menu == null:
		return
	if quoi == NOTIFICATION_WM_GO_BACK_REQUEST and BoutonRetour.est_un_nouvel_appui():
		if camera.libre and not get_tree().paused:
			_regarder_librement(false)
		elif not menu.fermer_options():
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
	boutons.moteur_tourne = moteur.allume
	boutons.boule_possible = moto.boule_possible()
	klaxon.appuyer(Input.is_action_pressed("klaxon") and not camera.libre)
	compteur.afficher_aide("" if moteur.allume else "Appuie sur DÉMARRER")
	if pilote != null:
		moteur.demarrer()
		pilote.conduire(moto, route)
	else:
		moto.gaz = Input.get_action_strength("gaz") if not camera.libre else 0.0
		moto.frein_avant = camera.libre or Input.is_action_pressed("frein_avant")
		moto.frein_arriere = camera.libre or Input.is_action_pressed("frein_arriere")
		moto.recul = Input.is_action_pressed("recul") and not camera.libre
		moto.direction = _direction_voulue()
		moto.boule = Input.is_action_pressed("boule") and not camera.libre
	visuel.commander(moto.gaz, moto.serrage, moto.recul)
	# En vue libre la moto freine seule : le feu stop s'éteint quand elle est arrêtée.
	visuel.freiner(moto.frein and (not camera.libre or absf(moto.vitesse) > 0.1))


## Le doigt ou le clavier d'abord, sinon le téléphone penché si l'option est choisie.
func _direction_voulue() -> float:
	var direction := Input.get_axis("droite", "gauche")
	var reglages := ReglagesJoueur.actuels()
	if direction == 0.0 and reglages.gyroscope and not boutons.doigts.values().has("volant"):
		direction = InclinaisonTelephone.direction(reglages.angle_gyroscope())
	boutons.direction_montree = direction
	return direction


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
