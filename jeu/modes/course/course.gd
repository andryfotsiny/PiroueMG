extends "res://modes/balade/balade.gd"
## Mode course : le scooter du garage sur la piste d'essai droite. Tout ce qui roule vient de la balade ;
## le lieu change, et on ajoute le feu de départ, le chrono et la fiche de résultats.

const VOIE := 1.75                       # m à droite du milieu
const LONGUEURS: Array[int] = [500, 300]
const RECUL_DEPART := 0.95               # m : la roue avant est juste derrière la ligne
const PLACE_CHOIX := Vector2(238, 84)
const PLACE_FEU := Vector3(5.2, 0.0, -9.0)
const TOLERANCE_LIGNE := 0.1             # m : on peut serrer le frein et donner du gaz au rouge
const DUREE_FAUX_DEPART := 2.0           # s avant de revenir au départ
const DUREE_BORNE := 2.5                 # s : le temps à une borne reste affiché

var piste: Piste3D
var _mesures := ReglagesPiste.new()
var _choix: Button                       # 300 ou 500 m, à l'arrêt seulement
var _bouton_feu: Button
var _feu := FeuDepart.new()
var _chrono := ChronoCourse.new()
var _fiche := FicheResultats.new()
var _grand_temps: Label                  # le chrono, en grand
var _depart_donne := false               # le feu est vert, le scooter n'a pas encore bougé
var _reaction := 0.0
var _faux_depart := 0.0                  # s avant de revenir au départ, 0 = pas de faux départ
var _message := ""
var _reste_message := 0.0


func _charger_route() -> DonneesRoute:
	_mesures.longueur = ReglagesJoueur.actuels().longueur_piste
	var r := DonneesRoute.new()
	r.source = "piste"
	r.revetement = "goudron"
	var d := -RECUL_DEPART
	while d < _mesures.longueur + _mesures.degagement - 8.0:
		r.points.append(Vector3(VOIE, 0.0, -d))
		r.largeurs.append(_mesures.largeur)
		r.reel.append(false)
		d += 2.0
	return r


func _creer_monde() -> void:
	terrain.habiller(Paysage3D.matiere_du_sol())
	var paysage := Paysage3D.new()
	add_child(paysage)
	if not "--sans-paysage" in OS.get_cmdline_user_args():      # pour mesurer ce que le paysage coûte
		paysage.construire(_mesures.largeur / 2.0 + _mesures.bas_cote)
	piste = Piste3D.new()
	add_child(piste)
	piste.construire(_mesures)
	zones_de_terre = piste.zones_de_terre


func _regler_camera() -> void:
	camera.distance = 4.2
	camera.hauteur = 2.2
	camera.champ_arriere = 66.0


## Un lieu ouvert : une seule photo du ciel et de la route suffit pour toute la piste.
func _installer_reflets() -> void:
	var longueur := piste.fin() + _mesures.avant
	reflets.installer_seule(Vector3(0, 0, _mesures.avant - longueur / 2.0), Vector3(40, 12, longueur + 40.0))


func _reglages_du_lieu(_pieces: Array[String]) -> ReglagesMoto:
	return REGLAGES_LIBRES


func _afficher_lieu() -> void:
	compteur.afficher_lieu("Piste d'essai, %d m" % int(_mesures.longueur))


func _ready() -> void:
	super()
	_choix = StyleMenu.bouton("", _changer_longueur, 236)
	_choix.position = PLACE_CHOIX
	_choix.custom_minimum_size.y = 48
	_choix.add_theme_font_size_override("font_size", 19)
	for etat: String in ["normal", "hover"]:
		_choix.add_theme_stylebox_override(etat, StyleMenu.boite(Color(StyleMenu.FOND, 0.75), 8))
	compteur.add_child(_choix)
	_nommer_choix()
	_creer_course()


func _creer_course() -> void:
	_bouton_feu = StyleMenu.bouton("LANCER LE FEU", _lancer_feu, 300)
	_bouton_feu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	_bouton_feu.position.y = 112
	for etat: String in ["normal", "hover"]:
		_bouton_feu.add_theme_stylebox_override(etat, StyleMenu.boite(Color(StyleMenu.ROSE, 0.9), 12))
	compteur.add_child(_bouton_feu)
	_feu.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_feu.offset_top = 112
	compteur.add_child(_feu)
	add_child(_feu.creer_poteau(PLACE_FEU))
	_grand_temps = StyleMenu.etiquette("", 54)
	_grand_temps.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_grand_temps.offset_top = 100
	_grand_temps.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_grand_temps.add_theme_color_override("font_outline_color", Color.BLACK)
	_grand_temps.add_theme_constant_override("outline_size", 10)
	compteur.add_child(_grand_temps)
	_feu.vert.connect(func() -> void:
		_depart_donne = true
		_reaction = 0.0)
	add_child(_fiche)
	_fiche.fermee.connect(func() -> void: get_tree().paused = false)
	_fiche.choisi.connect(func(bouton: String) -> void:
		if bouton == FicheResultats.RECOMMENCER:
			_lancer_feu()
		else:
			get_tree().change_scene_to_file(GARAGE))


