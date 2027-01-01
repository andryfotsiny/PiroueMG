extends Control
## Le menu principal : grandes cartes en haut, boutons en bas.
## Les cartes montrent des photos choisies par Michel (voir docs/CREDITS.md), la galerie des images du jeu.

const GARAGE := "res://garage/garage.tscn"
const IMAGE_BALADE := preload("res://interface/menus/images/cartes/balade.webp")
const IMAGE_RANDONNEE := preload("res://interface/menus/images/cartes/randonnee.webp")
const IMAGE_COURSE := preload("res://interface/menus/images/cartes/course.webp")
const IMAGE_GARAGE := preload("res://interface/menus/images/cartes/garage.webp")
const IMAGE_MULTIJOUEUR := preload("res://interface/menus/images/cartes/multijoueur.webp")
const CAPTURES: Array[Texture2D] = [
	preload("res://interface/menus/images/balade.webp"),
	preload("res://interface/menus/images/randonnee.webp"),
	preload("res://interface/menus/images/course.webp"),
	preload("res://interface/menus/images/garage.webp"),
	preload("res://interface/menus/images/multijoueur.webp"),
]
const ESPACE := 12

var cartes := {}                # titre -> carte
var _page: PanneauMenu


func _ready() -> void:
	ReglagesJoueur.actuels().en_essai = false      # l'essai sur la route est fini
	ReglagesJoueur.actuels().appliquer(get_viewport())
	get_tree().quit_on_go_back = false          # « retour » ferme d'abord la page ouverte
	var fond := ColorRect.new()
	fond.color = StyleMenu.FOND
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fond)
	var marges := MarginContainer.new()
	marges.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for cote: String in ["left", "right"]:
		marges.add_theme_constant_override("margin_" + cote, 70)      # place pour la caméra du téléphone
	marges.add_theme_constant_override("margin_top", 16)
	marges.add_theme_constant_override("margin_bottom", 26)
	add_child(marges)
	var colonne := _boite(VBoxContainer.new())
	marges.add_child(colonne)
	colonne.add_child(_titre())
	colonne.add_child(_grandes_cartes())
	colonne.add_child(_petites_cartes())
	_montrer_pilote()


func _boite(b: BoxContainer) -> BoxContainer:
	b.add_theme_constant_override("separation", ESPACE)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return b


func _titre() -> Control:
	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 0)
	ligne.add_child(StyleMenu.etiquette("PIROUE", 60, StyleMenu.TEXTE, true))
	ligne.add_child(StyleMenu.etiquette("MG", 60, StyleMenu.ROSE, true))
	return ligne


func _grandes_cartes() -> Control:
	var ligne := _boite(HBoxContainer.new())
	var balade := _ajouter(ligne, CarteMenu.creer("BALADE", IMAGE_BALADE, 54), _choisir_carte.bind("balade"))
	balade.sous_titre = "La cour ou la RN7"
	var droite := _boite(VBoxContainer.new())
	ligne.add_child(droite)
	var haut := _boite(HBoxContainer.new())
	droite.add_child(haut)
	_ajouter(haut, CarteMenu.creer("RANDONNÉE", IMAGE_RANDONNEE, 30, true))
	var course := _ajouter(haut, CarteMenu.creer("COURSE", IMAGE_COURSE, 30), _choisir_carte.bind("course"))
	course.sous_titre = "Feu et chrono"
	var bas := _boite(HBoxContainer.new())
	droite.add_child(bas)
	var garage := _ajouter(bas, CarteMenu.creer("GARAGE", IMAGE_GARAGE, 30), _aller.bind("GARAGE", GARAGE))
	garage.sous_titre = "Améliore ton scooter"
	_ajouter(bas, CarteMenu.creer("MULTIJOUEUR", IMAGE_MULTIJOUEUR, 30, true))
	return ligne


func _petites_cartes() -> Control:
	var ligne := _boite(HBoxContainer.new())
	ligne.size_flags_vertical = Control.SIZE_FILL
	ligne.custom_minimum_size.y = 112
	_ajouter(ligne, CarteMenu.creer_simple("PILOTE", "pilote"), func() -> void: _ouvrir(PagePilote.new()))
	_ajouter(ligne, CarteMenu.creer_simple("GALERIE", "galerie"), func() -> void:
		_ouvrir(PageGalerie.new(CAPTURES)))
	_ajouter(ligne, CarteMenu.creer_simple("RÉGLAGES", "options"), func() -> void: _ouvrir(PageReglages.new()))
	_ajouter(ligne, CarteMenu.creer_simple("QUITTER", "quitter"), func() -> void: get_tree().quit())
	return ligne


func _ajouter(parent: Control, carte: CarteMenu, action := Callable()) -> CarteMenu:
	cartes[carte.titre] = carte
	if action.is_valid():
		carte.pressed.connect(action)
	parent.add_child(carte)
	return carte


func _montrer_pilote() -> void:
	var nom := ReglagesJoueur.actuels().nom_pilote
	(cartes["PILOTE"] as CarteMenu).changer_sous_titre(
			"Écris ton nom" if nom == ReglagesJoueur.NOM_PILOTE else nom)


func _ouvrir(page: PanneauMenu) -> void:
	_page = page
	page.ferme.connect(func() -> void:
		_page = null
		_montrer_pilote())
	add_child(page)


func _choisir_carte(mode: String) -> void:
	var page := PageCartes.new(mode)
	page.choisie.connect(func(carte: CarteParcours) -> void:
		var longueur := int(carte.parcours.get("piste", 0))
		if longueur > 0:
			ReglagesJoueur.actuels().longueur_piste = longueur
			ReglagesJoueur.actuels().enregistrer()
		carte.charger()
		await RenderingServer.frame_post_draw
		get_tree().change_scene_to_file(carte.parcours["scene"]))
	_ouvrir(page)


func _aller(titre: String, scene: String) -> void:
	var carte := cartes[titre] as CarteMenu
	carte.disabled = true
	carte.changer_sous_titre("Chargement...")
	await RenderingServer.frame_post_draw       # le mot s'affiche avant que le chargement occupe le téléphone
	get_tree().change_scene_to_file(scene)


func _retour() -> void:
	if _page != null:
		_page.fermer()
	else:
		get_tree().quit()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_retour()


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_WM_GO_BACK_REQUEST and BoutonRetour.est_un_nouvel_appui():
		_retour()
