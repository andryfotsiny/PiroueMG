extends Node3D
## Mode balade : assemble la route, le décor, la moto et l'interface.
## Le mode course (modes/course/course.gd) et la RN7 (route_rn7.gd) en héritent et changent le lieu.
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
const GARAGE := "res://garage/garage.tscn"
const POINT_DEPART_COUR := 5       # 2,5 m après le début : la caméra a la place derrière la moto
const CHAMP_VIDEO := 44.8          # angle vertical de la vidéo, en degrés
const GARDER := "Garder ce montage"
const RETOUR_GARAGE := "Retour au garage"
const CHUTES_DE_TROP := 3          # chutes en DUREE_CHUTES secondes : on propose le niveau Débutant
const DUREE_CHUTES := 180.0
const ATTENTE_PILOTE := 5.0         # s après la chute : on se relève même s'il bouge encore
const BOUTON_APRES := 1.0                 # s après la chute : le bouton « Relever » apparaît
const SEUL_APRES := 3.0                   # s sans bouger : on se relève tout seul
const COMMANDES_LIBRES: Array[String] = ["volant", "gaz", "frein_arriere", "frein_avant", "recul"]      # en vue libre
const SAUT := 1.5                  # m/s vers le haut quand il est éjecté (estimé)
const DE_COTE := 0.8               # m/s : il se sépare du scooter
const BASCULE := 2.0               # rad/s
const PART_TOUCHE := 0.8           # au clavier, on tourne tout ou rien : la touche s'arrête avant la limite des pneus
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
var menu: MenuPause
var _caches: Array[CanvasLayer] = []     # ce que les réglages cachent
var materiel: ListeMateriel     # la fenêtre du matériel, pendant un essai
var vue_libre: VueLibre
var fenetre_chutes := FenetreChutes.new()
var reflets := RefletsCour.new()
var zones_de_terre: Array[Dictionary] = []
var pilote: PiloteAuto          # null = c'est le joueur qui conduit

var mesure: MesureConduite      # null = pas de mesures
var _panneau_mesures: PanneauMesures

var _indice_route := 0
var _temps := 0.0
var bouts := 0                  # points de route, à chaque bout, où il ne se relève pas : un mur y est posé
var _capture := ""
var _apres := 6.0
var _pose_fixe := false
var _chutes: Array[float] = []  # l'heure des dernières chutes, en secondes de balade
var _deja_propose := false      # une seule fois par balade
var _boule := false             # touche BOULE : un clic pour se baisser, un clic pour se relever
var _depuis_calme := 0.0        # s depuis que le scooter et le pilote ne bougent plus
var _depuis_chute := 0.0
var _frein_tenu := false        # après « Relever » : il garde le frein arrière, sinon le scooter part dans la descente
var _veut_se_relever := false   # il a appuyé en pleine glissade : il se relève dès qu'il s'arrête
var _etait_guidon := false
var ralenti := Ralenti.new()
var _distance_gardee := 0.0     # part de la distance déjà ajoutée au total du pilote


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # seule la moto glisse entre deux calculs (MotoPhysique)
	ActionsClavier.installer()
	ReglagesJoueur.actuels().appliquer(get_viewport())
	route = _charger_route()

	ambiance = Ambiance.new()
	add_child(ambiance)
	ReglagesJoueur.actuels().changed.connect(_appliquer_choix)
	ReglagesJoueur.actuels().camera_changee.connect(_regler_la_vue)
	terrain = TerrainPlat.new()
	add_child(terrain)
	_creer_monde()

	compteur = Compteur.new()
	add_child(compteur)
	boutons = BoutonsTactiles.new()
	compteur.add_child(boutons)
	boutons.appui.connect(_sur_appui)
	_creer_menu()
	if ReglagesJoueur.actuels().en_essai:
		_creer_materiel()
	_creer_vue_libre()
	_creer_fenetre_chutes()

	_creer_moto()
	add_child(reflets)
	add_child(ralenti)
	_installer_reflets()
	_appliquer_choix()
	boutons.resized.connect(_placer_cadran)
	camera = CameraSuivi.new()
	_regler_camera()
	add_child(camera)
	camera.hauteur_choisie = ReglagesJoueur.actuels().hauteur_camera
	camera.vibration = ReglagesJoueur.actuels().vibration
	camera.mouvement = ReglagesJoueur.actuels().mouvement_camera
	camera.distance_choisie = ReglagesJoueur.actuels().distance_camera
	moto.cogne.connect(camera.cogner)
	vue_libre.tourner.connect(camera.tourner_librement)
	vue_libre.zoomer.connect(camera.zoomer)
	vue_libre.paysage_choisi.connect(camera.regarder_paysage)
	camera.suivre(moto, 1.0)
	_lire_options()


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


