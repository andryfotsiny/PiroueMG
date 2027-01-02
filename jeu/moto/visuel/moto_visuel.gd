class_name MotoVisuel
extends Node3D
## Le dessin du scooter. C'est lui qui penche. Le pilote est assis dessus (moto/pilote/).
##
## Le fichier 3D, ses cotes et la liste de ses pièces viennent de la fiche de la moto (moto/fiches/).
## Repère : x à droite, y en haut, avant = -z, origine au sol entre les deux roues.

signal clignotant_battu(allume: bool)       # à chaque fois que les clignotants s'allument ou s'éteignent

const PERIODE_CLIGNOTANT := 0.7    # secondes, allumé puis éteint
const DUREE_ESSAI_VOYANTS := 1.2   # secondes au démarrage
const DUREE_CONTROLE_MOTEUR := 3.0  # le voyant du moteur s'éteint après le démarrage (manuel)
const MODELE_SIMPLE := 0.15         # part de la finesse gardée : Godot prend une version du modèle avec moins de triangles
const TOURS_MOTEUR_PARTI := 1000.0
const TOURS_MOTEUR_COUPE := 100.0

var fiche := MotoChoisie.fiche
var sur_banc := false
var roues_bloquees := Vector2.ZERO  # avant, arrière : 1 = la roue ne tourne plus
var _vitesse := 0.0
var _direction: Node3D             # guidon, fourche, roue avant et mains
var _roues: Array[Node3D] = []     # arrière, avant
var _rayons: Array[float] = [fiche.rayon_arriere, fiche.rayon_avant]
var mouvements := MouvementsScooter.new()   # suspension et béquille
var pilote := Pilote.new()

var ecran := EcranCompteur.new()   # l'image du compteur
var lots := LotsPieces.new()
var feux := FeuxScooter.new()
var aspect := AspectScooter.new()
var retroviseurs := Retroviseurs.new()
var echappement := EchappementVisuel.new()
var reservoir := 6.0               # litres
var _tours := 0.0
var _essence := 6.0
var _total := 0.0
var _matiere_ecran: StandardMaterial3D
var _etat_feux: Array = []         # pour ne rien refaire quand rien ne change
var _temps_clignotant := 0.0
var _allume_depuis := 0.0
var _tourne_depuis := 0.0
var _guidon := EntreDeux.new()     # calculés 60 fois par seconde, dessinés à chaque image
var _penche := EntreDeux.new()
var _boule := EntreDeux.new()
var _couche := false               # par terre : c'est la chute qui le place


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # roues, fourche, pilote : bougés à chaque image
	var modele := fiche.modele.instantiate()
	modele.position.z = fiche.decalage()
	add_child(modele)
	_direction = modele.get_node("Direction")
	_roues = [modele.get_node("GroupeMoteur/RoueArriere"), modele.get_node("Direction/RoueAvant")]
	pilote.guidon = _direction.transform
	modele.add_child(pilote)
	mouvements.installer(modele)
	_poser_ecran()
	add_child(feux)
	feux.installer(_pieces(func(p: PieceMoto) -> bool: return p.lampe))
	aspect.installer(modele, _direction.get_node("VerrePhare"))
	add_child(retroviseurs)
	retroviseurs.installer(_direction, _deux_retros())
	RefletsCour.ranger(modele)
	lots.installer(fiche, modele)
	echappement.installer(modele.get_node("GroupeMoteur"))
	_dessiner_guidon()
	for n in get_children():
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## Après la moto : elle est son parent, elle passe avant.
func _physics_process(_dt: float) -> void:
	_guidon.avancer()
	_penche.avancer()
	_boule.avancer()


