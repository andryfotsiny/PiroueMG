class_name PageReglages
extends PanneauMenu
## Les réglages, en cinq onglets. Chaque choix est appliqué et gardé tout de suite.
## Pendant une balade, le jeu reste visible derrière, assombri (un flou coûterait des images par seconde).

const ONGLETS: Array[String] = ["Caméra", "Conduite", "Commandes", "Graphismes", "Son"]
const NON_OUI: Array[String] = ["Non", "Oui"]
const VOILE := Color(StyleMenu.FOND, 0.55)
const LARGE_TEXTE := 400.0
const ENCORE := 3.0                      # s pour appuyer une deuxième fois sur « Réinitialiser »
const REINITIALISER := "Réinitialiser"
const TEXTES_EFFETS := {
	"ombres": "L'ombre du scooter, des maisons et des arbres au soleil.",
	"ombres_douces": "Le bord des ombres est doux.\nNon : un bord net, moins de travail pour le téléphone.",
	"ombres_decor": "Sur la RN7, l'ombre des arbres et des maisons passe sur toi et sur les murs.\nNon : une ombre dessinée au sol, presque gratuite.",
	"route_usee": "Sur la RN7, le goudron a des plaques, des fissures et des bords cassés, et la terre des traces de roues.\nTu ne les sens pas en roulant.",
	"plantes": "Sur la RN7, de l'herbe haute et des arbustes au bord de la route.\nLe soleil passe à travers les feuilles.",
	"reflets": "Le ciel et le décor se reflètent dans le plastique et le chrome.",
	"modele": "Le scooter et le pilote ont toutes leurs petites formes.\nNon : un peu plus simples, comme en Base et Moyen.",
	"retroviseurs": "En vue guidon, tu vois la route derrière toi dans les rétroviseurs.",
	"lueurs": "Les phares et les lampes brillent autour d'eux.",
	"fumee": "Un peu de fumée sort du pot.",
	"poussiere": "La roue arrière lève de la poussière sur la terre.",
	"contact": "Une ombre douce sous les roues : le scooter semble bien posé.",
	"relief": "Les briques et le béton ont du relief.",
	"lissage": "Les bords des objets sont lisses, sans escaliers.",
}

const ESSAIS := {                        # voie du son -> ce qu'on entend quand on lâche son curseur, et sa force en dB comme en roulant
	"Moteur": [preload("res://moto/moteur/sons/moteur_3000.wav"), -3.0],
	"Vent": [preload("res://moto/moteur/sons/vent.wav"), -1.0],
	"Chocs": [preload("res://moto/moteur/sons/choc.wav"), -5.0],
}
const DUREE_ESSAI := 1.2                 # s

static var _dernier_onglet := 0          # on retrouve l'onglet qu'on a quitté

var lignes: Dictionary[String, LigneReglage] = {}      # nom -> ligne de l'onglet ouvert
var onglets: Array[Button] = []
var remettre: Button

var _reglages := ReglagesJoueur.actuels()
var _liste := VBoxContainer.new()
var _defile := ScrollContainer.new()
var _titre_texte := StyleMenu.etiquette("", 28, StyleMenu.TEXTE, true)
var _texte := StyleMenu.etiquette("", 25, StyleMenu.TEXTE_DOUX.lightened(0.35))
var _poids := StyleMenu.etiquette("", 25, BoutonsTactiles.JAUNE)
var _images := StyleMenu.etiquette("", 25, StyleMenu.VERT)
var _placement: PlacerTouches
var _onglet := 0
var _essai := AudioStreamPlayer.new()    # le jeu est en pause, donc muet : on fait entendre le réglage ici
var _reste_essai := 0.0
var _attente := 0.0                      # s qui restent pour confirmer


## sur_le_jeu : le jeu se voit derrière.
func _init(sur_le_jeu := false) -> void:
	super("RÉGLAGES")
	if sur_le_jeu:
		fond.color = VOILE


func _ready() -> void:
	contenu.add_theme_constant_override("separation", 10)
	var barre := HBoxContainer.new()
	barre.add_theme_constant_override("separation", 10)
	contenu.add_child(barre)
	for i in ONGLETS.size():
		var b := _bouton_onglet(ONGLETS[i])
		b.pressed.connect(ouvrir_onglet.bind(i))
		onglets.append(b)
		barre.add_child(b)
	var corps := HBoxContainer.new()
	corps.add_theme_constant_override("separation", 30)
	corps.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contenu.add_child(corps)
	_defile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_defile.scroll_deadzone = 14
	corps.add_child(_defile)
	_liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_liste.add_theme_constant_override("separation", 6)
	_defile.add_child(_liste)
	corps.add_child(_explication())
	var bas := HBoxContainer.new()
	contenu.add_child(bas)
	remettre = StyleMenu.bouton(REINITIALISER, _demander_remettre, 330)
	bas.add_child(remettre)
	var vide := Control.new()
	vide.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bas.add_child(vide)
	retour.reparent(bas, false)
	add_child(_essai)
	ouvrir_onglet(_dernier_onglet)


