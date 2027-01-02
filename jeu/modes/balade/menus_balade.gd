class_name MenusBalade
extends Node
## Les fenêtres devant le jeu arrêté : la pause, le matériel pendant un essai, et le bouton « retour » du téléphone.

const MENU := "res://interface/menus/menu_principal.tscn"
const GARAGE := "res://garage/garage.tscn"
const GARDER := "Garder ce montage"
const RETOUR_GARAGE := "Retour au garage"

var pause := MenuPause.new()
var materiel: ListeMateriel              # seulement pendant un essai
var _caches: Array[CanvasLayer] = []     # ce que les réglages cachent
var _jeu: Balade


## Les fenêtres se placent dans le mode, comme les autres (les réglages les cachent tous ensemble).
func _init(jeu: Balade) -> void:
	_jeu = jeu
	jeu.add_child(pause)
	pause.reprendre.connect(mettre_en_pause.bind(false))
	pause.reparer.connect(_reparer)
	pause.reglages_ouverts.connect(_cacher_l_ecran)
	pause.quitter.connect(func() -> void: get_tree().quit())
	pause.menu_principal.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file(MENU))
	pause.revenir_au_depart.connect(func() -> void:
		jeu.placer_au_depart()
		jeu.camera.suivre(jeu.moto, 1.0)
		mettre_en_pause(false))
	jeu.get_tree().quit_on_go_back = false          # le bouton « retour » du téléphone met en pause
	if ReglagesJoueur.actuels().en_essai:
		_creer_materiel()


func mettre_en_pause(oui: bool) -> void:
	_jeu.boutons.relacher()
	pause.visible = oui
	get_tree().paused = oui
	if oui:
		_jeu.chutes.ralenti.arreter()
		pause.montrer_reparer(_casse().abimee())
		_jeu.garder_distance()


func _casse() -> CasseScooter:
	return _jeu.moto.get_node("Casse")


## Encore par terre, il se relève d'abord.
func _reparer() -> void:
	mettre_en_pause(false)
	_casse().reparer()
	if _jeu.moto.a_terre:
		_jeu.chutes.finir()


## Pendant un essai : un bouton en haut, et la liste de ce qui est sur le scooter.
func _creer_materiel() -> void:
	var r := ReglagesJoueur.actuels()
	var ouvrir := StyleMenu.bouton("ESSAI : MATÉRIEL (%d)" % r.pieces_essai.size(), montrer_materiel, 200)
	ouvrir.position = Vector2(462, 20)           # à droite de la carte et du chrono
	ouvrir.custom_minimum_size.y = 56
	ouvrir.add_theme_font_size_override("font_size", 17)
	for etat: String in ["normal", "hover"]:
		ouvrir.add_theme_stylebox_override(etat, StyleMenu.boite(Color(StyleMenu.ROSE, 0.85), 10))
	_jeu.compteur.add_child(ouvrir)
	materiel = ListeMateriel.new()
	_jeu.add_child(materiel)
	materiel.fermee.connect(func() -> void: get_tree().paused = false)
	materiel.choisi.connect(func(bouton: String) -> void:
		if bouton == GARDER:
			r.pieces_montees = r.pieces_essai.duplicate()
			r.enregistrer()
		else:
			get_tree().change_scene_to_file(GARAGE))


func montrer_materiel() -> void:
	var r := ReglagesJoueur.actuels()
	_jeu.boutons.relacher()
	_jeu.garder_distance()
	get_tree().paused = true
	var choix: Array[String] = [RETOUR_GARAGE]
	if not Ameliorations.memes(r.pieces_essai, r.pieces_montees):
		choix.push_front(GARDER)
	materiel.ouvrir(r.pieces_essai, r.pieces_montees, choix)


## Pendant les réglages : plus de compteur ni de boutons, seulement le jeu. Puis chacun revient comme il était.
func _cacher_l_ecran(oui: bool) -> void:
	if oui:
		_caches.assign(_jeu.get_children().filter(func(n: Node) -> bool: return n is CanvasLayer and n != pause and (n as CanvasLayer).visible))
	for c: CanvasLayer in _caches:
		c.visible = not oui
	if not oui:
		_caches.clear()
		_jeu.appliquer_ecran()


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_WM_GO_BACK_REQUEST and BoutonRetour.est_un_nouvel_appui():
		var fenetre := _jeu.fenetre_ouverte()
		if fenetre != null:
			fenetre.call("fermer")
		elif _jeu.camera.libre and not get_tree().paused:
			_jeu.vue.regarder_librement(false)
		elif not pause.fermer_options():
			mettre_en_pause(not get_tree().paused)
	elif quoi == NOTIFICATION_APPLICATION_PAUSED and _jeu.fenetre_ouverte() == null:          # appel reçu, écran éteint...
		mettre_en_pause(true)
