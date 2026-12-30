extends Node3D
## Le garage : le scooter posé sur un banc d'essai, dans une salle simple, et l'écran des améliorations par-dessus.
##
## Au banc, la roue arrière tourne sur des rouleaux qui freinent comme l'air et le sol de la vraie route.

enum Etape { REPOS, DEMARRE, PLEIN_GAZ, FREINE }

const MENU := "res://interface/menus/menu_principal.tscn"
const BASE := preload("res://moto/physique/moto_simple.tres")
const SCENE_MOTO := preload("res://moto/moto.tscn")
const DUREE_DEMARRAGE := 1.6             # s : le moteur prend et se calme avant le plein gaz
const VISEE := Vector3(0, 0.45, 0.0)
const RECUL_CAMERA := 3.7
const TOUR_PAR_PIXEL := 0.006

var moto: MotoPhysique
var moteur: MoteurScooter
var visuel: MotoVisuel
var page: PageAmeliorer
var salle := SalleGarage.new()
var etape := Etape.REPOS
var banc: BancEssai

var _reglages := ReglagesJoueur.actuels()
var _camera := Camera3D.new()
var _angle := -2.45                      # radians autour du scooter : de l'arrière, côté moteur
var _depuis := 0.0
var _nom_essai := ""


func _ready() -> void:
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


func _monter(montage: Array[String]) -> void:
	moto.reglages = Ameliorations.appliquer(BASE, montage)
	visuel.mouvements.plongee = moto.reglages.plongee


func _creer_interface() -> void:
	var couche := CanvasLayer.new()
	add_child(couche)
	var ecran := Control.new()
	ecran.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ecran.gui_input.connect(_tourner_autour)
	couche.add_child(ecran)
	page = PageAmeliorer.new(BASE)
	page.essai_demande.connect(lancer_essai)
	page.arret_demande.connect(func() -> void: _changer_etape(Etape.FREINE))
	page.montage_change.connect(func() -> void: _monter(_reglages.pieces_montees))
	page.quitter.connect(_quitter)
	ecran.add_child(page)


## Le scooter est un peu au-dessus du milieu : les cartes prennent le bas de l'écran.
func _placer_camera() -> void:
	_camera.position = VISEE + Vector3(sin(_angle), 0.36, -cos(_angle)) * RECUL_CAMERA
	_camera.look_at(VISEE)
	_camera.v_offset = -0.24 if etape == Etape.REPOS else 0.0


func _tourner_autour(event: InputEvent) -> void:
	var geste := event as InputEventMouseMotion
	if geste != null and geste.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_angle += geste.relative.x * TOUR_PAR_PIXEL
		_placer_camera()


## Un essai se fait avec les pièces demandées, sans les monter pour de bon.
func lancer_essai(montage: Array[String], nom: String) -> void:
	if etape != Etape.REPOS:
		return
	_monter(montage)
	_nom_essai = nom
	page.resultat.text = ""
	banc = BancEssai.new()
	moteur.demarrer()
	_changer_etape(Etape.DEMARRE)


func _changer_etape(nouvelle: Etape) -> void:
	etape = nouvelle
	_depuis = 0.0
	page.montrer_essai(etape != Etape.REPOS, _nom_essai)
	_placer_camera()
	moto.gaz = 1.0 if etape == Etape.PLEIN_GAZ else 0.0
	moto.frein = etape == Etape.FREINE
	visuel.freiner(moto.frein)
	if etape == Etape.REPOS:
		moteur.couper()
		_monter(_reglages.pieces_montees)


## Appelé à chaque pas de la conduite, juste après le calcul de la vitesse.
func _noter(vitesse: float) -> void:
	if etape != Etape.PLEIN_GAZ:
		return
	banc.noter(vitesse, get_physics_process_delta_time())
	if banc.fini:
		page.resultat.text = ("%s : %.0f km/h, 0 à 60 en %.1f s" % [_nom_essai, banc.pointe * 3.6, banc.temps_60]).replace(".", ",")
		_changer_etape.call_deferred(Etape.FREINE)


func _physics_process(dt: float) -> void:
	_depuis += dt
	if etape == Etape.DEMARRE and _depuis >= DUREE_DEMARRAGE:
		_changer_etape(Etape.PLEIN_GAZ)
	elif etape == Etape.FREINE and moto.vitesse <= 0.0 and _depuis > 0.6:
		_changer_etape(Etape.REPOS)


func _process(dt: float) -> void:
	for rouleau: MeshInstance3D in salle.rouleaux:
		rouleau.rotate_y(-moto.vitesse / SalleGarage.RAYON_ROULEAU * dt)
	if etape != Etape.REPOS:
		page.montrer_compteur(moto.vitesse * 3.6, moteur.tours, banc.chrono, etape == Etape.FREINE)


func _quitter() -> void:
	get_tree().change_scene_to_file(MENU)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_quitter()


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_WM_GO_BACK_REQUEST and BoutonRetour.est_un_nouvel_appui():
		_quitter()
