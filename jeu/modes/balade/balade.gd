class_name Balade
extends Node3D
## Mode balade : assemble la route, le décor, la moto et l'interface.
## Le mode course (modes/course/course.gd) et la RN7 (route_rn7.gd) en héritent et changent le lieu.
## Le reste est à côté : menus (MenusBalade), chutes (Chutes), vues (VueBalade), options de test (OptionsEssai).

const ROUTE_JSON := "res://donnees/route.json"
const LIEU_JSON := "res://donnees/lieu.json"
const POINT_DEPART_COUR := 5       # 2,5 m après le début : la caméra a la place derrière la moto
const PART_TOUCHE := 0.8           # au clavier, on tourne tout ou rien : la touche s'arrête avant la limite des pneus
const PENCHE_CALME := deg_to_rad(5.0)      # en dessous, il roule tout droit
const SCENE_MOTO := preload("res://moto/moto.tscn")

var route: DonneesRoute
var reglages_libres := MotoChoisie.fiche.route
var reglages_cour := MotoChoisie.fiche.cour
var moto: MotoPhysique
var moteur: MoteurScooter
var visuel: MotoVisuel
var klaxon: Klaxon
var camera: CameraSuivi
var terrain: TerrainPlat
var ambiance: Ambiance
var compteur: Compteur
var boutons: BoutonsTactiles
var menus: MenusBalade
var vue: VueBalade
var chutes: Chutes
var surveillance: Surveillance
var reflets := RefletsCour.new()
var zones_de_terre: Array[Dictionary] = []
var pilote: PiloteAuto          # null = c'est le joueur qui conduit

var mesure: MesureConduite      # null = pas de mesures
var _panneau_mesures: PanneauMesures

var _indice_route := 0
var bouts := 0                  # points de route, à chaque bout, où il ne se relève pas : un mur y est posé
var camera_fixe := false        # une option de test la place
var boule := false              # touche BOULE : un clic pour se baisser, un clic pour se relever
var _frein_tenu := false        # après « Relever » : il garde le frein arrière, sinon le scooter part dans la descente
var _distance_gardee := 0.0     # part de la distance déjà ajoutée au total du pilote


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # seule la moto glisse entre deux calculs (MotoPhysique)
	ActionsClavier.installer()
	ReglagesJoueur.actuels().appliquer(get_viewport())
	route = _charger_route()

	ambiance = Ambiance.new()
	add_child(ambiance)
	ReglagesJoueur.actuels().changed.connect(_appliquer_choix)
	terrain = TerrainPlat.new()
	add_child(terrain)
	_creer_monde()

	compteur = Compteur.new()
	add_child(compteur)
	boutons = BoutonsTactiles.new()
	compteur.add_child(boutons)
	boutons.appui.connect(_sur_appui)
	menus = MenusBalade.new(self)
	add_child(menus)
	vue = VueBalade.new(self)
	add_child(vue)
	chutes = Chutes.new(self)
	add_child(chutes)
	surveillance = Surveillance.new(self)
	add_child(surveillance)

	_creer_moto()
	add_child(reflets)
	add_child(chutes.ralenti)
	_installer_reflets()
	_appliquer_choix()
	boutons.resized.connect(_placer_cadran)
	camera = CameraSuivi.new()
	_regler_camera()
	add_child(camera)
	vue.brancher_camera()
	if not OS.get_cmdline_user_args().is_empty():
		add_child(OptionsEssai.new(self))


func _charger_route() -> DonneesRoute:
	return DonneesRoute.charger(ROUTE_JSON)


func _creer_monde() -> void:
	if _dans_la_cour():
		var lieu := Lieu3D.new()
		add_child(lieu)
		lieu.construire(LIEU_JSON)
		zones_de_terre = lieu.zones_de_terre
	else:
		var route_3d := Route3D.new()
		add_child(route_3d)
		route_3d.construire(route)