## Jour ou soir, et effets du menu Graphismes. Appelé à chaque changement dans les options.
func _appliquer_choix() -> void:
	var r := ReglagesJoueur.actuels()
	ambiance.choisir_soir(r.soir)
	ambiance.choisir_effets(r.effet("ombres"), r.effet("lueurs"))
	visuel.choisir_soir(r.soir)
	visuel.choisir_reflets(r.effet("reflets"), r.effet("retroviseurs"))
	(moto.get_node("Effets") as EffetsScooter).choisir_effets(r.effet("fumee"), r.effet("poussiere"), r.effet("contact"), r.soir)
	moto.aide = r.niveau == ReglagesJoueur.Niveau.DEBUTANT
	moto.avec_abs = r.avec_abs
	reflets.allumer(r.effet("reflets"))
	reflets.refaire()
	_montrer_mesures(r.mesures)
	_appliquer_ecran()
	for morceau: MultiMeshInstance3D in get_tree().get_nodes_in_group(Paysage3D.HERBE):
		Paysage3D.suivre_les_reglages(morceau)
	_regler_la_vue()


func _placer_cadran() -> void:
	if boutons.seulement.is_empty():
		compteur.placer_cadran(boutons.rectangles(), ReglagesJoueur.actuels().gaucher)


func _regler_la_vue() -> void:
	if camera == null:
		return
	var r := ReglagesJoueur.actuels()
	camera.hauteur_choisie = r.hauteur_camera
	camera.vibration = r.vibration
	camera.mouvement = r.mouvement_camera
	camera.distance_choisie = r.distance_camera
	camera.ouverture = r.ouverture_vue()
	if get_tree().paused and not moto.a_terre:      # le changement se voit derrière le menu
		camera.suivre(moto, 1.0)


## Ce que les réglages changent à l'écran : les touches ont pu bouger.
func _appliquer_ecran() -> void:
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
	moto.tombee.connect(_faire_tomber_pilote)
	moto.relevee.connect(_rasseoir_pilote)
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
	_placer_au_depart()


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


func _placer_au_depart() -> void:
	_frein_tenu = false
	_boule = false
	_garder_distance()
	_distance_gardee = 0.0
	var depart := _point_de_depart()
	var v := route.points[mini(depart + 4, route.points.size() - 1)] - route.points[depart]
	moto.placer(route.points[depart], atan2(-v.x, -v.z))
	_indice_route = depart


func _creer_fenetre_chutes() -> void:
	add_child(fenetre_chutes)
	fenetre_chutes.fermee.connect(func() -> void: get_tree().paused = false)
	fenetre_chutes.debutant.connect(func() -> void:
		ReglagesJoueur.actuels().niveau = ReglagesJoueur.Niveau.DEBUTANT
		ReglagesJoueur.actuels().enregistrer())


