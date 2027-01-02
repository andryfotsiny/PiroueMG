extends "res://modes/balade/balade.gd"
## Balade sur la vraie route : 5 km de RN7, d'Ampopoka vers Ambalakely. Tout ce qui roule vient de la balade.
## Options de test en plus : --depart=km, --sans-decor

const TROP_LOIN := 150.0                 # m : au-delà, le scooter revient sur la route
const VUE_LOIN := 13000.0                # m : on voit les montagnes
const BRUME := 0.00024
const KILOMETRES := 5
const OMBRES_DU_DECOR := 70.0            # m : plus loin, les ombres peintes
const AU_DEPART := 5.0                   # m : le bouton CHRONO n'est visible que là, à l'arrêt

var rn7: RouteReelle
var route_3d: RouteReelle3D
var chrono := ChronoRoute.new()
var _ecran: EcranChrono
var _bloc := BlocChrono.new()
var _carte := CarteComplete.new()
var _carte_ronde := CarteRonde.new()
var _fiche := FicheRoute.new()


func _charger_route() -> DonneesRoute:
	rn7 = RouteReelle.charger()
	return rn7.voie()


func _creer_monde() -> void:
	terrain.visible = false                  # le vrai relief le remplace
	bouts = RouteReelle3D.BARRIERE + 4       # sinon il se relève dans le mur, et passe derrière
	ambiance.choisir_brume(BRUME)
	ambiance.jour = Ambiance.APRES_MIDI
	route_3d = RouteReelle3D.new()
	add_child(route_3d)
	if not "--sans-decor" in OS.get_cmdline_user_args():      # pour mesurer ce que le décor coûte
		route_3d.decor = DecorRoute.new()
	route_3d.construire(rn7, route.points[_point_de_depart()], ambiance.soleil_du_jour())


func _creer_moto() -> void:
	super()
	moto.hauteur_du_sol = rn7.hauteur
	moto.sol_du_lieu = rn7.sol
	placer_au_depart()


func _appliquer_choix() -> void:
	super()
	route_3d.choisir_usure(ReglagesJoueur.actuels().effet("route_usee"), ReglagesJoueur.actuels().soir)
	route_3d.choisir_lumiere(ReglagesJoueur.actuels().lumiere_simple(), ambiance)
	if route_3d.decor != null:
		route_3d.decor.choisir_plantes(ReglagesJoueur.actuels().effet("plantes"), ambiance.soleil_du_jour(), ReglagesJoueur.actuels().soir)
		route_3d.decor.choisir_ombres(_portee_des_ombres(), not ReglagesJoueur.actuels().soir)


func _portee_des_ombres() -> float:
	var r := ReglagesJoueur.actuels()
	return OMBRES_DU_DECOR if r.effet("ombres") and r.effet("ombres_decor") and not r.soir else 0.0


func _regler_camera() -> void:
	camera.distance = 4.2
	camera.hauteur = 2.2
	camera.champ_arriere = 66.0
	camera.far = VUE_LOIN


func _installer_reflets() -> void:
	reflets.suit_le_scooter = true
	reflets.installer_seule(route.points[_point_de_depart()], Vector3(14000, 900, 14000))


func _ready() -> void:
	super()
	var credit := StyleMenu.etiquette(rn7.credit + "  |  Copernicus DEM  |  décor estimé", 16)
	credit.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	credit.offset_top = -30
	credit.offset_bottom = -6
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credit.add_theme_color_override("font_outline_color", Color.BLACK)
	credit.add_theme_constant_override("outline_size", 5)
	compteur.add_child(credit)
	_ecran = EcranChrono.new("CHRONO", _lancer_chrono)
	compteur.add_child(_ecran)
	_creer_cartes()
	moto.tombee.connect(chrono.compter_chute)
	add_child(_fiche)
	_fiche.fermee.connect(func() -> void: get_tree().paused = false)
	_fiche.choisi.connect(func(bouton: String) -> void:
		if bouton == FicheResultats.RECOMMENCER:
			_lancer_chrono()
		else:
			get_tree().change_scene_to_file(MenusBalade.GARAGE))