func _regler_camera() -> void:
	if _dans_la_cour():
		# Comme les photos de Michel : à 3,4 m derrière, téléphone tenu à 2,05 m de haut.
		camera.distance = 3.4
		camera.hauteur = 2.05
		camera.champ_arriere = 60.0


func _installer_reflets() -> void:
	reflets.installer(route.points)


func _afficher_lieu() -> void:
	compteur.afficher_nature(route.reel[_indice_route], route.source)


## m de vraies ombres autour du scooter. 0 : la portée courte.
func _portee_des_ombres() -> float:
	return 0.0


## Jour ou soir, et effets du menu Graphismes. Appelé à chaque changement dans les options.
func _appliquer_choix() -> void:
	var r := ReglagesJoueur.actuels()
	ambiance.choisir_soir(r.soir)
	ambiance.choisir_effets(r.effet("ombres"), r.effet("lueurs"), _portee_des_ombres())
	visuel.choisir_soir(r.soir)
	visuel.choisir_reflets(r.effet("reflets"), r.effet("retroviseurs"))
	visuel.choisir_modele(r.effet("modele"))
	(moto.get_node("Effets") as EffetsScooter).choisir_effets(r.effet("fumee"), r.effet("poussiere"), r.effet("contact"), r.soir)
	moto.aide = r.niveau == ReglagesJoueur.Niveau.DEBUTANT
	moto.avec_abs = r.avec_abs
	reflets.allumer(r.effet("reflets"))
	reflets.refaire(moto.position)
	_montrer_mesures(r.mesures)
	appliquer_ecran()
	for morceau: MultiMeshInstance3D in get_tree().get_nodes_in_group(Paysage3D.HERBE):
		Paysage3D.suivre_les_reglages(morceau)
	vue.regler()


func _placer_cadran() -> void:
	if boutons.seulement.is_empty():
		compteur.placer_cadran(boutons.rectangles(), ReglagesJoueur.actuels().gaucher)


## Ce que les réglages changent à l'écran : les touches ont pu bouger.
func appliquer_ecran() -> void:
	var r := ReglagesJoueur.actuels()
	compteur.montrer_images(r.montrer_images)
	boutons.appliquer_transparence()
	boutons.queue_redraw()
	if moteur != null and "moteur" in r.touches_cachees and not moto.a_terre:      # sans sa touche, il doit tourner tout seul
		moteur.demarrer()
	_placer_cadran()


## Option « Mesures » : elle s'allume et s'éteint aussi pendant la balade.
func _montrer_mesures(oui: bool) -> void:
	if oui == (mesure != null):
		return
	if oui:
		mesure = MesureConduite.new()
		add_child(mesure)
		mesure.suivre(moto)
		_panneau_mesures = PanneauMesures.new()
		_panneau_mesures.mesure = mesure
		compteur.add_child(_panneau_mesures)
	else:
		_panneau_mesures.queue_free()
		mesure.queue_free()
		mesure = null


func _dans_la_cour() -> bool:
	return route.source == "video"


func _creer_moto() -> void:
	var pieces := ReglagesJoueur.actuels().pieces_en_route()
	moto = SCENE_MOTO.instantiate()
	moto.reglages = Ameliorations.appliquer(_reglages_du_lieu(pieces), pieces)
	(moto.get_node("Visuel") as MotoVisuel).echappement.montrer(Echappements.monte(pieces))
	moto.distance_changee.connect(compteur.afficher_distance)
	moto.distance_changee.connect(_montrer_total)
	moto.tombee.connect(chutes.commencer)
	moto.relevee.connect(chutes.rasseoir)
	add_child(moto)
	moteur = moto.get_node("Moteur")
	moteur.essence = minf(ReglagesJoueur.actuels().essence, moto.reglages.reservoir)
	visuel = moto.get_node("Visuel")
	klaxon = moto.get_node("Klaxon")
	visuel.pilote.corps().cogne.connect((moto.get_node("SonChoc") as SonChoc).cogner_corps)
	(moto.get_node("Effets") as EffetsScooter).zones = zones_de_terre
	visuel.reservoir = moto.reglages.reservoir
	visuel.mouvements.plongee = moto.reglages.plongee
	visuel.mouvements.suspension = null if moto.reglages.vitesse_bridee else moto.suspension
	placer_au_depart()