## Le pilote lâche le scooter. Éjecté, il part devant et bascule ; sinon il glisse à côté.
func _faire_tomber_pilote() -> void:
	if camera.libre:
		_regarder_librement(false)
	_depuis_chute = 0.0
	_depuis_calme = 0.0
	_veut_se_relever = false
	boutons.passer = false
	boutons.relacher()
	boutons.montrer_seulement(["pause"])
	moteur.caler()
	var ejecte: bool = moto.dernier_choc.get("ejecte", false)
	var travers := Vector3(cos(moto.cap), 0.0, -sin(moto.cap))      # la droite de la moto
	var cote := 1.0 if moto.inclinaison < 0.0 else -1.0
	var elan := moto.elan_chute + (Vector3.UP * SAUT if ejecte else travers * cote * DE_COTE)
	var tourne := -travers * BASCULE if ejecte else moto.elan_chute.normalized() * cote * BASCULE
	visuel.vue_guidon(false)
	if camera.guidon:
		_etait_guidon = true
		camera.guidon = false
		camera.suivre(moto, 1.0)
	visuel.pilote.lacher(self, moto.hauteur_du_sol, moto.scooter_tombe, elan, tourne)
	camera.montrer_pilote(visuel.pilote.lieu, visuel.pilote.points)
	if ejecte and ReglagesJoueur.actuels().ralenti:
		ralenti.commencer()


func _rasseoir_pilote() -> void:
	ralenti.arreter()
	boutons.montrer_seulement([])
	camera.montrer_scooter()
	visuel.pilote.remonter()
	if _etait_guidon:
		_etait_guidon = false
		camera.guidon = true
		visuel.vue_guidon(not camera.libre)
		camera.suivre(moto, 1.0)


## Le bouton « Relever » arrive un peu après la chute. Sans lui, on se relève quand plus rien ne bouge depuis un moment.
func _attendre_pilote(dt: float) -> void:
	if not moto.a_terre:
		return
	if visuel.pilote.se_releve():
		visuel.pilote.avancer_releve(dt)
		if visuel.pilote.debout():
			_finir_chute()
		return
	dt /= Engine.time_scale                                     # pendant le ralenti, on compte les vraies secondes
	_depuis_chute += dt
	if _peut_se_relever() and "relever" not in boutons.seulement:
		boutons.montrer_seulement(["pause", "relever"])
	if moto.arretee and (visuel.pilote.calme() or _depuis_chute >= ATTENTE_PILOTE):
		_depuis_calme += dt
	if _depuis_calme >= SEUL_APRES or _veut_se_relever and (visuel.pilote.presque_calme() or _depuis_chute >= ATTENTE_PILOTE):
		_lever_pilote()


## Il se met debout, puis il est de nouveau sur le scooter. Sans place pour se lever, c'est tout de suite.
func _lever_pilote() -> void:
	if visuel.pilote.presque_calme() and visuel.pilote.se_relever(moto.hauteur_du_sol):
		boutons.passer = true
		boutons.montrer_seulement(["pause", "relever"])
	else:
		_finir_chute()


## Premier appui : il se relève. Deuxième : on passe.
func _appuyer_relever() -> void:
	if not _peut_se_relever():
		return
	ralenti.arreter()
	if _veut_se_relever or visuel.pilote.se_releve():
		_finir_chute()
		return
	_veut_se_relever = true
	boutons.passer = true
	boutons.queue_redraw()


func _peut_se_relever() -> bool:
	return moto.a_terre and _depuis_chute >= BOUTON_APRES


func _finir_chute() -> void:
	_relever()
	moteur.demarrer()                     # une chute le coupe : il repart tout seul
	_compter_chute()


func _compter_chute() -> void:
	_chutes.append(_temps)
	_chutes = _chutes.filter(func(quand: float) -> bool: return _temps - quand <= DUREE_CHUTES)
	if _chutes.size() < CHUTES_DE_TROP or _deja_propose or moto.aide:
		return
	_deja_propose = true
	boutons.relacher()
	get_tree().paused = true
	fenetre_chutes.ouvrir(_chutes.size())


## Après une chute : au même endroit, debout, à l'arrêt.
func _relever() -> void:
	_revenir_sur_la_route()


func _revenir_sur_la_route() -> void:
	_garder_distance()
	_distance_gardee = 0.0
	var i := clampi(route.plus_proche(moto.position), bouts, route.points.size() - 5 - bouts)
	var v := route.points[i + 4] - route.points[i]
	moto.placer(route.points[i], atan2(-v.x, -v.z))
	_frein_tenu = true
	_indice_route = i
	camera.suivre(moto, 1.0)


## Encore par terre, il se relève d'abord.
func _reparer() -> void:
	_mettre_en_pause(false)
	(moto.get_node("Casse") as CasseScooter).reparer()
	if moto.a_terre:
		_finir_chute()