func _creer_cartes() -> void:
	var longueur := (rn7.arrivee - rn7.depart) * rn7.pas
	var points := PackedVector2Array()
	for p in rn7.points:
		points.append(Vector2(p.x, p.z))
	_carte.preparer("RN7", points.slice(rn7.depart, rn7.arrivee + 1), longueur, ChronoRoute.KILOMETRE)
	_carte.position = compteur.COIN + Vector2(10, 4)
	var bornes: Dictionary[int, float] = {}
	for k in range(1, KILOMETRES + 1):
		bornes[k] = _fin_du_kilometre(k)
	_carte_ronde.preparer(points, rn7.pas, rn7.depart, bornes, rn7.chemins.liste)
	_carte_ronde.position = compteur.COIN
	for c: Control in [_carte, _carte_ronde, _bloc]:
		compteur.add_child(c)
		compteur.move_child(c, 0)                    # sous les touches
	_choisir_carte()


## La route fait 5 001 m : le dernier kilomètre va jusqu'au bout.
func _fin_du_kilometre(k: int) -> float:
	return k * ChronoRoute.KILOMETRE if k < KILOMETRES else (rn7.arrivee - rn7.depart) * rn7.pas


func appliquer_ecran() -> void:
	super()
	if _ecran != null:
		_choisir_carte()


## Auto : toute la route en balade, la carte ronde pendant le chrono.
func _choisir_carte() -> void:
	var choix := ReglagesJoueur.actuels().carte
	if choix == ReglagesJoueur.Carte.AUTO:
		choix = ReglagesJoueur.Carte.RONDE if _bloc.visible else ReglagesJoueur.Carte.COMPLETE
	_carte.visible = choix == ReglagesJoueur.Carte.COMPLETE
	_carte_ronde.visible = choix == ReglagesJoueur.Carte.RONDE
	var coin: Vector2 = compteur.COIN
	_bloc.position = coin + (Vector2(2.0 * CarteRonde.RAYON + 24.0, 0) if _carte_ronde.visible else Vector2(12, 124) if _carte.visible else Vector2(12, 0))
	_afficher_lieu()


func _suivre_sur_la_carte() -> void:
	var metres := _metres_faits()
	var k := clampi(floori(metres / ChronoRoute.KILOMETRE) + 1, 1, KILOMETRES)
	if _carte.visible:
		_carte.suivre(metres)
	elif _carte_ronde.visible:
		_carte_ronde.suivre(Vector2(moto.position.x, moto.position.z), moto.cap, metres, _fin_du_kilometre(k))
	if _bloc.visible and chrono.etat != ChronoRoute.Etat.FINI:
		compteur.afficher_borne(_fin_du_kilometre(k) - metres, "KILOMÈTRE %d" % k if k < KILOMETRES else "ARRIVÉE")
	else:
		compteur.afficher_borne(0.0, "")


func _effacer_chrono() -> void:
	_ecran.effacer()
	_bloc.effacer()
	_choisir_carte()


## Le scooter se place, le moteur démarre. Le temps partira quand il roulera.
func _lancer_chrono() -> void:
	placer_au_depart()
	camera.suivre(moto, 1.0)
	moteur.demarrer()
	chrono.preparer((rn7.arrivee - rn7.depart) * rn7.pas)
	_bloc.commencer()
	_choisir_carte()


## Revenir au départ arrête le chrono.
func placer_au_depart() -> void:
	super()
	chrono.etat = ChronoRoute.Etat.ATTENTE
	if _ecran != null:
		_effacer_chrono()


func fenetre_ouverte() -> CanvasLayer:
	return _fiche if _fiche.visible else super()


## Jamais pendant le chrono : la question attend l'arrivée.
func peut_demander() -> bool:
	return chrono.etat == ChronoRoute.Etat.ATTENTE and super()