## La cour a une petite limite de vitesse. Sans limiteur, le scooter y garde toute sa force.
func _reglages_du_lieu(pieces: Array[String]) -> ReglagesMoto:
	if not _dans_la_cour():
		return reglages_libres
	if not Ameliorations.sans_limiteur(pieces):
		return reglages_cour
	var libres := reglages_libres.duplicate() as ReglagesMoto
	libres.guidon_lent = reglages_cour.guidon_lent          # la cour est étroite : le guidon tourne autant
	return libres


func _point_de_depart() -> int:
	return POINT_DEPART_COUR if _dans_la_cour() else 0


func placer_au_depart() -> void:
	_frein_tenu = false
	boule = false
	garder_distance()
	_distance_gardee = 0.0
	var depart := _point_de_depart()
	var v := route.points[mini(depart + 4, route.points.size() - 1)] - route.points[depart]
	moto.placer(route.points[depart], atan2(-v.x, -v.z))
	_indice_route = depart


## Après une chute : au même endroit, debout, à l'arrêt.
func relever() -> void:
	_revenir_sur_la_route()


func _revenir_sur_la_route() -> void:
	garder_distance()
	_distance_gardee = 0.0
	var i := clampi(route.plus_proche(moto.position), bouts, route.points.size() - 5 - bouts)
	var v := route.points[i + 4] - route.points[i]
	moto.placer(route.points[i], atan2(-v.x, -v.z))
	_frein_tenu = true
	_indice_route = i
	camera.suivre(moto, 1.0)


## Le compteur du scooter montre le total de toutes les balades.
func _montrer_total(metres: float) -> void:
	visuel.afficher_total(ReglagesJoueur.actuels().distance_totale + maxf(metres - _distance_gardee, 0.0))


## Garde l'essence, et ajoute au total du pilote les mètres faits depuis la dernière fois.
func garder_distance() -> void:
	if pilote != null or moteur == null:
		return
	ReglagesJoueur.actuels().essence = moteur.essence
	ReglagesJoueur.actuels().compter(maxf(moto.distance - _distance_gardee, 0.0))
	_distance_gardee = moto.distance
	ReglagesJoueur.actuels().enregistrer()


func _sur_appui(action: String) -> void:
	if moto.a_terre and action not in ["pause", "relever"]:
		return
	if action == "vue":
		vue.changer()
	elif action == "boule":
		boule = not boule and moto.boule_possible()
	elif action == "libre":
		vue.regarder_librement(true)
	elif action == "cligno_gauche":
		_clignoter(-1)
	elif action == "cligno_droit":
		_clignoter(1)
	elif action == "feux":
		_changer_les_feux()
	elif action == "moteur":
		if moteur.allume:
			moteur.couper()
		else:
			moteur.demarrer()
	elif action == "relever":
		chutes.appuyer()
	elif action == "pause":
		menus.mettre_en_pause(true)


## Un seul bouton : éteint, code, plein phare, puis éteint.
func _changer_les_feux() -> void:
	var lampes := visuel.feux
	if lampes.feux == FeuxScooter.Feux.ETEINTS:
		lampes.feux = FeuxScooter.Feux.PHARE
		lampes.plein = false
	elif not lampes.plein:
		lampes.plein = true
	else:
		lampes.feux = FeuxScooter.Feux.ETEINTS
		lampes.plein = false
	boutons.feux = lampes.feux
	boutons.plein_phare = lampes.plein


## Un deuxième appui du même côté éteint le clignotant.
func _clignoter(cote: int) -> void:
	boutons.clignotant = 0 if boutons.clignotant == cote else cote
	visuel.clignoter(boutons.clignotant)


