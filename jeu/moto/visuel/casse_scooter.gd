class_name CasseScooter
extends Node3D
## Ce qui casse pendant une chute : les rétroviseurs se détachent, un gros choc arrache des éclats de plastique, et ce qui frotte se raye.
## La physique décide quand un rétroviseur casse ; ici, on le montre. Rien ne change à la conduite.

signal cassee(force: float)              # un bruit de plastique, m/s du coup

const COUP_ECLATS := Vector2(5.0, 20.0)  # m/s perdus : les premiers éclats, puis le plus d'éclats (estimé)
const ECLATS := Vector2(3, 14)
const ECLATS_GLACE := 5
const REPOS := 0.15                      # s entre deux gerbes
const PART_ELAN := 0.8
const SAUTE := Vector2(1.2, 1.6)         # m/s : vers l'extérieur, vers le haut (estimé)
const NOIR := Color(0.05, 0.05, 0.055)
const GLACE := Color(0.72, 0.77, 0.82)

const METRES_RAYURE := 0.9               # une trace tous les 90 cm de glisse (estimé)
const ESSAIS_RAYURE := 12                # points essayés sous le scooter, pour tomber sur une pièce à ras du sol
const DESSOUS := Vector2(1.25, 0.95)     # m : hauteur et demi-longueur du scooter
const VITE := 20.0                       # m/s : les traces les plus longues
const COUP_RAYURE := 2.0                 # m/s perdus : un choc raye aussi
const RAYURES_COUP := 4
const ESSAIS_COUP := 30                  # souvent, c'est une roue qui touche : on cherche une pièce proche sur tout le scooter
const ECRASE := 0.01                     # m de plus par m/s du coup : la roue et la fourche reculent, et le nez touche (estimé)
const DUREE_PREPARE := 1.0               # s
const CACHE := Vector3(0, 0.55, 0.3)     # m : au milieu du scooter, rien ne se voit
const LARGE := 0.2                       # m : demi-largeur des carénages

var morceaux: Array[PieceCassee] = []
var eclats := Eclats.new()
var rayures := Rayures.new()
var _glisse := 0.0                       # m depuis la dernière trace
var _depuis := 1.0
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
		_rayer_dessous(s)


## Un point au hasard sous le scooter couché. La plupart ne trouvent rien d'assez près : on en essaie quelques-uns.
func _rayer_dessous(s: ScooterTombe) -> void:
	for i in ESSAIS_RAYURE:
		var dedans := Vector3(0.0, randf() * DESSOUS.x, randf_range(-DESSOUS.y, DESSOUS.y))
		if rayures.rayer(s.lieu_sous(s.global_transform * dedans), Vector3.UP, s.linear_velocity, clampf(s.linear_velocity.length() / VITE, 0.0, 1.0)):
			return


func _toucher(lieu: Vector3, normale: Vector3, force: float) -> void:
	if force > COUP_RAYURE:
		var faites := 0
		for i in ESSAIS_COUP:
			var dedans := _moto.scooter_tombe.global_transform * Vector3(randf_range(-LARGE, LARGE), randf() * DESSOUS.x, randf_range(-DESSOUS.y, DESSOUS.y))
			var sur_le_mur := dedans - normale * (dedans - lieu).dot(normale)
			faites += int(rayures.rayer(sur_le_mur, normale, _moto.scooter_tombe.linear_velocity, 0.3, Rayures.PRES + ECRASE * force))
			if faites == RAYURES_COUP:
				break
	if force < COUP_ECLATS.x or _depuis < REPOS:
		return
	_depuis = 0.0
	eclats.hauteur = _moto.hauteur_du_sol
	var part := clampf(inverse_lerp(COUP_ECLATS.x, COUP_ECLATS.y, force), 0.0, 1.0)
	eclats.jeter(roundi(lerpf(ECLATS.x, ECLATS.y, part)), lieu, normale, _moto.scooter_tombe.linear_velocity, [_rouge, _rouge, NOIR])
	cassee.emit(force)


## cote : 0 = gauche, 1 = droite.
func _detacher(cote: int, elan: Vector3, force: float) -> void:
	var piece := _visuel.retroviseurs.enlever(cote)
	var dehors := piece.global_basis.x.normalized() * (1.0 if cote == 1 else -1.0)
	var morceau := PieceCassee.new()
	_moto.get_parent().add_child(morceau)
	morceau.partir(piece, elan * PART_ELAN + dehors * SAUTE.x + Vector3.UP * SAUTE.y,
			Vector3(randfn(0, 4), randfn(0, 4), randfn(0, 4)), _moto.hauteur_du_sol)
	morceaux.append(morceau)
	eclats.hauteur = _moto.hauteur_du_sol
	eclats.jeter(ECLATS_GLACE, morceau.global_position, Vector3.UP, elan, [GLACE, NOIR])
	cassee.emit(force)