## m depuis le départ, le long de la route.
func _metres_faits() -> float:
	var ici := rn7.points[_indice_route]
	var avant := rn7.points[mini(_indice_route + 1, rn7.points.size() - 1)] - ici
	return (_indice_route - rn7.depart) * rn7.pas + clampf((moto.position - ici).dot(avant.normalized()), -rn7.pas, rn7.pas)


func _suivre_chrono(dt: float) -> void:
	_ecran.bouton.visible = chrono.etat == ChronoRoute.Etat.ATTENTE and moto.vitesse == 0.0 and not moto.a_terre and absf(_metres_faits()) < AU_DEPART
	if chrono.etat == ChronoRoute.Etat.ATTENTE:
		return
	if chrono.etat == ChronoRoute.Etat.FINI:
		compteur.afficher_aide("ARRIVÉE ! Freine jusqu'à l'arrêt")
		if moto.vitesse <= 0.0 and not moto.a_terre:
			_montrer_resultat()
		return
	if chrono.avancer(dt, _metres_faits(), moto.vitesse, moto.aide):
		_annoncer_passage()
	if chrono.coupe:
		_effacer_chrono()
		_ecran.annoncer("Raccourci : le temps ne compte pas", StyleMenu.ROUGE)
		return
	_bloc.avancer(_metres_faits() / chrono.longueur, ChronoRoute.ecrire(chrono.temps))
	if chrono.etat == ChronoRoute.Etat.PRET and moteur.allume:
		compteur.afficher_aide("Le temps part quand tu roules")


func _niveau_du_chrono() -> int:
	return ReglagesJoueur.Niveau.DEBUTANT if chrono.debutant else ReglagesJoueur.Niveau.REALISTE


## À chaque kilomètre : le temps, et l'écart avec le record au même endroit.
func _annoncer_passage() -> void:
	var n := chrono.passages.size()
	var record: Dictionary = ReglagesJoueur.actuels().records_rn7.get(_niveau_du_chrono(), {})
	if record.is_empty():
		_bloc.passer("KM %d" % n, ChronoRoute.ecrire(chrono.passages[-1]))
		return
	var ecart: float = chrono.passages[-1] - float(record["passages"][n - 1])
	_bloc.passer("KM %d" % n, ChronoRoute.ecrire_ecart(ecart), BlocChrono.MOINS_BIEN if ecart > 0.0 else BlocChrono.MIEUX)


func _montrer_resultat() -> void:
	var r := ReglagesJoueur.actuels()
	var niveau := _niveau_du_chrono()
	var resultat := chrono.resume(r.pieces_en_route())
	chrono.etat = ChronoRoute.Etat.ATTENTE
	_effacer_chrono()
	boutons.relacher()
	garder_distance()
	get_tree().paused = true
	_fiche.montrer(resultat, r.proposer_record_rn7(niveau, resultat), "Débutant" if chrono.debutant else "Réaliste")


func _point_de_depart() -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--depart="):
			return clampi(rn7.depart + int(a.trim_prefix("--depart=").to_float() * 1000.0 / rn7.pas), 0, rn7.arrivee)
	return rn7.depart


func kilometre() -> float:
	return (_indice_route - rn7.depart) * rn7.pas / 1000.0


## Le nom du lieu est déjà sur la carte complète ; pendant le chrono, sa place sert à la prochaine borne.
func _afficher_lieu() -> void:
	compteur.afficher_lieu("" if _carte.visible or _bloc.visible else ("RN7, km %.1f sur 5" % clampf(kilometre(), 0.0, 5.0)).replace(".", ","))


func _physics_process(dt: float) -> void:
	super(dt)
	if _indice_route >= rn7.arrivee:
		compteur.afficher_aide("Tu as fait les 5 km !")
	var loin := rn7.eloignement(moto.position)
	if loin > TROP_LOIN:
		_revenir_sur_la_route()
	elif loin > TROP_LOIN * 0.5:
		compteur.afficher_aide("Reviens vers la route")
	_suivre_chrono(dt)


func _process(dt: float) -> void:
	super(dt)
	route_3d.suivre(moto.position)
	_suivre_sur_la_carte()
