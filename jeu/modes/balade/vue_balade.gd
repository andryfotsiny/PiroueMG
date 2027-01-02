class_name VueBalade
extends Node
## Ce que le joueur choisit de voir : derrière, guidon ou vue libre, et ses réglages de caméra.
## Les mouvements de la caméra sont dans camera_suivi.gd, l'écran de la vue libre dans VueLibre.

const COMMANDES_LIBRES: Array[String] = ["volant", "gaz", "frein_arriere", "frein_avant", "recul"]      # en vue libre

var ecran := VueLibre.new()
var _jeu: Balade


## L'écran se place dans le mode, comme les autres (les réglages les cachent tous ensemble).
func _init(jeu: Balade) -> void:
	_jeu = jeu
	jeu.add_child(ecran)
	ReglagesJoueur.actuels().camera_changee.connect(regler)
	ecran.fermer.connect(regarder_librement.bind(false))
	ecran.sur_une_touche = func(place: Vector2) -> bool: return jeu.boutons.touche_sous(place) != ""


func brancher_camera() -> void:
	regler()
	_jeu.moto.cogne.connect(_jeu.camera.cogner)
	ecran.tourner.connect(_jeu.camera.tourner_librement)
	ecran.zoomer.connect(_jeu.camera.zoomer)
	ecran.paysage_choisi.connect(_jeu.camera.regarder_paysage)
	_jeu.camera.suivre(_jeu.moto, 1.0)


func regler() -> void:
	var camera := _jeu.camera
	if camera == null:
		return
	var r := ReglagesJoueur.actuels()
	camera.hauteur_choisie = r.hauteur_camera
	camera.vibration = r.vibration
	camera.mouvement = r.mouvement_camera
	camera.distance_choisie = r.distance_camera
	camera.ouverture = r.ouverture_vue()
	if get_tree().paused and not _jeu.moto.a_terre:      # le changement se voit derrière le menu
		camera.suivre(_jeu.moto, 1.0)


func changer() -> void:
	if _jeu.moto.a_terre:                  # pas de vue guidon par terre
		return
	_jeu.camera.guidon = not _jeu.camera.guidon
	_jeu.visuel.vue_guidon(_jeu.camera.guidon)
	_jeu.camera.suivre(_jeu.moto, 1.0)


## Vue libre : on tourne la caméra d'un doigt, et on continue à rouler. Il ne reste que la direction, le gaz, les freins et ARRIÈRE ;
## DÉMARRER aussi quand le moteur est coupé.
func _commandes_libres() -> Array[String]:
	return COMMANDES_LIBRES if _jeu.moteur.allume else COMMANDES_LIBRES + (["moteur"] as Array[String])


func regarder_librement(oui: bool) -> void:
	if oui and _jeu.moto.a_terre:          # par terre, la caméra suit le pilote
		return
	_jeu.boule = false
	var boutons := _jeu.boutons
	if oui != _jeu.camera.libre:           # les touches passent d'un écran à l'autre, sans lâcher celles qu'on tient
		boutons.reparent(ecran if oui else _jeu.compteur, false)
		if oui:
			ecran.move_child(boutons, 0)
	boutons.garder_le_doigt = oui
	boutons.montrer_seulement(_commandes_libres() if oui else ([] as Array[String]))
	_jeu.compteur.visible = not oui
	ecran.ouvrir(oui)
	_jeu.visuel.vue_guidon(_jeu.camera.guidon and not oui)
	if oui:
		_jeu.camera.commencer_libre(_jeu.moto)
	else:
		_jeu.camera.libre = false
	_jeu.camera.suivre(_jeu.moto, 1.0)


## À chaque calcul, appelé par le mode.
func suivre() -> void:
	if not _jeu.camera.libre:
		return
	ecran.afficher_vitesse(_jeu.moto.vitesse)
	if _jeu.boutons.seulement != _commandes_libres():
		_jeu.boutons.montrer_seulement(_commandes_libres())