func _creer_menu() -> void:
	menu = MenuPause.new()
	add_child(menu)
	menu.reprendre.connect(_mettre_en_pause.bind(false))
	menu.reparer.connect(_reparer)
	menu.reglages_ouverts.connect(_cacher_l_ecran)
	menu.quitter.connect(func() -> void: get_tree().quit())
	menu.menu_principal.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file(MENU))
	menu.revenir_au_depart.connect(func() -> void:
		_placer_au_depart()
		camera.suivre(moto, 1.0)
		_mettre_en_pause(false))
	get_tree().quit_on_go_back = false          # le bouton « retour » du téléphone met en pause


## Pendant un essai : un bouton en haut, et la liste de ce qui est sur le scooter.
func _creer_materiel() -> void:
	var r := ReglagesJoueur.actuels()
	var ouvrir := StyleMenu.bouton("ESSAI : MATÉRIEL (%d)" % r.pieces_essai.size(), _montrer_materiel, 200)
	ouvrir.position = Vector2(462, 20)           # à droite de la carte et du chrono
	ouvrir.custom_minimum_size.y = 56
	ouvrir.add_theme_font_size_override("font_size", 17)
	for etat: String in ["normal", "hover"]:
		ouvrir.add_theme_stylebox_override(etat, StyleMenu.boite(Color(StyleMenu.ROSE, 0.85), 10))
	compteur.add_child(ouvrir)
	materiel = ListeMateriel.new()
	add_child(materiel)
	materiel.fermee.connect(func() -> void: get_tree().paused = false)
	materiel.choisi.connect(func(bouton: String) -> void:
		if bouton == GARDER:
			r.pieces_montees = r.pieces_essai.duplicate()
			r.enregistrer()
		else:
			get_tree().change_scene_to_file(GARAGE))


func _montrer_materiel() -> void:
	var r := ReglagesJoueur.actuels()
	boutons.relacher()
	_garder_distance()
	get_tree().paused = true
	var choix: Array[String] = [RETOUR_GARAGE]
	if not Ameliorations.memes(r.pieces_essai, r.pieces_montees):
		choix.push_front(GARDER)
	materiel.ouvrir(r.pieces_essai, r.pieces_montees, choix)


## Pendant les réglages : plus de compteur ni de boutons, seulement le jeu. Puis chacun revient comme il était.
func _cacher_l_ecran(oui: bool) -> void:
	if oui:
		_caches.assign(get_children().filter(func(n: Node) -> bool: return n is CanvasLayer and n != menu and (n as CanvasLayer).visible))
	for c: CanvasLayer in _caches:
		c.visible = not oui
	if not oui:
		_caches.clear()
		_appliquer_ecran()


func _mettre_en_pause(oui: bool) -> void:
	boutons.relacher()
	menu.visible = oui
	get_tree().paused = oui
	if oui:
		ralenti.arreter()
		menu.montrer_reparer((moto.get_node("Casse") as CasseScooter).abimee())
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
	ReglagesJoueur.actuels().compter(maxf(moto.distance - _distance_gardee, 0.0))
	_distance_gardee = moto.distance
	ReglagesJoueur.actuels().enregistrer()


func _sur_appui(action: String) -> void:
	if moto.a_terre and action not in ["pause", "relever"]:
		return
	if action == "vue":
		_changer_de_vue()
	elif action == "boule":
		_boule = not _boule and moto.boule_possible()
	elif action == "libre":
		_regarder_librement(true)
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
		_appuyer_relever()
	elif action == "pause":
		_mettre_en_pause(true)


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
				_regarder_librement(false)
			else:
				_sur_appui(action)
			get_viewport().set_input_as_handled()


func _creer_vue_libre() -> void:
	vue_libre = VueLibre.new()
	add_child(vue_libre)
	vue_libre.fermer.connect(_regarder_librement.bind(false))
	vue_libre.sur_une_touche = func(place: Vector2) -> bool: return boutons.touche_sous(place) != ""


