class_name MotoVisuel
extends Node3D
## Le dessin du scooter. C'est lui qui penche. Le pilote est assis dessus (moto/pilote/).
##
## Le modèle est construit dans Blender par outils/blender/creer_moto.py, aux dimensions du Kymco G6.
## Repère : x à droite, y en haut, avant = -z, origine au sol entre les deux roues.

signal clignotant_battu(allume: bool)       # à chaque fois que les clignotants s'allument ou s'éteignent

const MODELE := preload("res://moto/visuel/scooter_g6.glb")
const RAYONS := [0.243, 0.229]     # m : pneu arrière 130/70-12, pneu avant 110/70-12
const PERIODE_CLIGNOTANT := 0.7    # secondes, allumé puis éteint
const DUREE_ESSAI_VOYANTS := 1.2   # secondes au démarrage
const DUREE_CONTROLE_MOTEUR := 3.0  # le voyant du moteur s'éteint après le démarrage (manuel)
const TOURS_MOTEUR_PARTI := 1000.0
const TOURS_MOTEUR_COUPE := 100.0

# Mêmes valeurs que dans creer_moto.py.
const DECALAGE := 0.055            # m : recule le modèle pour que le zéro soit au milieu des roues
const HAUT_COLONNE := Vector3(0, 1.01, -0.36)
const AXE_DIRECTION := Vector3(0, 0.78, 0.325)       # le guidon tourne autour de cet axe

var sur_banc := false
var _vitesse := 0.0
var _direction: Node3D             # guidon, fourche, roue avant et mains
var _roues: Array[Node3D] = []     # arrière, avant
var mouvements := MouvementsScooter.new()   # suspension et béquille
var pilote := Pilote.new()

var ecran := EcranCompteur.new()   # l'image du compteur
var feux := FeuxScooter.new()
var aspect := AspectScooter.new()
var retroviseurs := Retroviseurs.new()
var reservoir := 6.0               # litres
var _tours := 0.0
var _essence := 6.0
var _total := 0.0
var _matiere_ecran: StandardMaterial3D
var _pot: MeshInstance3D
var _bout_du_pot := Vector3.ZERO
var _etat_feux: Array = []         # pour ne rien refaire quand rien ne change
var _temps_clignotant := 0.0
var _allume_depuis := 0.0
var _tourne_depuis := 0.0


func _ready() -> void:
	var modele := MODELE.instantiate()
	modele.position.z = DECALAGE
	add_child(modele)
	_direction = modele.get_node("Direction")
	_roues = [modele.get_node("GroupeMoteur/RoueArriere"), modele.get_node("Direction/RoueAvant")]
	pilote.guidon = _direction.transform
	modele.add_child(pilote)
	mouvements.installer(modele)
	_poser_ecran()
	add_child(feux)
	feux.installer([modele.get_node("Carenages"), _direction])
	aspect.installer(modele, _direction)
	add_child(retroviseurs)
	retroviseurs.installer(_direction)
	RefletsCour.ranger(modele)
	_chercher_le_pot(modele.get_node("GroupeMoteur/Echappement"))
	tourner_guidon(0.0)


func _process(dt: float) -> void:
	for i in 1 if sur_banc else 2:         # au banc, seule la roue arrière tourne
		_roues[i].rotate_x(-_vitesse / RAYONS[i] * dt)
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
	_direction.basis = Basis(AXE_DIRECTION.normalized(), radians)
	pilote.braquage = radians


## Ce que fait le pilote : le gaz et les leviers (avant, arrière) de 0 à 1, et les pieds qui poussent en marche arrière.
func commander(gaz: float, leviers: Vector2, recul: bool) -> void:
	pilote.gaz = gaz
	pilote.leviers = leviers
	pilote.recul = recul


## 0 = assis, 1 = couché derrière le guidon.
func se_baisser(part: float) -> void:
	pilote.boule = smoothstep(0.0, 1.0, part)


## Menu Graphismes : peinture et métal qui brillent, et vraies images dans les rétroviseurs.
func choisir_reflets(reflets: bool, vivants: bool) -> void:
	aspect.choisir_reflets(reflets)
	retroviseurs.actif = vivants


## Le trou du pot est la seule pièce noire brillante de l'échappement.
func _chercher_le_pot(pot: MeshInstance3D) -> void:
	_pot = pot
	for i in pot.mesh.get_surface_count():
		if pot.mesh.surface_get_material(i).resource_name == "noir_brillant":
			var points: PackedVector3Array = pot.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			for p: Vector3 in points:
				_bout_du_pot += p / points.size()


## Là où sort la fumée. L'arrière du scooter est vers +z.
func sortie_du_pot() -> Transform3D:
	return Transform3D(global_basis, _pot.global_transform * _bout_du_pot)


func vue_guidon(active: bool) -> void:
	retroviseurs.vue_guidon = active
	pilote.vue_guidon(active)


func pencher(radians: float) -> void:
	pilote.inclinaison = radians
	rotation.z = radians + pilote.appui()