func _process(dt: float) -> void:
	_images.text = "%d images par seconde" % roundi(Engine.get_frames_per_second())
	if _reste_essai > 0.0:
		_reste_essai -= dt
		if _reste_essai <= 0.0:
			_essai.stop()
	if _attente > 0.0:
		_attente -= dt
		if _attente <= 0.0:
			remettre.text = REINITIALISER


func ouvrir_onglet(i: int) -> void:
	_onglet = i
	_dernier_onglet = i
	_attente = 0.0
	remettre.text = REINITIALISER
	for k in onglets.size():
		onglets[k].set_pressed_no_signal(k == i)
	for l: LigneReglage in lignes.values():
		_liste.remove_child(l)
		l.queue_free()
	lignes.clear()
	_defile.scroll_vertical = 0
	match ONGLETS[i]:
		"Caméra": _camera()
		"Conduite": _conduite()
		"Commandes": _commandes()
		"Graphismes": _graphismes()
		"Son": _son()
	_images.visible = ONGLETS[i] == "Graphismes"
	_montrer()
	_expliquer(lignes.values()[0])


func _camera() -> void:
	var angle := LigneReglage.new("Angle de vue", "Étroit : tout semble plus gros et plus calme.\nLarge : tu vois plus de route, et la vitesse semble plus forte.")
	angle.avec_curseur(func() -> float: return _reglages.angle_de_vue, ["Étroit", "Large"])
	angle.choisi.connect(func(v: float) -> void: _reglages.angle_de_vue = v)
	_ajouter(angle)
	_choix("Distance", "À quelle distance la caméra suit le scooter.\nProche : le plus réaliste.\nLoin : tu vois mieux la route.",
			["Proche", "Normale", "Loin"], "distance_camera")
	_choix("Hauteur", "La hauteur de la caméra derrière le scooter.\nBasse : la route semble aller plus vite.",
			["Basse", "Normale", "Haute"], "hauteur_camera")
	_choix("Mouvement", "La caméra bouge quand tu freines, accélères ou tournes.\nMal au cœur ? Choisis Doux ou Non.",
			["Non", "Doux", "Fort"], "mouvement_camera")
	_choix("Secousses", "L'image tremble un peu quand tu roules vite.", ["Non", "Petites", "Fortes"], "vibration")


func _conduite() -> void:
	_choix("Niveau", "Débutant : tu tombes seulement dans un choc fort.\nRéaliste : tu tombes aussi si tu freines ou penches trop.",
			["Débutant", "Réaliste"], "niveau")
	_choix("ABS", "Il empêche les roues de se bloquer quand tu freines fort.\nEn Débutant, il est toujours mis.", NON_OUI, "avec_abs")
	_choix("Ralenti des chutes", "Le jeu ralentit un court moment quand tu es éjecté dans un choc.", NON_OUI, "ralenti")
	_choix("Chiffres de test", "Montre les chiffres de conduite à l'écran, et garde un fichier dans le téléphone.", NON_OUI, "mesures")


func _commandes() -> void:
	_choix("Taille des boutons", "La taille de tous les boutons à l'écran.", ["Petits", "Normaux", "Grands"], "taille_boutons")
	var clair := LigneReglage.new("Transparence des boutons", "0 % : normaux.\n100 % : presque invisibles. Ils marchent toujours.")
	clair.avec_curseur(func() -> float: return _reglages.transparence_boutons)
	clair.choisi.connect(func(v: float) -> void: _reglages.transparence_boutons = v)
	_ajouter(clair)
	var place := LigneReglage.new("Place des boutons", "Glisse chaque bouton où tu veux, change sa taille, montre-le ou cache-le.").avec_page("Ouvrir")
	place.ouverte.connect(_placer_les_touches)
	_ajouter(place)
	var cote := _choix("Côté du gaz", "Le gaz sous ton pouce droit ou gauche. La direction passe de l'autre côté.", ["À droite", "À gauche"], "gaucher", false)
	cote.choisi.connect(func(v: float) -> void: BoutonsTactiles.choisir_cote(_reglages, v > 0.5))
	_choix("Tourner avec", "Volant : avec ton doigt.\nGyroscope : penche le téléphone comme un volant. Le volant disparaît de l'écran.", ["Volant", "Gyroscope"], "gyroscope")
	_choix("Sensibilité", "Douce : il tourne moins au début du geste.\nVive : un petit geste suffit.\nPour le volant et pour le gyroscope.",
			["Douce", "Normale", "Vive"], "sensibilite")