func _unhandled_key_input(event: InputEvent) -> void:
	for action: String in BoutonsTactiles.PAR_APPUI:
		if event.is_action_pressed(action):
			if camera.libre and action != "moteur":                     # une touche suffit pour sortir de la vue libre
				vue.regarder_librement(false)
			else:
				_sur_appui(action)
			get_viewport().set_input_as_handled()


## La fenêtre ouverte devant le jeu arrêté, ou rien. Le bouton « retour » la ferme.
func fenetre_ouverte() -> CanvasLayer:
	if chutes.fenetre.visible:
		return chutes.fenetre
	if surveillance.fenetre.visible:
		return surveillance.fenetre
	return menus.materiel if menus.materiel != null and menus.materiel.visible else null


## Un moment calme, pour ne pas poser une question en plein virage.
func peut_demander() -> bool:
	return not moto.a_terre and not camera.libre and absf(moto.inclinaison) < PENCHE_CALME and not Input.is_action_pressed("frein_avant") and not Input.is_action_pressed("frein_arriere")


func _physics_process(_dt: float) -> void:
	boutons.moteur_tourne = moteur.allume
	vue.suivre()
	boutons.boule_possible = moto.boule_possible()
	klaxon.appuyer(Input.is_action_pressed("klaxon") and not camera.libre)
	compteur.afficher_aide("Tu es tombé" if moto.a_terre else "" if moteur.allume else "Appuie sur le bouton rouge pour démarrer")
	if moto.a_terre:
		moto.gaz = 0.0
		moto.frein = false
		moto.recul = false
		boule = false
	elif pilote != null:
		moteur.demarrer()
		pilote.conduire(moto, route)
	else:
		moto.gaz = Input.get_action_strength("gaz")
		if ["gaz", "frein_avant", "frein_arriere", "recul"].any(func(action: String) -> bool: return Input.is_action_pressed(action)):
			_frein_tenu = false
		moto.frein_avant = Input.is_action_pressed("frein_avant")
		moto.frein_arriere = _frein_tenu or Input.is_action_pressed("frein_arriere")
		moto.recul = Input.is_action_pressed("recul")
		moto.direction = _direction_voulue()
		if moto.vitesse <= 0.0:                  # arrêté : il se rassoit, et la touche s'éteint
			boule = false
		moto.boule = boule
		boutons.boule = boule
	visuel.commander(moto.gaz, moto.serrage, moto.recul)
	visuel.subir(moto.freine, moto.accelere)
	visuel.roues_bloquees = moto.freins.bloque
	visuel.mouvements.lieu = moto.distance
	visuel.freiner(moto.frein)


## Le doigt ou le clavier d'abord, sinon le téléphone penché si l'option est choisie.
func _direction_voulue() -> float:
	var direction := Input.get_axis("droite", "gauche")
	var reglages := ReglagesJoueur.actuels()
	if direction == 0.0 and reglages.gyroscope and not boutons.doigts.values().has("volant"):
		direction = InclinaisonTelephone.direction(reglages.angle_gyroscope())
	boutons.direction_montree = direction
	if moto.vitesse > Pneus.VITESSE_MIN and ActionsClavier.tourne():
		direction *= PART_TOUCHE
	return direction


func _process(dt: float) -> void:
	if not camera_fixe:
		camera.suivre(moto, 1.0 - exp(-3.0 * dt))
	chutes.suivre(dt)
	terrain.suivre(moto.position)
	compteur.cadran.montrer(moto.vitesse, moteur.tours, moto.recul or moto.vitesse < -0.05)
	if compteur.cadran.feux != visuel.feux.feux_allumes():
		compteur.cadran.allumer_feux(visuel.feux.feux_allumes())
	_indice_route = route.plus_proche(moto.position, _indice_route - 5, _indice_route + 40)
	_afficher_lieu()
