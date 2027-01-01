class_name CasseScooter
extends Node3D
## Ce qui casse pendant une chute : ce qui frotte se raye, un gros choc arrache des éclats, et les pièces touchées assez fort se détachent.
## La fiche de la moto dit quel coup détache chaque pièce. Pour les rétroviseurs, c'est la physique qui décide. Rien ne change à la conduite.

signal cassee(force: float)              # un bruit de plastique, m/s du coup

const COUP_ECLATS := Vector2(5.0, 20.0)  # m/s perdus : les premiers éclats, puis le plus d'éclats (estimé)
const ECLATS := Vector2(3, 14)
const ECLATS_GLACE := 5
const REPOS := 0.15                      # s entre deux gerbes
const PART_ELAN := 0.8
const SAUTE := Vector2(1.2, 1.6)         # m/s : vers l'extérieur, vers le haut (estimé)
const NOIR := Color(0.05, 0.05, 0.055)
const GLACE := Color(0.72, 0.77, 0.82)

const MORCEAUX_AU_PLUS := 8              # pièces par terre : au-delà, la plus ancienne disparaît, pour le téléphone
const FORCE_PAR_PIECE := 5.0             # m/s du coup : 15 en arrache 3 (estimé)
const PRES_COUP := 0.05                  # m : plus loin de l'obstacle, la pièce n'est pas touchée (estimé)
const AUTOUR := 0.45                     # m : et de côté, autour du point touché (estimé)
const AFFAIBLI := 0.4                    # part du coup perdue par la pièce la plus loin (estimé)

const METRES_RAYURE := 0.9               # une trace tous les 90 cm de glisse (estimé)
const ESSAIS_RAYURE := 12                # points essayés sous le scooter, pour tomber sur une pièce à ras du sol
const VITE := 20.0                       # m/s : les traces les plus longues
const COUP_RAYURE := 2.0                 # m/s perdus : un choc raye aussi
const RAYURES_COUP := 4
const ESSAIS_COUP := 30                  # souvent, c'est une roue qui touche : on cherche une pièce proche sur tout le scooter
const ECRASE := 0.01                     # m de plus par m/s du coup : la roue et la fourche reculent, et le nez touche (estimé)
const ESSAIS_PAR_IMAGE := 3             # chercher coûte cher au téléphone : on étale sur plusieurs images
const DUREE_PREPARE := 1.0               # s
const CACHE := Vector3(0, 0.55, 0.3)     # m : au milieu du scooter, rien ne se voit

var morceaux: Array[PieceCassee] = []
var eclats := Eclats.new()
var rayures := Rayures.new()
var _glisse := 0.0                       # m depuis la dernière trace
var _reste := 0                          # essais encore à faire pour la trace en cours
var _depuis := 1.0
var _boite := MotoChoisie.fiche.demi_boite
var _rouge := Color(0.5, 0.02, 0.04)

@onready var _moto: MotoPhysique = get_parent()
@onready var _visuel: MotoVisuel = get_node("../Visuel")


func _ready() -> void:
	add_child(eclats)
	add_child(rayures)
	rayures.installer(_visuel.pieces_rayables())
	_preparer(Rayures.matiere(), Rayures.modele_vide())
	_preparer(null, eclats.multimesh.mesh)
	_rouge = _visuel.couleur("rouge", _rouge)
	_moto.touche.connect(_toucher)
	_moto.retro_casse.connect(_detacher)


## La première fois qu'une matière est dessinée, le téléphone doit la préparer : jusqu'à 1 s de blocage, mesuré sur S22.
## On dessine donc un grain de chaque, caché dans le scooter, pendant le chargement.
func _preparer(matiere: Material, modele: Mesh) -> void:
	var grain := MeshInstance3D.new()
	grain.mesh = modele
	grain.material_override = matiere
	grain.scale = Vector3.ONE * 0.01
	grain.position = CACHE
	grain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grain)
	get_tree().create_timer(DUREE_PREPARE).timeout.connect(grain.queue_free)


func _process(dt: float) -> void:
	_depuis += dt
	if not _moto.a_terre:
		return
	var s := _moto.scooter_tombe
	if s.appuie < 0.5 or s.global_basis.y.y > ScooterTombe.COUCHE:
		return
	_glisse += s.linear_velocity.length() * dt
	if _glisse > METRES_RAYURE:
		_glisse = 0.0
		_reste = ESSAIS_RAYURE
	if _reste > 0:
		_rayer_dessous(s)


## Un point au hasard sous le scooter couché. La plupart ne trouvent rien d'assez près : on en essaie quelques-uns.
func _rayer_dessous(s: ScooterTombe) -> void:
	for i in ESSAIS_PAR_IMAGE:
		_reste -= 1
		var dedans := Vector3(0.0, randf() * _boite.y, randf_range(-_boite.z, _boite.z))
		if rayures.rayer(s.lieu_sous(s.global_transform * dedans), Vector3.UP, s.linear_velocity, clampf(s.linear_velocity.length() / VITE, 0.0, 1.0)):
			_reste = 0
			return