func _process(dt: float) -> void:
	_dessiner_guidon()
	pilote.boule = smoothstep(0.0, 1.0, _boule.valeur())
	if not _couche:
		rotation.z = _penche.valeur() + pilote.appui()
	for i in 1 if sur_banc else 2:         # au banc, seule la roue arrière tourne
		_roues[i].rotate_x(-_vitesse / _rayons[i] * dt * (1.0 - roues_bloquees[1 - i]))      # _roues : arrière, avant
	mouvements.moteur_coupe = _tours < TOURS_MOTEUR_COUPE and not pilote.recul
	mouvements.tours = _tours
	mouvements.avancer(_vitesse, dt)
	pilote.bequille = mouvements.appui_bequille()
	pilote.vitesse = _vitesse
	pilote.guidon = _direction.transform
	_actualiser_ecran(dt)


## Mètres par seconde, négatif en marche arrière.
func rouler(vitesse: float) -> void:
	_vitesse = vitesse


## Colle le dessin du compteur sur sa pièce, un peu lumineux pour rester lisible à l'ombre.
func _poser_ecran() -> void:
	add_child(ecran)
	var matiere := StandardMaterial3D.new()
	matiere.albedo_texture = ecran.get_texture()
	matiere.emission_enabled = true
	matiere.emission_texture = ecran.get_texture()
	_matiere_ecran = matiere
	matiere.specular_mode = BaseMaterial3D.SPECULAR_DISABLED     # sinon le soleil cache les chiffres
	(_direction.get_node("EcranCompteur") as MeshInstance3D).material_override = matiere


func afficher_tours(tours: float) -> void:
	_tours = tours


func afficher_essence(litres: float) -> void:
	_essence = litres


## metres : total de toutes les balades.
func afficher_total(metres: float) -> void:
	_total = metres


## -1 = gauche, 0 = éteint, 1 = droite.
func clignoter(cote: int) -> void:
	feux.clignotant = cote
	_temps_clignotant = 0.0


func freiner(oui: bool) -> void:
	feux.stop = oui


## Le soir, les lampes éclairent vraiment la cour.
func choisir_soir(oui: bool) -> void:
	feux.soir = oui


## Allume les lampes demandées, et la lumière du compteur avec les feux (manuel, page 3-7).
func _actualiser_feux(eclat: bool) -> void:
	feux.eclat = eclat
	feux.moteur = _tours > TOURS_MOTEUR_PARTI
	var etat := [feux.feux, feux.plein, feux.stop, feux.clignotant, eclat and feux.clignotant != 0, feux.moteur, feux.soir]
	if etat == _etat_feux:
		return
	if not _etat_feux.is_empty() and etat[4] != _etat_feux[4]:
		clignotant_battu.emit(etat[4])
	_etat_feux = etat
	feux.actualiser()
	_matiere_ecran.emission_energy_multiplier = 0.9 if feux.feux_allumes() else 0.2 if feux.soir else 0.35


func _actualiser_ecran(dt: float) -> void:
	_allume_depuis += dt
	_tourne_depuis = _tourne_depuis + dt if _tours > TOURS_MOTEUR_PARTI else 0.0
	_temps_clignotant += dt
	var essai := _allume_depuis < DUREE_ESSAI_VOYANTS        # comme sur le vrai : tout s'allume au contact
	var eclat := fmod(_temps_clignotant, PERIODE_CLIGNOTANT) < PERIODE_CLIGNOTANT / 2.0
	_actualiser_feux(eclat)
	var heure := Time.get_time_dict_from_system()
	ecran.montrer({
		"vitesse": roundi(absf(_vitesse) * 3.6),
		"tours": EcranCompteur.BARRES_TOURS if essai else EcranCompteur.barres_tours(_tours),
		"essence": EcranCompteur.barres_essence(_essence, reservoir),
		"km": "%.1f" % (floorf(_total / 100.0) / 10.0),
		"heure": "%d:%02d" % [heure["hour"], heure["minute"]],
		"gauche": essai or (feux.clignotant < 0 and eclat),
		"droite": essai or (feux.clignotant > 0 and eclat),
		"huile": essai or _total >= EcranCompteur.METRES_VIDANGE,
		"moteur": _tourne_depuis < DUREE_CONTROLE_MOTEUR,
		"phare": essai or feux.plein_phare(),
		"batterie": essai,
	})