## Un seul bouton : le scooter se place, le moteur démarre, et le feu commence.
func _lancer_feu() -> void:
	_placer_au_depart()
	camera.suivre(moto, 1.0)
	moteur.demarrer()
	_feu.lancer()


func _placer_au_depart() -> void:
	super()
	_chrono = ChronoCourse.new()
	_depart_donne = false
	_faux_depart = 0.0
	_message = ""
	_feu.eteindre()
	if _grand_temps != null:
		_grand_temps.text = ""


## Une chute arrête la course : on repart de la ligne.
func _relever() -> void:
	_placer_au_depart()
	camera.suivre(moto, 1.0)


func _creer_moto() -> void:
	super()
	moto.adherence_du_sol = func(lieu: Vector3) -> float: return Pneus.SOLS["goudron" if absf(lieu.x) <= _mesures.largeur / 2.0 else "terre"]


func _fenetre_ouverte() -> CanvasLayer:
	return _fiche if _fiche.visible else super()


func _nommer_choix() -> void:
	_choix.text = "LONGUEUR : %d m" % int(_mesures.longueur)


func _changer_longueur() -> void:
	var r := ReglagesJoueur.actuels()
	r.longueur_piste = LONGUEURS[(LONGUEURS.find(r.longueur_piste) + 1) % LONGUEURS.size()]
	r.enregistrer()
	route = _charger_route()
	piste.construire(_mesures)
	zones_de_terre = piste.zones_de_terre
	(moto.get_node("Effets") as EffetsScooter).zones = zones_de_terre
	_placer_au_depart()
	camera.suivre(moto, 1.0)
	_nommer_choix()


func _physics_process(dt: float) -> void:
	super(dt)
	_suivre_course(dt)
	var libre := moto.vitesse == 0.0 and not moto.a_terre and not _feu.en_marche and not _depart_donne and _faux_depart <= 0.0
	_choix.visible = libre
	_bouton_feu.visible = libre


## Une course : feu, départ, bornes, arrivée, freinage, fiche.
func _suivre_course(dt: float) -> void:
	_feu.avancer(dt)
	_reste_message = maxf(_reste_message - dt, 0.0)
	if _faux_depart > 0.0:
		_faux_depart -= dt
		compteur.afficher_aide("FAUX DÉPART : attends le vert")
		if _faux_depart <= 0.0:
			_placer_au_depart()
			camera.suivre(moto, 1.0)
		return
	if _feu.en_marche:
		compteur.afficher_aide("Attends le vert")
		if absf(route.points[0].z - moto.position.z) > TOLERANCE_LIGNE:
			_feu.eteindre()
			_faux_depart = DUREE_FAUX_DEPART
		return
	if _depart_donne:
		compteur.afficher_aide("PARS !" if moteur.allume else "Appuie sur DÉMARRER")
		if moto.vitesse <= 0.0:
			_reaction += dt
			return
		_depart_donne = false
		_chrono.partir(_mesures.longueur)
	if _chrono.etat == ChronoCourse.Etat.ATTENTE or _chrono.etat == ChronoCourse.Etat.FINI:
		return
	_mesurer(dt)


func _mesurer(dt: float) -> void:
	var metres := route.points[0].z - moto.position.z
	var borne := _chrono.avancer(dt, metres, moto.vitesse, moto.frein)
	if borne > 0:
		_message = ("%d m : %.2f s" % [borne, _chrono.a_distance[borne]]).replace(".", ",")
		_reste_message = DUREE_BORNE
	_grand_temps.text = ("%.2f" % _chrono.temps).replace(".", ",")
	if _chrono.etat == ChronoCourse.Etat.COURSE:
		compteur.afficher_aide(_message if _reste_message > 0.0 else "")
		if moto.vitesse <= 0.0:                  # arrêté en route : cette course ne compte pas
			_chrono = ChronoCourse.new()
			_grand_temps.text = ""
	elif _chrono.etat == ChronoCourse.Etat.FREINAGE:
		compteur.afficher_aide("ARRIVÉE ! Freine jusqu'à l'arrêt")
	else:
		if moto.position.z < -piste.fin() + 2.5:
			_chrono.oublier_freinage()
		_montrer_resultats()


func _montrer_resultats() -> void:
	var origine := ChronoCourse.calculer(Ameliorations.appliquer(REGLAGES_LIBRES, []), _chrono.longueur, _chrono.freine_de)
	boutons.relacher()
	_garder_distance()
	_grand_temps.text = ""
	get_tree().paused = true
	_fiche.ouvrir(_chrono, origine, ReglagesJoueur.actuels().pieces_en_route(), _reaction)
