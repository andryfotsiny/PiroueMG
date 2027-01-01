extends Node3D
## Le garage : le scooter posé sur un banc d'essai, dans une salle simple, et l'écran des améliorations par-dessus.
##
## Au banc, le gaz n'est jamais automatique : même touche GAZ qu'en balade, à la place choisie dans les options.
## La roue arrière tourne sur des rouleaux qui freinent comme l'air et le sol de la vraie route.

enum Etape { REPOS, DEMARRE, LIBRE, FREINE }     # LIBRE : c'est le joueur qui tient le gaz

const PISTE := "res://modes/course/course.tscn"
const MENU := "res://interface/menus/menu_principal.tscn"
const SCENE_MOTO := preload("res://moto/moto.tscn")
const DUREE_DEMARRAGE := 1.6             # s : le moteur prend et se calme au ralenti
const VISEE := Vector3(0, 0.45, 0.0)
const RECUL_CAMERA := 3.7
const TOUR_PAR_PIXEL := 0.006
const ANGLE_MOTEUR := -2.45              # radians autour du scooter : de l'arrière, côté moteur
const ANGLE_POT := 2.35                  # de l'arrière, côté pot
const VISEE_POT := Vector3(0.18, 0.36, 0.42)
const RECUL_POT := 2.35
const DUREE_CAMERA := 0.7
const DECALAGE_COTES := 0.27              # m : la fiche des cotes couvre la droite, on décale l'image
const MARGE_COURBE := Vector2(70, 18)
const DIRECT_PAR_SECONDE := 8.0          # mises à jour des mesures : plus vite, on ne peut pas les lire

var base := MotoChoisie.fiche.route
var moto: MotoPhysique
var moteur: MoteurScooter
var visuel: MotoVisuel
var page: PageAmeliorer
var salle := SalleGarage.new()
var etape := Etape.REPOS
var banc: BancEssai                      # le départ en cours
var boutons := BoutonsTactiles.new()
var courbe := CourbeCouple.new()
var meilleur_temps := 0.0                # s de 0 à 60 : le meilleur départ de l'essai (0 = aucun)
var pointe := 0.0                        # m/s

var _reglages := ReglagesJoueur.actuels()
var _camera := Camera3D.new()
var _angle := ANGLE_MOTEUR
var _pres := 0.0                         # 0 = le scooter entier, 1 = tout près du pot
var _vers_pot := false
var _camera_bouge: Tween
var _depuis := 0.0
var _nom_essai := ""
var _acceleration := 0.0                 # m/s², un peu lissée
var _vitesse_avant := 0.0
var _attente := 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # le scooter y reste sur place
	ActionsClavier.installer()
	_reglages.en_essai = false
	_reglages.appliquer(get_viewport())
	get_tree().quit_on_go_back = false
	add_child(salle)
	salle.construire(_reglages.effet("ombres"))
	moto = SCENE_MOTO.instantiate()
	moto.sur_banc = true
	add_child(moto)
	moteur = moto.get_node("Moteur")
	visuel = moto.get_node("Visuel")
	visuel.sur_banc = true
	visuel.pilote.visible = false
	visuel.choisir_reflets(_reglages.effet("reflets"), false)
	visuel.afficher_total(_reglages.distance_totale)
	(moto.get_node("Effets") as EffetsScooter).choisir_effets(_reglages.effet("fumee"), false, _reglages.effet("contact"), false)
	moto.vitesse_changee.connect(_noter)
	_monter(_reglages.pieces_montees)
	_creer_interface()
	_camera.fov = 34.0
	add_child(_camera)
	_placer_camera()


## « en_mouvement » : on voit l'ancien échappement partir et le nouveau arriver.
func _monter(montage: Array[String], en_mouvement := false) -> void:
	var pot := Echappements.monte(montage)
	if en_mouvement:
		visuel.echappement.remplacer(pot)
	else:
		visuel.echappement.montrer(pot)
	moto.reglages = Ameliorations.appliquer(base, montage)
	visuel.mouvements.plongee = moto.reglages.plongee


func _creer_interface() -> void:
	var couche := CanvasLayer.new()
	add_child(couche)
	var ecran := Control.new()
	ecran.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ecran.gui_input.connect(_tourner_autour)
	couche.add_child(ecran)
	page = PageAmeliorer.new(base)
	page.essai_demande.connect(lancer_essai)
	page.depart_demande.connect(_partir_rouler)
	page.arret_demande.connect(_arreter)
	page.montage_change.connect(func() -> void: _monter(_reglages.pieces_montees, true))
	page.piece_regardee.connect(_regarder)
	page.quitter.connect(_quitter)
	ecran.add_child(page)
	ecran.add_child(courbe)
	boutons.seulement = ["gaz"]
	ecran.add_child(boutons)
	_montrer_gaz(false)
	courbe.visible = false
	page.rouvrir(_reglages.piece_regardee)
	_reglages.piece_regardee = ""