func _graphismes() -> void:
	var details := _choix("Détails", "Base : pour un petit téléphone.\nMoyen : avec les ombres.\nÉlevé : avec les reflets.\nUltra : tout est allumé.\nChange une ligne plus bas : « Au choix ».",
			ReglagesJoueur.NOMS_DETAILS, "details", false)
	details.au_choix = "Au choix"
	details.choisi.connect(func(v: float) -> void: _reglages.choisir_details(int(v)))
	var finesse := LigneReglage.new("Résolution", "La finesse de l'image. Le texte et les boutons restent nets.\nBaisse-la en premier si le jeu ralentit. Très basse : image floue, pour les petits téléphones.")
	var finesses: Array[String] = []
	finesses.assign(ReglagesJoueur.NOMS_RESOLUTION.values())
	finesse.avec_choix(finesses, func() -> int: return _reglages.resolution - ReglagesJoueur.Resolution.TRES_BASSE)
	finesse.choisi.connect(func(v: float) -> void:
		_reglages.resolution = (int(v) + ReglagesJoueur.Resolution.TRES_BASSE) as ReglagesJoueur.Resolution)
	finesse.poids = "lourd"
	_ajouter(finesse)
	_choix("Images/s max", "60 : l'image est régulière et le téléphone chauffe moins.\n120 : plus fluide, si ton écran et ton téléphone le peuvent.",
			["60", "120"], "images_max")
	_choix("Avertir si ça ralentit", "Si le jeu ralentit ou si le téléphone chauffe trop, il te demande s'il faut baisser la résolution et les détails.\nIl ne change rien sans ton oui.",
			NON_OUI, "avertir")
	_choix("Moment", "Rouler le jour ou à la nuit tombante.", ["Jour", "Soir"], "soir")
	_choix("Carte", "La carte de la route, en haut à gauche.\nAuto : toute la route en balade, et une carte ronde pendant le chrono.",
			["Auto", "Complète", "Ronde", "Non"], "carte")
	_choix("Compteur d'images", "Le nombre d'images par seconde, en haut à droite pendant que tu roules.", NON_OUI, "montrer_images")
	var herbe := LigneReglage.new("Herbe", "L'herbe au bord de la route.\nMoins d'herbe : moins de travail pour le téléphone.")
	herbe.avec_choix(["Non", "Peu", "Normale"], func() -> int: return _reglages.herbe_choisie())
	herbe.choisi.connect(func(v: float) -> void: _reglages.changer_herbe(int(v) as ReglagesJoueur.Herbe))
	_ajouter(herbe)
	for effet: String in ReglagesJoueur.EFFETS:
		var l := LigneReglage.new(ReglagesJoueur.EFFETS[effet][0], TEXTES_EFFETS[effet])
		l.poids = ReglagesJoueur.EFFETS[effet][1]
		l.avec_choix(NON_OUI, func() -> int: return int(_reglages.effet(effet)))
		l.choisi.connect(func(v: float) -> void: _reglages.changer_effet(effet, v > 0.5))
		_ajouter(l)


func _son() -> void:
	_volume("Volume général", "Tous les sons du jeu.\n0 % : silence.", "volume", "Moteur")
	_volume("Moteur", "Le bruit du moteur et du pot.", "volume_moteur", "Moteur")
	_volume("Vent", "Le bruit du vent quand tu roules vite.", "volume_vent", "Vent")
	_volume("Chocs", "Le bruit quand le scooter ou le pilote tape quelque chose.", "volume_chocs", "Chocs")


func _volume(nom: String, texte: String, propriete: String, voie: String) -> void:
	var l := LigneReglage.new(nom, texte).avec_curseur(func() -> float: return _reglages.get(propriete))
	l.choisi.connect(func(v: float) -> void:
		_reglages.set(propriete, v)
		_reglages.appliquer(get_viewport()))
	l.lachee.connect(_faire_entendre.bind(voie))
	_ajouter(l)


func _faire_entendre(voie: String) -> void:
	_essai.stream = ESSAIS[voie][0]
	_essai.volume_db = ESSAIS[voie][1]
	_essai.bus = voie
	_essai.play()
	_reste_essai = DUREE_ESSAI