func _toucher(lieu: Vector3, normale: Vector3, force: float) -> void:
	if force > COUP_RAYURE:
		var faites := 0
		for i in ESSAIS_COUP:
			var dedans := _moto.scooter_tombe.global_transform * Vector3(randf_range(-_boite.x, _boite.x), randf() * _boite.y, randf_range(-_boite.z, _boite.z))
			var sur_le_mur := dedans - normale * (dedans - lieu).dot(normale)
			faites += int(rayures.rayer(sur_le_mur, normale, _moto.scooter_tombe.linear_velocity, 0.3, Rayures.PRES + ECRASE * force))
			if faites == RAYURES_COUP:
				break
	if force < COUP_ECLATS.x or _depuis < REPOS:
		return
	_arracher(lieu, normale, force)
	_depuis = 0.0
	eclats.hauteur = _moto.hauteur_du_sol
	var part := clampf(inverse_lerp(COUP_ECLATS.x, COUP_ECLATS.y, force), 0.0, 1.0)
	eclats.jeter(roundi(lerpf(ECLATS.x, ECLATS.y, part)), lieu, normale, _moto.scooter_tombe.linear_velocity, [_rouge, _rouge, NOIR])
	cassee.emit(force)


## Les pièces assez près de l'obstacle prennent le coup. Celles qui le supportent le moins partent, quelques-unes à la fois.
func _arracher(lieu: Vector3, normale: Vector3, force: float) -> void:
	var limite := PRES_COUP + ECRASE * force
	var touchees: Array = []
	for p in _visuel.fiche.pieces:
		var dessin := _visuel.dessin_de(p.chemin)
		if p.seuil <= 0.0 or not dessin.visible or dessin in _visuel.retroviseurs.glaces():
			continue
		var boite := dessin.global_transform * dessin.mesh.get_aabb()
		var loin := (boite.get_center() - lieu).dot(normale) - (boite.size / 2.0).dot(normale.abs())
		var a_cote := (lieu.clamp(boite.position, boite.end) - lieu).slide(normale).length()
		if loin > limite or a_cote > AUTOUR:
			continue
		var coup := force * (1.0 - AFFAIBLI * maxf(clampf(loin / limite, 0.0, 1.0), a_cote / AUTOUR))
		if coup > p.seuil:
			touchees.append([coup / p.seuil, p, dessin, loin])
	touchees.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var parties := 0
	for t: Array in touchees:
		var p: PieceMoto = t[1]
		var dessin: MeshInstance3D = t[2]
		if parties >= maxi(int(force / FORCE_PAR_PIECE), 1):
			break
		if not dessin.visible:                                       # partie avec celle qui la porte
			continue
		_visuel.lots.separer(p.lot)
		var portees: Array[MeshInstance3D] = []
		for chemin in p.porte:
			if _visuel.dessin_de(chemin).visible:
				portees.append(_visuel.dessin_de(chemin))
		var cote := signf(p.attache.x) * _visuel.global_basis.x
		_jeter(dessin, portees, p.masse, normale * maxf(0.02 - float(t[3]), 0.0),
				_moto.scooter_tombe.linear_velocity * PART_ELAN + (normale + cote) * SAUTE.x + Vector3.UP * SAUTE.y)
		parties += 1


func _jeter(piece: MeshInstance3D, portees: Array[MeshInstance3D], masse: float, sort: Vector3, elan: Vector3) -> PieceCassee:
	if morceaux.size() >= MORCEAUX_AU_PLUS:
		(morceaux.pop_front() as PieceCassee).effacer()
	var morceau := PieceCassee.new()
	_moto.get_parent().add_child(morceau)
	morceau.partir(piece, portees, masse, sort, elan, Vector3(randfn(0, 4), randfn(0, 4), randfn(0, 4)), _moto.hauteur_du_sol)
	morceaux.append(morceau)
	return morceau


func abimee() -> bool:
	return not morceaux.is_empty() or rayures.nombre > 0


## Bouton « Réparer » : tout revient en place, sans rayure, et les débris disparaissent.
func reparer() -> void:
	for m in morceaux:
		m.effacer()
	morceaux.clear()
	rayures.effacer()
	eclats.ramasser()
	_visuel.reparer()
	_moto.reparer()


## cote : 0 = gauche, 1 = droite.
func _detacher(cote: int, elan: Vector3, force: float) -> void:
	var piece := _visuel.retroviseurs.enlever(cote)
	var dehors := piece.global_basis.x.normalized() * (1.0 if cote == 1 else -1.0)
	var fiche := _visuel.fiche.piece("Direction/" + String(piece.name))
	var morceau := _jeter(piece, [], fiche.masse, Vector3.ZERO, elan * PART_ELAN + dehors * SAUTE.x + Vector3.UP * SAUTE.y)
	eclats.hauteur = _moto.hauteur_du_sol
	eclats.jeter(ECLATS_GLACE, morceau.global_position, Vector3.UP, elan, [GLACE, NOIR])
	cassee.emit(force)