## « Essayer » : on part tout de suite avec ce montage, sans le monter pour de bon.
func _partir_rouler(montage: Array[String], piece: String) -> void:
	_reglages.commencer_essai(montage, piece)
	boutons.relacher()
	get_tree().change_scene_to_file(PISTE)


func _montrer_gaz(oui: bool) -> void:
	boutons.relacher()
	boutons.visible = oui
	boutons.set_process_input(oui)


## La courbe se met en bas à gauche, ou à droite si la touche GAZ est à cette place (gaucher).
func _placer_courbe() -> void:
	boutons.eviter = page.performances.get_global_rect()
	boutons.queue_redraw()
	var ecran := get_viewport().get_visible_rect().size
	var bas := ecran.y - MARGE_COURBE.y - CourbeCouple.TAILLE.y
	courbe.position = Vector2(MARGE_COURBE.x, bas)
	if boutons.rectangle("gaz").intersects(courbe.get_rect()):
		courbe.position.x = ecran.x - MARGE_COURBE.x - CourbeCouple.TAILLE.x


## Le scooter est un peu au-dessus du milieu : les cartes prennent le bas de l'écran.
func _placer_camera() -> void:
	var visee := VISEE.lerp(VISEE_POT, _pres)
	_camera.position = visee + Vector3(sin(_angle), 0.36, -cos(_angle)) * lerpf(RECUL_CAMERA, RECUL_POT, _pres)
	_camera.look_at(visee)
	_camera.v_offset = -0.24 if etape == Etape.REPOS else 0.0


## La page montre un échappement : la caméra va de son côté, et il flotte près du scooter s'il n'est pas monté.
func _regarder(id: String) -> void:
	var monte := Echappements.monte(_reglages.pieces_montees)
	visuel.echappement.exposer("" if id == monte else id)
	if (id != "") == _vers_pot:
		return
	_vers_pot = id != ""
	_bouger_camera(ANGLE_POT if _vers_pot else ANGLE_MOTEUR, 1.0 if _vers_pot else 0.0)


func _bouger_camera(angle: float, pres: float) -> void:
	if _camera_bouge != null:
		_camera_bouge.kill()
	var depart := Vector2(_angle, _pres)
	var arrivee := Vector2(_angle + angle_difference(_angle, angle), pres)
	_camera_bouge = create_tween().set_trans(Tween.TRANS_SINE)
	_camera_bouge.tween_method(func(part: float) -> void:
		var place := depart.lerp(arrivee, part)
		_angle = place.x
		_pres = place.y
		_placer_camera(), 0.0, 1.0, DUREE_CAMERA)


func _tourner_autour(event: InputEvent) -> void:
	var geste := event as InputEventMouseMotion
	if not boutons.doigts.is_empty():            # ce doigt tient le gaz
		return
	if geste != null and geste.button_mask & MOUSE_BUTTON_MASK_LEFT:
		if _camera_bouge != null:
			_camera_bouge.kill()
		_angle += geste.relative.x * TOUR_PAR_PIXEL
		_placer_camera()


## Un essai se fait avec les pièces demandées, sans les monter pour de bon.
func lancer_essai(montage: Array[String], nom: String) -> void:
	if etape != Etape.REPOS:
		return
	_monter(montage, true)
	_nom_essai = nom
	page.resultat.text = ""
	meilleur_temps = 0.0
	pointe = 0.0
	banc = BancEssai.new()
	if not visuel.echappement.en_mouvement():
		moteur.demarrer()
	_changer_etape(Etape.DEMARRE)


func _changer_etape(nouvelle: Etape) -> void:
	etape = nouvelle
	_depuis = 0.0
	page.montrer_essai(etape != Etape.REPOS, _nom_essai)
	_placer_camera()
	_montrer_gaz(etape == Etape.LIBRE)
	courbe.visible = etape != Etape.REPOS
	_placer_courbe()
	moto.gaz = 0.0
	moto.frein = etape == Etape.FREINE
	visuel.freiner(moto.frein)
	if etape == Etape.REPOS:
		moteur.couper()
		_monter(_reglages.pieces_montees)
		_regarder(page.choisie if _vers_pot else "")