## Une ligne « < valeur > » branchée sur une propriété de ReglagesJoueur (un numéro, ou oui / non).
func _choix(nom: String, texte: String, noms: Array[String], propriete: String, ecrire := true) -> LigneReglage:
	var l := LigneReglage.new(nom, texte).avec_choix(noms, func() -> int: return int(_reglages.get(propriete)))
	if ecrire:
		var oui_non := typeof(_reglages.get(propriete)) == TYPE_BOOL
		l.choisi.connect(func(v: float) -> void: _reglages.set(propriete, v > 0.5 if oui_non else int(v)))
	_ajouter(l)
	return l


func _ajouter(l: LigneReglage) -> void:
	lignes[l.nom] = l
	l.touchee.connect(_expliquer.bind(l))
	l.lachee.connect(_changer)
	_liste.add_child(l)


## Un réglage vient de changer.
func _changer() -> void:
	_garder()
	_montrer()


func _montrer() -> void:
	for l: LigneReglage in lignes.values():
		l.montrer()


func _expliquer(l: LigneReglage) -> void:
	for autre: LigneReglage in lignes.values():
		autre.choisir(autre == l)
	_titre_texte.text = l.nom.to_upper()
	_texte.text = l.texte
	_poids.visible = l.poids in ["moyen", "lourd"]
	_poids.text = "%s pour le téléphone" % l.poids.capitalize()


## Un seul appui par erreur ne perd pas les réglages : il en faut deux.
func _demander_remettre() -> void:
	if _attente <= 0.0:
		_attente = ENCORE
		remettre.text = "Appuie encore"
		return
	_attente = 0.0
	remettre.text = REINITIALISER
	var neufs := ReglagesJoueur.new()
	match ONGLETS[_onglet]:
		"Caméra": _copier(neufs, ["angle_de_vue", "distance_camera", "hauteur_camera", "mouvement_camera", "vibration"])
		"Conduite": _copier(neufs, ["niveau", "avec_abs", "ralenti", "mesures"])
		"Commandes":
			_copier(neufs, ["taille_boutons", "transparence_boutons", "gaucher", "gyroscope", "sensibilite"])
			_reglages.touches_cachees.clear()
			_reglages.places.clear()
			_reglages.tailles.clear()
		"Graphismes":
			_reglages.effets.clear()
			_copier(neufs, ["resolution", "images_max", "avertir", "soir", "herbe", "carte", "montrer_images"])
			_reglages.choisir_details(neufs.details)
		"Son": _copier(neufs, ["volume", "volume_moteur", "volume_vent", "volume_chocs"])
	_changer()


func _copier(neufs: ReglagesJoueur, proprietes: Array[String]) -> void:
	for p: String in proprietes:
		_reglages.set(p, neufs.get(p))


func _placer_les_touches() -> void:
	_placement = PlacerTouches.new()
	add_child(_placement)


## Le bouton « retour » ferme d'abord la page des touches.
func fermer() -> void:
	if is_instance_valid(_placement) and not _placement.is_queued_for_deletion():
		_placement.fermer()
	else:
		super()


func _bouton_onglet(nom: String) -> Button:
	var b := StyleMenu.bouton(nom, func() -> void: pass)
	b.toggle_mode = true
	b.custom_minimum_size.y = 60
	b.add_theme_font_size_override("font_size", 30)
	b.add_theme_color_override("font_color", StyleMenu.TEXTE_DOUX)
	b.add_theme_color_override("font_pressed_color", StyleMenu.TEXTE)
	b.add_theme_color_override("font_hover_pressed_color", StyleMenu.TEXTE)
	for etat: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var boite := StyleMenu.boite(Color.TRANSPARENT, 14)
		if etat.ends_with("pressed"):
			boite.border_color = StyleMenu.ROSE
			boite.border_width_bottom = 6
		b.add_theme_stylebox_override(etat, boite)
	return b


## À droite : ce que fait la ligne choisie.
func _explication() -> Control:
	var cadre := PanelContainer.new()
	cadre.custom_minimum_size.x = LARGE_TEXTE
	cadre.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var boite := StyleMenu.boite(LigneReglage.FOND, 22)
	boite.border_color = StyleMenu.ROSE
	boite.border_width_left = 6
	cadre.add_theme_stylebox_override("panel", boite)
	var colonne := VBoxContainer.new()
	colonne.add_theme_constant_override("separation", 12)
	cadre.add_child(colonne)
	_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for l: Label in [_titre_texte, _texte, _poids, _images]:
		colonne.add_child(l)
	return cadre