## Tourne le guidon et la roue avant. Le pilote garde les mains dessus.
func tourner_guidon(radians: float) -> void:
	_guidon.but = radians


func _dessiner_guidon() -> void:
	_direction.basis = Basis(fiche.axe_direction.normalized(), _guidon.valeur())
	pilote.braquage = _guidon.valeur()


## Ce que fait le pilote : le gaz et les leviers (avant, arrière) de 0 à 1, et les pieds qui poussent en marche arrière.
func commander(gaz: float, leviers: Vector2, recul: bool) -> void:
	pilote.gaz = gaz
	pilote.leviers = leviers
	pilote.recul = recul


## m/s² : le corps du pilote part vers l'avant au freinage, vers l'arrière à l'accélération.
func subir(freine: float, accelere: float) -> void:
	pilote.freine = freine
	pilote.accelere = accelere


## 0 = assis, 1 = couché derrière le guidon.
func se_baisser(part: float) -> void:
	_boule.but = part


## Menu Graphismes : peinture et métal qui brillent, et vraies images dans les rétroviseurs.
func choisir_reflets(reflets: bool, vivants: bool) -> void:
	aspect.choisir_reflets(reflets)
	retroviseurs.actif = vivants


## Menu Graphismes : le scooter et le pilote avec toutes leurs formes, ou plus simples (versions faites par Godot à l'import).
func choisir_modele(detaille: bool) -> void:
	for dessin: GeometryInstance3D in find_children("*", "MeshInstance3D", true, false):
		dessin.lod_bias = 1.0 if detaille else MODELE_SIMPLE


## Ce qui peut toucher le sol, couché : tête, phare, nez, carénages, guidon, selle, carters et échappement.
func pieces_rayables() -> Array[MeshInstance3D]:
	return _pieces(func(p: PieceMoto) -> bool: return p.se_raye) + echappement.pieces()


func _deux_retros() -> Array[MeshInstance3D]:
	return [_direction.get_node("RetroviseurGauche"), _direction.get_node("RetroviseurDroit")]


## Une pièce du dessin, par son nom dans la fiche.
func dessin_de(chemin: String) -> MeshInstance3D:
	return _direction.get_parent().get_node(chemin)


## Remet en place tout ce qui s'est détaché.
func reparer() -> void:
	for p in fiche.pieces:
		if p.seuil > 0.0:
			dessin_de(p.chemin).visible = true
	retroviseurs.remettre(_deux_retros())
	lots.regrouper()


## Les pièces de la fiche qui passent ce tri, dans l'ordre de la fiche.
func _pieces(garder: Callable) -> Array[MeshInstance3D]:
	var trouvees: Array[MeshInstance3D] = []
	for p in fiche.pieces:
		if garder.call(p):
			trouvees.append(dessin_de(p.chemin))
	return trouvees


## La couleur d'une matière du modèle.
func couleur(matiere: String, sinon: Color) -> Color:
	return aspect.couleur(matiere, sinon)


## Là où sort la fumée. L'arrière du scooter est vers +z.
func sortie_du_pot() -> Transform3D:
	return Transform3D(get_global_transform_interpolated().basis, echappement.sortie())


func vue_guidon(active: bool) -> void:
	retroviseurs.vue_guidon = active
	pilote.vue_guidon(active)


## Par terre, le dessin suit le scooter qui tombe.
func suivre_la_chute(pose: Transform3D) -> void:
	if not _couche:                        # il suit la physique, comme la moto : Godot le fait glisser pareil
		_couche = true
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
		reset_physics_interpolation()
	global_transform = pose


func redresser() -> void:
	_couche = false
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_penche.poser(0.0)
	transform = Transform3D.IDENTITY


func pencher(radians: float) -> void:
	pilote.inclinaison = radians
	_penche.but = radians