## Appelé à chaque pas de la conduite, juste après le calcul de la vitesse.
func _noter(vitesse: float) -> void:
	if etape != Etape.LIBRE:
		return
	if vitesse <= 0.0 and moto.gaz <= 0.0:       # arrêté : le chronomètre est prêt pour un nouveau départ
		banc = BancEssai.new()
		return
	banc.noter(vitesse, get_physics_process_delta_time())
	pointe = maxf(pointe, vitesse)
	if banc.temps_60 > 0.0 and (meilleur_temps == 0.0 or banc.temps_60 < meilleur_temps):
		meilleur_temps = banc.temps_60


func _arreter() -> void:
	if pointe > 0.0:
		page.resultat.text = "%s : %.0f km/h" % [_nom_essai, pointe * 3.6]
		if meilleur_temps > 0.0:
			page.resultat.text += ", 0 à 60 en %s" % _secondes(meilleur_temps)
	_changer_etape(Etape.FREINE)


func _secondes(duree: float) -> String:
	return ("%.1f s" % duree).replace(".", ",")


## La ligne sous la vitesse : quoi faire, ou le chronomètre.
func _conseil() -> String:
	match etape:
		Etape.DEMARRE: return "Le moteur démarre..." if moteur.allume else "On monte l'échappement..."
		Etape.FREINE: return "Le scooter freine..."
	if banc.temps_60 > 0.0:
		return "0 à 60 en %s" % _secondes(banc.temps_60)
	return "Tire le GAZ vers le bas" if banc.chrono == 0.0 else _secondes(banc.chrono)


func _physics_process(dt: float) -> void:
	_depuis += dt
	if etape == Etape.DEMARRE and not moteur.allume:      # le nouvel échappement se monte d'abord
		_depuis = 0.0
		if not visuel.echappement.en_mouvement():
			moteur.demarrer()
	if etape == Etape.DEMARRE and _depuis >= DUREE_DEMARRAGE:
		_changer_etape(Etape.LIBRE)
	elif etape == Etape.FREINE and moto.vitesse <= 0.0 and _depuis > 0.6:
		_changer_etape(Etape.REPOS)
	if etape == Etape.LIBRE:
		moto.gaz = Input.get_action_strength("gaz")
	_acceleration = lerpf(_acceleration, (moto.vitesse - _vitesse_avant) / dt, 1.0 - exp(-6.0 * dt))
	_vitesse_avant = moto.vitesse


func _process(dt: float) -> void:
	_camera.h_offset = lerpf(_camera.h_offset, DECALAGE_COTES if page.cotes_visibles() else 0.0, 1.0 - exp(-8.0 * dt))
	for rouleau: MeshInstance3D in salle.rouleaux:
		rouleau.rotate_y(-moto.vitesse / SalleGarage.RAYON_ROULEAU * dt)
	if etape != Etape.REPOS:
		courbe.montrer(moto.reglages, moteur.tours, moteur.gaz_utile())
		_attente -= dt
		if _attente <= 0.0:
			_attente = 1.0 / DIRECT_PAR_SECONDE
			_montrer_direct()
		page.montrer_compteur(moto.vitesse * 3.6, moteur.tours, _conseil(), etape == Etape.FREINE)


func _montrer_direct() -> void:
	var couple := moteur.couple()
	var kmh := moto.vitesse * 3.6
	var litres := moteur.litres_par_heure()
	page.performances.montrer_direct([
		"%.1f N·m" % couple, "%.1f ch" % CourbeMoteur.chevaux(couple, moteur.tours),
		"%.1f m/s²" % (_acceleration + 0.0 if absf(_acceleration) >= 0.05 else 0.0),
		"%.1f L/100 km" % (litres / kmh * 100.0) if kmh > 15.0 else "%.1f L par heure" % litres,
		"%d °C" % roundi(moteur.temperature), moteur.etat()], moteur.temperature > MoteurScooter.CHAUD)


func _quitter() -> void:
	boutons.relacher()
	get_tree().change_scene_to_file(MENU)


## Le bouton « retour » ferme d'abord la fenêtre du matériel.
func _reculer() -> void:
	if page.materiel.visible:
		page.materiel.fermer()
	else:
		_quitter()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_reculer()


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_WM_GO_BACK_REQUEST and BoutonRetour.est_un_nouvel_appui():
		_reculer()
	elif quoi == NOTIFICATION_APPLICATION_PAUSED and etape == Etape.LIBRE:      # appel reçu, écran éteint...
		_arreter()