## Vue libre : on tourne la caméra d'un doigt, et on continue à rouler. Il ne reste que la direction, le gaz, les freins et ARRIÈRE ;
## DÉMARRER aussi quand le moteur est coupé.
func _commandes_libres() -> Array[String]:
	return COMMANDES_LIBRES if moteur.allume else COMMANDES_LIBRES + (["moteur"] as Array[String])


func _regarder_librement(oui: bool) -> void:
	if oui and moto.a_terre:               # par terre, la caméra suit le pilote
		return
	_boule = false
	if oui != camera.libre:                # les touches passent d'un écran à l'autre, sans lâcher celles qu'on tient
		boutons.reparent(vue_libre if oui else compteur, false)
		if oui:
			vue_libre.move_child(boutons, 0)
	boutons.garder_le_doigt = oui
	boutons.montrer_seulement(_commandes_libres() if oui else ([] as Array[String]))
	compteur.visible = not oui
	vue_libre.ouvrir(oui)
	visuel.vue_guidon(camera.guidon and not oui)
	if oui:
		camera.commencer_libre(moto)
	else:
		camera.libre = false
	camera.suivre(moto, 1.0)


func _changer_de_vue() -> void:
	if moto.a_terre:                       # pas de vue guidon par terre
		return
	camera.guidon = not camera.guidon
	visuel.vue_guidon(camera.guidon)
	camera.suivre(moto, 1.0)


## La fenêtre ouverte devant le jeu arrêté, ou rien. Le bouton « retour » la ferme.
func _fenetre_ouverte() -> CanvasLayer:
	if fenetre_chutes.visible:
		return fenetre_chutes
	return materiel if materiel != null and materiel.visible else null


func _notification(quoi: int) -> void:
	if menu == null:
		return
	if quoi == NOTIFICATION_WM_GO_BACK_REQUEST and BoutonRetour.est_un_nouvel_appui():
		if _fenetre_ouverte() != null:
			_fenetre_ouverte().call("fermer")
		elif camera.libre and not get_tree().paused:
			_regarder_librement(false)
		elif not menu.fermer_options():
			_mettre_en_pause(not get_tree().paused)
	elif quoi == NOTIFICATION_APPLICATION_PAUSED and _fenetre_ouverte() == null:          # appel reçu, écran éteint...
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
		moto.reset_physics_interpolation()
	compteur.visible = false
	camera.fov = n[13] if n.size() >= 14 else CHAMP_VIDEO
	camera.position = MaillageColore.vers_godot(n[0], n[1], n[2])
	camera.look_at(camera.position + MaillageColore.vers_godot(n[3], n[4], n[5]),
			MaillageColore.vers_godot(n[6], n[7], n[8]))


func _physics_process(_dt: float) -> void:
	boutons.moteur_tourne = moteur.allume
	if camera.libre:
		vue_libre.afficher_vitesse(moto.vitesse)
		if boutons.seulement != _commandes_libres():
			boutons.montrer_seulement(_commandes_libres())
	boutons.boule_possible = moto.boule_possible()
	klaxon.appuyer(Input.is_action_pressed("klaxon") and not camera.libre)
	compteur.afficher_aide("Tu es tombé" if moto.a_terre else "" if moteur.allume else "Appuie sur le bouton rouge pour démarrer")
	if moto.a_terre:
		moto.gaz = 0.0
		moto.frein = false
		moto.recul = false
		_boule = false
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
			_boule = false
		moto.boule = _boule
		boutons.boule = _boule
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
	_temps += dt
	if not _pose_fixe:
		camera.suivre(moto, 1.0 - exp(-3.0 * dt))
	_attendre_pilote(dt)
	terrain.suivre(moto.position)
	compteur.cadran.montrer(moto.vitesse, moteur.tours, moto.recul or moto.vitesse < -0.05)
	if compteur.cadran.feux != visuel.feux.feux_allumes():
		compteur.cadran.allumer_feux(visuel.feux.feux_allumes())
	_indice_route = route.plus_proche(moto.position, _indice_route - 5, _indice_route + 40)
	_afficher_lieu()

	if _capture != "" and _temps >= _apres:
		var fichier := _capture
		_capture = ""
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(fichier)
		get_tree().quit()
